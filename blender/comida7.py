# O dia de vento: bolinho de arroz com alga, melao em bolinhas e o boleador, biju, abacate e o batedor de manivela.
from comida6 import *
from mathutils import geometry
import materiais
A74=FUNDA.replace('.70','.74')
# ---------------------------------------------------------------- arroz: cada grao tem lugar, eixo e altura de verdade.
# A malha segue a forma lisa e sobe um pouco em cada grao (silhueta e sombra); o material lanca um raio em todos eles e tira dali o relevo e a cor.
GL,GW,GH=.120,.060,.053 # meio comprimento, meia largura e meia altura do grao cozido
def nabla(f,p,h=.012):e=np.eye(3,dtype='f4')*h;return np.stack([f(p+e[i])-f(p-e[i])for i in range(3)],1)/(2*h)
def uni(v):return v/np.maximum(np.linalg.norm(v,axis=1,keepdims=True),1e-6)
def cola(f,p,n=5):
    'leva os pontos ate a superficie f=0'
    for _ in range(n):gr=nabla(f,p);p=p-f(p)[:,None]*gr/np.maximum((gr**2).sum(1),.25)[:,None]
    return p.astype('f4')
def semeia(f,n,lo,hi,sem,solto=.13,sobe=.011,cheio=.75,voltas=20,empina=.24,onde=None):
    """espalha n graos na superficie f=0 e deixa que se empurrem ate se acomodarem, como na mao; por baixo, uma segunda camada fecha os vaos.
    solto = quanto cada um se inclina; empina = quantos ficam de ponta; sobe = quanto uns passam dos outros. Devolve centro, eixo, normal e tamanho"""
    g=np.random.default_rng(sem);q=g.uniform(lo,hi,(90000,3)).astype('f4');q=q[np.abs(f(q))<.06];q=cola(f,q[:n*9])
    if onde is not None:q=q[onde(q)]
    def longe(k,D): # sempre o ponto mais longe dos ja escolhidos
        L_=[]
        for _ in range(k):i=int(D.argmax());L_.append(i);D=np.minimum(D,((q-q[i])**2).sum(1))
        return np.array(L_),D
    ix,_=longe(n,g.uniform(8,9,len(q)));C_=q[ix];N_=uni(nabla(f,C_));A_=g.normal(size=C_.shape);A_=uni(A_-N_*(A_*N_).sum(1,keepdims=True));T_=np.array([-.60,0,.60])*GL
    for _ in range(voltas):
        i,j=np.nonzero(((C_[:,None]-C_[None])**2).sum(2)<(2*GL+2*GW)**2);k=(i!=j)&((N_[i]*N_[j]).sum(1)>.2);i,j=i[k],j[k];dC=np.zeros_like(C_);dA=np.zeros_like(C_)
        for a in T_:
            for b in T_:v=C_[i]+A_[i]*a-C_[j]-A_[j]*b;d=np.linalg.norm(v,axis=1);e=np.maximum(0,2*GW*.94-d)/np.maximum(d,1e-5)*.15;e=v*e[:,None];np.add.at(dC,i,e);np.add.at(dA,i,e*a)
        C_=cola(f,C_+dC,1);N_=uni(nabla(f,C_));A_=A_+dA/(GL*GL*1.1);A_=uni(A_-N_*(A_*N_).sum(1,keepdims=True))
    m=int(n*cheio);D=np.min([((q[:,None]-(C_+A_*t)[None])**2).sum(2).min(1)for t in T_],0);k2,_=longe(m,D.copy());C2=q[k2];N2=uni(nabla(f,C2));A2=g.normal(size=C2.shape);A2=uni(A2-N2*(A2*N2).sum(1,keepdims=True))
    ti=solto*g.normal(size=n+m).clip(-2,2);de=g.random(n+m)<empina;ti=np.where(de,np.sign(g.normal(size=n+m))*g.uniform(.45,1.05,n+m),ti);s=g.uniform(.90,1.10,n+m);al=np.sqrt((GL*np.sin(ti))**2+(GH*np.cos(ti))**2)*s # quanto o grao inclinado sobe acima do proprio centro
    alt=np.concatenate([.016+sobe*g.normal(size=n).clip(-1.6,1.7),-.030+.008*g.normal(size=m)]);C_=np.concatenate([C_,C2]);N_=np.concatenate([N_,N2]);A_=np.concatenate([A_,A2]);C_=C_+N_*(alt-al)[:,None];A_=uni(A_*np.cos(ti)[:,None]+N_*np.sin(ti)[:,None]);N_=uni(N_-A_*(A_*N_).sum(1,keepdims=True))
    return np.concatenate([C_,A_,N_,s[:,None]],1).astype('f4')
def altura(G,p,r,fundo=-.10):
    'altura do grao mais alto que o raio p+t*r encontra (a mesma conta do material)'
    H=np.full(len(p),fundo,'f4')
    for g in G:
        d=p-g[:3];b=np.cross(g[6:9],g[3:6]);E=np.stack([g[3:6]/(GL*g[9]),b/(GW*g[9]),g[6:9]/(GH*g[9])]).astype('f4');q=d@E.T;s=r@E.T;A=(s*s).sum(1);B=(q*s).sum(1);c=q-(B/A)[:,None]*s;e=1-np.abs(c[:,0])**2.6-c[:,1]**2-c[:,2]**2;t=np.where(e>0,-B/A+np.maximum(e,0)**.75/np.sqrt(A),-9);H=np.where((t>H)&(t<.3),t,H)
    return H
def engraoa(o,G,k=.62,teto=None):
    'sobe cada vertice ate a altura do grao que passa por ali; guarda em M.x quanto subiu e deixa a normal lisa'
    me=o.data;n=len(me.vertices);v=np.empty(n*3,'f4');me.vertices.foreach_get('co',v);v=v.reshape(-1,3);r=np.empty(n*3,'f4');me.attributes['nor'].data.foreach_get('vector',r);r=r.reshape(-1,3);h=altura(G,v,r)*k
    if teto is not None:h=np.minimum(h,teto(v))
    h=np.where((v[:,2]<.02)&(r[:,2]<-.6),0,h);v=v+r*h[:,None];v[:,2]=np.maximum(v[:,2],0);me.vertices.foreach_set('co',v.ravel());a=me.attributes.get('masc')or me.attributes.new('masc','FLOAT_VECTOR','POINT');a.data.foreach_set('vector',np.stack([h,h*0,h*0],1).astype('f4').ravel());me.update();return o
RAIO="""
float cx[$n]={$c0},cy[$n]={$c1},cz[$n]={$c2},ax[$n]={$a0},ay[$n]={$a1},az[$n]={$a2},nx[$n]={$n0},ny[$n]={$n1},nz[$n]={$n2},ge[$n]={$ge};
float h1=-.10,h2=-.10,gi=-1;vector gq=vector(0),R=normalize((vector)Nn);
for(int i=0;i<$n;i++){vector d=vector(Q[0]-cx[i],Q[1]-cy[i],Q[2]-cz[i]);float dn=dot(d,R);
 if(dot(d,d)-dn*dn<.0190){vector a=vector(ax[i],ay[i],az[i]),n=vector(nx[i],ny[i],nz[i]),b=cross(n,a);float s=1/ge[i];vector q=vector(dot(d,a)*$L,dot(d,b)*$W,dot(d,n)*$H)*s,r=vector(dot(R,a)*$L,dot(R,b)*$W,dot(R,n)*$H)*s;float A=dot(r,r),B=dot(q,r);vector c=q-(B/A)*r;float e=1-pow(fabs(c[0]),2.6)-c[1]*c[1]-c[2]*c[2];
  if(e>0){float t=pow(e,.75)/sqrt(A)-B/A;if(t<.3){if(t>h1){h2=h1;h1=t;gi=i;gq=vector(c[0],c[1],sqrt(e));}else if(t>h2)h2=t;}}}}
float ju=max(0,$k-(h1-h2))/$k;float gh=h1+ju*ju*$k*.25+M[0]; /* onde dois graos se encostam o amido faz uma colinha */
"""
def raio(G,k=.015):
    l=lambda i:','.join('%.4f'%x for x in G[:,i]);d=dict(n=len(G),L='%.4f'%(1/GL),W='%.4f'%(1/GW),H='%.4f'%(1/GH),k='%.4f'%k,ge=l(9),**{p+str(i):l(j*3+i)for j,p in enumerate('can')for i in range(3)});t=RAIO
    for x in sorted(d,key=lambda x:-len(x)):t=t.replace('$'+x,str(d[x]))
    return t
