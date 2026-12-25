# O dia de passeio: mel, barrinha de aveia, pera, amoras, cenoura e maracuja; o bone, o cracha e a lupa.
from comida4 import *
from materiais import PLAS
def pts_fib(n,ini=0.):
    'n direcoes bem espalhadas na esfera'
    i=np.arange(n)+.5;z=1-2*i/n;a=i*2.399963+ini;r=np.sqrt(1-z*z);return np.stack([r*np.cos(a),r*np.sin(a),z],1).astype('f4')
def bolas(p,C_,R_,k):
    'uniao suave de muitas elipsoides; devolve distancia e o indice da mais perto'
    d=np.full(len(p),9.,'f4');q=np.full(len(p),9.,'f4');ix=np.zeros(len(p),int)
    for i,(c,r)in enumerate(zip(C_,R_)):e=elips(p,c,r)if np.ndim(r)else np.linalg.norm(p-np.asarray(c,'f4'),axis=1)-r;m=e<q;ix[m]=i;q=np.minimum(q,e);d=su(d,e,k)
    return d,ix
# ---------------------------------------------------------------- pera deitada, com o cabinho para +x
def f_pera(p):
    d=elips(p,(-.48,0,.565),(.64,.575,.565));d=su(d,elips(p,(.26,0,.470),(.52,.385,.385)),.26);d=su(d,np.linalg.norm(p-np.array([.62,0,.440],'f4'),axis=1)-.265,.12)+.012*ondas(p,2.1,2,3)
    d=ss(d,np.linalg.norm(p-np.array([-1.19,0,.575],'f4'),axis=1)-.125,.09);d=ss(d,np.linalg.norm(p-np.array([.945,0,.465],'f4'),axis=1)-.075,.06);return si(d,-p[:,2],.04)
PERA_='''
float g=fbm(Q*1.5+vector(3),4);float g2=fbm(Q*5+vector(8),4);vector dv=normalize(vector(.0,Q[1],Q[2]-.52));float ros=sm(.10,1.05,dot(dv,normalize(vector(0,-.55,.84)))+.55*g+.14*g2-.10*Q[0]);
float pin=poco(Q*8.5+vector(2),.035,.085,.62);float pin2=poco(Q*17,.05,.12,.40);float cab=sm(.42,.05,hypot(Q[0]-.90,hypot(Q[1],Q[2]-.46))+.10*g2);float fun=sm(.34,.06,hypot(Q[0]+1.10,hypot(Q[1],Q[2]-.57))+.10*g2);
color c=mix(#A8B23A,#DDC94F,sm(-.45,.45,g+.35*g2-.30*Q[0]));c=mix(c,#E0702F,ros*.62);c=mix(c,#C9402A,sm(.62,1.0,ros)*.45);c=mix(c,mix(#7E7326,#F2DE86,ros),pin*.62);c=mix(c,#8A7A2C,pin2*.20);c=mix(c,#8F6A2C,max(cab,fun)*.70);
'''
@peca('pera',1024,dist=.6,folga=True)
def _():
    implicita(f_pera,(-1.22,-.68,-.05),(1.0,.68,1.22),osl(PERA_+'cor=c;rug=.33+.06*g2+.20*max(cab,fun);alt=.006*g2*max(cab,fun)-.002*pin;'+FUNDA.replace('.70','.80'),'pera'),.030,6500)
    ta=osl('float g=fbm(vector(Q[0]*4,Q[1]*18,Q[2]*18),3);cor=mix(#5E4222,#8F6B3A,sm(-.4,.4,g));rug=.8;alt=.006*g;','cabo');varre(curva([(.84,.0,.450),(.95,.0,.485),(1.06,.02,.560),(1.13,.05,.665)],7),lambda t:.036+.018*t**3,ta,k=10)
    se=osl('float g=fbm(Q*12,3);cor=mix(#4A371C,#77592C,sm(-.4,.4,g));rug=.9;alt=.006*g;','sepala')
    for i in range(5):
        a=i/5*TAU+.3;b=V((-1.075,.045*math.cos(a),.575+.045*math.sin(a)));varre([b,b+V((-.045,.040*math.cos(a),.040*math.sin(a))),b+V((-.055,.085*math.cos(a+.2),.085*math.sin(a+.2)))],lambda t:.022*(1-.6*t),se,k=6)
