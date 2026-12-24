# O dia de frio: pao de queijo, creme de abobora no pote termico, milho, kiwi, queijo e cha; o forno, o relogio de galinha e as roupas de la.
from comida3 import *
from materiais import ESM,esm,cromo,madeira,plastico
_r=lambda n:math.radians(n)
def d_rr(x,y,w,d,r):
    'distancia ao retangulo de cantos redondos; w e d sao metades'
    a=np.abs(x)-w+r;b=np.abs(y)-d+r;return np.hypot(np.maximum(a,0),np.maximum(b,0))+np.minimum(np.maximum(a,b),0)-r
def frente(pts,h,m,x=0,y=0,z=0,**k):return macio(pts,h,m,loc=(x,y,z),rot=FR,**k) # prisma em pe: y = de onde comeca, cresce para a frente
def m1(f):return lambda v,n:np.stack([f(v,n)*1.,v[:,0]*0,v[:,0]*0],1)
def aneis(R,MA,m,nome='aneis',tampas=(True,True),volta=False,ang=1.):
    'pele entre aneis, com mascara por ponto'
    n=len(R[0]);vs=[tuple(p)for r in R for p in r];ma=[tuple(q)for r in MA for q in r];fs=[];k=len(R)
    for i in range(k if volta else k-1):
        a=i*n;b=((i+1)%k)*n
        for j in range(n):fs.append((a+j,a+(j+1)%n,b+(j+1)%n,b+j))
    if not volta:
        for t,i in((tampas[0],0),(tampas[1],k-1)):
            if t:
                c=len(vs);vs.append(tuple(np.mean(np.array(R[i]),0)));ma.append(tuple(np.mean(np.array(MA[i]),0)))
                for j in range(n):q=(i*n+(j+1)%n,i*n+j,c);fs.append(q if i==0 else q[::-1])
    o=malha(vs,fs,m,nome,masc=ma,vira=True);o.data.set_sharp_from_angle(angle=ang);return o
# ---------------------------------------------------------------- pao de queijo
PAOQ='''
float g=fbm(Q*1.7+vector(3),4);float topo=sm(.08,.47,Q[2]+.07*g);float r=hypot(Q[0],Q[1]);
float man=sm(-.02,.46,fbm(Q*4.2+vector(7),4)+.20*topo);float forte=sm(.22,.62,fbm(Q*7+vector(1),3)+.26*g+.14*topo);
float d1,d2,id;cel(Q*7.5+vector(.6*sn(Q*3)),1,d1,d2,id);float bo=sm(.55,.12,d1)*step(.45,id);float po=poco(Q*12,.06,.20,.38);
/* rachinhas por onde o queijo aparece */
float ra=fabs(fbm(vector(Q[0]*3.1,Q[1]*3.1,Q[2]*4)+vector(11),3));float on=sm(-.05,.35,sn(Q*2.3+vector(5)));float rac=(1-sm(.0,.045,ra))*on*sm(.05,.2,Q[2]);
color c=mix(#F6D480,#EDB044,topo);c=mix(c,#D98C2A,man*(.35+.55*topo));c=mix(c,#9C5517,forte*topo*.80);c=mix(c,#FFE9A8,bo*.28*(1-forte));c=mix(c,#FFEFB8,rac*.75);c=mix(c,#C98A3C,po*.30);
c=mix(c,#C07A2C,sm(.05,.0,Q[2])*.55);c=mix(c,#FBE3A0,sm(.05,.12,Q[2])*sm(.30,.14,Q[2])*.45);
cor=c;rug=.52-.12*forte+.10*rac;alt=.012*g+.008*bo-.012*rac-.007*po+.0025*fbm(Q*17,3)+.006*fbm(Q*5,3);'''
@peca('pao',1024,dist=.6,folga=True)
def _():
    def f(p):
        a=np.arctan2(p[:,1],p[:,0]);r=np.hypot(p[:,0],p[:,1])*(1+.020*np.cos(a*3+.6)+.014*np.cos(a*5+2));z=p[:,2];h=np.where(z>.17,.345,.225);k=((r/.605)**2.35+(np.abs(z-.17)/h)**2.35+1e-9)**(1/2.35)
        return si((k-1)*.46+.012*ondas(p,5.5,3,4)+.010*ondas(p,2.6,2,9),-z,.035)
    implicita(f,(-.68,-.68,-.05),(.68,.68,.60),osl(PAOQ+FUNDA.replace('.70','.78'),'paoq'),.026,4600)
@peca('pao_rasgo',512,dist=.3,folga=True)
def _():
    m=osl('''float g=fbm(Q*5,4);float fi=fbm(vector(Q[0]*3,Q[1]*7,Q[2]*22),3);float r=hypot(Q[1]/.30,(Q[2]-.24)/.235);float po=poco(Q*13,.10,.32,.55);float pg=poco(Q*6,.10,.26,.40);
color c=mix(#FFF0BE,#F8D983,sm(-.35,.45,g+.4*fi));c=mix(c,#E2A94A,sm(.80,1.0,r)*.75);c=mix(c,#D9A03E,(po*.45+pg*.35));c=mix(c,#FFFBE4,sm(.15,.5,fi)*.5);cor=c;rug=.42+.2*un(Q*9);alt=.016*fi+.010*g-.016*po-.020*pg;'''+FUNDA.replace('.70','.80'),'miolo')
    f=lambda p:elips(p,(0,0,.24),(.075,.31,.235))+.016*ondas(p*[1,1,1.6],11,3,2);implicita(f,(-.13,-.38,-.05),(.13,.38,.54),m,.017,1500)
# ---- a massa crua na tigela, e a tigela
@peca('massa',1024,dist=.7,folga=True)
def _():
    m=osl('''float g=fbm(Q*1.6+vector(2),4);float f=fbm(Q*6+vector(4),4);float q=poco(Q*7+vector(3),.10,.30,.50);float q2=poco(Q*13,.12,.34,.40);color c=mix(#EFD99C,#FBEFC8,sm(-.45,.45,g+.4*f));c=mix(c,#FFFBEA,q*.70);c=mix(c,#EFC65E,q2*.35);c=mix(c,#D9BE7C,sm(.1,.5,-f)*.45);cor=c;rug=.56+.12*f;alt=.020*f+.012*q+.005*q2+.004*fbm(Q*19,3);'''+FUNDA.replace('.70','.80'),'massa')
    def f(p):
        d=elips(p,(0,0,.40),(1.08,1.05,.52))+.075*ondas(p,2.1,2,6)+.028*ondas(p,5.2,2,3)
        for x,y,z,r in((.34,-.30,.93,.20),(-.30,-.10,.99,.17),(.06,.36,.96,.19),(-.42,.42,.88,.15)):d=ss(d,np.linalg.norm(p-np.array([x,y,z+.07],'f4'),axis=1)-r,.10) # marcas dos dedos
        return si(d,.20-p[:,2],.05)
    implicita(f,(-1.2,-1.2,.10),(1.2,1.2,1.15),m,.040,5200)
@peca('massa_tigela',1024,dist=.9,folga=True)
def _():
    e=osl(ESM+'''float bo=sm(.775,.79,Q[2]);cor=mix(cor,mix(#2F5F9E,#23272E,lasca),bo);float r=hypot(Q[0],Q[1]);float fa=sm(.02,.008,fabs(Q[2]-.60))+sm(.014,.004,fabs(Q[2]-.55));cor=mix(cor,#2F5F9E,fa*step(1.0,r)*.9);''','tig',quina=.05,c='#F4EDDC',r=.17,l=.75,f='#2A2D33',mf=.2,s=6)
    torno(enxuga(bez([(0,.07),(.56,.07,.03),(.58,0,.02),(.68,0,.03),(.72,.08,.05),(1.02,.26,.30),(1.225,.70,.20),(1.262,.80,.02),(1.300,.81,.02),(1.300,.85,.02),(1.255,.852,.02),(1.205,.80,.03),(1.165,.68,.20),(.97,.29,.28),(.66,.13,.12),(0,.12)],6),.0015,.25),e,84,ang=1.1)
