# Mapa "Arcade": una mesa de pinball gigante de noche. Se cruza a lo largo de X y se ve igual desde los dos
# lados: casi todo se pone dos veces, la segunda girada media vuelta (lista LADOS). 1 unidad = 1 stud, Z arriba.
# Diseño: docs/mapas/arcade.md. Usa las herramientas de ../plaza (kit.py y mesh.py). Cómo correrlo: modelar.sh.
import sys,os,json,time
AQUI=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,os.path.join(AQUI,'../plaza'))
from kit import *; import kit,mesh
from math import sin,cos,pi,radians as rad,hypot,atan2
t0=time.time(); bpy.ops.wm.read_factory_settings(use_empty=True); R=random.Random(7)
RAPIDO=bool(os.environ.get('RAPIDO'))
P=dict(noche='#141A47',marino='#1B2360',azul='#24398C',mor='#3A1F7A',mor2='#5A32B0',ciruela='#4A1C66',lila='#A98BFF',cian='#22D8FF',rosa='#FF4FB0',nar='#FF8E2B',amar='#FFD43A',lima='#8CF05A',rojo='#FF4B5C',blanco='#FFF6FF',cromo='#C9D3F2',tinta='#120E33',oro='#FFC02E',oro2='#E08A12')
# Lo que brilla: un modelo por color. La malla va en blanco y el color sale de esta tabla (así puede destellar en blanco).
LUZ=dict(cian=(25,215,255),rosa=(255,50,165),nar=(255,125,25),amar=(255,205,40),mor=(150,80,255),lima=(125,255,70))
Ms={}; I=[]; COL={}; MARCAS=[]; PUERTAS=[]; MOVILES=[]; LANZ=[]; NEON={}
SAL=os.path.join(RAIZ,'build/arcade'); os.makedirs(SAL+'/mallas',exist_ok=True); os.chdir(SAL)
def mod(n): Ms[n]=Mod(n); return Ms[n]
def luz(n,c): NEON[n]=list(LUZ[c]); SINAO.add(n); return mod(n)
def tr(x,y,z=0,rz=0): return M.Translation((x,y,z))@M.Rotation(rz,4,'Z')
def pon(n,T): I.append((n,T))
FR=M.Rotation(pi/2,4,'X')      # pone de pie un dibujo hecho en XY, mirando a -Y
LADOS=[(M(),'nar'),(M.Rotation(pi,4,'Z'),'cian')]   # +X naranja, -X cian
W=(1,1,1)
def marca(t,d,T,p=(0,0,0)): MARCAS.append((t,str(d),T@M.Translation(p)))
def choque(n,f,c,size,rz=0): COL.setdefault(n,[]).append((f,tuple(c),tuple(size),rz))
def solido(f,T,c,size,rz=0): choque('Mesa',f,T@V(c),size,rz+atan2(T[1][0],T[0][0]))   # en coordenadas del mapa
# ------------------------------------------------------------ dibujo
def cara(m,pts,col,mt=None,fn=None):
    b=bmesh.new(); f=b.faces.new([b.verts.new(p) for p in pts]); f.normal_update(); return m.add(b,mt or M(),col,fn=fn)
SEP=lambda z: z*2 if 0<z<.3 else z   # separa las capas del piso para que no parpadeen de lejos
def plano(m,pts,z,col,T=None):
    "dibujo plano visto desde arriba"
    z=SEP(z)
    a=sum(p[0]*q[1]-q[0]*p[1] for p,q in zip(pts,pts[1:]+pts[:1])); pts=pts if a>0 else pts[::-1]
    return cara(m,[(x,y,z) for x,y in pts],col,T)
def caja0(m,c,s,col,mt=None,rz=0): m.box(c,s,col,0,(0,0,rz),m=mt)
def estrella(r,r2=None,n=5,a0=pi/2,x=0,y=0): r2=r2 or r*.5; return [(x+(r if i%2==0 else r2)*cos(a0+i*pi/n),y+(r if i%2==0 else r2)*sin(a0+i*pi/n)) for i in range(2*n)]
def circulo(r,n=24,x=0,y=0): return [(x+r*cos(i*2*pi/n),y+r*sin(i*2*pi/n)) for i in range(n)]
def aro(m,r0,r1,z,col,T=None,n=32,a0=0,a1=2*pi):
    z=SEP(z)
    for i in range(n):
        a,b=a0+(a1-a0)*i/n,a0+(a1-a0)*(i+1)/n; cara(m,[(r0*cos(a),r0*sin(a),z),(r1*cos(a),r1*sin(a),z),(r1*cos(b),r1*sin(b),z),(r0*cos(b),r0*sin(b),z)],col,T)
def raya(m,pts,w,z,col,T=None,cerrada=False):
    "línea plana de ancho w que dobla bien en las esquinas"
    z=SEP(z); n=len(pts); L=[]
    for i,p in enumerate(pts):
        a=V(pts[i-1]) if (i or cerrada) else None; b=V(pts[(i+1)%n]) if (i<n-1 or cerrada) else None; p=V(p)
        d1=(p-a).normalized() if a is not None else (b-p).normalized(); d2=(b-p).normalized() if b is not None else d1; n1=V((-d1.y,d1.x)); n2=V((-d2.y,d2.x)); k=(n1+n2).normalized(); k*=w/2/max(.4,k.dot(n1)); L.append((p-k,p+k))
    for i in range(n if cerrada else n-1): a,b=L[i],L[(i+1)%n]; cara(m,[(*a[0],z),(*b[0],z),(*b[1],z),(*a[1],z)],col,T)
def barra(m,a,b,w,h,col,mt=None):
    "barra cuadrada entre dos puntos"
    a,b=V(a),V(b); d=b-a; q=d.to_track_quat('X','Z').to_matrix().to_4x4(); m.box((0,0,0),(d.length+w*.5,w,h),col,0,m=(mt or M())@M.Translation((a+b)/2)@q)
def cromo(f,c):
    "reflejo pintado: claro arriba, oscuro abajo y una franja rosada en el horizonte"
    f.normal_update(); z=f.normal.z; k=((-1,'#39367A'),(-.35,'#5C4FA8'),(-.05,'#E58AD0'),(.2,'#8FA6E0'),(.6,'#DCE6FF'),(1.01,'#FFFFFF'))
    for (a,ca),(b,cb) in zip(k,k[1:]):
        if a<=z<=b: return mix(hx(ca),hx(cb),(z-a)/(b-a))
    return hx('#8FA6E0')
def esfera(m,c,r,n=16,k=10):
    "bola de cromo quieta: el reflejo va por franjas"
    T_=((-1,'#39367A'),(-.45,'#6A57B8'),(-.1,'#F08AD2'),(.12,'#7E93DC'),(.5,'#C9D6FF'),(1.01,'#FFFFFF')); b=bmesh.new(); bmesh.ops.create_uvsphere(b,u_segments=n,v_segments=k,radius=r)
    def fn(f,_):
        z=(f.calc_center_median().z-c[2])/r
        for (p,a),(q,e) in zip(T_,T_[1:]):
            if p<=z<=q: return mix(hx(a),hx(e),(z-p)/(q-p))
        return hx('#FFFFFF')
    m.add(b,M.Translation(c),W,True,fn=fn)
def barrido(m,L,n,r,col=P['cromo'],cerrado=False,fn=cromo,mt=None):
    "tubo que sigue una lista de (punto, lado, arriba)"
    b=bmesh.new(); G=[[b.verts.new(V(p)+(V(s)*cos(j*2*pi/n)+V(u)*sin(j*2*pi/n))*r) for j in range(n)] for p,s,u in L]
    for i in range(len(G) if cerrado else len(G)-1):
        A,B=G[i],G[(i+1)%len(G)]
        for j in range(n): b.faces.new((A[j],A[(j+1)%n],B[(j+1)%n],B[j]))
    bmesh.ops.recalc_face_normals(b,faces=b.faces[:]); m.add(b,mt or M(),col,True,fn=fn)
def marco(P_,arriba=(0,0,1),cerrado=False):
    "a cada punto de la curva le calcula su lado y su arriba"
    n=len(P_); L=[]
    for i,p in enumerate(P_):
        a=P_[i-1] if (i or cerrado) else p; b=P_[(i+1)%n] if (i<n-1 or cerrado) else p; t=(V(b)-V(a)).normalized(); s=t.cross(V(arriba)); s=s.normalized() if s.length>1e-3 else V((0,1,0)); L.append((V(p),s,s.cross(t)))
    return L
def texto(m,txt,size,h,col,mt,borde=None):
    "letras 3D con pocas caras y sin tapa de atrás"
    cu=bpy.data.curves.new('x','FONT'); cu.body=txt; cu.font=bpy.data.fonts.load(os.path.join(RAIZ,'modelos-3d/plaza/fredoka.ttf'),check_existing=True); cu.size=size; cu.align_x='CENTER'; cu.align_y='CENTER'; cu.extrude=h/2; cu.space_character=1.07; cu.resolution_u=3 if size>12 else 2
    for c,off,dz in(((borde,size*.05,-h*.45),) if borde else ())+((col,0,0),):
        cu.offset=off; o=bpy.data.objects.new('x',cu); bpy.context.collection.objects.link(o); d=bpy.context.evaluated_depsgraph_get(); me=bpy.data.meshes.new_from_object(o.evaluated_get(d)); b=bmesh.new(); b.from_mesh(me); bpy.data.objects.remove(o); bpy.data.meshes.remove(me)
        bmesh.ops.remove_doubles(b,verts=b.verts[:],dist=min(size*.012,h*.4)); b.normal_update(); bmesh.ops.delete(b,geom=[f for f in b.faces if f.normal.z<-.9],context='FACES'); m.add(b,mt@M.Translation((0,0,dz)),c)
