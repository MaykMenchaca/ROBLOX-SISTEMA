# Hospital en Cuarentena: infección de noche, dos pisos y azotea. Medidas y recorridos: docs/mapas/hospital.md.
# Uso: bash scripts/map/hospital/modelar.sh v1   (foto rápida: FOTO=todas bash scripts/map/hospital/modelar.sh v1)
# Se dibuja con la entrada en el centro (el edificio va de y=-36 a y=108) y al final todo se recorre DY.
import sys,os; sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'../comun'))
from taller import *
P.update(piso='#7F9498',piso2='#5F757D',zoc='#22333F',bajo='#37606C',raya='#D3DFDA',alto='#86AAA6',marco='#24303C',techo='#6B7E84',metal='#98A4B0',metal2='#67727F',tela='#DCE6E4',verde='#4F8C86',vid='#142430',
    bajo2='#45526F',alto2='#8C9DB2',amar='#D8B23C',negro='#20262E',rojo='#C9564A')
FOC=neon('Focos','#EAF6FF'); ROJ=neon('LetrasRojas','#FF4632'); FRI=neon('Pantallas','#6FE6FF'); VER=neon('LiquidoVerde','#26BE60')
for n in('Focos','LetrasRojas','Pantallas','LiquidoVerde'): I.append((n,M()))
H,Z2,ZA,DY=14,16,32,-21      # alto de cada piso, altura del segundo piso y de la azotea, y cuánto se recorre todo
XB,Y0,Y1=100,-36,108
def lz(n): return 0 if n==1 else Z2
# ============================================================ terreno
su=mod('Terreno'); I.append(('Terreno',M())); COL['Terreno']=[('box',(0,21,-2),(460,460,4),0)]
def calle(x,y): return (y<-44 and abs(x)<150 and y>-112) or (x>106 and y>-112) or (abs(x)<13 and y<=-112) or (y>112 and x>-70)
for i in range(-22,22):
    for j in range(-19,25):
        x,y=i*8,j*8; cx,cy=x+4,y+4
        if abs(cx)<XB and Y0<cy<Y1-4: continue
        a=calle(cx,cy); c=esc(hx('#39415A' if a else '#465E56'),R.uniform(.9,1.1)); cara(su,[(x,y,-.3),(x+8,y,-.3),(x+8,y+8,-.3),(x,y+8,-.3)],c)
for i in range(25): su.box((-96+i*8,-41,-.1),(7.8,9.4,.5),esc(hx('#7E8798'),R.uniform(.9,1.08)),.05)      # banqueta
for i in range(15): su.box((118,-96+i*16,-.25),(18,.6,.12),'#A9B2BE',0)      # cajones del estacionamiento
for i in range(9): su.box((-128+i*32,-78,-.25),(12,.7,.12),'#A08E4C',0)
for x in range(-6,7,3): su.box((x,-50,-.25),(1.6,10,.12),'#A9B2BE',0)      # paso peatonal
pa=mod('Patio'); I.append(('Patio',M())); cara(pa,[(-50,35,0),(50,35,0),(50,73,0),(-50,73,0)],'#33434C')
for i in range(-12,12):
    for j in range(9):
        x,y=i*4,36+j*4; v=abs(x+2)<8 or abs(y+2-54)<6; cara(pa,[(x+.05,y+.05,.05),(x+3.95,y+.05,.05),(x+3.95,y+3.95,.05),(x+.05,y+3.95,.05)],esc(hx('#77858F' if v else '#4B665B'),R.uniform(.9,1.1)))
# ============================================================ pisos, losas y cielos rasos (cuadros de 4 studs)
PAT=(-48,36,48,72); HE=[(-92,24,-64,32),(64,24,92,32)]; HA=[(-92,100,-64,108),(64,100,92,108)]; TUB=[(-96,60,-92,64),(92,60,96,64)]
def en(x,y,r): return r[0]<x<r[2] and r[1]<y<r[3]
SALA={1:[((-100,-36,-50,0),'#9A8F86','#6E6A70'),((50,-36,100,0),'#6C7480','#5A626E'),((-100,86,-30,108),'#B4BCB8','#5D6A72'),((30,86,100,108),'#8FB0B4','#7FA0A6'),((-100,32,-62,72),'#7C93A8','#66798E')],
      2:[((-50,-36,50,0),'#8A93AE','#6A7392'),((-100,-36,-50,0),'#7D7468','#6C645C'),((-62,86,0,108),'#B08E6A','#6E90A6'),((0,86,62,108),'#86705E','#76624F'),((50,-36,100,0),'#7E9C94','#6A857F')]}
def suelo(n):
    z=lz(n)+.1; m=mod('Piso%d'%n); I.append(('Piso%d'%n,M())); hu=[PAT]+(HE+TUB if n==2 else [])
    for i in range(50):
        for j in range(36):
            x,y=-100+i*4,Y0+j*4; cx,cy=x+2,y+2
            if any(en(cx,cy,h) for h in hu): continue
            c1,c2=(P['piso'],P['piso2']) if n==1 else ('#7C8AA6','#5E6B88')
            for r,a,b in SALA[n]:
                if en(cx,cy,r): c1,c2=a,b
            cara(m,[(x+.04,y+.04,z),(x+3.96,y+.04,z),(x+3.96,y+3.96,z),(x+.04,y+3.96,z)],esc(hx(c1 if (i+j)%2 else c2),R.uniform(.9,1.08)))
    for r in partes(hu): cara(m,[(r[0],r[1],z-.04),(r[2],r[1],z-.04),(r[2],r[3],z-.04),(r[0],r[3],z-.04)],'#33434C')
    for y,x0,x1 in((1.6,-99,99),(12.4,-99,99),(73.6,-99,99),(84.4,-99,99)): m.box(((x0+x1)/2,y,z),(x1-x0,.5,.06),P['amar'],0)
    for s in(-1,1):
        for x,y0,y1 in((60.4,14,72),(49.6,38,72)): m.box((s*x,(y0+y1)/2,z),(.5,y1-y0,.06),P['amar'],0)
def partes(huecos):
    "el edificio menos los huecos, en rectángulos"
    ys=sorted({Y0,Y1}|{h[1] for h in huecos}|{h[3] for h in huecos}); L=[]
    for a,b in zip(ys,ys[1:]):
        x=-XB
        for h in sorted(h for h in huecos if h[1]<=a and h[3]>=b): L.append((x,a,h[0],b)); x=h[2]
        L.append((x,a,XB,b))
    return [r for r in L if r[2]-r[0]>.1]
def losa(nom,z,huecos,focos_rotos=()):
    "techo de un piso y suelo del de arriba: se ve por abajo; choca completo"
    Z=Zona(nom,M()); m=Z.m
    for r in partes(huecos): Z.sol('box',((r[0]+r[2])/2,(r[1]+r[3])/2,z+1),(r[2]-r[0],r[3]-r[1],2)); cara(m,[(r[0],r[1],z+.1),(r[0],r[3],z+.1),(r[2],r[3],z+.1),(r[2],r[1],z+.1)],'#1A242C')
    for i in range(50):
        for j in range(36):
            x,y=-100+i*4,Y0+j*4
            if any(en(x+2,y+2,h) for h in huecos) or R.random()<.012: continue
            cara(m,[(x+.07,y+.07,z),(x+.07,y+3.93,z),(x+3.93,y+3.93,z),(x+3.93,y+.07,z)],esc(hx(P['techo']),R.uniform(.9,1.1)))
    for h in huecos:
        for a,b in(((h[0],h[1]),(h[2],h[1])),((h[2],h[1]),(h[2],h[3])),((h[2],h[3]),(h[0],h[3])),((h[0],h[3]),(h[0],h[1]))): m.box(((a[0]+b[0])/2,(a[1]+b[1])/2,z+1.02),(abs(a[0]-b[0])+.5,abs(a[1]-b[1])+.5,2.3),P['zoc'],0)
    return Z
suelo(1); suelo(2); losa('Losa1',H,[PAT]+HE+TUB); az=losa('Losa2',Z2+H,[PAT]+HA)
# ============================================================ muros
MU={}; BAN=((0,.8,'zoc',.18),(.8,4.7,'bajo',0),(4.7,5.1,'raya',.1),(5.1,99,'alto',0))
def zmuro(n,x,y):
    k='Muros%d%s'%(n,'F' if y<=14 else 'O' if x<-40 and y<100 else 'E' if x>40 and y<100 else 'N')
    if k not in MU: MU[k]=Zona(k,M())
    return MU[k]
def pared(n,a,b,huecos=(),h=H,t=1.2,z=None,Z=None,liso=None):
    """muro de a a b en el piso n; huecos: (lugar en el mapa, ancho, z abajo, z arriba, tipo)
    tipos: p puerta, v ventana por la que se pasa, V con reja, T con reja y tablones, d ducto"""
    a,b=V(a),V(b); L=(b-a).length; eje=0 if abs(b.x-a.x)>abs(b.y-a.y) else 1; z=lz(n) if z is None else z; Z=Z or zmuro(n,(a.x+b.x)/2,(a.y+b.y)/2); m=Z.m
    an=atan2(b.y-a.y,b.x-a.x); mt=tr(a.x,a.y,z,an); BA=((0,99,liso,0),) if liso else BAN
    def pz(s0,s1,z0,z1):
        if s1-s0<.05 or z1-z0<.05: return
        for q0,q1,c,g in BA:
            u,w=max(z0,q0),min(z1,q1)
            if w-u>.03: m.box(((s0+s1)/2,0,(u+w)/2),(s1-s0,t+g*2,w-u),liso or P[c+'2' if n==2 and c in('bajo','alto') else c],0,m=mt)
        Z.sol('box',tuple(mt@V(((s0+s1)/2,0,(z0+z1)/2))),(s1-s0,t,z1-z0),an)
    s=0
    for d,w,z0,z1,q in sorted((abs(u[0]-a[eje]),*u[1:]) for u in huecos):
        pz(s,d-w/2,0,h); pz(d-w/2,d+w/2,0,z0); pz(d-w/2,d+w/2,z1,h); s=d+w/2; c=P['metal'] if q=='d' else P['marco']; g=1.1 if q=='d' else .7
        for k in(-1,1): m.box((d+k*(w/2-g/2+.2),0,(z0+z1)/2),(g,t+.7,z1-z0),c,0,m=mt)
        m.box((d,0,z1+g/2-.2),(w+g,t+.7,g),c,0,m=mt)
        if z0>0: m.box((d,0,z0),(w+1.4,t+1.4,.5),P['raya'],0,m=mt)
        if q in'VT':
            Z.sol('box',tuple(mt@V((d,0,(z0+z1)/2))),(w,1,z1-z0),an); m.box((d,0,(z0+z1)/2),(w,.35,.35),P['marco'],0,m=mt); [m.box((d-w/2+w*k/3,0,(z0+z1)/2),(.35,.35,z1-z0),P['marco'],0,m=mt) for k in(1,2)]
        if q=='T': [m.box((d,R.choice((-1,-1,1))*.95,z0+(k+.5)*(z1-z0)/3),(w+2.4,.35,1.2),esc(hx('#80695A'),R.uniform(.85,1.2)),0,(0,R.uniform(-.16,.16),0),m=mt) for k in range(3)]
    pz(s,L,0,h); return mt
