# Alimentos do dia de calor (morango, ovo, laranja) e o que vem com eles: pinguim de gelo, espremedor, vidro, feijao, elasticos, ventilador, chapeu e chinelo.
# O rolinho, a manga e a casca do ovo sao feitos no jogo: precisam se deformar na mao.
from forno import *
from comida import FUNDA
from materiais import ESM,esm,cromo
FR=(math.pi/2,0,0) # olhando para a frente
def local(o,M):
    'o material enxerga a peca antes de ela ser virada'
    co=np.empty(len(o.data.vertices)*3,'f4');o.data.vertices.foreach_get('co',co);a=o.data.attributes.new('loc','FLOAT_VECTOR','POINT');a.data.foreach_set('vector',co);o.matrix_world=M;return o
def folha(C_,L,up,m,vinco=.22,esp=.012,nu=4,onda=0,f=9.,M=None):
    'lamina ao longo da curva C_, meia largura L(t), dobrada na nervura e fechada em volta. Mascara: t, v, 0'
    C_=[V(p)for p in C_];n=len(C_);k=2*(2*nu+1);vs=[];ma=[]
    for i,p in enumerate(C_):
        t=i/(n-1);T=(C_[min(i+1,n-1)]-C_[max(i-1,0)]).normalized();s=T.cross(V(up)).normalized();N_=s.cross(T).normalized();w=max(L(t),.004)
        for lado in(1,-1):
            for j in range(-nu,nu+1):
                v=j/nu*lado;e=esp*math.sqrt(max(0,1-v*v))+.002;vs.append(p+s*(v*w)+N_*(vinco*abs(v)*w+onda*w*math.sin(t*f+v*2)*abs(v)+e*lado));ma.append((t,v,0))
    fs=[(i*k+j,i*k+(j+1)%k,(i+1)*k+(j+1)%k,(i+1)*k+j)for i in range(n-1)for j in range(k)]+[tuple(range(k))[::-1],tuple(range((n-1)*k,n*k))]
    o=malha(vs,fs,m,'folha',masc=ma,vira=True)
    if M is not None:local(o,M)
    return o
VERDE='''
float t=M[0];float vv=M[1];float g=fbm(Q*4,3);float ner=exp(-pow(vv/.07,2));float l=t*7+fabs(vv)*1.6;float se=exp(-pow((l-floor(l+.5))/.10,2))*sm(.02,.3,fabs(vv))*sm(1.,.7,fabs(vv));
color c=mix($a,$b,sm(-.4,.5,g+.3*t));c=mix(c,$n,max(ner*.7,se*.38));c=mix(c,$b*1.15,sm(.8,1.,fabs(vv))*.35);cor=c;rug=.46+.08*g;alt=.006*ner-.004*se+.002*fbm(Q*14,2);'''
def verde(a='#4F8E22',b='#9CC445',n='#D6E6A0'):return osl(VERDE+FUNDA,'verde',a=a,b=b,n=n)
# ---- morango: as sementes sao postas uma a uma, em espiral, cada uma no seu pocinho
PERF=np.array([(0,-.565),(.075,-.548),(.150,-.500),(.225,-.415),(.300,-.300),(.370,-.170),(.425,-.030),(.455,.100),(.450,.215),(.405,.305),(.310,.360),(.170,.372),(0,.350)],'f4')
def perfil(n=60):
    t=np.linspace(0,len(PERF)-1,n);return np.stack([interp(np.arange(len(PERF)),PERF[:,0],t),interp(np.arange(len(PERF)),PERF[:,1],t)],1)
MORANGO='''
float px[$n]={$x};float py[$n]={$y};float pz[$n]={$z};float d=9;float se=0;float id=0;
for(int i=0;i<$n;i++){vector w=vector(Q[0]-px[i],Q[1]-py[i],Q[2]-pz[i]);float e=length(w);if(e<d){d=e;id=i;float al=w[1];float tr=sqrt(max(0,e*e-al*al));se=hypot(tr/(.0215*(1-.35*al/.04)),al/.037);}}
float s=sm(1.08,.82,se);float po=exp(-pow(d/.056,2));float g=fbm(Q*1.9+vector($s),4);float a=atan2(Q[2],Q[0]);float cl=sm(.10,.375,Q[1]+.07*sn(vector(cos(a)*2.2,sin(a)*2.2,$s))+.05*g);
color c=mix(#C4101A,#EE3324,sm(-.45,.5,g));c=mix(c,#A40A16,sm(-.25,-.56,Q[1])*.45);c=mix(c,#F6A184,cl*.72);c=mix(c,#FFE0C4,sm(.30,.38,Q[1])*.6);
c=mix(c,c*.70,po*.55*(1-cl*.6));color k=mix(#E8B63C,#F7DC82,un(vector(id*3.1,1,2)));k=mix(k,#C46A2A,step(.72,un(vector(id*1.7,5,2)))*.5);c=mix(c,k,s);
cor=c;rug=mix(.17+.07*g,.42,s);alt=-.024*po+.017*s+.0028*fbm(Q*8,3);'''
def f_morango(s):
    pf=perfil();poly=poli2(np.concatenate([pf,(pf*np.array([-1,1],'f4'))[1:-1][::-1]]));g=np.random.default_rng(70+s);f0=g.uniform(0,TAU);k3=g.uniform(.025,.05);sx,sz,ly=[(1.0,.92,1.0),(1.06,.94,.94),(.95,.90,1.05)][s]
    def f(p):
        a=np.arctan2(p[:,2],p[:,0]);r=np.hypot(p[:,0]/sx,p[:,2]/sz)*(1+k3*np.cos(a*3+f0)+.02*np.cos(a*2+1));y=p[:,1]/ly;return poly(np.stack([r,y],1))*.93+.010*ondas(p,2.6,2,s+3)
    return f
