# O dia de vento: a marmita de ferro esmaltado e as presilhas, a caramanhola, o cadeado, a campainha, o mensageiro dos ventos, o capacete e o corta-vento.
from forno import *
from materiais import *
from materiais import madeira
from mathutils import Euler
FR=(math.pi/2,0,0) # olhando para a frente
import materiais;materiais.CAB+='float rrl(float x,float y,float w,float d,float r){float a=fabs(x)-w/2+r;float b=fabs(y)-d/2+r;return hypot(max(a,0),max(b,0))+min(max(a,b),0)-r;}\n'
# Relevo (alt): o forno troca texel inclinado demais (normal z < .80) por vizinho liso. Beira de altura h em largura w: manter 1.5*h/w abaixo de .7
# ---------------------------------------------------------------- chapa: o que e estampado, dobrado e rebitado
def rr2(x,y,w,d,r):
    'distancia ao retangulo de cantos redondos; w e d inteiros'
    a=np.abs(x)-w/2+r;b=np.abs(y)-d/2+r;return np.hypot(np.maximum(a,0),np.maximum(b,0))+np.minimum(np.maximum(a,b),0)-r
def passo(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def contorno(w,d,r,n=11,mx=22,my=9):
    'cantos redondos sempre com a mesma conta de pontos (w e d sao metades). Devolve pontos e normais para fora'
    r=max(r,.02);P_=[];N_=[]
    for q,(sx,sy)in enumerate(((1,1),(-1,1),(-1,-1),(1,-1))):
        for i in range(n+1):a=(q+i/n)*math.pi/2;P_.append((sx*(w-r)+r*math.cos(a),sy*(d-r)+r*math.sin(a)));N_.append((math.cos(a),math.sin(a)))
        ux,uy=((-1,1),(-1,-1),(1,-1),(1,1))[q];a=(q+1)*math.pi/2;p=P_[-1];f=(ux*(w-r)+r*math.cos(a),uy*(d-r)+r*math.sin(a));m=mx if q%2==0 else my
        for j in range(1,m):P_.append((p[0]+(f[0]-p[0])*j/m,p[1]+(f[1]-p[1])*j/m));N_.append((math.cos(a),math.sin(a)))
    return np.array(P_),np.array(N_)
def perfil(P_,lado=1,n=6):
    'perfil da chapa: (afastamento, altura[, raio do canto]). Devolve (afastamento, altura, normal), com a normal exata: o brilho do esmalte nao perdoa'
    P_=[(np.array(p[:2],float),p[2]if len(p)>2 else 0)for p in P_];o=[];nd=lambda d:(lado*d[1],-lado*d[0]);un=lambda v:v/np.linalg.norm(v)
    for i,(p,r)in enumerate(P_):
        a=un(p-P_[i-1][0])if i else un(P_[1][0]-p);c=un(P_[i+1][0]-p)if i<len(P_)-1 else a;f=math.acos(float(np.clip(a@c,-1,1)))
        if f<1e-3:o.append((*p,*nd(a)));continue
        if r<=0:o+=[(*p,*nd(a)),(*p,*nd(c))];continue
        g=math.copysign(1,a[0]*c[1]-a[1]*c[0]);ce=p-a*r*math.tan(f/2)+np.array((-a[1],a[0]))*g*r;k=max(2,math.ceil(n*f/(math.pi/2)))
        for j in range(k+1):e=f*j/k*g;d=np.array((a[0]*math.cos(e)-a[1]*math.sin(e),a[0]*math.sin(e)+a[1]*math.cos(e)));q=ce+np.array((d[1],-d[0]))*g*r;o.append((*q,*nd(d)))
    return o
def aneis_de(pf,w,d,r):return[(w+o,d+o,max(r+o,.02),z,a,b)for o,z,a,b in pf]
def casca(A,m,cy=0.,batidas=(),nome='casca',peso=1.,**k_):
    '''caixa estampada numa chapa so: A = aneis (meia largura, meio fundo, raio, altura, normal para fora, normal para cima), do meio de fora ao meio de dentro.
    batidas = (centro, para onde, fundura, tamanho): amassados suaves. As normais sao exatas: o brilho do esmalte nao perdoa.'''
    vs=[];no=[]
    for w,d,r,z,a,b in A:P_,N_=contorno(w,d,r,**k_);vs.append(np.c_[P_[:,0],P_[:,1]+cy,np.full(len(P_),z)]);no.append(np.c_[N_*a,np.full(len(P_),b)])
    k=len(vs[0]);n=len(A);fs=[(i*k+j,i*k+(j+1)%k,(i+1)*k+(j+1)%k,(i+1)*k+j)for i in range(n-1)for j in range(k)]
    vs=np.concatenate(vs+[[(0,cy,A[0][3])],[(0,cy,A[-1][3])]]);no=np.concatenate(no+[[(0,0,A[0][5])],[(0,0,A[-1][5])]]);no/=np.linalg.norm(no,axis=1,keepdims=True)
    fs+=[((j+1)%k,j,n*k)for j in range(k)]+[((n-1)*k+j,(n-1)*k+(j+1)%k,n*k+1)for j in range(k)]
    for c,v,am,t in batidas:
        c,v,t=np.array(c),np.array(v,float),np.array(t);v/=np.linalg.norm(v);q=(vs-c)/t;e=am*np.exp(-(q**2).sum(1))*np.clip(-(no@v)*2,0,1);g=-2*q/t*e[:,None];no=no-g*((no@v)/(1+g@v))[:,None];no/=np.linalg.norm(no,axis=1,keepdims=True);vs=vs+v*e[:,None]
    return malha(vs,fs,m,nome,nor=no,peso=peso)
def tira(C_,larg,esp,m,x=0.,rel=None,nu=8,nb=2,ang=.9,peso=1.,nome='tira'):
    'chapa dobrada: C_ = linha do meio em (y,z), larg(t) = meia largura em x, rel(u,y,z) = estampado, igual dos dois lados. M.x = estampado, M.y = 0..1 no comprimento'
    C_=np.array(C_,float);n=len(C_);T=np.gradient(C_,axis=0);T/=np.linalg.norm(T,axis=1,keepdims=True);N_=np.c_[T[:,1],-T[:,0]];s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(C_,axis=0),axis=1))];s/=s[-1];larg=larg if callable(larg)else(lambda t,l=larg:l);R_=[];MA_=[]
    for i in range(n):
        w=larg(s[i])-esp/2;U=[(u,1.)for u in np.linspace(-w,w,nu)]+[(w+esp/2*math.sin(a),math.cos(a))for a in[math.pi*(j+1)/(nb+1)for j in range(nb)]]+[(u,-1.)for u in np.linspace(w,-w,nu)]+[(-w-esp/2*math.sin(a),-math.cos(a))for a in[math.pi*(j+1)/(nb+1)for j in range(nb)]];an=[];ma=[]
        for u,l in U:e=float(rel(u,C_[i][0],C_[i][1]))if rel else 0.;h=l*esp/2+e;an.append((x+u,C_[i][0]+N_[i][0]*h,C_[i][1]+N_[i][1]*h));ma.append((e*40,s[i],l))
        R_.append(an);MA_.append(ma)
    k=len(R_[0]);vs=[p for r in R_ for p in r];ma=[p for r in MA_ for p in r];fs=[(i*k+j,i*k+(j+1)%k,(i+1)*k+(j+1)%k,(i+1)*k+j)for i in range(n-1)for j in range(k)]
    for i in(0,n-1): # a ponta fecha em faixas, sem leque
        a=[i*k+j for j in range(k)]
        for j in range(nu-1):q=(a[j],a[j+1],a[2*nu+nb-2-j],a[2*nu+nb-1-j]);fs.append(q[::-1]if i else q)
        for j0 in(nu-1,2*nu+nb-1):q=tuple(a[(j0+j)%k]for j in range(nb+2));fs.append(q[::-1]if i else q)
    o=malha(vs,fs,m,nome,masc=ma,vira=True,peso=peso);o.data.set_sharp_from_angle(angle=ang);return o
def cano(c,r,x0,x1,m,k=16,b=.02,peso=1.):
    'cilindro deitado em x, de quina quebrada'
    o=torno([(0,0),(r-b,0),(r,b),(r,(x1-x0)-b),(r-b,x1-x0),(0,x1-x0)],m,k,loc=(x0,c[0],c[1]),rot=(0,math.pi/2,0),peso=peso,ang=.6);return o
def rebite(p,r,m,rot=FR,h=.5,n=14):return torno(bez([(r,0),(r*.98,r*h*.45,r*.2),(r*.62,r*h,r*.3),(0,r*h*1.08)],3),m,n,loc=p,rot=rot,peso=.8)
# niquel velho: quente, riscado, com um resto de ferrugem nos cantos
NIQUEL='''
float m=fbm(Q*1.6+vector($s),4);float ri=fbm(vector(Q[0]*3+Q[2],Q[1]*34,Q[2]*31),3);float ox=sm(.10,.55,fbm(Q*3.4+vector(7+$s),4)+.10*m);float fe=sm(.36,.62,fbm(Q*6+vector(2+$s),4)+$fe);
color c=mix(#83898E,#B4BABD,sm(-.45,.5,m+.45*ri));c=mix(c,#6F5B45,ox*.42);c=mix(c,#DDE1E1,quina*$cl*(1-ox));c=mix(c,#83431F,fe*.80);cor=c;metal=.72*(1-.45*ox)*(1-fe);rug=.23+.08*ri+.16*ox+.35*fe;alt=.0012*ri-.003*fe;'''
def niquel(s=1,fe=-.10,extra='',quina=.03,cl=.30):return osl(NIQUEL+extra,'niquel',quina=quina,s=s,fe=fe,cl=cl)
# ---------------------------------------------------------------- esmalte. $fora: 1 = onde o jogador pinta
def lascas(L):
    'onde o esmalte saltou: (x,y,z,raio). Deixa em la a distancia ate a beira, negativa dentro'
    v=lambda i:','.join('%.3f'%q[i]for q in L);n=len(L)
    return'float lx[%d]={%s};float ly[%d]={%s};float lz[%d]={%s};float lr[%d]={%s};float la=9;float tl=.1;for(int i=0;i<%d;i++){vector e_=Q-point(lx[i],ly[i],lz[i]);if(length(e_)<lr[i]*3){vector g_=(vector)noise("hash",point(i,$s,3))-vector(.5);float R_=lr[i];float d_=length(e_+g_*dot(e_,g_)*1.6)-R_*(1+.95*sn(e_*(.62/R_)+vector(i*3.1+$s))+.50*sn(e_*(1.5/R_)+vector(i*7.7))+.24*sn(e_*(3.6/R_)+vector(i)));if(d_<la){la=d_;tl=R_;}}}'%(n,v(0),n,v(1),n,v(2),n,v(3),n)