# ------------------------------------------------------------ monstruos de pixeles (inventados)
BICHO={
'1':("..X.......X..","..XX.....XX..","...XXXXXXX...","..XXXXXXXXX..",".XXXWWWWWXXX.",".XXWWWKKWWXX.",".XXWWWKKWWXX.",".XXXWWWWWXXX.","XXXXXXXXXXXXX","X.XXKWKWKXX.X","X.XXXXXXXXX.X","..XXX...XXX..","..XX.....XX.."),
'2':("....XXXXX....","..XXXXXXXXX..",".XXXXXXXXXXX.",".XWWWXXXXXXX.","XXWKWXXWWXXXX","XXWWWXXWKXXXX","XXXXXXXXXXXXX","XXKKKKKKKKKXX","XXKWKKWKKWKXX",".XXKKKKKKKXX.","..XXXXXXXXX..","..XX.XX.XXX..",".....X...X..."),
'3':("XX.........XX","XXX.......XXX","XOXXXXXXXXXOX","XXXXXXXXXXXXX",".XXKKXXXKKXX.",".XXKWXXXKWXX.",".XXXXXOXXXXX.","XXXXWKWKWXXXX","X.XXXXXXXXX.X","..XXXXXXXXX..","...XX...XX...","..XXX...XXX..")}
COLB={'1':'#6FE05A','2':'#FF5FB8','3':'#FFA12E'}
def tiras(k):
    F=BICHO[k]
    for j,f in enumerate(F):
        i=0
        while i<len(f):
            q=i
            while q<len(f) and f[q]==f[i]: q+=1
            if f[i]!='.': yield (i+q)/2-len(f)/2,len(F)-j-.5,q-i,f[i],j
            i=q
def tono(k,ch,j,c=None): return {'W':hx('#FFFFFF'),'K':hx('#1A1238'),'O':hx('#FFE2F0')}.get(ch) or esc(hx(c or COLB[k]),1.12-j*.035)
def bicho3d(m,k,px,T,g=3.4,c=None):
    "monstruo con volumen; pies en z=0, mira a -Y"
    for x,z,w,ch,j in tiras(k): e=.5 if ch!='X' else 0; m.box((x*px,-e*px*.4,z*px),(w*px,(g+e*.8)*px,px),tono(k,ch,j,c),0,m=T)
def bicho2d(m,k,px,T,c=None):
    "monstruo plano en XY, centrado abajo"
    for x,z,w,ch,j in tiras(k): cara(m,[((x-w/2)*px,(z-.5)*px,0),((x+w/2)*px,(z-.5)*px,0),((x+w/2)*px,(z+.5)*px,0),((x-w/2)*px,(z+.5)*px,0)],tono(k,ch,j,c),T)
SEG={'0':'abcdef','1':'bc','2':'abged','3':'abgcd','4':'fgbc','5':'afgcd','6':'afgedc','7':'abc','8':'abcdefg','9':'abfgcd'}
def numero(m,txt,h,T,col=W):
    w=h*.52; g=h*.11; pos=dict(a=(0,h/2-g/2,w-g,g),g=(0,0,w-g,g),d=(0,-h/2+g/2,w-g,g),f=(-w/2+g/2,h/4,g,h/2-g),b=(w/2-g/2,h/4,g,h/2-g),e=(-w/2+g/2,-h/4,g,h/2-g),c=(w/2-g/2,-h/4,g,h/2-g))
    for i,ch in enumerate(txt):
        for s in SEG[ch]: x,y,a,b=pos[s]; m.box((x+(i-(len(txt)-1)/2)*h*.74,y,0),(a*.94,b*.94,.5),col,0,m=T)
# ============================================================ la mesa: pisos, hoyo y lados
ME=mod('Mesa'); DI=mod('Dibujos'); SINAO.add('Dibujos')
NE={c:luz('Neon'+c.capitalize(),c) for c in LUZ}
HOYO=(22,62); FONDO=-32
def tinte(x,y):
    "azul en -X, morado en medio y ciruela en +X"
    u=max(-1,min(1,x/150)); return mix(hx('#2B1E6B'),hx('#3E1E66') if u>0 else hx('#17307A'),abs(u))
def suelo(xs,ys):
    for i,(x0,x1) in enumerate(zip(xs,xs[1:])):
        for j,(y0,y1) in enumerate(zip(ys,ys[1:])): plano(ME,[(x0,y0),(x1,y0),(x1,y1),(x0,y1)],0,esc(tinte((x0+x1)/2,0),1.09 if (i+j)%2 else .95))
YS=list(range(-80,81,10)); XM=[62,70,78.5,87,95.5,104,112,120,130,140,150,160,170,180,190]
suelo(XM,YS); suelo([-x for x in XM[::-1]],YS); suelo([-22,-18.5,-10,-1.5,1.5,10,18.5,22],YS)
def pared(a,b,z0,z1,c0,c1,k=4):
    "pared del hoyo con color que baja de c0 a c1; se ve del lado izquierdo de a->b"
    n=max(1,round(hypot(b[0]-a[0],b[1]-a[1])/12))
    for i in range(n):
        p,q=[(a[0]+(b[0]-a[0])*u/n,a[1]+(b[1]-a[1])*u/n) for u in(i,i+1)]
        for j in range(k): s,t=z0+(z1-z0)*j/k,z0+(z1-z0)*(j+1)/k; cara(ME,[(*p,s),(*q,s),(*q,t),(*p,t)],mix(hx(c0),hx(c1),(j+(i%2)*.35)/k))
for T,zc in LADOS:
    t2=lambda x,y: tuple((T@V((x,y,0)))[:2])
    pared(t2(62,-80),t2(62,80),0,FONDO,'#4B2A9C','#1A1048'); pared(t2(22,80),t2(22,-80),0,FONDO,'#4B2A9C','#1A1048')
    pared(t2(62,80),t2(22,80),0,FONDO,'#3A1F7A','#1A1048'); pared(t2(22,-80),t2(62,-80),0,FONDO,'#3A1F7A','#1A1048')
    for i in range(5):
        for j in range(16): plano(ME,[(22+i*8,-80+j*10),(30+i*8,-80+j*10),(30+i*8,-70+j*10),(22+i*8,-70+j*10)],FONDO,'#2A1668' if (i+j)%2 else '#211153',T)
    for x in(62.25,21.75): caja0(NE['rosa'],(x,0,-.12),(.7,160,.5),W,T)                 # orilla del hoyo encendida
    texto(NE['rosa'],'TILT!',25,.6,W,T@M.Translation((44,14,FONDO+.5))@M.Rotation(pi/2,4,'Z'))
    for r_ in(9,13): aro(NE['mor'],r_,r_+.8,FONDO+.2,W,T@tr(42,-58),20)
    plano(DI,circulo(9,20),FONDO+.12,P['tinta'],T@tr(42,-58))
    # pisos que chocan
    solido('box',T,(128,0,-7),(132,168,14)); solido('cyl',T,(22,50,-7),(12,12,14))
    ME.cyl((22,50,-8.06),6,16,'#4B2A9C',20,m=T,fn=lambda f,c:mix(hx('#5A32B0'),hx('#1A1048'),min(1,max(0,-f.calc_center_median().z/16)))); plano(ME,circulo(6,20,22,50),.08,'#4B2A9C',T); aro(NE['amar'],5.4,6.05,.14,W,T@tr(22,50),14,-pi/2,pi/2); plano(DI,estrella(3.2,1.6,x=24.4,y=50),.12,P['amar'],T)
solido('box',M(),(0,0,-7),(44,168,14))
# lado de afuera de la mesa, hasta la alfombra del salón
for q in(-1,1):
    for i in range(20): x=-194.25+i*19.425; cara(ME,[(x,q*84.25,-36),(x+19.425,q*84.25,-36),(x+19.425,q*84.25,14),(x,q*84.25,14)][::-q],mix(hx('#17307A'),hx('#4A1C66'),i/19) if i%2 else mix(hx('#22409A'),hx('#6B2A86'),i/19))
    for i in range(8): y=-84.25+i*21.0625; cara(ME,[(q*194.25,y,-36),(q*194.25,y+21.0625,-36),(q*194.25,y+21.0625,14),(q*194.25,y,14)][::q],['#17307A','#4A1C66'][q>0] if i%2 else ['#22409A','#6B2A86'][q>0])
    for z_ in(-34,-6): caja0(NE['mor'],(0,q*84.4,z_),(389,.5,.8),W); caja0(NE['mor'],(q*194.4,0,z_),(.5,168,.8),W)
    for i in range(15): x=-168+i*24; plano(DI,estrella(6,3),0,[P['amar'],P['rosa'],P['cian']][i%3],M.Translation((x,q*84.4,-20))@M.Rotation(0 if q<0 else pi,4,'Z')@FR)
