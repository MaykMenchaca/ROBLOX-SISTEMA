# El Pueblo de la Niebla: infección de noche. Medidas y recorridos: docs/mapas/pueblo.md.
# Uso: bash scripts/map/pueblo/modelar.sh v1   (foto rápida: FOTO=todas bash scripts/map/pueblo/modelar.sh v1)
import sys,os; sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'../comun'))
from taller import *
from mathutils import noise
P.update(pasto='#566B5E',pasto2='#465A52',asf='#414658',asf2='#4B5064',tierra='#6E6259',tierra2='#5E544E',losa='#7E8395',losa2='#6E7386',madera='#7A6557',madera2='#64534A',
    osc='#2B2C3A',hierro='#262836',piedra='#8A8D9E',piedra2='#737687',vid='#161B2A',luz='#FFB648',hueso='#C9C3B4',rojo='#9C4038',paja='#B99A55')
VEN=neon('Ventanas','#E67024'); FOC=neon('Focos','#FFBE64'); REL=neon('Reloj','#FFE9B0'); GAS=neon('Neones','#FF3C1C'); FRI=neon('NeonFrio','#8FD8FF'); BRA=neon('Brasas','#7CFFB0')
for n in('Ventanas','Focos','Reloj','Neones','NeonFrio','Brasas'): I.append((n,M()))
WIN={}
# ============================================================ piso
def en(x,y,r): return r[0]<=x<r[2] and r[1]<=y<r[3]
ASF=[(-156,-12,156,12),(-12,-156,12,-12)]; TIE=[(-180,-180,180,-156),(-180,156,180,180),(-180,-156,-156,156),(156,-156,180,156),(-68,12,-44,156),(44,12,68,156)]
VER=[(-119,12,-105,156),(-156,77,-68,91),(105,12,109,74),(105,74,119,156),(68,60,156,74),(-92,-156,-80,-12),(-156,-76,-12,-62),(-44,140,44,156),(94,-156,102,-12),(12,-112,156,-100)]
su=mod('Suelo'); I.append(('Suelo',M())); COL['Suelo']=[('box',(0,0,-2),(460,460,4),0)]
def camino(x,y):
    if any(en(x,y,r) for r in ASF): return 1
    if any(en(x,y,r) for r in TIE): return 2
    if any(en(x+2.2*noise.noise(V((x,y,0))*.13),y+2.2*noise.noise(V((x,y,9))*.13),r) for r in VER): return 3
    return 0
HV={}
def alto(x,y):
    if (x,y) not in HV: HV[x,y]=0 if any(camino(x+a,y+b) in(1,2) for a in(-2,2) for b in(-2,2)) else -.14-.22*R.random()
    return HV[x,y]
for i in range(-50,50):
    for j in range(-50,50):
        x,y=i*4,j*4; k=camino(x+2,y+2); n=.5+.5*noise.noise(V((x,y,3))*.05); r=R.random()
        c=mix(hx(P['asf']),hx(P['asf2']),n*.7+r*.3) if k==1 else mix(hx(P['tierra']),hx(P['tierra2']),n*.6+r*.4) if k in(2,3) else mix(hx(P['pasto']),hx(P['pasto2']),n*.6+r*.4)
        cara(su,[(a,b,alto(a,b)) for a,b in((x,y),(x+4,y),(x+4,y+4),(x,y+4))],c)
su2=mod('Calles'); I.append(('Calles',M()))
for i in range(13):      # raya gastada del centro
    for sg in(-1,1):
        if i and R.random()>.2: x=sg*(14+i*10.6); su2.box((x,0,.0),(5+R.random(),.7,.1),'#A08E4C',0)
        if i>1 and sg<0 and R.random()>.2: su2.box((0,-10-i*10.8,.0),(.7,5,.1),'#A08E4C',0)
for i in range(46):      # grietas
    k=R.random()<.7; x,y=(R.uniform(-150,150),R.uniform(-11,11)) if k else (R.uniform(-11,11),R.uniform(-150,-14)); a=R.uniform(0,6.3); q=[(x,y)]
    for _ in range(3): a+=R.uniform(-.8,.8); q.append((q[-1][0]+2*cos(a),q[-1][1]+2*sin(a)))
    for a_,b_ in zip(q,q[1:]): d=V(b_)-V(a_); su2.box(((a_[0]+b_[0])/2,(a_[1]+b_[1])/2,0),(d.length+.1,.22,.08),'#262A38',0,(0,0,atan2(d.y,d.x)))
def acera(x0,y0,x1,y1,paso=6,c1=P['losa'],c2=P['losa2'],falta=.06):
    nx,ny=max(1,round((x1-x0)/paso)),max(1,round((y1-y0)/paso)); dx,dy=(x1-x0)/nx,(y1-y0)/ny; cara(su2,[(x0,y0,.05),(x1,y0,.05),(x1,y1,.05),(x0,y1,.05)],'#3E4250')
    for i in range(nx):
        for j in range(ny):
            if R.random()<falta: continue
            su2.box((x0+dx*(i+.5),y0+dy*(j+.5),.02),(dx-.25,dy-.25,.36),mix(hx(c1),hx(c2),R.random()),.0,(R.uniform(-.012,.012),R.uniform(-.012,.012),0))
for sx in(-1,1):
    acera(*sorted((sx*12,sx*156))[:1],-18,sorted((sx*12,sx*156))[1],-12); acera(*sorted((sx*68,sx*156))[:1],12,sorted((sx*68,sx*156))[1],18); acera(*sorted((sx*12,sx*18))[:1],-156,sorted((sx*12,sx*18))[1],-18)
acera(-44,12,44,52,7,'#868A9C','#74788C',.04)
# ============================================================ ayudas
def vent(Z,mt,x,z,w=4.4,h=4.8,tablas=False,t=1.2):
    m=Z.m; m.box((x,-.16,z),(w,.3,h),P['vid'],0,m=mt); m.box((x,t+.05,z),(w,.2,h),P['vid'],0,m=mt)
    for q in(-1,1): m.box((x+q*(w/2+.2),-.3,z),(.5,.6,h+.9),P['madera2'],0,m=mt); m.box((x,-.3,z+q*(h/2+.2)),(w+1.2,.7,.5),P['madera2'],0,m=mt)
    m.box((x,-.35,z),(.28,.3,h),P['madera2'],0,m=mt); m.box((x,-.35,z),(w,.3,.28),P['madera2'],0,m=mt); WIN.setdefault(Z.n,[]).append((mt,x,z,w,h,t))
    if tablas:
        for q in range(3): m.box((x,-.62,z+(q-1)*h*.33),(w+1.8,.3,1.05),esc(hx(P['madera']),R.uniform(.85,1.25)),0,(0,R.uniform(-.22,.22),0),m=mt)
def prende(n,T,cuales):
    for k in cuales:
        mt,x,z,w,h,t=WIN[n][k]; X=T@mt
        for y,s in((-.35,1),(t+.19,-1)):
            for a in(-1,1):
                for b in(-1,1): cx,cz=x+a*w/4,z+b*h/4; VEN.box((cx,y,cz),(w/2-.3,.06,h/2-.3),'#FFFFFF',0,m=X)
        q=X@V((x,-3,z)); marca('Luz','',M.Translation(q))
def grada(Z,x,y,z0,ang,H,w=7,run=1.45,c='#7A6557'):
    "escalera de interior: escalones cerrados, sin barandal"
    d=V((cos(ang),sin(ang)))
    for i in range(H): Z.box((x+d.x*run*(i+.5),y+d.y*run*(i+.5),z0+(i+1)/2),(run,w,i+1),esc(hx(c),1.05 if i%2 else .9),0,False,ang)
    for i in range(H): Z.sol('box',(x+d.x*run*(i+.5),y+d.y*run*(i+.5),z0+i+.5),(run+.1,w,1),ang)
def baranda(m,a,b,col=P['madera2'],h=3.4,paso=3,mt=None,choca=None):
    a,b=V(a),V(b); d=b-a; n=max(1,round(d.length/paso)); an=atan2(d.y,d.x)
    for i in range(n+1): p=a+d*i/n; m.box((p.x,p.y,p.z+h/2),(.45,.45,h),col,0,m=mt)
    c=(a+b)/2; m.box((c.x,c.y,c.z+h),(d.length+.5,.7,.4),col,0,(0,0,an),m=mt); m.box((c.x,c.y,c.z+h*.5),(d.length,.3,.3),col,0,(0,0,an),m=mt)
    if choca: choca.sol('box',(c.x,c.y,c.z+h/2),(d.length+.4,.6,h),an)
def piso(Z,x0,y0,x1,y1,z,col=P['madera'],g=1,tab=2.6):
    "piso de tablas con choque; z es la cara de arriba"
    n=max(1,round((y1-y0)/tab)); dy=(y1-y0)/n
    for i in range(n): Z.m.box(((x0+x1)/2,y0+dy*(i+.5),z-g/2),(x1-x0,dy-.08,g),esc(hx(col),R.uniform(.86,1.12)),0)
    Z.sol('box',((x0+x1)/2,(y0+y1)/2,z-g/2),(x1-x0,y1-y0,g))