ARROZ="""
float r1=gi<0?.5:(float)noise("hash",gi*1.71+.31),r2=gi<0?.5:(float)noise("hash",gi*2.93+.77);float g=fbm(Q*1.4+vector(4),3);float g2=fbm(Q*24+vector(gi*3),2);float cu=gq[2];float fu=sm(-.088,-.008,gh);
/* o miolo do grao e leitoso, a beira e as pontas deixam passar a luz */
color c=mix(#E9DFC9,#FFFCF3,sm(.10,.72,cu+.10*g2));c=mix(c,#FFFFFF,step(.60,r1)*.60*cu);c=mix(c,#EFE5CE,step(r2,.24)*.50);c=mix(c,#E6DFCC,sm(.62,1.0,fabs(gq[0]))*.40);c=mix(c,#B79F70,(1-fu)*.80);c=mix(c,c*color(.74,.69,.58),ju*(.66-.25*cu));c=c*(1+.025*g);
cor=c*.87;rug=mix(.55,.27+.17*r1,fu)+.07*g2;alt=.90*gh+.0022*g2;"""
def arroz(f,G,lo,hi,vox,m=None,teto=None,k=.62):return engraoa(implicita(f,lo,hi,m or osl(raio(G)+ARROZ,'arroz'),vox,99999),G,k,teto)
# ---- o bolinho, deitado: triangulo de cantos redondos com a ponta para +y (-z no jogo)
def lados(P,barriga,n=9):
    'poligono de lados levemente abaulados'
    o=[]
    for (a,b),q in zip(zip(P,P[1:]+P[:1]),barriga):
        a,b=V(a),V(b);d=(b-a).normalized();nn=V((d.y,-d.x));o+=[tuple(a.lerp(b,i/n)+nn*(q*math.sin(math.pi*i/n)))for i in range(n)]
    return o
TRI=poli2(lados([(-.575,-.481),(.575,-.481),(0,.578)],(.018,.040,.040)))
def f_bolinho(p):
    x,y,z=p.T;d2=TRI(p[:,:2])-.257+.010*ondas(p*[1,1,.5],3.1,2,4);z=z+.045*np.clip((x*x+(y+.12)**2)/.62,0,1.3)*(z>.4)+.008*ondas(p*[1,1,0],2.6,2,7);return extr(d2,z,.955,.245)
CXB=((-.98,-.94,-.06),(.98,.98,1.08));_bo=[]
def g_bolinho(): # os mesmos graos nos dois: quando a alga abraca, nada pula
    if not _bo:_bo.append(semeia(f_bolinho,392,*CXB,sem=5))
    return _bo[0]
@peca('bolinho_sem_alga',1024,dist=.35,folga=True)
def _():arroz(f_bolinho,g_bolinho(),*CXB,.0452)
# ---- alga: folha fina prensada. p = (atraves, ao comprido, 0) em unidades
ALGA="""
float g=fbm(p*1.5+vector($s),4);float fi=fbm(vector(p[0]*30,p[1]*4.5,0)+vector($s),4);float fj=fbm(vector(p[0]*5,p[1]*34,0)+vector(3+$s),3);float ma=sm(-.30,.45,fbm(p*4.6+vector(7+$s),4)+.35*g);float fu=poco(p*17+vector($s),.05,.17,.12);
/* a esteira de secar deixa risquinhos parados, um ao lado do outro */
float es=.5+.5*sin(p[0]*104+1.6*sn(p*2.3));color c=mix(#18281B,#233A20,ma);c=mix(c,#435C30,sm(.02,.60,fi+.45*fj)*.32);c=mix(c,#0E1814,sm(.10,.55,-g)*.45);c=mix(c,#6E7F42,fu*.55);c=mix(c,c*1.22,es*.25)*.86;
"""
def alga_abraca(G):
    'a tira que sobe pela frente e entra um pouco por cima: acha a pele do bolinho com raios que saem de dentro dele'
    NX,NS=17,34;yc,zc=-.27,.47;U_=np.linspace(-1,1,NX)
    def pele(x,t,yc_=yc):
        d=np.stack([x*0,-np.sin(t),np.cos(t)],1).astype('f4');o=np.stack([x,x*0+yc_,x*0+zc],1).astype('f4');a=np.zeros(len(x));b=np.full(len(x),1.2)
        for _ in range(24):m=(a+b)/2;k=f_bolinho((o+d*m[:,None]).astype('f4'))<0;a=np.where(k,m,a);b=np.where(k,b,m)
        return (o+d*a[:,None]).astype('f4')
    t=np.linspace(0,math.radians(140),260);q=pele(t*0,t);t=t[q[:,2]>.040];q=pele(t*0,t);s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(q,axis=0),axis=1))];S_=np.linspace(0,s[-1],NS);T_=np.interp(S_,s,t);X,Tq=np.meshgrid(U_,T_);Sq=np.repeat(S_[:,None],NX,1)
    beira=.444+.006*np.sin(Sq*9+1)+.004*np.sin(Sq*23);x=(X*beira).ravel();to=(Sq/S_[-1]).ravel();yc_=yc+.016*np.sin(x*7+.6)*np.clip(1-to*4,0,1);p=pele(x,Tq.ravel(),yc_);n=uni(nabla(f_bolinho,p));h=np.maximum(np.mean([altura(G,p+np.array([a,0,0],'f4'),n)for a in(-.03,0,.03)],0),-.035)
    of=.021+.16*h;P_=p+n*of[:,None];bo=[*range(NX)]+[r*NX+NX-1 for r in range(1,NS)]+[(NS-1)*NX+c for c in range(NX-2,-1,-1)]+[r*NX for r in range(NS-2,0,-1)];k=len(P_);vs=np.concatenate([P_,p[bo]-n[bo]*.03]);vs[:,2]=np.maximum(vs[:,2],.004)
    fs=[(r*NX+c,(r+1)*NX+c,(r+1)*NX+c+1,r*NX+c+1)for r in range(NS-1)for c in range(NX-1)]+[(bo[i],bo[(i+1)%len(bo)],k+(i+1)%len(bo),k+i)for i in range(len(bo))]
    ma=np.stack([of,Sq.ravel(),np.zeros(k)],1);ma=np.concatenate([ma,np.stack([of[bo]*0-.02,Sq.ravel()[bo],np.ones(len(bo))],1)]);no=np.concatenate([n,n[bo]])
    m=osl(raio(G,.050)+'point p=point(Q[0],M[1],0);'+ALGA+"""float bd=min(.446-fabs(Q[0]),M[1]);c=mix(c,#56703B,sm(.016,.0,bd)*.55*(1-M[2]));cor=mix(c,#33482A,M[2]*.5);rug=.52+.12*g-.06*ma+.10*fu+.05*fi;alt=.22*max(gh,-.050)+.0042*fi+.0028*fj+.0012*es-.004*fu;""",'alga',s=2)
    o=malha(vs,fs,m,'alga',masc=ma,vira=False);me=o.data;f0=me.polygons[NX*4+3];A=f0.normal
    if A.dot(V(n[f0.vertices[0]]))<0:me.flip_normals()
    o.data.set_sharp_from_angle(angle=.9);return o
def sob_alga(v,folga=0.):return (np.abs(v[:,0])<.452-folga)&(v[:,1]<-.262-folga)
@peca('bolinho_de_arroz',1024,dist=.35,folga=True)
def _():
    G=g_bolinho();o=arroz(f_bolinho,G,*CXB,.0452,teto=lambda v:np.where(sob_alga(v,-.012),-.006,9.));bm=bmesh.new();bm.from_mesh(o.data);bm.verts.ensure_lookup_table()
    k=sob_alga(np.array([v.co for v in bm.verts]),.045);bmesh.ops.delete(bm,geom=[f for f in bm.faces if all(k[v.index]for v in f.verts)and f.calc_center_median().z>.17],context='FACES');bm.to_mesh(o.data);bm.free();alga_abraca(G)['peso']=1.1
# ---- melao: a polpa e uma so em todas as pecas. p = posicao no melao inteiro (origem no meio do corte)
POLPA="""
vector d=normalize(vector(p[0],p[1],p[2]*.6)+vector(1e-4));float R3=length(p);float fi=fbm(d*52+vector(R3*1.5),4);float fg=fbm(d*15+vector(R3*.9+3),3);float nu=fbm(p*1.1+vector(5),3);float gr=fbm(p*34,3);
color c=mix(#EE8231,#F6A052,clamp(.5+.8*nu+.35*fg,0,1));c=mix(c,#FFCC92,sm(.03,.42,fi+.25*fg)*.46);c=mix(c,#DB6A20,sm(.05,.48,-fi-.25*fg)*.36);c=c*(1+.05*gr);
float mo=fbm(p*2.4+vector(9),3);rug=.22+.12*mo+.05*gr;alt=.0024*fi+.0014*gr+.004*mo;
"""
def bola(R,zc,nu=40,nv=24,faceta=(.10,-.42,.90),h=.405,sem=1):
    'bola tirada com o boleador: redonda, com a face chata por onde a concha entrou'
    f=V(faceta).normalized();vs=[];fs=[];ma=[]
    for j in range(nv+1):
        t=j/nv*math.pi
        for i in range(1 if j in(0,nv)else nu):
            a=i/nu*TAU;d=V((math.sin(t)*math.cos(a),math.sin(t)*math.sin(a),-math.cos(t)));r=R*(1-.010*(1+noise.noise(d*1.7+V((sem*3.1,0,0)))));c=d.dot(f);k=.022
            if c>.3:x=h/c;q=min(max(.5+.5*(x-r)/k,0),1);m=x*(1-q)+r*q-k*q*(1-q);ma.append((1-q,0,0));r=m
            else:ma.append((0,0,0))
            vs.append(d*r+V((0,0,zc)))
    I=lambda j,i:0 if j==0 else(1+(nv-1)*nu if j==nv else 1+(j-1)*nu+i%nu)
    for j in range(nv):
        for i in range(nu):q=[I(j,i),I(j,i+1),I(j+1,i+1),I(j+1,i)];q=[x for k,x in enumerate(q)if x not in q[:k]];fs.append(q)
    return vs,fs,ma
