import sys,os,json,time; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from kit import *; import mesh
t0=time.time(); bpy.ops.wm.read_factory_settings(use_empty=True); R=random.Random(7)
P=dict(crema='#EED9B4',arena='#E3C594',coral='#F0866A',borde='#FFF4DC',pasto='#6FCF4B',pasto2='#5DBE42',tierra='#8A5A3C',tierra2='#6E4530',blanco='#FFF8EC',cielo='#7FD0FF',vid='#5BB9EA',vid2='#BFEBFF',marino='#35406E',asf='#7C8198',asf2='#4A4F6B',zom='#82DB55',zom2='#5FB83F',una='#F5EFC4',mor='#7B4FD8',mor2='#5D37B0',amar='#FFC93C',rojo='#FF5D5D',teal='#25C2B0',madera='#C98A54',madera2='#A86C3E',gris='#A9AFC6',gris2='#7F86A3',limo='#B4FF3C')
Ms={}; I=[]
COL={}      # piezas invisibles que chocan, por modelo: (forma, centro, tamaño, giro)
MARCAS=[]   # puntos con función: (tipo, dato, matriz)
os.chdir(os.path.join(RAIZ,'build/plaza'))
def mod(n): Ms[n]=Mod(n); return Ms[n]
def pon(n,x=0,y=0,z=0,rz=0,s=1): I.append((n,M.Translation((x,y,z))@M.Rotation(rz,4,'Z')@M.Scale(s,4)))
luz=lambda k=.12:(lambda f,c:V([max(0,min(1,x*(1+k*f.normal.z+ (R.random()-.5)*.02))) for x in c]))
HX,HY=0,46      # centro del hoyo de la mano
A_TIENDA,A_PORT=math.radians(153),[math.radians(a) for a in(50,30,10)]
# ---- suelo
g=mod('Suelo')
g.cyl((0,0,-.9),62.5,1.0,'#C9AE82',96,smooth=False)
r=6.0; k=0
g.cyl((0,0,-.2),5.8,.6,P['coral'],40,bev=.15,smooth=False); 
while r<61:
    h=5.6 if k%3 else 3.4; n=max(8,int(2*math.pi*r/7.5)); off=R.random()
    for i in range(n):
        a0=(i+off)*2*math.pi/n; a1=(i+1+off)*2*math.pi/n; am=(a0+a1)/2; rm=r+h/2; x,y=rm*math.cos(am),rm*math.sin(am)
        if math.hypot(x-HX,y-HY)<14.5: continue
        c=hx(P['coral']) if k%3==0 else mix(hx(P['crema']),hx(P['arena']),R.random()*.8); c=esc(c,.96+R.random()*.07)
        g.anillo((0,0,-.4),r+.09,r+h-.09,.5+R.random()*.07,c,a0+.09/r,a1-.09/r,3)
    r+=h; k+=1
# jardineras y calle
hue=[A_TIENDA]+A_PORT
def libre(a): return all(abs((a-h+math.pi)%(2*math.pi)-math.pi)>.2+(.1 if h==A_TIENDA else 0) for h in hue) and abs((a-math.pi/2+math.pi)%(2*math.pi)-math.pi)>.0
N=90; run=[]
def gap(a): 
    a%=2*math.pi
    if any(abs((a-math.radians(d)+math.pi)%(2*math.pi)-math.pi)<math.radians(4.5) for d in(118,72,0-20,205,250,290)): return False
    return abs((a-A_TIENDA+math.pi)%(2*math.pi)-math.pi)>math.radians(20) and not(math.radians(-6)<a<math.radians(62) or a>math.radians(354))
JA=[]
i=0
while i<N:
    if gap(2*math.pi*i/N):
        j=i
        while j<N and gap(2*math.pi*j/N): j+=1
        JA.append((2*math.pi*(i-.4)/N,2*math.pi*(j-.6)/N)); i=j
    else: i+=1
s=mod('Jardin')
s.anillo((0,0,-1),62.5,76,.75,P['arena'],n=96)
for a,b in JA:
    n=max(4,int((b-a)*24)); s.anillo((0,0,-.3),63.5,74.5,1.3,P['borde'],a,b,n); s.anillo((0,0,.4),64.4,73.6,.95,P['pasto'],a+.012,b-.012,n,fn=lambda f,c:c*(1+(R.random()-.5)*.08))
c=mod('Calle')
c.anillo((0,0,-1.6),76,97,1.0,P['asf'],n=96); 
c.anillo((0,0,-1.2),75.6,77,1.1,P['borde'],n=96); c.anillo((0,0,-1.2),96,97.4,1.1,P['borde'],n=96)
for i in range(0,72,2): c.anillo((0,0,-.62),86.1,86.9,.06,P['amar'],2*math.pi*i/72,2*math.pi*(i+1)/72,3)
for d in(118,72):
    for q in range(-4,5):
        a=math.radians(d)+q*.028; c.anillo((0,0,-.62),78,95,.12,P['blanco'],a-.009,a+.009,1)
c.anillo((0,0,-1.2),97.4,112,1.0,'#E3D6C4',n=96)
for i in range(96): c.anillo((0,0,-.22),97.6,111,.05,esc(hx('#EADFCF'),.95+R.random()*.08),2*math.pi*i/96+.003,2*math.pi*(i+1)/96-.003,1)
c.anillo((0,0,-2),112,300,1.2,P['pasto2'],n=64)
# ---- mano
def capsulas(L,vox,suav):
    b=bmesh.new()
    for p,q,r1,r2 in L:
        p,q=V(p),V(q); d=q-p; n=max(2,int(d.length/(min(r1,r2)*.35))+1)
        for i in range(n+1):
            t=i/n; tmp=bmesh.new(); bmesh.ops.create_icosphere(tmp,subdivisions=2,radius=r1+(r2-r1)*t); me=bpy.data.meshes.new('q'); tmp.transform(M.Translation(p+d*t)); tmp.to_mesh(me); tmp.free(); b.from_mesh(me); bpy.data.meshes.remove(me)
    me=bpy.data.meshes.new('h'); b.to_mesh(me); b.free(); o=bpy.data.objects.new('h',me); bpy.context.collection.objects.link(o)
    m=o.modifiers.new('r','REMESH'); m.mode='VOXEL'; m.voxel_size=vox; m=o.modifiers.new('s','SMOOTH'); m.factor=.5; m.iterations=suav; m=o.modifiers.new('d','DECIMATE'); m.ratio=.42
    d=bpy.context.evaluated_depsgraph_get(); me=bpy.data.meshes.new_from_object(o.evaluated_get(d)); b=bmesh.new(); b.from_mesh(me); bpy.data.objects.remove(o); return b
L=[((2,6,-6),(1,5,14),8.6,7.2),((1,5,14),(0,5,24),7.2,6.6),((0,5,24),(0,5,31),6.8,7.4)]
for x in(-7.5,-2.6,2.6,7.5): L+=[((x*.55,5,28),(x*1.1,5,45),5.2,4.2)]
F=[(-12.2,58,2.75,51.6),(-4.3,60.5,3.0,50.8),(4.0,60.8,3.0,50.8),(12,58.3,2.75,52)]
for x,top,rr_,fin in F: L+=[((x*.75,5,44),(x,5.4,top-1),4.0,rr_+.35),((x,5.4,top-1),(x*1.02,-1.6,top+.6),rr_+.45,rr_+.3),((x*1.02,-1.6,top+.6),(x*1.04,-5.6,top-3.4),rr_+.4,rr_+.1),((x*1.04,-5.6,top-3.4),(x*1.05,-5.4,fin+2),rr_+.1,rr_-.25)]
L+=[((-4,4,29),(-18,3,25.5),4.8,3.9),((-18,3,25.5),(-28,-3,24.5),3.9,3.4),((-28,-3,24.5),(-29,-6,31),3.5,2.9)]
TIL=M.Translation((HX,HY,0))@M.Rotation(math.radians(-3.5),4,'Y')
def piel(f,c):
    p=f.calc_center_median(); n=.5+.5*noise.noise(p*.13); k=mix(hx(P['zom2']),hx(P['zom']),min(1,.25+p.z/45+.35*n)); 
    if noise.noise(p*.22+V((9,3,1)))>.42: k=mix(k,hx('#4C9E3C'),.75)
    return V(k)