def px(n,y,x0,x1,*hu,**k): return pared(n,(x0,y),(x1,y),hu,**k)      # muro a lo ancho
def py(n,x,y0,y1,*hu,**k): return pared(n,(x,y0),(x,y1),hu,**k)      # muro a lo largo
def pu(c,w=9,h=9.6): return (c,w,0,h,'p')
def ve(c,w=9,q='V',a=4.6,b=10.4): return (c,w,a,b,q)
# --- planta baja: afuera
px(1,Y0,-100,100,ve(-91,9,'T'),pu(-75,10,10.4),ve(-59,9),ve(-28,11,'T',4,10.4),pu(0,15,10.4),ve(28,11,'T',4,10.4),ve(57,8),pu(75,12,10.4),ve(92,8,'T'))
px(1,Y1,-100,100,ve(-86,9),pu(-62,12,10.4),ve(-40,8,'T'),ve(-18,8),pu(0,9),ve(18,8),ve(40,8),pu(62,12,10.4),ve(86,9,'T'))
for s in(-1,1): py(1,s*100,Y0,Y1,ve(-18,10,'T' if s<0 else 'V'),pu(7,9),ve(40,9),pu(53,9),ve(65,8),pu(79,9),ve(97,9))
# --- planta baja: adentro
px(1,0,-100,100,pu(-75,10),pu(-39,8),pu(0,26,11.4),pu(39,8),pu(75,10))
for s in(-1,1): py(1,s*50,Y0,0,pu(-18,9))
px(1,14,-100,100,pu(-81,9),pu(-56,11,11),pu(-35,8),ve(-24,7,'V',4.2,9.6),(-4,11,4.2,9.6,'v'),pu(10,7.4),ve(26,8,'V',4.2,9.6),pu(39,9),pu(56,11,11),pu(81,9))
px(1,36,-50,50,ve(-34,9),pu(0,8),ve(34,9))
for s in(-1,1):
    py(1,s*50,14,36,(27,6.6,0,6.6,'d')); py(1,s*17,14,36,(27,6.6,0,6.6,'d') if s<0 else pu(25,7.6))
    py(1,s*62,14,86,pu(23,15,10.4),pu(42,9),pu(62,9),pu(79,13.4,11)); py(1,s*48,36,72,pu(54,12,10.4))
    px(1,32,*sorted((s*100,s*62))); px(1,72,*sorted((s*100,s*62))); py(1,s*30,86,Y1,(97,6.6,0,6.6,'d'))
px(1,72,-48,48,pu(-30,9),pu(0,8),pu(30,9)); px(1,86,-100,100,pu(-80,9),pu(-44,9),pu(-18,8),pu(18,8),pu(44,9),pu(80,9))
# --- segundo piso: afuera
px(2,Y0,-100,100,ve(-88,9),ve(-62,9),ve(-34,9),ve(-17,9,'T'),pu(0,8),ve(17,9),ve(34,9,'T'),ve(62,9),ve(88,9))
px(2,Y1,-100,100,ve(-46,9),ve(-30,9),ve(-14,8),ve(14,8),ve(30,9),ve(46,9))
for s in(-1,1): py(2,s*100,Y0,Y1,ve(-18,10),pu(7,9),ve(40,9),ve(53,8),ve(79,9))
# --- segundo piso: adentro
px(2,0,-100,100,pu(-75,10),pu(-28,11,10.4),pu(28,11,10.4),pu(75,10))
py(2,-50,Y0,0,pu(-18,9)); py(2,50,Y0,0,pu(-18,8))
px(2,14,-100,100,pu(-81,9),pu(-56,11,11),pu(-38,9),pu(-12,9),pu(12,9),pu(38,9),pu(56,11,11),pu(81,9))
px(2,36,-50,50,pu(-25,10),pu(25,10)); py(2,0,14,36,pu(20,8))
for s in(-1,1):
    py(2,s*50,14,36); py(2,s*62,14,86,pu(18.6,7.6),pu(42,9),pu(62,9),pu(79,13.4,11)); py(2,s*48,36,72,(45,13,3.2,11,'v'),(63,13,3.2,11,'v'))
    px(2,32,*sorted((s*100,s*62))); px(2,72,*sorted((s*100,s*62))); py(2,s*62,86,Y1,pu(92.5,10))
px(2,72,-48,48,(-30,16,3.2,11,'v'),pu(0,8),(30,16,3.2,11,'v')); px(2,86,-100,100,pu(-81,9),pu(-42,9),pu(-14,9),pu(14,9),pu(42,9),pu(81,9)); py(2,0,86,Y1,pu(92,8))
# ductos: pasos bajos de lámina entre cuartos
du=Zona('Ductos',M()); m=du.m
def ducto(x,y,L=5):
    for k in(-1,1): du.box((x,y+k*3.5,3.4),(L,.4,6.8),P['metal'],0,True)
    du.box((x,y,7),(L,7.4,.4),P['metal'],0,True); m.box((x,y,.2),(L,6.6,.2),P['metal2'],0); [m.box((x+s*L/2,y,7.3),(.3,8.2,.5),P['metal2'],0) for s in(-1,1)]
for x,y in((-17,27),(-50,27),(50,27),(-30,97),(30,97)): ducto(x,y)
def rejilla(x,y,rz):
    T=tr(x,y,0,rz)@M.Rotation(-.3,4,'X'); [m.box((0,0,.7+k*1.05),(6,.25,.6),P['metal2'],0,(.5,0,0),m=T) for k in range(6)]; [m.box((k*3,0,3.2),(.5,.5,6.4),P['metal'],0,m=T) for k in(-1,1)]
rejilla(-13.3,16.9,pi); rejilla(-44.5,16.9,pi); rejilla(46.5,17.1,pi); rejilla(25.6,88.9,pi); rejilla(-32.8,104.2,-pi/2)
for n in(1,2):      # tubos a la vista en los pasillos
    z=lz(n)
    for y,x0,x1 in((11.4,-98,98),(83.4,-98,98)): m.box(((x0+x1)/2,y,z+12.4),(x1-x0,3,2.4),P['metal'],0); [m.box((x0+8+k*12,y,z+12.4),(.5,3.5,2.9),P['metal2'],0) for k in range(int((x1-x0)/12))]
# ============================================================ focos
def foco(x,y,n=1,rz=0,on=True,cuelga=0,l=7,luz=True):
    z=lz(n)+H-.25; T=tr(x,y,z,rz)@M.Rotation(cuelga,4,'Y')@M.Translation((l/2 if cuelga else 0,0,0)); du.m.box((0,0,0),(l+.6,2.2,.5),P['marco'],0,m=T); (FOC if on else du.m).box((0,0,-.25),(l,1.5,.2),'#FFFFFF' if on else '#8A969C',0,m=T)
    if on and luz: marca('Luz','',tr(x,y,z-1.8))
for x,y,rz,on,cu in((-26,-11,0,1,0),(0,-18,0,1,0),(26,-11,0,1,0),(-33,26,0,1,0),(0,26,0,1,0),(33,20,0,0,0),(-75,-18,0,1,0),(75,-18,0,1,0),(-86,7,0,1,0),(-56,7,0,0,0),(-32,7,0,1,0),(-10,7,0,0,.5),(12,7,0,1,0),(56,7,0,1,0),(84,7,0,0,0),
    (-56,30,pi/2,1,0),(-55,58,pi/2,1,0),(56,30,pi/2,0,0),(55,58,pi/2,1,0),(-82,20,0,1,0),(82,20,0,1,0),(-81,52,0,1,0),(81,52,0,1,0),(-70,79,0,1,0),(-24,79,0,1,0),(24,79,0,0,.5),(55,79,0,1,0),(-66,97,0,1,0),(0,97,0,1,0),(48,97,0,1,0),(82,97,0,1,0)): foco(x,y,1,rz,on,cu)
for x,y,rz,on,cu in((-28,-18,0,1,0),(0,-10,0,0,.5),(28,-18,0,1,0),(-75,-18,0,1,0),(75,-18,0,1,0),(-80,7,0,1,0),(-28,7,0,1,0),(0,7,0,0,0),(28,7,0,1,0),(80,7,0,1,0),(-25,25,0,1,0),(25,25,0,1,0),(-55,46,pi/2,1,0),(55,46,pi/2,1,0),(-78,18,0,1,0),(78,18,0,1,0),
    (-80,52,0,1,0),(80,52,0,1,0),(-56,79,0,1,0),(0,79,0,1,0),(56,79,0,1,0),(-32,97,0,1,0),(32,97,0,1,0),(-80,93,0,1,0),(80,93,0,1,0)): foco(x,y,2,rz,on,cu)
marca('Luz','',tr(-20,54,9)); marca('Luz','',tr(24,54,9))
# ============================================================ escaleras
es=Zona('Escalera')      # 16 escalones hacia +X, macizos; el pie queda en x=0
for i in range(16): es.box((1.7*(i+.5),0,(i+1)/2),(1.7,7.4,i+1),'#5F6C78' if i%2 else '#6C7985',0,True); es.m.box((1.7*i+.12,0,i+1),(.26,7.5,.12),P['amar'],0)
an=atan2(1,1.7); L=hypot(27.2,16)
for u in(.3,.5,.7,.9): es.m.box((27.2*u,-3.5,16*u+2),(.3,.3,3.4),P['marco'],0)
es.m.box((27.2*.6,-3.5,16*.6+3.9),(L*.72,.4,.45),P['amar'],0,(0,-an,0)); es.sol('box',(20,-3.5,14),(12,.4,8))
ed=Zona('EscaleraE')      # la misma, en espejo
b_=es.m.bm.copy()
for v in b_.verts: v.co.y*=-1
bmesh.ops.reverse_faces(b_,faces=b_.faces[:]); ed.m.bm.free(); ed.m.bm=b_; ed.m.col=b_.faces.layers.float_vector['c']; ed.m.sm=b_.faces.layers.int['s']; COL['EscaleraE']=[(f,(c[0],-c[1],c[2]),t,r) for f,c,t,r in COL['Escalera']]
# del primero al segundo (junto a las esquinas de enfrente) y del segundo a la azotea (atrás)
for y,z in((27.7,0),(103.7,Z2)): pon('EscaleraE',-64.8,y,z,pi); pon('Escalera',64.8,y,z)
ba=Zona('Barandal')      # 7 studs de barandal; choca bajito
[ba.m.box((0,0,z),(7,.3,.35),P['amar'] if z>3 else P['marco'],0) for z in(1.2,2.4,3.7)]; [ba.m.box((k*3.4,0,1.9),(.35,.35,3.8),P['marco'],0) for k in(-1,1)]; ba.sol('box',(0,0,1.9),(7,.4,3.8))
def baranda(x0,y0,x1,y1,z):
    d=V((x1-x0,y1-y0)); n=max(1,round(d.length/7)); k=d.length/n/7
    for i in range(n): I.append(('Barandal',tr(x0+d.x*(i+.5)/n,y0+d.y*(i+.5)/n,z,atan2(d.y,d.x))@M.Scale(k,4) if abs(k-1)>.01 else tr(x0+d.x*(i+.5)/n,y0+d.y*(i+.5)/n,z,atan2(d.y,d.x))))
