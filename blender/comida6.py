# O dia da festa junina: bolo na forma, pipoca, quentao de uva, pamonha e fisalis; a camisa xadrez, o lenco e o barbante das bandeirinhas.
from comida5 import *
from materiais import ceramica
A80=FUNDA.replace('.70','.80');A88=FUNDA.replace('.70','.88')
# ---------------------------------------------------------------- a forma quadrada, de aba
@peca('forma_bolo',1024,dist=1.2,folga=True)
def _():
    m=osl('''float g=fbm(Q*.9+vector(6),4);float up=sm(.6,.95,fabs(Nn[2]));float ri=mix(fbm(vector(Q[0]*2,Q[1]*2,Q[2]*34),3),fbm(vector(Q[0]*1.4,Q[1]*30,1),3),up);float ma=sm(.10,.55,fbm(Q*1.2+vector(8),4));float q=max(fabs(Q[0]),fabs(Q[1]));
float den=step(q,1.90)*step(.05,Q[2]);float cr=sm(1.35,1.92,q)*sm(.42,.02,Q[2])*sm(-.20,.35,fbm(Q*3.4,4));float fu=step(Q[2],.03)*step(.8,fabs(Nn[2]));float an=linha(q-1.40,.045)*fu+linha(hypot(Q[0],Q[1])-.62,.030)*fu;
color c=mix(#A6ABAF,#C8CCCE,sm(-.4,.5,g+.3*ri));c=mix(c,#8A7F72,ma*.28);c=mix(c,#7A4A20,cr*(.35+.45*den));c=mix(c,#E9ECED,quina*.45);c=mix(c,c*.72,an*.7);
cor=c;rug=.29+.08*g+.12*ma+.05*ri+.20*cr;metal=.45*(1-.4*ma)*(1-.6*cr);alt=.0016*ri+.002*g-.014*an+.004*cr*fbm(Q*14,3);''','lata',quina=.035)
    def f(p):
        x,y,z=p.T;b=np.clip(z/.95,0,1);d2=d_rr(x,y,1.935+.035*b,1.935+.035*b,.20);d=extr(d2,z,.955,.055);d=np.maximum(d,-np.maximum(d2+.072,.080-z));aba=np.maximum(np.maximum(d_rr(x,y,2.075,2.075,.26),-(d_rr(x,y,1.93,1.93,.18))),np.abs(z-.945)-.022);per=np.hypot(d_rr(x,y,2.065,2.065,.25),z-.945)-.044;return su(su(d,aba,.02),per,.02)
    implicita(f,(-2.20,-2.20,-.05),(2.20,2.20,1.04),m,.033,9000)
# ---------------------------------------------------------------- o fogareiro de duas bocas e o botao. A serpentina e do motor
@peca('fogareiro',1024,dist=1.4,folga=True)
def _():
    m=osl(ESM+'''float top_=step(.7,Nn[2]);float lx=fabs(Q[0])-1.62;float cunha=step(-.44,lx)*step(lx,.44)*sm(.006,-.004,fabs(Q[1]+1.475)-(.012+.050*(lx+.44)/.88));float zero=sm(.050,.040,hypot(lx+.58,Q[1]+1.475));cor=mix(cor,#B8402F,cunha*top_*(1-lasca));cor=mix(cor,#5B5548,zero*top_*(1-lasca));
float mar=sm(1.75,1.42,hypot(fabs(Q[0])-1.62,Q[1]-.1))*top_;cor=mix(cor,#C9A468,mar*sm(-.05,.45,fbm(Q*3+vector(4),4))*.55);rug+=.10*mar;''','fog',quina=.07,c='#F1E8D4',r=.20,l=.55,f='#3A3D42',mf=.2,s=4)
    macio(rr(6.40,3.30,.34,8),.43,m,b=.11,b2=.05,loc=(0,0,.10),seg=6)
    es=osl('float g=fbm(Q*3,3);cor=#34322F*(1+.08*g);rug=.7;alt=.003*g;','escuro');macio(rr(5.9,2.9,.25,4),.10,es,b=.02,loc=(0,0,.045),seg=2,aneis=2)
    cr=cromo(r=.17)
    for x in(-2.75,2.75):
        for y in(-1.2,1.2):torno(bez([(0,0),(.17,0,.03),(.15,.08,.02),(0,.08)],4),es,24,loc=(x,y,0))
    pr=osl('''float r=hypot(fabs(Q[0])-1.62,Q[1]-.1);float ri=fbm(vector(r*26,atan2(Q[1]-.1,fabs(Q[0])-1.62)*1.2,2),3);float g=fbm(Q*2+vector(3),4);color c=mix(#5C5E62,#8C9196,sm(-.4,.4,ri));c=mix(c,#4A3A5A,sm(.95,.60,r)*sm(-.1,.4,g)*.30);c=mix(c,#6A4A24,sm(.75,1.15,r)*sm(-.2,.3,g)*.45);cor=c;metal=.45;rug=.30+.12*ri;alt=.0015*ri;''','prato')
    for s in(-1,1):
        L=(s*1.62,.10,0);torno(enxuga(bez([(1.455,.520),(1.440,.560,.02),(1.36,.578,.02),(1.285,.560,.03),(1.235,.540,.02),(0,.536)],5),.001,.2),pr,80,loc=L,ang=.8);torno(bez([(1.462,.515),(1.452,.566,.02),(1.36,.586,.02),(1.300,.572,.01)],5),cr,80,loc=L,ang=.9)
        torno(bez([(.205,.53),(.200,.575,.02),(.05,.590,.03),(0,.590)],5),cr,32,loc=L)
        for i in range(3):a=i/3*TAU+math.pi/2;varre([(L[0]+.20*math.cos(a),L[1]+.20*math.sin(a),.556),(L[0]+1.27*math.cos(a),L[1]+1.27*math.sin(a),.556)],.026,cr,k=8,topo=False)
@peca('botao_fogareiro',512,dist=.3,folga=True)
def _():
    v=osl(PLAS,'botao',quina=.03,c='#C63C2C',r=.28)
    def g(p):q=math.hypot(p.x,p.y);k=1+(.022*math.cos(math.atan2(p.y,p.x)*18)if q>.24 and p.z<.13 else 0);return p.x*k,p.y*k,p.z
    torno(enxuga(bez([(0,0),(.285,.0,.01),(.300,.03,.02),(.288,.125,.03),(.225,.165,.04),(0,.172)],5),.001,.05),v,108,rot=FR,def_=g,ang=.9)
    frente(rr(.150,.515,.070,5),.095,v,0,-.155,0,b=.040,seg=4,aneis=2);frente(rr(.044,.165,.020,4),.010,osl('cor=#FFF6E4;rug=.35;','risco'),0,-.246,.135,b=.004,seg=1,aneis=1)
