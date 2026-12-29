# Hospital en Cuarentena: MUESTRA de la entrada (recepción, pasillo, habitación, farmacia y laboratorio).
# Sirve para aprobar el estilo antes de dibujar el mapa completo. Uso: ver modelar.sh. 1 unidad = 1 stud, Z arriba.
import sys,os; sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'../comun'))
from taller import *
P.update(piso='#7F9498',piso2='#5F757D',zoc='#22333F',bajo='#37606C',raya='#D3DFDA',alto='#86AAA6',marco='#24303C',techo='#6B7E84',metal='#98A4B0',metal2='#67727F',tela='#DCE6E4',verde='#4F8C86',vid='#142430')
FOC=neon('Focos','#EAF6FF'); ROJ=neon('LetrasRojas','#FF4632'); FRI=neon('Pantallas','#6FE6FF'); VER=neon('LiquidoVerde','#26BE60')
for n in('Focos','LetrasRojas','Pantallas','LiquidoVerde'): I.append((n,M()))
X0,X1,Y0,Y1,H=-50,50,-36,36,14
# ============================================================ calle y pisos
ca=Zona('Calle',M()); ca.sol('box',(0,0,-2),(220,220,4))
for i in range(-14,14):
    for j in range(-14,14):
        x,y=i*8,j*8
        if X0-1<x+4<X1+1 and Y0<y+4<Y1: continue
        cara(ca.m,[(x,y,-.3),(x+8,y,-.3),(x+8,y+8,-.3),(x,y+8,-.3)],esc(hx('#39415A'),R.uniform(.92,1.08)))
for i in range(13): ca.m.box((-48+i*8,-41,-.1),(7.8,9.4,.5),esc(hx('#7E8798'),R.uniform(.9,1.08)),.05)
su=mod('Suelo'); I.append(('Suelo',M()))
for i in range(25):
    for j in range(18):
        x,y=X0+i*4,Y0+j*4; c=esc(hx(P['piso'] if (i+j)%2 else P['piso2']),R.uniform(.9,1.08)); cara(su,[(x+.04,y+.04,.1),(x+3.96,y+.04,.1),(x+3.96,y+3.96,.1),(x+.04,y+3.96,.1)],c)
cara(su,[(X0,Y0,.06),(X1,Y0,.06),(X1,Y1,.06),(X0,Y1,.06)],'#33434C')
for y in(1.6,12.4): su.box((0,y,.1),(100,.5,.06),'#D8B23C',0)      # línea del piso del pasillo
# ============================================================ muros
mu=Zona('Muros',M()); BAN=((0,.8,P['zoc'],.18),(.8,4.7,P['bajo'],0),(4.7,5.1,P['raya'],.1),(5.1,99,P['alto'],0))
def pared(a,b,huecos=(),h=H,t=1.2,fuera=None):
    "muro de a a b; huecos: (distancia desde a, ancho, z abajo, z arriba, 'p'uerta, 'v'entana o 'd'ucto)"
    a,b=V(a),V(b); L=(b-a).length; an=atan2(b.y-a.y,b.x-a.x); mt=tr(a.x,a.y,0,an)
    def pz(s0,s1,z0,z1):
        if s1-s0<.05 or z1-z0<.05: return
        for q0,q1,c,g in BAN:
            u,w=max(z0,q0),min(z1,q1)
            if w-u>.03: mu.m.box(((s0+s1)/2,0,(u+w)/2),(s1-s0,t+g*2,w-u),c,0,m=mt)
        mu.sol('box',tuple(mt@V(((s0+s1)/2,0,(z0+z1)/2))),(s1-s0,t,z1-z0),an)
    s=0
    for d,w,z0,z1,q in sorted(huecos):
        pz(s,d-w/2,0,h); pz(d-w/2,d+w/2,0,z0); pz(d-w/2,d+w/2,z1,h); s=d+w/2; c=P['metal'] if q=='d' else P['marco']; g=1.1 if q=='d' else .7
        for k in(-1,1): mu.m.box((d+k*(w/2-g/2+.2),0,(z0+z1)/2),(g,t+.7,z1-z0),c,.08,m=mt)
        mu.m.box((d,0,z1+g/2-.2),(w+g,t+.7,g),c,.08,m=mt)
        if z0>0: mu.m.box((d,0,z0),(w+1.4,t+1.4,.5),P['raya'],.08,m=mt)
    pz(s,L,0,h); return mt