MORD=[(-.05,-.62,.62,.42),(-.02,-.10,1.10,.44),(.05,.55,.80,.42),(.36,-.34,.78,.30),(.34,.36,.60,.30),(-.42,.42,1.06,.34),(-.40,-.42,1.02,.35),(.10,-.60,.18,.36),(.06,.62,.24,.36),(-.44,-.72,.42,.30),(-.42,.74,.46,.30)]
@peca('pera_miolo',512,dist=.4,folga=True)
def _(): # o que sobra de quem comeu tudo: as duas pontas, o meio fininho e o cabinho
    def f(p):
        d=f_pera(p)
        for x,y,z,r in MORD:d=ss(d,np.linalg.norm(p-np.array([x,y,z],'f4'),axis=1)-r,.018)
        return d
    m=osl(PERA_+'''float w=fbm(Q*7,4);color k=mix(#F6EBC0,#EBD79A,sm(-.4,.4,w));k=mix(k,#C99B55,sm(.05,.5,fbm(Q*3+vector(5),3))*.45);cor=mix(c,k,M[0]);rug=mix(.36,.42,M[0]);alt=.012*w*M[0];'''+FUNDA.replace('.70','.82'),'miolo')
    implicita(f,(-1.22,-.68,-.05),(1.0,.68,1.22),m,.026,5200,masc=m1(lambda v,n:f_pera(v)<-.016))
    ta=osl('float g=fbm(vector(Q[0]*4,Q[1]*18,Q[2]*18),3);cor=mix(#5E4222,#8F6B3A,sm(-.4,.4,g));rug=.8;alt=.006*g;','cabo');varre(curva([(.84,.0,.450),(.95,.0,.485),(1.06,.02,.560),(1.13,.05,.665)],7),lambda t:.036+.018*t**3,ta,k=10)
    s=osl('cor=#3A2413;rug=.25;','semente')
    for x,y,z,a in((-.10,-.16,.56,.4),(.04,.13,.60,-.5),(-.02,-.02,.72,.1)):add(ball(lambda p:V((p.x*.075,p.y*.042,p.z*.036)),12,8),'s',s,(x,y,z),(0,.2,a))
# ---------------------------------------------------------------- amora: muitos gominhos numa so fruta
@peca('amora',512,dist=.22,folga=True)
def _():
    D=pts_fib(52,.4);g=np.random.default_rng(6);C_=[];R_=[];k_=[]
    for d in D:
        d=np.array([d[2],d[0],d[1]]);e=np.array([.385,.315,.300])*g.uniform(.96,1.05)
        if d[0]<-.93:continue
        c=d*e*(1-.12*max(0,d[0]));C_.append((c[0]+.02,c[1],max(c[2]+.405,.118)));R_.append(g.uniform(.112,.142));k_.append(g.random())
    k_=np.array(k_);C2=np.array(C_)
    f=lambda p:np.minimum(bolas(p,C_,R_,.012)[0],elips(p,(.02,0,.405),(.36,.29,.28)))
    def masc(v,n):
        i=bolas(v,C_,R_,.012)[1];h=((v-C2[i])/np.array(R_)[i][:,None]*n).sum(1);return np.stack([k_[i],np.clip(h,0,1),v[:,0]*0],1)
    m=osl('''float g=fbm(Q*6+vector(3),3);color c=mix(#33113F,#551A4C,M[0]);c=mix(c,#8E1D43,sm(.80,.97,M[0])*.75);c=mix(c,#6B2A6E,sm(.75,1.,M[1])*.28*sm(.2,1.,Nn[2]));c=mix(#16060F,c,sm(.35,.85,M[1]));cor=c;rug=.17+.10*un(Q*9);alt=.003*g;'''+FUNDA.replace('.70','.88'),'amora')
    implicita(f,(-.56,-.50,-.03),(.56,.50,.90),m,.019,3600,masc=masc)
    v=osl('float g=fbm(Q*9,3);cor=mix(#7FA146,#B9CC7A,sm(-.4,.4,g));rug=.7;alt=.004*g;'+FUNDA,'sepala')
    for i in range(5):
        a=i/5*TAU+.5;b=V((-.375,.06*math.cos(a),.405+.06*math.sin(a)));varre([b,b+V((-.05,.10*math.cos(a),.10*math.sin(a))),b+V((-.03,.20*math.cos(a),.20*math.sin(a)))],lambda t:.045*(1-.75*t),v,k=8,seco=lambda a,t:(math.cos(a),math.sin(a)*.4))
