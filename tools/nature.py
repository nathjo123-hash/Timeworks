import bpy, bmesh, math, random, json, struct, zlib, base64
from mathutils import Vector, noise, Matrix
# Blender is z-up; we work in z-up and swap at export (x, z, -y).
def fresh():
    bpy.ops.wm.read_factory_settings(use_empty=True)
def obj(me,name='o'):
    o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o); return o
def ev(o):
    dg=bpy.context.evaluated_depsgraph_get(); return bpy.data.meshes.new_from_object(o.evaluated_get(dg))
def clump(balls, voxel, tris, bump, freq, seed):
    """Union of balls -> one leafy surface, roughened, then thinned to a triangle budget."""
    bm=bmesh.new()
    for (x,y,z,r,sq) in balls:
        bmesh.ops.create_icosphere(bm,subdivisions=3,radius=r,matrix=Matrix.Translation((x,y,z))@Matrix.Diagonal((1,1,sq,1)))
    me=bpy.data.meshes.new('c'); bm.to_mesh(me); o=obj(me)
    m=o.modifiers.new('r','REMESH'); m.mode='VOXEL'; m.voxel_size=voxel
    me=ev(o)
    for v in me.vertices:
        p=v.co*freq+Vector((seed,seed*2,0))
        d=noise.noise(p)+0.5*noise.noise(p*2.3)
        v.co+=v.normal*d*bump
    o2=obj(me); n=len(me.polygons)*2
    m=o2.modifiers.new('d','DECIMATE'); m.ratio=tris/n; m.use_collapse_triangulate=True
    return ev(o2)
class Out:
    def __init__(s): s.v=[];s.n=[];s.c=[];s.i=[];s.flat=True
    def add(s,me,colour,smooth=True,xf=Matrix()):
        me.calc_loop_triangles()
        if smooth: s.flat=False
        nm=xf.to_3x3().inverted_safe().transposed()
        if smooth:
            b=len(s.v)
            for v in me.vertices:
                p=xf@v.co; n=(nm@v.normal).normalized()
                s.v.append(p); s.n.append(n); s.c.append(colour(p,n))
            for t in me.loop_triangles: s.i+= [b+k for k in t.vertices]
        else:
            for t in me.loop_triangles:
                b=len(s.v); n=(nm@t.normal).normalized()
                c=sum((xf@me.vertices[k].co for k in t.vertices),Vector())/3
                col=colour(c,n)
                for k in t.vertices: s.v.append(xf@me.vertices[k].co); s.n.append(n); s.c.append(col)
                s.i+=[b,b+1,b+2]
    def pack(s):
        m=max(max(abs(a) for a in v) for v in s.v)
        b=struct.pack('<fHH',m,len(s.v),0 if s.flat else len(s.i))
        if s.flat:
            # one colour a face, no normals: the loader works those out
            for k in range(0,len(s.i),3):
                for q in (0,2,1): b+=struct.pack('<hhh',*[round(a/m*32767) for a in (s.v[k+q].x,s.v[k+q].z,-s.v[k+q].y)])
            for k in range(0,len(s.i),3): b+=bytes(max(0,min(255,round(a*255))) for a in s.c[k])
            return [len(b), base64.b64encode(zlib.compress(b,9)).decode()], len(s.i)//3
        for v in s.v: b+=struct.pack('<hhh',*[round(a/m*32767) for a in (v.x,v.z,-v.y)])
        for n in s.n: b+=struct.pack('<bbb',*[max(-127,min(127,round(a*127))) for a in (n.x,n.z,-n.y)])
        for c in s.c: b+=bytes(max(0,min(255,round(a*255))) for a in c)
        # Godot winds clockwise
        for k in range(0,len(s.i),3): b+=struct.pack('<HHH',s.i[k],s.i[k+2],s.i[k+1])
        return [len(b), base64.b64encode(zlib.compress(b,9)).decode()], len(s.i)//3