def solera(Z,x0,y0,x1,y1,col,z=.12):
    n=max(1,round((y1-y0)/3)); dy=(y1-y0)/n
    for i in range(n): cara(Z.m,[(x0,y0+dy*i+.05,z),(x1,y0+dy*i+.05,z),(x1,y0+dy*(i+1)-.05,z),(x0,y0+dy*(i+1)-.05,z)],esc(hx(col),R.uniform(.85,1.12)))
def mueble(Z,q,x,y,rz=0,z=0):
    T=tr(x,y,z,rz); m=Z.m; a=rz
    def s(c,sz): Z.sol('box',tuple(T@V(c)),sz,a)
    if q=='mesa': m.box((0,0,3),(6,4,.5),'#6B5548',.1,m=T); [m.box((i*2.5,j*1.5,1.4),(.5,.5,2.8),'#54443C',0,m=T) for i in(-1,1) for j in(-1,1)]; s((0,0,1.6),(6,4,3.2))
    if q=='sofa': m.box((0,0,1.2),(8,3.4,1.8),'#6D4A52',.35,m=T); m.box((0,1.4,2.8),(8,1.1,3),'#6D4A52',.35,m=T); [m.box((i*3.9,0,2),(1.1,3.4,2.4),'#5B3D45',.3,m=T) for i in(-1,1)]; s((0,.3,1.6),(8.8,3.6,3.2))
    if q=='cama': m.box((0,0,1.2),(5.6,9,1.2),'#54443C',.1,m=T); m.box((0,-.2,2.2),(5.4,8.6,1),'#8B8FA3',.3,m=T); m.box((0,3.2,2.9),(4,1.8,.7),'#A9ADBF',.25,m=T); m.box((0,4.5,2.6),(5.8,.5,4.2),'#54443C',.1,m=T); s((0,0,1.4),(5.6,9,2.8))
    if q=='librero':
        m.box((0,0,4),(6,1.6,8),'#54443C',.1,m=T)
        for k in range(3):
            m.box((0,-.6,1.8+k*2.4),(5.2,.6,1.9),'#2F2832',0,m=T); [m.box((-2.3+j*.62,-.75,1.6+k*2.4),(.45,.5,R.uniform(1.1,1.6)),R.choice(('#7C4B45','#4B6A72','#7A6A45','#5A4F74')),0,m=T) for j in range(8) if R.random()<.72]
        s((0,0,4),(6,1.6,8))
    if q=='caja': m.box((0,0,2),(4,4,4),P['madera'],.12,m=T); [m.box((0,j*2.02,2),(4.1,.14,.7),P['madera2'],0,(0,k,0),m=T) for j in(-1,1) for k in(.75,)]; s((0,0,2),(4,4,4))
    if q=='barril': m.cyl((0,0,2.2),1.7,4.4,'#6B4F42',12,m=T,smooth=False); [m.cyl((0,0,k),1.8,.35,P['hierro'],12,m=T,smooth=False) for k in(1,3.4)]; Z.sol('cyl',tuple(T@V((0,0,2.2))),(3.5,3.5,4.4))
# ============================================================ casa de dos pisos: se cruza por abajo y arriba sale al balcón o a los tablones
def casa2(n,col,tec,marco):
    Z=Zona(n); w,d=36,30; m=Z.m
    solera(Z,-17,-14,17,14,P['madera2'])
    paredes(Z,w,d,13,col,dict(f=[(0,9,9.5)],a=[(-11,8,9.5)],i=[(-6,8,9.5)]),tablas=1.9,marco=marco,zoc=P['piedra2'])
    paredes(Z,w,d,10.5,esc(hx(col),1.06),dict(f=[(0,9,9)],i=[(4,7,9)],d=[(-4,7,9)]),z0=13,tablas=1.9,marco=marco)
    L=lados(w,d)
    for x in(-11.5,11.5): vent(Z,L['f'][0],x,6.4,tablas=x<0); vent(Z,L['f'][0],x,18.6,tablas=x>0)
    vent(Z,L['d'][0],5,6.4); vent(Z,L['d'][0],7,18.6,tablas=True); vent(Z,L['a'][0],-9,18.6); vent(Z,L['a'][0],6,18.6,tablas=True); vent(Z,L['i'][0],-8,6.4,tablas=True)
    for s in(-1,1): m.box((0,s*(d/2+.2),13.1),(w+.9,.7,.9),marco,0); m.box((s*(w/2+.2),0,13.1),(.7,d+.9,.9),marco,0)
    piso(Z,-16.8,-13.8,16.8,6.2,13); piso(Z,-16.8,6.2,-3.8,13.8,13); piso(Z,14.2,6.2,16.8,13.8,13)
    grada(Z,-4,10,0,0,13,7.2,1.4)
    baranda(m,(-3.6,6,13),(9.5,6,13),marco,choca=Z)
    piso(Z,-12,-22.4,12,-15,13,P['madera2']); [Z.cyl((x,-21.4,6),.55,12.2,marco,8,True) for x in(-11,11)]; [m.box((x-sg*1.2,-21.4,11),(3,.4,.5),marco,0,(0,sg*.8,0)) for x,sg in((-11,-1),(11,1))]
    baranda(m,(-11.7,-22,13),(-3.5,-22,13),marco,choca=Z); baranda(m,(3.5,-22,13),(11.7,-22,13),marco,choca=Z); [baranda(m,(s*11.7,-22,13),(s*11.7,-15.4,13),marco,choca=Z) for s in(-1,1)]
    m.box((0,-18.6,.2),(24,7.6,.3),P['madera2'],.05)
    tejado(Z,w,d,23.5,12,tec,col,mt=M()); Z.box((9,4,31),(3.4,3.4,11),'#5B4A4C',.15); m.box((9,4,36.8),(4.2,4.2,.8),'#4A3C40',.1); vent(Z,tr(w/2,0,0,pi/2),0,27.6,3.6,3.8); vent(Z,tr(-w/2,0,0,-pi/2),0,27.6,3.6,3.8,True)
    mueble(Z,'sofa',10,-8,-.2); mueble(Z,'librero',15.4,1,-pi/2); mueble(Z,'mesa',-11,-9,.3); mueble(Z,'cama',11.6,-8.4,pi,13); mueble(Z,'librero',-14,-12.6,pi,13)
    m.cyl((0,-3,11.4),.12,1.4,P['hierro'],5); m.cyl((0,-3,10.6),1.5,.8,marco,10,r2=.5)
casa2('CasaA','#76809A','#454963','#434659'); casa2('CasaB','#8E7466','#523F45','#4F4246')
# ============================================================ cabaña de un piso: tres salidas
def casa1(n,col,tec,marco):
    Z=Zona(n); w,d=30,24; m=Z.m; solera(Z,-14,-11,14,11,P['madera2'])
    paredes(Z,w,d,12,col,dict(f=[(-5,8,9.5)],a=[(5,8,9.5)],d=[(-3,8,9.5)]),tablas=1.8,marco=marco,zoc=P['piedra2']); L=lados(w,d)
    vent(Z,L['f'][0],6,6.4,5.4); vent(Z,L['a'][0],7,6.4,tablas=True); vent(Z,L['i'][0],0,6.4,5.4); vent(Z,L['d'][0],7,6.4,3.6,tablas=True)
    tejado(Z,w,d,12,10,tec,col); Z.box((-8,-3,19),(3.2,3.2,12),'#5B4A4C',.15); m.box((-8,-3,25.2),(4,4,.8),'#4A3C40',.1); vent(Z,tr(w/2,0,0,pi/2),0,15.4,3,3)
    m.box((-5,-15.4,.2),(14,6.4,.3),P['madera2'],.05); [Z.cyl((-5+s*6.4,-17.6,4.8),.45,9.6,marco,8,True) for s in(-1,1)]; m.box((-5,-15,10),(16,7.4,.6),tec,.05,(.16,0,0)); Z.sol('box',(-5,-15,9.9),(16,7,.6))
    mueble(Z,'mesa',-9,4,.2); mueble(Z,'sofa',7,-8.6,pi); mueble(Z,'librero',-6,10,0)
