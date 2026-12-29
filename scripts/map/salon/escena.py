# El Salón Gigante: MUESTRA de una esquina del salón (mesas, libros, mochila, librero y ventilador).
# Sirve para aprobar el estilo antes de dibujar el mapa completo. Uso: ver modelar.sh. 1 unidad = 1 stud, Z arriba.
# Escala: una mesa mide 22 studs de alto y tú 5, así que eres del tamaño de un lápiz.
import sys,os; sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'../comun'))
from taller import *
from mathutils import noise
P.update(pared='#BFEBD3',pared2='#93D6BB',blanco='#FFF9EC',madera='#D98B4A',madera2='#B66C35',mesa='#F9C765',canto='#A9693A',tubo='#93A5C2',marino='#2A2F55',rojo='#FF5A4F',azul='#2F8CFF',teal='#19C3B2',amar='#FFCB3D',mora='#8A5CF5',naran='#FF8A2E',rosa='#FF8AAE',oscuro='#1F2340')
FOTOLUZ.update(sol='#FFF0D2',fuerza=2.6,cielo='#CFE6FF',ambiente=.9)
LAM=neon('Lamparas','#FFF6DC'); I.append(('Lamparas',M()))
X0,X1,Y0,Y1,H=-95,95,-64,60,92
ACO=M.Rotation(pi/2,4,'Y')      # acuesta un cilindro a lo largo de X
def pared(x,y,z,rz=0): return tr(x,y,z,rz)@FR      # texto de pie
def manguera(m,pts,r,col,mt=None,k=8):
    "tubo de una sola pieza que dobla sin cortes"
    P_=[V(p) for p in pts]; b=bmesh.new(); G=[]; u=None
    for i,p in enumerate(P_):
        t=((P_[min(i+1,len(P_)-1)]-p).normalized()+(p-P_[max(i-1,0)]).normalized()).normalized(); u=(u-t*u.dot(t)).normalized() if u else t.orthogonal().normalized(); w=t.cross(u)
        G.append([b.verts.new(p+(u*cos(2*pi*j/k)+w*sin(2*pi*j/k))*r) for j in range(k)])
    for A,B in zip(G,G[1:]): [b.faces.new((A[j],A[(j+1)%k],B[(j+1)%k],B[j])) for j in range(k)]
    b.faces.new(G[0][::-1]); b.faces.new(G[-1]); bmesh.ops.recalc_face_normals(b,faces=b.faces[:]); m.add(b,mt or M(),col,True)
# ============================================================ piso de duela y paredes
pi_=Zona('Piso',M()); pi_.sol('box',((X0+X1)/2,(Y0+Y1)/2,-2),(X1-X0,Y1-Y0,4))
cara(pi_.m,[(X0,Y0,-.12),(X1,Y0,-.12),(X1,Y1,-.12),(X0,Y1,-.12)],'#9C6233')
for i in range(19):
    y=Y0-R.uniform(0,40)
    while y<Y1:
        L=R.choice((36,44,52)); a,b=max(y,Y0),min(y+L,Y1); x=X0+i*10
        if b>a: cara(pi_.m,[(x+.08,a+.08,0),(x+9.92,a+.08,0),(x+9.92,b-.08,0),(x+.08,b-.08,0)],esc(mix(hx('#EDB873'),hx('#DA9A55'),R.random()),R.uniform(.96,1.05)))
        y+=L
mu=Zona('Paredes',M()); m=mu.m
def tramo(c,s,col): m.box(c,s,col,0)
def franja(x0,x1,z0,z1,y=None,x=None):
    "pedazo de pared con su franja de abajo más oscura"
    for a,b,col in((0,24,P['pared2']),(24,H,P['pared'])):
        u,w=max(a,z0),min(b,z1)
        if w-u>.05: tramo(((x0+x1)/2,y+1,(u+w)/2) if x is None else (x-1,(x0+x1)/2,(u+w)/2),(x1-x0,2,w-u) if x is None else (2,x1-x0,w-u),col)