for s in(-1,1): baranda(s*92,23.7,s*64,23.7,Z2)
# escaleras de emergencia, por fuera
em=Zona('Emergencia',M())
for s in(-1,1):
    x=s*105.2
    for i in range(16): em.box((x,12.4+1.7*(15.5-i),i+.75),(8,1.72,.5),P['metal2'] if i%2 else P['metal'],0); em.sol('box',(x,12.4+1.7*(15.5-i),(i+1)/2),(8,1.72,i+1))
    em.box((x,7.2,15.5),(8.6,10.6,1),P['metal2'],0,True); em.sol('box',(x,7.2,7.5),(.8,.8,15))
    for a in(2.6,11.6): em.m.box((s*108.8,a,7.6),(.7,.7,15.2),P['metal2'],0)
    baranda(s*109.3,2,s*109.3,12.4,Z2); baranda(s*100.9,1.9,s*109.3,1.9,Z2)
    for k in(-1,1): X=tr(x+k*4,12.4+13.6,8,0); em.m.box((0,0,3.6),(.35,L,.4),P['amar'],0,(-an,0,0),m=X); em.m.box((0,0,.2),(.35,L,.9),P['metal'],0,(-an,0,0),m=X)
# ============================================================ elevador que se mueve
el=Zona('Elevador',M()); m=el.m
for sx in(-1,1):
    for sy in(60.6,71): m.box((sx*6.6,sy,15.2),(.9,.9,30.4),P['metal2'],0)
    for k in range(7): m.box((sx*6.6,65.8,2+k*4.4),(.4,10,.4),P['metal'],0); k<6 and m.box((sx*6.6,65.8,4.2+k*4.4),(.25,.25,11.2),P['metal2'],0,((-1)**k*1.13,0,0))
    el.sol('box',(sx*6.9,66,15),(1,12,30))
for k in range(7): m.box((0,60.6,2+k*4.4),(13,.4,.4),P['metal'],0); k<6 and m.box((0,60.6,4.2+k*4.4),(13.6,.25,.25),P['metal2'],0,(0,(-1)**k*.33,0))
el.sol('box',(0,60.3,15),(14,1,30)); el.box((0,66,30.8),(14.6,12,1.2),P['marco'],0,True); m.cyl((0,66,32.2),2.4,1.8,P['metal2'],12); m.box((0,66,.02),(12,11,.1),P['negro'],0)
for n in(1,2):
    z=lz(n); m.box((0,72.9,z+11.4),(9,.5,2.2),P['marco'],0); T=tr(0,73.2,z+11.4,pi)@FR; texto(FRI,'ELEVATOR',1.5,.15,'#FFFFFF',T); m.box((5.8,72.9,z+5),(1,.3,1.8),P['marco'],0); FRI.ball((5.8,73.1,z+5.3),.24,'#FFFFFF',1)
CI=dict(Kind='Lift',Offset=[0,0,16],Period=16,Phase=0)
cp=mod('CabinaPiso'); cp.box((0,0,-.25),(11.6,10,.8),P['metal2'],.05); [cp.box((k*2.6,0,.16),(1.6,9.2,.06),P['metal'],0) for k in(-2,-1,0,1,2)]; [cp.box((0,k*4.8,.17),(11.4,.5,.06),P['amar'],0) for k in(-1,1)]; I.append(('CabinaPiso',tr(0,66))); MOVILES.append(dict(n='CabinaPiso',Solid=1,**CI))
cm=mod('CabinaMarco'); [cm.box((sx*5.6,sy*4.8,5.4),(.4,.4,10.4),P['amar'],0) for sx in(-1,1) for sy in(-1,1)]; cm.box((0,0,10.8),(11.8,10.2,.6),P['marco'],0); [cm.box((sx*5.6,0,z),(.3,9.6,.35),P['amar'],0) for sx in(-1,1) for z in(3.4,6)]; cm.box((0,-4.8,3.4),(11.2,.3,.35),P['amar'],0); I.append(('CabinaMarco',tr(0,66))); MOVILES.append(dict(n='CabinaMarco',**CI))
neon('CabinaLuz','#EAF6FF').box((0,0,10.45),(6,4,.1),'#FFFFFF',0); I.append(('CabinaLuz',tr(0,66))); MOVILES.append(dict(n='CabinaLuz',**CI))
pe=mod('PuertaElevador'); pe.box((0,0,4.8),(8.2,.5,9.6),P['metal'],0); pe.box((0,0,4.8),(.2,.56,9.6),P['metal2'],0); [pe.box((-3.6+k*1.44,0,1.2),(.8,.58,1),P['amar'] if k%2 else P['negro'],0) for k in range(6)]
for n in(1,2): I.append(('PuertaElevador',tr(0,72,lz(n)+.05)))
MOVILES.append(dict(n='PuertaElevador',Kind='LiftDoor',Offset=[8.6,0,0],Period=16,Phase=0))
marca('Luz','',tr(0,66,8))
# ============================================================ muebles que se repiten
def mueble(n,*ch):
    Z=Zona(n); [Z.c.append(('box',c,s,0)) for c,s in ch]; return Z.m
E=lambda k:M.Scale(k,4)
q=mueble('Camilla',((0,0,1.7),(7.6,3.1,3.4))); T=E(.85); q.box((0,0,3),(9,3.6,.4),P['metal'],0,m=T); q.box((0,0,3.5),(8.6,3.3,.7),P['tela'],.2,m=T); q.box((-3.3,0,4.1),(1.7,2.5,.6),'#F3F7F6',.2,m=T); q.box((1.6,0,3.7),(5.2,3.5,.6),P['verde'],.12,m=T); [q.box((s*3.4,k*1.4,1.7),(.25,.25,2.7),P['metal2'],0,m=T) for s in(-1,1) for k in(-1,1)]; [q.ball((s*3.4,k*1.4,.4),.4,P['negro'],1,m=T) for s in(-1,1) for k in(-1,1)]; [q.box((0,k*1.8,4.4),(4,.18,.9),P['metal'],0,m=T) for k in(-1,1)]
def silla3(q,T):
    [q.box(((k-1)*2.7,0,2),(2.4,2.4,.35),P['verde'],0,m=T) for k in range(3)]; [q.box(((k-1)*2.7,1.2,3.6),(2.4,.35,2.6),P['verde'],0,(-.12,0,0),m=T) for k in range(3)]; q.box((0,.2,1.6),(8,.4,.4),P['metal2'],0,m=T); [q.box((s*3.2,.2,.8),(.4,2.4,1.6),P['metal2'],0,m=T) for s in(-1,1)]
silla3(mueble('Sillas',((0,.2,1.8),(6,2.2,3.6))),E(.74)); silla3(mueble('SillasCaidas',((0,0,1.2),(6,2.8,2.4))),tr(0,0,1)@E(.74)@M.Rotation(-pi/2,4,'X'))
q=mueble('Rueda',((0,0,1.7),(2.8,2.8,3.4))); T=E(.76); q.box((0,0,2.3),(2.6,2.6,.35),'#2F5E9A',0,m=T); q.box((0,1.3,4),(2.6,.35,3),'#2F5E9A',0,m=T); [q.toro((s*1.7,.3,1.7),1.5,.16,P['negro'],16,4,m=T,rot=(0,pi/2,0)) for s in(-1,1)]; [q.box((s*1.5,0,3.3),(.25,2.6,.25),P['metal'],0,m=T) for s in(-1,1)]; [q.toro((s*1.1,-1.5,.5),.38,.12,P['negro'],8,4,m=T,rot=(0,pi/2,0)) for s in(-1,1)]
def estante(n,L,cols,h=9.2):
    q=mueble(n,((0,0,h/2),(L,2.4,h))); [q.box((s*L/2,0,h/2),(.4,2.4,h),P['metal2'],0) for s in(-1,1)]
    for z in[.6+2.3*k for k in range(int(h/2.3))]:
        q.box((0,0,z),(L,2.4,.3),P['metal'],0); u=-L/2+.8
        while u<L/2-.8:
            w=R.uniform(.7,1.4); hh=R.uniform(.8,1.7)
            if R.random()>.25: q.box((u+w/2,R.uniform(-.3,.3),z+.15+hh/2),(w*.9,1.3,hh),R.choice(cols),0)
            u+=w+.12
estante('Estante',11,('#C9564A','#D9A441','#4F9DA8','#DDE5E2','#5877A8','#6FA06A')); estante('Libros',12,('#7A4A42','#4A5A78','#6B6A4A','#8A7A62','#3F5A58'))
q=mueble('Biombo'); q.box((0,0,8.6),(14,.25,.25),P['metal'],0); [q.box((-4.4+k*1.1,(.25 if k%2 else -.25),4.6),(1.15,.25,8),esc(hx('#5E9C95'),1.06 if k%2 else .9),0) for k in range(9)]; [q.box((s*6.9,0,4.3),(.25,.25,8.6),P['metal2'],0) for s in(-1,1)]
q=mueble('Suero'); q.cyl((0,0,4),.14,8,P['metal'],6); q.box((0,0,7.9),(1.6,.15,.15),P['metal'],0); q.box((.6,0,7),(.8,.3,1.5),'#BFE3EA',0); q.cyl((0,0,.15),.9,.3,P['metal2'],8)
q=mueble('Archivero',((0,0,3),(3,2.6,6))); q.box((0,0,3),(3,2.6,6),'#7C8894',.08); [(q.box((0,-1.33,1.1+k*1.45),(2.6,.12,1.25),'#94A0AC',0),q.box((0,-1.45,1.3+k*1.45),(.9,.12,.2),P['marco'],0)) for k in range(4)]
q=mueble('Escritorio',((0,0,1.6),(8,3.6,3.2))); q.box((0,0,3.1),(8,3.6,.35),'#8C7A66',.05); [q.box((s*3.3,0,1.5),(1.2,3.2,2.9),'#6E6052',0) for s in(-1,1)]; q.box((0,1.2,1.9),(5.6,.2,2),'#6E6052',0); q.box((1.4,.4,3.6),(1.2,.8,.5),P['marco'],0); q.box((1.4,.6,5),(3,.35,2.1),P['marco'],0); q.box((-2.4,-.3,3.45),(1.8,1.2,.3),'#D9DEDB',0)
def escritorio(x,y,z,rz,on=True):
    T=tr(x,y,z,rz); I.append(('Escritorio',T)); on and FRI.box((1.4,.39,5),(2.6,.08,1.7),'#FFFFFF',0,m=T)
