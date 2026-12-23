# Alimentos: batata-doce, estrelinhas, mordida, biscoito de polvilho.
from forno import *
# polpa cozida: fibras, aneis de tom, poros, borda caramelizada e casca, num material so (sem degrau entre polpa e casca)
# M.x = distancia ate a borda do corte, M.y = 1 no lado de fora da batata (onde ha casca), M.z = semente
# a luz do jogo e forte e a comida ainda recebe contraluz: cor mais funda e mais viva, senao o laranja vira pessego
FUNDA='\ncor=mix(color(luminance(cor)),cor,1.16)*.70;'
POLPA='''
point p=Q+vector(.07,-.05,0);float r=hypot(p[0],p[1]);float a=atan2(p[1],p[0]);float lado=sm(.80,.40,fabs(Nn[2]));float borda=M[0];
float manch=fbm(p*1.7+vector(3),4);float ra=r+.05*sn(vector(cos(a)*1.6,sin(a)*1.6,p[2]*2));float centro=sm(.05,.30,r);
/* fibras: curtas, esticadas no raio no corte; em pe no lado cortado */
float fib=(fbm(vector(cos(a)*10,sin(a)*10,ra*2.6+p[2]*.6),4)*centro+fbm(p*vector(9,9,3),3)*(1-centro*.6))*.7+fbm(vector(p[0]*15,p[1]*15,p[2]*1.3),3)*.4*lado;
float corda=pow(1-fabs(fbm(vector(cos(a)*7,sin(a)*7,ra*1.1+4),3)),6)*centro;
float anel=sin(ra*15+manch*3)*.5+.5;float camb=linha(ra-.84,.045);
float d1,d2,id;cel(vector(p[0]*7,p[1]*7,p[2]*2.2+fib*.25),.95,d1,d2,id);float vaso=(1-sm(.03,.26,d1))*step(.5,id);
float pr=poco(vector(p[0]*15,p[1]*15,p[2]*6),.08,.26,.22);
color c=mix(#EA7C17,#FFA63E,sm(-.40,.45,manch*.9+fib*.45));c=mix(c,#DB640F,anel*.26);c=mix(c,#C9560E,camb*.40);c=mix(c,#FFC46C,vaso*.38*(1-lado));c=mix(c,#FFBE62,corda*.22);
c=mix(c,#B94E0D,pr*.45);c=mix(c,#F48A28,lado*.35);c=mix(c,#C9661C,lado*sm(.02,.45,fib)*.55);
float tosta=sm(.10,.0,borda+.030*sn(p*7)+.012*sn(p*19));c=mix(c,#A9470C,tosta*.60*(1-lado*.6));
float seco=sm(.0,.5,fbm(p*3.3+vector(9),3)+.10);
float rr=mix(.36,.60,seco)+lado*.10+pr*.1;float h=.0045*fib+.0022*sn(p*21)-.009*pr+.003*vaso-.0022*anel-.004*corda+.006*fbm(p*5,2);
/* casca */
float en=fbm(vector(a*5+.4*sn(p*4),p[2]*15,1),4);float en2=fbm(vector(a*22,p[2]*7,4),3);
color k=mix(#6A2A38,#A0525F,sm(-.5,.55,manch+en*.5));k=mix(k,#3E1A24,sm(.12,.5,-en)*.55);k=mix(k,#C08268,sm(.42,.62,en2+manch*.5)*.5);
float e=sm(.50,.66,M[1]*lado+.10*fbm(p*8,3));
cor=mix(c,k,e);rug=mix(rr,.68+.12*en,e);alt=mix(h,.013*en+.004*en2+.006,e);'''
MIOLO='''
point p=Q;float b=sm(.0,.03,M[1]);float f=fbm(p*vector(16,16,5),4);float g=fbm(p*6,3);
float d1,d2,id;cel(p*15,1,d1,d2,id);float grao=sm(.5,.1,d1);
color c=mix(#FF9F30,#FFCF80,sm(-.4,.5,g+f*.7));c=mix(c,#FFD892,grao*.35);c=mix(c,#E9801F,sm(.1,.5,-f)*.45);
cor=c;rug=.38+.2*un(p*9);alt=.010*f+.007*grao;'''
def raio_batata(a):return 1+.035*np.sin(a*2+1)+.03*np.sin(a*3)+.006*np.sin(a*7+2)
def d_batata(p):r=np.hypot(p[:,0],p[:,1]);a=np.arctan2(p[:,1],p[:,0]);return(r-1.02*raio_batata(a))*.985
def contorno(R=.62,r=.375,k1=.17,k2=.13,n=5,s=9):
    p=[V(((R if i%2==0 else r)*math.cos(math.pi/2+i*math.pi/n),(R if i%2==0 else r)*math.sin(math.pi/2+i*math.pi/n)))for i in range(2*n)];o=[]
    for i in range(2*n):
        a,b,c=p[i-1],p[i],p[(i+1)%(2*n)];u=(a-b).normalized();w=(c-b).normalized();k=k1 if i%2==0 else k2
        for t in[j/s for j in range(s+1)]:q=(b+u*k)*(1-t)**2+2*b*t*(1-t)+(b+w*k)*t*t;o.append((q.x,q.y))
    return o
