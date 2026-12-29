# Mapa Planeta Esmeralda, versión grande: archipiélago de 400 x 400 hecho con mallas y choques simples.
# Acuerdo de marcas: docs/mapas/interactivo.md. Se corre con modelar.sh. 1 unidad = 1 stud, Z arriba.
import sys,os,json,time
AQUI=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,os.path.join(AQUI,'../plaza'))
from kit import *; import kit,mesh
import numpy as np
from mathutils import noise
from mathutils.geometry import delaunay_2d_cdt
t0=time.time(); bpy.ops.wm.read_factory_settings(use_empty=True); R=random.Random(11)
RAPIDO=bool(os.environ.get('RAPIDO'))   # sin sombras, para mirar la forma
AGUA_BAJA,AGUA_ALTA=-10,-3
P=dict(pasto='#2C83F2',pasto2='#58B4FF',pasto3='#1C62CF',arena='#FFE2A8',arena2='#F6CB84',roca1='#EE6F9C',roca2='#F98DB0',roca3='#D4588A',roca4='#FFB9AE',
 agua='#23CF94',agua2='#63EBB8',espuma='#D4FFEA',esm='#10D88A',esm2='#7CFFD0',esm3='#049A67',blanco='#FFFBF2',crema='#FFEFD2',coral='#FF6F5E',amar='#FFC93C',mor='#8B5CF0',mor2='#5E37BE',
 madera='#E9A65A',madera2='#CC8142',marino='#2B3A78',teal='#1FC7BE',piel='#FFB74D',piel2='#FFE0A3',rosa='#FF8FD0')
H=lambda c:hx(P.get(c,c)) if isinstance(c,str) else c
Ms={}; I=[]; COL={}; MARCAS=[]; PUERTAS=[]; MOVILES=[]
os.chdir(os.path.join(RAIZ,'build/esmeralda'))
def mod(n): Ms[n]=Mod(n); return Ms[n]
def pon(n,x=0,y=0,z=0,rz=0,s=1): I.append((n,M.Translation((x,y,z))@M.Rotation(rz,4,'Z')@M.Scale(s,4)))
def marca(t,d,x,y,z,rz=0): MARCAS.append((t,str(d),M.Translation((x,y,z))@M.Rotation(rz,4,'Z')))
def vari(k=.05): return lambda f,c:c*(1+(R.random()-.5)*k)
rad=math.radians
class azar:
    "lo nuevo usa su propio azar: así no se mueve nada de lo que ya se probó jugando"
    def __init__(s,n): s.n=n
    def __enter__(s): s.e=R.getstate(); R.seed(s.n)
    def __exit__(s,*a): R.setstate(s.e)
FAROS=[]    # luces de los postes en puentes bajos
NUEVO=[]    # (x,y,r) piezas de la segunda parte: ahí no se dibuja pasto
def suma_color(mod,bm):
    "promedio por vértice de las caras marcadas con suave=2: degradado sin caras marcadas"
    d={}
    for f in bm.faces:
        if f[mod.sm]==2:
            for v in f.verts: e=d.setdefault(tuple(round(q,3) for q in v.co),[V(),0]); e[0]+=V(f[mod.col]); e[1]+=1
    return {k:tuple(a/n) for k,(a,n) in d.items()}
def hornear2(mods,inst,ao=True):
    "la misma sombra de kit.hornear, más el degradado de las copas"
    lisos={}
    for n,m in mods.items():
        q=suma_color(m,m.bm)
        if q:
            fijo={}
            for f in m.bm.faces:
                if f[m.sm]!=2:
                    for v in f.verts: fijo[tuple(round(x,3) for x in v.co)]=1
            lisos[n]=q
    out=hornear(mods,inst,ao)
    for n,q in lisos.items():
        if n not in out: continue
        VV,FF=out[n]; m=mods[n]; base={}
        for f in m.bm.faces:
            if f[m.sm]==2:
                for v in f.verts: base.setdefault(tuple(round(x,3) for x in v.co),[]).append(tuple(f[m.col]))
        # cada esquina guarda color de cara * sombra: se cambia el color y se deja la sombra
        nuevo={}; V2=[]
        for t in FF:
            for i,k in enumerate(t):
                p,nn,c=VV[k]; kk=(round(p[0],3),round(-p[2],3),round(p[1],3))
                if kk in base:
                    b=min(base[kk],key=lambda b:abs(b[0]*c[1]-b[1]*c[0])+abs(b[1]*c[2]-b[2]*c[1])); som=min(1,c[1]/max(.01,b[1])); c=tuple(min(1,x*som) for x in q[kk])
                z=(kk,tuple(round(x,1) for x in nn),tuple(round(x*63) for x in c))
                if z not in nuevo: nuevo[z]=len(V2); V2.append((p,nn,c))
                t[i]=nuevo[z]
        out[n]=(V2,FF)
    return out
# ---------- superficies a mano
def caras(m,F,colf,smooth=False):
    "F: lista de (puntos, dato); colf(dato, centro) da el color"
    b=bmesh.new(); lay=b.faces.layers.float_vector.new('q'); vs={}
    def v(p):
        k=(round(p[0],3),round(p[1],3),round(p[2],3))
        if k not in vs: vs[k]=b.verts.new(p)
        return vs[k]
    cs=[]
    for pts,d in F:
        q=[]; [q.append(x) for x in map(v,pts) if x not in q]
        if len(q)<3: continue
        try: f=b.faces.new(q)
        except ValueError: continue
        ce=sum((V(p) for p in pts),V())/len(pts); cs.append(V(H(colf(d,ce))))
    me=bpy.data.meshes.new('t'); n0=len(m.bm.faces); b.to_mesh(me); b.free(); m.bm.from_mesh(me); bpy.data.meshes.remove(me); m.bm.faces.ensure_lookup_table()
    for f,c in zip(m.bm.faces[n0:],cs): f[m.col]=c; f[m.sm]=int(smooth)
def anillos(m,A,colf,smooth=False,cerrado=True):
    "une anillos de puntos, de arriba a abajo y en contra del reloj: la cara mira hacia afuera"
    F=[]
    for j,(a,b) in enumerate(zip(A,A[1:])):
        n=len(a)
        for i in range(n if cerrado else n-1): k=(i+1)%n; F.append(((a[i],b[i],b[k],a[k]),(j,i)))
    caras(m,F,colf,smooth)
def torno(m,perfil,n,colf,T=None,smooth=True):
    T=T or M(); anillos(m,[[T@V((r*math.cos(i*2*math.pi/n),r*math.sin(i*2*math.pi/n),z)) for i in range(n)] for r,z in perfil],colf,smooth)
def serpiente(m,pts,rs,n,colf,T=None,smooth=True):
    "tubo suave que sigue los puntos"
    T=T or M(); pts=[V(p) for p in pts]; A=[]; u=None
    for i,p in enumerate(pts):
        d=(pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]).normalized()
        u=(u-d*u.dot(d)) if u else d.orthogonal(); u.normalize(); w=d.cross(u); r=rs[i] if isinstance(rs,(list,tuple)) else rs
        A.append([T@(p+(u*math.cos(k*2*math.pi/n)+w*math.sin(k*2*math.pi/n))*r) for k in range(n)])
    A=[[T@pts[0]]*n]+A+[[T@pts[-1]]*n]; A.reverse(); anillos(m,A,lambda d,c:colf(len(A)-2-d[0],d[1]),smooth)
# ---------- contornos de isla
def contorno(circ,c,N,amp=1.6,fase=0):
    rs=[]
    for k in range(N):
        a=2*math.pi*k/N; u=(math.cos(a),math.sin(a)); best=0
        for x,y,r in circ:
            dx,dy=x-c[0],y-c[1]; b=u[0]*dx+u[1]*dy; disc=r*r-(dx*dx+dy*dy)+b*b
            if disc>0: best=max(best,b+math.sqrt(disc))
        rs.append(best+amp*(math.sin(3*a+fase)*.6+math.sin(5*a+2*fase)*.5))
    for _ in range(2): rs=[(rs[i-1]+2*rs[i]+rs[(i+1)%N])/4 for i in range(N)]
    return [V((c[0]+r*math.cos(2*math.pi*k/N),c[1]+r*math.sin(2*math.pi*k/N))) for k,r in enumerate(rs)]
def rect(x0,y0,x1,y1,r=5):
    out=[]
    for cx,cy,a0 in((x1-r,y1-r,0),(x0+r,y1-r,90),(x0+r,y0+r,180),(x1-r,y0+r,270)):
        for q in range(3): a=rad(a0+q*45); out.append(V((cx+r*math.cos(a),cy+r*math.sin(a))))
    return out
def suave(P_,k=4,curva=True):
    n=len(P_); out=[]
    for i in range(n):
        a,b,c,d=P_[i-1],P_[i],P_[(i+1)%n],P_[(i+2)%n]
        for q in range(k):
            t=q/k; out.append((b*2+(c-a)*t+(a*2-b*5+c*4-d)*t*t+(b*3-a-c*3+d)*t**3)*.5 if curva else b.lerp(c,t))
    return out
def denso(F,paso=4):
    o=[]
    for i,a in enumerate(F): b=F[(i+1)%len(F)]; n=max(1,round((b-a).length/paso)); o+=[a.lerp(b,q/n) for q in range(n)]
    return o
def normales(F):
    n=len(F); o=[]
    for i in range(n): t=(F[(i+1)%n]-F[i-1]).normalized(); o.append(V((t.y,-t.x)))
    return o
def dentro(poly,X,Y):
    X=np.asarray(X,float); Y=np.asarray(Y,float); r=np.zeros(X.shape,bool); n=len(poly)
    for i in range(n):
        a,b=poly[i],poly[(i+1)%n]
        if a.y==b.y: continue
        c=(a.y>Y)!=(b.y>Y); r^=c&(X<(b.x-a.x)*(Y-a.y)/(b.y-a.y)+a.x)
    return r
def dseg(X,Y,a,b):
    dx,dy=b[0]-a[0],b[1]-a[1]; t=np.clip(((X-a[0])*dx+(Y-a[1])*dy)/(dx*dx+dy*dy+1e-9),0,1); return np.hypot(X-a[0]-t*dx,Y-a[1]-t*dy)
class Isla: pass
IS={}
def isla(n,poly,z,fondo,curva=True,centro=None,baja=False,cono=False):
    s=Isla(); s.n,s.poly,s.z,s.fondo,s.baja,s.cono=n,poly,z,fondo,baja,cono; s.fino=suave(poly,4) if curva else denso(poly,3.5); s.nor=normales(s.fino)
    s.c=centro or tuple(sum((p for p in poly),V((0,0)))/len(poly)); s.cam=[]; s.dis=[]; s.pas=[]; s.agu=[]; s.obs=[]; s.fase=len(IS)*1.7; IS[n]=s; return s
def f_arena(s,X,Y):
    X=np.asarray(X,float); Y=np.asarray(Y,float); f=np.full(X.shape,99.)
    for pts,w in s.cam:
        for a,b in zip(pts,pts[1:]): f=np.minimum(f,dseg(X,Y,a,b)-w/2)
    for x,y,r in s.dis: f=np.minimum(f,np.hypot(X-x,Y-y)-r)
    if s.baja:
        g=np.full(X.shape,99.)
        for x,y,r in s.pas: g=np.minimum(g,np.hypot(X-x,Y-y)-r)
        f=np.minimum(f,-g)
    return f+.55*np.sin(X*.41+s.fase)+.55*np.sin(Y*.37+s.fase*2)
def f_agua(s,X,Y):
    X=np.asarray(X,float); Y=np.asarray(Y,float); f=np.full(X.shape,99.)
    for pts,w in s.agu:
        for a,b in zip(pts,pts[1:]): f=np.minimum(f,dseg(X,Y,a,b)-w/2)
    return f+.5*np.sin(X*.5)+.5*np.sin(Y*.45)
def curvas(f,x0,y0,x1,y1,paso,nivel):
    "líneas donde f = nivel (cuadros marchantes)"
    xs=np.arange(x0,x1+paso,paso); ys=np.arange(y0,y1+paso,paso); X,Y=np.meshgrid(xs,ys); F=f(X,Y)-nivel; F[np.abs(F)<1e-4]=1e-4; S=[]
    cruza=(np.minimum.reduce([F[:-1,:-1],F[1:,:-1],F[:-1,1:],F[1:,1:]])<0)&(np.maximum.reduce([F[:-1,:-1],F[1:,:-1],F[:-1,1:],F[1:,1:]])>0)
    for j,i in zip(*np.nonzero(cruza)):
        q=[(xs[i],ys[j],F[j,i]),(xs[i+1],ys[j],F[j,i+1]),(xs[i+1],ys[j+1],F[j+1,i+1]),(xs[i],ys[j+1],F[j+1,i])]; c=[]
        for a,b in zip(q,q[1:]+q[:1]):
            if a[2]*b[2]<0: t=a[2]/(a[2]-b[2]); c.append((a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t))
        for k in range(0,len(c)-1,2): S.append((c[k],c[k+1]))
    return S
def tapa(m,borde,clase,altura,color,segs,paso):
    "piso con orillas de color limpias: triangula respetando las líneas"
    pts=[];ed=[];n=len(borde)
    for p in borde: pts.append(V((p.x,p.y)))
    ed=[(i,(i+1)%n) for i in range(n)]
    for a,b in segs: k=len(pts); pts+=[V(a),V(b)]; ed.append((k,k+1))
    xs=[p.x for p in borde]; ys=[p.y for p in borde]; G=[]; j=0; y=min(ys)
    while y<max(ys):
        x=min(xs)+(j%2)*paso/2
        while x<max(xs): G.append((x+R.uniform(-.2,.2)*paso,y+R.uniform(-.2,.2)*paso)); x+=paso
        y+=paso*.87; j+=1
    G=np.array(G); D=np.full(len(G),99.)
    for i in range(n): D=np.minimum(D,dseg(G[:,0],G[:,1],borde[i],borde[(i+1)%n]))
    ok=dentro(borde,G[:,0],G[:,1])&(D>paso*.45)
    if segs:
        Q=np.array([((a[0]+b[0])/2,(a[1]+b[1])/2) for a,b in segs])
        for i in np.nonzero(ok)[0]: ok[i]=np.min(np.hypot(Q[:,0]-G[i,0],Q[:,1]-G[i,1]))>paso*.4
    pts+=[V(g) for g in G[ok]]
    ov,oe,of,*_=delaunay_2d_cdt(pts,ed,[],0,1e-3)
    T=np.array([[ov[k][:] for k in f] for f in of]); C=T.mean(1); ins=dentro(borde,C[:,0],C[:,1]); K=clase(C[:,0],C[:,1]); F=[]; dueño={}
    for t,f in enumerate(of):
        if not ins[t]: continue
        f=list(f); a,b,c=(ov[k] for k in f)
        if (b-a).cross(c-a)<0: f.reverse()
        h=altura[K[t]]; F.append(([(*ov[k][:],h) for k in f],K[t]))
        for u,w in zip(f,f[1:]+f[:1]): dueño[(u,w)]=K[t]
    for (u,w),k in dueño.items():
        o=dueño.get((w,u)); hi=altura[k]; lo=altura[o] if o is not None else hi-.7
        if hi>lo+.01: a,b=ov[u],ov[w]; F.append((((*a[:],hi),(*a[:],lo),(*b[:],lo),(*b[:],hi)),k if o is not None else k))
    caras(m,F,color)
