# Herramientas de modelado: piezas con orillas suaves y color por cara. 1 unidad = 1 stud, Z arriba.
import bpy,bmesh,math,random,os,sys
from mathutils import Vector as V,Matrix as M,Euler
from mathutils.bvhtree import BVHTree
REVISAR=bool(os.environ.get('REVISAR'))   # busca piezas encimadas en vez de exportar: ../comun/traslapes.py
if REVISAR: sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'../comun')); import traslapes
RAIZ=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../..'))
def hx(s):
    if not isinstance(s,str): return tuple(s)
    s=s.lstrip('#'); return tuple(int(s[i:i+2],16)/255 for i in (0,2,4))
def mix(a,b,t): return tuple(x+(y-x)*t for x,y in zip(a,b))
def esc(c,k): return tuple(max(0,min(1,x*k)) for x in c)
class Mod:
    def __init__(s,n): s.n=n; s.bm=bmesh.new(); s.col=s.bm.faces.layers.float_vector.new('c'); s.sm=s.bm.faces.layers.int.new('s'); s.pz=s.bm.faces.layers.int.new('p') if REVISAR else None
    def _fin(s,geo_faces,c,smooth=False):
        c=hx(c) if isinstance(c,str) else c
        for f in geo_faces: f[s.col]=V(c); f[s.sm]=int(smooth)
    def add(s,tmp,mat,c,smooth=False,fn=None):
        tmp.transform(mat); me=bpy.data.meshes.new('t'); 
        n0=len(s.bm.faces); tmp.to_mesh(me); tmp.free(); s.bm.from_mesh(me); bpy.data.meshes.remove(me); s.bm.faces.ensure_lookup_table()
        fs=s.bm.faces[n0:]; s._fin(fs,c,smooth)
        if REVISAR:
            k=traslapes.anota(s,mat)
            for f in fs: f[s.pz]=k
        if fn:
            for f in fs: f[s.col]=V(fn(f,V(f[s.col])))
        return fs
    def box(s,c,size,col,bev=.12,rot=(0,0,0),seg=1,taper=None,fn=None,m=None):
        b=bmesh.new(); bmesh.ops.create_cube(b,size=1)
        for v in b.verts:
            if taper and v.co.z>0: v.co.x*=taper; v.co.y*=taper
            v.co=V((v.co.x*size[0],v.co.y*size[1],v.co.z*size[2]))
        bev=min(bev,min(size)*.45)
        if bev>0: bmesh.ops.bevel(b,geom=b.edges[:],offset=bev,segments=seg,affect='EDGES',profile=.6)
        return s.add(b,(m or M())@M.Translation(c)@Euler(rot).to_matrix().to_4x4(),col,fn=fn)
    def cyl(s,c,r,h,col,n=20,r2=None,rot=(0,0,0),bev=0,smooth=True,fn=None,m=None):
        b=bmesh.new(); bmesh.ops.create_cone(b,cap_ends=True,segments=n,radius1=r,radius2=r if r2 is None else r2,depth=h)
        if bev: 
            es=[e for e in b.edges if abs(e.verts[0].co.z-e.verts[1].co.z)<1e-5]
            bmesh.ops.bevel(b,geom=es,offset=bev,segments=2,affect='EDGES',profile=.5)
        return s.add(b,(m or M())@M.Translation(c)@Euler(rot).to_matrix().to_4x4(),col,smooth,fn=fn)
    def ball(s,c,r,col,sub=2,sc=(1,1,1),ruido=0,fn=None,m=None,rot=(0,0,0),smooth=True):
        b=bmesh.new(); bmesh.ops.create_icosphere(b,subdivisions=sub,radius=r)
        for v in b.verts:
            if ruido: 
                from mathutils import noise
                v.co*=1+ruido*noise.noise(v.co/r*1.7+V(c)*.37)
            v.co=V(a*k for a,k in zip(v.co,sc))
        return s.add(b,(m or M())@M.Translation(c)@Euler(rot).to_matrix().to_4x4(),col,smooth,fn=fn)
    def ext(s,pts,h,col,m=None,bev=0,smooth=False,fn=None):
        "polígono en XY extruido h hacia Z"
        b=bmesh.new(); f=b.faces.new([b.verts.new((x,y,0)) for x,y in pts]); f.normal_update()
        if f.normal.z<0: f.normal_flip()
        r=bmesh.ops.extrude_face_region(b,geom=[f]); 
        bmesh.ops.translate(b,verts=[v for v in r['geom'] if isinstance(v,bmesh.types.BMVert)],vec=(0,0,h)); bmesh.ops.recalc_face_normals(b,faces=b.faces[:])
        if bev: bmesh.ops.bevel(b,geom=[e for e in b.edges if abs(e.verts[0].co.z-e.verts[1].co.z)<1e-5 and e.verts[0].co.z>h/2],offset=bev,segments=1,affect='EDGES')
        bmesh.ops.triangulate(b,faces=[f for f in b.faces if len(f.verts)>4])
        return s.add(b,m or M(),col,smooth,fn=fn)
    def anillo(s,c,r0,r1,h,col,a0=0,a1=2*math.pi,n=48,m=None,fn=None):
        "anillo o arco plano con grosor"
        b=bmesh.new(); full=abs(a1-a0-2*math.pi)<1e-4; k=n if full else n+1; R=[]
        for i in range(k):
            a=a0+(a1-a0)*i/n; ca,sa=math.cos(a),math.sin(a)
            R.append([b.verts.new((r*ca,r*sa,z)) for r,z in((r0,0),(r1,0),(r1,h),(r0,h))])
        for i in range(n):
            p,q=R[i],R[(i+1)%k]
            for j in range(4): b.faces.new((p[j],p[(j+1)%4],q[(j+1)%4],q[j]))
        if not full: b.faces.new(R[0]); b.faces.new(R[-1])
        bmesh.ops.recalc_face_normals(b,faces=b.faces[:])
        return s.add(b,(m or M())@M.Translation(c),col,fn=fn)
    def toro(s,c,R,r,col,n=40,k=10,m=None,rot=(0,0,0),fn=None):
        b=bmesh.new(); G=[[b.verts.new(((R+r*math.cos(j*2*math.pi/k))*math.cos(i*2*math.pi/n),(R+r*math.cos(j*2*math.pi/k))*math.sin(i*2*math.pi/n),r*math.sin(j*2*math.pi/k))) for j in range(k)] for i in range(n)]
        for i in range(n):
            for j in range(k): b.faces.new((G[i][j],G[(i+1)%n][j],G[(i+1)%n][(j+1)%k],G[i][(j+1)%k]))
        return s.add(b,(m or M())@M.Translation(c)@Euler(rot).to_matrix().to_4x4(),col,True,fn=fn)
    def tubo(s,pts,r,col,n=8,m=None):
        for a,b in zip(pts,pts[1:]):
            a,b=V(a),V(b); d=b-a; q=d.to_track_quat('Z','Y').to_matrix().to_4x4()
            t=bmesh.new(); bmesh.ops.create_cone(t,cap_ends=True,segments=n,radius1=r,radius2=r,depth=d.length); s.add(t,(m or M())@M.Translation((a+b)/2)@q,col,True)
    def texto(s,txt,size,h,col,m,bev=.0,al='CENTER',borde=None):
        cu=bpy.data.curves.new('x','FONT'); cu.body=txt; cu.font=bpy.data.fonts.load(os.path.join(RAIZ,'modelos-3d/plaza/fredoka.ttf'),check_existing=True); cu.size=size; cu.align_x=al; cu.align_y='CENTER'; cu.extrude=h/2; cu.resolution_u=3; cu.bevel_depth=bev; cu.bevel_resolution=0; cu.offset=0
        def go(c,off,dz):
            cu.offset=off; o=bpy.data.objects.new('x',cu); bpy.context.collection.objects.link(o); d=bpy.context.evaluated_depsgraph_get(); me=bpy.data.meshes.new_from_object(o.evaluated_get(d)); b=bmesh.new(); b.from_mesh(me); bpy.data.objects.remove(o); bpy.data.meshes.remove(me)
            s.add(b,m@M.Translation((0,0,dz)),c)
        if borde: go(borde,size*.055,-h*.45)
        go(col,0,0)
    def objeto(s):
        me=bpy.data.meshes.new(s.n); s.bm.to_mesh(me); o=bpy.data.objects.new(s.n,me); return me