_e=np.array(contorno());_k=.52/_e[:,1].max();ESTRELA=(_e*_k).tolist();_d=poli2(ESTRELA)
def d_estrela(p,folga=0):return _d(p[:,:2])-folga
H=.36
def f_fatia(furo):
    def f(p):
        a=np.arctan2(p[:,1],p[:,0]);d2=d_batata(p)+.010*np.sin(p[:,2]*9+2*np.sin(a*3))+.006*ondas(p,9,2,3)
        z=p[:,2]+.010*ondas(p*[1,1,0],3.2,2,5);d=extr(d2,z,H,.055)
        if furo:d=ss(d,d_estrela(p,.022)-.03*np.clip(np.abs(p[:,2]-H/2)/(H/2)-.72,0,1),.035)
        return d
    return f
def fatia(furo):
    def masc(v,n):
        b=-d_batata(v);fora=np.clip(1-b/.10,0,1)*1.6
        if furo:b=np.where(d_estrela(v)<.12,np.minimum(b,np.abs(d_estrela(v,.022))+.012),b)
        return np.stack([np.maximum(b,0),np.clip(fora,0,1),b*0],1)
    implicita(f_fatia(furo),(-1.14,-1.14,-.06),(1.16,1.14,.44),osl(POLPA+FUNDA,'polpa'),.026,7600,masc=masc)
peca('fatia',1024,dist=.7)(lambda:fatia(False));peca('fatia_furo',1024,dist=.7)(lambda:fatia(True))
def f_estrela(p):
    d=d_estrela(p)+.007*ondas(p,7,2,11)+.010*np.sin(p[:,2]*8.7+.6);cx=np.clip(-d_estrela(p)/.25,0,1)
    z=p[:,2]+.008*ondas(p*[1,1,0],5,2,8);topo=.014*(1-cx)**2*(z>H/2)
    return extr(d,z+topo,H,.085)
peca('estrela',1024,dist=.6)(lambda:implicita(f_estrela,(-.58,-.5,-.05),(.58,.6,.44),osl(POLPA+FUNDA,'polpa'),.0165,7000,masc=lambda v,n:np.stack([np.maximum(-d_estrela(v),0)*.8+.012,v[:,0]*0,v[:,0]*0],1)))
# mordida de crianca: dois arcos de dentinhos (cima e baixo) e miolo rasgado
def f_boca(p):
    'positivo fora da mordida. arcada de raio .30 com centro fora da ponta direita de cima'
    c=np.array([.46,.37]);q=p[:,:2]-c;r=np.hypot(q[:,0],q[:,1]);a=np.arctan2(q[:,1],q[:,0]);z=p[:,2];meio=np.abs(z-.17)
    def arc(R,da,w):
        s=((a+da)/w+.5)%1-.5;return r-(R+.065*np.sqrt(np.clip(1-(s*2)**2,0,1)))
    cima=arc(.375,.10,.50);baixo=arc(.35,.38,.56);t=1/(1+np.exp(-(z-.17)/.022));d=baixo*(1-t)+cima*t
    return d+.035*np.exp(-(meio/.09)**2)+.006*ondas(p,9,2,5)
