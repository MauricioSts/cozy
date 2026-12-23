# Utensilios da cozinha: coco, jarra, potinho, garrafa, colher, tigela, esponja, detergente, pia, planta, radio, tabua, faca.
from forno import *
from materiais import *
from materiais import madeira,plastico,esm,cromo,ceramica,MAD
from comida import ESTRELA
FR=(math.pi/2,0,0)
def dir2(a):return math.cos(a),math.sin(a)
VERM='#DE4A34'
# ---- coco verde gelado, com a tampa cortada no facao. M.x = quanto o corte entrou na casca (0 = pele)
COCO='''
float a=atan2(Q[1],Q[0]);float r=hypot(Q[0],Q[1]);vector d=vector(cos(a),sin(a),0);
float corte=sm(.006,.022,M[0]+.004*sn(Q*30));
float veio=fbm(vector(d[0]*7,d[1]*7,Q[2]*.55),4);float veio2=fbm(vector(d[0]*22,d[1]*22,Q[2]*.9),3);float man=fbm(Q*.9+vector(3),4);float man2=fbm(Q*2.6,3);
color pele=mix(#5E9A36,#A3C956,sm(-.45,.55,man*.8+veio*.5));pele=mix(pele,#3F7A2A,sm(.05,.6,veio2+.4*man2)*.55);pele=mix(pele,#C9D672,sm(.9,-.1,Q[2])*.35);
/* cicatrizes: risquinhos secos e uma area raspada */
float cic=sm(.36,.52,fbm(vector(d[0]*5,d[1]*5,Q[2]*3.2)+vector(9),4))+sm(.46,.56,sn(vector(d[0]*17,d[1]*17,Q[2]*2.2)));cic=clamp(cic,0,1);float pin=poco(Q*7,.05,.16,.22);
pele=mix(pele,#A08B52,cic*.65);pele=mix(pele,#6B5A32,pin*.7);
/* polpa da casca: fibra clara, bordo umido, anel da casca dura e a carne branca */
float fr=fbm(vector(d[0]*20,d[1]*20,r*1.6),4);float fr2=fbm(Q*vector(26,26,5),3);
color fib=mix(#FBF4DF,#E3CC98,sm(-.15,.5,fr*.8+fr2*.6));fib=mix(fib,#C79F62,sm(.30,.65,fr2+fr*.4)*.5);fib=mix(fib,#DDE2A0,sm(.10,.015,M[0])*.75);
float rj=r+.012*sn(d*3);float casca=sm(.435,.450,rj)*sm(.520,.500,rj);fib=mix(fib,mix(#7A4E2C,#A87545,sm(-.4,.4,fr2)),casca*sm(2.7,2.8,Q[2]));
float carne=sm(.442,.432,rj);float fundo=sm(2.80,2.45,Q[2]);fib=mix(fib,mix(#FFFDF4,#5A5140,fundo),carne);float agua=carne*sm(2.30,2.27,Q[2]);fib=mix(fib,#A9B49C,agua);
cor=mix(pele,fib,corte);rug=mix(.34+.10*veio+.35*cic+.2*pin,mix(.82-.3*carne,.05,agua),corte);
alt=mix(.010*veio+.006*veio2+.004*man2-.012*cic*.5-.010*pin,(.012*fr+.008*fr2)*(1-carne)+.006*casca,corte);'''
@peca('coco',1024,dist=1.2)
def _():
    def corpo(p):
        x,y,z=p.T;a=np.arctan2(y,x);k=1+.052*np.cos(3*a)*np.clip(1-((z-1.45)/1.7)**4,0,1)+.006*ondas(p,1.6,2,4);q=np.stack([x/k,y/k,z],1);return elips(q,(0,0,1.56),(1.5,1.5,1.62))
    PL=[]
    for i,(g,t,rr_)in enumerate(((.35,.70,.62),(1.62,.62,.66),(2.80,.76,.61),(4.05,.60,.67),(5.25,.72,.63))):c,s=dir2(g);n=np.array([c*math.sin(t),s*math.sin(t),math.cos(t)],'f4');PL.append((n,np.array([c*rr_,s*rr_,2.955],'f4')))
    def f(p):
        d=corpo(p);cz=p[:,2]-2.955-.006*ondas(p,3,2,6)
        for n,o in PL:cz=si(cz,-0+(p-o)@n,-.03) if 0 else np.maximum(cz,(p-o)@n)
        d=si(d,cz,.035);r=np.hypot(p[:,0],p[:,1]);return ss(d,np.maximum(r-.355,2.26-p[:,2]),.035)
    implicita(f,(-1.66,-1.66,-.12),(1.70,1.66,3.05),osl(COCO,'coco'),.042,8000,masc=lambda v,n:np.stack([np.maximum(-corpo(v),0),v[:,0]*0,v[:,0]*0],1))