# ---------------------------------------------------------------- cenoura: inteira (sem casca: a casca e do sombreador), palitos e pontas. Eixo em x, a ponta fina para +x
def r_cen(x):t=np.clip((x+2.2)/4.4,0,1);return (.475-.135*t**1.3-.02*np.exp(-((t-.0)/.03)**2))*np.sqrt(np.clip(1-np.clip((t-.86)/.14,0,1)**2.2,0.0004,1))*np.sqrt(np.clip(1-np.clip((.045-t)/.045,0,1)**2*.75,.05,1))
CEN='''float an=atan2(Q[1],Q[2]);float g=fbm(Q*1.6+vector(4),4);float ane=fbm(vector(Q[0]*7,cos(an)*.8,sin(an)*.8),3);float fi=fbm(vector(Q[0]*1.4,Q[1]*16,Q[2]*16),3);color c=mix(#F0761A,#FF9A33,sm(-.45,.5,g+.35*fi));c=mix(c,#FFB45A,sm(.15,.55,ane)*.28);c=mix(c,#D9560C,sm(.12,.5,-ane)*.35);'''
@peca('cenoura',1024,dist=.5,folga=True)
def _():
    def f(p):
        x,y,z=p.T;r=np.hypot(y,z);a=np.arctan2(y,z);d=(r-r_cen(x)-.010*np.sin(x*9+2*np.sin(a))*np.exp(-((x+.3)/1.8)**2)-.012*ondas(p,2.2,2,5))*.92;return np.maximum(d,np.abs(x)-2.205)
    implicita(f,(-2.28,-.56,-.56),(2.28,.56,.56),osl(CEN+'cor=c;rug=.34+.10*fi;alt=.007*ane+.004*fi;'+FUNDA.replace('.70','.80'),'cen'),.032,6000)
    v=osl('float g=fbm(vector(Q[0]*3,Q[1]*16,Q[2]*16),3);cor=mix(#6E8F2E,#B7C96A,sm(-.4,.5,g+.5*(-2.2-Q[0])));rug=.75;alt=.010*g;'+FUNDA,'talo')
    for i,(a,r,l)in enumerate(((0,0,.34),(.6,.12,.30),(2.0,.13,.22),(3.3,.12,.33),(4.6,.13,.26),(5.5,.17,.18))):y,z=r*math.cos(a),r*math.sin(a);varre([(-2.12,y*.8,z*.8),(-2.22,y,z),(-2.2-l,y*1.5,z*1.5)],lambda t:.055-.012*t,v,k=8)
def palito(s,mord=False):
    g=np.random.default_rng(s);a=g.uniform(-.02,.02);h=[.180,.175][s%2];w=[.250,.255][s%2]
    def fora(p):
        x,y,z=p.T;t=(x+1.16)/2.32;k=1-.10*t;y=y+a*x+.012*np.sin(x*2+s);top=h*2*k+.035*(1-(y/w)**2);d=np.maximum(np.maximum(np.abs(y)-w*k,-z),z-top)*.9;return si(si(np.abs(x)-1.16,np.maximum(np.abs(y)-w*k,-z),.045),z-top,.060)+.006*ondas(p,6,2,s)
    f=fora
    if mord:f=lambda p:ss(ss(fora(p),np.linalg.norm(p-np.array([1.02,-.10,.30],'f4'),axis=1)-.26,.02),np.linalg.norm(p-np.array([1.10,.20,.20],'f4'),axis=1)-.25,.02)
    m=osl('''float g=fbm(Q*2.2+vector($s),4);float fi=fbm(vector(Q[0]*1.2,Q[1]*17,Q[2]*17)+vector($s),4);float mi=sm(.13,.03,Q[2]+.05*g)*step(.0,1);color c=mix(#EE7016,#FF972F,sm(-.45,.5,g+.4*fi));c=mix(c,#FFC36B,mi*.55);c=mix(c,#FFB347,linha(Q[2]-.155-.02*g,.020)*.45);c=mix(c,#FFD08A,sm(1.10,1.16,fabs(Q[0]))*.35);c=mix(c,#FFB65C,M[0]*.45);cor=c;rug=.27+.10*fi;alt=.006*fi+.012*M[0]*fbm(Q*14,3);'''+FUNDA.replace('.70','.80'),'palito',s=s*3+1)
    implicita(f,(-1.24,-.36,-.04),(1.24,.36,.48),m,.024,1500,masc=m1(lambda v,n:fora(v)<-.012)if mord else None)
for s in range(2):peca('palito_cenoura%d'%s,512,dist=.3,folga=True)(lambda s=s:palito(s))
peca('cenoura_mordida',512,dist=.3,folga=True)(lambda:palito(0,True))
def pontas(l):
    CORTE='''float ro=hypot(Q[1],Q[2]);float ra=fbm(vector(cos(an)*7,sin(an)*7,ro*3),3);color k=mix(#FFA63E,#F58A22,sm(.10,.22,ro+.03*ra));k=mix(k,#FFC878,linha(ro-.20-.03*ra,.03)*.7);c=mix(c,k,M[0]);'''
    lo_,hi_,cx=((-2.2,-1.32,-1.76),(1.20,2.2,1.70),(-1.32,1.20,-.06))[l]
    def f(p):
        q=p+np.array([cx,0,0],'f4');x,y,z=q.T;d=(np.hypot(y,z)-r_cen(x)-.010*ondas(q,2.2,2,5))*.92;return np.maximum(si(d,(x-hi_)if l==0 else(lo_-x)if l==1 else np.maximum(x-hi_,lo_-x),.012),np.abs(x)-2.19)
    m=osl(CEN+CORTE+'cor=c;rug=.34;alt=.005*ane;'+FUNDA.replace('.70','.80'),'pt');w_=1.36 if l==2 else .62;implicita(f,(-w_,-.56,-.56),(w_,.56,.56),m,.028,2600 if l==2 else 1500,masc=m1(lambda v,n:(np.abs(n[:,0])>.8)&((v[:,0]>.3)if l==0 else(v[:,0]<-.3)if l==1 else(np.abs(v[:,0])>1.2))))
    if l==0:
        v=osl('float g=fbm(vector(Q[0]*3,Q[1]*16,Q[2]*16),3);cor=mix(#6E8F2E,#B7C96A,sm(-.4,.5,g+.5));rug=.75;alt=.010*g;'+FUNDA,'talo')
        for a,r,l_ in((0,0,.34),(.6,.12,.30),(2.0,.13,.22),(3.3,.12,.33),(4.6,.13,.26),(5.5,.17,.18)):y,z=r*math.cos(a),r*math.sin(a);varre([(-.36,y*.8,z*.8),(-.46,y,z),(-.44-l_,y*1.5,z*1.5)],lambda t:.055-.012*t,v,k=8)