def _():
    f=lambda p:ss(f_estrela(p),f_boca(p),.03)
    def masc(v,n):b=f_boca(v);return np.stack([np.maximum(np.minimum(-d_estrela(v)*.8+.012,1),0),np.maximum(.05-b,0),b*0],1)
    implicita(f,(-.58,-.5,-.05),(.58,.6,.44),[osl(POLPA+FUNDA,'polpa'),osl(MIOLO+FUNDA,'miolo')],.0165,7800,masc=masc,mat_=lambda c,n:(f_boca(c)<.018).astype(int))
peca('estrela_mordida',1024,dist=.6)(_)
# polvilho: rosquinha palida, seca, com craquelado e bolhinhas estouradas. M.x = altura no tubo, M.y = angulo da emenda
POLV='''
point p=Q+vector($s);float g=fbm(p*2.3,4);point w=p+.07*vector(sn(p*4),sn(p*4+vector(4)),sn(p*4+vector(8)));
float d1,d2,id;cel(w*4.2,1,d1,d2,id);float e=d2-d1;float onde=sm(.02,.42,sn(p*2.4+vector(2)));float rac=(1-sm(.0,.15,e))*onde;
float e1,e2,ie;cel(w*10,1,e1,e2,ie);float fino=(1-sm(.0,.16,e2-e1))*sm(-.1,.4,sn(p*3+vector(7)));
float b=poco(p*6.5,.08,.30,.30);float bm=poco(p*15,.12,.42,.5);float inch=fbm(p*5.5,3);float puf=1-sm(0,.6,e1);
float topo=sm(.45,1,M[0]);float baixo=sm(.40,.02,M[0]);
color c=mix(#F4DDB2,#FFF5DD,sm(-.35,.45,inch*.7+g*.5));c=mix(c,#E9B262,sm(-.02,.55,g+.30*topo-.05)*.80);c=mix(c,#D79A4B,baixo*.65);
c=mix(c,#FFF9E8,rac*.55);c=mix(c,#F6E2BC,b*.5);c=mix(c,#E6BE80,fino*.22);
cor=c;rug=.90-.05*topo;alt=.017*inch+.007*puf+.0015*sn(p*29)-.0075*rac-.009*b-.0035*bm-.002*fino;'''
def rosca(s,A=112,B=44,pol=None):
    g=np.random.default_rng(s);a=np.arange(A)/A*TAU;b=np.arange(B)/B*TAU;a,b=[x.ravel()for x in np.meshgrid(a,b,indexing='ij')];em=g.uniform(0,TAU);u=np.stack([np.cos(a),np.sin(a),a*0+s],1).astype('f4')
    da=np.angle(np.exp(1j*(a-em)));emenda=np.exp(-(da/.20)**2);R=.405*(1+.035*np.sin(a*2+s)+.03*ondas(u,1.6,2,s));r=.158*(1+.13*ondas(u,2.4,3,s+9)+.13*emenda-.16*np.exp(-((da-.30)/.10)**2))
    P=lambda k:np.stack([(R+k*np.cos(b))*np.cos(a),(R+k*np.cos(b))*np.sin(a),k*1.10*np.sin(b)],1).astype('f4')
    p=P(r);k=r*(1+.075*ondas(p,7,2,s+3)+.035*ondas(p,15,2,s+5));p=P(k);z=p[:,2];p[:,2]=np.where(z<-.13,-.13+(z+.13)*.25,z);p[:,2]-=p[:,2].min();p[:,2]*=.365/p[:,2].max();m=max(np.ptp(p[:,0]),np.ptp(p[:,1]));p[:,:2]*=min(1,1.18/m);p[:,:2]-=(p[:,:2].max(0)+p[:,:2].min(0))/2
    f=[(i*B+j,((i+1)%A)*B+j,((i+1)%A)*B+(j+1)%B,i*B+(j+1)%B)for i in range(A)for j in range(B)]
    malha(p,f,osl(pol or POLV,'polv',s='%d,%d,1'%(s*5,s*3)),masc=np.stack([p[:,2]/.365,da,da*0],1))