# ---------------------------------------------------------------- a panela da pipoca, o aro da tampa e a panelinha do quentao
AGATA='''float r=hypot(Q[0],Q[1]);float den=step(r,$ri)*step(.035,Q[2]);float sal=poco(Q*13,.07,.22,.34);float sal2=poco(Q*29,.10,.26,.30);color de=mix($d,#F2EDE2,max(sal*.85,sal2*.55)*$sd);cor=mix(cor,de*(1+.04*m),den*(1-lasca));float fo=(1-den)*(1-lasca);cor=mix(cor,#F2EDE2,max(sal*.85,sal2*.5)*$sf*fo);
float bo=sm($zb-.050,$zb-.035,Q[2])*step($ri-.03,r);cor=mix(cor,mix($b,#3A3D42,lasca),bo);float fu=step(Q[2],.10)*(1-den);cor=mix(cor,#33261E,fu*sm(-.35,.30,fbm(Q*2.2+vector(3),4))*.75);rug+=.12*fu;'''
@peca('panela_pipoca',1024,dist=1.1,folga=True)
def _():
    m=osl(ESM+AGATA+'''float li=linha(Q[2]-1.000,.020)+linha(Q[2]-.925,.010);cor=mix(cor,#F6E9CC,li*fo*step(1.38,r));''','panela',quina=.05,c='#C4382A',r=.15,l=.55,f='#2A2D33',mf=.2,s=7,ri='1.408',d='#34414E',sd='.85',sf='0',zb='1.255',b='#20242A')
    torno(enxuga(bez([(0,0),(1.23,0,.03),(1.415,.105,.12),(1.440,1.19,.02),(1.500,1.232,.02),(1.503,1.262,.014),(1.450,1.282,.016),(1.392,1.245,.03),(1.362,.190,.12),(1.21,.07,.10),(0,.07)],7),.0014,.22),m,96,ang=1.1)
    a=osl(ESM,'alca',quina=.03,c='#C4382A',r=.15,l=.5,f='#2A2D33',mf=.2,s=3)
    for s in(-1,1):
        varre(curva([(s*1.40,-.33,.945),(s*1.56,-.335,.965),(s*1.80,-.25,.990),(s*1.875,0,1.0),(s*1.80,.25,.990),(s*1.56,.335,.965),(s*1.40,.33,.945)],7),.064,a,k=14)
        for y in(-.33,.33):add(ball(lambda p:V((p.x*.05,p.y*.12,p.z*.10)),14,10),'chapa',a,(s*1.435,y,.945),(0,0,s*(-.23 if y<0 else .23)*1.0))
@peca('panela_tampa',512,dist=.6,folga=True)
def _():
    cr=cromo(r=.15);torno(enxuga(bez([(1.385,.030),(1.395,-.004,.012),(1.500,-.004,.02),(1.522,.055,.02),(1.475,.104,.02),(1.405,.092,.02),(1.385,.030)],5),.001,.2),cr,96,ang=.9)
    torno(enxuga(bez([(0,.455),(.175,.462,.01),(.190,.492,.012),(.150,.525,.02),(.080,.545,.02),(.080,.60)],5)),cr,40)
    torno(enxuga(bez([(0,.575),(.105,.580,.02),(.120,.640,.05),(.225,.715,.05),(.246,.800,.07),(.190,.905,.08),(.06,.945,.05),(0,.947)],6)),osl(PLAS,'puxador',quina=.02,c='#2B2623',r=.30),48)
@peca('panelinha',1024,dist=.9,folga=True)
def _():
    m=osl(ESM+AGATA,'panelinha',quina=.05,c='#2C5A98',r=.15,l=.6,f='#23272E',mf=.2,s=11,ri='.992',d='#F1E9D8',sd='0',sf='.75',zb='1.115',b='#1E2C46')
    torno(enxuga(bez([(0,0),(.86,0,.03),(1.0,.10,.10),(1.020,1.045,.02),(1.075,1.090,.02),(1.078,1.120,.014),(1.030,1.142,.014),(.978,1.105,.03),(.952,.170,.11),(.83,.06,.09),(0,.06)],7),.0014,.2),m,88,ang=1.1)
    h=osl(ESM,'cabo',quina=.03,c='#2C5A98',r=.15,l=.6,f='#23272E',mf=.2,s=2);P=curva([(-.95,.30,.90),(-1.16,.365,.945),(-1.60,.505,1.03),(-2.04,.64,1.10)],8);varre(P,lambda t:.080+.030*math.sin(math.pi*min(1.,t*.95)),h,k=18,seco=lambda a,t:(math.cos(a)*1.30,math.sin(a)*.70))
    add(ball(lambda p:V((p.x*.045,p.y*.16,p.z*.125)),16,10),'chapa',h,(-.992,.310,.905),(0,0,-.30));cr=cromo(r=.2);c=V((-2.115,.665,1.115));d=V((-.43,.14,0)).normalized()
    varre([c+d*(.085*math.cos(i/20*TAU))+V((0,0,.085*math.sin(i/20*TAU)))for i in range(20)],.020,cr,k=8,fecha=True)
# ---- a concha: a bacia na origem, o cabo para cima e para tras
@peca('concha',512,dist=.6,folga=True)
def _():
    cr=osl(ACO+'float a_=atan2(Q[1],Q[0]);float r_=hypot(Q[0],Q[1]);float g2=fbm(vector(r_*24,a_*1.4,Q[2]*24),3);cor=ac*(1+.05*g2);cor=mix(cor,#7A2A4A,sm(.16,.0,r_)*step(.02,Q[2])*.18);metal=.52;rug=.19+.06*g2;alt=.0010*g2;','aco')
    torno(enxuga(bez([(0,-.02),(.19,-.005,.10),(.330,.135,.10),(.366,.288,.01),(.362,.306,.006),(.346,.308,.006),(.314,.168,.09),(.185,.030,.09),(0,.012)],6),.0009,.08),cr,48,ang=1.1)
    varre(curva([(0,.325,.215),(0,.352,.300),(0,.405,.450),(0,.475,.700),(0,.515,.940)],7),lambda t:.060-.012*math.sin(math.pi*t),cr,k=14,seco=lambda a,t:(math.cos(a)*1.25,math.sin(a)*.45),cima=(0,1,0))
    varre(curva([(0,.500,.840),(0,.560,1.22),(0,.660,1.86),(0,.785,2.66)],8),lambda t:.066+.034*math.sin(math.pi*min(1.,t*.92+.08))**1.0,madeira('#A9683A','#6E3C1E',e='Q[2],Q[0],Q[1]',s=6,quina=.02),k=20,seco=lambda a,t:(math.cos(a)*1.12,math.sin(a)*.82),cima=(0,1,0))
    for z,y in((1.02,.528),(1.24,.563)):add(ball(lambda p:V((p.x*.030,p.y*.020,p.z*.030)),10,6),'rebite',cr,(0,y-.062,z))
    varre(curva([(0,.775,2.64),(0,.800,2.80),(0,.860,2.835),(0,.905,2.76),(0,.880,2.69)],6),.024,cr,k=8)