q=mueble('Lavadora',((0,0,2.4),(4.4,4,4.8))); q.box((0,0,2.4),(4.4,4,4.8),'#C4CDD2',.15); q.toro((0,-2,2.3),1.3,.25,P['metal2'],14,5,rot=(pi/2,0,0)); q.cyl((0,-1.95,2.3),1.2,.2,P['vid'],14,rot=(pi/2,0,0)); q.box((0,-2.02,4.3),(3.8,.1,.5),P['marco'],0)
q=mueble('Mesa',((0,0,1.6),(6,4,3.2))); q.box((0,0,3),(7,4.6,.35),'#B9C2BE',.1); q.box((0,0,1.5),(.7,.7,3),P['metal2'],0); q.box((0,0,.2),(3,2.4,.3),P['metal2'],0); [(q.cyl((sx*2.2,sy*3.6,1.9),.9,.35,P['rojo'],10),q.cyl((sx*2.2,sy*3.6,.9),.2,1.8,P['metal2'],6)) for sx in(-1,1) for sy in(-1,1)]
q=mueble('Cajas',((0,0,2.4),(6,4.4,4.8))); [q.box((x,y,z),(s,s*.9,s*.8),c,0,(0,0,r)) for x,y,z,s,c,r in((-1.4,0,1.3,3.2,'#94775A',.1),(1.8,.3,1.1,2.8,'#A38564',-.2),(-.2,.1,3.7,2.8,'#8A6E54',.3))]; q.box((-1.4,-1.5,1.6),(1.2,.1,1.2),'#DDE5E2',0,(0,0,.1))
q=mueble('Carrito',((0,0,1.9),(3.6,2.2,3.8))); [q.box((0,0,z),(3.6,2.2,.25),P['metal'],0) for z in(1,2.3,3.6)]; [q.box((sx*1.6,sy*.95,2),(.2,.2,3.8),P['metal2'],0) for sx in(-1,1) for sy in(-1,1)]; [q.box((-1+k*.95,0,z+.5),(.7,1.2,.8),c,0) for z in(1,2.3,3.6) for k,c in enumerate((P['rojo'],'#DDE5E2','#4F9DA8'))]
q=mueble('Bote',((0,0,1.5),(2.2,2.2,3))); q.cyl((0,0,1.5),1.1,3,P['amar'],10,r2=1.25); q.cyl((0,0,3.1),1.35,.3,P['negro'],10)
def pp(z,*L): [pon(n,x,y,z,r) for n,x,y,r in L]
def papeles(n,k,x0,y0,x1,y1): [du.m.box((R.uniform(x0,x1),R.uniform(y0,y1),lz(n)+.16),(1.1,1.5,.04),esc(hx('#D9DEDB'),R.uniform(.8,1)),0,(0,0,R.random()*6)) for _ in range(k)]
papeles(1,30,-46,-33,46,12); papeles(1,14,-96,2,96,12); papeles(2,30,-96,2,96,12); papeles(2,14,-96,74,96,84); papeles(2,16,-96,-32,-54,-4)
# letreros
def letrero(x,y,z,t,ancho,col=ROJ,s=2.5,rz=0): T=tr(x,y,z,rz); du.m.box((0,0,0),(ancho,.6,3.4 if s>2 else 2.6),P['marco'],0,m=T); texto(col,t,s,.25,'#FFFFFF',T@M.Translation((0,-.42,0))@FR)
letrero(0,-1.2,12.6,'EMERGENCY',19); letrero(-39,-1.0,11.3,'ROOMS',11,FRI,1.9); letrero(39,-1.0,11.3,'X-RAY',11,FRI,1.9); letrero(-75,1,11.3,'CAFETERIA',13,FRI,1.7,pi)
for s in(-1,1): letrero(s*56,9.3,12.4,'STAIRS',10,FRI,1.7); letrero(s*56,9.3,Z2+12.4,'ROOF',10,FRI,1.7)      # cuelgan del ducto, para que no los tape
letrero(-80,81.3,12.2,'KITCHEN',11,FRI,1.7); letrero(0,81.3,12.2,'RECORDS',11,FRI,1.7); letrero(80,81.3,12.2,'SURGERY',11,FRI,1.7)
letrero(-28,1,Z2+12.2,'QUARANTINE',19,ROJ,2.2,pi); letrero(28,1,Z2+12.2,'QUARANTINE',19,ROJ,2.2,pi); letrero(-28,81.3,Z2+12.2,'PEDIATRICS',14,FRI,1.7); letrero(28,81.3,Z2+12.2,'LIBRARY',11,FRI,1.7)
def cruz(M_,T,s): [M_.box((0,0,0),z,'#FFFFFF',0,m=T) for z in((s,.3,s/3),(s/3,.3,s))]
# ============================================================ planta baja: cuartos
re=Zona('Recepcion',M()); m=re.m
re.box((20,-13,1.7),(20,4,3.4),P['bajo'],.15,True); m.box((20,-13,3.6),(21,5,.4),P['raya'],.12); re.box((31.4,-17,1.7),(4,12,3.4),P['bajo'],.15,True); m.box((31.4,-17,3.6),(5,13,.4),P['raya'],.12); m.box((20,-15.1,2),(18,.2,.4),P['rojo'],0)
def pantalla(m,x,y,z,rz): T=tr(x,y,z,rz); m.box((0,0,.3),(1.4,1,.5),P['marco'],0,m=T); m.box((0,.1,1.8),(3.2,.4,2.2),P['marco'],0,m=T); FRI.box((0,-.13,1.8),(2.8,.08,1.8),'#FFFFFF',0,m=T)
pantalla(m,16,-12.6,3.8,pi-.2); pantalla(m,25,-12.6,3.8,pi+.2)
pp(0,('Sillas',-38,-9,0),('Sillas',-27,-9,0),('Sillas',-34,-24,pi),('SillasCaidas',-16,-26,.5),('Rueda',-8,-6,.7),('Camilla',-24,9.6,.12),('Camilla',28,4.4,-.1),('Bote',-46.6,-33,0),('Bote',9,-13,0))
for x in(-24,24): re.box((x,-18,7),(2.6,2.6,14),P['alto'],0,True); m.box((x,-18,2.6),(2.9,2.9,4.2),P['bajo'],0); m.box((x,-18,4.9),(3,3,.4),P['raya'],0)
def poste(x,y,z=0): re.cyl((x,y,z+2.3),.22,4.6,P['amar'],6); m.cyl((x,y,z+.2),1.1,.4,P['negro'],10)
def cinta(a,b,z=4.2):
    a,b=V(a),V(b); d=b-a; n=max(4,round(d.length/1.3)); an=atan2(d.y,d.x)
    for k in range(n): p=a+d*(k+.5)/n; m.box((p.x,p.y,z-.5*sin(pi*(k+.5)/n)),(d.length/n+.03,.1,.7),'#F2C230' if k%2 else '#1F2530',0,(0,0,an))
def acordona(a,b,z=0): poste(*a,z); poste(*b,z); cinta(a,b,z+4.2)
acordona((-20,-31),(-12,-31)); acordona((12,-31),(20,-30)); acordona((-34,-4),(-32,-12),Z2); acordona((22,-4),(20,-13),Z2); acordona((90,2.6),(92,11.4)); acordona((-20,74),(-14,83),Z2)
# comedor
pp(0,('Mesa',-88,-24,0),('Mesa',-88,-10,.2),('Mesa',-62,-26,0),('Mesa',-62,-9,-.1),('Bote',-94.8,-33.4,0),('Bote',-53,-33,0)); re.box((-75,-21,1.8),(12,3,3.6),P['bajo'],0,True); m.box((-75,-21,3.8),(12.6,3.8,.4),P['raya'],0); [m.cyl((-79+k*2.6,-21,4.3),.8,.5,c,10) for k,c in enumerate(('#D9A441',P['rojo'],'#DDE5E2','#6FA06A'))]
for k in range(2): re.box((-98,-6-k*24.4,4),(2.6,4,8),(P['rojo'],'#3E6E8A')[k],.15,True); FRI.box((-96.6,-6-k*24.4,5),(.1,3,4),'#FFFFFF',0)
# urgencias: aquí llegan las ambulancias
pp(0,('Camilla',58,-28,pi/2),('Camilla',58,-8,pi/2),('Camilla',92,-26,1.4),('Carrito',66,-32,0),('Suero',61.5,-30,0),('Suero',61.5,-10,0),('Carrito',95,-6,pi/2),('Cajas',94,-13,0),('Biombo',64.5,-18,pi/2)); [du.m.box((75+s*7,-19,.13),(.6,30,.05),P['amar'],0) for s in(-1,1)]
# cuartos
ha=Zona('Cuartos',M()); m=ha.m
pp(0,('Camilla',-43,31,-pi/2),('Camilla',-29,31,-pi/2),('Biombo',-36,28.1,pi/2),('Suero',-39.6,33.6,0),('Suero',-25.6,33.6,0))
m.box((-21,34.6,5.6),(3.8,1.4,3),P['marco'],0); FRI.box((-21,33.86,5.7),(3.2,.06,2.2),'#FFFFFF',0); m.box((-21,34.6,2),(3,1.6,4),P['metal'],0); ha.sol('box',(-21,34.4,3.4),(4,2,7))
# farmacia
pp(0,('Estante',-9.8,34,0),('Estante',10.2,34,0),('Estante',-6,21.4,0),('Bote',14.6,20,0)); ha.box((-4,16.4,2),(12,3,4),P['bajo'],0,True); m.box((-4,16.2,4.1),(12.6,3.6,.4),P['raya'],0); cruz(VER,tr(-4,13.1,11.6),2.8)
# laboratorio
la=Zona('Laboratorio',M()); m=la.m
def capsula(x,y,z=0,n=16):
    la.cyl((x,y,z+.8),3.1,1.6,P['marco'],n,True); m.cyl((x,y,z+10.4),3.1,1.6,P['marco'],n); la.sol('cyl',(x,y,z+6),(5,5,9)); [m.cyl((x,y,z+k),2.75,.35,P['metal2'],n) for k in(1.8,9.5)]
    VER.cyl((x,y,z+5.6),2.35,7.6,'#FFFFFF',n); [m.box((x+2.6*cos(a),y+2.6*sin(a),z+5.6),(.3,.3,8),P['metal2'],0,(0,0,a)) for a in(pi/4+q*pi/2 for q in range(4))]; m.tubo([(x,y,z+11),(x,y,z+14)],.5,P['metal2'],6)