def calice(M,m,mc,r0=.05,y0=.362,n=9,sem=0,tam=1.):
    'coroa de folhinhas em volta de +y, que desce pelos ombros e levanta a ponta; e o cabinho'
    g=random.Random(sem)
    for i in range(n):
        f=(i+g.uniform(-.25,.25))/n*TAU;e=V((math.cos(f),0,math.sin(f)));L=g.uniform(.30,.41)*tam;cu=g.uniform(.10,.26);de=g.uniform(-.05,.05)
        C_=[V((0,y0+.012+.02*math.sin(t*3)-.20*t**1.7+cu*t**3.2,0))+e*(r0*.3+L*t)+V((-e.z,0,e.x))*(de*t*t)for t in np.linspace(0,1,9)]
        folha(C_,lambda t:.078*tam*(math.sin(math.pi*min(1,.10+t*.95))**.75)*(1-.25*t),(0,1,0),m,vinco=.30,esp=.010,nu=3,M=M)
    local(varre(curva([(0,y0,0),(.012,y0+.09,.01),(.05,y0+.17,.02)],4),lambda t:.040-.008*t,mc,k=10),M)
def morango(s):
    f=f_morango(s);pf=perfil(200);A=np.cumsum(np.r_[0,np.hypot(*np.diff(pf,axis=0).T)*(pf[1:,0]+pf[:-1,0])/2]);n=62;P=[]
    for i in range(n):
        u=np.interp((i+.7)/(n+4.5)*A[-1],A,np.arange(200));r=np.interp(u,np.arange(200),pf[:,0]);y=np.interp(u,np.arange(200),pf[:,1]);a=i*2.39996+s;P.append((r*math.cos(a),y,r*math.sin(a)))
    P=np.array(P,'f4')
    for _ in range(12):
        h=.01;gr=np.stack([f(P+np.eye(3,dtype='f4')[i]*h)-f(P-np.eye(3,dtype='f4')[i]*h)for i in range(3)],1)/(2*h);P=P-f(P)[:,None]*gr/np.maximum((gr**2).sum(1),.2)[:,None]
    m=osl(MORANGO+FUNDA,'morango',n=n,s=s*3+1,**{k:','.join('%.4f'%v for v in P[:,i])for i,k in enumerate('xyz')})
    R=Matrix.Rotation(math.radians([13,11,15][s]),4,'X')@Matrix.Rotation([.3,1.4,2.6][s],4,'Y') # deitado sobre o flanco: a ponta desce ate o balcao
    o=implicita(f,(-.56,-.66,-.52),(.56,.44,.52),m,.024,5200);co=np.array([(R@v.co)[:]for v in o.data.vertices]);M=Matrix.Translation((0,-.02,-co[:,2].min()-.004))@R;local(o,M)
    calice(M,verde(),osl('float g=fbm(Q*9,3);cor=mix(#8FB24A,#C6D98A,sm(-.4,.5,g));rug=.5;alt=.002*g;'+FUNDA,'cabo'),sem=s+4)
for s in range(3):peca('morango%d'%s,1024,dist=.45,folga=True)(lambda s=s:morango(s))
# ---- o que sobra do morango: a coroa, com um resto de polpa por baixo
@peca('cabinho',512,dist=.35,folga=True)
def _():
    m=osl('''float r=hypot(Q[0],Q[2]);float g=fbm(Q*3,4);float baixo=sm(.02,-.05,Q[1]+.02*g);color c=mix(#D81F1E,#F0543C,sm(-.4,.5,g));c=mix(c,#F9C2A4,sm(.0,.07,Q[1])*.7);color b=mix(#F58B70,#FFE4D0,sm(.20,.05,r+.03*sn(Q*9)));c=mix(c,b,baixo);cor=c;rug=.24;alt=.006*g*baixo+.003*fbm(Q*9,2);'''+FUNDA,'polpa')
    def f(p):
        a=np.arctan2(p[:,2],p[:,0]);d=elips(p,(0,.02,0),(.29,.13,.27))+.012*np.cos(a*3+1);return np.maximum(d,-(p[:,1]+.055+.03*np.cos(p[:,0]*16)*np.cos(p[:,2]*15)))
    M=Matrix.Translation((0,0,.085))@Matrix.Rotation(math.pi/2,4,'X');local(implicita(f,(-.36,-.14,-.36),(.36,.20,.36),m,.022,1300),M)
    calice(M,verde('#5B8F2A','#A5C455'),osl('float g=fbm(Q*9,3);cor=mix(#8FB24A,#C6D98A,sm(-.4,.5,g));rug=.5;alt=.002*g;'+FUNDA,'cabo'),y0=.125,sem=11,tam=1.12)
# ---- meio ovo cozido. A face olha para cima; por fora e a mesma forma que sai da casca. M.x = 1 na face
RO,LO,FA=.56,.81,.56
OVO='''
float yc=Q[1]+.085;float r=hypot(Q[0],yc*.965)/.325;float g=fbm(Q*2.4+vector(4),4);float gem=sm(1.012,.985,r+.012*sn(Q*7))*M[0];
/* gema: cremosa no meio, farelenta perto da clara */
float d1,d2,id;cel(vector(Q[0]*17,Q[1]*17,2),1,d1,d2,id);float fa=sm(.55,.98,r+.18*g);color y=mix(#F08A0C,#FBB728,sm(.15,.95,r+.22*g));y=mix(y,#FFD25C,fa*sm(.5,.15,d1)*.55);y=mix(y,#D97A10,(1-fa)*sm(.2,.6,-g)*.4);
color w=mix(#F4EBDB,#FFFBF2,sm(-.4,.45,g));w=mix(w,#FFF1CF,sm(1.30,1.02,r)*M[0]*.65);w=mix(w,#EFE2C6,sm(.2,.0,Q[2])*.4*(1-M[0]));
float anel=linha(r-1.0,.022)*M[0];color c=mix(w,y,gem);c=mix(c,#C9BE86,anel*.30);
float ris=fbm(vector(Q[0]*3,Q[1]*26,1),3)*M[0];float pt=poco(Q*13,.05,.13,.10)*(1-M[0]);
cor=c;rug=mix(.20+.06*g,mix(.34,.62,fa),gem);alt=mix(.0016*ris-.004*pt+.0018*sn(Q*9),.0045*sm(.5,.1,d1)*fa+.003*g,gem)-.006*anel;'''
def f_meio(p):
    x,y,z=p[:,0],p[:,1],p[:,2]-FA;c=np.clip(-y/LO,-1,1);k=np.sqrt((np.hypot(x,z)*1.008/(1+.13*c)/RO)**2+(y/LO)**2+1e-9);d=(k-1)*RO*.92;gx=np.hypot(x,(y+.085)*.965)/.325
    return si(d,z-.022*np.clip(1-gx**2,0,1)+.010*np.exp(-((gx-1)/.05)**2),.020)
