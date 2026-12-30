# Busca piezas que se enciman en un mapa y les toma foto. Lo activa kit.py cuando existe REVISAR:
#   REVISAR=1 bash scripts/map/<mapa>/modelar.sh rev   (ciudad, esmeralda, plaza y arcade: con RAPIDO=1)
# Escribe build/<mapa>/rev/lista.txt y fotos (rojo y azul: lo que se encima).
#   ATRAVIESA: dos cosas distintas se meten una en la otra.   PARPADEA: dos caras de otro color en el mismo plano.
# Lo que no se puede ver desde ningún lado no se reporta. REV_FOTOS=0 da solo la lista.
import bpy,bmesh,math,os,sys,time
import numpy as np
from collections import defaultdict
from mathutils import Vector as V,Matrix as M
from mathutils.bvhtree import BVHTree
PZ=[None]; OBJ={}; VIVOS=[]
MINIMO=float(os.environ.get('REV_MIN','.45')); TOPE=int(os.environ.get('REV_TOPE','170'))
def anota(mod,mat):
    "número de pieza, y a qué cosa pertenece: la llamada desde la escena que la dibujó"
    f=sys._getframe(2); abajo=None
    while f and not (f.f_code.co_name=='<module>' and f.f_code.co_filename.endswith('escena.py')): abajo=f if f.f_code.co_filename.endswith(('escena.py','taller.py')) and not f.f_code.co_name.startswith('<') else abajo; f=f.f_back
    li=f.f_lineno if f else 0
    if abajo is not None: VIVOS.append(abajo)
    k=(mod.n,li,id(abajo) if abajo else 0); o=OBJ.setdefault(k,len(OBJ)); PZ.append((o,li,abajo.f_code.co_name if abajo else '',mat.copy())); return len(PZ)-1
def hereda(dst,src,n0,caras,mt):
    "al copiar un modelo dentro de otro, cada pieza conserva su medida"
    o,li,fn,_=PZ[-1]; a,b=dst.bm.faces.layers.int.get('p'),src.bm.faces.layers.int.get('p'); nuevo={}
    for i,f in enumerate(caras):
        p=f[b]
        if p not in nuevo: PZ.append((o,li,fn,mt@(PZ[p][3] if p else M()))); nuevo[p]=len(PZ)-1
        dst.bm.faces[n0+i][a]=nuevo[p]