for l,n in((0,'cenoura_topo'),(1,'cenoura_ponta'),(2,'cenoura_meio')):peca(n,512,dist=.3,folga=True)(lambda l=l:pontas(l))
# ---- descascador: a lamina fica na origem e o cabo vai para +x
@peca('descascador',512,dist=.5,folga=True)
def _():
    cr=cromo(r=.18);ve=osl(PLAS+'''float r=linha(fabs(Q[0]-1.75)-.02,.0);''','cabo',quina=.03,c='#D8452F',r=.34)
    P=curva([(.55,0,.34),(1.0,0,.36),(1.7,0,.33),(2.45,0,.27)],8);varre(P,lambda t:.150+.045*math.sin(math.pi*min(1,t*1.1))-.02*t,ve,k=20,seco=lambda a,t:(math.cos(a)*1.25,math.sin(a)*.78))
    for s in(-1,1):varre(curva([(.62,s*.06,.34),(.42,s*.30,.33),(.18,s*.47,.26),(.0,s*.50,.16),(-.07,s*.50,.09)],7),.052,cr,k=10)
    vs=[];fs=[];N=20 # lamina: arco suave, com a fenda por onde a fita passa
    for (a,b)in((-.115,-.030),(.022,.115)):
        for l in(0,1):
            k0=len(vs)
            for i in range(N+1):
                y=(i/N*2-1)*.485
                for x in(a,b):vs.append((x,y,.075+.05*(1-((x)/.12)**2)*.6+(.012 if l==0 else 0)))
            for i in range(N):q=[k0+i*2,k0+i*2+1,k0+i*2+3,k0+i*2+2];fs.append(q if l==0 else q[::-1])
    malha(vs,fs,osl('float r=fbm(vector(Q[0]*3,Q[1]*40,1),3);cor=#DDE2E5*(1+.05*r);metal=.6;rug=.16+.05*r;','lamina'),'lam')
# ---------------------------------------------------------------- mel: o vidro baixo, a tampa, o pegador e a forma comprida
@peca('vidro_mel',512,dist=.8,folga=True)
def _():
    pf=bez([(0,.07),(.50,.07,.04),(.60,.0,.04),(.75,.0,.06),(.848,.09,.08),(.852,.56,.14),(.800,.735,.10),(.700,.800,.04),(.700,.825,.02),(.728,.840,.012),(.728,.868,.012),(.700,.885,.012),(.700,.905,.012),(.728,.920,.012),(.728,.948,.012),(.698,.965,.02),(.698,.990,.02),(.668,1.005,.015),(.640,.990,.015),(.640,.83,.05),(.735,.715,.10),(.785,.545,.12),(.785,.16,.08),(.70,.105,.05),(0,.105)],5)
    torno(enxuga(pf,.0015,.25),osl('cor=#CFE6E6;rug=.05;alt=.0025*fbm(Q*1.6,3);','vidro'),64,ang=1.0)
@peca('vidro_mel_tampa',512,dist=.5,folga=True)
def _():
    m=osl('''float r=hypot(Q[0],Q[1]);float g=fbm(Q*1.4,3);float up=step(.5,Nn[2])*step(.18,Q[2]);
/* favo estampado em volta, e uma abelha no meio */
float hx=Q[0]*5.2,hy=Q[1]*5.2;float q=hy/.866;float i0=floor(q+.5);float ox=.5*(i0-2*floor(i0/2));float cx=hx-floor(hx-ox+.5)-ox;float cy=(q-i0)*.866;float he=max(fabs(cx),fabs(cx)*.5+fabs(cy)*.866);float fav=sm(.40,.46,he)*sm(.34,.40,r)*sm(.62,.56,r);
color c=#EFB02E*(1+.04*g);c=mix(c,#FFD777,quina*.35);c=mix(c,#C97F12,fav*up*.75);
float bx=Q[0],by=Q[1];float cor_=sm(.012,-.006,hypot(bx/1.55,by)-.112);float li=step(.0,sin(bx*46+.9));float asa=min(hypot((bx+.02)/.62,(by-.135)/1.0)-.115,hypot((bx-.115)/.60,(by-.115)/1.0)-.095);c=mix(c,#FFF6DF,sm(.010,-.004,asa)*up);c=mix(c,#3A2412,linha(asa,.012)*up*.8);c=mix(c,mix(#F9D25C,#3A2412,li),cor_*up);c=mix(c,#3A2412,linha(hypot(bx/1.55,by)-.112,.012)*up);
cor=c;rug=.30+.05*g;metal=.10;alt=.004*fav*up;''','tampa',quina=.03)
    def g(p):q=math.hypot(p.x,p.y);a=math.atan2(p.y,p.x);k=1+(.012*math.cos(a*44)if q>.72 and .03<p.z<.20 else 0);return p.x*k,p.y*k,p.z
    torno(enxuga(bez([(.690,.03),(.700,.0,.01),(.768,.0,.02),(.776,.19,.03),(.735,.245,.05),(.62,.252,.02),(.60,.244,.01),(0,.244)],5),.0012,.06),m,132,def_=g,ang=.9)