franja(X0,X1,0,H,y=Y1); mu.sol('box',(0,Y1+1,H/2),(X1-X0,2,H))
VEN=((-34,36),(20,36)); VZ0,VZ1=28,72; y=Y0
for c,w in VEN:
    franja(y,c-w/2,0,H,x=X0); franja(c-w/2,c+w/2,0,VZ0,x=X0); franja(c-w/2,c+w/2,VZ1,H,x=X0); y=c+w/2
    for s in(-1,1): m.box((X0,c+s*(w/2-.6),(VZ0+VZ1)/2),(3.4,2.4,VZ1-VZ0+2),P['blanco'],.3)
    for z,g in((VZ0,3),(VZ1,2.4)): m.box((X0+(1.4 if g==3 else 0),c,z),(6.4 if g==3 else 3.4,w+(5 if g==3 else 1),g*.7),P['blanco'],.3)
    m.box((X0-.4,c,(VZ0+VZ1)/2),(1.6,1.4,VZ1-VZ0),P['blanco'],.1); m.box((X0-.4,c,52),(1.6,w,1.4),P['blanco'],.1)
    m.tubo([(X0+3,c-w/2-8,76),(X0+3,c+w/2+8,76)],.55,P['madera2'],8)
    for s in(-1,1):      # cortinas
        for q in range(7): m.box((X0+2.8+(.5 if q%2 else -.3),c+s*(w/2+6-q*1.5),51),(1,1.7,49),esc(hx('#FFB64D'),1.05 if q%2 else .92),.2)
franja(y,Y1,0,H,x=X0); mu.sol('box',(X0-1,(Y0+Y1)/2,H/2),(2,Y1-Y0,H))
m.box((0,Y1-.6,2.6),(X1-X0,1.4,5.2),P['blanco'],.3); m.box((X0+.6,(Y0+Y1)/2,2.6),(1.4,Y1-Y0,5.2),P['blanco'],.3)      # zoclo
m.box((0,Y1-.4,24),(X1-X0,1,1.4),P['blanco'],.2); m.box((X0+.4,(Y0+Y1)/2,24),(1,Y1-Y0,1.4),P['blanco'],.2)
# pizarrón
BX,BZ=-4,51; T=pared(BX,Y1-1.9,BZ)
m.box((BX,Y1-.6,BZ),(100,2.4,42),P['madera'],.6); m.box((BX,Y1-1.6,BZ),(95,.8,37),'#2F7D5B',.1); m.box((BX,Y1-3.4,BZ-21.4),(100,6,1.4),P['madera2'],.3); mu.sol('box',(BX,Y1-3.4,BZ-21.4),(100,6,1.4))
tz=mod('LetrasGis'); I.append(('LetrasGis',M())); texto(tz,'¡CORRE!',21,.9,'#FFFFFF',T@M.Translation((0,1,-.3)))
def gis(pts,c='#FFFFFF',g=.34): tz.tubo([(BX+x,Y1-2.2,BZ+z) for x,z in pts],g,c,4)
def aro(x,z,r,c='#FFFFFF',n=14,a0=0,a1=2*pi): gis([(x+r*cos(a0+(a1-a0)*i/n),z+r*sin(a0+(a1-a0)*i/n)) for i in range(n+1)],c)
aro(-41,12,3.2,'#FFE36B'); [gis([(-41+4.3*cos(a),12+4.3*sin(a)),(-41+6*cos(a),12+6*sin(a))],'#FFE36B') for a in(q*pi/4 for q in range(8))]      # sol
aro(41,-10,4.6,'#8CF07A'); [aro(41+s*1.8,-9,.8,'#8CF07A',6) for s in(-1,1)]; gis([(38.6,-12),(40,-11.4),(41,-12.4),(42.2,-11.4),(43.6,-12)],'#8CF07A'); [gis([(41+s*4.6,-14),(41+s*7,-10.4),(41+s*7.6,-7.6)],'#8CF07A') for s in(-1,1)]      # zombie de gis
gis([(-18,-14),(12,-14)],'#FF8AD0'); gis([(12,-14),(8.6,-11.8)],'#FF8AD0'); gis([(12,-14),(8.6,-16.2)],'#FF8AD0')
ut0=Zona('Repisa',M()); q=ut0.m
for x,c in((-34,'#FFFFFF'),(-25,'#FF8AD0'),(-17,'#FFE36B')): q.cyl((x,Y1-3.8,BZ-19.8),.9,6.4,c,10,rot=(0,pi/2,0))
q.box((30,Y1-3.6,BZ-19.9),(11,4,1.4),'#F4F0E4',.3); q.box((30,Y1-3.6,BZ-18.4),(11,4,1.8),P['marino'],.4); ut0.sol('box',(30,Y1-3.6,BZ-19.2),(11,4,3))
for i,(ch,c) in enumerate(zip('ABCDEFGH',('rojo','naran','amar','teal','azul','mora','rosa','teal'))):      # abecedario
    x=BX-42+i*12; m.box((x,Y1-.4,81),(9.6,.6,11),P[c],.3); m.box((x,Y1-.8,81),(8.2,.5,9.6),P['blanco'],.2); texto(tz,ch,8.4,.3,P[c],pared(x,Y1-1.2,81))