def mix(a,b,t): t=max(0,min(1,t)); return tuple(x+(y-x)*t for x,y in zip(a,b))
def tone(c,k): return tuple(min(1,x*(1+k)) for x in c)
def leafy(low,mid,high,z0,z1):
    def f(p,n):
        h=(p.z-z0)/(z1-z0); s=0.55*h+0.45*(n.z*0.5+0.5)+0.22*noise.noise(p*3.1)
        return mix(low,mid,s*2) if s<0.5 else mix(mid,high,s*2-1)
    return f
def tube(path,sides=7,flare=0.0):
    """A bent, tapering branch: path = [(x,y,z,r)]"""
    bm=bmesh.new(); rings=[]
    for k,(x,y,z,r) in enumerate(path):
        a=Vector(path[max(k-1,0)][:3]); b=Vector(path[min(k+1,len(path)-1)][:3]); d=(b-a).normalized()
        q=d.to_track_quat('Z','Y')
        ring=[]
        for s in range(sides):
            t=s*2*math.pi/sides; rr=r
            if k==0 and flare: rr*=1+flare*(1 if s%2 else 0)
            ring.append(bm.verts.new(Vector((x,y,z))+q@Vector((math.cos(t)*rr,math.sin(t)*rr,0))))
        rings.append(ring)
    for a,b in zip(rings,rings[1:]):
        for s in range(sides): bm.faces.new((a[s],a[(s+1)%sides],b[(s+1)%sides],b[s]))
    bm.faces.new(rings[-1]); bm.faces.new(rings[0][::-1])
    bm.normal_update(); me=bpy.data.meshes.new('t'); bm.to_mesh(me); return me
BARK=(.40,.27,.17)
def bark(c=BARK): return lambda p,n: tone(c, 0.30*noise.noise(Vector((p.x*9,p.y*9,p.z*2)))+0.12*n.z-0.10)
def rock(seed,sx,sy,sz,pts,bevel,cut=0.0):
    """Convex hull of random points on an egg, edges chipped: a chiselled boulder."""
    r=random.Random(seed); bm=bmesh.new()
    for k in range(pts):
        z=r.uniform(-1,1); a=r.uniform(0,2*math.pi); q=math.sqrt(1-z*z); s=r.uniform(.86,1.05)
        bm.verts.new((math.cos(a)*q*sx*s,math.sin(a)*q*sy*s,max(z*sz*s,cut)))
    h=bmesh.ops.convex_hull(bm,input=bm.verts); 
    bmesh.ops.delete(bm,geom=[g for g in h['geom_interior'] if isinstance(g,bmesh.types.BMVert)],context='VERTS')
    bmesh.ops.dissolve_limit(bm,angle_limit=0.24,verts=bm.verts,edges=bm.edges)
    bmesh.ops.bevel(bm,geom=bm.edges[:],offset=bevel,segments=1,affect='EDGES',profile=0.5)
    bmesh.ops.triangulate(bm,faces=bm.faces); bm.normal_update()
    me=bpy.data.meshes.new('r'); bm.to_mesh(me); return me
def stone(c): return lambda p,n: tone(c, 0.20*n.z+0.16*noise.noise(p*2.7)-0.08+ (0 if p.z>0.12 else -0.18))
def crystal(x,y,z,h,r,rx,ry,sides=5):
    bm=bmesh.new(); base=[];top=[]
    for s in range(sides):
        t=s*2*math.pi/sides
        base.append(bm.verts.new((math.cos(t)*r*.8,math.sin(t)*r*.8,-h*.3))); top.append(bm.verts.new((math.cos(t)*r,math.sin(t)*r,h*.62)))
    tip=bm.verts.new((r*.15,0,h))
    for s in range(sides):
        u=(s+1)%sides; bm.faces.new((base[s],base[u],top[u],top[s])); bm.faces.new((top[s],top[u],tip))
    bm.normal_update(); me=bpy.data.meshes.new('k'); bm.to_mesh(me)
    return me, Matrix.Translation((x,y,z))@Matrix.Rotation(rx,4,'X')@Matrix.Rotation(ry,4,'Y')
