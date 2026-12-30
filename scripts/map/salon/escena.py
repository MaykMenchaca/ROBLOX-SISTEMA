# El Salón Gigante: infección de día en un salón de clases enorme. Medidas y recorridos: docs/mapas/salon.md.
# Uso: bash scripts/map/salon/modelar.sh v1   (foto rápida: FOTO=todas bash scripts/map/salon/modelar.sh v1)
# Escala: una mesa mide 22 studs de alto y tú 5, así que eres del tamaño de un lápiz. El pizarrón queda al norte (+Y).
import sys,os; sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'../comun'))
from taller import *
from mathutils import noise
P.update(pared='#BFEBD3',pared2='#93D6BB',blanco='#FFF9EC',madera='#D98B4A',madera2='#B66C35',mesa='#F9C765',canto='#A9693A',tubo='#93A5C2',marino='#2A2F55',rojo='#FF5A4F',azul='#2F8CFF',teal='#19C3B2',amar='#FFCB3D',mora='#8A5CF5',naran='#FF8A2E',rosa='#FF8AAE',oscuro='#1F2340',carton='#D9A066',carton2='#B97F48',hoja='#FFF8E6')
FOTOLUZ.update(sol='#FFF0D2',fuerza=2.6,cielo='#CFE6FF',ambiente=.9)
X0,X1,Y0,Y1,H=-190,190,-150,150,112; HM=22      # HM: alto de mesas y muebles bajos
LAM=neon('Lamparas','#FFF6DC'); I.append(('Lamparas',M()))
COLORES=('rojo','azul','teal','mora','naran','amar','rosa')
def pared(x,y,z,rz=0): return tr(x,y,z,rz)@FR      # texto de pie, mirando a -Y (girado con rz)
def manguera(m,pts,r,col,mt=None,k=8):
    "tubo de una sola pieza que dobla sin cortes"
    P_=[V(p) for p in pts]; b=bmesh.new(); G=[]; u=None
    for i,p in enumerate(P_):
        t=((P_[min(i+1,len(P_)-1)]-p).normalized()+(p-P_[max(i-1,0)]).normalized()).normalized(); u=(u-t*u.dot(t)).normalized() if u else t.orthogonal().normalized(); w=t.cross(u)
        G.append([b.verts.new(p+(u*cos(2*pi*j/k)+w*sin(2*pi*j/k))*r) for j in range(k)])
    for A,B in zip(G,G[1:]): [b.faces.new((A[j],A[(j+1)%k],B[(j+1)%k],B[j])) for j in range(k)]
    b.faces.new(G[0][::-1]); b.faces.new(G[-1]); bmesh.ops.recalc_face_normals(b,faces=b.faces[:]); m.add(b,mt or M(),col,True)
def arco(r,z,n=12): return [(-r,-1),(r,-1),(r,z)]+[(r*cos(pi*i/n),z+r*sin(pi*i/n)) for i in range(1,n)]+[(-r,z)]
def dintel(m,r,z,alto,g,col,mt):
    "relleno de una puerta cuadrada para que se vea redonda por arriba"
    m.ext([(r*cos(pi*i/12),z+r*sin(pi*i/12)) for i in range(13)]+[(-r,alto),(r,alto)],g,col,mt@M.Translation((0,g/2,0))@FR)
# ============================================================ piso de duela y paredes
pi_=Zona('Piso',M()); pi_.sol('box',(0,8,-2),(X1-X0+8,Y1-Y0+24,4))
cara(pi_.m,[(X0,Y0,-.12),(X1,Y0,-.12),(X1,Y1,-.12),(X0,Y1,-.12)],'#9C6233')
for i in range(38):
    y=Y0-R.uniform(0,40)
    while y<Y1:
        L=R.choice((36,44,52)); a,b=max(y,Y0),min(y+L,Y1); x=X0+i*10
        if b>a: cara(pi_.m,[(x+.08,a+.08,0),(x+9.92,a+.08,0),(x+9.92,b-.08,0),(x+.08,b-.08,0)],esc(mix(hx('#EDB873'),hx('#DA9A55'),R.random()),R.uniform(.96,1.05)))
        y+=L
mu=Zona('Paredes',M())
def muralla(T,L,huecos=()):
    "pared de largo L con su franja de abajo más oscura y zoclo; T: centro de la pared, adentro hacia -Y. huecos: (s,ancho,z0,z1)"
    m=mu.m; an=giro(T)
    def pz(a,b,z0,z1):
        if b-a<.05 or z1-z0<.05: return
        for u,w,c in((0,24,P['pared2']),(24,H,P['pared'])):
            q0,q1=max(z0,u),min(z1,w)
            if q1-q0>.05: m.box(((a+b)/2,1,(q0+q1)/2),(b-a,2,q1-q0),c,0,m=T)
        mu.sol('box',tuple(T@V(((a+b)/2,1,(z0+z1)/2))),(b-a,2,z1-z0),an)
        if z0==0: m.box(((a+b)/2,-.5,2.6),(b-a,1.4,5.2),P['blanco'],.3,m=T)
        if z0<24<z1: m.box(((a+b)/2,-.3,24),(b-a,1,1.4),P['blanco'],.2,m=T)
    s=-L/2
    for c,w,z0,z1 in sorted(huecos): pz(s,c-w/2,0,H); pz(c-w/2,c+w/2,0,z0); pz(c-w/2,c+w/2,z1,H); s=c+w/2
    pz(s,L/2,0,H)
TN,TS,TO,TE=tr(0,Y1),tr(0,Y0,0,pi),tr(X0,0,0,pi/2),tr(X1,0,0,-pi/2)
HOYOS=(-112,-20,104); VEN=(-72,0,72); VW,VZ0,VZ1=48,36,92
muralla(TN,380,[(x,11,0,11) for x in HOYOS]); muralla(TS,380); muralla(TO,300,[(y,VW,VZ0,VZ1) for y in VEN]); muralla(TE,300)
# ventanas con cortinas
m=mu.m
for c in VEN:
    T=TO@tr(c,0); zc=(VZ0+VZ1)/2
    for s in(-1,1): m.box((s*(VW/2-.6),0,zc),(2.4,3.4,VZ1-VZ0+2),P['blanco'],.3,m=T)
    m.box((0,-1.4,VZ0),(VW+5,6.4,2.1),P['blanco'],.3,m=T); m.box((0,0,VZ1),(VW+1,3.4,1.7),P['blanco'],.3,m=T); m.box((0,.4,zc),(1.4,1.6,VZ1-VZ0),P['blanco'],.1,m=T); m.box((0,.4,zc),(VW,1.5,1.4),P['blanco'],.1,m=T)
    m.tubo([(-VW/2-8,-3.4,96),(VW/2+8,-3.4,96)],.55,P['madera2'],8,T)
    for s in(-1,1):
        for q in range(6): m.box((s*(VW/2+7-q*1.7),-3.2+(.4 if q%2 else -.4),65.5),(1.9,1,60),esc(hx('#FFB64D'),1.05 if q%2 else .92),.2,m=T)
# techo: no hace sombra, para que el sol entre a todo el salón
if not FOTO:
    te=Zona('LejosTecho',M()); te.m.box((0,0,H+.6),(X1-X0,Y1-Y0,1.2),'#FFF6E4',0)
    for i in range(1,19): te.m.box((X0+i*20,0,H-.1),(.7,Y1-Y0,.5),'#E9DCC4',0)
    for j in range(1,15): te.m.box((0,Y0+j*20,H-.1),(X1-X0,.7,.5),'#E9DCC4',0)
for x in(-120,-15,90):
    for y in(-95,-50,60,105): LAM.box((x,y,H-1.2),(32,8,.6),'#FFFFFF',.1); m.box((x,y,H-.6),(34,10,1),P['blanco'],.2)
af=mod('LejosJardin'); I.append(('LejosJardin',M())); af.box((-290,0,-2),(188,420,4),'#7ED35B',0)      # lo que se ve por las ventanas
for x,y,r in((-250,-110,19),(-262,-60,23),(-240,-14,16),(-270,32,25),(-246,76,18),(-264,128,22)): af.cyl((x,y,16),2.6,32,'#9A6238',8); af.ball((x,y,36+r*.5),r,esc(hx('#5CC24A'),R.uniform(.88,1.1)),2,(1,1,.95),ruido=.2,smooth=False)
# ============================================================ túnel del ratón: corre por detrás de la pared del pizarrón
ra=Zona('Raton',M()); m=ra.m; ax,bx,YT=-124,116,164
cara(m,[(ax,Y1,.05),(bx,Y1,.05),(bx,YT,.05),(ax,YT,.05)],'#7A5A48'); ra.box(((ax+bx)/2,YT+1,6),(bx-ax+4,2,14),'#8A6650',0,True); ra.box(((ax+bx)/2,157,13),(bx-ax+4,15,2),'#6B4C3E',0,True)
for x in(ax-1,bx+1): ra.box((x,157,6),(2,14,12),'#8A6650',0,True)
for i in range(13): m.box((ax+8+i*18.6,YT-.4,6),(1.2,1,12),'#A97B55',.1)
for x in HOYOS:
    T=tr(x,Y1); dintel(m,5.5,5.4,11,2,P['pared2'],T@M.Translation((0,1,0))); manguera(m,[(a*1.04,-.5,max(.2,z)) for a,z in arco(5.5,5.4,16)[1:]]+[(-5.72,-.5,.2)],.75,P['madera'],T)