# reloj
RX,RZ=-76,56; W=dict(rot=(pi/2,0,0),smooth=False)
m.cyl((RX,Y1-1,RZ),11,2.4,P['rojo'],36,bev=.4,**W); m.cyl((RX,Y1-2.2,RZ),9.3,.6,'#FFFFFF',36,**W); [m.box((RX+7.9*sin(a),Y1-2.6,RZ+7.9*cos(a)),(.6,.2,1.9),P['oscuro'],0,(0,a,0)) for a in(k*pi/6 for k in range(12))]
m.box((RX,Y1-2.8,RZ+3),(.9,.3,6.6),P['oscuro'],0); m.box((RX+2.2,Y1-2.8,RZ),(4.6,.3,.9),P['oscuro'],0); m.cyl((RX,Y1-3,RZ),.9,.6,P['rojo'],12,**W)
# techo: no hace sombra, para que el sol entre a todo el salón
if not FOTO:
    te=Zona('LejosTecho',M()); te.m.box((0,-2,H+.6),(X1-X0,Y1-Y0,1.2),'#FFF6E4',0)
    for i in range(1,10): te.m.box((X0+i*19,-2,H-.1),(.7,Y1-Y0,.5),'#E9DCC4',0)
    for j in range(1,7): te.m.box((0,Y0+j*17.7,H-.1),(X1-X0,.7,.5),'#E9DCC4',0)
for x in(-57,0,57):
    for y in(-36,18): LAM.box((x,y,H-1.2),(28,7,.6),'#FFFFFF',.1); mu.m.box((x,y,H-.6),(30,9,1),P['blanco'],.2)
# lo que se ve por las ventanas
af=mod('LejosJardin'); I.append(('LejosJardin',M())); af.box((-190,0,-2),(188,300,4),'#7ED35B',0)
for x,y,r in((-150,-70,17),(-165,-25,22),(-142,6,15),(-170,40,24),(-150,80,18)): af.cyl((x,y,14),2.6,28,'#9A6238',8); af.ball((x,y,30+r*.5),r,esc(hx('#5CC24A'),R.uniform(.88,1.1)),2,(1,1,.95),ruido=.2,smooth=False)
# ============================================================ mesas
me=Zona('Mesas',M())
def mesa(x,y,h,w,d,col,Z=me):
    m=Z.m; m.box((x,y,h-1.1),(w,d,2.2),col,.7,seg=2); m.box((x,y,h-2.9),(w-3,d-3,1.6),P['canto'],.2); Z.sol('box',(x,y,h-1.8),(w,d,3.6))
    for sx in(-1,1):
        for sy in(-1,1): u,v=x+sx*(w/2-4),y+sy*(d/2-4); Z.cyl((u,v,(h-3)/2),1.3,h-3,P['tubo'],14,True); m.cyl((u,v,.9),2,1.8,P['marino'],14,bev=.3)
        m.cyl((x+sx*(w/2-4),y,h*.32),.7,d-8,P['tubo'],10,rot=(pi/2,0,0))