for x in(24,32.5,41): capsula(x,32); marca('Luz','Verde',tr(x,28,6))
def matraces(x,y,z=0):
    la.box((x,y,z+1.9),(3.4,7,3.8),P['metal2'],0,True); m.box((x,y,z+3.95),(4,7.6,.3),P['raya'],0)
    for dy,c in((-2.4,P['rojo']),(-.4,'#4F9DA8'),(2,'#D9A441')): m.cyl((x,y+dy,z+4.8),.6,1.3,c,9,r2=.25); m.cyl((x,y+dy,z+5.7),.22,.7,P['tela'],7)
matraces(27,20)
# lavandería: aquí cae el tubo de la ropa
lv=Zona('Lavanderia',M()); m=lv.m
for k in range(5): pon('Lavadora',*((-97.4,36+k*4.6,0,pi/2) if k<3 else (-97.4,68,0,pi/2) if k==3 else (-88.4,69.1,0,0)))
def pila(Z,x,y):
    for k in range(16): a=k*2.4; r=.5+k*.2; Z.m.ball((x+r*cos(a),y+r*sin(a),.7+R.random()*1.2),R.uniform(1,1.7),R.choice(('#DCE6E4','#C6D2D6','#A9C3C6','#7FA8AC')),1,(1,1,.6))
pila(lv,-94,62); pila(lv,94,62)
def tubo_ropa(s):
    for a,b,c in(((s*96,62),(.3,4.6),0),((s*92,62),(.3,4.6),0),((s*94,60),(4.6,.3),0),((s*94,64),(4.6,.3),0)): m.box((*a,12),(*b,5),P['metal'],0)
    z=Z2; lv.box((s*96.4,62,z+1.1),(.6,5.4,2.2),P['amar'],0,True); [lv.box((s*94,62+k*2.4,z+1.1),(4.8,.6,2.2),P['amar'],0,True) for k in(-1,1)]; m.box((s*91.8,62,z+.2),(.6,5.4,.3),P['amar'],0); m.box((s*98.6,62,z+7),(.4,8,3),P['marco'],0)
    T=tr(s*98.2,62,z+7,-s*pi/2)@FR; texto(FRI,'LAUNDRY',1.4,.2,'#FFFFFF',T)
tubo_ropa(-1); tubo_ropa(1)
pp(0,('Mesa',-78,44,.1),('Cajas',-67,69,.2),('Cajas',-67,35,0)); [m.tubo([(-96,y,9.6),(-64,y,9.6)],.1,P['metal2'],4) for y in(50,57)]; [m.box((-90+k*5.6,y,7),(4,.12,5),c,0) for y in(50,57) for k,c in enumerate(('#DCE6E4','#A9C3C6','#C6D2D6','#7FA8AC')) if (k+int(y))%3]
# rayos X
rx=Zona('RayosX',M()); m=rx.m
rx.box((80,54,1.6),(5,12,3.2),'#B9C4CA',.2,True); m.box((80,54,3.5),(4,11,.5),P['negro'],.1); rx.box((86,54,5),(2,2.4,10),P['metal'],.1,True); m.box((82,54,9.4),(9,2,1.4),P['metal'],.1); m.box((79.6,54,8),(3,3,2),P['marco'],.1)
for k,x in enumerate((70,75.4,80.8)): m.box((x,71.1,7),(4.6,.4,5.6),P['marco'],0); FRI.box((x,70.86,7),(4,.1,5),'#FFFFFF',0); [m.box((x,70.78,5.4+q*.8),(2.4-abs(q-2)*.35,.06,.28),'#24405A',0) for q in range(5)]; m.box((x,70.78,7),(.3,.06,4.2),'#24405A',0)
pp(0,('Archivero',97.4,36,-pi/2),('Archivero',97.4,69,-pi/2),('Rueda',69,50,2),('Camilla',70,36,0)); escritorio(88,35.4,0,pi)
# cocina
co=Zona('Cocina',M()); m=co.m
co.box((-66,95.6,1.7),(34,3.6,3.4),P['metal'],0,True); m.box((-66,95.6,3.6),(35,4.2,.35),'#C4CDD2',0)
for k in range(6): m.cyl((-80+k*5.4,95.4,4.6+.2*(k%2)),1.2,1.6+.4*(k%2),(P['metal'],P['rojo'],'#7C8894')[k%3],12); m.cyl((-80+k*5.4,95.4,5.6+.4*(k%2)),1.3,.2,P['metal2'],12)
for x in(-96.6,-91.6): co.box((x,104.6,4.4),(4.6,4,8.8),'#C4CDD2',.2,True); m.box((x+1.6,102.5,5.4),(.3,.3,2.6),P['metal2'],0)
co.box((-50,105.6,1.8),(10,3.6,3.6),P['metal2'],0,True); [m.cyl((-53+k*3,105.4,3.7),1,.3,P['negro'],12) for k in range(3)]; m.box((-50,105.8,10.6),(9.4,3.4,3),P['metal'],0); m.box((-50,106.6,13),(4,1.6,2.4),P['metal'],0); pp(0,('Bote',-33.4,88.6,0),('Cajas',-72,105,0),('Carrito',-57,89,.4))
# archivo
pp(0,*[('Archivero',x,106.2,0) for x in(-26,-12,12,26)],*[('Libros',s*15,97,pi/2) for s in(-1,1)],*[('Libros',s*7.4,95.4,pi/2) for s in(-1,1)],('Cajas',-24,89.4,.4))
# quirófano
qu=Zona('Quirofano',M()); m=qu.m
qu.box((64,97,1.5),(3,3,3),P['metal2'],.1,True); m.box((64,97,3.4),(10,3.8,.7),P['verde'],.15); qu.sol('box',(64,97,2),(10,3.6,4)); m.box((60.2,97,3.9),(1.8,2.6,.5),'#F3F7F6',.15)
m.tubo([(64,97,14),(64,97,11.4),(66.4,97,10.4)],.3,P['metal'],6); m.cyl((66.4,97,10),3.2,.9,P['tela'],16); [FOC.cyl((66.4+1.8*cos(a),97+1.8*sin(a),9.5),.7,.12,'#FFFFFF',10) for a in(k*pi/3 for k in range(6))]
pp(0,('Carrito',57,101,0),('Carrito',72,92,.3),('Suero',58,94,0),('Archivero',97.4,90,-pi/2),('Archivero',97.4,104,-pi/2),('Camilla',90,97,pi/2),('Biombo',78,97,pi/2),('Estante',40,106.2,0)); m.box((74,105,4.6),(4,2,2.8),P['marco'],0); FRI.box((74,103.95,4.6),(3.4,.08,2.2),'#FFFFFF',0); m.box((74,105,1.6),(3,2,3.2),P['metal'],0); qu.sol('box',(74,105,3),(4,2,6))
# ============================================================ segundo piso: cuartos
z=Z2
pp(z,*[('Camilla',x,y,r) for x,y,r in((-44,-30,0),(-20,-31,pi/2),(-8,-30,pi/2),(20,-31,pi/2),(43,-30,pi),(-43,-7,0),(43,-8,pi))],*[('Biombo',x,-28.1,pi/2) for x in(-14,-26,14,26)],*[('Suero',x,-33,0) for x in(-17,-5,23)],('Carrito',-4,-8,.3),('Rueda',10,-12,2.2),('Bote',47,-33,0),('Bote',-47,-24.6,0))
capsulas=[(-8,-18),(8,-18)]
for x,y in capsulas: capsula(x,y,z,14)
marca('Luz','Verde',tr(0,-18,z+6))
# oficinas y terapia
for x,y,r in((-92,-26,0),(-80,-26,0),(-62,-22,pi/2),(-92,-9,pi),(-62,-9,pi/2)): escritorio(x,y,z,r,x<-63 or y<-20)
pp(z,('Archivero',-97,-34.2,0),('Archivero',-70,-34.2,0),('Archivero',-73.4,-34.2,0),('Cajas',-72,-16,.3),('Camilla',58,-28,pi/2),('Camilla',70,-28,pi/2),('Camilla',82,-28,pi/2),('Camilla',94,-28,pi/2),*[('Biombo',x,-28.1,pi/2) for x in(64,76)],*[('Suero',x,-33,0) for x in(61,73,85)],('Carrito',60,-8,0),('Rueda',90,-10,1))
ce=Zona('Centro2',M()); m=ce.m
# descanso de médicos: literas
for x in(-45,-34,-7.5): ce.box((x,31,.9+z),(5,8,.6),P['tela'],0,True); ce.box((x,31,5.6+z),(5,8,.6),'#A9C3C6',0,True); [m.box((x+sx*2.4,31+sy*3.9,4.2+z),(.35,.35,8.4),P['metal2'],0) for sx in(-1,1) for sy in(-1,1)]; [m.box((x,34,k+z),(3,1.4,.5),'#F3F7F6',.1) for k in(1.4,6.1)]
pp(z,('Archivero',-47.6,18,pi/2),('Sillas',-25,16.4,pi),('Mesa',-24,25,0))
# laboratorio de arriba
la.box((14,31.6,z+1.9),(12,3.4,3.8),P['metal2'],0,True); m=la.m; m.box((14,31.6,z+3.95),(12.6,4,.3),P['raya'],0); [(m.cyl((9+k*2,31.6,z+4.8),.6,1.3,c,9,r2=.25),m.cyl((9+k*2,31.6,z+5.7),.22,.7,P['tela'],7)) for k,c in enumerate((P['rojo'],'#4F9DA8','#D9A441','#6FA06A','#5877A8'))]
capsula(44,31.6,z,14); marca('Luz','Verde',tr(41,28,z+6)); matraces(27,22,z); pp(z,('Estante',35.6,34,0),('Archivero',3.2,28.6,pi/2),('Carrito',46,18,pi/2))
# cuartos de arriba (a los lados)
for s in(-1,1): pp(z,('Camilla',s*78,36,0),('Camilla',s*78,52,0),('Camilla',s*78,68,0),('Biombo',s*78,44,0),('Biombo',s*78,60,0),('Suero',s*83.4,38.4,0),('Suero',s*83.4,54.4,0),('Archivero',s*97.2,35,-s*pi/2),('Rueda',s*68,52,1+s))
# pediatría
pd=Zona('Pediatria',M()); m=pd.m
for k,(x,y,c) in enumerate(((-52,101,P['rojo']),(-48,102.6,P['amar']),(-50.4,98,'#4F9DA8'),(-16,102,'#6FA06A'),(-12.4,100.6,P['rojo']),(-14.6,97.6,'#5877A8'))): pd.box((x,y,z+1.4),(2.6,2.6,2.6),c,.2,True,.3*k); texto(m,'ABCDEF'[k],1.8,.15,'#F3F7F6',tr(x,y,z+1.4,.3*k)@M.Translation((0,-1.32,0))@FR)
pd.box((-34,102,z+3.2),(3.4,3.4,6.4),P['amar'],.15,True); m.box((-34,96.4,z+3.5),(2.6,10,.3),P['rojo'],0,(.62,0,0)); [m.box((-34+k*1.4,96.4,z+3.9),(.3,10,.9),P['rojo'],0,(.62,0,0)) for k in(-1,1)]; pd.sol('box',(-34,97.6,z+2),(3,5.4,4))      # resbaladilla
[m.box((-34,104.2,z+1+k*1.3),(2.8,.5,.3),P['metal'],0) for k in range(5)]; [m.box((-34+k*1.4,104.2,z+4),(.3,.3,8),P['metal'],0) for k in(-1,1)]
m.ball((-24,94,z+1.5),1.5,P['rojo'],2); m.toro((-24,94,z+1.5),1.5,.12,'#F3F7F6',16,4)
for k in range(7): m.anillo((0,0,0),6.4-k*.6,7-k*.6,.15,('#C9564A','#D98A41','#D8B23C','#6FA06A','#4F9DA8','#5877A8','#7C6AA0')[k],0,pi,18,m=tr(-30,86.8,z+3,pi)@FR)
pp(z,('Mesa',-42,92,.2),('Camilla',-6,104,0),('Sillas',-22,106,0))
# biblioteca
pp(z,*[('Libros',x,99,pi/2) for x in(12,21,38,47)],('Libros',30,106.2,0),('Mesa',30,95,0),('SillasCaidas',55,104,.4),('Cajas',5,104.6,.1)); escritorio(56,91.2,z,-pi/2)
# pasillos
pp(0,('Rueda',-70,4,2.4),('Camilla',70,10,.2),('Carrito',46.6,4,1.4),('Bote',-97,1.8,0),('Camilla',-52,64,pi/2),('Rueda',53,42,.6),('Carrito',-52,83,.2),('Bote',36,74.4,0),('Cajas',94,74.6,0),('SillasCaidas',66,82,.3))
pp(z,('Camilla',-46,10.4,.15),('Rueda',12,4,1.8),('Carrito',52,3.6,.4),('Camilla',90,4,0),('SillasCaidas',-88,10,.2),('Sillas',14,74.4,pi),('Sillas',-14,74.4,pi),('Bote',-96.6,74.6,0),('Camilla',70,82.6,0),('Rueda',-58,62,.9),('Carrito',58.6,52,pi/2))
for s in(-1,1):      # el número de cada piso, junto a las escaleras
    for n in(1,2): T=tr(s*62-s*.75,33.4+1.2,lz(n)+7.6,-s*pi/2)@FR; texto(du.m,str(n),5,.2,P['amar'],T)