m.box((-112,Y1-1,14.6),(15,.8,4),P['madera2'],.3); LET=mod('Letras'); I.append(('Letras',M())); texto(LET,'MOUSE ST.',2.5,.3,P['blanco'],pared(-112,Y1-1.6,14.6))
def queso(x,y,s,rz):
    T=tr(x,y,0,rz)@M.Scale(s,4); m.ext([(-3,-2),(3.4,0),(-3,2)],2.6,'#FFCB3D',T,bev=.2); [m.ball((a,b,2.6),.5,'#E9A92A',1,(1,1,.3),m=T) for a,b in((-1.8,.6),(-.4,-.4),(1,.1))]
queso(-66,161,1.3,.4); queso(60,161,1.1,2.6); m.cyl((-90,161.6,2),2.2,4,P['rojo'],12); m.cyl((-90,161.6,4.2),2.6,.5,P['blanco'],12); m.box((28,161.4,2.4),(9,3.6,4.6),P['azul'],.6); m.box((28,162.6,6),(9,1.4,4),P['azul'],.5)      # mesita y sillón del ratón
ra.sol('box',(28,161.4,2.4),(9,3.6,4.8)); GU=neon('Guirnalda','#FFD57A'); I.append(('Guirnalda',M())); [GU.ball((ax+9+i*9.3,YT-2.2,10.4-.7*abs(sin(i*1.05))),.42,'#FFFFFF',1) for i in range(24)]
for x in(-80,-10,70): marca('Luz','',tr(x,157,9))
# ============================================================ pizarrón, abecedario, reloj y carteles
pz=Zona('Pizarron',M()); m=pz.m; BX,BZ=10,62; GI=mod('LetrasGis'); I.append(('LetrasGis',M()))
m.box((BX,Y1-.6,BZ),(150,2.4,56),P['madera'],.6); m.box((BX,Y1-1.6,BZ),(144,.8,50),'#2F7D5B',.1); pz.box((BX,Y1-4.4,32.3),(150,7.6,1.4),P['madera2'],.2,True)
texto(GI,'RUN!',34,.9,'#FFFFFF',pared(BX,Y1-2.2,BZ+2))
def gis(pts,c='#FFFFFF',g=.4): GI.tubo([(BX+x,Y1-2.2,BZ+z) for x,z in pts],g,c,4)
def aro(x,z,r,c='#FFFFFF',n=14,a0=0,a1=2*pi): gis([(x+r*cos(a0+(a1-a0)*i/n),z+r*sin(a0+(a1-a0)*i/n)) for i in range(n+1)],c)
aro(-60,14,4.4,'#FFE36B'); [gis([(-60+6*cos(a),14+6*sin(a)),(-60+8.4*cos(a),14+8.4*sin(a))],'#FFE36B') for a in(q*pi/4 for q in range(8))]
aro(60,-8,6.4,'#8CF07A'); [aro(60+s*2.5,-6.6,1.1,'#8CF07A',6) for s in(-1,1)]; gis([(56.6,-10.8),(58.6,-10),(60,-11.4),(61.7,-10),(63.6,-10.8)],'#8CF07A'); [gis([(60+s*6.4,-13.6),(60+s*9.8,-8.6),(60+s*10.6,-4.6)],'#8CF07A') for s in(-1,1)]
gis([(-24,-18),(22,-18)],'#FF8AD0'); gis([(22,-18),(17,-14.6)],'#FF8AD0'); gis([(22,-18),(17,-21.4)],'#FF8AD0')
for i,l in enumerate(((-66,-54),(-66,-50),(-66,-58))): gis([(l[0],-12-i*5),(l[1],-12-i*5)],'#9BD8FF')
for x,c in((-44,'#FFFFFF'),(-34,'#FF8AD0'),(-4,'#FFE36B'),(26,'#9BD8FF')): m.cyl((x,Y1-2.4,34),.95,7,c,10,rot=(0,pi/2,0))
m.box((52,Y1-3,33.8),(12,3.6,1.5),'#F4F0E4',.3); m.box((52,Y1-3,35.4),(12,3.6,1.8),P['marino'],.4); pz.sol('box',(52,Y1-3,34.6),(12,3.6,3.2))
for i,ch in enumerate('ABCDEFGHIJKL'):
    x=BX-68.75+i*12.5; c=P[COLORES[i*3%7]]; m.box((x,Y1-.4,100),(9.6,.6,11),c,.3); m.box((x,Y1-.8,100),(8.2,.5,9.6),P['blanco'],.2); texto(LET,ch,8.4,.3,c,pared(x,Y1-1.2,100))
RX,RZ=-100,72; W=dict(rot=(pi/2,0,0),smooth=False)      # reloj
m.cyl((RX,Y1-1,RZ),13,2.4,P['rojo'],36,bev=.4,**W); m.cyl((RX,Y1-2.2,RZ),11,.6,'#FFFFFF',36,**W); [m.box((RX+9.4*sin(a),Y1-2.6,RZ+9.4*cos(a)),(.7,.2,2.2),P['oscuro'],0,(0,a,0)) for a in(k*pi/6 for k in range(12))]
m.box((RX+2.6,Y1-2.8,RZ),(5.4,.3,1.1),P['oscuro'],0); ma=mod('Manecilla'); ma.box((0,0,0),(.8,.3,17),P['oscuro'],0); ma.cyl((0,-.2,0),1,.5,P['rojo'],12,**W); I.append(('Manecilla',tr(RX,Y1-3.4,RZ))); MOVILES.append(dict(n='Manecilla',Kind='Spin',Speed=-.25,Axis=[0,1,0]))
def cartel(T,w,h,col,lin,s=5,dib=None):
    m=pz.m; m.box((0,-.3,0),(w,.5,h),col,.2,m=T); m.box((0,-.6,0),(w-2,.4,h-2),P['blanco'],.1,m=T); [texto(LET,t,s,.3,col,T@M.Translation((0,-.95,(len(lin)-1)*s*.6-i*s*1.2))@FR) for i,t in enumerate(lin)]
cartel(tr(-160,Y1,70),34,26,P['mora'],('ZOMBIE','CLASS'),6.4); cartel(tr(-160,Y1,40),30,14,P['teal'],('SHHH!',),6.4)
cartel(TS@tr(120,0,70),40,28,P['azul'],('READ','OR RUN'),7); cartel(TS@tr(-134,0,66),44,30,P['naran'],('NO ZOMBIES','IN CLASS'),6); cartel(TE@tr(-46,0,78),36,18,P['rojo'],('LUNCH: 12:00',),4.4)
# puerta del salón (cerrada)
T=TE@tr(-104,0); m=pz.m; m.box((0,-.6,43),(50,2.4,88),P['blanco'],.5,m=T); m.box((0,-1.6,41),(42,1.6,82),P['naran'],.4,m=T); m.box((0,-2.4,58),(24,.6,30),P['blanco'],.3,m=T); m.box((0,-2.7,58),(21,.4,27),'#BFE8FF',.1,m=T); m.cyl((-16,-4,38),2.4,3.6,P['amar'],16,rot=(pi/2,0,0),bev=.4,m=T); m.box((0,-2.6,8),(42,.6,12),P['amar'],.2,m=T)
SA=neon('LetrasSalida','#3BF08A'); I.append(('LetrasSalida',M())); m.box((0,-1.4,95),(26,2.4,11),P['marino'],.4,m=T); texto(SA,'EXIT',8,.4,'#FFFFFF',T@M.Translation((0,-2.8,95))@FR)
# corcho de la pared del sur
T=TS@tr(-15,0,82); m.box((0,-.5,0),(132,1.6,40),P['madera'],.5,m=T); m.box((0,-1.3,0),(126,.8,34),'#D8A56B',.1,m=T)
for x,z,w,h,c,a in((-50,4,18,22,'blanco',.05),(-29,-3,16,20,'amar',-.06),(48,4,20,22,'blanco',-.04),(28,-4,15,18,'rosa',.07)): m.box((x,-2,z),(w,.3,h),P[c],0,(0,a,0),m=T); m.ball((x,-2.4,z+h/2-1.6),.9,P['rojo'],1,m=T)
m.ball((-50,-2.2,6),4.6,P['naran'],2,(1,.12,1),m=T); [m.box((-50+6.6*cos(a),-2.4,6+6.6*sin(a)),(2.6,.2,.6),P['naran'],0,(0,-a,0),m=T) for a in(k*pi/4 for k in range(8))]; m.box((48,-2.4,-1),(11,.2,8),P['azul'],0,m=T); m.ext([(-7,0),(7,0),(0,6)],.2,P['rojo'],T@M.Translation((48,-2.3,3))@FR)
m.box((0,-2,2),(30,.3,18),P['blanco'],0,m=T); texto(LET,'GRAB A',5.2,.3,P['rojo'],T@M.Translation((0,-2.4,5.4))@FR); texto(LET,'SNACK!',5.2,.3,P['rojo'],T@M.Translation((0,-2.4,-1.4))@FR)
# ============================================================ libros
def libro(Z,x,y,z,w,d,h,col,rz=0,lomo=-1,choca=True):
    "acostado; el lomo queda del lado -X (lomo=-1) o +X. Las hojas se ven por los otros tres lados"
    T=tr(x,y,z+h/2,rz); m=Z.m; g=.55
    for s in(-1,1): m.box((0,0,s*(h/2-g/2)),(w,d,g),col,.15,m=T)
    m.box((lomo*(w/2-.5),0,0),(1,d,h-.2),col,.25,m=T); m.box((-lomo*.4,0,0),(w-1.6,d-1.4,h-2*g),P['hoja'],0,m=T)
    for k in(1,2): m.box((-lomo*.4,0,-h/2+g+(h-2*g)*k/3),(w-1.5,d-1.3,.1),'#E2D4B4',0,m=T)
    if choca: Z.sol('box',(x,y,z+h/2),(w,d,h),rz)