def reja(mt,d,w,z0,z1,n=2):      # ventana con travesaños
    for k in range(1,n+1): mu.m.box((d-w/2+w*k/(n+1),0,(z0+z1)/2),(.35,.35,z1-z0),P['marco'],0,m=mt)
    mu.m.box((d,0,(z0+z1)/2),(w,.35,.35),P['marco'],0,m=mt)
def tablones(mt,d,w,z0,z1,lado=-1,n=3):
    for k in range(n): mu.m.box((d,lado*1,z0+(k+.5)*(z1-z0)/n),(w+2.4,.35,1.2),esc(hx('#80695A'),R.uniform(.85,1.2)),0,(0,R.uniform(-.16,.16),0),m=mt)
fr=pared((X0,Y0),(X1,Y0),((22,11,4,10.4,'v'),(50,15,0,10.4,'p'),(78,11,4,10.4,'v')))
for d in(22,78): reja(fr,d,11,4,10.4); tablones(fr,d,11,4,10.4); mu.sol('box',(d-50,Y0,7.2),(11,1,6.4))
pared((X0,Y0),(X0,Y1),((43,9,0,9.6,'p'),)); pared((X1,Y0),(X1,Y1),((43,9,0,9.6,'p'),))
at=pared((X0,Y1),(X1,Y1),((16,9,5,10.4,'v'),(50,9,5,10.4,'v'),(84,9,5,10.4,'v')))
for d in(16,50,84): reja(at,d,9,5,10.4); mu.sol('box',(d-50,Y1,7.7),(9,1,5.4))
pared((X0,0),(X1,0),((11,8,0,9.6,'p'),(50,26,0,11.4,'p'),(89,8,0,9.6,'p')))
fa=pared((X0,14),(X1,14),((15,8,0,9.6,'p'),(26,7,4.2,9.6,'v'),(46,11,4.2,9.6,'v'),(60,7.4,0,9.6,'p'),(76,8,4.2,9.6,'v'),(89,9,0,9.6,'p')))
for d,w in((26,7),(76,8)): reja(fa,d,w,4.2,9.6,1); mu.sol('box',(d-50,14,7),(w,1,5.4))
pared((-17,14),(-17,Y1),((13,6.6,0,6.6,'d'),)); pared((17,14),(17,Y1),((11,7.6,0,9.6,'p'),))
# ducto: paso bajo de lámina entre la habitación y la farmacia
for k in(-1,1): mu.m.box((-17,27+k*3.5,3.4),(5,.4,6.8),P['metal'],.05); mu.sol('box',(-17,27+k*3.5,3.4),(5,.4,6.8))
mu.m.box((-17,27,7),(5,7.4,.4),P['metal'],.05); mu.sol('box',(-17,27,7),(5,7.4,.4)); mu.m.box((-17,27,.2),(5,6.6,.2),P['metal2'],0)
RJ=tr(-13.6,20.6,0,.3)@M.Rotation(-.3,4,'X')      # la reja que lo tapaba, recargada
for k in range(6): mu.m.box((0,0,.7+k*1.05),(6,.25,.6),P['metal2'],0,(.5,0,0),m=RJ)
for k in(-1,1): mu.m.box((k*3,0,3.2),(.5,.5,6.4),P['metal'],0,m=RJ)
# ============================================================ techo (modelo aparte: se quita para verlo de arriba)
te=Zona('Techo',M()); te.sol('box',(0,0,H+.6),(101,73,1.2))
for i in range(20):
    for j in range(14):
        if (i,j) in((6,8),(7,8),(13,3)): te.m.box((X0+i*5+2.5,Y0+j*5.143+2.57,H+1),(5,5.1,.2),'#1A242C',0); continue
        te.m.box((X0+i*5+2.5,Y0+j*5.143+2.57,H+.15),(4.86,5,.3),esc(hx(P['techo']),R.uniform(.92,1.08)),0)