# ---- assadeira de folha escura, com a borda enrolada
@peca('assadeira',1024,dist=.8,folga=True)
def _():
    m=osl('''float g=fbm(Q*1.3+vector(6),4);float ri=fbm(vector(Q[0]*2.2,Q[1]*42,Q[2]*20),3);float ma=sm(.05,.48,fbm(vector(Q[0]*1.1,Q[1]*1.6,1)+vector(8),4));float bor=sm(.17,.20,Q[2]);float cant=sm(-.055,.0,max(fabs(Q[0])-3.24,fabs(Q[1])-.87));
color c=mix(#4B4A4C,#67666A,sm(-.4,.5,g));c=mix(c,#3A2A20,ma*.45);c=mix(c,#7A5230,cant*sm(.18,.05,Q[2])*sm(-.1,.4,fbm(Q*6,3))*.55);c=mix(c,#9B9A9B,bor*.55+quina*.25);c=mix(c,#8E8D90,sm(.30,.55,ri)*.30*(1-ma));
cor=c;rug=.40+.10*g+.16*ma-.08*bor;metal=.38*(1-.5*ma);alt=.0016*ri+.002*g;''','lata',quina=.03)
    def f(p):
        x,y,z=p.T;b=np.clip(z/.22,0,1);d2=d_rr(x,y,3.26+.05*b,.89+.05*b,.26);d=extr(d2,z,.215,.03);d=np.maximum(d,-np.maximum(d2+.052,.072-z));per=np.hypot(d_rr(x,y,3.305,.935,.29),z-.205)-.042;return su(d,per,.02)
    implicita(f,(-3.42,-1.05,-.04),(3.42,1.05,.30),m,.030,9000)
# ---------------------------------------------------------------- creme de abobora no pote termico
ACO='''float m=fbm(Q*1.3,3);float ri=fbm(vector(Q[0]*2.4,Q[1]*36,Q[2]*30),3);color ac=#C9CDD0*(1+.05*m+.05*ri);'''
@peca('termico',1024,dist=.9,folga=True)
def _():
    m=osl(ACO+'''float g=fbm(Q*.9+vector(4),3);color c=#F3E7CE*(1+.03*g);float fx=sm(.012,.004,fabs(fabs(Q[2]-.235)-.055));c=mix(c,#D3482F,fx);
float bor=M[1];color bx=mix(#DAD5CA,#EFEBE2,sm(-.3,.4,g));c=mix(c,bx,bor);c=mix(c,c*1.10,quina*.3);cor=mix(c,ac,M[0]);rug=mix(mix(.34,.60,bor),.27+.05*ri,M[0]);metal=.42*M[0];alt=.0015*ri*M[0]-.004*fx;''','termico',quina=.04)
    def partes(p):
        x,y,z=p.T;t=np.clip(z/.60,0,1);fora=extr(d_rr(x,y,1.655+.065*t**.6,1.055+.065*t**.6,.44),z,.60,.050);dentro=si(d_rr(x,y,1.50,.90,.34),.10-z,.09);return fora,dentro
    def f(p):
        a,b=partes(p);d=ss(a,b,.018);an=np.abs(d_rr(p[:,0],p[:,1],1.61,1.01,.40))-.040;return ss(d,np.hypot(np.maximum(an,0),p[:,2]-.606)-.012,.012) # canaleta da borracha
    def masc(v,n):
        a,b=partes(v);return np.stack([(b<.030)*1.,((np.abs(d_rr(v[:,0],v[:,1],1.61,1.01,.40))<.055)&(v[:,2]>.57))*1.,v[:,0]*0],1)
    implicita(f,(-1.80,-1.20,-.04),(1.80,1.20,.68),m,.033,11000,masc=masc)
@peca('termico_tampa',1024,dist=.7,folga=True)
def _():
    m=osl('''float g=fbm(Q*.9+vector(4),3);float ri=fbm(vector(Q[0]*2+Q[1],Q[1]*19,Q[2]*17),3);
/* uma nuvem em relevo */
float nx=Q[0]+.10,ny=Q[1]+.05;float nu=min(min(hypot(nx+.36,ny-.02)-.24,hypot(nx,ny-.16)-.33),min(hypot(nx-.38,ny-.0)-.25,max(fabs(ny+.12)-.10,fabs(nx)-.46)));nu=max(nu,-(ny+.22));float nv=sm(.012,-.012,nu)*step(.1,Q[2]);float nb=linha(nu,.030)*step(.1,Q[2]);
float ve=hypot(Q[0]-1.22,Q[1]-.66);float va=sm(.150,.140,ve)*step(.1,Q[2]);
color c=#D5452E*(1+.035*g);c=mix(c,#E96B50,quina*.35);c=mix(c,#E25B42,nv*.55);c=mix(c,#F4E9D4,va);c=mix(c,#6B3A30,sm(.034,.026,ve)*step(.1,Q[2]));c=mix(c,#B53823,linha(ve-.162,.014)*step(.1,Q[2]));
cor=c;rug=.33+.05*g+.05*ri;alt=.011*nv+.008*va-.012*sm(.034,.026,ve)-.006*linha(ve-.162,.014);''','tampat',quina=.05)
    def f(p):
        x,y,z=p.T;d=extr(d_rr(x,y,1.73,1.13,.47),z,.180,.060);an=d_rr(x,y,1.47,.87,.32);d=ss(d,np.maximum(np.abs(an)-.030,.158-z),.022);return ss(d,np.maximum(d_rr(x,y,1.60,1.00,.36),z-.03),.02) # um friso em cima, a cava do encaixe embaixo
    implicita(f,(-1.82,-1.22,-.04),(1.82,1.22,.25),m,.030,6500)
ABOB='''
float g=fbm(Q*2.2+vector($s),4);float fi=fbm(vector(Q[0]*5,Q[1]*5,Q[2]*19)+vector($s),4);float fe=pow(1-fabs(fbm(vector(Q[0]*4,Q[1]*4,Q[2]*15)+vector(5+$s),3)),7);float po=poco(Q*11+vector($s),.08,.24,.30);
color c=mix(#E56A0A,#FF9E2C,sm(-.45,.45,g+.5*fi));c=mix(c,#FFC362,fe*.45);c=mix(c,#C24E08,po*.40);c=mix(c,#C9560E,sm(.05,.0,Q[2])*.4);cor=c;rug=.30+.10*fi;alt=.014*fi+.008*fe-.010*po+.004*fbm(Q*16,2);'''
def pedaco(s):
    a,b,c=[(.27,.24,.21),(.24,.26,.20),(.26,.22,.23)][s];R=np.array(Matrix.Rotation([.12,-.16,.10][s],3,'X')@Matrix.Rotation([-.10,.08,.18][s],3,'Y'),'f4')
    def f(p):q=(p-np.array([0,0,c],'f4'))@R;q=q*np.array([1+.0,1,1],'f4')*(1+.16*q[:,[1]]/b*[.5,0,.3]);return si(caixa(q,(0,0,0),(a,b,c),.075)+.026*ondas(p,5,2,s+2)+.008*ondas(p,14,2,s),-p[:,2],.03)
    implicita(f,(-.40,-.40,-.05),(.40,.40,.56),osl(ABOB+FUNDA,'abob',s=s*3+1),.023,900)
for s in range(3):peca('abobora%d'%s,512,dist=.35,folga=True)(lambda s=s:pedaco(s))
@peca('amassador',512,dist=.6,folga=True)
def _():
    cr=cromo(r=.22);w=madeira('#D39A5E','#8E5A2E',e='Q[2],Q[0],Q[1]',s=3,quina=.03);P_=[]
    for i,y in enumerate((-.38,-.19,0,.19,.38)):
        x=math.sqrt(.50**2-y*y);P_+=[(s*x*k,y,.055)for s,k in((-1,1),(-1,.35),(1,.35),(1,1))][::1 if i%2==0 else -1]
    varre(curva(P_,5),.055,cr,k=10);varre([(.505*math.cos(i/40*TAU),.505*math.sin(i/40*TAU),.075)for i in range(40)],.045,cr,k=8,fecha=True)
    for s in(-1,1):varre(curva([(s*.49,0,.08),(s*.50,0,.40),(s*.36,0,.95),(s*.13,0,1.42),(s*.055,0,1.80)],8),.052,cr,k=10,cima=(0,1,0))
    torno(bez([(.10,1.62),(.150,1.62,.02),(.158,1.88,.02),(.12,1.90)],4),cr,28)
    torno(enxuga(bez([(0,1.80),(.125,1.82,.02),(.150,1.98,.05),(.205,2.45,.25),(.165,3.10,.25),(.190,3.70,.20),(.200,4.05,.12),(.12,4.20,.10),(0,4.21)],6)),w,30)