ESMALTE='''
float m=fbm(Q*.6+vector($s),4);float on=fbm(Q*1.5+vector(4+$s),3);vector tr=.03*vector(sn(Q*7),sn(Q*7+vector(4)),sn(Q*7+vector(8)));float fora=$fora;
/* por fora: a cor escolhida, mais escura onde a chapa dobra e o esmalte ficou fino */
float ri=fbm(vector(Q[0]*1.6+Q[1]*.6,Q[1]*15-Q[0]*4,Q[2]*17+Q[0]*2),4);float gasto=sm(.20,.55,ri);
color a=#4FA79B*(1+.075*m+.03*on);a=mix(a,a*.74,quina*.55);a=mix(a,a*.62,poco(Q*3.1+tr,.03,.075,.16)*.7);$lascas
a=mix(a,color(.33)*(1+.045*m),sm(.09,.03,la));
/* por dentro: creme pintalgado */
float s1=poco(Q*4.1+tr*3+vector(3),.10,.25,.36);float s2=poco(Q*9.5+tr*5+vector(1),.12,.28,.42);color b=#F3E9D5*(1+.020*m);b=mix(b,#E4D2B1,sm(.05,.6,m)*.30);b=mix(b,b*.90,quina*.30);b=mix(b,#34405A,max(s1*.90,s2*.62)*$pin);
color c=mix(b,a,fora);float rg=.105+.025*m+.07*gasto;float al=.0075*on+.0012*sn(Q*7);$extra
/* a lasca: beira clara do vidro quebrado, o fundo quase preto, e o ferro enferrujando no meio */
float dq=sm(.009,-.007,la);float fu=sm(-.008,-.034,la+.014*sn(Q*17));float fe=sm(-.20,.34,fbm(Q*7+vector(6),4));color fr=mix(#2E2928,#4E423C,.5+fbm(Q*15,3));fr=mix(fr,#6B3B22,fe*.78);fr=mix(fr,#94592F,sm(.16,.5,fbm(Q*13+vector(2),3))*.50);
float beira=linha(la-.003,.010)*(1-dq)*sm(.045,.10,tl)*sm(-.35,.25,sn(Q*6+vector(4)));float halo=sm(.11,.0,la)*(1-dq)*sm(-.15,.35,fbm(Q*5+vector(9),3));c=mix(c,#A8703C,halo*.42);c=mix(c,mix(#FFF7E6,c,.35),beira*.75);c=mix(c,mix(#1D2129,fr,fu),dq);
cor=c;tinta=fora*(1-sm(.018,-.006,la))*(1-.45*halo);rug=mix(rg,mix(.30,.82,fu),dq);metal=.12*dq*fu;alt=al*(1-dq)-.0125*sm(.012,-.018,la)-.004*fu*dq+.0022*fbm(Q*22,3)*dq*fu;'''
def esmalte(L,fora,s=1,pin=1.,extra='',quina=.07):return osl(ESMALTE.replace('$lascas',lascas(L)),'esmalte',quina=quina,fora=fora,s=s,pin=pin,extra=extra)
# a beira enrolada: azul quase preto, gasta ate o ferro onde a mao pega
BORDA='''
float m=fbm(Q*.9+vector($s),4);float g=fbm(Q*3.6+vector(3+$s),4)+.12*sn(Q*9)+.13*sm(3.8,4.6,length(vector(Q[0],(Q[1]-($cy))*1.25,0)));float la=sm(.37,.41,g);float bo=sm(.33,.37,g)*(1-la);float fe=sm(-.1,.35,fbm(Q*8+vector(5),3));
color c=mix(#141C2F,#22304E,sm(-.5,.5,m));c=mix(c,#4C5B78,bo*.35);color f=mix(#4B4541,#7C736A,.5+fbm(Q*12,3));f=mix(f,#9A5A2E,fe*.65);cor=mix(c,f,la);rug=mix(.19+.05*m,.55,la);metal=.25*la*(1-fe);alt=-.006*la+.002*m;'''
def borda(w,d,r,z,rt,cy=0.,s=1):P_,_n=contorno(w,d,r,11,4,3);varre([(x,y+cy,z)for x,y in P_],rt,osl(BORDA,'borda',s=s,cy=cy),k=10,fecha=True)
# ---------------------------------------------------------------- a lata: tres bases, a tampa e a presilha. Por fora as tres sao a mesma
W0,D0,R0,PISO,ABA=3.765,2.765,.93,.225,1.07
FORA_B='max(step(-.16,rrl(Q[0],Q[1],7.53,5.53,.93)),step(Q[2],.14))*step(Q[2],1.064)'
LASCAS_B=[(-3.44,-2.45,.08,.235),(3.50,-2.47,.93,.150),(3.36,-2.56,.78,.045),(.58,-2.695,.50,.105),(.24,-2.70,.36,.026),(-.95,-2.70,.05,.095),(1.20,-2.74,.10,.045),(3.76,.70,.88,.075),(-3.76,-.80,.26,.070),(3.45,2.45,.09,.160),(-3.49,2.48,.92,.120),(3.74,-1.2,.09,.060)]
TRINCA='''float dr=length(vector((Q[0]-.45)/.66,0,(Q[2]-.42)/.42));float tk=pow(1-fabs(fbm(vector(Q[0]*2.3,Q[2]*2.3,3),3)),26)*sm(.40,.75,dr)*sm(1.7,1.05,dr)*step(Q[1],-2.5)*fora;c=mix(c,c*.50,tk*.65);al-=.002*tk;
float po=sm(.10,.0,Q[2]-.02)*fora*sm(-.3,.3,fbm(Q*3,3));c=mix(c,c*.80,po*.5);float sj=(1-fora)*sm(.05,.0,fabs(Q[2]-.232))*$canto;c=mix(c,#B99E74,sj*.40);
float gf=sm(.50,.60,sn(vector(Q[0]*.5+Q[1]*.22,Q[1]*19-Q[0]*3.1,1)))*sm(.25,.6,sn(Q*.8+vector(5)))*(1-fora)*step(Q[2],.23);c=mix(c,#A9A08E,gf*.35);rg+=.10*gf;'''
def dobra(p,hw,topo,m,eixo='y',l=(-2.54,2.54)):
    'divisoria: chapa dobrada ao meio, com a dobra redonda para cima'
    r=min(hw,.13);A=perfil([(hw,.19),(hw,.55),(hw,topo,r)]+([(.075,topo,.05),(.045,topo-.032,.04),(0,topo-.032)]if hw>.2 else[(0,topo)]),1,8);A=A+[(-u,z,-a,b)for u,z,a,b in A[::-1]][1:];k=len(A);vs=[];no=[];fs=[];e=.016
    for y,q,ny in((l[0],e,-.7),(l[0]+e,0,0),(l[0]*.33,0,0),(l[1]*.33,0,0),(l[1]-e,0,0),(l[1],e,.7)):
        for u,z,a,b in A:x=p+u-a*q;zz=z-b*q;vs.append((x,y,zz)if eixo=='y'else(y,x,zz));v=(a*(1-abs(ny)),ny,b*(1-abs(ny)));n=math.sqrt(sum(c*c for c in v));v=[c/n for c in v];no.append((v[0],v[1],v[2])if eixo=='y'else(v[1],v[0],v[2]))
    fs=[(i*k+j,i*k+j+1,(i+1)*k+j+1,(i+1)*k+j)for i in range(5)for j in range(k-1)]+[tuple(range(k)),tuple(range(5*k,6*k))];return malha(vs,fs,m,'dobra',nor=no)
def suporte(s,m):
    'onde a presilha gira: chapa rebitada, duas orelhas e o pino'
    macio(rr(1.50,.34,.09,4),.040,m,b=.016,b2=.004,seg=2,aneis=2,loc=(s,-D0+.006,.45),rot=FR)
    for t in(-1,1):
        P_=[(-2.78,.355),(-2.90,.365),(-2.955,.40),(-2.968,.465),(-2.955,.53),(-2.90,.565),(-2.78,.575)];o=macio(P_[::-1],.075,m,b=.014,seg=2,aneis=2,rot=(math.pi/2,0,math.pi/2),loc=(s+t*.675-.0375,0,0));rebite((s+t*.7125,-2.925,.465),.034,m,rot=(0,t*math.pi/2,0));rebite((s+t*.40,-D0-.034,.565),.040,m)
    cano((-2.94,.465),.026,s-.66,s+.66,m,10,.004)
def dobradica(s,m):
    'por tras: a folha rebitada e os dois canudos; o do meio e da tampa'
    macio(rr(1.40,.44,.08,4),.034,m,b=.014,b2=.004,seg=2,aneis=2,loc=(s,D0-.006,.835),rot=(math.pi/2,0,math.pi))
    for t in(-.5,.5):cano((2.915,1.093),.098,s+t-.245,s+t+.245,m,18);rebite((s+t*.9,D0+.028,.745),.042,m,rot=(-math.pi/2,0,0))