for k in range(3):peca('polvilho%d'%k,1024,dist=.7,folga=True)(lambda k=k:rosca(k+1))
# ---- ingredientes que ja ficam na bancada: meia batata-doce crua, saquinho de polvilho e prato
import re as _re
from mathutils import Euler
# polpa da face cortada (mesma da fatia), com os eixos virados para +X, e a casca crua com veios, lenticelas e raizinhas
_CT,_ST=math.cos(.50),math.sin(.50);_CX=1.47-.93*_ST/_CT # corte levemente inclinado: a face recebe luz de cima e aparece para a camera
_face='point Qc=point(Q[0]-(%.5f),Q[1],Q[2]-.93);point Q0=point(Qc[1],-%.5f*Qc[0]+%.5f*Qc[2],%.5f*Qc[0]+%.5f*Qc[2]);vector N0=vector(Nn[1],-%.5f*Nn[0]+%.5f*Nn[2],%.5f*Nn[0]+%.5f*Nn[2]);\n'%(_CX,_ST,_CT,_CT,_ST,_ST,_CT,_CT,_ST)+_re.sub(r'\bNn\b','N0',_re.sub(r'\bQ\b','Q0',POLPA)).replace('cor=mix(c,k,e);rug=mix(rr,.68+.12*en,e);alt=mix(h,.013*en+.004*en2+.006,e);','')
CASCA_CRUA=_face+'''
float ex=Q[0];float an=atan2(Q[1]-.11*sin((ex-1.47)*.95),Q[2]-(.93-.1815*pow(max(0,-ex-.1),1.6)));vector dd=vector(cos(an),sin(an),0);
float g1=fbm(Q*.95+vector(2),4);float g2=fbm(Q*3.1+vector(5),4);float vei=fbm(vector(ex*.75,dd[0]*6.5+.25*sn(Q*1.3),dd[1]*6.5),4);float vei2=fbm(vector(ex*1.7,dd[0]*19,dd[1]*19),3);
float len=poco(point(ex*5.6,Q[1]*2.2,Q[2]*2.2)+vector(1),.05,.21,.34);float le2=poco(point(ex*13,Q[1]*6,Q[2]*6)+vector(7),.08,.26,.30);float pt=poco(Q*12,.06,.20,.34);
color sk=mix(#6E2537,#A84F60,sm(-.45,.5,g1*.8+vei*.55));sk=mix(sk,#4A1826,sm(.08,.55,-vei-.3*vei2)*.60);sk=mix(sk,#C77D78,sm(.18,.60,g2+.35*g1)*.42);
sk=mix(sk,#B98A66,sm(.40,.62,fbm(Q*2.0+vector(11),5))*.55);sk=mix(sk,#3B1420,len*.70);sk=mix(sk,#D3A488,sm(.0,.5,len)*sm(.95,.5,len)*.35);sk=mix(sk,#48202A,le2*.45);sk=mix(sk,#DDB79C,pt*.42);
sk=mix(sk,#8C5B43,sm(.35,-.02,Q[2])*.35);sk=mix(sk,#7B4A3A,sm(-1.05,-1.42,ex)*.55);
float su_=.60+.14*vei+.10*g2;float hs=.020*vei+.007*vei2+.006*g2-.026*len-.008*le2+.006*pt;
/* limite entre polpa e casca: anel fino cor de rosa na beirada do corte */
float pe=sm(.030,.042,M[1]+.006*sn(Q*16));float beir=sm(.070,.020,M[0]+.010*sn(Q0*9));c=mix(c,#D9697A,beir*.55);
c=mix(c,#FFA63E,.45)*1.12;cor=mix(c,sk,pe);rug=mix(rr*.92,su_,pe);alt=mix(h*.38,hs,pe);'''
def f_batata_inteira(p):
    x,y,z=p.T;t=np.clip((x+1.44)/1.9,0,1);R=.945*np.power(np.clip(1-np.power(1-t,2.3),1e-4,1),.62)*(1-.020*np.clip(x-.4,0,2)**2)
    cz=.93-.33*np.clip(-x-.1,0,2)**1.6*.55;cy=.11*np.sin((x-1.47)*.95);a=np.arctan2(z-cz,y-cy);k=1+(raio_batata(a)-1)*(.55+.45*np.clip(x/1.4,0,1))
    d=(np.hypot(y-cy,z-cz)-R*k-.030*ondas(p*[.7,1,1],1.9,3,21)-.012*np.sin(x*4.3+3*np.sin(a))*np.clip(1.2-x,0,1))*.80
    # covinhas onde nasciam raizes, e o rabinho
    for px,an,pr in((.55,.6,.05),(-.25,2.3,.06),(.05,-2.6,.05),(-.80,1.2,.045),(.95,2.9,.05),(-.55,.1,.05)):
        q=np.stack([px+0*x,cy+.93*np.cos(an),cz+.93*np.sin(an)],1);d=d+pr*np.exp(-(((p-q)/np.array([.10,.26,.26],'f4'))**2).sum(1))
    return su(d,capsula(p,(-1.30,-.055,.60),(-1.47,-.03,.555),.085,.055),.12)