# ---------------------------------------------------------------- milho: o grao, o sabugo e o copinho de papel
@peca('grao_milho',256,dist=.12,folga=True)
def _():
    m=osl('''float y=Q[2];float g=fbm(Q*9+vector(2),3);color c=mix(#F3AE17,#FFD04A,sm(-.4,.5,g+3*y));c=mix(c,#FFE68E,sm(.055,.11,y)*.45);c=mix(c,#FFF6D4,sm(-.045,-.095,y+.02*g));c=mix(c,#C98A2E,sm(-.105,-.125,y)*.5);cor=c;rug=.20+.05*g;alt=.0025*g;'''+FUNDA.replace('.70','.82'),'grao')
    def f(p):
        z=p[:,2];k=1-.42*np.clip((.02-z)/.13,0,1)**1.4;q=np.stack([p[:,0]/k,p[:,1]/k,z],1);d=caixa(q,(0,0,0),(.090,.108,.116),.062)*.75;return ss(d,elips(p,(0,0,.128),(.045,.070,.018)),.02)
    implicita(f,(-.12,-.14,-.15),(.12,.14,.15),m,.020,150)
@peca('sabugo',1024,dist=.35,folga=True)
def _():
    K='''float an=atan2(-Q[1],Q[2])/6.2831853*16-.5;float f=floor(an+.5);float odd=f-2*floor(f/2);float uu=(Q[0]/1.95+1)*.5*22-.5-(odd>.5?.25:-.25);float cx=uu-floor(uu+.5);float cy=an-f;float e=hypot(cx*1.05,cy*1.0);float naf=sm(1.02,.985,fabs(Q[0])/1.95);'''
    m=osl(K+'''float g=fbm(Q*4,4);float cas=sm(.46,.36,e)*naf;float fu=sm(.24,.10,e)*naf;float ar=linha(e-.36,.07)*naf;color c=mix(#E9D9A2,#F6EBC4,sm(-.4,.4,g));c=mix(c,#F0C247,cas*.62);c=mix(c,#FFF3CB,ar*.75);c=mix(c,#C99A45,fu*.70);float pt=sm(1.94,2.02,fabs(Q[0]));c=mix(c,mix(#F6EFD2,#D9C28C,sm(.30,.0,hypot(Q[1],Q[2]))),pt);cor=c;rug=.62+.1*g;alt=.030*ar-.030*fu+.008*g+.012*(1-cas)*sn(vector(Q[0]*20,Q[1]*20,Q[2]*20))*.5;'''+FUNDA.replace('.70','.80'),'sabugo')
    def f(p):
        u=p[:,0]/1.95;a=np.clip(np.abs(u),0,1);fino=1-.34*a**5-.10*np.clip(u,0,1);r=np.hypot(p[:,1],p[:,2]);return si((r-(.60*fino-.105)-.006*ondas(p,6,2,3))*.85,np.abs(p[:,0])-2.07,.06)
    implicita(f,(-2.16,-.62,-.62),(2.16,.62,.62),m,.035,4200)
@peca('copinho',512,dist=.5,folga=True)
def _():
    m=osl('''float uu=M[0];float vv=M[1];float den=M[2];float g=fbm(Q*3,3);float pa=fbm(Q*22,3);float s=uu*22;float li=s-floor(s);float fa=sm(.0,.04,li)*sm(.5,.46,li);color c=mix(#FBF3E0,#D8442F,fa);c=mix(c,#FFFDF5,sm(.955,.97,vv)*.9);color d=mix(#F6EBD3,#FFF8E8,sm(-.3,.4,g));d=mix(d,mix(d,#D8442F,.10),fa);c=mix(c,d,den);cor=c*(1+.03*pa);rug=.66+.06*pa;alt=.003*pa+.002*g;''','copo')
    pts=rr(1.64,1.04,.34,10);n=len(pts);P_=[V(p)for p in pts];pe=[0]
    for i in range(n):pe.append(pe[-1]+(P_[(i+1)%n]-P_[i]).length)
    NN=176;L_=[]
    for i in range(NN):
        s=i/NN*pe[-1];k=int(np.searchsorted(pe,s,side='right')-1);t=(s-pe[k])/(pe[k+1]-pe[k]);a,b=P_[k%n],P_[(k+1)%n];d=(b-a).normalized();L_.append((a.lerp(b,t),V((d.y,-d.x)),i/NN))
    R_=[];MA_=[]
    def anel(z,rec,den,on=1.):
        R_.append([(*(q-w*(rec+on*.011*(1+math.cos(u*TAU*44)))),z)for q,w,u in L_]);MA_.append([(u,z/.74,den)for _,_,u in L_])
    anel(0,.10,0,.3);anel(.012,.085,0,.6)
    for z in(.10,.25,.40,.55,.68):anel(z,.075*(1-z/.74),0)
    anel(.725,.0,0,.5);anel(.74,.012,0,.2);anel(.74,.034,1,.2);anel(.725,.046,1,.5)
    for z in(.60,.42,.24,.10):anel(z,.046+.075*(1-z/.74),1)
    anel(.055,.16,1,.2);aneis(R_,MA_,m,'copo',ang=1.3)
# ---------------------------------------------------------------- kiwi: a casca felpuda, a metade em flor e a casca raspada
PELE='''
float pa=atan2(Q[1],Q[0]);float pg=fbm(Q*2.0+vector(4),4);float pp=fbm(vector(cos(pa)*26,sin(pa)*26,Q[2]*9+3*sn(Q*4)),3);float pq=fbm(vector(cos(pa)*9,sin(pa)*9,Q[2]*34),3);float ps=poco(Q*15,.05,.18,.30);
color pc=mix(#7D5A2E,#B08A50,sm(-.45,.5,pg*.8+.5*pp));pc=mix(pc,#5C4020,sm(.15,.6,pq)*.45);pc=mix(pc,#C9A66A,sm(.20,.6,pp)*.40);pc=mix(pc,#4A3218,ps*.55);pc=mix(pc,#6B4B26,sm(.25,.02,Q[2])*.4);
float ph=.010*pp+.007*pq+.010*pg-.004*ps;'''
def f_kiwi(p):
    a=np.arctan2(p[:,1],p[:,0]);k=1+.014*np.cos(a*2+.7)+.008*np.cos(a*3);q=p*np.array([1,1,1],'f4');q=np.stack([p[:,0]*k,p[:,1]*k,p[:,2]],1);d=elips(q,(0,0,.905),(.86,.86,.935))+.006*ondas(p,5,2,3);return si(d,-p[:,2],.05)
@peca('kiwi',1024,dist=.6,folga=True)
def _():
    m=osl(PELE+'''float to=hypot(Q[0],Q[1]);float ca=step(1.6,Q[2])*sm(.17,.12,to+.035*sn(vector(pa*5,1,2)));pc=mix(pc,#3A2614,ca*.9);pc=mix(pc,#8C6A3A,ca*sm(.05,.02,to));cor=pc;rug=.88;alt=ph+.020*ca;'''+FUNDA,'pele')
    f=lambda p:su(f_kiwi(p),capsula(p,(0,0,1.76),(0,0,1.83),.11,.07),.06);implicita(f,(-.95,-.95,-.05),(.95,.95,1.95),m,.040,5200)