PARTE=tuple(map(int,os.environ['PARTE'].split('/'))) if os.environ.get('PARTE') else None
SINAO={'Nube','Lejos','GloboA','GloboB','Remolino1','Remolino2','Remolino3','Moneda','Foco','Focos','Grietas','NubeMirador','Parpa'}
ALL={}   # nombre -> datos (tris)
def hornear(mods,inst,ao=True):
    """mods: {nombre:Mod}; inst: [(nombre,Matriz)]. Calcula sombra suave de contacto con toda la escena para piezas únicas, y propia para repetidas."""
    if REVISAR: traslapes.revisar(mods,inst)
    from collections import Counter
    import numpy as np
    cnt=Counter(n for n,_ in inst); vs=[];fs=[]
    for n,mt in inst:
        me=mods[n]; b=len(vs); vs+=[mt@v.co for v in me.bm.verts]; me.bm.verts.index_update(); fs+=[[b+v.index for v in f.verts] for f in me.bm.faces]
    tree=BVHTree.FromPolygons(vs,fs)
    random.seed(4); H=[]
    for i in range(16):
        z=(i+.5)/16; a=i*2.39996; r=math.sqrt(1-z*z); H.append(V((r*math.cos(a),r*math.sin(a),z)))
    pri={}
    for n,mt in inst: pri.setdefault(n,mt)
    out={}
    for n,mod in mods.items():
        if n not in pri or (PARTE and list(mods).index(n)%PARTE[1]!=PARTE[0]): continue
        bm=mod.bm; bmesh.ops.triangulate(bm,faces=[f for f in bm.faces if len(f.verts)>4]); me=bpy.data.meshes.new(n); bm.to_mesh(me); 
        sm=[f[mod.sm] for f in bm.faces]; cols=[tuple(f[mod.col]) for f in bm.faces]
        me.polygons.foreach_set('use_smooth',[bool(x) for x in sm]); 
        try: me.set_sharp_from_angle(angle=math.radians(50))
        except Exception as e: print(e)
        me.calc_loop_triangles(); cn=me.corner_normals; mt=pri[n]; R=mt.to_3x3().normalized(); cache={}; VV=[];FF=[];key={}
        for t in me.loop_triangles:
            idx=[]
            for li in t.loops:
                vi=me.loops[li].vertex_index; p=me.vertices[vi].co; nn=V(cn[li].vector); k=(vi,round(nn.x,1),round(nn.y,1),round(nn.z,1))
                if k not in cache:
                    wp=mt@p; wn=(R@nn).normalized(); o=wp+wn*.12; q=wn.to_track_quat('Z','Y'); hit=0
                    if ao and n not in SINAO:
                        for h in H:
                            r=tree.ray_cast(o,q@h,9.0)
                            if r[0] is not None: hit+=1-r[3]/9.0*.75
                    cache[k]=1-(.2 if n.startswith('Edif') else .36)*(hit/len(H)) if ao else 1
                a=cache[k]; c=mod.vcol(p) if getattr(mod,'vcol',None) else cols[t.polygon_index]; c=(c[0]*a**1.05,c[1]*a**1.0,c[2]*a**.88)
                kk=(vi,)+k[1:]+tuple(round(x*63) for x in c)
                if kk not in key: key[kk]=len(VV); VV.append(((p.x,p.z,-p.y),(nn.x,nn.z,-nn.y),c))
                idx.append(key[kk])
            FF.append(idx)
        out[n]=(VV,FF); bpy.data.meshes.remove(me)
    return out