from mathutils import noise
h=mod('Mano'); h.add(capsulas(L,.75,9),TIL,P['zom'],True,fn=piel)
for x,top,rr_,fin in F: h.ball((x*1.05,-8.0,fin+2.6),1.75,P['una'],2,(1,.55,1.35),m=TIL)
h.ball((-28.9,-8.6,31.5),1.9,P['una'],2,(1,.5,1.3),m=TIL)
for x,top,rr_,fin in F[1:3:1]:       # costuras
    for q in(-1.3,0,1.3): h.box((x*1.03+q,-3.4,top+2.6),(.4,1.6,.45),'#2F5A2C',.08,(.5,0,0),m=TIL)
for q in range(5): h.box((-4+q*2,-1.9+abs(q-2)*.35,20+q*.5),(.55,.8,2.6),'#2F5A2C',.1,(0,.1,0),m=TIL)
h.tubo([(-5.6,-1.2,19.6),(-2,-2.2,20.2),(2,-2.2,21),(5.4,-1,21.8)],.32,'#2F5A2C',6,TIL)
# manga rota
def manga():
    b=bmesh.new(); n=36; rows=[]
    for z,rr,j in((-3,11.2,0),(4,10.8,0),(9,10.6,0),(13,11.6,1)):
        rows.append([b.verts.new(((rr+.5*math.sin(i*2.1))*math.cos(2*math.pi*i/n)+1.2,(rr+.5*math.sin(i*2.1))*math.sin(2*math.pi*i/n)+5.3,z+(j*(2.6 if i%3==0 else -.8 if i%3==1 else 1)))) for i in range(n)])
    inn=[b.verts.new((v.co.x*.93,(v.co.y-5.3)*.93+5.3,v.co.z-.3)) for v in rows[-1]]; rows.append(inn); rows.append([b.verts.new((v.co.x*.96,(v.co.y-5.3)*.96+5.3,3)) for v in inn])
    for a,c_ in zip(rows,rows[1:]):
        for i in range(n): b.faces.new((a[i],a[(i+1)%n],c_[(i+1)%n],c_[i]))
    return b