AMP=.15 # o mesmo de kiwi.gd: meia altura do zigue-zague
def d_corte(p):
    a=np.arctan2(p[:,1],p[:,0]);z=np.abs(np.mod(-a/TAU*10,1)*2-1)*2-1;r=np.hypot(p[:,0],p[:,1])/.86;return p[:,2]-(.90+AMP*z*np.clip(r,0,1.1)-.012*np.clip(1-r,0,1))
KFACE='''
float r=hypot(Q[0],Q[1])/.86;float a=atan2(Q[1],Q[0]);float g=fbm(Q*2.2+vector(3),4);float w=a+.05*sn(vector(cos(a)*3,sin(a)*3,r*3));float ray=.5+.5*sin(w*34+1.4*sn(vector(cos(a)*5,sin(a)*5,1)));float ray2=.5+.5*sin(w*71+2);
float mi=r/(.245+.022*cos(a*4+1)+.012*sn(vector(a*3,1,2)));
color f=mix(#5E9A17,#93C22F,sm(-.35,.55,g*.7+.45*ray-.1));f=mix(f,#C7DE72,sm(.62,.20,r)*ray*.55);f=mix(f,#4C8810,sm(.62,.96,r)*.55);f=mix(f,#D9E890,ray2*.12*sm(.9,.3,r));
f=mix(f,#EFF0C2,sm(1.12,.80,mi));f=mix(f,#D5DE96,sm(.55,.10,mi)*.6*fbm(Q*9,2));f=mix(f,#A9D048,linha(mi-1.12,.12)*.4);
/* sementes: duas voltas desencontradas, apontando para o meio */
float se=0;for(int k=0;k<2;k++){float n=k==0?19:23;float s=a/6.2831853*n+k*.37;float id=floor(s);float h=un(vector(id*3.7,k*5.1,2));float ds=(s-id-.5+.28*(h-.5))/n*6.2831853*r;float dr=r-(k==0?.375:.475)-.05*(un(vector(id*1.9,k*2.3,7))-.5);float e=hypot(ds/.017,dr/(.040+.008*h));se=max(se,sm(1.15,.85,e)*step(.10,h));}
f=mix(f,#1B150C,se);float br=sm(.955,.985,r);f=mix(f,#7E9A2E,br*.6);'''
@peca('kiwi_meia',1024,dist=.5,folga=True)
def _():
    m=osl(PELE+KFACE+'''f=mix(color(luminance(f)),f,1.10);cor=mix(pc,f*1.08,M[0]);rug=mix(.88,mix(.20+.06*g,.12,se),M[0]);alt=mix(ph,.0045*ray*sm(.2,.5,r)+.010*se+.004*g-.004*sm(1.1,.7,mi),M[0]);'''+FUNDA.replace('.70','.80'),'kiwim')
    f=lambda p:si(f_kiwi(p),d_corte(p)*.72,.014);implicita(f,(-.95,-.95,-.05),(.95,.95,1.12),m,.030,7600,masc=m1(lambda v,n:d_corte(v)>-.030))
@peca('kiwi_casca',1024,dist=.5,folga=True)
def _():
    m=osl(PELE+'''float a=pa;float r=hypot(Q[0],Q[1]);float g=fbm(Q*3+vector(5),4);float co=fbm(vector(cos(a)*3,sin(a)*3,Q[2]*7),4);float ri=fbm(vector(a*12,Q[2]*3,1),3);color f=mix(#7FAE2A,#C3D86C,sm(-.4,.45,co+.4*ri));f=mix(f,#E4EBA6,sm(.1,.5,ri)*.5);f=mix(f,#5F9018,sm(.50,.12,Q[2])*.5);f=mix(f,#A9824A,sm(.30,.62,g)*.6);cor=mix(pc,f,M[0]);rug=mix(.88,.24,M[0]);alt=mix(ph,.016*co+.006*ri,M[0]);'''+FUNDA.replace('.70','.78'),'kiwic')
    d0=lambda p:elips(p*np.array([1.02,.97,1],'f4'),(0,0,.905),(.86,.86,.935));dentro=lambda p:elips(p,(0,0,.93),(.775,.785,.85))+.018*ondas(p,5,2,4)
    f=lambda p:si(ss(f_kiwi(p*np.array([1.02,.97,1],'f4')),dentro(p),.02),(d_corte(p)+.03+.05*np.cos(np.arctan2(p[:,1],p[:,0])*2+1))*.72,.02);implicita(f,(-.95,-1.0,-.05),(.95,1.0,1.12),m,.030,8000,masc=m1(lambda v,n:dentro(v)<.045))
# ---------------------------------------------------------------- queijo branco, e o que volta dele
QJ='''
float g=fbm(Q*2.1+vector($s),4);float ol=poco(Q*4.6+vector($s),.05,.17,.42);float o2=poco(Q*11+vector($s),.07,.22,.32);float gr=fbm(Q*13+vector($s),3);
color c=mix(#F3EAD0,#FFFCF0,sm(-.4,.4,g));c=mix(c,#E2D3AC,ol*.60);c=mix(c,#EADFBF,o2*.4);c=mix(c,#F9E9BE,sm(.10,.55,-g)*.35);
/* uma das faces guarda a trama da forma */
float fa=sm(.82,.97,-Nn[0])*step(Q[0],-.40);float tx=Q[1]*7,ty=Q[2]*7;float tr=max(fabs(sin(tx*3.14159)),fabs(sin(ty*3.14159)));float ve=sm(.92,1.0,tr)*fa;
cor=c;rug=.46+.08*g;alt=-.013*ol*(1-fa)-.007*o2+.003*gr+.004*g+.016*ve;'''
f_qj=lambda p:caixa(p*np.array([1+.0,1,1],'f4'),(0,0,.39),(.575,.575,.39),.075)+.012*ondas(p,3.4,2,5)+.004*ondas(p,11,2,1)
@peca('queijo_branco',1024,dist=.6,folga=True)
def _():implicita(f_qj,(-.66,-.66,-.05),(.66,.66,.86),osl(QJ+FUNDA.replace('.70','.82'),'queijob',s=2),.030,2600)
@peca('queijo_mordido',1024,dist=.5,folga=True)
def _():
    def boca(p): # positivo fora da mordida. Em cima falta um dente da frente: ali ficou uma quina inteira
        q=p[:,:2]-np.array([.66,.34]);r=np.hypot(q[:,0],q[:,1]);a=np.arctan2(q[:,1],-q[:,0])+.46;z=p[:,2]
        def arco(R,w,da,falta):
            s=(a+da)/w+.5;i=np.floor(s);s=s-i-.5;R=R+.052*np.sqrt(np.clip(1-(s*2)**2,0,1));return r-np.where((i==0)&falta,R-.20*np.clip(1.25-(s*2)**4,0,1),R)
        t=1/(1+np.exp(-(z-.40)/.025));d=arco(.60,.36,.18,np.zeros(len(p),bool))*(1-t)+arco(.62,.36,.0,np.ones(len(p),bool))*t;return d+.050*np.exp(-((z-.40)/.10)**2)+.010*ondas(p,9,2,5)
    m=osl(QJ+'''float mo=M[0];float ras=fbm(vector(Q[0]*7,Q[1]*7,Q[2]*11),4);cor=mix(cor,mix(#FBF3DA,#FFFFFA,sm(-.3,.4,ras)),mo);rug=mix(rug,.34,mo);alt=mix(alt,.018*ras+.004*gr,mo);'''+FUNDA.replace('.70','.82'),'queijom',s=5)
    implicita(lambda p:ss(f_qj(p),boca(p),.030),(-.66,-.66,-.05),(.66,.66,.86),m,.025,5200,masc=m1(lambda v,n:np.clip(1-(boca(v)-.012)/.03,0,1)))