# ---- o copinho do milho: esmaltado, com bandeirinhas pintadas em volta
@peca('copinho_milho',512,dist=.5,folga=True)
def _():
    m=osl(ESM+'''float r=hypot(Q[0],Q[1]);float a=atan2(Q[1],Q[0]);float fo=step(.455+.17*Q[2],r)*(1-lasca);float bo=sm(.835,.845,Q[2]);cor=mix(cor,mix(#2F6C86,#23272E,lasca),bo);
float s=a/6.2831853*12;float id=floor(s);float fx=(s-id-.5)*2;float zt=.655-.030*(1-fx*fx);cor=mix(cor,#6B5A44,linha(Q[2]-zt,.010)*fo);float fy=(zt-Q[2])/.225;float fl=step(0,fy)*step(fabs(fx),.62)*step(fy,1-.32*(1-fabs(fx)/.62));float k=id-5*floor(id/5);color fc=k<.5?#D23F2C:k<1.5?#F0AE2A:k<2.5?#2F6FA8:k<3.5?#4F9A4A:#E77FA0;cor=mix(cor,fc,fl*fo);alt+=.0025*fl*fo;
cor=mix(cor,#D23F2C,linha(Q[2]-.150,.014)*fo);''','copo',quina=.03,c='#F5EDDA',r=.18,l=.7,f='#2A2D33',mf=.2,s=5)
    torno(enxuga(bez([(0,.02),(.38,.02,.02),(.40,0,.01),(.435,0,.02),(.470,.05,.03),(.600,.835,.02),(.632,.850,.014),(.634,.872,.010),(.606,.882,.010),(.568,.850,.02),(.470,.130,.06),(.42,.085,.04),(0,.08)],5),.0011,.14),m,72,ang=1.1)
# ---------------------------------------------------------------- a pipoca: tres flores, e o grao que nao abriu
def flor(k):
    g=np.random.default_rng([4,17,29][k]);C_=[];R_=[]
    for i in range([5,6,5][k]):
        a=i*2.39996+k*1.3;e=[.10,.75,.28,1.25,.0,.9][i]+g.uniform(-.12,.12);d=np.array([math.cos(a)*math.cos(e),math.sin(a)*math.cos(e),math.sin(e)]);r=g.uniform(.074,.112);c=d*g.uniform(.072,.104)*[1.15,1.,1.05][k];C_.append(c);R_.append((r,r*g.uniform(.82,1.),r*g.uniform(.74,.95)))
        for _ in range(g.integers(1,3)):q=d*.8+g.normal(size=3)*.8;q/=np.linalg.norm(q);C_.append(c+q*r*.70);R_.append((r*g.uniform(.50,.74),)*3)
    lo_=min(c[2]-(r[2]) for c,r in zip(C_,R_));C_=[(c[0],c[1],c[2]-lo_-.135)for c in C_];CA=np.array([0,0,-.088])
    def f(p):q=p+.012*np.stack([ondas(p,13,2,k+3),ondas(p,13,2,k+8),ondas(p,13,2,k+13)],1);return su(bolas(q,C_,R_,.010)[0]+.0045*ondas(p,33,2,k),elips(p,CA,(.066,.058,.050)),.010)
    def masc(v,n):
        q=v+.012*np.stack([ondas(v,13,2,k+3),ondas(v,13,2,k+8),ondas(v,13,2,k+13)],1);D=np.stack([elips(q,c,r)for c,r in zip(C_,R_)],1);D.sort(1);return np.stack([np.clip((D[:,1]-D[:,0])/.030,0,1),np.clip(1-np.linalg.norm((v-CA)/np.array([1,1,.9]),axis=1)/.112,0,1),v[:,2]*0],1)
    m=osl('''float g=fbm(Q*11+vector($s),3);color c=mix(#F3DC9C,#FFFBF0,sm(.0,.42,M[0]+.20*g));c=mix(c,#FBEBBE,sm(.16,.5,fbm(Q*6+vector(3+$s),3))*.50);float h=sm(.12,.42,M[1]+.12*g);c=mix(c,#D9932E,h);c=mix(c,#8A4A16,sm(.45,.85,M[1])*.8);cor=c;rug=.82-.42*h;alt=.0040*g*(1-h)+.003*fbm(Q*34,2);'''+FUNDA.replace('.70','.94'),'flor',s=k*5+1)
    implicita(f,(-.32,-.32,-.30),(.32,.32,.34),m,.0145,760,masc=masc)
for k in range(3):peca('pipoca%d'%k,256,dist=.16,folga=True)(lambda k=k:flor(k))
@peca('pirua',128,dist=.10,folga=True)
def _():
    m=osl('float g=fbm(Q*26+vector(2),3);color c=mix(#C97F1C,#F0B23C,sm(-.4,.5,g+4*Q[0]));c=mix(c,#F6E3B4,sm(-.026,-.050,Q[0]+.01*g));c=mix(c,#8A4C14,sm(.15,.5,-g)*.5);cor=c;rug=.26;alt=.001*g;'+A88,'grao')
    f=lambda p:(lambda k:elips(np.stack([p[:,0],p[:,1]/k,p[:,2]],1),(0,0,.040),(.060,.052,.038)))(1-.45*np.clip(-p[:,0]/.06,0,1)**1.3)*.8
    implicita(f,(-.08,-.08,-.02),(.08,.08,.10),m,.011,130)
# ---------------------------------------------------------------- o saquinho listrado: aberto, de borda picotada; e o que volta dele
LISTRA='''float lado=fabs(Nn[0])>.72?Q[1]:Q[0];float ls=(lado+.85)/.34;float lk=floor(ls);float lf=min(ls-lk,1-(ls-lk));float ver=step(lk-2*floor(lk/2),.5);'''
@peca('saco_pipoca',1024,dist=.8,folga=True)
def _():
    m=osl(LISTRA+'''float g=fbm(Q*2.4,4);float pa=fbm(Q*24,3);float den=M[0];float vi=pow(1-fabs(fbm(vector(Q[0]*2.2,Q[1]*2.2,Q[2]*2.8)+vector(6),3)),9);color a=mix(#C93526,#DA4A36,sm(-.4,.4,g));color b=mix(#F7EBD0,#FFF8E6,sm(-.4,.4,g));color c=mix(b,a,ver);
float fx=lado,fz=Q[2]-.47;float ro=hypot(fx,fz);float me=sm(.300,.290,ro);c=mix(c,#FFF8E6,me);c=mix(c,#C93526,linha(ro-.262,.014)*me);float pi_=9;pi_=min(pi_,hypot(fx,fz-.085)-.082);pi_=min(pi_,hypot(fx+.088,fz-.025)-.078);pi_=min(pi_,hypot(fx-.090,fz-.020)-.076);pi_=min(pi_,hypot(fx+.045,fz+.062)-.074);pi_=min(pi_,hypot(fx-.050,fz+.066)-.070);c=mix(c,#F6D98A,sm(.004,-.004,pi_));c=mix(c,#FFF3CF,sm(-.020,-.045,pi_));c=mix(c,#9A5A22,linha(pi_,.010));c=mix(c,#C07A2A,sm(.036,.028,hypot(fx,(fz+.004)*1.1)));
color d=mix(#EBDDBE,#F8EED6,sm(-.4,.4,g));d=mix(d,mix(d,#D8654F,.22),ver);d=mix(d,#D8B878,sm(.45,.05,Q[2])*sm(-.1,.4,fbm(Q*4,3))*.55);c=mix(c,d,den);c=mix(c,c*.86,vi*.55);cor=c*(1+.03*pa);rug=.74+.06*pa;alt=.003*pa+.010*vi+.004*g;''','saco')
    pts=rr(1.70,1.70,.055,5);n=len(pts);P_=[V(p)for p in pts];pe=[0]
    for i in range(n):pe.append(pe[-1]+(P_[(i+1)%n]-P_[i]).length)
    NN=208;L_=[]
    for i in range(NN):
        s=i/NN*pe[-1];k=int(np.searchsorted(pe,s,side='right')-1);t=(s-pe[k])/(pe[k+1]-pe[k]);a,b=P_[k%n],P_[(k+1)%n];d=(b-a).normalized();L_.append((a.lerp(b,t),V((d.y,-d.x)),i))
    R_=[];MA_=[]
    def onda(q,z):p3=np.array([[q.x*1.0,q.y*1.0,z]],'f4');return float(.030*ondas(p3,2.4,2,5)[0]*min(1,z*2)+.012*ondas(p3,6.5,2,9)[0]*min(1,z*3))
    def anel(z,rec,den,dente=0.):
        R_.append([(*(q-w*(rec-onda(q,z))),z+dente*(1 if i%4==2 else -1 if i%4==0 else 0))for q,w,i in L_]);MA_.append([(den,z,0)for _ in L_])
    for z,r in((0,.03),(.012,.006),(.05,0),(.20,0),(.36,0),(.52,0),(.68,0),(.82,0)):anel(z,r,0)
    anel(.935,0,0,.026);anel(.935,.016,1,.026)
    for z in(.82,.68,.52,.36,.20,.05):anel(z,.018,1)
    anel(.020,.030,1);aneis(R_,MA_,m,'saco',ang=.7)