te.m.box((0,0,H+1.2),(101,73,.5),'#2C3944',0)
def foco(x,y,l=7,rz=0,on=True,cuelga=0):
    T=tr(x,y,H-.25,rz)@M.Rotation(cuelga,4,'Y')@M.Translation((l/2 if cuelga else 0,0,0)); te.m.box((0,0,0),(l+.6,2.2,.5),P['marco'],.05,m=T); (FOC if on else te.m).box((0,0,-.25),(l,1.5,.2),'#FFFFFF' if on else '#8A969C',0,m=T)
    if on: marca('Luz','',tr(x,y,H-2))
for x,y,rz,on,cu in((-26,-18,0,1,0),(0,-18,0,1,0),(26,-18,0,1,0),(-36,7,0,1,0),(-12,7,0,0,.5),(12,7,0,1,0),(36,7,0,1,0),(-33,26,0,1,0),(0,26,0,1,0),(33,26,0,0,0)): foco(x,y,7,rz,on,cu)
marca('Luz','',tr(33,28,6))
te.m.box((8,11.4,12.4),(83,3.2,2.6),P['metal'],.12); [te.m.box((-32+k*9,11.4,12.4),(.5,3.7,3.1),P['metal2'],.05) for k in range(10)]      # ducto a la vista en el pasillo
# ============================================================ recepción
re=Zona('Recepcion',M()); m=re.m
re.box((20,-13,1.7),(20,4,3.4),P['bajo'],.15,True); m.box((20,-13,3.6),(21,5,.4),P['raya'],.12); re.box((31.4,-17,1.7),(4,12,3.4),P['bajo'],.15,True); m.box((31.4,-17,3.6),(5,13,.4),P['raya'],.12); m.box((20,-15.1,2),(18,.2,.4),'#C9564A',0)
def pantalla(m,x,y,z,rz): T=tr(x,y,z,rz); m.box((0,0,.3),(1.4,1,.5),P['marco'],.05,m=T); m.box((0,.1,1.8),(3.2,.4,2.2),P['marco'],.08,m=T); FRI.box((0,-.13,1.8),(2.8,.08,1.8),'#FFFFFF',0,m=T)
pantalla(m,16,-12.6,3.8,pi-.2); pantalla(m,25,-12.6,3.8,pi+.2)
def silla(m,x,y,rz,volt=0):
    T=tr(x,y,1 if volt else 0,rz)@M.Scale(.74,4)@M.Rotation(volt,4,'X'); [m.box(((k-1)*2.7,0,2),(2.4,2.4,.35),P['verde'],.12,m=T) for k in range(3)]; [m.box(((k-1)*2.7,1.2,3.6),(2.4,.35,2.6),P['verde'],.12,(-.12,0,0),m=T) for k in range(3)]; m.box((0,.2,1.6),(8,.4,.4),P['metal2'],0,m=T); [m.box((s*3.2,.2,.8),(.4,2.4,1.6),P['metal2'],0,m=T) for s in(-1,1)]
    re.sol('box',(x,y,1.2 if volt else 1.8),(6,2.2,2.4 if volt else 3.6),rz)