res={}; glow={}; stats={}
far={}
def thin(o,ratio):
    """A far-away version of a model with a fraction of the triangles."""
    bm=bmesh.new(); lay=bm.verts.layers.float_color.new('c'); vs=[bm.verts.new(v) for v in o.v]
    for v,c in zip(vs,o.c): v[lay]=(*c,1)
    for k in range(0,len(o.i),3):
        try: bm.faces.new([vs[q] for q in o.i[k:k+3]])
        except ValueError: pass
    bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=.002); bm.normal_update()
    me=bpy.data.meshes.new('f'); bm.to_mesh(me); ob=obj(me); m=ob.modifiers.new('d','DECIMATE'); m.ratio=ratio; me=ev(ob)
    f=Out(); f.flat=o.flat; at=me.attributes['c'].data; me.calc_loop_triangles()
    if o.flat:
        for t in me.loop_triangles:
            b=len(f.v); c=[sum(at[q].color[a] for q in t.vertices)/3 for a in range(3)]
            for q in t.vertices: f.v.append(me.vertices[q].co.copy()); f.n.append(t.normal.copy()); f.c.append(c)
            f.i+=[b,b+1,b+2]
    else:
        for v in me.vertices: f.v.append(v.co.copy()); f.n.append(v.normal.copy()); f.c.append(at[v.index].color[:3])
        for t in me.loop_triangles: f.i+=list(t.vertices)
    return f
RATIO=dict(oak=.22,pine=.24,palm=.3,dead_tree=.4,cactus=.25,bush=.3,berry_bush=.16,rock=.22,boulder=.22,copper_rock=.16,tin_rock=.16,iron_rock=.16,coal_rock=.16)
def save(name,o,into=res):
    if into is res and name in RATIO: far[name],t=thin(o,RATIO[name]).pack(); stats[name+'~']=t
    into[name],t=o.pack(); stats[name+('*' if into is glow else '')]=t
def oak():
    fresh(); o=Out()
    o.add(tube([(0,0,-.1,.40),(0,0,.25,.27),(.04,.02,1.0,.22),(.0,.0,1.8,.19),(-.02,0,2.5,.12)],8,.35),bark())
    o.add(tube([(.02,0,1.55,.12),(.4,.05,2.0,.09),(.75,.1,2.4,.05)],5),bark()); o.add(tube([(0,0,1.65,.11),(-.35,.2,2.1,.08),(-.65,.3,2.5,.05)],5),bark())
    b=[(0,0,3.0,1.12,.86),(.95,-.2,2.62,.78,.85),(-.9,.32,2.7,.82,.85),(.18,.98,2.6,.75,.85),(-.25,-.95,2.62,.8,.85),(.4,-.1,3.62,.76,.9),(-.45,.2,3.5,.7,.9)]
    o.add(clump(b,.11,520,.24,2.9,3),leafy((.10,.27,.09),(.24,.48,.16),(.45,.66,.24),1.9,4.3)); save('oak',o)
def bush(name,berries):
    fresh(); o=Out()
    b=[(0,0,.45,.58,.85),(.46,-.2,.36,.42,.85),(-.42,.15,.38,.45,.85),(.05,-.46,.36,.4,.85),(.05,.42,.35,.4,.85),(0,.08,.8,.38,.9)]
    me=clump(b,.075,230,.10,4.0,9)
    o.add(me,leafy((.10,.25,.09),(.22,.44,.16),(.42,.62,.24),0,1.2))
    if berries:
        r=random.Random(4); vs=[v for v in me.vertices if v.co.z>.35]; r.shuffle(vs)
        for v in vs[:16]:
            bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=1,radius=.07); m2=bpy.data.meshes.new('b'); bm.to_mesh(m2)
            o.add(m2,lambda p,n: mix((.55,.05,.12),(.95,.22,.28),n.z*.5+.5),True,Matrix.Translation(v.co+v.normal*.03))
    save(name,o)
