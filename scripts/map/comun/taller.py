# Herramientas para dibujar un mapa en Blender: zonas con choques, muros con puertas, techos,
# marcas y salida para empaquetar.py. Usa ../plaza/kit.py. 1 unidad = 1 stud, Z arriba.
import sys,os,json,time
AQUI=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,os.path.join(AQUI,'../plaza'))
from kit import *; import kit,mesh
from math import sin,cos,pi,radians as rad,degrees as deg,hypot,atan2
t0=time.time(); bpy.ops.wm.read_factory_settings(use_empty=True); R=random.Random(11)
RAPIDO=bool(os.environ.get('RAPIDO')); FOTO=os.environ.get('FOTO')
Ms={}; I=[]; COL={}; MARCAS=[]; PUERTAS=[]; MOVILES=[]; VIENTOS=[]; VUELOS={}; NEON={}; P={}; LUZ={}; FOTOLUZ=dict(sol='#AFC6FF',fuerza=2.2,cielo='#7E95C6',ambiente=.75)   # luz de las fotos rápidas: de noche
def mod(n): Ms[n]=Mod(n); return Ms[n]
def tr(x,y,z=0,rz=0): return M.Translation((x,y,z))@M.Rotation(rz,4,'Z')
def pon(n,x=0,y=0,z=0,rz=0,s=1): I.append((n,tr(x,y,z,rz)@M.Scale(s,4)))
FR=M.Rotation(pi/2,4,'X')      # pone un dibujo XY de pie, mirando a -Y
def giro(mt): return atan2(mt[1][0],mt[0][0])
def marca(t,d,T,p=(0,0,0)): MARCAS.append((t,str(d),T@M.Translation(p)))
def neon(n,color): NEON[n]=[round(x*255) for x in hx(color)]; kit.SINAO.add(n); return mod(n)
def puerta(n,grupo,T,centro,medida,sube,dur=None):
    "copia de un modelo que se mueve: con su palanca o durante el evento"
    I.append((n,T)); d=dict(n=n,grupo=grupo,centro=list(T@V(centro)),giro=giro(T),medida=list(medida),recorrido=list(sube))
    if dur: d['duracion']=dur
    PUERTAS.append(d)
def viento(centro,medida,empuje,altura):
    "zona donde el ventilador te hace volar durante el evento: hacia dónde empuja (studs/s) y a qué altura te lleva"
    VIENTOS.append(dict(centro=list(centro),medida=list(medida),empuje=list(empuje),altura=altura))
def cara(m,pts,col,mt=None):
    b=bmesh.new(); f=b.faces.new([b.verts.new(p) for p in pts]); f.normal_update(); return m.add(b,mt or M(),col)
def copia(dst,src,mt):
    b=bmesh.new(); vs=[b.verts.new(v.co) for v in src.bm.verts]; src.bm.verts.index_update(); cs=[]; ps=[]
    for f in src.bm.faces:
        try: b.faces.new([vs[v.index] for v in f.verts]); cs.append((V(f[src.col]),f[src.sm])); ps.append(f)
        except ValueError: pass
    n0=len(dst.bm.faces); dst.add(b,mt,(1,1,1)); dst.bm.faces.ensure_lookup_table(); REVISAR and kit.traslapes.hereda(dst,src,n0,ps,mt)
    for i,(c,s) in enumerate(cs): dst.bm.faces[n0+i][dst.col]=c; dst.bm.faces[n0+i][dst.sm]=s
def texto(m,txt,size,h,col,mt):
    "letras 3D con pocas caras y sin tapa de atrás"
    cu=bpy.data.curves.new('x','FONT'); cu.body=txt; cu.font=bpy.data.fonts.load(os.path.join(RAIZ,'modelos-3d/plaza/fredoka.ttf'),check_existing=True); cu.size=size; cu.align_x='CENTER'; cu.align_y='CENTER'; cu.extrude=h/2; cu.resolution_u=2
    o=bpy.data.objects.new('x',cu); bpy.context.collection.objects.link(o); d=bpy.context.evaluated_depsgraph_get(); me=bpy.data.meshes.new_from_object(o.evaluated_get(d)); b=bmesh.new(); b.from_mesh(me); bpy.data.objects.remove(o); bpy.data.meshes.remove(me)
    bmesh.ops.remove_doubles(b,verts=b.verts[:],dist=size*.02); b.normal_update(); bmesh.ops.delete(b,geom=[f for f in b.faces if f.normal.z<-.9],context='FACES'); m.add(b,mt,col)