# ---- jarra de iogurte: louca branca, rotulo de papel e barbante
JARRA='''
float a=atan2(Q[0],-Q[1]);float s=a*1.06;float z=Q[2];float m=fbm(Q*1.1,3);
color c=#F6F2E8*(1+.025*m);float ru=.17+.04*m;float h=.0015*fbm(Q*2.4,3);
/* rotulo */
float n=.006*sn(vector(s*5,z*5,1));float bx=fabs(s)-.80+n;float bz=fabs(z-1.16)-.56+n;float rot=max(bx,bz);float pap=sm(.008,-.008,hypot(max(bx+.10,0),max(bz+.10,0))+min(max(bx,bz)+.10,0)-.10);
float gr=fbm(vector(s*34,z*34,3),3);color p=#FBF1DA*(1+.04*gr+.02*sn(vector(s*2,z*2,7)));
float dentro=hypot(max(bx+.17,0),max(bz+.17,0))+min(max(bx,bz)+.17,0)-.06;p=mix(p,#4F86B8,sm(.022,.012,fabs(dentro))*.92);
/* tigelinha com iogurte e frutas */
float tz=z-1.04;float tig=hypot(s,(tz-.10)*1.25)-.40;float cx=max(tig,tz-.10);p=mix(p,#3F78AE,sm(.010,-.006,cx));p=mix(p,#FBF1DA,sm(.010,-.004,fabs(tz+.03)-.014)*sm(.0,-.03,cx));p=mix(p,#3F78AE,sm(.010,-.006,max(fabs(s)-.15,fabs(tz+.245)-.022)));
float iog=max(hypot(s,(tz-.10)*2.2)-.36,.10-tz);p=mix(p,#FFFFFF,sm(.010,-.006,iog));p=mix(p,#8FB4D0,sm(.014,.004,fabs(iog))*step(.105,tz));
float f1=hypot(s+.14,tz-.255)-.062;float f2=hypot(s-.02,tz-.300)-.066;float f3=hypot(s-.17,tz-.245)-.058;p=mix(p,#D8443C,sm(.008,-.006,f1));p=mix(p,#5A4B9C,sm(.008,-.006,f2));p=mix(p,#D8443C,sm(.008,-.006,f3));
float fo=hypot((s-.02)*.8+(tz-.40)*.6,((tz-.40)*.8-(s-.02)*.6)*2.6)-.075;p=mix(p,#5E9A45,sm(.008,-.006,fo));
c=mix(c,p,pap);ru=mix(ru,.78,pap);h=mix(h,.006+.0015*gr,pap);
cor=c;rug=ru;alt=h;'''
def barbante():return osl('float g=fbm(Q*vector(9,9,50),3);cor=mix(#C79A5E,#E9CB94,sm(-.4,.4,g+.6*sin((Q[2]*3+atan2(Q[1],Q[0]))*46)));rug=.92;alt=.006*sin((Q[2]*3+atan2(Q[1],Q[0]))*46);','barb')
@peca('jarra',1024,dist=1.)
def _():
    pf=bez([(0,.03),(.70,.03,.05),(.76,0,.03),(.90,0,.10),(1.03,.16,.14),(1.075,1.0,.6),(1.045,1.90,.3),(.88,2.30,.22),(.85,2.60,.12),(.93,2.735,.05),(.93,2.80,.04),(.86,2.80,.05),(.79,2.66,.10),(.78,2.34)],7);torno(enxuga(pf),osl(JARRA,'jarra'),80,ang=1.2)
    y=osl('float a=atan2(Q[1],Q[0]);float r=hypot(Q[0],Q[1]);float e=sin(a*2+r*11+.6*sn(Q*3));cor=mix(#FFF9EC,#F4E8D0,sm(.2,-1,e)*.5);rug=.22;alt=.020*e*sm(.76,.55,r)*sm(.0,.12,r)+.006*fbm(Q*4,2);','iog')
    torno(enxuga(bez([(.80,2.44),(.74,2.385,.06),(.35,2.375),(0,2.40)],5)),y,60,peso=.9)
    b=barbante()
    for k,z in enumerate((2.40,2.445,2.49)):varre([((.885-.008*k)*math.cos(i/40*TAU),(.885-.008*k)*math.sin(i/40*TAU),z+.006*math.sin(i/40*TAU*2+k))for i in range(34)],.026,b,k=6,fecha=True)
    # laco na frente
    y0=-.93
    for s in(-1,1):
        varre(curva([(0,y0,2.45),(.13*s,y0-.05,2.53),(.27*s,y0-.02,2.52),(.29*s,y0+.01,2.43),(.15*s,y0-.04,2.41),(0,y0-.01,2.45)],5),.022,b,k=7);varre(curva([(0,y0,2.44),(.07*s,y0-.055,2.33),(.10*s,y0-.075,2.20),(.17*s,y0-.115,2.09)],5),.022,b,k=7)
    varre([(-.035,y0-.03,2.45),(.035,y0-.03,2.45)],.042,b,k=8)
# ---- potinho e tampa
@peca('pote',512,dist=.9)
def _():
    m=osl('float a=atan2(Q[1],Q[0]);float m=fbm(Q*1.2,3);float ri=fbm(vector(Q[0]*3,Q[1]*17,Q[2]*15),3);cor=#F7F4EC*(1+.02*m);rug=.30+.04*m+.07*ri;alt=0;','pt')
    torno(enxuga(bez([(0,.035),(.80,.035,.03),(.84,0,.02),(.94,0,.05),(1.06,.045,.08),(1.105,.40,.2),(1.115,.72,.03),(1.135,.745,.015),(1.135,.785,.015),(1.115,.81,.02),(1.118,.87,.015),(1.135,.885,.012),(1.135,.93,.02),(1.115,.95,.015),(1.115,.99,.035),(1.045,1.0,.03),(1.015,.93,.05),(1.0,.60,.2),(.975,.16,.10),(.86,.082,.10),(0,.08)],6)),m,96,ang=1.1)
@peca('pote_tampa',512,dist=.6)
def _():# assentada em y .98; topo em .215 => conjunto com 1.195
    m=osl('''float r=hypot(Q[0],Q[1]);float a=atan2(Q[1],Q[0]);float m=fbm(Q*1.2,3);float ri=fbm(vector(Q[0]*4+Q[1],Q[1]*15,Q[2]*9),4);float ne=sm(1.150,1.165,r)*sm(-.03,.0,Q[2])*sm(.15,.12,Q[2]);
cor=#F3B53A*(1+.03*m);cor=mix(cor,#F9CF6E,quina*.35);rug=.36+.05*m+.10*sm(.12,.5,ri);alt=.010*cos(a*64)*ne;''','tp',quina=.04)
    pf=bez([(0,.105),(1.02,.105,.02),(1.05,-.02,.02),(1.085,-.02,.02),(1.10,.09,.02),(1.13,.09,.02),(1.135,-.045,.015),(1.168,-.045,.02),(1.172,.14,.05),(1.12,.212,.06),(1.00,.212,.05),(.955,.165,.04),(.70,.170,.03),(.675,.192,.02),(.62,.192,.02),(.595,.172,.03),(0,.185)],6);torno(enxuga(pf),m,96,ang=1.1)
# ---- garrafinha e tampa
@peca('garrafa',512,dist=.8)
def _():
    m=osl('''float a=atan2(Q[1],Q[0]);float z=Q[2];float on=z-1.06-.055*sin(a*5);float o2=fabs(on)-.17;float h=.016*linha(fabs(on)-.10,.045)+.012*linha(on,.035);float go=0;
for(int i=0;i<7;i++){float s=(a/6.2832*7-i+3.5);s=(s-7*floor(s/7+.5))*.62;float dz=z-.42;float d=hypot(s,dz>0?dz*.62:dz)-.085;go=max(go,sm(.02,-.035,d));}
h+=.016*go;cor=#A9DCEB;rug=.10+.03*fbm(Q*2,3);alt=h;''','gar')
    torno(enxuga(bez([(0,.06),(.40,.05,.10),(.50,0,.03),(.58,0,.06),(.69,.08,.10),(.70,.62,.10),(.672,.78,.12),(.672,1.34,.12),(.70,1.48,.10),(.695,1.68,.14),(.60,1.90,.16),(.45,2.06,.08),(.44,2.15,.03),(.49,2.165,.02),(.49,2.21,.02),(.435,2.225,.03),(.435,2.41,.02),(.42,2.445,.02),(.375,2.445,.02),(.36,2.40,.02),(.36,2.10,.05),(0,2.0)],6)),m,72,ang=1.1)
@peca('garrafa_tampa',512,dist=.5)
def _():
    v=plastico(VERM,.33,.035)
    def g(p):
        r=math.hypot(p.x,p.y);k=1+(.020*math.cos(math.atan2(p.y,p.x)*24) if r>.50 and .06<p.z<.40 else 0);return p.x*k,p.y*k,p.z
    pf=bez([(0,.40),(.47,.40,.02),(.485,0,.01),(.525,0,.015),(.545,.03,.02),(.545,.06,.01),(.553,.075,.01),(.553,.385,.01),(.545,.40,.01),(.54,.47,.06),(.44,.505,.05),(.30,.51,.02),(.27,.488,.02),(0,.49)],5);torno(enxuga(pf,.0012),v,120,def_=g,ang=1.1)
    varre(curva([(-.30,0,.46),(-.31,0,.58),(-.22,0,.71),(0,0,.755),(.22,0,.71),(.31,0,.58),(.30,0,.46)],6),lambda t:.066+.014*abs(t-.5)*2,v,k=14,seco=lambda a,t:(math.cos(a)*1.35,math.sin(a)))
