import json,struct,zlib,base64,glob,os,sys
import numpy as np
PAINT="dark steel black yellow red white blue copper brass brick brickd stone stoned wood hide concrete glass green sky ember window".split()
def load(f):
    b=open(f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); bi=b[20+n+8:]
    def acc(i):
        a=j['accessors'][i]; bv=j['bufferViews'][a['bufferView']]; o=bv.get('byteOffset',0)+a.get('byteOffset',0)
        dt={5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']]; k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
        st=bv.get('byteStride'); sz=np.dtype(dt).itemsize*k
        if st and st!=sz: return np.stack([np.frombuffer(bi,dt,k,o+q*st) for q in range(a['count'])])
        return np.frombuffer(bi,dt,a['count']*k,o).reshape(-1,k)
    V=[];N=[];P=[];I=[];base=0
    def walk(i,M):
        nonlocal base
        nd=j['nodes'][i]
        L=np.eye(4)
        if 'matrix' in nd: L=np.array(nd['matrix']).reshape(4,4).T
        else:
            if 'scale' in nd: L=np.diag(nd['scale']+[1])@L
            if 'rotation' in nd:
                x,y,z,w=nd['rotation']; R=np.eye(4); R[:3,:3]=[[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]]; L=R@L
            if 'translation' in nd: T=np.eye(4); T[:3,3]=nd['translation']; L=T@L
        M=M@L
        if 'mesh' in nd:
            for p in j['meshes'][nd['mesh']]['primitives']:
                v=acc(p['attributes']['POSITION'])@M[:3,:3].T+M[:3,3]; nn=acc(p['attributes']['NORMAL'])@np.linalg.inv(M[:3,:3])
                nn/=np.maximum(np.linalg.norm(nn,axis=1,keepdims=True),1e-9)
                ix=acc(p['indices']).ravel().astype(int); 
                mat=j['materials'][p['material']]['name']; V.append(v);N.append(nn);P.extend([PAINT.index(mat)]*len(v)); I.append(ix+base); base+=len(v)
        for c in nd.get('children',[]): walk(c,M)
    for r in j['scenes'][j.get('scene',0)]['nodes']: walk(r,np.eye(4))
    return np.concatenate(V),np.concatenate(N),np.array(P),np.concatenate(I)
def pack(f):
    v,n,p,i=load(f)
    m=float(np.abs(v).max())
    q=np.round(v/m*32767).astype('<i2'); nn=np.clip(np.round(n*127),-127,127).astype('i1')
    key={};remap=[];Q=[];NN=[];PP=[]
    for k in range(len(q)):
        t=(tuple(q[k]),tuple(nn[k]),int(p[k]))
        if t not in key: key[t]=len(Q);Q.append(q[k]);NN.append(nn[k]);PP.append(p[k])
        remap.append(key[t])
    ii=np.array(remap)[i].reshape(-1,3)[:,[0,2,1]].astype('<u2')
    b=struct.pack('<fHH',m,len(Q),ii.size)+np.array(Q).astype('<i2').tobytes()+np.array(NN).astype('i1').tobytes()+bytes(int(x) for x in PP)+ii.tobytes()
    print(os.path.basename(f),'verts',len(Q),'tris',len(ii),'ybounds',v[:,1].min().round(2),v[:,1].max().round(2),'z',v[:,2].min().round(2),v[:,2].max().round(2))
    return len(b),base64.b64encode(zlib.compress(b,9)).decode()
G={'ModelsFactory':['miner','smelter','constructor','assembler','generator'],'ModelsWorks':['steam_engine','furnace','kiln','blast_furnace','foundry'],'ModelsRocket':['rocket','tower']}
D={'ModelsFactory':'Factory machines and the generator.','ModelsWorks':'Furnaces, kilns and the steam engine.','ModelsRocket':'The rocket and its launch pad.'}
for c,ns in G.items():
    o=f'class_name {c}\nextends RefCounted\n## {D[c]}\n## Made with sculta, then packed as text: name -> [size, base64 of deflated bytes]. See MeshPack.painted.\n\nconst MODELS := {{\n'
    for n in ns: a,b=pack(f'/home/claude/gfx/machines/{n}.glb'); o+=f'\t"{n}": [{a}, "{b}"],\n'
    fn='/home/claude/timeworks/scripts/look/models_'+c[6:].lower()+'.gd'; open(fn,'w').write(o+'}\n'); print(fn,os.path.getsize(fn))