def base_lata(w,d,divs,dentro):
    'w, d = meia largura e meio fundo do vao inteiro; divs = (eixo, lugar, meia espessura)'
    beira='-rrl(Q[0],Q[1],%g,%g,.40)'%(2*w,2*d)
    for e,p,h in divs:beira='min(%s,fabs(fabs(Q[%d]-(%g))-%g))'%(beira,0 if e=='y'else 1,p,h)
    m=esmalte(LASCAS_B+dentro,FORA_B,3,extra=TRINCA.replace('$canto','sm(.10,.0,%s)'%beira))
    A=aneis_de(perfil([(-2.3,0),(-1.0,0),(0,0,.24),(0,.36),(0,.48),(0,.60),(0,.72),(0,.84),(0,.96),(0,ABA),(-.03,ABA)]),W0,D0,R0)+aneis_de(perfil([(.10,ABA),(0,ABA,.07),(0,.80),(0,PISO,.16),(-1.0,PISO),(-2.0,PISO)]),w,d,.40)
    casca(A,m,batidas=[((.45,-D0,.42),(0,1,0),.085,(.62,1.2,.40)),((-3.42,-2.42,.34),(.75,.66,0),.055,(.42,.42,.34))]);
    for e,p,h in divs:dobra(p,h,1.08,m,e,(-(d if e=='y'else w)-.065,(d if e=='y'else w)+.065))
    borda(3.730,2.730,.895,1.127,.068);n=niquel(5,-.02,cl=.10)
    for s in(-2,2):suporte(s,n);dobradica(s,n)
for nb,arg in(('metades',(3.35,2.475,[('y',0,.25)],[(.05,1.05,1.07,.060),(-.10,-1.60,1.06,.036),(-3.36,1.40,1.04,.050),(2.10,-2.56,1.06,.040)])),
    ('pistas',(3.35,2.50,[('x',0,.10)],[(1.30,.02,1.08,.055),(-2.05,-.03,1.07,.036),(-3.36,1.40,1.04,.050),(2.10,-2.56,1.06,.036)])),
    ('asas',(3.48,2.475,[('y',-.975,.045),('y',.975,.045)],[(.975,.90,1.08,.050),(-.975,-1.30,1.07,.036),(-3.50,1.40,1.04,.045),(2.10,-2.56,1.06,.040)]))):
    peca('base_lata_'+nb,1024,64,tinta=True,baixo=.15,dist=1.1,forca=.20)(lambda arg=arg:base_lata(*arg))
# ---- a tampa: origem na dobradica, y do Blender = para tras
YT=-2.9;WT,DT,RT=3.84,2.84,.99
FORA_T='1-step(rrl(Q[0],Q[1]+2.9,7.44,5.44,.86),0)*step(Q[2],.36)'
LASCAS_T=[(3.47,-5.39,.39,.190),(3.66,-5.10,.30,.050),(-3.61,-5.14,.34,.120),(-3.47,-.42,.40,.150),(.92,-5.69,.36,.080),(3.77,-2.10,.35,.060),(-3.76,-3.40,.38,.045),(-2.30,-5.21,.47,.034),(3.31,-1.15,.47,.040),(3.40,-5.30,.18,.050),(-3.66,-1.9,.10,.045)]
@peca('tampa_lata',1024,64,tinta=True,baixo=1.,dist=.9,forca=.20)
def _():
    ex='''float dv=rrl(Q[0],Q[1]+2.9,6.78,4.78,.54);float vk=sm(.075,.0,fabs(dv))*fora;c=mix(c,c*.80,vk*.55);float rk=sm(.54,.62,sn(vector(Q[0]*.45+Q[1]*.16,Q[1]*21-Q[0]*4.4,2)))*sm(.15,.6,sn(Q*.7+vector(2)))*fora*step(.46,Q[2]);c=mix(c,c*1.16,rk*.35);rg+=.12*rk;al-=.0010*rk;'''
    m=esmalte(LASCAS_T,FORA_T,8,pin=0,extra=ex)
    casca(aneis_de(perfil([(-2.5,.485),(-1.2,.483),(-.62,.479),(-.535,.478,.035),(-.480,.416,.028),(-.420,.416,.028),(-.370,.446,.030),(-.30,.446),(-.045,.446,.165),(-.045,.14),(-.045,.04),(-.06,.02),(-.11,.02),(-.13,.04),(-.13,.30,.14),(-.355,.30,.03),(-.405,.274,.03),(-.485,.274,.03),(-.535,.30,.03),(-.62,.30),(-1.2,.30),(-2.5,.30)],-1,4),WT,DT,RT),m,cy=YT,n=10,mx=13,my=9,batidas=[((1.55,-5.60,.42),(0,.55,-.8),.040,(.70,.42,.40)),((-3.45,-1.0,.44),(.5,0,-.86),.030,(.36,.60,.40))])
    borda(3.780,2.780,.930,.030,.060,YT,4);n=niquel(9,-.04,cl=.10);ca=lambda y0,g:[(y0+g*(-.21+.180*math.sin(a)),.281+.180*math.cos(a))for a in[i/6*math.pi/2 for i in range(7)]]
    for s in(-2,2):
        cano((0,-.04),.098,s-.225,s+.225,n,18);tira([(-.41,.461),(-.34,.461)]+ca(-.06,1)+[(-.09,.18),(-.09,.06)],.42,.028,n,x=s,nu=5)
        tira([(-5.39,.461),(-5.46,.461)]+ca(-5.74,-1)+[(-5.71,.21),(-5.718,.175),(-5.745,.155),(-5.785,.158),(-5.815,.185),(-5.828,.225)],.50,.028,n,x=s,nu=6);cano((-5.832,.262),.050,s-.50,s+.50,n,14)
        for t in(-.24,.24):rebite((s+t,-.365,.472),.050,n,rot=(0,0,0),h=.32);rebite((s+t*1.3,-5.435,.472),.050,n,rot=(0,0,0),h=.32)
# ---- a presilha: origem no pino de baixo; em pe = fechada; frente para -y. Fica dentro do contorno que a dobradica do motor conhece
@peca('trava_lata',512,64,dist=.6,forca=.35,folga=True)
def _():
    gi=lambda c,r,g0,g1,n:[(c[0]+r*math.cos(math.radians(g0+(g1-g0)*i/n)),c[1]+r*math.sin(math.radians(g0+(g1-g0)*i/n)))for i in range(n+1)]
    me=[(-.045,.045),(-.052,.12),(-.078,.20),(-.105,.30),(-.125,.42),(-.135,.55),(-.138,.68),(-.132,.80),(-.126,.90),(-.128,.99),(-.140,1.07),(-.1575,1.165)];z=np.linspace(.045,1.165,30);y=interp([p[1]for p in me],[p[0]for p in me],z)
    C_=gi((0,.045),.045,500,180,10)[:-1]+[(float(a),float(b))for a,b in zip(y,z)]+gi((-.205,1.165),.0475,0,318,11)[1:]
    pan=lambda u,z:rr2(np.array([u]),np.array([z-.590]),.86,.56,.15)[0]
    rel=lambda u,y,z:-.026*passo(.0,-.075,pan(u,z))if .2<z<1.0 and y>-.2 else 0.
    ex='''float pd=rrl(Q[0],Q[2]-.590,.86,.56,.15);float mei=step(.2,Q[2])*step(Q[2],1.0)*step(-.20,Q[1])*step(Q[1],-.05);float fri=0;for(int i=0;i<3;i++)fri=max(fri,sm(.026,.004,fabs(Q[2]-.500-i*.090))*sm(.300,.265,fabs(Q[0])));fri*=mei;float va=linha(pd-.030,.035)*mei;
c=mix(c,#6E5A42,va*.42);c=mix(c,#F3EFE4,linha(pd+.035,.030)*mei*.35);c=mix(c,#7A664C,sm(.7,.2,fri)*sm(.05,.3,fri)*.40);cor=c;alt+=.0100*fri*(Q[1]<-.13?1:-1);rug+=.10*va;'''
    n=niquel(2,-.12,ex);tira(C_,lambda t:.50+.08*float(passo(.165,.235,t))-.115*float(passo(.775,.850,t)),.045,n,rel=rel,nu=15,nb=3)
    tira([(-.106,1.015),(-.104,1.055),(-.085,1.086),(-.045,1.100),(.030,1.101),(.082,1.092),(.108,1.062),(.113,1.012)],.40,.040,n,nu=5)
# ---------------------------------------------------------------- desenho a traco: numeros da roda, gravados e marcas
def ligado(*P_):return[(*a,*b)for a,b in zip(P_,P_[1:])]
def volta(cx,cy,rx,ry,g0,g1,n=8):return ligado(*[(cx+rx*math.cos(math.radians(g0+(g1-g0)*i/n)),cy+ry*math.sin(math.radians(g0+(g1-g0)*i/n)))for i in range(n+1)])
def leva(S_,k,dx=0.,dy=0.,kx=None):kx=kx or k;return[(a*kx+dx,b*k+dy,c*kx+dx,d*k+dy)for a,b,c,d in S_]
def tracos(S_,x,y,n='dt',cheio=False):
    'S_ = trechos (x0,y0,x1,y1). Deixa em n a distancia ate o traco mais perto; cheio = contorno fechado, negativa por dentro'
    k=len(S_);v=lambda i:','.join('%.4f'%s[i]for s in S_)
    return('float %s_s=1;'%n if cheio else'')+'float %s=9;{float a_[%d]={%s};float b_[%d]={%s};float c_[%d]={%s};float d_[%d]={%s};float x_=%s;float y_=%s;for(int i=0;i<%d;i++){float u_=c_[i]-a_[i];float w_=d_[i]-b_[i];float t_=clamp(((x_-a_[i])*u_+(y_-b_[i])*w_)/max(u_*u_+w_*w_,0.000001),0,1);%s=min(%s,hypot(x_-a_[i]-t_*u_,y_-b_[i]-t_*w_));%s}%s}\n'%(n,k,v(0),k,v(1),k,v(2),k,v(3),x,y,k,n,n,'if((b_[i]>y_)!=(d_[i]>y_)&&x_<u_*(y_-b_[i])/(w_==0?1:w_)+a_[i])%s_s=-%s_s;'%(n,n)if cheio else'','%s*=%s_s;'%(n,n)if cheio else'')