@peca('saco_amassado',1024,dist=.5,folga=True)
def _(): # o mesmo saquinho, achatado e torcido por uma mao pequena
    m=osl('''float g=fbm(Q*2.4,4);float pa=fbm(Q*24,3);float den=M[2];float vi=pow(1-fabs(fbm(Q*2.7+vector(6),3)),8);float vi2=pow(1-fabs(fbm(Q*6+vector(1),3)),9);float an_=atan2(Q[2]-.268,Q[1])+1.3*max(0,Q[0]-.1)*-2.0;float ls=an_/6.2831853*10+.22*sn(Q*2.3);float lk=floor(ls);float ver=step(lk-2*floor(lk/2),.5);color c=mix(mix(#F2E6CA,#FFF8E6,sm(-.4,.4,g)),mix(#C93526,#DA4A36,sm(-.4,.4,g)),ver);
color d=mix(#EBDDBE,#F8EED6,sm(-.4,.4,g));d=mix(d,mix(d,#D8654F,.25),ver);d=mix(d,#D8B878,sm(-.1,.4,fbm(Q*4,3))*.5);c=mix(c,d,den);c=mix(c,#D9A85A,sm(.15,.5,fbm(Q*2.6+vector(9),3))*.30);c=mix(c,c*.82,vi*.6);cor=c*(1+.03*pa);rug=.76;alt=.014*vi+.007*vi2+.003*pa;''','amassado')
    # deitado: corpo vazio e facetado, o pescoco torcido e a boca de borda picotada
    g=np.random.default_rng(8);N_=26;P=[(-.70,.04,.03),(-.675,.24,.13),(-.60,.40,.215),(-.45,.485,.270),(-.27,.510,.290),(-.09,.480,.285),(.08,.400,.250),(.22,.290,.190),(.335,.175,.130),(.425,.125,.105),(.500,.150,.125),(.585,.225,.185),(.670,.300,.245),(.730,.330,.270)];R_=[];MA_=[]
    ru=g.normal(size=(len(P),N_,3))
    for i in range(len(P)):ru[i]=(ru[i]+.5*np.roll(ru[i],1,0)+.5*np.roll(ru[i],-1,0))/1.25
    def anel(i,rec,den,dente=0.):
        x,w,h=P[i];A=[];B=[];am=min(1,w/.30)*(.052 if x<.30 else .030);gi=.0 if x<.1 else (x-.1)*2.6
        for k in range(N_):
            a=k/N_*TAU;do=1+(.13*math.cos(a*7+i*.3)if x>.28 else .045*math.cos(a*5+i*.9));c,q=math.cos(a+gi),math.sin(a+gi);r=ru[i,k];zc=.268-.05*max(0,.42-x)*0+(.03 if x>.5 else 0)
            y=(w*do-rec)*c+am*r[1];z=max(.004+rec*.5,zc+(h*do-rec)*q+am*.8*r[2]);A.append((x+am*r[0]+(dente if k%2 else -dente)+.10*q*max(0,x-.3),y,z));B.append((math.sin(a)*.85 if abs(math.sin(a))>abs(math.cos(a))*.2 else math.cos(a)*.85,x,den))
        R_.append(A);MA_.append(B)
    for i in range(len(P)-1):anel(i,0,0)
    anel(len(P)-1,0,0,.030);anel(len(P)-1,.014,1,.030)
    for i in range(len(P)-2,8,-1):anel(i,.016,1)
    MA_=[[(((k/N_*8.0)%1.0),b[1],b[2])for k,b in enumerate(B)]for B in MA_]
    aneis(R_,MA_,m,'amassado',ang=.16)
# ---------------------------------------------------------------- pamonha: palha de milho em camadas, amarrada em dois lugares; e a palha que sobra
PALHA_='''float t=M[2];float vv=M[1];float g=fbm(Q*2.0+vector($s),4);float ve=pow(.5+.5*cos(vv*$n+1.6*sn(vector(Q[0]*1.1,vv*3,$s))),2);float fi=fbm(vector(Q[0]*1.4,vv*22,$s),3);
color c=mix(#CBBF68,#EDE3A6,sm(-.45,.45,g+.35*fi));c=mix(c,#F8F0C6,ve*.35);c=mix(c,#8FA04A,sm(-.05,.55,fbm(vector(Q[0]*.9,vv*2,4+$s),3)+$v)*.75);c=mix(c,#A67A34,t*.80);cor=c;rug=.62+.08*fi;alt=.009*ve+.005*fi+.003*g;'''
def pam(p):
    'corpo da pamonha: devolve distancia, angulo e o quanto e ponta'
    x,y,z=p.T;t=np.abs(x);k=np.clip((t-.66)/.26,0,1);k=k*k*(3-2*k);a_=np.clip((t-.92)/.24,0,1);w=.485*(1-.06*(x/.8)**2)*(1-k)+.185*k+.150*a_;h=.350*(1-.05*(x/.8)**2)*(1-k)+.125*k+.055*a_;zc=.372*(1-k)+.330*k+.050*a_
    a=np.arctan2(y/w,(z-zc)/h);r=(np.abs(y/w)**2.3+np.abs((z-zc)/h)**2.3+1e-9)**(1/2.3);return (r-1)*np.minimum(w,h)*.84,a,a_,w,h,zc