# ---- colher
@peca('colher',512,dist=.5)
def _():
    m=plastico('#F0A73A',.30,.03)
    def f(p):
        x,y,z=p.T;t=np.clip((x+1.72)/2.6,0,1);meio=.105+.05*np.sin(t*3.1)*.6+.02*(t>1);larg=.125-.045*np.sin(np.clip(t*1.05,0,1)*math.pi*.92);cab=np.maximum(np.hypot(np.maximum(np.abs(y)-larg+.07,0),z-meio)-.070,np.maximum(-1.62-x,x-.95));cab=np.minimum(cab,np.hypot(np.hypot(np.maximum(np.abs(y)-.055,0),x+1.62),z-.105)-.070)
        q=np.stack([(x-1.27)/.57,y/.40,(z-.215)/.21],1);k=np.linalg.norm(q,axis=1);cu=(k-1)*np.where(z<.215,.21,.21)*(1+1.2*np.clip(np.hypot(q[:,0],q[:,1])/np.maximum(k,1e-3),0,1));dentro=elips(p,(1.27,0,.245),(.525,.355,.195));cu=np.maximum(cu,z-.213+.03*np.clip((x-1.3)/.5,0,1)**2);cu=ss(cu,dentro,.02)
        d=su(cab,cu,.07);d=ss(d,elips(p,(1.27,0,.245),(.515,.345,.19)),.015);return np.maximum(d,-(np.hypot(x+1.52,y)-.045)*.9)
    implicita(f,(-1.82,-.48,-.04),(1.90,.48,.26),m,.0165,6500)
# ---- tigela das cascas (composteira): ceramica feita a mao, pintada na borda
@peca('composteira',1024,dist=1.2)
def _():
    m=osl('''float a=atan2(Q[1],Q[0]);float r=hypot(Q[0],Q[1]);float z=Q[2];float m=fbm(Q*.9,4);float pint=poco(Q*5.2,.05,.15,.33);float mi=poco(Q*13,.10,.24,.18);float tor=sin(z*34+1.2*sn(Q*1.2))*sm(.1,.3,z);
color c=mix(#F2E8D2,#E2D3B4,sm(-.35,.5,m));c=mix(c,#8A6A4C,pint*.55+mi*.35);
float bo=1.31+.030*sn(vector(cos(a)*2.2,sin(a)*2.2,5))+.02*sn(vector(cos(a)*9,sin(a)*9,1));float pin=fbm(vector(cos(a)*5,sin(a)*5,z*26),4);float az=sm(-.012,.012,z-bo);c=mix(c,mix(#2F5F94,#5F92BE,sm(-.45,.45,pin+m*.4)),az*.96);
float fio=sm(.020,.010,fabs(z-bo+.09+.01*sn(vector(cos(a)*3,sin(a)*3,2))))*sm(-.35,-.1,pin+.2);c=mix(c,#3C6EA2,fio*.9);
float cru=sm(.075,.060,z)*step(r,1.12);c=mix(c,#C8976C,cru);c=mix(c,#C49A6A,quina*.35*(1-cru));cor=c;rug=mix(.20+.07*m+.10*pint,.85,cru);alt=.0045*tor*(1-cru)+.005*m-.004*mi;''','cer',quina=.05)
    g=lambda p:(p.x*(1+.010*math.sin(2*math.atan2(p.y,p.x)+1)+.004*math.sin(5*math.atan2(p.y,p.x))),p.y*(1+.010*math.sin(2*math.atan2(p.y,p.x)+1)),p.z*(1+.006*math.sin(3*math.atan2(p.y,p.x))))
    torno(enxuga(bez([(0,.06),(.82,.06,.04),(.86,0,.02),(1.0,0,.03),(1.03,.07,.03),(1.30,.30,.32),(1.52,.80,.4),(1.665,1.42,.12),(1.675,1.525,.05),(1.60,1.53,.05),(1.555,1.42,.12),(1.42,.84,.4),(1.18,.36,.36),(.80,.185,.40),(0,.16)],8)),m,88,def_=g,ang=1.2)
# ---- esponja com poros de verdade
def _poros(p,cel_,r0,r1,dens,sem,casca):
    'distancia ate a bolha mais proxima (positiva fora), bolhas sorteadas numa grade'
    q=p/cel_;b=np.floor(q).astype(int);d=np.full(len(p),9.,'f4')
    def h(c,k):x=np.sin(c[:,0]*127.1+c[:,1]*311.7+c[:,2]*74.7+k*53.3+sem*17.)*43758.5453;return x-np.floor(x)
    for i in(-1,0,1):
        for j in(-1,0,1):
            for l in(-1,0,1):
                c=b+np.array([i,j,l]);o=np.stack([h(c,0),h(c,1),h(c,2)],1)*.8+.1+c;r=(r0+(r1-r0)*h(c,3)**2);w=o*cel_;fu=casca(w.astype('f4'));r=np.where((h(c,4)<dens)&(np.abs(fu+.1*r)<.55*r),r,-9);d=np.minimum(d,np.linalg.norm(p-w,axis=1)-r)
    return d
@peca('esponja',1024,dist=.35,forca=.35)
def _():
    y=osl('''float g=fbm(Q*3,3);float d1,d2,id;cel(Q*15,1,d1,d2,id);float p1=sm(.40,.20,d1)*step(.18,id);float e1,e2,ie;cel(Q*30,1,e1,e2,ie);float p2=sm(.42,.18,e1)*step(.25,ie);float fun=sm(.004,.055,M[0]);
color c=mix(#F2BE38,#FBDA72,sm(-.4,.5,g));c=mix(c,#B5751B,p1*.80*(1-fun)+p2*.38);c=mix(c,#A9661A,fun*.72);cor=c;rug=.95;alt=-.020*p1*(1-fun)-.007*p2;''','esp')
    corpo=lambda p:caixa(p,(0,0,.415),(.945,.618,.245),.17)+.012*ondas(p,4.5,2,3)
    f=lambda p:ss(corpo(p),_poros(p,.150,.036,.092,.95,2,lambda w:np.where(w[:,2]<.24,9,corpo(w))),.014)
    implicita(f,(-1.0,-.68,.12),(1.0,.68,.70),y,.0155,8200,masc=lambda v,n:np.stack([np.maximum(-corpo(v),0),v[:,0]*0,v[:,0]*0],1))
    g=osl('''float f=fbm(vector(Q[0]*26+Q[1]*12,Q[1]*30,Q[2]*30),4);float f2=fbm(vector(Q[0]*9,Q[1]*34-Q[0]*20,Q[2]*30)+vector(4),4);float f3=fbm(vector(Q[0]*34+Q[1]*22,Q[1]*10,Q[2]*24)+vector(8),4);float t=max(max(f,f2),f3);
color c=mix(#235B30,#5DA854,sm(-.05,.45,t));cor=c;rug=.96;alt=.030*t;''','fib')
    implicita(lambda p:caixa(p,(0,0,.095),(.945,.618,.092),.055)+.012*ondas(p,9,3,6),(-1.0,-.68,-.02),(1.0,.68,.22),g,.024,1500)