@peca('ovo_meia',1024,dist=.5,folga=True)
def _():implicita(f_meio,(-.62,-.88,-.05),(.62,.88,.64),osl(OVO+FUNDA.replace('.70','.80'),'ovo'),.024,5200,masc=lambda v,n:np.stack([((n[:,2]>.55)&(v[:,2]>FA-.045))*1.,v[:,0]*0,v[:,0]*0],1))
# ---- pinguim de gelo: bolsa de gel com a figura impressa, geada em cima. Cabeca para o fundo
def d_ping(q):
    x=np.abs(q[:,0]);y=q[:,1];P2=np.stack([x,y,x*0],1).astype('f4');b=elips(P2,(0,-.26,0),(.72,.80,9));c=np.hypot(x,(y-.56)*1.04)-.53;d=su(b,c,.22);a=np.array([.60,.12,0]);d=su(d,capsula(P2,(.60,.10,0),(.735,-.40,0),.125,.10),.05);d=su(d,elips(P2,(.31,-1.015,0),(.265,.150,9)),.04);return d
PING='''
float x=fabs(Q[0]),y=Q[1];float cima=sm(-.15,.20,Nn[2]);float g=fbm(Q*1.6+vector(2),4);
float bar=hypot(x/.52,(y+.33)/.62)-1;float ros=min(hypot(x-.185,(y-.60)*1.02)-.285,hypot(x/.40,(y-.40)/.20)-1);float cl=sm(.018,-.018,min(bar*.5,ros));
color c=mix(#2C62A6,#4D8CCB,sm(-.45,.5,g));c=mix(c,#F7FAFC,cl*cima);
float pe=sm(.02,-.02,hypot((x-.31)/.265,(y+1.035)/.150)-.90)*step(y,-.90);c=mix(c,#F59A2C,pe*cima);
float bi=sm(.012,-.012,hypot(x/.150,(y-.475)/.088)-1);c=mix(c,#F7A22E,bi*cima);c=mix(c,#D97818,linha(y-.470,.008)*sm(.13,.10,x)*bi*cima);
float ol=sm(.008,-.008,hypot(x-.215,(y-.655)*.92)-.066);c=mix(c,#1E222E,ol*cima);c=mix(c,#FFFFFF,sm(.006,-.006,hypot(Q[0]-(Q[0]>0?.236:-.194),y-.682)-.021)*cima);
c=mix(c,#F7A8A8,sm(.03,-.03,hypot(x-.355,y-.475)-.078)*.85*cima);
/* um floco de neve na barriga */
float fx=Q[0],fy=y+.40;float fr=hypot(fx,fy);float an=atan2(fy,fx)/1.047198;an=(an-floor(an+.5))*1.047198;float ux=fr*cos(an),uy=fabs(fr*sin(an));float fl=max(sm(.024,.014,uy)*step(ux,.27),max(sm(.020,.011,fabs(uy-(ux-.13)*.9)*.75)*step(.13,ux)*step(ux,.205),sm(.018,.010,fabs(uy-(ux-.06)*.9)*.75)*step(.06,ux)*step(ux,.115)));c=mix(c,#8FC0E6,fl*cl*cima*.95);
/* geada */
float bor=sm(.30,.05,fabs(Q[2]-.33))*.35;float ge=sm(.02,.52,fbm(Q*2.3+vector(7),5)+bor);float cr=poco(Q*18,.10,.30,.30)*ge;c=mix(c,#E6F1FA,ge*.42+cr*.35);
cor=c;rug=mix(.26,.74,ge)+.05*g;alt=.004*fbm(Q*9,4)*ge+.006*cr+.006*bi*0+.003*fbm(Q*3.1,3);'''
@peca('pinguim',1024,dist=.6,folga=True)
def _():
    def f(p):
        d2=d_ping(p[:,:2])+.018;r2=(p[:,0]/1.1)**2+((p[:,1]+.1)/1.5)**2;h=.735*(1-.10*np.clip(r2,0,1.4));ru=.010*ondas(p*[1,1,.4],6.5,2,5)*np.clip(1+d2/.30,0,1)
        d=extr(d2,p[:,2],h,.30)+ru;d=su(d,extr(d2-.050,p[:,2]-.30,.055,.024),.030);d=su(d,elips(p,(0,.475,.69),(.150,.088,.115)),.012)
        for s in(-1,1):d=su(d,elips(p,(s*.29,-.36,.70),(.26,.44,.070)),.12)
        return d
    implicita(f,(-.98,-1.30,-.05),(.98,1.22,.90),osl(PING,'pinguim'),.034,9000)