def kay(n,f,largo,tinte=None):
    "modelo de KayKit (CC0) con el color de su textura en cada cara"
    import glob
    ruta=glob.glob(RAIZ+'/modelos-3d/plaza/kaykit/*/addons/*/Assets/gltf/'+f+'.gltf')[0]
    antes=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=ruta); nuevos=[o for o in bpy.data.objects if o not in antes]; m=mod(n); b=bmesh.new(); cs=[]
    for o in nuevos:
        if o.type!='MESH': continue
        me=o.data; img=next((x.image for s in o.material_slots if s.material for x in s.material.node_tree.nodes if x.type=='TEX_IMAGE' and x.image),None); w,h=img.size; px=list(img.pixels) if n not in PX else PX[n]; PX[n]=px
        uv=me.uv_layers[0].data; base=len(b.verts); [b.verts.new(o.matrix_world@v.co) for v in me.vertices]; b.verts.ensure_lookup_table()
        for p in me.polygons:
            u=sum(uv[l].uv[0] for l in p.loop_indices)/len(p.loop_indices); v=sum(uv[l].uv[1] for l in p.loop_indices)/len(p.loop_indices); k=(int((v%1)*h)*w+int((u%1)*w))*4
            try: b.faces.new([b.verts[base+q] for q in p.vertices]); cs.append(tuple(max(0,min(1,x))for x in px[k:k+3]))
            except ValueError: pass
    [bpy.data.objects.remove(o) for o in nuevos]
    lo=V([min(v.co[i] for v in b.verts) for i in range(3)]); hi=V([max(v.co[i] for v in b.verts) for i in range(3)]); s=largo/(hi-lo).y; c=(lo+hi)/2
    m.add(b,M.Scale(s,4)@M.Translation((-c.x,-c.y,-lo.z)),(1,1,1)); m.bm.faces.ensure_lookup_table()
    for i,c_ in enumerate(cs): m.bm.faces[i][m.col]=V(tinte(c_) if tinte else c_)
    return (hi-lo)*s
PX={}
class Zona:
    "un modelo con sus choques; todo en coordenadas propias. Sin T no se pone: se repite con pon()"
    def __init__(s,n,T=None): s.m=mod(n); s.n=n; s.c=COL.setdefault(n,[]); T is None or I.append((n,T))
    def box(s,c,size,col,bev=.12,ch=False,rz=0,**k):
        s.m.box(c,size,col,bev,rot=(0,0,rz),**k)
        if ch: s.c.append(('box',c,size,rz))
    def cyl(s,c,r,h,col,n=14,ch=False,**k):
        s.m.cyl(c,r,h,col,n,**k)
        if ch: rr=max(r,k.get('r2') or 0); s.c.append(('cyl',c,(2*rr,2*rr,h),0))
    def sol(s,f,c,size,rz=0): s.c.append((f,c,size,rz))
    def escalera(s,x,y,z0,ang,H,w=8,run=1.7,c1='#6E5E54',c2='#5F5149',lado='#3E3A44'):
        n=round(H); d=V((cos(ang),sin(ang)))
        for i in range(n): s.box((x+d.x*run*(i+.5),y+d.y*run*(i+.5),z0+i+.5),(run+.12,w,1),c1 if i%2 else c2,0,True,ang)
        L=hypot(n*run,n); an=atan2(1,run)
        for q in(-1,1):
            mt=tr(x,y,z0,ang)@M.Translation((n*run/2,q*(w/2+.2),n/2-.1))@M.Rotation(-an,4,'Y'); s.m.box((0,0,0),(L+.6,.5,1.8),lado,.1,m=mt); s.m.box((0,0,3.6),(L-1,.4,.45),lado,.08,m=mt)
            for u in(-.42,-.14,.14,.42): s.m.box((u*L,0,2.2),(.35,.35,3),lado,0,m=mt)
        for q in range(1,int(n/7)+1):
            u=q/(int(n/7)+.4)*n*run; zz=z0+u/run-1; s.box((x+d.x*u,y+d.y*u,zz/2),(1,1,zz),lado,0)