# ---- detergente
DET='''
float z=Q[2];float m=fbm(Q*1.3,3);float x=Q[0];float nivel=1.70+.012*sn(vector(x*4,Q[1]*4,0));float cheio=sm(.012,-.012,z-nivel);
color gel=mix(#7CBF4E,#A9DB73,sm(-.1,1.6,z)+.15*m);color c=mix(#D6EDC0,gel,cheio);c=mix(c,#E6F7D2,sm(.030,.0,fabs(z-nivel))*.6);float bo=poco(Q*9,.05,.16,.10)*cheio;c=mix(c,#D3F0B4,bo*.6);float ru=.14+.03*m;float h=0;
float bx=fabs(x)-.43;float bz=fabs(z-.80)-.46;float d=hypot(max(bx+.12,0),max(bz+.12,0))+min(max(bx,bz)+.12,0)-.12;float rt=sm(.006,-.006,d)*step(.25,fabs(Nn[1]));
float s=Q[1]>0?-x:x;color p=#FFF6E0;float on=z-.52-.030*sin(s*15);p=mix(p,#5FB0C9,sm(.008,-.008,on));p=mix(p,#FFFFFF,sm(.018,.008,fabs(on))*.9);p=mix(p,#3E8FB0,sm(.008,-.008,on+.075+.012*sin(s*15+1)));
float l=hypot((s*.94+(z-.90)*.34)*.80,(z-.90)*.94-s*.34)-.165;float bico=hypot((s-.205)*.9,(z-.83)*1.0)-.045;l=min(l,bico);p=mix(p,#F6C933,sm(.008,-.006,l));p=mix(p,#FFE98E,sm(.03,-.02,hypot(s+.055,z-.965)-.035)*.8);
float fo=hypot((s+.13)*.62+(z-1.10)*.55,((z-1.10)*.83-(s+.13)*.55)*2.3)-.085;p=mix(p,#4F9A45,sm(.008,-.006,fo));p=mix(p,#E6574A,sm(.010,.002,fabs(d+.045)-.004)*.0);p=mix(p,#4F9A45,sm(.010,.004,fabs(d+.040)));
c=mix(c,p,rt);ru=mix(ru,.42,rt);h=.004*rt;cor=c;rug=ru;alt=h;'''
@peca('detergente',1024,dist=.7)
def _():
    Z=[0,.05,.15,.5,.95,1.3,1.5,1.7,1.86,1.96,2.04,2.12];A=[(.54,.36),(.60,.415),(.636,.438),(.636,.438),(.592,.408),(.612,.418),(.585,.40),(.46,.345),(.33,.29),(.268,.262),(.25,.25),(.25,.25)];R=[]
    zz=[0,.012,.03,.06,.1]+list(np.linspace(.15,2.12,30))
    for z,(a,b)in zip(zz,interp(Z,A,zz)):
        e=2+.9*max(0,1-max(0,(z-1.2)/.7));k=[(math.copysign(abs(math.cos(t))**(2/e),math.cos(t)),math.copysign(abs(math.sin(t))**(2/e),math.sin(t)))for t in[(j+.5)/52*TAU for j in range(52)]];R.append([(a*u,b*v,z)for u,v in k])
    loft([[(x*.8,y*.8,.02)for x,y,_ in R[0]]]+R,osl(DET,'det'),ang=1.1)
    v=plastico(VERM,.30,.03)
    def g(p):
        r=math.hypot(p.x,p.y);k=1+(.022*math.cos(math.atan2(p.y,p.x)*20) if r>.27 and 2.07<p.z<2.30 else 0);return p.x*k,p.y*k,p.z
    torno(enxuga(bez([(.24,2.03),(.285,2.03,.015),(.295,2.06,.015),(.295,2.32,.03),(.25,2.36,.03),(.175,2.375,.03),(.15,2.45,.04),(.125,2.60,.02),(.150,2.625,.015),(.150,2.68,.02),(.115,2.715,.02),(.06,2.715,.015),(.05,2.66,.01),(0,2.66)],5)),v,80,def_=g,ang=1.1)
# ---- cuba de inox: aba, paredes com filete largo, fundo com caimento leve e ralo de cestinha
# escovado: os riscos acompanham a parede (ao longo de x no fundo, ao longo de y nas paredes laterais)
ACO='''
float la=sm(.45,.8,fabs(Nn[0]));float sa=fbm(vector(Q[0]*.45,Q[1]*21,Q[2]*21),4);float sb=fbm(vector(Q[1]*.45,Q[2]*21,Q[0]*21+3),4);float s=mix(sa,sb,la);
float sc=fbm(vector(Q[0]*2.2,Q[1]*52,Q[2]*52+7),2);float m=fbm(Q*.55+vector(2),3);float man=sm(.10,.55,fbm(Q*1.7+vector(8),4));float gota=0;
{float d1,d2,id;cel(vector(Q[0]*1.7,Q[1]*1.7,Q[2]*1.7),1,d1,d2,id);float an=sm(.035,.0,fabs(d1-.10-.12*id))*step(.72,id);gota=an;}
cor=#C6CFD6*(1+.060*s+.040*sc+.035*m);cor=mix(cor,#E4E9EC,gota*.18);metal=.55;rug=.27+.085*s+.05*sc+.04*m+.07*man+.07*gota;alt=.0016*s+.0009*sc;'''
RALO=(4.53,-2.35)
def _fundo(x,y):return -2.36+.04*min(1.,math.hypot(x-RALO[0],y-RALO[1])/9.)
def anel_ret(w,d,r,nc=11,nx=16,ny=11):
    'retangulo de cantos redondos com pontos tambem nos lados retos; mesmo numero de pontos para qualquer medida'
    o=[];c=rr(w,d,r,nc);k=nc+1
    for q in range(4):
        o+=c[q*k:(q+1)*k];a=c[(q+1)*k-1];b=c[((q+1)*k)%len(c)];n=nx if q%2==0 else ny;o+=[(a[0]+(b[0]-a[0])*t/n,a[1]+(b[1]-a[1])*t/n)for t in range(1,n)]
    return o