# ---- elastico de cabelo: tecido franzido em volta do fio. M.x = ao longo, M.y = em volta, M.z = quanto e fora
FRANZ='''
float th=M[0]*6.283185,vv=M[1];float fo=M[2];float g=fbm(Q*3,3);float tr=.5+.5*sin(th*330)*sin(vv*420);
/* bolinhas costuradas no pano: a prega as aperta perto do fio */
float n1=26;float fila=floor(vv*4);float x=th/6.283185*n1+.5*(fila-2*floor(fila/2));float larg=(.60+.24*(2*fo-1))*6.283185/n1;float dx=(x-floor(x)-.5)*larg*1.25,dy=(vv*4-fila-.5)*.40;float bo=sm(.070,.054,hypot(dx,dy))*sm(.10,.35,fo);
/* pregas finas, mais fundas do lado de dentro */
float pr=sin(th*58+2.2*sn(vector(cos(th)*4,sin(th)*4,1))+1.5*sin(vv*6.283))*.5+.5;float fu=sm(.75,.05,fo);
color c=$c*(1+.12*g);c=mix(c,$c*.50,fu*.45+pr*pr*fu*.30);c=mix(c,$c*.80,pr*pr*(1-fu)*.25);c=mix(c,#FFF6E4,bo*.95);cor=c*(.95+.05*tr);rug=.92;alt=-.020*pr*(.35+.65*fu)+.0015*tr+.006*fbm(Q*6,3);'''
def franzido(c,loc,rot=(0,0,0),sem=0,n=11,esc=.80):
    R_=[];MA_=[];NA=18;NR=200;g=random.Random(sem+5);F_=[g.uniform(0,TAU)for _ in range(6)]
    for i in range(NR):
        t=i/NR*TAU;an=[];on=math.sin(t*n+1.1*math.sin(t*2+F_[0])+F_[1]);o2=math.sin(t*(n+6)+1.4*math.sin(t*3+F_[2])+F_[3]);o3=math.sin(t*3+F_[4])
        for k in range(NA):
            a=k/NA*TAU;fo=(1+math.cos(a))/2;r=.60+.250*math.cos(a)*(1+fo*(.085*on+.060*o2+.05*o3));z=.175*math.sin(a)*(1+.10*o2*fo)+fo**1.3*(.050*on+.030*o2);an.append((r*math.cos(t),r*math.sin(t),z));MA_.append((i/NR,k/NA,fo))
        R_.append(an)
    fs=[(i*NA+k,i*NA+(k+1)%NA,((i+1)%NR)*NA+(k+1)%NA,((i+1)%NR)*NA+k)for i in range(NR)for k in range(NA)];o=malha([p for r in R_ for p in r],fs,osl(FRANZ,'franzido',c=c),'franzido',masc=MA_,vira=True);o.location=[x*esc for x in loc];o.rotation_euler=rot;o.scale=(esc,)*3;return o
@peca('elastico',512,dist=.3,folga=True)
def _():franzido('#E4573F',(0,0,.22))
@peca('elasticos',1024,dist=.3,folga=True)
def _():franzido('#F2B92E',(-.40,.10,.225),(.02,0,.3),2);franzido('#E4573F',(.42,-.12,.40),(0,-.30,0),0)
# ---- laranja partida ao meio. M.x = 1 na face
GOMOS=11
LAR='''
float a=atan2(Q[1],Q[0]);float r=hypot(Q[0],Q[1])/.88;float g=fbm(Q*2+vector(3),4);
/* casca por fora */
float pr=poco(Q*13,.12,.30,.75);color k=mix(#F0800A,#FFA41E,sm(-.45,.5,g));k=mix(k,#D96A06,pr*.45);k=mix(k,#E3B13A,sm(.22,.02,Q[2])*sm(.5,.1,r)*.6);
/* face: gomos com garrafinhas de suco, peles claras e o miolo */
float aw=a+.10*sn(vector(cos(a)*1.7,sin(a)*1.7,2))+.03*sn(Q*3);float s=aw/6.283185*$n;float id0=floor(s);float fs=(s-id0-.5);float bor=(.5-fabs(fs))*6.283185/$n*r*.88;float inv=1.0-sm(.0,.10,r-.12);
float pele=sm(.030,.012,bor)+sm(.135,.095,r)+sm(.835,.865,r+.012*sn(vector(a*9,1,2)))*1.;pele=clamp(pele,0,1);
float d1,d2,id;float ca=fs*2.2;cel(vector(ca*(2.2+r*5.2),r*7.5-fabs(ca)*1.4,id0*3),.95,d1,d2,id);float gar=sm(.02,.34,d2-d1);
color p=mix(#F07F08,#FFB02C,sm(-.5,.6,g+(id-.5)*1.1));p=mix(p,#FFD36E,(1-gar)*.50);p=mix(p,#FFE09A,sm(.42,.05,d1)*.22);
color w=mix(#FFF0CE,#FFDFA0,sm(-.3,.5,g));color f=mix(p,w,pele);float cas=sm(.945,.960,r);f=mix(f,k,cas);
cor=mix(k,f,M[0]);rug=mix(.36+.06*g,mix(.13,.55,max(pele,cas)),M[0]);alt=mix(-.011*pr+.003*g,mix(.011*gar+.004*g,.004,pele)-.004*sm(.02,.0,fabs(bor-.022)),M[0]);'''
@peca('laranja_meia',1024,dist=.6,folga=True)
def _():
    def f(p):
        q=p*np.array([1,1,1.02],'f4');d=np.linalg.norm(q-np.array([0,0,.82],'f4'),axis=1)-.88+.010*ondas(p,2.2,2,3);d=si(d,-p[:,2],.10);r=np.hypot(p[:,0],p[:,1])/.88;return si(d,p[:,2]-.80-.030*np.clip(1-(r/.86)**4,0,1),.022)
    implicita(f,(-.96,-.96,-.05),(.96,.96,.90),osl(LAR+FUNDA,'laranja',n=GOMOS),.033,5600,masc=lambda v,n:np.stack([((n[:,2]>.5)&(v[:,2]>.72))*1.,v[:,0]*0,v[:,0]*0],1))
