# Mapa "Ciudad invadida": rotonda con un zombie gigante, cuatro manzanas con locales y azoteas, un tren
# elevado que da la vuelta y cuatro barrios (cochera, obra, parque, autolavado). 1 unidad = 1 stud, Z arriba.
# Usa las herramientas de ../plaza (kit.py y mesh.py). Cómo correrlo: modelar.sh.
import sys,os,json,time,glob
AQUI=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,os.path.join(AQUI,'../plaza'))
from kit import *; import kit,mesh
from mathutils import noise
from math import sin,cos,pi,radians as rad,degrees as deg,hypot,atan2
t0=time.time(); bpy.ops.wm.read_factory_settings(use_empty=True); R=random.Random(11)
RAPIDO=bool(os.environ.get('RAPIDO'))
P=dict(crema='#F3DDB4',arena='#E6C491',coral='#F0866A',borde='#FFF4DC',pasto='#6FCF4B',pasto2='#5DBE42',tierra='#A8754A',tierra2='#8A5A3C',blanco='#FFF8EC',cielo='#7FD0FF',vid='#5BB9EA',vid2='#BFEBFF',marino='#35406E',asf='#6E7596',asf2='#5D6485',zom='#82DB55',zom2='#5FB83F',una='#F5EFC4',mor='#7B4FD8',mor2='#5D37B0',amar='#FFC93C',rojo='#FF5D5D',teal='#25C2B0',madera='#C98A54',madera2='#A86C3E',gris='#A9AFC6',gris2='#7F86A3',limo='#B4FF3C',rosa='#FF8AC4',nar='#FF8A2E')
Ms={}; I=[]; COL={}; MARCAS=[]; PUERTAS=[]; MOVILES=[]
SINAO.update({'Nube','Lejos','Focos','Grietas','GloboA','Ventanas','Letras'})
SAL=os.path.join(RAIZ,'build/ciudad'); os.makedirs(SAL+'/mallas',exist_ok=True); os.chdir(SAL)
def mod(n): Ms[n]=Mod(n); return Ms[n]
def pon(n,x=0,y=0,z=0,rz=0,s=1): I.append((n,M.Translation((x,y,z))@M.Rotation(rz,4,'Z')@M.Scale(s,4)))
def pol(n,r,d,rz=None,z=.1,s=1): a=rad(d); pon(n,r*cos(a),r*sin(a),z,a-pi/2 if rz is None else rad(rz),s)
def TP(d,r,z=0): a=rad(d); return M.Translation((r*cos(a),r*sin(a),z))@M.Rotation(a-pi/2,4,'Z')   # +Y hacia afuera, -Y mira a la rotonda
def tr(x,y,z=0,rz=0): return M.Translation((x,y,z))@M.Rotation(rz,4,'Z')
FR=M.Rotation(pi/2,4,'X')      # pone un dibujo XY de pie, mirando a -Y
def marca(t,d,T,p=(0,0,0)): MARCAS.append((t,str(d),T@M.Translation(p)))
def cara(m,pts,col,mt=None,fn=None):
    b=bmesh.new(); f=b.faces.new([b.verts.new(p) for p in pts]); f.normal_update(); return m.add(b,mt or M(),col,fn=fn)
def copia(dst,src,mt,fn=None):
    b=bmesh.new(); vs=[b.verts.new(v.co) for v in src.bm.verts]; src.bm.verts.index_update(); cs=[]
    for f in src.bm.faces:
        try: b.faces.new([vs[v.index] for v in f.verts]); cs.append((V(f[src.col]),f[src.sm]))
        except ValueError: pass
    n0=len(dst.bm.faces); dst.add(b,mt,(1,1,1)); dst.bm.faces.ensure_lookup_table()
    for i,(c,s) in enumerate(cs): dst.bm.faces[n0+i][dst.col]=c; dst.bm.faces[n0+i][dst.sm]=s
VEN=mod('Ventanas'); LET=mod('Letras'); PLA=mod('Placas')
class Zona:
    "un modelo único con sus choques; todo en coordenadas propias"
    def __init__(s,n,T=None): s.m=mod(n); s.T=T or M(); s.n=n; s.c=COL.setdefault(n,[]); I.append((n,s.T))
    def box(s,c,size,col,bev=.15,ch=False,rz=0,**k):
        s.m.box(c,size,col,bev,rot=(0,0,rz),**k)
        if ch: s.c.append(('box',c,size,rz))
    def cyl(s,c,r,h,col,n=20,ch=False,**k):
        s.m.cyl(c,r,h,col,n,**k)
        if ch: rr=max(r,k.get('r2') or 0); s.c.append(('cyl',c,(2*rr,2*rr,h),0))
    def sol(s,f,c,size,rz=0): s.c.append((f,c,size,rz))
    def escalera(s,x,y,z0,ang,H,w=8,run=1.7,c1=None,c2=None,lado=None):
        n=round(H); d=V((cos(ang),sin(ang))); lado=lado or P['marino']
        for i in range(n):
            c=(x+d.x*run*(i+.5),y+d.y*run*(i+.5),z0+i+.5); s.box(c,(run+.12,w,1),(c1 or P['borde']) if i%2 else (c2 or P['crema']),0,True,ang)
        L=hypot(n*run,n); an=atan2(1,run)
        for q in(-1,1):
            mt=tr(x,y,z0,ang)@M.Translation((n*run/2,q*(w/2+.2),n/2-.1))@M.Rotation(-an,4,'Y'); s.m.box((0,0,0),(L+.6,.6,2),lado,.15,m=mt); s.m.box((0,0,3.6),(L-1,.45,.5),P['amar'],.1,m=mt)
            for u in(-.42,-.14,.14,.42): s.m.box((u*L,0,2.2),(.4,.4,3),lado,0,m=mt)
        k=int(n/7)
        for q in range(1,k+1):
            u=q/(k+.4)*n*run; zz=z0+u/run-1; s.cyl((x+d.x*u,y+d.y*u,zz/2),.7,zz,lado,10)
def texto(m,txt,size,h,col,mt,borde=None):
    "letras 3D con menos caras: curva de 2 pasos y sin tapa de atrás"
    cu=bpy.data.curves.new('x','FONT'); cu.body=txt; cu.font=bpy.data.fonts.load(os.path.join(RAIZ,'modelos-3d/plaza/fredoka.ttf'),check_existing=True); cu.size=size; cu.align_x='CENTER'; cu.align_y='CENTER'; cu.extrude=h/2; cu.resolution_u=2 if size>4.5 else 1
    for c,off,dz in(((borde,size*.055,-h*.45),) if borde else ())+((col,0,0),):
        cu.offset=off; o=bpy.data.objects.new('x',cu); bpy.context.collection.objects.link(o); d=bpy.context.evaluated_depsgraph_get(); me=bpy.data.meshes.new_from_object(o.evaluated_get(d)); b=bmesh.new(); b.from_mesh(me); bpy.data.objects.remove(o); bpy.data.meshes.remove(me)
        bmesh.ops.remove_doubles(b,verts=b.verts[:],dist=size*.02); b.normal_update(); bmesh.ops.delete(b,geom=[f for f in b.faces if f.normal.z<-.9],context='FACES'); m.add(b,mt@M.Translation((0,0,dz)),c)
def cartel(T,txt,size,fondo=None,letra=None,borde=None,ancho=None,alto=None,g=1.0):
    w=ancho or len(txt)*size*.66+size*1.1; h=alto or size*1.5
    PLA.box((0,0,0),(w,g,h),fondo or P['marino'],min(.5,h*.16),m=T); texto(LET,txt,size,.4,letra or P['blanco'],T@M.Translation((0,-g/2-.2,-size*.02))@FR,borde=borde)
def vent(m,mt,T,s,z,w,h,marco,flor=False,barras=True,abierta=False):
    X=T@mt
    if abierta: [m.box((s+q*(w/2+.2),.5,z),(.5,1.7,h+.9),marco,0,m=mt) for q in(-1,1)]; [m.box((s,.5,z+q*(h/2+.2)),(w,1.7,.5),marco,0,m=mt) for q in(-1,1)]
    else: m.box((s,-.12,z),(w+.9,.6,h+.9),marco,0,m=mt); cara(VEN,[(s-w/2,-.44,z-h/2),(s+w/2,-.44,z-h/2),(s+w/2,-.44,z+h/2),(s-w/2,-.44,z+h/2)],P['vid'],X)
    for a0,a1 in(((.12,.17),(.21,.23)) if abierta else ()): cara(VEN,[(s+w*(a0-.45),-.3,z-h*.45),(s+w*(a1-.45),-.3,z-h*.45),(s+w*(a1-.05),-.3,z+h*.45),(s+w*(a0-.05),-.3,z+h*.45)],P['vid2'],X)
    if not abierta: cara(VEN,[(s-w*.4,-.48,z-h*.45),(s-w*.12,-.48,z-h*.45),(s+w*.3,-.48,z+h*.45),(s+w*.02,-.48,z+h*.45)],P['vid2'],X)
    if barras: m.box((s,-.45,z),(.3,.2,h),marco,0,m=mt); m.box((s,-.45,z+h*.1),(w,.2,.3),marco,0,m=mt)
    m.box((s,-.6,z-h/2-.5),(w+1.5,1.3,.5),P['blanco'],0,m=mt)
    if flor:
        m.box((s,-1.2,z-h/2+.15),(w+.4,1.1,.95),P['madera'],0,m=mt)
        for q in range(4): m.ball((s-w/2+.5+q*(w-1)/3,-1.3,z-h/2+.95),.7,P['pasto2'],1,m=mt); m.ball((s-w/2+.5+q*(w-1)/3,-1.75,z-h/2+1.3),.36,R.choice([P['rojo'],P['amar'],P['rosa'],P['blanco']]),1,m=mt)
def toldo(m,mt,s,z,w,c1,c2,pr=4.2):
    n=max(4,round(w/2.6)); d=w/n
    for i in range(n):
        c=c1 if i%2 else c2; xx=s-w/2+d*(i+.5); h_=pr*.56*.435; [cara(m,[(xx-d/2,-pr/2-.2-pr*.504,z-h_+e_),(xx+d/2,-pr/2-.2-pr*.504,z-h_+e_),(xx+d/2,-pr/2-.2+pr*.504,z+h_+e_),(xx-d/2,-pr/2-.2+pr*.504,z+h_+e_)][::o_],c,mt) for e_,o_ in((.15,1),(-.15,-1))]
        cara(m,[(xx-d/2,-pr-.18,z-.7),(xx-d/2,-pr-.18,z-1.6),(xx-d*.3,-pr-.18,z-2.1),(xx,-pr-.18,z-2.35),(xx+d*.3,-pr-.18,z-2.1),(xx+d/2,-pr-.18,z-1.6),(xx+d/2,-pr-.18,z-.7)],c,mt)
VZ0,VZ1=2.8,9.2   # alto de las vitrinas
def muro(Z,mt,L,h,t,col,puertas,marco,z0=0,zoc=None,vitrinas=()):
    "pared de largo L centrada, cara de afuera en y=0 hacia -Y; puertas: (s,ancho,alto); vitrinas: (s,ancho), se ve por el hueco pero no se pasa"
    ps=sorted(puertas); s=-L/2; a=atan2(mt[1][0],mt[0][0])
    def pz(x0,x1,b,tt):
        if x1-x0<.05 or tt-b<.05: return
        c=((x0+x1)/2,t/2,(b+tt)/2); sz=(x1-x0,t,tt-b); ve=[(x,w) for x,w in vitrinas if x0<x-w/2 and x+w/2<x1]
        for a0,a1,b0,b1 in([(x0,x1,b,VZ0),(x0,x1,VZ1,tt)]+[(p,q,VZ0,VZ1) for p,q in zip([x0]+[x+w/2 for x,w in ve],[x-w/2 for x,w in ve]+[x1])] if ve else [(x0,x1,b,tt)]): Z.m.box(((a0+a1)/2,t/2,(b0+b1)/2),(a1-a0,t,b1-b0),col,0,m=mt)
        Z.c.append(('box',tuple(mt@V(c)),sz,a))
        if zoc and b==z0: Z.m.box((c[0],-.12,z0+1),(sz[0],.5,2),zoc,.1,m=mt)
    for (x,w,hh) in ps:
        pz(s,x-w/2,z0,z0+h); pz(x-w/2,x+w/2,z0+hh,z0+h); s=x+w/2
        for q in(-1,1): Z.m.box((x+q*(w/2+.1),t/2,z0+hh/2),(1,t+1,hh+.4),marco,.15,m=mt)
        Z.m.box((x,t/2,z0+hh+.3),(w+2.2,t+1.3,1.1),marco,.2,m=mt)
    pz(s,L/2,z0,z0+h)
def lados(w,d): # frente, derecha(+X), atrás, izquierda(-X)
    return dict(f=(tr(0,-d/2),w,1),d=(tr(w/2,0,0,pi/2),d,1),a=(tr(0,d/2,0,pi),w,-1),i=(tr(-w/2,0,0,-pi/2),d,-1))
def nave(n,T,w,d,h,col,marco,techo,puertas,huecos,piso=('#FFFFFF','#F2C9A0'),vitrinas=()):
    "local atravesable con azotea; puertas y huecos del barandal por lado, en la coordenada propia x o y"
    Z=Zona(n,T); LD=lados(w,d)
    for k,(mt,L,sg) in LD.items():
        muro(Z,mt,L,h-1.2,1.2,col,[(sg*s,a,hh) for s,a,hh in puertas.get(k,[])],marco,zoc=P['marino'],vitrinas=vitrinas if k=='f' else ())
        hs=sorted((sg*s,a) for s,a in huecos.get(k,[])); s=-L/2; an=atan2(mt[1][0],mt[0][0])
        for x,a in hs+[(L/2,0)]:
            x1=x-a/2 if a else L/2
            if x1-s>.3: c=((s+x1)/2,.6,h+.9); Z.m.box(c,(x1-s,1.5,1.8),techo,.3,m=mt); Z.c.append(('box',tuple(mt@V(c)),(x1-s,1.5,1.8),an))
            s=x+a/2
        Z.m.box((0,.2,h-.9),(L+1.6,1.6,1.3),marco,.3,m=mt)
    Z.box((0,0,h-.6),(w-.4,d-.4,1.2),techo,0,True)
    k=6; nx,ny=round(w/k),round(d/k)
    for i in range(nx):
        for j in range(ny):
            x,y=-w/2+w*(i+.5)/nx,-d/2+d*(j+.5)/ny; a,b=w/nx/2-.08,d/ny/2-.08
            cara(Z.m,[(x-a,y-b,.17),(x+a,y-b,.17),(x+a,y+b,.17),(x-a,y+b,.17)],piso[(i+j)%2]); cara(Z.m,[(x-a,y-b,h+.05),(x+a,y-b,h+.05),(x+a,y+b,h+.05),(x-a,y+b,h+.05)],mix(hx('#E9DDC8'),hx('#D9CBB4'),R.random()))
    for sx in(-1,1):
        for sy in(-1,1): Z.m.box((sx*(w/2-.6),sy*(d/2-.6),h/2),(2.4,2.4,h),marco,.3)
    Z.LD=LD; return Z
# ============================================================ trazo
HS,RC=200,84    # medio lado y radio de esquina del contorno
RB=81           # centro de las manzanas
def rout(a,h=HS):
    c,s=abs(cos(a)),abs(sin(a)); lo,hi=h*.9,h*1.5
    for _ in range(30):
        r=(lo+hi)/2; x,y=r*c-(h-RC),r*s-(h-RC); d=(hypot(max(x,0),max(y,0))+min(max(x,y),0))-RC
        if d>0: hi=r
        else: lo=r
    return lo
def ave(k,r): return rad(265+90*k+10*(r-58)/48)       # eje de la avenida k (0 sur, 1 este, 2 norte, 3 oeste)
su=mod('Calles')
RR=[30,38,45,52,58.5,70,82,94,105.5,112,118,124,131]; N=96
for i in range(N):
    for r0,r1 in zip(RR,RR[1:]):
        a0,a1=2*pi*i/N,2*pi*(i+1)/N; am=(a0+a1)/2; rm=(r0+r1)/2
        if 58<rm<105 and all(abs((am-ave(k,rm)+pi)%(2*pi)-pi)*rm>19 for k in range(4)): continue
        cara(su,[(r0*cos(a0),r0*sin(a0),-.1),(r1*cos(a0),r1*sin(a0),-.1),(r1*cos(a1),r1*sin(a1),-.1),(r0*cos(a1),r0*sin(a1),-.1)],esc(hx(P['asf']),.97+R.random()*.05))
def raya(p,q,w,c=P['blanco'],z=-.02):
    p,q=V(p),V(q); d=(q-p).normalized(); n=V((-d.y,d.x))*w/2; cara(su,[(*(p-n),z),(*(q-n),z),(*(q+n),z),(*(p+n),z)],c)
pp=lambda r,a:(r*cos(a),r*sin(a))
for i in range(0,56,2): raya(pp(45,2*pi*i/56),pp(45,2*pi*(i+1)/56),.7,P['amar'])
for r_ in(112,124):
    for i in range(0,130,2): raya(pp(r_,2*pi*i/130),pp(r_,2*pi*(i+1)/130),.6,P['blanco'])
for k in range(4):
    for i in range(5):
        r_=65+i*7.6; raya(pp(r_,ave(k,r_)),pp(r_+4,ave(k,r_+4)),.7,P['amar'])
    for r_ in(60.5,103.5):
        for q in range(-4,5): a=ave(k,r_)+q*2.7/r_; raya(pp(r_-3,a),pp(r_+3,a),1.5)
for d in(45,135,225,315):
    for q in range(-3,4): a=rad(d)+q*2.7/45; raya(pp(33.5,a),pp(57,a),1.5)
ac=mod('Aceras')
def losas(m,F,nv,largo,col,gap=.1,z=.12,junta='#C2A67E',nb=20):
    "F(u,v)->(x,y); u alrededor, v hacia afuera. Placa de fondo y losas encima"
    for i in range(nb):
        for j in range(4): cara(m,[(*F((i+a)/nb,(j+b)/4),z-.06) for a,b in((0,0),(0,1),(1,1),(1,0))],junta)
    for j in range(nv):
        v0,v1=j/nv,(j+1)/nv; vm=(v0+v1)/2; L=sum((V(F((i+1)/8,vm))-V(F(i/8,vm))).length for i in range(8)); n=max(2,round(L/largo)); off=.5 if j%2 else 0; dv=gap/max(1,(V(F(.5,v1))-V(F(.5,v0))).length)/1
        for i in range(-1,n):
            u0,u1=max(0,(i+off)/n),min(1,(i+1+off)/n)
            if u1-u0<.02/n: continue
            g=gap/L; c=F((u0+u1)/2,vm); cc=col(c[0],c[1],j)
            if cc is None: continue
            cara(m,[(*F(a,b),z) for a,b in((u0+g,v0+dv*(v1-v0)),(u0+g,v1-dv*(v1-v0)),(u1-g,v1-dv*(v1-v0)),(u1-g,v0+dv*(v1-v0)))],esc(cc,.96+R.random()*.07))
def cordon(m,pts,w=1.0,h=.34,c=P['borde']):
    n=len(pts); pts=[V(p) for p in pts]; inn=[]
    for i in range(n):
        d=(pts[(i+1)%n]-pts[i-1]).normalized(); inn.append(pts[i]+V((-d.y,d.x))*w)
    for i in range(n):
        j=(i+1)%n; cara(m,[(*pts[i],h),(*pts[j],h),(*inn[j],h),(*inn[i],h)],c); cara(m,[(*pts[i],-.12),(*pts[j],-.12),(*pts[j],h),(*pts[i],h)],esc(hx(c),.93))
        cara(m,[(*inn[i],h),(*inn[j],h),(*inn[j],.1),(*inn[i],.1)],esc(hx(c),.93))