@peca('colherzinha',512,dist=.5,folga=True)
def _():
    cr=cromo('#DCE1E4',.18);az=plastico('#3C86A8',.28,.03,'float he=hypot(Q[0]+1.22,Q[1]);cor=mix(cor,#F7E9C8,sm(.085,.075,he)*step(.06,Q[2]));')
    def f(p):
        x,y,z=p.T;t=np.clip((x+1.48)/1.95,0,1);larg=.150-.085*np.sin(np.clip(t*1.12,0,1)*math.pi*.80)-.0*t;meio=.075+.075*np.sin(t*math.pi*.92);cab=np.maximum(np.hypot(np.maximum(np.abs(y)-larg+.05,0),z-meio)-.052,np.maximum(-1.44-x,x-.60));cab=np.minimum(cab,np.hypot(np.hypot(np.maximum(np.hypot(x+1.36,y)-.10,0),0),z-.078)-.052)
        cu=np.maximum(elips(p,(1.02,0,.215),(.475,.285,.205)),z-.215);cu=ss(cu,elips(p,(1.02,0,.238),(.440,.255,.190)),.012);return su(cab,cu,.045)
    implicita(f,(-1.60,-.36,-.04),(1.56,.36,.28),[az,cr],.0145,5200,mat_=lambda c,n:(c[:,0]>-.05).astype(int))
# ---------------------------------------------------------------- cha: o saquinho, o fio e a etiqueta de camomila
@peca('saquinho',512,dist=.25,folga=True)
def _():
    m=osl('''float x=Q[0]/.255,y=(Q[2]-.41)/.40;float bo=max(fabs(x),fabs(y));float dn=sm(.93,.72,bo+.05*sn(Q*9));float g=fbm(Q*9,4);float d1,d2,id;cel(vector(Q[0]*22,Q[1]*6,Q[2]*22),1,d1,d2,id);float fl=sm(.5,.2,d1);float pa=fbm(Q*38,2);
color c=mix(#EFE3C6,#FBF4E2,sm(-.3,.3,g));color t=mix(#B98A35,#8C6A2C,sm(-.2,.5,g));t=mix(t,#E9C64C,fl*step(.62,id));t=mix(t,#F6EBC8,fl*step(id,.22));c=mix(c,t,dn*.72);c=mix(c,#D9C79C,linha(bo-.90,.035)*.6);cor=c*(1+.05*pa);rug=.90;alt=.012*g*dn+.006*fl*dn+.004*pa-.006*linha(bo-.90,.03)+.004*sin(Q[0]*150)*sm(.88,.95,bo);''','saquinho')
    N=22;vs=[];fs=[]
    for l in(1,-1):
        for j in range(N+1):
            for i in range(N+1):
                u=i/N*2-1;v=j/N*2-1;b=max(0,(1-abs(u)**3.0)*(1-abs(v)**3.0));k=.007+.075*b**.62*(1-.18*v)+.006*math.sin(u*7+v*4)*b;ap=1-.16*max(0,v)**3;vs.append((u*.255*ap*(1-.035*math.cos(v*3)),-l*k+.012*math.sin(v*3)*b,.41+v*.40))
    K_=(N+1)**2
    for l in(0,1):
        for j in range(N):
            for i in range(N):q=[l*K_+j*(N+1)+i,l*K_+j*(N+1)+i+1,l*K_+(j+1)*(N+1)+i+1,l*K_+(j+1)*(N+1)+i];fs.append(q if l==0 else q[::-1])
    bd=[i for i in range(N+1)]+[j*(N+1)+N for j in range(1,N+1)]+[N*(N+1)+i for i in range(N-1,-1,-1)]+[j*(N+1)for j in range(N-1,0,-1)]
    for a,b in zip(bd,bd[1:]+bd[:1]):fs.append((b,a,a+K_,b+K_))
    malha(vs,fs,m,'saco',vira=True);macio(rr(.10,.035,.012,3),.018,cromo(),b=.005,seg=2,aneis=1,loc=(0,-.012,.765),rot=FR)
@peca('saquinho_fio',512,dist=.25,folga=True)
def _(): # nasce onde o fio foi grampeado; a etiqueta fica do lado de fora da garrafinha
    li=osl('float t=.5+.5*sin(Q[2]*190+atan2(Q[1],Q[0])*2);cor=mix(#EDE6D4,#FFFDF6,t);rug=.85;alt=.003*t;','linha');varre(curva([(0,-.01,-.04),(.03,-.012,.30),(-.05,.0,.72),(.05,.01,1.16),(-.02,.0,1.50),(0,0,1.76)],9),.013,li,k=6)
    et=osl('''float x=Q[0],y=Q[2]-1.99;float g=fbm(Q*6,3);color c=mix(#FFF6E2,#FFFDF4,sm(-.3,.3,g));c=mix(c,#E9A93A,linha(max(fabs(x)-.165,fabs(y)-.205),.010));float ff=step(.0,.0);float r=hypot(x,y-.03);float a=atan2(y-.03,x);float pe=.105*(.72+.28*pow(fabs(cos(a*4.5)),.6));c=mix(c,#FFFFFF,sm(.006,-.004,r-pe));c=mix(c,#B9A888,linha(r-pe,.008)*.8);c=mix(c,#F2B632,sm(.006,-.004,r-.040));c=mix(c,#6FA13A,sm(.008,.003,fabs(x-.012*sin((y+.10)*20)))*step(y,-.075)*step(-.17,y));cor=c;rug=.7;alt=.001*g;''','etiqueta')
    macio([(-.19,-.235),(.19,-.235),(.19,.15),(.11,.235),(-.11,.235),(-.19,.15)],.018,et,b=.006,seg=2,aneis=2,loc=(0,.009,1.99),rot=FR)
# ---------------------------------------------------------------- relogio de galinha
@peca('galinha_base',512,dist=.6,folga=True)
def _():
    m=osl('''float a=atan2(Q[0],-Q[1]);float r=hypot(Q[0],Q[1]);float g=fbm(Q*1.1,3);float s=a/6.2831853*12;float ds=fabs(s-floor(s+.5))/12*6.2831853*.80;float s5=a/6.2831853*60;float d5=fabs(s5-floor(s5+.5))/60*6.2831853*.80;float la=step(.70,r);float t=sm(.022,.014,ds)*sm(.105,.115,Q[2])*sm(.285,.275,Q[2]);t=max(t,sm(.010,.005,d5)*sm(.105,.115,Q[2])*sm(.205,.195,Q[2]));float ze=sm(.012,.0,max(fabs(a*.80)-.085*(1-(Q[2]-.10)/.22),max(.10-Q[2],Q[2]-.32)));
color c=#CF3F2C*(1+.04*g);c=mix(c,#E8654C,quina*.35);c=mix(c,#FBF1DC,t*la*(1-ze));c=mix(c,#F6C445,ze*la);cor=c;rug=.27+.05*g;alt=.004*(t+ze)*la;''','base',quina=.05)
    torno(enxuga(bez([(0,.03),(.62,.03,.02),(.66,0,.02),(.76,0,.05),(.805,.09,.05),(.795,.33,.05),(.71,.405,.06),(.60,.42,.03),(0,.42)],6)),m,72,ang=1.1)