def lados(w,d): return dict(f=(tr(0,-d/2),w,1),d=(tr(w/2,0,0,pi/2),d,1),a=(tr(0,d/2,0,pi),w,-1),i=(tr(-w/2,0,0,-pi/2),d,-1))   # frente, derecha, atrás, izquierda
def muro(Z,mt,L,h,col,puertas=(),marco='#3E3A44',z0=0,t=1.2,tablas=0,zoc=None):
    "pared de largo L centrada, cara de afuera en y=0 hacia -Y; puertas: (s,ancho,alto); tablas: alto de cada tabla"
    s=-L/2; a=giro(mt)
    def pz(x0,x1,b,tt):
        if x1-x0<.05 or tt-b<.05: return
        c=((x0+x1)/2,t/2,(b+tt)/2); sz=(x1-x0,t,tt-b); Z.m.box(c,sz,col,0,m=mt); Z.c.append(('box',tuple(mt@V(c)),sz,a))
        if tablas:
            for k in range(int((tt-b)/tablas)): Z.m.box((c[0],-.1,b+(k+.5)*tablas),(sz[0],.24,tablas*.8),esc(hx(col),1.04+R.uniform(-.1,.1)),0,(R.choice((0,0,.05)),0,0),m=mt)
        if zoc and b==z0: Z.m.box((c[0],-.16,z0+1),(sz[0],.55,2),zoc,.08,m=mt)
    for (x,w,hh) in sorted(puertas):
        pz(s,x-w/2,z0,z0+h); pz(x-w/2,x+w/2,z0+hh,z0+h); s=x+w/2
        for q in(-1,1): Z.m.box((x+q*(w/2+.1),t/2,z0+hh/2),(.9,t+.9,hh+.4),marco,.1,m=mt)
        Z.m.box((x,t/2,z0+hh+.3),(w+2,t+1.1,1),marco,.12,m=mt)
    pz(s,L/2,z0,z0+h)
def paredes(Z,w,d,h,col,puertas,z0=0,**k):
    for q,(mt,L,sg) in lados(w,d).items(): muro(Z,mt,L-(2.4 if q in'di' else 0),h,col,[(sg*s,a,hh) for s,a,hh in puertas.get(q,[])],z0=z0,**k)
def tejado(Z,w,d,h0,hr,col,colm,al=1.8,mt=None,filas=6,choque=True):
    "techo de dos aguas con la cumbrera a lo largo de X; choca en escalones"
    mt=mt or M(); a=giro(mt); b2=d/2; k=hr/b2; half=b2+al; an=atan2(hr,b2); L=hypot(half,half*k)
    for sg in(-1,1):
        for i in range(filas):
            t=(i+.5)/filas; n=max(2,round(w/9))
            for j in range(n):
                ww=(w+2*al)/n; Z.m.box((-w/2-al+ww*(j+.5),sg*half*(1-t),h0+hr-half*k*(1-t)+.35),(ww-.06,L/filas+.35,.5),esc(hx(col),R.uniform(.82,1.12)),0,(-sg*(an-.06),0,0),m=mt)
    Z.m.box((0,0,h0+hr+.45),(w+2*al+.4,1.1,.7),esc(hx(col),.75),.15,m=mt)
    for sg in(-1,1):
        X=mt@M(((0,0,1,sg*(w/2)-(.6 if sg>0 else 0)),(1,0,0,0),(0,1,0,h0),(0,0,0,1))); Z.m.ext([(-b2,0),(b2,0),(0,hr)],.6,colm,X)
    if choque:
        n=4
        for i in range(n): c=(0,0,h0+hr*(i+.5)/n); Z.c.append(('box',tuple(mt@V(c)),(w+1,(d+1)*(1-(i+.35)/n),hr/n),a))