_seis=ligado((.17,.50),(-.04,.33),(-.19,.10),(-.27,-.12))+volta(0,-.20,.28,.30,165,525,14)
NUM=[volta(0,0,.27,.50,0,360,18),ligado((-.17,.30),(.05,.50),(.05,-.50)),volta(0,.215,.27,.285,165,-32,9)+ligado((.229,.064),(-.29,-.50),(.30,-.50)),volta(0,.245,.24,.255,150,-90,9)+volta(0,-.225,.28,.275,90,-150,10),
    ligado((.12,.50),(-.30,-.17),(.33,-.17))+ligado((.12,.16),(.12,-.50)),ligado((.25,.50),(-.19,.50),(-.23,.06))+volta(-.01,-.18,.29,.32,140,-145,12),_seis,ligado((-.28,.50),(.28,.50),(-.07,-.50)),
    volta(0,.25,.225,.25,0,360,14)+volta(0,-.23,.28,.27,0,360,14),[(-a,-b,-c,-d)for a,b,c,d in _seis]]
# ---------------------------------------------------------------- a caramanhola: corpo mole com cintura para a mao; do ombro para cima e igual a garrafa
BICI=volta(-.21,-.05,.125,.125,0,360,14)+volta(.21,-.05,.125,.125,0,360,14)+ligado((-.21,-.05),(-.02,-.06),(.14,.12),(-.09,.13),(-.21,-.05))+ligado((-.02,-.06),(-.105,.19),(-.15,.20),(-.06,.20))+ligado((.21,-.05),(.125,.20),(.19,.215))
@peca('caramanhola',512,dist=.8)
def _():
    m=osl('''float a=atan2(Q[0],-Q[1]);float s=a*.70;float z=Q[2];float h=.0045*fbm(Q*1.9,3);'''+tracos(leva(BICI,1.18,0,.55),'s','z')+'''h+=.0140*sm(.042,.010,dt);
float ti=floor((z-.34)/.075+.5);float dz=fabs(z-.34-ti*.075);float lo=ti-2*floor(ti/2)<.5?.115:.065;h+=.0100*sm(.028,.004,dz)*step(0,ti)*step(ti,6)*sm(lo+.012,lo-.012,fabs(s-.74+(.115-lo)));
float gr=sm(.30,.55,sn(vector(Q[0]*19,Q[1]*19,Q[2]*1.3)))*sm(.05,.4,sn(Q*1.4+vector(3)))*step(z,1.75);h-=.0022*gr;h+=.0012*sn(Q*24);
cor=mix(#DDE9E3,#F2F5EE,.5+fbm(Q*1.2,3));cor=mix(cor,#C3CFC9,gr*.4);rug=.34+.10*gr;alt=h;''','cara')
    def r_(z):
        w=float(passo(.80,.985,z)*(1-passo(1.345,1.50,z)));r=.70-.064*w
        for i in range(4):q=(z-1.035-i*.0875)/.041;r+=.020*math.sqrt(1-q*q)if abs(q)<1 else 0
        for c in(.185,.245):r-=.015*math.exp(-((z-c)/.014)**2)
        return r-.013*math.exp(-((z-1.565)/.016)**2)
    corpo=[(r_(z),z)for z in np.linspace(.12,1.60,186)]
    pf=enxuga(bez([(0,.06),(.40,.05,.10),(.50,0,.03),(.58,0,.06),(.69,.07,.07),(.70,.115)],4)+corpo+bez([(.70,1.61),(.695,1.68,.13),(.60,1.90,.16),(.45,2.06,.08),(.44,2.15,.03),(.49,2.165,.02),(.49,2.21,.02),(.435,2.225,.03),(.435,2.41,.02),(.42,2.445,.02),(.375,2.445,.02),(.36,2.40,.02),(.36,2.10,.05),(0,2.0)],5),.0024)
    def g(p):
        a=math.atan2(p.x,-p.y);k=1 # apertada tantas vezes que guardou a marca da mao
        for a0,z0,l,t,f in((.95,.62,.55,.26,.030),(-2.1,.72,.60,.30,.024),(-.75,1.62,.5,.12,.014)):da=(a-a0+math.pi)%TAU-math.pi;k-=f*math.exp(-(da/l)**2-((p.z-z0)/t)**2)if math.hypot(p.x,p.y)>.55 else 0
        return p.x*k,p.y*k,p.z
    torno(pf,m,60,def_=g,ang=1.1)
@peca('caramanhola_tampa',512,dist=.45,forca=.35)
def _():
    lar=plastico('#E67F3C',.34,.030,'''float gs=sm(.30,.55,sn(vector(Q[0]*3,Q[1]*3,Q[2]*24)))*step(.3,un(Q*2));c=mix(c,#F2A56B,gs*.25);float si=sm(.05,.0,fabs(Q[2]-.565))*sm(-.2,.4,fbm(Q*5,3));c=mix(c,c*.62,si*.5);
float t_=atan2(Q[0],-Q[1]);float rr_=hypot(Q[0],Q[1]);float se=0;for(int i=0;i<2;i++){float u=t_+(i-.5)*3.14159*1.0;u=u-6.28318*floor(u/6.28318+.5);float ar=sm(.012,.004,fabs(rr_-.415))*sm(.42,.40,fabs(u));float po=rr_-.415;float su_=(u-.46)*.415;se=max(se,max(ar,sm(.012,.0,fabs(po)+su_*.9-.030)*step(-.045,su_)));}se*=step(.44,Q[2]);alt+=.010*se;c=mix(c,c*1.18,se*.5);cor=c;rug=$r+.05*m+.08*gs;''')
    bi=plastico('#F1E3C6',.40,.030,'''float de=poco(vector(t2x(Q)*3.1,Q[2]*13,0),.16,.30,.55);c=mix(c,#CDB58C,de*.35);float su=sm(.06,.0,Q[2]-.69)*sm(-.3,.3,fbm(Q*6,3));c=mix(c,#D8BC8C,su*.5);cor=c;alt=-.006*de*step(.75,Q[2]);'''.replace('t2x(Q)','atan2(Q[0],Q[1])'))
    def g(p):
        r=math.hypot(p.x,p.y)
        if r>.50 and .085<p.z<.385:c=math.cos(math.atan2(p.y,p.x)*20);k=1+.026*(math.copysign(abs(c)**.6,c)*.5+.5)-.004
        else:k=1
        return p.x*k,p.y*k,p.z
    torno(enxuga(bez([(0,.40),(.47,.40,.02),(.485,0,.01),(.525,0,.015),(.543,.03,.02),(.543,.07,.01),(.551,.090,.01),(.551,.380,.01),(.543,.40,.01),(.530,.455,.05),(.400,.525,.10),(.275,.560,.04),(.238,.600,.03),(.228,.665,.015),(.205,.680,.01),(0,.68)],5),.0014),lar,120,def_=g,ang=1.1)
    torno(enxuga(bez([(.152,.60),(.152,.745,.02),(.212,.765,.015),(.222,.785,.015),(.222,.825,.02),(.196,.862,.03),(.170,.880,.02),(.164,.925,.02),(.143,.950,.02),(.085,.950,.02),(.066,.925,.015),(.062,.82),(0,.82)],5),.0012),bi,36,ang=1.1)