@peca('cuba',2048,dist=2.2,rorm=1024)
def _():
    m=osl(ACO,'aco');W2,D2=11.5,8.2;R=[]
    def anel(e,z,r):R.append([(x,y,z(x,y) if callable(z) else z)for x,y in anel_ret(W2+2*e,D2+2*e,r)])
    for e,z in((.47,-.05),(.50,-.03),(.50,.02),(.485,.048),(.45,.06)):anel(e,z,.55)
    for e in(.34,.22,.12):anel(e,.06,.55+.45*(.45-e)/.45)
    for k in range(1,8):a=k/7*math.pi/2;anel(.12-.16*math.sin(a),.06-.16*(1-math.cos(a)),1.0-.16*math.sin(a)*.5)
    for t in(.33,.66,1.):anel(-.04-.02*t,-.10-1.73*t,.92-.02*t)
    fr=.50;zp=-1.83
    for k in range(1,15):
        a=k/14*math.pi/2;s=math.sin(a);anel(-.06-fr*(1-math.cos(a)),lambda x,y,s=s:zp+(_fundo(x,y)-zp)*s,.90-fr*(1-math.cos(a))*.92)
    B=np.array(R[-1])[:,:2];cx,cy=RALO;zf=_fundo(cx,cy);F=[]
    # fundo em malha propria: raios saindo do ralo, uns iguais (circulo perfeito) e outros em cada vertice do filete (sem fresta)
    P0=B-np.array(RALO);P1=np.roll(P0,-1,0);bo=[];an=np.arctan2(P0[:,1],P0[:,0])%TAU;an=np.concatenate([an,[j/72*TAU for j in range(72)if np.abs((an-j/72*TAU+math.pi)%TAU-math.pi).min()>.012]]);an.sort();na=len(an)
    for j in range(na):
        c,s=dir2(an[j]);de=c*(P1-P0)[:,1]-s*(P1-P0)[:,0]
        with np.errstate(all='ignore'):t=(P0[:,0]*(P1-P0)[:,1]-P0[:,1]*(P1-P0)[:,0])/de;w=(P0[:,0]*s-P0[:,1]*c)/de
        bo.append((float(t[(t>0)&(w>=-1e-5)&(w<=1+1e-5)].min())+.002,c,s))
    for t in(0,.3,.65,.9,1.):F.append([(cx+c*(l+(.638-l)*t),cy+q*(l+(.638-l)*t),_fundo(cx+c*(l+(.638-l)*t),cy+q*(l+(.638-l)*t))-(.0003 if t==0 else 0))for l,c,q in bo])
    for r,z in((.630,-.005),(.620,-.028),(.610,-.075)):F.append([(cx+r*c,cy+r*q,zf+z)for _l,c,q in bo])
    o=loft(F,m,'fundo',tampas=(False,False),vira=False,ang=1.3)
    if o.data.polygons[na*3].normal.z<0:o.data.flip_normals()
    plana=lambda ob,ini,fim:(lambda nv:(nv.__setitem__(slice(ini,fim),(0,0,1)),ob.data.attributes.new('nor','FLOAT_VECTOR','POINT').data.foreach_set('vector',nv.ravel())))(np.array([v.normal[:]for v in ob.data.vertices],'f4'))
    plana(o,0,na)
    o=loft(R,m,'c',tampas=(False,False),vira=False,ang=1.3)
    if o.data.polygons[len(B)*3+2].normal.z<0:o.data.flip_normals()
    plana(o,len(o.data.vertices)-len(B),len(o.data.vertices))
    # cestinha: furos redondos em aneis
    rl=osl(ACO.replace('cor=#C6CFD6','cor=#D4DBE0').replace('rug=.27','rug=.18')+'''
float px=Q[0]-(%g);float py=Q[1]-(%g);float r=hypot(px,py);float fu=0;
for(int k=0;k<3;k++){float R=.165+k*.095;float n=k==0?8:(k==1?14:20);float a=atan2(py,px)/6.2832*n+k*.5;float da=(a-floor(a+.5))/n*6.2832*r;fu=max(fu,sm(.034,.026,hypot(da,r-R)));}
fu*=step(Q[2],%g);cor=mix(cor,#0E1012,fu);metal=mix(metal,0,fu);rug=mix(rug,.95,fu);alt=-.012*fu;'''%(cx,cy,zf-.12),'ralo')
    pf=bez([(.618,-.085),(.618,-.050,.012),(.575,-.040,.02),(.500,-.052,.03),(.445,-.090,.04),(.425,-.150,.04),(.36,-.172,.05),(.11,-.150,.03),(.088,-.110,.02),(.075,-.085,.02),(0,-.080)],5);torno(enxuga(pf,.001),rl,56,loc=(cx,cy,zf),peso=2.2,ang=1.2)
# ---- torneira
@peca('torneira',512,dist=1.)
def _():
    c=cromo('#D6DDE2',.12);torno(enxuga(bez([(.55,0),(.55,.05,.03),(.50,.09,.03),(.36,.16,.10),(.32,.42,.12),(.285,.56,.04),(.285,.64,.03),(.215,.70,.05),(.20,.80)],6)),c,48)
    pts=[(0,0,.55),(0,0,1.6)]+[(0,-1.28+1.28*math.cos(a),2.60+1.27*math.sin(a))for a in[i/20*math.pi for i in range(21)]]+[(0,-2.56,2.30)];varre(curva(pts,2),.20,c,k=18)
    for z in(2.02,):torno(enxuga(bez([(0,.02),(.19,.02,.02),(.215,0,.015),(.245,.02,.02),(.255,.18,.03),(.235,.30,.03),(.235,.34,.02),(.262,.36,.02),(.262,.44,.03),(.20,.50)],5)),c,40,loc=(0,-2.56,z))
    varre([(.205*math.cos(i/28*TAU),.205*math.sin(i/28*TAU),1.55)for i in range(28)],.030,osl('cor=#D9A650;metal=.5;rug=.25;alt=0;','ouro'),k=8,fecha=True)
@peca('registro',512,dist=.5)
def _():
    c=cromo('#D6DDE2',.13);v=esm(VERM,.20,.0,quina=.05);torno(enxuga(bez([(.32,0),(.32,.05,.02),(.275,.09,.03),(.25,.20,.05),(.25,.28)],5)),c,48)
    f=lambda p:su(su(extr(np.hypot(p[:,0],p[:,1])-.300,p[:,2]-.235,.285,.10),capsula(p*[1,1,1.0]+0,(0,0,.385),(.80,0,.420),.135,.150),.10),elips(p,(.80,0,.425),(.20,.215,.115)),.08)
    implicita(f,(-.40,-.42,.18),(1.10,.42,.64),v,.022,3600)
    torno(enxuga(bez([(.150,.500),(.150,.530,.015),(.120,.545,.02),(0,.550)],4)),osl('float r=hypot(Q[0],Q[1]);float a=atan2(Q[1],Q[0]);float go=min(hypot(Q[0],Q[1]+.018)-.040,max(fabs(Q[0])-(.066-Q[1])*.47,-.004-Q[1]));cor=mix(#FBF6EA,#3E86C6,sm(.006,-.004,go));cor=mix(cor,#3E86C6,sm(.008,.003,fabs(r-.105)));rug=.22;alt=0;','boto'),32,peso=2.)
# ---- escorredor: bandeja de bambu com arame branco
@peca('escorredor',1024,dist=1.)
def _():
    b=osl('float fx=floor((Q[1]+3.3)/.66);float id=noise("hash",fx+.5);float id2=noise("hash",fx+7.5);'+MAD+'c*=mix(.90,1.08,id2);float jn=linha((Q[1]+3.3)/.66-floor((Q[1]+3.3)/.66+.5),.018);c=mix(c,c*.55,jn*.8);cor=c;alt-=.010*jn;','bambu',quina=.06,a='#E2BC84',b='#B07E4A',e='Q[0],Q[1],Q[2]',k=5.5,r=.50,h=1,s='id*17,id*9,id*4',o=.3)
    def f(p):
        x,y,z=p.T;d=extr(poli_rr(x,y,8.6,6.6,.55),z,.27,.09);w=poli_rr(x,y,8.02,6.02,.36);v=np.minimum(np.maximum(w+.08,.13-z+.08),0)+np.hypot(np.maximum(w+.08,0),np.maximum(.13-z+.08,0))-.08;return ss(d,v,.05)
    implicita(f,(-4.42,-3.42,-.10),(4.42,3.42,.38),b,.05,3600)
    ar=osl('float m=fbm(Q*2,3);cor=#F7F4EB*(1+.02*m);rug=.24+.05*m;alt=0;','arame');v=plastico(VERM,.30,0)
    for i in range(10):
        x=-3.6+i*.8;P=[(x,-2.86,.10),(x,-2.88,.42)]+[(x,-2.70-.18*math.cos(a),.42+.13*math.sin(a))for a in(.5,1.05,1.57)]+[(x,0,.555)]+[(x,2.70+.18*math.sin(a),.42+.13*math.cos(a))for a in(0,.52,1.07)]+[(x,2.88,.42),(x,2.86,.10)];varre(P,.052,ar,k=8,topo=False)
    for y in(-2.9,2.9):
        varre([(-4.02,y,.545),(0,y,.545),(4.02,y,.545)],.070,ar,k=10)
        for x in(-4.05,4.05):
            varre([(x*.985,y,.52),(x*.985,y,.10)],.062,ar,k=8,topo=False)
    for x in(-4.0,4.0):varre([(x,-2.9,.30),(x,2.9,.30)],.050,ar,k=8)