@peca('batata',1024,dist=1.)
def _():
    corte=lambda p:(p[:,0]-_CX)*_CT+(p[:,2]-.93)*_ST-.012*ondas(p*[0,1,1],2.6,2,31)
    def f(p):
        d=si(f_batata_inteira(p),corte(p),.045);return np.maximum(d,-p[:,2]+.0)          # assentada em z=0
    m=osl(CASCA_CRUA,'batata_crua')
    implicita(f,(-1.70,-1.12,-.05),(1.58,1.16,2.02),m,.034,8000,masc=lambda v,n:np.stack([np.maximum(-f_batata_inteira(v),0),np.maximum(-corte(v),0),v[:,0]*0],1))
    ra=osl('cor=mix(#8A5A46,#C79A7C,un(Q*9));rug=.85;alt=0;','raiz')
    for P in([(.12,.62,1.36),(.17,.90,1.49),(.28,1.03,1.46),(.42,1.06,1.30)],[(-.25,-.44,1.44),(-.30,-.61,1.70),(-.42,-.63,1.86),(-.50,-.52,1.93)],[(.30,-.72,1.08),(.35,-1.00,1.15),(.44,-1.09,1.08)]):varre(curva(P,4),lambda t:.017*(1-.75*t),ra,k=5)
    varre(curva([(-1.36,-.045,.585),(-1.50,-.028,.548),(-1.62,.005,.50),(-1.72,.03,.42),(-1.76,.02,.33)],5),lambda t:.082*(1-t)**.8+.008,osl('float ve=fbm(vector(Q[0]*3,Q[1]*30,Q[2]*30),3);cor=mix(#6A2A38,#A9705F,un(Q*4)+ve*.4);rug=.75;alt=.006*ve;','rabo'),k=10)