mesa(-44,28,22,58,32,P['mesa']); mesa(34,28,22,60,32,P['mesa']); mesa(64,-24,15,42,30,'#FFB1A0')
# ============================================================ libros
li=Zona('Libros',M())
def libro(x,y,z,w,d,h,col,rz=0,Z=li,lomo=-1,choca=True):
    "acostado; el lomo queda del lado -X (lomo=-1) o +X. Las hojas se ven por los otros tres lados"
    T=tr(x,y,z+h/2,rz); m=Z.m; g=.55
    for s in(-1,1): m.box((0,0,s*(h/2-g/2)),(w,d,g),col,.15,m=T)
    m.box((lomo*(w/2-.5),0,0),(1,d,h-.2),col,.25,m=T); m.box((-lomo*.4,0,0),(w-1.6,d-1.4,h-2*g),'#FFF8E6',0,m=T)
    for k in range(1,3): m.box((-lomo*.4,0,-h/2+g+(h-2*g)*k/3),(w-1.5,d-1.3,.1),'#E2D4B4',0,m=T)
    if choca: Z.sol('box',(x,y,z+h/2),(w,d,h),rz)
for i,(c,w) in enumerate((('rojo',36),('azul',33),('teal',30),('mora',27),('naran',24))): y0=-32+i*8.2; libro(-52+i*.8,(y0+11)/2,i*4.4,w,11-y0,4.4,P[c],(-1)**i*.035,lomo=(-1)**i)
libro(38,-22,0,16,22,5,P['teal'],.08); libro(39,-19.5,5,13,16,5,P['amar'],-.06,lomo=1)      # sube a la mesa rosa
# regla: puente entre las dos mesas
re=Zona('Regla',tr(-5,24,22.05,.03)); m=re.m; m.box((0,0,.45),(44,7,.9),'#FFE04A',.2); re.sol('box',(0,0,.45),(44,7,.9)); m.box((0,3,.93),(43,.5,.06),'#F0B92E',0)
for i in range(41): L=2.6 if i%5==0 else 1.4; m.box((-20+i,-3.3+L/2,.93),(.2,L,.06),P['oscuro'],0)
for i in range(8): texto(m,str(i+1),1.9,.06,P['oscuro'],tr(-15+i*5,.6,.95))
# ============================================================ mochila con túnel
def resta(b,c):
    "a b le quita c (bmesh)"
    O=[]
    for k,x in enumerate((b,c)): bmesh.ops.recalc_face_normals(x,faces=x.faces[:]); me_=bpy.data.meshes.new('r%d'%k); x.to_mesh(me_); x.free(); o=bpy.data.objects.new('r%d'%k,me_); bpy.context.collection.objects.link(o); O.append(o)
    q=O[0].modifiers.new('b','BOOLEAN'); q.operation='DIFFERENCE'; q.solver='EXACT'; q.object=O[1]; r=bmesh.new(); r.from_mesh(bpy.data.meshes.new_from_object(O[0].evaluated_get(bpy.context.evaluated_depsgraph_get()))); [bpy.data.objects.remove(o) for o in O]; return r
def bloque(c,s,bev,seg):
    b=bmesh.new(); bmesh.ops.create_cube(b,size=1); [setattr(v,'co',V((v.co.x*s[0]+c[0],v.co.y*s[1]+c[1],v.co.z*s[2]+c[2]))) for v in b.verts]; bmesh.ops.bevel(b,geom=b.edges[:],offset=bev,segments=seg,affect='EDGES',profile=.5); return b
def arco(r,z,n=12): return [(-r,-1),(r,-1),(r,z)]+[(r*cos(pi*i/n),z+r*sin(pi*i/n)) for i in range(1,n)]+[(-r,z)]
def tunel(r,z,d): 
    b=bmesh.new(); A,B=[[b.verts.new((x,y,zz)) for x,zz in arco(r,z)] for y in(-d,d)]; b.faces.new(A); b.faces.new(B[::-1]); [b.faces.new((A[i],A[(i+1)%len(A)],B[(i+1)%len(A)],B[i])) for i in range(len(A))]; return b