def poli_rr(x,y,w,d,r):a=np.abs(x)-w/2+r;b=np.abs(y)-d/2+r;return np.hypot(np.maximum(a,0),np.maximum(b,0))+np.minimum(np.maximum(a,b),0)-r
# ---- planta: jiboia em vaso de barro. M = (posicao na largura -1..1, comprimento 0..1, semente)
FOLHA='''
float w=fabs(M[0]);float t=M[1];float s=M[2];float m=fbm(vector(M[0]*2,t*3,s*9),3);float m2=fbm(vector(M[0]*7,t*9,s*5+3),3);float cara=sm(-.2,.2,M[0]*0+Nn[2]);
float vv=t*7.5-w*2.6;float id=floor(vv+.5);float ve=linha(vv-id,.10+.10*w)*sm(.03,.12,w)*sm(1.02,.80,w);float ner=linha(M[0],.055*(1.15-t*.8));
color c=mix(#2F7A38,#63AE4B,sm(-.45,.5,m+.35*(s-.5)));c=mix(c,#8CC862,sm(.55,1,w)*.25+sm(.75,1,t)*.15);
float cl=sm(.10,.32,fbm(vector(M[0]*2.4-w*1.0,t*4.5-w*1.4,s*13),4)+.10*(s-.5))*step(.35,s);c=mix(c,mix(#E6E2A4,#C9DB86,sm(0,.5,m2+.2)),cl*.82);
c=mix(c,#B9D98C,ner*.75);c=mix(c,c*1.22,ve*.55);c=mix(c,c*.86,sm(-.1,.4,m2)*.4);
cor=c;rug=.36+.10*m2+.08*ve;alt=(-.010*ner-.006*ve+.004*m2)*1.;'''
def folha3(m,b,az,el,L,W,cai,tor,sem):
    'folha em coracao: nervura central arqueada, abas em V suave, borda ondulada, com espessura'
    nt,ns=9,6;h=V((math.cos(az),math.sin(az),0));lado=V((-math.sin(az),math.cos(az),0));up=V((0,0,1));C_=[];
    for i in range(nt+1):t=i/nt;C_.append(V(b)+h*(L*t*math.cos(el)*(1-.10*cai*t))+up*(L*(t*math.sin(el)-cai*t*t*.62)))
    vs=[];ms=[];no=[]
    for i in range(nt+1):
        t=i/nt;T=(C_[min(i+1,nt)]-C_[max(i-1,0)]).normalized();q=Matrix.Rotation(tor*t,3,T)@lado;n=q.cross(T)*-1;n=n if n.z>0 or cai>1.2 else n
        if (T.cross(q)).z<0:n=-T.cross(q)
        else:n=T.cross(q)
        a=t*1.0;larg=W*max(.0,(math.sin(math.pi*min(1,a**.60))**.72)*(1-.18*a)+(.02 if 0<i<nt else 0));rec=L*.13*math.exp(-(t/.12)**2)
        for j in range(ns+1):
            s=j/ns*2-1;w=abs(s);on=.035*math.sin(t*9+s*2+sem*20)*w*w+.02*math.sin(t*17+sem*9)*w**3
            vs.append(C_[i]+q*(s*larg)+n*(.30*larg*w**1.25-.20*larg*w**3+on*W*2.)-T*(rec*math.sin(w*math.pi*.5)*1.));ms.append((s,t,sem));no.append(n)
    N=len(vs);e=.011;k=ns+1
    f=[(i*k+j,i*k+j+1,(i+1)*k+j+1,(i+1)*k+j)for i in range(nt)for j in range(ns)];g=[tuple(x+N for x in q[::-1])for q in f]
    bd=[(0*k+j)for j in range(ns+1)]+[i*k+ns for i in range(1,nt+1)]+[nt*k+j for j in range(ns-1,-1,-1)]+[i*k for i in range(nt-1,0,-1)];bo=[(bd[(i+1)%len(bd)],bd[i],bd[i]+N,bd[(i+1)%len(bd)]+N)for i in range(len(bd))]
    o=malha([v+n*e for v,n in zip(vs,no)]+[v-n*e for v,n in zip(vs,no)],f+g+bo,m,'folha',masc=ms+ms,vira=True);o.data.set_sharp_from_angle(angle=1.2);return C_[0]
@peca('planta',1024,dist=1.)
def _():
    barro=osl('''float m=fbm(Q*1.6,4);float g=fbm(Q*9,3);float sal=sm(.12,.55,fbm(vector(Q[0]*1.4,Q[1]*1.4,Q[2]*2.6)+vector(6),5)+.25*sm(.5,.0,Q[2])-.05);float ran=sin(Q[2]*52+1.5*sn(Q*1.5));
color c=mix(#B9623E,#D98C62,sm(-.45,.5,m+.4*g));c=mix(c,#E9C9AC,sal*.55);c=mix(c,#E8AE88,quina*.5);cor=c;rug=.86-.06*sal;alt=.0030*ran+.004*g-.004*sm(.3,.6,g);''','barro',quina=.06)
    torno(enxuga(bez([(0,.05),(.62,.05,.03),(.66,0,.02),(.74,0,.05),(.80,.10,.06),(.995,1.16,.06),(1.00,1.22,.03),(1.09,1.235,.04),(1.115,1.30,.05),(1.12,1.54,.06),(1.08,1.60,.05),(1.02,1.60,.05),(.97,1.50,.05),(.94,1.36)],6)),barro,48)
    terra=osl('float d1,d2,id;cel(Q*7,1,d1,d2,id);float f=fbm(Q*5,4);float pe=sm(.42,.30,d1)*step(.72,id);cor=mix(mix(#3B2A1F,#5E4431,sm(-.4,.5,f)),mix(#A48E74,#D8CCB6,id),pe*.8);rug=.95;alt=.03*f+.035*sm(.5,.1,d1)*(.5+id);','terra')
    torno([(.97,1.40),(.8,1.42),(.5,1.45),(.25,1.47),(0,1.48)],terra,28,def_=lambda p:(p.x,p.y,p.z+.025*noise.noise(p*4)))
    F=osl(FOLHA,'folha');cau=osl('cor=mix(#5E9A45,#8DBB5E,un(Q*5));rug=.5;alt=0;','caule');g=random.Random(11)
    AZ=[(i*2.39996)for i in range(24)]
    for i,a in enumerate(AZ):
        k=i/23;r0=.10+.42*k;el=1.25-1.35*k+g.uniform(-.12,.12);alt=.86*(1-k)**1.1+.26+g.uniform(-.08,.08);L=.80+.30*math.sin(k*2.6)+g.uniform(-.08,.08);W=L*g.uniform(.38,.45);al=.18+.50*k
        b0=V((r0*.6*math.cos(a),r0*.6*math.sin(a),1.44));b1=V((al*math.cos(a),al*math.sin(a),1.50+alt*.95));me=b0.lerp(b1,.55)+V((0,0,.16+.12*k));varre(curva([b0,me,b1],3),lambda t:.034-.012*t,cau,k=6,topo=False)
        folha3(F,b1,a+g.uniform(-.25,.25),min(.95,el*.72+.12),L,W,.35+.45*k+g.uniform(-.1,.1),g.uniform(-.35,.35),g.random())