silla(m,-38,-9,0); silla(m,-27,-9,0); silla(m,-34,-22,pi); silla(m,-20,-25,.5,-pi/2)
def rueda(x,y,rz):      # silla de ruedas
    T=tr(x,y,0,rz)@M.Scale(.76,4); m.box((0,0,2.3),(2.6,2.6,.35),'#2F5E9A',.08,m=T); m.box((0,1.3,4),(2.6,.35,3),'#2F5E9A',.08,m=T); [m.toro((s*1.7,.3,1.7),1.5,.16,'#20262E',18,5,m=T,rot=(0,pi/2,0)) for s in(-1,1)]; [m.box((s*1.5,0,3.3),(.25,2.6,.25),P['metal'],0,m=T) for s in(-1,1)]; [m.toro((s*1.1,-1.5,.5),.38,.12,'#20262E',10,4,m=T,rot=(0,pi/2,0)) for s in(-1,1)]; re.sol('box',(x,y,1.7),(2.8,2.8,3.4),rz)
rueda(-6,-7,.7)
def camilla(Z,x,y,rz,cob=True):
    T=tr(x,y,0,rz)@M.Scale(.85,4); q=Z.m; q.box((0,0,3),(9,3.6,.4),P['metal'],.08,m=T); q.box((0,0,3.5),(8.6,3.3,.7),P['tela'],.2,m=T); q.box((-3.3,0,4.1),(1.7,2.5,.6),'#F3F7F6',.22,m=T); cob and q.box((1.6,0,3.7),(5.2,3.5,.6),P['verde'],.12,m=T)
    [q.box((s*3.4,k*1.4,1.7),(.25,.25,2.7),P['metal2'],0,m=T) for s in(-1,1) for k in(-1,1)]; [q.ball((s*3.4,k*1.4,.4),.4,'#20262E',1,m=T) for s in(-1,1) for k in(-1,1)]; [q.box((0,k*1.8,4.4),(4,.18,.9),P['metal'],0,m=T) for k in(-1,1)]; Z.sol('box',(x,y,1.7),(7.6,3.1,3.4),rz)
camilla(re,-24,9.6,.12); camilla(re,24,4.4,-.1,False)
for x in(-24,24):      # columnas
    re.box((x,-18,7),(2.6,2.6,14),P['alto'],.15,True); m.box((x,-18,2.6),(2.9,2.9,4.2),P['bajo'],.1); m.box((x,-18,4.9),(3,3,.4),P['raya'],0)
def poste(x,y): re.cyl((x,y,2.3),.22,4.6,'#D8B23C',8,True); m.cyl((x,y,.2),1.1,.4,'#20262E',12)
def cinta(a,b,z=4.2):
    a,b=V(a),V(b); d=b-a; n=max(4,round(d.length/1.3)); an=atan2(d.y,d.x)
    for k in range(n): p=a+d*(k+.5)/n; m.box((p.x,p.y,z-.5*sin(pi*(k+.5)/n)),(d.length/n+.03,.1,.7),'#F2C230' if k%2 else '#1F2530',0,(0,0,an))
poste(-12,-31); poste(-20,-31); cinta((-20,-31),(-12,-31)); poste(12,-31); poste(20,-30); cinta((12,-31),(20,-30))
for _ in range(34): x,y=R.uniform(-46,46),R.uniform(-33,12); m.box((x,y,.16),(1.1,1.5,.04),esc(hx('#D9DEDB'),R.uniform(.8,1)),0,(0,0,R.random()*6))
# letreros
def letrero(T,t,ancho,col=ROJ,s=2.5): m.box((0,0,0),(ancho,.6,3.4),P['marco'],.12,m=T); texto(col,t,s,.25,'#FFFFFF',T@M.Translation((0,-.42,0))@FR)
letrero(tr(0,-1.2,12.6),'URGENCIAS',19); letrero(tr(-39,-1.0,11.3),'CUARTOS',11,FRI,1.9); letrero(tr(39,-1.0,11.3),'ELEVADOR',12,FRI,1.9)
def cruz(M_,T,s): [M_.box((0,0,0),z,'#FFFFFF',0,m=T) for z in((s,.3,s/3),(s/3,.3,s))]
# ============================================================ habitación
ha=Zona('Habitacion',M()); m=ha.m
for k,x in enumerate((-43,-32)): camilla(ha,x,29,pi/2 if k else -pi/2)
for x in(-37.5,-26.5):      # cortinas de tela
    m.box((x,28,11),(.25,14,.25),P['metal'],0); y0=26 if x<-30 else 29; [m.box((x+(.25 if q%2 else -.25),y0+q*1.1,6),(.25,1.15,9.6),esc(hx('#5E9C95'),1.06 if q%2 else .92),0) for q in range(8 if x<-30 else 6)]