@peca('pamonha',1024,dist=.6,folga=True)
def _():
    def f(p):
        d,a,a_,w,h,zc=pam(p);s=(a/TAU*5+.10*np.sin(p[:,0]*2.1)+p[:,0]*.10)%1;d=d-.030*(s-.5)*(1-.4*a_)+.008*ondas(p,4.,2,3)+.040*a_*np.cos(a*6+1)*.8;return si(np.maximum(d,np.abs(p[:,0])-1.135-.045*np.sin(a*4+np.sign(p[:,0]))),-p[:,2],.02)
    def masc(v,n):d,a,a_,*_r=pam(v);s=(a/TAU*5+.10*np.sin(v[:,0]*2.1)+v[:,0]*.10)%1;return np.stack([v[:,0]*0,s*1.6+np.floor(a/TAU*5+.10*np.sin(v[:,0]*2.1)+v[:,0]*.10)*2.3,np.clip(a_*.9+np.clip(1-s/.07,0,1)*.35,0,1)],1)
    implicita(f,(-1.24,-.62,-.04),(1.24,.62,.86),osl(PALHA_+A88,'palha',s=3,n=34,v='-.12'),.029,6200,masc=masc)
    am=osl('float g=fbm(vector(Q[0]*8,Q[1]*8,Q[2]*8),3);float fi=.5+.5*sin(Q[0]*150);cor=mix(#9C8238,#C9B262,sm(-.4,.4,g))*(.86+.14*fi);rug=.75;alt=.006*g+.003*fi;'+A88,'tira')
    for s in(-1,1):
        x0=s*.33;P=[]
        for i in range(44):
            a=i/44*TAU;_d,_a,_b,w,h,zc=pam(np.array([[x0,0,.37]],'f4'));w,h,zc=float(w[0]),float(h[0]),float(zc[0]);c,q=math.cos(a),math.sin(a);e=2/2.3;P.append((x0+.025*math.sin(a*2+s),(w+.010)*math.copysign(abs(c)**e,c),max(.030,zc+(h+.012)*math.copysign(abs(q)**e,q))))
        varre(P,.036,am,k=8,fecha=True,seco=lambda a,t:(math.cos(a)*.62,math.sin(a)*1.9),cima=(1,0,0));z=.372+.350+.030
        add(ball(lambda p:V((p.x*.075,p.y*.095,p.z*.055)),14,10),'no',am,(x0,-.03,z))
        for q,l,h_ in((-.9,.30,.05),(2.3,.26,.07),(.8,.17,.10)):d=V((math.cos(q),math.sin(q),0));varre(curva([V((x0,-.03,z)),V((x0,-.03,z+h_))+d*l*.5,V((x0,-.03,z-.02))+d*l],6),lambda t:.044*(1-.55*t),am,k=8,seco=lambda a,t:(math.cos(a)*1.5,math.sin(a)*.40))
@peca('palha_da_pamonha',1024,dist=.6,folga=True)
def _():
    for i,(P,L,s,v)in enumerate(([[(-1.02,.06,.10),(-.5,.02,.035),(.1,-.02,.030),(.62,.02,.075),(1.02,.10,.22)],.30,3,'.10'],[[(-.92,-.22,.24),(-.45,-.14,.085),(.05,-.05,.060),(.55,.10,.10),(.90,.26,.20)],.27,7,'-.25'],[[(-.70,.30,.26),(-.28,.17,.10),(.12,.02,.085),(.48,-.16,.13),(.74,-.36,.28)],.24,11,'-.05'],[[(-.98,-.04,.36),(-.66,-.02,.20),(-.30,.0,.115),(.08,.02,.105)],.20,15,'.25'])):
        m=osl(PALHA_.replace('float t=M[2];','float t=sm(.80,1.0,M[0])*.9+sm(.12,.0,M[0])*.5;').replace('Q[0]*1.1','M[0]*2.2').replace('Q[0]*1.4','M[0]*3').replace('Q[0]*.9','M[0]*2')+A88,'palha',s=s,n=26,v=v);folha(curva(P,9),lambda t,L=L:L*(.55+.45*math.sin(math.pi*min(1,t*.9+.12)))*(1 if t<.86 else max(.25,1-(t-.86)*4.2)),(0,.05,1),m,vinco=.30,esp=.012,nu=5,onda=.10,f=6.+i)
    g=np.random.default_rng(3);mi=osl('float g=fbm(Q*14,3);cor=mix(#EBC84E,#FBE79A,sm(-.4,.4,g));rug=.45;alt=.004*g;'+A88,'migalha')
    for i in range(9):x=g.uniform(-.45,.5);y=g.uniform(-.12,.12);r=g.uniform(.022,.048);add(ball(lambda p,r=r:V((p.x*r,p.y*r*.9,p.z*r*.8)),8,6),'m',mi,(x,y,.115+abs(x)*.05),(g.uniform(0,3),0,g.uniform(0,3)))
# ---------------------------------------------------------------- fisalis: a lanterninha fechada, aberta, e a casquinha vazia
FS=np.array([0,.205,.625],'f4');FT=np.array([0,-.445,.030],'f4');FA_=(FT-FS)/np.linalg.norm(FT-FS);FL=float(np.linalg.norm(FT-FS));FE=np.array([1,0,0],'f4');FU=np.cross(FA_,FE)
def lant(p):
    q=p-FS;t=q@FA_/FL;x=q@FE;y=q@FU;a=np.arctan2(y,x);R=interp([0,.05,.16,.36,.56,.76,.91,1.02],[.035,.165,.325,.405,.392,.262,.110,.012],np.clip(t,0,1.02)).astype('f4');k=1+.060*np.cos(5*a)+.018*np.cos(10*a);return np.hypot(x,y),R*k,t,a
PAPEL='''float g=fbm(Q*4+vector($s),4);float ve=pow(1-fabs(fbm(vector(ca*3.2,sa*3.2,tt*5.5)+vector($s),3)),16);float ve2=pow(1-fabs(fbm(vector(ca*8,sa*8,tt*13)+vector(4),3)),14);color c=mix(#D89C3E,#F3CE7E,sm(-.45,.45,g));c=mix(c,#FBE3A8,sm(.1,.5,g)*.35);c=mix(c,#9C6526,ne*.72);c=mix(c,#B57C32,max(ve*.62,ve2*.38));'''
@peca('fisalis',512,dist=.4,folga=True)
def _():
    def f(p):r,R,t,a=lant(p);d=(r-R)*.82;d=np.maximum(d,np.maximum(-t,t-1.02)*FL)+.007*ondas(p,7,2,3);return si(d,-p[:,2],.05)
    masc=lambda v,n:(lambda q:np.stack([np.cos(q[3]),np.sin(q[3]),q[2]],1))(lant(v))
    m=osl('float ca=M[0],sa=M[1],tt=M[2];float an=atan2(sa,ca);float ne=pow(.5+.5*cos(an*10),14);'+PAPEL+'c=mix(c,#EE8418,sm(.20,.50,tt)*sm(1.0,.72,tt)*(.34+.30*g)*(1-ne));c=mix(c,#8E9A48,sm(.16,.02,tt+.05*g)*.55);cor=c;rug=.62+.08*g;alt=.012*ne+.005*ve+.003*ve2+.003*g;'+A88,'lanterna',s=2)
    implicita(f,(-.52,-.56,-.04),(.52,.42,.74),m,.021,2600,masc=masc)
    varre(curva([tuple(FS+FA_*.02),(0,.245,.690),(.015,.262,.765),(.05,.255,.815)],6),lambda t:.032-.006*t,osl('float g=fbm(Q*9,3);cor=mix(#7E7A34,#B09A54,sm(-.4,.4,g));rug=.8;alt=.003*g;','cabinho'),k=8)