# ---- radio de pilha
@peca('radio',1024,dist=.9)
def _():
    cor=esm('#D9775A',.26,1.,f='#8A4A38',quina=.07);cre=plastico('#F3E7CC',.40,.05);cr=cromo('#D9DBDC',.18)
    macio(rr(3.2,2.0,.46,9),1.0,cor,loc=(0,0,1.0),rot=FR,b=.13,b2=.16,seg=5,coroa=.02)
    varre([(x,-.985,z+1.0)for x,z in rr(3.0,1.80,.38,8)],.026,cr,k=8,fecha=True)
    gr=osl('''float x=Q[0]+.66;float z=Q[2]-1.0;float a=x*34;float b=z*34;float t=sin(a)*sin(b);float t2=sin(a*2+1)*.3;color c=mix(#5E4432,#C9A877,sm(-.5,.7,t+t2*.5+.3*sn(Q*3)));float d=hypot(max(fabs(x)-.44,0),max(fabs(z)-.40,0))-.18;float bo=sm(-.05,.0,d);cor=mix(c,#F3E7CC,bo);rug=mix(.9,.4,bo);alt=.012*t*(1-bo);''','grade')
    macio(rr(1.42,1.38,.24,7),.05,gr,loc=(-.66,-.985,1.0),rot=FR,b=.03,b2=.01,seg=3);varre([(x-.66,-1.035,z+1.0)for x,z in rr(1.42,1.38,.24,7)],.034,cre,k=8,fecha=True)
    for i in range(5):macio(rr(1.16,.050,.024,3),.035,cre,loc=(-.66,-1.03,.62+i*.19),rot=FR,b=.012,b2=.0,seg=2,aneis=2)
    # visor com escala de estacoes
    vi=osl('''float x=Q[0]-.86;float z=Q[2]-1.52;color c=mix(#FFF3CF,#FFE3A0,sm(-.1,.1,z));float tr=x*15;float k=tr-floor(tr+.5);float lo=fabs(floor(tr+.5)/5-floor(floor(tr+.5)/5+.5))<.01?.085:.050;float ri=sm(.10,.04,fabs(k))*step(z,.055)*step(.055-lo,z);c=mix(c,#5B3E2C,ri);c=mix(c,#5B3E2C,sm(.008,.003,fabs(z-.060)));c=mix(c,#D8402F,sm(.014,.008,fabs(x-.12)));cor=c;rug=.10;alt=0;''','visor')
    macio(rr(1.02,.34,.08,5),.05,vi,loc=(.86,-.985,1.52),rot=FR,b=.03,b2=.01,seg=3);varre([(x+.86,-1.02,z+1.52)for x,z in rr(1.02,.34,.08,5)],.024,cr,k=7,fecha=True)
    for x,r in((.62,.29),(1.16,.19)):
        def g(p,r=r):q=math.hypot(p.x,p.y);k=1+(.030*math.cos(math.atan2(p.y,p.x)*18) if q>r*.9 and .04<p.z<.15 else 0);return p.x*k,p.y*k,p.z
        torno(enxuga(bez([(r+.03,0),(r+.03,.02,.01),(r,.03,.01),(r,.17,.03),(r*.80,.195,.03),(r*.70,.175,.02),(0,.185)],4)),cre,72,loc=(x,-1.0,.82),rot=FR,def_=g);macio([(-.016,0),(.016,0),(.016,r*.55),(-.016,r*.55)],.012,osl('cor=#D8402F;rug=.4;','pt'),b=.004,seg=1,aneis=1,loc=(x,-1.183,.82+r*.12),rot=(math.pi/2,-.5,0))
    # alca, antena e pes
    varre(curva([(-1.25,-.5,1.92),(-1.24,-.5,2.14),(-1.0,-.5,2.30),(0,-.5,2.34),(.75,-.5,2.30),(.98,-.5,2.14),(.99,-.5,1.92)],6),.075,cre,k=12,seco=lambda a,t:(math.cos(a)*1.7,math.sin(a)*.8),cima=(0,0,1))
    A0=V((1.30,-.18,1.95));A1=V((2.0,.18,3.86));
    torno(bez([(.10,-.02),(.10,.05,.02),(.06,.09,.02),(0,.09)],4),cr,20,loc=(1.30,-.18,1.97))
    for t0,t1,r in((0,.38,.040),(.36,.70,.030),(.68,1,.020)):varre([A0.lerp(A1,t0),A0.lerp(A1,t1)],r,cr,k=8)
    o=ball(lambda p:p*.052,12,8);add(o,'pta',cr,A1)
    for x in(-1.1,1.1):
        for y in(-.25,-.75):torno([(0,0),(.10,0),(.12,.04),(.12,.08)],osl('cor=#3A2E28;rug=.8;','pe'),14,loc=(x,y,0))
# ---- puxador do ziper
@peca('puxador',512,dist=.4)
def _():
    la=osl(CROMO_LATAO,'latao');v=esm(VERM,.24,.0,quina=.04)
    f=lambda p:su(extr(poli_rr(p[:,0]/(1+.12*np.clip(p[:,1]*2,-1,1)),p[:,1],.56,.5,.16),p[:,2],.15,.055),np.maximum(np.hypot(np.hypot(p[:,1]*.62,p[:,2]-.15)-.115,p[:,0])-.052,-p[:,2]),.05)
    implicita(f,(-.36,-.30,-.02),(.36,.30,.36),la,.014,2600)
    varre([(.115*math.cos(i/24*TAU),-.30+.175*math.sin(i/24*TAU),.215+.02*math.sin(i/24*TAU))for i in range(24)],.034,la,k=8,fecha=True)
    def g(p):
        x,y,z=p.T;t=np.clip((y+1.25)/.92,0,1);w=.34+.05*np.cos(t*5.5)-.05*t;d=extr(poli_rr(x*.34/w,y+.79,.34,.92,.16),z-.13,.125,.052);d=ss(d,np.hypot(x,y+.455)-.060,.02)
        for i in range(5):d=su(d,capsula(p,(-.10,-.80-i*.085,.250),(.10,-.80-i*.085,.250),.018),.02)
        return d
    implicita(g,(-.26,-1.32,.09),(.26,-.28,.31),v,.0125,3600)