@peca('laranja_vazia',1024,dist=.6,folga=True)
def _():
    m=osl('''float a=atan2(Q[1],Q[0]);float r=hypot(Q[0],Q[1]);float g=fbm(Q*2+vector(3),4);float pr=poco(Q*13,.12,.30,.75);color k=mix(#F0800A,#FFA41E,sm(-.45,.5,g));k=mix(k,#D96A06,pr*.45);k=mix(k,#E3B13A,sm(.22,.02,Q[2])*.4);
float s=(a+.12*sn(vector(cos(a)*2,sin(a)*2,Q[2]*2)))/6.283185*11;float l=fabs(s-floor(s)-.5);float pe=sm(.36,.47,l);float f=fbm(vector(a*9,r*9,Q[2]*9),4);color w=mix(#FFCB62,#FFE7AE,sm(-.4,.5,g));w=mix(w,#F98F14,sm(-.05,.40,f)*.85*(1-pe));w=mix(w,#FFF3D2,pe*.75);w=mix(w,k,sm(.79,.83,r)*M[0]*step(.62,Q[2]));
cor=mix(k,w,M[0]);rug=mix(.38,.42+.2*f,M[0]);alt=mix(-.011*pr,.022*pe+.016*f,M[0]);'''+FUNDA,'vazia')
    c0=np.array([0,0,.80],'f4')
    def fora(p):a=np.arctan2(p[:,1],p[:,0]);q=p*np.array([1.03,.98,1.06],'f4');return si(np.linalg.norm(q-c0,axis=1)-.87-.012*np.cos(a*3+1)+.008*ondas(p,2.4,2,6),-p[:,2],.10)
    def dentro(p):a=np.arctan2(p[:,1],p[:,0]);q=p*np.array([1.03,.98,1.06],'f4');return np.linalg.norm(q-c0,axis=1)-.745+.022*np.cos(a*11+.5*np.sin(a*2))+.012*ondas(p,5,2,8)
    f=lambda p:si(ss(fora(p),dentro(p),.035),p[:,2]-.70-.025*np.cos(np.arctan2(p[:,1],p[:,0])*2+1),.03);implicita(f,(-.96,-.98,-.05),(.96,.98,.82),m,.031,6400,masc=lambda v,n:np.stack([(dentro(v)<.055)*1.,v[:,0]*0,v[:,0]*0],1))
# ---- espremedor de vidro leitoso, verde-agua: prato, cone de gomos, bico para +x e argola para -x
JADE='''
float g=fbm(Q*.9+vector(5),4);float g2=fbm(Q*3.1,3);color c=mix(#6FB391,#9FD3B4,sm(-.5,.5,g+.25*g2));c=mix(c,#C9EBD5,quina*.55);c=mix(c,#5B9E80,sm(.25,.0,Q[2])*.30);float po=poco(Q*6,.03,.07,.12);c=mix(c,#D9F2E3,po*.4);cor=c;rug=.13+.05*g;alt=.0025*fbm(Q*2.2,3)-.002*po;'''
@peca('espremedor',1024,dist=.9,folga=True)
def _():
    pf=bez([(0,.13),(.0,.05),(.60,.05,.04),(.64,0,.02),(.80,0,.04),(.86,.10,.06),(1.12,.42,.30),(1.285,.84,.05),(1.255,.895,.03),(1.185,.86,.05),(1.02,.42,.26),(.80,.21,.12),(.0,.18)],6);pr=poli2(pf+[(-1.,.18),(-1.,.05)])
    def f(p):
        x,y,z=p.T;a=np.arctan2(y,x);k=np.maximum(0,1-np.abs(a)/.40)**1.5*np.clip((z-.45)/.40,0,1)**1.4;x2=x-.20*k;r=np.hypot(x2,y);d=pr(np.stack([r,z+.045*k],1))*.9
        t=np.clip((z-.14)/.98,0,1);rc=.50*(1-t)**.62*(1+.105*np.abs(np.cos(a*5))**.8-.05)+.012;co=(np.hypot(x,y)-rc)*.70;co=np.maximum(co,np.maximum(.12-z,z-1.12));d=su(d,co,.05)
        b=a/TAU*14;b=(b-np.round(b))/14*TAU;q=np.stack([np.hypot(x,y)*np.cos(b),np.hypot(x,y)*np.sin(b),z],1);d=su(d,capsula(q,(.70,0,.18),(.72,0,.30),.045,.030),.02)
        w=np.hypot(np.hypot(x+1.475,y*.92)-.245,(z-.70)*.80)-.068;return su(d,w,.05)
    implicita(f,(-1.86,-1.36,-.05),(1.55,1.36,1.20),osl(JADE,'jade',quina=.05),.033,15000)
# ---- vidro de geleia, sem tampa; a rosca fica no gargalo
@peca('vidro_geleia',512,dist=.9,folga=True)
def _():
    pf=bez([(0,.09),(.52,.09,.05),(.62,.0,.04),(.80,.0,.06),(.925,.10,.10),(.930,1.30,.14),(.865,1.52,.10),(.775,1.60,.04),(.775,1.655,.02),(.812,1.675,.015),(.812,1.705,.015),(.775,1.725,.015),(.775,1.765,.015),(.812,1.785,.015),(.812,1.815,.015),(.770,1.840,.02),(.770,1.885,.03),(.735,1.905,.02),(.705,1.885,.02),(.705,1.62,.06),(.800,1.48,.10),(.862,1.28,.12),(.862,.17,.08),(.78,.115,.05),(0,.115)],5)
    torno(enxuga(pf,.0015,.30),osl('cor=#CFE6E6;rug=.05;alt=.006*sm(.16,.10,fabs(Q[2]-.85)-.0)*0+.0025*fbm(Q*1.6,3);','vidro'),64,ang=1.0)