# ============================================================ salida
def _yup(p): return [p[0],p[2],-p[1]]   # Blender -> Roblox
def terminar(nombre,fotos=()):
    for n_,m_ in Ms.items():      # lo que toca el piso por debajo no se ve nunca
        if n_ in kit.SINAO: continue
        m_.bm.normal_update(); bmesh.ops.delete(m_.bm,geom=[f for f in m_.bm.faces if f.normal.z<-.95 and max(v.co.z for v in f.verts)<.3],context='FACES')
    SAL=os.path.join(RAIZ,'build',nombre); os.makedirs(SAL+'/mallas',exist_ok=True); os.chdir(SAL)
    tri={n:sum(len(f.verts)-2 for f in m.bm.faces) for n,m in Ms.items()}; from collections import Counter; cu=Counter(n for n,_ in I)
    print('modelado',round(time.time()-t0,1),'triángulos aprox',sum(tri[n]*c for n,c in cu.items()),'mallas',len(cu),'piezas',len(I),'mayores',sorted(((tri[n]*c,n) for n,c in cu.items()),reverse=True)[:14],flush=True)
    if FOTO: return fotografiar(fotos)
    out=hornear(Ms,I,ao=not RAPIDO); v=sys.argv[-1]; man=[]
    for n,(VV,FF) in out.items():
        for j in range(0,len(FF),18000):
            us={}; vv=[]; ff=FF[j:j+18000]
            for t in ff:
                for k in t:
                    if k not in us: us[k]=len(vv); vv.append(VV[k])
            ff=[[us[k] for k in t] for t in ff]; ce=[(min(p[0][i] for p in vv)+max(p[0][i] for p in vv))/2 for i in range(3)]
            fn=f'{n}_{j//18000}_{v}.mesh'; mesh.write('mallas/'+fn,[(tuple(x-y for x,y in zip(p,ce)),nn,c) for p,nn,c in vv],ff)
            man.append(dict(n=n,f=fn,c=ce,t=len(ff),i=[_yup(mt.to_translation())+[mt.to_euler('ZYX').z,mt.to_scale().x] for x,mt in I if x==n]))
    if not PARTE or PARTE[0]==0:
        cols=[]
        for n,mt in I:
            for sh,c,sz,rz in COL.get(n,[]): k=mt.to_scale().x; cols.append([sh]+_yup(mt@V(c))+[mt.to_euler('ZYX').z+rz]+[v_*k for v_ in(sz[0],sz[2],sz[1])])
        for d in PUERTAS: d.update(centro=_yup(d['centro']),recorrido=_yup(d['recorrido']),medida=[d['medida'][0],d['medida'][2],d['medida'][1]])
        for d in VIENTOS: d.update(centro=_yup(d['centro']),empuje=_yup(d['empuje']),medida=[d['medida'][0],d['medida'][2],d['medida'][1]])
        for d in MOVILES: d.update({k:_yup(d[k]) for k in('Pivot','Offset','Axis') if k in d})
        json.dump(dict(cols=cols,marcas=[[t,d]+_yup(mt.to_translation())+[mt.to_euler('ZYX').z] for t,d,mt in MARCAS],puertas=PUERTAS,moviles=MOVILES,vientos=VIENTOS,vuelos=VUELOS,neon=NEON,luz=LUZ),open('extras.json','w',encoding='utf-8'),ensure_ascii=False)
    json.dump(man,open('manifiesto%d.json'%(PARTE[0] if PARTE else 0),'w',encoding='utf-8')); print('mallas listas',len(man),round(time.time()-t0,1))