def pine():
    fresh(); o=Out()
    o.add(tube([(0,0,-.1,.30),(0,0,.2,.2),(0,0,1.2,.16),(0,0,3.6,.06)],7,.3),bark((.36,.25,.17)))
    r=random.Random(5)
    for t in range(6):
        R=1.45-t*.225; z=1.0+t*.58; n=14-t; bm=bmesh.new(); hub=bm.verts.new((0,0,z+.95-t*.05)); rim=[];mid=[]; under=bm.verts.new((0,0,z+.28))
        for s in range(n*2):
            a=s*math.pi/n+t*.5; tip=s%2==0
            q=R*(r.uniform(.95,1.08) if tip else .72); rim.append(bm.verts.new((math.cos(a)*q,math.sin(a)*q,z-(.16 if tip else -.05)+r.uniform(-.03,.03))))
            mid.append(bm.verts.new((math.cos(a)*q*.5,math.sin(a)*q*.5,z+.42)))
        for s in range(n*2):
            u=(s+1)%(n*2); bm.faces.new((hub,mid[s],mid[u])); bm.faces.new((mid[s],rim[s],rim[u],mid[u])); bm.faces.new((under,rim[u],rim[s]))
        bm.normal_update(); me=bpy.data.meshes.new('p'); bm.to_mesh(me)
        def col(p,nn,t=t,R=R,z=z):
            e=math.hypot(p.x,p.y)/R
            return mix((.05,.17,.11),mix((.13,.35,.2),(.34,.55,.27),e*1.1-.1+t*.05),.25+.75*(nn.z*.5+.5))
        o.add(me,col)
    save('pine',o)
def palm():
    fresh(); o=Out(); path=[]
    for i in range(9):
        t=i/8; path.append((.78*t*t,0,-.1+3.85*t,.2-.075*t+(.018 if i%2 else 0)))
    o.add(tube(path,7,.25),lambda p,n: tone((.50,.37,.24),.22*math.sin(p.z*17)+.1*n.z))
    top=Vector((.78,0,3.75)); r=random.Random(2)
    for k in range(11):
        a=k*2*math.pi/11+r.uniform(-.15,.15); up=.35 if k%2 else .05; L=r.uniform(1.65,1.95); bm=bmesh.new(); spine=[];l=[];rr=[]
        for s in range(8):
            t=s/7; x=L*t*(1-.13*t); z=up*math.sin(t*2.2)*1.1-1.25*t*t+(.12 if k%2 else 0); w=.34*math.sin(math.pi*min(1,t*.86+.12))**.8*(1 if s%2 else .62)
            spine.append(bm.verts.new((x,0,z))); l.append(bm.verts.new((x+.1,w,z-w*.42))); rr.append(bm.verts.new((x+.1,-w,z-w*.42)))
        for s in range(7):
            bm.faces.new((spine[s],spine[s+1],l[s+1],l[s])); bm.faces.new((spine[s],rr[s],rr[s+1],spine[s+1]))
            bm.faces.new((l[s],l[s+1],spine[s+1],spine[s])[::1]) if False else None
        bm.normal_update()
        me=bpy.data.meshes.new('f'); bm.to_mesh(me)
        g=lambda p,n: mix((.16,.42,.14),(.47,.68,.25),((p-top).length/2)*.8+.2*(k%2))
        m=Matrix.Translation(top)@Matrix.Rotation(a,4,'Z'); o.add(me,g,True,m)
        me2=me.copy(); me2.flip_normals(); o.add(me2,lambda p,n:(.14,.34,.13),True,m)
    for k in range(4):
        a=k*math.pi/2; bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=1,radius=.15); me=bpy.data.meshes.new('n'); bm.to_mesh(me)
        o.add(me,lambda p,n: mix((.25,.16,.08),(.46,.31,.17),n.z*.5+.5),True,Matrix.Translation(top+Vector((math.cos(a)*.17,math.sin(a)*.17,-.16))))
    save('palm',o)
def dead():
    fresh(); o=Out(); c=bark((.47,.42,.37))
    o.add(tube([(0,0,-.1,.34),(0,0,.2,.22),(.06,0,1.1,.17),(-.02,.03,2.0,.12),(.08,0,2.8,.05),(.16,0,3.1,.015)],7,.4),c)
    for p in ([(.04,0,1.5,.08),(.45,.1,1.95,.06),(.65,.15,2.5,.02)],[(.02,0,1.2,.07),(-.4,-.1,1.6,.05),(-.8,-.05,1.85,.03),(-.95,0,2.2,.01)],[(0,.02,2.0,.06),(-.2,.35,2.35,.04),(-.2,.6,2.8,.01)],[(.02,0,2.2,.05),(.2,-.35,2.5,.035),(.4,-.5,2.55,.01)],[(.45,.1,1.95,.04),(.8,-.05,2.05,.01)],[(-.4,-.1,1.6,.035),(-.55,-.4,1.95,.01)]):
        o.add(tube(p,5),c)
    save('dead_tree',o)