# ---- algodao e o feijao: grao rachado, depois broto, depois folhas
@peca('algodao',512,dist=.4,folga=True)
def _():
    g=np.random.default_rng(3);B=[((0,0,.20),(.40,.38,.20))]+[((.30*math.cos(i/8*TAU+.2),.28*math.sin(i/8*TAU+.2),.16+g.uniform(0,.05)),(g.uniform(.17,.22),)*3)for i in range(8)]+[((.15*math.cos(i/4*TAU+.7),.14*math.sin(i/4*TAU+.7),.30),(.15,.15,.12))for i in range(4)]
    def f(p):
        d=np.full(len(p),9.,'f4')
        for c,r in B:d=su(d,elips(p,c,r),.05)
        d=su(d,p[:,2]*0+9,.01);d=ss(d,elips(p,(.05,0,.44),(.16,.12,.10)),.05);return np.maximum(d+.022*ondas(p,9,3,2)+.008*ondas(p,24,2,4),-p[:,2])
    implicita(f,(-.60,-.60,-.04),(.60,.60,.52),osl('float g=fbm(Q*5,4);float fi=pow(1-fabs(sn(Q*7+vector(fbm(Q*4,3)*2))),5);color c=mix(#E9E6DE,#FFFFFF,sm(-.5,.3,g));c=mix(c,#FFFFFF,fi*.5);c=mix(c,#D9CDB4,sm(.16,.05,hypot(Q[0]-.05,Q[1]))*.5);cor=c;rug=.97;alt=.014*g+.010*fi;','algodao'),.026,4200)
GRAO='float g=fbm(Q*7,3);float r=fbm(vector(Q[0]*7+.6*sn(Q*9),Q[1]*26,Q[2]*20),3);color c=mix(#D9B07A,#F2D6A6,sm(-.4,.5,g));c=mix(c,#8A4E2A,sm(.08,.30,r)*.85);cor=c;rug=.30;alt=.002*g;'
def grao(M,aberto=0.):
    f=lambda p:ss(elips(p,(0,0,0),(.175,.105,.085)),np.hypot(p[:,0],(p[:,1]+.13)*1.)-.055,.05);o=implicita(f,(-.21,-.14,-.12),(.21,.14,.12),osl(GRAO+FUNDA,'grao'),.014,1000);local(o,M)
def coracao(t):return max(0,(math.sin(math.pi*min(1,t*.86+.14))**.62)*(1-t*.55)) # folha do feijao: larga embaixo, ponta fina
def folhona(b,dir_,L,W,m,cai=.35,up=(0,0,1),gira=0.):
    b=V(b);d=V(dir_).normalized();lat=d.cross(V((0,0,1))).normalized();C_=[b+d*(L*t)+V((0,0,1))*(.16*L*math.sin(t*2.2)-cai*L*t**2.2)+lat*(gira*L*t*t)for t in np.linspace(0,1,12)];return folha(C_,lambda t:W*coracao(t),up,m,vinco=.16,esp=.010,nu=5,onda=.10,f=11)
TALO='float g=fbm(Q*6,3);float z=Q[2];color c=mix(#E3E8B4,#8FBF4A,sm($a,$b,z+.1*g));c=mix(c,#A85A52,sm(.35,.6,g)*.2);cor=c;rug=.42;alt=.002*g;'
def broto(e):
    ta=osl(TALO+FUNDA,'talo',a=.45,b=[.95,1.5,2.0][e-1]);m1=verde('#5C9A2C','#A9CF55','#DDEBA8');m2=verde('#3F7F22','#86B63E','#CBE094')
    if e==1:
        grao(Matrix.Translation((.0,-.10,.43))@Matrix.Rotation(-.35,4,'Z')@Matrix.Rotation(.25,4,'Y')@Matrix.Rotation(-.5,4,'X')@Matrix.Scale(1.45,4))
        P=curva([(.12,-.06,.44),(.24,.0,.60),(.27,.01,.82),(.17,.02,1.00),(.01,.02,1.02),(-.11,.0,.92)],8);varre(P,lambda t:.062-.012*t,ta,k=12)
        for s in(-1,1):folha([V((-.095,-.01+.016*s,.945))+V((-.10*t-.05*math.sin(t*3),s*(.10*math.sin(t*2.6)),-.30*t))for t in np.linspace(0,1,10)],lambda t:.125*math.sin(math.pi*min(1,t*.85+.15))**.7,(-1,0,.3),m1,vinco=.35,esp=.018,nu=4)
        return
    H=[0,0,2.05,2.95][e]
    P=curva([(.10,.02,.36),(.17,.0,.36+H*.18),(.32,-.02,.36+H*.45),(.47,.0,.36+H*.72),(.62,.0,.36+H)]if e==2 else[(.10,.02,.36),(.17,.0,.86),(.34,-.03,1.55),(.50,.0,2.25),(.50,.02,2.75),(.64,.0,.36+H)],9);varre(P,lambda t:.056-.024*t,ta,k=12);T=P[-1]
    q=P[int(len(P)*.30)]
    for s in(-1,1):grao(Matrix.Translation(q+V((s*.05,-.03,.02)))@Matrix.Rotation(s*.9,4,'Z')@Matrix.Rotation(-s*.8,4,'Y')@Matrix.Scale(1.0,4))
    if e==2:
        for s,L in((-1,.62),(1,.70)):
            d=V((s*.92,-.38,.10));b=T+d.normalized()*.10;varre([T-V((0,0,.02)),T+d.normalized()*.06+V((0,0,.02)),b],.020,ta,k=8);folhona(b,d,L,.30,m1,cai=.42,gira=s*.06)
        varre([T,T+V((.01,0,.07)),T+V((.0,-.01,.13))],lambda t:.022-.012*t,ta,k=8)
    else:
        q=P[int(len(P)*.72)]
        for s,L in((-1,.74),(1,.82)):
            d=V((s*.90,-.42,.12));b=q+d.normalized()*.16;varre([q,q+d.normalized()*.08+V((0,0,.03)),b],.022,ta,k=8);folhona(b,d,L,.34,m2,cai=.50,gira=s*.08)
        for d,L,W in((V((.10,-.90,.34)),.62,.25),(V((-.88,-.30,.26)),.54,.22),(V((.92,-.22,.22)),.56,.22)):
            b=T+d.normalized()*.14;varre([T,T+d.normalized()*.07+V((0,0,.02)),b],.017,ta,k=8);folhona(b,d,L,W,m1,cai=.38)
        varre(curva([T,T+V((.10,.05,.20)),T+V((.02,.10,.42)),T+V((-.12,.06,.50)),T+V((-.16,-.02,.40)),T+V((-.08,-.05,.34)),T+V((-.04,.0,.40))],6),lambda t:.019-.010*t,ta,k=8)