def revisar(mods,inst,sal=None):
    t0=time.time(); sal=os.path.join(os.getcwd(),'rev'); os.makedirs(sal,exist_ok=True); [os.remove(os.path.join(sal,f)) for f in os.listdir(sal)]
    W=[]; vs=[]; fs=[]; due=[]; tc=[]      # piezas en el mundo; malla completa
    for ii,(n,mt) in enumerate(inst):
        md=mods[n]; bm=md.bm; ly=bm.faces.layers.int.get('p'); co=bm.faces.layers.float_vector.get('c'); g=defaultdict(list)
        for f in bm.faces: g[f[ly] if ly else 0].append(f)
        for p,ff in g.items():
            loc=PZ[p][3] if p else M(); R3=loc.to_3x3().normalized(); iR=R3.inverted() if abs(R3.determinant())>1e-6 else M.Identity(3); R3=R3 if abs(R3.determinant())>1e-6 else M.Identity(3)
            us={}; pts=[]; tri=[]
            for f in ff:
                for v in f.verts:
                    if v not in us: us[v]=len(pts); pts.append(v.co.copy())
                k=[us[v] for v in f.verts]; tri+=[(k[0],k[i],k[i+1]) for i in range(1,len(k)-1)]
            L=[iR@q for q in pts]; lo=[min(q[i] for q in L) for i in range(3)]; hi=[max(q[i] for q in L) for i in range(3)]
            m3=mt.to_3x3(); s=mt.to_scale().x; ax=(m3@R3).normalized(); c=mt@(R3@V([(a+b)/2 for a,b in zip(lo,hi)])); h=[(b-a)/2*s for a,b in zip(lo,hi)]
            w=[mt@q for q in pts]; b0=len(vs); wi=len(W); vs+=w; fs+=[tuple(b0+k for k in t) for t in tri]; due+=[wi]*len(tri); col=tuple(ff[0][co]); tc+=[col]*len(tri)
            A=np.array(w); W.append(dict(n=n,i=ii,p=p,o=(ii,PZ[p][0] if p else -1),li=PZ[p][1] if p else 0,fn=PZ[p][2] if p else '',lo=A.min(0),hi=A.max(0),c=np.array(c),ax=np.array(ax).T,h=np.array(h),v=w,t=tri,col=col))
    print('revisar: piezas',len(W),'triángulos',len(fs),round(time.time()-t0,1),flush=True)
    todo=BVHTree.FromPolygons(vs,fs); H=[]
    for i in range(40):
        z=-.25+1.2*(i+.5)/40; a=i*2.39996; r=math.sqrt(max(0,1-z*z)); H.append(V((r*math.cos(a),r*math.sin(a),z)))
    def vista(p,mia=None,tope=26):
        "desde dónde se ve bien ese punto: (distancia libre, dirección)"
        mejor=(0,None)
        for d in H:
            h=todo.ray_cast(p+d*.06,d,tope)
            if h[0] is not None and h[1].dot(d)>0: continue      # estaba dentro de algo
            k=h[3] if h[0] is not None else tope
            k*=1-.25*abs(d.z-.35)
            if k>mejor[0]: mejor=(k,d)
        return mejor
    # ---- piezas que se atraviesan
    lo=np.array([w['lo'] for w in W]); hi=np.array([w['hi'] for w in W]); C=np.array([w['c'] for w in W]); AX=np.array([w['ax'] for w in W]); HH=np.array([w['h'] for w in W]); ob=np.array([hash(w['o']) for w in W])
    orden=np.argsort(lo[:,0]); x0=lo[orden,0]; pares=[]
    for a_,a in enumerate(orden):
        b_=np.searchsorted(x0,hi[a,0]-.2); c=orden[a_+1:b_]
        if len(c)==0: continue
        ok=(lo[c,1]<hi[a,1]-.2)&(hi[c,1]>lo[a,1]+.2)&(lo[c,2]<hi[a,2]-.2)&(hi[c,2]>lo[a,2]+.2)&(ob[c]!=ob[a]); c=c[ok]
        if len(c): pares.append(np.stack([np.full(len(c),a),c],1))
    pares=np.concatenate(pares) if pares else np.zeros((0,2),int); print('candidatos',len(pares),round(time.time()-t0,1),flush=True)
    mejor=np.full(len(pares),1e9); eje=np.zeros((len(pares),3)); D=C[pares[:,1]]-C[pares[:,0]]; Aa,Ab,Ha,Hb=AX[pares[:,0]],AX[pares[:,1]],HH[pares[:,0]],HH[pares[:,1]]
    ejes=[Aa[:,i] for i in range(3)]+[Ab[:,i] for i in range(3)]+[np.cross(Aa[:,i],Ab[:,j]) for i in range(3) for j in range(3)]
    for e in ejes:
        L=np.linalg.norm(e,axis=1); val=L>1e-3; e=e/np.maximum(L,1e-9)[:,None]
        s=(np.abs(np.einsum('nij,nj->ni',Aa,e))*Ha).sum(1)+(np.abs(np.einsum('nij,nj->ni',Ab,e))*Hb).sum(1)-np.abs((D*e).sum(1)); m=val&(s<mejor); mejor[m]=s[m]; eje[m]=e[m]
    sel=np.where((mejor>MINIMO)&~((np.abs(eje[:,2])>.8)&(mejor<1.6)))[0]; print('se tocan',len(sel),flush=True)
    G={}; BV={}
    def bv(i):
        if i not in BV: BV[i]=BVHTree.FromPolygons(W[i]['v'],W[i]['t'])
        return BV[i]
    for q in sel[np.argsort(-mejor[sel])]:
        a,b=(int(x) for x in pares[q]); A,B=W[a],W[b]; k=tuple(sorted(((A['n'],A['li'],A['fn']),(B['n'],B['li'],B['fn']))))
        g=G.setdefault(k,dict(d=0,c=0,pts=[],vistos=0)); g['c']+=1
        if len(g['pts'])>=2 or g['vistos']>14: continue
        ov=bv(a).overlap(bv(b)); g['vistos']+=1
        if not ov: continue
        for ta,tb in ov[::max(1,len(ov)//10)]:
            x=[A['v'][i] for i in A['t'][ta]]; y=[B['v'][i] for i in B['t'][tb]]; p=V([(max(min(v[i] for v in x),min(v[i] for v in y))+min(max(v[i] for v in x),max(v[i] for v in y)))/2 for i in range(3)])
            nx=(x[1]-x[0]).cross(x[2]-x[0]).normalized(); ny=(y[1]-y[0]).cross(y[2]-y[0]).normalized(); u=p+(nx+ny).normalized()*.12 if (nx+ny).length>.1 else p
            k_,d=vista(u)
            if k_>3: g['pts'].append((float(mejor[q]),a,b,p,d,k_)); g['d']=max(g['d'],float(mejor[q])); break
    L=[('ATRAVIESA',g['d'],k,g['c'],g['pts'][0]) for k,g in G.items() if g['pts']]
    # ---- caras de distinto color en el mismo plano
    T=np.array([[vs[i] for i in t] for t in fs]); N=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]); ar=np.linalg.norm(N,axis=1); ok=ar>.25; N=N/np.maximum(ar,1e-9)[:,None]; dd=(N*T[:,0]).sum(1); CO=np.array(tc); du=np.array(due); cub=defaultdict(list)
    for i in np.where(ok)[0]:
        n=N[i]; base=(round(n[0]*25),round(n[1]*25),round(n[2]*25)); z=math.floor(dd[i]/.05)
        cub[(*base,z)].append(i)
    Z={}
    def recorte(P,Q,n):
        "área y centro de P∩Q (triángulos en el mismo plano)"
        out=[V(p) for p in P]; q=[V(p) for p in Q]; n=V(n)
        for a,b in zip(q,q[1:]+q[:1]):
            e=n.cross(b-a); new=[]
            for u,w in zip(out,out[1:]+out[:1]):
                su,sw=(u-a).dot(e),(w-a).dot(e)
                if su>=0: new.append(u)
                if su*sw<0: new.append(u.lerp(w,su/(su-sw)))
            out=new
            if len(out)<3: return 0,None
        s=sum(((out[i]-out[0]).cross(out[i+1]-out[0]).length for i in range(1,len(out)-1)))/2; return s,sum(out,V())/len(out)
    for (a,b,c,z),li in cub.items():
        ve=li+cub.get((a,b,c,z+1),[]); 
        if len(ve)<2: continue
        ve=np.array(ve); lo_=T[ve].min(1); hi_=T[ve].max(1)
        for u,i in enumerate(li):
            m=np.where((np.arange(len(ve))>u)&(du[ve]!=du[i])&(np.abs(dd[ve]-dd[i])<.025)&(np.abs(CO[ve]-CO[i]).sum(1)>.09)&np.all((lo_<hi_[u]+.01)&(hi_>lo_[u]-.01),axis=1))[0]
            for j in ve[m]:
                A,B=W[du[i]],W[du[j]]; k=tuple(sorted(((A['n'],A['li'],A['fn']),(B['n'],B['li'],B['fn'])))); g=Z.setdefault(k,dict(a=0,c=0,pt=None,v=0))
                s,p=recorte(T[i],T[j],N[i])
                if s<.12: continue
                g['c']+=1; 
                if g['v']>25: g['a']+=s if g['pt'] else 0; continue
                g['v']+=1; k_,d=vista(p+V(N[i])*.06)
                if k_>3: g['a']+=s; g['pt']=g['pt'] if g['pt'] and g['pt'][0]>s else (s,int(du[i]),int(du[j]),p,(d*.6+V(N[i])).normalized(),k_*.8)
    L2=[('PARPADEA',g['a'],k,g['c'],g['pt']) for k,g in Z.items() if g['pt'] and g['a']>.5]
    L.sort(key=lambda x:-x[1]); L2.sort(key=lambda x:-x[1]); print('atraviesan',len(L),'parpadean',len(L2),round(time.time()-t0,1),flush=True)
    nom=lambda k:' + '.join(f"{n}:{li}{' '+fn if fn else ''}" for n,li,fn in k); lin=[]; fo=[]
    for pre,X in(('a',L),('p',L2)):
        for i,x in enumerate(X):
            p=x[4][3]; lin.append(f"{pre}{i:03d} {x[0]} {x[1]:.2f} x{x[3]} {nom(x[2])} en ({p.x:.1f}, {p.y:.1f}, {p.z:.1f})")
            if i<TOPE: fo.append((f'{pre}{i:03d}',x[4]))
    open(os.path.join(sal,'lista.txt'),'w',encoding='utf-8').write('\n'.join(lin))
    if os.environ.get('REV_FOTOS')!='0': fotos(mods,inst,W,fo,sal); print('fotos',len(fo),round(time.time()-t0,1),flush=True)
    os._exit(0)