# ------------------------------------------------------------ bardas y esquinas
b_=mod('Barda'); LB=20
b_.box((0,2,1.1),(LB,4.3,2.2),P['noche'],0); b_.box((0,2.1,7),(LB,3.8,9.8),P['mor'],0); b_.box((0,1.9,12.5),(LB,4.6,1.6),P['mor2'],.3); b_.cyl((0,1.4,13.9),.95,LB,P['cromo'],8,rot=(0,pi/2,0),fn=cromo)
for q in(-1,1):
    b_.box((q*5,.12,7),(8.6,.3,7.4),P['azul'],0)
    for k in range(3): x=q*5-3+k*2.6; cara(b_,[(x-1.1,-.06,3.6),(x+.2,-.06,3.6),(x+1.9,-.06,10.4),(x+.6,-.06,10.4)],[P['rosa'],P['amar'],P['cian']][k],None)
    b_.box((q*9.85,-.05,7),(.9,.5,9.8),P['mor2'],0)
for q in range(5): b_.cyl((-8+q*4,-.45,12.5),.62,.3,'#FFF1B8',8,rot=(pi/2,0,0),smooth=False)
for x in range(-150,151,20):
    pon('Barda',tr(x,80)); pon('Barda',tr(x,-80,0,pi))
for y in range(-40,41,20): pon('Barda',tr(190,y,0,-pi/2)); pon('Barda',tr(-190,y,0,pi/2))
for q in(-1,1): solido('box',M(),(0,q*82,23),(388,4,74)); solido('box',M(),(q*192,0,23),(4,168,74))
e_=mod('Esquina'); A9=[rad(90*i/12) for i in range(13)]
e_.ext([(30*cos(a),30*sin(a)) for a in A9]+[(0,34),(34,34),(34,0)],11.8,P['mor'],bev=0); e_.ext([(29.3*cos(a),29.3*sin(a)) for a in A9]+[(0,34),(34,34),(34,0)],1.4,P['mor2'],M.Translation((0,0,11.8)))
barrido(e_,marco([(28.9*cos(a),28.9*sin(a),13.6) for a in A9]),8,.95); barrido(e_,marco([(28.9*cos(a),28.9*sin(a),7) for a in A9]),8,.6); barrido(e_,marco([(28.9*cos(a),28.9*sin(a),4.2) for a in A9]),8,.6)
for a in A9[::3]: e_.box((29.3*cos(a),29.3*sin(a),6),(1.4,1.4,12),P['azul'],.15,(0,0,a))
for i in range(4):
    a=i*pi/2; cx,cy=[(160,50),(-160,50),(-160,-50),(160,-50)][i]; pon('Esquina',tr(cx,cy,0,a))
    for k in range(5): b=a+rad(9+18*k); solido('box',M(),(cx+31*cos(b),cy+31*sin(b),23),(4,10.6,74),b)
# luz al pie y arriba de la barda, con el color de su zona
for T,zc in LADOS:
    for x0,x1,c in((160,56,zc),(56,0,'rosa')):
        for q in(-1,1):
            for z_,y_ in((2.55,79.7),(11.4,79.55)): caja0(NE[c],((x0+x1)/2,q*y_,z_),(x0-x1,.4,.5),W,T)
    for z_ in(2.55,11.4):
        caja0(NE[zc],(189.6,0,z_),(.4,100,.5),W,T)
        for q in(-1,1):
            pts=[(160+29.7*cos(a),q*(50+29.7*sin(a)),z_) for a in A9[::2]]
            for a,b in zip(pts,pts[1:]): barra(NE[zc],a,b,.45,.5,W,T)
# ============================================================ carriles, topes, dianas y puentes
TOPES=[(106,58),(106,14),(106,-8),(106,-30),(106,-52),(70,18),(70,-11),(70,-40),(70,-66)]
PASO=36; RAMPA=62; ATAJO=-55     # Y de cada camino en la mitad de +X
CAMINO=[(150,PASO),(22,PASO),(-22,-PASO),(-150,-PASO)]
for c in(10,-10,87,-87):
    plano(DI,[(c-8.4,-69),(c+8.4,-69),(c+8.4,69),(c-8.4,69)],.05,'#221049')
    for q in(-1,1):
        plano(DI,[(c+8.4*cos(a),q*(69+8.4*sin(a))) for a in(i*pi/10 for i in range(11))],.05,'#221049'); raya(NE['rosa'],[(c+8.6*cos(a),q*(69+8.6*sin(a))) for a in(i*pi/10 for i in range(11))],.5,.14,W)
        caja0(NE['rosa'],(c+q*8.6,0,.07),(.5,138,.14),W)
    for k in range(-6,7):
        y=k*10.6
        if k==0: plano(DI,circulo(3.4,16,c,0),.1,P['cromo']); plano(DI,circulo(1.4,10,c-.9,.9),.13,P['blanco']); continue
        s=1 if k>0 else -1
        plano(DI,[(c-5,y-s*2.4),(c,y+s*2.4),(c+5,y-s*2.4),(c+5,y+s*.2),(c,y+s*5),(c-5,y+s*.2)],.1,'#7A2C9E' if k%2 else '#5B2391')
def libre(x,y,r):
    "¿cabe un adorno plano aquí? Lejos de carriles, topes y del camino de luz"
    if any(abs(x-c)<9.5+r for c in(10,-10,87,-87)) or 20-r<abs(x)<63+r or abs(y)>78-r or abs(x)>150-r: return False
    s=1 if x>0 else -1; return abs(y*s-PASO)>3.5+r and all(hypot(x*s-a,y*s-b)>8+r for a,b in TOPES+[(145,66),(145,14),(145,-30),(145,-66),(124,66),(71,3.5),(71,-25.5)])
def garabato(m,x,y,z,s,k,c):
    T=tr(x,y,0,R.random()*6.28)
    if k==0: raya(m,[(-1.5*s,-.5*s),(-.8*s,.5*s),(0,-.5*s),(.8*s,.5*s),(1.5*s,-.5*s)],.32*s,z,c,T)
    elif k==1: raya(m,[(s*cos(a),s*sin(a)) for a in(0,2.09,4.19)],.26*s,z,c,T,True)
    elif k==2: aro(m,.62*s,.92*s,z,c,T,12)
    elif k==3: plano(m,estrella(1.1*s,.52*s),z,c,T)
    elif k==4: [plano(m,[(-s,-.16*s),(s,-.16*s),(s,.16*s),(-s,.16*s)],z+q*.02,c,T@M.Rotation(q*pi/2,4,'Z')) for q in(0,1)]
n_=0; puestos=[]
while n_<150:
    x,y=R.uniform(-148,148),R.uniform(-77,77); s=R.uniform(1.3,2.3)
    if libre(x,y,s*1.5) and all(hypot(x-a,y-b)>6.5 for a,b in puestos): puestos.append((x,y)); garabato(DI,x,y,.06,s,n_%5,R.choice(['#FF4FB0','#22D8FF','#FFD43A','#8CF05A','#A98BFF','#FF8E2B'])); n_+=1
    elif R.random()<.0005: break
# camino de luz de zona a zona: puntos y flechas dobles (se cruza de ida y de vuelta)
def tramo(a,b):
    a,b=V(a),V(b); d=(b-a); L=d.length; g=atan2(d.y,d.x); n=max(1,round(L/16)); s=L/n
    for i in range(n):
        T=tr(*(a+d*((i+.5)/n)),0,g)
        for q in(-1,1): plano(NE['amar'],[(q*1.6,-2.7),(q*4.6,0),(q*1.6,2.7),(q*1.6,1.1),(q*.35,1.1),(q*.35,-1.1),(q*1.6,-1.1)],.16,W,T)
        for q in(-1,1): plano(NE['amar'],circulo(.62,8,q*s*.43,0),.16,W,T)
for a,b in zip(CAMINO,CAMINO[1:]): tramo(a,b)
# topes: cuerpo quieto + luz que rebota y destella
t_=mod('Tope'); t_.cyl((0,0,.6),4,1.2,P['noche'],20); t_.cyl((0,0,3.3),2.8,4.4,P['blanco'],16,r2=2.5)
for i in range(8): a=i*pi/4; t_.box((2.72*cos(a),2.72*sin(a),3.3),(.3,1,4.2),P['rosa'],0,(0,0,a))
t_.cyl((0,0,6),3.7,1,P['mor2'],20,r2=4); t_.cyl((0,0,7.1),4,1.2,P['blanco'],20,r2=3.1); t_.cyl((0,0,7.85),3.1,.4,P['noche'],20,r2=2.8)
choque('Tope','cyl',(0,0,4.5),(8,8,9))
for n,c in(('TopeNar','nar'),('TopeCian','cian')):
    m=luz(n,c); m.toro((0,0,1.35),3.75,.42,W,20,5); m.toro((0,0,6.45),3.95,.5,W,20,5); m.ext(estrella(2.4,1.15),.5,W,M.Translation((0,0,7.9)))
    MOVILES.append(dict(n=n,Kind='Bump',Knock=55,nota='tope quieto; el choque va aparte'))