# ============================================================ patio
q=mueble('Colchon'); q.box((0,0,.9),(8.4,8.4,1.5),'#9BA0B8',.5,seg=2); [q.box((-3.2+k*1.6,0,.9),(.35,8.5,1.56),'#7079A0',0) for k in range(5)]; q.box((0,2.6,1.9),(5,2,.7),'#C4C7D6',.3)
def colchon(x,y,rz=0,z=0): pon('Colchon',x,y,z,rz); marca('Trampolin','',tr(x,y,z),(0,0,1.7))
for x,y,r in((-36,45,.1),(36,63,.2),(-36,65,.3),(36,43,-.1),(-112,62,.1) ,(112,62,0),(-20,118,.2),(24,118,.1)): colchon(x,y,r)
def rama(m,p,d,l,r,n):
    q=p+d*l; m.tubo([tuple(p),tuple(q)],r,'#3D3440',6 if r>.4 else 4)
    if n: [rama(m,q-d*l*.08,(d+V((R.uniform(-.8,.8),R.uniform(-.8,.8),R.uniform(-.05,.5)))).normalized(),l*R.uniform(.6,.78),r*.58,n-1) for _ in range(3 if n>1 else 2)]
for k in range(2): Z=Zona('Arbol%d'%k); rama(Z.m,V((0,0,-.4)),V((.05,.08*(k*2-1),1)).normalized(),9+k*2,1.1,3); [Z.m.tubo([(0,0,.8),(2.6*cos(a),2.6*sin(a),-.2)],.4,'#3D3440',5) for a in(.3,2.2,4.1)]; Z.sol('cyl',(0,0,5),(2.2,2.2,10))
jz=Zona('Jardin',M()); m=jz.m
for x,y in((-20,43),(20,43),(-20,65),(20,65)): jz.box((x,y,.9),(9,7,1.8),'#7E8798',.15,True); m.box((x,y,1.7),(8,6,.5),'#4A3E38',0); pon('Arbol%d'%(x>0),x,y,1.6,x+y,.72)
q=mueble('Banca',((0,.2,1.2),(7,2.4,2.4))); q.box((0,0,1.9),(7,2,.4),'#7A6557',0); q.box((0,1,3.4),(7,.4,1.6),'#7A6557',0,(-.15,0,0)); [q.box((s*2.8,.1,.9),(.5,2,1.8),P['marco'],0) for s in(-1,1)]
pp(0,('Banca',0,40,0),('Banca',-10,54,pi/2),('Banca',-130,-20,pi/2),('Banca',-126,40,-pi/2),('Banca',-40,-46,pi),('Banca',46,-46,pi))
# ============================================================ fachada
fx=Zona('Fachada',M()); m=fx.m
m.box((0,-37,ZA+7),(46,1.4,7.4),P['marco'],.25); [m.box((s*17,-35,ZA+4),(.7,5,.7),P['metal2'],0,(.7,0,0)) for s in(-1,0,1)]
for k,ch in enumerate('HOSPITAL'): texto(ROJ if k<7 else m,ch,5.6,.5,'#FFFFFF' if k<7 else '#4A3438',tr(-17.5+k*5,-37.95,ZA+7)@FR)      # la última letra está fundida
fx.box((0,-41,12.4),(26,9,.9),P['marco'],0,True); [fx.cyl((s*11.8,-44.4,6),.45,12,P['metal2'],8,True) for s in(-1,1)]; m.box((0,-45.6,12.4),(26.4,.4,1.3),P['rojo'],0)
for za in(H+1,ZA-1): [m.box((0,yy,za),(201.6+(za>20)*.6,1.7,1.9),P['zoc'],0) for yy in(Y0-.1,Y1+.1)]; [m.box((s*100.1,36,za),(1.7,146,1.9),P['zoc'],0) for s in(-1,1)]
for s in(-1,1):
    for yy in(Y0,Y1): m.box((s*100,yy,15.8),(3,3,31.6),P['zoc'],0)
    for x in(43,50,68,82): m.box((s*x,Y0-.8,15.6),(1.5,1,31),esc(hx(P['alto']),.8),0)
    T=tr(s*75,-37.8,14.9)@FR; m.box((s*75,-37.45,14.9),(24,.6,3),P['marco'],0); texto(ROJ if s>0 else FRI,'AMBULANCE' if s>0 else 'CAFETERIA',2.2,.25,'#FFFFFF',T)
# ============================================================ azotea
at=Zona('Azotea',M()); m=at.m
for r in partes([PAT]+HA):
    nx,ny=max(1,round((r[2]-r[0])/8)),max(1,round((r[3]-r[1])/8)); dx,dy=(r[2]-r[0])/nx,(r[3]-r[1])/ny
    for i in range(nx):
        for j in range(ny): x,y=r[0]+i*dx,r[1]+j*dy; cara(m,[(x,y,ZA+.05),(x+dx,y,ZA+.05),(x+dx,y+dy,ZA+.05),(x,y+dy,ZA+.05)],esc(hx('#4A5468'),R.uniform(.9,1.1)))
def pretil(a,b,*hu): pared(3,a,b,hu,h=3.6,z=ZA,Z=at,t=1.4,liso='#6E7C92')
G=lambda c:(c,9,0,3.4,'p')      # hueco para la tirolesa
def pret(x0,y0,x1,y1,corte=None):
    ej=0 if y0==y1 else 1; tr_=[((x0,y0),(x1,y1))] if corte is None else [((x0,y0),((corte-4.5,y0) if not ej else (x0,corte-4.5))),(((corte+4.5,y0) if not ej else (x0,corte+4.5)),(x1,y1))]
    for a,b in tr_: pretil(a,b); L_=hypot(b[0]-a[0],b[1]-a[1]); m.box(((a[0]+b[0])/2,(a[1]+b[1])/2,ZA+3.7),(L_+.4 if not ej else 2,2 if not ej else L_+.4,.4),'#8794A8',0)
pret(-100,Y0,0,Y0,-84); pret(0,Y0,100,Y0,84); pret(-100,Y1,-92.2,Y1); pret(-63,Y1,63,Y1); pret(92.2,Y1,100,Y1)
for s in(-1,1): pret(s*100,Y0,s*100,Y1,90)
for a in((-48,36,48,36),(48,36,48,72),(48,72,8,72),(-8,72,-48,72),(-48,72,-48,36)): baranda(*a,ZA)
for s in(-1,1):      # casetas de las escaleras
    x0,x1=sorted((s*92,s*63.4)); pared(3,(x0,99.6),(x1,99.6),(),h=11,z=ZA,Z=at,liso='#7A8AA0'); pared(3,(s*63.4,99.6),(s*63.4,Y1),(),h=11,z=ZA,Z=at,liso='#7A8AA0'); pared(3,(x0,Y1),(x1,Y1),(),h=11,z=ZA,Z=at,liso='#7A8AA0')
    at.box(((x0+x1)/2,103.8,ZA+11.5),(31,11,1),P['marco'],0,True); FOC.box((s*92.2,103.8,ZA+10.4),(.3,5,.8),'#FFFFFF',0); marca('Luz','',tr(s*95,103,ZA+8))
