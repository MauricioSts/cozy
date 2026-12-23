# Formas: torno, varredura, prisma macio e superficie implicita (SDF) com normais exatas.
from base_modelagem import *
import numpy as np,openvdb as vdb
TAU=2*math.pi
def malha(vs,fs,m,nome='p',nor=None,loc=None,masc=None,peso=1.,liso_=True,vira=False):
    'cria objeto a partir de listas; m = material ou lista com indice por face em fs=(faces,indices)'
    ix=None
    if isinstance(fs,tuple):fs,ix=fs
    if vira: # casca fechada: garante a normal para fora pelo volume com sinal
        v_=np.array([tuple(v)for v in vs],'f8');v_=v_-v_.mean(0);tr=np.array([(f[0],f[i],f[i+1])for f in fs for i in range(1,len(f)-1)])
        if np.einsum('ij,ij->i',v_[tr[:,0]],np.cross(v_[tr[:,1]],v_[tr[:,2]])).sum()<0:fs=[tuple(f)[::-1]for f in fs]
    me=bpy.data.meshes.new(nome);me.from_pydata([tuple(map(float,v))for v in vs],[],[tuple(map(int,f))for f in fs]);me.polygons.foreach_set('use_smooth',[liso_]*len(me.polygons))
    if ix is not None:me.polygons.foreach_set('material_index',[int(i)for i in ix])
    for x in(m if isinstance(m,list)else[m]):me.materials.append(x)
    for n,d in(('loc',loc),('masc',masc),('nor',nor)):
        if d is not None:a=me.attributes.new(n,'FLOAT_VECTOR','POINT');a.data.foreach_set('vector',np.asarray(d,'f4').ravel())
    me.update();o=bpy.data.objects.new(nome,me);C.objects.link(o);o['peso']=peso;return o
def bez(P,n=8):
    'perfil: pontos (r,z[,raio]) com cantos arredondados pelo raio'
    o=[]
    for i,p in enumerate(P):
        r=p[2] if len(p)>2 else 0;b=V((p[0],p[1]))
        if r and 0<i<len(P)-1:
            a=V(P[i-1][:2]);c=V(P[i+1][:2]);ab=(a-b);cb=(c-b);d1=min(r,ab.length*.499);d2=min(r,cb.length*.499);A=b+ab.normalized()*d1;D=b+cb.normalized()*d2
            for k in range(n+1):t=k/n;q=A*(1-t)**2+b*2*t*(1-t)+D*t*t;o.append((q.x,q.y))
        else:o.append((b.x,b.y))
    return o
def fino(P,passo=.08):
    'subdivide trechos longos do perfil (para o ruido de vertice e as normais)'
    o=[P[0]]
    for a,b in zip(P,P[1:]):
        k=max(1,int(math.dist(a,b)/passo));o+=[(a[0]+(b[0]-a[0])*i/k,a[1]+(b[1]-a[1])*i/k)for i in range(1,k+1)]
    return o
def torno(pf,m,n=72,nome='torno',loc=(0,0,0),rot=(0,0,0),esc=(1,1,1),masc=None,def_=None,peso=1.,ang=math.radians(50)):
    'revolucao. pf de fora-baixo para cima e para dentro (normal para fora). def_(p)->p deforma'
    bm=bmesh.new();pr=None
    for r,z in pf:
        if r<.002:R=[bm.verts.new((0,0,z))]*n
        else:R=[bm.verts.new((r*math.cos(i/n*TAU),r*math.sin(i/n*TAU),z))for i in range(n)]
        if pr:
            for i in range(n):
                f=[]
                for v in(pr[i],pr[(i+1)%n],R[(i+1)%n],R[i]):
                    if v not in f:f.append(v)
                if len(f)>2:bm.faces.new(f)
        pr=R
    if def_:
        for v in bm.verts:v.co=V(def_(v.co.copy()))
    me=bpy.data.meshes.new(nome);bm.normal_update();bm.to_mesh(me);bm.free();me.materials.append(m);me.polygons.foreach_set('use_smooth',[True]*len(me.polygons));me.set_sharp_from_angle(angle=ang)
    o=bpy.data.objects.new(nome,me);C.objects.link(o);o.location=loc;o.rotation_euler=rot;o.scale=esc;o['peso']=peso
    if masc:
        a=me.attributes.new('masc','FLOAT_VECTOR','POINT');a.data.foreach_set('vector',np.array([masc(v.co)for v in me.vertices],'f4').ravel())
    return o
