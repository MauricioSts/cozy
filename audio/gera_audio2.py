# Gera todo o som do jogo: python3 audio/gera_audio2.py [nome ...]. So numpy + ffmpeg, sem rede.
# Modelo fisico simples (pulso de contato -> corpo com modos amortecidos -> textura -> sala) misturado com
# gravacoes CC0 guardadas em fontes_cc0/. Cada nome tem a propria semente: refazer um nao muda os outros.
import numpy as np,os,sys,subprocess,wave,zlib,tempfile
from multiprocessing import Pool
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from mede_audio import SR,K,le,db,media,acum,potencia
D=os.path.dirname(os.path.abspath(__file__));FT=D+'/fontes_cc0/';rg=np.random.default_rng(0);U=lambda a,b:rg.uniform(a,b);TAM=DUR=1.
def semente(n,varia=0.):# varia: cada variacao e um objeto um pouco maior ou menor, tocado mais duro ou mais macio
    global rg,TAM,DUR;rg=np.random.default_rng(zlib.crc32(n.encode()));TAM=2**(U(-.16,.16)*varia);DUR=2**(U(-.45,.45)*varia)
# ---------------------------------------------------------------- filtros e blocos
def H(n,fl):# resposta complexa de uma cascata de biquads (RBJ) nos pontos da FFT
    z=np.exp(-2j*np.pi*np.arange(n//2+1)/n);r=np.ones(len(z),complex)
    for t,f,*p in fl:
        w=2*np.pi*min(f,SR*.45)/SR;c,s=np.cos(w),np.sin(w)
        if t in('lp','hp'):
            al=s/2/(p[0] if p else .707);a=[1+al,-2*c,1-al];b=[(1-c)/2,1-c,(1-c)/2] if t=='lp' else [(1+c)/2,-1-c,(1+c)/2]
        elif t=='pk':A=10**(p[0]/40);al=s/2/p[1];b=[1+al*A,-2*c,1-al*A];a=[1+al/A,-2*c,1-al/A]
        elif t=='bp':al=s/2/p[0];b=[al,0,-al];a=[1+al,-2*c,1-al]
        elif t in('ls','hs'):
            A=10**(p[0]/40);k=2*np.sqrt(A)*s/2/.707;q=1 if t=='ls' else -1
            b=[A*((A+1)-q*(A-1)*c+k),2*q*A*((A-1)-q*(A+1)*c),A*((A+1)-q*(A-1)*c-k)];a=[(A+1)+q*(A-1)*c+k,-2*q*((A-1)+q*(A+1)*c),(A+1)+q*(A-1)*c-k]
        r=r*(b[0]+b[1]*z+b[2]*z*z)/(a[0]+a[1]*z+a[2]*z*z)
    return r
def filt(x,*fl,circ=False):
    n=len(x) if circ else len(x)+int(.25*SR);return np.fft.irfft(np.fft.rfft(x,n)*H(n,fl),n)[:len(x)]
def conv(x,ir,circ=False,cauda=True):
    if circ:n=len(x);return np.fft.irfft(np.fft.rfft(x)*np.fft.rfft(ir,n),n)
    n=len(x)+len(ir)-1;y=np.fft.irfft(np.fft.rfft(x,n)*np.fft.rfft(ir,n),n);return y if cauda else y[:len(x)]
def N(s):return int(round(s*SR))
def T(s):return np.arange(N(s))/SR
def rosa(n,a=1.,g=None):# ruido 1/f^a circular, rms 1 (a=0 branco, 1 rosa, 2 marrom)
    f=np.fft.rfftfreq(n,1/SR);f[0]=1;m=np.maximum(f,25.)**(-a/2);m[0]=0
    x=np.fft.irfft(m*np.exp(2j*np.pi*(g or rg).random(len(f)))*(g or rg).rayleigh(1,len(f)),n);return x/x.std()
def soma(*P):
    P=[(N(max(o,0)),np.asarray(p)) for o,p in P];x=np.zeros(max(o+len(p) for o,p in P))
    for o,p in P:x[o:o+len(p)]+=p
    return x
def poe(x,i,p):# soma dando a volta no laco
    i=int(i)%len(x);k=np.arange(i,i+len(p))%len(x);np.add.at(x,k,p)
def env(n,a,d,c=1.):t=T(n);return (.5-.5*np.cos(np.pi*np.minimum(t/a,1)))**c*np.exp(-np.maximum(t-a,0)/d)
def sino_(n):return np.hanning(n+2)[1:-1]
def suave(n,f,g=None):# curva lenta aleatoria circular, media 0, desvio 1
    x=np.zeros(n);k=max(2,int(f*n/SR));t=np.arange(n)/n
    for i in range(1,k+1):x+=(g or rg).normal()*np.cos(2*np.pi*(i*t+(g or rg).random()))
    return x/x.std()
# ---------------------------------------------------------------- impacto: pulso de Hertz num corpo amortecido
def corpo(M,n):t=T(n);return sum(g*np.sin(2*np.pi*f*TAM*t)*np.exp(-6.91*t/d) for f,d,g in M)
def chapa(f0,t60,n=9,am=1.,inc=.6,esp=.05):# modos de placa pequena; am=quanto os agudos morrem antes
    R=[1,1.52,2.07,2.71,3.33,4.12,4.96,5.9,6.85,7.9,9.1,10.6][:n];return [(f0*r*U(1-esp,1+esp),t60*r**(-.75*am)*U(.8,1.2),r**(-.28*inc)*U(.35,1.3)*(1 if r==1 else rg.choice((-1,1)))) for r in R]# sinal sorteado: o ponto do toque decide a fase de cada modo
TIQUE=.42
def bate(ms,M,v=1.,asp=.25,n=None):# ms = duracao do contato: macio e longo, duro e curto. asp = aspereza da superficie
    ms*=DUR;d=n or max(m[1] for m in M)*1.25+.02;k=max(5,N(ms/(3400 if ms<4 else 2200)));p=np.sin(np.pi*((np.arange(k)+.5)/k)**.7)**1.3;p/=p.sum();e=np.zeros(k*4);e[:k]=p
    r=filt(rg.standard_normal(k*4),('lp',min(5200/ms,9000)))*np.exp(-np.arange(k*4)/k)*np.minimum(np.arange(k*4)/14,1);e+=asp*3.4*r/np.sqrt(k*4);y=conv(e,corpo(M,d))
    if ms<4.5:# contato duro: o tiquezinho da superficie chega antes e por cima do corpo; e ele que da definicao
        q=N(.014);w=filt(rg.standard_normal(q+300),('hp',850),('lp',4600/ms**.6))[300:]*np.exp(-np.arange(q)/N(.0011+.0011*ms))*np.minimum(np.arange(q)/N(.0004),1);y[:q]+=w/abs(w).max()*abs(y).max()*min(1.,asp/.25)*TIQUE*rg.uniform(.75,1.25)
    return y*v
def ruido(n,lo,hi,a,d,inc=1.,c=1.):x=filt(rosa(N(n)+400,inc),('hp',lo),('lp',hi))[400:];k=N(n);q=k//3;w=env(n,a,d,c);w[-q:]*=.5+.5*np.cos(np.pi*np.arange(1,q+1)/q);return x[:k]*w/2
def grao(ms,fc,q=1.2):# microestalo: ruidinho ressonante
    n=N(ms/1000*5);return filt(rg.standard_normal(n)*np.exp(-np.arange(n)/N(ms/1000))*np.minimum(np.arange(n)/12,1),('bp',fc,q))
def farelo(n,k,ms,lo,hi,forma=None,q=1.2,a=1.6):# k estalos com amplitude de cauda longa (papel, casca, migalha)
    x=np.zeros(N(n)+N(.05))
    for _ in range(k):
        t=rg.beta(*forma) if forma else rg.random();g=grao(U(*ms),np.exp(U(np.log(lo),np.log(hi))),q)*min((1-rg.random())**(-1/a),5)/5;i=int(t*N(n));m=min(len(g),len(x)-i);x[i:i+m]+=g[:m]
    return x
def desliza(n,passo,ms,M,forma,irr=.35,v=1.):# atrito prende-e-solta: um trem de microcontatos
    x=np.zeros(N(n)+N(.12));t=0.
    while t<n:
        g=bate(ms*U(.7,1.4),M[rg.integers(len(M))] if isinstance(M[0],list) else M,forma(t/n)*U(.4,1),.5,.1);i=N(t);m=min(len(g),len(x)-i);x[i:i+m]+=g[:m];t+=passo(t/n)*U(1-irr,1+irr)
    return x*v
# ---------------------------------------------------------------- bolhas (Minnaert): o som da agua e bolha, nao chiado
def bolha(f,sobe=.12,am=1.):
    r=3./f;d=(.13/r+.0072*r**-1.5)*am;t=T(min(6.5/d,.5));return np.sin(2*np.pi*f*np.cumsum(1+1.5*sobe*(1-np.exp(-.9*d*t)))/SR)*(1-np.exp(-t*f*1.1))*np.exp(-d*t)
def bolhas(x,taxa,lo,hi,v=1.,inc=1.,forca=None,sobe=(.05,.25),a=2.2,regular=False,ate=None,am=1.):# chuva circular de bolhas; inc>0 favorece as graves; am = liquido grosso amortece mais
    n=ate or len(x);m=int(taxa*n/SR) if regular else rg.poisson(taxa*n/SR)
    for j in range(m):
        i=int((j+rg.random())/m*n)%n if regular else rg.integers(n);u=rg.random()**(1+inc);f=lo*(hi/lo)**u;poe(x,i,bolha(f,U(*sobe),am)*v*min((1-rg.random())**(-1/a),6)/3*(lo/f)**.35*(forca[i] if forca is not None else 1))
    return x
def chuva(n,taxa,lo,hi,v=1.,inc=1.,forma=None,**k):# bolhas de um golpe so, com a cauda inteira
    m=N(n);x=np.zeros(m+N(.5));return bolhas(x,taxa,lo,hi,v,inc,forma(np.arange(m)/m) if forma else None,ate=m,**k)
def estende(s,n,g=.7,nivela=True):# textura longa e circular a partir de um trecho curto de gravacao
    k=2*(N(g)//2);h=k//2;q=max(2,round(n/h));w=np.sqrt(sino_(k));y=np.zeros(n);m=np.sqrt((s**2).mean())
    for j in range(q):
        i=rg.integers(max(1,len(s)-k));c=s[i:i+k]*w
        if nivela:c=c*np.clip(m/(c.std()*1.41+1e-9),.5,2)
        poe(y,j*n/q,c)
    return y/(y.std()+1e-9)
def ressoa(y,M,q):ir=corpo(M,max(m[1] for m in M)*1.2);return y+q*y.std()*ganho(conv(y,ir,True))# q = quanto do corpo em relacao ao som direto
def ganho(x):return x/(x.std()+1e-9)
def varre(x,u,fl,Q=16):# filtro que anda: copias com filtro fixo cruzadas conforme u (0..1)
    y=np.zeros(len(x));k=np.clip(u,0,1)*(Q-1)
    for q in range(Q):
        w=np.clip(1-abs(k-q),0,1)
        if w.max()>0:y+=filt(x,*fl(q/(Q-1)),circ=True)*w
    return y
def lento(x,q):n=int(len(x)*q);return np.interp(np.linspace(0,len(x)-1,n),np.arange(len(x)),x)
def some(x):n=len(x);return x*(.5+.5*np.cos(np.pi*np.clip(np.arange(n)/n*1.7-.6,0,1)))# apaga o corte seco no fim do recorte
def fonte(n):x=le(FT+n);return x/(abs(x).max()+1e-9)
# ---------------------------------------------------------------- salas: sempre as mesmas, para o jogo todo soar no mesmo lugar
def _ir(t60,lp,hp,s,ecos=()):
    g=np.random.default_rng(s);n=N(t60*1.3);t=np.arange(n)/SR;x=np.zeros(n)
    for f0,f1,k in((hp,500,1.),(500,1600,.85),(1600,lp,.55)):x+=filt(rosa(n,0,g),('hp',f0),('lp',f1))*np.exp(-6.91*t/(t60*k))
    x*=np.minimum(t/.012,1)**2;x/=np.sqrt((x**2).sum())
    for ms,v in ecos:x[N(ms/1000)]+=v
    return filt(x,('lp',lp))
COZ=_ir(.24,3400,180,7,((3.1,.5),(5.3,-.35),(8.7,.3),(12.4,.22)));CASA=_ir(.62,1500,90,8,((9,.4),(17,.3)))
def sala(x,q=.13,ir=None):return soma((0,x),(0,conv(x,COZ if ir is None else ir)*q))
# ---------------------------------------------------------------- acabamento
def teto(x,p=.6):s=p*.7;a=abs(x);return np.where(a<=s,x,np.sign(x)*(s+(p-s)*np.tanh((a-s)/(p-s))))
def wav(f,x):
    x=np.atleast_2d(x);w=wave.open(f,'wb');w.setnchannels(len(x));w.setsampwidth(2);w.setframerate(SR);w.writeframes((np.clip(x,-1,1)*32767).round().astype('<i2').T.tobytes());w.close()
def brilho(x,alvo,nit,circ=False):# prateleira larga e limitada em 1,5 kHz ate o som ter a nitidez pedida (acum, ver mede_audio.py): nem chiado, nem abafado
    y=x*10**((alvo-(db(np.sqrt((K(x)**2).mean() if circ else media(K(x)**2,N(.03)).max()))-.7))/20);P,f=potencia(y,circ);a,b=-13.,13.;h=lambda g:abs(H(8192,[('hs',1500,g)]))**2;q=np.fft.rfftfreq(8192,1/SR)
    for _ in range(10):
        c=(a+b)/2
        if acum(P*np.interp(f,q,h(c)),f)<nit:a=c
        else:b=c
    return filt(x,('hs',1500,(a+b)/2),circ=circ)
def acaba(x,alvo,nit=1.):# apara, alisa as pontas e nivela pela janela de 30 ms mais forte (ponderada K)
    pico=min(.55,10**((alvo+14)/20))# crista limitada: o pico nao passa muito do corpo (no navegador nao ha limitador)
    x=filt(soma((.004,x),(0,np.zeros(N(.03)))),('hp',70),('ls',210,-6));x=brilho(x,alvo,nit);p=abs(x).max();q=np.where(abs(x)>p*.004)[0][0];x=x[max(0,q-N(.0012)):]
    e=np.sqrt(media(x**2,441));u=np.where(e>e.max()*.0026)[0][-1];x=x[:u+N(.012)].copy()
    a=N(.0009);x[:a]*=.5-.5*np.cos(np.pi*np.arange(a)/a);b=min(len(x)//3,N(.03));x[-b:]*=.5+.5*np.cos(np.pi*np.arange(1,b+1)/b)
    for _ in range(3):
        x=teto(x*10**((alvo+.7-db(np.sqrt(media(K(x)**2,N(.03)).max())))/20),pico)
    return x
def ogg(nome,x,alvo,q=3,pico=.6,nit=None,gira=False):# alvo = volume medio (K) do arquivo todo
    x=np.atleast_2d(x);x=x-x.mean(1,keepdims=True)
    if nit:x=np.array([brilho(c,alvo,nit,True) for c in x])
    if gira:# a emenda cai no instante mais quieto do laco: ali o erro de borda do vorbis nao aparece
        e=(x**2).sum(0);k=np.concatenate([e[-150:],e,e[:149]]);x=np.roll(x,-int(np.argmin(media(k,300)[150:150+len(e)])),axis=1)
    for _ in range(3):x=teto(x*10**((alvo+.7-db(np.sqrt(np.mean([(K(c)**2).mean() for c in x]))))/20),pico)
    f=tempfile.mktemp('.wav');wav(f,x);subprocess.run(['ffmpeg','-y','-loglevel','error','-i',f,'-map_metadata','-1','-fflags','+bitexact','-flags:a','+bitexact','-serial_offset','7','-c:a','libvorbis','-q:a',str(q),D+'/%s.ogg'%nome],check=True);os.remove(f)
EF={};LA={}# nome -> (funcao(i), volume alvo L30, variacoes, quanto de sala)
def ef(nome,alvo,n=6,q=.13,nit=1.):
    def r(f):EF[nome]=(f,alvo,n,q,nit);return f
    return r
def la(nome):
    def r(f):LA[nome]=f;return f
    return r
def degrau(i,n,a,b):return a*(b/a)**(((i*3)%n+U(.2,.8))/n)# altura sorteada em degraus: duas irmas nunca caem na mesma nota
MACIO=(('pk',3300,-4,.7),('lp',7500))# tira a mordida de 2 a 5 kHz
TRAVA=(('pk',3100,-9,.65),('lp',6500))# as travas pedem mais: estalo redondo, sem unha no ouvido
# corpos
def caixa(f=205,t=.085):return chapa(f,t,9,1.05,.55)+[(f*.74,t*1.35,.4)]
def presilha(f=560,t=.034):return chapa(f,t,7,.9,.5)
def potinho(f=390,t=.06):return chapa(f,t,8,1.,.6)
def balcao(f=128,t=.10):return chapa(f,t,9,1.05,.55)
def aco(f=265,t=.42):M=chapa(f,t,9,.7,.5);return [(M[0][0],M[0][1]*.8,.5)]+M[1:]# a fundamental nao domina: metal, nao apito
def louca(f=880,t=.26):return chapa(f,t,5,.8,.8)
def carne(f=105,t=.075):return [(f*1.35,t,1),(f*2.4,t*.6,.6),(f*4,t*.36,.38),(f*6.6,t*.2,.2)]
# ---------------------------------------------------------------- travas e lancheira
@ef('unha',-32,7,.10,1.25)
def _(i):return filt(soma((0,bate(U(.7,1.1),presilha(U(965,1290),.02),.8,.14)),(0,bate(U(2,3),carne(U(210,260),.03),.8)),(U(.012,.02),bate(1.2,presilha(850,.018),U(.1,.25)))),*TRAVA)
@ef('rangido',-28.5,8,.10,1.3)
def _(i):# plastico cedendo: prende e solta, cada vez mais rapido
    f=U(240,310);n=U(.055,.10);M=chapa(f,.05,7,.9,.45)
    return filt(desliza(n,lambda u:.0125-.0055*u,U(1.1,1.6),M,lambda u:.35+.65*u,.25),('pk',900,2,1),*TRAVA)
@ef('clec',-17.5,8,.13,1.06)
def _(i):# solta: dentinho escapa, a caixa responde, a aba balanca
    a=U(.010,.016);b=a+U(.045,.065);c=U(280,335)
    return filt(soma((0,bate(U(.8,1.05),presilha(U(760,965),.028),.5,.14)),(a,bate(U(1.1,1.5),caixa(c,.08),1.,.12)),(a,bate(4,[(c*.62,.10,1)],.28)),(b,bate(U(1.1,1.6),presilha(U(625,760),.032),U(.22,.34))),(b+U(.05,.07),bate(2.,presilha(470,.03),U(.06,.12))),(0,ruido(.02,400,3300,.006,.006)*.05)),*TRAVA)
@ef('clac',-17,8,.13,.99)
def _(i):# fecha: desliza curto e assenta mais grave
    a=U(.016,.024);c=U(235,280)
    return filt(soma((0,bate(U(1.1,1.5),presilha(U(650,805),.026),.34,.14)),(0,ruido(.025,350,2850,.012,.006)*.05),(a,bate(U(1.3,1.7),caixa(c,.095),1.,.11)),(a,bate(5,[(c*.62,.12,1)],.35)),(a+U(.03,.045),bate(2.,caixa(c*1.2,.05),U(.12,.22)))),*TRAVA)
@ef('assenta',-20,6,.13,0.76)
def _(i):# caixa cheia pousando na madeira
    a=U(.05,.075);return filt(soma((0,bate(U(5,7),balcao(U(130,160),.13),1.,.12)),(.002,bate(U(2.2,3),caixa(U(255,305),.06),.35)),(a,bate(6,balcao(150,.09),U(.18,.3))),(a+U(.03,.05),bate(3,potinho(370,.04),.06))),('lp',6100))
@ef('solta_pia',-20,3,.15,0.92)
def _(i):# a mesma caixa pousando na cuba de aco: baque surdo da chapa, anel curto abafado pelo peso, a outra borda assenta depois
    a=U(.060,.085);M=aco(U(300,345),.58);C=caixa(U(240,280),.07)
    return filt(soma((0,bate(U(7,9),[(U(118,136),.17,1),(U(180,205),.13,.65),(U(262,285),.09,.4)],.9,.1)),(0,bate(U(2.4,3.2),C,.6)),(.0015,bate(U(2.6,3.2),M,.52,.10)),(a,bate(U(3,4),C,U(.22,.32))),(a,bate(3.4,M,U(.14,.2),.1)),(a+U(.045,.07),bate(4,C,U(.05,.09)))),('pk',2600,-4,.8),('lp',5600))
@ef('tampa_bate',-17.5,6,.13,0.88)
def _(i):# ar saindo, borda macia, corpo oco
    a=U(.018,.026);b=a+U(.075,.1);return filt(soma((0,ruido(.09,120,1350,a,.018,1.2)*.16),(a,bate(U(3.4,4.6),caixa(U(200,235),.12),1.,.15)),(a,bate(8,[(U(118,138),.15,1)],.38)),(b,bate(4,caixa(240,.08),U(.2,.32))),(b+U(.05,.07),bate(4,caixa(265,.06),U(.06,.12)))),('pk',420,-2,1),*MACIO)
@ef('dobradica',-31,8,.10,1.2)
def _(i):M=presilha(U(405,525),.03);return filt(soma((0,bate(U(1.6,2.3),M,.8)),(U(.012,.018),bate(1.7,M,U(.2,.4))),(0,ruido(.04,250,1950,.012,.01)*.06)),('lp',3200),*MACIO)
@ef('nao_cabe',-23,5,.13,0.8)
def _(i):a=U(.085,.105);f=U(235,275);return filt(soma((0,bate(5,[(f,.10,.8)]+balcao(f*1.32,.06),.8,.2)),(a,bate(6,[(f*.84,.12,.8)]+balcao(f*1.1,.065),.72,.2))),('lp',2600))
# ---------------------------------------------------------------- maos e balcao
@ef('pega',-27.5,7,.08,1.2)
def _(i):return filt(soma((0,ruido(U(.06,.09),220,1700,U(.018,.03),.016,1.2)*.5),(U(.02,.03),bate(U(4,6),carne(U(170,230),.04),.7))),('lp',5100))
@ef('arrasta',-28,8,.10,1.2)
def _(i):# atrito na madeira
    M=balcao(U(255,325),.04);n=U(.09,.13);return filt(soma((0,desliza(n,lambda u:.0062,1.5,M,lambda u:np.sin(np.pi*min(u+.03,1))**.7,.5)),(0,ruido(n+.05,200,2250,n*.45,.03,1.3)*.4)),('lp',4400))
@ef('madeira',-21,6,.13,0.95)
def _(i):g=filt(some(fonte('madeira_%d.flac'%(i%5))[:N(.19)]),('lp',1900));return soma((.001,g/abs(g).max()*.7),(0,bate(U(2.6,3.4),balcao(U(200,250),.09),.5)))
@ef('toque_madeira',-22,7,.13,1)
def _(i):a=U(.035,.055);M=balcao(U(325,425),.06);return filt(soma((0,bate(U(1.8,2.6),M,1.)),(0,bate(4,[(U(185,220),.06,1)],.32)),(a,bate(2.4,M,U(.14,.28))),(a+U(.02,.03),bate(2.4,M,U(.03,.09)))),('lp',6100))
@ef('toque_plastico',-22,7,.13,1.15)
def _(i):a=U(.028,.045);M=potinho(U(540,715),.05);return filt(soma((0,bate(U(1.3,1.9),M,1.)),(0,bate(3.5,[(U(230,280),.05,1)],.32)),(a,bate(1.7,M,U(.18,.32))),(a+U(.018,.026),bate(1.7,M,U(.05,.12)))),*MACIO)
@ef('toque_metal',-23.5,7,.16,1.15)
def _(i):M=(aco(U(335,405),.30) if i%2 else louca(U(760,900),.17));return filt(soma((0,bate(U(1.6,2.3),M,.8,.1)),(0,bate(4,[(U(220,270),.06,1)],.42)),(U(.05,.07),bate(2.2,M,U(.06,.14),.1))),('pk',2800,-4,.8),('lp',8200))
@ef('toque_mole',-25,7,.08,0.76)
def _(i):return filt(soma((0,bate(U(8,12),carne(U(125,165),.065),1.,.1)),(.002,ruido(.05,200,1650,.007,.012,1.2)*.12),(U(.012,.02),bolha(U(420,700),.3)*.05)),('lp',2900))
# ---------------------------------------------------------------- comida
@ef('polvilho',-23,8,.08,1.7)
def _(i):# biscoito oco e leve: estalinhos secos sobre um corpo de ar
    g=filt(fonte('polvilho_%d.flac'%(i%5)),('hp',500),('lp',5200));return filt(soma((0,farelo(U(.05,.09),int(U(16,26)),(.5,1.5),900,3800,(1.1,2.4))*1.6),(.001,g/abs(g).max()*.22),(0,bate(U(1.8,2.5),chapa(U(430,560),.035,6,.9,.6),.6))),('pk',3400,-3,.8),('lp',11000))
@ef('batata',-20.5,6,.09,0.8)
def _(i):return filt(soma((0,bate(U(7,10),carne(U(138,172),.08),1.,.1)),(0,ruido(.06,150,1350,.006,.014,1.3)*.14),(U(.016,.024),bolha(U(330,480),.35)*.07),(U(.06,.08),bate(9,carne(155,.055),U(.12,.22)))),('lp',3200))
@ef('banana',-20.5,6,.09,0.72)
def _(i):return filt(soma((0,bate(U(9,12),carne(U(118,142),.085),1.,.08)),(.002,ruido(.07,140,1200,.008,.018,1.3)*.14),(U(.07,.09),bate(10,carne(135,.06),U(.15,.25)))),('lp',2600))
@ef('pote',-20.5,7,.13,1.1)
def _(i):a=U(.035,.05);M=potinho(U(450,560),.06);return filt(soma((0,bate(U(1.7,2.3),M,.85)),(0,bate(4.5,balcao(U(215,255),.08),.75)),(a,bate(2,M,U(.14,.26))),(a+U(.02,.03),bate(2,M,.07))),*MACIO)
@ef('descasca',-26,8,.06,1.3)
def _(i):n=U(.07,.12);return filt(soma((0,farelo(n,int(U(14,24)),(1.,2.6),350,1900,(1.6,1.6))*1.5),(0,ruido(n+.04,220,1950,n*.5,.02,1.2)*.3),(U(.02,.06),bolha(U(500,850),.3)*.08)),('lp',5400))
@ef('solta_casca',-22.5,6,.08,0.95)
def _(i):a=U(.06,.08);return filt(soma((0,farelo(a,18,(1.2,3),300,1500,(2.4,1.2))*1.),(0,ruido(.12,200,1650,.05,.02,1.2)*.22),(a,bate(U(7,9),carne(U(125,155),.09),.9,.1)),(a+.006,bolha(U(380,520),.4)*.12)),('lp',4100))
@ef('faca',-24,6,.08,1.25)
def _(i):n=U(.12,.16);return filt(soma((0,ruido(n,180,1800,n*.55,.03,1.2)*.7),(0,farelo(n,14,(1.5,3),350,1300,(2,1.6))*.6),(n*.7,ruido(.05,1200,4800,.018,.012)*.08)),('lp',5800))
@ef('tabua',-19.5,7,.13,1.05)
def _(i):g=filt(some(fonte('madeira_%d.flac'%(i%5))[:N(.19)]),('lp',2300));M=balcao(U(290,340),.10);return filt(soma((0,bate(U(1.5,2.1),M,1.)),(0,bate(4,[(U(160,190),.09,1)],.35)),(.001,g/abs(g).max()*.35),(U(.045,.06),bate(2.4,M,.1))),('pk',3200,-3,.8),('lp',8800))
@ef('amassa',-25.5,6,.06,1)
def _(i):# massa cedendo: bolhinhas graves e atrito umido
    n=U(.13,.2);x=chuva(n,95,250,1000,.35,1.2,lambda u:np.sin(np.pi*u**.8)**.7,am=2.8);return filt(soma((0,x),(0,ruido(n+.05,160,1350,n*.5,.03,1.3)*.5),(0,farelo(n,10,(2,4),250,900,(2,2))*.9)),('lp',3200))
@ef('ploc',-19,8,.10,0.82)
def _(i):f=degrau(i,8,290,415);t=T(.12);y=np.sin(2*np.pi*np.cumsum(f*(1+1.1*(1-np.exp(-t/.022))))/SR)*(1-np.exp(-t/.0025))*np.exp(-t/.021);return filt(soma((0,y),(0,bate(5,carne(U(140,170),.05),.5)),(0,ruido(.03,300,2400,.003,.007)*.1)),('lp',4400))
@ef('poc',-18.5,7,.11,0.95)
def _(i):# tampa de pote: ar preso + aro
    f=U(225,275);t=T(.2);y=np.sin(2*np.pi*np.cumsum(f*(1+.55*np.exp(-t/.012)))/SR)*(1-np.exp(-t/.0015))*np.exp(-t/.036);return filt(soma((0,y*.9),(.002,bate(U(1.6,2.2),potinho(U(380,460),.05),.45)),(U(.03,.04),bate(2,potinho(425,.035),.1))),*MACIO)
@ef('rosca',-27,8,.08,1.4)
def _(i):M=presilha(U(695,895),.026);return filt(soma((0,bate(U(1.2,1.7),M,.7)),(0,ruido(.05,250,2100,.016,.012,1.2)*.22),(U(.014,.022),bate(1.4,M,U(.15,.35)))),*MACIO)
# ---------------------------------------------------------------- dia de chuva: camadas, palitinho, gomos, maca seca
@ef('pao',-23.5,6,.09,0.78)
def _(i):# miolo com ar dentro: o baque e longo e sem ataque; a casca solta dois farelos
    return filt(soma((0,bate(U(12,16),carne(U(98,122),.075),1.,.06)),(.002,ruido(.10,160,1500,.012,.026,1.3)*.20),(U(.01,.03),farelo(.06,int(U(4,8)),(.6,1.4),900,2600,(1.2,2.))*.16),(U(.07,.09),bate(14,carne(112,.05),U(.10,.2)))),('lp',3000))
@ef('queijo',-25,6,.08,0.8)
def _(i):# fatia fina e flexivel: uma ponta encosta antes da outra
    a=U(.022,.036);return filt(soma((0,bate(U(6,8),carne(U(165,195),.05),.6,.1)),(a,bate(U(8,10),carne(U(140,160),.06),1.,.08)),(.002,ruido(.07,260,1900,.012,.018,1.2)*.17),(a+.01,bolha(U(520,700),.3)*.06)),('lp',3200))
@ef('tomate',-24,6,.08,0.86)
def _(i):# rodelas molhadas: tapinhas em seguida e um fio de suco
    x=[(0,bate(U(6,9),carne(U(140,165),.055),1.,.12)),(0,chuva(.07,70,480,1500,.16,1.2,lambda u:(1-u)**2,am=1.7)),(.003,ruido(.06,300,2100,.006,.018,1.2)*.16)]
    for k in(1,2):x.append((k*U(.035,.05),bate(U(7,10),carne(U(150,185),.045),U(.25,.5),.1)))
    return filt(soma(*x),('lp',3600))
@ef('alface',-25.5,8,.08,1.45)
def _(i):# folha fresca: nervuras que estalam, sem chiar como papel
    n=U(.10,.16);return filt(soma((0,farelo(n,int(U(16,26)),(.8,2.2),900,3400,(1.3,2.1),1.5,1.5)*1.3),(0,ruido(n+.03,420,2600,n*.35,.03,1.2)*.26),(U(.01,.02),bate(U(6,8),carne(U(185,215),.04),.35,.1))),('pk',4000,-4,.8),('lp',8200))
@ef('serra',-26,8,.07,1.12)
def _(i):# uma passada da faca no pao: os dentes ralam a casca e afundam no miolo
    n=U(.17,.24);k=N(n);x=filt(rosa(k+500,1.),('hp',320),('lp',3000))[500:];u=np.arange(k)/k;f=U(58,78)*(1+.5*np.sin(np.pi*u));d=np.maximum(0,np.sin(2*np.pi*np.cumsum(f)/SR))**2
    y=x*(.30+.70*d)*np.sin(np.pi*u**.8)**.9/2;return filt(soma((0,y),(0,ruido(n,150,700,n*.5,.03,1.4)*.30),(.02,farelo(n,int(U(9,16)),(.6,1.6),900,3400,(1.6,1.6))*.42)),('pk',3300,-3,.8),('lp',6800))
@ef('espeta',-25,8,.07,0.95)
def _(i):# a ponta passa pela polpa e o pedaco corre na madeira
    n=U(.05,.08);return filt(soma((0,ruido(n+.03,260,2000,n*.4,.02,1.2)*.42),(0,chuva(n,60,420,1300,.22,1.1,am=2.2)),(n*.8,bate(U(2.2,3.),chapa(U(520,640),.030,6,.9,.5),.55)),(n*.8,bate(7,carne(U(165,190),.045),.5,.1))),('lp',4800))
@ef('palitinho',-24.5,6,.13,1.05)
def _(i):# palito carregado assentando na louca esmaltada
    a=U(.03,.045);return filt(soma((0,bate(U(1.8,2.4),chapa(U(620,740),.040,7,.9,.5),.6)),(0,bate(U(7,9),carne(U(150,175),.055),.8,.1)),(.002,bate(2.2,louca(U(900,1040),.10),.18)),(a,bate(2.,chapa(U(660,780),.032,6,.9,.5),U(.15,.28)))),*MACIO)
@ef('gomo',-24,8,.08,1.02)
def _(i):# a pele fina entre dois gomos cede: rasguinho umido e um estalo macio no fim
    n=U(.06,.09);return filt(soma((0,farelo(n,int(U(12,20)),(1.,2.4),420,2100,(2.2,1.2))*1.1),(0,ruido(n+.03,280,1800,n*.7,.015,1.2)*.22),(n,bate(U(5,7),carne(U(175,205),.05),.8,.1)),(n+.004,bolha(U(560,740),.35)*.16)),('lp',5200))
@ef('maca',-24.5,8,.07,1.72)
def _(i):# rodelinhas secas: mais finas e mais agudas que o biscoito, tres ou quatro batendo entre si
    x=[(0,farelo(U(.03,.05),int(U(9,15)),(.4,1.),1300,4200,(1.1,2.4))*1.1)]
    for k in range(rg.integers(3,5)):x.append((k*U(.012,.022),bate(U(1.3,1.9),chapa(U(700,980),.024,6,.9,.6),U(.3,.7)*(1-.15*k))))
    return filt(soma(*x),('pk',3600,-4,.8),('lp',9000))
@ef('murcha',-25,6,.09,0.74)
def _(i):# perdeu o estalo: um suspiro que desce e uma gota
    n=U(.20,.26);t=T(n);f=U(330,390)*(1-.38*t/n);y=np.sin(2*np.pi*np.cumsum(f)/SR)*np.sin(np.pi*(t/n)**.6)**1.5;return filt(soma((0,y*.16),(0,ruido(n,220,1300,n*.3,.07,1.3)*.5),(U(.02,.04),farelo(.08,6,(2,4),350,1000,(1.5,1.5))*.5),(n*.8,bolha(U(480,620),.2)*.16)),('lp',2600))
# ---------------------------------------------------------------- dia de calor: geleia, ovo, manga, laranja, gelo
@ef('geleia',-25,6,.08,0.76)
def _(i):# colherada: a massa larga da colher, cai mole e se acomoda
    return filt(soma((0,bate(U(12,16),carne(U(120,150),.065),.8,.08)),(U(.004,.012),bolha(U(300,420),U(.3,.5),1.6)*.42),(0,chuva(.09,60,300,1000,.20,1.2,lambda u:(1-u)**1.5,am=2.6)),(.002,ruido(.08,170,1300,.012,.022,1.3)*.18)),('lp',2800))
@ef('rolinho',-25.5,6,.08,0.74)
def _(i):# massa macia dobrando sobre ela mesma: duas bordas que encostam, sem ataque
    a=U(.045,.07);return filt(soma((0,ruido(a+.06,150,1200,a,.03,1.3)*.42),(a*.6,bate(U(13,17),carne(U(102,126),.07),1.,.06)),(a+U(.02,.03),bate(U(12,15),carne(U(120,145),.05),U(.25,.4),.08))),('lp',2600))
@ef('bate_ovo',-22,6,.13,1.12)
def _(i):# casca na madeira: um toque oco e seco, o balcao responde embaixo e a casca cede num estalinho
    M=chapa(U(700,860),.034,7,.9,.5);return filt(soma((0,bate(U(1.3,1.9),M,.9)),(0,bate(U(3.4,4.4),balcao(U(190,235),.075),.75)),(U(.006,.011),farelo(.025,int(U(4,8)),(.4,.9),1300,3600,(1.2,2.4))*.75)),*MACIO)
@ef('trinca',-27.5,10,.08,1.5)
def _(i):# pedacinhos de casca se soltando da pele
    n=U(.03,.06);x=[(0,farelo(n,int(U(5,10)),(.35,1.),1200,3900,(1.3,1.8),1.3)*1.2)]
    for k in range(rg.integers(1,3)):x.append((U(0,n),bate(U(1.1,1.5),chapa(U(980,1350),.016,5,.9,.6),U(.25,.5))))
    return filt(soma(*x),('pk',3500,-4,.8),('lp',7600))
@ef('corta_ovo',-24,6,.10,0.95)
def _(i):# a lamina passa sem esforco e encosta na tabua
    n=U(.10,.14);return filt(soma((0,ruido(n,230,1700,n*.6,.02,1.2)*.40),(0,chuva(n,40,380,1100,.14,1.1,am=2.2)),(n*.85,bate(U(2.2,2.8),balcao(U(300,360),.07),.7)),(n*.85,bate(8,carne(U(150,175),.05),.45,.1))),('lp',4600))
@ef('ovo',-25,6,.08,0.8)
def _(i):# metade cozida pousando: lisa, umida, com um pouco de peso
    return filt(soma((0,bate(U(8,10),carne(U(142,172),.055),1.,.08)),(.003,ruido(.05,260,1700,.006,.014,1.2)*.13),(U(.010,.020),bolha(U(430,600),.25,1.3)*.10)),('lp',3000))
@ef('risca_manga',-27,8,.07,0.95)
def _(i):# a ponta da faca abre a polpa: fio umido, sem chiado
    n=U(.11,.16);k=N(n);u=np.arange(k)/k;y=filt(rosa(k+500,1.1),('hp',300),('lp',2200))[500:]*np.sin(np.pi*u**.7)**1.1*np.clip(1+.5*suave(k,60),.2,2)/2
    return filt(soma((0,y*.75),(0,chuva(n,90,420,1500,.20,1.1,lambda q:np.sin(np.pi*q)**.6,am=2.)),(n*.9,bate(5,carne(U(190,230),.035),.25,.12))),('lp',4200))
@ef('manga',-27,8,.07,0.86)
def _(i):# um corte da polpa se abre: estalinho umido
    return filt(soma((0,farelo(.03,int(U(4,8)),(1.,2.4),500,1700,(1.4,1.8))*.8),(U(.002,.006),bolha(degrau(i,8,430,680),U(.3,.5),1.2)*.45),(0,bate(U(6,8),carne(U(170,205),.04),.45,.1))),('lp',3600))
@ef('vira_manga',-20.5,6,.10,0.8)
def _(i):# a casca passa do ponto e vira do avesso de uma vez: ploc largo e os cubinhos balancando
    f=U(205,255);t=T(.16);y=np.sin(2*np.pi*np.cumsum(f*(1+.9*(1-np.exp(-t/.03))))/SR)*(1-np.exp(-t/.003))*np.exp(-t/.034);x=[(0,y),(0,bate(U(9,12),carne(U(112,135),.08),.8)),(.002,chuva(.10,80,380,1200,.24,1.2,lambda u:(1-u)**1.4,am=2.))]
    for k in(1,2,3):x.append((k*U(.055,.07),bate(U(8,11),carne(U(150,190),.04),.34/k,.1)))
    return filt(soma(*x),('lp',3400))
@ef('gelinho',-26.5,5,.20,1.55)
def _(i):# geada se formando: estalinhos finos e um brilho de vidro bem curto
    x=[(0,farelo(.20,int(U(12,18)),(.3,.8),1900,4600,(1.2,2.2),1.6)*.8)]
    for k in range(3):f=U(1250,1900)*(1+.22*k);t=T(.26);x.append((.012+k*U(.03,.05),np.sin(2*np.pi*f*t)*(1-np.exp(-t/.004))*np.exp(-t/.045)*(.11-.02*k)))
    return filt(soma(*x),('pk',3600,-4,.8),('lp',6800))
@ef('gelatina',-24,6,.08,0.7)
def _(i):# bolsa de gel derretido na mao: um baque mole e o liquido indo e voltando
    n=.34;t=T(n);f=U(150,185)*(1+.22*np.sin(2*np.pi*U(8.5,11)*t))*(1+.3*t/n);y=np.sin(2*np.pi*np.cumsum(f)/SR)*(1-np.exp(-t/.012))*np.exp(-t/.09)*(.65+.35*np.cos(2*np.pi*9.5*t))
    return filt(soma((0,y*.6),(0,bate(U(14,18),carne(U(88,108),.09),1.,.07)),(U(.03,.05),chuva(.16,34,260,720,.26,1.2,lambda u:np.sin(np.pi*u),am=2.4)),(.002,ruido(.10,160,1100,.02,.03,1.3)*.16)),('lp',2300))
@ef('geladeira',-22.5,4,.20,0.76)
def _(i):# a porta do congelador: a borracha encosta, o ar cede e os vidros la dentro respondem baixinho
    x=[(0,ruido(.10,140,1100,.05,.03,1.3)*.30),(.07,bate(U(17,21),carne(U(74,88),.15),1.,.06)),(.074,bate(7,balcao(U(125,145),.13),.50)),(U(.12,.14),bate(13,carne(U(100,118),.07),.30,.1))]
    for k in range(3):x.append((.085+k*U(.018,.034),bate(2.,louca(U(1050,1500),.09),U(.03,.06))))
    return filt(soma(*x),('lp',3300))
# ---------------------------------------------------------------- dia de frio: massa, forno, galinha, milho, kiwi, moeda
@ef('massa',-25,6,.07,0.78)
def _(i):# bolota de polvilho: gruda, cede e desgruda um pouquinho
    return filt(soma((0,bate(U(12,16),carne(U(108,136),.07),1.,.07)),(.002,ruido(.07,160,1300,.012,.020,1.3)*.20),(U(.018,.03),bolha(U(360,520),U(.25,.45),1.7)*.22),(U(.05,.07),farelo(.05,int(U(3,6)),(1.5,3.),350,1100,(1.4,1.6))*.35)),('lp',2700))
@ef('puxador',-25,5,.13,1.05)
def _(i):# a luva de pano pega o puxador e ele balanca nos dois parafusos
    M=aco(U(480,590),.16);a=U(.045,.065);return filt(soma((0,ruido(.09,200,1500,.03,.022,1.2)*.42),(a,bate(U(3.2,4.2),M,.55,.1)),(a+U(.03,.045),bate(U(2.4,3.2),M,U(.14,.24),.1)),(a,bate(8,carne(U(150,180),.05),.5,.1))),('pk',2700,-4,.8),('lp',5200))
@ef('forno_abre',-21.5,3,.18,0.92)
def _(i):# o trinco cede, a mola range baixo e a porta para no fim do curso, com a chapa respondendo
    C=[(U(92,104),.16,1),(U(148,166),.13,.7),(U(236,262),.09,.4)];M=aco(U(300,350),.34);n=U(.30,.36);f=U(168,196);g=chapa(f,.05,6,.9,.4)
    mola=desliza(n,lambda u:.021-.007*np.sin(np.pi*u),2.6,g,lambda u:.25+.75*np.sin(np.pi*u)**.8,.3);x=[(0,bate(U(2.4,3.2),M,.5,.12)),(0,bate(9,C,.55,.08)),(.05,ganho(mola)*.045),(.03,ruido(n+.1,110,900,n*.6,.06,1.4)*.30),(n+.04,bate(U(12,15),C,.9,.07)),(n+.042,bate(4,M,.18,.1))]
    for k in range(3):x.append((n+.06+k*U(.035,.05),bate(2.6,aco(U(520,680),.14),U(.05,.10)*(1-.25*k))))
    return filt(soma(*x),('pk',2700,-4,.8),('lp',4600))
@ef('forno_fecha',-20,3,.18,0.80)
def _(i):# o ar sai na frente, a porta pesada encosta na vedacao e a grade la dentro chacoalha
    C=[(U(78,88),.19,1),(U(126,140),.15,.75),(U(205,232),.10,.4)];M=aco(U(290,330),.36);x=[(0,ruido(.14,110,900,.09,.022,1.3)*.34),(.10,bate(U(15,19),C,1.,.06)),(.103,bate(U(5,6.5),M,.34,.1)),(.103,bate(8,balcao(U(150,170),.12),.35,.1))]
    for k in range(4):x.append((.125+k*U(.030,.046),bate(2.4,aco(U(560,760),.15),U(.05,.12)*(1-.2*k))))
    return filt(soma(*x),('pk',2700,-4,.8),('lp',4400))
@ef('calor',-28,4,.10,0.62)
def _(i):# bafo de forno: nada bate, so o ar morno que passa pela mao; a chapa estala uma vez, longe
    n=U(.75,.95);k=N(n);u=np.arange(k)/k;y=varre(rosa(k,1.35),u,lambda q:[('hp',90),('lp',420+620*np.sin(np.pi*q)**1.2)],10);y=ganho(y)*np.sin(np.pi*u**.55)**1.6*np.clip(1+.25*suave(k,6),.4,1.6)*.22
    return filt(soma((0,y),(n*U(.4,.6),bate(1.8,aco(U(700,900),.10),.06)),(n*U(.65,.8),bate(1.8,aco(U(800,1000),.08),.035))),('lp',2200))
@ef('grade',-22.5,6,.16,1.08)
def _(i):# a assadeira corre nos arames e encosta no fundo
    n=U(.13,.18);M=[aco(U(420,640),.09) for _ in range(6)];a=n+U(.005,.015);B=aco(U(330,390),.30)
    return filt(soma((0,desliza(n,lambda u:.0085+.004*u,1.8,M,lambda u:np.sin(np.pi*min(u+.05,1))**.7,.45,.42)),(0,ruido(n+.03,300,2200,n*.5,.02,1.2)*.16),(a,bate(U(2.6,3.4),B,.62,.1)),(a,bate(8,[(U(150,175),.09,1),(U(240,270),.06,.5)],.6,.08)),(a+U(.04,.06),bate(2.6,B,.10,.1))),('pk',2800,-5,.8),('lp',5600))
@ef('corda',-23,6,.12,1.30)
def _(i):# a galinha gira de barriga: catraca de plastico, seis dentinhos cada vez mais depressa
    t=0.;x=[]
    for k in range(6):f=U(620,720)*(1+.03*k);x+=[(t,bate(U(1.1,1.5),presilha(f,.022),U(.55,.8),.16)),(t,bate(3,potinho(U(330,380),.035),.34))];t+=.046-.0035*k
    return filt(soma(*x,(t+.01,bate(3.2,potinho(300,.06),.42)),(0,ruido(t+.03,260,1600,t*.6,.02,1.2)*.12)),('pk',3200,-6,.7),('lp',6200))
@ef('galinha',-24.5,4,.16,1.12)
def _(i):# um cutucao na galinha: ela balanca na base, a corda da dois dentinhos e a sineta responde la dentro
    f=U(1180,1225);x=[(0,bate(U(2.2,2.9),potinho(U(300,350),.05),.8)),(0,bate(5,carne(U(190,230),.04),.35,.1)),(.004,bate(1.6,[(f,.34,1),(f*1.004,.28,.4),(f*2.41,.12,.15)],.16,.05,.45))]
    for k in range(3):t=U(.055,.07)*(k+1);x+=[(t,bate(U(1.2,1.6),presilha(U(600,700),.020),.30*.75**k,.16)),(t,bate(3.4,potinho(U(320,360),.035),.34*.62**k))]
    return filt(soma(*x),('pk',3200,-6,.7),('lp',5200))
@ef('plim',-20.5,2,.24,1.02)
def _(i):# a campainha da galinha: martelinho batendo depressa numa sineta de lata, e o ultimo toque fica no ar
    f=U(1180,1225);S=[(f,.95,1),(f*1.004,.8,.45),(f*2.41,.32,.22),(f*3.86,.13,.10),(f*.5,.30,.16)];x=[];t=0.
    for k in range(7):x.append((t,bate(1.5,[(a*U(.999,1.001),d*(.30 if k<6 else 1.),g) for a,d,g in S],(.42+.05*k)*U(.9,1.05) if k<6 else 1.,.05,.35 if k<6 else 1.25)));t+=U(.047,.053)
    return filt(soma(*x,(0,bate(3,potinho(420,.05),.20))),('hp',300),('lp',3600),('lp',5200))
@ef('debulha',-25,8,.08,1.08)
def _(i):# uma fileira de graos solta do sabugo: estalinhos macios, com suco
    x=[(0,ruido(.09,260,1700,.03,.02,1.2)*.24),(0,chuva(.07,60,520,1500,.16,1.,am=2.))];t=0.
    for k in range(int(U(3,6))):x+=[(t,bate(U(4,6),carne(U(215,290),.030),U(.5,1),.16)),(t,grao(U(.8,1.6),U(900,1700))*U(.10,.22))];t+=U(.011,.024)
    return filt(soma(*x),('lp',4600))
@ef('grao',-29,8,.12,1.12)
def _(i):# um grao so, quicando na madeira
    f=U(520,680);a=U(.045,.07);return filt(soma((0,bate(U(2.6,3.6),balcao(f,.035),1.)),(0,bate(5,carne(U(260,310),.025),.5)),(a,bate(3,balcao(f*1.05,.03),U(.25,.42))),(a*1.6,bate(3,balcao(f*1.08,.025),U(.08,.16)))),*MACIO)
@ef('graos',-23.5,4,.10,1.20)
def _(i):# a tigela virando no copinho de papel: chuva de graos que vai enchendo e ficando surda
    n=U(.55,.68);x=[(0,ruido(n+.05,260,1700,n*.35,.09,1.2)*.12)];t=0.
    while t<n:
        u=t/n;v=np.sin(np.pi*(u*.86+.10))**.8*U(.35,1);x.append((t,bate(U(2.2,3.8),chapa(U(520,760)*(1-.38*u),.030*(1-.4*u),6,1.,.5),v,.2)));x.append((t,bate(6,carne(U(190,250),.03),v*.5,.1)));t+=U(.008,.022)
    return filt(soma(*x),('pk',3300,-4,.8),('lp',6800))
@ef('fura_kiwi',-25.5,8,.07,0.98)
def _(i):# a ponta da faca passa a pele peluda e entra na polpa
    a=U(.018,.028);return filt(soma((0,ruido(.04,420,2300,.010,.012,1.1)*.24),(a,bate(U(3,4),chapa(U(420,520),.022,5,.9,.5),.5,.2)),(a+.003,ruido(.05,220,1500,.012,.018,1.2)*.34),(a+.006,bolha(U(520,740),.35,1.4)*.22),(a,bate(8,carne(U(150,180),.045),.6,.1))),('lp',4200))
@ef('torce_kiwi',-26,6,.07,0.92)
def _(i):# as metades girando uma contra a outra: fibra que estica e solta
    n=U(.12,.17);M=[chapa(U(250,340),.022,5,.8,.4) for _ in range(6)];return filt(soma((0,desliza(n,lambda u:.011-.003*u,2.6,M,lambda u:.4+.6*np.sin(np.pi*u),.4,.6)),(0,chuva(n,80,360,1150,.30,1.1,lambda u:np.sin(np.pi*u)**.6,am=2.4)),(0,ruido(n+.03,190,1300,n*.5,.025,1.3)*.34)),('lp',3400))
@ef('abre_kiwi',-21,4,.09,0.80)
def _(i):# as metades se soltam: um beijinho umido, e a polpa que se acomoda
    f=U(260,310);t=T(.13);y=np.sin(2*np.pi*np.cumsum(f*(1+1.25*(1-np.exp(-t/.026))))/SR)*(1-np.exp(-t/.003))*np.exp(-t/.026);return filt(soma((0,chuva(.05,120,420,1300,.22,1.1,lambda u:u,am=2.)),(.035,y*.9),(.035,bate(U(8,11),carne(U(130,155),.065),.6,.1)),(.04,chuva(.10,70,420,1400,.20,1.1,lambda u:(1-u)**1.6,am=1.9)),(U(.13,.16),bate(10,carne(U(150,175),.05),U(.2,.32),.1))),('lp',3600))
@ef('separa_pao',-24,5,.08,1.02)
def _(i):# a casquinha estala, o miolo cede e o queijo estica em silencio ate soltar
    n=U(.16,.22);return filt(soma((0,farelo(n*.6,int(U(14,22)),(.7,1.9),700,3000,(1.2,2.))*1.0),(.01,ruido(n,190,1400,n*.45,.03,1.3)*.36),(U(.01,.02),bate(U(9,12),carne(U(120,145),.06),.6,.1)),(n,bolha(U(480,640),.35,1.6)*.16),(n+U(.03,.05),bate(11,carne(U(140,160),.05),.28,.1))),('lp',4600))
@ef('vapor',-28,4,.08,1.05)
def _(i):# a valvulinha da tampa: um suspiro curto, redondo
    n=U(.34,.46);k=N(n);u=np.arange(k)/k;y=varre(rosa(k,.9),u,lambda q:[('hp',380),('bp',1500*(.55)**q,.7)],10);return filt(soma((0,ganho(y)*np.sin(np.pi*u**.42)**1.7*.2),(0,bate(3,potinho(U(560,640),.03),.12))),('pk',3400,-5,.7),('lp',4800))
@ef('dente',-27.5,5,.14,1.22)
def _(i):# coisinha dura e leve, dentro do papel
    f=U(980,1180);a=U(.05,.07);M=louca(f,.045);return filt(soma((0,bate(U(1.3,1.8),M,.8,.12)),(0,bate(4,balcao(U(300,360),.04),.35)),(a,bate(1.6,M,U(.22,.36),.12)),(.004,farelo(.06,5,(.6,1.6),1000,3000,(1.2,2.))*.3)),*MACIO)
@ef('moeda',-25,5,.18,1.18)
def _(i):# moeda pequena: encosta, canta baixinho e se deita
    f=U(1850,2150);S=[(f,.24,1),(f*1.52,.18,.6),(f*2.24,.10,.28),(f*.62,.05,.35)];x=[(0,bate(U(1.3,1.7),S,.62,.08)),(0,bate(4,balcao(U(260,310),.05),.7))];t=U(.07,.09)
    for k in range(4):x+=[(t,bate(1.6,[(a*U(.98,1.02),d*.6,g) for a,d,g in S],.22*.72**k,.08)),(t,bate(4,balcao(300,.04),.30*.75**k))];t+=.052*.80**k
    return filt(soma(*x),('pk',3600,-6,.7),('lp',4400),('lp',6800))
# ---------------------------------------------------------------- dia de passeio: mel, aveia, cenoura, maracuja, a pera e o vidro
@ef('mergulha_mel',-26,6,.07,0.68)
def _(i):# a madeira afunda no mel: o ar preso sobe devagar, grosso, e a superficie se fecha
    f=U(185,240);return filt(soma((0,bate(U(15,19),carne(U(100,126),.075),.65,.05)),(U(.010,.022),bolha(f,U(.5,.8),2.6)*.75),(U(.075,.11),bolha(f*U(1.55,1.9),.4,2.4)*.26),(0,ruido(.14,130,900,.05,.045,1.4)*.16)),('lp',2300))
@ef('prensa',-26,6,.07,0.94)
def _(i):# a palma assenta na aveia: flocos secos se ajeitando uns nos outros
    n=U(.10,.14);return filt(soma((0,ruido(n+.03,170,1500,n*.45,.03,1.3)*.34),(.004,farelo(n,int(U(16,26)),(.8,2.3),480,2200,(1.3,1.9),1.2,1.7)*.62),(U(.004,.01),bate(U(13,17),carne(U(108,132),.07),.8,.08))),('lp',4300))
@ef('barrinha',-23.5,6,.11,0.92)
def _(i):# placa densa pousando: uma beirada antes da outra, e duas migalhas
    a=U(.028,.046);return filt(soma((0,bate(U(6,8),carne(U(150,176),.055),1.,.12)),(0,bate(U(3,3.8),balcao(U(236,285),.065),.42)),(a,bate(U(7,9),carne(U(160,188),.045),U(.28,.42),.1)),(U(.01,.02),farelo(.06,int(U(3,7)),(.6,1.6),800,2500,(1.2,2.2))*.30)),('lp',4300))
@ef('vidro',-22.5,6,.15,1.10)
def _(i):# vidro grosso na madeira: o fundo toca, balanca meio dedo e assenta
    a=U(.052,.072);M=louca(U(640,760),.15);return filt(soma((0,bate(U(1.8,2.4),M,.50,.12)),(0,bate(U(3.6,4.4),balcao(U(188,226),.09),.85)),(a,bate(2.1,M,U(.13,.22),.12)),(a,bate(4.,balcao(U(200,236),.07),U(.18,.30))),(a+U(.03,.045),bate(3.6,balcao(230,.05),U(.05,.10)))),*MACIO)
@ef('fita',-29,8,.07,1.22)
def _(i):# uma tira de casca, leve e umida, caindo enrolada
    a=U(.022,.040);return filt(soma((0,bate(U(4.2,6),carne(U(245,310),.026),.7,.14)),(0,farelo(.05,int(U(4,8)),(1.,2.6),480,1900,(1.3,2.))*.55),(0,ruido(.06,300,2300,.008,.016,1.2)*.18),(a,bate(U(4,5.5),carne(U(270,330),.022),U(.25,.45),.12))),('lp',5200))
@ef('corta_cenoura',-21,7,.11,1.22)
def _(i):# a lamina aperta, a cenoura estala de uma vez e a faca chega na tabua
    a=U(.018,.030);b=a+U(.034,.050);return filt(soma((0,ruido(a+.01,300,2100,a,.006,1.2)*.20),(a,bate(U(1.2,1.7),chapa(U(370,460),.042,8,.9,.6),1.,.28)),(a,farelo(.035,int(U(8,14)),(.4,1.2),900,3500,(1.1,2.2))*.55),(a+.002,bate(U(5,7),carne(U(185,215),.045),.55,.12)),(b,bate(U(2.,2.6),balcao(U(296,345),.085),.72)),(b,bate(8,carne(U(150,170),.05),.35,.1))),*MACIO)
@ef('cenoura',-24.5,8,.11,1.04)
def _(i):# palito duro e fresco: uma ponta e depois a outra
    a=U(.028,.046);f=U(420,530);return filt(soma((0,bate(U(2.3,3.1),chapa(f,.034,6,.9,.5),.72)),(0,bate(U(6,8),carne(U(188,224),.045),.72,.1)),(a,bate(2.6,chapa(f*1.08,.028,6,.9,.5),U(.22,.36))),(a,bate(7,carne(U(205,240),.035),U(.18,.30),.1))),*MACIO)
@ef('polpa',-22,5,.10,0.86)
def _(i):# meia fruta virada: a polpa desgruda da casca, cai mole, e as sementes batem na tela
    f=U(225,275);t=T(.15);y=np.sin(2*np.pi*np.cumsum(f*(1+1.0*(1-np.exp(-t/.034))))/SR)*(1-np.exp(-t/.004))*np.exp(-t/.032);x=[(0,chuva(.06,110,380,1200,.20,1.1,lambda u:u,am=2.2)),(.045,y*.62),(.045,bate(U(12,16),carne(U(112,136),.075),.85,.08)),(.05,chuva(.20,85,280,1150,.30,1.1,lambda u:(1-u)**1.3,am=2.3))]
    for k in range(int(U(7,11))):x.append((.055+.17*rg.random()**1.5,bate(U(2.2,3.2),chapa(U(620,860),.022,5,1.,.5),U(.05,.16))))
    return filt(soma(*x),('lp',4400))
@ef('toc',-22,6,.10,0.82)
def _(i):# a pera batendo na parede da lancheira: fruta por fora, caixa oca por dentro
    return filt(soma((0,bate(U(4.4,5.8),caixa(U(206,246),.075),1.,.10)),(0,bate(U(8,10),carne(U(128,150),.06),.7,.1)),(U(.055,.075),bate(6,caixa(U(215,250),.05),U(.08,.16)))),('lp',3800))
@ef('aconchega',-25,5,.08,0.74)
def _(i):# a pera se ajeita entre as vizinhas: roca de leve e assenta
    n=U(.10,.14);return filt(soma((0,ruido(n+.05,160,1250,n*.6,.04,1.3)*.38),(n*.85,bate(U(12,15),carne(U(114,136),.08),.95,.06)),(n*.85+.012,bolha(U(350,430),.3,1.5)*.13)),('lp',2800))
@ef('pera',-23.5,6,.10,0.80)
def _(i):# fruta madura e pesada: baque redondo, sem estalo
    a=U(.05,.07);return filt(soma((0,bate(U(8,10),carne(U(130,154),.075),1.,.1)),(0,bate(U(4,5),balcao(U(172,206),.07),.28)),(a,bate(10,carne(U(150,175),.045),U(.12,.22),.08))),('lp',3200))
@ef('amora',-27.5,9,.07,0.86)
def _(i):# gominhos macios, quase sem peso
    a=U(.016,.028);return filt(soma((0,bate(U(5,7),carne(U(222,288),.034),.9,.1)),(a,bate(U(5,6.5),carne(U(250,310),.026),U(.25,.42),.1)),(.003,bolha(U(600,820),.25,1.4)*.09)),('lp',3800))
# ---------------------------------------------------------------- dia da festa: bolo, pipoca, quentao, a mao de papel e o barbante
@ef('bate_forma',-20.5,6,.13,0.94)
def _(i):# a palma no fundo da forma virada: aluminio fino por cima, bolo por dentro, a tabua embaixo
    f=U(168,206);return filt(soma((0,bate(U(5,6.5),aco(f*1.6,.11),.62,.10)),(0,bate(U(8,10),carne(U(118,140),.085),1.,.10)),(.001,bate(U(3.6,4.6),caixa(f,.07),.40,.12)),(U(.050,.068),bate(4.4,balcao(U(180,214),.07),U(.12,.22)))),*MACIO)
@ef('desenforma',-21,4,.11,0.80)
def _(i):# a beirada descola, o ar entra por baixo e o bolo desce inteiro
    n=U(.16,.21);b=n+U(.02,.035);return filt(soma((0,farelo(n,int(U(14,20)),(2.,4.5),300,1000,(2.,1.4),1.2,1.8)*.42),(0,ruido(n+.05,150,1000,n*.8,.03,1.4)*.50),(n,bolha(U(215,260),.9,2.2)*.42),(b,bate(U(13,16),carne(U(96,112),.11),1.,.08)),(b,bate(U(6,8),balcao(U(142,168),.09),.34,.08)),(b+.03,ruido(.12,140,900,.02,.05,1.4)*.18)),('lp',2300))
@ef('corta_bolo',-23.5,7,.08,0.98)
def _(i):# a serra atravessa o miolo fofo, a crosta de acucar cede e a ponta chega na tabua
    n=U(.17,.23);return filt(soma((0,ruido(n+.04,210,1750,n*.6,.03,1.25)*np.clip(1+.5*suave(N(n+.04),34),.2,2.2)*.62),(0,farelo(n*.4,int(U(8,13)),(.7,1.8),700,2600,(1.2,2.))*.42),(n*.9,bate(U(2.4,3.2),balcao(U(268,318),.075),.62)),(n*.9,bate(9,carne(U(140,162),.05),.30,.1))),('lp',5200))
@ef('bolo',-23.5,7,.08,0.72)
def _(i):# fofo e com peso: baque sem ataque, o ar sai do miolo e cai uma migalha
    a=U(.05,.07);return filt(soma((0,bate(U(12,15),carne(U(112,132),.085),1.,.07)),(.003,ruido(.09,150,1050,.012,.03,1.35)*.24),(a,bate(12,carne(U(136,156),.055),U(.16,.26),.07)),(U(.05,.09),farelo(.07,int(U(2,5)),(.6,1.4),750,2100,(1.2,2.))*.20)),('lp',2900))
@ef('estouro',-20.5,12,.12,0.96)
def _(i):# o grao estoura contra o ferro esmaltado, com a tampa por cima: um tum redondo que sobe, a flor abre e bate no vidro
    f=degrau(i,12,250,430);t=T(.10);y=np.sin(2*np.pi*np.cumsum(f*(1+.85*(1-np.exp(-t/.010))))/SR)*(1-np.exp(-t/.0008))*np.exp(-t/.017);a=U(.020,.050)
    return filt(soma((0,y),(0,bate(U(1.6,2.2),aco(U(300,390),.12),.34,.16)),(0,farelo(.012,int(U(4,8)),(.4,1.1),900,2800,(1.,2.))*.42),(a,bate(U(2.2,3.2),louca(U(700,880),.09),U(.10,.22),.12))),*MACIO)
@ef('pipoca',-28,10,.07,1.20)
def _(i):# flor de milho no papel: quase sem peso, dois toquinhos secos
    a=U(.014,.030);f=U(520,760);return filt(soma((0,bate(U(1.8,2.6),chapa(f,.016,5,1.1,.5),.60,.24)),(0,bate(U(4.4,6),carne(U(260,330),.022),.55,.12)),(.001,farelo(.03,int(U(3,6)),(.6,1.6),900,2900,(1.,2.2))*.42),(a,bate(2.2,chapa(f*1.12,.013,5,1.1,.5),U(.18,.38),.2))),('lp',6400))
@ef('saco_pipoca',-25.5,6,.08,1.38)
def _(i):# papel fino cheio de flores: o fundo pousa, as dobras estalam, o que esta dentro se ajeita
    n=U(.13,.18);x=[(0,bate(U(8,10),carne(U(150,180),.05),.62,.12)),(0,farelo(n,int(U(22,32)),(.5,1.9),750,3900,(1.2,2.),1.,1.5)*.95),(0,ruido(n+.05,320,2900,.02,.05,1.2)*.22)]
    for _ in range(int(U(5,9))):x.append((U(.02,n),bate(U(2.,3.),chapa(U(520,760),.014,4,1.1,.5),U(.08,.20),.2)))
    return filt(soma(*x),('pk',4000,-3,.7),('lp',9000))
@ef('crocante',-24,8,.05,1.42)
def _(i):# uma pipoca entre os dentes: o primeiro estalo e o resto se desfazendo
    n=U(.10,.15);return filt(soma((0,bate(U(1.4,2.),chapa(U(480,640),.020,6,1.,.6),.55,.4)),(0,farelo(n,int(U(18,28)),(.8,2.6),650,3300,(1.05,2.2),1.1,1.4)),(0,bate(U(7,9),carne(U(170,205),.04),.45,.1)),(n*.6,ruido(.07,260,1700,.02,.02,1.2)*.14)),('pk',3600,-4,.7),('lp',7200))
@ef('concha',-24,6,.13,1.00)
def _(i):# a bacia afunda, enche de uma vez e encosta de leve no esmalte
    a=U(.05,.08);b=a+U(.07,.11);return filt(soma((0,bolha(U(290,360),.7,1.8)*.62),(0,chuva(.16,120,340,1500,.42,1.,lambda u:(1-u)**1.2,am=1.6)),(a,bolha(U(420,560),.5,1.4)*.40),(b,bate(U(2.2,3.),aco(U(480,600),.22),.26,.1)),(b,bate(4,louca(U(520,640),.12),.22,.1)),(0,ruido(.13,170,1200,.03,.04,1.3)*.16)),*MACIO)
@ef('chocalho',-26,8,.08,1.22)
def _(i):# a mao de papel fechada: umas coisinhas duras e leves correm la dentro e batem na dobra
    n=U(.17,.24);x=[(0,farelo(n,int(U(10,16)),(.8,2.2),700,3000,(1.3,1.8),1.,1.6)*.32),(0,ruido(n+.04,260,1900,n*.4,.04,1.2)*.12)];t=.004
    while t<n:x.append((t,bate(U(1.2,1.9),potinho(U(720,1050),.026),U(.30,1.)*(1-.55*t/n),.2)));t+=U(.014,.042)
    return filt(soma(*x),('pk',3500,-4,.7),('lp',7000))
@ef('mao_de_papel',-26,6,.09,1.28)
def _(i):# folha dupla, recortada: os dedos tocam um depois do outro, e o de dentro responde
    x=[(0,ruido(U(.12,.16),240,2300,.025,.045,1.2)*.42),(0,farelo(.11,int(U(12,18)),(.7,2.4),700,3300,(1.2,2.),1.,1.6)*.62)];t=0.
    for k in range(5):x.append((t,bate(U(4.4,6),carne(U(215,270),.030),(.75,.5,.42,.32,.24)[k],.16)));t+=U(.014,.024)
    for _ in range(int(U(2,4))):x.append((U(.03,.12),bate(1.5,potinho(U(760,1000),.022),U(.10,.22),.2)))
    return filt(soma(*x),('lp',7600))
@ef('fisalis',-28.5,9,.07,1.34)
def _(i):# lanterninha de papel seco: a casquinha crepita e a frutinha bate la dentro
    n=U(.06,.10);return filt(soma((0,farelo(n,int(U(10,17)),(.5,1.7),900,3700,(1.2,2.),1.,1.6)),(0,ruido(n+.03,420,2700,n*.4,.02,1.1)*.15),(U(.006,.018),bate(U(4.4,6.),carne(U(255,320),.030),.62,.12)),(U(.040,.065),bate(5,carne(U(280,340),.024),U(.14,.28),.12))),('lp',8000))
@ef('pamonha',-23.5,6,.09,0.92)
def _(i):# massa cozida dentro da palha: pesada, sem quicar, e as folhas secas rocam por fora
    a=U(.045,.065);return filt(soma((0,bate(U(10,12.5),carne(U(108,128),.095),1.,.09)),(0,bate(U(5,6),balcao(U(158,190),.07),.28)),(.002,farelo(.10,int(U(12,20)),(1.,2.6),520,2500,(1.2,2.),1.1,1.6)*.40),(a,bate(11,carne(U(130,150),.06),U(.18,.28),.08)),(0,ruido(.13,260,1900,.02,.045,1.2)*.16)),('lp',4700))
def fibra(n,de,ate,v=1.):# barbante correndo na propria laçada: fibras que prendem e soltam
    M=[[(f*U(.85,1.15),d,g) for f,d,g in((420,.014,1),(860,.010,.7),(1500,.006,.45))] for _ in range(10)];return soma((0,desliza(n,lambda u:de*(ate/de)**u,1.7,M,lambda u:.45+.55*np.sin(np.pi*min(1,u*1.1)),.5,v)),(0,ruido(n+.03,380,2400,n*.6,.02,1.1)*.18*v))
@ef('amarra',-26.5,6,.08,1.12)
def _(i):# uma volta, a outra, e o no aperta
    a=U(.11,.14);b=a+U(.13,.17);return filt(soma((0,fibra(U(.08,.10),.010,.006,.55)),(a,fibra(U(.10,.13),.009,.0042)),(b,bate(U(6,8),carne(U(205,245),.045),.75,.12)),(b,farelo(.03,int(U(4,8)),(.8,2.),600,2300,(1.,2.))*.42)),('lp',6200))
@ef('desamarra',-27,6,.08,1.14)
def _(i):# o laco cede, a ponta corre inteira e escapa
    n=U(.20,.26);return filt(soma((0,bate(5,carne(U(230,270),.03),.38,.14)),(.02,fibra(n,.0046,.011)),(n+.03,ruido(.05,420,2600,.008,.014,1.1)*.26),(n+.03,bate(U(3,4),carne(U(300,360),.022),.30,.16))),('lp',6400))
# ---------------------------------------------------------------- dia de vento: a lata, a tranca, o arroz, o melao, o biju, a bolsa e a rua
def lata(f=280,t=.13):# ferro esmaltado cheio de comida: a chapa quer cantar e a comida nao deixa; so a beirada ainda tine um pouco
    return aco(f,t)+[(f*.56,t*1.15,.6),(U(1120,1390),t*2.1,.10),(U(1780,2150),t*1.5,.05)]
def mola(f,n=.15):# chapinha de aco presa numa ponta: treme e para depressa
    t=T(n);x=sum(g*np.sin(2*np.pi*f*k*TAM*np.cumsum(1+.06*np.exp(-t/.018))/SR+U(0,6))*np.exp(-t*k**.5/.034) for k,g in((1,1.),(1.52,.7),(2.27,.5),(3.1,.34),(4.3,.2)));return x*(1-np.exp(-t/.0008))*(.64+.36*np.cos(2*np.pi*U(33,41)*t))
@ef('queijo_tranca',-24.5,6,.08,0.80)
def _(i):# cai mole, da um pulinho de borracha e gruda; a lata so responde por baixo
    a=U(.060,.080);t=T(.10);y=np.sin(2*np.pi*np.cumsum(U(150,180)*(1+.40*np.exp(-t/.016)))/SR)*(1-np.exp(-t/.004))*np.exp(-t/.024)
    return filt(soma((0,bate(U(10,13),carne(U(124,146),.07),1.,.07)),(.002,y*.34),(.001,bate(U(4.,5.),lata(U(285,325),.17),.30,.08)),(.003,ruido(.08,230,1600,.010,.020,1.3)*.17),(a,bate(U(11,14),carne(U(146,170),.05),U(.24,.36),.07)),(a+.010,bolha(U(440,600),.35,1.6)*.055)),('lp',3600))
@ef('bolinho_de_arroz',-22.5,6,.08,0.76)
def _(i):# arroz prensado: peso denso, sem pulo; os graos de baixo grudam na chapa num estalinho umido
    a=U(.050,.066);return filt(soma((0,bate(U(9,11.5),carne(U(100,120),.085),1.,.08)),(0,bate(U(4.,5.),lata(U(248,285),.18),.36,.08)),(.002,ruido(.07,150,1100,.008,.020,1.35)*.20),(U(.006,.014),farelo(.05,int(U(7,12)),(1.2,2.6),380,1500,(1.2,2.),1.2,2.)*.38),(a,bate(U(10,13),carne(U(126,146),.055),U(.14,.22),.07))),('lp',3100))
@ef('melao',-25,6,.08,0.86)
def _(i):# bolinha molhada: toca, rola meia volta na chapa e para em cima da faceta
    b=U(.16,.21);M=[[(U(205,250),.030,1),(U(360,430),.020,.4)] for _ in range(6)]
    return filt(soma((0,bate(U(6,7.5),carne(U(186,226),.045),.95,.1)),(0,bate(U(2.8,3.6),lata(U(320,370),.15),.26,.1)),(.003,chuva(.05,90,560,1900,.26,1.,lambda u:(1-u)**1.5,am=1.6)),(.001,ruido(.05,350,2600,.004,.010,1.1)*.10),(.032,desliza(b-.04,lambda u:.011+.018*u,9.5,M,lambda u:(1-u)**.8,.3,.42)),(b,bate(U(8,10),carne(U(170,200),.045),U(.26,.38),.08)),(b+.004,bolha(U(520,700),.3,1.4)*.05)),('lp',4600))
@ef('biju',-26.5,6,.08,1.46)
def _(i):# canudo oco e seco, quase sem peso: uma ponta, a outra, e o ar de dentro respondendo
    a=U(.018,.034);f=U(560,700);ar=[(U(860,1020),.046,1),(U(1760,2020),.022,.35)]
    return filt(soma((0,bate(U(1.6,2.2),chapa(f,.022,6,.9,.6),.62,.3)),(0,bate(U(1.8,2.4),ar,.50,.2)),(0,farelo(U(.03,.05),int(U(8,13)),(.4,1.1),1200,3900,(1.1,2.4))*.75),(a,bate(U(1.7,2.3),chapa(f*1.10,.018,6,.9,.6),U(.3,.5),.3)),(a,bate(1.8,lata(U(400,460),.11),.16,.1)),(a+U(.03,.05),farelo(.04,int(U(2,5)),(.4,1.1),1300,3800,(1.2,2.))*.3)),('pk',3500,-4,.8),('lp',9000))
@ef('estica_queijo',-27,6,.07,1.00)
def _(i):# uma tira morna passa por cima da outra: estica, escorrega num chiadinho umido e deita
    n=U(.19,.27);k=N(n);u=np.arange(k)/k;M=[carne(U(215,300),.026) for _ in range(6)];y=ganho(varre(rosa(k,1.2),u,lambda q:[('hp',200),('bp',400+480*np.sin(np.pi*q**.8),.9)],10))*np.sin(np.pi*u**.75)**1.3*np.clip(1+.45*suave(k,34),.1,2.)
    return filt(soma((0,y*.15),(0,chuva(n,85,420,1300,.26,1.1,lambda q:np.sin(np.pi*q)**.8,am=2.2)),(.01,desliza(n*.88,lambda u:.017-.008*u,3.6,M,lambda u:.35+.65*u,.4,.62)),(n*.92,bate(U(10,13),carne(U(136,160),.05),.52,.08)),(n*.92+.012,bolha(U(430,560),.3,1.7)*.05)),('lp',2500))
@ef('no_queijo',-24.5,6,.08,0.76)
def _(i):# o no fecha: o ar sai do meio das tiras, "flup", e a massa se acomoda
    a=U(.022,.032);t=T(.13);y=np.sin(2*np.pi*np.cumsum(U(205,245)*(1+.75*np.exp(-t/.014)))/SR)*(1-np.exp(-t/.0035))*np.exp(-t/.026)
    return filt(soma((0,ruido(.07,240,2100,a,.014,1.1)*.46),(a,y*.75),(a,bate(U(12,15),carne(U(112,134),.07),.8,.06)),(a+.012,chuva(.06,60,420,1200,.14,1.2,lambda u:(1-u)**1.5,am=2.4)),(a+U(.06,.08),bate(13,carne(U(140,160),.05),U(.14,.24),.06))),('lp',3600))
@ef('corta_tranca',-23.5,6,.09,0.99)
def _(i):# a faca passa pelas fibras do queijo, fio por fio, e encosta na tabua
    n=U(.13,.18);M=[carne(U(300,460),.016) for _ in range(8)]
    return filt(soma((0,ruido(n+.02,210,1700,n*.62,.02,1.2)*.42),(0,desliza(n,lambda u:.0115-.004*u,2.2,M,lambda u:.35+.65*np.sin(np.pi*min(1,u*1.15)),.45,.42)),(0,farelo(n,int(U(10,16)),(1.2,2.6),420,1700,(1.7,1.6),1.2,1.7)*.45),(n,bate(U(2.2,2.9),balcao(U(292,345),.080),.72)),(n,bate(U(8,10),carne(U(144,170),.05),.45,.1))),('lp',4800))
@ef('pega_arroz',-25.5,6,.07,0.86)
def _(i):# os dedos entram no arroz grudento, fecham, e o punhado desgruda da tigela
    n=U(.20,.27);return filt(soma((0,ruido(n,140,900,n*.35,.05,1.5)*.42),(0,farelo(n*.75,int(U(24,36)),(1.8,4.),260,1150,(1.5,1.7),1.1,2.)*.62),(.01,bate(U(14,18),carne(U(104,126),.07),.75,.06)),(n*.78,farelo(.06,int(U(6,10)),(1.4,3.),380,1400,(1.6,1.3),1.1,1.8)*.40),(n*.86,bolha(U(330,430),U(.5,.8),2.6)*.12),(n*.90,bate(11,carne(U(150,176),.045),.32,.08))),('lp',2700))
@ef('aperta_arroz',-24.5,6,.07,0.82)
def _(i):# as palmas se fecham: a massa cede por dentro, densa, e range umida no fim do aperto
    n=U(.20,.27);t=T(n);u=t/n;p=2*np.pi*np.cumsum(U(360,440)*(1+.22*u+.03*np.sin(2*np.pi*U(20,28)*t)))/SR;r=(np.sin(p)+.35*np.sin(2*p+.5)+.12*np.sin(3*p))*np.clip((u-.25)/.3,0,1)*np.sin(np.pi*u)**1.2*np.clip(1+.5*suave(len(t),38),.1,2.)
    return filt(soma((0,ruido(n+.04,130,900,n*.5,.035,1.45)*.50),(.008,bate(U(15,19),carne(U(96,116),.085),.85,.06)),(0,farelo(n,int(U(16,24)),(1.8,4.),260,1000,(1.8,1.8),1.1,2.)*.60),(0,r*.07),(n*.9,bate(14,carne(U(120,140),.06),U(.22,.34),.06))),('lp',3000))
@ef('alga',-27,6,.07,1.58)
def _(i):# folha seca de alga: estala fininho, depois amolece e abraca
    n=U(.13,.19);return filt(soma((0,farelo(n*.7,int(U(20,30)),(.6,1.6),760,3100,(1.1,1.8),1.15,1.6)*1.5),(0,bate(U(1.8,2.4),chapa(U(560,700),.026,6,1.,.6),.62,.3)),(n*.35,ruido(n*.8,320,2100,n*.25,.04,1.25)*.12),(n*.8,farelo(.05,int(U(3,6)),(1.,2.2),600,2000,(1.3,1.6))*.40),(n*.85,bate(U(9,12),carne(U(170,200),.04),.15,.08))),('pk',3700,-6,.7),('lp',7000))
@ef('fura_melao',-25.5,6,.07,0.98)
def _(i):# a beirada de aco entra na polpa gelada
    a=U(.014,.022);return filt(soma((0,ruido(.03,420,2400,.008,.010,1.1)*.22),(a,bate(U(3,4),carne(U(235,285),.032),.7,.22)),(a,bate(1.6,aco(U(1350,1700),.05),.05,.1)),(a+.002,ruido(.06,240,1800,.010,.020,1.2)*.36),(a+.004,farelo(.04,int(U(6,10)),(.8,1.8),600,2200,(1.2,2.))*.42),(a+.010,bolha(U(480,660),.4,1.4)*.24),(a,bate(U(8,10),carne(U(142,168),.05),.55,.1))),('lp',4300))
@ef('gira_melao',-25.5,6,.07,1.00)
def _(i):# a concha da a volta por dentro da polpa: corta molhado, escorrega, e a bola se solta num beijinho
    n=U(.20,.28);k=N(n);u=np.arange(k)/k;M=[carne(U(270,400),.018) for _ in range(6)];y=ganho(varre(rosa(k,1.05),u,lambda q:[('hp',210),('bp',430*1.9**np.sin(np.pi*q*.8),.9)],10))*np.sin(np.pi*u**.8)**1.1*np.clip(1+.4*suave(k,30),.2,2.)
    return filt(soma((0,y*.18),(0,chuva(n,120,380,1300,.34,1.1,lambda q:np.sin(np.pi*q)**.7,am=1.9)),(0,desliza(n,lambda u:.013-.004*u,2.8,M,lambda u:.3+.7*np.sin(np.pi*u),.45,.46)),(n*.95,bolha(U(360,460),.7,1.7)*.24),(n*.95,bate(U(8,10),carne(U(160,190),.045),.46,.1))),('lp',2600))
@ef('solta_melao',-23.5,6,.09,0.84)
def _(i):# a bola escorrega da concha e cai: um ploc pequeno, com um pingo atras
    f=degrau(i,6,330,450);t=T(.10);y=np.sin(2*np.pi*np.cumsum(f*(1+.9*(1-np.exp(-t/.018))))/SR)*(1-np.exp(-t/.0022))*np.exp(-t/.017)
    return filt(soma((0,y*.9),(0,bate(U(5.5,7),carne(U(165,200),.05),.65,.1)),(.002,ruido(.035,320,2200,.003,.009)*.10),(.012,chuva(.06,70,620,1700,.16,1.,lambda u:(1-u)**1.5,am=1.5)),(U(.07,.10),bate(8,carne(U(190,220),.035),U(.14,.24),.1))),('lp',4400))
@ef('abacate',-22.5,6,.11,0.80)
def _(i):# a colherada cai no leite: "plof" largo, o buraco se fecha por cima dela e voltam uns pingos
    f=U(170,215);return filt(soma((0,bate(U(11,14),carne(U(108,130),.085),1.35,.09)),(.001,ruido(.12,230,1500,.007,.030,1.3)*.42),(U(.014,.024),bolha(f,U(.7,1.),3.2)*.55),(U(.060,.085),bolha(f*U(1.6,1.9),.5,2.2)*.24),(.008,chuva(.16,120,420,1700,.46,1.,lambda u:(1-u)**1.4,am=1.6)),(U(.14,.19),bolha(U(640,900),.4)*.08),(.02,bate(3.,louca(U(600,680),.12),.05,.1))),('lp',3700))
@ef('quebra_biju',-24,6,.07,1.46)
def _(i):# tres estalos finos, cada um menor, e o farelo caindo
    t=0.;x=[];f=U(760,960)
    for k in range(3):v=(1.,.62,.40)[k]*U(.85,1.1);x+=[(t,bate(U(1.3,1.8),chapa(f*(1+.16*k),.024,6,.9,.5),v,.34)),(t,farelo(.014,int(U(4,8)),(.3,.9),1400,4200,(1.,2.2))*.7*v),(t,bate(U(2.6,3.4),[(U(430,520),.034,1),(U(900,1060),.026,.6)],.70*v,.2))];t+=U(.026,.046)*(1+.25*k)
    x.append((t*.5,farelo(.18,int(U(26,38)),(.3,.9),1100,3600,(1.2,2.6),1.2,2.6)*.42))
    for _ in range(int(U(2,5))):x.append((t+U(.01,.12),bate(U(1.3,1.9),chapa(U(880,1200),.014,5,.9,.6),U(.03,.08),.3)))
    return filt(soma(*x),('pk',3300,-6,.7),('lp',8200))
@ef('lata_tonc',-22,6,.13,0.84)
def _(i):# pende para o lado pesado: a quina chega na madeira, a chapa diz "tonc" e a comida abafa
    f=U(262,305);a=U(.052,.072);return filt(soma((0,bate(U(2.6,3.3),lata(f,.24),.90,.12)),(0,bate(U(6,8),balcao(U(142,168),.10),.75,.1)),(.012,bate(U(9,12),carne(U(118,140),.06),.35,.08)),(a,bate(U(3,3.8),lata(f*1.04,.14),U(.14,.24),.1)),(a,bate(7,balcao(U(160,185),.07),U(.10,.20),.08))),('pk',2500,-4,.8),('lp',5200))
@ef('lata_sossega',-23.5,6,.14,0.64)
def _(i):# nivelou: os dois lados encostam quase juntos, e o ultimo toque cai no do, mais baixo e mais redondo que o tonc
    a=U(.075,.095);fim=[(f/TAM,d,g) for f,d,g in((130.8,.22,.8),(196.,.18,.55),(261.6,.22,.95),(392.,.14,.42),(523.3,.32,.13))]
    return filt(soma((0,bate(U(4.5,5.5),lata(U(270,300),.10),U(.22,.32),.1)),(0,bate(7,balcao(U(150,170),.07),.25,.08)),(a,bate(U(6,7.5),fim,1.,.06)),(a,bate(U(3.6,4.6),lata(U(225,250),.20),.46,.08)),(a,bate(14,carne(U(96,110),.08),.35,.06)),(a+.01,ruido(.10,130,900,.015,.035,1.4)*.10)),('lp',3400))
@ef('lata_pousa',-20,6,.13,0.84)
def _(i):# a lata cheia pousando: um lado, o outro, e a presilha solta tilinta uma vez
    a=U(.048,.070);return filt(soma((0,bate(U(5,7),balcao(U(128,152),.13),1.,.12)),(.001,bate(U(2.2,2.8),lata(U(248,292),.15),.48,.12)),(a,bate(6,balcao(U(150,172),.09),U(.20,.32))),(a,bate(U(3,3.8),lata(U(270,310),.10),U(.12,.20),.1)),(a+U(.02,.04),bate(1.6,aco(U(980,1240),.07),U(.03,.06),.1))),('pk',2600,-4,.8),('lp',5600))
@ef('presilha_abre',-17.5,6,.13,1.02)
def _(i):# a chapinha passa do ponto, a mola joga ela contra a lata e ela ainda treme duas vezes
    a=U(.010,.016);b=a+U(.045,.060);c=U(285,335)
    return filt(soma((0,bate(U(1.1,1.35),presilha(U(860,1060),.024),.46,.10)),(a,bate(U(1.5,1.9),lata(c,.12),.80,.12)),(a,bate(4,[(c*.62,.10,1)],.28)),(a,bate(U(1.7,2.1),aco(U(760,900),.085),.95,.08)),(a+.001,mola(U(560,680))*.34),(b,bate(U(1.4,1.8),aco(U(700,840),.06),U(.28,.40),.12)),(b+U(.034,.046),bate(1.8,aco(U(640,760),.05),U(.10,.17),.12))),('pk',2800,-6,.8),*TRAVA)
@ef('presilha_fecha',-17,6,.13,0.97)
def _(i):# a mola resiste, passa do meio e a chapinha deita de uma vez
    a=U(.018,.026);c=U(238,280)
    return filt(soma((0,bate(U(1.2,1.6),aco(U(700,840),.05),.32,.12)),(0,ruido(.025,350,2850,.012,.006)*.05),(a,bate(U(1.6,2.),lata(c,.14),.95,.11)),(a,bate(5,[(c*.62,.12,1)],.40)),(a,bate(U(1.4,1.8),aco(U(560,680),.08),.85,.10)),(a+.002,mola(U(430,520),.12)*.22),(a+U(.032,.045),bate(2.,lata(c*1.2,.06),U(.12,.20)))),*TRAVA)
@ef('lata_tampa',-17.5,6,.13,0.94)
def _(i):# a tampa de ferro: o ar sai, a borda encontra a borda, e o corpo inteiro responde curto
    a=U(.018,.026);b=a+U(.075,.10);c=U(205,240)
    return filt(soma((0,ruido(.09,120,1350,a,.018,1.2)*.16),(a,bate(U(2.4,3.2),lata(c,.27),1.,.14)),(a,bate(8,[(U(118,138),.15,1)],.42)),(a+.001,bate(2.,aco(U(520,620),.16),.24,.1)),(a+U(.012,.02),bate(1.6,aco(U(980,1180),.06),.06,.1)),(b,bate(3.6,lata(c*1.12,.13),U(.20,.32),.1)),(b+U(.05,.07),bate(3.6,lata(c*1.2,.10),U(.06,.12),.1))),('pk',420,-2,1),*MACIO)
@ef('lona',-21,6,.09,0.92)
def _(i):# aba de lona grossa: empurra o ar, dobra num baque mole e a trama range
    n=U(.17,.23);M=[[(f*U(.85,1.15),d,g) for f,d,g in((260,.020,1),(520,.014,.6),(940,.008,.35))] for _ in range(10)]
    return filt(soma((0,ruido(n+.1,110,1150,n*.5,.05,1.4)*np.clip(1+.4*suave(N(n+.1),30),.2,2.)*.62),(0,desliza(n,lambda u:.010-.003*u,2.,M,lambda u:.3+.7*np.sin(np.pi*min(1,u*1.1)),.5,.22)),(n*.6,bate(U(16,20),carne(U(84,102),.11),1.,.07)),(n*.6+U(.035,.055),ruido(.07,170,1500,.012,.03,1.3)*.24),(n*.6+U(.02,.04),bate(2.2,aco(U(700,860),.05),.035,.1))),('lp',3400))
@ef('cadeado_tique',-28.5,8,.07,1.30)
def _(i):# um numero da roda: a esfera sai de um furo e cai no outro; latao pequeno e cheio, sem anel
    f=U(1250,1500);a=U(.007,.011);return filt(soma((0,bate(U(.8,1.),presilha(f*.82,.012),.22,.14)),(a,bate(U(1.,1.25),presilha(f,.020),.62,.12)),(a,bate(U(2.,2.6),[(U(560,660),.034,1),(U(900,1050),.024,.6)],.85,.1)),(0,ruido(.012,500,2600,.006,.004)*.06)),*TRAVA)
@ef('cadeado_abre',-20.5,4,.12,1.12)
def _(i):# o fecho solta, a mola empurra o arco e ele bate no fim do curso
    a=U(.012,.018);b=a+U(.040,.055);f=U(560,660)
    return filt(soma((0,bate(U(1.,1.3),presilha(U(820,980),.022),.42,.14)),(a,bate(U(1.2,1.6),aco(f,.10),.8,.1)),(a,bate(3.4,[(U(205,245),.06,1)],.5)),(a,mola(U(520,640),.14)*.06),(b,bate(U(1.5,1.9),aco(f*1.18,.09),U(.30,.42),.1)),(b+U(.028,.04),bate(1.8,aco(f*1.22,.06),U(.08,.14),.1))),*TRAVA)
@ef('cadeado_fecha',-20,4,.12,1.00)
def _(i):# o arco escorrega no furo e o fecho morde: um "tloc" curto e pesado
    a=U(.045,.060);f=U(430,510)
    return filt(soma((0,ruido(a+.01,380,2400,a*.6,.008,1.1)*.10),(0,bate(U(1.6,2.2),aco(f*1.5,.05),.20,.1)),(a,bate(U(1.3,1.7),aco(f,.11),1.,.1)),(a,bate(4,[(U(165,195),.08,1)],.62)),(a,bate(1.1,presilha(U(700,820),.022),.42,.14)),(a+U(.03,.042),bate(2.2,aco(f*1.12,.05),U(.10,.18),.1))),*TRAVA)
def trim(ida,volta,meio=.10,f=1318.5):# campainha antiga, afinada no mi: o polegar empurra e o martelinho dispara; a mola devolve e ele vai parando. Dois modos quase iguais, por causa do amassadinho, dao o tremor
    S=[(f,1.25,1),(f*1.0034,1.1,.5),(f*2.67,.56,.46),(f*2.689,.50,.28),(f*4.85,.17,.12)];x=[];t=.012
    def bat(v,s):x.append((t,bate(1.25/DUR,[(a/TAM*U(.9994,1.0006),d*s,g) for a,d,g in S],v,.05)))
    for k in range(ida):u=k/(ida-1);bat((.42+.50*u)*U(.9,1.08),.22 if k<ida-1 else .34);t+=.050-.014*u+U(-.002,.002)
    p=t;t+=meio*U(.9,1.1)
    for k in range(volta):u=k/(volta-1);bat((1.-.34*u)*U(.9,1.08),.22 if k<volta-1 else 1.);t+=.037+.021*u**1.6+U(-.002,.002)
    return soma((0,bate(2.2,presilha(470,.03),.16,.12)),(0,desliza(p,lambda u:.014-.004*u,1.5,presilha(720,.016),lambda u:.5,.3,.05)),*x,(t,bate(2.4,presilha(430,.035),.10,.12)))
@ef('campainha',-21,4,.16,1.26)
def _(i):return filt(trim((7,6,8,6)[i],(9,8,9,7)[i]),('hp',260),('pk',3300,-2,.8),('lp',6400))
@ef('campainha_longe',-28,3,.06,1.04)
def _(i):# a mesma, da esquina: o ar come o agudo, a parede do outro lado devolve, e o vento leva um pouco
    x=filt(trim((7,8,6)[i],(9,9,8)[i],.15),('hp',420),('lp',2700),('lp',3900));n=len(x);x=x*np.clip(1+.16*np.sin(2*np.pi*U(.9,1.5)*np.arange(n)/SR+U(0,6)),.6,1.4);return soma((0,x*.85),(0,conv(x,FORA)*.34))
@ef('catraca',-28.5,3,0,1.20)
def _(i):# ela para de pedalar e vai: a roda livre conta os dentes sozinha, cada vez mais longe, ate a rua ficar quieta. Na segunda ela da meia pedalada no meio do caminho
    n=(2.75,2.9,2.35)[i];k=N(n);D_=[U(.62,1) for _ in range(18)];x=np.zeros(k+N(.1));t=.02;j=0
    while t<n-.06:
        u=t/n
        if not(i==1 and .34<u<.47):q=N(t);v=D_[j%18]*(1.,.70)[j%2];g=soma((0,bate(U(1.1,1.4)/DUR,presilha((1480,1330)[j%2]/TAM,.018),v,.12)),(0,bate(2.2,[(690/TAM,.024,1),(1060/TAM,.018,.6)],v*.34,.1)));m=min(len(g),len(x)-q);x[q:q+m]+=g[:m]
        t+=1/((14+8*np.sin(np.pi*min(1.,u*1.25+.05)*.62)) if i<2 else 20-6*u)*U(.985,1.015);j+=1
    if i==1:x=soma((0,x),(n*.345,bate(3.4,potinho(250,.05),.32,.12)))[:len(x)]
    x=x[:k];u=np.arange(k)/k;pneu=ganho(filt(rosa(k,1.4),('hp',160),('lp',900)))*np.clip(1+.3*suave(k,5),.4,1.6)*x.std()*.20;y=varre(x+pneu,u**.8,lambda q:[('lp',6400*.24**q)],10)
    s=np.minimum(u/.02,1)*(.5+.5*np.cos(np.pi*np.clip((u-.50)/.50,0,1)))**.8/(1+2.6*u);return soma((0,y*s),(0,conv(y*s**.75,FORA)*.10))
def tabua(v,l):# a alca de ferro bate na tabua dura: madeira na frente, o ferro tinindo curto por cima. l = de que lado
    f=(735,860)[l]/TAM;return soma((0,bate(U(1.1,1.4)/DUR,chapa(f,.046,8,.95,.6),v,.2)),(0,bate(1.6/DUR,aco((1650+140*l)/TAM,.06),v*.24,.1)),(0,bate(3.4,[(f*.42,.045,1)],v*.18)))
@ef('matraca',-28,3,0,1.00)
def _(i):# o moco do biju: o punho gira e a alca bate de um lado e do outro, tra-ca-tra-ca-tra. Vem de longe, com a rua no meio
    P=(((4,.30),(2,0)),((6,0),),((1,.27),(1,.27),(2,0)))[i];T_=U(.286,.300);x=[];t=.02;tot=sum(k*T_+.02+p for k,p in P);dd=T_*U(.455,.475)
    for k,p in P:
        for j in range(k+1):# k pares e a batida que fecha
            v=(.62+.38*np.sin(np.pi*np.clip((t+.1)/(tot+.3),0,1)))*U(.88,1.06);x.append((t,tabua(v*(1. if j<k else 1.08),0)))
            if j<k:x.append((t+dd+U(-.005,.005),tabua(v*.74,1)))
            t+=T_*U(.985,1.015) if j<k else .02
        t+=p
    y=filt(soma(*x),('hp',240),('lp',2100),('lp',3100));return soma((0,y*.75),(0,conv(y,FORA)*.32))
# ---------------------------------------------------------------- papel, tecido, adesivo, ziper
@ef('papel',-27,7,.07,1.75)
def _(i):n=U(.16,.26);return filt(soma((0,farelo(n,int(U(34,52)),(.5,2.),800,4600,(1.5,2.),1.,1.4)*1.4),(0,ruido(n+.05,300,3300,n*.4,.05,1.2)*.3)),('pk',4200,-3,.7),('lp',12800))
@ef('folha',-28,6,.09,1.65)
def _(i):n=U(.2,.3);return filt(soma((0,farelo(n,int(U(20,32)),(1.2,3.4),800,3800,(1.6,2.),1.,1.6)),(0,ruido(n+.08,350,3000,n*.4,.06,1.2)*.5)),('lp',11000))
def risco(n,lo,hi,gr,m):# ponta correndo no grao do papel
    k=N(n);x=filt(rosa(k+600,.8),('hp',lo),('lp',hi))[600:];g=1+m*np.clip(filt(rosa(k+600,0),('lp',gr))[600:]/.05,-2,2)*.45;u=np.arange(k)/k;return x*np.clip(g,.1,2)*np.sin(np.pi*u**.7)**.8/2
@ef('giz',-31,8,.05,1.5)
def _(i):n=U(.07,.12);return filt(soma((0,risco(n,420,2600,U(140,220),.6)),(0,bate(3,balcao(470,.03),.15))),('pk',1200,3,1),('lp',8500))
@ef('lapis',-29.5,8,.06,1.55)
def _(i):# dois ou tres tracos curtos, com a mesa por baixo
    P=[];t=0
    for k in range(int(U(1,4)) if i else 1):n=U(.08,.17);P+=[(t,bate(2.2,balcao(U(370,455),.04),.28)),(t,risco(n,480,3200,U(160,260),.7)*U(.7,1))];t+=n+U(.03,.07)
    return filt(soma(*P),('pk',1400,3,1),('lp',9500))
@ef('dobra',-25,6,.07,1.15)
def _(i):n=U(.2,.26);return filt(soma((0,ruido(n,160,1650,n*.45,.045,1.3)*.8),(n*.7,bate(15,carne(U(100,120),.08),.8,.1)),(0,farelo(n,10,(3,6),300,1000,(2,2))*.4)),('lp',3400))
@ef('pano',-27,7,.06,1.25)
def _(i):n=U(.12,.18);return filt(ruido(n+.06,190,1950,n*.45,.035,1.2)*np.clip(1+.35*suave(N(n+.06),45),.3,2),('lp',4100))
@ef('descola',-24,8,.06,1.55)
def _(i):# adesivo saindo da cartela: a cola solta em estalinhos cada vez mais juntos, o papel canta fino e a ponta escapa balancando
    n=U(.17,.24);M=[[(f*U(.88,1.12),d,g) for f,d,g in((790,.011,1),(1420,.009,.8),(2250,.006,.5),(3400,.004,.25))] for _ in range(10)]
    P=[(0,desliza(n,lambda u:.0088-.0056*u**.8,.8,M,lambda u:.30+.70*u**1.3,.55)),(0,ruido(n+.02,650,4000,n*.85,.008,.8)*.16),(n,bate(2.3,[(U(390,470),.020,1),(980,.012,.7),(1900,.008,.35)],1.3,.3))]
    for q in range(3):P.append((n+.018+q*U(.020,.028),ruido(.024,350,2600,.008,.007,1.)*(.55*.6**q)))
    return filt(soma(*P),('pk',3300,-3,.8),('lp',9500))
def polegar(n,de,ate,c=.8):# dedo correndo por cima do papel: atrito cuja cor desce junto com a mao, sem virar chiado
    k=N(n);u=np.arange(k)/k;y=varre(rosa(k,.8),u,lambda q:[('hp',220),('bp',de*(ate/de)**q,c)],10);return ganho(y)*np.clip(1+.3*suave(k,40),.3,1.8)*np.sin(np.pi*u**.7)**1.4
@ef('cola',-21.5,8,.09,1.02)
def _(i):# adesivo assentando: a polpa do dedo bate na tampa oca, a cola pega em volta e o polegar corre por cima
    a=U(.060,.085);n=U(.16,.22);g=bate(U(6,8),carne(U(175,215),.055),1.,.12);v=abs(g).max()
    return filt(soma((0,g/v),(.001,ganho(bate(U(3,4),caixa(U(250,300),.075),1.,.1))*.16),(.003,farelo(.075,int(U(10,15)),(.7,1.5),900,2900,(1.1,2.8))*.35),(a,polegar(n,1750,880)*.15),(a+n*.96,bate(1.6,presilha(U(600,740),.014),.12))),*MACIO)
@ef('broche',-21,5,.11,1.12)
def _(i):# broche de lata: a borda fina encosta, o alfinete trava
    M=aco(U(900,1100),.085);a=U(.034,.050);q=lambda x,v:x/abs(x).max()*v
    return filt(soma((0,q(bate(5,carne(U(200,240),.05),1.),.8)),(0,q(bate(U(1.5,2.),M,1.,.12),.40)),(.001,q(bate(2.6,caixa(U(265,310),.065),1.),.5)),(a,q(bate(1.3,presilha(U(680,820),.022),1.),.55)),(a+.001,q(bate(2.,M,1.),.10))),*MACIO)
@ef('gira_papel',-30.5,6,.06,1.35)
def _(i):# o adesivo rodando entre os dedos
    n=U(.035,.05);return filt(soma((0,ruido(n+.03,420,2600,n*.5,.012,1.)),(n*.5,bate(1.5,[(U(650,850),.011,1),(U(1400,1700),.007,.5)],.35,.4))),('pk',3300,-4,.7),('lp',7000))
@ef('alisa',-25,6,.07,1.2)
def _(i):n=U(.24,.32);return filt(soma((0,polegar(n,1500,760)*.30),(0,bate(9,carne(U(105,130),.06),.8,.1))),('lp',5200))
@ef('zip',-29,8,.05,1.6)
def _(i):# um dente: tique redondo, com o tecido por baixo
    return filt(soma((0,bate(U(.75,1.),presilha(U(1400,1790),.014),.8)),(0,bate(2.4,carne(U(260,320),.022),.55)),(0,ruido(.03,350,2700,.005,.007)*.12)),('pk',3500,-5,.7),('lp',8800))
@ef('mochila',-21,6,.09,0.92)
def _(i):n=U(.16,.22);return filt(soma((0,ruido(n+.1,130,1350,n*.4,.05,1.3)*.55),(U(.05,.07),bate(16,carne(U(88,106),.11),1.,.08)),(U(.1,.13),bate(2.4,potinho(405,.04),.06))),('lp',3200))
@ef('mochila_chao',-21.5,2,.16,0.76)
def _(i):P=[(0,bate(19,carne(U(78,92),.14),1.,.1)),(.003,bate(9,balcao(U(135,155),.12),.45)),(0,ruido(.22,120,1200,.02,.05,1.3)*.35)];P+=[(U(.05,.2),bate(U(2,3),potinho(U(315,470),.05),U(.03,.08))) for _ in range(5)]+[(U(.17,.21),bate(18,carne(92,.09),.28)),(.2,ruido(.2,140,1350,.06,.05,1.3)*.14)];return filt(soma(*P),('lp',3400))
# ---------------------------------------------------------------- agua e limpeza
@ef('gota',-26,8,.17,1.15)
def _(i):# gravacao real bem baixa sob a bolha que sobe
    g=filt(fonte('gota_%d.flac'%(i%5)),('lp',2600));f=degrau(i,8,600,1080);return filt(soma((0,bate(1.6,[(f*.8,.02,1)],.25)),(U(.009,.016),bolha(f,.35,.75)),(U(.045,.075),bolha(f*U(1.15,1.5),.3)*U(.1,.3)),(0,g/abs(g).max()*.12)),('lp',7100))
@ef('respingo',-26,7,.12,1.3)
def _(i):x=chuva(.17,230,430,2400,.5,.9,lambda u:np.exp(-3.4*u),am=1.3);return filt(soma((0,x),(0,ruido(.12,300,3300,.008,.022,1.2)*.3),(0,bate(6,carne(U(190,240),.05),.3))),('lp',6500))
@ef('esguicho',-26,6,.07,0.88)
def _(i):# detergente grosso saindo do bico
    n=U(.18,.26);x=chuva(n,85,270,950,.5,1.,lambda u:np.sin(np.pi*u)**.6,am=2.4);return filt(soma((0,x),(0,ruido(n+.05,220,1650,n*.5,.035,1.2)*np.clip(1+.5*suave(N(n+.05),30),.2,2)*.45)),('lp',3200))
@ef('espuma',-26.5,8,.06,1.25)
def _(i):n=U(.12,.2);x=chuva(n,260,700,3000,.28,.7,lambda u:np.sin(np.pi*u**.7));return filt(soma((0,x),(0,ruido(n+.04,200,1650,n*.45,.03,1.3)*.5)),('lp',5800))
@ef('bolha',-32,8,.08,1.4)
def _(i):f=degrau(i,8,960,1750);return filt(soma((0,bolha(f,.5,.7)),(.0005,bolha(f*1.6,.2)*.12)),('lp',6100))
@ef('rangido_limpo',-27,7,.09,1.15)
def _(i):# dedo no plastico molhado: "nhic" curto e redondo
    n=U(.09,.15);t=T(n);u=t/n;f=U(780,960)*(1+(.38 if i%3 else -.22)*u**1.3+.025*np.sin(2*np.pi*U(18,26)*t));p=2*np.pi*np.cumsum(f)/SR;y=np.sin(p)+.30*np.sin(2*p+.4)+.12*np.sin(3*p);y*=np.sin(np.pi*u**.8)**1.2*(1+.12*filt(rosa(len(t),0),('lp',120))/.07)
    return filt(soma((0,y*.6),(0,ruido(n,350,2100,n*.4,.03)*.10),(0,bate(3,carne(240,.03),.2))),('lp',4100))
@ef('crosta',-28.5,7,.07,1.35)
def _(i):# casquinha seca soltando sob a esponja
    n=U(.05,.09);return filt(soma((0,farelo(n,int(U(5,9)),(1.2,2.6),500,2000,(1.3,2.))*2.),(U(0,.02),bate(U(1.4,2),presilha(U(470,625),.022),.5)),(0,ruido(n+.05,220,1650,.02,.025,1.3)*.25)),('lp',5800))
@ef('registro',-23.5,6,.15,1.1)
def _(i):M=aco(U(540,670),.18);return filt(soma((0,desliza(U(.07,.1),lambda u:.011,2.2,M,lambda u:.3+.3*u,.4,.35)),(U(.08,.1),bate(U(2.4,3.2),M,.8,.1)),(.09,bate(6,[(205,.07,1)],.35))),('pk',2600,-4,.8),('lp',6100))
@ef('lixo',-23,6,.16,0.92)
def _(i):M=aco(U(370,450),.30);return filt(soma((0,bate(U(9,12),carne(U(100,125),.09),1.,.1)),(.002,bate(U(3,4),M,.4,.12)),(U(.06,.09),bate(3.5,M,U(.06,.12),.1))),('pk',2600,-4,.8),('lp',5400))
@ef('iman',-20.5,6,.12,1.15)
def _(i):M=aco(U(625,760),.12);a=U(.022,.032);return filt(soma((0,bate(U(1.6,2.1),M,.7,.15)),(0,bate(4,[(U(200,240),.07,1)],.42)),(a,bate(1.8,M,U(.18,.3))),(a*1.6,bate(1.8,M,.07))),*MACIO)
@ef('interruptor',-20,7,.12,1.2)
def _(i):a=U(.045,.06);g=filt(fonte('interruptor_%d.flac'%(i%5)),('hp',300),('lp',2600));return filt(soma((0,bate(U(1.1,1.5),presilha(U(450,525),.04),.9)),(0,bate(4,[(U(220,255),.06,1)],.35)),(.001,g/abs(g).max()*.16),(a,bate(1.6,presilha(U(370,425),.035),U(.35,.5)))),*MACIO)
@ef('despeja',-22,3,.17,1.2)
def _(i):# lamina de agua virada da lancheira na cuba: chega de uma vez, vai ficando grave, sobra em pingos
    n=U(.78,.90);k=N(n);u=np.arange(k)/k;t=u*n;e=(1-np.exp(-(t/.020)**1.5))*np.exp(-(t/(n*U(.36,.44)))**1.7);f=fonte('enxague.ogg')
    x=chuva(n,430,360,3200,.5,.6,lambda u:np.interp(u,np.arange(k)/k,e))[:k];s=ganho(estende(f[N(.1):N(2.4)],k,.22))*e+ganho(x)*.55+ganho(filt(rosa(k,1.4),('hp',140),('lp',700)))*e*.5
    y=varre(s,(t/n)**.6,lambda q:[('hp',210-90*q),('lp',5200*.13**q),('pk',820*.42**q,5,1.1)]);y=ressoa(np.concatenate([y,np.zeros(N(.4))]),aco(U(250,295),.22),.28)
    P=[(0,y),(U(.012,.02),bate(U(16,20),carne(U(95,115),.13),y.std()*3.2,.08)),(0,bate(5,caixa(325,.06),y.std()*.9))];q=n*.78
    for j in range(3+i%2):v=y.std()*U(1.,2.1)*.86**j;P+=[(q,bolha(U(560,1080),.35,.75)*v),(q,bate(1.8,aco(335,.16),v*.10))];q+=U(.07,.13)
    return soma(*P)
@ef('ralo',-24.5,2,.15,0.58)
def _(i):# redemoinho do ralo: puxa, solta glugs cada vez mais juntos e termina em ar
    P=[];q=.18;d=U(.44,.48)+.03*(1-i);k=4+i
    for j in range(k):
        L=U(.115,.145)*.95**j;u=T(L)/L;f=U(148,185)*1.09**j;p=2*np.pi*np.cumsum(f*(1+U(.5,.8)*u**1.5))/SR;v=U(.75,1)*(.94**j)
        P.append((q,(np.sin(p)+.22*np.sin(2*p+.5))*np.sin(np.pi*u**.5)**1.4*np.exp(-1.1*u)*v))
        for _ in range(int(U(3,6))):P.append((q+U(0,L*.8),bolha(U(330,820),U(.2,.45))*U(.04,.12)*v))
        s=min(d*.8,.24);w=np.linspace(0,1,N(s));P.append((max(0,q-s*.85),varre(filt(rosa(N(s),1.),('hp',180)),w,lambda z:[('bp',250*1.9**z,1.6)],8)*np.sin(np.pi*w**1.6)**1.5*.16*v));q+=d;d*=U(.68,.80)
    s=.36;w=np.linspace(0,1,N(s));P.append((q-d*.6,varre(filt(rosa(N(s),.8),('hp',250)),w,lambda z:[('bp',430*1.8**z,1.3)],10)*np.sin(np.pi*w**.55)**1.6*.13))
    return filt(soma(*P),('lp',5100))
# ---------------------------------------------------------------- a casa: tudo vem de outro comodo
def longe(x,q=.4,lp=850):return sala(filt(x,('lp',lp),('lp',lp*1.6)),q,CASA)
@ef('passos',-29,2,0,0.48)
def _(i):# corridinha leve no assoalho, chegando ou indo
    P=[];t=.0;k=5
    for j in range(k):
        v=(.45+.55*j/k if i==0 else 1-.6*j/k)*U(.85,1.1);f=U(88,104)*(1.08 if j%2 else 1);P+=[(t,bate(U(8,11),balcao(f*1.35,.075),v,.15)),(t+U(.03,.042),bate(6,balcao(f*2.,.05),v*.4,.2))]
        if j%3==1:P.append((t+.02,desliza(.05,lambda u:.009,2.5,balcao(420,.05),lambda u:.5,.4,v*.10)))
        t+=U(.185,.21)
    return longe(soma(*P),.24,1000)
@ef('porta',-26,2,0,0.67)
def _(i):
    M=balcao(U(82,92),.2);tr=lambda v:soma((0,bate(2.2,presilha(330,.05),v)),(U(.03,.045),bate(2.6,presilha(280,.05),v*.7)))
    ar=filt(rosa(N(.5),1.6),('lp',380))*np.sin(np.pi*np.arange(N(.5))/N(.5))**2
    if i==0:return longe(soma((0,tr(.4)),(.14,ar*.10),(.2,desliza(.26,lambda u:.022-.006*u,3,balcao(300,.07),lambda u:.5+.4*u,.3,.16))),.5,1100)
    return longe(soma((0,ar*.12),(.42,bate(14,M,1.,.1)),(.43,tr(.28)),(.5,bate(12,M,.15))),.5,950)
@ef('sino',-28,1,0,0.85)
def _(i):# sino de mao da escola, longe: tres toques macios
    f=622.;S=[(.5,3.,.22),(1,2.3,1),(1.19,1.7,.32),(1.5,1.4,.22),(2.0,1.5,.5),(2.51,.9,.14),(3.01,.7,.12),(4.17,.4,.05)];P=[]
    for t,v in((0,.8),(.62,1),(1.26,.7)):P.append((t,bate(1.5,[(f*r*U(.9995,1.0005),d,g) for r,d,g in S]+[(f*r*1.0025,d,g*.5) for r,d,g in S[:5]],v,.04,3.4)))
    return sala(filt(soma(*P),('hp',220),('lp',2100),('lp',3200)),.7,CASA)
# ---------------------------------------------------------------- lacos: tudo circular, entao a emenda nao existe
@la('torneira')
def _():# fio macio numa cuba de aco: gravacao real por baixo, bolhas na frente, corpo da cuba
    n=N(10);b=filt(estende(fonte('torneira.ogg')[N(.3):N(2.3)],n,.8),('hp',190),('hs',2600,-4),('lp',5200),circ=True);a=np.clip(1+.12*suave(n,3),.6,1.4)
    x=np.zeros(n);bolhas(x,170,380,2600,.5,.8,a);y=ganho(b)*1.+ganho(x)*.45+ganho(filt(rosa(n,1.4),('hp',150),('lp',420),circ=True))*.22*a
    y=ressoa(y,aco(250,.12),.22);ogg('torneira',filt(y,('hs',1500,-2.5),('lp',8000),circ=True),-34,nit=1.25,gira=True)
@la('agua_cuba')
def _():# poca escorrendo pelo ralo, com gorgolejos espacados
    n=N(12);x=np.zeros(n);bolhas(x,75,330,1900,.5,.9);g=np.zeros(n);k=9
    for j in range(k):
        t=(j+U(.1,.8))/k*n;f=U(170,260);m=int(U(5,11))
        for q in range(m):poe(g,t+N(q*U(.045,.07)),bolha(f*(1+.05*q)*U(.93,1.07),U(.3,.6),.8)*np.sin(np.pi*(q+.7)/(m+.4))*U(.6,1))
    b=ganho(filt(estende(fonte('enxague.ogg'),n,.9),('hp',200),('hs',1500,-5),('lp',2800),circ=True))
    y=ganho(x)*.8+ganho(g)*.75+b*.8;y=ressoa(y,aco(215,.2),.35);ogg('agua_cuba',filt(y,('lp',4200),circ=True),-34,nit=1,gira=True)
@la('enxague')
def _():# agua correndo no plastico, em ondas, com pingos
    n=N(9.6);a=np.clip(1+.32*suave(n,1.4),.35,1.8);b=ganho(filt(estende(fonte('enxague.ogg')[N(.1):N(2.4)],n,.6),('hp',240),('hs',2600,-4),('lp',5200),circ=True))
    x=np.zeros(n);bolhas(x,200,430,2900,.5,.75,a);p=np.zeros(n)
    for j in range(16):poe(p,(j+rg.random())/16*n,bolha(U(520,980),.4,.7)*U(.4,1))
    y=(b*1.+ganho(filt(rosa(n,1.4),('hp',180),('lp',600),circ=True))*.2)*a+ganho(x)*.5+ganho(p)*.4;y=ressoa(y,potinho(300,.06),.25);ogg('enxague',filt(y,('hs',1300,-3.5),('lp',8000),circ=True),-30.5,nit=1.38,gira=True)
@la('iogurte')
def _():# grosso e lento: massa que cai em bolotas, ar que escapa
    n=N(10.4);k=27;x=np.zeros(n);e=np.zeros(n)
    for j in range(k):
        t=(j+U(.1,.8))/k*n;v=U(.5,.9);f=U(150,250)
        poe(x,t,bate(U(12,17),carne(U(95,125),.10),v*.55,.10));d=U(.09,.15);u=T(d)/d
        poe(x,t+N(U(.02,.05)),np.sin(2*np.pi*np.cumsum(f*(1+U(.5,1.)*u**1.4))/SR)*np.sin(np.pi*u**.45)**1.3*np.exp(-u*1.6)*v*.55)
        for _ in range(int(U(2,6))):poe(x,t+N(U(0,.07)),bolha(U(380,1050),U(.2,.5))*U(.08,.24)*v)
        poe(e,t,v*env(.5,.05,.16))
    c=filt(estende(lento(fonte('coco.ogg')[N(.5):N(4.2)],2.3),n,1.1),('hp',130),('lp',750),('lp',1300),circ=True);m=filt(rosa(n,1.3),('hp',80),('lp',330),circ=True)
    y=x+(ganho(c)*.085+ganho(m)*.03)*(.5+e)*np.clip(1+.25*suave(n,5),.4,1.8);v=np.sqrt(media(np.tile(y*y,3),N(.09))[n:2*n]);y=y/(v/v.mean()+.12)**.5;ogg('iogurte',filt(y,('hp',85),('ls',190,-4),('lp',2400),circ=True),-29.5,nit=.74,gira=True)
FUNDO=4.2;CAUDA=2.4# coco: 4.2 s enchendo (0..1) + cauda "cheia" que gira em laco. som.gd usa os mesmos numeros
@la('coco')
def _():# fio fino numa garrafa de vidro: a coluna de ar encurta e a nota sobe
    n=N(FUNDO+CAUDA+.4);b=ganho(filt(estende(fonte('coco.ogg')[N(.5):N(4.2)],n,.5),('hp',260),('lp',5000),circ=True));x=np.zeros(n);bolhas(x,130,560,3600,.5,.6)
    s=b*.55+ganho(x)*1.+ganho(filt(rosa(n,1.),('hp',250),('lp',1900),circ=True))*.16;AR_=lambda q:343/(4*(.184-.126*q))
    y=varre(s,np.arange(n)/SR/FUNDO,lambda q:[('hp',210+130*q),('pk',AR_(q),14,4.),('pk',AR_(q)*2.95,3,4),('lp',8000)],26);v=np.sqrt(media(y*y,N(.5)));y=y/(v+1e-6)
    g=np.zeros(n)
    for j in range(7):poe(g,N(.25+j*.55+U(-.1,.1)),bolha(AR_(min(1,(.25+j*.55)/FUNDO))*.55,.35,.8)*U(.5,1))
    y+=ganho(g)*.35;k=N(.4);o=N(FUNDO);y=y[:N(FUNDO+CAUDA)].copy();w=np.linspace(0,1,k);y[-k:]=y[-k:]*np.cos(w*np.pi/2)+y[o-k:o]*np.sin(w*np.pi/2);a=N(.05);y[:a]*=np.linspace(0,1,a)**2;ogg('coco',y,-29.5,nit=1.2)
@la('encher')
def _():# agua num potinho que enche. O jogo sobe o tom de .85 a 1.25: trama densa e regular, sem gota que marque a volta, e folga no pico
    n=N(3.2);b=ganho(filt(estende(fonte('coco.ogg')[N(.5):N(4.2)],n,.32),('hp',260),circ=True));x=np.zeros(n);bolhas(x,210,430,3000,.5,.8,None,(.05,.25),4.,True)
    y=filt(b*.6+ganho(x),('hp',230),('pk',720,9,2.6),('pk',2050,3,3),('hs',2600,-2),('lp',8000),circ=True);v=np.sqrt(media(np.tile(y*y,3),N(.35))[n:2*n]);ogg('encher',y/v,-31,pico=.32,nit=1.15,gira=True)
@la('esfrega')
def _():# esponja com espuma no plastico: atrito macio, corpo da caixa, bolhinhas estourando
    n=N(8);b=ganho(filt(estende(fonte('esfrega.ogg'),n,.5),('hp',300),('hs',1800,-4),('lp',3600),circ=True));a=1+.28*np.sin(2*np.pi*36*np.arange(n)/n+.8*suave(n,1))
    x=np.zeros(n);bolhas(x,170,750,2800,.4,.6);r=ganho(filt(rosa(n,1.1),('hp',330),('lp',1300),circ=True))*np.clip(1+.4*suave(n,28),.2,2)
    y=(b*.6+r*.65)*a+ganho(x)*.5;y=ressoa(y,caixa(330,.04),.25);ogg('esfrega',filt(y,('hp',220),('hs',2600,-3),('lp',4800),circ=True),-31,nit=1.3,gira=True)
# enxugar: dois lacos do mesmo gesto. O jogo mistura os dois conforme o pano encharca e segue a mao com volume e tom
@la('pano_seco')
def _():# algodao correndo no plastico: trama fina, fio que prende e solta, a caixa oca respondendo por baixo
    n=N(7);t=ganho(filt(rosa(n,.9),('hp',250),('lp',2500),circ=True))*np.clip(1+.40*suave(n,34),.15,2.2);x=np.zeros(n);M=[chapa(U(420,980),.012,6,.9,.5) for _ in range(14)]
    for _ in range(int(230*n/SR)):poe(x,rg.integers(n),bate(U(.9,2.4),M[rg.integers(14)],min((1-rg.random())**(-1/2.4),4)/3,.7,.04))
    y=t+ganho(x)*.55+ganho(filt(rosa(n,.4),('hp',1800),('lp',5000),circ=True))*.08;y=ressoa(y,caixa(310,.05),.35)*np.clip(1+.12*suave(n,5),.6,1.4)
    ogg('pano_seco',filt(y,('hp',180),('pk',3200,-4,.7),('lp',6200),circ=True),-31,pico=.4,nit=1.28,gira=True)
@la('pano_umido')
def _():# o mesmo pano encharcado: mais pesado, mais grave, agua espremida entre as fibras
    n=N(7);t=ganho(filt(rosa(n,1.3),('hp',140),('lp',1250),circ=True))*np.clip(1+.36*suave(n,20),.2,2.1);x=np.zeros(n);bolhas(x,100,300,1500,.5,.9,None,(.05,.2),3.,am=2.2)
    y=ressoa(t+ganho(x)*.55,caixa(250,.06),.35)*np.clip(1+.12*suave(n,4),.6,1.4);ogg('pano_umido',filt(y,('hp',120),('lp',4200),circ=True),-31,pico=.4,nit=.92,gira=True)
@la('arrasto')
def _():# lancheira oca arrastada no balcao: toquinhos no veio da madeira, prende e solta macio, a caixa respondendo por dentro
    n=N(3.4);p=np.zeros(n);x=np.zeros(n);s=np.zeros(n);q=int(17*n/SR);k=int(230*n/SR);M=[caixa(U(270,360),.035) for _ in range(8)]+[balcao(U(200,280),.045) for _ in range(4)]
    for j in range(q):# cada soltada: um empurrao de atrito e um toque surdo da caixa
        i=(j+U(-.05,.85))/q*n;v=U(.55,1);poe(p,i,v*env(.16,U(.010,.018),U(.022,.040)));poe(s,i,bate(U(3.6,5.5),caixa(U(215,265),.06),v,.25))
    p=.42+.85*p
    for j in range(k):i=int((j+rg.random())/k*n)%n;poe(x,i,bate(U(1.,2.6),M[rg.integers(12)],U(.45,1)*p[i],.7,.05))
    b=ganho(filt(rosa(n,1.),('hp',230),('lp',1500),circ=True))*p;y=ganho(x)+ganho(s)*.42+ganho(b)*.55
    y=ressoa(y,[(252,.07,.8),(368,.065,.9),(545,.05,.6),(830,.03,.3)],.30);y=filt(y,('hp',150),('ls',260,-5),('pk',3000,-3,.8),('lp',6500),circ=True)
    v=np.sqrt(media(np.tile(y*y,3),N(.5))[n:2*n]);ogg('arrasto',y/v,-31,pico=.32,nit=1.12,gira=True)
@la('casca')
def _():# fibra umida soltando: rasguinhos curtos, nunca chiado
    n=N(7.5);x=np.zeros(n);M=[chapa(U(330,480),.020,7,.7,.4) for _ in range(12)]
    for _ in range(int(46*n/SR)):poe(x,rg.integers(n),bate(U(.9,2.2),M[rg.integers(12)],min((1-rg.random())**(-1/1.7),5)/3,.6,.05))
    c=fonte('cardboard_cut.wav');b=ganho(filt(estende(lento(c,2.3),n,.45),('hp',240),('hs',1500,-4),('lp',6000),circ=True));u=np.zeros(n);bolhas(u,14,420,1000,.5,.8)
    m=ganho(filt(rosa(n,1.2),('hp',220),('lp',1100),circ=True));ogg('casca',filt((ganho(x)*1.+b*.5+m*.3)*np.clip(1+.22*suave(n,7),.4,1.7)+ganho(u)*.18,('hp',180),('lp',7000),circ=True),-33,pico=.34,nit=1.25,gira=True)
@la('espalha')
def _():# as costas da colher espalhando geleia: atrito grosso e umido, bolhinhas que se fecham
    n=N(6);t=ganho(filt(rosa(n,1.35),('hp',150),('lp',1150),circ=True))*np.clip(1+.34*suave(n,15),.2,2.);x=np.zeros(n);bolhas(x,72,290,1250,.5,1.,None,(.08,.3),3.,am=2.8)
    y=ressoa(t*.8+ganho(x)*.75,carne(150,.05),.25)*np.clip(1+.14*suave(n,4),.6,1.4);ogg('espalha',filt(y,('hp',110),('lp',3400),circ=True),-31.5,pico=.4,nit=.86,gira=True)
@la('espreme')
def _():# meia laranja rodando nos gomos do espremedor: a polpa cede aos trancos, o suco escorre no vidro
    n=N(7);vira=np.clip(.62+.55*np.sin(2*np.pi*4.6*np.arange(n)/SR+1.3*suave(n,.8)),.12,1.3);t=ganho(filt(rosa(n,1.1),('hp',240),('lp',2100),circ=True))*np.clip(1+.38*suave(n,26),.2,2.1);x=np.zeros(n);bolhas(x,150,420,2100,.5,.9,vira,(.08,.3),3.,am=1.8);s=np.zeros(n)
    for _ in range(int(30*n/SR)):i=rg.integers(n);poe(s,i,bate(U(3.,6.),carne(U(210,330),.035),U(.3,1)*vira[i],.2))
    p=np.zeros(n)
    for j in range(15):poe(p,(j+rg.random())/15*n,bolha(U(560,980),.4,.8)*U(.4,1))
    y=t*vira*.62+ganho(x)*.75+ganho(s)*.40+ganho(p)*.28;y=ressoa(y,louca(640,.07),.16);ogg('espreme',filt(y,('hp',170),('pk',3200,-3,.8),('lp',5600),circ=True),-30.5,pico=.42,nit=1.12,gira=True)
@la('massinha')
def _():# bolinha de massa rodando entre as palmas: atrito macio e morno, em voltas, com o polvilho grudando de leve
    n=N(6.4);v=np.arange(n)/n*2*np.pi*15;gira=np.clip(.66+.42*np.sin(v+.5*suave(n,.8)),.14,1.2);t=ganho(filt(rosa(n,1.35),('hp',150),('lp',1200),circ=True))*np.clip(1+.26*suave(n,14),.3,1.9);x=np.zeros(n);bolhas(x,34,300,1000,.5,1.,gira,(.08,.3),3.,am=3.);g=np.zeros(n)
    for _ in range(int(20*n/SR)):i=rg.integers(n);poe(g,i,bate(U(6,10),carne(U(170,240),.035),U(.3,1)*gira[i],.12))
    y=ressoa(t*gira+ganho(x)*.42+ganho(g)*.30,carne(140,.05),.2);ogg('massinha',filt(y,('hp',110),('lp',3000),circ=True),-32,pico=.4,nit=.84,gira=True)
@la('forno')
def _():# forno ligado: a resistencia zumbe baixinho, o ar quente rola la dentro e a chapa estala quando dilata
    n=N(12);t=np.arange(n)/SR;h=sum(g*np.sin(2*np.pi*f*t+U(0,6)) for f,g in((60,.55),(120,1.),(180,.30),(240,.26),(360,.07)));ar=ganho(filt(rosa(n,1.6),('hp',70),('lp',420),circ=True))*np.clip(1+.30*suave(n,1.2),.4,1.8);e=np.zeros(n)
    for j in range(9):
        i=(j+U(.1,.9))/9*n;poe(e,i,bate(U(1.8,2.6),aco(U(520,820),.12),U(.25,1),.1));poe(e,i,bate(7,[(U(140,180),.08,1)],.4))
    y=ganho(h)*.55+ar*.75+ganho(e)*.10;ogg('forno',filt(y,('hp',55),('lp',2200),circ=True),-37.5,2.5,pico=.32,nit=.62,gira=True)
@la('tique')
def _():# a galinha contando os minutos: cinco batidas por segundo, uma mais aguda e uma mais grave, sempre no compasso
    k=20;n=N(4.);x=np.zeros(n)
    for j in range(k):
        i=j/k*n+N(U(0,.0016));f=690 if j%2 else 560;v=U(.85,1);poe(x,i,bate(1.3,presilha(f*U(.995,1.005),.020),v*.7,.14));poe(x,i,bate(3.2,potinho(320 if j%2 else 285,.045),v*.55,.1));poe(x,i+N(.026),bate(1.6,presilha(f*1.25,.012),v*.12))
    y=x+ganho(filt(rosa(n,1.2),('hp',160),('lp',900),circ=True))*x.std()*.05;ir=np.zeros(N(.4));q=COZ[:len(ir)];ir[:len(q)]=q;y=y+conv(y,ir,True)*.14;ogg('tique',filt(y,('pk',3200,-6,.7),('lp',5400),circ=True),-33.5,pico=.34,nit=1.22,gira=True)
@la('dedo_vidro')
def _():# a ponta do dedo no vidro embacado: atrito umido e fininho, com um "nhic" que quase nao chega a cantar
    n=N(6);t=ganho(filt(rosa(n,.95),('hp',420),('lp',2300),circ=True))*np.clip(1+.34*suave(n,22),.2,2.);x=np.zeros(n);bolhas(x,60,700,1900,.5,.8,None,(.05,.2),3.,am=1.6);c=np.zeros(n)
    for j in range(13):
        d=U(.10,.22);k=N(d);u=np.arange(k)/k;f=U(700,980)*(1+U(-.10,.16)*u+.02*np.sin(2*np.pi*U(16,24)*u*d));p=2*np.pi*np.cumsum(f)/SR;poe(c,(j+U(.1,.8))/13*n,(np.sin(p)+.25*np.sin(2*p+.4))*np.sin(np.pi*u)**1.4*U(.3,1))
    y=t*.9+ganho(x)*.30+ganho(c)*.26;y=ressoa(y,[(410,.09,1),(655,.08,.7),(1130,.05,.4)],.22);ogg('dedo_vidro',filt(y,('hp',260),('pk',3300,-4,.7),('lp',4600),circ=True),-34,pico=.36,nit=1.24,gira=True)
@la('mel')
def _():# um fio grosso caindo sobre ele mesmo: quase silencio, com dobras lentas que se fecham
    n=N(7);t=ganho(filt(rosa(n,1.6),('hp',95),('lp',560),circ=True))*np.clip(1+.30*suave(n,5),.3,1.9);x=np.zeros(n);bolhas(x,11,190,520,.5,1.,None,(.3,.7),3.,am=3.4);d=np.zeros(n)
    for j in range(26):i=(j+rg.random())/26*n;poe(d,i,bate(U(13,19),carne(U(135,190),.05),U(.3,1),.04))
    y=ressoa(t*.62+ganho(x)*.62+ganho(d)*.55,carne(150,.05),.2);ogg('mel',filt(y,('hp',85),('lp',1900),circ=True),-34.5,pico=.36,nit=.62,gira=True)
@la('palma')
def _():# a palma correndo na aveia: flocos que rolam, dobram e assentam
    n=N(6.6);t=ganho(filt(rosa(n,1.25),('hp',170),('lp',1500),circ=True))*np.clip(1+.32*suave(n,16),.25,2.);g=np.zeros(n)
    for _ in range(int(85*n/SR)):poe(g,rg.integers(n),grao(U(.8,2.3),np.exp(U(np.log(480),np.log(2100))),1.2)*min((1-rg.random())**(-1/1.8),4)/4)
    b=np.zeros(n)
    for _ in range(int(16*n/SR)):poe(b,rg.integers(n),bate(U(6,10),carne(U(170,240),.035),U(.3,1),.14))
    y=ressoa(t*.70+ganho(g)*.62+ganho(b)*.34,carne(150,.05),.2)*np.clip(1+.14*suave(n,3),.6,1.4);ogg('palma',filt(y,('hp',120),('lp',4200),circ=True),-32,pico=.4,nit=.98,gira=True)
@la('descascador')
def _():# a lamina tirando uma fita: fibra fresca que abre sem parar, com o metal cantando bem baixinho
    n=N(6.8);t=ganho(filt(rosa(n,.95),('hp',340),('lp',2700),circ=True))*np.clip(1+.34*suave(n,30),.25,2.);x=np.zeros(n);M=[chapa(U(420,640),.018,6,.8,.4) for _ in range(10)]
    for _ in range(int(92*n/SR)):poe(x,rg.integers(n),bate(U(1.1,2.3),M[rg.integers(10)],min((1-rg.random())**(-1/1.8),4)/3,.5,.04))
    s=np.zeros(n);bolhas(s,42,520,1500,.5,.9,None,(.08,.3),3.,am=2.2)
    y=t*.72+ganho(x)*.62+ganho(s)*.26;y=ressoa(y,aco(980,.05),.13)*np.clip(1+.16*suave(n,5),.6,1.5);ogg('descascador',filt(y,('hp',220),('pk',3300,-4,.8),('lp',5600),circ=True),-31.5,pico=.4,nit=1.30,gira=True)
@la('peneira')
def _():# a colher em circulos na tela de arame: os fios passam um a um, a polpa espreme e o suco pinga embaixo
    n=N(7);v=2*np.pi*11*np.arange(n)/n;gira=np.clip(.70+.34*np.sin(v+.5*suave(n,.7)),.2,1.2);x=np.zeros(n);M=[chapa(U(560,860),.020,6,.9,.5) for _ in range(10)];i=0.
    while i<n:poe(x,i,bate(U(1.5,2.5),M[rg.integers(10)],U(.3,1)*gira[int(i)%n],.35,.05));i+=SR/U(80,135)
    t=ganho(filt(rosa(n,1.2),('hp',210),('lp',1700),circ=True))*np.clip(1+.3*suave(n,18),.3,1.9)*gira;s=np.zeros(n);bolhas(s,95,330,1500,.5,1.,gira,(.08,.3),3.,am=2.2);p=np.zeros(n)
    for j in range(17):poe(p,(j+rg.random())/17*n,bolha(U(520,900),.4,.9)*U(.35,1))
    y=t*.52+ganho(x)*.56+ganho(s)*.56+ganho(p)*.22;ogg('peneira',filt(ressoa(y,louca(560,.06),.14),('hp',170),('pk',3300,-4,.8),('lp',5200),circ=True),-31.5,pico=.42,nit=1.14,gira=True)
@la('vento')
def _():# manha de frio pela fresta: rajadas largas, um assobio grave e folhas secas correndo na calcada
    n=N(22);A=[];raj=np.clip(1+.55*suave(n,.22),.25,2.1);u=np.clip(.45+.22*suave(n,.30),0,1);s=varre(rosa(n,.8),u,lambda q:[('bp',330*1.9**q,9.)],12);s=ganho(s)*np.clip(raj-.8,0,2)**1.3
    for c in(0,1):
        b=ganho(filt(rosa(n,1.7),('hp',70),('lp',520),circ=True))*raj*np.clip(1+.18*suave(n,1.1),.5,1.6);m=ganho(filt(rosa(n,1.1),('hp',400),('lp',1500),circ=True))*raj**1.6;f=np.zeros(n)
        for _ in range(7):
            i=rg.integers(n);v=U(.3,1)*np.sqrt(raj[i])
            for q in range(int(U(5,12))):poe(f,i+N(q*U(.05,.09)),grao(U(1.2,3.),U(900,2200))*v*U(.4,1))
        A.append(b+m*.16+s*(.16+.05*c)+ganho(f)*.05)
    ogg('vento',np.array([filt(c,('hp',65),('lp',2600),circ=True) for c in A]),-39.5,2.5,gira=True)
def assobio(P,d,v=1.,h=.10):# passarinho: contorno de frequencia por pontos (kHz)
    n=N(d);u=np.linspace(0,1,n);f=np.interp(u,np.linspace(0,1,len(P)),P)*1000;f=np.convolve(np.pad(f,200,'edge'),sino_(401)/sino_(401).sum(),'valid')[:n];p=2*np.pi*np.cumsum(f)/SR;return (np.sin(p)+h*np.sin(2*p))*np.sin(np.pi*u**.6)**.9*v
def espalha(x,ir,q):return np.array([c*.8+conv(c,ir[i],True)*q for i,c in enumerate(x)])
AR=[_ir(1.3,3000,300,21),_ir(1.3,3000,300,22)]
@la('amb_passaros')
def _():# 30 s: gravacao real bem baixa + bem-te-vi, sabia e pardais ao longe
    n=N(30);s=filt(fonte('amb_passaros.ogg'),('hp',2300),('hp',1900),('lp',6000));X=[estende(s,n,1.9,False) for _ in(0,1)];br=[ganho(filt(rosa(n,1.5),('hp',130),('lp',520),circ=True))*np.clip(1+.45*suave(n,.25),.25,2) for _ in(0,1)];A=np.zeros((2,n))
    def canta(t,pan,y):
        for c,g in((0,np.cos((pan+1)*np.pi/4)),(1,np.sin((pan+1)*np.pi/4))):poe(A[c],N(t),y*g)
    for t,pan,v in((3.2,-.5,.8),(5.0,-.5,.65),(17.4,.6,.5),(26.1,-.3,.55)):
        for o,P,d in((0,(2.0,2.35,2.1),.13),(.17,(2.3,2.6,2.45),.11),(.31,(2.5,3.05,2.75,2.2),.30)):canta(t+o,pan,assobio(P,d,v))
    for t,pan,v in((8.6,.4,.5),(13.2,.15,.6),(21.3,-.6,.45)):
        o=0
        for _ in range(int(U(5,8))):f=U(1.7,2.5);d=U(.12,.24);canta(t+o,pan,assobio((f,f*U(1.02,1.18),f*U(.85,1.05)),d,v*U(.6,1),.05));o+=d+U(.05,.14)
    for _ in range(9):
        t=U(0,30);pan=U(-.9,.9);v=U(.08,.2)
        for q in range(int(U(2,6))):f=U(2.9,3.6);canta(t+q*U(.13,.2),pan,assobio((f,f*1.12,f*.86),.07,v))
    A=np.array([filt(c,('lp',3300),circ=True) for c in A]);ogg('amb_passaros',espalha(np.array([X[i]*.012+br[i]*.022+A[i]*.5 for i in(0,1)]),AR,.8),-40,2.5,gira=True)
def ondas(n,P):# cada onda: chega, quebra e puxa a areia
    e=np.zeros(n);f=np.zeros(n);t=T(9)
    for o,v in P:poe(e,N(o),v*(t/3.2)**2*np.exp(2-2*t/3.2));poe(f,N(o+.9),v*(t/3.6)**3*np.exp(3-3*t/3.6))
    return e,f
def mar(n,P,br=1.):
    s=fonte('amb_mar.ogg');R=[]
    for _ in(0,1):e,f=ondas(n,P);R.append(ganho(filt(rosa(n,1.6),('hp',55),('lp',330),circ=True))*(.25+e)*.9+ganho(filt(rosa(n,1.1),('hp',250),('lp',900),circ=True))*(.06+f)*.45*br+ganho(filt(estende(s,n,1.7),('hp',120),('lp',900),circ=True))*(.1+f)*.3*br)
    return np.array(R)
@la('amb_mar')
def _():ogg('amb_mar',mar(N(27),((0,.8),(8.4,1.),(18.2,.9))),-39.5,2,gira=True)
@la('amb_geladeira')
def _():
    n=N(10);t=np.arange(n)/SR;h=sum(g*np.sin(2*np.pi*f*t+U(0,6)) for f,g in((60,.7),(120,1.),(120.3,.35),(180,.35),(240,.22),(300,.08)));x=ganho(h)*(1+.08*np.sin(2*np.pi*.2*t))+ganho(filt(rosa(n,1.5),('hp',90),('lp',380),circ=True))*.45;ogg('amb_geladeira',filt(x,('hp',55),('lp',700),circ=True),-42,gira=True)
@la('chuva')
def _():# chuva mansa de dentro de casa: chiado macio ao longe, telhado, pingos no vidro e uma calha que goteja
    n=N(18);onda=np.clip(1+.15*suave(n,.45),.62,1.4);tel=[balcao(U(210,330),.05) for _ in range(8)];vid=[chapa(U(900,1500),.020,5,.9,.7) for _ in range(8)];A=[]
    for c in(0,1):
        longe=ganho(filt(rosa(n,1.15),('hp',300),('lp',3600),('pk',900,2,.6),circ=True));t=np.zeros(n);v=np.zeros(n)
        for _ in range(int(60*n/SR)):poe(t,rg.integers(n),bate(U(3,6),tel[rg.integers(8)],U(.2,1),.3,.07))
        for _ in range(int(26*n/SR)):poe(v,rg.integers(n),bate(U(1.2,2.2),vid[rg.integers(8)],min((1-rg.random())**(-1/2),4)/4,.4,.04))
        A.append((longe*1.+ganho(t)*.42)*onda+ganho(v)*.20)
    b=np.zeros(n);bolhas(b,34,520,1900,.5,.7);g=np.zeros(n);t=.4
    while t<17.4:
        poe(g,N(t),bolha(U(640,900),.35,.8)*U(.5,1));t+=U(.55,1.5)
    A=np.array([filt(c+ganho(b)*.20+ganho(g)*(.07+.05*k),('lp',5600),circ=True) for k,c in enumerate(A)]);ogg('chuva',A,-36,3,nit=1.2,gira=True)
@la('ventilador')
def _():# ventilador de mesa: ar macio que pulsa com as pas, motor quase calado e a grade zumbindo de leve
    n=N(12);t=np.arange(n)/SR;pas=1+.16*np.sin(2*np.pi*9*t+.5*suave(n,.5))+.07*np.sin(2*np.pi*2.25*t);A=[]
    for c in(0,1):A.append(ganho(filt(rosa(n,1.4),('hp',95),('lp',620),circ=True))*pas+ganho(filt(rosa(n,1.),('hp',500),('lp',1900),circ=True))*.16*pas*np.clip(1+.2*suave(n,.7),.5,1.5))
    m=sum(g*np.sin(2*np.pi*f*t+U(0,6)) for f,g in((120,.8),(180,.28),(240,.30),(360,.10)));A=np.array([c+ganho(m)*.26 for c in A]);ogg('ventilador',np.array([filt(c,('hp',70),('lp',2400),circ=True) for c in A]),-39.5,2.5,gira=True)
@la('cigarra')
def _():# cigarras longe, em ondas que sobem e descem: vibrato rapido em faixa estreita, com a rua no meio do caminho
    n=N(26);t=np.arange(n)/SR;A=np.zeros((2,n))
    for f,am,pan,ini,dur,v in((2850,118,-.7,.5,9.,1.),(3080,131,.6,6.5,10.5,.8),(2700,104,.1,13.,8.,.7),(3220,140,-.2,17.5,8.5,.75),(2950,122,.8,20.5,9.,.6)):
        k=N(dur);u=np.arange(k)/k;e=np.sin(np.pi*u**.75)**1.6;g=np.random.default_rng(int(f));fm=np.cumsum(f*(1+.010*suave(k,3,g)+.012*np.sin(np.pi*u)))/SR;pul=np.maximum(0,np.sin(2*np.pi*am*np.arange(k)/SR))**1.5;r=filt(rosa(k,0,g),('bp',f,5.));y=(np.sin(2*np.pi*fm)*.42+r/r.std()*.42)*(.30+.70*pul)*e*(1+.18*np.sin(2*np.pi*U(5,7)*np.arange(k)/SR))*v
        for c in(0,1):poe(A[c],N(ini),y*np.sqrt(.5+(-.5 if c==0 else .5)*pan))
    ar=np.array([ganho(filt(rosa(n,1.5),('hp',130),('lp',560),circ=True))*np.clip(1+.3*suave(n,.25),.4,1.8) for _ in(0,1)]);A=np.array([filt(c,('lp',2300),('lp',3000),circ=True) for c in A]);A=espalha(A,AR,1.3);ogg('cigarra',A/A.std()+ar*.55,-41.5,2.5,gira=True)
@la('abelhas')
def _():# abelhinhas mansas numa caixa de madeira, longe: cada uma chega, para no ar e vai embora; por baixo, o zumbido da casa cheia
    n=N(24);A=np.zeros((2,n));t=np.arange(n)/SR
    def treme(k,f,g):# o mesmo que suave(), feito no espectro: aqui a curva e rapida e o trecho e longo
        q=max(2,int(f*k/SR));S=np.zeros(k//2+1,complex);S[1:q+1]=g.normal(size=q)*np.exp(2j*np.pi*g.random(q));x=np.fft.irfft(S,k);return x/x.std()
    def zum(k,f,g):# asa: a fundamental e poucos harmonicos, com a altura tremendo
        p=2*np.pi*np.cumsum(f)/SR;m=np.clip(1+.16*treme(k,19,g)+.10*treme(k,47,g),.4,1.6);return sum(np.sin(h*p+g.uniform(0,6))/h**1.25 for h in range(1,7))*m
    for j,(f,pan,ini,dur,v) in enumerate(((232,-.7,.4,5.4,1.),(268,.6,3.6,4.6,.8),(214,.1,7.2,6.2,.9),(291,-.4,10.8,3.8,.6),(246,.8,13.4,5.8,1.),(224,-.8,17.0,5.0,.85),(276,.3,20.2,4.2,.6))):
        k=N(dur);u=np.arange(k)/k;g=np.random.default_rng(900+j);e=np.sin(np.pi*u**.8)**1.7;y=zum(k,f*(1+.035*np.cos(np.pi*u)+.012*suave(k,2.2,g)+.004*suave(k,9,g)),g)*e*v;q=pan+(.9 if j%2 else -.9)*(u-.5)
        for c in(0,1):poe(A[c],N(ini),y*np.sqrt(np.clip(.5+(-.5 if c==0 else .5)*q,.05,.95)))
    A=np.array([ganho(filt(c,('hp',160),('lp',1500),('lp',2400),circ=True)) for c in A])
    casa=np.array([ganho(sum(zum(n,np.round(f*24)/24*np.ones(n),np.random.default_rng(int(f)+c)) for f in(196.,203.,211.,219.,228.))) for c in(0,1)]);casa=np.array([ganho(filt(c,('hp',150),('lp',620),circ=True))*np.clip(1+.22*suave(n,.5),.5,1.5) for c in casa])
    ar=np.array([ganho(filt(rosa(n,1.5),('hp',120),('lp',620),circ=True))*np.clip(1+.3*suave(n,.3),.4,1.8) for _ in(0,1)])
    ogg('abelhas',espalha(A*.85+casa*.34,AR,.9)+ar*.42,-42,2.5,gira=True)
@la('mexe')
def _():# a concha em voltas no quentao: o caldo gira atras dela, bolhas pequenas, e a cada volta o aco roca o esmalte
    n=N(7.2);vv=9;v=2*np.pi*vv*np.arange(n)/n;gira=np.clip(.70+.36*np.sin(v+.45*suave(n,.7)),.18,1.25);t=ganho(filt(rosa(n,1.5),('hp',150),('lp',1050),circ=True))*np.clip(1+.24*suave(n,12),.4,1.8)*gira;x=np.zeros(n);bolhas(x,58,300,1500,.5,1.05,gira,(.08,.35),3.6,am=1.7);x=teto(ganho(x),4.2);r=np.zeros(n)
    for j in range(vv):
        i=(j+.62+U(-.06,.06))/vv*n;poe(r,i,desliza(U(.12,.20),lambda u:U(.010,.016),2.2,[aco(U(470,560),.09) for _ in range(6)],lambda u:.25+.75*np.sin(np.pi*u),.5));poe(r,i,bate(2.8,louca(U(520,620),.13),U(.3,.7),.1))
    y=t*.80+ganho(x)*.62+ganho(r)*.10;ogg('mexe',filt(ressoa(y,louca(430,.07),.16),('hp',130),('pk',3200,-4,.8),('lp',4600),circ=True),-32,pico=.4,nit=.96,gira=True)
@la('milho')
def _():# graos soltos correndo no fundo da panela seca: cada um rola, quica e bate na parede
    n=N(6.4);gira=np.clip(.72+.40*np.sin(2*np.pi*13*np.arange(n)/n+.7*suave(n,1.1)),.15,1.3);x=np.zeros(n);p=np.zeros(n);M=[aco(U(330,470),.055) for _ in range(9)]+[chapa(U(620,940),.022,6,.9,.6) for _ in range(9)]
    for _ in range(int(150*n/SR)):i=rg.integers(n);poe(x,i,bate(U(1.1,2.),M[rg.integers(18)],min((1-rg.random())**(-1/2.4),4)/4*gira[i],.28,.06))
    for _ in range(int(16*n/SR)):i=rg.integers(n);poe(p,i,bate(U(1.8,2.6),aco(U(255,320),.14),U(.3,1)*gira[i],.14))
    r=ganho(filt(rosa(n,.9),('hp',420),('lp',2300),circ=True))*np.clip(1+.4*suave(n,30),.2,2.)*gira;y=ganho(x)+ganho(p)*.42+r*.20
    ogg('milho',filt(ressoa(y,aco(290,.09),.18),('hp',190),('pk',3400,-6,.7),('lp',6000),circ=True),-31.5,pico=.42,nit=1.34,gira=True)
@la('fogueira')
def _():# lenha acesa do outro lado da rua: o sopro baixo da chama e estalos espacados, uns secos, outros de seiva
    n=N(19);A=[];cha=np.clip(1+.30*suave(n,1.6)+.16*suave(n,7),.35,1.9)
    for c in(0,1):A.append(ganho(filt(rosa(n,1.7),('hp',90),('lp',520),circ=True))*cha*.85+ganho(filt(rosa(n,1.),('hp',500),('lp',1900),circ=True))*np.clip(1+.5*suave(n,9),.2,2.2)*.10)
    A=np.array(A);t=.3
    while t<18.6:
        pan=U(-.55,.55);k=1 if rg.random()<.62 else int(U(3,7));q=0.;v=min((1-rg.random())**(-1/1.8),4.5)/4.5
        for j in range(k):
            g=soma((0,bate(U(1.2,2.4),chapa(U(420,900),U(.018,.034),6,1.,.6),v*(.75**j),.35)),(0,farelo(.018,int(U(2,6)),(.5,1.5),900,2900,(1.,2.))*.25*v))
            for c in(0,1):poe(A[c],N(t+q),g*4.4*np.sqrt(.5+(-.5 if c==0 else .5)*pan))
            q+=U(.018,.07)
        t+=rg.exponential(.42)+.05
    ogg('fogueira',espalha(np.array([filt(c,('hp',85),('pk',3200,-4,.8),('lp',3600),circ=True) for c in A]),AR,.55),-37,2.5,pico=.42,gira=True)
@la('manivela')
def _():# batedor de ovos antigo: a roda grande, de 36 dentes, empurra os dois pinhoes, dente por dente. 1,25 volta por segundo: o jogo segue a mao com volume e tom
    n=N(4.8);vo=6;de=36;k=vo*de;x=np.zeros(n);g=np.zeros(n);D_=[U(.55,1) for _ in range(de)];P_=[U(.80,1.1) for _ in range(9)];M=[aco(U(560,820),.034) for _ in range(9)];Q=[presilha(U(1050,1350),.013) for _ in range(9)]
    for j in range(k):
        i=(j+U(-.035,.035))/k*n;v=D_[j%de]*P_[j%9]*(.82+.18*np.sin(2*np.pi*j/de));poe(x,i,bate(U(1.5,2.),M[j%9],v,.12));poe(x,i,bate(U(1.1,1.4),Q[j%9],v*.42,.14))
        if j%de==5:poe(g,i,bate(U(5,6),carne(U(205,235),.04),.9,.1))
    r=ganho(filt(rosa(n,1.2),('hp',190),('lp',1100),circ=True))*np.clip(1+.24*np.sin(2*np.pi*k*np.arange(n)/n),.2,2.)*(.85+.15*np.sin(2*np.pi*vo*np.arange(n)/n))
    y=ganho(x)+r*.16+ganho(g)*.16;y=ressoa(y,aco(430,.08),.16);ogg('manivela',filt(y,('hp',150),('pk',3200,-6,.7),('lp',5400),circ=True),-32,pico=.36,nit=1.14,gira=True)
@la('bate_vitamina')
def _():# as pas no leite grosso: "flub-flub", cinco voltas de pa por segundo, uma pa no vao da outra; o ar que elas afundam volta em bolhas, e a jarra de vidro responde em volta
    n=N(7.2);vo=9;a=2*np.pi*np.arange(n)/n;s=.30*suave(n,1.5);ps=vo*16*a+s;gi=vo*4*a+s;mao=np.clip(1+.26*np.sin(vo*a+.4),.5,1.5);pa=(.42+.58*(.5+.5*np.sin(gi))**1.3);pb=(.42+.58*(.5-.5*np.sin(gi))**1.3);x=np.zeros(n)
    A=ganho(filt(rosa(n,1.4),('hp',130),('lp',820),circ=True))*(.60+.40*np.cos(ps))*pa;B=ganho(filt(rosa(n,1.2),('hp',330),('lp',1600),circ=True))*(.60-.40*np.cos(ps))*pb;bolhas(x,150,240,1300,.5,1.,np.clip(mao*pa*1.4,.1,2.2),(.10,.40),3.2,am=2.1);x=teto(ganho(x),4.2)
    g=np.zeros(n);v=np.zeros(n)
    for j in range(vo*4):# um tranco por volta de pa, e de vez em quando um gole de ar
        i=(j+.25+U(-.05,.05))/(vo*4)*n;poe(g,i,bate(U(10,14),carne(U(128,165),.05),U(.55,1),.07))
        if rg.random()<.42:poe(g,i+N(.02),bolha(U(230,370),U(.4,.8),2.4)*U(.25,.55))
    for _ in range(6):poe(v,rg.integers(n),bate(U(1.8,2.4),louca(U(1250,1600),.09),U(.4,1),.08))
    y=(ganho(A)*.60+ganho(B)*.40)*mao+ganho(x)*.62+ganho(g)*.46*mao+ganho(v)*.045;y=ressoa(y,louca(610,.09),.20);ogg('bate_vitamina',filt(y,('hp',105),('pk',3200,-4,.8),('lp',4200),circ=True),-31.5,pico=.4,nit=.94,gira=True)
@la('ventania')
def _():# o dia de vento visto da cozinha: rajadas longas e mansas pela fresta, a cortina enchendo e murchando, uma folha ou outra na rua. Nada assobia: e para ficar baixo por muito tempo
    n=N(30);t=np.arange(n)/SR;raj=np.full(n,.30)
    for o,d,v in((0.,8.8,.62),(7.2,10.4,1.),(16.4,7.6,.55),(22.6,9.2,.82)):# cada rajada chega em tres segundos e demora a ir embora
        u=T(d)/d;poe(raj,N(o),v*np.sin(np.pi*u**.72)**2)
    raj*=np.clip(1+.10*suave(n,.8),.6,1.4);u=np.clip((raj-.25)/1.05,0,1);A=[]
    for c in(0,1):
        b=ganho(filt(rosa(n,1.75),('hp',62),('lp',430),circ=True))*raj*np.clip(1+.16*suave(n,1.3),.5,1.6);f=ganho(varre(rosa(n,1.15),u,lambda q:[('hp',260),('bp',430*1.75**q,.85)],10))*raj**1.5;m=ganho(filt(rosa(n,.9),('hp',900),('lp',2300),circ=True))*raj**2.1*np.clip(1+.30*suave(n,3.),.2,2.);A.append(b+f*.30+m*.050)
    A=np.array(A)
    for o,q in((3.1,2),(10.2,4),(12.9,3),(19.4,2),(25.6,3)):# a cortina: panos largos batendo o ar, sem pressa
        s=0.
        for j in range(q):
            g=soma((0,ruido(.40,150,1000,U(.11,.16),.060,1.35,1.4)),(U(.12,.15),ruido(.10,260,1500,.010,.022,1.2)*.40),(U(.12,.15),bate(18,carne(U(80,100),.09),.5,.05)))*U(.7,1)*.70**(j*.5)
            for c in(0,1):poe(A[c],N(o+s),g*raj[N(o+s)%n]*(5.4,4.2)[c])
            s+=U(.36,.58)
    for o,pan in((9.6,-.5),(12.2,.2),(24.9,.6),(26.6,.1)):# folha seca: tres passinhos na calcada e para
        s=0.
        for q in range(int(U(4,8))):
            g=soma((0,grao(U(1.6,3.4),U(900,1900))*U(.5,1)),(0,bate(U(1.6,2.4),chapa(U(640,900),.014,5,1.,.5),.30,.4)))*4.6*np.sqrt(raj[N(o)%n])
            for c in(0,1):poe(A[c],N(o+s),g*np.sqrt(.5+(-.5 if c==0 else .5)*pan))
            s+=U(.07,.13)
    ogg('ventania',np.array([filt(c,('hp',58),('lp',2300),circ=True) for c in A]),-39.5,2.5,gira=True)
@la('noite')
def _():# grilos longe, mar quase nada
    n=N(28);A=np.zeros((2,n))
    for f,per,pan,v,s in((3650,.83,-.6,1.,3),(3980,1.07,.5,.7,4),(3420,1.31,.1,.45,2)):
        t=U(0,.5)
        while t<27.6:
            if (t*.11+pan)%1<.8:
                for q in range(s):
                    k=N(.021);g=np.sin(2*np.pi*f*U(.998,1.002)*np.arange(k)/SR)*sino_(k)*v*U(.8,1)
                    for c in(0,1):poe(A[c],N(t+q*.036),g*np.sqrt(.5+(-.5 if c==0 else .5)*pan))
            t+=per*U(.9,1.12)
    A=np.array([filt(c,('lp',3000),circ=True) for c in A]);m=mar(n,((2,.7),(11.5,.9),(20.8,.8)),.5);ogg('noite',espalha(A*.35,AR,1.1)+m/m.std()*.16,-41,2,gira=True)
# ---------------------------------------------------------------- musica: a melodia do jogo (composicao propria) e seus instrumentos
hz=lambda m:440*2**((m-69)/12);MEL=[67,69,72,76,74,72,69,72]# sol la do mi re do la do
CX=[(98,.12,.7),(187,.10,1.),(262,.07,.6),(410,.05,.35),(590,.03,.2)]# caixa de madeira dos instrumentos
def parciais(n,L):t=T(n);return sum(a*np.sin(2*np.pi*f*t+U(0,.3))*np.exp(-6.91*t/d) for f,a,d in L if f<9000)
def liso(x,a):k=N(a);x[:k]*=.5-.5*np.cos(np.pi*np.arange(k)/k);b=len(x)//4;x[-b:]*=np.linspace(1,0,b)**2;return x
def kalimba(m,v,n=2.6):# lamina: fundamental limpa, sobretom inarmonico curto, polegar e caixa
    f=hz(m)*U(.9992,1.0008);t6=2.3*(330/f)**.45;x=parciais(n,[(f,1,t6),(f*1.0016,.22,t6*.8),(f*2.004,.10*v,t6*.4),(f*3.01,.035*v,t6*.25),(f*5.42,.17*v,.17),(f*8.1,.05*v,.06)])
    return soma((0,liso(x*v,.0022)),(0,bate(U(2.4,3.4),CX,.30*v,.2)))
def piano(m,v,n=5.2):# piano de feltro: duas cordas, martelo macio, agudos morrem antes
    f=hz(m);B=.00035*(f/262)**1.2;L=[];t6=5.5*(262/f)**.6
    for k in range(1,13):
        a=k**-.7*np.exp(-k*(.62-.22*v)*(f/330)**.35)*(.35+abs(np.sin(k*np.pi*.12)))*U(.85,1.15);g=f*k*np.sqrt(1+B*k*k);d=t6/(1+.38*(k-1));L+=[(g*.99975,a,d),(g*1.00028,a*.55,d*1.5)]
    return soma((0,liso(parciais(n,L)*v*1.05,.006)),(0,bate(U(7,9),[(72,.10,1),(140,.07,.6),(230,.04,.3)],.45*v,.12)))
def violao(m,v,n=2.6):# nailon: posicao do dedo, corpo e a polpa do dedo na corda
    f=hz(m);t6=2.6*(196/f)**.55;p=U(.17,.21);L=[(f*k*np.sqrt(1+.00006*k*k),np.sin(np.pi*k*p)/k**1.15*np.exp(-k*(.17-.07*v)),t6/(1+.10*(k-1)**1.35)) for k in range(1,18)]
    x=parciais(n,L)*1.9*v;x=x+conv(x,corpo([(104,.10,1),(209,.08,.8),(395,.05,.4)],.15),cauda=False)*.01;return soma((0,liso(x,.0028)),(0,ruido(.03,300,1900,.006,.008,1.2)*.16*v),(.004,bate(3,CX,.18*v,.2)))
def caixinha(m,v,n=3.4):# pente de aco pequenino, bem suave
    f=hz(m);t6=3.*(1000/f)**.35;return soma((0,liso(parciais(n,[(f,1,t6),(f*1.0012,.35,t6*.9),(f*2.003,.06*v,t6*.4),(f*2.76,.09*v,.5),(f*6.27,.08*v,.12)])*v*.8,.0018)),(0,bate(1.4,presilha(900,.02),.05*v)))
def baixo(m,v,n=2.6):f=hz(m);return liso(parciais(n,[(f,1,2.4),(f*2,.34,1.3),(f*3,.12,.7),(f*4,.05,.4)])*v,.012)
def toque(f,m,v):# todo instrumento sai no mesmo volume para a mesma forca, com os agudos um pouco mais leves
    s=f(m,v);return s*v*2**(-(m-60)/12*.2)*10**((-8-db(np.sqrt(media(K(s)**2,N(.05)).max())))/20)
INS={'k':(kalimba,-.18,1.),'p':(piano,.10,.95),'v':(violao,-.34,.85),'c':(caixinha,.36,.95),'b':(baixo,0,.8)}
SL=[_ir(1.9,4200,220,31,((11,.25),(19,.18),(31,.12))),_ir(1.9,4200,220,32,((13,.25),(23,.16),(29,.13)))]# sala da musica, estereo
def toca(P,bpm,dur,rit=(1e9,0),molhado=.30,brilho=5200):# P=[(tempo,nota,forca,instrumento)]; toque humano: quase no tempo, forca viva
    y=np.zeros((2,N(dur)));B=60/bpm
    for b,m,v,k in P:
        f,pan,g=INS[k];t=.02+B*(b+rit[1]*max(0,b-rit[0])**2)+abs(rg.normal(0,.009));s=toque(f,m,float(np.clip(v*rg.normal(1,.06),.05,1)))*g;pan=np.clip(pan+(m-67)*.008,-.6,.6);i=N(t);q=min(len(s),y.shape[1]-i)
        if q>0:
            for c,w in((0,np.cos((pan+1)*np.pi/4)),(1,np.sin((pan+1)*np.pi/4))):y[c,i:i+q]+=s[:q]*w
    y=np.array([filt(c,('hp',55),('ls',190,-5),('hs',3500,-3),('lp',brilho)) for c in y]);y=np.array([c+conv(filt(y[i]*.7+y[1-i]*.3,('hp',180)),SL[i],cauda=False)*molhado for i,c in enumerate(y)])
    k=N(min(2.2,dur*.2));y[:,-k:]*=(.5+.5*np.cos(np.pi*np.arange(k)/k))**1.3;return y
def linha(b,S,v,k,o=0):# S=[(duracao,nota ou None)]
    R=[];tt=sum(d for d,_ in S);b0=b
    for d,m in S:
        if m:R.append((b,m+o,v*(1.05 if d>=1.5 else .95)*(.88+.2*np.sin(np.pi*min(1,(b-b0)/tt+.12))),k))
        b+=d
    return R
def arp(b,ac,v,k,passo=.5,ordem=(0,1,2,3,2,1)):return [(b+i*passo,ac[j%len(ac)],v*(1.12 if i==0 else .86+.05*(i%2)),k) for i,j in enumerate(ordem)]
def bloco(b,ac,v,k,abre=.045):return [(b+i*abre,m,v*(1 if i in(0,len(ac)-1) else .8),k) for i,m in enumerate(ac)]
DO=[48,55,60,64];LAm=[45,52,57,60];FA=[41,53,57,64];SOL=[43,55,59,62];REm=[50,57,60,65];DOmi=[52,55,60,67];FA9=[41,53,57,60,67]
# ---------------------------------------------------------------- a sanfona da festa: melodia propria, em dois por quatro, feita do mesmo motivo do tema
def palheta(m,d,v):# duas palhetas de aco quase na mesma altura: o batimento entre elas e o som da sanfona. O folego sobe e desce com o fole
    f=hz(m);n=N(d+.07);t=np.arange(n)/SR;x=np.zeros(n);H_=[h for h in range(1,15) if f*h<7200]
    for q,(det,g) in enumerate(((1.0024,1.),(.9979,.85),(.5,.20))):
        for h in H_:x+=g*h**-1.02*(1+.8*np.exp(-((f*h*det-1250)/520)**2))*np.sin(2*np.pi*f*det*h*t+U(0,6.28))
    a=.5-.5*np.cos(np.pi*np.minimum(t/.022,1));r=np.clip((d+.045-t)/.055,0,1);return x*a*(r*r*(3-2*r))*(.86+.14*np.sin(np.pi*np.minimum(t/d,1)))*v
def ferrinho(aberto,v):M=[(1830,.9,.42),(3120,.8,.36),(4610,.6,.24),(6280,.35,.15)];return parciais(.5 if aberto else .09,[(f*U(.996,1.004),g*(1 if aberto else .7),d*(1. if aberto else .16)) for f,g,d in M])*v*.5
def zabumba(v,agudo=False):
    if agudo:return soma((0,bate(1.6,chapa(410,.045,6,.9,.6),v*.8,.4)),(0,ruido(.05,700,2600,.002,.012,1.)*v*.5))
    t=T(.32);return soma((0,np.sin(2*np.pi*np.cumsum(58+44*np.exp(-t/.030))/SR)*np.exp(-t/.085)*(1-np.exp(-t/.002))*v),(0,bate(9,carne(96,.09),v*.4,.08)))
FEST=[[(.5,67),(.25,69),(.25,67),(.5,72),(.5,76)],[(.5,74),(.5,72),(1,69)],[(.5,69),(.25,72),(.25,69),(.5,72),(.5,77)],[(.5,76),(.5,74),(1,72)],[(.5,74),(.25,76),(.25,74),(.5,69),(.5,74)],[(.5,71),(.5,74),(1,67)],[(.5,72),(.5,76),(.25,74),(.25,72),(.5,69)],[(.5,67),(.5,71),(1,72)],
    [(.5,76),(.25,77),(.25,76),(.5,74),(.5,72)],[(.5,71),(.5,72),(1,76)],[(.5,77),(.25,76),(.25,74),(.5,72),(.5,69)],[(.5,67),(.5,72),(1,76)],[(.5,81),(.5,79),(.5,77),(.5,76)],[(.5,79),(.5,76),(1,72)],[(.5,74),(.25,76),(.25,74),(.5,71),(.5,67)],[(.5,72),(.5,67),(1,72)]]
FAC=[(48,(60,64,67)),(50,(62,65,69)),(53,(60,65,69)),(48,(60,64,67)),(50,(62,65,69)),(43,(59,62,67)),(48,(60,64,67)),(43,(59,62,65)),(45,(60,64,69)),(52,(59,64,67)),(53,(60,65,69)),(48,(60,64,67)),(53,(60,65,69)),(48,(60,64,67)),(43,(59,62,67)),(48,(60,64,67))]
def quadrilha(C,bpm,n,ini=0.,volta=True,viva=1.):# compassos de FEST em lista; devolve sanfona, baixos e batida em separado, estereo
    B=60/bpm;S,X,Z=(np.zeros((2,n)) for _ in range(3))
    def bota(A,t,p,pan):
        i=N(t)
        for c in(0,1):
            g=p*np.sqrt(.5+(-.5 if c==0 else .5)*pan)
            if volta:poe(A[c],i%n,g)
            elif i<n:q=min(len(g),n-i);A[c][i:i+q]+=g[:q]
    for k,c in enumerate(C):
        b=k*2.;t0=ini+b*B
        for d,m in FEST[c]:
            t=ini+b*B+U(-.006,.008);L=d*B*(.80 if d<=.5 else .92);bota(S,t,palheta(m,L,U(.86,1.)*viva),.12)
            if d>=1:bota(S,t+.008,palheta(m-(3 if (m-60)%12 in(4,9,11) else 4 if (m-60)%12 in(0,5,7) else 5),L,.42*viva),.20)
            b+=d
        bx,ac=FAC[c]
        for q,m in((0,bx),(1,bx+7 if bx<48 else bx-5)):bota(X,t0+q*B,palheta(m,.17,.62),-.22)
        for q in(.5,1.5):
            for m in ac:bota(X,t0+q*B+U(0,.006),palheta(m,.09,.20),-.18)
        for q,v in((0,1.),(.75,.62),(1.,.30)):bota(Z,t0+q*B,zabumba(v),0.)
        for q in(.5,1.5):bota(Z,t0+q*B,zabumba(.34,True),.05)
        for q in range(8):bota(Z,t0+q*.25*B,ferrinho(q%4==2,(.30,.16,.42,.18)[q%4]),.38)
    return S,X,Z
FORA=_ir(1.15,2400,160,41,((46,.34),(83,.22),(131,.14)))# rua: a parede do outro lado devolve
@la('sanfona')
def _():# a festa da rua, de dentro da cozinha: a melodia inteira, os baixos por baixo, e o vento levando e trazendo
    bpm=104.;n=N(32*60/bpm);S,X,Z=quadrilha(range(16),bpm,n);y=ganho(S)+ganho(X)*.42+ganho(Z)*.26;v=np.clip(1+.16*suave(n,.22),.6,1.4)
    y=np.array([filt(c,('hp',150),('lp',1700),('lp',3000),circ=True)*v for c in y]);y=np.array([y[c]*.72+conv(y[c]*.6+y[1-c]*.4,FORA,True)*.55 for c in(0,1)]);ogg('sanfona',y,-35.5,3,pico=.42)
MU={}
def mu(nome,alvo,q=4):
    def r(f):MU[nome]=(f,alvo,q);return f
    return r
A3=[(1,67),(1,69),(1,72),(2,76),(1,74),(2,72),(1,69),(3,72)]# o tema em tres por quatro
@mu('musica_0',-30)
def _():return toca(linha(0,[(1,67),(1,69),(1.5,72),(2.5,76),(1,74),(1,72),(1,69),(3,72)],.75,'k')+[(0,48,.45,'b'),(3.5,45,.4,'b'),(3.5,57,.3,'v'),(4,60,.28,'v'),(7,53,.4,'b'),(8,57,.28,'v'),(9,48,.4,'b'),(9.5,64,.25,'v')],62,16)
@mu('musica_1',-30)
def _():return toca(sum([arp(b,a,.42,'v') for b,a in((0,FA),(3,DO),(6,REm),(9,SOL))],[])+bloco(12,[48,55,60,67],.42,'v',.07)+linha(3,[(1.5,76),(1.5,72)],.42,'c')+linha(9,[(1.5,74),(1.5,71),(3,72)],.42,'c'),66,18)
@mu('musica_2',-30.5)
def _():return toca(bloco(0,[41,57,60],.42,'p')+linha(.5,[(1,72),(1,69),(2,67)],.5,'p')+bloco(4.5,[40,55,60],.38,'p')+linha(5,[(1,72),(1,74),(2.5,76)],.52,'p')+bloco(9,[45,52,60],.36,'p')+linha(9.5,[(1,74),(1,72),(3,69)],.45,'p')+bloco(14,[41,53,60,67],.34,'p'),58,21,(10,.012))
@mu('musica_3',-31)
def _():return toca(linha(0,[(1,79),(1,81),(1.5,84),(3.5,88)],.38,'c')+linha(7,[(1,86),(1,84),(1.5,81),(3,84)],.34,'c')+[(3.5,60,.20,'k'),(4,67,.17,'k'),(10.5,53,.18,'k'),(11,60,.17,'k'),(11.5,69,.15,'k')],64,16)
@mu('musica_4',-30)
def _():return toca(linha(0,[(.5,60),(.5,64),(1.5,67),(.5,69),(.5,72),(3,76)],.62,'k')+linha(6.5,[(.5,74),(.5,72),(1.5,69),(.5,67),(.5,64),(3,67)],.55,'k')+[(0,48,.4,'b'),(3.5,57,.28,'v'),(4,60,.26,'v'),(4.5,64,.26,'v'),(6.5,41,.36,'b'),(10,55,.26,'v'),(10.5,60,.25,'v'),(11,48,.34,'b')],60,17)
@mu('musica_5',-30)
def _():return toca(sum([arp(b,a,.36,'v') for b,a in((0,DO),(3,LAm),(6,FA),(9,DO))],[])+linha(0,A3,.6,'k')+[(12,48,.34,'b'),(12.1,67,.25,'v')],70,16,(9,.015))
@mu('musica_6',-30.5)
def _():return toca(linha(0,[(1.5,76),(.5,74),(2,72)],.5,'p')+bloco(0,[45,57,60],.32,'p')+linha(4,[(1.5,74),(.5,72),(2,69)],.46,'p')+bloco(4,[41,53,60],.32,'p')+linha(8,[(1,67),(1,69),(2.5,72)],.46,'p')+bloco(10,[48,55,64],.30,'p')+linha(11,[(1,84),(2,79)],.24,'c'),60,19,(8,.01))
@mu('musica_7',-30.5)
def _():return toca(sum([arp(b,a,.40,'v',.5,(0,2,1,3)) for b,a in((0,LAm),(2,FA),(4,DO),(6,REm),(8,LAm),(10,FA))],[])+linha(4,[(1,67),(1,69),(2,72)],.48,'k')+linha(8,[(1.5,76),(.5,74),(2,72)],.5,'k')+bloco(12,[48,55,60,64],.36,'v',.08)+[(13,79,.22,'c')],62,19)
@mu('tema_dia',-27,4)
def _():# manha clara e aguda -> tarde dourada, grave e larga
    P=linha(0,[(.5,79),(.5,81),(1,84),(1,88),(.5,86),(.5,84)],.46,'c')+linha(0,[(.5,67),(.5,69),(1,72),(1,76),(.5,74),(.5,72)],.60,'k')+arp(0,[60,67,72,76],.42,'v',.5,(0,1,2,3,2,1,2,1))
    P+=linha(4,[(.5,81),(1.5,84),(.5,86),(.5,84),(1,81)],.40,'c')+linha(4,[(.5,69),(1.5,72),(.5,74),(.5,72),(1,69)],.60,'k')+arp(4,[57,64,69,72],.42,'v',.5,(0,1,2,3,2,1,2,1))
    P+=linha(8,[(1,72),(1,69),(1,67),(1,69)],.60,'k')+arp(8,[53,57,60,69],.42,'v',.5,(0,1,2,3,2,1,2,1))+[(8,41,.42,'b'),(10,48,.34,'b')]
    P+=linha(12,[(1,67),(1,64),(2,62)],.50,'p')+arp(12,[43,55,59,62],.38,'v',.5,(0,1,2,3,2,1,2,1))+[(12,43,.42,'b')]
    P+=bloco(16,[48,55,60,62,64],.46,'p',.07)+bloco(16.1,[48,55,64],.34,'v',.09)+[(16,36,.42,'b'),(17.2,67,.34,'p'),(18.2,72,.30,'k')]
    return toca(P,112,14.6,(11,.016),.30,5600)
@mu('tema_festa',-27.5,4)
def _():# a manha comeca com o tema na caixinha; bate o sino da escola e a sanfona pega a melodia; no fim o fole fecha devagar
    P=linha(0,[(.5,79),(.5,81),(1,84),(1,88),(.5,86),(.5,84)],.44,'c')+linha(0,[(.5,67),(.5,69),(1,72),(1,76),(.5,74),(.5,72)],.58,'k')+arp(0,[60,67,72,76],.40,'v',.5,(0,1,2,3,2,1,2,1))+linha(4,[(1.5,81),(1.5,84)],.30,'c')+linha(4,[(1.5,69),(2.5,72)],.52,'k')+arp(4,[53,60,65,69],.36,'v',.5,(0,1,2,3,2,1,2,1))
    P+=[(22,48,.34,'v'),(22.1,55,.30,'v'),(22.2,60,.30,'v'),(23,79,.24,'c'),(24,84,.22,'c'),(24,72,.34,'k')];y=toca(P,112,14.6,(22,.012),.30,5600);n=y.shape[1];B=60/112
    S,X,Z=quadrilha([0,1,2,3,12,13,7],112,n,.02+8*B,False)
    for m,v in((72,.8),(67,.45),(64,.42),(60,.35)):
        g=palheta(m,1.9,v);g=g*np.linspace(1,.30,len(g));i=N(.02+22*B);q=min(len(g),n-i)
        for c in(0,1):S[c,i:i+q]+=g[:q]*.7
    z=S/S.std()*.95+X/X.std()*.36+Z/Z.std()*.30;z=np.array([filt(c,('hp',70),('pk',2600,-3,.8),('hs',3500,-5),('lp',4600)) for c in z]);z=np.array([c+conv(filt(z[i]*.7+z[1-i]*.3,('hp',180)),SL[i],cauda=False)*.24 for i,c in enumerate(z)])
    u=np.arange(n)/SR;z=z*np.clip((u-8*B)/.5+.35,0,1)*(.5+.5*np.cos(np.pi*np.clip((u-12.9)/1.6,0,1)));k=np.sqrt(media(K(y[0]+y[1])**2,N(3)).max())/np.sqrt(media(K(z[0]+z[1])**2,N(3)).max());return y+z*k*1.12
@mu('tema_desenho',-27.5,4)
def _():# so piano de feltro: o tema devagar, com um eco de caixinha no fim
    P=linha(0,[(.75,67),(.75,69),(1,72),(2,76),(.75,74),(.75,72),(1.25,69),(2,72)],.56,'p')+bloco(1.5,[41,53,60],.36,'p',.06)+bloco(4.5,[43,55,62],.32,'p',.06)+bloco(6,[45,52,60],.32,'p',.06)+bloco(7.25,[41,53,57],.34,'p',.06)+bloco(8.75,[48,55,64],.30,'p',.09)+[(3.5,60,.2,'p'),(9.6,79,.20,'c'),(10.2,84,.17,'c')]
    return toca(P,70,13,(6,.012),.36,4800)
@mu('tema_fim',-27.5,4)
def _():# acalanto completo: 16 compassos de tres
    B3=[(1,67),(1,69),(1,72),(2,76),(1,79),(2,81),(1,79),(3,74)];C3=[(2,76),(1,72),(3,69),(1,69),(1,72),(1,74),(3,67)]
    AC=[DO,LAm,FA,DO,FA,DOmi,REm,SOL,LAm,FA,REm,SOL,DO,LAm,FA,DO];P=[]
    BX=[36,45,41,48,41,40,38,43,45,41,38,43,36,45,41,36]
    for i,a in enumerate(AC):
        if i<4 or 12<=i<15:P+=[(i*3+1,a[2],.24,'v'),(i*3+2,a[1] if i%2 else a[3],.21,'v')]
        elif i<15:P+=arp(i*3,a,(.22,.24,.25,.23,.27,.29,.26,.23)[i-4],'v',.5,(0,1,2,3,2,3) if i==4 else (0,1,2,3,2,1) if i%2==0 else (0,2,1,3,2,1))
        P.append((i*3,BX[i],.26 if i<4 or i>11 else .32,'b'))
    P+=linha(0,A3,.55,'k')+linha(12,B3,.55,'p')+linha(24,C3,.60,'p')+linha(24,C3,.24,'k',12)+linha(36,A3,.36,'c',12)+linha(36,A3,.40,'p')+bloco(45,[48,55,60,64],.34,'p',.09)+[(46.2,79,.2,'c'),(47,84,.17,'c')]
    return toca(P,80,43,(39,.011),.34,4800)
def nota(i):# a mesma kalimba, seca o bastante para o arpejo
    x=kalimba(MEL[i],.62,1.6);x=filt(x,('hs',3500,-3),('lp',5200));x=sala(x,.10);k=N(.7);x=x[:N(1.35)];x[-k:]*=np.linspace(1,0,k)**2;return x
# ---------------------------------------------------------------- o mensageiro dos ventos: cinco canos na escala dos temas. Ao acaso, dois ou tres juntos sempre combinam
TUBO=[72,74,76,79,81];TUBO_V=-20.5;TUBO_N=(1.,1.07,1.09,1.21,1.26)# do re mi sol la, do cano mais comprido ao mais curto; a nitidez sobe com a nota, para os cinco terem o mesmo timbre
def cano(m,v=.8,n=3.3):# cano solto nas duas pontas: parciais de barra livre (1, 2.76, 5.40, 8.93), e cada um e um par quase igual, porque cano nenhum e bem redondo: o som ondula devagar enquanto some
    f=hz(m);d=4.7*(523/f)**.30;h=U(.75,1.05);L=[]
    for r,g,q in((1,1.,1.),(2.7565,.15+.10*v,.36),(5.4039,.05*v,.13),(8.933,.016*v,.06)):L+=[(f*r-.2*h,g*.80,d*q),(f*r+.8*h,g*.20,d*q*.95)]
    return soma((0,liso(parciais(n,L)*v,.0034)),(0,bate(U(3.8,4.8),[(a/TAM,q,g) for a,q,g in((286,.040,1),(610,.022,.5),(1180,.012,.22))],.26*v,.16)))
def tubo(i):x=sala(filt(cano(TUBO[i]),('hp',240),('hs',3800,-3),('lp',7200)),.12);x=x[:N(3.36-.08*i)];k=N(.8);x[-k:]*=.5+.5*np.cos(np.pi*np.arange(k)/k);return x
def pedal(m,v):return soma((0,bate(5.5,CX,.9,.1)),(0,bate(9,carne(118,.07),.8,.08)),(.006,ruido(.035,900,2400,.006,.010,1.)*.05))# o pe empurra: madeira surda, com um fio de corrente
def dente_(m,v):return bate(1.2,presilha(1450,.014),v,.12)# um dente da roda livre
def presa(m,v):x=kalimba(m,v,1.1);return x*np.exp(-np.maximum(0,T(len(x)/SR)-.10)/.13)# lamina que o dedo segura: cada balanco cala o anterior
INS.update({'e':(presa,-.62,1.1),'d':(presa,.62,1.1),'t':(cano,.30,1.),'z':(pedal,0,.40),'r':(dente_,.34,.10)})
@mu('tema_vento',-27.3,4)
def _():# a primeira vez sozinha. A roda pega embalo; "sol la do" sobe um degrau por volta; quando chega no mi ela balanca, esquerda, direita, esquerda, e quase cai. Um folego. Tenta de novo, e o mi vem no alto da ladeira. Dali ninguem pedala: o vento nos canos, a roda livre, e "re do la do" descendo sozinho
    c=[.05]
    for d in[.34,.31,.29,.272,.260,.253]+[.25]*15:c.append(c[-1]+d)
    q=lambda e:float(np.interp(e,range(len(c)),c));roda=lambda t,ac,v,s=1.:[(t(i),m,v*s**i*(1.18 if i%3==0 else .72),'v') for i,m in enumerate(ac)]+[(t(i),60,.40*s**i,'z') for i in range(0,len(ac),3)]
    P=roda(q,[48,60,64,55,60,64],.33,1.03)+roda(lambda i:q(6+i),[48,60,64,55,60,64],.38)+roda(lambda i:q(12+i),[45,60,64,52,60,64],.39)+roda(lambda i:q(18+i),[41,53,60],.41)+[(q(6),36,.32,'b'),(q(12),45,.34,'b'),(q(18),41,.36,'b')]
    P+=[(q(e),m,v,'k') for e,m,v in((6,67,.54),(8,69,.50),(9,72,.60),(12,69,.56),(14,72,.52),(15,74,.62),(18,72,.58),(20,74,.56))]+[(q(10),79,.16,'c'),(q(16),81,.17,'c')]
    w=q(21);P+=[(w+t,m,v,k) for t,m,v,k in((0,76,.60,'e'),(.20,74,.50,'d'),(.41,75,.52,'e'),(.60,72,.46,'d'),(.83,74,.42,'e'),(1.11,68,.38,'d'),(.02,60,.34,'z'),(.50,60,.26,'z'),(.72,60,.34,'z'))]+bloco(w+.41,[53,56,60],.25,'p',.03)
    s=[0,.25,.495,.735,.97,1.20,1.44];r=w+1.74;R_=lambda i:r+s[i];P+=roda(R_,[43,60,64,55,60,64],.25,1.09)+[(r,43,.27,'b')]+[(R_(i),m,v,'k') for i,m,v in((0,67,.38),(1,69,.44),(2,72,.52),(3,79,.37),(4,81,.42),(5,84,.47))]+[(R_(i),m,v,'c') for i,m,v in((3,79,.33),(4,81,.39),(5,84,.46))]
    a=r+s[6];P+=bloco(a,[41,48,57,64,67],.45,'p',.055)+bloco(a+.02,[53,60,64,67],.26,'v',.085)+[(a,41,.38,'b'),(a,76,.56,'k'),(a+.01,88,.54,'c')]+[(a+t,m,v,'t') for t,m,v in((.62,81,.42),(.96,79,.34),(1.40,84,.32),(1.66,76,.32))]+[(a+.10+.092*i,60,.8*(1-i/25.),'r') for i in range(24)]
    f=a+2.26;P+=[(f,74,.48,'k'),(f+.29,72,.46,'k'),(f+.80,69,.42,'k'),(f+1.10,72,.52,'k'),(f+1.10,36,.30,'b'),(f+1.46,84,.20,'c'),(f+1.78,79,.20,'t')]+bloco(f+1.10,[48,55,60,64],.28,'p',.075)
    return toca(P,60,14.6,(1e9,0),.33,5600)
# ---------------------------------------------------------------- linha de comando
TODOS=lambda:list(EF)+list(LA)+list(MU)+['nota','tubo']
def faz(n):
    if n in EF:
        f,alvo,k,q,nit=EF[n]
        for i in range(k):semente('%s_%d'%(n,i),1. if k>2 else .4);x=np.asarray(f(i));wav(D+'/%s_%d.wav'%(n,i),acaba(sala(x,q) if q else x,alvo+(U(-.8,.8) if k>2 else 0),nit))
    elif n in LA:semente(n);LA[n]()
    elif n in MU:f,alvo,q=MU[n];semente(n);ogg(n,f(),alvo,q)
    elif n=='nota':
        for i in range(8):semente('nota_%d'%i);wav(D+'/nota_%d.wav'%i,acaba(nota(i),-18.5))
    elif n=='tubo':
        for i in range(5):semente('tubo_%d'%i);wav(D+'/tubo_%d.wav'%i,acaba(tubo(i),TUBO_V,TUBO_N[i]))
    else:sys.exit('nao conheco: '+n)
    return n
if __name__=='__main__':
    q=sys.argv[1:] or TODOS()
    with Pool() as p:
        for n in p.imap_unordered(faz,q,1):print(n,end=' ',flush=True)
    print()