@peca('melao_bola',512,dist=.5,folga=True)
def _():
    vs,fs,ma=bola(.512,.512);malha(vs,fs,osl('point p=point(Q[0],Q[1]-1.24,Q[2]-.512);'+POLPA+"""
vector q=Q-point(0,0,.512);float be=M[0]*(1-M[0])*4;/* a quina da face chata pega luz; a concha deixa um risco em volta */
float ri=sm(-.012,.012,dot(q,vector(.10,-.42,.90))+.02+.03*sn(q*2.1))*(1-M[0]);c=mix(c,#FFD9A6,be*.45);c=mix(c,#FFC68A,M[0]*.28);cor=c*(1-.07*(1-ri)*(1-M[0]));alt=alt*(1+.5*M[0])+.0035*ri;"""+A74,'polpa'),'bola',masc=ma)
# ---- folha fina com frente, verso e beira (biju, papel, alga)
def chapa(F,U,W,esp,m,masc=None,guarda=None,nome='chapa',peso=1.,ang=.8):
    'F(u,w)->(n,3) e a folha do meio; U e W, as amostras; guarda(u,w,lado) escolhe as faces que ficam (lado 1 frente, -1 verso, 0 beira)'
    U=np.asarray(U,float);W=np.asarray(W,float);a,b=len(U),len(W);u,w=[x.ravel()for x in np.meshgrid(U,W,indexing='ij')];e=1e-3;P=F(u,w);N=uni(np.cross(F(u+e,w)-F(u-e,w),F(u,w+e)-F(u,w-e)));t=(esp(u,w)if callable(esp)else np.full(len(u),esp))[:,None]/2;n=a*b;g=guarda or(lambda *x:True);fs=[]
    for i in range(a-1):
        for j in range(b-1):
            uu,ww=(U[i]+U[i+1])/2,(W[j]+W[j+1])/2;q=(i*b+j,(i+1)*b+j,(i+1)*b+j+1,i*b+j+1)
            if g(uu,ww,1):fs.append(q)
            if g(uu,ww,-1):fs.append(tuple(x+n for x in q[::-1]))
    L_=[i*b for i in range(a)]+[(a-1)*b+j for j in range(1,b)]+[i*b+b-1 for i in range(a-2,-1,-1)]+[j for j in range(b-2,0,-1)]
    for k,x in enumerate(L_):
        y=L_[(k+1)%len(L_)]
        if g((u[x]+u[y])/2,(w[x]+w[y])/2,0):fs.append((y,x,x+n,y+n))
    ma=masc(np.r_[u,u],np.r_[w,w],np.r_[np.ones(n),-np.ones(n)])if masc else None;vs=np.concatenate([P+N*t,P-N*t]);us=sorted({x for f in fs for x in f});nv={x:k for k,x in enumerate(us)}
    o=malha(vs[us],[[nv[x]for x in f]for f in fs],m,nome,masc=ma[us]if ma is not None else None,peso=peso);o.data.set_sharp_from_angle(angle=ang);return o
# ---- biju: folha de massa enrolada ainda quente. M=(posicao ao longo, comprimento do rolo, perto da ponta)
BIJU="""
point p=point(M[0],M[1],$s);float g=fbm(p*1.5,4);float g2=fbm(p*5.5+vector(3),4);float gf=fbm(p*30,3);float bo=poco(point(p[0]*8.5,p[1]*8.5,$s+1),.12,.34,.50);float bf=poco(point(p[0]*22,p[1]*22,$s+5),.12,.36,.65);
/* losangos fininhos da chapa de ferro */
float la=(p[0]+p[1]*1.5)*6.2,lb=(p[0]-p[1]*1.5)*6.2;la=fabs(la-floor(la)-.5);lb=fabs(lb-floor(lb)-.5);float lo=max(sm(.40,.485,la),sm(.40,.485,lb));
float to=clamp(.47+1.0*g+.45*g2+.55*M[2]-.10*bo,0,1);color c=mix(#F7D894,#E9AE58,sm(.05,.50,to));c=mix(c,#BE7430,sm(.50,.82,to)*.88);c=mix(c,#86491F,sm(.80,1.0,to)*.75);c=mix(c,#FBE9C0,bo*.38*(1-M[2]));c=mix(c,#9C5B26,lo*.50);c=mix(c,c*.86,bf*.30);c=c*(1+.07*gf);
rug=.45+.10*g2-.08*bo;alt=.0090*bo-.0030*bf-.0060*lo+.0030*g2+.0012*gf;"""+FUNDA.replace('cor=','cor=c;cor=')
def rolo(L=.86,voltas=1.95,r0=.176,r1=.242,giro=.95,a0=.30,sem=0,esq=.075,dir_=.075,xs=None):
    'devolve F(u,s) do rolo: u de 0 a 1 ao longo, s de 0 (miolo) a 1 (beira de fora, que cruza o topo na diagonal)'
    fase=np.random.default_rng(sem).uniform(0,6.28,12)
    def rag(s,k):q=s*voltas*TAU;return .5+.5*(.55*np.sin(q*1.3+fase[k])+.30*np.sin(q*3.1+fase[k+1])+.15*np.sin(q*8.3+fase[k+2]))
    def F(u,s):
        xa=-L+esq*rag(s,0);xb=L-dir_*rag(s,3);x=xa+(xb-xa)*u;th=a0+giro*x+.05*np.sin(x*5+fase[6])+(s-1)*voltas*TAU;r=r0+(r1-r0)*s+.0045*np.sin(x*4.3+th*2+fase[7])+.0030*np.sin(x*9-th*3+fase[8]);return np.stack([x,r*np.sin(th),r*np.cos(th)+.25],1)
    return F
@peca('biju',1024,dist=.35,folga=True)
def _():
    v=1.95;F=rolo(voltas=v);U=np.r_[0,.012,.035,np.linspace(.07,.93,21),.965,.988,1];s1=1-1.04/v;ma=lambda u,s,l:np.stack([(u-.5)*1.72,s*v*1.36+(l<0)*7,np.clip(1-np.minimum(u,1-u)/.05,0,1)*.8+np.clip(1-(1-s)*v*TAU*.24/.035,0,1)*.5],1).clip(-9,99);m=osl(BIJU,'biju',s=2)
    chapa(F,U,np.linspace(s1,1,37),.021,m,ma,lambda u,s,l:l==1 or(l==0 and s>s1+1e-6),'fora',1.)
    ponta=lambda u,s,l:min(u,1-u)<(.24 if l<0 and s<1/v else .05)and not(l==1 and s>s1+.02)and not(l==0 and 0<u<1 and s>.5)
    chapa(F,U,np.linspace(0,1,64),.021,m,ma,ponta,'dentro',.42)
def sem_base(o,z=.03,dentro=None):
    'troca as faces de baixo, que ninguem ve, por uma tampa so'
    bm=bmesh.new();bm.from_mesh(o.data);bm.normal_update();bmesh.ops.delete(bm,geom=[f for f in bm.faces if f.normal.z<-.55 and f.calc_center_median().z<z],context='FACES');bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS');bmesh.ops.holes_fill(bm,edges=[e for e in bm.edges if e.is_boundary],sides=0);bm.to_mesh(o.data);bm.free();return o
GRAO="""vector q=M;float g=fbm(Q*24,2);float cu=1-sm(.35,1.0,fabs(q[0]));color c=mix(#E9DFC9,#FFFCF3,sm(.0,.8,cu+.1*g));cor=c*.87;rug=.30+.08*g;alt=.0022*g;"""
def grao_solto(P_,m,sem=0):
    'graos inteiros caidos em volta. P_: (x,y,z,giro,tamanho)'
    for x,y,z,a,s in P_:
        bm=bmesh.new();bmesh.ops.create_uvsphere(bm,u_segments=8,v_segments=6,radius=1);ma=[]
        for v in bm.verts:c=v.co.copy();ma.append((c.z,c.x,c.y));v.co=Matrix.Rotation(a,3,'Z')@V((c.z*GL*s,c.x*GW*s+.012*(c.z**2)*s,c.y*GH*s))+V((x,y,z))
        me=bpy.data.meshes.new('grao');bm.normal_update();bmesh.ops.recalc_face_normals(bm,faces=bm.faces);bm.to_mesh(me);bm.free();me.materials.append(m);me.polygons.foreach_set('use_smooth',[True]*len(me.polygons));o=bpy.data.objects.new('grao',me);C.objects.link(o);o['peso']=.8;a_=me.attributes.new('masc','FLOAT_VECTOR','POINT');a_.data.foreach_set('vector',np.array(ma,'f4').ravel())
# ---- o punhado ainda solto, antes de apertar
def f_punhado(p):
    d=su(elips(p,(0,.02,.30),(.74,.70,.60)),elips(p,(.24,-.20,.58),(.40,.36,.34)),.16);d=su(d,elips(p,(-.30,.14,.50),(.40,.38,.33)),.14);d=su(d,elips(p,(.12,.30,.66),(.30,.28,.24)),.12);d=su(d,elips(p,(-.36,-.36,.20),(.30,.28,.24)),.12);return si(d+.040*ondas(p,4.6,3,11),-p[:,2],.05)