def curva(P,n=12):
    'Catmull-Rom por pontos 3D'
    P=[V(p)for p in P];Q=[P[0]*2-P[1]]+P+[P[-1]*2-P[-2]];o=[]
    for i in range(1,len(Q)-2):
        a,b,c,d=Q[i-1:i+3]
        for k in range(n):t=k/n;o.append(.5*((2*b)+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return o+[P[-1]]
def varre(P,r,m,k=16,fecha=False,seco=None,topo=True,nome='tubo',cima=(0,0,1),peso=1.,masc=None,m_locs=None):
    'varredura: r numero ou funcao(t); seco(ang,t)->(a,b) secao em unidades de r; pontas arredondadas'
    P=[V(p)for p in P];n=len(P);R=r if callable(r)else(lambda t:r);S_=seco or(lambda a,t:(math.cos(a),math.sin(a)));vs=[];fs=[];lo=[];T=[]
    for i in range(n):T.append(((P[(i+1)%n]-P[i-1])if fecha else(P[min(i+1,n-1)]-P[max(i-1,0)])).normalized())
    u=V(cima);u=(u-T[0]*u.dot(T[0]));u=(u if u.length>.05 else V((1,.1,0))).normalized();U=[]
    for i in range(n):
        u=(u-T[i]*u.dot(T[i])).normalized();U.append(u.copy())
    if fecha:
        a=T[0].cross(U[0]);u2=(u-T[0]*u.dot(T[0])).normalized();giro=math.atan2(u2.dot(a),u2.dot(U[0]))
        for i in range(n):U[i]=Matrix.Rotation(-giro*i/n,3,T[i])@U[i]
    comp=0;an=[];
    def anel(c,t,u,q,s,cp):
        w=t.cross(u);A=[];
        for j in range(k):
            a,b=S_(j/k*TAU,q);p=c+u*(b*R(q)*s)+w*(a*R(q)*s);A.append(len(vs));vs.append(p);lo.append((cp,a*R(q),b*R(q)))
        an.append(A)
    cap=0 if fecha or not topo else 4
    for j in range(cap):f=(j+.35)/cap*math.pi/2;anel(P[0]-T[0]*R(0)*(math.cos(f))*.9,T[0],U[0],0,max(.02,math.sin(f)),-R(0)*math.cos(f))
    for i in range(n):
        if i:comp+=(P[i]-P[i-1]).length
        anel(P[i],T[i],U[i],i/(n-1 if not fecha else n),1,comp)
    for j in range(cap)[::-1]:f=(j+.35)/cap*math.pi/2;anel(P[-1]+T[-1]*R(1)*(math.cos(f))*.9,T[-1],U[-1],1,max(.02,math.sin(f)),comp+R(1)*math.cos(f))
    for i in range(len(an)-(0 if fecha else 1)):
        a,b=an[i],an[(i+1)%len(an)]
        for j in range(k):fs.append((a[j],a[(j+1)%k],b[(j+1)%k],b[j]))
    if not fecha:fs.append(tuple(an[0][::-1]));fs.append(tuple(an[-1]))
    o=malha(vs,fs,m,nome,masc=[masc(p)for p in vs]if masc else None,peso=peso,vira=True);o.data.set_sharp_from_angle(angle=1.1)
    if m_locs:a=o.data.attributes.new('loc','FLOAT_VECTOR','POINT');a.data.foreach_set('vector',np.array(lo,'f4').ravel())
    return o
def macio(pts,h,m,b=.1,seg=5,loc=(0,0,0),rot=(0,0,0),coroa=0.,b2=None,peso=1.,nome='macio',masc=None,aneis=5):
    '''prisma com borda redonda embaixo e em cima (perfil em quarto de elipse) e topo levemente abaulado (coroa).
    pts em sentido anti-horario; o miolo e fechado por aneis ate o centro, sem poligono gigante.'''
    n=len(pts);P=[V(p)for p in pts];nn=[]
    for i in range(n):
        a=(P[i]-P[i-1]);c=(P[(i+1)%n]-P[i]);t=(a.normalized()+c.normalized());t=t.normalized()if t.length>1e-6 else c.normalized();nn.append(V((t.y,-t.x)))
    b2=b if b2 is None else b2;lv=[]
    for j in range(seg+1):a=j/seg*math.pi/2;lv.append((b2*(1-math.sin(a)),b2*(1-math.cos(a)),math.sin(a),-math.cos(a)))
    for j in range(seg+1):a=j/seg*math.pi/2;lv.append((b*(1-math.cos(a)),h-b*(1-math.sin(a)),math.cos(a),math.sin(a)))
    vs=[];fs=[];pr=None;c=sum(P,V((0,0)))/n;no=[]
    def anel(q,u,w):
        nonlocal pr;A=list(range(len(vs),len(vs)+n));vs.extend(q);no.extend([(x.x*u,x.y*u,w)for x in nn])
        if pr:
            for i in range(n):fs.append((pr[i],pr[(i+1)%n],A[(i+1)%n],A[i]))
        pr=A
    base=[P[i]-nn[i]*b2 for i in range(n)];topo=[P[i]-nn[i]*b for i in range(n)];fr=[k/aneis for k in range(1,aneis)]
    for f in fr:anel([(*(c+(q-c)*f),0)for q in base],0,-1)
    for d,z,u,w in lv:anel([(*(P[i]-nn[i]*d),z)for i in range(n)],u,w)
    for f in fr[::-1]:anel([(*(c+(q-c)*f),h+coroa*(1-f**2.2))for q in topo],0,1)
    fs.append(tuple(range(n))[::-1]);vs.append((*c,h+coroa));no.append((0,0,1));k=len(vs)-1
    for i in range(n):fs.append((pr[i],pr[(i+1)%n],k))
    o=malha(vs,fs,m,nome,peso=peso,nor=None if coroa>.02 else no,masc=[masc(V(v))for v in vs]if masc else None);o.location=loc;o.rotation_euler=rot;return o
# ---- superficie implicita. f recebe (n,3) e devolve distancia (negativa dentro)
def su(a,b,k):h=np.clip(.5+.5*(b-a)/k,0,1);return b*(1-h)+a*h-k*h*(1-h)     # uniao suave
def ss(a,b,k):return-su(-a,b,k)                                              # a menos b, suave
def si(a,b,k):return-su(-a,-b,k)
def capsula(p,a,b,r,r2=None):
    a=np.array(a,'f4');b=np.array(b,'f4');d=b-a;t=np.clip(((p-a)@d)/(d@d),0,1);return np.linalg.norm(p-a-t[:,None]*d,axis=1)-(r if r2 is None else r+(r2-r)*t)
def elips(p,c,r):q=(p-np.array(c,'f4'))/np.array(r,'f4');k=np.linalg.norm(q,axis=1);k2=np.linalg.norm(q/np.array(r,'f4'),axis=1)+1e-6;return k*(k-1)/k2
def caixa(p,c,m,r):q=np.abs(p-np.array(c,'f4'))-np.array(m,'f4')+r;return np.linalg.norm(np.maximum(q,0),axis=1)+np.minimum(q.max(1),0)-r
def poli2(P):
    'distancia 2D com sinal ate um poligono; devolve funcao(xy)'
    A=np.array(P,'f4');B=np.roll(A,-1,0);E=B-A;L2=(E**2).sum(1)
    def d(q):
        r=np.full(len(q),1e9,'f4');s=np.ones(len(q),'f4')
        for a,b,e,l in zip(A,B,E,L2):
            w=q-a;t=np.clip((w@e)/l,0,1);x=w-t[:,None]*e;r=np.minimum(r,(x*x).sum(1));c1=q[:,1]>=a[1];c2=q[:,1]<b[1];c3=e[0]*w[:,1]>e[1]*w[:,0];s=np.where((c1&c2&c3)|(~c1&~c2&~c3),-s,s)
        return s*np.sqrt(r)
    return d
def extr(d2,z,h,r):
    'extrusao com borda redonda r, de z=0 a h'
    a=d2+r;b=np.abs(z-h/2)-h/2+r;return np.minimum(np.maximum(a,b),0)+np.hypot(np.maximum(a,0),np.maximum(b,0))-r
def ondas(p,s,o=3,sem=0):
    'ruido 3D suave em numpy (soma de senos giradas), barato e continuo'
    g=np.random.default_rng(sem);r=np.zeros(len(p),'f4');A=0
    for i in range(o):
        a=.55**i
        for _ in range(6):k=g.normal(size=3);k=k/np.linalg.norm(k)*s*1.9**i*g.uniform(.7,1.3);r+=a*np.sin(p@k.astype('f4')+g.uniform(0,6.28))
        A+=a*1.9
    return r/A
def implicita(f,lo,hi,m,vox=.03,tris=8000,masc=None,mat_=None,nome='sdf',peso=1.):
    lo=np.array(lo,'f4');hi=np.array(hi,'f4');n=np.ceil((hi-lo)/vox).astype(int)+1;ax=[lo[i]+np.arange(n[i])*vox for i in range(3)];G=np.stack(np.meshgrid(*ax,indexing='ij'),-1).reshape(-1,3).astype('f4')
    D=np.concatenate([f(x)for x in np.array_split(G,max(1,len(G)//400000))]).reshape(n);g=vdb.FloatGrid(9.);g.copyFromArray(np.clip(D,-vox*4,vox*4).astype('f4'),tolerance=0);vs,qs=g.convertToQuads(0.)
    vs=np.asarray(vs,'f4')*vox+lo;qs=np.asarray(qs)[:,::-1]
    me=bpy.data.meshes.new('t');me.from_pydata(vs.tolist(),[],qs.tolist());o=bpy.data.objects.new('t',me);C.objects.link(o);nt=len(qs)*2
    if nt>tris:q=o.modifiers.new('d','DECIMATE');q.ratio=tris/nt
    bpy.context.view_layer.update();e=bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()));vs=np.empty(len(e.vertices)*3,'f4');e.vertices.foreach_get('co',vs);vs=vs.reshape(-1,3);fs=[tuple(p.vertices)for p in e.polygons];bpy.data.objects.remove(o)
    def grad(p,h):return np.stack([f(p+np.eye(3,dtype='f4')[i]*h)-f(p-np.eye(3,dtype='f4')[i]*h)for i in range(3)],1)/(2*h)
    for _ in range(3):
        gr=grad(vs,vox*.4);vs=vs-np.clip(f(vs),-vox,vox)[:,None]*gr/np.maximum((gr**2).sum(1),.2)[:,None]
    gr=grad(vs,vox*.6);nn=gr/np.maximum(np.linalg.norm(gr,axis=1,keepdims=True),1e-6)
    # triangula e orienta cada face pela normal exata: laminas viradas pela projecao viravam furinhos
    fs=np.array([t for x in fs for t in([x]if len(x)==3 else[x[:3],(x[0],x[2],x[3])])]);A=vs[fs];fn=np.cross(A[:,1]-A[:,0],A[:,2]-A[:,0]);vir=(fn*nn[fs].sum(1)).sum(1)<0;fs[vir]=fs[vir][:,::-1];fs=[tuple(x)for x in fs.tolist()]
    ix=mat_(np.array([vs[list(x)].mean(0)for x in fs]),np.array([nn[list(x)].mean(0)for x in fs]))if mat_ else None
    return malha(vs,(fs,ix)if ix is not None else fs,m,nome,nor=nn,masc=masc(vs,nn)if masc else None,peso=peso)

def loft(R,m,nome='loft',volta=False,tampas=(True,True),ang=1.,peso=1.,masc=None,vira=True):
    'pele entre aneis fechados com o mesmo numero de pontos. volta=True liga o ultimo ao primeiro'
    n=len(R[0]);vs=[tuple(p)for r in R for p in r];fs=[];k=len(R)
    for i in range(k if volta else k-1):
        a=i*n;b=((i+1)%k)*n
        for j in range(n):fs.append((a+j,a+(j+1)%n,b+(j+1)%n,b+j))
    if not volta:
        for t,i in((tampas[0],0),(tampas[1],k-1)):
            if t:
                c=len(vs);vs.append(tuple(np.mean(np.array(R[i]),0)))
                for j in range(n):q=(i*n+(j+1)%n,i*n+j,c);fs.append(q if i==0 else q[::-1])
    o=malha(vs,fs,m,nome,masc=[masc(V(v))for v in vs]if masc else None,peso=peso,vira=vira);o.data.set_sharp_from_angle(angle=ang);return o
def interp(T,Y,t):
    'curva suave (Catmull-Rom nao uniforme simplificada) por amostras; Y pode ter varias colunas'
    T=np.array(T,float);Y=np.array(Y,float);Y=Y if Y.ndim>1 else Y[:,None];t=np.atleast_1d(t).astype(float);i=np.clip(np.searchsorted(T,t,side='right')-1,0,len(T)-2);D=np.gradient(Y,T,axis=0);h=(T[i+1]-T[i])[:,None];s=((t-T[i])/(T[i+1]-T[i]))[:,None]
    r=(2*s**3-3*s**2+1)*Y[i]+(s**3-2*s**2+s)*h*D[i]+(-2*s**3+3*s**2)*Y[i+1]+(s**3-s**2)*h*D[i+1];return r[:,0]if r.shape[1]==1 else r
def enxuga(P,tol=.0016,longo=.45):
    'tira do perfil os pontos que nao mudam a silhueta (Douglas-Peucker) e quebra trechos muito longos'
    P=[tuple(p[:2])for p in P]
    def rdp(a,b):
        A=np.array(P[a]);B=np.array(P[b]);d=B-A;L=np.hypot(*d)
        if b-a<2:return[a]
        q=np.array(P[a+1:b])-A;e=np.abs(q[:,0]*d[1]-q[:,1]*d[0])/L if L>1e-6 else np.hypot(q[:,0],q[:,1]);i=int(e.argmax())
        return[a]if e[i]<tol else rdp(a,a+1+i)+rdp(a+1+i,b)
    return fino([P[i]for i in rdp(0,len(P)-1)+[len(P)-1]],longo)