# ---- papel kraft amassado: vincos retos no volume (soma de dobras) e facetas miudas no relevo
KRAFT='''
float g=fbm(Q*1.3,4);float fi=fbm(vector(Q[0]*46,Q[1]*46,Q[2]*13),3);float fi2=fbm(vector(Q[0]*11,Q[1]*11,Q[2]*42)+vector(5),3);
/* dobras: ondas triangulares em direcoes sorteadas, que nascem e somem. Quina de fora clareia, a de dentro escurece */
float h=0,cl=0,es=0;point w=Q+.05*vector(sn(Q*3),sn(Q*3+vector(5)),sn(Q*3+vector(9)));
for(int i=0;i<18;i++){vector r=(vector)noise("hash",i*1.7+.3)-vector(.5);r=normalize(vector(r[0],r[1],r[2]*.8));float fr=mix(.9,3.2,(float)noise("hash",i*3.1+.7));float t=dot(r,vector(w))*fr+10*(float)noise("hash",i*5.3+.2)+.08*sn(Q*1.3+vector(i));
 float f=fabs(t-floor(t+.5));float ma=sm(.0,.40,sn(Q*1.2+vector(i*2.7,i*1.3,i*.7)));h-=(f-.25)/fr*ma;cl=max(cl,sm(.022,.0,f/fr)*ma);es=max(es,sm(.022,.0,(.5-f)/fr)*ma);}
color c=mix(#BE8B57,#D8AD78,sm(-.45,.5,g+.35*fi));c=mix(c,#EBCDA4,cl*.42+quina*.35);c=mix(c,#94683E,es*.38);c=mix(c,#8E6238,sm(.30,.65,fi2)*.30+sm(.36,.6,fi)*.20);c=mix(c,c*.58,M[2]*.75);
/* mancha de gordura do biscoito, meio transparente */
float gor=sm(.03,-.06,hypot((Q[0]-.40)*.8,Q[2]-.60)-.19-.07*sn(Q*4))*step(Q[1],-.3);c=mix(c,#A06C39,gor*.50);
cor=c;rug=.84-.24*gor+.05*fi;alt=.080*h+.0018*fi+.002*cl;'''
def _saco():
    g=np.random.default_rng(8);NU=96;W_,D_=.95,.75
    th=(np.arange(NU)+.5)/NU*TAU;c,s=np.cos(th),np.sin(th);e=9.;u0=np.sign(c)*np.abs(c)**(2/e);v0=np.sign(s)*np.abs(s)**(2/e)
    # pontos a distancias iguais ao longo do retangulo
    q=np.stack([u0*W_,v0*D_],1);seg=np.linalg.norm(np.roll(q,-1,0)-q,axis=1);L=np.r_[0,np.cumsum(seg)];qq=np.vstack([q,q[:1]]);alvo=np.linspace(0,L[-1],NU,endpoint=False);U=np.stack([np.interp(alvo,L,qq[:,k])for k in(0,1)],1);un=U/np.array([W_,D_]);an=np.arctan2(U[:,1],U[:,0])
    n2=np.stack([np.sign(un[:,0])*np.abs(un[:,0])**(e-1)/W_,np.sign(un[:,1])*np.abs(un[:,1])**(e-1)/D_],1);n2/=np.linalg.norm(n2,axis=1)[:,None]
    dobra=[((lambda k:k/np.linalg.norm(k))(g.normal(size=3)*[1,1,.7])*g.uniform(1.0,2.4),g.uniform(0,9),g.uniform(.4,1))for _ in range(8)]
    def amassa(p):
        h=np.zeros(len(p))
        for i,(k,f,a)in enumerate(dobra):w=np.clip(.5+.9*np.sin(p@k[[1,2,0]]*.6+f*2),0,1);h+=a*w*(2*np.abs((p@k+f)/2%1-.5)-.5)
        return h
    def anel(z,ex,so=0.):
        'z altura, ex folga para fora, so = quanto a boca sobe e desce'
        t=np.clip(z/2.3,0,1);b=1+.05*np.sin(np.clip(t/.7,0,1)*math.pi)-.02*t;p=np.stack([U[:,0]*b,U[:,1]*b,np.full(NU,z)],1)
        # fole lateral: vinco em V no meio dos lados, que abre para baixo
        fole=np.abs(un[:,0])**16*np.clip(1-np.abs(U[:,1])/.55,0,1)*np.clip((z-.45)/1.5,0,1)**1.3*.19
        boca=(.030*np.sin(3*an+.8)+.024*np.sin(5*an+2.1))*t**2;d=amassa(np.stack([p[:,0],p[:,1],np.full(NU,min(z,2.25))],1))*.080*np.clip(z/.3,.10,1)+ex-fole+boca
        p[:,:2]+=n2*d[:,None];p[:,2]+=(.035*np.sin(2*an+1.2)+.020*np.sin(7*an)+.045*np.abs(un[:,0])**16*np.clip(1-np.abs(U[:,1])/.3,0,1)*-1.6)*so;return p
    R=[];M_=[]
    def poe(z,ex,so=0.,dentro=0.):R.append(anel(z,ex,so));M_.append(dentro)
    for f in(.35,.72,.96):r=anel(.0,-.02);r[:,:2]*=f;r[:,2]=.012*(1-f);R.append(r);M_.append(0)
    for z,ex in((.0,-.016),(.018,-.003),(.06,0)):poe(z,ex)
    for z in np.linspace(.18,1.76,13):poe(z,0.)
    # a aba dobrada para fora: papel fino, dobra apertada em cima, beirada aberta embaixo
    poe(1.80,.004,.9);poe(1.795,.070,1.1);poe(1.800,.084,1.1)
    for z in(1.88,1.97,2.06,2.15,2.22):poe(z,.084-.072*((z-1.80)/.43)**.8,1.)
    for a in(.5,1.2,1.9,2.7):poe(2.232+.014*math.sin(a),-.001+.013*math.cos(a),1.)
    for z in(2.20,2.08,1.94,1.80,1.60,1.38,1.16,.95):poe(z,-.016,max(0,(z-1.9)/.3),min(1,(2.2-z)/.55))
    for f in(.7,.35):r=anel(.95,-.016);r[:,:2]*=f;r[:,2]=.93;R.append(r);M_.append(1)
    vs=np.concatenate(R);k=len(R);fs=[(i*NU+j,i*NU+(j+1)%NU,(i+1)*NU+(j+1)%NU,(i+1)*NU+j)for i in range(k-1)for j in range(NU)]
    fs.append(tuple(range(NU))[::-1]);fs.append(tuple((k-1)*NU+j for j in range(NU)));ms=np.zeros((len(vs),3));ms[:,2]=np.repeat(M_,NU)
    o=malha(vs,fs,osl(KRAFT,'kraft',quina=.03),'saco',masc=ms,vira=True);o.data.set_sharp_from_angle(angle=.95);o['peso']=1.2