@peca('pegador',512,dist=.35,folga=True)
def _(): # em pe: a cabeca embaixo, o cabo para cima
    P=[(0,0),(.10,.0,.04),(.17,.05,.04)]
    for i in range(6):z=.07+i*.088;r=.205-.05*abs(i-2.5)/2.5;P+=[(r,z,.018),(r,z+.052,.018),(.115,z+.058,.01),(.115,z+.080,.01)]
    P+=[(.150,.62,.03),(.070,.72,.06),(.058,1.0,.2),(.066,2.0,.3),(.080,2.40,.06),(.092,2.52,.05),(.060,2.62,.04),(0,2.625)]
    torno(enxuga(bez(P,4),.0015,.14),madeira('#D9A866','#A26C36',e='Q[2],Q[0],Q[1]',s=5,quina=.02),32,ang=.9)
@peca('forma_barra',1024,dist=.7,folga=True)
def _():
    m=osl('''float g=fbm(Q*1.1+vector(6),4);float ri=fbm(vector(Q[0]*2.0,Q[1]*40,Q[2]*24),3);float ma=sm(.10,.55,fbm(Q*1.5+vector(8),4));color c=mix(#A9AEB2,#C6CACC,sm(-.4,.5,g+.3*ri));c=mix(c,#8A7F72,ma*.30);c=mix(c,#E6E9EA,quina*.45);cor=c;rug=.30+.08*g+.10*ma+.05*ri;metal=.45*(1-.4*ma);alt=.0016*ri+.002*g;''','lata',quina=.03)
    def f(p):
        x,y,z=p.T;b=np.clip(z/.50,0,1);d2=d_rr(x,y,3.13+.07*b,.72+.07*b,.13);d=extr(d2,z,.50,.03);d=np.maximum(d,-np.maximum(d2+.045,.055-z));per=np.hypot(d_rr(x,y,3.23,.82,.16),z-.485)-.040;return su(d,per,.02)
    implicita(f,(-3.36,-.96,-.04),(3.36,.96,.58),m,.030,8000)
# ---------------------------------------------------------------- maracuja: a metade, a casca vazia, a polpa solta e as sementes
def arilos(n,R,H,sem,z0=0.):
    'gominhos com semente, num monte raso'
    g=np.random.default_rng(sem);C_=[];R_=[]
    for i in range(n):r=R*math.sqrt((i+.5)/n);a=i*2.39996+g.uniform(-.15,.15);k=1-(r/R)**2;C_.append((r*math.cos(a),r*math.sin(a),z0+H*k**.6+g.uniform(-.03,.03)));R_.append((g.uniform(.105,.135),)*2+(g.uniform(.10,.13),))
    return C_,R_
MARA='''float g=fbm(Q*3+vector(5),3);float s=M[1];color p=mix(#E98A0C,#FFC23A,sm(.35,1.,M[2]));p=mix(p,#FFDD7A,sm(.8,1.,M[2])*.35);p=mix(p,#2B2114,s);'''
def m_ari(v,C_,R_,on=None):
    i=bolas(v,C_,R_,.02)[1];c=np.array(C_)[i];q=(v-c)/np.array(R_)[i];d=np.linalg.norm(q[:,:2]*[1.0,1.55],axis=1);s=np.clip((.62-d)/.14,0,1)*(q[:,2]>.1);h=np.clip(q[:,2],0,1);return np.stack([np.ones(len(v))if on is None else on*1.,s if on is None else s*on,h],1)