# ---------------------------------------------------------------- o cadeado de numeros: latao gasto, duas rodas e o arco de aco
# o eixo das rodas passa em y .66 e .06 a frente do meio (EIXO em scripts/cadeado.gd): elas saltam para o polegar pegar
LATAO='''
float m=fbm(Q*1.7+vector($s),4);float ri=fbm(vector(Q[0]*4+Q[2]*2,Q[1]*21,Q[2]*29-Q[0]*6),3);float ox=sm(-.05,.50,fbm(Q*3.1+vector(5+$s),4)+.12*m);float zi=sm(.22,.55,fbm(Q*7+vector(11+$s),4));
color c=mix(#A97C36,#CFA455,sm(-.45,.45,m+.4*ri));c=mix(c,#7B5A2B,ox*.55);c=mix(c,#5E6B4E,zi*.18);c=mix(c,#F0D28C,quina*.55*(1-ox*.5));metal=.74-.30*ox;rug=.26+.07*ri+.18*ox;alt=.0012*ri;'''
def latao(s=1,extra='',quina=.03):return osl(LATAO+extra+'cor=c;','latao',quina=quina,s=s)
_as=[(0,.140),(.026,.125),(.040,.085),(.105,.108),(.200,.100),(.290,.055),(.375,-.045),(.280,-.004),(.190,.016),(.105,.004),(.052,-.030),(.040,-.070),(.092,-.200),(.030,-.128),(0,-.104)]
ANDORINHA=ligado(*_as,*[(-x,y)for x,y in _as[-2:0:-1]],_as[0])
@peca('cadeado_corpo',512,64,dist=.45,forca=.45)
def _():
    def f(p):
        x,y,z=p.T;d=extr(rr2(x,z-.70,1.60,1.40,.23),y+.38,.76,.075)
        for s in(-.34,.34):d=ss(d,np.maximum(np.maximum(np.hypot(y+.06,z-.66)-.445,np.abs(x-s)-.256),y-.335),.022)
        for s in(-.44,.44):d=ss(d,np.maximum(np.hypot(x-s,y)-.128,1.125-z),.020)
        return d
    ex='''float fr=step(.30,fabs(Q[1]))*step(.6,fabs(Nn[1]));float pa=rrl(Q[0],Q[2]-.70,1.38,1.18,.12);float ja=min(rrl(Q[0]-.34,Q[2]-.66,.606,.722,.075),rrl(Q[0]+.34,Q[2]-.66,.606,.722,.075));float re=max(pa,-ja);float pn=sm(.011,-.013,re)*fr;
'''+tracos(leva(ANDORINHA,.70,0,1.163),'Q[0]','Q[2]','dt',True)+'''float pp=0;float em=sm(.008,-.010,dt)*fr;float pe_=0;for(int i=1;i<4;i++)pe_=max(pe_,sm(.009,.002,fabs(fabs(Q[0])-.055-i*.045-.35*(1.16-Q[2])))*step(dt,-.010)*step(.036,fabs(Q[0])));
float li=0;for(int i=0;i<2;i++)li=max(li,sm(.017,.004,fabs(Q[2]-.188-i*.060))*sm(.50,.47,fabs(Q[0])));li*=fr;
float ma=sm(.022,.010,fabs(Q[2]-.66))*max(sm(.030,.022,fabs(fabs(Q[0])-.690)),sm(.034,.026,fabs(Q[0])))*fr;
float gz=sn(Q*38)*.5+.5*sn(Q*61);alt+=-.0105*pn+.0012*gz*pn+.0074*em-.0026*pe_*em-.0056*li-.0055*ma;c=mix(c,c*.60,pn*(.55+.25*gz));c=mix(c,#E2BE74,em*.65);c=mix(c,c*.55,pe_*em);c=mix(c,c*.45,li*.7);rug+=.13*pn*(1-em);c=mix(c,c*.55,linha(re,.020)*fr*.55);c=mix(c,#B5402F,ma*sm(-.45,.05,fbm(Q*13,3)));metal*=1-.8*ma;
float ca=sm(.460,.450,hypot(Q[1]+.06,Q[2]-.66))*step(Q[1],.342)*sm(.268,.262,fabs(fabs(Q[0])-.34));float bu=sm(.137,.130,hypot(fabs(Q[0])-.44,Q[1]))*step(Q[2],1.385)*step(1.1,Q[2]);float de=max(ca,bu);c=mix(c,#1E1812,de*.88);metal*=1-.7*de;rug=mix(rug,.75,de);'''
    m=latao(3,ex);implicita(f,(-.86,-.44,-.05),(.86,.44,1.46),m,.0175,4600)
    for x in(-.655,.655):
        for z in(.145,1.255):
            for l in(-1,1):rebite((x,l*.376,z),.042,m,rot=(l*-math.pi/2,0,0)if l>0 else FR,h=.10,n=12)
@peca('cadeado_roda',512,64,dist=.25,forca=.35)
def _():
    ap=.42*math.cos(math.pi/10);SE=[(-.1225,-.0085),(-.1165,-.0020),(-.108,0),(.108,0),(.1165,-.0020),(.1225,-.0085),(.1298,-.024)];R_=[]
    for x,e in((-.24,.022),(-.234,.006),(-.222,0),(.222,0),(.234,.006),(.24,.022)):
        an=[]
        for k in range(10):
            a=k*TAU/10;d=(-math.cos(a),math.sin(a));t=(math.sin(a),math.cos(a))
            for s,h in SE:q=(ap+h-e);an.append((x,d[0]*q+t[0]*s*(1-e*2),d[1]*q+t[1]*s*(1-e*2)))
        R_.append(an)
    S_=[]
    for k in range(10):S_+=leva(NUM[k],.176,0,k*10,.205)
    ex='''{float fi=atan2(Q[2],-Q[1]);float k=floor(fi/.6283185+.5);float v=tan(fi-k*.6283185)*.3994;float kk=k-10*floor(k/10);float lado=step(.9,fabs(Nn[0]));'''+tracos(S_,'Q[0]','v+kk*10')+'''
float fa=sm(.183,.177,fabs(Q[0]))*(1-lado);float dn_=dt+.0025*sn(Q*33);float nu=sm(.0285,.0205,dn_)*fa;float gu=sm(.017,.006,fabs(fabs(v)-.1298));float vi=linha(fabs(Q[0])-.186,.010)*(1-lado);
color t=mix(#1D232B,#2B333D,.5+fbm(Q*5,3));float pu=sm(.34,.50,fbm(Q*8+vector(4),4)+.30*sm(.095,.128,fabs(v))+.16*sm(.13,.176,fabs(Q[0])))*(1-sm(.085,.055,dt)*.9);t=mix(t,c*.80,pu*.75);
float ra=(.5+.5*sin(fi*40))*sm(.186,.196,fabs(Q[0]))*(1-lado);c=mix(c,c*.62,(1-ra)*step(.190,fabs(Q[0]))*(1-lado)*.55);
c=mix(c,t,fa);color cr=mix(#FBF1DA,#E9D9B6,sm(-.2,.5,fbm(Q*9,3)));c=mix(c,cr,nu);c=mix(c,c*.40,max(gu*.85,vi*.7));float ti_=fa*(1-pu*.75);metal=mix(metal,.04,max(ti_,nu));rug=mix(rug,.40,ti_);rug=mix(rug,.55,nu);alt+=-.0052*sm(.030,.012,dn_)*fa+.0045*ra-.0040*vi;}'''
    m=latao(6,ex,.02);loft(R_,m,ang=.55,tampas=(False,False))
    for i,g in((0,1),(-1,-1)):R=[(x,y*.45,z*.45)for x,y,z in R_[i]];loft([R_[i],R][::g],m,ang=.55,tampas=(g<0,g>0),vira=False,peso=.35)
@peca('cadeado_arco',256,64,dist=.35)
def _():
    m=osl('''float g=fbm(Q*2.1,4);float r1=sm(.45,.7,sn(vector(Q[0]*5+Q[2]*2,Q[1]*31,Q[2]*17-Q[0]*3)));float en=sm(.060,.040,fabs(Q[2]+.13))*step(.30,Q[0])*sm(.40,.37,Q[0]);float ba=sm(.10,-.12,Q[2]);float fe=sm(.28,.55,fbm(Q*5+vector(2),4)+.28*ba);
color c=mix(#A9B0B4,#D6DADB,sm(-.4,.4,g));c=mix(c,#F2F3F0,r1*.4);c=mix(c,#77654F,fe*.55);c=mix(c,c*.70,ba*.6);c=mix(c,#2A2622,en*.85);cor=c;metal=.88*(1-.6*fe)*(1-.7*en);rug=.13+.05*g+.12*r1+.35*fe;alt=-.0012*r1-.007*en;''','aco')
    varre([(-.44,0,z)for z in(-.201,.05,.25)]+[(-.44*math.cos(a),0,.40+.44*math.sin(a))for a in[math.pi*i/16 for i in range(17)]]+[(.44,0,z)for z in(.25,.05,-.201)],.11,m,k=16,cima=(0,1,0))
# ---------------------------------------------------------------- a campainha da bicicleta antiga
def amassa(o,g):
    'entorta a parte depois de desenhada: o material le a posicao de antes, e o desenho acompanha a chapa'
    me=o.data;v=np.empty(len(me.vertices)*3,'f4');me.vertices.foreach_get('co',v);me.attributes.new('loc','FLOAT_VECTOR','POINT').data.foreach_set('vector',v)
    for x in me.vertices:x.co=g(x.co.copy())
    me.update();return o