def rosca_leve(s,loc,rot,A=44,B=16,corta=1.16):
    'a mesma rosquinha, com menos malha, ja no lugar; tira o que fica escondido no fundo do saco'
    a=set(C.objects);rosca(s,A,B,POLV+'\nalt*=.45;');o=(set(C.objects)-a).pop();o['peso']=1.15;mw=Matrix.Translation(V(loc))@Euler(rot).to_matrix().to_4x4()@Matrix.Translation((0,0,-.18));me=o.data;me.transform(mw)
    bm=bmesh.new();bm.from_mesh(me);bmesh.ops.delete(bm,geom=[f for f in bm.faces if max(v.co.z for v in f.verts)<corta],context='FACES');bm.to_mesh(me);bm.free()
def so_visivel(objs,n=110):
    'apaga as faces que nenhum olhar de cima alcanca: sobra textura e malha para o que aparece'
    from mathutils.bvhtree import BVHTree
    bpy.context.view_layer.update();vs=[];fs=[]
    for o in C.objects:b=len(vs);vs+=[o.matrix_world@v.co for v in o.data.vertices];fs+=[[b+i for i in p.vertices]for p in o.data.polygons]
    bv=BVHTree.FromPolygons(vs,fs);D=[V((math.sqrt(1-z*z)*math.cos(i*2.39996),math.sqrt(1-z*z)*math.sin(i*2.39996),z))for i in range(n)for z in[.12+.88*(i+.5)/n]]
    for o in objs:
        M=o.matrix_world;me=o.data;ve=set()
        for p in me.polygons:
            nn=(M.to_3x3()@p.normal).normalized();c=M@p.center+nn*.004
            if any(d.dot(nn)>.02 and bv.ray_cast(c,d)[0]is None for d in D):ve.update(p.vertices)
        bm=bmesh.new();bm.from_mesh(me);bmesh.ops.delete(bm,geom=[f for f in bm.faces if not any(v.index in ve for v in f.verts)],context='FACES');bm.to_mesh(me);bm.free()