@peca('maracuja_meia',1024,dist=.5,folga=True)
def _():
    C_,R_=arilos(34,.52,.05,3,.60)
    def casca(p):q=p*np.array([1,1,1.05],'f4');d=np.linalg.norm(q-np.array([0,0,.76],'f4'),axis=1)-.80+.012*ondas(p,2.6,2,3);return si(si(d,-p[:,2],.08),p[:,2]-.735,.03)
    f=lambda p:su(ss(casca(p),elips(p,(0,0,.74),(.665,.665,.30)),.02),np.maximum(bolas(p,C_,R_,.02)[0],np.hypot(p[:,0],p[:,1])-.655),.015)
    def masc(v,n):on=(np.hypot(v[:,0],v[:,1])<.64)&(v[:,2]>.45);return m_ari(v,C_,R_,on)
    m=osl(MARA+'''float r=hypot(Q[0],Q[1]);float pp=poco(Q*11,.05,.12,.55);color k=mix(#E9B72C,#F7D65A,sm(-.4,.5,g));k=mix(k,#C98B1E,pp*.45);k=mix(k,#9BA83A,sm(.30,.04,Q[2]+.1*g)*.5);color w=mix(#FBF3DC,#F3E2B4,sm(-.3,.4,g));w=mix(w,#F2C9A0,sm(.70,.66,r)*.6);float cima=sm(.70,.725,Q[2]);k=mix(k,w,cima*sm(.785,.765,r));cor=mix(k,p,M[0]);rug=mix(.45,.12,M[0]);alt=-.004*pp*(1-M[0]);'''+FUNDA.replace('.70','.80'),'mara')
    implicita(f,(-.90,-.90,-.05),(.90,.90,.92),m,.0275,7000,masc=masc)
@peca('maracuja_vazio',512,dist=.5,folga=True)
def _():
    def fora(p):q=p*np.array([1,1,1.05],'f4');d=np.linalg.norm(q-np.array([0,0,.76],'f4'),axis=1)-.80+.012*ondas(p,2.6,2,3);return si(d,-p[:,2],.08)
    den=lambda p:np.linalg.norm((p-np.array([0,0,.76],'f4'))*np.array([1,1,1.08],'f4'),axis=1)-.665+.012*ondas(p,4,2,5)
    f=lambda p:si(ss(fora(p),den(p),.03),p[:,2]-.735,.03)
    m=osl('''float g=fbm(Q*3+vector(5),3);float pp=poco(Q*11,.05,.12,.55);float fi=pow(1-fabs(fbm(vector(Q[0]*5,Q[1]*5,Q[2]*3),3)),6);color k=mix(#E9B72C,#F7D65A,sm(-.4,.5,g));k=mix(k,#C98B1E,pp*.45);k=mix(k,#9BA83A,sm(.30,.04,Q[2]+.1*g)*.5);color w=mix(#FBF1D8,#F0D3A8,sm(-.3,.4,g));w=mix(w,#E9A24E,fi*.30+sm(.45,.10,Q[2])*.35);cor=mix(k,w,M[0]);rug=mix(.45,.30,M[0]);alt=mix(-.004*pp,.012*fi,M[0]);'''+FUNDA.replace('.70','.80'),'vazio')
    implicita(f,(-.90,-.90,-.05),(.90,.90,.82),m,.030,4200,masc=m1(lambda v,n:den(v)<.04))
@peca('maracuja_polpa',512,dist=.3,folga=True)
def _():
    C_,R_=arilos(46,.62,.20,8,.10);f=lambda p:si(su(bolas(p,C_,R_,.02)[0],elips(p,(0,0,.06),(.66,.66,.20)),.04),-p[:,2],.02)
    implicita(f,(-.82,-.82,-.04),(.82,.82,.50),osl(MARA+'cor=p;rug=.12;alt=.002*g;'+FUNDA.replace('.70','.84'),'polpa'),.026,4200,masc=lambda v,n:m_ari(v,C_,R_))
@peca('maracuja_sementes',256,dist=.2,folga=True)
def _():
    g=np.random.default_rng(4);m=osl('float g=fbm(Q*9,3);cor=mix(#241B10,#4A3A22,sm(-.3,.5,g));rug=.22;','sem')
    for i in range(46):
        r=.56*math.sqrt((i+.5)/46);a=i*2.39996;k=1-(r/.56)**2;add(ball(lambda p:V((p.x*.075,p.y*.050,p.z*.032)),8,5),'s',m,(r*math.cos(a),r*math.sin(a),.04+.10*k*g.random()),(g.uniform(-.4,.4),g.uniform(-.4,.4),g.uniform(0,3.1)))