for x in(-39.6,-28.6): m.cyl((x,33.6,4),.14,8,P['metal'],6); m.box((x,33.6,7.9),(1.6,.15,.15),P['metal'],0); m.box((x+.6,33.6,7),(.8,.3,1.5),'#BFE3EA',.1); m.cyl((x,33.6,.15),.9,.3,P['metal2'],10)
m.box((-22,34.6,5.6),(3.8,1.4,3),P['marco'],.12); FRI.box((-22,33.86,5.7),(3.2,.06,2.2),'#FFFFFF',0); m.box((-22,34.6,2),(3,1.6,4),P['metal'],.1); ha.sol('box',(-22,34.4,3.4),(4,2,7))
[m.box((-23.2+k*.5,33.8,5.7+(.7 if k==2 else -.5 if k==3 else 0)),(.5,.05,.16),P['marco'],0) for k in range(6)]
# ============================================================ farmacia
fr_=Zona('Farmacia',M()); m=fr_.m
def estante(x,y,L,rz):
    T=tr(x,y,0,rz); [m.box((s*L/2,0,4.6),(.4,2.4,9.2),P['metal2'],0,m=T) for s in(-1,1)]
    for z in(.6,2.9,5.2,7.5): 
        m.box((0,0,z),(L,2.4,.3),P['metal'],0,m=T); u=-L/2+.8
        while u<L/2-.8:
            w=R.uniform(.7,1.4); hh=R.uniform(.8,1.7)
            if R.random()>.25: m.box((u+w/2,R.uniform(-.3,.3),z+.15+hh/2),(w*.9,1.3,hh),R.choice(('#C9564A','#D9A441','#4F9DA8','#DDE5E2','#5877A8','#6FA06A')),.05,m=T)
            u+=w+.12
    fr_.sol('box',(x,y,4.6),(L,2.4,9.2),rz)
estante(-6,34,14,0); estante(10,34,11,0); estante(-2,26,12,0)
fr_.box((-4,16.4,2),(12,3,4),P['bajo'],.12,True); m.box((-4,16.2,4.1),(12.6,3.6,.4),P['raya'],.1); cruz(VER,tr(-4,13.1,11.6),2.8)
# ============================================================ laboratorio
la=Zona('Laboratorio',M()); m=la.m
for k,x in enumerate((25,34,43)):
    la.cyl((x,32,.8),3.1,1.6,P['marco'],18,True); m.cyl((x,32,10.4),3.1,1.6,P['marco'],18); la.sol('cyl',(x,32,6),(5,5,9)); [m.cyl((x,32,z),2.75,.35,P['metal2'],18) for z in(1.8,9.5)]
    VER.cyl((x,32,5.6),2.35,7.6,'#FFFFFF',18); [m.box((x+2.6*cos(a),32+2.6*sin(a),5.6),(.3,.3,8),P['metal2'],0,(0,0,a)) for a in(pi/4+q*pi/2 for q in range(4))]; m.tubo([(x,32,11),(x,32,14)],.5,P['metal2'],8)