for T,zc in LADOS:
    for x,y in TOPES:
        K=T@tr(x,y); pon('Tope',K); pon('TopeNar' if zc=='nar' else 'TopeCian',K); plano(DI,estrella(7.4,5.4,12),.09,P['nar'] if zc=='nar' else P['azul'],K); plano(DI,circulo(5.2,20),.12,P['tinta'],K); aro(NE[zc],5.0,5.5,.17,W,K,20)
# puente seguro
p_=mod('PuenteSeguro'); p_.box((0,0,-.6),(40,16,1.2),P['marino'],0)
for i in range(8): cara(p_,[(-20+i*5+.15,-7,.03),(-15+i*5-.15,-7,.03),(-15+i*5-.15,7,.03),(-20+i*5+.15,7,.03)],'#3B55C8' if i%2 else '#4B6BE6')
for q in(-1,1):
    p_.box((0,q*7.7,-.4),(40,.8,1.6),P['mor2'],0); p_.cyl((0,q*7.65,2.7),.4,40,P['cromo'],8,rot=(0,pi/2,0),fn=cromo)
    for i in range(6): p_.cyl((-19+i*7.6,q*7.65,1.3),.3,2.8,P['cromo'],6,fn=cromo)
    for x in(-10,10): p_.cyl((x,q*5,-16.5),1.2,31,P['mor2'],10,r2=.9)
    choque('PuenteSeguro','box',(0,q*7.65,1.5),(40,.7,3.2))
choque('PuenteSeguro','box',(0,0,-1),(40.4,16,2))
# rampa alta de medio escalón, con barandal y aros
r_=mod('Rampa'); H=10; X0,X1,X2,X3=20,42,54,76; paso=(X1-X0)/20
def alto(x): return max(0,min(H,(x-X0)/(X1-X0)*H,(X3-x)/(X3-X2)*H))
for k in range(20):
    for s,x in((1,X0+(k+.5)*paso),(-1,X3-(k+.5)*paso)):
        z=(k+1)*.5; g=z if not HOYO[0]<x<HOYO[1] else 1.4
        r_.box((x,0,z-g/2),(paso+.02,12,g),['#FF8E2B','#FFB02E','#FFD43A','#FFB02E'][k%4],0); choque('Rampa','box',(x,0,z-max(g,2)/2 if g==1.4 else z/2),(paso,13.4,max(g,2) if g==1.4 else z))
r_.box((48,0,9.3),(12,12,1.4),P['ciruela'],0); choque('Rampa','box',(48,0,9),(12,13.4,2))
PR=[(X0,0),(X1,H),(X2,H),(X3,0)]
for q in(-1,1):
    for (xa,za),(xb,zb) in zip(PR,PR[1:]): barra(r_,(xa,q*6.35,za+.1),(xb,q*6.35,zb+.1),.7,2.2,P['mor2'])
    barrido(r_,marco([(x,q*6.35,z+3.6) for x,z in PR]),8,.42); barrido(r_,marco([(x,q*6.35,z+2.3) for x,z in PR]),6,.25)
    for x in(X0+.6,31,X1,X2,65,X3-.6): r_.cyl((x,q*6.35,alto(x)+1.8),.32,3.6,P['cromo'],6,fn=cromo)
    for i in range(14): x=X0+2+i*4; choque('Rampa','box',(x,q*6.35,alto(x)+1.4),(4,.7,5.6))
    for x in(34,44,52,58): r_.cyl((x,q*4.6,(alto(x)-32)/2-.8),1.1,alto(x)+31,P['mor2'],8,r2=.8)
for i,x in enumerate((26,34,42,54,62,70)): barrido(r_,marco([(x,7*cos(a),alto(x)+2.2+7.4*sin(a)) for a in(pi*k/12 for k in range(13))],(1,0,0)),6,.34)
# el recuadro junto a la rampa: tapa el rincón y sostiene un monstruo
r_.box((69,13.3,5),(14,9.4,10),P['mor'],.4); r_.box((69,13.3,10.2),(14.4,9.8,.8),P['mor2'],.2); choque('Rampa','box',(69,12.4,5),(14,11.4,10))
for T,zc in LADOS:
    K=T@tr(42,PASO); pon('PuenteSeguro',K); pon('Rampa',T@tr(0,RAMPA))
    for q in(-1,1): caja0(NE[zc],(42,PASO+q*8.2,-.5),(40,.3,.7),W,T)
    for (xa,za),(xb,zb) in zip(PR,PR[1:]):
        for q in(-1,1): barra(NE['amar'],(xa,RAMPA+q*6.8,za+.1),(xb,RAMPA+q*6.8,zb+.1),.25,.6,W,T)
    for x in(30,38,48,58,66): barrido(NE['rosa'],marco([(x,RAMPA+7*cos(a),alto(x)+2.2+7.4*sin(a)) for a in(pi*k/10 for k in range(11))],(1,0,0)),4,.3,W,fn=None,mt=T)
    texto(DI,'x2',8,.1,P['amar'],T@M.Translation((48,RAMPA,10.1))@M.Rotation(pi/2,4,'Z'))
    for s,x in((1,77.4),(-1,18.9)):
        K=T@M.Translation((x+(-1.4 if s>0 else 1.4),RAMPA,13.6))@M.Rotation(s*pi/2,4,'Z')
        texto(NE['amar'],'BONUS',4.4,.5,W,K@M.Translation((0,-.8,0))@FR)
r_.box((76,0,13.6),(1,17,5.4),P['tinta'],.3); r_.box((20.3,0,13.6),(1,17,5.4),P['tinta'],.3)
for x in(76,20.3):
    for q in(-1,1): r_.cyl((x,q*7.6,7),.5,14,P['cromo'],8,fn=cromo); choque('Rampa','cyl',(x,q*7.4,6),(1.2,1.2,12))
r_.box((76.1,13.3,5.2),(.3,8,7),P['azul'],0); r_.ext(estrella(3,1.45),.2,P['amar'],tr(76.2,13.3,5.1,pi/2)@FR)
for T,zc in LADOS:
    for a,b in(((76.3,70.8,9.4),(76.3,79.6,9.4)),((62.2,70.5,9.4),(75.9,70.5,9.4))): barra(NE['rosa'],a,b,.4,.5,W,T)
# pisos que se apagan (frente al hoyo, 2 filas) y hongos para saltar
for n,c in(('LosetaNar','nar'),('LosetaCian','cian')):
    m=luz(n,c)
    for q in(-1,1): caja0(m,(q*4.65,0,0),(.7,10,1),W); caja0(m,(0,q*4.65,0),(8.6,.7,1),W)
    m.box((0,0,.2),(5.8,5.8,.6),W,.25)
    MOVILES.append(dict(n=n,Kind='Blink',Period=5,OnFraction=.65))