def tono(c,p,f=.07): return esc(H(c),1+f*noise.noise(V((p.x*.06,p.y*.06,3)))+R.uniform(-.012,.012))
def risco(m,fino,nor,ztop,zbot,ini=.5,abre=.12,cono=False,c=None,capas=None,GR=2.2):
    "pared de roca por capas gorditas, con vetas color esmeralda"
    niv=capas or max(3,int((ztop-zbot)/2.3)); A=[]; col=[P[k] for k in('roca2','roca1','roca4','roca1','roca3','roca2')]; se=R.random()*50
    pes=[R.choice((.6,1,1.5,2.1)) for _ in range(niv)]; ac=[0]; [ac.append(ac[-1]+q) for q in pes]; tn=[R.choice((0,1,1,3,5)) if R.random()<.8 else 2 for _ in range(niv)]
    for j in range(niv+1):
        t=ac[j]/ac[-1]; z=ztop+(zbot-ztop)*t; g=(.9 if j%2 else -.5) if 0<j else 0; fila=[]
        for i,(p,nn) in enumerate(zip(fino,nor)):
            w=noise.noise(V((p.x*.09+se,p.y*.09,z*.13)))*GR*min(1,t*4)
            if cono: q=V(c)+(p-V(c))*(1-t**1.25*.93)*(1+.06*g); fila.append((q.x+w*nn.x,q.y+w*nn.y,z+w*.6))
            else: q=p+nn*(-ini+g+w+abre*(ztop-z)); fila.append((q.x,q.y,z+(R.uniform(-.25,.25) if 0<j<niv else 0)))
        A.append(fila)
    def colf(d,ce):
        v=noise.noise(V((ce.x*.045+se,ce.y*.045,ce.z*.05)))
        return esc(mix(hx(col[tn[d[0]]]),H('roca3' if v<0 else 'roca4'),min(.75,abs(v)*1.3)),1+R.uniform(-.03,.03))
    anillos(m,A,colf)
def labio(m,s,z,alto=1.0):
    "orilla redonda de pasto que escurre"
    A=[]; n=len(s.fino); fi=[p-nn*.9 for p,nn in zip(s.fino,s.nor)]
    ar=f_arena(s,[p.x for p in fi],[p.y for p in fi]); ag=f_agua(s,[p.x for p in fi],[p.y for p in fi])
    def h(i): return z+(-.3 if ag[i]<0 else 0 if ar[i]<0 else .35)
    for d,dz in((-.9,0),(-.1,-.03),(.5,-.45),(.55,-1.0*alto),(-.7,-1.0*alto)):
        fila=[]
        for i,(p,nn) in enumerate(zip(s.fino,s.nor)):
            g=(.35+.95*(.5+.5*math.sin(i*1.9+s.fase))*(.6+.4*math.sin(i*.7))) if dz<-.9*alto else 0; q=p+nn*d; fila.append((q.x,q.y,h(i)+dz-g*(1 if d>0 else .7)))
        A.append(fila)
    def colf(d,ce): i=d[1]; return tono('agua2' if ag[i]<0 else 'arena' if ar[i]<0 else 'pasto2' if d[0]<2 else 'pasto',ce)
    anillos(m,A,colf); return fi
def choque_isla(s,L,grueso=6,hondo=14):
    zc=s.z+.15-grueso/2; n=len(s.poly)
    for i in range(n):
        a,b=s.poly[i],s.poly[(i+1)%n]; d=b-a; nn=V((d.y,-d.x)).normalized(); q=(a+b)/2-nn*hondo/2; L.append(('box',(q.x,q.y,zc),(d.length+.5,hondo,grueso),math.atan2(d.y,d.x)))
def hacer_isla(s,m,L,paso=4.4,capas=None,circ=None,roca=True):
    fi=labio(m,s,s.z)
    x0,y0,x1,y1=min(p.x for p in fi)-3,min(p.y for p in fi)-3,max(p.x for p in fi)+3,max(p.y for p in fi)+3
    S=[]; fa=lambda X,Y:f_arena(s,X,Y); fg=lambda X,Y:f_agua(s,X,Y)
    S+=curvas(fa,x0,y0,x1,y1,2.2,0)+curvas(fa,x0,y0,x1,y1,2.2,1.3)
    if s.agu: S+=curvas(fg,x0,y0,x1,y1,2.2,0)+curvas(fg,x0,y0,x1,y1,2.2,1.4)
    def clase(X,Y): a=fa(X,Y); g=fg(X,Y); return np.where(g<0,3,np.where(g<1.4,4,np.where(a<0,1,np.where(a<1.3,2,0))))
    CN=['pasto','arena','pasto2','agua2','crema']
    tapa(m,fi,clase,[s.z+.35,s.z,s.z+.35,s.z-.3,s.z+.12],lambda k,ce:tono(CN[k],ce,.13 if k==0 else .05),S,paso)
    if roca: risco(m,s.fino,s.nor,s.z-.9,s.fondo,cono=s.cono,c=s.c,capas=capas)
    choque_isla(s,L)
    for x,y,r in circ or []: L.append(('cyl',(x,y,s.z+.15-3),(2*r-7,2*r-7,6),0))
# ---------- puentes
FARO=1.4     # punta de los postes en puentes bajos: la marea alta llega a -3
def cruce(s,a,b):
    a,b=V(a),V(b); q=[a.lerp(b,k/600) for k in range(601)]; d=dentro(s.poly,[p.x for p in q],[p.y for p in q]); k=max(i for i in range(601) if d[i]); return q[k]
def puente(m,L,A,B,a=None,b=None,w=14,arco=True,hondo=None,col=('madera','madera2'),bola='coral',saca=1.4):
    "tablones de orilla a orilla; cada par de tablones tiene su choque a la misma altura"
    a=a or A.c; b=b or B.c; p=cruce(A,a,b); q=cruce(B,b,a); u=(q-p).normalized(); p=p-u*saca; q=q+u*saca; Lg=(q-p).length; ang=math.atan2(u.y,u.x); v=V((-u.y,u.x))
    n=max(4,round(Lg/2.3)); dz=(B.z-A.z)/n; T=M.Translation((p.x,p.y,0))@M.Rotation(ang,4,'Z'); pl=Lg/n
    zt=lambda i:A.z+.15+dz*(i+.5)
    for i in range(n): m.box((pl*(i+.5),0,zt(i)-.45),(pl-.16,w+R.uniform(-.4,.5),.9),esc(H(col[i%2]),R.uniform(.95,1.06)),.16,m=T)
    g=1 if abs(dz)>.28 else 2 if abs(dz)>.12 else 4 if abs(dz)>.05 else n
    for i in range(0,n,g):
        k=min(n,i+g); c=T@V((pl*(i+k)/2,0,(zt(i)+zt(k-1))/2-.6)); L.append(('box',tuple(c),(pl*(k-i),w,1.2),ang))
    np_=max(2,round(Lg/8)); pz=[]
    for j in range(np_+1):
        x=1.2+(Lg-2.4)*j/np_; z=A.z+(B.z-A.z)*x/Lg; pz.append((x,z))
        for sy in(-1,1):
            y=sy*(w/2+.7)
            if z>-3.4: m.cyl((x,y,z+1.2),.62,4.4,P['blanco'],8,m=T); m.ball((x,y,z+3.7),.95,P[bola] if j%2 else P['amar'],1,m=T)
            else: m.cyl((x,y,z+.8),.62,3.6,P['blanco'],8,m=T); m.cyl((x,y,(z+2.6+FARO)/2),.55,FARO-z-2.6,P['coral'],8,m=T); FAROS.append(T@V((x,y,FARO+.9)))
    for (x0,z0),(x1,z1) in zip(pz,pz[1:]):
        for sy in(-1,1):
            serpiente(m,[(x0+(x1-x0)*t,sy*(w/2+.7),z0+(z1-z0)*t+2.7-1.1*(1-(2*t-1)**2)) for t in(0,.3,.7,1)],.26,4,lambda j,i:P['crema'],T)
            if min(z0,z1)<-3.4:      # segunda cuerda, arriba de la marea alta: marca el puente hundido
                a0,a1=[FARO-.3 if q<-3.4 else q+3.2 for q in(z0,z1)]; serpiente(m,[(x0+(x1-x0)*t,sy*(w/2+.7),a0+(a1-a0)*t-.9*(1-(2*t-1)**2)) for t in(0,.3,.7,1)],.3,4,lambda j,i:P['amar'],T)
    if arco:
        k=14; h0=hondo or (min(A.z,B.z)+15); F=[]; ww=w/2-1.4; pr=[]
        for i in range(k+1):
            t=i/k; z=A.z+(B.z-A.z)*t-.7; e=1.8+(h0-1.8)*abs(2*t-1)**2.6; o=R.uniform(-.5,.5); pr.append((Lg*t,ww+o+.8*abs(2*t-1),z,z-e))
        for i in range(k):
            (x0,w0,a0,b0),(x1,w1,a1,b1)=pr[i],pr[i+1]; m0,m1=(a0*.55+b0*.45),(a1*.55+b1*.45)
            for sy in(1,-1):
                q1=[(x0,sy*w0,a0),(x0,sy*(w0+.7),m0),(x1,sy*(w1+.7),m1),(x1,sy*w1,a1)]; q2=[(x0,sy*(w0+.7),m0),(x0,sy*(w0-.3),b0),(x1,sy*(w1-.3),b1),(x1,sy*(w1+.7),m1)]
                for qq in(q1,q2): F.append(([tuple(T@V(c)) for c in (qq if sy<0 else qq[::-1])],i))
            F.append(([tuple(T@V(c)) for c in((x0,-w0+.3,b0),(x0,w0-.3,b0),(x1,w1-.3,b1),(x1,-w1+.3,b1))],i))
        caras(m,F,lambda d,ce:esc(H(('roca2','roca1','roca3')[d%3]),R.uniform(.96,1.04)))
    A.cam.append(([tuple(a)[:2],tuple(p)],ANC)); B.cam.append(([tuple(b)[:2],tuple(q)],ANC)); RUTAS.append((A.n,B.n,min(A.z,B.z)+.15,Lg)); return p,q,u
RUTAS=[]; ANC=9.5
# ---------- islas
def I_(n,circ,z,fondo,N,c=None,**k): s=isla(n,contorno(circ,c or circ[0][:2],N,fase=len(IS)*2.1),z,fondo,centro=c or circ[0][:2],**k); s.circ=circ; return s
ald=I_('Aldea',[(0,0,54)],0,-15,34)
cas=I_('Cascada',[(-128,8,44),(-148,-24,42)],0,-15,34,(-138,-8))
hon=I_('Hongos',[(125,15,46)],0,-15,30)
car=I_('Caracol',[(0,138,55),(-34,108,36),(34,158,31)],6,-15,36)
mol=I_('Molino',[(-122,118,36)],8,-15,24)
cri=I_('Cristales',[(112,-98,42)],6,-15,28)
ban=I_('Banco',[(5,-122,32)],-7,-15,22,baja=True)
pla=I_('Playa',[(-96,-118,42)],-7,-15,28,baja=True)
arr=I_('Arrecife',[(130,130,28)],-7,-15,20,baja=True)
flo=I_('Flotante',[(80,74,25)],44,16,18,cono=True)
mes=isla('Meseta',rect(-172,-20,-128,22,6),18,13,curva=False,centro=(-150,1)); mes.circ=[]
SH=(4,142)      # centro de la concha del Gran Caracol
# puentes (los que hacen camino ya quedan pintados en el piso)
CP={k:[] for k in('PuentesN','PuentesO','PuentesE','PuentesS')}; pn,po,pe,ps=[mod(k) for k in CP]
puente(pn,CP['PuentesN'],ald,car,(0,0),(0,100))
puente(po,CP['PuentesO'],ald,cas,(0,0),(-100,-3))
puente(pe,CP['PuentesE'],ald,hon,(0,0),(110,13))
puente(pe,CP['PuentesE'],ald,cri,(0,0),(96,-84))
puente(po,CP['PuentesO'],car,mol,(-34,108),(-122,118))
puente(po,CP['PuentesO'],mol,mes,(-122,118),(-150,4))
puente(pe,CP['PuentesE'],hon,cri,(125,-2),(112,-80))
puente(ps,CP['PuentesS'],ald,ban,(0,0),(5,-122))
puente(ps,CP['PuentesS'],ald,pla,(0,0),(-96,-118))
puente(ps,CP['PuentesS'],cas,pla,(-136,-40),(-96,-118))
puente(ps,CP['PuentesS'],pla,ban,(-96,-118),(5,-122))
puente(pe,CP['PuentesE'],ban,cri,(5,-122),(112,-98))
RUTAS.append(('Cascada','Meseta',.15,40))   # la escalera
puente(pn,CP['PuentesN'],car,arr,(20,136),(130,130))
puente(pe,CP['PuentesE'],hon,arr,(126,30),(130,130))
# puente que sube con palanca: sale del mar entre el Caracol y los Hongos
LT=13.9; m=mod('TramoConcha')      # tramo plano: varios suben del mar y forman una escalera
m.box((0,0,-.6),(LT-.15,14,1.2),P['teal'],.3); [m.box((LT*(q-1.5)/4,0,.02),(LT/4-.5,12.6,.2),P['esm2' if q%2 else 'crema'],.06) for q in range(4)]; m.box((0,0,-1.8),(4,15,1.6),P['mor'],.5)
for sy in(-1,1):
    for q in range(5): m.box((0,sy*7.4,.6),(1.5,.8,3.4),P['rosa' if q%2 else 'blanco'],.3,m=M.Translation((0,sy*7.6,-.6))@M.Rotation(rad(-56+28*q),4,'Y')@M.Translation((0,-sy*7.4,.9)),taper=1.2)
PAL=[]
def puente_palanca(g,A,B,a,b,NT,nota,lado=-1):
    p,q,u=puente(Mod('x'),[],A,B,a,b); RUTAS.pop(); A.cam[-1]=(A.cam[-1][0],8); B.cam[-1]=(B.cam[-1][0],8); la=math.atan2(u.y,u.x); L_=(q-p).length/NT; v=V((-u.y,u.x))
    for i in range(NT):
        c=p+u*L_*(i+.5); z=round(A.z+.15+(B.z-A.z)*i/(NT-1),2); I.append(('TramoConcha',M.Translation((c.x,c.y,-14.5))@M.Rotation(la,4,'Z'))); marca('Puerta',g,c.x,c.y,-15.1,la)
        PUERTAS.append(dict(n='TramoConcha',grupo=g,centro=[c.x,c.y,-15.1],giro=la,medida=[LT-.15,14,1.2],recorrido=[0,0,z+14.5],duracion=2.0,nota=nota))
    PAL.extend([(p-u*5+v*11*lado,A.z,g),(q+u*5-v*11,B.z,g)]); return L_