def petalas(P,esc,s,fecha=0.):
    for i in range(5):
        a=i/5*TAU+.31+.10*math.sin(i*2.3);c,q=math.cos(a),math.sin(a);j=1+.09*math.sin(i*3.1+1);C_=curva([(r*c*j,r*q*j,z*(1+.12*math.sin(i*1.7)))for r,z in P],7)
        m=osl('float ca=M[1]*.9,sa=$s*.37,tt=M[0];float ne=pow(1-fabs(M[1]),0)*exp(-pow(M[1]/.10,2))+exp(-pow((fabs(M[1])-.62)/.07,2))*.6;'.replace('pow(1-fabs(M[1]),0)*','')+PAPEL+'c=mix(c,#EE9A34,sm(.55,.10,tt)*.35);cor=c;rug=.66+.08*g;alt=.012*ne+.005*ve+.003*ve2;'+A88,'petala',s=s+i*2)
        folha(C_,lambda t:esc*max(.03,math.sin(math.pi*min(1.,t*.80+.16)))**.9*(1 if t<.7 else 1-(t-.7)*2.6),(-c,-q,.001)if False else(0,0,1),m,vinco=.34,esp=.008,nu=4,onda=.12,f=7+i)
@peca('fisalis_aberta',512,dist=.4,folga=True)
def _():
    petalas([(.03,.045),(.20,.030),(.37,.085),(.475,.225),(.520,.390)],.205,3)
    b=osl('''float g=fbm(Q*5+vector(2),3);float an=atan2(Q[0],Q[1]);float me=pow(.5+.5*cos(an*10+.6*sn(Q*4)),3);color c=mix(#EE8A12,#FFB836,sm(-.4,.5,g+.8*(Q[2]-.34)));c=mix(c,#FFCF62,me*.22);c=mix(c,#D96A0C,sm(.20,.06,Q[2])*.5);float cr=sm(.075,.04,hypot(Q[0],Q[1]+.0))*step(.5,Q[2]);c=mix(c,#A9641A,cr*.6);cor=c;rug=.13+.04*g;alt=.002*me;'''+A80,'baga')
    add(ball(lambda p:V((p.x*.272,p.y*.272,p.z*.262)),32,22),'baga',b,(0,0,.318));varre([(0,0,-.0),(0,0,.09)],.05,osl('cor=#9C8238;rug=.8;','pe'),k=8,topo=False)
@peca('casquinha_da_fisalis',512,dist=.35,folga=True)
def _():
    petalas([(.03,.040),(.17,.020),(.32,.070),(.375,.190),(.300,.300)],.175,21);varre(curva([(0,.02,.05),(-.06,.10,.035),(-.16,.24,.035),(-.20,.36,.05)],5),lambda t:.026-.006*t,osl('float g=fbm(Q*9,3);cor=mix(#7E7A34,#B09A54,sm(-.4,.4,g));rug=.8;','cabinho'),k=8)
# ---------------------------------------------------------------- o cheiro do quentao: a rodela espetada de cravos e a canela em pau
@peca('laranja_rodela',512,dist=.35,folga=True)
def _():
    m=osl('''float r=hypot(Q[0],Q[1]);float a=atan2(Q[1],Q[0]);float s=a/6.2831853*10+.06*sn(vector(cos(a)*2,sin(a)*2,1));float df=fabs(s-floor(s+.5))/10*6.2831853*r;float g=fbm(Q*4+vector(3),4);float up=sm(.5,.8,fabs(Nn[2]));
float ga=max(sm(.024,.010,df),max(sm(.060,.040,r),sm(.440,.462,r)));float d1,d2,id;cel(vector(r*7,s*2.4,floor(s)*3.1),.9,d1,d2,id);float ves=sm(.10,.55,d1);float fi=fbm(vector(r*3.2,s*13,floor(s)),3);
color p=mix(#F07C0C,#FFAE34,sm(-.45,.45,g+.6*fi));p=mix(p,#FFD27A,sm(.30,.05,d1)*.45);p=mix(p,#D9650A,ves*.30);color b=mix(#FFE9BE,#F9D28C,sm(-.4,.4,g));color c=mix(p,b,ga);float pp=poco(Q*17,.06,.20,.60);color k=mix(#E87A0E,#FB9A22,sm(-.4,.4,g));k=mix(k,#C65E08,pp*.5);float ca=max(1-up,sm(.508,.520,r));c=mix(c,k,ca);
cor=c;rug=mix(mix(.17,.46,ga),.36,ca);alt=mix(.012*ga-.006*ves*(1-ga)+.005*fi*(1-ga),-.006*pp,ca);'''+A80,'rodela')
    implicita(lambda p:extr(np.hypot(p[:,0],p[:,1])*(1+.012*np.cos(np.arctan2(p[:,1],p[:,0])*3+1))-.555,p[:,2],.150,.050)+.004*ondas(p,6,2,3),(-.62,-.62,-.04),(.62,.62,.20),m,.021,2600)
    cv=osl('float g=fbm(Q*30,3);cor=mix(#2E1A0E,#6B4022,sm(-.4,.5,g));rug=.75;alt=.004*g;','cravo')
    for i in range(5):
        a=i/5*TAU;x,y=.30*math.cos(a),.30*math.sin(a);torno(bez([(0,.10),(.022,.10),(.026,.185,.01),(.044,.212,.01),(.030,.222,.01),(0,.224)],3),cv,10,loc=(x,y,0));add(ball(lambda p:V((p.x*.038,p.y*.038,p.z*.036)),10,8),'b',cv,(x,y,.250))
        for k in range(4):q=k/4*TAU+.4+i;add(ball(lambda p:V((p.x*.030,p.y*.015,p.z*.011)),6,5),'p',cv,(x+.042*math.cos(q),y+.042*math.sin(q),.226),(0,-.5,q))
def rolo(R,x0,x1,oy,oz,m,sem,gira=0.):
    'casca enrolada dos dois lados, como sai da arvore'
    g=np.random.default_rng(sem);c_=[];F0=math.radians(142);r2=.38*R
    def pt(f):
        s=1 if f>=0 else -1;f=abs(f)
        if f<=F0:return s*R*math.sin(f),-R*math.cos(f),s*math.sin(f),-math.cos(f)
        cx,cz=(R-r2)*math.sin(F0),-(R-r2)*math.cos(F0);return s*(cx+r2*math.sin(f)),cz-r2*math.cos(f),s*math.sin(f),-math.cos(f)
    F=np.concatenate([-np.linspace(F0+math.radians(265),F0,17)[:-1],np.linspace(-F0,F0,29),np.linspace(F0,F0+math.radians(265),17)[1:]]);nf=len(F);e=.17*R;vs=[];fs=[];ma=[];NX=8
    for i in range(NX):
        t=i/(NX-1);x=x0+(x1-x0)*t;k=1+.05*math.sin(t*5+sem);dy=.012*math.sin(t*4+sem)
        for lado in(1,0):
            for j,f in enumerate(F):px,pz,nx,nz=pt(f);w=(1.0 if lado else 1.0);px,pz=(px+nx*(0 if lado else -e))*k,(pz+nz*(0 if lado else -e))*k;c,s=math.cos(gira+.15*t),math.sin(gira+.15*t);fx=(.03*math.sin(f*2.2+sem)+.012*math.sin(f*5))*(1 if i==NX-1 else -1 if i==0 else 0);vs.append((x+fx,oy+dy+px*c-pz*s,oz+px*s+pz*c));ma.append((lado,f/3,t))
    q=2*nf
    for i in range(NX-1):
        for j in range(nf-1):a=i*q+j;b=a+q;fs+=[(a,a+1,b+1,b),(a+nf+1,a+nf,b+nf,b+nf+1)]
        for j in(0,nf-1):a=i*q+j;b=a+q;fs.append((a,b,b+nf,a+nf)if j==0 else(b,a,a+nf,b+nf))
    for i in(0,NX-1):
        for j in range(nf-1):a=i*q+j;fs.append((a+1,a,a+nf,a+nf+1)if i==0 else(a,a+1,a+nf+1,a+nf))
    o=malha(vs,fs,m,'rolo',masc=ma,vira=True);o.data.set_sharp_from_angle(angle=.9)