el=Zona('Escalones')      # escalera de libros para muebles de 22: sube hacia +X, pegada por atrás (+Y). 5.5, 11 y 16.5
for x,hs in((-10,('teal',)),(0,('azul','rosa')),(10,('rojo','mora','amar'))): [libro(el,x,0,k*5.5,9.8,13-k*.4,5.5,P[c],0,(-1)**k) for k,c in enumerate(hs)]
def sube(x,y,rz=0,z=0): pon('Escalones',x,y,z,rz)
# ============================================================ mesas y sillas
def mesa(n,col,w,d,h=HM):
    Z=Zona(n); m=Z.m; m.box((0,0,h-1.1),(w,d,2.2),col,.7,seg=2); m.box((0,0,h-2.9),(w-3,d-3,1.6),P['canto'],.2); Z.sol('box',(0,0,h-1.8),(w,d,3.6))
    for sx in(-1,1):
        for sy in(-1,1): u,v=sx*(w/2-4),sy*(d/2-4); Z.cyl((u,v,(h-3)/2),1.3,h-3,P['tubo'],12,True); m.cyl((u,v,.9),2,1.8,P['marino'],12,bev=.3)
        m.cyl((sx*(w/2-4),0,h*.32),.7,d-8,P['tubo'],8,rot=(pi/2,0,0))
MX=(-105,-15,75); AY,BY=40,-35; mesa('MesaA',P['mesa'],56,30); mesa('MesaB','#8FD8E8',56,30)
for x in MX: pon('MesaA',x,AY); pon('MesaB',x,BY)
def silla(n,col,libros):
    "mira al pizarrón (+Y), asiento a 13; con libros se sube del piso al asiento y de ahí a la mesa"
    Z=Zona(n); m=Z.m; Z.box((0,0,12.2),(24,20,1.6),col,.6,True,seg=2); m.box((0,-9.6,28),(24,1.8,14),col,.7,seg=2); Z.sol('box',(0,-9.6,24),(24,1.8,22))
    for sx in(-1,1):
        Z.cyl((sx*10,8,5.7),1,11.4,P['tubo'],10,True); Z.cyl((sx*10,-8,5.7),1,11.4,P['tubo'],10,True); m.box((sx*10,-8.6,17.4),(1.6,1.2,9),P['tubo'],.2)
    if libros: libro(Z,-22.2,0,0,20,14,4.4,P['rojo'],.02); libro(Z,-17.2,0,4.4,10,13,4.4,P['amar'],-.02,1); libro(Z,2,4.4,13,16,9.6,4.4,P['mora'],.02)
silla('Silla',P['azul'],False); silla('SillaLibros',P['naran'],True)
for x,y,n,rz in((-105,15.6,'Silla',0),(-15,15.6,'SillaLibros',0),(75,15.6,'SillaLibros',0),(-105,-59.4,'SillaLibros',0),(-15,-59.4,'SillaLibros',0),(62,-64,'Silla',.25)): pon(n,x,y,0,rz)
# escritorio de la maestra: cajones abiertos en escalera y un túnel en medio
ec=Zona('Escritorio',M()); m=ec.m; ex,ey=-20,117
ec.box((ex,ey,24.8),(100,38,2.4),'#C9773C',.6,True); m.box((ex,ey,23.2),(97,35,.9),P['canto'],.1)
for x in(-57,17): ec.box((x,ey,11.4),(26,36,22.8),P['madera'],.3,True)
for k,(z,s) in enumerate(((.4,22),(6.9,15),(13.4,8))):
    h=6.1; ec.sol('box',(17,99-s/2,z+h/2),(22,s,h)); m.box((17,98.8-s/2,z+.45),(19.8,s-.8,.7),P['madera2'],0); [m.box((17+q*10.5,99-s/2,z+h/2),(1,s,h),P['madera2'],0) for q in(-1,1)]; m.box((17,99-s,z+h/2),(23.4,1.2,h),'#E9A25E',.25); m.cyl((17,97.9-s,z+3.2),1.1,1.6,P['amar'],12,rot=(pi/2,0,0)); m.box((17,99-s/2,z+h-.5),(20,s-.6,.9),(P['blanco'],P['rosa'],'#9BE8FF')[k],0)
    m.box((-57,98.6,z+h/2),(23.4,1.2,h),'#E9A25E',.25); m.cyl((-57,97.4,z+3.2),1.1,1.6,P['amar'],12,rot=(pi/2,0,0))
Z=26; libro(ec,-57,131.6,Z,20,20.4,4.4,P['azul'],0)      # del escritorio a la repisa del gis
gl=Zona('Globo',tr(22,122,Z)); m=gl.m; m.cyl((0,0,1),5.4,2,P['madera2'],24,bev=.4); m.cyl((0,0,3),1,3,P['madera2'],12); gl.sol('cyl',(0,0,1),(10.8,10.8,2)); gl.sol('box',(0,0,12),(12,12,15)); m.toro((0,0,12.4),9,.5,P['amar'],36,6,rot=(pi/2,0,0))
tt=mod('Tierra'); tt.ball((0,0,0),8,'#45B4F5',5,fn=lambda f,c:V(hx('#6FD04A')) if noise.noise(f.calc_center_median()*.19+V((4,1,2)))>.07 else c); I.append(('Tierra',tr(22,122,Z+12.4))); MOVILES.append(dict(n='Tierra',Kind='Spin',Speed=.5))
m=ec.m; m.box((-24,130,Z+.6),(15,8,1.2),P['marino'],.3); m.box((-24,132,Z+4),(2.4,1.6,7),P['marino'],.2); m.box((-24,130.6,Z+13),(28,1.8,17),P['marino'],.6); m.box((-24,129.6,Z+13),(25,.3,14),'#7FD8FF',0); ec.sol('box',(-24,131,Z+11),(28,8,22)); texto(m,'ZZZ...',5,.2,P['marino'],pared(-24,129.3,Z+13)); m.box((-24,119,Z+.5),(22,7,1),P['blanco'],.3)      # computadora
m.cyl((-4,128,Z+4),3.6,8,P['rosa'],18,bev=.3); ec.sol('cyl',(-4,128,Z+4),(7.2,7.2,8)); m.toro((-.2,128,Z+4),2,.55,P['rosa'],14,6,rot=(pi/2,0,0)); m.ball((4,108,Z+3.6),3.9,'#F0403A',3,(1,1,.92)); m.cyl((4,108,Z+7.6),.35,2.4,P['madera2'],6,rot=(.2,.1,0)); m.ball((5.6,108,Z+8),1.5,'#5CC24A',1,(1,.5,.3)); ec.sol('box',(4,108,Z+3.4),(6.4,6.4,6.8))
for x,y,c,a in((-48,108,'#FFE36B',.2),(-34,104,'#FF9CC7',-.2)): m.box((x,y,Z+.12),(10,10,.2),c,0,(0,0,a)); [m.box((x,y+2.4-k*2,Z+.25),(6-k,.35,.04),esc(hx(c),.62),0,(0,0,a)) for k in range(3)]
# ============================================================ puentes entre mesas
rg=Zona('Regla'); m=rg.m; m.box((0,0,.45),(46,8,.9),'#FFE04A',.2); rg.sol('box',(0,0,.45),(46,8,.9)); m.box((0,3.4,.93),(45,.5,.06),'#F0B92E',0)
for i in range(43): L=2.6 if i%5==0 else 1.4; m.box((-21+i,-3.8+L/2,.93),(.2,L,.06),P['oscuro'],0)
for i in range(8): texto(m,str(i+1),1.9,.06,P['oscuro'],tr(-16+i*5,.4,.95))
Mm=mod('ReglaMovil'); copia(Mm,Ms['Regla'],M())
pon('Regla',-60,36,HM); pon('Regla',30,-31,HM); pon('Regla',-149,36,HM); pon('Regla',-15,72,HM,pi/2); pon('Regla',96,2.5,HM,pi/2,1.13); pon('Regla',114,-33,HM,0,.7); pon('Regla',154.8,-33,HM,0,.7)
puerta('ReglaMovil','B',tr(-105,-31,HM),(0,0,.45),(46,8,.9),(45,0,0),1.4)
ut=Zona('Utiles',M()); ACO=M.Rotation(pi/2,4,'Y')
def lapiz(m,T,c,L=26,r=1.8):
    m.cyl((0,0,0),r,L,c,6,smooth=False,m=T); m.cyl((0,0,L/2+2.2),r,4.4,'#FFDDB0',12,r2=.6,smooth=False,m=T); m.cyl((0,0,L/2+5),.6,1.3,P['oscuro'],8,r2=.1,m=T); m.cyl((0,0,-L/2-.8),r*1.05,1.6,'#C9D3E6',14,m=T); m.cyl((0,0,-L/2-2.6),r,2.4,P['rosa'],14,m=T,bev=.4)