L1=puente_palanca('conchas',car,hon,(26,112),(106,28),6,'6 tramos escondidos bajo el mar; suben y unen el Caracol con los Hongos')
L2=puente_palanca('perlas',mol,ald,(-112,108),(-30,36),6,'6 tramos escondidos bajo el mar; suben y unen el Molino con la Aldea',1); print('modelado: tramos de puente cada',round(L1,1),round(L2,1),'studs')
# caminos y claros
A_=ald; A_.dis+=[(0,0,19)]
A_.cam+=[([(0,0),(26,14),(40,24)],7),([(0,0),(-26,14),(-40,16)],7)]
cas.cam+=[([(-100,-3),(-106,20),(-126,33),(-150,34)],8.5),([(-100,-3),(-106,-16),(-128,-38),(-160,-46),(-178,-40),(-180,-27)],8.5),([(-138,24),(-138,-22)],8.5)]; cas.agu+=[([(-117,-3),(-116,6)],23),([(-114,8),(-100,24),(-88,44)],6)]
mes.cam+=[([(-150,30),(-150,2),(-136,-8),(-136,-24)],8.5)]; mes.agu+=[([(-160,8),(-146,4),(-126,1)],9)]
hon.cam+=[([(110,13),(122,14),(126,30)],8.5),([(122,14),(125,-2)],8.5),([(106,28),(116,16)],8.5)]; hon.dis+=[(120,14,9)]
car.cam+=[([(-34,108),(-10,96),(0,96),(24,100),(50,124),(56,146),(44,160)],8.5),([(0,96),(26,108)],8.5),([(-34,112),(-46,134),(-38,164)],8.5)]
mol.cam+=[([(-122,118),(-104,132)],8.5)]; mol.dis+=[(-118,116,8)]; mol.agu+=[([(-138,140),(-128,120),(-116,106),(-106,84),(-100,74)],7)]
cri.dis+=[(112,-98,15)]; cri.cam+=[([(96,-84),(112,-98)],8.5),([(112,-98),(134,-112)],8.5),([(112,-98),(104,-122)],8.5)]
ban.pas+=[(-10,-138,9),(24,-138,8),(-14,-108,7),(26,-110,6)]; pla.pas+=[(-120,-138,12),(-74,-142,11),(-122,-104,9),(-76,-98,7)]; arr.pas+=[(144,142,9),(118,146,7),(146,118,6)]
flo.dis+=[(80,72,9)]; flo.cam+=[([(80,72),(94,84)],9),([(80,72),(83,56)],9)]
# ---------- modelos que se repiten
def cristal(m,x,y,z,r,h,inc=0,az=0,tw=None,n=6):
    T=M.Translation((x,y,z))@M.Rotation(az,4,'Z')@M.Rotation(inc,4,'Y')@M.Rotation(R.random() if tw is None else tw,4,'Z')
    def colf(d,ce): return mix(H('esm3'),H('esm2'),[.35,.75,.2,.95,.5,.85][d[1]%6]) if d[0]<2 else H('esm')
    anillos(m,[[T@V((q*math.cos(i*2*math.pi/n),q*math.sin(i*2*math.pi/n),zz)) for i in range(n)] for q,zz in((.02,h),(r,h*.72),(r*.8,-1.2))],lambda d,ce:colf((d[0]+(d[1]%2)*0,d[1]+d[0]*2),ce))
def rizo(m,T,r,g,vueltas=1.6,col='teal',n=7,pun='esm2',pasos=11):
    "espiral de helecho o de caracol, parada en el plano XZ"
    k=int(pasos*vueltas); pts=[];rs=[]
    for i in range(k+1):
        t=i/k; a=math.pi-t*vueltas*2*math.pi; q=r*(1-t*.86); pts.append((q*math.cos(a)+r,0,q*math.sin(a))); rs.append(g*(1-.62*t))
    serpiente(m,pts,rs,n,lambda j,i:mix(H(col),H(pun),min(1,j/k)),T)
def arbol(n,al,r,semilla,curva):
    m=mod(n); q=random.Random(semilla); pts=[];rs=[]; k=11
    for i in range(k): t=i/(k-1); pts.append((curva*math.sin(t*2.6),curva*.5*math.sin(t*3.4),al*t-.6)); rs.append(1.25+1.5*(1-t)**5+(.18 if i%2 else 0))
    serpiente(m,pts,rs,8,lambda j,i:P['crema'] if j%3==0 else '#B98AE8' if j%3==1 else '#A274D6')
    top=V(pts[-1]); C=[(0,0,r*.55,r),(r*.62,r*.2,-r*.05,r*.6),(-r*.55,-r*.35,.1*r,r*.55),(0,r*.6,.0,r*.5)]
    for x,y,z,rr in C:
        m.ball(tuple(top+V((x,y,z))),rr,P['pasto'],2,(1,1,.86),.12,smooth=2,fn=lambda f,c:V(mix(mix(H('#1746B8'),H('pasto'),min(1,max(0,.5+.75*f.normal.z))),H('#7CC8FF'),max(0,f.normal.z-.45)*1.1)))
    rizo(m,M.Translation(top+V((-r*.1,0,r*1.32)))@M.Rotation(curva,4,'Z')@M.Rotation(.2,4,'Y'),r*.34,r*.13,n=5,pasos=8)
    for i in range(6): a=i*1.047+q.random(); m.ball(tuple(top+V((math.cos(a)*r*.86,math.sin(a)*r*.86,r*(.15+.35*q.random())))),r*.13,P['esm2'],1)
    COL[n]=[('cyl',(0,0,al/2),(3,3,al),0)]
arbol('ArbolA',24,8.2,1,1.6); arbol('ArbolB',33,9.4,2,-2.2)
m=mod('Helecho'); 
for i,(a,h,r) in enumerate(((.3,15,3.4),(2.3,10.5,2.6),(4.2,12.5,2.9))):
    T=M.Rotation(a,4,'Z'); serpiente(m,[(.5+.8*t*t*2.2,0,h*t-.4) for t in(0,.25,.5,.75,1)],[.95,.75,.65,.6,.62],5,lambda j,i:mix(H('#0E8F8E'),H('teal'),j/4),T); rizo(m,T@M.Translation((.5+1.76,0,h-.4)),r,.62,1.7,n=5,pasos=8)
    for q in range(3): z=h*(.34+.2*q); [m.ball((.7+q*.3,sy*1.5,z),1.3,P['teal'],1,(.35,1.1,.5),m=T) for sy in(-1,1)]
COL['Helecho']=[('cyl',(.4,0,5),(2.6,2.6,10),0)]
m=mod('PlantaLuz')
for a,h,r in((0,4.6,1.25),(2.1,3.3,.95),(4,2.5,.8)):
    T=M.Rotation(a,4,'Z'); serpiente(m,[(.2+.9*t*t,0,h*t-.2) for t in(0,.4,.7,1)],[.32,.24,.22,.22],4,lambda j,i:P['mor2'],T); m.ball((1.1,0,h+.5),r,P['amar'],2 if a==0 else 1,(1,1,1.15),m=T,smooth=2,fn=lambda f,c:V(mix(H('#FF9F3C'),H('#FFF6B0'),.5+.5*f.normal.z))); m.cyl((1.1,0,h+.5+r*1.02),r*.62,r*.5,P['mor'],8,r2=.1,m=T)