@peca('galinha',1024,dist=.6,folga=True)
def _():
    b=osl('''float g=fbm(Q*1.3+vector(2),3);float a=atan2(Q[0],-Q[1]);float ro=sm(.455,.47,Q[2])*sm(.56,.545,Q[2]);color c=#FBF6EA*(1+.03*g);
/* penas em escama, so insinuadas */
float vv=(Q[2]-.55)*7;float fi=floor(vv);float uu=a*3.2+.5*(fi-2*floor(fi/2));float es=hypot(uu-floor(uu)-.5,(vv-fi)*.55-.05);float pn=linha(es-.42,.05)*step(Q[1],.52)*sm(1.16,1.05,Q[2])*sm(.62,.72,Q[2])*sm(-.62,-.50,Q[1]);c=mix(c,#D9B98C,pn*.55);
c=mix(c,#F3A44A,ro*.85);float bo=0;for(int i=0;i<2;i++){float s=i==0?1:-1;float d=hypot(Q[0]-s*.225,(Q[2]-1.285)*1.1);bo=max(bo,sm(.075,.045,d)*step(Q[1],-.30));}c=mix(c,#F5A78F,bo*.7);cor=c;rug=.24+.05*g;alt=-.004*pn+.002*g;''','galinha')
    ve=plastico('#D63B2B',.26,.02);am=plastico('#F2A92B',.28,.02);pr=osl('cor=mix(#16130F,#FFFFFF,sm(.022,.014,hypot(fabs(Q[0])-.150,Q[2]-1.462)));rug=.12;','olho')
    def f(p):
        d=elips(p,(0,.03,.86),(.655,.62,.455));d=su(d,elips(p,(0,-.20,1.33),(.315,.310,.315)),.20)
        for i,(x,y,z)in enumerate(((0,.70,1.36),(-.17,.66,1.27),(.17,.66,1.27))):d=su(d,capsula(p,(x*.5,.42,1.02),(x,y,z),.165,.105),.07)
        for s in(-1,1):d=su(d,elips(p@np.array(Matrix.Rotation(s*.10,3,'Z'),'f4'),(s*.615,.05,.90),(.095,.36,.225)),.035)
        return si(d,.445-p[:,2],.05)
    implicita(f,(-.80,-.72,.40),(.80,.88,1.70),b,.034,6500)
    for y,z,r in((-.36,1.625,.075),(-.215,1.665,.090),(-.075,1.628,.072)):add(ball(lambda p,r=r:V((p.x*.055,p.y*r,p.z*r)),16,12),'crista',ve,(0,y,z))
    for s in(-1,1):
        add(ball(lambda p:V((p.x*.045,p.y*.030,p.z*.050)),14,10),'olho',pr,(s*.135,-.462,1.448));add(ball(lambda p:V((p.x*.050,p.y*.040,p.z*.082)),14,10),'barbela',ve,(s*.045,-.490,1.165))
    implicita(lambda p:su(capsula(p,(0,-.46,1.352),(0,-.675,1.315),.078,.018),capsula(p,(0,-.46,1.305),(0,-.605,1.285),.058,.018),.008),(-.12,-.74,1.2),(.12,-.36,1.46),am,.016,700)
# ---------------------------------------------------------------- roupas de la. A malha e desenhada ponto a ponto: $u conta colunas, $v conta carreiras
TRICO='''
float tu=$u,tv=$v;float tc=floor(tu);float tx=tu-tc-.5;float ty=tv+fabs(tx)*.95;float tl=floor(ty);float tf=(ty-tl-.5)*2;float tq=(fabs(tx)-.25)*4;float po=sqrt(clamp(1-tf*tf*.92,0,1))*sqrt(clamp(1-tq*tq*.94,0,1));float fio=.5+.5*sin((tf*1.1+tq*(tx>0?.9:-.9))*8);float ge=fbm(Q*1.4,3);
'''
LA='cor=c*(.50+.50*po)*(.94+.09*fio)*(1+.05*ge);rug=.93;alt=.026*po+.004*fio;'
VM,CR,PE_,MO='#C93A2B','#F6EBD2','#2F6C86','#E9A834'
@peca('gorro',1024,dist=.7,folga=True)
def _():
    corpo=osl(TRICO.replace('$u','M[0]*62').replace('$v','M[1]*8.6')+'''float li=tl;color c=%s;float fx=li+17;
c=mix(c,%s,step(4.5,fx)*step(fx,5.5)+step(10.5,fx)*step(fx,11.5));float zx=tc/6-floor(tc/6);float zz=fabs(zx*6-3);c=mix(c,%s,step(fabs(zz-(fx-6.5)),.6)*step(6,fx)*step(fx,10));float rb=.5+.5*cos(M[0]*6.2831853*62);if(M[2]>.5){c=%s;float s=M[0]*62;float q=s-floor(s)-.5;float al=sqrt(clamp(1-q*q*4,0,1));float y=M[1]*10;float w=y-floor(y)-.5;po=al*(.75+.25*sqrt(clamp(1-w*w*4,0,1)));}'''%(VM,CR,CR,CR)+LA,'gorro')
    def aux(p):
        a=np.arctan2(p[:,1]/.56,p[:,0]);return a
    def partes(p):
        x,y,z=p.T;a=aux(p);rho=np.hypot(x,y/.56);o=.022*ondas(p,2.4,2,7)+.015*np.sin(a*3+z*2.2)*np.clip(-z,0,1);dom=elips(p,(0,0,-.95),(1.0,.56,1.07));cil=np.maximum((rho-1.0)*.62,np.maximum(z+.95,-2.05-z));d=np.minimum(dom,cil)+o;cu=np.maximum(np.maximum((rho-1.085)*.62,-(rho-.80)*.62),np.abs(z+1.86)-.27);cu=si((rho-1.085)*.62,np.abs(z+1.86)-.27,.09);return d,cu
    def f(p):
        d,c=partes(p);x,y,z=p.T;rho=np.hypot(x,y/.56);return ss(np.minimum(d,c),np.maximum((rho-.90)*.62,z+1.75),.04)
    def masc(v,n):
        d,c=partes(v);a=aux(v);s=np.where(v[:,2]>-.95,-.95+np.arctan2(v[:,2]+.95,np.hypot(v[:,0],v[:,1]/.56))*1.03,v[:,2]);return np.stack([a/TAU+.5,s,(c<d)*1.],1)
    implicita(f,(-1.2,-.76,-2.22),(1.2,.76,.24),corpo,.040,7000,masc=masc)
    pm=osl('''float g=fbm(Q*3,3);float f=fbm(Q*24,3);float h=pow(1-fabs(sn(Q*13)),3);color c=mix(#E9DAB8,#FFF9EA,sm(-.35,.35,f+.4*g));c=mix(c,#FFFFFF,h*.35);c=mix(c,#D9C49A,sm(.1,.5,-f)*.6);cor=c;rug=.97;alt=.030*f+.022*h;''','pompom')
    implicita(lambda p:np.linalg.norm(p-np.array([.05,-.10,.42],'f4'),axis=1)-.40+.055*ondas(p,9,3,4)+.022*ondas(p,24,2,2),(-.46,-.62,-.10),(.56,.42,.94),pm,.032,4200)
def faixa(P,larg,esp,m,dobra=.0,n=26,sem=0,voltas=8.6):
    'tira de malha ao longo de P (largura em x), com ondas de pano. M: coluna, carreira, 0'
    R_=[];MA_=[];s=0
    for i,p in enumerate(P):
        T=(P[min(i+1,len(P)-1)]-P[max(i-1,0)]).normalized();N_=V((1,0,0)).cross(T);N_=N_.normalized()if N_.length>.05 else V((0,-1,0));t=i/(len(P)-1);s+=(p-P[i-1]).length if i else 0;w=larg(t);an=[];ma=[]
        for k in range(n*2):
            l=1 if k<n else -1;u=(k/(n-1)if k<n else(2*n-1-k)/(n-1))*2-1;e=esp*math.sqrt(max(0,1-abs(u)**5))*.5+.004;on=dobra*w*(math.sin(u*4.2+sem+t*3)*.5+.35*math.sin(u*8+t*5+sem*2));an.append(p+V((u*w,0,0))+N_*(e*l+on));ma.append((u*.5+.5,s,0))
        R_.append(an);MA_.append(ma)
    aneis(R_,MA_,m,'faixa',ang=1.4);return s
@peca('cachecol',1024,dist=.7,folga=True)
def _():
    m=osl(TRICO.replace('$u','M[0]*15').replace('$v','M[1]*8.0')+'''float L=$L;float k=min(tl/8.0,L-tl/8.0);color c=%s;c=mix(c,%s,step(.35,k)*step(k,.72)+step(1.42,k)*step(k,1.56));c=mix(c,%s,step(.84,k)*step(k,1.30));float zi=tc-3*floor(tc/3);c=mix(c,%s,step(.98,k)*step(k,1.20)*step(fabs(zi-1),.2));'''%(MO,CR,PE_,CR)+LA,'cachecol',L='7.80')
    P=curva([(-.26,.16,-3.45),(-.24,.18,-2.4),(-.16,.16,-1.2),(-.05,.12,-.30),(0,.02,.10),(.04,-.14,-.25),(.14,-.24,-1.2),(.22,-.27,-2.6),(.25,-.24,-4.05)],9);L=sum((b-a).length for a,b in zip(P,P[1:]));print('cachecol',round(L,3))
    larg=lambda t:.46-.20*math.exp(-((t-.47)/.13)**2);faixa(P,larg,.13,m,.16,sem=1)
    fr=osl('float t=.5+.5*sin(Q[2]*60+atan2(Q[1],Q[0])*2);cor=mix(%s,%s,.0)*(.78+.24*t);rug=.95;alt=.010*t;'%(MO,CR),'franja');g=random.Random(3)
    for b,y0,z0 in((P[0],.16,-3.45),(P[-1],-.24,-4.05)):
        for i in range(9):
            u=(i/8*2-1)*.42;x=b.x+u;y=y0+.05*math.sin(u*9);h=g.uniform(.36,.44);varre(curva([(x,y,z0+.05),(x+g.uniform(-.02,.02),y-.02,z0-h*.5),(x+g.uniform(-.05,.05),y+g.uniform(-.03,.03),z0-h)],4),lambda t:.042-.012*math.sin(t*3)+.008*t,fr,k=8)