def cactus():
    fresh(); o=Out()
    def rib(path,ribs=9):
        bm=bmesh.new(); rings=[]
        for k,(x,y,z,r) in enumerate(path):
            a=Vector(path[max(k-1,0)][:3]); b=Vector(path[min(k+1,len(path)-1)][:3]); q=(b-a).normalized().to_track_quat('Z','Y')
            rings.append([bm.verts.new(Vector((x,y,z))+q@Vector((math.cos(s*math.pi/ribs)*r*(1 if s%2 else .84),math.sin(s*math.pi/ribs)*r*(1 if s%2 else .84),0))) for s in range(ribs*2)])
        for a,b in zip(rings,rings[1:]):
            for s in range(ribs*2): u=(s+1)%(ribs*2); bm.faces.new((a[s],a[u],b[u],b[s]))
        bm.faces.new(rings[-1]); bm.normal_update(); me=bpy.data.meshes.new('q'); bm.to_mesh(me); return me
    def g(p,n): return mix((.17,.36,.19),(.46,.66,.36),.5*(n.z*.5+.5)+.2*p.z)
    o.add(rib([(0,0,-.05,.26),(0,0,.5,.3),(0,0,1.4,.3),(0,0,2.0,.26),(0,0,2.25,.17),(0,0,2.34,.04)]),g)
    o.add(rib([(.2,0,.95,.12),(.5,0,.98,.14),(.66,0,1.15,.14),(.68,0,1.6,.14),(.68,0,1.8,.09),(.68,0,1.86,.02)],6),g)
    o.add(rib([(-.2,0,.7,.11),(-.46,0,.74,.13),(-.6,0,.9,.13),(-.62,0,1.2,.13),(-.62,0,1.36,.08),(-.62,0,1.42,.02)],6),g)
    bm=bmesh.new(); c=bm.verts.new((0,0,.02)); vs=[bm.verts.new((math.cos(s*math.pi/6)*(.17 if s%2 else .07),math.sin(s*math.pi/6)*(.17 if s%2 else .07),.08 if s%2 else .03)) for s in range(12)]
    for s in range(12): bm.faces.new((c,vs[s],vs[(s+1)%12]))
    bm.normal_update(); me=bpy.data.meshes.new('f'); bm.to_mesh(me); o.add(me,lambda p,n:(.96,.42,.62),False,Matrix.Translation((0,0,2.34)))
    save('cactus',o)