CXP=((-1.0,-1.0,-.08),(1.0,1.0,1.10))
@peca('arroz_punhado',1024,dist=.35,folga=True)
def _():
    G=semeia(f_punhado,330,*CXP,sem=11,solto=.30,sobe=.020,empina=.40,onde=lambda q:q[:,2]>.03);sem_base(arroz(f_punhado,G,*CXP,.0455,k=.75));grao_solto([(.80,-.30,.050,.5,1),(.62,-.62,.050,2.1,1),(-.78,-.34,.050,1.1,.95),(-.70,.50,.050,2.6,1),(.70,.50,.050,1.5,1)],osl(GRAO,'grao'))
# ---- o arroz da tigela: cupula fofa, com os sulcos da colher
def f_monte(p):
    x,y,z=p.T;r=np.hypot(x,y);h=.86*np.maximum(1-(np.minimum(r,1.655)/1.66)**2.6,0)**.62;d=(z-h)*.62;d=d+.055*ondas(p*[1,1,.4],2.7,3,21);d=np.maximum(d,(r-1.585)*.9);return si(d,-z,.03)
CXM=((-1.75,-1.75,-.08),(1.75,1.75,1.05))
@peca('arroz_monte',1024,dist=.45,folga=True)
def _():G=semeia(f_monte,560,*CXM,sem=23,solto=.24,sobe=.016,empina=.32,cheio=.80,onde=lambda q:q[:,2]>.04);sem_base(arroz(f_monte,G,*CXM,.0605,k=.72))
# ---- a tigela de louca: azul de cobalto pintado a mao na beira de dentro
LOUCA="""
float an=atan2(Q[1],Q[0])/6.28318;float s=M[0],de=M[1];float g=fbm(Q*1.2,4);float gp=fbm(Q*5+vector(3),4);float gf=fbm(vector(Q[0]*22,Q[1]*22,Q[2]*22),3);
color bra=mix(#EFE6D3,#FBF6EA,clamp(.5+.8*g,0,1));bra=mix(bra,#C9B08A,poco(Q*7,.05,.13,.22)*.55);color azul=mix(#1F3672,#4C70B4,clamp(.42+1.0*gp+.35*gf,0,1));float ti=0;
/* ondas de seigaiha: escamas em fila, a de baixo cobre a de cima; o pincel falha um pouco */
float R=.5;float x=an*34,y=(s-$a)/($b-$a)*1.62;x+=.030*gp;y+=.035*fbm(Q*3+vector(8),2);float fe=0;
if(de>.5&&s>$a&&s<$b){for(int j=-3;j<8&&fe<.5;j++){float yc=j*R*.5-.02;float xo=(j-2*floor(j/2.0))*.5;float xc=floor(x-xo+.5)+xo;float d=hypot(x-xc,y-yc)/R;if(d<1){fe=1;ti=max(sm(.80,.87,d),max(sm(.52,.58,d)*(1-sm(.68,.74,d)),1-sm(.22,.30,d)));}}}
float fx=max(linha(s-$a+.030+.006*gp,.020),linha(s-$b-.028+.006*gp,.030));ti=max(ti,fx);
/* no fundo, tres pinceladas em roda */
float r=hypot(Q[0],Q[1]);if(de>.5&&r<.62){float wr=.42+.022*sn(Q*5);ti=max(ti,linha(r-wr,.055+.030*sn(vector(an*3,1,2)))*sm(.03,.10,fabs(an-.21)));}
if(de<.5){ti=max(ti,sm(.0,.06,Q[2]-.42+.10*sin(an*6.28318*9)+.05*gp)*(1-sm(.78,.82,Q[2])));}
float pin=ti*clamp(.86+.50*gp+.35*gf,0,1);color c=mix(bra,azul,pin);float bo=M[2];c=mix(c,mix(#7A4526,#A86C3C,clamp(.5+gf+gp,0,1)),sm(.35,.75,bo+.25*gp));float pe=(1-sm(.075,.105,Q[2]+.01*gp))*(1-de);c=mix(c,#B08E68,pe);
cor=c*.82;rug=mix(.17+.05*g+.05*gf*pin,.75,pe);alt=.0028*fbm(Q*1.9,2)+.0010*gf-.0016*pin;"""
@peca('arroz_tigela',1024,dist=.8,folga=True)
def _():
    P_=[(.62,.05),(.66,0),(.92,0),(.97,.05),(.99,.115,.03),(1.12,.150,.03),(1.52,.285,.22),(1.80,.62,.25),(1.905,.98,.15),(1.938,1.205,.015),(1.925,1.244,.018),(1.888,1.248,.018),(1.858,1.215,.02),(1.825,.98,.12),(1.70,.62,.25),(1.38,.262,.28),(.80,.158,.3),(0,.150)];pf=enxuga(bez(P_,7),.0035,.30);z0=[i for i,p in enumerate(pf)if p[1]>1.235];i0=z0[len(z0)//2];s=[0]
    for a,b in zip(pf,pf[1:]):s.append(s[-1]+math.dist(a,b))
    tot=s[-1];h=lambda p:min(range(len(pf)),key=lambda i:abs(pf[i][0]-math.hypot(p.x,p.y))+abs(pf[i][1]-p.z));tb={}
    def masc(p):
        i=h(p);return(tot-s[i],float(i>=i0),max(0.,1-math.dist((math.hypot(p.x,p.y),p.z),(1.906,1.25))/.085))
    sb=tot-s[i0];torno(pf,osl(LOUCA,'louca',a='%.3f'%(sb-.56),b='%.3f'%(sb-.17)),84,'tigela',masc=masc,ang=1.)
# ---- a tira de alga antes de abracar o arroz
def mat_alga(s,mais=''):return osl('point p=point(M[0],M[1],0);'+ALGA+mais+"""cor=c;rug=.43+.14*g-.06*ma+.10*fu+.06*fi;alt=.0046*fi+.0030*fj+.0013*es-.004*fu;""",'alga',s=s)
@peca('alga_tira',512,dist=.4,folga=True)
def _():
    def F(u,w):x=u*(.437+.004*np.sin(w*7)+.003*np.sin(w*19+1));y=w*1.195+.004*np.sin(u*9);return np.stack([x,y,.019+.0060*np.sin(w*3.4+u*1.3)+.0045*np.sin(u*4.2-w*2+1)+.0035*np.sin(w*8.7+u*2+2)],1)
    chapa(F,np.linspace(-1,1,11),np.linspace(-1,1,33),.011,mat_alga(9,"""float bd=min(.437-fabs(p[0]),1.195-fabs(p[1]));c=mix(c,#56703B,sm(.018,.0,bd)*.55);"""),lambda u,w,l:np.stack([u*.437,w*1.195,l],1),peso=1.)
# ---- meio melao: corte plano com furos exatos, casca rendada. M.x diz o que e: 0 corte, 1 cova, 2 buraco das sementes, 3 casca
ZC=1.42;RC,DC=.50,1.24;COVAS=[(DC*math.sin(k*TAU/5),-DC*math.cos(k*TAU/5))for k in range(5)]
def beira_sem(a):return .700-.021*math.cos(5*(a+math.pi/2)) # o buraco foge um tico das covas para sobrar parede
CORTE="""
/* perto de cada cova o desenho se repete de 72 em 72 graus: assim o tampao serve em qualquer uma */
point p0=point(Q[0],Q[1]$dy,0);float an=atan2(p0[1],p0[0]);float kk=floor((an+1.570796)/1.256637+.5),ro=-kk*1.256637;point pf=point(p0[0]*cos(ro)-p0[1]*sin(ro),p0[0]*sin(ro)+p0[1]*cos(ro),0);float wf=1-sm(.56,.74,distance(pf,point(0,-1.24,0)));
if(M[0]>.5)wf=0;color CA=0;float RA=0,AA=0;
for(int i=0;i<2;i++){float pw=i==0?wf:1-wf;if(pw>0){point p=i==0?pf:p0;if(M[0]>.5)p=point(Q[0],Q[1],Q[2]-1.42);"""+POLPA+"""CA+=c*pw;RA+=rug*pw;AA+=alt*pw;}}
"""
MEIA=CORTE+"""
float r=hypot(Q[0],Q[1]);float gb=fbm(vector(cos(an)*5,sin(an)*5,2),3);color c=CA;
if(M[0]<.5){float b=r+.020*gb;c=mix(c,#F7C468,sm(1.755,1.815,b)*.75);c=mix(c,#C9CE78,sm(1.80,1.850,b)*.85);c=mix(c,#7FA24A,sm(1.838,1.868,b)*.85);c=mix(c,#D8C990,sm(1.878,1.892,b));RA=mix(RA,.55,sm(1.86,1.90,b));AA=AA*(1-sm(1.83,1.89,b));
 float bs=(r-.70)/.10;c=mix(c,#EE8A3E,(1-sm(-.3,1.0,bs))*.35);}
else if(M[0]<1.5){/* a concha gira e deixa arcos na polpa */ float az=atan2(M[2]-0,M[1]);float ar=.5+.5*sin(M[2]*46+3*sn(Q*3));c=mix(c,#E97E33,(.18+.30*sm(.0,.5,1.42-Q[2])));AA=AA*1.2+.0022*ar;RA=RA-.05;}
else{/* fiapos onde moravam as sementes */ float fz=fbm(vector(cos(an)*13,sin(an)*13,Q[2]*2.2),4);float f2=fbm(vector(cos(an)*30,sin(an)*30,Q[2]*5),3);c=mix(c,#EC7F31,.45);c=mix(c,#FFD29B,sm(.0,.45,fz)*.55);c=mix(c,#D96A24,sm(.0,.45,-fz)*.40);AA=.013*fz+.005*f2;RA=.22+.12*sm(-.2,.4,f2);}
cor=c;rug=RA;alt=AA;"""
CASCA="""
float an=atan2(Q[1],Q[0]);vector w=Q+.055*vector(sn(Q*3.1),sn(Q*3.1+vector(7)),sn(Q*3.1+vector(13)));float a1,a2,ai,b1,b2,bi;cel(w*4.6,.95,a1,a2,ai);cel(w*9.5+vector(3),.95,b1,b2,bi);float g=fbm(Q*1.3,4),gf=fbm(Q*26,3);
float su=sm(.93,.995,cos(an*10+.5*sn(Q*1.2)));float n1=1-sm(.03,.17,a2-a1+.03*gf),n2=(1-sm(.03,.20,b2-b1+.03*gf))*.62;float re=max(n1,n2*sm(-.35,.15,fbm(Q*2.6+vector(5),2)))*(1-.85*su);
color c=mix(#B7A766,#8F9A55,clamp(.5+1.1*g,0,1));c=mix(c,#6E8445,su*.75);c=mix(c,#EADFBE,re*(.90+.25*gf));c=c*(1+.10*gf);cor=c;rug=.62+.12*re+.05*gf;alt=.026*re+.0040*gf-.020*su;"""
@peca('melao_meia',1024,dist=.8,folga=True,baixo=.3)
def _():
    mt=osl((MEIA+A74).replace('$dy',''),'polpa');NB,NC,NF=100,36,60;vs=[(1.910*math.cos(i/NB*TAU),1.910*math.sin(i/NB*TAU))for i in range(NB)];L_=[list(range(NB))]
    s=[(beira_sem(i/NF*TAU)*math.cos(i/NF*TAU),beira_sem(i/NF*TAU)*math.sin(i/NF*TAU))for i in range(NF)];L_.append(list(range(len(vs),len(vs)+NF)));vs+=s;aro=[]
    for x,y in COVAS:a0=math.atan2(y,x);q=[(x+RC*math.cos(a0+i/NC*TAU),y+RC*math.sin(a0+i/NC*TAU))for i in range(NC)];L_.append(list(range(len(vs),len(vs)+NC)));vs+=q;aro.append(q)
    fora=lambda x,y,f:math.hypot(x,y)<beira_sem(math.atan2(y,x))+f or any(math.hypot(x-a,y-b)<RC+f for a,b in COVAS)
    h=.20;pt=[((i+(j%2)*.5)*h,j*h*.866)for i in range(-11,12)for j in range(-13,14)];vs+=[p for p in pt if math.hypot(*p)<1.82 and not fora(*p,.075)];ed=[(l[i],l[(i+1)%len(l)])for l in L_ for i in range(len(l))]
    v2,_,f2,*_=geometry.delaunay_2d_cdt([V(p)for p in vs],ed,[],0,1e-6);fs=[]
    for f in f2:
        c=sum((v2[i]for i in f),V((0,0)))/len(f)
        if not fora(c.x,c.y,-.0012)and math.hypot(*c)<1.92:fs.append(f if(v2[f[1]]-v2[f[0]]).cross(v2[f[2]]-v2[f[0]])>0 else f[::-1])
    malha([(*v,ZC)for v in v2],fs,mt,'corte',masc=[(0,0,0)]*len(v2),peso=1.5)
    for (x,y),q in zip(COVAS,aro): # cada cova e meia esfera exata, com o aro nos mesmos pontos do corte
        an=[[(*p,ZC)for p in q]];NA=8
        for j in range(1,NA):t=j/NA*math.pi/2;an.append([(x+(p[0]-x)*math.cos(t),y+(p[1]-y)*math.cos(t),ZC-RC*math.sin(t))for p in q])
        o=loft(an,mt,'cova',tampas=(False,True),ang=2.,masc=lambda v,x=x,y=y:(1,v.x-x,v.y-y+(v.z-ZC)*.6),vira=False,peso=1.);o.data.flip_normals()if sum(p.normal.z*p.area for p in o.data.polygons)<0 else None
    an=[]
    for j in range(9):t=j/9*math.pi/2;k=math.cos(t)**.75;an.append([(p[0]*k*(1+.018*math.sin(i*1.7+j)*min(j,2)/2),p[1]*k*(1+.018*math.sin(i*1.7+j)*min(j,2)/2),ZC-.55*math.sin(t)*(1+.02*math.sin(i*.9+j*2)*(j>1)))for i,p in enumerate(s)])
    o=loft(an,mt,'sementes',tampas=(False,True),ang=2.,masc=lambda v:(2,0,0),vira=False,peso=.9);o.data.flip_normals()if sum(p.normal.z*p.area for p in o.data.polygons)<0 else None
    pf=[(0,0),(.55,.0)]+[(1.985*abs(math.cos(t))**(2/2.35),.95-.95*abs(math.sin(t))**(2/2.35))for t in np.linspace(math.radians(68),0,13)]+[(1.978,1.10),(1.955,1.26),(1.925,1.385),(1.910,ZC)]
    def amassa(v):
        a=math.atan2(v.y,v.x);r=math.hypot(v.x,v.y);k=min(max((ZC-v.z)/.3,0),1)*min(r/1.2,1);q=max(0,(math.cos(a*10)-.80)/.20)**1.5*.020+.012*(1+noise.noise(V((math.cos(a)*1.6,math.sin(a)*1.6,v.z))));return(v.x*(1-q*k),v.y*(1-q*k),v.z)
    torno(enxuga(pf,.003,.40),osl(CASCA+A74,'casca'),NB,'casca',def_=amassa,peso=.62,ang=1.2)
@peca('melao_tampao',512,dist=.4,folga=True)
def _():
    mt=osl((CORTE+'cor=CA;rug=RA;alt=AA;'+A74).replace('$dy','-1.24'),'polpa');NC=36;a0=-math.pi/2;an=[[(r*math.cos(a0+i/NC*TAU),r*math.sin(a0+i/NC*TAU),z)for i in range(NC)]for r,z in((.5015,0),(.4900,-.020),(.4700,-.058))]
    vs=[(0,0,0)]+[(x*f,y*f,0)for f in(.34,.68)for x,y,_ in an[0]]+[p for a in an for p in a];fs=[(0,1+i,1+(i+1)%NC)for i in range(NC)]
    for j in range(4):b=1+j*NC;fs+=[(b+i,b+NC+i,b+NC+(i+1)%NC,b+(i+1)%NC)for i in range(NC)]
    fs.append(tuple(range(1+4*NC,1+5*NC))[::-1]);o=malha(vs,fs,mt,'tampao',masc=[(0,0,0)]*len(vs));o.data.set_sharp_from_angle(angle=.7)
# ---- o boleador: concha de inox com o furinho do ar, cabo de madeira com a ponta mergulhada em tinta
INOX="""float m=fbm(Q*1.3,3);float ri=fbm(vector(Q[2]*34,atan2(Q[1],Q[0])*2.2,length(Q)*3),3);float ar=fbm(vector(Q[0]*5,Q[1]*40,Q[2]*5),2);cor=color(.70,.72,.735)*(1+.05*m)*(1-.10*quina);metal=.60;rug=.17+.05*m+.05*ri;alt=.0008*ri;"""
TINTA="""
float mt=sm(-.012,.012,$x+.018*sn(Q*4)+.010*sn(Q*11));float de=fbm(Q*2.6+vector(3),4);float la=sm(.55,.66,quina*.62+.40*de+.20*sn(Q*8))*mt;color ct=mix(#96211C,#AC3127,clamp(.5+de,0,1));ct=mix(ct,#C04C3E,quina*.30);c=mix(c,ct,mt*(1-la));rug=mix(rug,.34+.06*de,mt*(1-la));alt=alt*(1-.75*mt*(1-la))+.0030*mt*(1-la);cor=c;"""
def mad_tinta(x,a='#BD8A54',b='#80502B',e='Q[0],Q[1],Q[2]',s=2):return osl(materiais.MAD+TINTA,'cabo',quina=.05,a=a,b=b,e=e,k=7.5,r=.50,h=.8,s=s,o=.12,x=x)
@peca('boleador',512,dist=.5,folga=True)
def _():
    ix=osl(INOX,'inox',quina=.03);N=16;pf=[(.518,.004),(.529,0),(.540,.010)]+[(.540*math.cos(t),.540*math.sin(t))for t in np.linspace(.08,math.pi/2-.068,N)]+[(.0345,.5265)]+[(.518*math.cos(t),.518*math.sin(t))for t in np.linspace(math.pi/2-.068,.02,N-3)]
    torno(pf,ix,44,'concha',ang=.7,peso=1.);varre(curva([(.505,0,.17),(.62,0,.205),(.78,0,.265),(.95,0,.295),(1.25,0,.300)],5),lambda t:.052+.010*(1-t)**3,ix,12,nome='haste',seco=lambda a,t:(math.cos(a)*(1.35-.35*t),math.sin(a)*(.80+.2*t)))
    torno(enxuga(bez([(0,.0),(.082,0,.02),(.098,.03,.02),(.104,.13,.01),(.098,.15,.01),(.112,.17,.01),(.118,.26,.02),(.108,.275)],4),.001),ix,24,'virola',(1.16,0,.30),(0,math.pi/2,0),ang=.6)
    torno(enxuga(bez([(0,0),(.108,0,.02),(.125,.05,.05),(.150,.55,.4),(.128,1.15,.5),(.172,1.95,.5),(.176,2.25,.12),(.120,2.36,.08),(0,2.36)],7),.0015,.30),mad_tinta('Q[0]-3.02'),24,'cabo',(1.40,0,.30),(0,math.pi/2,0),ang=1.)
# ---- abacate: do verde na casca ao amarelo no meio. Contorno de pera com a ponta para +y (-z no jogo)
def fecha(P,n):
    'spline fechada por pontos 2D, reamostrada em n pontos iguais'
    P=[(*p,0)for p in P];k=len(P);Q=curva(P[-3:]+P+P[:3],10);Q=np.array([q[:2]for q in Q[3*10:-(2*10)-0]][:k*10+1]);s=np.r_[0,np.cumsum(np.hypot(*np.diff(Q,axis=0).T))];t=np.linspace(0,s[-1],n,endpoint=False);return np.stack([np.interp(t,s,Q[:,0]),np.interp(t,s,Q[:,1])],1)
_m=[(.46,-1.17),(.80,-.90),(.965,-.42),(.90,.10),(.68,.56),(.475,.94),(.30,1.235)]
PERA=fecha([(0,-1.268)]+_m+[(0,1.385)]+[(-x,y)for x,y in _m[::-1]],84);PCAR=(0,-.33);D_PERA=poli2([tuple(p)for p in PERA])
def larg_pera(y,f=0.):
    yy=PERA[:43,1];o=np.argsort(yy);return np.maximum(np.interp(y,yy[o],PERA[:43,0][o])-f,.004)
def casco(rho,f=0.,h=.74):
    'ponto da casca: rho 1 na beira, 0 no meio; f = quanto entra'
    f=np.broadcast_to(f,len(PERA));c=np.array([0,-.20]);P_=c+(PERA-c)*(1-f[:,None]/np.linalg.norm(PERA-c,axis=1,keepdims=True))*rho;w=larg_pera(P_[:,1],f);D=(h-f)*(larg_pera(P_[:,1])/.965)**.95*np.sqrt(np.clip(1-(P_[:,0]/w)**2,0,1))
    return np.concatenate([P_,(h-D*min((1-rho)*40,1))[:,None]],1)
PELE="""
float g=fbm(Q*1.6,4);float gf=fbm(Q*9,3);float le=poco(Q*13,.06,.17,.55);color c=mix(#3F6B27,#6C9A3B,clamp(.45+.8*g+.35*gf,0,1));c=mix(c,#A9C46A,le*.65);c=mix(c,#5A4A28,sm(.36,.60,fbm(Q*3.3+vector(6),4))*.55);cor=c;rug=.34+.10*gf+.12*le;alt=.0035*fbm(Q*5,3)+.0030*le;"""
ABACATE="""
/* de = quanto falta ate a casca */ float g=fbm(Q*1.9,4);float gf=fbm(vector(Q[0]*9,Q[1]*2.6,Q[2]*4),4);float gm=fbm(Q*26,3);float b=de+.030*g+.012*gf;
color c=mix(#6E9A3A,#A6C257,sm(.0,.060,b));c=mix(c,#CFDA7C,sm(.05,.17,b));c=mix(c,#E9DE7C,sm(.14,.36,b));c=mix(c,#F2E288,sm(.30,.62,b));c=mix(c,c*.93,sm(.05,.45,gf)*.35);c=c*(1+.025*gm);rug=.40+.10*g+.05*gm;alt=.0040*gf+.0016*gm+.0030*g;
"""
def aneis_malha(A,m,nome,masc,peso=1.,ang=1.,fecho=True):
    'liga aneis (n,3) de mesma conta; vira as faces para o lado certo pelo primeiro par'
    n=len(A[0]);vs=np.concatenate(A);fs=[(a*n+j,a*n+(j+1)%n,(a+1)*n+(j+1)%n,(a+1)*n+j)for a in range(len(A)-1)for j in range(n)];ma=np.concatenate(masc)
    if fecho:vs=np.concatenate([vs,A[-1].mean(0)[None]]);ma=np.concatenate([ma,masc[-1].mean(0)[None]]);k=len(vs)-1;fs+=[((len(A)-1)*n+j,(len(A)-1)*n+(j+1)%n,k)for j in range(n)]
    o=malha(vs,fs,m,nome,masc=ma,peso=peso);o.data.set_sharp_from_angle(angle=ang);return o
def pele_abacate(m,beira=.74,rs=(1,.985,.95,.89,.80,.68,.53,.35,.16),peso=.62):
    A=[casco(r)for r in rs];A[0][:,2]=beira;o=aneis_malha([a[::-1]for a in A],m,'pele',[a[::-1]*0 for a in A],peso,1.2);return o
@peca('abacate_meia',1024,dist=.6,folga=True,baixo=.3)
def _():
    pele_abacate(osl(PELE+A74,'pele'),.716);m=osl('float de=M[0];'+ABACATE+"""
if(M[1]>.0){/* a cova: lisa, com a marca do caroco */ float an=atan2(Q[1]+.33,Q[0]);c=mix(c,#EFE08C,.55*M[1]);c=mix(c,#B98A4A,sm(.22,.50,fbm(Q*4.2+vector(4),4))*.50*M[1]);rug=rug-.10*M[1];alt=alt*.5+.0030*sn(vector(an*3,Q[2]*6,1));}
c=mix(c,#C9A85C,linha(M[2],.022)*.40);cor=c;"""+A74,'polpa');c=np.array(PCAR);v=PERA-c;R=np.linalg.norm(v,axis=1,keepdims=True);u=v/R;rc=.545+.012*np.sin(3*np.arctan2(u[:,1],u[:,0])+1)[:,None];A=[];M_=[]
    def poe(P_,z,cova):P_=np.asarray(P_);A.append(np.concatenate([P_,np.full((len(P_),1),z)if np.isscalar(z)else z],1));M_.append(np.stack([np.maximum(-D_PERA(P_.astype('f4')),0),np.full(len(P_),cova),np.linalg.norm(P_-c,axis=1)-rc[:,0]],1))
    poe(PERA,.716,0);poe(PERA-u*.012,.735,0)
    for f in(.0,.12,.35,.68,1):poe(c+u*((R-.034)*(1-f)+(rc+.022)*f),.740,0)
    poe(c+u*(rc+.006),.733,.2);poe(c+u*rc*.985,.712,.6)
    for t_ in np.linspace(.13,.97,8):x=t_*math.pi/2;poe(c+u*rc*.985*math.cos(x),.712-.50*math.sin(x),1)
    aneis_malha(A,m,'polpa',M_,1.35,.9)
@peca('abacate_vazio',1024,dist=.6,folga=True,baixo=.3)
def _():
    pele_abacate(osl(PELE+A74,'pele'));n=len(PERA);j=np.arange(n)/n*TAU;lip=.022*np.sin(j*5+1)+.014*np.sin(j*11+2);A=[];M_=[]
    def poe(rho,f,dz,k):P_=casco(rho,f);P_[:,2]+=dz;A.append(P_);M_.append(np.stack([np.full(n,k),np.full(n,rho),j],1))
    A.append(casco(1.));M_.append(np.stack([j*0,j*0+1,j],1));A.append(casco(1.,.028));M_.append(np.stack([j*0+.3,j*0+1,j],1));poe(.992,.058,-.030+lip-.02,1.)
    for i,r in enumerate((.965,.92,.85,.76,.64,.49,.32,.15)):poe(r,.062+.010*np.sin(j*4+i*1.3),.012*np.sin(j*6+i*2)+.006*np.sin(j*13-i),1.)
    aneis_malha(A,osl("""float de=.035+.075*sm(-.2,.5,fbm(Q*2.4+vector(2),4));"""+ABACATE+"""/* riscos da colher, no comprido */ float ri=fbm(vector(Q[0]*13+2*sn(Q*1.2),Q[1]*1.7,Q[2]*5),4);c=mix(c,#DDDf8C,sm(.05,.40,ri)*.55);c=mix(c,#55802F,sm(.10,.50,-ri)*.60);c=mix(#4E7A2C,c,sm(.05,.6,M[0]));cor=c;rug=.36+.12*ri;alt=.016*ri;"""+A74,'raspa'),'raspa',M_,1.2,.9)
@peca('abacate_colherada',512,dist=.4,folga=True)
def _():
    def f(p):
        d=elips(p,(0,0,.17),(.425,.375,.225));d=ss(d,elips(p,(.10,-.12,.70),(.50,.46,.36)),.05);d=su(d,elips(p,(-.20,.13,.27),(.17,.15,.12)),.08);d=su(d,elips(p,(.16,.20,.20),(.19,.13,.13)),.07);return si(d+.018*ondas(p,7,3,5)+.007*ondas(p,19,2,8),-p[:,2]-.015,.03)
    sem_base(implicita(f,(-.50,-.46,-.05),(.50,.46,.50),osl('float de=.16+.42*sm(-.45,.30,Q[1]*.8-Q[0]*.5+.25*sn(Q*3));'+ABACATE+'float ri=fbm(vector(Q[0]*5+Q[1]*9,Q[1]*3,Q[2]*22),4);cor=c;rug=.34+.10*ri;alt=alt+.0090*ri;'+A74,'polpa'),.030,2600))
@peca('caroco',512,dist=.4,folga=True)
def _():
    def f(v):d=v.normalized();r=.532*(1+.012*noise.noise(d*2));z=d.z;return(d.x*r*.93*(1-.07*z),d.y*r*.93*(1-.07*z),r*z+.545)
    torno([(math.cos(t),math.sin(t))for t in np.linspace(-math.pi/2,math.pi/2,23)],osl("""
vector w=Q+.17*vector(fbm(Q*3.4,3),fbm(Q*3.4+vector(5),3),fbm(Q*3.4+vector(9),3));float a1,a2,ai;cel(w*vector(3.6,3.6,1.15),.95,a1,a2,ai);float g=fbm(Q*2.2,4),gf=fbm(vector(Q[0]*14,Q[1]*14,Q[2]*4),4);float ra=1-sm(.006,.040+.05*g,a2-a1);float so=step(ai,.10)*sm(.02,.09,a2-a1+.10*gf);/* pele que ja caiu */
color c=mix(#7A4A29,#A06A3C,clamp(.5+.9*g+.4*gf,0,1));c=mix(c,#5B331B,sm(.05,.5,-gf)*.45);color n=mix(#D9AE79,#C48F58,clamp(.5+g,0,1));c=mix(c,n,max(so,ra*.35));c=mix(c,#3F2212,ra*.65*(1-so));cor=c;rug=mix(.48,.36,so)+.10*gf;alt=.0040*gf-.014*ra-.012*so;"""+A74,'caroco'),40,'semente',def_=f)
# ---- batedor de manivela. Aco antigo e madeira pintada de vermelho gasto
VELHO="""
float m=fbm(Q*1.7+vector($s),4);float ri=fbm(vector(Q[0]*31,Q[1]*31,Q[2]*3.2),3);float fe=sm(.30,.62,fbm(Q*5.2+vector(3+$s),4)+.18*(1-quina))*.55;color c=color(.56,.565,.57)*(1+.07*m+.05*ri);c=mix(c,color(.76,.76,.75),quina*.55);c=mix(c,#7C5A3E,fe*.55);cor=c;metal=.58*(1-fe*.7);rug=.27+.07*m+.05*ri+.22*fe;alt=.0010*ri-.0025*fe;"""
def aco(s=1):return osl(VELHO,'aco',quina=.03,s=s)
def fita(P_,larg,esp,m,cima,k=8,nome='fita',peso=1.,af=None):
    'fita chapada de quinas doces; larg de lado, esp na direcao de cima. af(t) afina'
    q=lambda x:math.copysign(abs(x)**.45,x);g=af or(lambda t:1);return varre(P_,1.,m,k,seco=lambda a,t:(q(math.cos(a+TAU/16))*larg/2*g(t),q(math.sin(a+TAU/16))*esp/2),topo=False,cima=cima,nome=nome,peso=peso)
FRENTE=(math.pi/2,0,0) # z do molde vira a frente (-y)
@peca('batedor_corpo',1024,dist=.7,folga=True)
def _():
    a=aco(1);L_=[(.325,0,5.0),(.355,0,4.62),(.385,0,4.0),(.388,0,3.05),(.380,0,2.30),(.345,0,1.86),(.24,0,1.775)];fita(curva([(-x,y,z)for x,y,z in L_]+[(0,0,1.765)]+L_[::-1],5),.215,.050,a,(1,0,0),nome='arco')
    macio(rr(.735,.60,.17,6),.40,a,b=.075,b2=.05,seg=4,aneis=2,loc=(0,.20,2.11),rot=FRENTE,coroa=.012) # a caixinha das engrenagens
    for s in(-1,1):
        torno([(.0,1.500),(.074,1.500),(.086,1.512),(.086,1.60),(.105,1.612),(.105,1.66),(.086,1.672),(.082,1.84)],a,20,'bucha',(s*.27,0,0));torno([(.150,-.01),(.150,.022),(.128,.040),(.060,.050),(0,.052)],a,20,'tampinha',(s*.185,-.195,2.12),FRENTE)
        for z in(1.93,2.31):torno([(.036,-.01),(.034,.012),(.018,.022),(0,.024)],a,10,'rebite',(s*.30 if z<2 else s*.29,-.196,z),FRENTE,peso=.8)
    macio(rr(.76,.17,.05,3),.050,a,b=.012,seg=2,aneis=1,loc=(0,.025,3.05),rot=FRENTE);macio(rr(.76,.13,.04,3),.044,a,b=.012,seg=2,aneis=1,loc=(0,.022,4.36),rot=FRENTE);macio(rr(.15,2.02,.04,3),.040,a,b=.010,seg=2,aneis=1,loc=(0,.020,3.38),rot=FRENTE)
    torno([(0,-.10),(.10,-.10),(.118,-.085),(.118,.02),(.165,.035),(.165,.085),(.118,.105),(.105,.27),(.092,.290),(0,.290)],a,28,'mancal',(0,0,3.05),FRENTE)
    pf=[(0,-.615),(.150,-.615,.03),(.205,-.580,.05),(.222,-.50,.06),(.185,-.415,.05),(.228,-.29,.08),(.262,0,.35),(.228,.29,.08),(.185,.415,.05),(.222,.50,.06),(.205,.580,.05),(.150,.615,.03),(0,.615)];torno(enxuga(bez(pf,6),.0012,.12),mad_tinta('1.0',s=5),32,'cabo',(0,0,5.03),(0,math.pi/2,0),ang=1.,peso=1.25)
@peca('batedor_roda',512,dist=.5,folga=True)
def _():
    a=aco(4);ND=40;n=ND*4;pr=lambda i:(.835,.876,.876,.835)[i%4];an=lambda i:((i//4)+(0,.22,.50,.72)[i%4])/ND*TAU;K=lambda r,z:[(r(i)*math.sin(an(i)),-z,r(i)*math.cos(an(i)))for i in range(n)];c=lambda r:(lambda i:r)
    loft([K(c(.690),.034),K(pr,.034),K(pr,.088),K(c(.800),.092),K(c(.790),.078),K(c(.722),.078),K(c(.712),.092),K(c(.690),.088)],a,'coroa',volta=True,ang=.6)
    for i in range(5):b=(i+.5)*TAU/5;q=lambda r,d:(r*math.sin(b+d),-.060,r*math.cos(b+d));fita(curva([q(.10,0),q(.26,.20),q(.45,.24),q(.60,.10),q(.72,.0)],4),.075,.044,a,(0,-1,0),nome='raio')
    torno([(0,.004),(.150,.004),(.165,.02),(.165,.092),(.130,.115),(.075,.120),(.075,.205),(.060,.222),(0,.226)],a,28,'cubo',(0,0,0),FRENTE)
    fita([(0,-.150,-.11),(0,-.150,.10),(0,-.150,.40),(0,-.150,.78)],.125,.040,a,(0,-1,0),nome='braco',af=lambda t:1-.22*t);torno([(0,.10),(.072,.10),(.072,.185),(.050,.20),(.042,.215),(.042,.24)],a,16,'pino',(0,0,.70),FRENTE)
    pf=[(.05,.212),(.075,.212,.01)]+[(.166*math.cos(t)*(1 if t>0 else 1),.382+.164*math.sin(t))for t in np.linspace(-1.05,1.30,15)]+[(.030,.546),(0,.543)];torno(bez(pf,3),mad_tinta('1.0',s=8,e='Q[1],Q[2],Q[0]'),28,'bolinha',(0,0,.70),FRENTE,ang=1.2,peso=1.3)
@peca('batedor_pa',512,dist=.4,folga=True)
def _():
    a=aco(7);torno(enxuga([(0,-.22),(.040,-.22),(.046,-.20),(.046,-.06),(.066,-.045),(.066,.03),(.046,.045),(.040,.28),(.030,.298),(0,.300)],.0005,.5),a,14,'haste')
    for i in range(4):
        b=i*TAU/4;d=V((math.cos(b),math.sin(b),0));P_=curva([d*r+V((0,0,z))for r,z in((.030,-.10),(.085,-.16),(.215,-.33),(.340,-.60),(.392,-.90),(.350,-1.20),(.225,-1.42),(.090,-1.512),(.012,-1.522))],3);fita(P_,.090,.016,a,d,nome='arco')
    torno([(0,-1.548),(.040,-1.548),(.062,-1.538),(.062,-1.502),(.030,-1.488),(0,-1.486)],a,14,'botao')
# ---- papel pardo do moco do biju, com o carimbo do triangulo
PAPEL="""
point p=point(M[0],M[1],0);float g=fbm(p*1.3,4);float fb=fbm(vector(p[0]*34,p[1]*9,1),4);float fc=fbm(vector(p[0]*8+p[1]*11,p[1]*31,4),3);float pi_=poco(point(p[0]*15,p[1]*15,3),.04,.13,.35);
/* vincos: linhas retas em varias direcoes, claras onde o papel quebrou */
float vi=0,re=0;for(int i=0;i<13;i++){float a=(float)noise("hash",i*3.7+.2)*3.1416;float o=((float)noise("hash",i*5.1+.6)-.5)*2.3;float d=p[0]*cos(a)+p[1]*sin(a)-o+.05*sn(p*1.6+vector(i*3.0));float ao=sm(-.25,.25,sn(vector(p[0]*1.4,p[1]*1.4,i*4.3)));vi=max(vi,linha(d,.022)*ao);re+=ao*.014*(1-sm(0,.16,fabs(d)))*((i%2)*2-1);}
color c=mix(#B58A59,#C9A271,clamp(.5+.8*g+.35*fb,0,1));c=mix(c,#8E683F,sm(.10,.55,fc)*.30);c=mix(c,#7C5632,pi_*.45);c=mix(c,#DDBD90,vi*.45);
/* o carimbo: roda, triangulo aberto num canto e a varinha; a almofada falhou aqui e ali */
point k=point((p[0]-.60)*.985+(p[1]+.26)*.17,-(p[0]-.60)*.17+(p[1]+.26)*.985,0)/.60;float R=length(k);float ti=linha(R-.90,.045)+linha(R-.78,.020);ti=clamp(ti*1.6,0,1);
float td=1e3;point A=point(-.50,-.36,0),B=point(.50,-.36,0),Cc=point(0,.52,0);point sa[4]={A,point(.33,-.36,0),B,Cc},sb[4]={point(.33,-.36,0),B,Cc,A};
for(int i=0;i<4;i++){if(i!=1){vector e=sb[i]-sa[i];vector w=k-sa[i];float h=clamp(dot(w,e)/dot(e,e),0,1);if(i==2)h=max(h,.10);td=min(td,length(w-h*e));}}
ti=max(ti,1-sm(.040,.062,td));{point s0=point(-.66,.34,0),s1=point(-.27,.08,0);vector e=s1-s0,w=k-s0;float h=clamp(dot(w,e)/dot(e,e),0,1);float ds=length(w-h*e);ti=max(ti*sm(.05,.085,ds),1-sm(.024,.042,ds));}
{point s0=point(0,.52,0),s1=point(0,.70,0);vector e=s1-s0,w=k-s0;float h=clamp(dot(w,e)/dot(e,e),0,1);ti=max(ti,(1-sm(.012,.028,length(w-h*e)))*.9);}
float fa=sm(-.42,.10,fbm(p*7+vector(3),4)+.35*g+.25*fb);c=mix(c,mix(#A3261F,#C4382C,fa),ti*(.35+.58*fa));
float bd=min(1.53-fabs(p[0]),1.13-fabs(p[1]));c=mix(c,#8A6238,(1-sm(0,.05,bd))*.35);cor=c*.84;rug=.80-.06*vi+.05*fb;alt=re+.0035*fb+.0030*fc+.0060*vi;"""
@peca('papel_de_biju',512,dist=.5,folga=True)
def _():
    g=np.random.default_rng(8);D_=[(a,o,s)for a,o,s in zip(g.uniform(0,math.pi,11),g.uniform(-1.2,1.2,11),g.choice([-1,1],11))]
    def alt(x,y):
        h=np.full(len(x),.022)
        for a,o,s in D_:d=np.abs(x*np.cos(a)+y*np.sin(a)-o);h+=s*.010*np.maximum(0,1-d/.34)
        h+=.018*np.clip(np.abs(x)-1.05,0,1)*(1+np.sin(y*3+1))+.020*np.clip(np.abs(y)-.75,0,1)*(1+np.sin(x*2.6))+.006*np.sin(x*2.1+y*1.7);return np.clip(h,.005,.074)
    def F(u,w):x=u*(1.535+.008*np.sin(w*9)+.006*np.sin(w*23+2));y=w*(1.135+.007*np.sin(u*11+1)+.005*np.sin(u*29));return np.stack([x,y,alt(x,y)],1)
    chapa(F,np.linspace(-1,1,40),np.linspace(-1,1,30),.006,osl(PAPEL,'papel'),lambda u,w,l:np.stack([u*1.535,w*1.135,l],1),lambda u,w,l:l>=0,'papel')
# ---- os restos
@peca('alga_resto',256,dist=.3,folga=True)
def _():
    def F(u,w):
        a=w;R=.335+.045*np.sin(a*3+1)+.035*np.sin(a*5+2)+.022*np.sin(a*11)+.016*np.sin(a*19+1);x=u*R*np.cos(a)*1.06;y=u*R*np.sin(a)*.96;return np.stack([x,y,.062+.030*np.sin(x*11+y*5)+.024*np.sin(y*13-x*6+1)+.075*u**2*(1+np.sin(a*2+.6))*.5+.016*np.sin(x*23+2)*u],1)
    chapa(F,np.linspace(.004,1,8),np.linspace(0,TAU,40),.011,mat_alga(21,"""c=mix(c,#5F7A42,sm(.93,1.0,M[2])*.5);"""),lambda u,w,l:np.stack([u*.35*np.cos(w),u*.33*np.sin(w),u],1),lambda u,w,l:l or .01<w<TAU-.01);grao_solto([(-.08,.05,.115,.5,.95),(.10,-.02,.112,2.0,1),(-.02,-.14,.110,1.3,.9)],osl(GRAO,'grao'))
@peca('melao_mordido',512,dist=.5,folga=True)
def _():
    de=[(.30+.26*math.cos(a),-.10+.30*math.sin(a),z)for a,z in((-2.6,.86),(-1.9,.80),(-1.2,.72),(2.9,.90),(2.2,.86))]
    def mordida(p):
        d=elips(p,(.36,-.12,.88),(.36,.40,.42))
        for c in de:d=su(d,elips(p,c,(.125,.125,.24)),.025)
        return d
    def f(p):return ss(np.linalg.norm(p-np.array([0,0,.508],'f4'),axis=1)-.506,mordida(p),.018)
    implicita(f,(-.56,-.56,-.04),(.56,.56,1.08),osl('point p=point(Q[0],Q[1]-1.24,Q[2]-.512);'+POLPA+"""/* onde o dente passou a polpa fica rasgada e brilha mais */ float ra=fbm(vector(Q[0]*7+Q[2]*4,Q[1]*7,Q[2]*17),4);c=mix(c,#EF8B3C,M[0]*.45);c=mix(c,#FFD9A8,M[0]*sm(.05,.5,ra)*.55);cor=c;rug=rug-.05*M[0];alt=alt+.018*ra*M[0];"""+A74,'polpa'),.040,3200,masc=lambda v,n:np.stack([np.clip(1-mordida(v)/.03,0,1),v[:,0]*0,v[:,0]*0],1))
@peca('biju_quebrado',512,dist=.35,folga=True)
def _():
    v=1.7;m=osl(BIJU,'biju',s=6);ma=lambda k:(lambda u,s,l:np.stack([(u-.5)*k,s*v*1.36+(l<0)*7,np.clip(1-u/.08,0,1)*.7],1));F0=rolo(L=.40,voltas=v,sem=4,giro=1.1,a0=.5,esq=.05,dir_=.30)
    F=lambda u,s:F0(u,s)+np.array([-.44,0,0]);U=np.linspace(0,1,15);s1=1-1.04/v;W=np.linspace(0,1,52);chapa(F,U,np.linspace(s1,1,40),.021,m,ma(.8),lambda u,s,l:l==1 or(l==0 and s>s1+1e-6),'fora');chapa(F,U,W,.021,m,ma(.8),lambda u,s,l:not(l==1 and s>s1+.02)and not(l==0 and s>.5 and 0<u<1)and(l<0 or min(u,1-u)<.3),'dentro',peso=.6)
    def caco(x0,y0,z0,g_,L,ab,k,tomba=0.): # um pedaco de casca curva, com a beira quebrada
        M_=Matrix.Translation((x0,y0,z0))@Matrix.Rotation(g_,4,'Z')@Matrix.Rotation(tomba,4,'X');R=np.array(M_,'f8')
        def F(u,w):a=w*ab*(1+.10*np.sin(u*9+k)+.07*np.sin(u*21+k*2));x=u*L*(1+.12*np.sin(w*5+k)+.08*np.sin(w*13+k));P_=np.stack([x,.235*np.sin(a),.235*(np.cos(a)-math.cos(ab))+.012],1);return P_@R[:3,:3].T+R[:3,3]
        chapa(F,np.linspace(-1,1,11),np.linspace(-1,1,13),.021,m,lambda u,w,l:np.stack([u*L+k,w*.25*ab+k,(np.abs(u)>.97)*.5],1),nome='caco')
    caco(.44,-.01,.004,.20,.26,.72,2.);caco(.74,.10,.004,-1.1,.085,.42,5.)
    g=np.random.default_rng(3)
    for i,(x,y,r)in enumerate([(.13,.16,.036),(.17,-.18,.046),(.06,-.12,.030),(.78,-.17,.036),(.70,-.21,.024),(.28,.19,.026),(-.02,.19,.024),(.82,-.04,.026),(.16,-.06,.020),(.60,.19,.030)]):
        f=g.uniform(0,6.28,3);G_=lambda u,w,x=x,y=y,r=r,f=f:np.stack([x+r*u*(1+.35*np.sin(w*2+f[0])),y+r*w*(1+.35*np.sin(u*2+f[1])),.013+r*.22*(np.sin(u*1.4+f[2])+1)],1);chapa(G_,[-1,0,1],[-1,0,1],.018,m,lambda u,w,l,i=i:np.stack([u*.05+i,w*.05,u*0+.3],1),nome='farelo')