@peca('luvas',1024,dist=.45,folga=True)
def _():
    LUV=[(-.415,.03,.20,1,.0),(.405,-.02,-.16,-1,.0)]
    def lo(p,i):x0,y0,a,s,z=LUV[i];x=p[:,0]-x0;y=p[:,1]-y0;c_,s_=math.cos(a),math.sin(a);return np.stack([(x*c_+y*s_)*s,-x*s_+y*c_,p[:,2]-z],1).astype('f4')
    def c2(q,a,b,r,r2):q=np.stack([q[:,0],q[:,1],q[:,0]*0],1);return capsula(q,(*a,0),(*b,0),r,r2)
    def um(p,i):
        q=lo(p,i);mao=c2(q,(0,.02),(.0,.33),.262,.225);ded=c2(q,(.17,-.02),(.375,.205),.105,.095);d2=su(mao,ded,.035);dc=np.maximum(np.abs(q[:,0])-.225-.018*np.cos(q[:,1]*0),np.abs(q[:,1]+.375)-.135);z=q[:,2];co=extr(d2,z,.235,.112);cu=extr(np.maximum(dc,-9),z+.0,.255,.10);return q,su(co,cu,.03),dc
    f=lambda p:np.minimum(um(p,0)[1],um(p,1)[1])+.006*ondas(p,5,2,2)
    def masc(v,n):
        a,b=um(v,0),um(v,1);k=a[1]<b[1];q=np.where(k[:,None],a[0],b[0]);dc=np.where(k,a[2],b[2]);return np.stack([q[:,0],q[:,1],(dc<.02)*1.],1)
    m=osl(TRICO.replace('$u','M[0]*19+40').replace('$v','M[1]*17+40')+'''float X=(tc+.5-40)/19,Y=(tl+.5-40)/17;color c=%s;
/* um coracao, ponto a ponto */
float hx=fabs(floor(X*19+.5)),hy=floor((Y-.16)*17+.5);float lar=hy>2.5?-1:hy>1.5?2.2:hy>-.5?3.2:hy>-1.5?2.2:hy>-2.5?1.2:hy>-3.5?.2:-1;float fl=step(hx,lar)*(hy>1.5?step(.8,hx):1);c=mix(c,%s,fl*step(.5,Nn[2]+.3));
c=mix(c,%s,step(Y,-.155)*step(-.215,Y));
if(M[2]>.5){c=%s;float y=(M[1]+.51)*9;c=mix(c,%s,step(2-.55,y)*step(y,2.05));float s=M[0]*20;float q=s-floor(s)-.5;float w=M[1]*26;w=w-floor(w)-.5;po=sqrt(clamp(1-q*q*4,0,1))*(.75+.25*sqrt(clamp(1-w*w*4,0,1)));}'''%(PE_,CR,CR,VM,CR)+LA.replace('.026','.017'),'luvas')
    implicita(f,(-.95,-.62,-.04),(.95,.72,.32),m,.022,9000,masc=masc)
    cd=osl('float a=atan2(Q[1],Q[0]);float t=.5+.5*sin((Q[0]+Q[1])*70);cor=mix(%s,%s,sm(.4,.6,t))*(.86+.14*t);rug=.9;alt=.006*t;'%(VM,CR),'cordao');varre(curva([(-.34,-.45,.10),(-.36,-.545,.06),(-.22,-.565,.034),(-.05,-.50,.034),(.10,-.545,.034),(.27,-.575,.036),(.36,-.54,.06),(.335,-.45,.10)],8),.030,cd,k=8)
# ---------------------------------------------------------------- o dente e a moeda da fada
@peca('dente',512,dist=.25,folga=True)
def _():
    m=osl('float g=fbm(Q*6,3);float z=Q[2];color c=mix(#FFFDF4,#F3E7C6,sm(.26,.06,z+.02*g));c=mix(c,#F2C9B4,sm(.07,.02,z)*.55);c=mix(c,#FFFFFF,sm(.36,.44,z)*.5);cor=c;rug=.13+.08*sm(.24,.10,z);alt=.0015*sin(z*90)*sm(.40,.25,z)+.001*g;','dente')
    def f(p):
        d=caixa(p*np.array([1,1,1],'f4'),(0,0,.315),(.205,.150,.155),.115);d=ss(d,elips(p,(0,0,.500),(.10,.30,.052)),.05)
        for s in(-1,1):d=su(d,capsula(p,(s*.105,0,.22),(s*.118,.01,.055),.078,.048),.055)
        return d
    implicita(f,(-.26,-.22,-.03),(.26,.22,.52),m,.0145,2600)
@peca('moeda',512,dist=.3,folga=True)
def _():
    m=osl('''float r=hypot(Q[0],Q[1]);float a=atan2(Q[1],Q[0]);float up=step(.5,fabs(Nn[2]));float x=Q[0]*(Nn[2]>0?1:-1),y=Q[1];float g=fbm(Q*5,3);float ri=fbm(vector(Q[0]*40,Q[1]*6,1),3);
float um=max(fabs(x-.012)-.032,fabs(y)-.135);um=min(um,max(fabs((x+.035)-(y-.085)*.9)-.026,max(.062-y,y-.135)));um=min(um,max(fabs(x-.012)-.085,fabs(y+.122)-.018));float nu=sm(.006,-.004,um)*up;
float ra=sm(.10,.0,fabs(sin(a*12))*r)*sm(.180,.190,r)*sm(.245,.235,r)*up;float s=a/6.2831853*12;float da=(s-floor(s)-.5)/12*6.2831853*.335;float es=sm(.020,.012,hypot(da,r-.335))*up;float an=linha(r-.272,.010)*up;float bo=sm(.385,.395,r)*up;
color ou=#E8B443*(1+.06*g),pr=#D4D6D8*(1+.05*g);float ou_=sm(.268,.276,r);color c=mix(pr,ou,ou_);c=mix(c,c*.55,an*.8);float h=.012*nu+.006*ra+.008*es+.014*bo-.008*an;c=mix(c,c*1.14,max(nu,max(es,bo))*.6);c=mix(c,c*.72,sm(.0,.012,.004-um)*0+sm(.018,.004,fabs(um))*up*.5);cor=c;metal=.50;rug=.24+.10*ri+.05*g;alt=h+(1-up)*.006*sin(a*110);''','moeda')
    torno(enxuga(bez([(0,0),(.405,0,.006),(.42,.012,.008),(.42,.058,.008),(.405,.07,.006),(0,.07)],4),.001,.10),m,72,ang=.9)
# ---------------------------------------------------------------- o forno, embaixo do balcao. Frente = -Y; z desce a partir do tampo
CREME_='#F1E6CB'
def caixilho(ext,inn,m,volta=False,avesso=False,nome='caixilho'):
    'aneis de retangulo redondo (largura, altura, raio, centro z, y). avesso: o vao de dentro e maior que a peca, e o volume enganaria a conta da normal'
    o=aneis([[(x,y,z+cz)for x,z in rr(w,h,r,8)]for w,h,r,cz,y in ext+inn],[[(0,0,0)]*36 for _ in ext+inn],m,nome,(False,not volta),volta,ang=.55)
    if avesso:o.data.flip_normals()
    return o