def fotos(mods,inst,W,fo,sal):
    S=bpy.context.scene; [bpy.data.objects.remove(o) for o in list(bpy.data.objects)]
    a=bpy.data.materials.new('b'); D={}
    for n,mt in inst:
        if n not in D:
            q=mods[n]; co=q.bm.faces.layers.float_vector.get('c'); me=bpy.data.meshes.new(n); q.bm.to_mesh(me); at=me.color_attributes.new('vc','BYTE_COLOR','CORNER'); v=[]
            for p,f in zip(me.polygons,q.bm.faces): v+=[*(tuple(f[co])),1.0]*p.loop_total
            at.data.foreach_set('color_srgb',v); me.color_attributes.active_color=at; me.polygons.foreach_set('use_smooth',[False]*len(me.polygons)); D[n]=me
        o=bpy.data.objects.new(n,D[n]); o.matrix_world=mt; S.collection.objects.link(o)
    S.render.engine='BLENDER_WORKBENCH'; sh=S.display.shading; sh.light='STUDIO'; sh.color_type='VERTEX'; sh.show_cavity=True; S.display.render_aa='FXAA'; S.view_settings.view_transform='Standard'
    S.render.resolution_x=440; S.render.resolution_y=330; S.render.image_settings.file_format='JPEG'
    c=bpy.data.cameras.new('c'); c.lens=26; c.clip_end=900; c.clip_start=.05; cam=bpy.data.objects.new('c',c); S.collection.objects.link(cam); S.camera=cam
    def marca(w,rgb):
        me=bpy.data.meshes.new('x'); me.from_pydata([tuple(q) for q in w['v']],[],w['t']); me.update(); at=me.color_attributes.new('vc','BYTE_COLOR','CORNER'); at.data.foreach_set('color_srgb',[*rgb,1.0]*len(me.loops)); me.color_attributes.active_color=at
        b=bmesh.new(); b.from_mesh(me); bmesh.ops.remove_doubles(b,verts=b.verts[:],dist=.001); b.normal_update(); [setattr(v,'co',v.co+v.normal*.03) for v in b.verts]; b.to_mesh(me); b.free()
        o=bpy.data.objects.new('x',me); S.collection.objects.link(o); return o
    for nombre,(_,a,b,p,d,k) in fo:
        o1,o2=marca(W[a],(1,.1,.1)),marca(W[b],(.1,.35,1)); r=min(max(5,1.3*min(max(W[a]['h']),max(W[b]['h']))+3),k*.92,24); cam.location=p+d*r; cam.rotation_euler=(-d).to_track_quat('-Z','Y').to_euler(); S.render.filepath=os.path.join(sal,nombre+'.jpg'); bpy.ops.render.render(write_still=True); bpy.data.objects.remove(o1); bpy.data.objects.remove(o2)