# helipuerto con el helicóptero ambulancia
m.cyl((0,-8,ZA+.12),20,.14,'#5A6680',40,smooth=False); m.anillo((0,-8,ZA+.16),17.4,18.6,.1,P['amar'],n=40); [m.box((s*4.6,-8,ZA+.24),(2,14,.08),'#D9E1E4',0) for s in(-1,1)]; m.box((0,-8,ZA+.24),(8,2,.08),'#D9E1E4',0); [ROJ.ball((19.4*cos(a),-8+19.4*sin(a),ZA+.5),.45,'#FFFFFF',1) for a in(k*pi/4 for k in range(8))]
he=Zona('Helicoptero',tr(0,-6,ZA+.2,.5)); m=he.m; BL='#D9E1E4'
m.ball((0,-2,5.2),3.6,BL,3,(1,1.7,.95)); m.box((0,-6.4,5.9),(5,3.4,2.6),P['vid'],.8,(.5,0,0),seg=2); m.cyl((0,8.6,6),1.5,12,BL,10,r2=.6,rot=(-pi/2+.05,0,0)); m.box((0,14.4,8),(.4,2.6,4.4),P['rojo'],.1,(-.3,0,0)); m.box((0,13.6,6.4),(6,1.4,.3),P['rojo'],.05); m.box((0,-1,3.7),(6.3,8,.8),P['rojo'],.2); m.cyl((0,-1,9.2),.5,2,P['metal2'],8); m.ball((0,-1,10.1),.8,P['metal2'],1)
[m.box((0,0,10.2),(32,1,.14),P['negro'],0,(0,0,a),m=M.Translation((0,-1,0))) for a in(.3,.3+pi/2)]; [(m.tubo([(s*3,-7,.9),(s*3,-6,.4),(s*3,5,.4)],.25,P['metal2'],6),[m.tubo([(s*3,y,.4),(s*1.8,y,3)],.2,P['metal2'],5) for y in(-4,2)]) for s in(-1,1)]; [m.box((s*3.62,1,5.4),c,'#3568A8',0) for s in(-1,1) for c in((.1,2.4,.8),(.1,.8,2.4))]; m.box((.5,14.6,7.6),(.15,.5,4.6),P['negro'],0,(.6,0,0))
he.sol('box',(0,-2,4.6),(6.4,12,8.4)); he.sol('box',(0,9,6),(2.4,10,2.4))
q=mueble('Clima',((0,0,2.8),(9,6,5.6))); q.box((0,0,2.9),(9,6,4.6),'#8D99A8',.15); q.cyl((0,0,5.4),2.3,.5,P['marco'],14); q.box((0,0,5.7),(4.2,.6,.1),P['metal'],0); q.box((0,0,5.72),(.6,4.2,.1),P['metal'],0); [q.box((-3.4+k*1.1,-3.05,3),(.6,.14,3.2),P['marco'],0) for k in range(7)]; [q.box((s*4,0,.4),(.6,5.6,.8),P['marco'],0) for s in(-1,1)]
pp(ZA,('Clima',-70,10,0),('Clima',-70,22,0),('Clima',70,10,0),('Clima',70,22,0),('Clima',-58,60,pi/2),('Clima',58,60,pi/2),('Clima',-34,92,0),('Clima',34,92,0),('Clima',-50,-22,pi/2),('Clima',50,-22,pi/2))
for s in(-1,1): at.cyl((s*78,56,ZA+6),4.6,9,'#5C6E80',14,True); at.m.cyl((s*78,56,ZA+11),4.9,1.4,P['marco'],14,r2=.6); [at.m.box((s*78+a*3,56+b*3,ZA+.9),(.6,.6,1.8),P['metal2'],0) for a in(-1,1) for b in(-1,1)]
at.m.tubo([(0,94,ZA),(0,94,ZA+22)],.35,P['metal2'],6); [at.m.box((0,94,ZA+8+k*3.4),(5-k*.9,.25,.25),P['metal2'],0) for k in range(4)]; ROJ.ball((0,94,ZA+22.4),.6,'#FFFFFF',1); at.sol('cyl',(0,94,ZA+6),(1.4,1.4,12))
for x0,y0,x1,y1 in((-88,40,-60,40),(60,40,88,40),(-40,20,-22,20),(24,16,42,16),(-30,86,-12,86),(14,100,56,100),(-60,-6,-28,-6),(30,-2,56,-2)):      # tuberías
    for k in(-1,1): m=at.m; m.tubo([(x0,y0+k*.9,ZA+1.1),(x1,y1+k*.9,ZA+1.1)],.55,P['metal2'] if k<0 else P['rojo'],7)
    [at.m.box((x0+(x1-x0)*u,y0,ZA+.5),(.6,3.4,1),P['marco'],0) for u in(.08,.5,.92)]; at.sol('box',((x0+x1)/2,y0,ZA+.8),(x1-x0,3,1.6))
# extractores: avientan aire y te suben a la azotea
q=mueble('Extractor',((0,-5.2,1),(11,.8,2)),((0,5.2,1),(11,.8,2)),((-5.2,0,1),(.8,11,2)),((5.2,0,1),(.8,11,2))); q.anillo((0,0,0),4.6,5.8,2.4,P['metal2'],n=20); q.box((0,0,.1),(9,9,.2),P['negro'],0); [q.box((k*1.6,0,2.2),(.25,2*(4.7**2-(k*1.6)**2)**.5,.25),P['metal'],0) for k in range(-2,3)]; q.toro((0,0,2.4),5.2,.3,P['amar'],20,5); [q.box((sx*6,sy*6,1.4),(1.4,1.4,2.8),P['amar'],.1) for sx in(-1,1) for sy in(-1,1)]
as_=mod('Aspas'); [as_.box((2.2,0,0),(4,1.3,.2),P['metal'],0,(.4,0,0),m=M.Rotation(k*pi/2,4,'Z')) for k in range(4)]; as_.cyl((0,0,0),.8,.8,P['negro'],8); MOVILES.append(dict(n='Aspas',Kind='Spin',Speed=9))
for i,(a,b) in enumerate((((-132,74),(-80,70)),((132,74),(80,70)))): pon('Extractor',*a); I.append(('Aspas',tr(*a,1.2))); marca('LanzadorA',i+1,tr(*a,2.3)); marca('LanzadorB',i+1,tr(*b,ZA))
# tirolesas: de la azotea al terreno
pt=Zona('PosteTirolesa'); pt.cyl((0,0,4.8),.6,9.6,P['metal2'],8,True); pt.m.box((0,0,9.4),(3.4,.7,.7),P['amar'],0); pt.m.cyl((0,0,.4),1.7,.8,P['marco'],8); cb=mod('Cables'); I.append(('Cables',M()))
def tirolesa(i,A,B):
    A,B=V(A),V(B); d=B-A; u=V((d.x,d.y,0)).normalized(); an=atan2(u.y,u.x)+pi/2; I.append(('PosteTirolesa',tr(*(A-u*3),an))); I.append(('PosteTirolesa',tr(*(B+u*4),an))); cb.tubo([A-u*3+V((0,0,8.8)),B+u*4+V((0,0,8.8))],.16,'#1C1D2A',4); marca('TirolesaA',i,M.Translation(A)); marca('TirolesaB',i,M.Translation(B))
tirolesa('1',(-84,-32,ZA),(-96,-106,0)); tirolesa('2',(84,-32,ZA),(96,-106,0)); tirolesa('3',(-96,90,ZA),(-146,100,0)); tirolesa('4',(96,90,ZA),(146,100,0))
# ============================================================ puertas y palancas
ps=mod('PuertaSello'); ps.box((0,0,4.8),(8.8,.8,9.6),'#7C8894',0); [ps.box((-3.7+k*1.48,0,y),(.85,.9,1.1),P['amar'] if k%2 else P['negro'],0) for k in range(6) for y in(1,8.6)]; ps.box((0,0,4.8),(3.4,.94,3.4),P['negro'],0); [ps.box((0,0,4.8),c,P['rojo'],0) for c in((2.6,1,.8),(.8,1,2.6))]
def sello(x,y,z,rz,lado=1): T=tr(x,y,z,rz); d=T.to_3x3()@V((9.2*lado,0,0)); puerta('PuertaSello','Evento',T,(0,0,4.8),(8.8,.8,9.6),tuple(d),1.2)
sello(50,-18,0,pi/2); sello(0,Y1,0,0); sello(0,36,0,0); sello(50,-18,Z2,pi/2); sello(0,20,Z2,pi/2); sello(0,92,Z2,pi/2)
pc=mod('Cortina'); [pc.box((0,0,.65+k*1.3),(12,.6,1.22),'#9296A8' if k%2 else '#7C8092',0) for k in range(8)]; pc.box((0,0,1),(5,.8,.5),P['amar'],0)
for g,x,y in(('A',62,Y1),('B',-62,Y1),('C',75,Y0)): puerta('Cortina',g,tr(x,y),(0,0,5.2),(12,.7,10.4),(0,0,10.6),1.4)
pl=mueble('Palanca',((0,0,1.5),(3,2.4,3))); pl.box((0,0,1.4),(3,2.4,2.8),P['marco'],.3); pl.box((0,-.1,2.9),(2.2,1.8,.4),P['amar'],.1); pl.cyl((.5,0,4.4),.28,3.4,'#A9ADBF',8,rot=(0,.35,0)); pl.ball((1.1,0,6.1),.85,'#D8573F',2)
def palanca(g,x,y,z=0,rz=0): T=tr(x,y,z,rz); I.append(('Palanca',T)); marca('Palanca',g,T,(0,0,3))
palanca('A',52,105.6); palanca('A',96,-33,ZA); palanca('B',-42.4,105.8); palanca('B',-96,-33,ZA); palanca('C',88,-33.6); palanca('C',31,-99,0,.2)
# ============================================================ afuera
q=mueble('Ambulancia',((0,-.7,4),(7,16.6,8))); T=E(1.15); COL['Ambulancia']=[('box',(0,-.8,4.6),(8,19,9.2),0)]
q.box((0,1.5,4.6),(7,12,6.4),BL,.4,m=T); q.box((0,-6.6,3.6),(6.6,5,4.4),BL,.5,m=T); q.box((0,-7.7,5),(5.8,2.6,2),P['vid'],.2,(.35,0,0),m=T); q.box((0,0,1.4),(6.6,17,.8),P['negro'],0,m=T); q.box((0,1.5,3.6),(7.1,12.05,1),'#C2483C',0,m=T); [q.cyl((s*3.2,y,1.3),1.3,.9,'#1A1F27',12,rot=(0,pi/2,0),m=T) for s in(-1,1) for y in(-5.8,4.6)]; [q.box((s*3.56,2,5.6),c,'#3568A8',0,m=T) for s in(-1,1) for c in((.08,2.4,.8),(.08,.8,2.4))]
def ambulancia(x,y,rz,on=True):
    pon('Ambulancia',x,y,0,rz); X=tr(x,y,0,rz)@E(1.15)
    for G_,s in((ROJ,-1),(FRI,1)): (G_ if on else fx.m).box((s*1.6,-2.6,8.1),(1.8,1.2,.8),'#FFFFFF' if on else '#5A4A50',.1,m=X)