TM=tr(-8,-20,0,.12); mo=Zona('Mochila',TM); m=mo.m; Mo,Mo2='#7D55F2','#5F3AD2'
dentro=lambda f,c:V(hx('#3A2A78')) if abs(f.normal.y)<.5 and abs(f.calc_center_median().x)<5.3 and f.calc_center_median().z<11 and (f.normal.z<-.01 or abs(f.normal.x)>.9) else c
m.add(resta(bloque((0,0,15.6),(29,17,31.2),5,4),tunel(5,5.4,30)),M(),Mo,True,fn=dentro)
m.add(resta(bloque((0,-9,8),(23,4.4,15.6),1.8,3),tunel(5,5.4,30)),M(),Mo2,True,fn=dentro)
for y in(-11.3,8.7): manguera(m,[(x*1.06,y,max(.2,z)) for x,z in arco(5,5.4,16)[1:]]+[(-5.3,y,.2)],.8,P['amar'])      # aro de la entrada
m.box((0,0,.06),(9.6,20,.1),'#4A3796',0)
manguera(m,[(-9.6,-8.5,19.6),(-9.2,-8.5,21),(-7.6,-8.5,22),(7.6,-8.5,22),(9.2,-8.5,21),(9.6,-8.5,19.6)],.5,P['amar']); m.box((9.6,-8.9,18.4),(1.2,.5,3),P['amar'],.2,(0,.2,0))
m.toro((0,0,31),4.2,.95,P['marino'],24,8,rot=(pi/2,0,0)); [m.box((s*7.6,8.8,16),(3.6,1.4,24),Mo2,.5) for s in(-1,1)]
m.box((15.4,0,7.4),(3.6,10,13),Mo2,1.2,seg=2); m.cyl((15.8,0,14),2.9,15,'#7FD8FF',16); m.cyl((15.8,0,22.6),2.1,2.6,P['azul'],14); m.cyl((15.8,0,24.6),1.1,1.6,'#FFFFFF',10)      # botella de agua
m.ball((0,-8.5,25.2),2,P['amar'],3,(1,.3,1))      # broche redondo
for s in(-1,1): mo.sol('box',(s*9.6,-1,15.6),(9.4,19,31.2))
mo.sol('box',(0,-1,20.8),(10,19,20.8))
# ============================================================ útiles del piso
ut=Zona('Utiles',M()); m=ut.m
def lapiz(T,c,L=26):
    m.cyl((0,0,0),1.8,L,c,6,smooth=False,m=T); m.cyl((0,0,L/2+2.2),1.8,4.4,'#FFDDB0',12,r2=.6,smooth=False,m=T); m.cyl((0,0,L/2+5),.6,1.3,P['oscuro'],8,r2=.1,m=T); m.cyl((0,0,-L/2-.8),1.9,1.6,'#C9D3E6',14,m=T); m.cyl((0,0,-L/2-2.6),1.8,2.4,P['rosa'],14,m=T,bev=.4)
lapiz(tr(40,-46,1.6,.12)@ACO,P['rojo']); ut.sol('box',(40,-46,1.7),(34,3.2,3.4),.12)
lapiz(tr(-66,-50,1.6,-.5)@ACO,P['azul'],24); ut.sol('box',(-66,-50,1.7),(32,3.2,3.4),-.5)
T=tr(14,-44,0,.3); m.box((2,0,2.7),(13,7,5.2),P['rosa'],.8,seg=2,m=T); m.box((-3.4,0,2.7),(7.4,7.4,5.5),P['azul'],.4,m=T); ut.sol('box',(14,-44,2.7),(16,7.4,5.4),.3)      # goma
for i,c in enumerate(('amar','teal','rojo')):      # tachuelas: trampolines
    x,y=62+i*11,-50+i*1.5; m.cyl((x,y,.4),4.1,.8,esc(hx(P[c]),.8),24,bev=.2); m.cyl((x,y,1),3.7,.8,P[c],24,r2=3.2); m.cyl((x,y,1.45),2.2,.2,'#FFFFFF',20); marca('Trampolin','',tr(x,y,1.3))