R=(.62,.61,.59)
def rocks():
    fresh(); o=Out(); o.add(rock(3,.82,.68,.62,26,.035,-.1),stone(R),False); o.add(rock(8,.3,.26,.24,14,.02,-.05),stone(tone(R,-.08)),False,Matrix.Translation((.78,.34,0))); save('rock',o)
    o=Out(); o.add(rock(12,1.45,1.25,1.7,34,.07,-.2),stone(R),False); o.add(rock(21,.6,.55,.55,18,.035,-.1),stone(tone(R,-.06)),False,Matrix.Translation((1.35,-.5,0))); save('boulder',o)
    for name,c,c2 in (('copper_rock',(.80,.45,.24),(.28,.62,.50)),('tin_rock',(.80,.83,.90),(.52,.58,.72)),('iron_rock',(.62,.31,.20),(.86,.50,.30)),('coal_rock',(.10,.10,.12),(.30,.32,.38))):
        o=Out(); o.add(rock(5,.84,.72,.7,24,.035,-.1),stone((.54,.53,.52)),False)
        r=random.Random(7)
        for k in range(9):
            a=k*2.4; e=r.uniform(.25,1.2); d=Vector((math.cos(a)*math.cos(e)*.74,math.sin(a)*math.cos(e)*.62,math.sin(e)*.62))
            m=rock(30+k,.17,.15,.15,12,.015); cc=c if k%3 else c2
            o.add(m,lambda p,n,cc=cc: tone(cc,.35*n.z+.1),False,Matrix.Translation(d)@Matrix.Rotation(k,4,'Z')@Matrix.Rotation(k*.7,4,'X'))
        save(name,o)
    o=Out(); o.add(rock(15,.98,.84,.75,26,.045,-.1),stone((.21,.17,.18)),False); save('ember_rock',o)
    g=Out()
    for a in ((-.05,0,.55,1.15,.17,.1,-.1),(.38,-.15,.45,.95,.14,.35,.45),(-.42,-.2,.42,.85,.13,.4,-.4),(.1,.42,.4,.8,.12,-.5,.1),(.75,.1,.25,.6,.1,0,1.0),(-.3,.35,.4,.6,.09,-.5,-.4)):
        m,x=crystal(*a); g.add(m,lambda p,n: mix((.95,.30,.06),(1,.78,.32),(p.z-.4)/1.1),False,x)
    save('ember_rock',g,glow)
    o=Out()
    for (x,y,s,sd) in ((0,0,1,1),(.2,-.1,.65,2),(-.12,.13,.5,4)): o.add(rock(40+sd,.18*s,.13*s,.11*s,13,.008,-.03),lambda p,n: tone((.30,.32,.37),.45*n.z),False,Matrix.Translation((x,y,.02)))
    save('flint',o)
    o=Out(); o.add(tube([(-.42,-.1,.05,.035),(-.1,0,.06,.04),(.2,.02,.05,.032),(.48,.12,.06,.015)],5),bark((.45,.31,.2))); o.add(tube([(.1,.01,.06,.025),(.25,-.18,.08,.012)],4),bark((.45,.31,.2))); o.add(tube([(-.3,.2,.04,.02),(0,.24,.05,.026),(.3,.18,.04,.012)],5),bark((.5,.36,.24))); save('stick',o)
    o=Out(); o.add(tube([(0,0,-.1,.5),(0,0,.12,.34),(0,0,.44,.29)],9,.35),bark())
    bm=bmesh.new(); bmesh.ops.create_circle(bm,cap_ends=True,cap_tris=True,segments=9,radius=.27); 
    me=bpy.data.meshes.new('d'); bm.to_mesh(me); o.add(me,lambda p,n: (.76,.6,.4),False,Matrix.Translation((0,0,.455)))
    bm=bmesh.new(); bmesh.ops.create_circle(bm,cap_ends=True,cap_tris=True,segments=9,radius=.16); me=bpy.data.meshes.new('d2'); bm.to_mesh(me); o.add(me,lambda p,n: (.62,.46,.29),False,Matrix.Translation((0,0,.46))); save('stump',o)
oak(); bush('bush',0); bush('berry_bush',1); pine(); palm(); dead(); cactus(); rocks()
print('STATS',stats)
def gd(cls,doc,d,path):
    with open(path,'w') as f:
        f.write(f'class_name {cls}\nextends RefCounted\n## {doc}\n## Made with Blender by tools, then packed as text: name -> [size, base64 of deflated bytes]. See MeshPack.\n\nconst MODELS := {{\n')
        for k,(n,b) in d.items(): f.write(f'\t"{k}": [{n}, "{b}"],\n')
        f.write('}\n')
P='/home/claude/timeworks/scripts/look/'
plants={k:v for k,v in res.items() if k in('oak','pine','palm','dead_tree','cactus','bush','berry_bush','stump','stick')}
gd('ModelsPlants','Trees, bushes and sticks.',plants,P+'models_plants.gd')
gd('ModelsRocks','Rocks and ores.',{k:v for k,v in res.items() if k not in plants},P+'models_rocks.gd')
gd('ModelsFar','Simple versions of trees and rocks for the distance.',far,P+'models_far.gd')
gd('ModelsGlow','The parts that glow.',glow,P+'models_glow.gd')