for k,(c,s) in enumerate((('rojo',0),('teal',pi))): lapiz(ut.m,tr(30,32.2+k*4.6,HM+2,s)@ACO,P[c],40,2.2)
ut.sol('box',(30,34.5,HM+2.2),(52,9,4.2)); [libro(ut,x,34.5,HM,8,12,2.2,P['azul'],0) for x in(-1.6,61.6)]
for k in range(5): libro(ut,-15,91.5,k*4.4,17-k*.4,11,4.4,P[COLORES[k]],(-1)**k*.03,(-1)**k)      # torre entre la mesa y el escritorio
bq=Zona('Banquito',tr(135,-33)); m=bq.m; m.cyl((0,0,20.8),10,2.4,P['rosa'],28,bev=.5); bq.sol('cyl',(0,0,20.8),(20,20,2.4))
for k in range(4): a=pi/4+k*pi/2; bq.cyl((6.6*cos(a),6.6*sin(a),9.8),1.2,19.6,P['madera'],10,True)
m.toro((0,0,8),6.6,.5,P['madera'],24,6)
# ============================================================ muebles bajos de cubos: adentro se pasa de uno a otro por atrás
cu=Zona('Cubiculo'); m=cu.m
cu.box((0,0,HM-1),(24,24,2),P['madera'],.2,True); m.box((0,-.3,.25),(22.7,21.6,.5),P['madera2'],0); cu.box((0,11.4,10),(24,1.2,20),P['madera2'],0,True)
for s in(-1,1): cu.box((s*11.7,-6,10),(.6,12,20),P['madera'],0,True); cu.box((s*11.7,5.4,17.5),(.6,10.8,5),P['madera'],0,True)
ta=Zona('CubiculoTapa'); ta.box((0,0,11),(1.4,24.4,22),P['madera'],.2,True)
OE=[-90+24*k for k in range(7)]; ES=[42-24*k for k in range(6)]      # y de cada cubo: oeste y este
for y in OE: pon('Cubiculo',-176.6,y,0,pi/2)
for y in ES: pon('Cubiculo',176.6,y,0,-pi/2)
for x,y in((-176.6,-102.7),(-176.6,66.7),(176.6,54.7),(176.6,-90.7)): pon('CubiculoTapa',x,y,0,pi/2)
ce=mod('Cestos'); I.append(('Cestos',M())); CE=COL['Cestos']=[]
def cesto(x,y,c,que):
    s=-1 if x<0 else 1; ce.box((x,y,4.4),(9,9.6,7.4),P[c],.8,seg=2); ce.box((x,y,8.2),(10,10.6,1),esc(hx(P[c]),1.12),.3); CE.append(('box',(x,y,4.6),(10,10.6,8.4),0))
    for k in range(4): u,v=x-2+4*(k%2),y-2+4*(k//2); ce.ball((u,v,9),1.9,P[COLORES[(k+que)%7]],1) if (k+que)%2 else ce.box((u,v,9),(3,3,3),P[COLORES[(k+que+2)%7]],.3,(.3,.2,k))
for x,y,c,q in((-172,-60,'rojo',0),(-172,-12,'amar',1),(-172,36,'azul',2),(172,24,'teal',3),(172,-48,'mora',4)): cesto(x,y,c,q)
for y in(-90,-42,6,54): marca('Luz','',tr(-180,y,12))
for y in(42,-6,-54): marca('Luz','',tr(180,y,12))
pc=mod('PuertaCubo'); pc.box((0,0,9.8),(22.4,.9,18.6),P['teal'],.3); pc.box((0,-.5,9.8),(18,.4,14),esc(hx(P['teal']),1.15),.2); pc.cyl((8,-1,10),.9,1.2,P['amar'],12,rot=(pi/2,0,0)); texto(pc,'A',7,.3,P['blanco'],pared(0,-.8,10))
hj=mod('HojaPapel'); hj.box((0,0,9.8),(22.2,.4,18.6),'#FFFFFF',0); [hj.box((0,-.25,3+k*2.6),(19,.1,.3),'#9CC4F0',0) for k in range(6)]; hj.box((-8.6,-.26,9.8),(.3,.1,18),'#FF8A9A',0); [hj.box((s*9,-.4,18.4),(4,.3,1.6),P['amar'],0,(0,s*.4,0)) for s in(-1,1)]
for y in(ES[0],ES[4]): puerta('PuertaCubo','A',tr(164,y,0,-pi/2),(0,0,9.8),(22.4,.9,18.6),(0,0,-20),1.2)
for y in(OE[0],OE[3],OE[6]): puerta('HojaPapel','Evento',tr(-164.2,y,0,pi/2),(0,0,9.8),(22.2,.5,18.6),(0,0,-20),1)
sube(-172,82.5,-pi/2); sube(-172,-118.5,pi/2); sube(172,70.5,-pi/2)
# percheros con mochilas y abrigos sobre el mueble del este
pe=Zona('Percheros',TE); m=pe.m; m.box((16,-.6,52),(140,1.2,5),P['madera'],.3)
for i in range(7):
    x=-44+i*20; m.cyl((x,-2.4,52),.7,3.6,P['amar'],10,rot=(pi/2,0,0)); c=P[COLORES[i%7]]
    if i%2: m.box((x,-3.4,40),(12,5,15),c,1.4,seg=2); m.box((x,-6.4,37),(9,1.6,7),esc(hx(c),.82),.6); manguera(m,[(x-3,-3,47),(x-2,-3,51),(x,-3,52.6),(x+2,-3,51),(x+3,-3,47)],.4,P['marino'])
    else: m.ext([(-6,0),(6,0),(4,17),(2,19),(-2,19),(-4,17)],2.4,c,M.Translation((x,-1.6,32))@FR); m.box((x,-4.2,40),(.5,.3,15),P['blanco'],0)
# plantas y regadera del oeste
mc=Zona('Maceta'); m=mc.m; m.cyl((0,0,3.6),3.6,7.2,P['naran'],16,r2=4.4); m.cyl((0,0,7.4),4.8,1.4,esc(hx(P['naran']),.9),16); mc.sol('cyl',(0,0,5),(9,9,10))
for k in range(10): a=k*2.4; m.ball((2.8*cos(a),2.8*sin(a),10+k%3*2),2.5,esc(hx('#5CC24A'),R.uniform(.85,1.15)),1,(1,1,.8),smooth=False)
for x,y,s in((-179.4,-90,1),(-179.4,-56,1.2),(-179.4,-14,1),(-179.4,6,1.2),(-179.4,60,1)): pon('Maceta',x,y,HM,x,s)
# ============================================================ librero gigante: cada repisa tiene su hueco y su escalera de libros
lb=Zona('Librero',M()); m=lb.m; A0,A1,B0,B1=120,186,128,149.4; cx,cy,w,d=(A0+A1)/2,(B0+B1)/2,A1-A0,B1-B0; PIS=((2,0),(22,0),(44,1),(66,-1),(88,1))
for x in(A0-1,A1+1): lb.box((x,cy,44),(2,d,88),P['madera'],.3,True)
m.box((cx,B1-.5,44),(w,1,87.6),P['madera2'],0); lb.sol('box',(cx,B1-.5,44),(w,1,87.6))
for z,lado in PIS: a,b=(A0,A1) if not lado else (A0,A1-19) if lado>0 else (A0+19,A1); lb.box(((a+b)/2,cy-.4,z-1),(b-a,d-.8,2),P['madera'],.3,True)
def fila(x,fin,z):      # libros parados
    a=x
    while x<fin-1.8:
        g=min(R.uniform(2.6,5),fin-x); h=R.uniform(10.5,16.2); dd=R.uniform(7,9); c=hx(P[R.choice(COLORES)]); y=B1-1.2-dd/2
        m.box((x+g/2,y,z+h/2),(g-.12,dd,h),c,.35); m.box((x+g/2,y+.3,z+h-.05),(g-.9,dd-1,.5),P['hoja'],0); m.box((x+g/2,y-dd/2-.02,z+h*.72),(g-.1,.12,.8),esc(c,1.35 if sum(c)<1.7 else .72),0); x+=g
    lb.sol('box',((a+x)/2,B1-5.2,z+7),(x-a,9,14))
fila(122,184,2); fila(122,162,22); fila(146,166,44); fila(143,161.6,66)
for z,s in((22,1),(44,-1),(66,1)):      # sube por el lado este, oeste y este
    e=A1-9.6 if s>0 else A0+9.6; f=e-s*9.4
    libro(lb,e,133,z,9,9.4,5.5,P['teal'],0,s); [libro(lb,e,142.8,z+k*5.5,9,9.4,5.5,P[c],0,s) for k,c in enumerate(('naran','azul'))]; [libro(lb,f,142.8,z+k*5.5,9,9.4,5.5,P[c],0,s) for k,c in enumerate(('mora','amar','rojo'))]
sube(169,121.4,pi)
# ============================================================ repisa de juguetes del sur
SZ=44; rp=Zona('Repisa',M()); m=rp.m; rp.box((15,-141.4,SZ-1),(150,17,2),P['madera'],.4,True)
for x in(-50,-8,36,80): m.box((x,-148.6,SZ-8),(2,1.6,12),P['madera2'],.2); m.box((x,-143,SZ-3.4),(2,11,2.6),P['madera2'],.2); m.box((x,-145.6,SZ-7.4),(1.8,9,1.8),P['madera2'],.1,(-.75,0,0))
def cubo(Z,x,y,z,s,c,ch,rz=0):
    T=tr(x,y,z+s/2,rz); Z.m.box((0,0,0),(s,s,s),P[c],s*.07,m=T); Z.sol('box',(x,y,z+s/2),(s,s,s),rz)
    for q in range(4): U=T@M.Rotation(q*pi/2,4,'Z'); Z.m.box((0,-s/2-.02,0),(s*.74,.16,s*.74),P['blanco'],0,m=U); texto(Z.m,ch,s*.66,.14,P[c],U@M.Translation((0,-s/2-.16,0))@FR)
for i,(ch,c) in enumerate(zip('ZOMBIE',('mora','teal','rojo','amar','azul','naran'))): cubo(rp,48-i*9.2,-145.4,SZ,8,c,ch,pi)
def oso(x,y,z,rz):
    m=rp.m; T=tr(x,y,z,rz); c,c2='#B9743F','#E8B27C'; m.ball((0,0,6),5.6,c,3,(1,.86,1.06),m=T); m.ball((0,-3.6,5.6),3.6,c2,2,(1,.42,1),m=T); m.ball((0,-.6,14),4.6,c,3,m=T); m.ball((0,-4.6,13),1.9,c2,2,(1,.7,.8),m=T); m.ball((0,-6,13.6),.6,P['oscuro'],1,m=T)
    for s in(-1,1): m.ball((s*3.6,0,17.8),1.7,c,2,(1,.6,1),m=T); m.ball((s*1.7,-4.6,15.2),.5,P['oscuro'],1,m=T); m.ball((s*5.6,-1.6,8),2.1,c,2,(.9,.9,1.7),m=T,rot=(0,s*.5,0)); m.ball((s*3.4,-5.4,2.2),2.4,c,2,(1,1.7,1),m=T); m.ball((s*3.4,-9.4,2.4),1.9,c2,2,(1,.4,1),m=T)
    rp.sol('box',(x,y,z+9),(10,8,18),rz)
oso(72,-144.6,SZ,pi); m.box((-22,-145,SZ+5),(9,6,9),P['azul'],.8,seg=2); m.box((-22,-145,SZ+12.4),(7,5,5),'#C9D3E6',.6,seg=2); [m.cyl((-22+s*1.8,-142.2,SZ+12.8),1,.6,P['amar'],12,rot=(pi/2,0,0)) for s in(-1,1)]; m.cyl((-22,-145,SZ+16),.3,2.6,P['oscuro'],6); m.ball((-22,-145,SZ+17.6),.8,P['rojo'],1); [m.cyl((-22+s*5.4,-145,SZ+5.6),1.1,6,'#C9D3E6',10) for s in(-1,1)]; rp.sol('box',(-22,-145,SZ+8),(11,6,16))      # robot
# elevadores de globos: suben de piso a repisa
gp=mod('GlobosPiso'); gp.box((0,0,.7),(14,14,1.4),P['madera'],.3); gp.box((0,0,1.45),(12,12,.12),P['amar'],0); [gp.box((s*6.7*(1-q),s*6.7*q,1.9),(14 if q else .8,.8 if q else 14,.9),P['madera2'],.2) for s in(-1,1) for q in(0,1)]
gg=mod('Globos')
for sx in(-1,1):
    for sy in(-1,1): gg.tubo([(sx*6.4,sy*6.4,2),(sx*1.2,sy*1.2,20)],.16,'#FFFFFF',4)
for i,(x,y,z,r) in enumerate(((0,0,30,5.4),(5.4,1,25,4.6),(-5,2.4,25.4,4.6),(1,-5.4,25.6,4.4),(-2.4,5.4,27.6,4.2),(4.6,-3,32,4))): gg.ball((x,y,z),r,P[COLORES[i]],3,(1,1,1.14)); gg.cyl((x,y,z-r*1.16),.7,.9,P[COLORES[i]],8,r2=.2)
for x,y in((140,118.6),(-68,-138.8)): I.append(('GlobosPiso',tr(x,y,-.9))); I.append(('Globos',tr(x,y,-.9)))
for n,ex_ in(('GlobosPiso',dict(Solid=1)),('Globos',{})): MOVILES.append(dict(n=n,Kind='Lift',Offset=[0,0,SZ-.5],Period=17,Phase=0,**ex_))
# ============================================================ rincón de juegos: alfombra, castillo de cubos y tren
KX,KY=-120,-106; al=Zona('Alfombra',tr(KX,KY)); m=al.m
for r,z,c in((37,.28,'mora'),(34,.34,'rosa'),(27.4,.4,'azul'),(21,.46,'amar')): m.cyl((0,0,z/2),r,z,P[c],56,smooth=False)
m.anillo((0,0,.24),29.2,29.8,.3,P['marino'],n=56); m.anillo((0,0,.24),32.2,32.8,.3,P['marino'],n=56)
for k in range(44): a=k*2*pi/44; m.box((31*cos(a),31*sin(a),.38),(5,.9,.2),P['madera2'],0,(0,0,a))
for x,y,ch,c in((-10,-10,'G','rojo'),(10,-10,'R','azul'),(-10,10,'A','teal'),(10,10,'B','naran')): cubo(al,x,y,.4,10,c,ch)
al.box((0,0,11.4),(31,31,2),P['mesa'],.4,True)
for x,y,ch,c in((-10.5,10.5,'Z','mora'),(10.5,10.5,'O','rosa'),(-10.5,-10.5,'M','teal')): cubo(al,x,y,12.4,8,c,ch,.05)
al.box((21,-9,3.2),(9,12,6),P['rojo'],.6,True)      # escalón del castillo
def vagon(n,c,loco=False):
    Z=mod(n); Z.box((0,0,2.2),(6,11,1.2),P['marino'],.3); [Z.cyl((s*3,y,1.4),1.4,.8,P['amar'],12,rot=(0,pi/2,0)) for s in(-1,1) for y in(-3.4,0,3.4)]
    if loco: Z.cyl((0,-1.6,5),2.4,8,P[c],16,rot=(pi/2,0,0),bev=.3); Z.box((0,3.6,6),(5.4,4,7),P[c],.4); Z.box((0,3.6,9.8),(6.4,5,.9),P['amar'],.2); Z.cyl((0,-4,8.2),.8,3,P['marino'],10,r2=1.2); Z.cyl((0,-5.8,5),1.6,.4,P['amar'],14,rot=(pi/2,0,0))
    else: Z.box((0,0,4.8),(5.6,10,4),P[c],.4); [Z.ball((x,y,7),1.6,P[k],1) for x,y,k in((-1,-3,'rojo'),(1,-1,'amar'),(-1,1.4,'teal'),(1,3.4,'naran'))]
    MOVILES.append(dict(n=n,Kind='Spin',Speed=.55,Pivot=[KX,KY,0],Knock=34))
vagon('TrenLoco','rojo',True); vagon('TrenVagon','azul')
for k,n in enumerate(('TrenLoco','TrenVagon','TrenVagon')): a=2-k*.41; I.append((n,tr(KX+31*cos(a),KY+31*sin(a),.5,a+pi)))
# ============================================================ mesita de dibujo
me=Zona('Mesita',tr(15,-104,-1.4)); m=me.m; m.cyl((0,0,13.9),22,2.2,'#FFB1A0',40,bev=.6); me.sol('cyl',(0,0,13.9),(44,44,2.2)); [me.cyl((15*cos(a),15*sin(a),7.1),1.4,11.4,P['blanco'],10,True) for a in(pi/4+k*pi/2 for k in range(4))]
m.box((6,8,15.1),(17,13,.2),'#FFFFFF',0,(0,0,.3)); m.ball((6,8,15.2),3.4,'#7BD14E',2,(1,1,.05)); [m.ball((6+s*1.3,8.6,15.35),.6,P['oscuro'],1,(1,1,.1)) for s in(-1,1)]
for x,y,c in((-12,8,'rojo'),(-15,0,'azul'),(-12,-8,'amar')): m.cyl((x,y,17),2.6,4,P['blanco'],14); m.cyl((x,y,19),2.2,.3,P[c],14); me.sol('cyl',(x,y,17),(5.2,5.2,4))
bn=Zona('Banco'); bn.cyl((0,0,5.9),6,1.8,P['teal'],22,bev=.4); bn.sol('cyl',(0,0,5.9),(12,12,1.8)); [bn.m.cyl((3.6*cos(a),3.6*sin(a),2.6),.8,5.2,P['madera'],8) for a in(k*2*pi/3 for k in range(3))]; bn.sol('cyl',(0,0,2.6),(8,8,5.2))
for x,y in((-4.9,-84),(34.9,-84),(-4.9,-124),(34.9,-124)): pon('Banco',x,y)
# ============================================================ fuerte de cartón
FX,FY,FW,FD=138,-118,50,36; fu=Zona('Fuerte',tr(FX,FY)); m=fu.m; CA,CB=P['carton'],P['carton2']
def cartonera(mt,L,puertas):
    s=-L/2; an=giro(mt)
    def pz(a,b,z0,z1):
        if b-a>.05 and z1-z0>.05: m.box(((a+b)/2,.5,(z0+z1)/2),(b-a,1,z1-z0),CA,0,m=mt); fu.sol('box',tuple(mt@V(((a+b)/2,.5,(z0+z1)/2))),(b-a,1,z1-z0),an)
    for c,w,z0,z1 in sorted(puertas): pz(s,c-w/2,0,18); pz(c-w/2,c+w/2,0,z0); pz(c-w/2,c+w/2,z1,18); s=c+w/2; [m.box((c+q*(w/2+.55),-.26,(z0+z1)/2),(1.2,.5,z1-z0+2.4),CB,0,m=mt) for q in(-1,1)]; m.box((c,-.2,z1+.6),(w,.5,1.2),CB,0,m=mt)
    pz(s,L/2,0,18)
cartonera(tr(0,FD/2,0,pi),FW,[(12,11,0,11.4),(-13,9,6,11)]); cartonera(tr(0,-FD/2),FW,[(-10,11,0,11.4),(12,9,6,11)]); cartonera(tr(-FW/2,0,0,-pi/2),FD-2,[(0,12,0,11.4)]); cartonera(tr(FW/2,0,0,pi/2),FD-2,[])
fu.box((0,0,19),(FW+3,FD+3,2),CA,.2,True); m.box((0,0,20.05),(3.4,FD+3,.12),'#F1DFB8',0)
texto(LET,'OUR FORT',4.6,.4,P['rojo'],tr(FX+1,FY+FD/2+.5,14.7,pi)@FR); texto(LET,'NO ZOMBIES!',3,.4,P['azul'],tr(FX-FW/2-.6,FY,14.8,-pi/2)@FR)
pf=mod('PuertaFuerte'); pf.box((0,0,5.6),(10.8,.7,11.2),CB,0); pf.box((0,-.5,5.6),(8,.3,1),'#F1DFB8',0,(0,.8,0)); pf.box((0,-.52,5.6),(8,.3,1),'#F1DFB8',0,(0,-.8,0))
puerta('PuertaFuerte','C',tr(FX-12,FY+FD/2-1.4,0,pi),(0,0,5.6),(10.8,.7,11.2),(0,0,-12),1.2)
[m.ball((x,y,1.4),4,P[c],2,(1,1,.4)) for x,y,c in((14,-8,'rosa'),(18,2,'teal'))]; marca('Luz','',tr(FX,FY,13))
sube(98,-131.4,0)
# ============================================================ mochilas con túnel
def resta(b,c):
    "a b le quita c (bmesh)"
    O=[]
    for k,x in enumerate((b,c)): bmesh.ops.recalc_face_normals(x,faces=x.faces[:]); me_=bpy.data.meshes.new('r%d'%k); x.to_mesh(me_); x.free(); o=bpy.data.objects.new('r%d'%k,me_); bpy.context.collection.objects.link(o); O.append(o)
    q=O[0].modifiers.new('b','BOOLEAN'); q.operation='DIFFERENCE'; q.solver='EXACT'; q.object=O[1]; r=bmesh.new(); r.from_mesh(bpy.data.meshes.new_from_object(O[0].evaluated_get(bpy.context.evaluated_depsgraph_get()))); [bpy.data.objects.remove(o) for o in O]; return r
def bloque(c,s,bev,seg):
    b=bmesh.new(); bmesh.ops.create_cube(b,size=1); [setattr(v,'co',V((v.co.x*s[0]+c[0],v.co.y*s[1]+c[1],v.co.z*s[2]+c[2]))) for v in b.verts]; bmesh.ops.bevel(b,geom=b.edges[:],offset=bev,segments=seg,affect='EDGES',profile=.5); return b
def tunel(r,z,d):
    b=bmesh.new(); A,B=[[b.verts.new((x,y,zz)) for x,zz in arco(r,z)] for y in(-d,d)]; b.faces.new(A); b.faces.new(B[::-1]); [b.faces.new((A[i],A[(i+1)%len(A)],B[(i+1)%len(A)],B[i])) for i in range(len(A))]; return b
def mochila(n,Mo,Mo2,Mo3):
    mo=Zona(n); m=mo.m
    dentro=lambda f,c:V(hx(Mo3)) if abs(f.normal.y)<.5 and abs(f.calc_center_median().x)<5.3 and f.calc_center_median().z<11 and (f.normal.z<-.01 or abs(f.normal.x)>.9) else c
    m.add(resta(bloque((0,0,15.6),(29,17,31.2),5,4),tunel(5,5.4,30)),M(),Mo,True,fn=dentro); m.add(resta(bloque((0,-9,8),(23,4.4,15.6),1.8,3),tunel(5.07,5.4,30)),M(),Mo2,True,fn=dentro)
    for y in(-11.3,8.7): manguera(m,[(x*1.06,y,max(.2,z)) for x,z in arco(5,5.4,16)[1:]]+[(-5.3,y,.2)],.8,P['amar'])
    m.box((0,0,.06),(9.6,20,.1),Mo3,0); manguera(m,[(-9.6,-8.5,19.6),(-9.2,-8.5,21),(-7.6,-8.5,22),(7.6,-8.5,22),(9.2,-8.5,21),(9.6,-8.5,19.6)],.5,P['amar']); m.box((9.6,-8.9,18.4),(1.2,.5,3),P['amar'],.2,(0,.2,0))
    m.toro((0,0,31),4.2,.95,P['marino'],24,8,rot=(pi/2,0,0)); [m.box((s*7.6,8.8,16),(3.6,1.4,24),Mo2,.5) for s in(-1,1)]; m.box((15.4,0,7.4),(3.6,10,13),Mo2,1.2,seg=2); m.cyl((15.8,0,14),2.9,15,'#7FD8FF',16); m.cyl((15.8,0,22.6),2.1,2.6,P['azul'],14); m.ball((0,-8.5,25.2),2,P['amar'],3,(1,.3,1))
    for s in(-1,1): mo.sol('box',(s*9.6,-1,15.6),(9.4,19,31.2))
    mo.sol('box',(0,-1,20.8),(10,19,20.8))
mochila('MochilaA','#7D55F2','#5F3AD2','#3A2A78'); mochila('MochilaB','#FF7A59','#E0563A','#7A2F2A')
pon('MochilaA',-140,112,0,.35); pon('MochilaA',-38,-112,0,-.2); pon('MochilaB',120,72,0,1.15); pon('MochilaB',66,-108,0,.15)
# ============================================================ tubos de cartón, útiles del piso y sobre las mesas
tc=Zona('TuboCarton'); b=bmesh.new(); G=[[b.verts.new((y,r*cos(q*pi/9),r*sin(q*pi/9)+6.6)) for q in range(18)] for y,r in((-14,7),(14,7),(14,6.2),(-14,6.2))]
for A,B in zip(G,G[1:]+G[:1]): [b.faces.new((A[q],A[(q+1)%18],B[(q+1)%18],B[q])) for q in range(18)]
bmesh.ops.recalc_face_normals(b,faces=b.faces[:]); tc.m.add(b,M(),CA,True); [tc.sol('box',(0,s*6.4,6.6),(28,1.4,9)) for s in(-1,1)]; tc.sol('box',(0,0,13.1),(28,10,1.4)); [tc.m.toro((x,0,6.6),6.7,.55,CB,24,6,rot=(0,pi/2,0)) for x in(-14,14)]
pon('TuboCarton',88,84,0,-.4); pon('TuboCarton',138,16,0,1.2); pon('TuboCarton',-88,132,0,.2)
m=ut.m
def acostado(x,y,rz,c,L=26): lapiz(m,tr(x,y,1.6,rz)@ACO,P[c],L); ut.sol('box',(x,y,1.7),(L+8,3.2,3.4),rz)
acostado(-150,-14,1.2,'rojo'); acostado(60,86,.4,'azul',24); acostado(118,-70,-.4,'amar'); acostado(-6,-138,.06,'mora',24)
def goma(x,y,z,rz): T=tr(x,y,z,rz); m.box((2,0,2.7),(13,7,5.2),P['rosa'],.8,seg=2,m=T); m.box((-3.4,0,2.7),(7.4,7.4,5.5),P['azul'],.4,m=T); ut.sol('box',(x,y,z+2.7),(16,7.4,5.4),rz)
goma(-60,20,0,.6); goma(140,46,0,-.7); goma(-112,86,0,.2)
def crayon(x,y,rz,c): T=tr(x,y,1.7,rz)@ACO; m.cyl((0,0,0),1.75,13,P[c],14,m=T); m.cyl((0,0,8.1),1.6,3.2,P[c],14,r2=.5,m=T); m.cyl((0,0,0),1.82,8,esc(hx(P[c]),.8),14,m=T); ut.sol('box',(x,y,1.7),(16,3.4,3.4),rz)
for a in((-34,-86,.5,'teal'),(100,-92,2.2,'rojo'),(-150,-64,-.4,'naran'),(118,0,1.4,'mora')): crayon(*a)
def bola(x,y,r):
    b=bmesh.new(); bmesh.ops.create_icosphere(b,subdivisions=2,radius=r*1.1); [setattr(v,'co',v.co*(1+.3*noise.noise(v.co*.9))) for v in b.verts]; m.add(b,tr(x,y,r*.97),'#FFFFFF',fn=lambda f,c:V(esc((1,.99,.95),R.uniform(.86,1.02)))); ut.sol('box',(x,y,r*.95),(r*1.75,r*1.75,r*1.9))
bola(-160,14,4); bola(43,-70,3.2); bola(112,100,4); bola(-70,-76,3.2)
def clip(x,y,rz,c): T=tr(x,y,.35,rz); m.tubo([(-4,1.2,0),(4,1.2,0),(5,0,0),(4,-1.2,0),(-5,-1.2,0),(-6.2,.4,0),(-5,2,0),(5.4,2,0)],.3,P[c],6,T)
clip(-36,-8,.5,'teal'); clip(50,-12,-.7,'mora'); clip(-128,60,.2,'rojo'); clip(150,-78,1,'azul')
so=Zona('SobreMesas',M()); m=so.m; Z=HM
T=tr(78,50,Z); m.box((0,0,4.6),(21,6,9.2),P['blanco'],.4,m=T); m.box((0,-3,1.3),(21.1,.2,1.6),P['rojo'],0,m=T); so.sol('box',(78,50,Z+6),(21,6,12)); texto(LET,'CRAYONS',3.7,.25,P['rojo'],T@M.Translation((0,-3.1,5.4))@FR)
for i,c in enumerate(('rojo','amar','teal','azul','mora')): m.cyl((-8+i*4,0,8),1.75,11,P[c],14,m=T); m.cyl((-8+i*4,0,15),1.6,3.4,P[c],14,r2=.5,m=T)
def vaso(x,y,z,c): m.cyl((x,y,z+5),4.6,10,P[c],20,bev=.3); so.sol('cyl',(x,y,z+5),(9.2,9.2,10)); [m.cyl((x+dx,y+dy,z+12),1.1,14,P[k],6,rot=(dy*-.05,dx*.05,0),smooth=False) for dx,dy,k in((-2,1,'rojo'),(1.6,1.4,'amar'),(.4,-2,'mora'),(-1,-.6,'azul'))]
vaso(-125,49,Z,'teal'); vaso(-8,-45,Z,'rosa')
def notas(x,y,w,d,c,rz,z=Z): m.box((x,y,z+.12),(w,d,.2),c,0,(0,0,rz)); T=tr(x,y,z+.25,rz); [m.box((0,d/2-1.6-k*2,0),(w-2.6,.35,.04),'#9CC4F0' if c=='#FFFFFF' else esc(hx(c),.62),0,m=T) for k in range(int(d/2)-1)]
notas(-100,34,14,17,'#FFFFFF',.15); notas(-18,31,9,9,'#FFE36B',-.2); notas(60,42,9,9,'#FF9CC7',.25); notas(58,-30,14,17,'#FFFFFF',-.15); notas(-24,-28,9,9,'#9BE8FF',.1); notas(90,-28,9,9,'#FFE36B',.2)
def jugo(x,y,z,rz,c): T=tr(x,y,z,rz); m.box((0,0,6),(7,5,12),P[c],.3,m=T); m.box((0,-2.6,6),(5,.2,5),P['blanco'],0,m=T); texto(LET,'JUICE',1.7,.2,P[c],T@M.Translation((0,-2.8,6))@FR); m.cyl((1.6,0,14),.35,5,P['blanco'],8,m=T); so.sol('box',(x,y,z+6),(7,5,12),rz)
jugo(-28,49,Z,.2,'naran'); jugo(-124,-45,Z,-.2,'azul'); jugo(180,42,Z,-pi/2,'rojo')
T=tr(-6,49,Z,-.1); m.box((0,0,2.4),(15,8,4.8),P['azul'],1,seg=2,m=T); m.box((0,3.8,8),(15,1.4,8),P['azul'],.6,(-.2,0,0),m=T); [m.box((q*3.4,0,5),(5,5,1.2),c,.2,m=T) for q,c in((-1,'#F6DFA8'),(1,'#7BD14E'))]; so.sol('box',(-6,49,Z+5),(15,9,10),-.1)      # lonchera
def abierto(x,y,z,rz,c):      # libro parado como casita: se pasa por abajo
    T=tr(x,y,z,rz)
    for s in(-1,1): m.box((s*4.6,0,5.6),(.7,14,13),c,.1,(0,-s*.72,0),m=T); m.box((s*4.1,0,5.2),(.7,13,11.8),P['hoja'],0,(0,-s*.72,0),m=T); so.sol('box',tuple(T@V((s*7.6,0,2.6))),(3,14,5.2),rz); so.sol('box',tuple(T@V((s*3,0,7.6))),(4,14,5),rz)
abierto(172,2,Z,0,P['rojo']); goma(64,-45,Z,.1)
T=tr(-108,-45,Z,.06); m.box((0,0,.9),(20,9,1.8),P['marino'],.4,m=T); m.box((0,2.8,1.9),(17,2.4,.3),'#A8E6C0',0,m=T); [m.box((-7.5+q*3,-2.6+p*2,2),(2,1.4,.6),P['blanco'] if q<4 else P['naran'],.1,m=T) for q in range(6) for p in(0,1)]; so.sol('box',(-108,-45,Z+.9),(20,9,1.8),.06)      # calculadora
T=tr(176,-78,Z); m.cyl((0,0,6),4,12,P['blanco'],18,bev=.4,m=T); m.cyl((0,0,13.6),3,3.4,P['naran'],16,r2=1,m=T); so.sol('cyl',(176,-78,Z+7),(8,8,14)); texto(LET,'GLUE',2.8,.4,P['naran'],tr(171.8,-78,Z+6,-pi/2)@FR)      # pegamento
# ============================================================ ventiladores y viento
ve=Zona('Ventilador'); m=ve.m; m.cyl((0,0,1),6.4,2,P['marino'],28,bev=.4); m.cyl((0,0,7),1.1,12,P['tubo'],12); m.box((0,-4.6,2.2),(2.4,1.6,.6),P['rojo'],.2); m.cyl((0,1.4,16),3,6,P['marino'],20,rot=(pi/2,0,0),bev=.5); ve.sol('cyl',(0,0,1),(12.8,12.8,2)); ve.sol('box',(0,0,14),(4,8,24)); ve.sol('box',(0,-2.6,16),(20,3,20))
for y,r in((-4.4,6),(-4.4,10.4),(-1,10.6)): m.toro((0,y,16),r,.45 if r>10 else .28,'#FFFFFF',36,6,rot=(pi/2,0,0))
for i in range(16): a=i*pi/8; m.box((5.2*cos(a),-4.6,16+5.2*sin(a)),(10.4,.28,.28),'#FFFFFF',0,(0,-a,0)); m.box((10.5*cos(a),-2.7,16+10.5*sin(a)),(.3,3.6,.3),'#FFFFFF',0,(0,-a,0))
m.cyl((0,-4.9,16),1.9,.8,P['rojo'],16,rot=(pi/2,0,0),bev=.2)
av=mod('AspasMesa'); [av.box((4.9*cos(a),0,4.9*sin(a)),(8.4,.5,4.6),P['teal'],.2,(.35,-a,0)) for a in(k*pi/2 for k in range(4))]; av.cyl((0,0,0),1.4,1.2,P['tubo'],12,rot=(pi/2,0,0))
for x,y,rz in((-178,36,pi/2),(178,-31,-pi/2)): T=tr(x,y,HM,rz); I.append(('Ventilador',T)); I.append(('AspasMesa',T@M.Translation((0,-2.6,16))))
vt=mod('VentiladorTecho'); vt.cyl((0,0,-7),.9,14,P['blanco'],12); vt.cyl((0,0,-16),4.6,5,P['naran'],24,bev=.8); vt.ball((0,0,-19.4),2.8,P['blanco'],2,(1,1,.7))
at=mod('AspasTecho'); [at.box((13*cos(a),13*sin(a),0),(18,5.4,.6),P['madera'],.2,(.16,0,a)) for a in(k*pi/2 for k in range(4))]; at.cyl((0,0,0),5,.8,P['tubo'],20)
VT=((30,-2),(-60,-2))
for x,y in VT: I.append(('VentiladorTecho',tr(x,y,H))); I.append(('AspasTecho',tr(x,y,H-15)))
MOVILES.append(dict(n='AspasMesa',Kind='Fan',Local=1,Axis=[0,1,0],Speed=22)); MOVILES.append(dict(n='AspasTecho',Kind='Fan',Local=1,Axis=[0,0,1],Speed=9))
viento((-40,36,40),(248,22,40),(36,0,0),37); viento((30,-31,40),(256,22,40),(-36,0,0),37)
for x,y in VT: viento((x,y,30),(26,24,60),(0,0,0),50)
# ============================================================ canicas que ruedan, aviones de papel
for n,c,(x,y),off,per in(('CanicaA','#3FA9FF',(-15,-4),(108,0,0),27),('CanicaB','#FF7AC8',(-40,66),(-84,0,0),21),('CanicaC','#5FE08A',(155,-14),(0,56,0),15)):
    q=mod(n); q.ball((0,0,0),4.4,c,4,fn=lambda f,k:V(hx('#FFFFFF')) if noise.noise(f.calc_center_median()*.33+V((2,7,1)))>.16 else k); I.append((n,tr(x,y,4.4))); MOVILES.append(dict(n=n,Kind='Roll',Offset=list(off),Period=per,Phase=0,Knock=30))
an=mod('Avion')
for s in(-1,1):
    for q,c in((((0,-15,0),(s*11,11,1.6),(s*1,11,0)),'#FFFFFF'),(((0,-15,0),(s*1,11,0),(0,11,-5)),'#DDE9FA')):
        b=bmesh.new(); f=b.faces.new([b.verts.new(p) for p in q]); f.normal_update(); bmesh.ops.solidify(b,geom=b.faces[:],thickness=.4); bmesh.ops.recalc_face_normals(b,faces=b.faces[:]); an.add(b,M(),c)
    an.box((s*3.4,6,1),(.2,7,.1),'#BFD2EE',0)
for a in(.6,3.4): I.append(('Avion',tr(96*cos(a),6+96*sin(a),78,a)@M.Rotation(.28,4,'Y')))
MOVILES.append(dict(n='Avion',Kind='Spin',Speed=-.2,Pivot=[0,6,78]))
# ============================================================ para saltar, volar y deslizarse
tq=mod('Tachuela'); tq.cyl((0,0,.4),4.1,.8,esc(hx(P['rojo']),.8),24,bev=.2); tq.cyl((0,0,1),3.7,.8,P['rojo'],24,r2=3.2); tq.cyl((0,0,1.45),2.2,.2,'#FFFFFF',20)
for x,y in((30,53),(-60,54),(-148,60),(116,22),(-60,-50),(30,-52),(118,-52),(-86,-60),(96,108),(-140,-46),(60,-138),(-127,8)): pon('Tachuela',x,y); marca('Trampolin','',tr(x,y,1.3))
rs=Zona('Resorte'); m=rs.m; m.cyl((0,0,.4),4.4,.8,P['marino'],24,bev=.2); manguera(m,[(3.2*cos(q*.5),3.2*sin(q*.5),.9+q*.045) for q in range(64)],.32,'#DDE4F2',k=5); m.cyl((0,0,4.2),4,.8,P['naran'],24,bev=.2); m.cyl((0,0,4.65),2.4,.14,'#FFFFFF',20); rs.sol('cyl',(0,0,2.3),(8.6,8.6,4.6))
def lanza(i,a,b,s): I.append(('Resorte',tr(*a))); marca('LanzadorA',i,tr(*a),(0,0,4.7)); marca('LanzadorB',i,tr(*b)); VUELOS[str(i)]=s
lanza(1,(79,Y1-6.4,33),(136,136,88),1.15); lanza(2,(22,-114,13.6),(20,-136,SZ),.9); lanza(3,(-158,88,0),(-40,144,33),1.25); lanza(4,(98,46,HM),(176,18,HM),.95); lanza(5,(-176,-34,HM),(-118,-36,HM),.85); lanza(6,(150,-128,20),(82,-137,SZ),1)
pt=Zona('PosteTirolesa'); pt.cyl((0,0,4.8),.6,9.6,P['azul'],8,True); pt.m.box((0,0,9.4),(3.4,.7,.7),P['amar'],.05); pt.m.cyl((0,0,.4),1.7,.8,P['marino'],10); cb=mod('Cables'); I.append(('Cables',M()))
def tirolesa(i,A,B):
    A,B=V(A),V(B); d=B-A; u=V((d.x,d.y,0)).normalized(); an=atan2(u.y,u.x)+pi/2; I.append(('PosteTirolesa',tr(*(A-u*3),an))); I.append(('PosteTirolesa',tr(*(B+u*4),an))); cb.tubo([A-u*3+V((0,0,8.8)),B+u*4+V((0,0,8.8))],.2,P['rojo'],5); marca('TirolesaA',i,M.Translation(A)); marca('TirolesaB',i,M.Translation(B))
tirolesa(1,(124,134,88),(0,45,HM)); tirolesa(2,(152,133,88),(150,-108,20)); tirolesa(3,(87,-137,SZ),(87,-42,HM)); tirolesa(4,(-52,-137,SZ),(-172,-72,HM))
pl=mod('Palanca'); pl.box((0,0,1.4),(3,2.4,2.8),P['marino'],.4,seg=2); pl.box((0,-.1,2.9),(2.2,1.8,.4),P['amar'],.1); pl.cyl((.5,0,4.4),.28,3.4,'#C9D3E6',8,rot=(0,.35,0)); pl.ball((1.1,0,6.1),.85,P['rojo'],2); COL['Palanca']=[('box',(0,0,1.5),(3,2.4,3),0)]
def palanca(g,x,y,z=0,rz=0): T=tr(x,y,z,rz); I.append(('Palanca',T)); marca('Palanca',g,T,(0,0,3))
palanca('A',52,51,HM); palanca('A',150,84); palanca('B',KX,KY+12,12.4); palanca('B',98,-46,HM); palanca('C',168,-12,HM,-pi/2); palanca('C',-8.6,-146.4,SZ,pi)
# ============================================================ salidas y potenciadores
for x,y in((-60,-22),(30,-22),(-150,76),(-104,70),(66,64),(110,48),(150,20),(145,-62),(-140,-30),(-60,-70),(-20,-128),(92,-76),(-168,130),(70,120),(108,-20),(-36,104)): marca('Spawn','',tr(x,y))
for x,y,z in((-50,157,0),(KX+10.5,KY-10.5,12.4),(-36,-138,SZ),(158,135,88),(FX+4,FY-4,0),(-20,120,0),(182,-30,0),(135,-33,HM)): marca('Buff','',tr(x,y,z))
LUZ.update(alcance=26,brillo=.6)
# ============================================================ pocas piezas para el teléfono: lo que no se repite mucho se funde en un modelo por zona
def fundir(destino,*nombres):
    if REVISAR: return      # para saber qué se encima con qué
    if destino not in Ms: Zona(destino,M())
    for n in nombres:
        for q,T in [x for x in I if x[0]==n]:
            copia(Ms[destino],Ms[n],T); k=T.to_scale().x; COL.setdefault(destino,[]).extend([(f,tuple(T@V(c)),tuple(v*k for v in t),giro(T)+rz) for f,c,t,rz in COL.get(n,[])])
        I[:]=[x for x in I if x[0]!=n]; Ms.pop(n); COL.pop(n,0)
fundir('SobreMesas','Banquito','Globo','PosteTirolesa','Palanca'); fundir('Utiles','Mesita','Banco','CubiculoTapa','Cestos'); fundir('Pizarron','Percheros','VentiladorTecho'); fundir('Letras','LetrasGis')
# gente de juguete para enseñar el tamaño: solo en las fotos (GENTE=1)
if os.environ.get('GENTE'):
    ge=mod('Gente'); I.append(('Gente',M()))
    for x,y,z,zo in((-60,-14,0,0),(20,-12,0,1),(-15,34,HM,0),(-60,36,HM+1,1),(-20,110,26,0),(140,135,88,0),(-120,-100,12,1),(20,-138,SZ,0),(100,60,0,1),(-140,95,0,0)):
        T=tr(x,y,z,R.uniform(0,6)); c=P['mora' if zo else 'naran']; k='#7BD14E' if zo else '#EDB98A'; [ge.box((s*.55,0,1),(.95,1,2),'#3C4470',.1,m=T) for s in(-1,1)]; ge.box((0,0,3),(2.1,1.1,2),c,.15,m=T); ge.box((0,0,4.6),(1.3,1.3,1.2),k,.3,m=T); [ge.box((s*1.5,0,3),(.85,.95,2),k if zo else c,.1,m=T) for s in(-1,1)]
terminar('salon',[('aerea',(-150,-190,190),(6,0,10),26),('entrada',(-60,-60,14),(0,60,34),18),('norte',(-120,20,46),(20,150,48),20),('este',(20,-20,40),(180,60,40),18),('oeste',(20,10,46),(-180,0,30),18),('rincon',(-40,-60,40),(-130,-115,8),20),('fuerte',(70,-60,34),(150,-120,14),22),('repisa',(10,-40,50),(10,-150,50),20),('librero',(90,60,60),(156,140,46),20),('raton',(-112,157,6),(0,157,5),20),('cubos',(-150,-100,12),(-176,20,10),20),('planta',(0,0,520),(0,1,0),40)])