# ---- peneira de aro, com o cabo para -x; e a tigela de bico que recebe o suco, com o bico para +x
@peca('peneira',1024,dist=.5,folga=True)
def _():
    m=osl('''float a=atan2(Q[1],Q[0]);float r=hypot(Q[0],Q[1]);float tu=Q[0]*17,tv=Q[1]*17;float fu=fabs(tu-floor(tu)-.5),fv=fabs(tv-floor(tv)-.5);float w=max(sm(.24,.36,fu),sm(.24,.36,fv));float al=sm(.24,.5,fu)-sm(.24,.5,fv);float g=fbm(Q*2,3);color c=mix(#4B4A47,#D5D9DB,w);c=mix(c,#F2F4F5,sm(.42,.5,max(fu,fv))*.5);cor=c;metal=.35*w;rug=mix(.7,.28,w);alt=.010*w+.004*al;''','tela')
    pf=[];N=9
    for i in range(N+1):a=i/N*1.18;pf.append((.98*math.sin(a)/math.sin(1.18),-.52+(.52)*(1-math.cos(a))/(1-math.cos(1.18))))
    vs=pf+[(r-.012,z+.030)for r,z in pf[::-1]];torno([(max(r,0),z)for r,z in vs],m,72,ang=1.2)
    cr=cromo(r=.20);varre([(1.0*math.cos(i/56*TAU),1.0*math.sin(i/56*TAU),.015)for i in range(56)],.048,cr,k=10,fecha=True)
    for s in(-1,1):varre(curva([(-.98,s*.16,.02),(-1.35,s*.10,.06),(-1.75,s*.045,.09)],6),.034,cr,k=8)
    varre(curva([(-1.68,0,.09),(-2.2,0,.11),(-2.85,0,.09)],8),lambda t:.105+.035*math.sin(math.pi*t),osl(PLAS,'cabo',quina=.03,c='#2F6C86',r=.36),k=18,seco=lambda a,t:(math.cos(a)*1.15,math.sin(a)*.8));varre(curva([(.96,.16,.02),(1.20,.10,.04),(1.20,-.10,.04),(.96,-.16,.02)],6),.032,cr,k=8)
@peca('jarrinha',1024,dist=.8,folga=True)
def _():
    m=osl(ESM+'''float bo=sm(1.055,1.07,Q[2]);cor=mix(cor,mix(#D8862B,#23272E,lasca),bo);float r=hypot(Q[0],Q[1]);float on=step(.78,r);float a=atan2(Q[1],Q[0]);float s=a/6.2831853*10;float fx=(s-floor(s)-.5)/10*6.2831853*.95,fy=Q[2]-.56;float rr=hypot(fx,fy);float an=atan2(fy,fx);float pe=.135*(.60+.40*fabs(cos(an*2.5)));float fl=sm(.008,-.004,rr-pe)*on;cor=mix(cor,#E8A33A,fl);cor=mix(cor,#7A4A1C,sm(.006,-.004,rr-.040)*on);''','jarra',quina=.05,c='#F4EDDC',r=.17,l=.6,f='#2A2D33',mf=.2,s=9)
    pf=bez([(0,.07),(.52,.07,.03),(.54,0,.02),(.66,0,.03),(.70,.08,.05),(.93,.30,.24),(1.00,.72,.20),(.985,1.06,.03),(1.005,1.10,.02),(.985,1.125,.02),(.945,1.10,.02),(.935,.72,.18),(.86,.34,.22),(.62,.13,.10),(0,.12)],6);pr=poli2(pf+[(-1.,.12),(-1.,.07)])
    def f(p):
        x,y,z=p.T;a=np.arctan2(y,x);k=np.maximum(0,1-np.abs(a)/.42)**1.5*np.clip((z-.62)/.48,0,1)**1.4;x2=x-.24*k;r=np.hypot(x2,y);d=pr(np.stack([r,z+.03*k],1))*.88
        h=np.hypot(np.hypot((x+1.12)*1.05,(z-.66)*.92)-.285,y*.72)-.058;h=np.maximum(h,-(np.hypot(x,y)-.955));return su(d,h,.04)
    implicita(f,(-1.60,-1.10,-.05),(1.42,1.10,1.20),m,.034,11000)