CROMO_LATAO='float m=fbm(Q*3,3);float ri=fbm(vector(Q[0]*8,Q[1]*50,Q[2]*20),3);cor=#EDBE5C*(1+.06*m);metal=.5;rug=.24+.07*m+.05*ri;alt=0;'
# ---- cortador de estrela
@peca('cortador',512,dist=.5)
def _():
    c=osl('float s=fbm(vector(Q[0]*5+Q[1]*5,Q[2]*50,1),3);float m=fbm(Q*2,3);cor=#D0D8DD*(1+.05*s);metal=.55;rug=.22+.08*s+.05*m;alt=.0008*s;','inox');P=[V((x*1.10,y*1.10))for x,y in ESTRELA];n=len(P);R=[]
    for i in range(n):
        a=P[i]-P[i-1];b=P[(i+1)%n]-P[i];t=(a.normalized()+b.normalized()).normalized();nn=V((t.y,-t.x));R.append([(*(P[i]+nn*d),z)for d,z in((.0,0),(.017,.045),(.017,.33),(.017,.62),(-.017,.62),(-.017,.33),(-.017,.045))])
    loft(R,c,volta=True,ang=.5)
    v=plastico(VERM,.30,0);varre([(p.x,p.y,.618)for p in P],.060,v,k=12,fecha=True,seco=lambda a,t:(math.cos(a),math.sin(a)))
# ---- tabua de corte: ripas coladas, topo de fibra aparente nas pontas, bordas gastas e marcas de faca
@peca('tabua',1024,dist=.9)
def _():
    m=osl('float fx=floor((Q[1]+2.45)/.70);float id=noise("hash",fx+.5);float id2=noise("hash",fx+7.5);float id3=noise("hash",fx+3.1);'+MAD+'''
c*=mix(.93,1.07,id2);c=mix(c,c*color(1.03,.96,.88),id3);float esc_=(fx==1||fx==5)?1:0;c=mix(c,c*color(.50,.40,.34)*1.05,esc_);float topo_=sm(.55,.85,fabs(Nn[0]));c=mix(c,c*.72,topo_);float jf=(Q[1]+2.45)/.70;float jn=linha(jf-floor(jf+.5),.012)*step(.01,jf)*step(jf,6.99);c=mix(c,c*.55,jn*.7);
float cima=step(.6,Nn[2])*sm(2.9,1.8,fabs(Q[0]))*sm(2.3,1.4,fabs(Q[1]));float c1=sm(.50,.60,sn(vector(Q[0]*.55+Q[1]*.20,Q[1]*24-Q[0]*3.6,1)));float c2=sm(.52,.62,sn(vector(Q[0]*24+Q[1]*6,Q[1]*.6,5)));float cor_=clamp(c1+c2,0,1)*cima;c=mix(c,$a*1.05,cor_*.45);
c=mix(c,$a*1.10,quina*.30);float um=sm(.15,.5,fbm(Q*.8+vector(11),3))*cima;c=mix(c,c*.93,um);cor=c;rug=$r+.07*tar+.05*fio+.18*topo_+.06*cor_;alt=alt*(1-.6*topo_)-.010*jn-.007*cor_;''','tabua',quina=.10,a='#EFD2A2',b='#C99A62',e='Q[0],Q[1],Q[2]',k=8.5,r=.50,h=.45,s='id*17,id*9,id*4',o=.3)
    def f(p):
        x,y,z=p.T;g=.012*ondas(p*[1,1,.3],1.3,2,4);d=extr(poli_rr(x,y,6.2,4.9,.62)+g*.6,z,.30,.115);return ss(d,poli_rr(x-2.35,y-1.95,.9,.34,.165),.06)
    implicita(f,(-3.2,-2.55,-.06),(3.2,2.55,.36),m,.036,7000)
# ---- faca sem ponta: lamina com desbaste, gola e cabo com rebites
@peca('faca',1024,dist=.5)
def _():
    fio=osl('''float s=fbm(vector(Q[0]*46,Q[2]*1.2,1),3);float ds=M[0];float sl=fbm(vector(Q[0]*1.4,Q[2]*52,3),3);float m=fbm(Q*2,3);cor=#C9D2D8*(1+.05*mix(s,sl,ds));cor=mix(cor,#EEF2F4,ds*.7);metal=.55;rug=mix(.26+.07*s,.13+.05*sl,ds)+.03*m;alt=.0009*s*(1-ds);''','lamina')
    R=[];ms=[]
    xs=[-1.62,-1.5,-1.2,-.8,-.4,0,.4,.8,1.0]+[1.2+.28*math.sin(a)for a in np.linspace(-.75,1.50,16)][1:]
    for x in xs:
        k=max(0,1-((x-1.2)/.28)**2)**.5 if x>1.2 else 1;z0=(.30-.30*(max(0,1-((x-.98)/.50)**2)**.5)) if x>.98 else 0;z1=.60-.010*max(0,x)-(.30*(1-max(0,1-((x-1.02)/.46)**2)**.5) if x>1.02 else 0)
        if x>1.47:z0,z1=.285,.315
        h=z1-z0;e=.030*(1-.35*max(0,x)/1.5);b=z0+min(.17,h*.36);R.append([(x,-y,z)for y,z in((.0025,z0),(e*.86,b),(e*.86,b+.004),(e,z0+h*.72),(e*.72,z1),(-e*.72,z1),(-e,z0+h*.72),(-e*.86,b+.004),(-e*.86,b),(-.0025,z0))])
    n=len(R[0]);o=loft(R,fio,'lam',ang=.11);a=o.data.attributes.new('masc','FLOAT_VECTOR','POINT');mv=np.zeros((len(o.data.vertices),3),'f4')
    for i in range(len(R)):
        for j in(0,1,8,9):mv[i*n+j,0]=1
    a.data.foreach_set('vector',mv.ravel())
    ca=esm(VERM,.24,.35,f='#B8402F',quina=.05);top=curva([(-1.60,.565),(-2.0,.585),(-2.5,.560),(-3.0,.600),(-3.22,.560),(-3.34,.44)],6);bai=curva([(-3.345,.36),(-3.30,.22),(-3.17,.125),(-2.95,.100),(-2.55,.150),(-2.15,.095),(-1.80,.110),(-1.60,.135)],6);P=[(p.x,p.y)for p in top[::1]]+[(p.x,p.y)for p in bai];P=P if sum(P[i-1][0]*P[i][1]-P[i][0]*P[i-1][1]for i in range(len(P)))>0 else P[::-1];d2=poli2(P)
    implicita(lambda p:extr(d2(p[:,[0,2]]),p[:,1]+.15,.30,.125),(-3.44,-.22,.02),(-1.52,.22,.68),ca,.021,3800)
    cr=cromo('#D6DDE2',.16);implicita(lambda p:caixa(p,(-1.555,0,.345),(.080,.135,.235),.055),(-1.70,-.20,.05),(-1.42,.20,.64),cr,.018,900)
    for x in(-2.05,-2.55,-3.0):
        for s in(-1,1):torno(bez([(.062,0),(.062,.012,.006),(.045,.020,.01),(0,.022)],3),cr,20,loc=(x,s*-.146,.345),rot=(s*math.pi/2,0,0))