ambulancia(33,-58,.25); ambulancia(75,-54,0); ambulancia(-34,-88,2.2,False); ambulancia(140,30,1.5,False)
q=mueble('Carpa',((-7.8,0,4),(.8,16,8)),((7.8,0,4),(.8,16,8)),((0,0,10.4),(16.4,16.4,2))); 
for s in(-1,1): [q.box((s*7.8,y,4),(.5,.5,8),P['metal2'],0) for y in(-7.6,0,7.6)]; q.box((s*7.72,0,4),(.28,15.5,8),'#C9D3D6',0); q.box((s*7.72,0,3),(.5,15.8,1),'#3568A8',0); q.box((s*4,0,9.9),(8.8,16.4,.4),'#DCE4E6',0,(0,s*.42,0))
[q.ext([(-8,0),(8,0),(0,3.6)],.3,'#C9D3D6',M.Translation((0,y,8))@FR) for y in(-7.75,8.0)]
pp(0,('Carpa',-70,-70,.1),('Carpa',-46,-66,-.15),('Carpa',30,-94,.2)); [cruz(FRI if x<-60 else ROJ,tr(x,y,9.6,r),2.4) for x,y,r in((-70-.8,-78.3,.1),(-46-1.2,-74.3,-.15))]; pp(0,('Camilla',-68.2,-68,pi/2),('Cajas',-74,-65,0),('Mesa',-46,-66,1.4),('Cajas',33,-90,.2)); marca('Luz','',tr(-58,-68,8))
ex=Zona('Afuera',M()); m=ex.m
q=mueble('Valla',((0,0,1.9),(8,1.4,3.8))); [q.box((-3+k*2,0,3),(1.96,.4,1.2),P['amar'] if k%2 else P['negro'],0) for k in range(4)]; [q.box((-3+k*2,0,1.4),(1.96,.4,.9),'#D9E1E4' if k%2 else P['rojo'],0) for k in range(4)]; [q.box((s*3.4,0,1.8),(.4,1.8,3.6),P['metal2'],0) for s in(-1,1)]
for x,y,r in((-18,-104,.1),(16,-106,-.1),(-9,-108,.2),(56,-84,1.2),(-92,-60,1.5),(-100,-90,.5),(10,-72,.2),(-14,-70,-.3),(112,-60,.1),(-60,-96,.2),(80,-88,-.2)): pon('Valla',x,y,0,r)
# planta de luz, tanque y contenedores, atrás
ex.box((0,150,5),(30,16,10),'#6E7C92',.2,True); m.box((0,150,10.4),(32,18,1),P['marco'],0); [m.box((-9+k*6,141.9,5),(4,.3,6),P['marco'],0) for k in range(4)]; [ex.cyl((s*10,150,13),1.2,5,P['metal2'],10) for s in(-1,1)]; texto(ROJ,'POWER PLANT',2.2,.25,'#FFFFFF',tr(0,141.6,9)@FR); marca('Luz','',tr(0,136,8))
ex.cyl((-44,150,7),6,14,'#A9B5BC',16,True); m.ball((-44,150,14),6,'#A9B5BC',2,(1,1,.4)); m.toro((-44,150,5),6.1,.25,P['rojo'],20,4)
def contenedor(x,y,rz,c): T=tr(x,y,0,rz); m.box((0,0,3),(11,5.4,5),c,.15,m=T); m.box((0,0,5.8),(11.4,5.8,.6),P['negro'],.1,(.05,0,0),m=T); [m.box((-4+k*2,-2.8,3),(.4,.3,4.4),esc(hx(c),.8),0,m=T) for k in range(5)]; ex.sol('box',(x,y,3),(11,5.4,6),rz)
contenedor(48,122,.1,'#4C6B58'); contenedor(66,124,-.2,'#4C5E7A'); contenedor(-84,120,.2,'#7A5648'); contenedor(108,112,1.4,'#4C6B58')
gris=lambda c:mix(c,(sum(c)/3*.9,)*3,.45); TAM={}
for n,f,l_ in(('Auto','car_hatchback',15),('Camioneta','car_stationwagon',16.5),('Sedan','car_sedan',16)): TAM[n]=kay(n,f,l_,gris); s=TAM[n]; COL[n]=[('box',(0,0,s.z/2),tuple(s),0)]
for n,x,y,r in(('Auto',120,-88,pi/2),('Sedan',121,-72,-pi/2),('Camioneta',122,-40,1.5),('Sedan',122,-24,-1.6),('Auto',146,-88,1.6),('Camioneta',147,-56,-1.5),('Auto',146,-8,1.5),('Sedan',122,120,.4),('Camioneta',-110,-84,.9),('Auto',28,-115,.4),('Sedan',-60,132,1.4),('Auto',84,146,1.9)): pon(n,x,y,0,r)
q=mueble('Farol'); COL['Farol']=[('cyl',(0,0,8),(1.1,1.1,16),0)]; q.cyl((0,0,.6),.9,1.2,P['marco'],8); q.cyl((0,0,8),.34,16,P['marco'],8); q.box((0,-1.7,16),(.4,3.8,.4),P['marco'],0); q.box((0,-3.6,15.8),(1.6,3,.5),P['marco'],0)
for x,y,rz,on in((-22,-60,0,1),(54,-66,pi/2,1),(-120,-50,pi/2,1),(-84,-100,0,1),(10,-96,-pi/2,1),(112,-100,0,1),(132,-30,pi,1),(-134,10,pi/2,1),(-118,96,pi/2,1),(132,56,pi,0),(118,140,0,1),(-90,146,0,0),(-24,132,0,1),(150,66,pi/2,0)):
    T=tr(x,y,0,rz); I.append(('Farol',T)); on and FOC.box((0,-3.6,15.5),(1.2,2.4,.15),'#FFFFFF',0,m=T); on and marca('Luz','',T,(0,-4,12))
for i,(x,y,s) in enumerate(((-122,-30,1),(-146,-60,1.1),(-120,26,.9),(-148,40,1.2),(-124,110,1),(-150,136,1.1),(-108,140,.9),(-146,-110,1),(-60,-112,.9),(60,-114,.9),(150,130,1),(-134,-96,.8),(-70,112.6,.6))): pon('Arbol%d'%(i%2),x,y,0,i*1.7,s)
# ============================================================ orilla: barda, bosque y ciudad a lo lejos
X_,Ya,Yb=160,-126,168; bd=Zona('Barda'); m=bd.m      # tramo de 49 studs
for k in range(3): x=(k-1)*16.4; m.box((x,0,4),(16.4,1,8),esc(hx('#5A6478'),.95+.05*k),0); m.box((x-8,0,4.6),(1.4,1.6,9.2),'#6E7990',0)
m.box((0,0,8.2),(49.2,1.5,.6),'#6E7990',0); [m.box((0,0,z_),(49.2,.1,.1),P['metal2'],0) for z_ in(9.4,10.4,11.4)]; COL['Barda']=[]
for i in range(6): I.append(('Barda',tr(-136+i*54.4,Yb)))
for s in(-1,1): [I.append(('Barda',tr(s*(35+i*49.2),Ya))) for i in range(3)]; [I.append(('Barda',tr(s*X_,Ya+24.6+i*49,0,pi/2))) for i in range(6)]
ex.m.box((0,Ya,6),(17,.5,1),P['rojo'],0); [ex.m.box((s*9.4,Ya,5),(2.4,2.4,10),'#6E7990',.1) for s in(-1,1)]; [ex.m.box((-7+k*2.8,Ya,3),(.4,.4,6),P['marco'],0) for k in range(6)]
COL['Terreno']+=[('box',(0,Ya,30),(340,3,60),0),('box',(0,Yb,30),(340,3,60),0)]+[('box',(s*X_,21,30),(3,310,60),0) for s in(-1,1)]
le=mod('LejosBosque'); I.append(('LejosBosque',M()))
for i in range(150):
    a=2*pi*i/150+R.uniform(-.02,.02); r=(186+R.random()*70)/max(abs(cos(a)),abs(sin(a)))**.8; h=R.uniform(22,44); c=mix(hx('#2E3850'),hx('#46557A'),min(1,(r-180)/140)); [le.cyl((r*cos(a),21+r*sin(a),h*(.32+.24*k)),h*(.24-.06*k),h*.42,c,6,r2=.1,smooth=False) for k in range(3)]
for i in range(26): a=2*pi*i/26; r=R.uniform(300,350); h=R.uniform(40,110); le.box((r*cos(a),21+r*sin(a),h/2),(R.uniform(26,44),R.uniform(26,44),h),esc(hx('#3C4868'),R.uniform(.85,1.1)),0,(0,0,a))
le.anillo((0,21,-1),168,410,.3,'#3F5048',n=40)
# ============================================================ salidas y potenciadores
for x,y,z in((-138,-70,0),(138,-104,0),(0,-86,0),(-136,16,0),(136,8,0),(-104,154,0),(104,154,0),(20,128,0),(-14,-22,0),(-75,-29,0),(82,64,0),(-88,90,0),(0,54,0),(0,-8,Z2),(-70,46,Z2),(68,64,Z2)): marca('Spawn','',tr(x,y,z))
for x,y,z in((36,24,0),(-80,66,0),(0,90,0),(0,48,0),(80,-14,Z2),(-30,20,Z2),(30,100,Z2),(0,84,ZA)): marca('Buff','',tr(x,y,z))
LUZ.update(alcance=28,brillo=.8,color=[238,240,222])
# ============================================================ pocas piezas para el teléfono: lo que no se repite mucho se funde en un modelo por zona
def fundir(destino,*nombres):
    if REVISAR: return      # para saber qué se encima con qué
    if destino not in Ms: Zona(destino,M())
    for n in nombres:
        for q,T in [x for x in I if x[0]==n]:
            copia(Ms[destino],Ms[n],T); k=T.to_scale().x; COL[destino]+=[(f,tuple(T@V(c)),tuple(v*k for v in t),giro(T)+rz) for f,c,t,rz in COL.get(n,[])]
        I[:]=[x for x in I if x[0]!=n]; Ms.pop(n); COL.pop(n,0)
fundir('Interior1','Recepcion','Cuartos','Laboratorio','Lavanderia','RayosX','Cocina','Quirofano','Mesa','Lavadora'); fundir('Interior2','Centro2','Pediatria','Libros')
fundir('Barandales','Barandal','Emergencia'); fundir('Azotea','PosteTirolesa','Cables','Extractor','Helicoptero','Clima'); fundir('Afuera','Jardin','Patio','Banca','Carpa','Valla')
# ============================================================ todo se recorre para que el centro del mapa quede en (0, 0)
D=M.Translation((0,DY,0)); I[:]=[(n,D@mt) for n,mt in I]; MARCAS[:]=[(t,d,D@mt) for t,d,mt in MARCAS]
for d in PUERTAS: d['centro'][1]+=DY
def ft(n,a,b,le): return (n,(a[0],a[1]+DY,a[2]),(b[0],b[1]+DY,b[2]),le)
terminar('hospital',[ft(*q) for q in(('aerea',(-210,-230,190),(0,30,0),32),('frente',(-40,-112,18),(6,-30,16),24),('recep',(-4,-33,9),(6,10,6),20),('pasillo',(-46,7,8),(40,8,6),24),('lab',(20,17,9),(38,34,5),20),('patio',(-40,40,20),(20,70,10),20),('elevador',(-22,84,8),(4,70,6),20),('arriba',(40,-33,25),(-20,0,20),20),('ped',(-4,88,25),(-50,104,19),20),('azotea',(80,95,58),(-10,0,32),26),('atras',(120,160,40),(0,100,10),24),('escalera',(-52,18,9),(-90,28,8),20),('planta',(0,21,470),(0,22,0),34))])