def fotografiar(fotos):
    "fotos rápidas para revisar la forma sin abrir Roblox. FOTO=nombre, o FOTO=todas; CHOQUES=1 enseña los choques"
    S=bpy.context.scene; D={}; lin=lambda c:tuple(x**2.2 for x in c)
    def mat(n,em=0):
        a=bpy.data.materials.new(n); a.use_nodes=True; t=a.node_tree; bs=next(x for x in t.nodes if x.type=='BSDF_PRINCIPLED'); at=t.nodes.new('ShaderNodeAttribute'); at.attribute_name='c'; g=t.nodes.new('ShaderNodeGamma'); g.inputs[1].default_value=2.2
        t.links.new(at.outputs['Color'],g.inputs[0]); t.links.new(g.outputs[0],bs.inputs['Base Color']); bs.inputs['Roughness'].default_value=.8
        if em: t.links.new(g.outputs[0],bs.inputs['Emission Color']); bs.inputs['Emission Strength'].default_value=em
        return a
    base=mat('b'); bri=mat('e',3)
    if os.environ.get('CHOQUES'):
        q=mod('_ch')
        for n,mt in I:
            for sh,c,sz,rz in COL.get(n,[]): X=mt@M.Translation(c)@M.Rotation(rz,4,'Z'); (q.cyl((0,0,0),sz[0]/2,sz[2],'#FF4040',12,m=X) if sh=='cyl' else q.box((0,0,0),sz,'#40A0FF' if sz[2]<2 else '#FF9040',0,m=X))
        I[:]=[('_ch',M())]
    for n,mt in I:
        if n not in D:
            q=Ms[n]; bmesh.ops.triangulate(q.bm,faces=[f for f in q.bm.faces if len(f.verts)>4]); me=bpy.data.meshes.new(n); sm=[bool(f[q.sm]) for f in q.bm.faces]; q.bm.to_mesh(me); me.polygons.foreach_set('use_smooth',sm); me.set_sharp_from_angle(angle=rad(50)); me.materials.append(bri if n in NEON else base); D[n]=me
        o=bpy.data.objects.new(n,D[n]); o.matrix_world=mt; S.collection.objects.link(o)
    l=bpy.data.lights.new('sol','SUN'); l.energy=FOTOLUZ['fuerza']; l.color=lin(hx(FOTOLUZ['sol'])); o=bpy.data.objects.new('sol',l); o.rotation_euler=(rad(48),rad(-14),rad(-40)); S.collection.objects.link(o)
    for t,_,mt in MARCAS:
        if t=='Luz': l=bpy.data.lights.new('p','POINT'); l.energy=5200; l.color=lin(hx('#FFD08A')); l.shadow_soft_size=1; l.use_shadow=False; o=bpy.data.objects.new('p',l); o.matrix_world=mt; S.collection.objects.link(o)
    W=bpy.data.worlds.new('w'); S.world=W; W.use_nodes=True; bg=next(x for x in W.node_tree.nodes if x.type=='BACKGROUND'); bg.inputs[0].default_value=(*lin(hx(FOTOLUZ['cielo'])),1); bg.inputs[1].default_value=FOTOLUZ['ambiente']
    mo=[i.identifier for i in S.render.bl_rna.properties['engine'].enum_items]; S.render.engine=next(x for x in('BLENDER_EEVEE','BLENDER_EEVEE_NEXT') if x in mo); S.eevee.taa_render_samples=12
    S.view_settings.view_transform='Standard'; S.render.resolution_x=1400; S.render.resolution_y=788; S.render.image_settings.file_format='JPEG'
    for n,cam,mira,le in fotos:
        if FOTO!='todas' and n not in FOTO.split(','): continue
        c=bpy.data.cameras.new('c'); c.lens=le; c.clip_end=3000; o=bpy.data.objects.new('c',c); o.location=cam; o.rotation_euler=(V(mira)-V(cam)).to_track_quat('-Z','Y').to_euler(); S.collection.objects.link(o); S.camera=o; S.render.filepath=os.path.abspath(f'foto_{n}.jpg'); bpy.ops.render.render(write_still=True); print('foto',n,round(time.time()-t0,1),flush=True)