@peca('campainha',512,64,dist=.5,forca=.35)
def _():
    pe=ligado
    cr=osl('''float m=fbm(Q*1.4,4);float r=hypot(Q[0],Q[1]);float t=atan2(Q[1],Q[0]);float cu=step(.34,Q[2])*step(Q[2],1.082);float ri=fbm(vector(t*9,Q[2]*37,r*31),3);
float g=0;float ce=0;for(int j=0;j<2;j++){float np=j==0?8:8;float tt=t+j*.3927;float k=floor(tt/(6.2831853/np)+.5);float da=tt-k*6.2831853/np;float s=da*r;float rc=j==0?.335:.470;float cp=j==0?.185:.120;float lp=j==0?.098:.060;float d=(length(vector((r-rc)/cp,s/lp,0))-1)*lp;float den=j==0?1:sm(.004,.012,(length(vector((r-.335)/.185,(fabs(fabs(da)-.3927)*r)/.098,0))-1)*.098);g=max(g,linha(d,.013)*den);float ne=0;for(int i=-1;i<=1;i++)ne=max(ne,linha(s-i*lp*.36*sm(.10,rc,r),.013)*sm(.0,-.030,d+.010));g=max(g,ne*.45*den);}
g=max(g,linha(r-.128,.012));g=max(g,sm(.012,.006,fabs(r-.640)));float pt=fabs(t*16/6.2831853-floor(t*16/6.2831853+.5))*6.2831853/16*.690;g=max(g,sm(.021,.013,hypot(pt,r-.686)));g=max(g,sm(.010,.005,fabs(r-.728)));g*=cu;
float fe=sm(.30,.60,fbm(Q*5+vector(3),4)+.30*sm(.46,.30,Q[2])*cu+.10*sn(Q*19));float fo=sm(.05,.5,fbm(Q*2.6+vector(8),4));
color c=mix(#BCC4C9,#E2E6E8,sm(-.4,.4,m+.4*ri));c=mix(c,#94897A,fo*.22);c=mix(c,#EEF1F0,quina*.35);c=mix(c,#3D3830,g*.80);c=mix(c,#7C4522,fe*.75);cor=c;metal=.92*(1-fe)*(1-.5*g);rug=.075+.035*ri+.09*fo+.42*fe+.20*g;alt=-.0052*g-.002*fe+.0006*ri;''','cromado',quina=.03)
    n=niquel(7,.06)
    dome=[(.782*math.cos(a)**.80,.385+.697*math.sin(a)**.96)for a in[i/22*math.pi/2 for i in range(21)]]
    def g(p):
        d=(p-V((-.36,-.50,.80))).length;e=.050*math.exp(-(d/.17)**2);q=V((-.45,-.62,.60)).normalized();return p-q*e # o amassadinho de um tombo
    amassa(torno(enxuga(bez([(0,.345),(.70,.345,.01),(.735,.300,.01),(.775,.282,.02),(.814,.302,.02),(.814,.334,.02),(.786,.356,.01)],5)+dome+[(.10,1.0825),(0,1.083)],.0012),cr,72,ang=1.0),g)
    torno(bez([(.125,1.055),(.125,1.090,.01),(.092,1.102,.01),(.088,1.122,.015),(.055,1.149,.03),(0,1.150)],4),n,24,ang=1.0)
    torno(enxuga(bez([(0,.055),(.56,.055,.01),(.600,.075,.02),(.600,.150,.03),(.560,.172,.02),(.20,.180,.02),(.17,.30),(0,.30)],4),.002),n,40,ang=1.0)
    macio([(.40,-.02),(.47,-.33),(.55,-.415),(.64,-.430),(.72,-.38),(.745,-.30),(.72,-.21),(.63,-.10),(.52,.02)],.075,n,b=.018,b2=.018,seg=2,aneis=2,loc=(0,0,.080));torno(bez([(.080,.10),(.080,.168,.01),(.055,.178,.01),(.055,.262,.012),(0,.270)],3),n,16,loc=(.62,-.30,0),ang=.8)
    # a bracadeira do guidao: meia cana com duas orelhas e dois parafusos
    tira([(-.40,.036),(-.30,.036),(-.255,.05),(-.23,.10),(-.20,.125),(.20,.125),(.23,.10),(.255,.05),(.30,.036),(.40,.036)],.17,.036,n,nu=4)
    for l in(-1,1):torno(bez([(.062,0),(.062,.080,.015),(.045,.098,.02),(0,.100)],3),n,12,loc=(0,l*.335,.018),ang=.8)
@peca('campainha_alavanca',256,64,dist=.3)
def _():
    m=niquel(8,.02,'''float ra=0;for(int i=0;i<5;i++)ra=max(ra,sm(.013,.004,fabs(Q[0]-.405-i*.036)));ra*=sm(.112,.095,fabs(Q[1]))*step(.5,Nn[2]);alt+=.0040*ra;c=mix(c,#E8EAE6,ra*.30);cor=c;''')
    o=tira([(.085,0),(.04,0),(0,0),(-.10,0),(-.17,.008),(-.23,.040),(-.29,.078),(-.36,.098),(-.44,.100),(-.52,.086),(-.575,.055),(-.597,.015)],lambda t:.085+.055*float(passo(.35,.70,t))-.020*float(passo(.86,1,t)),.040,m,nu=6,nb=3);o.rotation_euler=(0,0,math.pi/2)
    torno(bez([(.066,-.018),(.066,.040,.012),(.045,.052,.012),(0,.054)],3),m,16,ang=.8)
# ---------------------------------------------------------------- o mensageiro dos ventos, feito na escola: disco e badalo de madeira pintados a mao, cinco canos
TINTAS=('#E0705C','#EDB640','#4FA595','#5B8CC4','#A57BB8')
def pau(extra,s=2,e='Q[0]+Q[1]*.2,Q[1],Q[2]'):return osl(MAD_+'{'+extra+'}','pau',quina=.04,a='#E0BC88',b='#B98B57',e=e,k=6.5,r=.62,h=1.1,s=s,o=.4)
from materiais import MAD as MAD_
@peca('mensageiro_disco',512,64,dist=.5,forca=.35)
def _():
    fu=[(0,0)]+[(.62*math.sin(k*TAU/5),-.62*math.cos(k*TAU/5))for k in range(5)]
    def f(p):
        x,y,z=p.T;r=np.hypot(x,y);t=np.arctan2(y,x);d=extr(r-.845-.004*np.sin(t*5+1),z+.16,.16,.035)
        for a,b in fu:d=ss(d,np.hypot(x-a,y-b)-.044,.022)
        return d
    c5='color tt[5]={%s};'%','.join(TINTAS)
    ex=c5+'''float r=hypot(Q[0],Q[1]);float t=atan2(Q[0],-Q[1])/6.2831853;t=t-floor(t);float la=step(fabs(Nn[2]),.7);float fi_=fbm(vector(Q[0]*9,Q[1]*9,Q[2]*3),3);
float q15=t*15+.13*fi_+.06*sn(Q*3);int i15=(int)floor(q15);int c15=i15-5*(i15/5);float fz=fabs(q15-floor(q15)-.5);float pf=sm(.46,.40,fz+.10*fi_)*la*sm(-.30,-.05,fbm(vector(t*60,Q[2]*4,1),3)+.42);
float k=floor(t*5+.5);int ki=(int)(k-5*floor(k/5));float an=k/5*6.2831853;float dx=Q[0]-.62*sin(an);float dy=Q[1]+.62*cos(an);float dd=hypot(dx,dy);float da=atan2(dy,dx);float pe=.150+.030*cos(da*5+k*1.7)+.012*sn(Q*7);float bo=sm(.0,-.016,dd-pe)*(1-la);float mi=sm(.0,-.012,dd-.072-.006*sn(Q*11))*(1-la);
float rs=hypot(Q[0],Q[1]);float as=atan2(Q[1],Q[0]);float so=sm(.0,-.016,rs-.185-.010*sn(Q*8));float qr=as*9/6.2831853;float ra=sm(.13,.07,fabs(qr-floor(qr+.5))+.05*sn(Q*6))*sm(.215,.235,rs)*sm(.345,.315,rs+.03*sn(vector(floor(qr+.5),1,2)));so=max(so,ra)*(1-la);
float ce=.80+.20*sm(-.35,.25,fbm(vector(Q[0]*14,Q[1]*5,2),3));color tc=tt[c15];cor=mix(cor,tc*(.94+.12*fi_),pf*ce);cor=mix(cor,tt[ki]*(.95+.10*fi_),bo*ce);cor=mix(cor,#F6E9CF,mi*ce);cor=mix(cor,#EDB640,so*ce);float co=max(max(pf,bo),so)*ce;rug=mix(rug,.46,co);alt=alt*(1-.6*co)+.003*co+.0012*fi_*co;
float bu=9;for(int i=0;i<6;i++){float aa=i*6.2831853/5;float rr_=i<5?.62:0;bu=min(bu,hypot(Q[0]-rr_*sin(aa),Q[1]+rr_*cos(aa)));}cor=mix(cor,cor*.35,sm(.052,.040,bu));'''
    implicita(f,(-.90,-.90,-.20),(.90,.90,.04),pau(ex),.018,3600)
for k,(L_,tc)in enumerate(zip((2.60,2.35,2.10,1.90,1.70),TINTAS)):
    def cano_(L=L_,c=tc,k=k):
        al=osl('''float t=atan2(Q[1],Q[0]);float es=fbm(vector(Q[0]*44,Q[1]*44,Q[2]*1.1+$s),3);float lo=sm(.40,.62,sn(vector(Q[0]*30+Q[2],Q[1]*30,Q[2]*2.3+$s*7)));float m=fbm(Q*1.1+vector($s*3),3);float r=hypot(Q[0],Q[1]);color c=mix(#B9BEC0,#E6E9E8,sm(-.45,.45,.9*es+.35*m));c=mix(c,#F4F5F2,lo*.5);float ba=sm(.22,.60,fbm(Q*3+vector($s),4));c=mix(c,#9C9B94,ba*.25);
float f0=-$L+.07+.34;float on=.012*sn(vector(t*1.2,$s,1))+.006*sn(vector(t*4,$s,2));float fa=sm(.105,.098,fabs(Q[2]-f0+on));float f2=sm(.026,.019,fabs(Q[2]-f0-.165+on*1.4));float pt=max(fa,f2)*step(.10,r)*(.72+.28*sm(-.30,.10,fbm(vector(t*4,Q[2]*22,$s),3)));color p=$c*(.95+.12*es);c=mix(c,p,pt);
float dn=sm(.0,.6,sn(Q*3.4+vector($s)))*sm(-1.5,-1.9,Q[2]+0*t);float fu=sm(.034,.024,hypot(Q[2],Q[0]*1.0));float de=max(step(r,.099),fu);c=mix(c,#23211E,de*.85);cor=c;metal=.86*(1-pt)*(1-.8*de);rug=.24+.08*es+.10*ba;rug=mix(rug,.48,pt);rug=mix(rug,.8,de);alt=.0010*es+.0022*pt-.010*fu;''','alu',quina=0,s=k+1,L=L,c=c)
        b=-L+.07;o=torno(bez([(0,b+.24),(.091,b+.24),(.091,b+.004),(.095,b),(.106,b),(.110,b+.004),(.110,b+.5),(.110,b+1.0),(.110,.066),(.106,.070),(.095,.070),(.091,.066),(.091,-.16),(0,-.16)],1),al,20,ang=.7)
    peca('mensageiro_tubo%d'%k,256,48,dist=.3)(cano_)