casa1('CabanaA','#6C8A80','#3A4C4A','#3E4A4C'); casa1('CabanaB','#8A6F70','#4A3A44','#4A3C44')
def casa(n,x,y,rz,luces): T=tr(x,y,0,rz); I.append((n,T)); prende(n,T,luces); return T
H1=casa('CasaA',-114,-38,pi,(1,3,6)); H2=casa('CasaB',-40,-130,pi/2,(3,4,9)); H3=casa('CasaA',40,-130,-pi/2,(2,3,10))
casa('CabanaA',86,36,0,(0,2)); casa('CabanaB',-134,-96,pi/2,(0,)); casa('CabanaA',-108,-134,pi,(0,4)); casa('CabanaB',82,-132,pi,(0,2))
# ============================================================ hotel: dos pisos y azotea
TH=tr(-50,-40,0,pi); ho=Zona('Hotel',TH); m=ho.m; w,d=56,36; CH='#83707E'; MH='#4A4052'; solera(ho,-27,-17,27,17,'#5F4C52')
paredes(ho,w,d,13,CH,dict(f=[(0,12,10.5)],a=[(-14,9,9.5),(20,8,9.5)],d=[(-8,8,9.5)]),marco=MH,zoc=P['piedra2']); paredes(ho,w,d,13,esc(hx(CH),1.05),dict(f=[(0,9,9)],d=[(2,8,9)],a=[(-22,8,9)]),z0=13,marco=MH)
L=lados(w,d)
for x in(-21,-12,12,21): vent(ho,L['f'][0],x,6.6,4.8,5.6,x in(-12,)); vent(ho,L['f'][0],x,19,4.8,5.6,x==21)
for x in(-20,-2,2.5,12): vent(ho,L['a'][0],x,19 if x!=2.5 else 6.6,4.4,5,x==2.5)
for y in(-8,10): vent(ho,L['i'][0],y,6.6,4.4,5); vent(ho,L['i'][0],y,19,4.4,5,y<0); y>0 and vent(ho,L['d'][0],y,19,4.4,5)
for z in(13.1,26.4): [m.box((0,s*(d/2+.3),z),(w+1.4,.9,1.2),MH,.1) for s in(-1,1)]; [m.box((s*(w/2+.3),0,z),(.9,d+1.4,1.2),MH,.1) for s in(-1,1)]
piso(ho,-26.8,-16.8,26.8,8,13,'#6F5A60'); piso(ho,-26.8,8,-16,16.8,13,'#6F5A60'); piso(ho,3,8,26.8,16.8,13,'#6F5A60'); grada(ho,-15.6,12.2,0,0,13,7.6,1.42,'#6B4A50'); baranda(m,(-15.6,8,13),(-1.4,8,13),MH,choca=ho)
piso(ho,-26.8,-16.8,26.8,-7.6,26,'#565B6B'); piso(ho,-26.8,-7.6,-2,.6,26,'#565B6B'); piso(ho,17,-7.6,26.8,.6,26,'#565B6B'); piso(ho,-26.8,.6,26.8,16.8,26,'#565B6B'); grada(ho,-1.6,-3.5,13,0,13,7.6,1.42,'#6B4A50')
for a_,b_ in(((-27.4,-17.4),(27.4,-17.4)),((-27.4,17.4),(27.4,17.4)),((-27.4,-17.4),(-27.4,17.4)),((27.4,-6),(27.4,17.4))): c=((a_[0]+b_[0])/2,(a_[1]+b_[1])/2,27.2); ho.box(c,(abs(a_[0]-b_[0])+1.2,abs(a_[1]-b_[1])+1.2,2.4),esc(hx(CH),.9),.1,True)
piso(ho,-9,-25,9,-18,13,'#6F5A60'); [ho.cyl((x,-24,6),.7,12.2,MH,10,True) for x in(-8,8)]; baranda(m,(-8.7,-24.7,13),(8.7,-24.7,13),MH,choca=ho); [m.box((x,-21.5,14.6),(.4,7,3),MH,0) for x in(-8.7,8.7)]
m.box((0,-21.4,.2),(20,7,.3),'#5F4C52',.05); ho.box((13,-9,1.8),(12,3,3.6),'#5B4450',.2,True); m.box((13,-9,3.8),(12.6,3.6,.4),'#7A5F66',.1); m.box((13,2,5),(9,.6,5),'#54443C',.1); ho.sol('box',(13,2,3.8),(9,.8,7.6)); [m.box((9.6+i*1.7,1.6,3.6+j*1.6),(1.1,.3,1),P['luz'] if (i+j)%4==0 else '#3A2E34',0) for i in range(5) for j in range(3)]
mueble(ho,'sofa',-17,-12,pi); mueble(ho,'mesa',-19,-2,.3); mueble(ho,'cama',-21,-9,pi/2,13); mueble(ho,'cama',22,-10,0,13); mueble(ho,'librero',12,15.6,0,13)
for k,ch in enumerate('HOTEL'):      # letrero en el techo: la O está apagada
    X=TH@M.Translation((-14+k*7,-17.2,32.6))@FR; texto(GAS if ch!='O' else m,ch,8.4,.8,'#FFFFFF' if ch!='O' else '#4B3A3C',X if ch!='O' else M.Translation((-14+k*7,-17.2,32.6))@FR)
for x in(-16,-5,5,16): m.box((x,-16.6,31),(.6,.6,8),P['hierro'],0); m.box((x,-14.8,30),(.4,6,.4),P['hierro'],0,(.9,0,0))
m.box((0,-16.7,29),(38,.4,.5),P['hierro'],0); m.box((0,-16.7,34),(38,.4,.5),P['hierro'],0); prende('Hotel',TH,(0,2,3,5,8,11)); ho.box((-12,12.5,28.4),(7,6,4.6),'#6C7080',.2,True)
# ============================================================ iglesia con torre, reloj y campana
TI=tr(0,104); ig=Zona('Iglesia',TI); m=ig.m; CI='#8D8799'; MI='#4C4860'; w,d=44,72; solera(ig,-21,-35,21,35,'#6A6472')
paredes(ig,w,d,13,CI,dict(f=[(0,10,11)],a=[(0,10,11)],d=[(4,9,10)],i=[(4,9,10)]),marco=MI,t=1.6,zoc=P['piedra2']); paredes(ig,w,d,8,CI,dict(f=[(0,7,7)]),z0=13,marco=MI,t=1.6)   # arriba: paso del coro a la torre
L=lados(w,d)
for q in('d','i'):
    for y in(-26,-11,19): vy=y if q=='d' else -y; mt=L[q][0]; m.box((vy,-.2,12.4),(4.6,.4,8),P['vid'],0,m=mt); m.cyl((vy,-.2,16.4),2.3,.4,P['vid'],16,rot=(pi/2,0,0),m=mt,smooth=False); m.anillo((0,0,0),2.3,3,.9,MI,0,pi,12,m=mt@M.Translation((vy,.1,16.4))@FR); [m.box((vy+s*2.65,-.4,12.2),(.7,.9,8.6),MI,0,m=mt) for s in(-1,1)]; m.box((vy,-.5,7.9),(6.4,1.2,.7),MI,.1,m=mt); [VEN.box((vy+a*1.12,-.44,10.2+b*3),(1.9,.06,2.6),'#FFFFFF',0,m=TI@mt) for a in(-1,1) for b in range(3) if y!=19]
    for y in(-34,-18.5,-3.5,12,27,34): ig.box((23.2 if q=='d' else -23.2,y,8),(2.6,2.6,16),esc(hx(CI),.9),.2,True); m.box((22.9 if q=='d' else -22.9,y,16.6),(2.2,2.8,1.6),MI,.2)
tejado(ig,d,w,21,17,'#454463',CI,mt=tr(0,0,0,pi/2),al=2,filas=8)
for y in(-20,0,20): m.box((0,y,21.6),(42,1.2,1.2),'#5C4B48',0); [m.box((s*9,y,28),(1,1,16),'#5C4B48',0,(0,-s*.75,0)) for s in(-1,1)]; [ig.cyl((11 if s>0 and y<0 else s*14,y,10.4),1.3,21,CI,10,True) for s in(-1,1)]; [m.cyl((11 if s>0 and y<0 else s*14,y,k),1.9,1,MI,10) for s in(-1,1) for k in(.6,20)]
for y in(-9,-1.5,15,22):
    if y==-1.5: continue
    for s in(-1,1): ig.box((s*8.4,y,1.8),(7.4,2,.5),P['madera'],.08); ig.box((s*8.4,y+1,3),(7.4,.4,2.8),P['madera'],.08); [m.box((s*8.4+k*3.4,y+.2,1.2),(.4,2.4,2.4),P['madera2'],0) for k in(-1,1)]; ig.sol('box',(s*8.4,y+.3,2),(7.4,2.6,4))
for s in(-1,1):      # velas a los lados del pasillo del fondo
    ig.box((s*13,31,1.4),(8,3.4,2.8),'#6A6472',.15,True)
    for k in range(5): h=.8+.35*((k*3)%4); m.cyl((s*13-3+k*1.5,31,2.8+h/2),.32,h,P['hueso'],7); BRA.ball((s*13-3+k*1.5,31,3.1+h),.24,'#FFFFFF',1,(1,1,1.7),m=TI)