@peca('canela',512,dist=.3,folga=True)
def _():
    m=osl('''float g=fbm(Q*4+vector(3),4);float fi=fbm(vector(Q[0]*1.8,Q[1]*34,Q[2]*34),3);float de=1-M[0];color c=mix(#7E4220,#B9713A,sm(-.45,.45,g+.6*fi));c=mix(c,#D39A62,sm(.15,.5,fi)*.45);c=mix(c,#5A2C14,sm(.15,.5,-fi)*.5);c=mix(c,mix(#8A4A26,#A8622F,sm(-.4,.4,fi)),de*.7);cor=c;rug=.78;alt=.006*fi+.004*g;'''+A88,'canela')
    rolo(.098,-.62,.60,.065,.100,m,1,.25);rolo(.085,-.57,.63,-.112,.088,m,5,-.45)
# ---------------------------------------------------------------- as roupas da festa, no cabideiro
@peca('camisa_xadrez',1024,dist=.7,folga=True)
def _():
    def corpo(p):
        x,y,z=p.T;ax=np.abs(x);t=np.clip((-z-.40)/3.35,0,1);w=.91+.17*t+.02*np.sin(z*3);om=np.clip((ax-.26)/.92,0,1);topo=-.36-.44*om**1.15;e=.165+.05*t;fo=.055*np.sin(x*5.2+.8+.5*np.sin(z*1.1))*np.clip((-z-1.1)/1.6,0,1)+.020*np.sin(x*11+z*2);bar=-3.74+.10*np.cos(x*2.6)+.03*np.sin(x*7)
        d=np.maximum(ax-w,np.maximum(z-topo,bar-z));yy=np.abs(y+.05+fo)-e*np.sqrt(np.clip(1-(ax/(w+.06))**4,.05,1));return si(d,yy,.11)*.8
    def manga(p,s):q=p*np.array([s,1.45,1],'f4');return capsula(q,(.96,-.08,-1.02),(1.49,-.05,-2.68),.275,.205)*.72
    def f(p):
        d=corpo(p);x,y,z=p.T
        for s in(-1,1):m_=ss(np.maximum(manga(p,s),(-2.62-z+.33*(s*x-1.47))*.95),capsula(p*np.array([s,1.45,1],'f4'),(1.44,-.05,-2.50),(1.56,-.05,-2.95),.118)*.7,.03);d=su(d,m_+.014*ondas(p,5.5,2,3),.05)
        d=su(d,np.maximum(np.abs(x)-.085,np.maximum(np.abs(y+.05+.20+.055*np.sin(x*5.2+.8+.5*np.sin(z*1.1))*np.clip((-z-1.1)/1.6,0,1))-.045,np.maximum(z+.60,-3.62-z))),.02) # a vista dos botoes
        d=su(d,np.hypot(np.hypot(x,(y-.02)*1.5)*1.0-.26,z+.36)-.075,.04);d=su(d,np.maximum(np.abs(x-.50)-.225,np.maximum(np.abs(z+1.42)-.255,np.abs(y+.245)-.028)),.02);return d+.006*ondas(p,9,2,5)
    m=osl('''float g=fbm(Q*1.6,3);float tr=.5+.5*sin(Q[0]*170)*sin(Q[2]*170);float bol=step(fabs(Q[0]-.50),.235)*step(fabs(Q[2]+1.42),.265)*step(Q[1],-.10);float uu=Q[0]*2.35+.05*sn(Q*2)+bol*.37;float vv=Q[2]*2.35+.05*sn(Q*2+vector(7))+bol*.41;float fu=uu-floor(uu),fv=vv-floor(vv);
float la=step(.30,fu)*step(fu,.72);float lb=step(.30,fv)*step(fv,.72);float na=linha(fu-.08,.035)+linha(fu-.94,.035);float nb=linha(fv-.08,.035)+linha(fv-.94,.035);float wa=linha(fu-.51,.045),wb=linha(fv-.51,.045);color c=mix(#D8472F,#84222C,.5*la+.5*lb);c=mix(c,#F6E9CC,max(na,nb)*.82);c=mix(c,#26315C,max(wa,wb)*.80);
float x=Q[0],z=Q[2];float fr=step(Q[1],-.06);float r1=max(fabs(x-.56+.08*(z+2.9)),fabs(z+2.90+.08*(x-.5)))-.265;float r2=max(fabs(x+.52-.10*(z+2.15)),fabs(z+2.15-.10*x))-.215;float a1=fbm(Q*2,2);float po=hypot((x*7.1-floor(x*7.1))-.5,(z*7.1-floor(z*7.1))-.5);color p1=mix(#EDB13A,#FFF3D6,sm(.22,.17,po));float ft=(x+z)*7;color p2=mix(#3F7F5C,#CFE0B4,step(.5,ft-floor(ft)));
c=mix(c,p1,step(r1,0)*fr);c=mix(c,p2,step(r2,0)*fr);float pt=max(linha(r1+.035,.012)*step(.45,.5+.5*sin((x-z)*64)),linha(r2+.030,.012)*step(.45,.5+.5*sin((x+z)*64)))*fr;c=mix(c,#FBF3E0,pt);float cs=(linha(fabs(x-.50)-.200,.008)*step(fabs(z+1.42),.23)+linha(fabs(z+1.42)-.232,.008)*step(fabs(x-.50),.21))*bol;c=mix(c,#F3E4C6,cs*.8);
cor=c*(.88+.12*tr)*(1+.05*g);rug=.90;alt=.003*tr+.004*pt+.010*fr*(sm(.0,-.02,r1)+sm(.0,-.02,r2));''','xadrez')
    implicita(f,(-1.85,-.60,-4.0),(1.85,.45,-.12),m,.046,11000)
    for l in(-1,1): # a gola, de bico
        P=[(.015,-.505),(.10,-.345),(.265,-.300),(.415,-.640),(.250,-.850)];P=[(x*l,z)for x,z in P][::l];o=macio(P,.060,m,b=.022,b2=.010,seg=2,aneis=3,coroa=.02);o.rotation_euler=(math.pi/2-.27,0,0);o.location=(0,-.105,.05)
    bt=osl('float r=hypot(Q[0],Q[2]);cor=#F6EEDC;rug=.25;','botao')
    for i in range(6):z=-.86-i*.50;y=-.05-.25-.055*math.sin(.8+.5*math.sin(z*1.1))*min(1,max(0,(-z-1.1)/1.6));add(ball(lambda p:V((p.x*.055,p.y*.022,p.z*.055)),14,8),'bt',bt,(0,y,z))
    varre(curva([(-.12,.10,-.34),(-.05,.04,-.04),(0,.0,.03),(.05,.04,-.04),(.12,.10,-.34)],6),.030,osl('cor=#2B3A68;rug=.85;','alca'),k=8)