@peca('mensageiro_badalo',256,64,dist=.3,forca=.3)
def _():
    def f(p):x,y,z=p.T;r=np.hypot(x,y);return ss(extr(r-.355-.004*np.sin(np.arctan2(y,x)*3),z+.07,.14,.042),r-.036,.020)
    ex='''float r=hypot(Q[0],Q[1]);float la=step(fabs(Nn[2]),.7);float fi_=fbm(vector(Q[0]*11,Q[1]*11,Q[2]*5),3);float d=fabs(r-.225-.010*sn(Q*7));float an=sm(.062,.050,d)*(1-la)*(.80+.20*sm(-.3,.2,fi_));cor=mix(cor,#E0705C*(.95+.12*fi_),an);float mi=sm(.115,.103,r+.006*sn(Q*13))*(1-la);cor=mix(cor,#EDB640,mi*.85);float ba=la*sm(-.15,.35,fbm(Q*9,3));cor=mix(cor,#F0D9B0,ba*.45);alt-=.004*ba*sn(Q*14);rug=mix(rug,.46,max(an,mi));cor=mix(cor,cor*.35,sm(.046,.034,r));'''
    implicita(f,(-.40,-.40,-.10),(.40,.40,.10),pau(ex,5),.0125,1700)
# ---------------------------------------------------------------- no cabideiro: o capacete dela e o corta-vento
def giravolta(o,rot,c):
    'gira a parte em volta de c sem girar o desenho (o material continua lendo a posicao de antes)'
    n=len(o.data.vertices);v=np.empty(n*3,'f4');o.data.vertices.foreach_get('co',v);a=o.data.attributes.new('loc','FLOAT_VECTOR','POINT');a.data.foreach_set('vector',v);c=V(c);o.matrix_world=Matrix.Translation(c)@Euler(rot).to_matrix().to_4x4()@Matrix.Translation(-c);return o
CC,CR=(0,-.02,-1.475),(.845,1.12,1.055) # centro e raios do casco; o alto da cabeca olha para a frente e a testa aponta para baixo
RESPIROS=[(0,.72,.26,.046,.108,0),(0,-.70,.15,.092,.048,0),(.40,.34,.42,.050,.100,.05),(.42,-.58,.20,.090,.050,-.05),(.84,.12,.34,.064,.096,.06),(.88,-.56,.19,.082,.050,-.06),(1.25,.40,.24,.050,.080,.05),(1.25,-.24,.24,.080,.050,-.05)] # u, v, comprimento, largura embaixo, largura em cima, inclinacao
@peca('capacete',1024,64,dist=.7,forca=.35)
def _():
    c_,r_=np.array(CC,'f4'),np.array(CR,'f4')
    def f(p):
        x,y,z=p.T;q=(p-c_)/r_;k=np.linalg.norm(q,axis=1);u=np.arctan2(q[:,0],-q[:,1]);v=np.arcsin(np.clip(q[:,2]/np.maximum(k,1e-3),-1,1));cas=elips(p,CC,CR);d=cas-.022*np.cos(u*7.6)*np.cos(np.clip(v,-1.5,1.5))**2*(1-passo(.85,1.35,np.abs(u)))
        for u0,v0,L,w1,w2,i in RESPIROS:
            for s in((1,)if u0==0 else(1,-1)):
                a=(u*s-u0-i*(v-v0))*CR[0]*np.cos(np.clip(v,-1.45,1.45));b=np.maximum(np.abs(v-v0)-L,0)*1.04;e=np.hypot(a,b)-w1-(w2-w1)*np.clip((v-v0)/L*.5+.5,0,1);d=ss(d,np.maximum(e,-.17-cas),.036)
        aba=.20+.05*np.cos(np.clip((z+1.475)/1.055,-1,1)*math.pi)-.16*np.exp(-((z+1.40)/.34)**2);d=si(d,y-aba,.045)
        return ss(d,elips(p,(0,.14,-1.475),(.625,.80,.83)),.05)
    m=osl('''{vector q=(Q-point(0,-.02,-1.475))/vector(.845,1.12,1.055);float k=length(q);float u=atan2(q[0],-q[1]);float v=asin(clamp(q[2]/max(k,.001),-1,1));float g=fbm(Q*1.3,4);float dentro=sm(.958,.942,k);
float ab=.20+.05*cos(clamp((Q[2]+1.475)/1.055,-1,1)*3.14159)-.16*exp(-pow((Q[2]+1.40)/.34,2));float bo=sm(ab-.115,ab-.100,Q[1])*(1-dentro);float ri=fbm(vector(Q[0]*21+Q[2]*8,Q[1]*6,Q[2]*19-Q[0]*11),3);
color c=mix(#EFA92A,#F7C04A,sm(-.5,.5,g));c=mix(c,#FAD987,quina*.40);
/* faixa clara e coral que acompanha os respiros */
float fs=fabs(fabs(u)-.585-.115*(v-.1));float fx=sm(.026,.019,fs)*sm(1.02,.96,fabs(v-.02));c=mix(c,#F8EBCF,fx*(1-dentro));
/* riscos de tombo, do lado de quem olha */
float zo=sm(.42,.10,length(vector(u-.22,(v+.40)*.9,0)));float rs=sm(.50,.66,sn(vector((u*.8+v)*3,(v*.75-u)*42,1)))*zo;c=mix(c,#FBEFD2,rs*.65);
/* o adesivo da abelhinha, desbotado, sem um pedaco */
float ax=(u+.020)*.90*cos(v);float ay=(v+.075)*1.05;float bx=ax*.97+ay*.24;float by=ay*.97-ax*.24;float da=hypot(bx,by)-.205;float ras=fbm(vector(bx*7+2,by*7,3),4);float fal=sm(-.02,.03,hypot(bx-.21,by-.13)-.115-.10*ras)*sm(.52,.40,ras+.5*fabs(sn(vector(bx*3+by*9,by*2,5)))*step(.0,sn(Q*3)));float ad=sm(.004,-.004,da)*fal*(1-dentro);color s_=mix(#F3EBD6,#E7D9B8,.5+g);
float asa=min(hypot((bx+.045)/.62,by-.085)-.092,hypot((bx-.055)/.62,by-.075)-.078);s_=mix(s_,#A9CBD0,sm(.008,-.004,asa));float co=hypot(bx/1.45,by+.030)-.088;s_=mix(s_,mix(#E8B045,#4A3A33,step(.0,sin(bx*56+1.1))),sm(.008,-.004,co));s_=mix(s_,#4A3A33,sm(.006,-.003,hypot(bx+.128,by+.020)-.034));s_=mix(s_,#C9604A,linha(da+.022,.010));c=mix(c,s_*(1-.10*ras),ad);float col=sm(.004,-.004,da)*(1-fal)*(1-dentro);c=mix(c,#D9C08A,col*.45);
/* a lasca: o isopor branco aparece por baixo da casca */
float ld=length(vector((u-.235)*.80,(v+.43)*1.02,0))-.070*(1+.8*sn(Q*7)+.35*sn(Q*19));float la=sm(.006,-.006,ld)*(1-dentro);float ce1,ce2,ci;cel(Q*21,.9,ce1,ce2,ci);color iso=#EDE8DC*(.88+.16*sm(.0,.35,ce2-ce1));c=mix(c,iso,la);c=mix(c,#A8702A,linha(ld-.004,.012)*(1-la)*.7*(1-dentro));
/* por dentro dos respiros, espuma escura; na beira, borracha azul */
float esp=.5+.5*fbm(Q*18,2);color es=mix(#2B2D33,#43454C,esp);float po=sm(.0,.5,fbm(Q*4+vector(3),3))*.25;es=mix(es,#8A7A66,po);c=mix(c,es,dentro);c=mix(c,#2E4562*(1+.1*g),bo);
cor=c;rug=.24+.05*g+.10*sm(.2,.6,ri);rug=mix(rug,.42,ad);rug=mix(rug,.80,max(max(dentro,la),bo*.8));alt=.0022*ad-.0115*sm(.014,-.014,ld)*(1-dentro)-.0030*la*sm(.35,.0,ce2-ce1)-.0012*rs+.0015*fx-.0055*linha(Q[1]-ab+.108,.013)*(1-dentro);}''','capacete',quina=.05)
    giravolta(implicita(f,(-.98,-1.24,-2.62),(.98,.34,-.34),m,.032,7800),(0,.075,0),(0,0,-1.475))
    # a tira do queixo, fechada, no gancho: o V de pe, a fivela de um lado
    ft=osl('float t=Q[2]*46;float tr=.5+.5*sin(t)*sin(Q[0]*120);cor=mix(#2C3340,#434D5E,.5+fbm(Q*2,3))*(.86+.14*tr);rug=.85;alt=.0035*tr;','fita');fl=lambda a,t:(math.cos(a)*1.0,math.copysign(abs(math.sin(a))**.6,math.sin(a))*.26)
    varre(curva([(-.70,.08,-1.42),(-.65,.13,-1.05),(-.47,.12,-.60),(-.19,.03,-.16),(-.07,0,-.015),(0,0,.018),(.07,0,-.015),(.19,.03,-.16),(.47,.12,-.60),(.65,.13,-1.05),(.70,.08,-1.42)],5),.078,ft,k=10,seco=fl,cima=(0,1,0))
    for l in(-1,1):varre(curva([(l*.54,.13,-.76),(l*.45,.22,-1.0),(l*.40,.26,-1.3)],4),.066,ft,k=8,seco=fl,cima=(0,1,0))
    pl=plastico('#30343C',.40,.02)
    o=macio(rr(.215,.30,.045,3),.085,pl,b=.026,b2=.026,seg=2,aneis=2,loc=(.325,.005,-.330),rot=(math.pi/2+.08,.70,0));o2=macio(rr(.150,.10,.030,3),.10,plastico('#E0705C',.40,.02),b=.02,b2=.02,seg=2,aneis=1,loc=(.325,.0,-.330),rot=(math.pi/2+.08,.70,0))
    o=macio(rr(.21,.16,.04,3),.075,pl,b=.022,b2=.022,seg=2,aneis=1,loc=(-.500,.085,-.655),rot=(math.pi/2+.08,-.60,0))