h_=mod('Hongo'); h_.cyl((0,0,-17),1.3,32,P['lila'],10,r2=1.9); h_.cyl((0,0,-1.6),2.2,2,P['mor2'],18,r2=4.3); h_.cyl((0,0,-.1),4.5,1.4,P['rosa'],20,bev=.25); h_.cyl((0,0,.62),3.6,.1,P['blanco'],20); h_.ext(estrella(2.8,1.35),.08,P['rosa'],M.Translation((0,0,.67)))
choque('Hongo','cyl',(0,0,-.9),(9,9,3))
for T,zc in LADOS:
    for i in range(8): pon('LosetaNar' if zc=='nar' else 'LosetaCian',T@tr(57-(i//2)*10,9-(i%2)*10,-.5))
    for x,y in((54,-22),(42,-30),(30,-22)): pon('Hongo',T@tr(x,y)); aro(NE[zc],4.5,4.9,0,W,T@tr(x,y),18)
# dianas y puente del atajo: se mueven con la palanca del centro
DG='dianas'
d_=mod('Dianas'); SINAO.add('Dianas')
for i,c in enumerate((P['rosa'],P['amar'],P['cian'],P['nar'])):
    x=-5.25+i*3.5; d_.box((x,0,0),(3.4,1,7),c,.25)
    for q in(0,pi): d_.ext(estrella(1.35,.66),.12,P['blanco'],M.Rotation(q,4,'Z')@M.Translation((x if q==0 else -x,-.5,.6))@FR); d_.box((x,-.52 if q==0 else .52,-2.5),(2.4,.1,.7),P['tinta'],0)
a_=mod('PuenteAtajo'); SINAO.add('PuenteAtajo'); a_.box((0,0,0),(40,14,1.2),P['amar'],0)
for i in range(5):
    x=-16+i*8
    for q in(-1,1): plano(a_,[(x+q*.4,-4.6),(x+q*3.4,0),(x+q*.4,4.6)],.66,P['tinta'])
for q in(-1,1): a_.box((0,q*6.6,.62),(40,.7,.12),P['rosa'],0)
def puerta(n,T,med,rec):
    pon(n,T); marca('Puerta',DG,T); PUERTAS.append(dict(n=n,grupo=DG,centro=list(T.to_translation()),giro=T.to_euler('ZYX').z,medida=med,recorrido=rec,duracion=12))
for T,zc in LADOS:
    puerta('PuenteAtajo',T@tr(42,ATAJO,-16.6),[40,14,1.2],[0,0,16]); [puerta('Dianas',T@tr(x,ATAJO,3.5,pi/2),[14,1,7],[0,0,-7.6]) for x in(20.5,63.6)]
    for x in(20.5,63.6): caja0(NE['amar'],(x,ATAJO,.06),(1.6,15,.14),W,T)
l_=mod('Palanca'); l_.cyl((0,0,.4),2.6,.8,P['noche'],16); l_.box((0,0,1.7),(3,2.4,2.2),P['mor2'],.35); l_.box((0,0,2.9),(2.2,1.6,.4),P['amar'],.1); l_.cyl((.5,0,4.6),.32,3.8,P['cromo'],8,rot=(0,.35,0),fn=cromo); l_.ball((1.2,0,6.6),1.05,P['rojo'],2); choque('Palanca','box',(0,0,1.5),(3,2.4,3))
for T,zc in LADOS:
    K=T@tr(0,-75.4); pon('Palanca',K); marca('Palanca',DG,K,(0,0,3)); aro(NE['amar'],4,4.6,.15,W,T@tr(0,-75.2),20)
# flippers: el modelo está centrado y gira sobre su extremo gordo
def flipper(n,s):
    m=mod(n); SINAO.add(n); a,b=10.4,11.4; g=math.asin((2.6-1.6)/(a+b)); pts=[(-a+2.6*cos(t),2.6*sin(t)) for t in(pi/2-g+(pi+2*g)*i/12 for i in range(13))]+[(b+1.6*cos(t),1.6*sin(t)) for t in(-pi/2-g+(pi+2*g)*i/8 for i in range(9))]
    e=lambda k,dz,h,c: m.ext([(s*x*(1+k)/2,y*k) for x,y in pts][::s],h,c,M.Translation((0,0,dz)))
    e(1,-2.5,1.6,P['rosa']); e(.93,-.9,1.7,P['blanco']); e(1,.8,1.3,P['rosa']); e(.9,2.1,.3,P['blanco'])
    m.cyl((-s*a,0,2.38),1.7,.24,P['amar'],14); m.ext(estrella(1.1,.55),.1,P['rosa'],M.Translation((-s*a,0,2.46)))
    for i in range(3): x=-4+i*4.6; m.ext([(s*(x-1.2),-1),(s*(x+.4),-1),(s*(x+1.6),0),(s*(x+.4),1),(s*(x-1.2),1),(s*x,0)][::s],.09,P['nar'],M.Translation((0,0,2.4)))
flipper('FlipperI',1); flipper('FlipperD',-1)
for n,s in(('FlipperI',1),('FlipperD',-1)): MOVILES.append(dict(n=n,Kind='Swing',Local=1,Pivot=[-s*10.4,0,0],Axis=[0,0,1],Angle=s*.9,Period=4.5,Knock=70))
FLIP=[(-77,-28.5),(-22.5,26)]; XF=125
for T,zc in LADOS:
    for y0,y1 in FLIP:
        for n,y,g in(('FlipperI',y0,rad(55)),('FlipperD',y1,rad(-55))):
            pon(n,T@tr(XF+10.4*cos(g),y+10.4*sin(g),2.6,g if n=='FlipperI' else g+pi)); plano(DI,circulo(3.4,18),.12,P['tinta'],T@tr(XF,y)); aro(NE[zc],3,3.5,.15,W,T@tr(XF,y),16)
            aro(DI,20,21,.09,'#7A3FC8',T@tr(XF,y),10,min(g,g*1.94),max(g,g*1.94))
# bolas: 24 gajos y polos en Y, para que las franjas se vean rodar
o_=mod('Bola'); SINAO.add('Bola'); NL,NG=16,24
def pb(i,j): a=pi*i/NL; b=2*pi*j/NG; return (8*sin(a)*sin(b),-8*cos(a),8*sin(a)*cos(b))
def cb(i,j):
    if 7<=i<=8: return hx(P['rosa'] if j%6<3 else P['amar'])
    if i in(6,9): return hx(P['blanco'])
    if i<2 or i>13: return hx(P['cian'])
    if i in(2,13): return hx(P['tinta'])
    return hx('#DDE5FF' if i in(5,10) else '#C3CDF0' if i in(4,11) else '#A6B2E2')
bb=bmesh.new(); GV=[[bb.verts.new(pb(i,j)) for j in range(NG)] for i in range(1,NL)]; pN,pS=bb.verts.new((0,-8,0)),bb.verts.new((0,8,0)); CB=[]
for j in range(NG):
    k=(j+1)%NG; bb.faces.new((pN,GV[0][k],GV[0][j])); CB.append(cb(0,j)); bb.faces.new((pS,GV[-1][j],GV[-1][k])); CB.append(cb(15,j))
    for i in range(NL-2): bb.faces.new((GV[i][j],GV[i][k],GV[i+1][k],GV[i+1][j])); CB.append(cb(i+1,j))
bmesh.ops.recalc_face_normals(bb,faces=bb.faces[:]); fs=o_.add(bb,M(),W,True)
for f,c in zip(list(fs),CB): f[o_.col]=V(c)
for x in(10,-87,87,-10): pon('Bola',tr(x,0,8))
MOVILES.append(dict(n='Bola',Kind='Roll',Local=1,Offset=[0,60,0],Period=11,Knock=60,FromCross=0,nota='una más en cada cruce'))
# ============================================================ resortes, trampolines y escondites
s_=mod('Resorte'); s_.cyl((0,0,.2),4.4,.4,P['noche'],24); barrido(s_,marco([(3.7*cos(a),3.7*sin(a),.45+.5*i/30) for i,a in enumerate(i*2*pi/15 for i in range(31))]),5,.3); s_.cyl((0,0,1.05),3.3,.5,P['rojo'],24); s_.cyl((0,0,1.33),2.9,.08,P['blanco'],24); s_.ext([(-1.6,-1.6),(0,-.4),(1.6,-1.6),(1.6,.3),(0,1.9),(-1.6,.3)],.08,P['rojo'],M.Translation((0,0,1.36)))
choque('Resorte','cyl',(0,0,.6),(8,8,1.2))
SALTOS=[((145,66),(101,36)),((145,14),(101,-19)),((145,-30),(101,3)),((145,-66),(101,-41))]; k=0
for T,zc in LADOS:
    for a,b in SALTOS:
        k+=1; A,B=T@V((*a,0)),T@V((*b,0)); d=B-A; g=atan2(d.y,d.x)-pi/2; pon('Resorte',tr(A.x,A.y,0,g)); marca('LanzadorA',k,tr(A.x,A.y,1.3)); marca('LanzadorB',k,tr(B.x,B.y)); LANZ.append([[A.x,A.y],k,0,0,1.15])
        aro(NE['lima'],4.8,5.3,.15,W,tr(A.x,A.y),24); aro(NE['lima'],2.2,2.8,.15,W,tr(B.x,B.y),16); plano(NE['lima'],circulo(1,10),.15,W,tr(B.x,B.y))
        for q in range(2): K=tr(A.x,A.y,0,g); y=6.6+q*2.6; plano(NE['lima'],[(-1.9,y-1),(0,y+.6),(1.9,y-1),(1.9,y+.4),(0,y+2),(-1.9,y+.4)],.15,W,K)
m=mod('Trampolin'); m.cyl((0,0,.65),4.3,1.3,P['mor2'],20); m.toro((0,0,1.35),3.75,.5,P['cian'],20,5); m.cyl((0,0,1.35),3.4,.2,P['tinta'],20,smooth=False); m.ext(estrella(2.5,1.2),.08,P['amar'],M.Translation((0,0,1.45))); choque('Trampolin','cyl',(0,0,.7),(8.6,8.6,1.3))
for T,zc in LADOS:
    for x,y in((71,3.5),(71,-25.5),(124,66),(-14,-74.6)): pon('Trampolin',T@tr(x,y)); marca('Trampolin','',T@tr(x,y,1.5)); aro(NE['cian'],4.5,4.9,.15,W,T@tr(x,y),20)
c_=mod('Escudo'); c_.box((0,0,3.4),(3,10,6.8),P['mor2'],.6); c_.box((0,0,.5),(3.4,10.4,1),P['noche'],.2); choque('Escudo','box',(0,0,3.4),(3,10,6.8))
for q in(-1,1): c_.box((q*1.45,0,3.7),(.2,8.4,4.6),P['azul'],0); c_.ext(estrella(1.9,.95),.12,P['amar'],M.Rotation(q*pi/2,4,'Z')@M.Translation((0,-1.55,3.7))@FR)
for q in(-1,1):
    pon('Escudo',tr(0,q*22)); caja0(NE['rosa'],(0,q*22,6.9),(.6,8.8,.3),W)
# ============================================================ letreros: arcos de meta y marquesina del centro
g_=mod('Letrero'); choque('Letrero','cyl',(0,40,20),(3,3,40)); choque('Letrero','cyl',(0,-40,20),(3,3,40))
for q in(-1,1):
    g_.cyl((0,q*40,14),1.2,28,P['cromo'],12,fn=cromo); g_.cyl((0,q*40,.8),1.5,1.6,P['noche'],14); g_.cyl((0,q*40,20),1.7,1.4,P['rosa'],14)
g_.box((0,0,31),(3,88,17),P['tinta'],1.2,seg=2); g_.box((0,0,31),(3.5,84,13.4),P['mor'],.8)
for q in(-1,1):
    K=M.Rotation(q*pi/2,4,'Z')@M.Translation((0,-1.8,31))@FR
    for j in range(12): cara(g_,[(-41+j*7,-6,.03),(-38+j*7,-6,.03),(-34.5+j*7,6,.03),(-37.5+j*7,6,.03)],P['mor2'],K)
    texto(NE['amar'],'MULTIBALL',13.4,.8,W,K@M.Translation((0,.3,.6)))
    for z_ in(-7.6,7.6): caja0(NE['rosa'],(0,z_,.05),(86,.6,.5),W,K)
    for x in(-43,43): caja0(NE['rosa'],(x,0,.05),(.6,15.4,.5),W,K)
for i in range(4): g_.cyl((0,-24+i*16,40.4),3.4,2.2,P['noche'],14); esfera(g_,(0,-24+i*16,43.6),3.6); NE['cian'].toro((0,-24+i*16,41.2),3.7,.35,W,16,4)
ar=mod('ArcoMeta'); AP=[(0,-78,0),(0,-78,22),(0,-60,36),(0,60,36),(0,78,22),(0,78,0)]
for a,b in zip(AP,AP[1:]): barra(ar,a,b,3,3,P['mor2'])
ar.box((0,0,38),(3.4,66,17),P['tinta'],1.2,seg=2); ar.box((0,0,38),(3.9,62,13.4),P['ciruela'],.8)
for q in(-1,1): choque('ArcoMeta','box',(0,q*78.4,11),(3,4,22))
for T,zc in LADOS:
    K0=T@tr(150,0); pon('ArcoMeta',K0)
    for q in(-1,1):
        for a,b in zip(AP,AP[1:]):
            for w in(-.9,.9):
                A_,B_=(q*1.6,a[1]+(0 if a[2]>30 else w),a[2]+(w if a[2]>30 else 0)),(q*1.6,b[1]+(0 if b[2]>30 else w),b[2]+(w if b[2]>30 else 0))
                for u,v_ in((A_,B_),) if a[2]!=b[2] else ((A_,(A_[0],-33.2,A_[2])),((A_[0],33.2,A_[2]),B_)): barra(NE[zc],u,v_,.45,.45,W,K0)      # no cruza el letrero
        K=K0@M.Rotation(q*pi/2,4,'Z')@M.Translation((0,-2,38))@FR; texto(NE['amar'],'FINISH!',13.6,.8,W,K@M.Translation((0,.3,.5)))
        for z_ in(-7.4,7.4): caja0(NE['rosa'],(0,z_,-.1),(63,.6,.5),W,K)
        for i in range(14): NE['amar'].box((-29.9+i*4.6,-9.2,-.3),(1,1,.6),W,0,m=K)
    # zona: franja a cuadros, letrero en el piso y flechas
    for i in range(3):
        for j in range(40):
            y=-80+j*4
            if abs(y+2)<78: plano(DI,[(150+i*4,y),(154+i*4,y),(154+i*4,y+4),(150+i*4,y+4)],.08,'#F4EEFF' if (i+j)%2 else '#1A1238',T)
    c1,c2=(P['nar'],'#C2461E') if zc=='nar' else (P['cian'],'#1C6FD6')
    plano(DI,[(163,-46),(163,46),(166,50),(182,50),(186,46),(186,-46),(182,-50),(166,-50)],.07,c2,T); raya(NE[zc],[(163,-46),(163,46),(166,50),(182,50),(186,46),(186,-46),(182,-50),(166,-50)],.7,.15,W,T,True)
    texto(DI,'FINISH!',20,.1,P['blanco'],T@M.Translation((174.4,0,.26))@M.Rotation(-pi/2,4,'Z'))
    for q in(-1,1): plano(DI,estrella(7,3.4,x=172,y=q*62),.08,P['amar'],T); aro(NE['amar'],8.4,9,.15,W,T@tr(172,q*62),24)
# marcas de jugadores y power-ups
marca('Spawn','',tr(0,0))
for x,y in((113,68),(113,36),(113,3),(113,-41),(134,54),(70,36),(42,36),(69,-53),(17,-74)):
    for T,_ in LADOS: marca('Spawn','',T@tr(x,y))
marca('Spawn','',tr(0,12))
for T,_ in LADOS:
    for x,y,z in((25,50,0),(48,RAMPA,10),(104,-71,0),(42,-30,.75)): marca('Buff','',T@tr(x,y,z)); 
    for x,y in((25,50),(104,-71)): aro(NE['mor'],2.2,2.7,.16,W,T@tr(x,y),16)
# ============================================================ alrededor: salón, maquinitas, marcador, rieles y monedas
TA=mod('Tapete'); SINAO.add('Tapete'); ZT=-36
for i in range(-9,9):
    for j in range(-8,8):
        x,y=i*32,j*32
        if abs(x+16)<176 and abs(y+16)<68: continue
        plano(TA,[(x,y),(x+32,y),(x+32,y+32),(x,y+32)],ZT,'#24145C' if (i+j)%2 else '#2B1A6B')
n_=0; YA_=[]
while n_<130:
    x,y=R.uniform(-280,280),R.uniform(-250,250)
    if abs(x)<200 and abs(y)<92 or any(hypot(x-a,y-b)<11.5 for a,b in YA_): continue      # sin encimarse
    YA_.append((x,y)); garabato(TA,x,y,ZT+.2,R.uniform(3.4,5.4),n_%5,R.choice(['#FF4FB0','#22D8FF','#FFD43A','#8CF05A','#A98BFF','#FF8E2B'])); n_+=1
PF=[(18,0),(-14,0),(-14,30),(-24,36),(-24,41),(-11,46),(-4,80),(-18,85),(-18,103),(-14,106),(18,106)]   # perfil (y, z) de la maquinita
PM=M(((0,0,1,0),(1,0,0,0),(0,1,0,0),(0,0,0,1)))   # dibujo XY -> plano YZ, grosor hacia X
YP=lambda a,b:M(((1,0,0,0),(0,(b[0]-a[0])/hypot(b[0]-a[0],b[1]-a[1]),-(b[1]-a[1])/hypot(b[0]-a[0],b[1]-a[1]),(a[0]+b[0])/2),(0,(b[1]-a[1])/hypot(b[0]-a[0],b[1]-a[1]),(b[0]-a[0])/hypot(b[0]-a[0],b[1]-a[1]),(a[1]+b[1])/2),(0,0,0,1)))
SCR=YP((-11,46),(-4,80)); MQ=YP((-18,85),(-18,103)); CTR=YP((-24,41),(-11,46))
for n,c1,c2,lz in(('MaqA','#5A2FB8','#3A1F7A','rosa'),('MaqB','#2450C4','#173080','cian')):
    m=mod(n)
    for q in(-1,1):
        m.ext(PF,2.6,c1,M.Translation((q*20.7-1.3,0,0))@PM)
        for k_,(cc,z0) in enumerate(((P['rosa'],8),(P['amar'],14),(P['cian'],20))): pts=[(14,z0),(9,z0),(-6,z0+16),(-6,z0+21),(11,z0+4),(14,z0+4)]; m.ext(pts,.3,cc,M.Translation((q*22.1-.15,0,0))@PM)
        T_=M.Translation((q*22.1-.15,0,0))@PM; m.ext(circulo(12.5,20,5,64),.3,c2,T_); m.ext(estrella(10,4.8,x=5,y=64),.6,P['amar'] if n=='MaqA' else P['rosa'],M.Translation((q*22.2-.3,0,0))@PM); [m.ext([(16,z_),(-14,z_),(-14,z_+2.4),(16,z_+2.4)],.3,cc,T_) for cc,z_ in((P['rosa'],88),(P['amar'],92),(P['cian'],96))]
    m.box((0,2,15),(39,30,30),c2,0)
    m.box((0,8,56),(39,18,99),c2,0)
    for a,b,cc in(((-14,30),(-24,36),c2),((-24,36),(-24,41),P['noche']),((-24,41),(-11,46),P['noche']),((-11,46),(-4,80),P['tinta']),((-4,80),(-18,85),c2),((-18,85),(-18,103),P['tinta']),((-18,103),(-14,106),c1),((-14,106),(18,106),c1)):
        K=YP(a,b); L=hypot(b[0]-a[0],b[1]-a[1])/2; cara(m,[(-19.4,-L,0),(19.4,-L,0),(19.4,L,0),(-19.4,L,0)],cc,K)
    # tablero: palanquita y botones
    m.cyl((-11,0,.5),3,1,P['mor2'],14,m=CTR); m.cyl((-11,0,3.4),.7,6,P['cromo'],8,m=CTR,fn=cromo); m.ball((-11,0,7.6),2.5,P['rojo'],2,m=CTR)
    for i in range(6): m.cyl((1+(i%3)*5.6,-2.8+(i//3)*5.6,.6),2,1.2,[P['amar'],P['cian'],P['lima'],P['rosa'],P['nar'],P['blanco']][i],14,m=CTR,bev=.2)
    # puerta de monedas
    m.box((0,-14.2,15),(18,.8,20),P['tinta'],.2)
    for q in(-1,1): m.box((q*4,-14.7,19),(5,.5,7),P['rojo'],.2); m.box((q*4,-15,20),(.8,.3,3),P['tinta'],0); m.box((q*4,-14.7,9.6),(5,.5,3.6),P['cromo'],.2)
    L_=luz('Luz'+n,lz)
    for q in(-1,1):
        for a,b in zip(PF[1:-1],PF[2:]): barra(L_,(q*20.7,a[0],a[1]),(q*20.7,b[0],b[1]),1.5,1.5,W)
def pantalla(n,c0,c1): 
    m=mod(n); SINAO.add(n); K=SCR@M.Translation((0,0,.3))@M.Diagonal((1,1,4,1))      # capas separadas: así no parpadean en las maquinitas chicas
    for i in range(8): y0,y1=-16.4+i*4.1,-16.4+(i+1)*4.1; cara(m,[(-18.6,y0,0),(18.6,y0,0),(18.6,y1,0),(-18.6,y1,0)],mix(hx(c0),hx(c1),i/7),K)
    return m,K@M.Translation((0,0,.12))
def rect(m,x,y,w,h,c,K): cara(m,[(x-w/2,y-h/2,0),(x+w/2,y-h/2,0),(x+w/2,y+h/2,0),(x-w/2,y+h/2,0)],c,K)
def marquesina(m,txt,c0,c1,tam):
    K=MQ@M.Translation((0,0,.5))@M.Diagonal((1,1,3,1)); rect(m,0,0,38,16.4,c0,K)
    for i in range(6): x=-17+i*6.4; cara(m,[(x,-8.2,.05),(x+2.6,-8.2,.05),(x+5,8.2,.05),(x+2.4,8.2,.05)],c1,K)
    texto(m,txt,tam,.7,P['blanco'],K@M.Translation((0,.2,.5)),borde=P['tinta'])
m,K=pantalla('Pantalla1','#1746C9','#3FD0F5'); marquesina(m,'BONUS','#FF4FB0','#FF7CC8',10.6)            # fondo del mar
for i in range(12): rect(m,-17+i*3.1,-14.6+(i%3)*.5,3.1,3.6,'#FFD98A' if i%2 else '#F7C468',K)
for x,h,c in((-15,9,P['rosa']),(-12.6,6,'#8CF05A'),(14,11,'#8CF05A'),(16.4,7,P['rosa']),(9,5,P['nar'])): [rect(m,x+(.7 if k%2 else -.7),-12+k*1.4,1.8,1.4,c,K@M.Translation((0,0,.05))) for k in range(int(h/1.4))]
bicho2d(m,'1',1.25,K@M.Translation((-3,-9,.1)),'#FFB02E')
for x,y,s,c in((9,4,1,P['rosa']),(11,-4,.8,P['amar']),(-13,3,.8,P['lima'])): rect(m,x,y,4*s,2.4*s,c,K@M.Translation((0,0,.1))); rect(m,x+2.8*s,y,1.4*s,3.2*s,c,K@M.Translation((0,0,.1))); rect(m,x-1*s,y+.4*s,.8*s,.8*s,P['tinta'],K@M.Translation((0,0,.15)))
for i in range(7): aro(m,.7,1.1,.1,'#DFFBFF',K@M.Translation((R.uniform(-16,16),R.uniform(5,14),0)),8)
m,K=pantalla('Pantalla2','#3E1470','#FF6A5C'); marquesina(m,'x2','#1C6FD6','#22D8FF',14)                  # brincos en la ciudad
plano(m,circulo(7,20,6,4),.02,'#FFE06B',K)
for i in range(9): h=5+(i*7%5)*2.6; rect(m,-16.5+i*4.1,-16.4+h/2,4.1,h,'#2A1152',K@M.Translation((0,0,.04))); [rect(m,-17.3+i*4.1+q*1.6,-14.6+j*2.4,.8,1,'#FFD43A',K@M.Translation((0,0,.07))) for j in range(int(h/2.4)) for q in(0,1) if (i+j+q)%3]
for x,y,w in((-11,-3,11),(3,-7,9),(12,2,9),(-2,5,8)): rect(m,x,y,w,1.6,P['lima'],K@M.Translation((0,0,.1))); rect(m,x,y-1.3,w,1,'#B4562A',K@M.Translation((0,0,.1)))
bicho2d(m,'2',.72,K@M.Translation((-11,-2.2,.12))); bicho2d(m,'3',.62,K@M.Translation((12,2.8,.12)))
for x,y in((-3,8),(0,8),(3,-3.6),(6,-3.6)): plano(m,circulo(1,8,x,y),.12,P['amar'],K)
m,K=pantalla('Pantalla3','#120E33','#2A1668'); marquesina(m,'TILT!','#8A2BE2','#FF8E2B',11.4)            # moneda con rayos
for i in range(12): a=i*pi/6; pts=[(0,0)]; [pts.append((max(-18.6,min(18.6,30*cos(a+d))),max(-16.4,min(16.4,30*sin(a+d))))) for d in(-.13,.13)]; plano(m,pts,.03,P['rosa'] if i%2 else P['mor2'],K)
plano(m,circulo(9.4,24),.06,P['oro2'],K); plano(m,circulo(8.6,24),.09,P['amar'],K); aro(m,6.6,7.3,.12,P['oro2'],K,24); plano(m,estrella(5.6,2.7),.12,P['nar'],K)
for i in range(8): rect(m,-16+i*4.6,14.6,2.6,1.6,[P['cian'],P['lima']][i%2],K@M.Translation((0,0,.12)))
k=0
def maquinita(T,esc_=None):
    global k; a='MaqA' if k%2==0 else 'MaqB'; T=T@M.Scale(esc_,4) if esc_ else T; pon(a,T); pon('Luz'+a,T); pon('Pantalla%d'%(k%3+1),T); k+=1
for y in(-62,0,62): maquinita(tr(238,y,ZT,-pi/2))
for y in(62,0,-62): maquinita(tr(-238,y,ZT,pi/2))
for x in(-172,-120,-68,68,120,172): maquinita(tr(x,-132,ZT,pi))
for x in(-172,-124,124,172): maquinita(tr(x,132,ZT,0))
for T,_ in LADOS: K=T@tr(9.5,-77.2,0,pi); maquinita(K,.115); solido('box',K,(0,0,6),(5.2,5,12))
# marcador gigante
MA=mod('Marcador'); Y0=99; MF=M.Translation((0,Y0,0))@FR
MA.box((0,Y0+6,63),(192,12,92),P['mor'],2.4,seg=2); MA.box((0,Y0+5,63),(184,11.6,84),P['tinta'],1)
for q in(-1,1): MA.box((q*70,Y0+6,-10),(14,10,56),P['mor2'],1); MA.box((q*70,Y0+6,ZT+2),(24,18,4),P['noche'],.6)
MK=MF@M.Translation((0,0,1.0))
for i in range(14): rect(MA,0,26.5+i*4,176,4,mix(hx('#FF6A5C'),hx('#2A1668'),min(1,i/11)),MK)                  # atardecer
for i in range(9):                                                                                              # sol a rayas
    z0=30+i*4.4; h=min(4.4,2+i*.4); w0,w1=[2*math.sqrt(max(0,24**2-(z-46)**2)) for z in(z0,z0+h)]; cara(MA,[(-w0/2,z0,.1),(w0/2,z0,.1),(w1/2,z0+h,.1),(-w1/2,z0+h,.1)],mix(hx('#FF5FA8'),hx('#FFE06B'),i/8),MK)
for i in range(22):
    if 8<=i<=13: continue
    x=-84+i*8; h=10+(i*37%7)*3.6; rect(MA,x,24.5+h/2,8,h,'#1B0F47' if i%2 else '#261561',MK@M.Translation((0,0,.15)))
    for j in range(int(h/4)): [rect(MA,x-2+q*4,28+j*4,1.7,2,[P['amar'],P['cian'],P['rosa']][(i+j)%3],MK@M.Translation((0,0,.25))) for q in(0,1) if (i*3+j+q)%3]
MZ=lambda x,z:M.Translation((x,Y0-1,z))
bicho3d(MA,'2',3.1,MZ(0,25.5),2); bicho3d(MA,'1',2.2,MZ(-52,25.5),2); bicho3d(MA,'3',2.2,MZ(52,25.5),2); bicho3d(MA,'3',1.3,MZ(-29,25.5),2,'#22D8FF'); bicho3d(MA,'1',1.3,MZ(29,25.5),2,'#FFD43A')
rect(MA,0,92.5,172,19,'#0C0826',MK@M.Translation((0,0,.3))); numero(NE['nar'],'07531200',13,MK@M.Translation((0,92.5,.7)))
for q in(-1,1): texto(NE['cian'],'x2',13,.6,W,MK@M.Translation((q*73,92.8,.8)))
for x0,x1,z0,z1 in((-90,90,23,23),(-90,90,103.4,103.4),(-90,-90,23,103.4),(90,90,23,103.4),(-90,90,81.6,81.6)): barra(NE['rosa'],(x0,Y0-1.4,z0),(x1,Y0-1.4,z1),1.1,1.1,W)
for i in range(31):
    x=-90+i*6
    for z in(20,106): NE['amar' if i%2 else 'cian'].cyl((x,Y0-.6,z),1.25,1,W,8,rot=(pi/2,0,0),smooth=False)
MA.ext([(-46,0),(46,0),(38,14),(18,18),(0,26),(-18,18),(-38,14)],8,P['mor2'],M.Translation((0,Y0+9,108.5))@FR,bev=1); texto(NE['amar'],'BONUS',13,1,W,M.Translation((0,Y0+.6,115.6))@FR)
# monedas, monstruos de adorno y resortes gigantes
mo=mod('Moneda'); mo.cyl((0,0,0),7,1.8,P['oro'],26,rot=(pi/2,0,0),smooth=False); SINAO.add('Moneda')
for q in(0,pi): K=M.Rotation(q,4,'Z')@M.Translation((0,-.9,0))@FR; aro(mo,5.4,6.4,.12,P['oro2'],K,26); mo.ext(estrella(4.4,2.1),.35,'#FFE58A',K)
MOVILES.append(dict(n='Moneda',Kind='Spin',Speed=1.2,nota='adorno; gira sobre su centro'))
for q in(-1,1):
    for x in(-176,176): pon('Moneda',tr(x,q*66,31 if q>0 else 31))
    pon('Moneda',tr(q*104,99,40)); pon('Moneda',tr(q*36,-104,54))
for n in'123': bicho3d(mod('Monstruo'+n),n,1,M())
for T,zc in LADOS:
    pon('Monstruo1',T@tr(69,74,10.6,0)); pon('Monstruo2',T@tr(42,-71.4,-6,pi)@M.Scale(1.2,4)); solido('box',T,(42,-71.4,1.8),(15.6,4.4,15.6))
    for y,n,g in((72,'3',-pi/4),(-72,'2',-3*pi/4)): pon('Monstruo'+n,T@tr(182.4,y,13.2,g)@M.Scale(1.25,4))
AD=mod('Adornos')
def resorte(x,y,z,r,h,vueltas,c):
    AD.cyl((x,y,z+1),r+2,2,P['noche'],20); AD.cyl((x,y,z+h+1),r+1.4,3,c,20,bev=.6); n=int(vueltas*14); barrido(AD,marco([(x+r*cos(a),y+r*sin(a),z+2+(h-2.5)*i/n) for i,a in enumerate(i*2*pi/14 for i in range(n+1))]),6,.95)
for q in(-1,1): resorte(q*42,q*-71.4,FONDO,4.4,24.6,6,P['cian'] if q<0 else P['nar'])   # sorpresas que se asoman del hoyo
for x,y,c in((-101,-101.8,P['rosa']),(101,-101.8,P['cian']),(206,-104,P['amar']),(-206,-104,P['nar']),(206,104,P['cian']),(-206,104,P['rosa'])): resorte(x,y,ZT,4.6 if abs(x)<150 else 7,60,8,c)
for x,y,n in((-101,-101.8,'1'),(101,-101.8,'3'),(206,-104,'2'),(-206,-104,'3'),(206,104,'1'),(-206,104,'2')): bicho3d(AD,n,1.05 if abs(x)<150 else 1.35,tr(x,y,ZT+62.5,atan2(y,x)-pi/2))
for x,y,n in((-34,-112,6),(-20,-116,4),(22,-114,5),(38,-110,3)):
    for i in range(n): AD.cyl((x+R.uniform(-1,1),y+R.uniform(-1,1),ZT+1.6+i*3.2),8.4,3,P['oro'] if i%2 else '#FFD35C',22,smooth=False); 
    AD.ext(estrella(5,2.4),.4,P['oro2'],tr(x,y,ZT+n*3.2+.1))
# riel de bola que rodea la mesa, con un rizo del lado sur
RI=mod('Rieles'); PT=[]; UP=[]
def alt(t): return 27+5*sin(t*3)
base=[]
XR,YR,RC=203,91,24
for i in range(13): base.append((-34-i*(XR-RC-34)/12,-YR))
for cx,cy,a0 in((-XR+RC,-YR+RC,-pi/2),(-XR+RC,YR-RC,-pi),(XR-RC,YR-RC,-3*pi/2),(XR-RC,-YR+RC,-2*pi)):
    base+=[(cx+RC*cos(a0-j*pi/16),cy+RC*sin(a0-j*pi/16)) for j in range(1,9)]
    if cx<0 and cy<0: base+=[(-XR,y) for y in range(-50,51,14)]
    elif cx<0: base+=[(x,YR) for x in range(-164,165,15)]
    elif cy>0: base+=[(XR,y) for y in range(50,-51,-14)]
base+=[(XR-RC-i*(XR-RC-34)/12,-YR) for i in range(1,13)]
for i,(x,y) in enumerate(base): PT.append((x,y,alt(i/len(base)*2*pi))); UP.append((0,0,1))
z1=PT[-1][2]; z0=PT[0][2]; N=26
for i in range(1,N): t=i/N; a=2*pi*t; PT.append((34-68*t-27*sin(a),-YR-5*sin(a),(z1+(z0-z1)*t)+27*(1-cos(a)))); UP.append((sin(a)*.98,0,cos(a)))
n=len(PT); FRM=[]
for i,p in enumerate(PT): t=(V(PT[(i+1)%n])-V(PT[i-1])).normalized(); u=V(UP[i]); s=t.cross(u).normalized(); FRM.append((V(p),s,s.cross(t)))
for a,b in((-2.7,-1.8),(2.7,-1.8),(-3.3,1.9),(3.3,1.9)): barrido(RI,[(p+s*a+u*b,s,u) for p,s,u in FRM],5,.42,cerrado=True)
for i in range(0,n,2): p,s,u=FRM[i]; t=u.cross(s); barrido(RI,[(p+s*3.6*cos(a)+u*3.2*sin(a),t,s*cos(a)+u*sin(a)) for a in(j*pi/5+pi/10 for j in range(10))],4,.34,P['rosa'] if (i//2)%2 else P['mor2'],True,fn=None)
for i in(3,16,40,57,75):
    p,s,u=FRM[i]; esfera(RI,tuple(p+u*.6),2.6,14,8)
for i in range(4,len(base)-3,9): x,y,z=PT[i]; RI.cyl((x,y,(z-4+ZT)/2),1.1,z-4-ZT,P['cromo'],8,fn=cromo); RI.cyl((x,y,ZT+1),3,2,P['noche'],12)
# pixeles flotando en el cielo
LE=mod('Lejos')
for i in range(70):
    a=R.uniform(0,2*pi); r=R.uniform(300,430); s=R.choice((3,4,6,9)); LE.box((r*cos(a),r*sin(a),R.uniform(30,170)),(s,s,s),R.choice([P['rosa'],P['cian'],P['amar'],P['lila'],P['nar']]),0)
for n in('Mesa','Dibujos','Letrero','Marcador','Adornos','Rieles','Tapete','Lejos',*['Neon'+c.capitalize() for c in LUZ]): pon(n,M())
for n in('Barda','Tope','Rampa','PuenteSeguro','Escudo','Resorte','Trampolin','Mesa','Letrero','Palanca','Esquina','Adornos','MaqA','MaqB','ArcoMeta',*['Neon'+c.capitalize() for c in LUZ]):   # caras pegadas al piso: no se ven nunca
    b=Ms[n].bm; b.normal_update(); bmesh.ops.delete(b,geom=[f for f in b.faces if f.normal.z<-.95 and max(v.co.z for v in f.verts)<.35],context='FACES')
print('modelado',round(time.time()-t0,1),'triángulos aprox',sum(sum(len(f.verts)-2 for f in Ms[n].bm.faces) for n,_ in I),'mallas',len(Ms),'piezas',len(I),flush=True)
# ============================================================ sombras y salida (mismo formato que Ciudad)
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
        for k in('Pivot','Offset','Axis'):
            if k in d: d[k]=YA(d[k])
    zonas=[dict(n=n,centro=[x,6,0],medida=[40,12,160]) for n,x in(('ZonaA',-170),('ZonaB',170))]
    json.dump(dict(cols=cols,marcas=[[t_,d_,mt.to_translation().x,mt.to_translation().z,-mt.to_translation().y,mt.to_euler('ZYX').z] for t_,d_,mt in MARCAS],puertas=PUERTAS,moviles=MOVILES,zonas=zonas,neon=NEON,lanzamientos=LANZ),open('extras.json','w',encoding='utf-8'),ensure_ascii=False)
json.dump(man,open('manifiesto%d.json'%(PARTE[0] if PARTE else 0),'w'))
print('triángulos en escena',tot,'mallas',len(man),'piezas',sum(len(m['i']) for m in man),'mayores',sorted([(m['t']*len(m['i']),m['n']) for m in man])[-14:],round(time.time()-t0,1))