for i in range(6): a=i*1.05; m.cyl((.95*math.cos(a),.95*math.sin(a),.35),.55,1.9,P['mor'],5,r2=.08,rot=(0,rad(66),a),smooth=False)
def casa(n,r,col,techo):
    "tres pisos redondos con dos franjas parejas (anillos cerrados, orilla limpia) y techo de concha con alero"
    m=mod(n); al=r*1.45; k=26; rr=lambda t:r*(1-t**2.3)**.62; L_=[]
    for a,b,co in((.56,.41,0),(.41,.345,1),(.345,.185,0),(.185,.12,1),(.12,0,0)):     # de arriba a abajo
        for q in((0,.25,.5,.75,1) if not co else (0,1)): t=a+(b-a)*q; L_.append((rr(t)*(1.0 if co else .955+.075*math.sin(math.pi*q)**.7),t,co))
    A=[[V((f*math.cos(2*math.pi*i/k),f*math.sin(2*math.pi*i/k),.2+al*t)) for i in range(k)] for f,t,_ in L_]
    anillos(m,A,lambda d,c:H(col) if L_[d[0]][2] and L_[d[0]+1][2] else H('blanco'))
    n2=24; A=[]
    for j,(q,z) in enumerate(((.03,1.2),(.17,1.13),(.44,1.0),(.74,.85),(.9,.69),(.97,.575),(.95,.52),(.78,.545))): A.append([V((q*r*(1+(.05 if i%2 else -.03)*(0<j<7))*math.cos(2*math.pi*i/n2),q*r*(1+(.05 if i%2 else -.03)*(0<j<7))*math.sin(2*math.pi*i/n2),.2+al*z)) for i in range(n2)])
    cl=mix(H(techo),H('blanco'),.45); anillos(m,A,lambda d,c:H('crema') if d[0]==6 else H('blanco') if d[0]==5 else H(techo) if (d[1]//2)%2 else cl)
    rizo(m,M.Translation((-r*.02,0,al*1.19))@M.Rotation(.2,4,'Y'),r*.17,r*.075,1.4,techo,5,'crema',pasos=8)
    m.cyl((0,0,.35),r*1.06,.9,P['roca2'],26,bev=.25)
    e=min(1,r/8.2); dy=-r*.95; T=M.Translation((0,dy,0))@M.Scale(e,4)      # puerta
    arc=[(-2.1,0),(2.1,0)]+[(2.1*math.cos(a),3.4+2.1*math.sin(a)) for a in [math.pi*q/8 for q in range(9)]]
    K=T@M.Rotation(math.pi/2,4,'X'); m.ext([(x*1.3,y*1.13) for x,y in arc],2.4,H(col),K@M.Translation((0,0,-1.2)),.15); m.ext(arc,.3,P['marino'],K@M.Translation((0,0,1.15)),.0); m.toro((0,-1.5,3.3),.85,.2,P['amar'],14,5,rot=(math.pi/2,0,0),m=T); m.ball((1.35,-1.55,2.2),.24,P['amar'],1,m=T)
    for q in range(5): a=rad(-60+30*q); m.box((0,0,1.5),(1.3,.7,2.8),H(col) if q%2 else H('blanco'),.25,m=M.Translation((0,-r*1.04,al*.6))@M.Rotation(rad(-14),4,'X')@M.Rotation(a,4,'Y'),taper=1.3)
    m.cyl((0,dy-1.7,.4),3.1,.5,P['crema'],16,bev=.12)
    for a in(52,-52,130,-130):           # ventanas redondas, por fuera de la pared
        z=al*.3; W=M.Rotation(rad(a),4,'Z')@M.Translation((0,-rr(.3)*1.02,z))@M.Rotation(rad(-9),4,'X'); m.toro((0,-.1,0),r*.17,r*.048,H(col),13,5,rot=(math.pi/2,0,0),m=W); m.cyl((0,-.05,0),r*.155,.35,'#FFE27A',14,rot=(math.pi/2,0,0),m=W)
        for q_ in(0,1): m.box((0,-.3,0),(r*.31,.12,.16),H('blanco'),0,rot=(0,q_*math.pi/2,0),m=W)
    cy=lambda q,a,b:('cyl',(0,0,.2+al*(a+b)/2),(2*r*q,2*r*q,al*(b-a)),0)
    COL[n]=[('cyl',(0,0,.35),(2.12*r,2.12*r,.9),0),cy(.96,0,.52),cy(.95,.52,.64),cy(.88,.64,.76),cy(.68,.76,.88),cy(.45,.88,1.02),cy(.2,1.02,1.16),('box',(0,dy-.6,2.6*e),(5.4*e,2.4,5.4*e),0)]
casa('CasaA',9,'coral','esm'); casa('CasaB',6.6,'teal','coral'); casa('CasaC',7.4,'amar','mor')
m=mod('HongoTramp'); torno(m,[(.02,2.0),(2,1.95),(3.6,1.6),(4.4,.95),(4.3,.45),(1.9,.2),(1.6,-.4)],18,lambda d,c:P['rosa'] if d[0]<3 else '#E0569F' if d[0]==3 else P['crema'])
for i in range(6): a=i*1.047; m.ball((2.9*math.cos(a),2.9*math.sin(a),1.72),.55,P['blanco'],1,(1,1,.35))
m.toro((0,0,1.98),1.3,.16,P['amar'],20,6); COL['HongoTramp']=[('cyl',(0,0,.75),(8.4,8.4,2.1),0)]
m=mod('Geiser')
torno(m,[(2.0,1.0),(2.7,1.35),(3.6,1.0),(4.5,.2),(4.9,-.5)],20,lambda d,c:H('roca4') if d[0]==1 else H('roca2') if d[0]==2 else H('crema')); m.cyl((0,0,.75),2.3,.3,P['esm2'],18,smooth=False)
for i in range(7): a=i*.9; m.ball((4.4*math.cos(a),4.4*math.sin(a),.3),.8+.3*(i%3),P['roca1' if i%2 else 'roca4'],1,(1,1,.8),.3)
COL['Geiser']=[('cyl',(0,0,.35),(6.6,6.6,1.6),0)]
m=mod('Chorro'); torno(m,[(.02,7.4),(1.1,7.1),(1.7,6.2),(1.2,5.0),(.9,3.0),(1.1,.6)],12,lambda d,c:H('espuma') if d[0]<3 else H('agua2'))
for i in range(6): a=i*1.05; m.ball((1.5*math.cos(a),1.5*math.sin(a),5.6+.6*(i%2)),.62,P['espuma'],1)
m=mod('Llegada'); m.anillo((0,0,.1),3.1,4,.4,P['amar'],n=18); m.anillo((0,0,.1),1.2,2,.4,P['coral'],n=14)
for i in range(4): m.box((2.55*math.cos(i*1.571),2.55*math.sin(i*1.571),.3),(.9,.5,.4),P['blanco'],.1,(0,0,i*1.571))
m=mod('Poste'); serpiente(m,[(0,0,-.5),(0,0,3),(0,0,6),(0,0,9.2)],[.95,.7,.62,.6],10,lambda j,i:P['blanco'] if j%2 else P['coral']); rizo(m,M.Translation((0,0,9.2))@M.Rotation(math.pi/2,4,'Z'),1.5,.55,1.4,'amar',8,'crema'); m.cyl((0,0,.3),2.6,.6,P['marino'],20,bev=.15); m.toro((0,0,.62),1.9,.16,P['amar'],20,6); COL['Poste']=[('cyl',(0,0,4.5),(1.6,1.6,9),0)]
m=mod('Palanca'); m.cyl((0,0,.6),2.0,1.4,P['marino'],18,bev=.25); m.toro((0,0,1.3),1.45,.2,P['amar'],20,6); m.box((0,0,1.6),(1.5,2.6,.9),P['mor'],.25); m.tubo([(0,0,1.8),(1.6,0,5.2)],.3,P['blanco'],8); m.ball((1.7,0,5.5),.85,P['coral'],2)
rizo(m,M.Translation((-1.6,1.9,1.4)),.7,.3,1.4,'rosa',6,'crema'); COL['Palanca']=[('cyl',(0,0,1),(4,4,2.2),0)]
m=mod('Parada')     # caracola de viaje: concha abanico abierta por el frente y los lados
m.cyl((0,0,.0),7.6,1.0,P['blanco'],32,bev=.25); m.cyl((0,0,.45),6.4,.3,P['teal'],32,bev=.1); m.toro((0,0,.6),4.6,.2,P['amar'],32,6); m.toro((0,0,.6),2.2,.2,P['amar'],24,6)
for q in range(11):
    a=rad(-80+16*q); L_=15.5-abs(q-5)*.75; T=M.Translation((0,6.9,.6))@M.Rotation(a,4,'Y'); c_=P['rosa'] if q%2 else P['blanco']
    serpiente(m,[(0,-.2,0),(0,.9,L_*.35),(0,.7,L_*.7),(0,-1.4,L_*.93),(0,-2.6,L_)],[.7,1.35,1.95,2.0,.9],6,lambda j,i,c_=c_:c_ if j<4 else P['coral'],T)
for sx in(-1,1): m.cyl((sx*6.6,2.6,3),.8,6,P['blanco'],10,bev=.1); rizo(m,M.Translation((sx*6.6-1.1*(sx<0)*0-1.0,2.6,6.2)),1.1,.5,1.5,'amar',7,'crema')
m.ball((0,5.2,2.2),1.7,P['esm2'],2); COL['Parada']=[('cyl',(0,0,.1),(15.2,15.2,.9),0),('box',(0,7.2,7),(17,2.4,14),0),('cyl',(-6.6,2.6,3),(1.7,1.7,6),0),('cyl',(6.6,2.6,3),(1.7,1.7,6),0)]
for k_,txt in enumerate('123'): 
    q=mod('Numero'+txt); q.cyl((0,0,0),1.9,.6,P['marino'],24,rot=(math.pi/2,0,0),bev=.12); q.texto(txt,3,.4,P['amar'],M.Translation((0,-.35,0))@M.Rotation(math.pi/2,4,'X'),.06)
m=mod('Racimo'); 
for x,y,r,h,i_,az in((0,0,2.3,11,0,0),(2.4,.8,1.5,7.5,.35,.3),(-1.9,1.4,1.4,6.6,.4,2.5),(-.6,-2.3,1.6,8,.3,-1.8),(2,-1.9,1,4.6,.6,-.7),(-2.6,-.9,.9,4,.7,3.4)): cristal(m,x,y,0,r,h,i_,az)
for i in range(7): a=i*.9; m.ball((3.5*math.cos(a),3.5*math.sin(a),.1),1.0,P['roca2'],1,(1.2,1,.7),.3,smooth=False)
COL['Racimo']=[('cyl',(0,0,3.6),(6.4,6.4,7.4),0)]
m=mod('ArcoRoca'); k=16; pts=[(11*math.cos(math.pi*i/k),0,-1+15*math.sin(math.pi*i/k)) for i in range(k+1)]
serpiente(m,pts,[3.1+.8*abs(i-8)/8+(.45 if i%2 else -.2) for i in range(k+1)],9,lambda j,i:esc(H(('roca1','roca2','roca4','roca2','roca3')[j%5]),R.uniform(.96,1.04)),smooth=False)
for i in range(4,13): p=pts[i]; m.ball((p[0]*1.08,0,p[2]+2.6),2.1,P['pasto'],1,(1.1,1.3,.55),.2,fn=lambda f,c:V(mix(H('pasto3'),H('pasto2'),.5+.5*f.normal.z)))
for x,a in((-7,-.5),(8,.6),(1.5,.1)): cristal(m,x,0,13.6-abs(x)*.5,.9,4.4,a,0)
COL['ArcoRoca']=[('box',(sx*10.8,0,3.5),(6.4,6,9),0) for sx in(-1,1)]+[('box',(sx*8.4,0,9.6),(5.4,5.6,4.6),0) for sx in(-1,1)]+[('box',(0,0,14),(13,5.6,5),0)]
m=mod('Medusa'); torno(m,[(.02,3),(1.5,2.75),(2.7,1.9),(3.2,.6),(3.0,-.1),(2.2,.3),(.02,.7)],14,lambda d,c:P['rosa'] if d[0]<2 else P['mor'] if d[0]==2 else '#FFD3EE' if d[0]==3 else P['mor2'])
for i in range(6): a=i*1.047; serpiente(m,[(2.1*math.cos(a)*(1-.1*t),2.1*math.sin(a)*(1-.1*t)+.5*math.sin(t*2+i),.2-1.5*t) for t in range(5)],[.32,.28,.24,.18,.08],5,lambda j,i:'#FFD3EE')
for i in range(5): a=i*1.257; m.ball((1.7*math.cos(a),1.7*math.sin(a),2.55),.42,P['amar'],1,(1,1,.5))
m=mod('Islita'); m.ball((0,0,.2),4.6,P['pasto'],2,(1,1,.3),.1,fn=lambda f,c:V(mix(H('pasto'),H('pasto2'),max(0,f.normal.z)))); m.cyl((0,0,-3.4),4.2,6.8,P['roca1'],9,r2=4.3,smooth=False,rot=(math.pi,0,0)) if 0 else torno(m,[(4.4,.1),(3.7,-1.4),(3.9,-2.4),(2.4,-4.4),(2.3,-5.4),(.05,-8)],10,lambda d,c:P[('roca2','roca1','roca4','roca1','roca3')[d[0]]],smooth=False)
cristal(m,-1,.5,1,1.1,5.5,.1,0); cristal(m,.9,-.5,1,.7,3.4,.35,0); rizo(m,M.Translation((1.8,.8,1))@M.Rotation(1,4,'Z'),1.2,.4,1.5)
m=mod('Nube'); q=random.Random(5)
for i in range(6): x=-12+i*4.9; h=1-abs(i-2.4)/3.4; m.ball((x,q.uniform(-2,2),h*2.2),3.6+3.8*h,'#FFFFFF',2,(1.15,1,.82),.08,smooth=2,fn=lambda f,c:V(mix(H('#CFF5C8'),H('#FFFFFF'),min(1,.55+.6*f.normal.z))))
for i,(r,h) in enumerate(((15,64),(20,44),(11,84))):      # picos lejanos
    m=mod('Pico%d'%(i+1)); C=contorno([(0,0,r)],(0,0),14,r*.09,i); s=isla('pico',C,h,-15); IS.pop('pico'); s.pas=[]; fi=labio(m,s,h,1.6); caras(m,[(tuple((p.x,p.y,h+.35) for p in (fi[k],fi[(k+1)%len(fi)],V((0,0)))),0) for k in range(len(fi))],lambda d,c:P['pasto']); risco(Mod('x'),s.fino[::2],s.nor[::2],h-1.6,-15,.5,.1+.03*i,capas=int(h/9)+3)   # (solo gasta el mismo azar que antes)
    with azar(20+i): risco(m,s.fino[::2],s.nor[::2],h-1.6,-15,.5,.1+.03*i,capas=int(h/14)+3)
    for x,y,k in((r*.2,r*.2,1),(-r*.4,-r*.2,.75)): m.cyl((x,y,h+8*k),.8*k,17*k,'#A274D6',7,bev=0); m.ball((x,y,h+18*k),5.4*k,P['pasto'],2,(1,1,.88),.1,smooth=2,fn=lambda f,c:V(mix(H('#1746B8'),H('pasto2'),.5+.5*f.normal.z)))
    cristal(m,r*.8,-r*.7,h*.35,2.4,13,.7,-.7); cristal(m,-r*.9,-r*.6,h*.6,2,10,.8,-2.4)
# ---------- islas con su relieve
CI={}
for n in('Aldea','Cascada','Hongos','Caracol','Molino','Cristales','Banco','Playa','Arrecife','Flotante'): CI[n]=[]; hacer_isla(IS[n],mod('Isla'+n),CI[n],circ=IS[n].circ); COL['Isla'+n]=CI[n]; I.append(('Isla'+n,M()))
for k in CP: COL[k]=CP[k]; I.append((k,M()))
ALTOS=[(2,-40,15),(-3,-20,16),(-9,0,16),(-10,20,19),(-13,38,19),(-20,60,24),(-34,84,24),(10,34,13),(12,-22,12),(96,74,14),(84,72,13)]   # aquí no van árboles: tapan la vista
OBS=[]   # (x,y,r) cosas en el piso: nada se encima
LIN=[]   # tirolesas: que no crucen copas
def obs(x,y,r): OBS.append((x,y,r))
def usa(n,x,y,z,rz=0,s=1,r=4): pon(n,x,y,z,rz,s); obs(x,y,r)
# ---- aldea
F_=mod('Fuente'); F_.cyl((0,0,.6),7,1.6,P['roca2'],32,bev=.35); F_.cyl((0,0,1.35),6.1,.3,P['agua2'],32,smooth=False); F_.cyl((0,0,2.2),3,2.4,P['blanco'],24,bev=.35)
for i in range(8): a=i*math.pi/4; F_.ball((6.5*math.cos(a),6.5*math.sin(a),1.6),.85,P['coral' if i%2 else 'amar'],1,(1,1,.7))
cristal(F_,0,0,3.2,2.3,13); 
for i in range(5): a=i*1.257; cristal(F_,1.7*math.cos(a),1.7*math.sin(a),3.1,1,6.5+i%2*1.5,.4,a)
r_=8.2
while r_<18.4:
    n_=int(2*math.pi*r_/6); 
    for i in range(n_): F_.anillo((0,0,-.1),r_+.1,r_+3.2,.3,esc(H(('arena2','crema','roca4')[int(r_/3.4)%3]),R.uniform(.97,1.04)),2*math.pi*(i+.02*0)/n_+.12/r_,2*math.pi*(i+1)/n_-.12/r_,3)
    r_+=3.4
COL['Fuente']=[('cyl',(0,0,1),(14,14,2),0),('cyl',(0,0,5),(6,6,9),0)]; usa('Fuente',0,0,0,r=19)
for n,x,y,r in(('CasaA',28,29,9),('CasaA',-29,29,9),('CasaC',39,-13,7.4),('CasaC',-38,-14,7.4),('CasaB',18,-37,6.6)): usa(n,x,y,.2,math.atan2(y,x)-math.pi/2,r=r+3); ald.dis.append((x*.8,y*.8,3))
# ---- Gran Caracol
S_=mod('Concha'); G=40; zr=lambda t:6+16*min(t,2); ro=lambda t:42-9*t; F=[]; TH=rad(-60)
PER=((-1.7,0),(-1.6,.3),(-.4,.4),(.5,0),(1.5,-3),(1.8,-7),(.6,-11),(-2.4,-14.5),(-5.2,-16.2))
def sec(t):
    a=TH+2*math.pi*t; z=zr(t); r=ro(t); hondo=(z-5.7) if t<1 else (z-zr(t-1)+.2); k=min(1,max(.01,hondo/16.2)); o=[]
    ins=[-14,-10,-6] if t<2 else [-r+.01,-r*.7,-r*.35]
    for d in ins: o.append((r+d,z+.02))
    for d,h in PER: o.append((r+(d if h>=0 else d*k if d>0 else d*(k if t<1 else 1)),z+(h if h>=0 else h*k)))
    return [V((SH[0]+q*math.cos(a),SH[1]+q*math.sin(a),h)) for q,h in o]
SE=[sec(i/G) for i in range(3*G+1)]
for i in range(3*G):
    for j in range(len(SE[0])-1): F.append(((SE[i][j],SE[i][j+1],SE[i+1][j+1],SE[i+1][j]),(i,j)))
def col_concha(d,c):
    i,j=d
    if j<3: return esc(H('crema' if (i//2)%2 else 'arena'),R.uniform(.98,1.03))
    if j<5: return H('amar')
    if j==5: return H('coral')
    k=(i//2)%5; return H('mor') if j>=9 else (H('coral') if k==0 else mix(H('roca4'),H('coral'),.35) if k==1 else H('blanco') if k<4 else H('crema'))
caras(S_,F,col_concha,True); C_=[]
st=25
for i in range(3*st):
    t=(i+.5)/st; a=TH+2*math.pi*t; r=ro(t); z=zr(t); u=V((math.cos(a),math.sin(a))); an=lambda q:2*math.pi*q/st*1.04
    def caja(r0,r1,z0,z1): q=(r0+r1)/2; C_.append(('box',(SH[0]+u.x*q,SH[1]+u.y*q,(z0+z1)/2),(r1-r0,an(r1),z1-z0),a))
    if t<1: caja(r-14,r,4,z)
    elif t<2: caja(r-14,r,z-3.6,z); caja(r-12,r-5,zr(t-1)-1,z-3)
    else:
        caja(6,r,34.4,38)
        caja(r-10,r-5,zr(t-1)-1,36)
C_.append(('cyl',(*SH,36),(30,30,4),0)); COL['Concha']=C_; I.append(('Concha',M())); obs(*SH,46)
def capsulas(L,vox,suav,ratio=.3):
    b=bmesh.new()
    for p,q,r1,r2 in L:
        p,q=V(p),V(q); d=q-p; n=max(2,int(d.length/(min(r1,r2)*.35))+1)
        for i in range(n+1):
            t=i/n; tmp=bmesh.new(); bmesh.ops.create_icosphere(tmp,subdivisions=2,radius=r1+(r2-r1)*t); me=bpy.data.meshes.new('q'); tmp.transform(M.Translation(p+d*t)); tmp.to_mesh(me); tmp.free(); b.from_mesh(me); bpy.data.meshes.remove(me)
    me=bpy.data.meshes.new('h'); b.to_mesh(me); b.free(); o=bpy.data.objects.new('h',me); bpy.context.collection.objects.link(o)
    x=o.modifiers.new('r','REMESH'); x.mode='VOXEL'; x.voxel_size=vox; x=o.modifiers.new('s','SMOOTH'); x.factor=.5; x.iterations=suav; x=o.modifiers.new('d','DECIMATE'); x.ratio=ratio
    d=bpy.context.evaluated_depsgraph_get(); me=bpy.data.meshes.new_from_object(o.evaluated_get(d)); b=bmesh.new(); b.from_mesh(me); bpy.data.objects.remove(o); return b
B_=mod('Caracol'); HD=V((-34,89,29))
B_.add(capsulas([((-10,124,9),(-24,106,9.5),8,8.5),((-24,106,9.5),(-33,96,14),8.5,7.6),((-33,96,14),(-34,92,26),7.4,7.6),(tuple(HD),tuple(HD+V((0,-3,-1.5))),9.4,8.6),((31,169,6.4),(45,180,5.6),3.6,1.4),((-39,90,34),(-43,86,45),1.9,1.7),((-29,90,34),(-25,86,45),1.9,1.7)],.8,8),M(),P['piel'],2,fn=lambda f,c:V(mix(H('piel'),H('piel2'),min(1,max(0,(-f.normal.y-.25)*1.6))*(1 if f.calc_center_median().z<24 and f.calc_center_median().y<110 else 0))))
for sx,ex in((-1,-43.4),(1,-24.6)):
    B_.ball((ex,85.4,47.4),4.3,P['blanco'],3); B_.ball((ex+.4,81.9,47),2.6,P['esm'],3,(1,.5,1)); B_.ball((ex+.5,80.9,46.9),1.7,'#1B2350',3,(1,.45,1)); B_.ball((ex-.4,80.2,48),.62,'#FFFFFF',1)
    B_.ball((HD.x+sx*6.6,81.6,25.5),2.0,P['coral'],2,(1,.4,.7))
serpiente(B_,[(HD.x+x,86.25-math.sqrt(74-(23.6+x*x*.11-27.5)**2-x*x),23.6+x*x*.11) for x in(-5,-3.6,-2,0,2,3.6,5)],[.3,.5,.55,.58,.55,.5,.3],7,lambda j,i:'#8E3B2E')
for i in range(5): cristal(B_,-33.5+(i-2)*.4,96.5+i*.4,36-i*4.2+(2.4 if i==0 else 0),1.3,5.5,.9,math.pi/2,0) if i else None
COL['Caracol']=[('cyl',(-24,106,9),(17,17,17),0),('cyl',(-33.5,94,18),(16,16,36),0),('box',(37.5,174,6.5),(15,6,5),rad(40))]; I.append(('Caracol',M())); obs(-24,106,12); obs(-34,93,12); obs(38,174,8)
E_=mod('Esmeralda'); cristal(E_,0,0,0,7.6,17,0,0,0); anillos(E_,[[V((q*math.cos(i*math.pi/3),q*math.sin(i*math.pi/3),z)) for i in range(6)] for q,z in((6.08,-1.2),(.02,-15))],lambda d,c:mix(H('esm3'),H('esm2'),[.8,.3,.65,.15,.9,.4][d[1]]))
I.append(('Esmeralda',M.Translation((*SH,62))@M.Scale(1.15,4)))
m=mod('AroEsmeralda'); m.toro((0,0,0),13,.7,P['amar'],40,6); [cristal(m,13*math.cos(i*1.047),13*math.sin(i*1.047),0,1.1,4,0,0) for i in range(6)]; I.append(('AroEsmeralda',M.Translation((*SH,62))@M.Rotation(.25,4,'X')))
# ---- cascada, meseta, cueva y escalera
K_=mod('Risco'); CK=[]; hacer_isla(mes,K_,CK,roca=False); 
und=[p-n*.4 for p,n in zip(mes.fino,mes.nor)]
risco(K_,mes.fino,mes.nor,17.1,13.2,.3,0,capas=2); caras(K_,[(tuple((p.x,p.y,13.3) for p in (und[(k+1)%len(und)],und[k],V((-150,1)))),0) for k in range(len(und))],lambda d,c:P['roca3'])
atr=denso(rect(-172,-20,-148,22,5),4); risco(Mod('x'),atr,normales(atr),13.6,-.5,.4,.06,capas=6,GR=1.2)   # (solo gasta el mismo azar que antes)
with azar(31):      # tres macizos de roca dejan una sala (22 de ancho) y un túnel de 11 que sale al otro lado
    for a,b,c,d in((-172,10,-148,22),(-172,-20,-148,-12),(-172,-1,-160,10)): q=denso(rect(a,b,c,d,2.5),3.2); risco(K_,q,normales(q),13.6,-.5,.35,.0,capas=6,GR=.7)
CK[:]=[('box',(-150,1,15.65),(43,34,5),0),('box',(-150,1,15.65),(33,41,5),0),('box',(-160,16,6.6),(23.2,11.6,13.6),0),('box',(-160,-16,6.6),(23.2,7.6,13.6),0),('box',(-166,4.6,6.6),(11.4,11,13.6),0)]
for x,y in((-131.5,-16),(-131.5,18)):
    serpiente(K_,[(x,y,-.6),(x+.3,y,3),(x-.2,y,6.5),(x+.2,y,10),(x,y,14)],[3.6,2.9,3.1,2.8,3.8],9,lambda j,i:esc(H(('roca1','roca2','roca4','roca2')[j%4]),R.uniform(.96,1.04)),smooth=False); CK.append(('cyl',(x,y,6.8),(6.2,6.2,14),0)); obs(x,y,6)
for i,(y,h,s_) in enumerate(((-15,9,1.3),(-9,12,1.7),(-4,6,1),(7,13,1.8),(12,8,1.2),(17,6,1))): cristal(K_ if abs(y)>11 else Mod('x'),-148.2,y,.2+i%2*2,1.2*s_,h*.75,.55,0)
ne=20; e0,e1=-173,-133          # escalera a la meseta: pasa como arco sobre la salida sur de la cueva
for i in range(ne):
    x=e0+(e1-e0)*(i+.5)/ne; z=.15+18*(i+1)/ne-.02*(i==ne-1); c_=esc(H('crema' if i%2 else 'roca4'),R.uniform(.97,1.03)); K_.box((x,-27.2,z-.6),(2.06,14.2,1.2),c_,.14); CK.append(('box',(x,-27.2,z-1.2),(2.04,14,2.4),0))
    if x<-149.5 and i: K_.box((x,-27.2,(z-1.2)/2-.2),(2.02,13,z-1.0),esc(H(('roca1','roca2','roca3')[i%3]),R.uniform(.97,1.03)),0); CK.append(('box',(x,-27.2,z/2-1),(2,13,max(.4,z-1.6)),0))
    elif i: K_.box((x,-27.2,z-2.0),(2.02,13,1.8),H(('roca1','roca2')[i%2]),0)
K_.box((-130.4,-27.2,17.4),(5.6,14.2,1.5),P['crema'],.2); CK.append(('box',(-130.4,-27.2,17.35),(5.4,14,1.6),0)); K_.cyl((-130.6,-32,8),2.0,17,P['roca2'],9,smooth=False); K_.cyl((-130.6,-22.6,8),2.0,17,P['roca1'],9,smooth=False)
for y in(-32,-22.6): CK.append(('cyl',(-130.6,y,8),(3.8,3.8,16.6),0)); obs(-130.6,y,4)
for q in range(6):
    x=e0+1+(e1-e0)*q/5; z=.2+18*q/5; K_.cyl((x,-34.6,z+1.4),.55,4.4,P['blanco'],8); K_.ball((x,-34.6,z+3.8),.9,P['esm' if q%2 else 'amar'],1)
COL['Risco']=CK; I.append(('Risco',M())); obs(-152,-27,20); obs(-160,1,20)
W_=mod('Cascada'); k=26; A=[]     # cortina de agua, por delante de la cueva
an_=lambda i,z:-10.5+22*i/k+(.9 if z<6 else .0)*math.sin(i*2.3)+(i/k-.5)*(18-z)*.12
for x,z in((-133,17.78),(-129.5,17.95),(-127.3,17.7),(-126.4,16.4),(-125.9,12),(-125.5,7),(-125.1,3),(-124.8,-.2)): A.append([(x+.7*math.sin(i*1.35)*(z<17.5)+.35*math.sin(i*2.9+z),an_(i,z),z+(.5*math.sin(i*1.9) if 2<z<13 else 0)) for i in range(k+1)])
tr=[random.Random(3).random()]+[random.Random(q*7).random() for q in range(k)]
anillos(W_,A,lambda d,c:mix(H('agua2'),H('espuma'),.9) if tr[d[1]]>.72 or d[0]>5 else mix(H('agua'),H('agua2'),tr[d[1]]*1.3 if tr[d[1]]<.72 else 1),True,False); anillos(W_,[[(x-.7,y,z) for x,y,z in reversed(f)] for f in A[1:]],lambda d,c:H('agua2'),True,False)
for i in range(9): W_.ball((-127.6+R.uniform(-.5,.5),-9.6+2.5*i,18),R.uniform(.7,1.2),P['espuma'],1,(1.2,1,.5))
for i in range(15): W_.ball((-124.4+R.uniform(-.8,1.8),-11.5+1.7*i,.1),R.uniform(1.2,2.1),P['espuma'],2,(1,1,.65))
I.append(('Cascada',M())); obs(-117,2,14)
sx_=cruce(cas,(-114,8),(-88,44)); m=mod('CaidaMar')      # chorros que caen de una isla al mar (se repite)
A=[[(x+.3*math.sin(i*2),-3+6*i/6,z) for i in range(7)] for x,z in((-1.4,-.22),(.5,-.3),(1.4,-1.2),(1.8,-5),(2.1,-12))]; anillos(m,A,lambda d,c:H(('espuma','agua2','agua')[d[1]%3]),True,False)
for i in range(6): m.ball((2.5,-3+1.2*i,-10),1.3,P['espuma'],1,(1,1,.6))
pon('CaidaMar',*(sx_+(V((-88,44))-V((-114,8))).normalized()*.2),0,math.atan2(36,26))
# ---- hongos grandes con techo pisable
HG=mod('Hongos'); CH=[]; LH=[(145,37,6,10.5),(158,18,10.5,9.5),(150,-7,15,10),(129,-22,19.5,12.5)]
def hongo(m,x,y,z,r,col,col2,L=None,z0=0):
    torno(m,[(.02,z),(r*.55,z-.02),(r*.9,z-.12),(r*1.0,z-1.0),(r*1.02,z-2.4),(r*.93,z-3.1),(r*.55,z-2.2),(r*.24,z-1.9)],26,lambda d,c:H(col) if d[0]<2 else H(col2) if d[0]<4 else H('crema') if d[1]%2 else H('roca4'),M.Translation((x,y,0)))
    q=r*.24; serpiente(m,[(x,y,z-1.7),(x,y,z0+(z-z0)*.6),(x,y,z0+(z-z0)*.25),(x,y,z0-.6)],[q*1.05,q*.9,q*1.05,q*1.5],12,lambda j,i:H('crema') if j%2 else H('blanco')); m.toro((x,y,z0+(z-z0)*.62),q*1.25,q*.3,P['blanco'],16,6)
    for i in range(7): a=i*.898+x; d=r*(.45 if i%2 else .76); m.cyl((x+d*math.cos(a),y+d*math.sin(a),z+.02),r*(.13 if i%2 else .1),.16,P['blanco'],12,smooth=False)
    if L is not None: L.append(('cyl',(x,y,z-1.3),(2*r*.97,2*r*.97,2.6),0)); L.append(('cyl',(x,y,(z+z0)/2-1.3),(q*2.3,q*2.3,z-z0-2.4),0)); obs(x,y,q*1.5+1)
for (x,y,z,r),(a,b) in zip(LH,(('mor','mor2'),('coral','#D94A44'),('rosa','#D95AA6'),('mor','mor2'))): hongo(HG,x,y,z,r,a,b,CH)
for x,y,z,r,a,b in((94,38,9,4.5,'coral','#D94A44'),(100,-20,12,5,'rosa','#D95AA6'),(90,-10,6,3,'mor','mor2'),(147,54,8,4,'coral','#D94A44'),(163,34,5,2.6,'rosa','#D95AA6')): hongo(HG,x,y,z,r,a,b,CH)
COL['Hongos']=CH; I.append(('Hongos',M()))
# ---- molino de agua
T_=mod('Molino'); mx,my=-131,109; torno(T_,[(.02,31),(2,30.6),(5.2,27.5),(7.6,24),(8.4,22.6),(7.2,22.2),(6.6,16),(7.2,9),(8.2,3),(8.8,0),(8.9,-.8)],28,lambda d,c:H('mor') if d[0]<3 else H('mor2') if d[0]<5 else (H('blanco') if (d[1]//2)%7 else H('roca4')),M.Translation((mx,my,8)))
for z in(10.5,18): T_.toro((mx,my,8+z),7.15,.5,P['coral'],30,6)
rizo(T_,M.Translation((mx-.6,my,38.6)),2,.8,1.6,'amar',8,'crema')
wx,wy=-119.5,103.5; an=math.atan2(-6.5,-1.5)   # la rueda mira a la aldea
wa=math.atan2(wy-my,wx-mx); wd=V((math.cos(wa),math.sin(wa))); T_.cyl((mx+wd.x*8,my+wd.y*8,20),1.1,9,P['madera2'],12,rot=(0,math.pi/2,wa))
for z,a in((14,-2.2),(14,-1.35),(22,-1.8)): 
    W=M.Translation((mx,my,8+z-3))@M.Rotation(a+math.pi/2,4,'Z')@M.Translation((0,-6.9,0)); T_.toro((0,0,0),1.3,.35,P['amar'],16,6,rot=(math.pi/2,0,0),m=W); T_.cyl((0,.1,0),1.2,.4,'#FFE27A',14,rot=(math.pi/2,0,0),m=W)
D=M.Translation((mx,my,8))@M.Rotation(rad(-52)+math.pi/2+rad(-38),4,'Z')@M.Translation((0,-8.3,0)); T_.box((0,0,2.6),(4.6,1.6,5.6),P['coral'],.4,m=D); T_.box((0,-.5,2.4),(3.2,1.2,4.4),P['marino'],.3,m=D)
COL['Molino']=[('cyl',(mx,my,8+11),(17,17,23),0)]; I.append(('Molino',M())); obs(mx,my,11)
m=mod('Rueda')     # gira sobre su eje X
for x in(-2.2,2.2): m.toro((x,0,0),9.2,.6,P['madera'],32,6,rot=(0,math.pi/2,0)); m.toro((x,0,0),3,.5,P['coral'],20,6,rot=(0,math.pi/2,0)); [m.box((x,0,0),(.6,.8,18.4),P['madera2'],.1,(i*math.pi/4,0,0)) for i in range(4)]
for i in range(12): a=i*math.pi/6; m.box((0,9.3*math.cos(a),9.3*math.sin(a)),(5,.5,3.2),P['amar' if i%3==0 else 'madera'],.12,(a+math.pi/2,0,0))
m.cyl((0,0,0),1.6,6.4,P['amar'],14,rot=(0,math.pi/2,0),bev=.2)
rp=(mx+wd.x*13.6,my+wd.y*13.6,20); I.append(('Rueda',M.Translation(rp)@M.Rotation(wa,4,'Z'))); T_.box((rp[0]-wd.x*0,rp[1]-wd.y*0,7.7),(.1,.1,.1),P['agua'],0)
COL['Rueda']=[('box',(0,0,-1),(6,16,20),0)]; obs(rp[0],rp[1],10)
sx_=cruce(mol,(-116,106),(-100,74)); pon('CaidaMar',*sx_,8,math.atan2(-32,16),1.15)
# ---- cristales
X_=mod('Cristalon'); 
for x,y,r,h,i_,az in((0,0,4.6,40,.04,0),(4,2,3,27,.22,.4),(-3.6,3,2.8,24,.26,2.4),(-1,-4.4,3.2,30,.16,-1.8),(4.4,-3.2,2.2,17,.4,-.6),(-5,-1.5,2.2,15,.45,3.4),(1,5.2,2,13,.45,1.4)): cristal(X_,x,y,0,r,h,i_,az)
for i in range(12): a=i*.5236; X_.ball((7.4*math.cos(a),7.4*math.sin(a),.3),1.9+.6*(i%3),P[('roca1','roca2','roca4')[i%3]],1,(1.2,1.1,.8),.3,smooth=False)
COL['Cristalon']=[('cyl',(0,0,9),(16,16,19),0),('cyl',(0,0,25),(8,8,16),0)]; usa('Cristalon',112,-98,6,r=12)
for x,y,s_,a in((90,-112,1.1,1),(132,-84,1.25,2),(120,-130,1.0,4),(147,-100,.9,.5)): usa('Racimo',x,y,6,a,s_,5)
u=V((96,-84)).normalized(); usa('ArcoRoca',80.5,-70.4,6,math.atan2(-84,96)+math.pi/2,1,r=3)
# ---- playa: concha gigante atravesable
Q_=mod('ConchaGigante'); k=18; T=M.Translation((-104,-122,-7))@M.Rotation(rad(35),4,'Z'); A=[];B=[]; nn=16
for j in range(k+1):
    t=j/k; x=20-40*t; r=(15.5-4.5*t)*(1+.05*math.cos(j*math.pi)); A.append([T@V((x,r*math.cos(math.pi*i/nn),r*.98*math.sin(math.pi*i/nn)-.3)) for i in range(nn+1)]); B.append([T@V((x,(r-1.3)*math.cos(math.pi*i/nn),(r-1.3)*.98*math.sin(math.pi*i/nn)-.3)) for i in range(nn+1)])
anillos(Q_,A,lambda d,c:H(('coral','roca4','blanco','roca4')[d[0]%4]),True,False); anillos(Q_,[f[::-1] for f in B],lambda d,c:mix(H('rosa'),H('blanco'),.35+.3*(d[0]%2)),True,False)
for f,g_,s_ in((A[0],B[0],1),(A[-1],B[-1],-1)): caras(Q_,[((f[i],f[i+1],g_[i+1],g_[i]) if s_<0 else (f[i+1],f[i],g_[i],g_[i+1]),0) for i in range(nn)],lambda d,c:P['amar'])
for j in range(7): a=rad(8+j*27.3); q=16.6; Q_.ball(tuple(T@V((20.2,16*math.cos(a),16*math.sin(a)))),2.3,P['coral' if j%2 else 'blanco'],2,(1,1,1))
torno(Q_,[(.05,17),(1.5,14.5),(2.4,12),(3.9,10.6),(4.2,8.4),(6.2,6.6),(6.4,3.6),(8.8,1),(9,-4)],20,lambda d,c:H('coral') if d[0]%2 else H('blanco'),T@M.Translation((-15,0,8))@M.Rotation(rad(-38),4,'Y'))
CQ=[]
for g in range(5):
    t=(g+.5)/5; re=15.5-4.5*t; ri=re-1.3; yy=np.arange(-re,re+.01,2*re/14)
    for a,b in zip(yy,yy[1:]):
        c=(a+b)/2; e=min(abs(a),abs(b)); h1=math.sqrt(re*re-c*c)*.98-.3; h0=math.sqrt(max(0,ri*ri-c*c))*.98-.3 if abs(c)<ri else -1
        if h0<2.5: h0=-1
        CQ.append(('box',tuple(T@V((20-40*t,c,(h0+h1)/2))),(8,b-a,h1-h0),rad(35)))
COL['ConchaGigante']=CQ; I.append(('ConchaGigante',M())); obs(-104,-122,17); obs(-116,-130,15); obs(-92,-114,17)
usa('ArcoRoca',4,-108,-7,0,1,r=3); usa('ArcoRoca',80,86,44,.5,.75,r=3)
# ---- usos: marcas
ID=[0]
def lanza(a,b,za,zb,caida=True):
    ID[0]+=1; usa('Geiser',*a,za,ID[0],r=6); pon('Chorro',*a,za+.6); marca('LanzadorA',ID[0],*a,za+.95); usa('Llegada',*b,zb,r=5); marca('LanzadorB',ID[0],*b,zb+.15); LANZ.append((a,b,za,zb,round(1.15+math.dist(a,b)/330+max(0,zb-za)/160,2)))   # último: segundos de vuelo
LANZ=[]
lanza((-14,-41),(74,64),0,44); lanza((13,154),(66,78),38,44); lanza((-84,-130),(-158,14),-7,18); lanza((90,86),(108,36),44,0); lanza((144,130),(47,122),-7,6); lanza((132,-24),(84,82),19.5,44); lanza((22,-130),(98,-112),-7,6); lanza((100,-127),(26,10),6,0); lanza((-140,132),(-46,120),8,6)
CU=mod('Cuerdas'); I.append(('Cuerdas',M()))
def tiro(i,a,b,za,zb):
    d=(V(b)-V(a)).normalized(); an=math.atan2(d.y,d.x)
    for p,z in((a,za),(b,zb)): q=V(p)+V((-d.y,d.x))*0; usa('Poste',*(V(p)+d*(-2.6 if p==a else 2.6)),z,an,r=5)
    p=V((*(V(a)-d*2.6),za+9)); q=V((*(V(b)+d*2.6),zb+9)); k=14; serpiente(CU,[p.lerp(q,j/k)-V((0,0,3.2*(1-(2*j/k-1)**2))) for j in range(k+1)],.3,6,lambda j,i:P['blanco' if j%2 else 'coral'])
    marca('TirolesaA',i,*a,za+.15,an); marca('TirolesaB',i,*b,zb+.15,an); LIN.append((a,b,za,zb))
tiro(1,(20.5,128.2),(42,12),38,0); tiro(2,(83.3,52),(101,-74),44,6); tiro(3,(-130.5,14),(-42,12),18,0);
for i,(x,y,z,a) in enumerate(((-126,40,0,rad(-20)),(138,-104,6,rad(-80)),(-106,138,8,rad(-40)))):
    usa('Parada',x,y,z,a,r=9); marca('Metro',i+1,x,y,z+.55,a); I.append(('Numero%d'%(i+1),M.Translation((x,y,z))@M.Rotation(a,4,'Z')@M.Translation((0,3.4,14.2))))
for p,z,g in PAL: usa('Palanca',*p,z,r=4); marca('Palanca',g,*p,z+1.7)
for x,y,z in((-120,-19,0),(138,26,0),(112,-6,0),(48,-28,0),(-22,-122,-7),(-68,-116,-7),(-122,-86,-7),(116,124,-7),(84,-90,6),(-96,104,8),(-46,150,6),(30,-104,-7),(-176,-40,0),(-47,-25,0),(12,45,0),(-54,99,6),(-119,-147,-7),(54,160,6),(-28,170,6),(136,51,0)): usa('HongoTramp',x,y,z+.15,0,1,5); marca('Trampolin','',x,y,z+2.1)
SP=[(13,0,0),(-13,0,0),(9,-12,0),(-10,11,0),(-8,96,6),(16,92,6),(56,140,6),(-104,-18,0),(-140,-46,0),(-152,-8,18),(122,24,0),(116,-14,0),(104,-84,6),(122,-112,6),(-112,120,8),(-126,92,8)]
for i,(x,y,z) in enumerate(SP): marca('Spawn','',x,y,z+.15); obs(x,y,3.4)
BU=[(-139,1,0),(10,146,38),(150,-7,15),(81,71,44),(-142,112,8),(-104,-122,-7),(6,-136,-7),(134,140,-7)]
for x,y,z in BU: marca('Buff','',x,y,z+.15); obs(x,y,3.4)
marca('Agua','',0,0,AGUA_BAJA)
# cosas que se mueven solas
for i,(x,y,z,s_) in enumerate(((44,58,26,1),(-58,52,20,1.3),(56,-50,18,1.1),(-64,-46,16,.9),(-52,-10,30,.8),(160,82,24,1.4),(-172,70,30,1.3))): pon('Islita',x,y,z,i*1.3,s_)
for i,(x,y,z) in enumerate(((-20,58,12),(64,30,14),(-70,18,14),(-30,-66,10),(52,-78,10),(100,100,12),(-60,84,18),(-100,-84,14),(118,-52,16),(148,60,16))): pon('Medusa',x,y,z,i,.9+.3*(i%3))
for i,d_ in enumerate((dict(n='Islita',Kind='Slide',Offset=[0,0,5],Period=9,nota='7 islitas sin choque; suben y bajan, cada una con otra fase'),dict(n='Medusa',Kind='Slide',Offset=[0,0,4],Period=6,nota='10 medusas de adorno, sin choque; flotan'),
 dict(n='Esmeralda',Kind='Spin',Speed=.5,nota='el hito: gira sobre su eje vertical, a 9 studs sobre la cima'),dict(n='AroEsmeralda',Kind='Spin',Speed=-.35,nota='aro de cristales alrededor de la esmeralda, sin choque'),
 dict(n='Rueda',Kind='Spin',Speed=.6,Axis=[math.cos(wa),math.sin(wa),0],nota='rueda del molino: gira sobre su eje horizontal; su choque es fijo y ya va en cols'),dict(n='Chorro',Kind='Slide',Offset=[0,0,3],Period=1.6,nota='chorro de cada géiser, sin choque; sube y baja'),
 dict(n='Nube',Kind='Slide',Offset=[24,0,0],Period=60,nota='nubes lejanas, muy despacio'))): MOVILES.append(d_)
# ---------- árboles y plantas, sin encimarse
FINO={n:IS[n] for n in CI}; FINO['Meseta']=mes
def dlin(x,y,z,al):
    d=99
    for a,b,za,zb in LIN:
        A2,B2=V(a),V(b); t=max(0,min(1,(V((x,y))-A2).dot(B2-A2)/(B2-A2).length_squared)); 
        if za+(zb-za)*t<z+al: d=min(d,(A2.lerp(B2,t)-V((x,y))).length)
    return d
def sitio(s,x,y,r,cam=2.0,orilla=4,al=40):
    if not dentro(s.poly,x,y): return False
    n=len(s.poly)
    if min(float(dseg(x,y,s.poly[i],s.poly[(i+1)%n])) for i in range(n))<orilla: return False
    fa=float(f_arena(s,x,y)) if not s.baja else min([float(dseg(x,y,a,b))-w/2 for pts,w in s.cam for a,b in zip(pts,pts[1:])]+[99])
    if fa<cam+r*.5 or float(f_agua(s,x,y))<r+1: return False
    if al and dlin(x,y,s.z,al)<9: return False
    if al>=16 and any(math.hypot(x-(b[0]+(a[0]-b[0])*t),y-(b[1]+(a[1]-b[1])*t))<8+r*.4 for a,b,*_ in LANZ for t in(0,.06,.12,.18,.24)): return False
    if al>=16 and any(math.hypot(x-a,y-b)<q for a,b,q in ALTOS): return False
    return all(math.hypot(x-a,y-b)>r+c for a,b,c in OBS)
def siembra(n,s,cuantos,r,esc_=(.85,1.15),**k):
    x0,y0,x1,y1=min(p.x for p in s.poly),min(p.y for p in s.poly),max(p.x for p in s.poly),max(p.y for p in s.poly); h=0
    for _ in range(900):
        if h>=cuantos: break
        x,y=R.uniform(x0,x1),R.uniform(y0,y1)
        if sitio(s,x,y,r,**k): usa(n,x,y,s.z+.1,R.uniform(0,6.28),R.uniform(*esc_),r); h+=1
    return h
for n,(a,b,h,l,c) in dict(Aldea=(3,2,2,5,0),Cascada=(3,3,2,3,2),Hongos=(1,1,2,5,1),Caracol=(3,2,1,3,2),Molino=(2,1,1,2,1),Cristales=(1,1,1,3,2),Banco=(0,0,2,1,1),Playa=(0,0,4,2,2),Arrecife=(0,0,2,1,2),Flotante=(1,0,1,2,1),Meseta=(1,1,1,1,1)).items():
    s=FINO[n]; siembra('ArbolB',s,b,4.4); siembra('ArbolA',s,a,4); siembra('Helecho',s,h,3,al=16); siembra('Racimo',s,c,3.6,(.5,.75),al=12); siembra('PlantaLuz',s,l,1.6,(.8,1.3),cam=.4,orilla=2.5,al=8)
# ---------- segunda parte: detalle (azar propio, nada de lo anterior se mueve)
def nuevo(x,y,r): NUEVO.append((x,y,r))
def ojo(m,x,y,z,r,az,T=None):
    "ojo grande y amable que mira hacia az"
    B=(T or M())@M.Translation((x,y,z))@M.Rotation(az,4,'Z')
    m.ball((0,0,0),r,P['blanco'],2,m=B); m.ball((r*.72,0,0),r*.6,P['esm'],2,(.5,1,1),m=B); m.ball((r*.95,0,0),r*.4,'#1B2350',2,(.45,1,1),m=B); m.ball((r*1.1,r*.16,r*.2),r*.14,'#FFFFFF',1,m=B)
def hueco(s,largo,libre,orilla=5):
    "lugar despejado para una pantalla: lejos de todo lo que choca, de las marcas y del centro del camino"
    x0,y0,x1,y1=min(p.x for p in s.poly),min(p.y for p in s.poly),max(p.x for p in s.poly),max(p.y for p in s.poly); mejor=None; n=len(s.poly)
    for x in np.arange(x0,x1,1.5):
        for y in np.arange(y0,y1,1.5):
            if not dentro(s.poly,x,y): continue
            d=min([math.hypot(x-a,y-b)-c for a,b,c in OBS+NUEVO]); ca=min([float(dseg(x,y,a,b)) for pts,w in s.cam for a,b in zip(pts,pts[1:])]); o=min(float(dseg(x,y,s.poly[i],s.poly[(i+1)%n])) for i in range(n))
            if min(float(dseg(x,y,V(a),V(b))) for a,b in(((20.5,128.2),(42,12)),((83.3,52),(101,-74)),((-130.5,14),(-42,12))))<largo/2+5: continue     # nada bajo las tirolesas
            v=min(d-libre,ca-largo/2-3,o-orilla)
            if v>=0 and (mejor is None or v>mejor[0]): mejor=(v,float(x),float(y))
    return mejor and mejor[1:]
CRI=mod('Cristales')       # racimo que brilla (el armador le pone neón por su nombre)
with azar(41):
    for x,y,r,h,i_,az in((0,0,.95,5.2,.05,0),(.9,.4,.7,3.7,.4,.4),(-.8,.6,.65,3.2,.45,2.5),(-.2,-.95,.7,3.9,.35,-1.8),(.9,-.8,.45,2.2,.65,-.7)): cristal(CRI,x,y,0,r,h,i_,az)
for f in CRI.bm.faces: f[CRI.col]=V(mix(tuple(f[CRI.col]),(1,1,1),.72))
COL['Cristales']=[('cyl',(0,0,1.6),(3,3,3.4),0)]
def brillo(x,y,z,s=1,a=0,r=2): pon('Cristales',x,y,z,a,s); nuevo(x,y,r)
# --- 1) cueva: sala, túnel y cristales
for x,y,s_,a in((-157.6,7.6,1.25,.4),(-157.4,-9.6,1.05,2),(-149.6,20.2,.9,1),(-150.4,-13.6,.01,0),(-174.2,1.6,.95,3),(-173.6,-13.4,.95,5),(-146.6,-18.2,.8,4),(-147.2,12.2,1.0,.9)):
    if s_>.1: brillo(x,y,.1,s_,a)
with azar(43):
    for x,y,h in((-153,3,3.4),(-156,-3,2.6),(-151,-6,4.2),(-158,5,2.4),(-144,-6,3.2),(-142,7,3.8),(-164,-6.5,1.7),(-147,1,2.3)):    # colgados del techo, altos
        T=M.Translation((x,y,13.5))@M.Rotation(math.pi,4,'X'); a=[[T@V((q*math.cos(i*math.pi/3),q*math.sin(i*math.pi/3),z)) for i in range(6)] for q,z in((.02,h),(.75,h*.62),(.62,-.4))]; anillos(K_,a,lambda d,c:mix(H('esm'),H('esm2'),[.35,.8,.2,.95,.5,.7][d[1]]))
    for x,y,q in((-153.5,-1,5.6),(-146,-2,4.4),(-166,-6.4,4.2),(-146,12,3.6),(-142,-13,3.4),(-174.6,-6,3.2)):   # piso de losas
        k=9; K_.ext([(q*(.86+.2*R.random())*math.cos(2*math.pi*i/k),q*(.78+.2*R.random())*math.sin(2*math.pi*i/k)) for i in range(k)],.24,H(R.choice(('arena2','roca4','crema'))),M.Translation((x,y,.24+.02*(q*10%7))),.08); nuevo(x,y,q)     # alturas distintas: si se enciman no parpadean
# --- 2) isla de Cristales: escalera de cristal, corona de agujas y tortuga-islote
GE=mod('Gemas'); CG=[]
def losa(m,x,y,z,r,a,base=None):
    n=6; an=[(r*math.cos(a+i*math.pi/3),r*math.sin(a+i*math.pi/3)) for i in range(n)]; T=M.Translation((x,y,0))
    A=[[T@V((px*q,py*q,zz)) for px,py in an] for q,zz in((.02,z),(.86,z),(1,z-.35),(.94,z-1.2))]
    A+=[[T@V((px*.8,py*.8,base)) for px,py in an]] if base is not None else [[T@V((px*.3,py*.3,z-2.6)) for px,py in an]]
    anillos(m,A,lambda d,c:H('esm2') if d[0]==0 else H('espuma') if d[0]==1 else mix(H('esm3'),H('esm2'),[.35,.75,.2,.9,.5,.65][d[1]]))
with azar(47):
    for i in range(8):
        a=rad(20+40*i); q=11.6 if i<7 else 13; r_=3.7 if i<7 else 5.2; x,y=112+q*math.cos(a),-98+q*math.sin(a); z=8.4+2.4*i
        losa(GE,x,y,z,r_,a,5.6 if i<2 else None); h=(z-5) if i<2 else 1.3; CG.append(('cyl',(x,y,z-h/2),(r_*1.86,r_*1.86,h),0)); nuevo(x,y,r_ if i<2 else 0)
        if i>1:    # brazo de cristal que la sostiene desde el centro
            c=V((112+5*math.cos(a),-98+5*math.sin(a),z-7)); d=V((x-1.5*math.cos(a),y-1.5*math.sin(a),z-1.2)); L_=(d-c).length; T=M.Translation(c)@(d-c).to_track_quat('Z','Y').to_matrix().to_4x4()
            anillos(GE,[[T@V((w*math.cos(j*math.pi/3),w*math.sin(j*math.pi/3),zz)) for j in range(6)] for w,zz in((.9,L_),(1.5,0))],lambda d,c:mix(H('esm3'),H('esm2'),[.3,.7,.2,.85,.45,.6][d[1]]))
    NG=len(GE.bm.faces)
    for g,h,r_ in((56,46,4.3),(14,40,3.9),(-88,43,4.1),(-125,36,3.7)):    # agujas altas en la orilla: se ven desde todo el mapa
        a=rad(g); x,y=112+43.5*math.cos(a),-98+43.5*math.sin(a); cristal(GE,x,y,-11,r_,h,.16,a); cristal(GE,x+3.2*math.cos(a+1.9),y+3.2*math.sin(a+1.9),-11,r_*.62,h*.68,.24,a+1); cristal(GE,x+3.2*math.cos(a-1.9),y+3.2*math.sin(a-1.9),-11,r_*.55,h*.58,.3,a-1)
        CG.append(('cyl',(x+math.cos(a),y+math.sin(a),8),(r_*2.2,r_*2.2,30),0)); nuevo(x,y,r_+1)
    for f in list(GE.bm.faces)[NG:]: q=f[GE.col]; w=min(1,max(0,(sum(q[:3])/3-.15)/.6)); f[GE.col]=V(mix(H('mor'),H('#F3B8FF'),w))
    # tortuga-islote: su caparazón es una terraza pegada a la orilla
    TX,TY=112+50*math.cos(rad(-45)),-98+50*math.sin(rad(-45)); T=M.Translation((TX,TY,0)); n=20
    torno(GE,[(.02,6.2),(5.2,6.15),(9.6,5.9),(11.3,4.6),(12.3,1.5),(12.6,-1.5),(11.4,-2.6),(10.6,-5),(9.6,-11.5)],n,lambda d,c:(H('esm') if (d[1]//2)%2 else H('teal')) if d[0]<2 else H('crema') if d[0]==2 else (H('#0E8F8E') if (d[1]//2)%2 else H('teal')) if d[0]<5 else H('piel2') if d[0]==5 else H('#8FE388'),T,smooth=False)
    CG.append(('cyl',(TX,TY,2.15),(22.4,22.4,8),0)); hd=V((-.94,-.34,0)); pv=V((.34,-.94,0)); c0=V((TX,TY,0))
    serpiente(GE,[c0+hd*8+V((0,0,-3)),c0+hd*13+V((0,0,-1)),c0+hd*16.5+V((0,0,2.5)),c0+hd*18+V((0,0,5))],[3.8,3.4,3.2,3.4],10,lambda j,i:H('#8FE388'))
    q=c0+hd*18.6+V((0,0,6.6)); GE.ball(tuple(q),5,'#8FE388',3,(1.08,1,.88),rot=(0,0,math.atan2(hd.y,hd.x))); az=math.atan2(hd.y,hd.x); CG.append(('cyl',(q.x,q.y,2),(9,9,16),0))
    for sg in(-1,1):
        e=q+hd*2.6+pv*sg*2.9+V((0,0,2.7)); ojo(GE,e.x,e.y,e.z,1.75,az+sg*.25); e=q+hd*3.9+pv*sg*2.9+V((0,0,-.9)); GE.ball(tuple(e),.95,P['rosa'],1,(1,1,.6))
        for f in(-5,7): e=c0-hd*f+pv*sg*12.5+V((0,0,-8)); GE.ball(tuple(e),5,'#8FE388',2,(.8,1.25,.32),rot=(0,0,az+sg*(.5 if f<0 else -.5)))
    serpiente(GE,[q+hd*(5.25-abs(x)*.42)+pv*x+V((0,0,-1.6+x*x*.16)) for x in(-2.4,-1.5,-.5,.5,1.5,2.4)],[.16,.24,.27,.27,.24,.16],5,lambda j,i:'#1E6B4A')
    for x,y,r_,h,i_,b in((1,0,1.5,9,.05,0),(3,1.2,1.0,6,.35,.5),(-1,1.4,.9,5,.35,2.3),(.8,-1.8,1.0,6.4,.25,-1.6)): cristal(GE,TX+x,TY+y,5.8,r_,h,i_,b)
    CG.append(('cyl',(TX+1,TY,8.6),(5.4,5.4,6),0)); nuevo(TX,TY,12)
def pantalla(m,x,y,z,a,L,tipo):
    T=M.Translation((x,y,z))@M.Rotation(a,4,'Z')
    if tipo=='gema':
        for i in range(5): cx=-3.4+1.7*i; c=T@V((cx,.3*(i%2),0)); cristal(m,c.x,c.y,z-.4,1.25,5.6+2.4*((i*7)%3)*.8,.12*(i-2)/2,a)
    else:
        c_,c2=tipo; pts=[(-1,0),(1,0)]+[((4.4+.35*(i%2))*math.cos(math.pi*i/12),1.2+(5.6+.45*(i%2))*math.sin(math.pi*i/12)) for i in range(13)]
        m.ext(pts,1.0,H(c_),T@M.Translation((0,.5,-.3))@M.Rotation(math.pi/2,4,'X'),.18)
        for i in range(5): b=rad(30+30*i); [m.tubo([(0,sy*.55,.4),(3.4*math.cos(b),sy*.6,.8+4.9*math.sin(b))],.3,H(c2),5,T) for sy in(-1,1)]
    L.append(('box',tuple(T@V((0,.2,3.2))),(8.6,1.8,7),a)); nuevo(x,y,4.6)
with azar(53):
    for k_ in range(3):
        h=hueco(cri,8.6,6.5)
        if h: pantalla(GE,*h,6.1,math.atan2(h[1]+98,h[0]-112)+math.pi/2+(.5 if k_%2 else -.4),CG,'gema'); print('modelado: pantalla de cristal en',h)
COL['Gemas']=CG; I.append(('Gemas',M()))
for x,y,z,s_,a in((TX-5.5,TY+5.8,5.9,.8,1),(143.5,-119.5,6,1.0,2),(106,-137.5,6,.9,0),(76.5,-82.5,6,.9,3)): brillo(x,y,z,s_,a)
# --- 3) arrecife: ruta alta de corales entre Hongos y el Caracol, cangrejo y corales gigantes
CO=mod('Corales'); CC_=[]
def plato(x,y,z,r,c,c2,tallo=True,base=-12):
    torno(CO,[(.02,z),(r*.6,z),(r*.95,z-.15),(r*1.02,z-.75),(r*.78,z-1.3),(1.2,z-2.1)],16,lambda d,q:H(c) if d[0]<2 else H('crema') if d[0]==2 else H(c2),M.Translation((x,y,0)))
    for i in range(5): a=i*1.257+x; CO.cyl((x+r*.62*math.cos(a),y+r*.62*math.sin(a),z+.01),r*.12,.12,P['crema'],8,smooth=False)
    CC_.append(('cyl',(x,y,z-.7),(r*1.94,r*1.94,1.4),0))
    if tallo: serpiente(CO,[(x,y,base),(x+.4,y,(z+base)/2),(x,y,z-1.4)],[2.1,1.15,1.7],8,lambda j,i:H(c2)); CC_.append(('cyl',(x,y,(z-1.4+max(base,-9))/2),(2.6,2.6,z-1.4-max(base,-9)),0))
    nuevo(x,y,2.4)
PL=[(147,64,1.0),(150,77,1.6),(152,90,2.2),(150,103,2.8),(142,113,3.4),(133,120,3.8),(128,130,4.0),(118,139,3.9),(95,153,4.5),(82.5,155.5,5.1),(71.5,157.5,5.7)]
with azar(59):
    for i,(x,y,z) in enumerate(PL): c,c2=(('coral','#D94A44'),('amar','#E59A2B'),('rosa','#D95AA6'))[i%3]; plato(x,y,z,5.5,c,c2,i!=6,-7.5 if 4<=i<=7 else -12)
    serpiente(CO,[(133,120,-1.5),(130.2,123.5,.2),(128.4,127,1.6),(128,130,2.6)],[1.0,1.0,1.1,1.5],7,lambda j,i:H('#D95AA6'))     # rama que carga el plato del cruce
    def coral(x,y,z,al,c,q,n=5):
        "coral gigante de ramas gorditas"
        serpiente(CO,[(x,y,z),(x+.8,y,z+al*.25),(x,y,z+al*.5)],[2.6*q,1.9*q,1.6*q],8,lambda j,i:H(c)); CC_.append(('cyl',(x,y,z+al*.3),(4.6*q,4.6*q,al*.6),0))
        for i in range(n):
            a=i*2*math.pi/n+R.random()*.5; h0=al*(.3+.05*(i%3)); L_=al*R.uniform(.2,.3); h1=al*R.uniform(.72,1); pts=[(x,y,z+h0),(x+L_*.75*math.cos(a),y+L_*.75*math.sin(a),z+h0+al*.12),(x+L_*math.cos(a),y+L_*math.sin(a),z+h1*.62),(x+L_*1.08*math.cos(a),y+L_*1.08*math.sin(a),z+h1)]
            serpiente(CO,pts,[1.35*q,1.3*q,1.15*q,1.0*q],7,lambda j,i:H(c)); CO.ball(pts[-1],1.5*q,P['crema'],1,(1,1,.9))
    coral(141,162,-12,40,'coral',1.35,6); coral(163,137,-12,34,'mor',1.2,5); coral(157,152,-12,24,'amar',1.0,5)
    for a,b,w in((141,162,4),(163,137,4),(157,152,3.5)): nuevo(a,b,w)
    # cangrejo-coral: su caparazón es parte de la ruta alta
    KX,KY=108,150; T=M.Translation((KX,KY,0))@M.Rotation(rad(-98),4,'Z')     # mira hacia el puente
    torno(CO,[(.02,-6.6),(8.5,-6.8),(9.6,-8.5),(9,-12)],12,lambda d,c:P[('arena','roca4','roca1')[d[0]]],M.Translation((KX,KY,0)),smooth=False)
    torno(CO,[(.02,3.95),(5.2,3.9),(6.9,3.0),(7.9,.9),(7.7,-1.0),(6.2,-2.9),(3,-4)],20,lambda d,c:H('#FF8B4A') if d[0]<2 else H('coral') if d[0]<4 else H('piel2'),T)
    for i in range(6): a=i*1.047+.5; CO.cyl(tuple(T@V((3.9*math.cos(a),3.9*math.sin(a),3.93))),.7,.12,P['crema'],8,smooth=False)
    CC_.append(('cyl',(KX,KY,-1.6),(14,14,11),0)); nuevo(KX,KY,9)
    for sy in(-1,1):
        for i in range(3): a=sy*(1.35+.42*i); u=V((math.cos(a),math.sin(a),0)); serpiente(CO,[u*6+V((0,0,-1.6)),u*9.4+V((0,0,.2)),u*10.6+V((0,0,-3.4)),u*10.2+V((0,0,-7.2))],[1.15,1.05,.85,.5],7,lambda j,i:H('coral') if j<2 else H('#FF8B4A'),T)
        serpiente(CO,[(5,sy*4.6,-1.2),(8.6,sy*6.6,-2.2),(11,sy*5.6,-1.2)],[1.2,1.15,1.3],7,lambda j,i:H('coral'),T)       # pinzas redondas, como guantes
        CO.ball((12.4,sy*4.9,.8),2.7,P['coral'],2,(.95,.85,1.1),m=T); CO.ball((13.2,sy*3.5,3.0),1.35,P['#FF8B4A'] if '#FF8B4A' in P else '#FF8B4A',2,(.9,.7,1.35),m=T); CO.ball((13.2,sy*6.2,3.0),1.35,'#FF8B4A',2,(.9,.7,1.35),m=T)
        serpiente(CO,[(6.4,sy*2.2,2),(7.3,sy*2.5,4.4),(7.6,sy*2.6,6)],[.6,.5,.55],6,lambda j,i:H('#FF8B4A'),T); ojo(CO,7.8,sy*2.6,7.2,1.65,0,T); CO.ball((7.45,sy*4.3,.7),.95,P['rosa'],1,(.4,1,.7),m=T)
    serpiente(CO,[(8.15-abs(y)*.13,y,-.35+y*y*.13) for y in(-2.3,-1.4,-.5,.5,1.4,2.3)],[.16,.25,.28,.28,.25,.16],5,lambda j,i:'#8E2F2B',T)
    for k_,t in enumerate((('mor','rosa'),('coral','amar'),('teal','esm2'))):
        h=hueco(arr,8.6,4.6,4.5)
        if h: pantalla(CO,*h,-7,math.atan2(h[1]-130,h[0]-130)+math.pi/2+(.4 if k_%2 else -.4),CC_,t); print('modelado: abanico en',h)
COL['Corales']=CC_; I.append(('Corales',M()))
# --- 4) faroles de los puentes bajos
FO=mod('Focos')
for p in FAROS: torno(FO,[(.02,.95),(.82,.45),(.82,-.45),(.02,-.95)],7,lambda d,c:(1,1,1),M.Translation(p))
I.append(('Focos',M()))
# --- 5) Burbujón y su cría: dan la vuelta al archipiélago nadando
BB=mod('Burbujon'); n=18; T=M.Rotation(math.pi/2,4,'Y'); PB=[(.02,13.2),(4.6,12.3),(7.4,9.6),(8.7,5),(8.8,0),(7.7,-5),(5.4,-10),(3,-14.5),(1.5,-18)]
torno(BB,PB,n,lambda d,c:H('piel2') if d[0]>0 and math.atan2(c.z,abs(c.y))<-.5 else H('#7A95FF'),T)
for sy in(-1,1):
    BB.ball((-20,sy*3.6,1.2),3.6,'#7A95FF',2,(.8,1.25,.3),rot=(0,-.35,sy*.6)); BB.ball((1.5,sy*10.2,-3),4.2,'#5B7BFF',2,(.75,1.2,.28),rot=(sy*-.35,0,sy*-.4))
    ojo(BB,8.8,sy*6.3,3.4,2.1,sy*.55); BB.ball((11.4,sy*4.7,-.2),1.2,P['rosa'],1,(.6,1,.7))
for x,a,q in((5.5,52,1.5),(-4.5,40,1.7),(-9.5,58,1.1)):
    for sy in(-1,1): w=float(np.interp(x,[-10,-5,0,5,9.6],[5.4,7.7,8.8,8.7,7.4])); BB.ball((x,sy*w*.97*math.cos(rad(a)),w*.97*math.sin(rad(a))),q,'#5B7BFF',2,(1,1,.25),rot=(-sy*rad(90-a),0,0))
serpiente(BB,[(12.95-y*y*.075,y,-1.5+y*y*.11) for y in(-3.4,-2.2,-.8,.8,2.2,3.4)],[.2,.32,.36,.36,.32,.2],6,lambda j,i:'#2B3A78')
BB.ball((-1,0,8.1),5.4,P['pasto'],2,(1.25,.85,.32),.1,smooth=2,fn=lambda f,c:V(mix(H('pasto3'),H('pasto2'),.5+.5*f.normal.z)))
with azar(61):
    for x,y,r_,h,i_,a in((-3,.6,1.1,6.5,.1,0),(-4.6,-.6,.8,4.4,.4,3),(-2,-1.6,.7,3.8,.35,-1)): cristal(BB,x,y,9,r_,h,i_,a)
rizo(BB,M.Translation((1.2,0,9.2)),2,.6,1.6,'teal',6); serpiente(BB,[(1.3,0,8.6),(1.2,0,9.4)],[.8,.6],6,lambda j,i:H('teal'))
for a,s_ in((200,1.15),(191.5,.55)): b=rad(a); pon('Burbujon',246*math.cos(b),246*math.sin(b),-6.2 if s_>1 else -7.2,b+math.pi/2,s_)
MOVILES.append(dict(n='Burbujon',Kind='Spin',Pivot=[0,0,0],Speed=.035,nota='animal marino y su cría: rodean el archipiélago a 246 studs del centro, fuera del alcance; sin choque'))
# pasto, piedras, conchitas y losas: una malla por isla
for n,s in FINO.items():
    m=Ms['Isla'+n] if n!='Meseta' else Ms['Risco']; x0,y0,x1,y1=min(p.x for p in s.poly),min(p.y for p in s.poly),max(p.x for p in s.poly),max(p.y for p in s.poly); ar=(x1-x0)*(y1-y0); F=[]
    G=[(R.uniform(x0,x1),R.uniform(y0,y1)) for _ in range(int(ar/9))]; X=np.array(G); ok=dentro(s.poly,X[:,0],X[:,1]); fa=f_arena(s,X[:,0],X[:,1]); fg=f_agua(s,X[:,0],X[:,1]); ed=np.full(len(X),99.)
    for i in range(len(s.poly)): ed=np.minimum(ed,dseg(X[:,0],X[:,1],s.poly[i],s.poly[(i+1)%len(s.poly)]))
    LS=[]; cu=[0,0,0]; top=max(14,int(ar/118))
    for (x,y),o,a,g,e in zip(G,ok,fa,fg,ed):
        if not o or g<2 or e<1.6: continue
        cerca=min([math.hypot(x-p,y-q)-r for p,q,r in OBS]+[99])
        if a>1.2 and cu[0]<top and cerca>-1.5:
            cu[0]+=1; k=R.randint(3,5); hh=R.uniform(1.3,2.5)
            for j in range(k):
                an=j*2*math.pi/k+R.random(); q=R.uniform(.25,.6); lx,ly=x+q*math.cos(an),y+q*math.sin(an); h=hh*R.uniform(.7,1.1); tip=(lx+.7*math.cos(an),ly+.7*math.sin(an),s.z+.3+h); w=.36; b=[(lx+w*math.cos(an+z),ly+w*math.sin(an+z),s.z+.2) for z in(0,2.09,4.19)]
                for z in range(3): F.append(((b[z],b[(z+1)%3],tip),R.choice(('pasto2','#7CC8FF','pasto2','pasto3'))))
            if R.random()<.2: m.ball((x+.8,y,s.z+1.2),.42,R.choice((P['amar'],P['rosa'],P['blanco'])),1); 
        elif a<-1 and cu[1]<top*.4 and cerca>1.5 and all(math.hypot(x-p,y-q)>4.2 for p,q in LS):
            LS.append((x,y)); cu[1]+=1; k=R.randint(5,7); q=R.uniform(1,1.9); m.ext([(q*R.uniform(.85,1.1)*math.cos(j*2*math.pi/k),q*R.uniform(.85,1.1)*math.sin(j*2*math.pi/k)) for j in range(k)],.2,esc(H(R.choice(('crema','roca4','arena2'))),R.uniform(.97,1.03)),M.Translation((x,y,s.z-.02)),.06)
        elif cu[2]<top*.12 and cerca>1 and a>.5:
            cu[2]+=1; q=R.uniform(.5,1.3); m.ball((x,y,s.z+.3),q,P[R.choice(('roca1','roca2','roca4'))],1,(1.2,1,.75),.35,smooth=False)
    F=[f for f in F if all(math.hypot(f[0][0][0]-a,f[0][0][1]-b)>c for a,b,c in NUEVO)]; caras(m,F,lambda d,c:P.get(d,d))
    if s.baja:       # coral y estrellas
        for _ in range(60):
            x,y=R.uniform(x0,x1),R.uniform(y0,y1)
            if cu[2]>top*.12+9 or not sitio(s,x,y,1.8,1.5,3,0): continue
            cu[2]+=1; obs(x,y,2); c_=R.choice(('coral','rosa','mor','amar'))
            for j in range(5): a=j*1.257+R.random(); h=R.uniform(2,4.2); serpiente(Mod('x') if any(math.hypot(x-p,y-q)<w+1.5 for p,q,w in NUEVO) else m,[(x,y,s.z-.2),(x+.6*math.cos(a),y+.6*math.sin(a),s.z+h*.5),(x+1.5*math.cos(a),y+1.5*math.sin(a),s.z+h)],[.6,.45,.5],6,lambda j,i,c_=c_:H(c_) if j<2 else H('crema'))
# ---------- mar, picos lejanos y nubes
m=mod('Agua')
def f_costa(X,Y):
    X=np.asarray(X,float);Y=np.asarray(Y,float); f=np.full(X.shape,99.)
    for n in CI:
        if n=='Flotante': continue
        s=IS[n]; d=np.full(X.shape,99.)
        for i in range(len(s.poly)): d=np.minimum(d,dseg(X,Y,s.poly[i],s.poly[(i+1)%len(s.poly)]))
        f=np.minimum(f,np.where(dentro(s.poly,X,Y),-d,d))
    return f+.8*np.sin(X*.23+Y*.11)+.8*np.sin(Y*.27-X*.07)
B2=[V((x,y)) for x,y in((-240,-240),(240,-240),(240,240),(-240,240))]; S=curvas(f_costa,-225,-225,225,225,5,3.4)+curvas(f_costa,-225,-225,225,225,5,11)+curvas(f_costa,-225,-225,225,225,5,-1.5)
tapa(m,B2,lambda X,Y:(lambda f:np.where(f<-1.5,1,np.where(f<3.4,0,np.where(f<11,1,2))))(f_costa(X,Y)),[.12,.06,0],lambda k,c:tono(('espuma','agua2','agua')[k],c,.06),S,24)
Z=1020   # tope de Roblox: 2048 studs por malla
caras(m,[(((-Z,-Z,0),(Z,-Z,0),(240,-240,0),(-240,-240,0)),0),(((Z,-Z,0),(Z,Z,0),(240,240,0),(240,-240,0)),0),(((Z,Z,0),(-Z,Z,0),(-240,240,0),(240,240,0)),0),(((-Z,Z,0),(-Z,-Z,0),(-240,-240,0),(-240,240,0)),0)],lambda d,c:P['agua'])
I.append(('Agua',M.Translation((0,0,AGUA_ALTA if os.environ.get('MAREA') else AGUA_BAJA))))
for i,(a,d,k,s_) in enumerate(((8,262,1,1),(43,268,3,.95),(62,300,1,1.25),(78,262,2,.9),(97,300,3,1.2),(115,268,1,1.05),(133,280,2,1.15),(150,262,3,1.0),(188,255,2,.9),(205,290,3,1.1),(240,305,2,1.1),(262,300,2,.8),(282,320,3,.8),(318,290,2,1.1),(338,262,3,.95),(352,310,1,1.3))): d+=45+30*(i%3); pon('Pico%d'%k,d*math.cos(rad(a)),d*math.sin(rad(a)),-15+15*s_,rad(a)+(i%3-1)*.4,s_)
for i in range(12): a=i*.5236+.2; d=R.uniform(470,640); pon('Nube',d*math.cos(a),d*math.sin(a),R.uniform(95,200),a+math.pi/2+R.uniform(-.4,.4),R.uniform(2.4,4.2))
# muro invisible
COL['Agua']=[]; MURO=[('box',(sx*199,0,60),(2,400,150),0) for sx in(-1,1)]+[('box',(0,sy*199,60),(400,2,150),0) for sy in(-1,1)]
print('modelado',round(time.time()-t0,1))
# ---------- sombras y archivos (mismo formato que la plaza)
kit.SINAO.update({'Agua','Cascada','CaidaMar','Chorro','Cuerdas','Pico1','Pico2','Pico3','Medusa','Esmeralda','AroEsmeralda','Llegada','Cristales','Focos','Burbujon'})
out=hornear2(Ms,I,not RAPIDO); print('sombras',round(time.time()-t0,1))
# ---------- recorte: caras que nadie puede ver (enterradas, bajo el agua o a espaldas del mapa)
def recorta(out):
    from collections import Counter
    fuera=('Agua','Tramo','Medusa','Islita','Chorro','Nube','Esmeralda','Aro','Rueda','Burbujon'); vs=[];fs=[]; lu={}
    for n,mt in I:
        lu.setdefault(n,[]).append(mt)
        if n.startswith(fuera) or n.startswith('Pico'): continue
        bm=Ms[n].bm; b=len(vs); bm.verts.index_update(); vs+=[mt@v.co for v in bm.verts]; fs+=[[b+v.index for v in f.verts] for f in bm.faces]
    tree=BVHTree.FromPolygons(vs,fs); del vs,fs; DI=[]
    for i in range(20): z=(i+.5)/20; a=i*2.39996; q=math.sqrt(1-z*z); DI.append(V((q*math.cos(a),q*math.sin(a),z)))
    ojos=[V((215*math.cos(a*math.pi/6),215*math.sin(a*math.pi/6),z)) for a in range(12) for z in(-8,60,150)]+[V((0,0,z)) for z in(0,150)]
    def se_ve(pt,nn,lejos):
        ce=sum(pt,V())/3
        if max(p.z for p in pt)<AGUA_BAJA-.35: return False
        if lejos: return any((o-ce).dot(nn)>0 for o in ojos)
        q=nn.to_track_quat('Z','Y'); ds=[q@d for d in DI]
        for p in [ce]+[ce.lerp(x,.84) for x in pt]:
            o=p+nn*.03
            for d in ds:
                h=tree.ray_cast(o,d)
                if h[0] is None:
                    if d.z>-.2: return True
                elif h[1].dot(d)<0: return True      # aire libre hasta la cara de enfrente
        return False
    qu=0
    for n,(VV,FF) in list(out.items()):
        if n.startswith(fuera): continue
        P_=[V((p[0],-p[2],p[1])) for p,_,_ in VV]; sal=[]
        for t in FF:
            a,b,c=(P_[k] for k in t); nl=(b-a).cross(c-a)
            if nl.length<1e-7: continue
            nl.normalize()
            if any(se_ve([mt@a,mt@b,mt@c],(mt.to_3x3()@nl).normalized(),n.startswith('Pico')) for mt in lu[n]): sal.append(t)
        g=(len(FF)-len(sal))*len(lu[n])
        if g>=90 and g>=.05*len(FF)*len(lu[n]): out[n]=(VV,sal); qu+=g     # si casi no ahorra, la malla se queda idéntica
    print('sombras: recorte de caras ocultas',qu,round(time.time()-t0,1))
if not RAPIDO: recorta(out)
os.makedirs('mallas',exist_ok=True); v=os.environ.get('VER','e1'); tot=0; man=[]
gir=lambda mt:[mt.to_translation().x,mt.to_translation().z,-mt.to_translation().y,mt.to_euler('ZYX').z,mt.to_scale().x]
for n,(VV,FF) in out.items():
    for j,ff in enumerate([FF[i:i+18000] for i in range(0,len(FF),18000)]):
        us={}; vv=[]
        for tri in ff:
            for k in tri:
                if k not in us: us[k]=len(vv); vv.append(VV[k])
        ff=[[us[k] for k in tri] for tri in ff]
        lo=[min(p[0][i] for p in vv) for i in range(3)]; hi=[max(p[0][i] for p in vv) for i in range(3)]; ce=[(a+b)/2 for a,b in zip(lo,hi)]
        fn=f'{n}_{j}_{v}.mesh'; mesh.write('mallas/'+fn,[(tuple(x-y for x,y in zip(p,ce)),nn,c) for p,nn,c in vv],ff); tot+=len(ff)*sum(1 for x,_ in I if x==n)
        man.append(dict(n=n,f=fn,c=ce,t=len(ff),i=[gir(mt) for x,mt in I if x==n]))
json.dump(man,open('manifiesto%d.json'%(PARTE[0] if PARTE else 0),'w'))
def fila(mt,ch): sh,c,sz,rz=ch; p=mt@V(c); k=mt.to_scale().x; return [sh,p.x,p.z,-p.y,mt.to_euler('ZYX').z+rz]+[q*k for q in(sz[0],sz[2],sz[1])]
if not PARTE or PARTE[0]==0:
    cols=[fila(mt,c) for n,mt in I for c in COL.get(n,[])]+[fila(M(),c) for c in MURO]
    YA=lambda p:[p[0],p[2],-p[1]]
    for d in PUERTAS: d['centro']=YA(d['centro']); d['recorrido']=YA(d['recorrido']); d['medida']=[d['medida'][0],d['medida'][2],d['medida'][1]]
    for d in MOVILES:
        for k in('Pivot','Offset','Axis'):
            if k in d: d[k]=YA(d[k])
    json.dump(dict(cols=cols,marcas=[[t_,d_]+gir(mt)[:4] for t_,d_,mt in MARCAS],agua=dict(n='Agua',bajo=AGUA_BAJA,alto=AGUA_ALTA),puertas=PUERTAS,moviles=MOVILES,rutas=RUTAS,islas={n:dict(z=s.z,centro=list(s.c),poly=[list(p) for p in s.poly]) for n,s in IS.items()},lanzamientos=LANZ),open('extras.json','w',encoding='utf-8'),ensure_ascii=False)
print('TOTAL triangulos',tot,'mallas',len(man),'piezas',sum(len(x['i']) for x in man),'mayores',sorted([(x['t']*len(x['i']),x['n'],len(x['i'])) for x in man])[-22:],round(time.time()-t0,1))