@peca('corta_vento',1024,64,dist=.8,forca=.35)
def _():
    dobr=lambda x,z:(.058*np.sin(x*4.7/(.72-z*.12)+1.0+.6*np.sin(z*1.05))+.020*np.sin(x*11/(.72-z*.12)+z*1.2+.5))*passo(.75,2.0,-z)*(1-.6*passo(3.2,3.6,-z))+.026*np.sin((z+np.abs(x)*.9)*5.2+x*2)*np.exp(-((z+1.55)/.55)**2)
    def tronco(p):
        x,y,z=p.T;ax=np.abs(x);t=np.clip((-z-.55)/3.1,0,1);fof=np.exp(-((z+3.22)/.30)**2);rec=passo(3.38,3.54,-z);w=.775+.085*t+.045*fof-.125*rec;om=np.clip((ax-.24)/.60,0,1);topo=-.50-.44*om**1.2;e=.165+.075*t+.045*fof-.085*rec;bar=-3.79+.02*np.sin(x*5);pr=.020*np.sin(x*27+.6+.8*np.sin(z*5))*np.exp(-((z+3.40)/.15)**2)+.008*np.sin(x*48)*rec
        d=si(si(ax-w,z-topo,.05),bar-z,.10);yy=np.abs(y+.04+dobr(x,z))-(e+pr)*np.sqrt(np.clip(1-(ax/(w+.05))**4,.05,1));return si(d,yy,.12)*.75
    def manga(p,s):
        q=p*np.array([s,1.22,1],'f4');x,y,z=q.T;d=np.minimum(capsula(q,(.70,-.02,-1.05),(1.00,-.08,-2.10),.250,.222),capsula(q,(1.00,-.08,-2.10),(1.075,-.17,-3.12),.222,.180));fz=np.exp(-((z+2.12)/.34)**2)+.8*np.exp(-((z+2.95)/.22)**2)
        d=d-.026*np.sin(z*15+x*5+3*np.sin(y*4+s))*fz-.012*np.sin(z*7-x*6+s);d=np.maximum(d,-3.17-z);pu=np.maximum(np.hypot(x-1.078,y+.175)-.150-.008*np.sin(np.arctan2(y+.175,x-1.078)*13),np.abs(z+3.20)-.085);return su(d*.85,pu*.9,.055)
    def capuz(p):
        x,y,z=p.T;a=np.arctan2(x,-(y-.02));fr=.5+.5*np.cos(a);zc=-.52-.42*fr**1.6;R=.40+.03*np.cos(a*2);r=.150+.035*(1-fr)+.016*np.sin(a*7+.8)+.010*np.sin(a*12)
        gola=np.hypot((np.hypot(x,(y-.02)*1.22)-R)*.95,(z-zc)*.80)-r;saco=elips(p,(0,.20,-.72),(.60,.215,.46))+.022*np.sin(x*8+z*5)+.014*np.sin(z*13-x*4);return su(gola*.85,saco,.09)
    def ziper(p):x,y,z=p.T;t=np.clip((-z-.55)/3.1,0,1);e=.165+.075*t+.045*np.exp(-((z+3.22)/.30)**2)-.085*passo(3.38,3.54,-z);return np.maximum(np.abs(x)-.062,np.maximum(np.abs(y+.04+dobr(x,z)+e)-.030,np.maximum(z+1.06,-3.78-z)))
    def partes(p):return tronco(p),np.minimum(manga(p,1),manga(p,-1)),capuz(p),ziper(p)
    def f(p):t,m_,c,z=partes(p);d=su(t,m_,.055);d=su(d,c,.045);d=su(d,z,.012);x,y,zz=p.T;return ss(d,elips(p,(0,-.02,-.52),(.275,.225,.36)),.05)
    def masc(v,n):P_=np.stack(partes(v),1);i=P_.argmin(1);return np.stack([(i==1)*1.,(i==2)*1.,(i==3)*1.],1)
    m=osl('''float g=fbm(Q*1.5,3);float mg=sm(.3,.7,M[0]);float cz=sm(.3,.7,M[1]);float ax=fabs(Q[0]);float fre=step(Q[1],.05);float zp=sm(.064,.058,ax)*fre*(1-cz);
/* pregas do nailon: cristas finas em duas direcoes, por cima da barriga mole do pano */
float gr_=sm(-.35,.45,fbm(Q*1.1+vector(6),2));float r1=pow(1-fabs(sn(vector(Q[0]*1.5+Q[2]*.55,Q[1]*1.4,Q[2]*.95-Q[0]*.5))),3)*gr_;float r2=pow(1-fabs(sn(vector(Q[0]*3.4-Q[2]*1.5,Q[1]*3,Q[2]*2.3+Q[0]*1.2+3))),4)*sm(.1,.6,sn(Q*1.3+vector(2)));float r3=pow(1-fabs(sn(vector(Q[0]*1.6,Q[1]*1.6,Q[2]*5.2+Q[0]*1.5))),4)*mg;float pr=.55*r1+.30*r2+.45*r3;
float zs=-1.72+.50*min(ax,.60);float al=sm(-.012,.012,Q[2]-zs);float fa=sm(.036,.028,fabs(Q[2]-zs))*(1-cz);
color ver=mix(#3F9C93,#5AB6AB,sm(-.45,.45,g));color cor_=mix(#DF6F59,#EE8D76,sm(-.45,.45,g));color c=mix(ver,cor_,max(al*(1-cz),0));
float den=sm(.33,.27,hypot(Q[0],(Q[1]+.02)*1.22))*step(Q[2],-.2)*cz;c=mix(c,cor_,cz);c=mix(c,ver*.62,den);c=mix(c,#F6E9CE,fa);
float el=max(sm(-3.47,-3.50,Q[2])*(1-mg)*(1-cz),sm(-3.105,-3.125,Q[2])*mg);float fr=.5+.5*sin(mix(Q[0]*62,atan2(Q[1]+.14,ax-1.078)*17,mg));c=mix(c,#2F6F72*(.80+.25*fr),el);
/* costuras, bolsos de vies e o ziper */
float cs=(linha(Q[2]-zs-.062,.008)+linha(Q[2]-zs+.062,.008))*(1-cz);float bx=(ax-.47)*.90+(Q[2]+2.62)*.42;float by=(Q[2]+2.62)*.90-(ax-.47)*.42;float bol=max(fabs(bx)-.050,fabs(by)-.30)*1.;float bo=sm(.006,-.006,bol)*fre*(1-mg)*(1-cz);c=mix(c,cor_*.92,bo);float bf=linha(bx-.012,.016)*bo;c=mix(c,c*.35,bf);
float de=step(fabs(Q[0]),.021)*step(.42,.5+.5*sin(Q[2]*150))*zp*fre;float ta=zp*fre*step(.021,fabs(Q[0]));c=mix(c,#E9DDC2,ta*.9);c=mix(c,#8D8A83,zp*fre*step(fabs(Q[0]),.021));c=mix(c,#D9D6CC,de);
c=mix(c,c*1.10,pr*.35*(1-el));c=mix(c,c*.86,sm(.05,.5,fbm(Q*3.2+vector(5),3))*.35);c=mix(c,c*.72,cs*.6);float su_=sm(-.1,.45,fbm(Q*2.7+vector(9),4))*sm(-3.0,-3.7,Q[2]);c=mix(c,#8E7A5C,su_*.16);
cor=c;rug=.40-.07*pr+.06*g;rug=mix(rug,.75,max(el,ta));metal=.5*de;alt=(.026*pr*(1-.75*zp)+.012*fbm(Q*2.2,3))*(1-el)+.010*el*fr-.0035*cs+.003*fa+.0035*bo-.007*bf+.0022*de;''','nailon')
    implicita(f,(-1.42,-.66,-3.90),(1.42,.50,-.10),m,.040,11600,masc=masc)
    varre(curva([(-.13,.17,-.60),(-.10,.12,-.34),(-.045,.03,-.05),(0,0,.035),(.045,.03,-.05),(.10,.12,-.34),(.13,.17,-.60)],5),.036,osl('cor=mix(#DF6F59,#EE8D76,.5+fbm(Q*3,3))*(.9+.1*sin(Q[2]*90));rug=.8;alt=.002*sin(Q[2]*90);','alca'),k=8,seco=lambda a,t:(math.cos(a)*1.2,math.sin(a)*.5),cima=(0,1,0))
    co=osl('float t=Q[2]*70+Q[0]*60;cor=mix(#EFE2C6,#CDBB97,.5+.5*sin(t));rug=.8;alt=.004*sin(t);','cordao');me=niquel(11,-.1,cl=.2)
    for l,ze,dx in((-1,-1.86,.10),(1,-1.70,-.04)):
        varre(curva([(l*.10,-.46,-1.03),(l*.125,-.52,-1.14),(l*(.15+dx*.4),-.47,-1.42),(l*(.17+dx),-.44,ze+.10),(l*(.17+dx),-.45,ze)],4),.024,co,k=7);add(ball(lambda p:V((p.x*.040,p.y*.040,p.z*.055)),10,8),'no',co,(l*(.17+dx),-.45,ze-.03))
    zz=-1.10;yf=-.04-float(dobr(np.array(0.),np.array(zz)))-.165-.075*(1.10-.55)/3.1;macio(rr(.095,.13,.025,3),.050,me,b=.015,b2=.004,seg=2,aneis=1,loc=(0,yf-.022,zz),rot=FR);macio([(-.026,-.20),(.026,-.20),(.034,-.02),(.018,.0),(-.018,.0),(-.034,-.02)],.018,me,b=.006,b2=.004,seg=1,aneis=1,loc=(0,yf-.066,zz),rot=(math.pi/2-.10,0,0))