for e in(1,2,3):peca('broto%d'%e,[0,512,1024,1024][e],dist=.4,folga=True,baixo=.8)(lambda e=e:broto(e))
# ---- ventilador de mesa: base, haste, motor e grade. A helice e outra peca, porque gira
CF=V((0,-.10,2.72))
@peca('ventilador',1024,dist=1.2,folga=True)
def _():
    e=esm('#F1E4C3',.22,.6,f='#7A6E5A',s=2,quina=.06);v=esm('#C9604A',.24,.5,f='#EADBC0',s=5,quina=.04);cr=cromo(r=.22)
    torno(enxuga(bez([(0,0),(.98,0,.04),(1.05,.05,.04),(1.02,.13,.06),(.62,.24,.16),(.26,.34,.10),(.17,.52,.08),(.15,.70)],6),.002,.3),e,56)
    torno(bez([(.15,.66),(.20,.66,.02),(.20,.74,.02),(.13,.76,.02),(.115,2.10)],3),e,32);torno(bez([(1.055,.035),(1.075,.05,.01),(1.055,.066)],3),cr,56)
    for i in range(3):torno(bez([(0,0),(.085,0),(.085,.05,.02),(0,.07)],4),[v,e,e][i],18,loc=(-.26+.26*i,-.66-.06*(i==1),.205),rot=(.22,0,0))
    f=lambda p:su(np.minimum(capsula(p,(0,.12,2.72),(0,.62,2.72),.40,.30),9),capsula(p,(0,.30,2.72),(0,.10,2.05),.20,.15),.12);implicita(f,(-.5,-.4,1.85),(.5,1.0,3.2),e,.045,2600)
    R=1.52
    def aro(r,y,g):varre([CF+V((r*math.cos(i/72*TAU),y,r*math.sin(i/72*TAU)))for i in range(72)],g,cr,k=8,fecha=True,cima=(0,1,0))
    aro(R,-.10,.034);aro(R,.16,.034);aro(R*.62,-.30,.020);aro(R*.62,.33,.020)
    for i in range(24):
        a=i/24*TAU;d=V((math.cos(a),0,math.sin(a)))
        varre([CF+d*(R*r)+V((0,-.10-.24*(1-r**2.6),0))for r in(1.,.86,.70,.52,.34,.19)],.0165,cr,k=6,topo=False)
        if i%2==0:varre([CF+d*(R*r)+V((0,.16+.22*(1-r**2.6),0))for r in(1.,.75,.5,.25)],.0165,cr,k=6,topo=False)
        if i%6==0:varre([CF+d*R+V((0,-.10,0)),CF+d*R+V((0,.16,0))],.024,cr,k=6)
    torno(bez([(.33,-.02),(.33,.03,.02),(.28,.07,.03),(.0,.09)],5),v,40,loc=CF+V((0,-.315,0)),rot=FR);torno(bez([(.15,0),(.14,.02,.01),(0,.03)],4),cr,28,loc=CF+V((0,-.40,0)),rot=FR)
@peca('helice',512,dist=.6,folga=True)
def _():
    m=osl(PLA_,'pa',quina=.03);torno(bez([(.0,-.16),(.20,-.16,.05),(.22,.10,.05),(.0,.16)],5),m,28,rot=FR)
    for i in range(4):
        a=i/4*TAU;R_=[]
        for k in range(13):
            t=k/12;r=.16+1.16*t;w=.16+.30*math.sin(math.pi*min(1,t*.72+.16))**.8;w*=(1-max(0,(t-.86)/.14)**2*.75);tor=.62-.30*t;c=a+.20*t;d=V((math.cos(c),0,math.sin(c)));lat=V((-math.sin(c),0,math.cos(c)));an=[]
            for j in range(16):
                b=j/16*TAU;x=math.cos(b)*w;y=math.sin(b)*.020+.05*(1-(x/w)**2)*0;an.append(tuple(d*(r)+lat*(x*math.cos(tor))+V((0,1,0))*(x*math.sin(tor)+y)))
            R_.append(an)
        loft(R_,m,'pa',ang=1.1)