@peca('saco_polvilho',1024,dist=1.1,ao_min=.30)
def _():
    _saco()
    # posicoes tiradas de uma queda com fisica dentro do saco: nenhuma atravessa a outra nem a parede
    for s,l,r in((3,(.158,.065,1.005),(.112,.132,.748)),(1,(-.009,.090,1.385),(.170,-.002,1.466)),(3,(-.169,.007,1.851),(.371,-.520,2.656)),(2,(.289,.005,1.900),(-.842,-.296,-1.725))):rosca_leve(s,l,r,50,18,.98)
    so_visivel([o for o in C.objects if o.get('peso')==1.15])
# ---- prato raso
@peca('prato',1024,dist=.8)
def _():
    m=osl('''float a=atan2(Q[1],Q[0]);float r=hypot(Q[0],Q[1]);float m=fbm(Q*.8,4);float cima=step(.0,Nn[2]);float pint=poco(Q*4.2+vector(3),.04,.11,.30);float mi=poco(Q*12,.08,.20,.12);
float on=.007*sn(vector(cos(a)*2.4,sin(a)*2.4,1))+.003*sn(vector(cos(a)*11,sin(a)*11,4));float pin=fbm(vector(cos(a)*3.5,sin(a)*3.5,r*30),4);
color c=mix(#FBF7EC,#EFE7D6,sm(-.35,.55,m));c=mix(c,#A88B68,(pint*.40+mi*.22));float f1=sm(.040,.030,fabs(r-1.835-on))*cima;float f2=sm(.011,.004,fabs(r-1.752-on*1.3))*cima;
color ag=mix(#4FA99B,#8FD0C2,sm(-.45,.45,pin+.3*m));c=mix(c,ag,f1*.95);c=mix(c,#6FBDB0,f2*.85*sm(-.5,-.1,pin));c=mix(c,#CDA77C,quina*.22*sm(1.85,1.95,r));
float cru=sm(.012,.004,Q[2])*sm(1.10,1.14,r);c=mix(c,#D9B48C,cru);cor=c;rug=mix(.17+.06*m+.06*pint,.8,cru);alt=.0012*sin(r*46+1.4*sn(Q*1.1))*sm(.05,.3,r)+.004*m;''','prato',quina=.04)
    g=lambda p:(p.x*(1+.004*math.sin(2*math.atan2(p.y,p.x)+1)),p.y*(1+.004*math.sin(3*math.atan2(p.y,p.x))),p.z)
    torno(enxuga(bez([(0,.030),(1.08,.030,.03),(1.13,0,.02),(1.24,0,.02),(1.29,.035,.04),(1.60,.062,.12),(1.88,.150,.10),(1.948,.192,.02),(1.946,.216,.014),(1.915,.220,.014),(1.84,.176,.10),(1.68,.112,.10),(1.585,.10,.03),(0,.10)],7),.0009,.5),m,120,def_=g,ang=1.2)