def clip(x,y,rz,c): T=tr(x,y,.35,rz); m.tubo([(-4,1.2,0),(4,1.2,0),(5,0,0),(4,-1.2,0),(-5,-1.2,0),(-6.2,.4,0),(-5,2,0),(5.4,2,0)],.3,P[c],6,T)
clip(-24,-48,.5,'teal'); clip(28,-6,-.7,'mora')
b=bmesh.new(); bmesh.ops.create_icosphere(b,subdivisions=2,radius=4.4); [setattr(v,'co',v.co*(1+.3*noise.noise(v.co*.9))) for v in b.verts]; m.add(b,tr(-74,-18,3.9),'#FFFFFF',fn=lambda f,c:V(esc((1,.99,.95),R.uniform(.86,1.02)))); ut.sol('box',(-74,-18,3.8),(7,7,7.6))      # bola de papel
# ============================================================ sobre las mesas
so=Zona('SobreMesas',M()); m=so.m; Z=22
m.box((58,30,Z+5),(7,19,10),P['blanco'],.4,rot=(0,0,pi/2-.08)) if 0 else None
T=tr(50,33,Z,-.06); m.box((0,0,4.6),(21,6,9.2),P['blanco'],.4,m=T); m.box((0,-3,1.3),(21.1,.2,1.6),P['rojo'],0,m=T); so.sol('box',(50,33,Z+6),(21,6,12),-.06); texto(m,'COLORES',3.7,.25,P['rojo'],T@M.Translation((0,-3.1,5.4))@FR)
for i,c in enumerate(('rojo','amar','teal','azul','mora')): m.cyl((-8+i*4,0,8),1.75,11,P[c],14,m=T); m.cyl((-8+i*4,0,15),1.6,3.4,P[c],14,r2=.5,m=T)
gl=Zona('Globo',tr(23,33,Z)); m=gl.m      # globo terráqueo
m.cyl((0,0,1),5.4,2,P['madera2'],24,bev=.4); m.cyl((0,0,3),1,3,P['madera2'],12); gl.sol('cyl',(0,0,1),(10.8,10.8,2)); gl.sol('box',(0,0,12),(12,12,15))
m.ball((0,0,12.4),8,'#45B4F5',5,fn=lambda f,c:V(hx('#6FD04A')) if noise.noise(f.calc_center_median()*.19+V((4,1,2)))>.07 else c); m.toro((0,0,12.4),9,.5,P['amar'],36,6,rot=(pi/2,.35,0))
[m.ball((s*9*sin(.35),0,12.4+s*9*cos(.35)),.9,P['amar'],1) for s in(-1,1)]
m=so.m
m.cyl((-60,37,Z+5),4.6,10,P['teal'],20,bev=.3); so.sol('cyl',(-60,37,Z+5),(9.2,9.2,10)); [m.cyl((-60+dx,37+dy,Z+12),1.1,14,P[c],6,rot=(dy*.05,dx*.05,0),smooth=False) for dx,dy,c in((-2,1,'rojo'),(1.6,1.4,'amar'),(.4,-2,'mora'),(-1,-.6,'azul'))]      # vaso con lápices
for i,(x,y,c,a) in enumerate(((-34,18,'#FFE36B',.2),(-26,34,'#FF9CC7',-.25),(8,18,'#9BE8FF',.1))): m.box((x,y,Z+.12),(9,9,.2),c,0,(0,0,a)); [m.box((x,y+2.4-k*2,Z+.25),(6-k,.35,.04),esc(hx(c),.62),0,(0,0,a)) for k in range(3)]      # notas
m.ball((56,20,Z+3.6),3.9,'#F0403A',3,(1,1,.92)); m.cyl((56,20,Z+7.6),.35,2.4,P['madera2'],6,rot=(.2,.1,0)); m.ball((57.6,20,Z+8),1.5,'#5CC24A',1,(1,.5,.3)); so.sol('box',(56,20,Z+3.4),(6.4,6.4,6.8))      # manzana
libro(66,-28,15,17,13,3.6,P['azul'],.3,so); m.box((52,-20,15.12),(12,15,.2),'#FFFFFF',0,(0,0,.2)); [m.box((52+.9*sin(.2)*(4-k*2),-20+(4-k*2),15.25),(8,.4,.04),'#9CC4F0',0,(0,0,.2)) for k in range(5)]
# ventilador
ve=Zona('Ventilador',tr(-66,22,Z,pi/2-.12)); m=ve.m
m.cyl((0,0,1),6.4,2,P['marino'],28,bev=.4); m.cyl((0,0,7),1.1,12,P['tubo'],12); m.box((0,-4.6,2.2),(2.4,1.6,.6),P['rojo'],.2); m.cyl((0,1.4,16),3,6,P['marino'],20,rot=(pi/2,0,0),bev=.5); ve.sol('cyl',(0,0,1),(12.8,12.8,2)); ve.sol('box',(0,0,14),(4,8,24)); ve.sol('box',(0,-2.6,16),(20,3,20))
for y,r in((-4.4,6),(-4.4,10.4),(-1,10.6)): m.toro((0,y,16),r,.45 if r>10 else .28,'#FFFFFF',36,6,rot=(pi/2,0,0))
for i in range(16): a=i*pi/8; m.box((5.2*cos(a),-4.6,16+5.2*sin(a)),(10.4,.28,.28),'#FFFFFF',0,(0,-a,0)); m.box((10.5*cos(a),-2.7,16+10.5*sin(a)),(.3,3.6,.3),'#FFFFFF',0,(0,-a,0))
m.cyl((0,-4.9,16),1.9,.8,P['rojo'],16,rot=(pi/2,0,0),bev=.2)
for i in range(4): a=i*pi/2+.4; m.box((4.9*cos(a),-2.6,16+4.9*sin(a)),(8.4,.5,4.6),P['teal'],.2,(.35,-a,0))
vi=mod('Viento'); I.append(('Viento',M()))      # dibujo del aire: en el mapa será un efecto que se mueve
for i,(y,z,L) in enumerate(((16,32,34),(21,38,48),(27,43,40),(23,47,32),(30,35,30))): manguera(vi,[(-58+L*t/20,y+.1*t,z+1.4*sin(t*.56+i)) for t in range(21)],.34,'#FFFFFF',k=5)
# ============================================================ avión de papel
av=Zona('Avion',tr(70,-2,42,.5)@M.Rotation(-.12,4,'X')@M.Rotation(.1,4,'Y')); m=av.m
for s in(-1,1):
    for q,c in((((0,-15,0),(s*11,11,1.6),(s*1,11,0)),'#FFFFFF'),(((0,-15,0),(s*1,11,0),(0,11,-5)),'#DDE9FA')):
        b=bmesh.new(); f=b.faces.new([b.verts.new(p) for p in q]); f.normal_update(); bmesh.ops.solidify(b,geom=b.faces[:],thickness=.4); bmesh.ops.recalc_face_normals(b,faces=b.faces[:]); m.add(b,M(),c)
    m.box((s*3.4,6,1),(.2,7,.1),'#BFD2EE',0)