# ---------------------------------------------------------------- as coisas dela: o bone, o cracha e a lupa
@peca('bone',1024,dist=.7,folga=True)
def _(): # pendurado pela tira de tras: a copa olha para fora e a aba aponta para baixo
    m=osl('''float g=fbm(Q*1.4,3);float tr=.5+.5*sin((Q[0]*1.0+Q[2]*.6)*95)*sin((Q[2]*1.0-Q[0]*.4)*95);float a=atan2(Q[0],-(Q[2]+.98));float s=a/6.2831853*6;float co=linha(s-floor(s+.5),.030)*(1-M[0]);color c=mix(#2F6C86,#E9A834,M[0]);float fr=step(fabs(Q[0]),.40)*0;
/* a abelhinha bordada na frente */
float bx=Q[0],by=Q[2]+1.16;float on=(1-M[0])*step(Q[1],-.10);float d=hypot(bx/1.5,by)-.135;float li=step(.0,sin(bx*38+1.2));float as=min(hypot((bx+.03)/.62,by-.175)-.135,hypot((bx-.135)/.62,by-.150)-.115);c=mix(c,#FBF3E0,sm(.012,-.006,as)*on);c=mix(c,mix(#F6C445,#33261A,li),sm(.012,-.006,d)*on);
float po=M[0]*(linha(M[1]-.33,.03)+linha(M[1]-.66,.03));c=mix(c,c*.70,co*.8+po*.5);cor=c*(.90+.12*tr)*(1+.06*g);rug=.90;alt=.004*tr-.012*co-.006*po+.010*sm(.012,-.02,min(d,as))*on;''','bone')
    def partes(p):
        x,y,z=p.T;c=elips(p,(0,0,-1.0),(.93,.60,.92))+.012*ondas(p,2.2,2,4);c=np.maximum(c,np.maximum(y-.12,-(elips(p,(0,.10,-1.02),(.86,.56,.85)))));q=y+.30+.55*(z+1.70)+.26*(x/.8)**2;ab=np.maximum(np.abs(q)*.86-.035,np.hypot(x/.80,(z+1.72)/.62)*.62-.62);return c,ab
    f=lambda p:su(*partes(p),.05)
    def masc(v,n):c,a=partes(v);return np.stack([(a<c)*1.,np.hypot(v[:,0]/.80,(v[:,2]+1.72)/.62),v[:,0]*0],1)
    implicita(f,(-1.02,-1.10,-2.42),(1.02,.30,-.02),m,.034,7500,masc=masc);add(ball(lambda p:V((p.x*.075,p.y*.05,p.z*.05)),14,10),'botao',osl('cor=#E9A834;rug=.7;','bt'),(0,-.02,-.075))
    varre(curva([(-.34,.10,-.36),(-.16,.02,-.02),(0,-.02,.05),(.16,.02,-.02),(.34,.10,-.36)],7),.05,osl('cor=#27586E;rug=.8;','tira'),k=8,seco=lambda a,t:(math.cos(a)*1.8,math.sin(a)*.5))
@peca('cracha',512,dist=.5,folga=True)
def _():
    fi=osl('float t=step(.5,fract_(Q[2]*3.2));cor=mix(#D8452F,#F6EBD2,t*.0)*(1+.05*sn(Q*40));rug=.8;alt=.003*sin(Q[2]*120);'.replace('fract_(Q[2]*3.2)','Q[2]*3.2-floor(Q[2]*3.2)'),'fita')
    varre(curva([(-.09,-.10,-2.30),(-.34,-.05,-1.5),(-.30,.0,-.5),(-.10,-.02,.0),(.10,-.02,.0),(.32,.0,-.5),(.36,-.05,-1.5),(.09,-.10,-2.30)],9),.055,fi,k=8,seco=lambda a,t:(math.cos(a)*1.3,math.sin(a)*.35),cima=(0,1,0))
    frente(rr(.24,.20,.06,4),.05,cromo(),0,-.09,-2.38,b=.012,seg=2,aneis=1)
    m=osl('''float x=Q[0],y=Q[2]+3.12;float g=fbm(Q*4,3);color c=#FFFBF0*(1+.02*g);float bo=max(fabs(x)-.44,fabs(y)-.60);c=mix(c,#E9A834,step(.32,y));float fx=x+.0,fy=y-.02;float ro=hypot(fx,fy)-.215;c=mix(c,#F2C49A,sm(.010,-.006,ro));c=mix(c,#5A3520,sm(.010,-.006,max(hypot(fx,fy-.05)-.245,-(fy-.055)+.03*sin(fx*30))));c=mix(c,#5A3520,sm(.008,.0,hypot(fabs(fx)-.075,fy+.02)-.022));c=mix(c,#C9402A,linha(hypot(fx,fy+.045)-.085,.014)*step(fy,-.085));
for(int i=0;i<3;i++){float yy=y+.285+i*.105;float o=.012*sin(x*46+i*2.1)+.006*sin(x*83+i);c=mix(c,#3E4C78,linha(yy-o,.014)*step(fabs(x+.02*i),.30-.05*(i==1)));}c=mix(c,#FFFBF0,linha(y-.47,.028)*step(fabs(x),.24));cor=mix(c,#D9D2C0,sm(-.012,.0,bo)*.6);rug=.22;alt=.002*g;''','cartao')
    frente(rr(.92,1.24,.09,6),.045,m,0,-.10,-3.12,b=.014,seg=2,aneis=3)
@peca('lupa',1024,dist=.5,folga=True)
def _(): # deitada: o aro na origem, o cabo para a direita (+x). A lente e do motor
    m=osl(PLAS,'aro',quina=.03,c='#D8452F',r=.26);varre([(.72*math.cos(i/64*TAU),.72*math.sin(i/64*TAU),.10)for i in range(64)],.080,m,k=14,fecha=True,seco=lambda a,t:(math.cos(a)*.9,math.sin(a)*1.15))
    cr=cromo(r=.18);varre([(.76,0,.10),(1.02,0,.10)],.095,cr,k=18);varre(curva([(.98,0,.10),(1.25,0,.105),(1.75,0,.11),(2.10,0,.10)],8),lambda t:.105+.045*math.sin(math.pi*min(1.,t*1.05)),madeira('#D39A5E','#8E5A2E',e='Q[0],Q[1],Q[2]',s=8,quina=.02),k=20)