PLA_='float m=fbm(Q*.9+vector(4),3);color c=mix(#4F98A4,#74B9C0,sm(-.4,.5,m));c=mix(c,#BFE3E4,quina*.5);cor=c;rug=.24+.05*m;alt=.001*m;'
# ---- chapeu de palha pendurado: a copa olha para a frente. M = raio, angulo
PALHA='''
float r=M[0],a=M[1];float an=r*17+.10*sn(vector(cos(a)*2,sin(a)*2,r*2));float fi=floor(an);float x=an-fi;float tr=a*(r*22+6)/1.0+fi*1.7;float t1=.5+.5*sin(tr+x*3.1);float g=fbm(vector(cos(a)*3,sin(a)*3,r*2),3);float pal=fbm(vector(a*(r*40+8),an*2.2,3),3);
color c=mix(#D9A956,#F6DDA0,sm(-.4,.6,g+.5*pal));c=mix(c,#B07C34,sm(.16,.0,min(x,1-x))*.75);c=mix(c,#FFEFC4,t1*.28);c=mix(c,#A9712C,sm(.3,.7,-pal)*.35);cor=c;rug=.82;alt=.020*sin(x*3.1416)+.010*t1;'''
@peca('chapeu',1024,dist=.8,folga=True)
def _():
    m=osl(PALHA,'palha');fi=osl('float g=fbm(Q*2,3);float t=.5+.5*sin(M[0]*140)*sin(M[1]*60);cor=mix(#C9402E,#E8604A,sm(-.4,.5,g))*(.94+.06*t);rug=.62;alt=.0015*t+.004*g;','fita')
    # perfil: copa (centro a frente) ate a aba, frente e verso
    NL=30;F_=[(0,.86),(.30,.85),(.52,.79),(.63,.66),(.675,.48),(.70,.28),(.72,.16),(.80,.095),(.98,.075),(1.18,.085),(1.36,.12)];S_=interp(np.r_[0,np.cumsum([math.dist(a,b)for a,b in zip(F_,F_[1:])])],np.array(F_),np.linspace(0,sum(math.dist(a,b)for a,b in zip(F_,F_[1:])),NL));L_=np.r_[0,np.cumsum(np.hypot(*np.diff(S_,axis=0).T))];NA=64;vs=[];ma=[];E=.035
    def pt(i,k,l):
        r,h=S_[i];d=S_[min(i+1,NL-1)]-S_[max(i-1,0)];n=np.array([d[1]*-1,d[0]])/np.hypot(*d);n=n if n[1]>0 or n[0]>0 else -n;r2,h2=(r,h)if l==0 else(max(0,r-n[0]*E),h-n[1]*E);a=k/NA*TAU;on=np.clip((r-.78)/.5,0,1)**1.4*(.09*math.sin(a*2+.6)+.05*math.sin(a*3+2)+.02*math.sin(a*5));return(r2*math.cos(a),-(h2+on),r2*math.sin(a)*.97)
    for l in(0,1):
        for i in range(NL):
            for k in range(NA):vs.append(pt(i,k,l));ma.append((L_[i],k/NA*TAU if i else 0,0))
    n=NL*NA;fs=[]
    for i in range(NL-1):
        for k in range(NA):q=(i*NA+k,i*NA+(k+1)%NA,(i+1)*NA+(k+1)%NA,(i+1)*NA+k);fs+=[q,tuple(x+n for x in q[::-1])]
    for k in range(NA):fs.append(((NL-1)*NA+k,(NL-1)*NA+(k+1)%NA,(NL-1)*NA+(k+1)%NA+n,(NL-1)*NA+k+n))
    M=Matrix.Translation((0,-.06,-.42))@Matrix.Rotation(.16,4,'X')@Matrix.Rotation(.12,4,'Y');local(malha(vs,fs,m,'palha',masc=ma,vira=True),M)
    R_=[[(rr*math.cos(k/64*TAU),-(h+.010*math.sin(k/64*TAU*3)),rr*math.sin(k/64*TAU)*.97)for k in range(64)]for rr,h in((.745,.155),(.742,.30),(.735,.42),(.715,.425),(.70,.30),(.70,.155))];local(loft(R_,fi,'fita',volta=True,ang=1.2),M)
    for s,c in((-1,.16),(1,-.02)):folha([M@V((s*.03+s*.16*t,-(.21-.10*t),-(.73+.05*math.sin(t*3)+.66*t)))for t in np.linspace(0,1,10)],lambda t:.075+.030*t,(0,-1,0),fi,vinco=.10,esp=.010,nu=3,onda=.2,f=6)
    for s in(-1,1):folha([M@V((s*.30*math.sin(t*math.pi)*(1.05),-(.23+.05*math.sin(t*3)),-.74+.16*math.sin(t*TAU)*1.))for t in np.linspace(0,1,14)],lambda t:.030+.055*math.sin(t*math.pi),(0,-1,0),fi,vinco=.08,esp=.010,nu=3)
    add(ball(lambda p:V((p.x*.075,p.y*.055,p.z*.075)),12,8),'no',fi,M@V((0,-.26,-.74)))
# ---- chinelo de dedo, o par encostado na parede
@peca('chinelo',512,dist=.6,folga=True)
def _():
    so=osl('float g=fbm(Q*2,3);float cima=step(.105,M[0]);float px=Q[0]*16,py=Q[1]*16;float dx=px-floor(px)-.5,dy=py-floor(py)-.5;float gr=sm(.30,.18,hypot(dx,dy))*cima;color c=mix(#3F93A6,#55AABA,sm(-.4,.5,g));c=mix(c,#FFD65A,cima);c=mix(c,#F0B93A,gr*.6);c=mix(c,#C98F2A,sm(.32,.12,hypot(M[1],(M[2]+.42)*.8))*cima*.35);cor=c;rug=.72;alt=-.004*gr+.002*g;','sola');ti=osl('float g=fbm(Q*3,3);cor=mix(#D9482F,#F06A4C,sm(-.4,.5,g+quina));rug=.36;alt=.001*g;','tira',quina=.03)
    K=[(0,-.76),(.20,-.72),(.30,-.55),(.285,-.30),(.255,-.05),(.29,.22),(.345,.48),(.31,.70),(.16,.815),(-.04,.81),(-.20,.70),(-.275,.48),(-.265,.20),(-.235,-.05),(-.265,-.32),(-.27,-.56),(-.17,-.72)]
    for s in(-1,1):
        P_=[(p.x*s,p.y)for p in curva([(a,b,0)for a,b in K+K[:1]],4)[:-1]];P_=P_ if s>0 else P_[::-1]
        M=Matrix.Translation((s*.40,-.60,.035))@Matrix.Rotation(-s*.10,4,'Z')@Matrix.Rotation(math.radians(63),4,'X')@Matrix.Translation((0,.76,0));o=macio(P_,.125,so,b=.030,b2=.030,seg=3,aneis=5,masc=lambda v:(v.z,v.x,v.y));local(o,M)
        for l in(-1,1):local(varre(curva([(s*.015,.40,.115),(s*.02+l*.035,.37,.24),(l*.17,.20,.33),(l*.255,-.02,.27),(l*.262,-.16,.12)],6),lambda t:.050+.022*math.sin(t*math.pi),ti,k=12,seco=lambda a,t:(math.cos(a)*1.15,math.sin(a)*.42)),M)
        local(varre([(s*.015,.41,.10),(s*.015,.405,.235)],.036,ti,k=10),M)