piso(ig,-20.4,-34.4,12,-23,13,P['madera2']); piso(ig,12,-34.4,20.4,-30,13,P['madera2']); grada(ig,16.6,-10.6,0,-pi/2,13,7,1.5); baranda(m,(-20.2,-23,13),(12,-23,13),MI,choca=ig); ig.cyl((-10,-23.6,6),.8,12,MI,8,True); ig.cyl((9,-23.6,6),.8,12,MI,8,True)
marca('Luz','',TI,(0,-10,14)); marca('Luz','',TI,(0,20,14)); marca('Luz','',TI,(0,-54,8))
# torre
TT=tr(0,-44.6); m2=ig.m
for z0,h,pu in((0,13,dict(f=[(0,9,11)],a=[(0,9,11)])),(13,12,dict(d=[(0,7,9)],i=[(0,7,9)],a=[(0,7,9)])),(25,19,{})):
    for q,(mt,Lg,sg) in lados(17,17).items(): muro(ig,TT@mt,Lg-(3.2 if q in'di' else 0),h,CI if z0!=13 else esc(hx(CI),1.05),[(sg*s,a,b) for s,a,b in pu.get(q,[])],marco=MI,z0=z0,t=1.6,zoc=P['piedra2'])
    for sx in(-1,1):
        for sy in(-1,1): m.box((sx*8.6,-44.6+sy*8.6,z0+h/2),(1.7,1.7,h),esc(hx(CI),.86),.15)
ig.m.anillo((0,0,0),4.5,6,1,MI,0,pi,14,m=TT@tr(0,-8.4,11)@FR)
piso(ig,-7,-51.6,7,-37.4,13,P['madera2']); ig.sol('box',(0,-44.6,25.5),(16,16,1))
for z in(24.6,44): m.box((0,-44.6,z),(19.4,19.4,1.3),MI,.2)
ig.sol('box',(0,-44.6,44),(18,18,1))
for s in(-1,1): piso(ig,*((8.6,-48.6,16,-40.6) if s>0 else(-16,-48.6,-8.6,-40.6)),13,P['madera2']); [m.box((s*12,-44.6+k*3.4,10.6),(6.4,.5,.6),MI,0,(0,s*.75,0)) for k in(-1,1)]; [baranda(m,(s*9,-44.6+k*3.8,13),(s*15.6,-44.6+k*3.8,13),MI,choca=ig) for k in(-1,1)]
for q,(mt,_,_) in lados(17,17).items():
    if q=='a': continue
    X=TT@mt@M.Translation((0,-.3,35)); m.toro((0,0,0),4.7,.55,MI,28,6,m=X@FR); REL.cyl((0,-.1,0),4.5,.3,'#FFFFFF',28,rot=(pi/2,0,0),m=TI@X,smooth=False); m.box((.9,-.42,1.2),(.5,.2,3.6),P['osc'],0,(0,.62,0),m=X); m.box((-1,-.42,.5),(.55,.2,2.6),P['osc'],0,(0,-1.1,0),m=X); [m.box((3.7*sin(k*pi/6),-.42,3.7*cos(k*pi/6)),(.3,.2,.8),P['osc'],0,(0,k*pi/6,0),m=X) for k in range(12)]
for sx in(-1,1):
    for sy in(-1,1): m.box((sx*7,-44.6+sy*7,50.4),(2.6,2.6,12),CI,.2)
for q,(mt,_,_) in lados(16.6,16.6).items(): m.anillo((0,0,0),5.4,7,2,CI,0,pi,14,m=TT@mt@M.Translation((0,2,51))@FR); m.box((0,.3,46.4),(12,.4,.5),MI,0,m=TT@mt); [m.box((k*2,.3,45.5),(.4,.4,2.4),MI,0,m=TT@mt) for k in range(-2,3)]
m.box((0,-44.6,56.9),(18.4,18.4,1.2),MI,.2); m.cyl((0,-44.6,68.4),13,22,'#454463',4,r2=.3,rot=(0,0,pi/4),smooth=False); m.cyl((0,-44.6,81),.25,5,P['hierro'],6); m.box((0,-44.6,54.6),(14.4,1,1),P['madera2'],.1)
ca=Zona('Campana',TI@tr(0,-44.6,54)); c=ca.m; perf=((.5,-1),(1.7,-1.5),(2.2,-3),(2.5,-5),(3.4,-6.8),(3.7,-7.4),(3.3,-7.4),(2.3,-5.2),(.2,-1.6))
b_=bmesh.new(); N=20; G=[[b_.verts.new((r_*cos(2*pi*i/N),r_*sin(2*pi*i/N),z)) for i in range(N)] for r_,z in perf]
for a_ in range(len(G)-1): [b_.faces.new((G[a_][i],G[a_][(i+1)%N],G[a_+1][(i+1)%N],G[a_+1][i])) for i in range(N)]
bmesh.ops.recalc_face_normals(b_,faces=b_.faces[:]); c.add(b_,M(),'#B08A4A',True); c.cyl((0,0,-.4),.7,1.6,'#8A6A3A',10); c.ball((0,0,-7.2),.9,'#6B5230',2)
ve=mod('Veleta'); ve.box((0,0,0),(7,.3,.4),P['hierro'],0); ve.ext([(3,-1.2),(5.4,0),(3,1.2)],.3,P['hierro'],M.Translation((0,.15,0))@FR); ve.ext([(-4.6,-1.4),(-2.6,0),(-4.6,1.4)],.3,P['hierro'],M.Translation((0,.15,0))@FR); ve.ball((0,0,.9),.6,'#B08A4A',1)
I.append(('Veleta',TI@tr(0,-44.6,84))); MOVILES.append(dict(n='Veleta',Kind='Spin',Speed=.35))
mu=mod('Murcielagos'); 
for i in range(9):
    a=2*pi*i/9+R.random()*.4; r=R.uniform(17,30); z=R.uniform(-6,9); X=tr(r*cos(a),r*sin(a),z,a+pi/2)
    for s in(-1,1): f=[(0,0,0),(.9,s*1.4,.8),(.1,s*3.1,.3),(-.8,s*1.9,.4),(-.9,s*.7,.2)]; cara(mu,f,'#1C1D2A',X); cara(mu,f[::-1],'#1C1D2A',X)
    mu.ball((0,0,0),.5,'#1C1D2A',1,(1.5,.8,.8),m=X)
I.append(('Murcielagos',TI@tr(0,-44.6,62))); MOVILES.append(dict(n='Murcielagos',Kind='Spin',Speed=.55))
# ============================================================ panteón con cripta
TC=tr(-112,84); cr=Zona('Cripta',TC); m=cr.m; CC='#84889B'; w,d=36,28; paredes(cr,w,d,11,CC,dict(f=[(0,10,9)],a=[(0,10,9)],d=[(0,9,9)],i=[(0,9,9)]),marco='#5A5E72',zoc='#5F6376'); solera(cr,-17,-13,17,13,'#5F6376')
m.box((0,0,11.6),(39,31,1.2),'#686C80',.2); cr.sol('box',(0,0,11.5),(39,31,1.4))
for s in(-1,1): X=lados(w,d)['f' if s<0 else 'a'][0]; m.ext([(-9,0),(9,0),(0,5)],1.6,CC,X@M.Translation((0,.6,12.2))@FR,.15); [cr.cyl((k*7,s*16,5.4),1,10.8,'#9A9EB0',10,True) for k in(-1,1)]
cr.escalera(19.6+1.7*12,-10,0,pi,12,7,c1='#7C8093',c2='#6E7286',lado='#5A5E72'); [cr.box((sx*11,sy*7,1.7),(9,4.4,3.4),'#747890',.2,True) for sx in(-1,1) for sy in(-1,1)]; [m.box((sx*11,sy*7,3.6),(9.8,5.2,.6),'#8E92A6',.15) for sx in(-1,1) for sy in(-1,1)]; [BRA.ball((sx*11,sy*7,4.5),.45,'#FFFFFF',1,(1,1,1.6),m=TC) for sx in(-1,1) for sy in(-1,1)]; marca('Luz','',TC,(0,0,8))
def lapida(n,tipo):
    Z=Zona(n); m=Z.m; c='#8F93A6'
    if tipo==0: m.box((0,0,2),(3.8,1,4),c,.12); m.cyl((0,0,4),1.9,1,c,16,rot=(pi/2,0,0),smooth=False); m.box((0,-.55,3),(2.2,.1,.3),'#5F6376',0); m.box((0,-.55,2.3),(1.6,.1,.3),'#5F6376',0)
    if tipo==1: m.box((0,0,3),(1.1,.9,6),c,.1); m.box((0,0,4.2),(3.8,.9,1.1),c,.1); m.box((0,0,.4),(3,2,.8),'#777B8F',.1)
    if tipo==2: m.box((0,0,1),(3.4,3.4,2),'#777B8F',.15); m.box((0,0,5),(2,2,6.4),c,.12,taper=.6); m.cyl((0,0,8.7),.9,1.2,c,4,r2=.05,rot=(0,0,pi/4),smooth=False)
    m.box((0,-3.6,.15),(4,5,.7),'#54463F',.3); Z.sol('box',(0,0,2.4),(3.8,1.4,4.8) if tipo<2 else (3.4,3.4,8))