@peca('forno',1024,dist=3.,folga=True)
def _():
    m=osl('''float den=sm(.10,.16,Q[1])*step(max(fabs(Q[0])-6.36,fabs(Q[2]+8.0)-4.86),0);float g=fbm(Q*.5+vector(3),3);float pint=poco(Q*4.5,.05,.14,.35);float su_=sm(.0,.5,fbm(Q*1.1+vector(9),4)-.10*(Q[2]+8));color e=%s*(1+.035*g);e=mix(e,#FFFBEF,quina*.25);
float bo=max(fabs(Q[0])-6.36,fabs(Q[2]+8.0)-4.86);e=mix(e,#4A4B4E,sm(.26,.22,bo)*step(-.02,Q[1]+.02));color d=mix(#3B3E45,#4C4F57,sm(-.4,.4,g));d=mix(d,#8A8D94,pint*.55);d=mix(d,#2B1C14,su_*.55);
float ga=linha(Q[2]+13.18,.030)*step(Q[1],.05);e=mix(e,#5B5548,ga);cor=mix(e,d,den);rug=mix(.22+.04*g,.40+.2*su_,den);alt=-.02*ga*(1-den);'''%CREME_,'forno',quina=.10)
    c=-8.0;caixilho([(17.0,14.6,.12,-7.3,.40),(17.0,14.6,.12,-7.3,.06),(16.9,14.5,.12,-7.3,.0)],[(12.72,9.72,.42,c,.0),(12.60,9.60,.40,c,.06),(12.60,9.60,.40,c,.40),(12.60,9.60,.55,c,8.7),(11.9,8.9,.7,c,9.0)],m,avesso=True)
    cr=cromo(r=.20);cre=esm(CREME_,.20,0,quina=.03)
    for s in(-1,1): # os trilhos da grade
        for z in(-6.4,-8.80,-10.9):varre([(s*6.22,.5,z),(s*6.22,8.6,z)],.085,cr,k=8)
    varre([(-8.3,-.03,-3.02),(8.3,-.03,-3.02)],.040,cr,k=8)
    for i,x in enumerate((-4.8,-1.2,2.4,5.6)):
        torno(enxuga(bez([(.74,-.02),(.74,.05,.03),(.62,.08,.03),(0,.08)],4)),cr,40,loc=(x,0,-1.5),rot=FR)
        def g(p):q=math.hypot(p.x,p.y);k=1+(.030*math.cos(math.atan2(p.y,p.x)*14)if q>.46 and .14<p.z<.40 else 0);return p.x*k,p.y*k,p.z
        torno(enxuga(bez([(.54,.06),(.56,.12,.03),(.52,.42,.08),(.40,.47,.04),(0,.48)],5)),cre,56,loc=(x,0,-1.5),rot=FR,def_=g)
        frente(rr(.075,.36,.035,4),.03,osl('cor=#C8402E;rug=.35;','pt'),x+.0,-.465,-1.5+.22,b=.01,seg=2,aneis=1)
        for k in range(7):a=_r(210-k*40);frente(rr(.06,.06,.029,3),.012,osl('cor=#5B5548;rug=.4;','pt'),x+.93*math.cos(a),.004,-1.5+.93*math.sin(a),b=.004,seg=1,aneis=1)
@peca('forno_porta',1024,dist=1.6,folga=True)
def _():
    m=osl('''float g=fbm(Q*.5+vector(3),3);float bo=max(fabs(Q[0])-5.45,fabs(Q[2]-4.7)-2.75);color e=%s*(1+.035*g);e=mix(e,#FFFBEF,quina*.25);color p=mix(#141518,#1E1F23,sm(-.4,.4,g));float vi=sm(.62,.60,bo);e=mix(e,p,vi);e=mix(e,#C8CDD0,linha(bo-.61,.030)*step(Q[1],-.50));
float tr=sm(.6,.9,Nn[1]);float pint=poco(Q*4.5,.05,.14,.35);color d=mix(#43464D,#555962,sm(-.4,.4,g));d=mix(d,#8A8D94,pint*.5);d=mix(d,#2A1B12,sm(.05,.5,fbm(Q*1.3+vector(4),4))*.45);d=mix(d,#1A1B1E,sm(.16,.10,fabs(bo-1.45)));cor=mix(e,d,tr);rug=mix(mix(.22,.10,vi),.42,tr);alt=.012*linha(bo-1.45,.16)*tr;'''%CREME_,'porta',quina=.08)
    a,b=4.85,4.70;caixilho([(14.2,9.5,.30,a,.0),(14.4,9.7,.34,a,-.06),(14.4,9.7,.34,a,-.44),(14.2,9.5,.30,a,-.55)],[(11.02,5.62,.30,b,-.55),(10.90,5.50,.26,b,-.50),(10.90,5.50,.26,b,-.05),(11.02,5.62,.30,b,.0)],m,volta=True)
    cr=cromo(r=.17);varre([(-5.45,-.95,8.72),(5.45,-.95,8.72)],.200,cr,k=20,seco=lambda a,t:(math.cos(a)*.95,math.sin(a)*1.12))
    for x in(-4.7,4.7):varre([(x,-.50,8.72),(x,-.90,8.72)],.150,cr,k=16);torno(bez([(.26,0),(.26,.05,.03),(.14,.09)],4),cr,28,loc=(x,-.545,8.72),rot=FR)
@peca('forno_grade',512,dist=1.2,folga=True)
def _():
    cr=cromo('#B9BEC2',.28);Z=0
    varre([(x,y,Z)for x,y in rr(12.5,8.0,.35,5)],.085,cr,k=8,fecha=True)
    for i in range(17):x=-5.76+i*.72;varre([(x,-4.0,Z+.035),(x,4.0,Z+.035)],.045,cr,k=6,topo=False)
    for y in(-1.6,1.6):varre([(-6.2,y,Z-.055),(6.2,y,Z-.055)],.060,cr,k=6,topo=False)
TINTA_='''
float m=fbm(Q*.5,3);float pin=fbm(vector($g),3);float cl=fbm(Q*1.1+vector(5),4);float am=quina*.60+.42*cl+.12*sn(Q*5);float las=sm(.52,.56,am);float bor=sm(.44,.52,am);color c=$c*(1+.05*m+.035*pin);c=mix(c,$c*.84,bor*.5);cor=mix(c,mix(#C99C68,#9C6E42,.5+pin),las);rug=mix(.44+.06*pin,.8,las);alt=.006*pin-.014*las;'''
@peca('armario',1024,dist=2.,folga=True)
def _():
    c='#8FA98C';w=osl(TINTA_,'tinta',quina=.12,c=c,g='Q[0]*7,Q[1]*7,Q[2]*.7');h=osl(TINTA_,'tinta',quina=.12,c=c,g='Q[0]*.7,Q[1]*7,Q[2]*7');cr=cromo(r=.22)
    frente(rr(10.2,14.6,.08,3),.40,w,0,.40,-7.3,b=.04,seg=2,aneis=2,peso=.6)
    caixilho([(9.75,13.9,.14,-7.2,.02),(9.75,13.9,.14,-7.2,-.24),(9.62,13.77,.12,-7.2,-.32)],[(7.15,11.3,.10,-7.2,-.32),(6.95,11.1,.08,-7.2,-.24),(6.85,11.0,.08,-7.2,-.09),(6.5,10.65,.08,-7.2,-.09)],w)
    varre(curva([(-4.05,-.30,-4.62),(-4.05,-.56,-4.50),(-4.05,-.66,-4.05),(-4.05,-.68,-3.30),(-4.05,-.66,-2.55),(-4.05,-.56,-2.10),(-4.05,-.30,-1.98)],7),lambda t:.095+.03*math.sin(math.pi*t),cr,k=14,seco=lambda a,t:(math.cos(a)*1.25,math.sin(a)*.8),cima=(0,-1,0))
    for z in(-4.60,-2.0):torno(bez([(.19,-.01),(.19,.04,.02),(.10,.08)],4),cr,24,loc=(-4.05,-.32,z),rot=FR)