av.sol('box',(0,3,.4),(11,17,.8))
# ============================================================ librero
lb=Zona('Librero',M()); m=lb.m; LX0,LX1,LY=58,94,46; cx,cy,w,d=(LX0+LX1)/2,(LY+Y1)/2,LX1-LX0,Y1-LY; PIS=(2,22,42,62,80)
for x in(LX0,LX1): lb.box((x,cy,40.8),(2,d,81.6),P['madera'],.3,True)
m.box((cx,Y1-.6,40.8),(w,1,81),P['madera2'],0); lb.sol('box',(cx,Y1-.6,40.8),(w,1,81))
for z in PIS: lb.box((cx,cy-.2,z-1),(w-1.6,d,2),P['madera'],.3,True)
def fila(x,fin,z,cho=True):      # libros parados
    a=x
    while x<fin-1.8:
        g=min(R.uniform(2.4,4.6),fin-x); h=R.uniform(10.5,16.4); dd=R.uniform(8,10.5); c=hx(P[R.choice(('rojo','azul','teal','mora','naran','amar','rosa'))]); y=Y1-1.4-dd/2
        m.box((x+g/2,y,z+h/2),(g-.12,dd,h),c,.35); m.box((x+g/2,y+.3,z+h-.05),(g-.9,dd-1,.5),'#FFF8E6',0); [m.box((x+g/2,y-dd/2-.02,z+h*k),(g-.1,.12,.7),esc(c,1.35 if sum(c)<1.7 else .72),0) for k in(.2,.8)]; x+=g
    cho and lb.sol('box',((a+x)/2,Y1-6.4,z+7),(x-a,10,14))