def tono(a,b): return lambda x,y,j:mix(hx(a),hx(b),R.random()*.8)
TON=[('#F7D9C4','#EFC3A6'),('#D8E6F2','#BFD3E6'),('#E9E0F6','#D3C4EC'),('#FBE6B8','#F0D090')]
for k in range(4):  # manzanas (k: sureste, noreste, noroeste, suroeste)
    aL=lambda r:ave(k,r)+(13.2)/r; aR=lambda r:ave(k+1,r)-(13.2)/r
    r0,r1=58,106; F=lambda u,v:pp(r0+(r1-r0)*v,aL(r0+(r1-r0)*v)*(1-u)+aR(r0+(r1-r0)*v)*u)
    losas(ac,F,7,7.4,tono(*TON[k]))
    B=[F(0,1-v/8) for v in range(8)]+[F(u/16,0) for u in range(16)]+[F(1,v/8) for v in range(8)]+[F(1-u/20,1) for u in range(20)]
    cordon(ac,B)
def zcol(x,y,j):
    d=deg(atan2(y,x))%360; q=int(d//90); a=TON[(q+1)%4]; b=TON[(q+(2 if d%90>45 else 0))%4]; t=max(0,1-min(d%90,90-d%90)/9)*.5; c1=mix(hx(a[0]),hx(a[1]),R.random()*.8); return mix(c1,mix(hx(b[0]),hx(b[1]),.4),t)
losas(ac,lambda u,v:pp(130+(rout(2*pi*u)-129.5)*v,2*pi*u),10,8.6,zcol,nb=96)
cordon(ac,[pp(130,-2*pi*i/96) for i in range(96)][::-1])
# isla central
def islac(x,y,j): return hx(P['coral']) if j in(2,5) else mix(hx(P['crema']),hx(P['arena']),R.random()*.8)
losas(ac,lambda u,v:pp(12+20*v,2*pi*u),6,6.6,islac,nb=40); cordon(ac,[pp(32,2*pi*i/72) for i in range(72)])
COL['Calles']=[('box',(0,0,-2),(450,450,4),0)]
# ---- manchas de piso de los barrios
def mancha(m,cx,cy,rx,ry,col,mt=None,h=.24,giro=0,on=.08,n=40,z=0,var=.04):
    pts=[((rx*(1+on*sin(3*a+cx)+on*.7*sin(5*a+cy)))*cos(a),(ry*(1+on*sin(3*a+cx)+on*.7*sin(5*a+cy)))*sin(a)) for a in(2*pi*i/n for i in range(n))]
    m.ext(pts,h,col,(mt or M())@tr(cx,cy,z,giro),bev=min(.12,h*.5))
# ============================================================ zombie gigante de la rotonda
def capsulas(L,vox,suav,ratio=.4):
    b=bmesh.new()
    for p,q,r1,r2 in L:
        p,q=V(p),V(q); d=q-p; n=max(2,int(d.length/(min(r1,r2)*.35))+1)
        for i in range(n+1):
            t=i/n; tmp=bmesh.new(); bmesh.ops.create_icosphere(tmp,subdivisions=2,radius=r1+(r2-r1)*t); me=bpy.data.meshes.new('q'); tmp.transform(M.Translation(p+d*t)); tmp.to_mesh(me); tmp.free(); b.from_mesh(me); bpy.data.meshes.remove(me)
    me=bpy.data.meshes.new('h'); b.to_mesh(me); b.free(); o=bpy.data.objects.new('h',me); bpy.context.collection.objects.link(o)
    m=o.modifiers.new('r','REMESH'); m.mode='VOXEL'; m.voxel_size=vox; m=o.modifiers.new('s','SMOOTH'); m.factor=.5; m.iterations=suav; m=o.modifiers.new('d','DECIMATE'); m.ratio=ratio
    d=bpy.context.evaluated_depsgraph_get(); me=bpy.data.meshes.new_from_object(o.evaluated_get(d)); b=bmesh.new(); b.from_mesh(me); bpy.data.objects.remove(o); return b
def bus(m,mt,c1='#25C2B0'):
    m.box((0,0,5.6),(27,9,8.6),c1,1.1,seg=2,m=mt); m.box((0,0,4),(27.2,9.2,1),P['blanco'],.2,m=mt); m.box((0,0,10),(22,6.4,.9),P['blanco'],.35,m=mt)
    for sy in(-1,1):
        for q in range(5): m.box((-9.6+q*4.6,sy*4.5,7),(3.9,.3,3.4),P['vid2'],.1,m=mt)
        for sx in(-1,1): m.cyl((sx*8.2,sy*3.9,1.7),1.9,1.5,'#3A3F55',16,rot=(pi/2,0,0),bev=.2,m=mt); m.cyl((sx*8.2,sy*4.7,1.7),.9,.3,P['blanco'],12,rot=(pi/2,0,0),m=mt)
    for sx in(-1,1):
        m.box((sx*13.5,0,7),(.3,7.4,3.6),P['vid2'],.1,m=mt)
        for sy in(-1,1): m.ball((sx*13.4,sy*3.2,3.4),.7,P['amar'],1,m=mt)
zo=Zona('Zombie'); z=zo.m
L=[((0,2,-6),(0,2,15),12.5,11.5),((-8,2,15),(8,2,15),8.5,8.5),((-4.5,-1,31),(4.5,-1,31),12.6,12.6),((-3.5,-3,25),(3.5,-3,25),10,10),((-17,1,31),(-15,1,31),3.2,3.2),((15,1,31),(17,1,31),3.2,3.2),((0,-13,28.6),(0,-14.4,28.4),2.8,2.6),
   ((11,2,16),(23,1,21),6.2,5.4),((23,1,21),(27,-1,42),5.4,4.8),((27,-1,42),(27,-1,48),5.6,6.2),
   ((-11,2,16),(-22,-5,13),6.2,5.4),((-22,-5,13),(-21,-17,5),5.4,4.8),((-21,-17,4),(-20.5,-19,3.4),5.4,5)]
for x in(-25,-21.4,-17.8): L+=[((x*.99,-20,3),(x*1.02,-25.6,1.6),2.3,1.9)]
L+=[((-16.5,-16,3.4),(-13.4,-19.5,1.7),2.2,1.8)]
for x in(21.6,25.4,29.2): L+=[((x,-3.6,48),(x-.6,-7.4,55),2.4,2.2),((x-.6,-7.4,55),(x-.8,-6.4,59.5),2.2,1.9)]
L+=[((29,3.4,48),(29,6.6,56),2.6,2.2)]
def piel(f,c):
    p=f.calc_center_median(); a=atan2(p.y-2,p.x); zz=abs(((a*deg(1)/18)%2)-1)
    if hypot(p.x,p.y-2)<(20 if p.z>9 else 15.5) and p.z<11.5+4*zz and p.x>-19: return V(esc(hx(P['mor']),.9+.12*(int(deg(a)//15)%2)))
    n=.5+.5*noise.noise(p*.11); k=mix(hx(P['zom2']),hx(P['zom']),min(1,.3+p.z/60+.35*n))
    if noise.noise(p*.17+V((9,3,1)))>.44: k=mix(k,hx('#4C9E3C'),.7)
    return V(k)
z.add(capsulas(L,.95,7,.3),M(),P['zom'],True,fn=piel)
for sx,r_ in((-1,5.6),(1,4.6)):
    z.ball((sx*6.2,-10.6,34.4),r_,'#FFFFFF',3,(1,.8,1.05)); z.ball((sx*6.0-.3,-10.6-r_*.72,34),r_*.4,'#2B2B3F',2,(1,.45,1)); z.ball((sx*6.0+.6,-10.8-r_*.86,35.2),r_*.13,'#FFFFFF',1)
    z.box((sx*6.4,-13.2,41.2 if sx<0 else 40),(9,2,1.8),'#35702F',.5,(0,sx*.28,0),seg=2)
z.ball((0,-12.0,21.6),6.6,'#4A2140',3,(1.15,.28,.62)); z.ball((1.5,-13.2,19.6),3.2,'#FF7FA6',2,(1.1,.35,.6))
for x,w,h_ in((-3.6,2.5,2.6),(-.6,2.2,2.0),(3.6,2.6,3)): z.box((x,-13.9,24.7-h_/2+.2),(w,1.1,h_),P['una'],.3,(0,x*.02,0),seg=2)
z.tubo([(8,-12.4,28),(13,-8.6,24)],.35,'#2F5A2C',6)
for q in range(4): t=q/3; z.box((8.6+4*t,-12.4+3.0*t,27.6-3.2*t),(.5,1,2.2),'#2F5A2C',.1,(0,.7,.5))
for x in(-25.5,-21.9,-18.2): z.ball((x*1.02,-27,2.4),1.15,P['una'],2,(.95,.9,.5))
for x in(21.6,25.4,29.2): z.ball((x-.8,-8.0,60),1.25,P['una'],2,(.9,.55,1.1))
H=M.Translation((1,-1,42.6))@Euler((.04,.13,0)).to_matrix().to_4x4()   # sombrero: un cono de obra
z.box((0,0,0),(21,21,1.8),'#FF7A2E',.7,seg=2,m=H); z.cyl((0,0,11.5),7.6,21.5,'#FF7A2E',28,r2=1.5,m=H); z.cyl((0,0,8.2),6.35,3.6,P['blanco'],28,r2=5.3,m=H); z.cyl((0,0,15.4),4.25,3,P['blanco'],28,r2=3.4,m=H); z.ball((0,0,22),1.6,'#FF7A2E',2,m=H)
bus(z,M.Translation((25.6,-1.4,53))@Euler((.1,-.16,.12)).to_matrix().to_4x4())
zo.sol('cyl',(0,1,21),(27,27,42)); zo.sol('cyl',(-21,-19,3.6),(14,14,7.2))
for i in range(26):
    a=2*pi*i/26+R.random()*.1; rr=12.6+R.random()*1.8; z.ball((rr*cos(a),1+rr*sin(a),.1+R.random()*.7),2.0+R.random()*1.2,mix(hx(P['tierra']),hx(P['tierra2']),R.random()),1,(1,1,.75),.5,rot=(R.random()*3,0,a),smooth=False)
for i in range(15):
    a=2*pi*i/15+.1; rr=15.4
    if 3.7<a<4.35: continue
    z.box((0,0,1.2+R.random()*.6),(4.6+R.random()*1.4,4.2,.8),mix(hx(P['crema']),hx(P['arena']),R.random()),.16,(R.uniform(-.2,.2),-R.uniform(.4,.7),0),m=tr(rr*cos(a),1+rr*sin(a),0,a))
zo.sol('cyl',(0,1,1),(33,33,2))
bb=mod('Baba')
def charco(x,y,rr,z=.14,mt=None):
    pts=[]
    for q in range(22): a=q*2*pi/22; k=rr*(1+.22*sin(3*a+x)+.13*sin(5*a+y)); pts.append((k*cos(a),k*sin(a)))
    mt=(mt or M())@M.Translation((x,y,z)); bb.ext(pts,.26,'#8BE63C',mt,bev=.12)
    for u,v,w in((.3,.05,.28),(-.35,.2,.17),(.05,-.45,.13)): bb.ball((rr*u,rr*v,.3),rr*w,'#C4FF7E',1,(1,1,.5),m=mt)
for x,y,rr in((17,-20,2.8),(24,10,3),(-10,-27,2.4),(-25,12,2.6),(3,-41,4.4),(-40,-15,3.6),(38,24,4),(-8,-74,3.4),(4,-96,4.2),(-4,-122,4.6),(82,3,4),(-84,-6,3.8),(6,88,3.6),(-60,-104,3.8),(140,30,4.4),(-146,-22,4.2),(20,-150,4),(-30,146,4)): charco(x,y,rr)
gr=mod('Grietas')
def grieta(x,y,a,n=5,w=.8,z=.2):
    p=V((x,y))
    for q in range(n):
        a2=a+R.uniform(-.55,.55); nx=p+V((cos(a2),sin(a2)))*R.uniform(2.6,4.4); d=V((-sin(a2),cos(a2))); w2=w*.7
        cara(gr,[(*(p-d*w),z),(*(nx-d*w2),z),(*(nx+d*w2),z),(*(p+d*w),z)],P['limo'])
        if q==2: b=a2+R.choice((-.9,.9)); m2=nx+V((cos(b),sin(b)))*3; cara(gr,[(*(nx-d*w2),z),(*m2,z),(*(nx+d*w2),z)] if (m2-nx).cross(d)>0 else [(*(nx+d*w2),z),(*m2,z),(*(nx-d*w2),z)],P['limo'])
        p,w=nx,w2
for i in range(12): a=2*pi*i/12+.15; grieta(16*cos(a),1+16*sin(a),a)
for x,y,a in((-2,-60,4.7),(8,-86,1.7),(0,-112,.3),(70,6,.2),(-70,8,3.2),(14,64,1.4),(120,60,.8),(-118,-50,3.6),(60,-118,5),(-50,120,2)): grieta(x,y,a,6,1.0,.2)
# ============================================================ manzanas
TC,TPZ,TD,TS,TM=TP(225,RB),TP(297,RB),TP(333.5,RB),TP(45,RB),TP(135,RB)
# ---- CINE
c=nave('Cine',TC,52,34,20,'#8E7BFF',P['blanco'],P['marino'],dict(f=[(-14,12,10),(14,12,10)],a=[(-18,12,10),(18,12,10)],i=[(6,11,10)],d=[(6,11,10)]),dict(i=[(4,14)],d=[(4,14)],a=[(-14,12),(12.5,9)]),('#5B4B9A','#6D5BB5'),[(0,11)])
LD=c.LD
muro(c,tr(0,-4),49.6,18.8,1,'#A897FF',[(-17,11,10),(17,11,10)],P['amar'])
for f in range(3):
    y=.6+f*4.6; c.sol('box',(0,y,1.6),(19,2.6,3.2))
    for q in range(6): x=-7.9+q*3.16; c.m.box((x,y,1.1),(2.8,2.6,1.5),P['rojo'],.4); c.m.box((x,y-1,2.5),(2.6,.8,3),esc(hx(P['rojo']),.9),0)
c.m.box((0,15.4,10),(23,.8,14),P['marino'],.3); cara(LET,[(-10.8,14.9,4),(10.8,14.9,4),(10.8,14.9,16),(-10.8,14.9,16)],'#DFF6FF',TC)
for x,r_ in((-4,2.2),(4,1.8)): LET.cyl((x,14.8,11.4),r_,.2,'#35406E',18,rot=(pi/2,0,0),m=TC); LET.cyl((x+.4,14.6,11.9),r_*.35,.2,'#FFFFFF',10,rot=(pi/2,0,0),m=TC)
LET.box((0,14.8,7),(8,.2,1.6),'#35406E',.05,m=TC); [LET.box((q*2.4-2.4,14.65,7.3),(1.2,.2,1),'#FFFFFF',0,m=TC) for q in range(3)]
c.box((0,-8.4,1.9),(14,3.4,3.8),P['rojo'],.4,True); c.box((0,-8.4,4),(15,4.2,.6),P['blanco'],.2)
for x in(-4.6,0,4.6): c.m.box((x,-8.4,5.2),(1.8,1.6,1.8),[P['rojo'],P['amar'],P['teal']][int(x>0)+int(x>=0)],0); [c.m.ball((x+R.uniform(-.6,.6),-8.4+R.uniform(-.5,.5),6.3),.6,'#FFF3B8',1) for _ in range(4)]
# marquesina
c.box((0,-20,12.4),(36,6.4,2.2),P['marino'],.5,seg=2); c.box((0,-20,11.1),(35,5.6,.5),P['amar'],.1)
for q in range(13): LET.ball((-16.8+q*2.8,-23.4,12.4),.62,'#FFE98A',1,m=TC)
cartel(TC@M.Translation((0,-17.8,25.4)),'CINE',8.6,P['rojo'],'#FFF3B8','#7A1F3A',34,11.5,1.6); c.sol('box',(0,-17.6,25),(34,1.8,12)); texto(LET,'CINE',7.6,.4,'#FFF3B8',TC@tr(0,-16.8,25.2,pi)@FR)
for q in range(12):
    for zz in(20.6,30.4): LET.ball((-15.4+q*2.8,-18.8,zz),.5,'#FFE98A',1,m=TC)
for sx in(-1,1): c.m.cyl((sx*11,-17.4,20.6),.6,3,P['marino'],10)
for zz in(14.6,17.4): LET.box((0,-17.25,zz),(47,.3,.5),'#FFE98A' if zz<15 else P['rosa'],0,m=TC)
for q in range(6): c.m.box((-20+q*8,-17.2,16),(5.4,.4,1.6),'#A897FF',0)
vent(c.m,LD['f'][0],TC,0,6,11,6.4,P['amar'],False,False,True)
for x in(-23,23): c.m.box((x,-17.3,6),(6.6,.5,8.4),P['amar'],.15); c.m.box((x,-17.6,6),(5.4,.3,7.2),P['teal'] if x<0 else P['nar'],.05); c.m.ball((x,-17.8,6.6),1.9,P['zom'],2,(1,.25,1.1)); [c.m.ball((x+q*.75,-18.25,7.1),.5,'#FFFFFF',1,(1,.4,1)) for q in(-1,1)]
PX,PY=-15,5   # palomitas gigantes en la azotea
for q in range(14):
    a=2*pi*q/14; c.m.box((PX+5.5*cos(a),PY+5.5*sin(a),26),(.6,2.75,12),P['rojo'] if q%2 else P['blanco'],0,(0,.12,a))
for q in range(26): a=q*2.4; rr=6.2*math.sqrt(q/26); c.m.ball((PX+rr*cos(a),PY+rr*sin(a),32.6+R.random()*1.4+(6-rr)*.5),1.9+R.random()*.6,R.choice(['#FFF3C4','#FFE79A','#FFFBEA']),1,ruido=.3)
c.sol('cyl',(PX,PY,27),(12.5,12.5,14))
for s_ in(-12,-4): vent(c.m,LD['d'][0],TC,s_,13.4,4.6,4.4,P['blanco'],True)
for s_ in(-14,-6,2,10): vent(c.m,LD['i'][0],TC,s_,14.6,4.6,4,P['blanco'],s_%4==2)
c.escalera(-9+27.5,21,0,pi,20,7) # llega a x=-15.5
# ---- PIZZERÍA
p_=nave('Pizzeria',TPZ,28,34,20,'#FFC65C','#FFF8EC','#E8604F',dict(f=[(0,13,10)],a=[(0,12,10)],d=[(4,12,10)],i=[(4,12,10)]),dict(i=[(4,14)],d=[(4,14)],a=[(0,11)]),('#FFFFFF','#F07B62'),[(-10.2,5),(10.2,5)])
LD=p_.LD; toldo(p_.m,LD['f'][0],0,12.8,27,P['rojo'],P['blanco'])
for sx in(-1,1): vent(p_.m,LD['f'][0],TPZ,sx*10.2,6,5,6.4,P['blanco'],True,False,True); vent(p_.m,LD['f'][0],TPZ,sx*9,16,5,3.4,P['blanco'],False)
cartel(TPZ@M.Translation((0,-18.4,22.6)),'PIZZA',5.4,'#C93B34','#FFF3B8','#7A1F2A',26,7.4,1.4); p_.sol('box',(0,-18,22.6),(26,1.6,7.4))
p_.box((8,9,3),(9,8,6),'#E07A55',.6,True); p_.m.ball((8,9,6),4.4,'#E89272',2,(1,.9,.7)); p_.m.cyl((8,9,12),1.2,8,'#C9603F',12); p_.m.ext([(3*cos(pi*i/8),3*sin(pi*i/8)) for i in range(9)],.3,'#5A2F2A',tr(8,5.1,2.2)@FR); cara(VEN,[(6,4.72,2.3),(10,4.72,2.3),(9.2,4.72,3.6),(8,4.72,4.5),(6.8,4.72,3.6)],'#FFB13B',TPZ)
for x,y in((-8.5,-9),(8.5,-9),(-8.5,10)):
    p_.cyl((x,y,2.6),2.5,.5,P['blanco'],18,bev=.12); p_.m.cyl((x,y,1.3),.5,2.4,P['marino'],10); p_.sol('cyl',(x,y,1.4),(5,5,2.8)); p_.m.cyl((x,y,3),1.7,.25,'#E8A33D',16); p_.m.cyl((x,y,3.14),1.4,.15,'#FFD95C',16)
    for q in range(4): p_.m.cyl((x+.8*cos(q*1.57),y+.8*sin(q*1.57),3.25),.28,.12,P['rojo'],8)
p_.m.cyl((0,-6,23),1,6,P['marino'],14); p_.m.cyl((0,-6,20.8),2.6,1.2,P['amar'],18,bev=.2); p_.sol('cyl',(0,-6,23),(3,3,6))
g=mod('PizzaGira'); g.cyl((0,0,0),8.4,1.5,'#E8A33D',36,rot=(pi/2,0,0),bev=.5); g.cyl((0,0,0),7.2,1.9,'#FFD95C',36,rot=(pi/2,0,0))
for sy in(-1,1):
    for q in range(9): a=q*2.4; rr=6*math.sqrt((q+.4)/9); g.cyl((rr*cos(a),sy*1.0,rr*sin(a)),1.15,.35,'#E5483F',14,rot=(pi/2,0,0),bev=.08)
    for q in range(7): a=q*2.1+1; rr=5.2*math.sqrt((q+.6)/7); g.ball((rr*cos(a),sy*1.0,rr*sin(a)),.5,P['pasto2'],1,(1.5,.4,.7),rot=(0,a,0))
    g.ball((-2.3,sy*1.2,2),1.35,'#FFFFFF',2,(1,.4,1)); g.ball((2.3,sy*1.2,2),1.35,'#FFFFFF',2,(1,.4,1)); [g.ball((x,sy*1.7,1.8),.6,'#2B2B3F',1,(1,.4,1)) for x in(-2.1,2.1)]
I.append(('PizzaGira',TPZ@M.Translation((0,-6,34)))); MOVILES.append(dict(n='PizzaGira',Kind='Spin',Speed=.9,nota='gira sobre su propio centro, eje vertical'))
for sx in(-1,1):
    for s_ in(-10,-3): vent(p_.m,LD['d' if sx>0 else 'i'][0],TPZ,s_ if sx>0 else -s_,14.6,4.4,4,P['blanco'],s_==-10)
# ---- DONAS
d_=nave('Donas',TD,26,34,20,'#FFA9CF','#FFFFFF','#C2447E',dict(f=[(0,12,10)],a=[(0,12,10)],d=[(4,12,10)],i=[(-6,10,10)]),dict(i=[(4,14)],d=[(4,14)],a=[(4,14)]),('#FFFFFF','#FFC2DC'),[(-9.5,4.6),(9.5,4.6)])
LD=d_.LD; toldo(d_.m,LD['f'][0],0,12.8,25,P['rosa'],P['blanco'])
for sx in(-1,1): vent(d_.m,LD['f'][0],TD,sx*9.5,6,4.6,6.4,P['blanco'],True,False,True)
def dona(m,mt,r=8,k=4.3,col='#FF6FB5'):
    def cc(f,c):
        p=mt.inverted()@f.calc_center_median(); a=atan2(p.z,p.x); return V(hx(col)) if p.y<.5+.9*sin(a*7) else V(hx('#E3A05C'))
    m.toro((0,0,0),r,k,'#E3A05C',40,14,m=mt,rot=(pi/2,0,0),fn=cc)
    for q in range(34):
        a=q*2.39996; b=-1.0-R.random()*1.15; rr=r+k*1.02*cos(b)*R.choice((-1,1)); m.box((rr*cos(a),-k*1.02*abs(sin(b)),rr*sin(a)),(.5,.45,1.7),R.choice([P['amar'],P['teal'],P['blanco'],P['cielo'],P['mor']]),0,(0,R.random()*3,0),m=mt)
DN=TD@M.Translation((0,-9,32.4)); dona(d_.m,M.Translation((0,-9,32.4)))
for sx in(-1,1): d_.m.ball((sx*4.2,-13.6,38.4),2.3,'#FFFFFF',2,(1,.6,1)); d_.m.ball((sx*4.0,-14.8,38.2),1.0,'#2B2B3F',2,(1,.5,1))
d_.m.box((0,-9,20.8),(12,8,1.8),'#C2447E',.5); d_.sol('box',(0,-9,32),(24.6,8,24)); cartel(TD@M.Translation((0,-18.3,16.2)),'DONAS',4.2,'#C2447E','#FFFFFF',None,20,5.4)
d_.box((-6.5,7,2),(4,14,4),P['blanco'],.4,True); d_.m.box((-6.5,7,4.2),(4.6,14.6,.5),P['rosa'],.15)
for q in range(4): d_.m.toro((-6.5,1.6+q*3.6,5),.8,.42,[P['rosa'],'#8A5A3C',P['cielo'],P['amar']][q],14,6)
d_.cyl((7,-9,1.3),2.2,2.6,P['teal'],18,True,bev=.4)
for s_ in(-11,10): vent(d_.m,LD['i'][0],TD,-s_,14.6,4.6,4,P['blanco'],True)
# ---- SÚPER
s_=nave('Super',TS,54,34,20,'#63C3FF','#FFFFFF','#2F7D5B',dict(f=[(-15,12,10),(15,12,10)],a=[(-19,12,10),(6,12,10)],d=[(4,11,10)],i=[(2,12,10)]),dict(i=[(4,14)],d=[(4,14)],a=[(20,12),(-22,9)]),('#FFFFFF','#CFE9F7'),[(0,13)])
LD=s_.LD; toldo(s_.m,LD['f'][0],0,12.8,53,'#3DB36B',P['blanco'])
for x in(-24,0,24): vent(s_.m,LD['f'][0],TS,x,6,4 if x else 13,6.4,P['blanco'],False,not x,not x)
cartel(TS@M.Translation((0,-18.3,23.2)),'SÚPER',6.8,'#2F7D5B','#FFFFFF','#1C4A36',34,9,1.4); s_.sol('box',(0,-18,23.2),(34,1.6,9))
for q,x in enumerate((-15.5,-5.2,5.2,15.5)):
    s_.box((x,3,2.9),(3.4,15,5.8),P['blanco'],.2,True); s_.m.box((x,3,6),(4,15.6,.5),[P['rojo'],P['amar'],P['teal'],P['nar']][q],.15)
    for sx in(-1,1):
        for zz in(1.3,3.6):
            s_.m.box((x+sx*2.1,3,zz-.7),(1.2,14.6,.25),P['gris'],0)
            for u in range(6):
                c_=R.choice([P['rojo'],P['amar'],P['teal'],P['nar'],P['mor'],P['rosa'],P['pasto2']]); y=-3.2+u*2.45
                if (u+q)%2: s_.m.box((x+sx*2.15,y,zz+.25),(1.1,1.6,1.6),c_,0)
                else: s_.m.ball((x+sx*2.15,y,zz+.2),.8,c_,1)
for x in(-6,6): s_.box((x,-11,1.7),(7,3,3.4),P['teal'],.3,True); s_.m.box((x,-11,3.5),(7.4,3.4,.4),P['blanco'],.1); s_.m.box((x+1.6,-11,4.6),(1.8,1.2,1.6),P['marino'],.2)
s_.box((-10,4,22),(15,13,4),P['madera'],.4,True); [s_.m.box((-10,4+q*6.7,21+u*1.7),(15.6,.5,1.1),P['madera2'],.1) for q in(-1,1) for u in(0,1)]
for x,y,z_,r_,co in((-13.6,1.4,26,4.2,P['rojo']),(-6.2,1.6,25.6,4,P['nar']),(-10,7.4,26,4.4,'#7DCB3F'),(-9.8,3,30,3.6,P['amar'])): s_.m.ball((x,y,z_),r_,co,3 if r_>4 else 2,(1,1,.94)); s_.m.cyl((x,y,z_+r_),.35,1.6,P['madera2'],7); s_.m.ball((x+1,y,z_+r_+.4),1.1,P['pasto2'],1,(1.3,.6,.35),rot=(0,-.5,0))
s_.sol('box',(-10,4,28),(14,12,9))
for z_ in(-11,-5,11): vent(s_.m,LD['i'][0],TS,-z_,14.6,4.6,4,P['blanco'],z_==-5); vent(s_.m,LD['d'][0],TS,z_,14.6,4.6,4,P['blanco'],z_==11)
s_.escalera(-22,21,0,0,20,7)  # llega a x=12
for n_,T_,W_,xs in(('Cine',TC,52,(-8,0,8)),('Pizzeria',TPZ,28,(-9.6,9.6)),('Donas',TD,26,(-9,9)),('Super',TS,54,(-9,-2.5,14))):   # ventanas de atrás
    for x_ in xs: vent(Ms[n_],tr(0,17,0,pi),T_,x_,14.8,4.6,4,P['blanco'])
for sx in(-1,1): vent(Ms['Pizzeria'],tr(0,17,0,pi),TPZ,sx*10,6,4.6,6,P['blanco']); vent(Ms['Donas'],tr(0,17,0,pi),TD,sx*9.4,6,4.2,6,P['blanco'])
# ---- MERCADO con torre del reloj
m_=Zona('Mercado',TM); W,D=54,30; mm=m_.m
m_.box((0,0,19.3),(W,D,1.4),P['borde'],.3,True)
for x in(-W/2+1.5,-17,-6,6,17,W/2-1.5):
    for y in(-D/2+1.5,D/2-1.5):
        m_.box((x,y,8.5),(3,3,17),'#F2A07B',.4,True); mm.box((x,y,.9),(3.8,3.8,1.8),P['borde'],.3); mm.box((x,y,16.6),(4,4,1.4),P['borde'],.3)
def arco(m,mt,x0,x1,z0,z1,y,t,col):
    r_=(x1-x0)/2; pts=[(x0,z1),(x0,z0)]+[((x0+x1)/2-r_*cos(pi*i/10),z0+min(r_,z1-z0-1)*sin(pi*i/10)) for i in range(1,10)]+[(x1,z0),(x1,z1)]
    for i in range(1,len(pts)-2):
        a,b=pts[i],pts[i+1]; cara(m,[(a[0],y-t/2,a[1]),(b[0],y-t/2,b[1]),(b[0],y-t/2,z1),(a[0],y-t/2,z1)],col,mt); cara(m,[(b[0],y+t/2,b[1]),(a[0],y+t/2,a[1]),(a[0],y+t/2,z1),(b[0],y+t/2,z1)],col,mt); cara(m,[(a[0],y-t/2,a[1]),(a[0],y+t/2,a[1]),(b[0],y+t/2,b[1]),(b[0],y-t/2,b[1])],esc(hx(col),.9),mt)
XS=[-W/2+3,-18.5,-15.5,-7.5,-4.5,4.5,7.5,15.5,18.5,W/2-3]
for y in(-D/2+1.5,D/2-1.5):
    for a,b in zip(XS[::2],XS[1::2]): arco(mm,M(),a,b,12,18.7,y,2,'#F7B592')
for sx in(-1,1): arco(mm,tr(0,0,0,pi/2),-D/2+3,D/2-3,10,18.7,sx*(W/2-1.5),2,'#F7B592')
HU=dict(f=[],a=[(14,13)],d=[(4,14)],i=[(4,14)])
for k,(mt,L_,sg) in lados(W,D).items():
    s0=-L_/2
    for x,a in sorted((sg*x,a) for x,a in HU[k])+[(L_/2,0)]:
        x1=x-a/2 if a else L_/2; q=((s0+x1)/2,.6,20.9); mm.box(q,(x1-s0,1.4,1.8),'#E8604F',.3,m=mt); m_.c.append(('box',tuple(mt@V(q)),(x1-s0,1.4,1.8),atan2(mt[1][0],mt[0][0]))); s0=x+a/2
for i in range(9):
    for j in range(5): x,y=-24+i*6,-12+j*6; cara(mm,[(x-2.92,y-2.92,20.06),(x+2.92,y-2.92,20.06),(x+2.92,y+2.92,20.06),(x-2.92,y+2.92,20.06)],mix(hx('#F6E3C4'),hx('#E6CDA6'),R.random()))
for q,(x,y,c1) in enumerate(((-17,-2,P['rojo']),(-3,3,P['teal']),(12,-3,P['amar']))):
    m_.box((x,y,1.7),(9,4.4,3.4),P['madera'],.3,True); mm.box((x,y,3.5),(9.6,5,.4),P['blanco'],.1)
    for sx in(-1,1): mm.cyl((x+sx*4.4,y+2.2,4.6),.3,9.2,P['blanco'],8); mm.cyl((x+sx*4.4,y-2.2,4.2),.3,8.4,P['blanco'],8)
    toldo(mm,tr(x,y+3),0,9.2,11,c1,P['blanco'],6)
    for u in range(4):
        for v in range(2): mm.box((x-3.3+u*2.2,y-1.1+v*2.1,3.95),(2,1.9,.7),P['madera2'],0); [mm.ball((x-3.3+u*2.2+dx,y-1.1+v*2.1,4.5),.62,[P['rojo'],P['nar'],P['pasto2'],P['amar'],P['mor'],P['rosa']][(u+v*2+q)%6],1) for dx in(-.5,.5)]
# torre
m_.box((-4,3,29),(12,12,18),'#F2A07B',.5,True); mm.box((-4,3,20.8),(13.6,13.6,1.8),P['borde'],.4); mm.box((-4,3,38.4),(14,14,1.8),P['borde'],.5)
mm.cyl((-4,3,46),10.6,14,'#3F6BD0',4,r2=.4,rot=(0,0,pi/4),smooth=False); mm.ball((-4,3,53.4),1.3,P['amar'],2); mm.box((-4,3,39.8),(12.6,12.6,1.4),P['amar'],.3)
for k in range(4):
    mt=tr(-4,3,31,k*pi/2)@M.Translation((0,-6.1,0)); mm.cyl((0,0,0),4.7,.8,P['marino'],28,rot=(pi/2,0,0),bev=.2,m=mt); LET.cyl((0,-.45,0),4,.2,'#FFF6D6',28,rot=(pi/2,0,0),smooth=False,m=TM@mt)
    for q in range(12): a=q*pi/6; mm.box((3.3*sin(a),-.6,3.3*cos(a)),(.35,.15,.9 if q%3==0 else .5),P['marino'],0,(0,a,0),m=mt)
    mm.box((.75,-.68,.75),(.5,.2,2.6),P['marino'],.05,(0,pi/4,0),m=mt); mm.box((-.9,-.75,1.0),(.4,.2,3.6),P['rojo'],.05,(0,-.72,0),m=mt)
cartel(TM@M.Translation((8,-15.9,16.2)),'MERCADO',3.4,'#2F7D5B','#FFFFFF',None,22,4.6)
m_.escalera(-22,D/2+4,0,0,20,7)
# ============================================================ puentes entre azoteas
pu=Zona('Puentes'); PT=lambda T,x,y,zz=20:T@V((x,y,zz))
def puente(a,b,w=10,c1='#FFFFFF',c2=None,arco_=True,rail=(0,0)):
    a,b=V(a),V(b); d=(b-a); L=d.length; an=atan2(d.y,d.x); mt=tr(*((a+b)/2),an); n=max(3,round(L/3.4)); c2=c2 or P['cielo']; zt=0
    pu.m.box((0,0,-.75),(L,w,.9),P['marino'],.2,m=mt); pu.sol('box',tuple(mt@V((0,0,-.5))),(L,w,1),an)
    for i in range(n): pu.m.box((-L/2+L*(i+.5)/n,0,-.2),(L/n-.14,w-.6,.44),c1 if i%2 else c2,0,m=mt)
    for q in(-1,1):
        L2=L-rail[0]-rail[1]; x=(rail[0]-rail[1])/2; pu.m.box((x,q*(w/2-.3),2.9),(L2,.7,.6),P['amar'],.2,m=mt); pu.sol('box',tuple(mt@V((x,q*(w/2-.3),1.5))),(L2,.6,3),an); k=max(2,round(L2/7))
        for i in range(k+1): pu.m.box((x-L2/2+.3+(L2-.6)*i/k,q*(w/2-.3),1.3),(.7,.7,3),P['marino'],0,m=mt)
        if arco_: pu.m.tubo([(-L/2+1.9+(L-3.8)*i/8,q*(w/2-1),-1.2-6*(abs(i-4)/4)**2) for i in range(9)],.55,P['marino'],7,mt)
    return mt,L
puente(PT(TC,-25.6,4),PT(TPZ,13.6,4)); puente(PT(TD,-12.6,4),PT(TS,26.6,4)); puente(PT(TS,-26.6,4),PT(TM,26.6,4)); puente(PT(TM,-26.6,4),PT(TC,25.6,4)); puente(PT(TPZ,-13.6,4),PT(TD,12.6,4),arco_=False)
# ============================================================ tren elevado
vi=Zona('Viaducto'); vi.m.anillo((0,0,28.8),114.35,121.65,1.6,P['blanco'],n=96); vi.m.anillo((0,0,28.4),112.9,114.2,2.5,'#4C6BD6',n=96); vi.m.anillo((0,0,28.4),121.8,123.1,2.5,'#4C6BD6',n=96)
for r_ in(116,120): vi.m.anillo((0,0,30.4),r_-.3,r_+.3,.5,P['gris2'],n=96)
for i in range(0,96,2): vi.m.box((0,0,30.45),(6.4,.9,.25),P['madera2'],0,m=TP(i*3.75,118)@M.Rotation(pi/2,4,'Z'))
COLU=[288.75+22.5*k for k in range(16)]
for d in COLU:
    x,y=pp(118,rad(d)); vi.cyl((x,y,13),1.9,26,'#4C6BD6',14,True); vi.m.cyl((x,y,1),2.9,2.2,P['amar'],14,r2=2.4); vi.m.cyl((x,y,26.4),2,4.6,'#4C6BD6',14,r2=4.6); vi.m.cyl((x,y,8),2.05,1,P['blanco'],14)
for i in range(32): am=2*pi*(i+.5)/32; vi.sol('box',(118*cos(am),118*sin(am),29.6),(10.2,2*pi*122/32,2),am)
tn=mod('Tren')
def vagon(m,mt):
    m.box((0,0,4.4),(23,7.6,7.4),P['rojo'],1.5,seg=3,m=mt); m.box((0,0,2.6),(23.2,7.8,1.1),P['blanco'],.2,m=mt); m.box((0,0,8.3),(17,5,.8),P['blanco'],.35,m=mt); m.box((0,0,.5),(20,5,1),P['marino'],.2,m=mt)
    for sy in(-1,1):
        for q in range(4): m.box((-7.5+q*5,sy*3.85,5.4),(3.8,.3,3),P['vid2'],.15,m=mt)
        for sx in(-1,1): m.ball((sx*11.2,sy*2,3.4),.7,P['amar'],1,m=mt)
    for sx in(-1,1): m.box((sx*11.5,0,5.6),(.3,5.2,2.8),P['vid2'],.15,m=mt)
vagon(tn,M())
for k in range(3): pol('Tren',118,250-k*12.2,250-k*12.2-90,30.9)
MOVILES.append(dict(n='Tren',Kind='Spin',Pivot=[0,0,0],Speed=.3,nota='3 vagones; giran alrededor del centro del mapa por la vía de radio 118'))
# ============================================================ COCHERA (sureste)
TG=TP(315,177); e=Zona('Cochera',TG); m=e.m; W,D=76,56; CP='#DDE3F2'
def losa(z,bs):
    for x0,x1,y0,y1 in bs: e.box(((x0+x1)/2,(y0+y1)/2,z-.5),(x1-x0,y1-y0,1),CP,0,True)
losa(10,[(-38,38,-13,28),(-38,8,-28,-13),(32,38,-28,-13)]); losa(20,[(-38,38,-28,13),(-8,38,13,28),(-38,-32,13,28)])
for x in(-36,-12,12,36):
    for y in(-26.4,-12,12,26.4): e.box((x,y,9.5),(2.2,2.2,19),'#F4F6FC',.3,True); m.box((x,y,1.6),(2.6,2.6,3.2),P['amar'],.2); m.box((x,y,12),(2.6,2.6,2),P['rosa'] ,.2)
def rampa(x0,y,z0,sg,w=14):
    n=20; run=1.2; col='#8C95B8'
    for i in range(n): e.sol('box',(x0+sg*run*(i+.5),y,z0+(i+1)*.5-.6),(run+.1,w,1.2))
    L=hypot(24,10); mt=tr(x0+sg*12,y,z0+4.8)@M.Rotation(-sg*atan2(10,24),4,'Y'); m.box((0,0,-.5),(L+.4,w,1),col,0,m=mt)
    for i in range(9): m.box((-L/2+1.6+i*2.9,0,.06),(.7,w-2,.12),P['blanco'],0,m=mt)
    for q in(-1,1): m.box((0,q*(w/2-.3),.6),(L,.6,1.4),P['amar'],.1,m=mt)
rampa(32,-20.5,0,-1); rampa(-32,20.5,10,1)
def pretil(x0,y0,x1,y1,z,c):
    L=hypot(x1-x0,y1-y0); a=atan2(y1-y0,x1-x0); e.box(((x0+x1)/2,(y0+y1)/2,z+1.3),(L,1,2.6),c,.25,True,a)
for z_,c_ in((10,'#FF9C5C'),(20,'#2FB5E0')):
    pretil(-38,27.5,38,27.5,z_,c_) if z_==10 else pretil(-8,27.5,38,27.5,z_,c_); pretil(37.5,-28,37.5,1 if z_==10 else -24,z_,c_); pretil(37.5,8.8 if z_==10 else -16,37.5,28,z_,c_)
    pretil(-38,-27.5,-21,-27.5,z_,c_); pretil(-9,-27.5,4 if z_==10 else 20,-27.5,z_,c_)
    if z_==20: pretil(32,-27.5,38,-27.5,z_,c_)
    z_==10 and pretil(-37.5,-28,-37.5,-20,z_,c_); pretil(-37.5,-8,-37.5,8 if z_==10 else 13,z_,c_)
    m.box((0,-28.2,z_-.8),(W+1,1,2),c_,.3); m.box((38.2,0,z_-.8),(1,D+1,2),c_,.3); m.box((-38.2,0,z_-.8),(1,D+1,2),c_,.3); m.box((0,28.2,z_-.8),(W+1,1,2),c_,.3)
e.escalera(-42.4,-28,0,pi/2,10,7);
e.box((-42.2,-8,9.5),(8.6,8,1),CP,.2,True); e.escalera(-42.4,-4,10,pi/2,10,7); e.box((-42.2,16.4,19.5),(8.6,7.6,1),CP,.2,True)
e.c.append(('box',(-37.5,16.6,19.5),(2,7,1),0))
for z_ in(0,10,20):
    for q in range(6):
        x=-25+q*8.4
        if z_==0 or (z_==10) or q>1: m.box((x,3 if z_<20 else 5,z_+.12),(.4,11,.1),P['blanco'],0)
for q in range(9):
    x=-34+q*8.4; (x<8 or x>40) and cara(m,[(x,-26,20.06),(x+.5,-26,20.06),(x+.5,-15,20.06),(x,-15,20.06)],P['blanco'])
for x in(-24,-6,12,28):
    cara(m,[(x-3,-5.5,20.06),(x+1,-5.5,20.06),(x+1,-3.5,20.06),(x-3,-3.5,20.06)],P['amar']); cara(m,[(x+1,-7,20.06),(x+4.4,-4.5,20.06),(x+1,-2,20.06)],P['amar'])
cartel(TG@M.Translation((-15,-29,25)),'COCHERA',5,'#2F6FD0','#FFFFFF','#1C2F66',30,7,1.4)
e.box((16,20,27),(10,10,14),'#FFC93C',.6,True); texto(LET,'P',11,.6,'#FFFFFF',TG@M.Translation((16,14.6,28))@FR,borde='#2F6FD0'); m.box((16,20,34.6),(11.4,11.4,1.6),'#2F6FD0',.4)
# ============================================================ OBRA (noreste)
TO=TP(45,176); o=Zona('Obra',TO); m=o.m; mancha(m,2,2,46,32,'#C99A66',h=.2,n=44); NAR='#FF8A2E'
X0,X1,Y0,Y1=-30,22,-16,24
for z_,bs in((10,[(X0,X1,Y0,Y1)]),(20,[(X0,X1,Y0,Y1)]),(30,[(-4,X1,Y0,Y1)])):
    for a,b,c_,d in bs:
        o.box(((a+b)/2,(c_+d)/2,z_-.5),(b-a,d-c_,1),'#D5D2CC',0,True)
        for y in(c_-.2,d+.2): m.box(((a+b)/2,y,z_-.7),(b-a+1,.8,1.7),NAR,.2)
        for x in(a-.2,b+.2): m.box((x,(c_+d)/2,z_-.7),(.8,d-c_,1.7),NAR,.2)
for x in(X0+1.6,-4+1.4,X1-1.6):
    for y in(Y0+1.6,4,Y1-1.6):
        hh=30 if x>-10 else 26; o.box((x,y,hh/2-.5),(2.4,2.4,hh-1),'#F28A3A' ,.25,True); m.box((x,y,.6),(3.6,3.6,1.2),'#B9B5AE',.2)
        if x<-10: [m.cyl((x+dx,y+dy,27),.16,3,P['gris2'],5) for dx in(-.7,.7) for dy in(-.7,.7)]
o.escalera(X0-4.4,Y0-2,0,pi/2,20,7,c1='#FFD36B',c2='#F2B84B',lado=NAR); o.box((X0-4,Y1-2.6,19.5),(8.6,7,1),'#F2B84B',.2,True); 
o.escalera(-24,18,20,0,10,7,run=2.0,c1='#FFD36B',c2='#F2B84B',lado=NAR)
def baranda(p,q,z,hz=()):
    p,q=V(p),V(q); L=(q-p).length; a=atan2(q.y-p.y,q.x-p.x); mt=tr(p.x,p.y,z,a)
    for zz in(1.4,2.7): m.box((L/2,0,zz),(L,.35,.45),P['amar'],0,m=mt)
    for i in range(int(L/7)+1): m.box((.3+i*(L-.6)/max(1,int(L/7)),0,1.5),(.45,.45,3),P['amar'],0,m=mt)
    o.sol('box',tuple(mt@V((L/2,0,1.4))),(L,.5,2.8),a)
baranda((-4,Y1-.5),(X1,Y1-.5),30); baranda((X1-.5,-6),(X1-.5,Y1),30); baranda((-3.6,Y0+.5),(14,Y0+.5),30); baranda((X0,Y0+.5),(-22,Y0+.5),20); baranda((X0+14,Y0+.5),(8,Y0+.5),20); baranda((X1-.5,-2),(X1-.5,Y1),20)
for x,y,rr,h_ in((34,-22,8,4.6),(41,-15,5.5,3.2),(-38,28,7,4)): m.cyl((x,y,h_/2),rr,h_,P['tierra'],14,r2=rr*.35,smooth=False); o.sol('cyl',(x,y,h_*.3),(rr*1.45,rr*1.45,h_*.6)); m.ball((x+rr*.7,y-2,.6),1.4,P['tierra2'],1,ruido=.4,smooth=False)
def tubo_(x,y,L,r,rz,col):
    mt=tr(x,y,0,rz); b=bmesh.new(); n=18; G=[]
    for sx in(-1,1):
        for rr in(r,r-.8): G.append([b.verts.new((sx*L/2,rr*cos(2*pi*i/n),r-.3+rr*sin(2*pi*i/n))) for i in range(n)])
    for a,c_ in((0,2),(3,1),(1,0),(2,3)):
        for i in range(n): b.faces.new((G[a][i],G[a][(i+1)%n],G[c_][(i+1)%n],G[c_][i]))
    bmesh.ops.recalc_face_normals(b,faces=b.faces[:]); m.add(b,mt,col,True)
    for q in(-1,1): o.sol('box',tuple(mt@V((0,q*(r-.6),r*.6))),(L,1.2,r*1.2),rz); m.toro((0,0,0),r,.5,esc(hx(col),.85),18,6,m=mt@M.Translation((q*L/2,0,r-.3)),rot=(0,pi/2,0))
    o.sol('box',tuple(mt@V((0,0,2*r-.8))),(L,r*1.5,1.2),rz)
tubo_(-18,-30,16,5.6,.12,'#9FB4C9'); tubo_(8,-27,14,5.6,-.25,'#F28A3A')
for x,y,z_,c_,rz in((-44,-8,0,P['teal'],pi/2),(-44,-8,8,P['rojo'],pi/2+.12)): 
    o.box((x,y,z_+4),(18,8,8),c_,.3,True,rz); [m.box((-7.5+q*2.5,s*4.05,0),(.6,.3,7),esc(hx(c_),.85),0,m=tr(x,y,z_+4,rz)) for q in range(7) for s in(-1,1)]
# grúa
GX,GY=36,8; o.box((GX,GY,1),(10,10,2),'#B9B5AE',.3,True); o.sol('box',(GX,GY,38),(4.6,4.6,74))
for sx in(-1,1):
    for sy in(-1,1): m.box((GX+sx*2,GY+sy*2,38),(.8,.8,74),P['amar'],0)
for q in range(14):
    zz=3+q*5.1
    for k in range(4): mt=tr(GX,GY,zz+2.5,k*pi/2); m.box((0,-2,0),(.45,.45,6.2),P['amar'],0,(0,.68*(1 if (q+k)%2 else -1),0),m=mt); m.box((0,-2,-2.5),(4.4,.5,.5),P['amar'],0,m=mt)
gb=mod('GruaBrazo'); gb.box((0,0,1),(6,6,2.4),P['marino'],.3); gb.cyl((0,0,-.6),3,1.2,P['gris2'],18); gb.box((0,-4.4,4),(5,5,6),'#FFFFFF',.6,seg=2); gb.box((.1,-5.6,4.6),(5.2,2.9,3),P['vid2'],.2)
for y,zz in((-1.8,3),(1.8,3),(0,7)): gb.box((24,y,zz),(74,.8,.8),P['amar'],0)
for q in range(20):
    x=-11+q*3.6
    for sy in(-1,1): gb.box((x,sy*.9,5),(.4,.4,4.7),P['amar'],0,(sy*.42,.62*(1 if q%2 else -1),0))
gb.box((0,0,11),(1.6,1.6,10),P['amar'],.2); gb.tubo([(0,0,16),(54,0,7.4)],.22,P['marino'],5); gb.tubo([(0,0,16),(-11,0,7.4)],.22,P['marino'],5); gb.box((-11,0,1.2),(5,5,6),P['gris2'],.5); gb.ball((60.6,0,4.4),1.5,P['rojo'],2)
gb.box((48,0,2),(4,3.4,1.6),P['marino'],.3)
for sx in(-1,1): gb.tubo([(48,0,1.4),(48+sx*5,0,-15)],.2,P['marino'],5)
bus(gb,M.Translation((48,0,-26.5)),'#FFC93C')
I.append(('GruaBrazo',TO@M.Translation((GX,GY,75)))); MOVILES.append(dict(n='GruaBrazo',Kind='Spin',Speed=.14,Pivot=[*(TO@V((GX,GY,75)))],nota='gira despacio sobre la torre de la grúa; lleva un camión colgando a 48 studs de altura, sin choque'))
# ============================================================ PARQUE (noroeste)
TQ=TP(135,184); q_=Zona('Parque',TQ); m=q_.m
verde=lambda f,c:c*(1+(R.random()-.5)*.06)
mancha(m,0,-2,58,42,P['pasto'],h=.26,n=60,on=.05); 
for r_,z_,cc in((32,4,'#64C445'),(23,8,'#74D24F'),(14,12,'#86DD5E')):
    m.cyl((0,8,z_/2),r_,z_,cc,40,bev=1.0,smooth=False); m.cyl((0,8,z_-1.9),r_+.25,1.5,'#C9945F',40,smooth=False); q_.sol('cyl',(0,8,z_/2),(2*r_,2*r_,z_))
for z_,y in((0,-30.8),(4,-21.8),(8,-12.8)): q_.escalera(0,y,z_,pi/2,4,9,run=1.7,lado=P['madera2'])
for z_,x in((0,-37.6),(4,-28.6),(8,-19.6)): q_.escalera(x,8,z_,0,4,9,run=1.7,lado=P['madera2'])
m.cyl((0,8,12.3),8,.6,P['borde'],24,bev=.15); q_.sol('cyl',(0,8,12.3),(16,16,.6))
for i in range(8): a=pi/8+i*pi/4; q_.cyl((7*cos(a),8+7*sin(a),17),.5,9,P['blanco'],10,True)
m.cyl((0,8,22),9.4,1.2,P['blanco'],8,rot=(0,0,pi/8),smooth=False); m.cyl((0,8,25.4),9.6,6,P['rojo'],8,r2=.6,rot=(0,0,pi/8),smooth=False); m.ball((0,8,29),1.2,P['amar'],2); q_.sol('cyl',(0,8,22.5),(18,18,1.6))
mancha(m,37,-14,13,10,'#F3E3B8',h=.34,on=.1); mancha(m,37,-14,11,8.2,'#4FC3F0',h=.42,on=.1)
for x,y,r_ in((33,-16,1.7),(40,-11,1.4)): m.cyl((x,y,.5),r_,.2,'#4FAE3F',12,smooth=False); m.ball((x+.3,y,.9),.5,P['rosa'],1)
for x,y in((24,-22),(26.5,-6.4),(49,-20),(47,-5)): m.ball((x,y,.6),1.7,P['gris'],1,(1,1,.7),.3,smooth=False)
for a,b in(((0,-44),(0,-30)),((-56,-10),(-38,8)),((-20,-38),(-44,-22)),((20,-38),(24,-30))):
    a,b=V(a),V(b); n=max(2,int((b-a).length/4.4))
    for i in range(n+1): p=a.lerp(b,i/n); m.cyl((p.x+R.uniform(-.5,.5),p.y,.3),2.1+R.random()*.5,.22,mix(hx(P['crema']),hx(P['arena']),R.random()),9,rot=(0,0,R.random()*3),smooth=False)
# juegos: castillo con resbaladilla
JX,JY=-36,-14
for x in(-4,4):
    for y in(-4,4): q_.cyl((JX+x,JY+y,6),.7,12,P['amar'],10,True)
q_.box((JX,JY,6.5),(10,10,1),P['mor'],.25,True); m.cyl((JX,JY,15),7.8,6,P['rosa'],4,r2=.3,rot=(0,0,pi/4),smooth=False); q_.escalera(JX,JY-5-11.9,0,pi/2,7,7,c1=P['cielo'],c2=P['blanco'],lado=P['mor'])
mt=tr(JX+10.5,JY,3.6)@M.Rotation(rad(32),4,'Y'); m.box((0,0,0),(13,5,.6),P['amar'],.2,m=mt); [m.box((0,q*2.5,.8),(13,.6,1.8),P['rojo'],.2,m=mt) for q in(-1,1)]
for i in range(7): q_.sol('box',(JX+5.8+i*1.5,JY,(6.6-i)/2),(1.6,5,6.6-i))
# ============================================================ AUTOLAVADO (suroeste)
TL=TP(225,177); l=Zona('Lavado',TL); m=l.m; W,D,Hh=60,20,14
for k,(mt,L_,sg) in lados(W,D).items():
    if k in 'fa': muro(l,mt,L_,Hh-1.2,1.2,'#38D1C2',[(12*sg,12,9.5)] if k=='f' else [(-14*sg,12,9.5)],P['blanco'],zoc='#FFFFFF')
    HH=dict(f=[(-14,12)],a=[],d=[],i=[(-4,9)]).get(k,[]); s0=-L_/2
    for x,a in sorted((sg*x,a) for x,a in HH)+[(L_/2,0)]:
        x1=x-a/2 if a else L_/2; q=((s0+x1)/2,.6,Hh+.8); m.box(q,(x1-s0,1.4,1.6),'#FFC93C',.3,m=mt); l.c.append(('box',tuple(mt@V(q)),(x1-s0,1.4,1.6),atan2(mt[1][0],mt[0][0]))); s0=x+a/2
l.box((0,0,Hh-.6),(W,D,1.2),'#EAFBFF',0,True)
for i in range(10): cara(m,[(-30+i*6+.1,-9.4,Hh+.05),(-24+i*6-.1,-9.4,Hh+.05),(-24+i*6-.1,9.4,Hh+.05),(-30+i*6+.1,9.4,Hh+.05)],'#FFFFFF' if i%2 else '#CDEFF6'); cara(m,[(-30+i*6+.1,-8.8,.17),(-24+i*6-.1,-8.8,.17),(-24+i*6-.1,8.8,.17),(-30+i*6+.1,8.8,.17)],'#5E7FA8' if i%2 else '#6B8EB8')
for sx in(-1,1):
    for sy in(-1,1): m.box((sx*30,sy*9.4,Hh/2),(2.4,2.4,Hh),'#FFC93C',.3)
    m.box((sx*30,0,Hh-2.2),(2,20,3),'#FFC93C',.4)
    for q in range(8): m.box((sx*20,-7.4+q*2.1,10.6),(.3,1.7,5),P['rosa'] if q%2 else P['cielo'],0)
ro=mod('Rodillo')
for k in range(5): ro.cyl((0,0,1.4+k*1.9),2.3,1.9,[P['rojo'],P['blanco']][k%2],12,r2=2.0,smooth=False)
for k in range(6): a=k*pi/3; ro.box((2.0*cos(a),2.0*sin(a),5.2),(1.6,.8,9.6),P['cielo'],.2,(0,0,a))
ro.cyl((0,0,5.6),.6,11.4,P['marino'],8); COL['Rodillo']=[('cyl',(0,0,5.5),(5,5,11),0)]
for x in(-11,1):
    for y in(-7.2,7.2): I.append(('Rodillo',TL@M.Translation((x,y,.1))))
MOVILES.append(dict(n='Rodillo',Kind='Spin',Speed=2.2,nota='4 cepillos; giran sobre su propio centro, eje vertical'))
# pato gigante
DX=13
for i in range(16): a=2*pi*i/16; m.ball((DX+9.6*cos(a),7.6*sin(a)+.6,Hh+.9),2.0+R.random()*.9,R.choice(['#FFFFFF','#DDF6FF','#F1FBFF']),2 if i%3==0 else 1)
AM='#FFD231'; m.ball((DX,1,Hh+6.6),8.6,AM,3,(1.12,.92,.8)); m.ball((DX-3.6,-.4,Hh+16.6),6,AM,3); m.ball((DX+9.4,1.4,Hh+10.2),3,AM,2,(1.2,.9,.9)); 
for sy in(-1,1): m.ball((DX+1.4,1+sy*7.2,Hh+7.4),4.4,'#F5BE1E',2,(1.25,.45,.8)); m.ball((DX-7,-.4+sy*2.9,Hh+18.6),1.5,'#FFFFFF',2); m.ball((DX-8.1,-.4+sy*3.0,Hh+18.7),.8,'#2B2B3F',1)
m.ball((DX-9.6,-.4,Hh+15.6),2.6,NAR,2,(1.1,1.25,.42)); m.ball((DX-9.2,-.4,Hh+14.8),2.1,'#E0701C',2,(1,1.1,.4))
l.sol('cyl',(DX,1,Hh+6),(18,18,12)); l.sol('cyl',(DX-3.6,-.4,Hh+16),(11,11,12))
cartel(TL@M.Translation((-14,-10.7,10.9)) ,'LAVADO',3.5,'#2F6FD0','#FFFFFF',None,20,4.6)
l.escalera(-34.6,-23,0,pi/2,14,7,run=1.36); l.box((-33,-1.0,13.5),(10,7,1),'#EAFBFF',.2,True)
# gasolinera
l.box((15,-29,12.4),(32,14,1.8),P['blanco'],.5,True,seg=2); m.box((15,-29,12.4),(32.4,14.4,.8),P['rojo'],.2); [cara(m,[(x_,-35.4,13.36),(x_+3,-35.4,13.36),(x_+3,-22.6,13.36),(x_,-22.6,13.36)],P['rojo']) for x_ in(2,8,14,20,26)]
for x in(5,25): l.box((x,-29,5.8),(2,2,11.6),P['blanco'],.3,True); l.box((x,-29,.4),(6,5,.8),P['borde'],.2,True); l.box((x-1.9,-29,3.2),(1.6,2.6,5),P['rojo'],.4,True); m.box((x-2.0,-30.4,4.2),(1.1,.3,1.4),P['vid2'],.05)
cartel(TL@M.Translation((15,-36.4,12.4)),'GASOLINA',2,P['rojo'],'#FFFFFF',None,16,2.2,.6)
# puente Cine -> Lavado (baja seis escalones) y Donas -> Cochera
a=PT(TC,-14,16.4); b=TL@V((-14,-10-6*1.7,20)); puente(a,b,10,c2='#FFD98A')
an=rad(225); 
for i in range(6): c_=TL@V((-14,-10-6*1.7+1.7*(i+.5),20-i-1.5)); pu.box(tuple(c_),(1.8,10,1),P['borde'] if i%2 else P['crema'],0,True,an)
p=V(a).lerp(V(b),.83); pu.cyl((p.x,p.y,9.4),1.1,18.8,P['marino'],12,True)
puente(PT(TD,4,16.4),TG@V((-15,-27.4,20)),10,c2='#FFC2DC')
# puentes con un tramo que sale con su palanca: A = súper-obra, C = mercado-parque
LP=16; pa=mod('PuenteMovil'); pa.box((0,0,-.5),(LP,9,1),NAR,.2)
for i in range(5): pa.box((-LP/2+LP*(i+.5)/5,0,.02),(LP/5-.2,8.4,.14),P['amar'] if i%2 else P['blanco'],0)
def puerta(n,g,T,size,off,dur,nota,cz=5):
    "el modelo queda cerrado; off es el recorrido en coordenadas del mundo (Blender)"
    I.append((n,T)); marca('Puerta',g,T); PUERTAS.append(dict(n=n,grupo=g,centro=list(T@V((0,0,cz))),giro=T.to_euler('ZYX').z,medida=size,recorrido=list(off),duracion=dur,nota=nota))
def puente_movil(a,b,g,c2,t=.5,postes=()):
    a,b=V(a),V(b); u=(b-a).normalized(); mid=a.lerp(b,t); puente(a,mid-u*LP/2,10,c2=c2,arco_=False); puente(mid+u*LP/2,b,10,c2=c2,arco_=False)
    puerta('PuenteMovil',g,tr(*(mid+u*LP+V((0,0,-1.5))),atan2(u.y,u.x)),[LP,9,1],-u*LP+V((0,0,1.5)),2.0,'tramo guardado bajo el puente; sale y tapa el hueco',-.5)
    for f_ in postes: p=a.lerp(b,f_); pu.cyl((p.x,p.y,9.4),1.1,18.8,c2,12,True); pu.m.cyl((p.x,p.y,18),1.3,1.6,c2,12,r2=3)
puente_movil(PT(TS,20,16.4),TO@V((15,Y0+.4,20)),'A','#FFB13B',.42,(.8,))
QF=-8-8*1.7; puente_movil(PT(TM,14,14.4),TQ@V((14*.6,QF,20)),'C','#9BE36B',.36,(.86,))
for i in range(8): pu.box(tuple(TQ@V((14*.6,QF+1.7*(i+.5),19.5-i-1))),(10,1.8,1),P['borde'] if i%2 else '#9BE36B',0,True,rad(45))
# puertas: cortina de rayas (evento) y reja amarilla (palanca B)
pe=mod('PuertaEvento'); pe.box((0,0,5),(11,.9,10),P['mor'],.2)
for q in range(4): pe.box((0,-.1,1.4+q*2.4),(10.6,1.0,.5),P['mor2'],0)
for sy in(-1,1): pe.ball((-1.7,sy*.5,6.3),1.1,'#FFFFFF',2,(1,.3,1)); pe.ball((1.7,sy*.5,6.3),1.1,'#FFFFFF',2,(1,.3,1)); [pe.ball((x,sy*.8,6.2),.5,P['limo'],1,(1,.3,1)) for x in(-1.6,1.6)]; pe.box((0,sy*.5,3.9),(4,.3,.8),P['limo'],.1)
pb=mod('PuertaB'); pb.box((0,0,5),(11,.8,10),P['amar'],.2)
for q in range(5): pb.box((-4.2+q*2.1,0,5),(.9,.95,9.4),P['marino'],0,(0,.35,0))
UP=V((0,0,9.6)); LDc=lados(52,34); LDs=lados(54,34)
puerta('PuertaEvento','Evento',TC@tr(-25.4,6,0,-pi/2),[11,.9,10],UP,1.5,'cine, lado de la avenida sur')
puerta('PuertaEvento','Evento',TS@tr(26.4,4,0,pi/2),[11,.9,10],UP,1.5,'súper, lado de la avenida este')
puerta('PuertaB','B',TC@tr(25.4,6,0,pi/2),[11,.8,10],UP,1.5,'cine, lado de la avenida oeste')
# palancas
pl=mod('Palanca'); pl.box((0,0,1.4),(3,2.4,2.8),P['marino'],.4,seg=2); pl.box((0,-.1,2.9),(2.2,1.8,.4),P['amar'],.1); pl.cyl((.5,0,4.4),.28,3.4,P['gris'],8,rot=(0,.35,0)); pl.ball((1.1,0,6.1),.85,P['rojo'],2); COL['Palanca']=[('box',(0,0,1.5),(3,2.4,3),0)]
def palanca(g,T): I.append(('Palanca',T)); marca('Palanca',g,T,(0,0,3))
palanca('A',TS@tr(12,12.5,20)); palanca('A',TO@tr(5,-11,20)); palanca('B',TC@tr(22.6,-6.4,0,pi/2)); palanca('B',TP(196,99)); palanca('C',TM@tr(5.5,10,20)); palanca('C',TQ@tr(-3,-2.6,12))
# ============================================================ metro
me_=Zona('Metro'); m=me_.m
for k,(d,nom,co,num) in enumerate(((261,'SUR','#FF7D66','1'),(1,'COCHERA','#2F9BE8','2'),(86,'OBRA','#FF9A3C','3'),(181,'PARQUE','#4DBB4A','4'))):
    T=TP(d,157); [m.anillo((0,0,0),8.6,10,6.8,P['blanco'],0,pi,16,m=T@M.Translation((0,y_,1.6))@FR) for y_ in(7.6,-.8)]; m.anillo((0,0,0),8.4,10.4,1.6,co,0,pi,16,m=T@M.Translation((0,-7.8,1.6))@FR); m.anillo((0,0,0),8.4,10.4,1.6,co,0,pi,16,m=T@M.Translation((0,9.4,1.6))@FR); m.anillo((0,0,0),8.4,10.3,1.2,co,0,pi,16,m=T@M.Translation((0,.6,1.6))@FR)
    for sx in(-1,1): m.box((sx*9.3,0,1),(1.8,19,2.4),co,.3,m=T); me_.c.append(('box',tuple(T@V((sx*9.4,0,4.5))),(1.8,18,9),rad(d)-pi/2)); m.box((sx*7.4,0,1.9),(1.8,9,.5),P['madera'],.15,m=T); m.box((sx*7.4,0,1),(1.4,7,1.6),P['marino'],.1,m=T); me_.c.append(('box',tuple(T@V((sx*7.6,0,1.1))),(2,9,2.2),rad(d)-pi/2))
    me_.c.append(('box',tuple(T@V((0,0,11.2))),(17,18,1.4),rad(d)-pi/2))
    m.box((0,0,.2),(12.6,17,.2),co,.05,m=T); m.box((0,0,.28),(11,15.4,.2),P['blanco'],.05,m=T)
    for sy in(-1,1): m.box((0,sy*7.9,.36),(12,1.1,.16),P['amar'],0,m=T)
    cartel(T@M.Translation((0,-9.6,12.4)),nom,3.2,co,'#FFFFFF',None,len(nom)*2.2+4,4.4); m.cyl((0,-9,17.4),2.9,1.2,co,24,rot=(pi/2,0,0),bev=.3,m=T); m.cyl((0,-9.6,17.4),2.3,.4,P['blanco'],24,rot=(pi/2,0,0),m=T); texto(LET,num,3.4,.4,co,T@M.Translation((0,-9.95,17.4))@FR); m.box((0,-8.6,14.8),(.8,.8,1.6),P['marino'],.1,m=T)
    marca('Metro',num,T,(0,0,.3))
# ============================================================ edificios del contorno
ALTO={}; VT={}
def edif(n,w,pisos,col,marco,techo,tol,rem,D=18):
    m=mod(n); H1=12; PH=10; tot=H1+pisos*PH; vs=[]; MF=M()
    for q in range(pisos+1):
        z0,z1=(0,H1) if q==0 else (H1+PH*(q-1),H1+PH*q); m.box((0,D/2,(z0+z1)/2),(w,D,z1-z0),esc(hx(col),.9 if q==0 else .97+.03*q),.0)
        if q: m.box((0,D/2-.2,z0),(w+.8,D+.8,.9),marco,0)
    for sx in(-1,1): m.box((sx*(w/2-.7),-.1,tot/2),(1.6,1,tot),marco,.2)
    m.box((0,-.25,1),(w-1,.8,2),P['marino'],.12); m.box((0,-.35,5),(5.4,.9,9.8),marco,.2); m.box((0,-.7,4.7),(4,.6,8.6),techo,.15); m.ball((1.4,-1.1,4.2),.35,P['amar'],1)
    ww=(w-9.6)/2
    for sx in(-1,1): m.box((sx*(3.4+ww/2),-.2,5.8),(ww,.7,7),marco,0); vs.append((sx*(3.4+ww/2),-.18,5.8,ww-1,5.9))
    toldo(m,MF,0,11.2,w-1.6,*tol); nv=3
    for q in range(pisos):
        for i in range(nv):
            x=(i-1)*(w-5)/3; zz=H1+PH*q+5.6; fl=(i*2+q)%4==0; ow,oh=4.8,5
            m.box((x,-.12,zz),(ow+1,.6,oh+1),marco,0); cara(m,[(x-.17,-.6,zz-oh/2),(x+.17,-.6,zz-oh/2),(x+.17,-.6,zz+oh/2),(x-.17,-.6,zz+oh/2)],marco); cara(m,[(x-ow/2,-.6,zz+.45),(x+ow/2,-.6,zz+.45),(x+ow/2,-.6,zz+.8),(x-ow/2,-.6,zz+.8)],marco); m.box((x,-.6,zz-oh/2-.5),(ow+1.6,1.3,.5),P['blanco'],0); vs.append((x,-.0,zz,ow,oh))
            if fl:
                m.box((x,-1.2,zz-oh/2+.15),(ow+.4,1.1,.95),P['madera'],0)
                m.box((x,-1.3,zz-oh/2+1),(ow,1.1,1.3),P['pasto2'],0,(.5,0,0))
                for u in range(3): m.cyl((x-1.6+u*1.6,-1.9,zz-oh/2+1.5),.7,.8,R.choice([P['rojo'],P['amar'],P['rosa'],P['blanco']]),5,r2=.1,rot=(.5,0,0))
    if rem=='cornisa':
        m.box((0,D/2,tot+.6),(w+2,D+2,1.4),marco,.35); m.box((0,D/2,tot+1.9),(w+.6,D+.6,1.6),techo,.35)
        for i in range(int(w/3.6)): m.box((-w/2+1.8+i*3.6,-.9,tot-.7),(1.1,1.2,1.3),marco,0)
        if pisos%2: 
            m.cyl((6,9,tot+8),3.8,6.5,P['madera'],10); m.cyl((6,9,tot+12.8),4.4,3.4,P['rojo'],10,r2=.3)
            for u in range(4): m.cyl((6+2.7*cos(u*1.57+.78),9+2.7*sin(u*1.57+.78),tot+3.6),.35,4.4,P['marino'],5)
        else: m.box((-5,9,tot+4),(6,5,3.6),P['gris'],.3); m.cyl((-5,9,tot+6),1.9,.5,P['gris2'],14); m.box((6,10,tot+4.5),(5,6,5),P['blanco'],.3)
    else:
        b=bmesh.new(); a=[b.verts.new(q) for q in((-w/2-1,-1.4,tot),(w/2+1,-1.4,tot),(w/2+1,D+1.4,tot),(-w/2-1,D+1.4,tot),(-w/2-1,D/2,tot+9),(w/2+1,D/2,tot+9))]
        for q in((0,1,5,4),(2,3,4,5),(0,4,3),(1,2,5),(3,2,1,0)): b.faces.new([a[i] for i in q])
        m.add(b,M(),techo); an=atan2(9,D/2+1.4)
        for q in range(5): u=(q+.5)/5; m.box((0,-1.4+u*(D/2+1.4)-.1,tot+u*9+.2),(w+2.4,2.5,.5),esc(hx(techo),1.0+.1*(q%2)),.1,(an,0,0))
        m.box((w*.25,D*.3,tot+7),(3,3,7),P['coral'],.2); m.box((w*.25,D*.3,tot+10.8),(3.8,3.8,1),marco,.2)
    m.bm.normal_update(); bmesh.ops.delete(m.bm,geom=[f for f in m.bm.faces if f.normal.y>.95 or (abs(f.normal.z)>.98 and abs(f.calc_area()-w*D)<1)],context='FACES')
    COL[n]=[('box',(0,D/2,tot/2),(w,D,tot),0)]; VT[n]=vs; ALTO[n]=tot
SW,AW=232/7,2*RC*sin(pi/16)
edif('Edif0',SW,3,'#5FDCCB',P['blanco'],P['marino'],(P['blanco'],P['teal']),'cornisa'); edif('Edif1',SW,2,'#FFCB66',P['blanco'],'#E8604F',(P['rojo'],P['blanco']),'teja'); edif('Edif2',SW,4,'#FF9C88',P['blanco'],P['marino'],(P['amar'],P['blanco']),'cornisa')
edif('Edif3',SW,2,'#7CCBFF',P['blanco'],'#3567B8',(P['cielo'],P['blanco']),'teja'); edif('Edif4',SW,3,'#BBA4FF',P['blanco'],'#5B3FB0',(P['mor'],P['blanco']),'cornisa'); edif('Edif5',AW+.2,3,'#A9E383',P['blanco'],'#35714A',(P['pasto2'],P['blanco']),'cornisa'); edif('Edif6',AW+.2,2,'#FFB3D3',P['blanco'],'#B8447A',(P['rosa'],P['blanco']),'teja')
SEQ=[0,1,2,3,4,1,0]; NOM={3:'CAFÉ',9:'LIBROS',15:'HELADOS',20:'JUGUETES',26:'FLORES',31:'MÚSICA',37:'BICIS',42:'TACOS'}; k=0; EDS=[]
for lado in range(4):   # sur, este, norte, oeste
    B=M.Rotation(lado*pi/2,4,'Z')
    for i in range(7): EDS.append(('Edif%d'%SEQ[(i*2+lado*3)%7],B@M.Translation((-116+SW*(i+.5),-HS,0))@M.Rotation(pi,4,'Z')))
    for i in range(4):
        a=-pi/2+(i+.5)*pi/8; ap=RC*cos(pi/16); EDS.append(('Edif%d'%(5+(i+lado)%2),B@M.Translation((116+ap*cos(a),-116+ap*sin(a),0))@M.Rotation(a-pi/2,4,'Z')))
for i,(n,T) in enumerate(EDS):
    I.append((n,T))
    for x,y,zz,w,h in VT[n]: 
        X=T@M.Translation((x,y,zz)); cara(VEN,[(-w/2,-.44,-h/2),(w/2,-.44,-h/2),(w/2,-.44,h/2),(-w/2,-.44,h/2)],P['vid'],X); cara(VEN,[(-w*.4,-.5,-h*.45),(-w*.12,-.5,-h*.45),(w*.3,-.5,h*.45),(w*.02,-.5,h*.45)],P['vid2'],X)
    if i in NOM: cartel(T@M.Translation((0,-1.2,13.7)),NOM[i],2.7,P['marino'],P['blanco'],None,None,3.6)
    COL['Calles'].append(('box',tuple(T@V((0,.8,60))),((SW if i%11<7 else AW)+1,1.6,124),T.to_euler('ZYX').z))
sk=mod('Lejos')
for i in range(84):
    a=2*pi*i/84+R.random()*.05; far=i%2; rr=rout(a)*1+(48 if not far else 100)+R.uniform(0,20); hh=R.uniform(50,120)*(.8 if i%4 else 1.2); c_=mix(hx('#86C2EC'),hx('#B4DDF6'),far*.7+R.random()*.3); w=R.uniform(18,30); T=M.Translation((rr*cos(a),rr*sin(a),0))@M.Rotation(a-pi/2,4,'Z')
    sk.box((0,0,hh/2),(w,w,hh),c_,0,m=T); 
    if i%3==0: sk.box((0,0,hh+4),(w*.6,w*.6,8),esc(c_,1.04),0,m=T)
    for q in range(1,int(hh/13)): cara(sk,[(-w*.36,-w/2-.15,4+q*13),(w*.36,-w/2-.15,4+q*13),(w*.36,-w/2-.15,8+q*13),(-w*.36,-w/2-.15,8+q*13)],esc(c_,1.12),T)
sk.anillo((0,0,-1.4),205,420,1,'#8FCF86',n=64)
# ============================================================ piezas repetidas
def hoja(c1,c2,z0,z1): return lambda f,c:V(esc(mix(hx(c1),hx(c2),max(0,min(1,(f.calc_center_median().z-z0)/(z1-z0)*.7+f.normal.z*.3))),.96+R.random()*.08))
for n,(c1,c2) in {'ArbolA':('#2F9B45','#8BE05A'),'ArbolB':('#E0608F','#FFC0DC')}.items():
    m=mod(n); m.cyl((0,0,4),1.0,9,P['madera2'],9,r2=.62); m.tubo([(0,0,6.4),(2,.3,9.4)],.42,P['madera2'],6)
    BO=((0,0,13.4,4.8),(3.2,.8,11.2,3.4),(-3.2,-.6,11,3.5),(.4,-3,10.9,3.1),(-.4,3,11.4,3.3)); tapa=lambda p:any(hypot(p.x-x,p.y-y,(p.z-z_)/.86)<r_*.8 for x,y,z_,r_ in BO)
    for x,y,z_,r_ in BO: m.ball((x,y,z_),r_,c1,2,(1,1,.86),.28,fn=hoja(c1,c2,7.5,17),smooth=False)
    bmesh.ops.delete(m.bm,geom=[f for f in m.bm.faces if all(tapa(v.co) for v in f.verts)],context='FACES')
    COL[n]=[('cyl',(0,0,4),(2,2,9),0)]
m=mod('Pino'); m.cyl((0,0,2),.9,4.5,P['madera2'],9); COL['Pino']=[('cyl',(0,0,5),(4,4,10),0)]
for q in range(4): m.cyl((0,0,5+q*3.6),5-q*1.05,5.4,'#2E9A5B',11,r2=.25,smooth=False,fn=hoja('#23804B','#6BD67E',2,20),rot=(0,0,q*.5))
m=mod('Arbusto')
for x,y,z_,r_ in((0,0,1.1,1.9),(1.7,.3,.8,1.4),(-1.6,-.2,.8,1.5)): m.ball((x,y,z_),r_,P['pasto2'],2,(1,1,.85),.25,fn=hoja('#379E3F','#93E35F',0,3),smooth=False)
for n,cs in(('FloresA',(P['rojo'],P['amar'])),('FloresB',(P['rosa'],'#9A7BFF'))):
    m=mod(n)
    for q in range(6):
        x,y=R.uniform(-2.2,2.2),R.uniform(-1.4,1.4); z_=R.uniform(.9,1.5); m.cyl((x,y,z_/2),.1,z_,'#3FA53F',4); m.ball((x,y,z_),.52,cs[q%2],1,(1,1,.5)); m.ball((x,y,z_+.2),.24,P['blanco'] if cs[q%2]==P['amar'] else P['amar'],1)
    for q in range(6): m.cyl((R.uniform(-2.4,2.4),R.uniform(-1.6,1.6),.4),.24,1.1,P['pasto2'],4,r2=.02,rot=(R.uniform(-.3,.3),R.uniform(-.3,.3),0))
m=mod('Farola'); m.cyl((0,0,.6),1.1,1.2,P['marino'],10,r2=.8); m.cyl((0,0,7),.38,13,P['marino'],7); m.cyl((0,0,2),.7,.5,P['amar'],8); m.cyl((0,0,12.6),.7,.4,P['amar'],8); m.cyl((0,0,13.6),1.0,.4,P['marino'],10); m.cyl((0,0,16.7),1.5,1,P['marino'],10,r2=.2); COL['Farola']=[('cyl',(0,0,7),(1.6,1.6,14),0)]
fo=mod('Focos')
def farola(r_,d): pol('Farola',r_,d,0); x,y=pp(r_,rad(d)); fo.ball((x,y,15.1),1.4,'#FFF3C4',2); MARCAS.append(('Luz','',M.Translation((x,y,15.1))))
m=mod('Banca'); COL['Banca']=[('box',(0,.3,1.1),(7,3,2.2),0),('box',(0,1.6,2.6),(7,.6,3.4),0)]
for q in range(3): m.box((0,-.9+q*.9,1.9),(7,.72,.3),P['madera'],0); m.box((0,1.35+q*.12,2.8+q*.9),(7,.28,.7),P['madera'],0)
for sx in(-1,1): m.box((sx*2.8,.2,.9),(.45,2.8,1.8),P['marino'],0); m.box((sx*2.8,1.55,3.2),(.45,.4,3.4),P['marino'],0,(-.12,0,0))
m=mod('Cono'); m.box((0,0,.15),(2,2,.3),'#FF7A2E',0); m.cyl((0,0,1.5),.75,2.6,'#FF7A2E',9,r2=.16); m.cyl((0,0,1.6),.64,.55,P['blanco'],9,r2=.5)
m=mod('Barrera'); COL['Barrera']=[('box',(0,0,2),(8,1,4),0)]
for q in range(5): m.box((-3.2+q*1.6,0,3),(1.6,.5,1.3),P['blanco'] if q%2 else P['rojo'],0)
for sx in(-1,1): m.box((sx*3,0,1.5),(.5,.6,3.2),P['gris2'],0); m.box((sx*3,0,.2),(.7,2.6,.4),P['gris2'],0); m.ball((sx*3,0,4),.6,P['amar'],1)
m=mod('Jardinera'); m.box((0,0,.9),(12,5,1.8),P['borde'],.4); m.box((0,0,1.75),(10.8,3.8,.5),P['pasto'],0); COL['Jardinera']=[('box',(0,0,.9),(12,5,1.8),0)]
for q in range(5): m.ball((-4.4+q*2.2,.6*(-1)**q,2.4),1.25,P['pasto2'],1,(1,1,.8),.2,fn=hoja('#379E3F','#93E35F',1.4,3.4),smooth=False); m.ball((-3.6+q*1.9,-1.0,2.6),.5,[P['rojo'],P['amar'],P['rosa'],P['mor'],P['blanco']][q],1)
m=mod('ManoChica'); m.add(capsulas([((0,0,-2),(0,0,5),1.7,1.5),((0,0,5),(0,0,6.6),2.0,2.1),((-1.6,0,7),(-2.3,-.6,10.2),.75,.65),((-.5,0,7.4),(-.7,-.8,11.2),.8,.68),((.7,0,7.4),(.9,-.7,11),.8,.68),((1.7,0,7),(2.5,-.4,9.8),.72,.62),((-1.7,-.4,5.4),(-3.6,-1.2,7),.75,.65)],.36,4,.1),M(),P['zom'],True,fn=lambda f,c:V(hx(P['mor']) if f.calc_center_median().z<2.6 else mix(hx(P['zom2']),hx(P['zom']),min(1,f.calc_center_median().z/9))))
for q in range(8): a=q*.785; m.ball((2.3*cos(a),2.3*sin(a),.2),1.1,mix(hx(P['tierra']),hx(P['tierra2']),R.random()),1,(1,1,.7),.4,smooth=False)
COL['ManoChica']=[('cyl',(0,0,4),(4.4,4.4,8),0)]
m=mod('Brote')   # enredadera morada con botones verdes
for a0,h_,cu in((0,11,1),(2.1,8,-1),(4.2,6.4,1)):
    pts=[]; r_=1.5
    for q in range(7): t=q/6; pts.append(V((cos(a0)*(1.2+3.2*t*t)+cu*sin(t*5)*1.1*t,sin(a0)*(1.2+3.2*t*t)+cos(t*5)*t,h_*sin(t*2.2)/.98-.4)))
    for q in range(6): m.tubo([pts[q]-(pts[q+1]-pts[q])*.12,pts[q+1]],1.2*(1-q/8),P['mor'] if q%2 else '#8E63E6',6)
    m.ball(pts[-1],1.0,P['limo'],1)
for q in range(7): a=q*.9; m.ball((2.2*cos(a),2.2*sin(a),.2),1.2,P['mor2'],1,(1,1,.6),.3)
COL['Brote']=[('cyl',(0,0,4),(5.4,5.4,8),0)]
m=mod('Trampolin'); m.cyl((0,0,.8),4.6,1.3,P['mor'],14); m.toro((0,0,1.45),3.9,.6,P['amar'],14,4); m.bm.normal_update(); bmesh.ops.delete(m.bm,geom=[f for f in m.bm.faces if f.normal.z<-.2],context='FACES')
cara(m,[(3.5*cos(i*pi/6),3.5*sin(i*pi/6),1.5) for i in range(12)],P['marino']); [cara(m,[(r_*cos(a*pi/5),r_*sin(a*pi/5),1.56) for r_,a in((1.5,i),(2,i),(2,i+1),(1.5,i+1))],P['zom']) for i in range(10)]; COL['Trampolin']=[('cyl',(0,0,.7),(9.2,9.2,1.3),0)]
def tramp(T): I.append(('Trampolin',T)); marca('Trampolin','',T,(0,0,1.5))
m=mod('Lanzador'); m.cyl((0,0,.6),4.4,1,P['nar'],24,bev=.2); m.cyl((0,0,1.15),3.4,.3,P['blanco'],24,bev=.08); COL['Lanzador']=[('cyl',(0,0,.6),(8.8,8.8,1.2),0)]
for q in range(2): m.ext([(-2,-1.6+q*1.9),(0,-.1+q*1.9),(2,-1.6+q*1.9),(2,-.6+q*1.9),(0,.9+q*1.9),(-2,-.6+q*1.9)],.16,P['rojo'],M.Translation((0,-.2,1.3)))
def lanza(i,A,B):
    d=B.to_translation()-A.to_translation(); I.append(('Lanzador',M.Translation(A.to_translation())@M.Rotation(atan2(d.y,d.x)-pi/2,4,'Z'))); marca('LanzadorA',i,A,(0,0,1.4)); marca('LanzadorB',i,B)
pt=mod('PosteTirolesa'); pt.cyl((0,0,4.6),.7,9.2,P['rojo'],12); pt.cyl((0,0,.4),2,.8,P['marino'],16,bev=.15); pt.ball((0,0,9.6),1,P['amar'],2); pt.cyl((0,0,5),.74,1.2,P['blanco'],12); pt.cyl((0,0,2.4),.74,1.2,P['blanco'],12); COL['PosteTirolesa']=[('cyl',(0,0,4.6),(1.5,1.5,9.2),0)]
def tirolesa(i,A,B):
    a_=atan2(B.y-A.y,B.x-A.x); T=tr(A.x,A.y,A.z,a_); ja.m.box((-.6,0,2.2),(6.4,6,4.4),P['rojo'],.3,m=T); ja.m.box((-.6,0,4.42),(5.6,5.2,.2),P['blanco'],0,m=T); ja.c.append(('box',tuple(T@V((-.6,0,2.2))),(6.4,6,4.4),a_))
    for q in(-1,1): ja.m.box((-.6,q*4.2,1.1),(4,2.6,2.2),P['amar'],.2,m=T); ja.c.append(('box',tuple(T@V((-.6,q*4.2,1.1))),(4,2.6,2.2),a_))
    A=A+V((0,0,4.4))
    d=(B-A); u=V((d.x,d.y,0)).normalized(); I.append(('PosteTirolesa',M.Translation(A-u*3))); I.append(('PosteTirolesa',M.Translation(B+u*4))); PLA.tubo([A-u*3+V((0,0,8.4)),B+u*4+V((0,0,8.4))],.2,P['marino'],5); marca('TirolesaA',i,M.Translation(A)); marca('TirolesaB',i,M.Translation(B))
def kay(n,f,largo):
    before=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=os.path.abspath(f)); new=[o for o in bpy.data.objects if o not in before]; m=mod(n); bpy.context.view_layer.update()
    for o in new:
        if o.type!='MESH': continue
        me=o.data; img=[x.image for x in me.materials[0].node_tree.nodes if x.type=='TEX_IMAGE'][0]; W_,H_=img.size; px=img.pixels[:]; uv=me.uv_layers.active.data; b=bmesh.new(); b.from_mesh(me); b.faces.ensure_lookup_table(); cols=[]
        for p in me.polygons: u=sum((uv[l].uv for l in p.loop_indices),V((0,0)))/len(p.loop_indices); q=(int((u.y%1)*H_)%H_*W_+int((u.x%1)*W_)%W_)*4; cols.append(tuple(px[q:q+3]))
        n0=len(m.bm.faces); m.add(b,o.matrix_world.copy(),(1,1,1),True); m.bm.faces.ensure_lookup_table()
        for i_,c in enumerate(cols): m.bm.faces[n0+i_][m.col]=V(c)
    vs=m.bm.verts; lo=V([min(v.co[i] for v in vs) for i in range(3)]); hi=V([max(v.co[i] for v in vs) for i in range(3)]); k=largo/max(hi-lo); ce=(lo+hi)/2
    for v in vs: v.co=(v.co-V((ce.x,ce.y,lo.z)))*k
    for o in new: bpy.data.objects.remove(o)
    s=(hi-lo)*k; COL[n]=[('box',(0,0,s.z/2),(s.x,s.y,s.z),0)]; return s
KD=glob.glob(RAIZ+'/modelos-3d/plaza/kaykit/*/addons/*/Assets/gltf')[0]; TAM={}
for n,f,l_ in(('Taxi','car_taxi',16),('Auto','car_hatchback',15),('Camioneta','car_stationwagon',16.5)): TAM[n]=kay(n,KD+'/'+f+'.gltf',l_)
# coches volteados y camión atravesado (dibujados en su lugar)
vo=Zona('Volcados')
def volcado(n,x,y,rz,giro,z=0):
    s=TAM[n]; h=s.z if abs(giro)>2.5 else s.x; mt=tr(x,y,z,rz)@M.Translation((0,0,h/2))@M.Rotation(giro,4,'Y')@M.Translation((0,0,-s.z/2)); copia(vo.m,Ms[n],mt); w=(s.x if abs(giro)>2.5 else s.z); vo.sol('box',(x,y,z+h/2),(w,s.y,h),rz)
volcado('Taxi',-17,-46,.5,pi); volcado('Auto',44,14,2.0,pi/2); volcado('Camioneta',-9,-108,1.2,pi); volcado('Taxi',112,-22,.6,-pi/2); volcado('Auto',-40,46,.9,pi)
bus(vo.m,tr(-37,-109,4.4,2.8)@M.Rotation(pi/2,4,'X')@M.Translation((0,0,-5)),'#FF9A3C'); vo.sol('box',(-37,-109,4.6),(27,9.6,9.2),2.8)
# ============================================================ colocar
for d,k in((20,0),(68,1),(112,0),(160,1),(200,0),(340,1),(248,0),(292,1)): pol('Banca',29.4,d,None) if k==0 else pol('Jardinera',27.6,d)
for d in(35,82,125,172,215,325,262.5+17,349): farola(60.3 if d in(35,125,215,325) else 60.6,d)
for d in(22,68,112,158,202,248,303,340): farola(103.6 if d not in(303,) else 103.2,d)
for d in(12,33,57,78,102,123,147,168,192,213,237,253,283,304,327,348): farola(132.2,d)
JAR=[(65,14.5),(65,75),(64.5,104.5),(65,165),(64.5,194.5),(65,255.5),(64,284.6),(102.4,14),(102.4,76),(102.4,190),(102.4,262),(102.4,346)]
for r_,d in JAR: pol('Jardinera',r_ if r_<70 else 101.6,d)
AR=[('ArbolB',60.9,28),('ArbolA',60.9,62),('ArbolB',61,118),('ArbolB',61,208),('ArbolA',61,242),('ArbolA',100.5,70),('ArbolB',101,20),('ArbolB',100.5,166),('ArbolA',101,196),('ArbolB',101,256),('ArbolA',101,315),('ArbolB',101,284)]
for n,r_,d in AR: pol(n,r_,d,R.uniform(0,360),.1,R.uniform(.85,1.0))
for i in range(15):  # hilera frente al contorno
    a=rad(6+i*24); r_=rout(a)-6.5; dd=deg(a)
    if 38<dd<52 or 305<dd<325 or 218<dd<232 or abs(dd-135)<24: continue
    pol(['ArbolA','Pino','ArbolB','ArbolB'][i%4],r_,dd,R.uniform(0,360),.1,R.uniform(.85,1.05))
def enT(n,T,x,y,z=.2,rz=0,s=1): I.append((n,T@M.Translation((x,y,z))@M.Rotation(rz,4,'Z')@M.Scale(s,4)))
for n,x,y,s in(('ArbolA',-50,-24,1.1),('ArbolB',-52,2,1.1),('Pino',-44,20,1.2),('ArbolB',-36,34,1),('Pino',-20,43,1.2),('ArbolA',2,45,1.1),('ArbolB',20,42,1.1),('Pino',38,30,1.15),('ArbolA',46,14,1.1),('ArbolB',52,-6,1),('ArbolB',22,-34,1),('ArbolA',-14,-38,.95),('Pino',56,-26,1)): enT(n,TQ,x,y,.2,R.random()*6,s)
for x,y in((-20,-28),(14,-33),(27,-26),(-30,-32),(38,2),(-48,-34),(48,24),(-26,34)): enT('Arbusto',TQ,x,y,.2,R.random()*6,1.3)
for i in range(9): a=i*.698+.2; rr=[34.4,25.6][i%2]; (abs(sin(a+pi/2))<.96 or sin(a)>0) and enT(['FloresA','FloresB'][i%2],TQ,rr*cos(a)*1.0,8+rr*sin(a),[.2,4][i%2],a+pi/2,1)
for n,x,y,z_,rz in(('Auto',-20.8,3,10.1,0),('Taxi',5,3,10.1,pi),('Auto',21,3,0.1,0),('Auto',-3.8,3,.1,pi),('Taxi',13,5,20.1,0),('Auto',-20.8,2,20.1,pi)): enT(n,TG,x,y,z_,rz)
enT('Taxi',TL,15,-29,.1,0)
for x,y,rz in((-21,-69,20),(28,-109,-15),(14,-92,40),(-24,-122,-20),(64,2,80),(78,14,110),(-76,14,70),(-68,-14,100),(-12,72,10),(20,90,-25),(-34,28,40),(120,24,75),(-122,-30,110),(-26,121,12),(134,-34,85)): pon('Barrera',x,y,.0,rad(rz))
for x,y in((-8,-66),(8,-73),(-3,-80),(22,-126),(-30,-116),(60,-9),(72,18),(-60,-10),(-72,16),(4,74),(14,96),(36,-34),(-30,33),(-37,36),(126,18),(-116,-36),(96,96),(106,72),(72,112),(28,-20)): copia(vo.m,Ms['Cono'],tr(x,y,0,R.random()*3))
for x,y,rz in((-24,-62,.4),(24,-54,-.3),(74,9,1.6),(-66,-22,-1.6),(-22,66,3),(10,66,2.8),(-46,-124,.6),(130,-24,1.4),(-134,24,-1.4)): pon('ManoChica',x,y,.0,rz,R.uniform(.85,1.15))
for x,y,rz in((22,24,0),(-28,-3,1),(38,-52,2),(-70,-3,.5),(72,-9,1.2),(-20,104,2),(102,-52,.8),(-150,-84,3),(56,134,1),(-60,170,2),(160,56,.4)): pon('Brote',x,y,.0,rz,R.uniform(.8,1.1))
m=mod('Nube')
for x,y,z_,r_ in((0,0,0,7),(8,1,-1.4,5.4),(-8,-1,-1.6,5),(3.5,-3,2.6,5),(-4,2,2,4.6)): m.ball((x,y,z_),r_,'#FFFFFF',2,(1,.8,.72),.12)
for q in range(7): a=q*.898+.1; pon('Nube',340*cos(a),340*sin(a),R.uniform(120,190),R.uniform(0,6),R.uniform(1.3,2.4))
m=mod('GloboA'); b=bmesh.new(); N=20; K=12; G=[]
for j in range(K+1): u=j/K; ang=pi*(1-u); rr=9*sin(ang)**.9 if u>.5 else 9*sin(pi*min(1,u))**.8; rr=max(rr,1.9 if u<.5 else .01); G.append([b.verts.new((rr*cos(i*2*pi/N),rr*sin(i*2*pi/N),-9.5+u*20)) for i in range(N)])
for j in range(K):
    for i in range(N): b.faces.new((G[j][i],G[j][(i+1)%N],G[j+1][(i+1)%N],G[j+1][i]))
m.add(b,M(),P['mor'],True,fn=lambda f,c:V(hx((P['mor'],P['amar'])[int((deg(atan2(f.calc_center_median().y,f.calc_center_median().x))+360.001)//36)%2]))); m.box((0,0,-15),(3.4,3.4,2.8),P['madera'],.25)
for sx in(-1,1):
    for sy in(-1,1): m.tubo([(sx*1.5,sy*1.5,-13.6),(sx*1.7,sy*1.7,-9)],.1,P['madera2'],5)
for x,y,z_,s in((-120,190,105,1.5),(200,60,120,1.3)): pon('GloboA',x,y,z_,0,s)
MOVILES.append(dict(n='GloboA',Kind='Slide',Offset=[0,0,9],Period=10,nota='sube y baja'))
# ---- terrazas y jardines para que ninguna banqueta quede vacía
m=mod('Mesa'); m.cyl((0,0,2.6),2.5,.4,P['blanco'],14); m.cyl((0,0,5),.25,10,P['madera2'],6); COL['Mesa']=[('cyl',(0,0,1.4),(5,5,2.8),0)]
for q in range(8): a=q*pi/4; cara(m,[(0,0,11.6),(5*cos(a),5*sin(a),8.8),(5*cos(a+pi/4),5*sin(a+pi/4),8.8)],P['rojo'] if q%2 else P['blanco']); cara(m,[(5*cos(a+pi/4),5*sin(a+pi/4),8.8),(5*cos(a),5*sin(a),8.8),(0,0,11.2)],'#F7D9C4'); cara(m,[(5*cos(a),5*sin(a),8.1),(5*cos(a+pi/4),5*sin(a+pi/4),8.1),(5*cos(a+pi/4),5*sin(a+pi/4),8.8),(5*cos(a),5*sin(a),8.8)],P['blanco'] if q%2 else P['rojo'])
for q in range(3): a=q*2.1; m.cyl((3.9*cos(a),3.9*sin(a),1.1),1,2,P['teal'],10,r2=.8)
for r_,d in((172,247),(178,254),(172,196),(180,203),(188,191),(174,13),(183,20),(172,340),(184,346),(174,74),(184,68),(186,107),(180,166),(172,284),(182,290),(92,108)): pol('Mesa',r_,d,d*3)
ja=Zona('Jardines'); 
def jardin(d,r_,w,dd,n1,n2):
    T=TP(d,r_); pts=[(x*(w/2)*1.0,y*(dd/2)) for x,y in((cos(a)*abs(cos(a))**-.35 if abs(cos(a))>.01 else 0,sin(a)*abs(sin(a))**-.35 if abs(sin(a))>.01 else 0) for a in(2*pi*i/28 for i in range(28)))]
    ja.m.ext(pts,1.1,P['borde'],T,bev=.2); ja.m.ext([(x*(1-1.6/w),y*(1-1.6/dd)) for x,y in pts],1.3,P['pasto'],T,bev=.12); ja.c.append(('box',tuple(T@V((0,0,.6))),(w*.93,dd*.93,1.3),rad(d)-pi/2))
    enT(n1,T,-w*.25,0,1.2,d,.95); enT(n2,T,w*.25,0,1.2,d*2,.95); 
    for q in range(3): ja.m.ball((-3+q*3,.8,2.1),[1.5,2.1,1.6][q],P['pasto2'],2 if q==1 else 1,(1,1,.85),.25,m=T,fn=hoja('#379E3F','#93E35F',1,4),smooth=False)
    for q in range(7): ja.m.ball((-w*.4+q*w*.133,-dd*.3+.4*(-1)**q,1.75),.62,[P['rojo'],P['amar'],P['rosa'],'#9A7BFF'][(q+int(d))%4],1,(1,1,.7),m=T)
for d,r_,w,dd,a_,b_ in((272,182,28,9,'ArbolB','ArbolA'),(241,184,22,9,'ArbolA','Pino'),(184,184,26,9,'ArbolA','ArbolB'),(209,186,22,9,'Pino','ArbolB'),(353,184,26,9,'ArbolB','Pino'),(334,190,20,9,'ArbolA','ArbolB'),(27,190,22,9,'Pino','ArbolA'),(95,184,28,9,'ArbolB','ArbolA'),(118,196,20,9,'ArbolA','Pino'),(296,190,22,9,'ArbolA','ArbolB'),(63,192,20,9,'ArbolB','Pino')): jardin(d,r_,w,dd,a_,b_)
# ---- barras giratorias: hay que saltarlas o rodearlas
gi=mod('Giro')
for q in range(7): gi.cyl((-7.2+q*2.4,0,0),.65,2.4,P['rojo'] if q%2 else P['blanco'],12,rot=(0,pi/2,0))
for sx in(-1,1): gi.ball((sx*8.6,0,0),1.05,P['amar'],2)
gi.cyl((0,0,.4),1.1,2.2,P['amar'],14,bev=.2)
for x,y in((24,-152),(-167,32),(158,-28),(-12,160)):
    T=tr(x,y); ja.m.cyl((x,y,.25),11,.3,P['mor'],32,bev=.1); ja.m.cyl((x,y,.32),10,.3,'#A98BF0',32,bev=.05); ja.m.cyl((x,y,.38),4,.3,P['blanco'],24,bev=.05); ja.m.cyl((x,y,.9),1.6,1.4,P['marino'],16); ja.sol('cyl',(x,y,1.2),(3,3,2.4)); I.append(('Giro',tr(x,y,2.2)))
MOVILES.append(dict(n='Giro',Kind='Spin',Speed=1.1,Knock=26,nota='barra a 2.2 de altura, gira sobre su centro y empuja; se salta'))
# ---- juegos de transporte
for T in(TP(182,98),tr(14.7,-99),TP(352.5,97),TP(93,98),TP(315,64),tr(-.7,-28),tr(-121,-66),TP(151,63),TP(312,139),TL@tr(38,9.2),TQ@tr(-20,-34),TP(8,152),TP(254,190),TP(194,168),TP(76,188),TP(104,180),TP(27,150),tr(75,-129),TP(344,196),TP(318,218),TP(225,204),TP(45,222),TP(152,206),tr(-95,161),TP(18,186),tr(-14,-186),tr(-134,180),tr(-45,91.5),tr(-169.5,152.5),tr(112,186),tr(-41.8,-91),tr(178,-100),tr(178,116),tr(-186,24),tr(134,-176)): tramp(T)
lanza(1,tr(18.6,17.2),TS@M.Translation((4,-6,20))); lanza(2,TP(343,150),TG@M.Translation((-5,-2,20))); lanza(3,TP(170,146),M.Translation((-121,141,8))); lanza(4,TL@tr(-26,-36),TL@M.Translation((-20,2,14))); lanza(5,tr(-38,3),TC@M.Translation((14,-6,20))); lanza(6,tr(56,142),TO@M.Translation((-14,2,20)))
lanza(7,tr(50,-181),TG@M.Translation((22,-8,20))); lanza(8,tr(-112,-184),TL@M.Translation((-6,3,14)))
tirolesa(1,TM@V((-22.5,11.4,20)),V((-152,-58,0))); tirolesa(2,TO@V((17,-10,30)),TG@V((-32,-13,20))); tirolesa(3,TPZ@V((-6,13,20)),V((60,-150,0))); tirolesa(4,TO@V((-1,20,30)),TP(84,184).to_translation())
# ---- apariciones y power-ups
for x,y in((20,-14),(-19.3,17.4),(-3,28),(25,1.5)): marca('Spawn','',M.Translation((x,y,0)))
for d,r_ in((225,57),(300,62),(38,60),(143,62),(278,148),(300,138),(330,136),(20,150),(75,146),(105,150),(160,150),(205,152)): marca('Spawn','',TP(d,r_))
for T in(TC@M.Translation((0,-12.4,0)),TS@M.Translation((0,-2,0)),TM@M.Translation((18,8,20)),TPZ@M.Translation((6,-1,20)),TG@M.Translation((28,-2,10)),TO@M.Translation((8,12,30)),TQ@M.Translation((0,8,12.6)),TL@M.Translation((8,0,0))): marca('Buff','',T)
# ============================================================ detalle: interiores
# Va al final y sin usar R, para que lo demás salga idéntico.
def luzt(T,x,y,z,w,d): cara(VEN,[(x-w/2,y-d/2,z),(x-w/2,y+d/2,z),(x+w/2,y+d/2,z),(x+w/2,y-d/2,z)],'#FFF6D6',T)
def lampara(m,T,x,y,z,techo_,col): m.cyl((x,y,z),1.7,1.5,col,8,r2=.5); m.box((x,y,(z+techo_)/2),(.2,.2,techo_-z),P['marino'],0); luzt(T,x,y,z-.8,1.8,1.8)
def cajon(Z,x,y,z,w,d,h,col,frutas,r_=1.0,rz=0):
    Z.box((x,y,z+h/2),(w,d,h),col,.15,True,rz); mt=tr(x,y,z+h,rz); nx,ny=max(1,int(w/(r_*2))),max(1,int(d/(r_*2)))
    for i in range(nx):
        for j in range(ny): Z.m.ball((-w/2+w*(i+.5)/nx,-d/2+d*(j+.5)/ny,r_*.35),r_,frutas[(i+j)%len(frutas)],1,m=mt)
ZV=P['zom']
def cabeza(m,mt,s=1,brazos=True):
    "zombie asomado: mira a -Y, el origen queda en la orilla de donde se asoma"
    k=mt@M.Scale(s,4); m.ball((0,0,1.7),2.1,ZV,2,(1,.88,.95),m=k)
    for q in(-1,1):
        m.ball((q*.85,-1.65,2.2),.72 if q<0 else .58,'#FFFFFF',1,(1,.6,1),m=k); m.box((q*.8,-2.12,2.15),(.4,.12,.4),'#2B2B3F',0,m=k); m.box((q*2.1,.1,1.7),(.5,.7,1),P['zom2'],0,m=k)
        if brazos: m.box((q*2.6,-1.2,-.1),(1.3,1.7,.8),P['zom2'],.2,m=k)
    m.box((0,-1.85,.95),(1.5,.3,.7),'#4A2140',0,m=k); m.box((.3,-2.02,1.1),(.4,.12,.4),P['una'],0,m=k)
mano=Mod('mano'); mano.add(capsulas([((0,0,-1),(0,0,4),1.35,1.2),((0,0,4),(0,0,5),1.6,1.7),((-1.3,0,5.4),(-1.9,-.5,7.8),.62,.55),((-.4,0,5.7),(-.6,-.7,8.6),.65,.56),((.6,0,5.7),(.8,-.6,8.4),.65,.56),((1.4,0,5.4),(2.1,-.3,7.5),.6,.52),((-1.4,-.3,4.2),(-3,-1,5.6),.62,.55)],.42,4,.055),M(),ZV,True,fn=lambda f,c_:V(hx(P['mor']) if f.calc_center_median().z<1.6 else mix(hx(P['zom2']),hx(ZV),min(1,f.calc_center_median().z/7))))
def flecha(m,x,y,z,ang,s,col): m.ext([(x_*s,y_*s) for x_,y_ in((-2,-.6),(.4,-.6),(.4,-1.5),(2.2,0),(.4,1.5),(.4,.6),(-2,.6))],.06,col,tr(x,y,z,ang))
# ---- súper: montaña de fruta tras el vidrio, refrigerador, pan y letreros colgados
s_.box((0,-14.6,1.25),(12,2.2,2.5),P['madera'],.2,True)
for f in range(3):
    for q in range(5-f): s_.m.ball((-4.6+f*1.15+q*2.3,-14.6,3.3+f*1.75),1.15,[P['nar'],P['rojo'],'#7DCB3F'][f],2)
s_.box((24.9,-10.3,4.2),(1.8,9.6,8.4),P['blanco'],.3,True); cara(VEN,[(23.96,-6,1.2),(23.96,-14.6,1.2),(23.96,-14.6,7.6),(23.96,-6,7.6)],'#DFF6FF',TS)
for z_ in range(3):
    s_.m.box((23.85,-10.3,1.3+z_*2.1),(.5,8.6,.2),P['gris'],0)
    for q in range(5): s_.m.box((23.75,-13.7+q*1.7,2.1+z_*2.1),(.7,1.0,1.4),[P['rojo'],P['amar'],P['teal'],P['rosa'],P['mor']][(q+z_*2)%5],0)
s_.box((-24.5,-10,1.6),(2.4,10,3.2),P['madera'],.25,True); s_.m.box((-24.9,-10,5.6),(1.4,10,.4),P['madera2'],0); s_.sol('box',(-24.9,-10,5.6),(1.4,10,.4))
for q in range(4): s_.m.ball((-24.4,-13.4+q*2.3,3.6),1.0,'#E3A05C',1,(1,1,.7)); s_.m.box((-24.7,-13.4+q*2.3,6.4),(1,1.5,1.2),['#F0C27A','#C9824A'][q%2],0)
for x,cc,fr in((-10.3,P['rojo'],P['amar']),(0,P['teal'],P['nar']),(10.3,P['mor'],'#7DCB3F')):
    s_.m.cyl((x,-4.6,12.4),2.3,.5,cc,12,rot=(pi/2,0,0),smooth=False); s_.m.ball((x,-5,12.2),1.35,fr,1,(1,.5,1)); s_.m.box((x+.3,-5.2,13.8),(1,.3,.5),P['pasto2'],0,(0,-.5,0)); s_.m.box((x,-4.6,16.8),(.25,.25,4),P['marino'],0)
for x in(-15.5,0,15.5): luzt(TS,x,-9,18.7,8,2.4); luzt(TS,x,8,18.7,8,2.4)
# ---- cine: máquina de palomitas, menú con luz, alfombra, telón y dos zombies viendo la función
c.m.box((0,-8.4,8),(4.4,2.6,.7),P['rojo'],.2); c.m.box((0,-8.4,4.6),(4.4,2.6,.6),P['rojo'],.1)
for sx in(-1,1):
    for sy in(-1,1): c.m.box((sx*2,-8.4+sy*1.1,6.3),(.3,.3,3),P['amar'],0)
for q in range(5): c.m.ball((-1.2+(q%3)*1.2,-8.8+(q//3)*.9,5.5+(q//3)*.5),.95,'#FFF3B8',1)
for q in(-1,1): c.m.cyl((q*6.2,-8.8,5.4),.6,2.2,P['teal'] if q<0 else P['rosa'],8,r2=.8); c.m.box((q*6.2+.2,-8.8,7),(.18,.18,1.6),P['blanco'],0)
c.m.box((0,-4.3,11.6),(17,.5,4.6),P['marino'],.2)
for q,cc in enumerate((P['rojo'],P['amar'],P['teal'])): cara(VEN,[(-7.6+q*5.2,-4.6,9.8),(-3+q*5.2,-4.6,9.8),(-3+q*5.2,-4.6,13.4),(-7.6+q*5.2,-4.6,13.4)],P['blanco'],TC); c.m.box((-5.3+q*5.2,-4.75,11.3),(1.5,.2,2),cc,0); c.m.box((-5.3+q*5.2,-4.8,12.5),(1.9,.2,.5),'#FFF3B8' if q!=1 else P['marino'],0)
for sx in(-1,1):
    cara(c.m,[(x_,y_,.24) for x_,y_ in((sx*14.5-3,-15.8),(sx*14.5+3,-15.8),(sx*17+3,-3),(sx*17-3,-3))],P['rojo']); cara(c.m,[(x_,y_,.24) for x_,y_ in((sx*17-3,-3),(sx*17+3,-3),(sx*17+3,12),(sx*17-3,12))],P['rojo'])
c.m.box((0,15,17.6),(25,1.4,2.2),P['rojo'],.4)
for q in range(4): c.m.cyl((-11.8+q%2*1.3+(q//2)*22.3,15,10),.75,14,esc(hx(P['rojo']),.88 if q%2 else 1),6)
for q,(x,y) in enumerate(((-4.74,5.2),(1.58,.6))):
    mt=tr(x,y+.1,3.6,pi); cabeza(c.m,mt,.85,False); c.m.box((0,-2,2.1),(3.2,.3,1.1),P['blanco'],0,m=mt@M.Scale(.85,4)); [c.m.box((k*.8,-2.2,2.1),(1.2,.15,.75),P['rojo'] if k<0 else P['cielo'],0,m=mt@M.Scale(.85,4)) for k in(-1,1)]
for x in(-14.5,0,14.5): luzt(TC,x,-10,18.7,7,2.2)
# ---- pizzería: bancas junto al vidrio, menú, lámparas, cajas y el chef zombie
for sx in(-1,1): p_.box((sx*11.8,-9.5,1.1),(1.9,9,2.2),P['rojo'],.3,True); p_.box((sx*12.5,-9.5,3.4),(.6,9,2.6),'#C93B34',.2,True)
for x,y in((-8.5,-9),(8.5,-9),(-8.5,10)): lampara(p_.m,TPZ,x,y,11.5,18.8,P['rojo'])
p_.m.box((-9.6,15.5,10.6),(6,.5,6),P['marino'],.2); p_.m.cyl((-9.6,15.1,10.6),2.4,.4,'#E8A33D',14,rot=(pi/2,0,0),smooth=False); p_.m.cyl((-9.6,14.95,10.6),2,.4,'#FFD95C',14,rot=(pi/2,0,0),smooth=False)
for q in range(5): a=q*1.257; p_.m.box((-9.6+1.15*cos(a),14.7,10.6+1.15*sin(a)),(.7,.12,.7),P['rojo'],0,(0,a,0))
for q in range(5): p_.m.box((11.2,-14.4,2.5+q*.65),(2.3,2.3,.6),P['blanco'] if q%2 else P['rojo'],0,(0,0,(q%3-1)*.12))
p_.sol('box',(11.4,-14.6,2),(2.6,2,7)); p_.box((11.3,-14.6,1.1),(2.8,2,2.2),P['madera'],.1)
cx,cy=-8.7,13.9; p_.m.box((cx,cy,1.9),(3,2,3.8),P['blanco'],.4); p_.m.box((cx,cy-1.05,2),(1.8,.2,2.4),P['rojo'],0); cabeza(p_.m,tr(cx,cy,3.7),.95); p_.sol('cyl',(cx,cy,4),(3.6,3.6,8)); p_.m.cyl((cx,cy,7.4),1.45,1.6,'#FFFFFF',10); [p_.m.ball((cx+.95*cos(q*2.1),cy+.95*sin(q*2.1),8.7),1.15,'#FFFFFF',1) for q in range(3)]
luzt(TPZ,0,-9,18.7,5,3); luzt(TPZ,0,6,18.7,5,3)
# ---- donas: repisa de donas grandes, bancos, dona de exhibición y una mano que se lleva una
for z_ in(7.6,11.4):
    d_.box((-12,7,z_),(1.8,12,.5),P['blanco'],0,True)
    for q in range(3): d_.m.toro((-11.9,3.2+q*3.8,z_+1.75),1.05,.5,[P['rosa'],'#8A5A3C',P['cielo'],P['amar'],P['mor']][(q+int(z_))%5],10,5,rot=(0,pi/2,0))
for q in range(3): d_.cyl((-2.5,2.6+q*4.4,1.05),.45,2.1,P['gris2'],6); d_.m.cyl((-2.5,2.6+q*4.4,2.3),1.15,.6,P['teal'],10); d_.sol('cyl',(-2.5,2.6+q*4.4,1.3),(2.3,2.3,2.6))
d_.m.toro((7,-9,3.6),1.7,.95,'#FF6FB5',20,8); d_.sol('cyl',(7,-9,3.5),(4,4,1.8))
for q in range(7): d_.m.box((7+1.7*cos(q*.9),-9+1.7*sin(q*.9),4.55),(.7,.22,.2),[P['amar'],P['blanco'],P['cielo']][q%3],0,(0,0,q*2.1))
copia(d_.m,mano,tr(-7.6,-1.2,0,-.3)@M.Scale(.75,4)); d_.sol('cyl',(-7.6,-1.2,3),(2.4,2.4,6)); d_.m.toro((-7.8,-2.0,7),1.0,.48,P['rosa'],10,5,rot=(pi/2,.2,0))
d_.m.box((9.6,15.5,10.6),(5,.5,5),'#C2447E',.2); d_.m.toro((9.6,15.1,10.6),1.3,.6,P['amar'],12,5,rot=(pi/2,0,0))
for x,y in((7,-9),(-6.5,3.4),(-6.5,10.6)): lampara(d_.m,TD,x,y,12.4,18.8,P['teal'])
luzt(TD,1,-6,18.7,5,3); luzt(TD,1,8,18.7,5,3)
# ---- mercado: banderitas, cajones de sandía y naranja, lámparas y tapetes
for y in(-13.5,-5,5,13.5):
    x0=-24
    for q in range(20):
        u=q/20; xx=x0+48*u; zz=15.6-1.7*sin(pi*((u*4)%1)); t=[(xx,y,zz),(xx+2.2,y,zz),(xx+1.1,y,zz-2)]; cc=[P['rojo'],P['amar'],P['teal'],P['rosa'],P['blanco']][q%5]; cara(mm,t[::-1],cc); cara(mm,t,cc)
cajon(m_,21.4,9,0,4.6,4.4,2.6,P['madera'],['#3FA04A','#6CCB4E'],1.1); cajon(m_,2.6,-11.4,0,4.6,4.4,2.4,P['madera2'],[P['nar'],'#FFB13B'],1.1); cajon(m_,-21.4,-9.6,0,4.4,4.4,2.6,P['madera'],[P['mor'],P['rosa']],1.1)
for x,y,cc in((-17,-7,P['rojo']),(-3,-2,P['teal']),(12,-8,P['amar'])): cara(mm,[(x-4.8,y-2.4,.24),(x+4.8,y-2.4,.24),(x+4.8,y+2.4,.24),(x-4.8,y+2.4,.24)],cc); cara(mm,[(x-3.9,y-1.6,.27),(x+3.9,y-1.6,.27),(x+3.9,y+1.6,.27),(x-3.9,y+1.6,.27)],P['blanco'])
for x,y in((-11,-9),(4,9),(20,1)): lampara(mm,TM,x,y,12.6,18.6,P['teal'])
cx,cy=-17,2.2; mm.box((cx,cy,1.9),(3,2,3.8),P['teal'],.4); cabeza(mm,tr(cx,cy,3.9),.95); mm.cyl((cx,cy,7.1),3,.35,P['amar'],12,smooth=False); mm.cyl((cx,cy,7.9),1.5,1.4,P['amar'],10,r2=1.1); m_.sol('cyl',(cx,cy,4),(3.6,3.6,8))
# ============================================================ detalle: cochera y obra
# ---- cochera: escalera del otro lado, caseta, coche en la torre, coches tapados, llantas y pared para esconderse
m=e.m
for y_,z_ in((26,0),(1,10)): e.escalera(42.2,y_,z_,-pi/2,10,7)
e.box((42.2,4.9,9.5),(8.4,8,1),CP,.2,True); e.box((42.2,-20.1,19.5),(8.4,8.4,1),CP,.2,True)
cz=36.2; m.box((16,20,cz+1.6),(13,6.4,3),P['rojo'],.8); m.box((15.4,20,cz+4.2),(7.6,5.8,2.8),P['rojo'],.8); m.box((15.4,20,cz+4.2),(7.9,4.8,1.6),P['vid2'],.1); m.box((15.4,20,cz+4.2),(5.8,6.1,1.6),P['vid2'],.1)
for sx in(-1,1):
    for sy in(-1,1): m.cyl((16+sx*4,20+sy*2.9,cz+.4),1.4,1.1,'#3A3F55',10,rot=(pi/2,0,0)); m.box((16+sx*6.5,20+sy*2.1,cz+1.9),(.3,1.2,.9),P['amar'],0)
e.sol('box',(16,20,cz+2),(13,7,6))
e.box((23,-33.4,3.8),(5.4,5.4,7.6),P['amar'],.3,True); e.box((23,-33.4,8),(6.6,6.6,.9),P['mor'],.3,True)
for q in range(4): cara(VEN,[(-1.9,-2.76,3.6),(1.9,-2.76,3.6),(1.9,-2.76,6.4),(-1.9,-2.76,6.4)],P['vid2'],TG@tr(23,-33.4,0,q*pi/2))
m.box((18.6,-33.4,1.8),(1.4,1.4,3.6),P['marino'],.1); e.sol('box',(18.6,-33.4,1.8),(1.4,1.4,3.6))
for q in range(6): m.box((-1.2-q*2,0,0),(2,.5,.9),P['blanco'] if q%2 else P['rojo'],0,m=tr(18.6,-33.4,3.4)@M.Rotation(rad(48),4,'Y'))
for x,y,n_,cc in((27,17,3,'#4A4F68'),(31,20.6,2,'#3A3F55'),(26.4,22,1,'#4A4F68'),(-33,-22,3,'#3A3F55'),(-28.6,-23.4,2,'#4A4F68')):
    for q in range(n_): m.cyl((x+(q%2)*.3,y,.75+q*1.5),2.1,1.4,cc,10,bev=0); 
    m.cyl((x+((n_-1)%2)*.3,y,n_*1.5-.02),1.1,.1,P['blanco'],8,smooth=False); e.sol('cyl',(x,y,n_*.75),(4.4,4.4,n_*1.5))
e.box((-26,18.4,4.4),(18,1,8.8),P['mor'],.2,True); m.ball((-26,17.9,5),3,ZV,2,(1.2,.12,.9)); [m.ball((-26+q*1.5,17.4,5.6),.9,'#FFFFFF',1,(1,.2,1)) for q in(-1,1)]; [m.box((-26+q*1.4,17.2,5.5),(.5,.1,.5),'#2B2B3F',0) for q in(-1,1)]; m.box((-26,17.4,3.6),(3,.2,.7),'#4A2140',0)
for q in range(3): cara(VEN,[(-33.4+q*2.2,17.85,1.2),(-32.4+q*2.2,17.85,1.2),(-31.2+q*2.2,17.85,2.4),(-32.2+q*2.2,17.85,2.4)],P['limo'],TG)
fu=mod('CocheTapado'); fu.box((0,0,1.9),(7.6,15.4,3.6),P['cielo'],.9); fu.box((0,.6,4.4),(6.4,8.4,2.6),P['cielo'],1.0); COL['CocheTapado']=[('box',(0,0,1.9),(7.6,15.4,3.8),0),('box',(0,.6,4.7),(6,8,2),0)]
for q in(-1,1): fu.box((0,q*3.9,3.75),(7.9,.6,.3),P['amar'],0); [fu.box((q2*3.86,q*3.9,2),(.2,.6,3.4),P['amar'],0) for q2 in(-1,1)]; [fu.cyl((q*3.4,q2*4.8,.7),.8,.9,'#3A3F55',8,rot=(0,pi/2,0)) for q2 in(-1,1)]
for x,y,z_,rz in((-20.8,3,.1,0),(12.6,3,10.1,0),(32.6,-2,20.1,0)): enT('CocheTapado',TG,x,y,z_,rz)
# ---- obra: letrero, franjas, escalera de atrás, montones de tabique, lonas, revolvedora y cono gigante
m=o.m; cartel(TO@M.Translation((4.5,-16.2,37.2)),'OBRA',6.4,P['amar'],P['marino'],None,21,8.4,1.2); o.sol('box',(4.5,-16.2,37.2),(21,1.2,8.4))
for x in(-4,13): o.box((x,-15.6,33.6),(1,1,9),P['marino'],.1,True)
for q in range(7): cara(PLA,[(-5.4+q*2.9,-16.84,33.2),(-4+q*2.9,-16.84,33.2),(-3.2+q*2.9,-16.84,34.4),(-4.6+q*2.9,-16.84,34.4)],P['marino'],TO)
for z_ in(10,20):
    for q in range(17): x=X0+.4+q*3.05; cara(m,[(x,Y0-.64,z_-1.5),(x+1.5,Y0-.64,z_-1.5),(x+2.5,Y0-.64,z_+.1),(x+1,Y0-.64,z_+.1)],P['marino'])
o.escalera(20.6,28.2,0,pi,10,7,c1='#FFD36B',c2='#F2B84B',lado=NAR); o.box((-.6,28.2,9.5),(8,8,1),'#F2B84B',.2,True); o.escalera(-4.6,28.2,10,pi,10,7,c1='#FFD36B',c2='#F2B84B',lado=NAR); o.box((-25.6,28.2,19.5),(8,8,1),'#F2B84B',.2,True)
def tabiques(x,y,z,w,d,n_,rz=0):
    for q in range(n_): m.box((0,0,z+.7+q*1.4),(w-(q%2)*.3,d-(q%2)*.3,1.36),['#E0714F','#C95D40'][q%2],0,m=tr(x,y,0,rz))
    o.sol('box',(x,y,z+n_*.7),(w,d,n_*1.4),rz)
tabiques(-13,9.4,0,13,1.4,5); tabiques(-19.2,3.6,0,1.4,10.2,5); tabiques(9,-5,0,12,1.4,4); tabiques(14.6,13,0,1.4,9,5)
for a_ in((-14,-5,10,5,4.4,3),(12,14,10,5,5,4),(12,-7,10,4.4,4.4,3),(13,2,20,5,4.4,3),(-22,-6,20,4.4,4.4,2)): tabiques(*a_)
for x0_,w_,z_,cc in((-20.5,8.2,19,P['cielo']),(-11.6,7.4,19,'#2FB5E0'),(6,8,29,P['cielo'])):
    p0=[(x0_,Y0-.9,z_),(x0_,Y0-1.3,z_-7.6),(x0_+w_*.3,Y0-1.7,z_-6.8),(x0_+w_*.65,Y0-1.3,z_-8),(x0_+w_,Y0-1.7,z_-7),(x0_+w_,Y0-.9,z_)]; cara(m,p0,cc); cara(m,p0[::-1],esc(hx(cc),.85))
mt=tr(28.6,21.4,0,.5); m.cyl((0,0,4.6),2.9,3.4,P['amar'],12,rot=(.5,0,0),m=mt); m.cyl((0,1.5,7.1),2.9,2.4,NAR,12,r2=1.7,rot=(.5,0,0),m=mt); [m.box((q*3,0,2.2),(.6,1,4.6),P['marino'],0,m=mt) for q in(-1,1)]; m.box((0,0,.5),(6.4,4,.6),P['marino'],.1,m=mt); [m.cyl((q*3.2,-1.4,1),1.1,.6,'#3A3F55',10,rot=(0,pi/2,0),m=mt) for q in(-1,1)]; copia(m,mano,mt@tr(0,1.2,6)@M.Scale(.72,4)); o.sol('cyl',(28.6,21.4,4),(7,7,8))
m.box((-43.4,6,.4),(8.4,8.4,.8),'#FF7A2E',.2); m.cyl((-43.4,6,7.6),3.4,13.6,'#FF7A2E',14,r2=.7); m.cyl((-43.4,6,5.6),2.95,2.6,P['blanco'],14,r2=2.42); m.cyl((-43.4,6,10),2.1,1.8,P['blanco'],14,r2=1.75); o.sol('cyl',(-43.4,6,7),(7,7,14)); o.sol('box',(-43.4,6,.4),(8.4,8.4,.8))
# ============================================================ detalle: sorpresas de zombie
so_=Zona('Sorpresas'); sm=so_.m
mc=mod('Coladera'); mc.cyl((0,0,.1),2.7,.2,P['gris2'],14,smooth=False); mc.cyl((0,0,.16),2.1,.2,'#2B2B3F',12,smooth=False); mc.cyl((3.5,0,1.5),2.3,.4,P['gris'],12,rot=(0,1.15,0),smooth=False); mc.box((3.25,0,1.6),(.3,1.9,.5),P['gris2'],0,(0,1.15-pi/2,0)); copia(mc,mano,M.Translation((-.2,0,0))@M.Scale(.85,4)); COL['Coladera']=[('cyl',(0,0,3),(3.2,3.2,6),0),('box',(3.4,0,1.4),(2,4.2,2.8),0)]
def plasta(T,r_,ojos=True,gota=2.2):
    "mancha verde con ojos; escurre por los lados"
    sm.ext([(r_*(1+.24*sin(3*a+r_)+.1*sin(5*a))*cos(a),r_*(1+.24*sin(3*a+r_)+.1*sin(5*a))*sin(a)) for a in(q*pi/8 for q in range(16))],.45,'#8BE63C',T,bev=.18); sm.ball((r_*.1,r_*.25,.3),r_*.45,'#A6F24E',1,(1,1,.7),m=T)
    if ojos: [sm.ball((q*r_*.24,-r_*.12,r_*.42),r_*.17,'#FFFFFF',1,m=T) for q in(-1,1)]; [sm.box((q*r_*.24,-r_*.28,r_*.44),(r_*.12,.1,r_*.12),'#2B2B3F',0,m=T) for q in(-1,1)]
def chueco(T,txt,fondo,letra,an=.13,z=6.2,size=2.6):
    w=len(txt)*size*.6+2.4; K=T@M.Translation((0,-.5,z))@M.Rotation(an,4,'Y'); sm.box((0,0,0),(w,.6,size*1.6),fondo,.25,m=K); texto(PLA,txt,size,.25,letra,K@M.Translation((0,-.4,0))@FR)
    for q in(-1,1): sm.box((q*w*.3,0,z/2-.2),(.6,.5,z-.4),P['madera2'],0,m=T)
    a=atan2(T[1][0],T[0][0]); so_.sol('box',tuple(T@V((0,-.3,z/2+.8))),(w,1,z+1.6),a)
def asoma(T,x,y,z,rz=0,s=1.0,choque=True,brazos=True):
    mt=T@tr(x,y,z,rz); cabeza(sm,mt,s,brazos)
    if choque: so_.sol('cyl',tuple(mt@V((0,0,1.7*s))),(4*s,4*s,3.8*s))
    return mt@M.Scale(s,4)
def casco(k,col): sm.ball((0,0,3),2.0,col,1,(1,1,.62),m=k); sm.cyl((0,-.3,3),2.35,.3,col,10,smooth=False,m=k)
# coladeras con mano por todo el mapa
for r_,d,g in((45,198,40),(45,332,-60),(110,74,200),(110,163,20),(110,340,90),(66,263,0),(152,125,60),(158,215,200),(150,330,120),(160,10,30),(168,100,300),(165,285,10)): pol('Coladera',r_,d,g,.02)
# coches con plasta
al=lambda n_:TAM[n_].z
for n_,T_,x,y,z_ in(('Auto',TG,-20.8,3,10.1),('Auto',TG,21,3,.1),('Taxi',TG,13,5,20.1),('Taxi',TL,15,-29,.1),('Auto',TG,-3.8,3,.1)): plasta(T_@M.Translation((x,y,z_+al(n_)-.25)),2.7)
# azoteas y locales
k=asoma(TPZ,11.4,-9,20.9,pi/2); k=asoma(TD,-9.6,15,20.9,pi); casco(k,P['rosa'])
k=asoma(TS,-14.2,-2.6,24.2,0,choque=False); k=asoma(TC,PX,PY-2.6,35,0,1.3,False)
k=asoma(TM,23,-12.6,20.9,0); casco(k,P['amar'])
plasta(TPZ@M.Translation((9,8,20.05)),3); plasta(TS@M.Translation((19,3,20.05)),3.2); plasta(TM@M.Translation((-14,-7,20.05)),3); plasta(TC@M.Translation((8,9,20.05)),3.2); plasta(TD@M.Translation((-6,10,20.05)),2.6)
# carrito del súper con pasajero
K=TS@tr(-6,-21.4,0,.35)
for sx in(-1,1): sm.box((sx*1.7,0,2.9),(.25,4.6,2),P['teal'],0,m=K); [sm.ball((sx*1.4,q*1.8,.4),.45,'#3A3F55',1,m=K) for q in(-1,1)]; sm.box((sx*1.5,0,1.2),(.25,4,.3),P['gris2'],0,m=K); sm.box((sx*1.5,2,1.6),(.25,.25,2),P['gris2'],0,m=K)
for q in(-1,1): sm.box((0,q*2.3,2.9),(3.6,.25,2),P['teal'],0,m=K)
sm.box((0,0,2),(3.4,4.6,.25),P['gris2'],0,m=K); sm.box((0,3.2,4.4),(3.6,.4,.4),P['rojo'],0,m=K); asoma(K,0,-.3,3,0,.8,False); so_.sol('box',tuple(K@V((0,.2,2.6))),(4,6,5.2),atan2(K[1][0],K[0][0]))
# cochera, obra, parque y lavado
asoma(TG,-26,27,20.6,pi); asoma(TG,-26,18.4,8.6,0,1,True)
k=asoma(TO,34,-22,3.4,-.4); casco(k,P['amar']); k=asoma(TO,-14,-5,14,0,1); casco(k,P['blanco']); k=asoma(TO,19.6,-14,30.2,.5); casco(k,P['amar'])
k=asoma(TQ,37,-14,.3,0,1.1,True,False); [sm.box((2.75*cos(q*pi/6),2.75*sin(q*pi/6),.5),(1.1,1.55,1.0),P['rojo'] if q%2 else P['blanco'],.15,(0,0,q*pi/6),m=k) for q in range(12)]
k=asoma(TQ,-47,-32,.2,.5); sm.cyl((0,0,4.2),1.1,2.4,P['rosa'],8,r2=.1,m=k); sm.ball((0,0,5.5),.45,P['amar'],1,m=k)
k=asoma(TL,26.6,-7,Hh+.6,0); [sm.ball((x,y,z_),r_,'#F1FBFF',1,m=k) for x,y,z_,r_ in((0,.2,3.6,1.5),(-1.4,-.4,.0,1.3),(1.6,-.6,-.1,1.4),(-2.4,1,.2,1.5),(2.6,1,.1,1.3),(.9,.4,4.4,.9))]
chueco(TC@tr(25.6,-20.6,0,0),'¡BUU!',P['mor'],P['blanco'],.14); chueco(TG@tr(-33,-37,0,-.1),'¡AUCH!',P['amar'],P['marino'],-.13); chueco(TO@tr(-34,-32,0,.2),'¡UPS!',NAR,P['blanco'],.16); chueco(TQ@tr(14,-40,0,.1),'¡SHHH!',P['teal'],P['blanco'],-.12); chueco(TL@tr(-8,-34,0,0),'¡GUÁCALA!',P['rosa'],P['marino'],.1); chueco(TPZ@tr(-9,-22.4,0,.1),'¡MÍA!',P['rojo'],P['blanco'],-.15)
for n_ in('Calles','Aceras','Baba','Grietas','Ventanas','Letras','Placas','Lejos','Focos'): I.append((n_,M()))
for n_,m_1 in Ms.items():
    if n_ in('Nube','GloboA','GruaBrazo','PizzaGira','Tren','PuenteMovil','Lejos'): continue
    m_1.bm.normal_update(); bmesh.ops.delete(m_1.bm,geom=[f for f in m_1.bm.faces if f.normal.z<-.95 and max(v.co.z for v in f.verts)<.35],context='FACES')
ENTERRADAS='Zombie Baba Cine Pizzeria PizzaGira Donas Super Mercado Puentes Cochera Obra GruaBrazo Parque Lavado Metro Volcados Jardines Jardinera Sorpresas ArbolA ArbolB'.split()
def enterradas(m):
    "borra las caras metidas por completo dentro de otra pieza del mismo modelo: no se ven nunca"
    m.bm.faces.ensure_lookup_table(); t=BVHTree.FromBMesh(m.bm,epsilon=0); D=[V((.31,.22,.93)).normalized(),V((-.71,.43,.55)).normalized(),V((.36,-.83,.42)).normalized()]
    def metido(p):
        for d in D:
            o,w=p.copy(),0
            for _ in range(60):
                h,n,i,_l=t.ray_cast(o,d)
                if h is None: break
                w+=1 if n.dot(d)>0 else -1; o=h+d*.004
            if w<=0: return False
        return True
    fuera=[]
    for f in m.bm.faces:
        c=f.calc_center_median(); n=f.normal*.02
        if not metido(c+n): continue
        vs=[v.co for v in f.verts]; pts=[c+(a.lerp(b,i/k)-c)*u+n for a,b in zip(vs,vs[1:]+vs[:1]) for k in[max(1,math.ceil((b-a).length/.8))] for i in range(k) for u in(.97,.6,.3)]
        if all(metido(p) for p in pts): fuera.append(f)
    bmesh.ops.delete(m.bm,geom=fuera,context='FACES'); return len(fuera)
for n_ in ENTERRADAS: print('enterradas',n_,enterradas(Ms[n_]),flush=True)
print('modelado',round(time.time()-t0,1),'triángulos aprox',sum(sum(len(f.verts)-2 for f in Ms[n].bm.faces) for n,_ in I),'mallas',len(Ms),'piezas',len(I),flush=True)
# ============================================================ sombras y salida (mismo formato que la plaza)
out=hornear(Ms,I,ao=not RAPIDO); print('sombras',round(time.time()-t0,1)); v=sys.argv[-1]; tot=0; man=[]
for n,(VV,FF) in out.items():
    parts=[FF[i:i+18000] for i in range(0,len(FF),18000)]
    for j,ff in enumerate(parts):
        us={}; vv=[]
        for tri in ff:
            for k in tri:
                if k not in us: us[k]=len(vv); vv.append(VV[k])
        ff=[[us[k] for k in tri] for tri in ff]
        lo=[min(p[0][i] for p in vv) for i in range(3)]; hi=[max(p[0][i] for p in vv) for i in range(3)]; ce=[(a+b)/2 for a,b in zip(lo,hi)]
        fn=f'{n}_{j}_{v}.mesh'; mesh.write('mallas/'+fn,[(tuple(x-y for x,y in zip(p,ce)),nn,c) for p,nn,c in vv],ff); cn=sum(1 for x,_ in I if x==n); tot+=len(ff)*cn
        man.append(dict(n=n,f=fn,c=ce,t=len(ff),i=[[mt.to_translation().x,mt.to_translation().z,-mt.to_translation().y,mt.to_euler('ZYX').z,mt.to_scale().x] for x,mt in I if x==n]))
cols=[]
for n,mt in I:
    for sh,c,sz,rz in COL.get(n,[]): t_=mt@V(c); k=mt.to_scale().x; cols.append([sh,t_.x,t_.z,-t_.y,mt.to_euler('ZYX').z+rz]+[v_*k for v_ in(sz[0],sz[2],sz[1])])
YA=lambda p:[p[0],p[2],-p[1]]   # Blender -> Roblox
if not PARTE or PARTE[0]==0:
    for d in PUERTAS: d['centro']=YA(d['centro']); d['recorrido']=YA(d['recorrido']); d['medida']=[d['medida'][0],d['medida'][2],d['medida'][1]]
    for d in MOVILES:
        for k in('Pivot','Offset'):
            if k in d: d[k]=YA(d[k])
    json.dump(dict(cols=cols,marcas=[[t_,d_,mt.to_translation().x,mt.to_translation().z,-mt.to_translation().y,mt.to_euler('ZYX').z] for t_,d_,mt in MARCAS],puertas=PUERTAS,moviles=MOVILES),open('extras.json','w'),ensure_ascii=False)
json.dump(man,open('manifiesto%d.json'%(PARTE[0] if PARTE else 0),'w'))
print('triángulos en escena',tot,'mallas',len(man),'piezas',sum(len(m['i']) for m in man),'mayores',sorted([(m['t']*len(m['i']),m['n']) for m in man])[-12:],round(time.time()-t0,1))