for k in range(3): lapida('Lapida%d'%k,k)
ma=mod('Manos'); 
def mano(X):
    ma.cyl((0,0,.6),.5,3.4,'#7E9C68',7,m=X); ma.box((0,0,2.7),(1.4,.6,1.2),'#7E9C68',.2,m=X); [ma.cyl((-.52+k*.36,0,3.8),.17,1.4,'#7E9C68',5,rot=(.35,(k-1.5)*.22,0),m=X) for k in range(4)]; ma.cyl((.95,0,2.9),.17,1.1,'#7E9C68',5,rot=(.2,.8,0),m=X)
g=0
for i in range(-3,4):
    for j in range(-4,5):
        x,y=-112+i*11.4,84+j*15
        if i==0 or j==0 or(abs(i)<3 and abs(j)<2) or(i in(3,) and j==-1) or R.random()<.12: continue
        g+=1; pon('Lapida%d'%(1 if g%4==1 else 2 if g%9==0 else 0),x+R.uniform(-.8,.8),y+R.uniform(-.8,.8),0,R.uniform(-.14,.14)+(pi if j<0 else 0))
        if g%6==2: mano(tr(x+1,y+(-4 if j>0 else 4),-.3,R.random()*3))
I.append(('Manos',M())); MOVILES.append(dict(n='Manos',Kind='Slide',Offset=[0,0,-2.6],Period=7))
rj=Zona('Reja'); m=rj.m
for x in range(-6,7,2): m.box((x,0,3),(.35,.35,6),P['hierro'],0); m.cyl((x,0,6.5),.42,1.1,P['hierro'],4,r2=.02,smooth=False)
for z in(1.2,5): m.box((0,0,z),(14,.3,.4),P['hierro'],0)
m.box((-7,0,3.6),(1.1,1.1,7.2),P['piedra2'],.1); m.box((-7,0,7.4),(1.6,1.6,.5),P['piedra'],.1); rj.sol('box',(0,0,3.6),(14.4,.8,7.2))
for a_ in range(-3,4):
    x=-112+a_*14
    if a_: pon('Reja',x-(0 if a_>0 else 0),18.6); pon('Reja',x,154)
for b_ in range(-4,6):
    y=84+(b_-.5)*14-0
    if b_ in(0,1): continue
    if 20<y<154: pon('Reja',-155,y,0,pi/2); pon('Reja',-69.4,y,0,pi/2)