fila(60,93,2); fila(60,75,22); fila(78,93,42); fila(60,76,62)
for i,c in enumerate(('teal','naran','rosa')): libro(85-i*.6,LY+7-i*.3,22+i*4.8,15-i*1.6,12-i,4.8,P[c],(-1)**i*.05,lb,lomo=(-1)**i)      # escalones del librero
libro(67,LY+7,42,14,12,4.8,P['mora'],.05,lb); libro(67.4,LY+7,46.8,12,11,4.8,P['amar'],-.05,lb,1); libro(67.2,LY+7.2,51.6,10.4,10,4.8,P['azul'],.04,lb)
m.cyl((86,LY+7,66),3.6,8,P['naran'],16,r2=4.4); m.cyl((86,LY+7,70),4.7,1.4,esc(hx(P['naran']),.9),16)
for k in range(9): a=k*2.4; m.ball((86+2.6*cos(a),LY+7+2.6*sin(a),73+k%3*1.6),2.2,esc(hx('#5CC24A'),R.uniform(.85,1.15)),1,(1,1,.8),smooth=False)      # planta
m.box((70,LY+7,83),(16,9,6),P['teal'],.8,seg=2); m.box((70,LY+2.4,83.4),(5,.4,2.6),P['amar'],.3)
# ============================================================ gente de juguete: solo para la muestra, enseña el tamaño
if not os.environ.get('SINGENTE'):
    ge=mod('Gente'); I.append(('Gente',M()))
    def persona(x,y,z=0,rz=0,zombie=False,col='azul',s=1.35,pose='corre',inc=.18,pelo='#3A2620'):
        piel='#7BD14E' if zombie else '#EDB98A'; c=P[col]; pa='#4A3F63' if zombie else '#3C4470'; T=tr(x,y,z,rz)@M.Scale(s,4); B=T@M.Translation((0,0,2))@M.Rotation(inc,4,'X'); q=ge      # mira hacia -Y
        q.box((0,0,1),(2,1.05,2),c,.18,m=B); q.box((0,-.05,2.75),(1.35,1.3,1.3),piel,.3,seg=2,m=B); q.box((0,.12,3.35),(1.5,1.4,.5),'#3E6B2A' if zombie else pelo,.2,m=B); q.box((0,.62,2.9),(1.45,.35,1.1),'#3E6B2A' if zombie else pelo,.1,m=B)
        for k in(-1,1):
            q.box((k*.32,-.72,2.8),(.34 if zombie else .24,.08,.36),'#FFF36B' if zombie else '#1D1B26',.03,m=B)
            L=T@M.Translation((k*.52,0,2.05))@M.Rotation(k*.75 if pose=='corre' else 0,4,'X'); q.box((0,0,-1),(.92,.95,2),pa,.12,m=L); q.box((0,-.1,-1.85),(.98,1.2,.4),'#2F2A40' if zombie else '#FFFFFF',.08,m=L)
            A=B@M.Translation((k*1.48,0,1.8))@M.Rotation(-1.5+k*.12 if zombie else(-k*.95 if pose=='corre' else -2.75),4,'X'); q.box((0,0,-.8),(.85,.9,1.9),piel if zombie else c,.14,m=A); q.box((0,0,-1.75),(.86,.92,.5),piel,.14,m=A)
    for a in((-1,25,23,1.5,False,'naran'),(-9,23,23,1.6,False,'azul'),(40,20,22,1.2,False,'rosa'),(-50,-16,8.8,2.9,False,'rojo'),(68,-20,15,1.3,False,'rosa'),(-10,-50,0,.5,False,'amar')): persona(*a)
    for a in((-24,24,23,1.5,True,'mora'),(-32,17,22,1.5,True,'azul'),(-52,-40,0,3,True,'mora'),(2,-36,0,-1.2,True,'naran'),(54,-14,15,1.6,True,'mora'),(26,-50,0,-1.3,True,'azul')): persona(*a)
    persona(-26,22,37,1.6,False,'azul',pose='alza',inc=.95); persona(71,1,42.8,.5,False,'amar',pose='alza')
for x,y in((-70,-36),(-30,-34),(10,-30),(28,-56)): marca('Spawn','',tr(x,y))
LUZ.update(alcance=40,brillo=.5)
terminar('salon',[('todo',(-14,-168,84),(2,8,30),34),('piso',(-34,-60,7),(4,30,24),20),('mesa',(-34,8,29),(50,36,36),22),('mochila',(-30,-52,9),(2,-14,14),24),('librero',(20,6,30),(80,54,40),24),('tunel',(-10.6,-46,5),(-8,-20,7),24),('venta',(8,-48,18),(-90,20,42),22)])