la.box((25,20.4,1.9),(3.4,7,3.8),P['metal2'],.12,True); m.box((25,20.4,3.95),(4,7.6,.3),P['raya'],.08)
for q,(yy,c) in enumerate(((18,'#C9564A'),(20,'#4F9DA8'),(22.4,'#D9A441'))): m.cyl((25,yy,4.8),.6,1.3,c,10,r2=.25); m.cyl((25,yy,5.7),.22,.7,P['tela'],8)
# ============================================================ elevador
el=Zona('Elevador',M()); m=el.m; Tm=P['metal']
el.box((55.4,7,-.1),(10,10,.5),P['metal2'],0,True)
for c,s in(((55.4,1.8,5.6),(10,.6,11.2)),((55.4,12.2,5.6),(10,.6,11.2)),((60.4,7,5.6),(.6,11,11.2)),((55.4,7,11.2),(10.6,11,.6))): el.box(c,s,'#7D8A96',0,True)
FOC.box((55.4,7,10.8),(5,5,.1),'#FFFFFF',0); m.box((60,7,4),(.3,9.6,.4),Tm,.05)
[m.box((50,7+s*3.7,4.8),(.5,2,9.6),Tm,.05) for s in(-1,1)]; m.box((49.1,7,11.2),(.5,5,1.8),P['marco'],.1); FRI.ext([(-.7,-.5),(.7,-.5),(0,.7)],.15,'#FFFFFF',tr(48.75,8.2,11.2,-pi/2)@FR); texto(FRI,'2',1.5,.15,'#FFFFFF',tr(48.8,6,11.2,-pi/2)@FR); m.box((49.2,13,5),(.3,1,1.8),P['marco'],.05); FRI.ball((49,13,5.3),.24,'#FFFFFF',1)
marca('Luz','',tr(55,7,8))
# ============================================================ fachada y ambulancia
fx=Zona('Fachada',M()); m=fx.m
m.box((0,-37.4,17.6),(46,1.4,7),P['marco'],.25); T=tr(0,-38.3,17.6)@FR
for k,ch in enumerate('HOSPITAL'): texto(ROJ if k<7 else m,ch,5.4,.5,'#FFFFFF' if k<7 else '#4A3438',tr(-17.5+k*5,-38.3,17.6)@FR)      # la última letra está fundida
fx.box((0,-40.5,11.4),(24,8,.9),P['marco'],.12,True); [fx.cyl((s*10.8,-43.6,5.6),.45,11.2,P['metal2'],10,True) for s in(-1,1)]
[m.box((0,s*36.6,14.8),(102,1.4,2.4),P['zoc'],.1) for s in(-1,1)]; [m.box((s*50.6,0,14.8),(1.4,74,2.4),P['zoc'],.1) for s in(-1,1)]
am=Zona('Ambulancia',tr(30,-56,0,1.15)); m=am.m
m.box((0,1.5,4.6),(7,12,6.4),'#D9E1E4',.4); m.box((0,-6.6,3.6),(6.6,5,4.4),'#D9E1E4',.5); m.box((0,-7.7,5),(5.8,2.6,2),P['vid'],.2,(.35,0,0)); m.box((0,0,1.4),(6.6,17,.8),'#20262E',.1); m.box((0,1.5,3.6),(7.1,12.05,1),'#C2483C',0); [m.cyl((s*3.2,y,1.3),1.3,.9,'#1A1F27',14,rot=(0,pi/2,0)) for s in(-1,1) for y in(-5.8,4.6)]; [m.box((s*3.56,2,5.6),z,'#3568A8',0) for s in(-1,1) for z in((.08,2.4,.8),(.08,.8,2.4))]
TA=tr(30,-56,0,1.15); ROJ.box((-1.6,-2.6,8.1),(1.8,1.2,.8),'#FFFFFF',.1,m=TA); FRI.box((1.6,-2.6,8.1),(1.8,1.2,.8),'#FFFFFF',.1,m=TA); am.sol('box',(0,-.7,4),(7,16.6,8))
marca('Luz','',tr(0,-50,10))
for x,y in((-8,-50),(8,-50),(0,-20),(-30,-28)): marca('Spawn','',tr(x,y))
LUZ.update(alcance=30,brillo=1.3)
terminar('hospital',[('frente',(-30,-96,22),(6,-30,10),30),('recep',(-4,-33,9),(6,10,6),20),('pasillo',(-46,7,8),(40,8,6),24),('lab',(20,17,9),(38,34,5),20),('farm',(-15,16,9),(8,34,5),20),('hab',(-19,16,9),(-44,34,4),20)])