h.add(manga(),TIL,P['mor'],False,fn=lambda f,c:V(esc(tuple(c),.86+.16*((int(math.degrees(math.atan2(f.calc_center_median().y-HY-5,f.calc_center_median().x-HX))+360)//30)%2))))
# letrero
l=mod('Letrero'); W,HH=72,31; z0=42
l.box((0,-3,z0),(W,2.6,HH),P['marino'],.9,seg=2,m=TIL); l.box((0,-4.2,z0),(W-3,1.2,HH-3),'#46549A',.5,m=TIL)
for sx in(-1,1):
    for sz in(-1,1): l.cyl((sx*(W/2-2.6),-5,z0+sz*(HH/2-2.6)),.8,.8,P['amar'],12,rot=(math.pi/2,0,0),bev=.15,m=TIL)
fr=lambda x,z,rot=0:TIL@M.Translation((x,-6,z))@M.Rotation(rot,4,'Y')@M.Rotation(math.pi/2,4,'X')
l.texto('ATRAPA AL',9.2,1.6,P['blanco'],fr(1.5,z0+1.6),.12,borde='#1C2347'); l.texto('HUMANO',14.6,2.0,'#FFD53D',fr(2.5,z0-8.2),.16,borde='#1C2347')
foc=mod('Focos')
for i in range(17):
    for sz in(-1,1): 
        x=-W/2+2+i*(W-4)/16
        if sz>0 and abs(x)<17 : continue
        if sz<0 and -33.5<x<-20: continue
        foc.ball((x,-4.6,z0+sz*(HH/2-.7)),.62,'#FFE98A',1,m=TIL)
# hoyo
e=mod('Hoyo'); ESTORBA=[(60.2*math.cos(math.radians(d)),60.2*math.sin(math.radians(d)),2.9) for d in(122.5,113.5,76.5,67.5)]+[(57.5*math.cos(math.radians(64)),57.5*math.sin(math.radians(64)),3.6)]
def cabe(pieza,x,y,r_,*q,**k): math.hypot(x,y)+r_<62.6 and all(math.hypot(x-u,y-v)>r_+w for u,v,w in ESTORBA) and pieza(*q,**k)      # sin tapar jardineras, faroles ni la banca
for i in range(26):
    a=2*math.pi*i/26+R.random()*.1; rr=11.5+R.random()*2.5; cabe(e.ball,HX+1+rr*math.cos(a),HY+4+rr*math.sin(a)*.95,2.3,(HX+1+rr*math.cos(a),HY+4+rr*math.sin(a)*.95,-.2+R.random()*.8),2.4+R.random()*1.4,mix(hx(P['tierra']),hx(P['tierra2']),R.random()),1,(1,1,.75),.5,rot=(R.random()*3,0,a),smooth=False,fn=luz())
for i in range(15):
    a=2*math.pi*i/15+.1; rr=14.6; cabe(e.box,HX+1+rr*math.cos(a),HY+3+rr*math.sin(a),2.4,(HX+1+rr*math.cos(a),HY+3+rr*math.sin(a),1.3+R.random()*.8),(5.2+R.random()*1.5,4.4,.8),mix(hx(P['crema']),hx(P['arena']),R.random()),.16,(R.uniform(-.2,.2),-R.uniform(.45,.8),0),m=M.Translation((HX+1+rr*math.cos(a),HY+3+rr*math.sin(a),0))@M.Rotation(a,4,'Z')@M.Translation((-(HX+1+rr*math.cos(a)),-(HY+3+rr*math.sin(a)),0)))
for i in range(22):
    a=R.uniform(0,6.28); rr=R.uniform(17,25); cabe(e.ball,HX+rr*math.cos(a),HY+rr*math.sin(a),0.8,(HX+rr*math.cos(a),HY+rr*math.sin(a),.3),R.uniform(.35,1.1),R.choice([P['tierra'],P['arena'],P['gris']]),1,ruido=.5,smooth=False)
e.cyl((HX+1,HY+4,.2),11.5,.3,'#3A2620',28,smooth=False)
bb=mod('Baba')
for x,y,rr in((-17,20,3.4),(12,17,2.6),(24,27,3),(-33,30,2.8),(4,12,1.7),(-24,14,1.5)):
    pts=[]
    for q in range(26): a=q*2*math.pi/26; k=rr*(1+.22*math.sin(3*a+x)+.13*math.sin(5*a+y)); pts.append((k*math.cos(a),k*math.sin(a)))
    bb.ext(pts,.3,'#8BE63C',M.Translation((HX+x,HY-46+y+16,.12)),bev=.12); bb.ball((HX+x+rr*.3,HY-30+y,.4),rr*.28,'#B6FF6A',2,(1,1,.5)); bb.ball((HX+x-rr*.35,HY-30+y+rr*.2,.4),rr*.17,'#B6FF6A',2,(1,1,.5))
gr=mod('Grietas')
for i in range(9):
    a=math.radians(200+i*17.5+R.uniform(-4,4)); p=V((HX+14*math.cos(a),HY+3+14*math.sin(a))); w=.75; pts=[]
    for q in range(5):
        a2=a+R.uniform(-.5,.5); n=p+V((math.cos(a2),math.sin(a2)))*R.uniform(2.4,4); pp=V((-math.sin(a2),math.cos(a2))); w2=w*.68
        gr.ext([tuple(p-pp*w),tuple(n-pp*w2),tuple(n+pp*w2),tuple(p+pp*w)],.12,P['limo'],M.Translation((0,0,.16))); p,w=n,w2
# ---- edificios
def ventana(m,x,z,w,h,marco,T,flor=False,arco=False):
    m.box((x,-.1,z),(w+.9,.7,h+.9),marco,.12,m=T); m.box((x,-.38,z),(w,.3,h),P['vid'],0,m=T,fn=lambda f,c:V(mix(tuple(c),hx(P['vid2']),max(0,min(1,.25)))))
    m.ext([(-w*.42,-h*.45),(-w*.12,-h*.45),(w*.3,h*.45),(0,h*.45)],.05,P['vid2'],T@M.Translation((x,-.57,z))@M.Rotation(math.pi/2,4,'X'))
    m.box((x,-.55,z),(.28,.2,h),marco,0,m=T); m.box((x,-.55,z+h*.12),(w,.2,.28),marco,0,m=T); m.box((x,-.7,z-h/2-.55),(w+1.5,1.4,.45),P['blanco'],.1,m=T)
    if flor:
        m.box((x,-1.3,z-h/2+.1),(w+.5,1.1,.95),P['madera'],.1,m=T)
        for q in range(5): m.ball((x-w/2+.3+q*(w-.6)/4,-1.35,z-h/2+.9),.55,P['pasto2'],1,m=T); m.ball((x-w/2+.3+q*(w-.6)/4,-1.7,z-h/2+1.25),.3,R.choice([P['rojo'],P['amar'],'#FF8AD0',P['blanco']]),1,m=T)
def toldo(m,x,z,w,c1,c2,T,pr=4.2):
    n=int(w/1.7); d=w/n
    for i in range(n):
        c=c1 if i%2 else c2; xx=x-w/2+d*(i+.5); m.box((xx,-pr/2-.2,z),(d,pr*1.12,.3),c,0,(.45,0,0),m=T); m.cyl((xx,-pr-.15,z-1.35),d/2,.28,c,14,rot=(math.pi/2,0,0),smooth=False,m=T); m.box((xx,-pr-.15,z-1.0),(d,.28,.7),c,0,m=T)
def edificio(m,T,w,pisos,col,marco,techo,tol,letr=None,flor=True,rem='cornisa',D=24):
    H=12; PH=11; tot=H+pisos*PH
    gra=lambda f,c:V(esc(tuple(c),.97+.08*min(1,max(0,(f.calc_center_median().z)/60))))
    m.box((0,D/2,H/2),(w,D,H),esc(hx(col),.9),.25,m=T,fn=gra)
    for p in range(pisos): m.box((0,D/2,H+PH*(p+.5)),(w,D,PH),col,.2,m=T,fn=gra); m.box((0,D/2,H+PH*p),(w+.06,D+1,.9),marco,0,m=T)
    # local de abajo
    m.box((0,-.25,1),(w-1,.8,2),P['marino'],.15,m=T); n=2
    m.box((0,-.3,5),(5,.9,9.6),marco,.2,m=T); m.box((0,-.6,4.7),(3.9,.6,8.6),techo,.15,m=T); m.box((0,-.95,6.2),(2.6,.3,4),P['vid2'],.05,m=T); m.ball((1.3,-1.1,4),.32,P['amar'],1,m=T)
    for sx in(-1,1):
        ww=(w-9)/2; m.box((sx*(2.5+.8+ww/2),-.2,5.6),(ww,.7,6.8),marco,.15,m=T); m.box((sx*(3.3+ww/2),-.5,5.6),(ww-1,.3,5.8),P['vid'],0,m=T); m.ext([(-ww*.3,-2.7),(-ww*.1,-2.7),(ww*.25,2.7),(ww*.0,2.7)],.05,P['vid2'],T@M.Translation((sx*(3.3+ww/2),-.71,5.6))@M.Rotation(math.pi/2,4,'X'))
    toldo(m,0,11.2,w-1.5,*tol,T)
    if letr: m.box((0,-.6,14.4),(len(letr)*2.1+3,1,3.4),P['marino'],.3,m=T); m.texto(letr,2.9,.5,P['blanco'],T@M.Translation((0,-1.3,14.4))@M.Rotation(math.pi/2,4,'X'))
    nv=3 if w>27 else 2
    for p in range(pisos):
        for i in range(nv):
            if p==0 and letr and abs(i-(nv-1)/2)<.6: 
                pass
            ventana(m,(i-(nv-1)/2)*(w-4)/nv,H+PH*p+(6.4 if p or not letr else 7.4),4.4 if nv==3 else 5.6,5.4 if p or not letr else 4.2,marco,T,flor and (i+p)%2==0)
    if rem=='cornisa':
        m.box((0,D/2,tot+.6),(w+.06,D+2.4,1.4),marco,0,m=T); m.box((0,D/2,tot+1.9),(w-.6,D+.8,1.6),techo,.3,m=T)
        for i in range(int(w/3)): m.box((-w/2+1.5+i*3,-.9,tot-.7),(1,1.2,1.3),marco,.15,m=T)
    else:
        b=bmesh.new(); a=[b.verts.new(q) for q in((-w/2-.03,-1.4,tot),(w/2+.03,-1.4,tot),(w/2+.03,D+1.4,tot),(-w/2-.03,D+1.4,tot),(-w/2-.03,D/2,tot+11),(w/2+.03,D/2,tot+11))]
        for q in((0,1,5,4),(2,3,4,5),(0,4,3),(1,2,5),(3,2,1,0)): b.faces.new([a[i] for i in q])
        m.add(b,T,techo)
        for q in range(6): m.box((0,-1.2+q*2.05,tot+.4+q*1.72),(w+.12,2.3,.45),esc(hx(techo),1.0+.09*(q%2)),.1,(.7,0,0),m=T)
        m.box((w*.25,D*.3,tot+9),(3,3,8),P['coral'],.2,m=T); m.box((w*.25,D*.3,tot+13),(3.8,3.8,1),marco,.2,m=T)
    return tot
ed=[(134,28,3,'#5FDCCB',P['blanco'],P['marino'],(P['blanco'],P['teal']),'PIZZA','cornisa'),(117.5,27,2,'#FFCB66',P['blanco'],'#E8604F',(P['rojo'],P['blanco']),None,'teja'),(101.5,29,4,'#FF9C88',P['blanco'],P['marino'],(P['amar'],P['blanco']),'CAFE','cornisa'),
    (84,30,3,'#BBA4FF',P['blanco'],'#5B3FB0',(P['mor'],P['blanco']),None,'cornisa'),(67,28,2,'#7CCBFF',P['blanco'],'#3567B8',(P['cielo'],P['blanco']),'CINEMA','teja'),(50,29,4,'#FFDE80',P['blanco'],P['marino'],(P['coral'],P['blanco']),None,'cornisa'),(33,28,3,'#FFB3D3',P['blanco'],'#B8447A',('#FF6FA8',P['blanco']),'FLOWERS','cornisa'),(150,28,4,'#A9E383',P['blanco'],'#35714A',(P['pasto2'],P['blanco']),None,'cornisa'),(166,28,2,'#FFA08A',P['blanco'],P['marino'],(P['rojo'],P['blanco']),None,'teja'),(16,28,4,'#5FDCCB',P['blanco'],P['marino'],(P['teal'],P['blanco']),None,'cornisa')]
for i,(d,w,p,co,ma,te,to,le,re) in enumerate(ed):
    a=math.radians(d); n='Edificio%d'%i; m=mod(n); tot=edificio(m,M(),w,p,co,ma,te,to,le,rem=re)
    if re=='cornisa':
        if i%3==0:
            m.cyl((5,12,tot+9),4,7,P['madera'],18,bev=.2); m.cyl((5,12,tot+14.2),4.6,3.6,P['rojo'],18,r2=.3)
            for q in range(4): m.cyl((5+2.8*math.cos(q*1.57+.78),12+2.8*math.sin(q*1.57+.78),tot+4),.3,5,P['marino'],6)
            for zz in(7,11): m.toro((5,12,tot+zz),4.05,.2,P['marino'],24,6)
        else: m.box((-5,12,tot+4),(6,5,3.6),P['gris'],.3); m.cyl((-5,12,tot+6),1.9,.5,P['gris2'],16); m.box((6,14,tot+4.5),(5,6,5),P['blanco'],.3)
    pon(n,104*math.cos(a),104*math.sin(a),-.2,a-math.pi/2)
for q,e_ in enumerate((3,6,8,2,4,9,1,5,7,0,3,6)):
    a=math.radians(166+16.15*(q+1)); pon('Edificio%d'%e_,104*math.cos(a),104*math.sin(a),-.2,a-math.pi/2)
sk=mod('Lejos')
for i in range(120):
    a=2*math.pi*i/120+R.random()*.04; rr=R.uniform(185,250); hh=R.uniform(45,115)*(.75 if i%4 else 1.15); c=mix(hx('#8CC6EE'),hx('#B9E0F7'),(rr-185)/65); w=R.uniform(14,24); T=M.Translation((rr*math.cos(a),rr*math.sin(a),0))@M.Rotation(a-math.pi/2,4,'Z')
    sk.box((0,0,hh/2),(w,w,hh),c,.0,m=T)
    if i%3==0: sk.box((0,0,hh+4),(w*.6,w*.6,8),esc(c,1.04),0,m=T)
    for q in range(int(hh/11)): sk.box((0,-w/2-.05,8+q*11),(w*.72,.3,3.2),esc(c,1.12),0,m=T)
# ---- tienda
t=mod('Tienda'); w,D,H=32,20,15; mar=P['blanco']; co='#FF7D66'
t.box((0,D/2,-.1),(w+3,D+5,.9),P['borde'],.2); 
for i in range(8):
    for j in range(5): t.box((-14+i*4,2+j*4,.42),(3.9,3.9,.12),P['crema'] if (i+j)%2 else '#F2B48C',0)
t.box((0,D-.55,H/2),(w-.2,1,H-.1),'#FFE2B8',.1)
for sx in(-1,1): t.box((sx*(w/2-.5),D/2,H/2),(1,D,H),'#FFD9A6',.1); t.box((sx*(w/2-.7),0,H/2),(2.2,2.2,H),co,.25); t.box((sx*5.6,0,H/2),(1.4,1.6,H),mar,.2)
for sx in(-1,1): t.box((sx*10.4,0,1.6),(8.6,1.4,3.2),co,.2); t.box((sx*10.4,0,3.4),(8.9,2,.6),mar,.1); t.box((sx*10.4,0,11.6),(8.9,1.4,.8),mar,.1); t.box((sx*10.4,0,7.5),(.35,.6,8),mar,.05)
t.box((0,0,13.6),(w+.6,2,3.2),co,.25); t.box((0,D/2,H+.7),(w+3,D+3,1.5),mar,.35); t.box((0,D/2,H+2.1),(w+1,D+1,1.7),P['marino'],.35); toldo(t,0,12.6,w,P['rojo'],P['blanco'],M(),5)
t.box((0,.2,H+6.4),(25,1.6,6.6),P['marino'],.6,seg=2); t.texto('SHOP',5.6,.9,P['amar'],M.Translation((0,-1.0,H+6.4))@M.Rotation(math.pi/2,4,'X'),.08,borde='#1C2347')
for z in(3.4,7,10.6):
    t.box((0,D-2.2,z),(27,2.6,.4),P['madera'],.1)
    for q in range(9):
        x=-12+q*3; c=R.choice([P['rojo'],P['teal'],P['amar'],P['mor'],P['cielo'],'#FF8AD0']); j=(q+int(z))%4
        if j==0: t.ball((x,D-2.3,z+1.1),.95,c,2); t.cyl((x,D-2.3,z+2.2),.35,.8,P['blanco'],10); t.cyl((x,D-2.3,z+2.7),.45,.35,P['madera'],10)
        elif j==1: t.box((x,D-2.3,z+1.1),(1.9,1.7,1.7),c,.12); t.box((x,D-3.2,z+1.1),(.4,.15,1.75),P['blanco'],0); t.box((x,D-2.3,z+2.0),(.4,1.75,.12),P['blanco'],0)
        elif j==2: t.box((x,D-2.4,z+.55),(1.4,2.2,.6),c,.2); t.box((x,D-1.9,z+1.1),(1.3,1.2,.9),c,.25); t.box((x,D-2.4,z+.3),(1.5,2.3,.25),P['blanco'],.05)
        else: t.cyl((x,D-2.3,z+1.2),.8,2,c,14,bev=.15); t.cyl((x,D-2.3,z+2.3),.6,.3,P['gris'],14)
t.box((8,9,2.1),(10,3.4,3.6),P['madera2'],.2); t.box((8,9,4.1),(11,4.4,.5),P['blanco'],.15); t.box((10,9,5.2),(2.6,2,1.7),P['teal'],.2); t.box((10,8.3,6.5),(2.2,.4,1.1),P['marino'],.1,(-.3,0,0))
t.box((-9,9,1.4),(8,5,2.2),P['mor'],.3); t.box((-9,9,2.7),(8.6,5.6,.4),P['blanco'],.1)
for q in range(3): t.cyl((-11.5+q*2.5,9,3.2),.95,.5,P['amar'],16,bev=.1); t.ball((-11.5+q*2.5,9,4.4),.85,[P['rojo'],P['teal'],'#FF8AD0'][q],2)
COL['Tienda']=[('box',(0,D/2,.1),(w+3,D+5,.75),0),('box',(0,D-.5,8),(w,1,16),0),('box',(0,D-2.2,6),(27,2.6,12),0),('box',(8,9,2.2),(11,4.4,4.4),0),('box',(-9,9,1.5),(8.6,5.6,3),0),('box',(0,D/2,H+1.5),(w+3,D+3,3),0)]+[('box',(sx*(w/2-.6),D/2,8),(1.6,D,16),0) for sx in(-1,1)]+[('box',(sx*10.6,0,8),(10.6,1.8,16),0) for sx in(-1,1)]
mo=mod('Moneda'); mo.cyl((0,0,0),4.6,1.5,'#FFC22E',40,rot=(math.pi/2,0,0),bev=.3); mo.toro((0,-.72,0),3.7,.28,'#FFE27A',40,8,rot=(math.pi/2,0,0)); mo.toro((0,.72,0),3.7,.28,'#FFE27A',40,8,rot=(math.pi/2,0,0))
for sy in(-1,1): 
    pts=[]
    for q in range(10): a=math.pi/2+q*math.pi/5; rr=2.6 if q%2==0 else 1.15; pts.append((rr*math.cos(a),rr*math.sin(a)))
    mo.ext(pts,.5,'#FFF0A8',M.Translation((0,sy*.7+(.5 if sy>0 else 0),0))@M.Rotation(math.pi/2,4,'X'))
a=A_TIENDA; r0=61; pon('Tienda',r0*math.cos(a),r0*math.sin(a),0,a-math.pi/2)
# ---- portales
po=mod('Portal'); ZC=7.2
po.box((0,1,.2),(17,9,.6),P['borde'],.2); po.box((0,1.5,.55),(12.5,7,.3),P['gris'],.1)
po.toro((0,2,ZC),7.6,1.25,P['marino'],44,10,rot=(math.pi/2,0,0)); po.toro((0,.9,ZC),7.6,.35,P['amar'],44,8,rot=(math.pi/2,0,0))
for q in range(12):
    a=q*math.pi/6
    if math.sin(a)<-.7: continue
    po.box((7.7*math.cos(a),2,ZC+7.7*math.sin(a)),(2.5,3.4,2.1),P['gris'],.3,(0,-a,0)); po.cyl((7.7*math.cos(a),.2,ZC+7.7*math.sin(a)),.42,.4,P['amar'],10,rot=(math.pi/2,0,0))
for sx in(-1,1): po.box((sx*6.6,2,1.6),(3.4,4.4,3.2),P['gris2'],.4,taper=.8)
COL['Portal']=[('box',(sx*8,2,7),(3.2,4,14),0) for sx in(-1,1)]+[('box',(0,1,.25),(17,9,.5),0)]
def remol(n,c1,c2,c3):
    m=mod(n); b=bmesh.new(); N=60; K=14; G=[[b.verts.new((rr*7.1/K*math.cos(i*2*math.pi/N),0,rr*7.1/K*math.sin(i*2*math.pi/N))) for i in range(N)] for rr in range(1,K+1)]; ce=b.verts.new((0,0,0))
    for i in range(N): b.faces.new((ce,G[0][i],G[0][(i+1)%N]))
    for r_ in range(K-1):
        for i in range(N): b.faces.new((G[r_][i],G[r_+1][i],G[r_+1][(i+1)%N],G[r_][(i+1)%N]))
    for f in b.faces: f.normal_update()
    for f in b.faces:
        if f.normal.y>0: f.normal_flip()
    def cv(p):
        rr=math.hypot(p.x,p.z)/7.1; an=math.atan2(p.z,p.x); v=.5+.5*math.sin(an*3+rr*9); k=mix(hx(c1),hx(c2),v**1.4); return mix(hx(c3),k,min(1,rr*1.5))
    m.add(b,M(),c1,False); m.vcol=cv
remol('Remolino1','#FF8A3C','#FFD34D','#FFFBE0'); remol('Remolino2','#19B87A','#7BF2B0','#F0FFF6'); remol('Remolino3','#C33CFF','#FF6FD0','#FFF0FB')
i1=mod('Icono1')
for x,y,w,h,c_ in((-1.7,.2,1.9,3.6,P['teal']),(1.75,.3,1.9,3.0,P['rojo']),(0,-.2,2.1,5.2,P['mor'])):
    i1.box((x,y,h/2-2.6),(w,2,h),c_,.18); i1.box((x,y,h-2.5),(w+.35,2.35,.35),P['marino'],.1)
    for fz in range(int(h/1.25)):
        for fx in(-.42,.42):
            for sy in(-1,1): i1.box((x+fx,y+sy*1.0,fz*1.2-1.7),(.5,.14,.62),P['amar'],.04)
i1.box((0,0,-2.75),(6.2,3.2,.5),P['marino'],.18)
i2=mod('Icono2')
for x,z,s_,ro in((0,0,1,0),(-2.2,-1.4,.6,-.4),(2.1,-1.6,.55,.42)):
    T=M.Translation((x,0,z))@M.Rotation(ro,4,'Y')@M.Scale(s_,4); i2.cyl((0,0,0),1.7,3.6,'#2FD48A',6,smooth=False,m=T,fn=luz(.25)); i2.cyl((0,0,2.9),1.7,2.2,'#7DF5B9',6,r2=.02,smooth=False,m=T,fn=luz(.2)); i2.cyl((0,0,-2.6),.02,1.6,'#1FA86B',6,r2=1.7,smooth=False,m=T)
i3=mod('Icono3'); i3.box((0,0,-2.2),(5,4.2,2),P['mor'],.4); i3.box((0,0,-1.1),(4.3,3.5,.4),P['marino'],.15); i3.cyl((0,0,.9),.42,4,P['gris'],12); i3.ball((0,0,3.2),1.35,P['rojo'],3)
for x in(-1.5,1.5): i3.cyl((x,-1.1,-.8),.5,.4,[P['amar'],P['teal']][x>0],14,bev=.08)
for k,(a,no,idm) in enumerate(zip(A_PORT,('CITY','EMERALD','ARCADE'),('Ciudad','Esmeralda','Arcade'))):
    x,y,rz=61*math.cos(a),61*math.sin(a),a-math.pi/2; pon('Portal',x,y,0,rz); T=M.Translation((x,y,0))@M.Rotation(rz,4,'Z')
    I.append(('Remolino%d'%(k+1),T@M.Translation((0,1.9,ZC)))); I.append(('Icono%d'%(k+1),T@M.Translation((0,1.5,23.6))))
    n=mod('Placa%d'%(k+1)); n.box((0,1.4,17.6),(len(no)*2+4,1.2,3.5),P['marino'],.35); n.texto(no,2.8,.5,P['blanco'],M.Translation((0,.6,17.6))@M.Rotation(math.pi/2,4,'X')); I.append((n.n,T))
    MARCAS.append(('Portal',idm,T@M.Translation((0,1.2,ZC))))
T=M.Translation((61*math.cos(a:=A_TIENDA),61*math.sin(a),0))@M.Rotation(a-math.pi/2,4,'Z'); I.append(('Moneda',T@M.Translation((0,1,30))))
# ---- naturaleza y calle
def hoja(c1,c2,z0,z1): return lambda f,c:V(esc(mix(hx(c1),hx(c2),max(0,min(1,(f.calc_center_median().z-z0)/(z1-z0)*.7+f.normal.z*.3))),.96+R.random()*.08))
for n,(c1,c2) in {'ArbolA':('#2F9B45','#8BE05A'),'ArbolB':('#E0608F','#FFC0DC')}.items():
    m=mod(n); m.cyl((0,0,4),1.0,9,P['madera2'],10,r2=.62); m.tubo([(0,0,6.4),(2,.3,9.4)],.42,P['madera2'],7); m.tubo([(0,0,5.6),(-1.8,-.4,8.8)],.4,P['madera2'],7)
    for q in range(3): a=q*2.1; m.cyl((.8*math.cos(a),.8*math.sin(a),.3),.6,1.2,P['madera2'],7,r2=.2)
    for x,y,z,r_ in((0,0,13.4,4.6),(3.2,.8,11.2,3.3),(-3.2,-.6,11,3.4),(.4,-3,10.9,3.0),(-.4,3,11.4,3.2)): m.ball((x,y,z),r_,c1,2,(1,1,.86),.28,fn=hoja(c1,c2,7.5,17),smooth=False)
m=mod('Pino'); m.cyl((0,0,2),.9,4.5,P['madera2'],9)
for q in range(4): m.cyl((0,0,5+q*3.6),5-q*1.05,5.4,'#2E9A5B',11,r2=.25,smooth=False,fn=hoja('#23804B','#6BD67E',2,20),rot=(0,0,q*.5))
m=mod('Arbusto')
for x,y,z,r_ in((0,0,1.1,1.9),(1.7,.3,.8,1.4),(-1.6,-.2,.8,1.5)): m.ball((x,y,z),r_,P['pasto2'],2,(1,1,.85),.25,fn=hoja('#379E3F','#93E35F',0,3),smooth=False)
for n,cc in(('FloresA',P['rojo']),('FloresB',P['amar']),('FloresC','#FF8AD0'),('FloresD','#9A7BFF')):
    m=mod(n)
    for q in range(7):
        x,y=R.uniform(-1.8,1.8),R.uniform(-1.3,1.3); z=R.uniform(.9,1.5); m.cyl((x,y,z/2),.09,z,'#3FA53F',5); 
        for u in range(5): m.ball((x+.32*math.cos(u*1.257),y+.32*math.sin(u*1.257),z),.25,cc,1,(1,1,.55))
        m.ball((x,y,z+.1),.2,P['blanco'] if cc==P['amar'] else P['amar'],1)
    for q in range(8): x,y=R.uniform(-2,2),R.uniform(-1.5,1.5); m.cyl((x,y,.45),.2,1.1,P['pasto2'],4,r2=.02,rot=(R.uniform(-.3,.3),R.uniform(-.3,.3),0))
m=mod('Farola'); m.cyl((0,0,.6),1.1,1.2,P['marino'],12,bev=.15); m.cyl((0,0,7),.38,13,P['marino'],10); m.toro((0,0,2),.55,.2,P['amar'],16,6); m.toro((0,0,12.6),.55,.18,P['amar'],16,6); m.cyl((0,0,13.6),1.0,.4,P['marino'],12); m.cyl((0,0,16.7),1.5,1,P['marino'],12,r2=.2)
m=mod('Foco'); m.ball((0,0,15),1.35,'#FFF3C4',2)
m=mod('Banca')
for q in range(3): m.box((0,-.9+q*.9,1.9),(7,.72,.3),P['madera'],.08); m.box((0,1.35+q*.12,2.8+q*.9),(7,.28,.7),P['madera'],.08)
for sx in(-1,1): m.box((sx*2.8,.2,.9),(.45,2.8,1.8),P['marino'],.1); m.box((sx*2.8,1.55,3.2),(.45,.4,3.4),P['marino'],.1,(-.12,0,0))
m=mod('Cono'); m.box((0,0,.15),(2,2,.3),'#FF7A2E',.08); m.cyl((0,0,1.5),.75,2.6,'#FF7A2E',14,r2=.16); m.cyl((0,0,1.6),.6,.5,P['blanco'],14,r2=.48)
m=mod('Barrera'); 
for q in range(5): m.box((-3.2+q*1.6,0,3),(1.6,.5,1.3),P['blanco'] if q%2 else P['rojo'],.03)
for sx in(-1,1): m.box((sx*3,0,1.5),(.5,.6,3.2),P['gris2'],.08); m.box((sx*3,0,.2),(.7,2.6,.4),P['gris2'],.08)
m.ball((-3,0,4),.5,P['amar'],2); m.ball((3,0,4),.5,P['amar'],2)
m=mod('Fuente'); m.cyl((0,0,.8),7,1.6,P['borde'],32,bev=.3,smooth=False); m.cyl((0,0,1.55),6.2,.25,'#4FC3F0',32,smooth=False); m.cyl((0,0,2.6),1.1,4,P['borde'],16,r2=.8); m.cyl((0,0,4.8),1.2,1,P['borde'],24,r2=3.3); m.cyl((0,0,5.4),3,.2,'#7FDDFF',24,smooth=False); m.cyl((0,0,6.3),.5,2,P['borde'],12); m.ball((0,0,7.6),.9,P['amar'],2)
for n,cs in(('GloboA',(P['rojo'],P['blanco'])),('GloboB',(P['mor'],P['amar']))):
    m=mod(n); b=bmesh.new(); N=24; K=14; G=[]
    for j in range(K+1): 
        u=j/K; ang=math.pi*(1-u); rr=9*math.sin(ang)**.9 if u>.5 else 9*math.sin(math.pi*min(1,u))**.8; rr=max(rr,1.9 if u<.5 else .01); G.append([b.verts.new((rr*math.cos(i*2*math.pi/N),rr*math.sin(i*2*math.pi/N),-9.5+u*20)) for i in range(N)])
    for j in range(K):
        for i in range(N): b.faces.new((G[j][i],G[j][(i+1)%N],G[j+1][(i+1)%N],G[j+1][i]))
    m.add(b,M(),cs[0],True,fn=lambda f,c:V(hx(cs[int((math.degrees(math.atan2(f.calc_center_median().y,f.calc_center_median().x))+360.001)//30)%2])))
    m.box((0,0,-15),(3.4,3.4,2.8),P['madera'],.25); 
    for sx in(-1,1):
        for sy in(-1,1): m.tubo([(sx*1.5,sy*1.5,-13.6),(sx*1.7,sy*1.7,-9)],.09,P['madera2'],5)
m=mod('Nube')
for x,y,z,r_ in((0,0,0,7),(8,1,-1.4,5.4),(-8,-1,-1.6,5),(3.5,-3,2.6,5),(-4,2,2,4.6),(14,0,-2.8,3.4),(-13.4,0,-2.8,3)): m.ball((x,y,z),r_,'#FFFFFF',3,(1,.8,.72),.12)
# KayKit (CC0)
def kay(n,f,largo,rz=0):
    before=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=os.path.abspath(f)); new=[o for o in bpy.data.objects if o not in before]; m=mod(n); bb=[]
    bpy.context.view_layer.update()
    for o in new:
        if o.type!='MESH': continue
        me=o.data; img=[x.image for x in me.materials[0].node_tree.nodes if x.type=='TEX_IMAGE'][0]; W_,H_=img.size; px=img.pixels[:]; uv=me.uv_layers.active.data; b=bmesh.new(); b.from_mesh(me); b.faces.ensure_lookup_table(); cols=[]
        for p in me.polygons:
            u=sum((uv[l].uv for l in p.loop_indices),V((0,0)))/len(p.loop_indices); q=(int((u.y%1)*H_)%H_*W_+int((u.x%1)*W_)%W_)*4; c=px[q:q+3]; cols.append(tuple(c))
        n0=len(m.bm.faces); m.add(b,o.matrix_world.copy(),(1,1,1),True)
        m.bm.faces.ensure_lookup_table()
        for i_,c in enumerate(cols): m.bm.faces[n0+i_][m.col]=V(c)
    vs=m.bm.verts; lo=V([min(v.co[i] for v in vs) for i in range(3)]); hi=V([max(v.co[i] for v in vs) for i in range(3)]); k=largo/max(hi-lo); ce=(lo+hi)/2
    for v in vs: v.co=(v.co-V((ce.x,ce.y,lo.z)))*k
    for o in new: bpy.data.objects.remove(o)
import glob
KD=glob.glob(RAIZ+'/modelos-3d/plaza/kaykit/*/addons/*/Assets/gltf')[0]
for n,f,l_ in(('Taxi','car_taxi',17),('Auto','car_hatchback',16),('Patrulla','car_police',17),('Hidrante','firehydrant',3.6),('Bote','trash_A',3.5)): kay(n,KD+'/'+f+'.gltf',l_)
def pol(n,r,d,rz=None,z=0,s=1): a=math.radians(d); pon(n,r*math.cos(a),r*math.sin(a),z,a-math.pi/2 if rz is None else math.radians(rz),s)
for a,b in JA:
    L_=(b-a)*69; n=max(1,int(L_/9))
    for q in range(n):
        d=math.degrees(a+(b-a)*(q+.5)/n); k=(q*7+int(d))%5
        if k in(0,1,3): pol(['ArbolA','ArbolB','ArbolA','Pino','ArbolB'][k],70,d,R.uniform(0,360),1.1,R.uniform(.8,1.05))
        else: pol('Arbusto',71.4,d,R.uniform(0,360),1.2,R.uniform(.85,1.15))
    n=max(2,int(L_/3.6))
    for q in range(n): f_=R.choice(['FloresA','FloresB','FloresC','FloresD','Arbusto']); pol(f_,66.2,math.degrees(a+.03+(b-a-.06)*q/(n-1)),R.uniform(0,360),1.3,R.uniform(.75,1.05)*(.5 if f_=='Arbusto' else .9))
for d in(122.5,113.5,76.5,67.5,-15.5,-24.5,200.5,209.5): pol('Farola',60.2,d,0); pol('Foco',60.2,d,0)
for d in(64,284): pol('Banca',57.5,d)
for n,r_,d,sen in(('Taxi',91.5,20,1),('Auto',91.5,140,1),('Patrulla',91.5,260,1),('Auto',81.5,80,-1),('Taxi',81.5,200,-1),('Auto',81.5,320,-1)):
    pol(n,r_,d,d+(180 if sen>0 else 0),-.6)
for d in(108,92,60,200,300): pol('Hidrante',99.5,d,None,-.2)
for d in(112,80,45,230,330): pol('Bote',100,d,None,-.2)
for x,y,rz in((-19,33,20),(19,32,-22),(-21,47,95),(25,45,-68)): pon('Barrera',x,y,.1,math.radians(rz))
for x,y in((-14,29),(13.5,28),(-25,34),(29,38)): pon('Cono',x,y,.1)

COL.update(Farola=[('cyl',(0,0,7),(1.6,1.6,14),0)],Banca=[('box',(0,.3,1.1),(7,3,2.2),0),('box',(0,1.6,2.6),(7,.6,3.4),0)],ArbolA=[('cyl',(0,0,4),(2,2,9),0)],ArbolB=[('cyl',(0,0,4),(2,2,9),0)],Pino=[('cyl',(0,0,5),(4,4,10),0)],Barrera=[('box',(0,0,2),(8,1,4),0)],Hidrante=[('cyl',(0,0,1.8),(2,2,3.6),0)],Bote=[('cyl',(0,0,1.8),(2.4,2.4,3.6),0)])
COL['Mano']=[('cyl',(HX+1.2,HY+5.3,9),(22,22,22),0)]; COL['Hoyo']=[('cyl',(HX+1,HY+3.5,1),(32,32,2.4),0)]
# ---- zonas de práctica: se dibujan mirando hacia afuera (+Y) y se giran a su lugar
def zona(n,grados,titulo,y0,ylet,pads,col,muñecos=()):
    m=mod(n); T=M.Rotation(math.radians(grados-90),4,'Z'); I.append((n,T)); c=[]
    m.box((0,(y0+ylet)/2,.2),(29,ylet-y0+7,.3),col,.12); m.box((0,(y0+ylet)/2,.26),(27.6,ylet-y0+5.6,.3),esc(hx(col),1.16),.1)
    for i,(tipo,idp,cc) in enumerate(pads):
        x=(i-1.5)*6.7; m.cyl((x,y0,.7),2.5,.8,P['blanco'],24,bev=.15); m.cyl((x,y0,1.05),2.1,.5,cc,24,bev=.12); m.toro((x,y0,1.32),1.35,.12,P['blanco'],24,6)
        c.append(('cyl',(x,y0,.65),(5,5,1.3),0)); MARCAS.append((tipo,idp,T@M.Translation((x,y0,4.2))))
    for x in muñecos: m.cyl((x,y0+14,.55),1.8,.5,P['marino'],20,bev=.1); m.cyl((x,y0+14,.8),1.5,.2,P['amar'],20); MARCAS.append(('Muneco','',T@M.Translation((x,y0+14,.95))))
    for sx in(-1,1): m.cyl((sx*13.2,ylet,5.5),.5,11,P['marino'],12); m.ball((sx*13.2,ylet,11.6),.9,P['amar'],2); c.append(('cyl',(sx*13.2,ylet,5.5),(1.2,1.2,11),0))
    m.box((0,ylet,9.1),(27,1,4.8),P['marino'],.4); [m.texto(t_,s_,.5,c_,M.Translation((0,ylet-.7,z_))@M.Rotation(math.pi/2,4,'X')) for t_,s_,c_,z_ in((titulo[0],2.2,P['blanco'],10.0),(titulo[1],1.35,P['amar'],7.8))]; COL[n]=c
zona('ZonaHabilidades',192,('TRY THE ABILITIES','PRUEBA LAS HABILIDADES'),34,53.5,(('Habilidad','Water','#4FB4FF'),('Habilidad','Pusher','#4FB4FF'),('Habilidad','Leap',P['zom']),('Habilidad','Roar',P['zom'])),'#8F78D8',(-7.8,0,7.8))
zona('ZonaPoderes',334,('TRY THE POWER-UPS','PRUEBA LOS PODERES'),43,50,(('Poder','Energy',P['amar']),('Poder','Shield','#4FB4FF'),('Poder','Recharge',P['mor']),('Poder','Scent',P['rojo'])),'#2FB5A6')
# ---- circuito
o=mod('Circuito'); CC=[]
def plat(x,y,z,r_,col,num=None):
    o.cyl((x,y,z-.55),r_,1.1,col,28,bev=.25); o.cyl((x,y,z-.02),r_-.55,.16,P['blanco'],28,smooth=False); o.cyl((x,y,z-1.35),r_*.72,.6,P['marino'],20,r2=r_*.9)
    nr=max(1,int((z-1.6)/1.6))
    for q in range(nr): h_=(z-1.6)/nr; o.cyl((x,y,h_*(q+.5)),.95,h_,P['blanco'] if q%2 else col,14)
    CC.append(('cyl',(x,y,z-.5),(2*r_,2*r_,1.1),0)); CC.append(('cyl',(x,y,z/2-.8),(2,2,max(.4,z-1.6)),0))
    if num: o.texto(num,2.6,.12,P['marino'],M.Translation((x,y,z+.08))@M.Rotation(math.pi,4,'Z'))
plat(-20,-25,1.0,4,P['zom']); plat(-22,-33,3.4,3,P['coral'],'1'); plat(-29,-38.5,5.8,2.9,P['amar'],'2'); plat(-33,-46.5,8.2,2.9,P['teal'],'3')
plat(-23,-50,8.2,6.6,P['mor']); o.cyl((-23,-50,9.1),.8,1.9,P['amar'],16,bev=.15)
o.box((-5.5,-50,7.7),(22,5,1),P['cielo'],.2); CC.append(('box',(-5.5,-50,7.7),(22,5,1),0))
for q in range(11): o.box((-15.5+q*2,-50,8.2),(1.7,4.4,.14),P['blanco'] if q%2 else '#BFE7FF',.04)
for x in(-13,-5.5,2): o.cyl((x,-50,3.6),.8,7.2,P['marino'],12); CC.append(('cyl',(x,-50,3.6),(1.8,1.8,7.2),0))
for x in(-10,-1):
    for sy in(-1,1): o.box((x,-50+sy*9.2,6),(3,1,12),P['marino'],.2); CC.append(('box',(x,-50+sy*9.2,6),(3,1,12),0))
    o.box((x,-50,12.4),(3.4,19.6,.9),P['amar'],.25)
plat(18,-28.5,13.2,4.8,P['amar'])
for q in range(5): a=q*1.2566+.3; o.cyl((18+4.2*math.cos(a),-28.5+4.2*math.sin(a),14.3),.16,2.2,P['blanco'],8); o.ball((18+4.2*math.cos(a),-28.5+4.2*math.sin(a),15.5),.42,[P['rojo'],P['teal'],P['mor'],'#FF8AD0',P['cielo']][q],2)
o.cyl((18,-28.5,13.4),2.3,.5,P['mor'],24,bev=.12)
pts=[]
for q in range(10): a=math.pi/2+q*math.pi/5; rr=1.9 if q%2==0 else .85; pts.append((rr*math.cos(a),rr*math.sin(a)))
o.ext(pts,.22,P['amar'],M.Translation((18,-28.5,13.62)))
A=M.Translation((-20,-19.6,0))@M.Rotation(math.pi,4,'Z')
for sx in(-1,1): o.cyl((sx*6.4,0,5),.65,10,P['rojo'],14,m=A); [o.cyl((sx*6.4,0,1.2+q*2.4),.68,1.1,P['blanco'],14,m=A) for q in range(4)]; o.ball((sx*6.4,0,10.7),1,P['amar'],2,m=A); CC.append(('cyl',(-20+sx*6.4,-19.6,5),(1.5,1.5,10),0))
o.box((0,0,9),(14.5,1.1,4),P['marino'],.45,m=A); o.texto('OBBY',3.1,.5,P['amar'],A@M.Translation((0,-.75,9))@M.Rotation(math.pi/2,4,'X'))
COL['Circuito']=CC; I.append(('Circuito',M()))
m=mod('Giro'); 
for q in range(7): m.cyl((-5.4+q*1.8,0,0),.6,1.8,P['rojo'] if q%2 else P['blanco'],14,rot=(0,math.pi/2,0))
for sx in(-1,1): m.ball((sx*6.3,0,0),.95,P['amar'],2)
pon('Giro',-23,-50,9.75)
m=mod('Empuja'); m.box((0,0,0),(2.6,3.6,3.4),'#FF6FA8',.7,seg=2); m.box((0,0,0),(2.75,1,3.5),P['blanco'],.5,seg=2); m.cyl((0,0,2.6),.3,2,P['marino'],10)
for x in(-10,-1): pon('Empuja',x,-50,10)
m=mod('Parpa'); m.box((0,0,0),(4.8,4.8,.9),'#FFFFFF',.25,seg=2); m.box((0,0,.42),(3.6,3.6,.14),'#D8D8D8',.05)
for x,y,z in((10.4,-49.6,8.2),(17,-47,9.2),(22.6,-42,10.2),(24.6,-35,11.4)): pon('Parpa',x,y,z)
m=mod('NubeMirador')
for q in range(9): a=q*.698; m.ball((7.6*math.cos(a),7.6*math.sin(a),-2.4),4.1+R.random(),'#FFFFFF',2,(1,1,.62),.1)
m.ball((0,0,-3),8,'#FFFFFF',2,(1,1,.5)); m.cyl((0,0,-.3),9.4,.6,'#FFFFFF',28,bev=.2)
m.cyl((0,5,.9),2.2,1.8,P['marino'],20,bev=.2); m.cyl((0,5,2.5),.5,1.6,P['amar'],12); m.cyl((0,5,4.6),1.1,3,P['amar'],20,r2=2.1,bev=.1); m.ball((0,5,3.4),1.2,P['amar'],2)
for sx in(-1,1): m.toro((sx*2.1,5,4.7),.95,.22,P['amar'],18,6,rot=(math.pi/2,0,0))
COL['NubeMirador']=[('cyl',(0,0,-.5),(20,20,1),0),('cyl',(0,5,3),(4.2,4.2,6),0)]; pon('NubeMirador',4,-30,44)
MARCAS+=[('Salida','',M.Translation((-20,-25,1))),('Meta','',M.Translation((18,-28.5,13.2))),('Lanzador','',M.Translation((18,-28.5,13.75))),('NubeCentro','',M.Translation((4,-30,44)))]
m=mod('Trampolin'); m.cyl((0,0,.8),4.6,1.3,P['mor'],28,bev=.2); m.toro((0,0,1.45),3.9,.55,P['amar'],32,8); m.cyl((0,0,1.4),3.5,.2,P['marino'],28,smooth=False); m.toro((0,0,1.52),1.8,.12,P['zom'],24,6)
COL['Trampolin']=[('cyl',(0,0,.7),(9.2,9.2,1.3),0)]
for x,y in((-43,-38),(41,-41)): pon('Trampolin',x,y,0); MARCAS.append(('Trampolin','',M.Translation((x,y,1.5))))
MARCAS.append(('Tienda','',M.Translation((61*math.cos(A_TIENDA),61*math.sin(A_TIENDA),0))@M.Rotation(A_TIENDA-math.pi/2,4,'Z')@M.Translation((0,9,4))))
# ---- tabla de los mejores de la semana, entre la tienda y la mano (el texto lo dibuja WeeklyBoardController)
m=mod('Tabla'); m.box((0,.2,.35),(18.4,4.6,.7),P['borde'],.2); m.box((0,.2,.8),(16.6,3.4,.4),P['coral'],.12)
for sx in(-1,1): m.cyl((sx*7.2,.4,2.6),.75,4.2,P['amar'],16,bev=.1); m.toro((sx*7.2,.4,1.2),.95,.25,P['marino'],18,6)
m.box((0,.4,9.6),(18.6,1.7,12.6),P['marino'],.7,seg=2); m.box((0,-.38,8.5),(17,.5,9.4),'#1C2347',.12); m.box((0,-.35,14.5),(17,1.1,2.6),P['mor'],.45,seg=2)
m.texto('WEEKLY TOP PLAYERS',1.4,.4,P['amar'],M.Translation((0,-1.0,15.0))@M.Rotation(math.pi/2,4,'X')); m.texto('MEJORES DE LA SEMANA',.9,.4,P['blanco'],M.Translation((0,-1.0,13.8))@M.Rotation(math.pi/2,4,'X'))
for sx in(-1,1):
    for q in range(6): m.ball((sx*8.9,-.45,4.6+q*2.0),.3,'#FFE27A',2)
for x in(-4.2,4.2): m.cyl((x,.4,16.2),.5,.8,P['marino'],12); m.ball((x,.4,17.1),.85,[P['zom'],P['cielo']][x>0],2)
m.cyl((0,.4,16.3),1.9,.9,P['marino'],24,bev=.15); m.cyl((0,.4,17.4),.42,1.6,P['amar'],14); m.cyl((0,.4,19.5),1.05,3,P['amar'],24,r2=2.15,bev=.12); m.toro((0,.4,21),2.1,.2,'#FFE27A',28,8)
for sx in(-1,1): m.toro((sx*2.15,.4,19.7),.95,.22,P['amar'],18,6,rot=(math.pi/2,0,0))
pts=[]
for q in range(10): a=math.pi/2+q*math.pi/5; rr=.95 if q%2==0 else .42; pts.append((rr*math.cos(a),rr*math.sin(a)))
m.ext(pts,.3,'#FFF8EC',M.Translation((0,-1.2,19.7))@M.Rotation(math.pi/2,4,'X'))
COL['Tabla']=[('box',(0,.2,.5),(18.4,4.6,1),0),('box',(0,.4,8.4),(18.6,1.9,15),0)]
A_TABLA=math.radians(129); T=M.Translation((55*math.cos(A_TABLA),55*math.sin(A_TABLA),0))@M.Rotation(A_TABLA-math.pi/2,4,'Z')@M.Scale(.88,4); I.append(('Tabla',T)); MARCAS.append(('Tabla','',T@M.Translation((0,-.7,8.5))))
# piso, jardineras, banqueta y pared invisible alrededor
suelo=[('box',(0,0,-1.6),(230,230,2),0),('cyl',(0,0,-.75),(152,152,1),0),('cyl',(0,0,-.37),(125,125,1),0)]
for a,b in JA:
    n=max(2,int((b-a)*14)); d=(b-a)/n
    for q in range(n): am=a+(q+.5)*d; suelo.append(('box',(69*math.cos(am),69*math.sin(am),.5),(11,74.5*d+.1,1.7),am))
for q in range(48):
    am=q*2*math.pi/48; suelo.append(('box',(103*math.cos(am),103*math.sin(am),-.7),(11.2,14.3,1),am)); suelo.append(('box',(105.3*math.cos(am),105.3*math.sin(am),40),(1.4,14.3,84),am))
COL['Suelo']=suelo
pon('GloboA',-75,120,92,0,1.5); pon('GloboB',62,140,112,0,1.3); pon('GloboB',-120,50,120,0,1.1)
for q in range(16): a=q*.3927+.1; pon('Nube',R.uniform(170,260)*math.cos(a),R.uniform(170,260)*math.sin(a),R.uniform(150,195),R.uniform(0,6),R.uniform(1,1.9))
for n_ in('Suelo','Jardin','Calle','Mano','Letrero','Focos','Hoyo','Baba','Grietas','Lejos'): I.append((n_,M()))
print('modelado',round(time.time()-t0,1))
out=hornear(Ms,I); print('sombras',round(time.time()-t0,1))
os.makedirs('mallas',exist_ok=True); v=sys.argv[-1]; tot=0; man=[]
for n,(VV,FF) in out.items():
    # troza si pasa de 18000 triángulos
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
    for sh,c,sz,rz in COL.get(n,[]):
        t_=mt@V(c); k=mt.to_scale().x; cols.append([sh,t_.x,t_.z,-t_.y,mt.to_euler('ZYX').z+rz]+[v_*k for v_ in(sz[0],sz[2],sz[1])])
if not PARTE or PARTE[0]==0: json.dump(dict(cols=cols,marcas=[[t_,d_,mt.to_translation().x,mt.to_translation().z,-mt.to_translation().y,mt.to_euler('ZYX').z] for t_,d_,mt in MARCAS]),open('extras.json','w'))
json.dump(man,open('manifiesto%d.json'%(PARTE[0] if PARTE else 0),'w'))
print('triángulos en escena',tot,'mallas',len(man),'piezas',sum(len(m['i']) for m in man),'mayores',sorted([(m['t'],m['n']) for m in man])[-8:],round(time.time()-t0,1))
