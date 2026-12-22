import json,subprocess,io,base64,os
from PIL import Image
import numpy as np
# our name: (pixelfx id, fps, first frame, last frame)
GOLD='{"palette":["#3a1c04","#7a3d08","#c87812","#f5b52a","#ffe27a","#fffbe0"]}'
FX={'hit':('impacts/hit-spark',18,0,99),'crit':('impacts/crit-hit',15,0,9),'bullet':('impacts/bullet-impact',18,0,8),
'poof':('spawn/poof',14,0,99),'muzzle':('projectiles/muzzle-smg',30,0,2),'collect':('pickups/collect-burst',14,0,10),
'gold':('pickups/collect-burst',12,0,11,GOLD),'land':('impacts/heavy-landing',14,0,11),
'splash':('water/splash',14,3,14),'fire':('fire/campfire',10,0,11),'party':('explosions/firework-burst',12,6,15)}
os.chdir('pixelfx'); out={}; prev=[]
for n,(i,fps,a,b,*o) in FX.items():
    subprocess.run(['node','tools/render.mjs',i,'--sheet','--no-actor','--fps',str(fps),'--out','/tmp/fx2']+(['--opts',o[0]] if o else []),check=True,capture_output=True)
    e=i.split('/')[1]; j=json.load(open(f'/tmp/fx2/{i}/{e}.json')); im=Image.open(f'/tmp/fx2/{i}/{e}.png').convert('RGBA')
    fr=j['frames']; fr=list(fr.values()) if isinstance(fr,dict) else fr
    fs=[im.crop((f['frame']['x'],f['frame']['y'],f['frame']['x']+f['frame']['w'],f['frame']['y']+f['frame']['h'])) for f in fr][a:b+1]
    loop=j['meta']['pixelfx'].get('loop') and n!='muzzle'
    if not loop:
        while len(fs)>2 and np.array(fs[-1])[...,3].max()<30: fs.pop()
    al=np.max([np.array(f)[...,3] for f in fs],axis=0); ys,xs=np.where(al>150); x0,x1,y0,y1=xs.min(),xs.max()+1,ys.min(),ys.max()+1
    piv=j['meta']['pixelfx'].get('pivot'); w,h=x1-x0,y1-y0
    cols=min(len(fs),max(1,512//w)); rows=-(-len(fs)//cols); at=Image.new('RGBA',(cols*w,rows*h))
    for k,f in enumerate(fs): at.paste(f.crop((x0,y0,x1,y1)),((k%cols)*w,(k//cols)*h))
    arr=np.array(at); arr[arr[...,3]<150]=0; at=Image.fromarray(arr)
    q=at.quantize(32,method=Image.Quantize.FASTOCTREE); bio=io.BytesIO(); q.save(bio,'PNG',optimize=True); 
    p=piv if isinstance(piv,(list,tuple)) else ([piv['x'],piv['y']] if piv else [ (x0+x1)/2,(y0+y1)/2]); 
    if p[0]<=1 and p[1]<=1: p=[p[0]*fr[0]['frame']['w'],p[1]*fr[0]['frame']['h']]
    out[n]=dict(cols=cols,rows=rows,frames=len(fs),fps=fps,loop=bool(loop),w=int(w),h=int(h),px=float(p[0]-x0),py=float(p[1]-y0),png=base64.b64encode(bio.getvalue()).decode())
    print(n,i,'frames',len(fs),'size',w,h,'pivot',[round(v,1) for v in (p[0]-x0,p[1]-y0)],'loop',loop,'bytes',len(bio.getvalue()))
    prev.append((n,at,w,h,len(fs),cols))
W=Image.new('RGB',(1500,14*110),(60,90,50))
for r,(n,at,w,h,c,cols) in enumerate(prev):
    for k in range(min(c,14)):
        f=at.crop(((k%cols)*w,(k//cols)*h,(k%cols)*w+w,(k//cols)*h+h)); s=min(104/w,104/h); f=f.resize((max(1,int(w*s)),max(1,int(h*s))),0); W.paste(f,(k*107,r*110),f)
W.save('/tmp/fxp.jpg')
for cls,ns in (('FxCombat',['hit','crit','bullet','poof','muzzle','splash']),('FxWorld',['collect','gold','land','fire','party'])):
    o=f"""class_name {cls}
extends RefCounted
## Pixel art effects from pixelfx (github.com/patch-gg/pixelfx), exported as sprite sheets and kept as text.
## MIT licence, copyright (c) 2026 Patch, (c) 2026 Hugo Duprez: see docs/THIRD_PARTY.md. px, py is the point
## in a frame that sits on the spot where the effect happens.

const SHEETS := {{
"""
    for n in ns:
        d=out[n]; o+=f'\t"{n}": {{"cols": {d["cols"]}, "rows": {d["rows"]}, "frames": {d["frames"]}, "fps": {d["fps"]}, "loop": {str(d["loop"]).lower()}, "w": {d["w"]}, "h": {d["h"]}, "px": {d["px"]:.1f}, "py": {d["py"]:.1f},\n\t\t"png": "{d["png"]}"}},\n'
    fn='/home/claude/timeworks/scripts/look/'+{'FxCombat':'fx_combat','FxWorld':'fx_world'}[cls]+'.gd'; open(fn,'w').write(o+'}\n'); print(fn,os.path.getsize(fn))