@peca('lenco',512,dist=.5,folga=True)
def _():
    m=osl('''float uu=(M[0]-.5)*M[2]*2,vv=M[1];float g=fbm(Q*3,3);float tr=.5+.5*sin(Q[0]*170)*sin(Q[2]*170);color c=#2A5E9C*(1+.06*g);float px=uu*4.2,py=vv*4.2;float ox=.5*(floor(py)-2*floor(floor(py)/2));float fx=px+ox-floor(px+ox)-.5,fy=py-floor(py)-.5;float d=hypot(fx,fy);c=mix(c,#FBF1DA,sm(.17,.13,d));c=mix(c,#F2C14B,linha(d-.27,.035)*.8);float bo=min(M[0],1-M[0])*M[2]*2;c=mix(c,#FBF1DA,linha(bo-.075,.016)+linha(bo-.030,.010));cor=c*(.88+.12*tr);rug=.88;alt=.003*tr;''','lenco')
    larg=lambda t:(.085+.46*min(1.,t/.72)**1.25)*(1 if t<.72 else max(.02,1-(t-.72)/.28))
    for P,s,k in(([(.01,-.09,-.06),(-.09,-.17,-.30),(-.26,-.20,-.95),(-.42,-.17,-1.70),(-.52,-.14,-2.42)],2,1.),([(.0,.0,-.06),(.10,-.09,-.30),(.25,-.12,-.85),(.38,-.09,-1.45),(.46,-.06,-2.04)],5,.88)):
        P=curva(P,9);R_=[];MA_=[];n=18;L=0
        for i,p in enumerate(P):
            T=(P[min(i+1,len(P)-1)]-P[max(i-1,0)]).normalized();X=V((1,0,0));X=(X-T*X.dot(T)).normalized();N_=X.cross(T).normalized();t=i/(len(P)-1);L+=(p-P[i-1]).length if i else 0;w=larg(t)*k;an=[];ma=[]
            for q in range(n*2):
                l=1 if q<n else -1;u=(q/(n-1)if q<n else(2*n-1-q)/(n-1))*2-1;e=.016*math.sqrt(max(0,1-abs(u)**5))+.004;on=w*(.20*math.sin(u*5.0+s+t*2.4)+.13*math.sin(u*9.5+t*4+s*2)+.05*math.sin(u*17+s))*(1-.55*t);an.append(p+X*(u*w)+N_*(e*l+on));ma.append((u*.5+.5,L,w))
            R_.append(an);MA_.append(ma)
        aneis(R_,MA_,m,'ponta',ang=1.4)
    n=osl('float g=fbm(Q*3,3);float tr=.5+.5*sin(Q[0]*170)*sin(Q[2]*170);float do=fbm(vector(Q[0]*14,Q[1]*5,Q[2]*5),3);cor=#2A5E9C*(1+.06*g)*(.86+.14*tr)*(1+.25*do);rug=.88;alt=.018*do;'.replace('do','dob'),'no')
    implicita(lambda p:np.minimum(su(elips(p,(0,-.12,-.09),(.150,.115,.120)),np.hypot(np.hypot(p[:,0]*1.15,(p[:,2]-.03))-.105,p[:,1]+.01)-.052,.03),np.hypot(np.hypot(p[:,0]*.9,p[:,2]+.10)-.10,(p[:,1]+.13)*.9)-.050)+.010*ondas(p*[2.2,1,1],8,2,3),(-.28,-.32,-.28),(.28,.16,.24),n,.019,1400)
# ---- o novelo do barbante das bandeirinhas: maços de fio que se cruzam
@peca('barbante',1024,dist=.35,folga=True)
def _():
    g=np.random.default_rng(12);AX=pts_fib(30,.7);AX=AX[AX[:,2]>=0];g.shuffle(AX);LA=g.uniform(.17,.27,len(AX));PASSO=.052;C0=np.array([0,0,.405],'f4');RA=np.array([.525,.525,.385],'f4')
    def fios(v):
        'para cada ponto: qual macço passa por cima, em que fio dele, e a altura'
        n=(v-C0)/RA;n=n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-6);k=np.full(len(v),-1);s=np.zeros(len(v),'f4')
        for i,(a,l)in enumerate(zip(AX,LA)):d=n@a.astype('f4');q=np.abs(d)<l;k[q]=i;s[q]=d[q]
        u=np.zeros(len(v),'f4')
        for i,a in enumerate(AX):q=k==i;e=np.cross(a,[0,0,1.]if abs(a[2])<.9 else[1.,0,0]);e/=np.linalg.norm(e);h=np.cross(a,e);u[q]=np.arctan2(n[q]@h.astype('f4'),n[q]@e.astype('f4'))
        return k,s,u
    def f(p):
        k,s,u=fios(p);w=(s/PASSO)%1-.5;b=np.where(k>=0,1-np.abs(s)/LA[k],0.);al=np.where(k>=0,.018*np.sqrt(np.clip(1-(w*2)**2,0,1))+.020*np.sqrt(np.clip(b,0,1)),0);return elips(p,C0,RA)*.85-al*.9
    masc=lambda v,n:(lambda q:np.stack([q[1]/PASSO,q[2],q[0]*1.],1))(fios(v))
    m=osl('''point n=(Q-point(0,0,.405))/vector(.525,.525,.385);float tw=0;float g=fbm(Q*3,3);float pe=fbm(Q*40,3);float d1=9;$nucleo
float w=(s/%g);w=w-floor(w)-.5;float al=sqrt(clamp(1-4*w*w,0,1));float fi=.5+.5*sin(uu*%g+w*7.0);color c=mix(#B8935A,#E6CB97,sm(.05,.95,al*.75+.25*fi));c=mix(c,#7A5A30,sm(.35,.0,al)*.75);c=mix(c,#F3E2BC,sm(.2,.6,pe)*.30);cor=c*(1+.06*g);rug=.93;alt=.016*al+.006*fi*al+.003*pe;'''%(PASSO,58.),'barbante',nucleo='n=normalize((vector)n);float s=0,uu=0;'+''.join('{float d=dot((vector)n,vector(%.5f,%.5f,%.5f));if(fabs(d)<%.4f){s=d;uu=atan2(dot((vector)n,vector(%.5f,%.5f,%.5f)),dot((vector)n,vector(%.5f,%.5f,%.5f)));}}'%(*a,l,*(lambda e:(*np.cross(a,e),*e))((lambda e:e/np.linalg.norm(e))(np.cross(a,[0,0,1.]if abs(a[2])<.9 else[1.,0,0]))))for a,l in zip(AX,LA)))
    implicita(f,(-.64,-.64,-.06),(.64,.64,.90),m,.0215,7000)
    ft=osl('float t=.5+.5*sin((Q[0]+Q[1])*60);cor=mix(#B8935A,#E6CB97,t);rug=.93;alt=.006*t;','ponta');varre(curva([(.36,-.26,.14),(.44,-.38,.050),(.55,-.36,.030),(.60,-.22,.030),(.56,-.10,.030)],6),.028,ft,k=8)