po=Zona('PortonPanteon'); m=po.m; [po.box((s*7.6,0,5),(2.6,2.6,10),P['piedra'],.2,True) for s in(-1,1)]; [m.box((s*7.6,0,10.4),(3.4,3.4,.8),P['piedra2'],.15) for s in(-1,1)]; [m.ball((s*7.6,0,11.6),1.1,P['piedra'],2) for s in(-1,1)]; m.anillo((0,0,0),7.4,7.9,.4,P['hierro'],0,pi,16,m=M.Translation((0,.2,9.4))@FR); m.box((0,0,13.6),(11,.5,2.4),P['hierro'],.05); texto(m,'CEMETERY',1.75,.3,P['hueso'],M.Translation((0,-.35,13.6))@FR); texto(m,'CEMETERY',1.75,.3,P['hueso'],M.Translation((0,.35,13.6))@M.Rotation(pi,4,'Z')@FR)
pon('PortonPanteon',-112,18.6); pon('PortonPanteon',-112,154); pon('PortonPanteon',-69.4,84,0,pi/2); pon('PortonPanteon',-155,84,0,pi/2)
# ============================================================ granero, milpa, molino
TG=tr(132,42); gr=Zona('Granero',TG); m=gr.m; CG='#8E4A42'; w,d=40,36; solera(gr,-19,-17,19,17,P['tierra']); paredes(gr,w,d,17,CG,dict(f=[(0,14,13)],a=[(0,14,13)],i=[(6,9,10)]),tablas=2.2,marco=P['hueso'])
piso(gr,-18.8,-16.8,-7.2,16.8,13); piso(gr,-7.2,9,8,16.8,13); grada(gr,-4.4+1.45*13,4.6,0,pi,13,7.2) ; tejado(gr,w,d,17,14,'#4A4650',CG); baranda(m,(-7.2,-16.6,13),(-7.2,.6,13),P['madera2'],choca=gr); baranda(m,(-7,9,13),(8,9,13),P['madera2'],choca=gr); [gr.box((x,y,6.5),(1.2,1.2,13),P['madera2'],0,True) for x,y in((-7.4,-10),(-7.4,14),(7.6,14))]
for q in('f','a'): mt=lados(w,d)[q][0]; m.box((0,-.5,21),(7,.5,6),P['vid'],0,m=mt); [m.box((s*3.7,-.6,21),(.8,.6,6.8),P['hueso'],0,m=mt) for s in(-1,1)]; [m.box((0,-.6,21+s*3.4),(8.2,.6,.8),P['hueso'],0,m=mt) for s in(-1,1)]; [m.box((s*14,-.45,8),(.7,.3,17),P['hueso'],0,(0,k*.6,0),m=mt) for s in(-1,1) for k in(-1,1)]
def paca(Z,x,y,z=0,rz=0): Z.box((x,y,z+1.9),(6.4,3.8,3.8),P['paja'],.25,True,rz); [Z.m.box((x+cos(rz)*k*1.8,y+sin(rz)*k*1.8,z+1.9),(.25,3.95,3.95),'#8C7038',0,(0,0,rz)) for k in(-1,1)]
for x,y,z,rz in((14,-12,0,.1),(14.4,-7.6,0,0),(14,-10,3.8,.2),(-14,12,0,pi/2),(-14,-11,13,.1),(-14,-4,13,1.4)): paca(gr,x,y,z,rz)
marca('Luz','',TG,(4,-6,10)); mi=Zona('Milpa'); m=mi.m
for i in range(17):
    x,y=-3.4+(i%4)*2.25+R.uniform(-.7,.7),-3.6+(i//4)*1.8+R.uniform(-.5,.5); h=R.uniform(7,9.6); a=R.random()*6; X=tr(x,y,0,a)@M.Rotation(R.uniform(-.08,.08),4,'X'); m.cyl((0,0,h/2),.17,h,'#7D7746',3,m=X,smooth=False)
    for k in range(4):
        z=h*(.3+k*.17); b=k*2.2; q=X@tr(0,0,z,b); f=[(0,-.18,0),(1.4,-.24,.9),(2.7,0,.1),(1.4,.24,.9)]; cc=mix(hx('#8D8A4C'),hx('#6D7A48'),R.random()); cara(m,f,cc,q); cara(m,f[::-1],cc,q)
    m.cyl((.25,0,h*.62),.3,1.3,'#C8A24A',5,rot=(0,.3,0),m=X)
for i in range(10):
    for j in range(9):
        x,y=76+i*8.2,80+j*8.6
        if abs(x-112)<8 or abs(y-114)<8 or hypot(x-112,y-114)<20 or R.random()<.05: continue
        pon('Milpa',x+R.uniform(-.6,.6),y+R.uniform(-.6,.6),-.1,R.choice((0,pi/2,pi,-pi/2)))
es=Zona('Espantapajaros',tr(112,114)); m=es.m; es.cyl((0,0,5),.4,10,P['madera2'],6,True); m.box((0,0,8),(9,.5,.5),P['madera2'],0); m.box((0,0,6.4),(3,1.6,4),'#6B4A44',.3); [m.box((s*3,0,7.8),(3.4,1.2,1.4),'#6B4A44',.25) for s in(-1,1)]; m.ball((0,0,10),1.5,'#B49A66',2); m.cyl((0,0,11),2.6,.3,'#8C7038',14); m.cyl((0,0,12),1.4,2.2,'#8C7038',12,r2=.5); [m.ball((s*.55,-1.3,10.2),.24,'#1C1D2A',1) for s in(-1,1)]; m.box((0,-1.42,9.4),(1.3,.1,.16),'#1C1D2A',0)
mo=Zona('Molino',tr(149,66)); m=mo.m; [m.tubo([(sx*4,sy*4,0),(sx*1,sy*1,30)],.35,P['hierro'],6) for sx in(-1,1) for sy in(-1,1)]
for k in range(5):
    r0=4-3*k/5; r1=4-3*(k+1)/5
    for a_,b_ in(((-1,-1),(1,-1)),((1,-1),(1,1)),((1,1),(-1,1)),((-1,1),(-1,-1))): m.tubo([(a_[0]*r0,a_[1]*r0,k*6),(b_[0]*r1,b_[1]*r1,k*6+6)],.16,P['hierro'],4)
mo.sol('box',(0,0,6),(7,7,12)); m.box((0,0,30.4),(3.4,3.4,.8),P['madera2'],.1); m.box((0,1.5,32),(.4,11,.4),P['hierro'],0); m.box((0,8,32),(.3,4,4),'#8E4A42',0)
as_=mod('Aspas'); [as_.box((0,0,0),(1.7,.2,6.4),'#A9ADBF' if k%3 else '#8E4A42',0,(0,0,.35),m=M.Rotation(k*pi/6,4,'Y')@M.Translation((0,0,5))) for k in range(12)]; as_.cyl((0,0,0),1.2,1,P['hierro'],10,rot=(pi/2,0,0)); as_.toro((0,0,0),6.4,.14,P['hierro'],24,4,rot=(pi/2,0,0)); I.append(('Aspas',tr(149,62.4,32))); MOVILES.append(dict(n='Aspas',Kind='Spin',Speed=.8,Axis=[0,1,0]))
# ============================================================ gasolinera, tienda y taller: azoteas a 14 unidas con tablones
ga=Zona('Gasolinera',tr(60,-44)); m=ga.m; m.box((0,0,.1),(46,28,.5),'#5C6072',.1); piso(ga,-22,-13,22,13,14,'#7A3F3C',2,26); m.box((0,0,13),(44.6,26.6,1.1),P['hueso'],.1); m.box((0,0,12.2),(43,25,.6),'#7C8092',0)
for x in(-14,14): ga.cyl((x,0,6),1,12,'#9296A8',12,True); [m.box((x,0,z),(2.8,2.8,.6),P['rojo'],.1) for z in(1,11.6)]
for x in(-6.4,6.4): ga.box((x,0,.6),(5,9,1),'#777B8F',.2,True); [(ga.box((x,y,4),(3.4,2.6,6),P['rojo'],.3,True),m.box((x,y-1.35,5),(2.4,.2,1.8),P['vid'],0),m.box((x,y+1.35,5),(2.4,.2,1.8),P['vid'],0),m.tubo([(x+1.8,y,5),(x+3,y,3.2),(x+2.4,y,1.8),(x+1.8,y,3.8)],.18,P['osc'],5)) for y in(-2.4,2.4)]
for x in(-14,14): FRI.box((60+x,-44+7,11.8),(8,2,.3),'#FFFFFF',0); marca('Luz','',tr(60+x,-37,10))
ga.box((-26,18,9.6),(1,1,19.2),'#5B6073',.1,True); m.box((-26,18,20.6),(11,1.4,7),P['osc'],.3)
for s in(1,-1): texto(GAS,'GAS',5,.3,'#FFFFFF',tr(34,-26-s*.8,20.8,0 if s>0 else pi)@FR)
TS=tr(60,-84,0,pi); ti=Zona('Tienda',TS); m=ti.m; w,d=40,24; CT='#8A8577'; solera(ti,-19,-11,19,11,'#777B8F'); paredes(ti,w,d,13,CT,dict(f=[(-8,10,10)],a=[(10,9,9.5)],d=[(0,9,9.5)]),marco='#4B4E5E',zoc='#7A3F3C'); piso(ti,-20,-12,20,12,14,'#5C6072',1,24); [m.box((0,s*12.2,13.6),(41.4,.9,1.6),'#7A3F3C',.1) for s in(-1,1)]; [m.box((s*20.2,0,13.6),(.9,25,1.6),'#7A3F3C',.1) for s in(-1,1)]
vent(ti,lados(w,d)['f'][0],8,6.4,14,6); vent(ti,lados(w,d)['i'][0],0,6.4,5,5,True); prende('Tienda',TS,(0,)); m.box((6,-13.2,11.2),(24,2.6,.5),'#7A3F3C',.05,(.35,0,0)); texto(FRI,'STORE',3.4,.4,'#FFFFFF',TS@M.Translation((0,-12.9,16.8))@FR); m.box((0,-12.4,16.8),(17,.5,4.4),P['osc'],.15)
for y in(-2,5):
    for x in(-2,8): ti.box((x,y,2.6),(7,1.8,5.2),'#6E7284',.1,True); [m.box((x-2.8+k*.95,y+s*.8,1.4+j*1.7),(.7,.5,1),R.choice(('#9C4038','#4B7A72','#B08A4A','#5A5F8A')),0) for s in(-1,1) for j in range(3) for k in range(7) if R.random()<.6]
ti.box((-14,4,1.8),(4,9,3.6),'#6B5548',.15,True); ti.escalera(-20-4.2,-12+1.7*14+0,0,-pi/2,14,7,1.7); ti.sol("box",(-20.5,-10.8,13.5),(1.2,2.6,1))      # une el último escalón con la azotea
TA=tr(126,-46,0,pi); ta=Zona('Taller',TA); m=ta.m; w,d=44,36; CA_='#6F7C8C'; solera(ta,-21,-17,21,17,'#5C6072'); paredes(ta,w,d,13,CA_,dict(f=[(-11,14,11),(9,14,11)],a=[(-12,10,10)],i=[(4,9,9.5)]),marco='#B08A4A',zoc='#4B4E5E'); piso(ta,-22,-18,22,18,14,'#5C6072',1,36); [m.box((0,s*18.2,13.6),(45.4,.9,1.6),'#4B4E5E',.1) for s in(-1,1)]; [m.box((s*22.2,0,13.6),(.9,37,1.6),'#4B4E5E',.1) for s in(-1,1)]
m.box((0,-18.7,16.8),(18,.5,4.4),P['osc'],.15); texto(GAS,'GARAGE',3.4,.4,'#FFFFFF',TA@M.Translation((0,-19.1,16.8))@FR); vent(ta,lados(w,d)['a'][0],-8,7,8,5,True); vent(ta,lados(w,d)['d'][0],0,7,8,5); prende('Taller',TA,(1,)); mueble(ta,'barril',19,13); mueble(ta,'barril',15.4,14.6); mueble(ta,'caja',-18.6,13.6,.1); ta.box((14,2,1.8),(5,12,3.6),P['madera'],.15,True); marca('Luz','',TA,(0,0,10))
for k in range(4): m.toro((-18.4,-3,.7+k*1.3),1.5,.7,'#262836',14,6)
ta.sol('cyl',(-18.4,-3,2.7),(4.4,4.4,5.4))
# torre de agua: plataforma a 24, dos tramos de escalera
TW=tr(134,-124); aw=Zona('TorreAgua',TW); m=aw.m; piso(aw,-11,-11,11,11,24,P['madera2'],1,22)
for sx in(-1,1):
    for sy in(-1,1): aw.cyl((sx*9,sy*9,12),.8,24,P['hierro'],8,True)
for a_,b_ in(((-9,-9),(9,-9)),((9,-9),(9,9)),((9,9),(-9,9)),((-9,9),(-9,-9))): [m.tubo([(*a_,z),(*b_,z+9)],.2,P['hierro'],4) for z in(12,)]
aw.cyl((2,2,31),6.4,13,'#7A6E72',16,True,smooth=False); [m.cyl((2,2,z),6.6,.5,P['hierro'],16,smooth=False) for z in(26,31,36)]; m.cyl((2,2,40),7.4,5,'#523F45',16,r2=.4,smooth=False); texto(m,'TOWN',3,.3,P['hueso'],M.Translation((2,-4.7,32))@FR)
aw.escalera(-15,-11.4+1.7*12,0,-pi/2,12,7); piso(aw,-18.8,-18.6,-11.2,-11.2,12,P['madera2']); aw.escalera(-11.2,-15,12,0,12,7); piso(aw,9.2,-18.6,16.6,-11,24,P['madera2']); aw.cyl((-15,-15,5.5),.8,11,P['hierro'],8,True); aw.cyl((13,-15,11.5),.8,23,P['hierro'],8,True)
for a_,b_ in(((-11,11),(11,11)),((11,-10.6),(11,11)),((-11,-3),(-11,11))): baranda(m,(*a_,24),(*b_,24),P['hierro'],choca=aw)
# ============================================================ tablones entre azoteas
tb=Zona('Tablones',M()); m=tb.m
def tablon(a,b,w=6.4):
    a,b=V(a),V(b); d=b-a; an=atan2(d.y,d.x); n=3
    for i in range(n): m.box(tuple((a+b)/2+V((-sin(an),cos(an),0))*((i-1)*w/n)-V((0,0,.3-.08*(i%2)))),(d.length+2.4,w/n-.15,.5),esc(hx(P['madera']),R.uniform(.85,1.2)),0,(0,0,an+R.uniform(-.012,.012)))
    for f in(.2,.5,.8): p=a+d*f; m.box((p.x,p.y,p.z-.75),(1,w+.6,.5),P['madera2'],0,(0,0,an))
    c=(a+b)/2; tb.sol('box',(c.x,c.y,c.z-.5),(d.length+2.4,w,1),an)
tablon((-96,-42,13),(-78,-42,13)); tablon((60,-57,14),(60,-72,14)); tablon((82,-44,14),(104,-44,14))
tablon((-50+22,-58,13),(-50+22,-68,13)); tb.escalera(-28,-68-1.7*13,0,pi/2,13,6.4)       # salida trasera del hotel
# ============================================================ puertas, palancas
tp=mod('PuertaTablas')
for q in range(5): tp.box((0,0,1+q*1.95),(9.6,.9,1.7),esc(hx(P['madera']),R.uniform(.85,1.25)),.08,(0,R.uniform(-.05,.05),0))
for s in(-1,1): tp.box((s*3.4,-.55,4.8),(1.1,.4,9.4),P['madera2'],0); tp.box((s*3.4,.55,4.8),(1.1,.4,9.4),P['madera2'],0); [tp.ball((s*3.4,y,1+q*1.95),.2,'#A9ADBF',1) for q in range(5) for y in(-.8,.8)]
def tablas(T): puerta('PuertaTablas','Evento',T,(0,0,4.8),(9.6,1,9.6),(0,0,-10.4),1.2)
tablas(TI@tr(-21.2,4,0,pi/2)); tablas(TH@tr(-14,17.4)); tablas(TC@tr(-17.4,0,0,pi/2)); tablas(TS@tr(19.4,0,0,pi/2)); tablas(TG@tr(-19.4,6,0,pi/2)); tablas(TA@tr(-21.4,4,0,pi/2))
rg=mod('RejaCripta'); [rg.box((x,0,4.5),(.45,.45,9),P['hierro'],0) for x in(-3.9,-2.6,-1.3,0,1.3,2.6,3.9)]; [rg.box((0,0,z),(9,.5,.6),'#B08A4A',0) for z in(.6,4.5,8.6)]; puerta('RejaCripta','A',TC@tr(17.4,0,0,pi/2),(0,0,4.5),(9,.6,9),(0,0,-9.6),1.2)
pc=mod('CortinaTaller'); [pc.box((0,0,.7+q*1.36),(13.8,.6,1.25),'#9296A8' if q%2 else '#7C8092',.1) for q in range(8)]; pc.box((0,-.4,1),(5,.3,.5),'#B08A4A',.05); puerta('CortinaTaller','C',TA@tr(9,-17.4),(0,0,5.5),(13.8,.7,11),(0,0,-11.6),1.4)
pg=mod('PortonGranero'); [pg.box((-6.2+q*2.05,0,6.4),(1.95,.8,12.8),esc(hx('#7A3F3A'),R.uniform(.9,1.15)),0) for q in range(7)]; [pg.box((0,0,z),(14.2,1.2,1),P['hueso'],0) for z in(1.6,11)]; [pg.box((0,0,6.4),(.9,1.1,15),P['hueso'],0,(0,k*.85,0)) for k in(-1,1)]; puerta('PortonGranero','B',TG@tr(0,17.4),(0,0,6.4),(14.2,1,12.8),(0,0,-13.4),1.4)
pl=mod('Palanca'); pl.box((0,0,1.4),(3,2.4,2.8),P['hierro'],.3); pl.box((0,-.1,2.9),(2.2,1.8,.4),'#B08A4A',.1); pl.cyl((.5,0,4.4),.28,3.4,'#A9ADBF',8,rot=(0,.35,0)); pl.ball((1.1,0,6.1),.85,'#D8573F',2); COL['Palanca']=[('box',(0,0,1.5),(3,2.4,3),0)]
def palanca(g,T): I.append(('Palanca',T)); marca('Palanca',g,T,(0,0,3))
palanca('A',TC@tr(-15,10,12.2)); palanca('A',tr(-79,146)); palanca('B',TG@tr(-15,3,13,pi/2)); palanca('B',tr(121,120,0,-pi/2)); palanca('C',TA@tr(-16,12,14)); palanca('C',TS@tr(-17,-8,0,0))
# ============================================================ calle: coches, faroles, árboles, fuente
gris=lambda c:mix(c,(sum(c)/3*.9,)*3,.45)
TAM={}
for n,f,l_ in(('Auto','car_hatchback',15),('Camioneta','car_stationwagon',16.5),('Sedan','car_sedan',16)): TAM[n]=kay(n,f,l_,gris); s=TAM[n]; COL[n]=[('box',(0,0,s.z/2),tuple(s),0)]
vo=Zona('Volteados',M())
def coche(n,x,y,rz,volt=0):
    s=TAM[n]
    if not volt: return pon(n,x,y,0,rz)
    h=s.z if abs(volt)>2.5 else s.x; mt=tr(x,y,0,rz)@M.Translation((0,0,h/2))@M.Rotation(volt,4,'Y')@M.Translation((0,0,-s.z/2)); copia(vo.m,Ms[n],mt); vo.sol('box',(x,y,h/2),(s.x if abs(volt)>2.5 else s.z,s.y,h),rz)
coche('Camioneta',34,5,1.2); coche('Sedan',48,-5,1.9); coche('Auto',-32,-4,1.3); coche('Sedan',-62,5,1.75,pi); coche('Auto',-92,-6,2.4); coche('Camioneta',-134,3,1.5); coche('Sedan',96,-3,1.1,pi/2); coche('Auto',132,5,1.7); coche('Camioneta',4,-48,.3); coche('Sedan',-4,-82,2.8,pi); coche('Auto',5,-128,.2)
coche('Auto',-166,-60,.2); coche('Sedan',168,40,.1); coche('Camioneta',-60,166,1.4); coche('Auto',70,-168,1.7); coche('Camioneta',120,-50,0); coche('Auto',52,-26,1.5); coche('Sedan',56,110,.1); coche('Auto',-56,70,3.0)
for x,y,rz in((34,5,1.2),(-134,3,1.5),(4,-48,.3)):      # faros prendidos de tres coches
    T=tr(x,y,0,rz); s=TAM['Camioneta']; [FOC.ball((q*s.x*.33,-s.y/2,s.z*.4),.5,'#FFFFFF',1,(1,.3,1),m=T) for q in(-1,1)]; marca('Luz','',T,(0,-s.y/2-6,3))
fa=Zona('Farol'); m=fa.m
def poste(m): m.cyl((0,0,.6),.9,1.2,P['hierro'],8); m.cyl((0,0,8),.34,16,P['hierro'],8); m.box((0,-1.7,16),(.4,3.8,.4),P['hierro'],0); m.box((0,-.8,14.8),(.3,2.4,.3),P['hierro'],0,(.8,0,0)); m.cyl((0,-3.4,15.4),1.5,1.3,P['hierro'],10,r2=.4)
poste(m); fa.sol('cyl',(0,0,8),(1.1,1.1,16)); fc=Zona('FarolChueco'); X=M.Rotation(.24,4,'Y'); mm=mod('_p'); poste(mm); copia(fc.m,mm,X); del Ms['_p']; fc.sol('cyl',(1,0,4),(1.6,1.6,8))
def farol(x,y,rz=0,chueco=False,on=True):
    n='FarolChueco' if chueco else 'Farol'; T=tr(x,y,0,rz); I.append((n,T)); 
    if on: Y=T@(X if chueco else M()); FOC.ball((0,-3.4,14.7),.95,'#FFFFFF',2,m=Y); marca('Luz','',Y,(0,-4,12.6))
for x,y,rz,ch,on in((-28,-15,pi,0,1),(-84,-15,pi,1,1),(-140,-15,pi,0,1),(26,-15,pi,0,1),(92,-15,pi,1,0),(150,-15,pi,0,1),(-90,15,0,0,1),(-146,15,0,1,0),(74,15,0,0,1),(112,15,0,1,1),(-15,-66,-pi/2,0,1),(15,-104,pi/2,1,1),(-15,-150,-pi/2,0,0),(-34,18,0,0,1),(34,18,0,0,1),(-41,96,pi/2,1,1),(41,128,-pi/2,0,1),(-152,-152,2.3,0,1),(152,-152,-2.3,0,1),(-100,153,0,0,1),(100,156,0,1,1),(-66,-68,0,0,1)): farol(x,y,rz,ch,on)
fu=Zona('Fuente',M()); m=fu.m; m.anillo((0,0,0),8.6,10.6,3,P['piedra'],n=20); fu.sol('cyl',(0,0,1.5),(21.2,21.2,3)); m.cyl((0,0,1),8.7,1.6,'#3E5A58',20,smooth=False); fu.cyl((0,0,4),1.7,8,P['piedra2'],10,True); m.cyl((0,0,7.6),4.6,1.6,P['piedra'],16,r2=5.4); m.cyl((0,0,8.5),4.8,.2,'#3E5A58',16); m.cyl((0,0,10.4),.9,4.4,P['piedra2'],8); m.ball((0,0,13),1.5,P['piedra'],2); [m.box((10.4*cos(a),10.4*sin(a),3.2),(2.4,2.4,.5),P['piedra2'],.1,(0,0,a)) for a in(k*pi/4 for k in range(8))]
def rama(m,p,d,l,r,n):
    q=p+d*l; m.tubo([tuple(p),tuple(q)],r,'#3D3440',6 if r>.4 else 4)
    if n: [rama(m,q-d*l*.08,(d+V((R.uniform(-.8,.8),R.uniform(-.8,.8),R.uniform(-.05,.5)))).normalized(),l*R.uniform(.6,.78),r*.58,n-1) for _ in range(3 if n>1 else 2)]
for k in range(2): Z=Zona('Arbol%d'%k); rama(Z.m,V((0,0,-.4)),V((.05,.08*(k*2-1),1)).normalized(),9+k*2,1.1,3); [Z.m.tubo([(0,0,.8),(2.6*cos(a),2.6*sin(a),-.2)],.4,'#3D3440',5) for a in(.3,2.2,4.1)]; Z.sol('cyl',(0,0,5),(2.2,2.2,10))
for i,(x,y,s) in enumerate(((-36,40,1),(36,42,.9),(-86,-96,1.35),(-20,-88,.9),(26,-66,.85),(110,-86,1.1),(-146,-48,1),(-83.5,148.6,.9),(-146,30,1.1),(-76,34,.9),(74,54,1),(-34,126,.9),(-36,150,.9),(36,148,1),(108,-140,1),(-70,-118,.9),(-139,-139,1.1),(152,-88,1),(20,-150,.8),(-150,120,1))): pon('Arbol%d'%(i%2),x,y,0,i*1.7,s)
pz=Zona('Pozo',tr(-86,-76)); m=pz.m; m.anillo((0,0,0),3.2,4.4,3.4,P['piedra2'],n=14); pz.sol('cyl',(0,0,1.7),(8.8,8.8,3.4)); m.cyl((0,0,1),3.3,.4,'#1C1D2A',14); [m.box((s*3.9,0,5.6),(.6,.6,7),P['madera2'],0) for s in(-1,1)]; m.cyl((0,0,7.4),.35,8,P['madera'],8,rot=(0,pi/2,0)); [m.box((0,s*2,10),(10,4.8,.4),'#523F45',0,(-s*.6,0,0)) for s in(-1,1)]; m.cyl((0,0,5),.08,4.6,P['hueso'],4); m.cyl((0,0,2.8),.9,1.4,P['madera'],9,r2=1.1)
ut=Zona('Utileria',M())
for q,x,y,rz in(('caja',-20,-64,.2),('caja',-16.6,-70,.6),('barril',-60,-64,0),('barril',-63.4,-66,0),('caja',28,-62,.3),('barril',84,-68,0),('caja',94,-92,.2),('caja',-150,-20,.1),('barril',108,20,0),('caja',65,27,.4),('barril',30,-22,0),('caja',-88,-34,.3),('barril',-66,-128,0),('caja',62,-120,.2),('barril',18,146,0),('caja',-24,146,.5)): mueble(ut,q,x,y,rz)
for x,y,rz in((-26,30,0),(26,30,0),(-14,46,pi),(14,46,pi),(-24,-15,0),(20,-60,pi/2)): T=tr(x,y,0,rz); ut.m.box((0,0,1.9),(7,2,.4),P['madera'],.08,m=T); ut.m.box((0,1,3.4),(7,.4,1.6),P['madera'],.08,(-.15,0,0),m=T); [ut.m.box((s*2.8,.1,.9),(.5,2,1.8),P['hierro'],0,m=T) for s in(-1,1)]; ut.sol('box',(x,y,1.2),(7,2.4,2.4),rz)
def barricada(x,y,rz,L=12): T=tr(x,y,0,rz); [ut.m.box((0,0,1.4+k*1.7),(L,.6,1.2),R.choice((P['madera'],P['hueso'],P['rojo'])),.05,(0,R.uniform(-.06,.06),0),m=T) for k in range(2)]; [ut.m.box((s*L*.36,k*.9,1.9),(.6,.5,4.4),P['madera2'],0,(k*.35,0,0),m=T) for s in(-1,1) for k in(-1,1)]; ut.sol('box',(x,y,2),(L,1.4,4),rz)
for q in((74,5,1.4),(-18,-6,.3,10),(-112,5,1.2),(-3,-104,.2,11),(116,-6,1.9),(-168,60,.2),(166,-60,.3),(20,167,1.6),(-30,-170,1.7)): barricada(*q)
for i in range(9): x=-20+i*0; 
co=mod('Colchon'); co.box((0,0,.9),(8.4,8.4,1.5),'#9BA0B8',.5,seg=2); [co.box((-3.2+k*1.6,0,.9),(.35,8.5,1.56),'#7079A0',.05) for k in range(5)]; co.box((0,2.6,1.9),(5,2,.7),'#C4C7D6',.3,seg=2); COL['Colchon']=[]
for x,y,rz in((-50,-74,.2),(-134,-66,.6),(60,-106,.1),(150,-74,.3),(31,122,.2),(-112,110,.5),(96,64,.1),(-66,-100,.8)): pon('Colchon',x,y,0,rz); marca('Trampolin','',tr(x,y),(0,0,1.7))
# tirolesas
pt=Zona('PosteTirolesa'); pt.cyl((0,0,4.8),.6,9.6,P['madera2'],8,True); pt.m.box((0,0,9.4),(3.4,.7,.7),P['madera'],.05); pt.m.cyl((0,0,.4),1.7,.8,P['piedra2'],10); cb=mod('Cables'); I.append(('Cables',M()))
def tirolesa(i,A,B):
    A,B=V(A),V(B); d=B-A; u=V((d.x,d.y,0)).normalized(); an=atan2(u.y,u.x)+pi/2; I.append(('PosteTirolesa',tr(*(A-u*3),an))); I.append(('PosteTirolesa',tr(*(B+u*4),an))); cb.tubo([A-u*3+V((0,0,8.8)),B+u*4+V((0,0,8.8))],.16,'#1C1D2A',4); marca('TirolesaA',i,M.Translation(A)); marca('TirolesaB',i,M.Translation(B))
tirolesa('1',(-29,-50,26),(44,-46,14)); tirolesa('2',(125,-121,24),(17,-92,0)); tirolesa('3',(13,59.4,13),(74,66,0)); tirolesa('4',(-13,59.4,13),(-96,78,12.2))
# ============================================================ orilla: cerca, bosque y lomas
ce=Zona('Cerca'); m=ce.m; [m.box((-7+k*2.02,R.uniform(-.1,.1),4+R.uniform(-.7,.5)),(1.7,.5,8.6),esc(hx(P['madera2']),R.uniform(.8,1.15)),0,(0,R.uniform(-.03,.03),0)) for k in range(8)]; [m.box((0,.5,z),(16.4,.5,.8),P['madera2'],0) for z in(2,6)]
for k in range(4):
    T=tr(0,0,0,k*pi/2)
    for i in range(24): I.append(('Cerca',T@tr(-184+i*16,192,0,R.uniform(-.03,.03))))
COL['Cerca']=[]; COL['Suelo']+=[('box',(0,s*192,30),(400,3,60),0) for s in(-1,1)]+[('box',(s*192,0,30),(3,400,60),0) for s in(-1,1)]
for i in range(44):
    a=2*pi*i/44+R.uniform(-.05,.05); r=1/max(abs(cos(a)),abs(sin(a))); pon('Arbol%d'%(i%2),186*r*cos(a),186*r*sin(a),0,R.random()*6,R.uniform(.7,1.1)) if i%2 else None
le=mod('LejosBosque'); I.append(('LejosBosque',M()))
for i in range(170):
    a=2*pi*i/170+R.uniform(-.02,.02); r=(206+R.random()*70)/max(abs(cos(a)),abs(sin(a))); h=R.uniform(26,52); c=mix(hx('#2E3850'),hx('#46557A'),min(1,(r-200)/140)); [le.cyl((r*cos(a),r*sin(a),h*(.32+.24*k)),h*(.24-.06*k),h*.42,c,6,r2=.1,smooth=False) for k in range(3)]
for i in range(26): a=2*pi*i/26; r=R.uniform(364,400); le.ball((r*cos(a),r*sin(a),-8),R.uniform(58,80),'#3C4868',2,(1,1,R.uniform(.5,.9)),smooth=False)
le.anillo((0,0,-.6),198,420,.3,'#3F5048',n=40)
# ============================================================ salidas y potenciadores
for x,y in((-150,0),(150,2),(0,-150),(-56,40),(56,40),(-56,140),(56,140),(-168,168),(168,168),(-168,-168),(168,-168),(-168,-10),(168,-12),(0,30),(-86,-60),(98,-84)): marca('Spawn','',tr(x,y))
for T in(TI@tr(0,4),TC@tr(0,0,12.2),TH@tr(6,8,26),tr(112,106),TS@tr(14,-6),TW@tr(-7,-6,24),TG@tr(-13,4,13),tr(-86,-108)): marca('Buff','',T)
LUZ.update(alcance=34,brillo=1.5)
terminar('pueblo',[('aerea',(-250,-300,230),(0,0,0),34),('calle',(-120,-10,16),(20,20,16),28),('iglesia',(26,-20,9),(-4,70,26),22),('panteon',(-166,20,34),(-100,90,6),28),('gas',(10,6,26),(84,-60,6),26),('milpa',(50,150,40),(120,70,4),28),('patio',(-160,-160,50),(-70,-70,6),26),('planta',(0,0,520),(0,1,0),32)])
