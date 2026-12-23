# Monta os efeitos: recortes de gravacoes CC0 (ESC-50/Freesound) + sintese provisoria. Ver docs/creditos-audio.md
# HISTORICO: o som atual sai de gera_audio2.py. Este aqui so fica como registro de como as fontes CC0 foram recortadas e sobrescreveria os arquivos novos.
import numpy as np,os,subprocess,urllib.request,sys
if '--forca' not in sys.argv:sys.exit('use audio/gera_audio2.py (este sobrescreve o som novo; --forca para rodar assim mesmo)')
from scipy.signal import butter,sosfilt,resample_poly
from scipy.io import wavfile
SR=44100;D=os.path.dirname(os.path.abspath(__file__));BR='/tmp/esc/';os.makedirs(BR,exist_ok=True);rg=np.random.default_rng(12)
def esc(n):
    f=BR+n+'.wav'
    if not os.path.exists(f):urllib.request.urlretrieve('https://raw.githubusercontent.com/karolpiczak/ESC-50/master/audio/'+n+'.wav',f)
    sr,a=wavfile.read(f);a=a.astype('f4');a=a if a.ndim==1 else a.mean(1);return a/(abs(a).max()+1e-6)
def bp(a,lo=None,hi=None,o=2):
    if lo:a=sosfilt(butter(o,lo/(SR/2),'high',output='sos'),a)
    if hi:a=sosfilt(butter(o,min(hi,SR*.49)/(SR/2),'low',output='sos'),a)
    return a
def rz(n):return rg.standard_normal(int(n*SR)).astype('f4')
def env(n,a,d):t=np.arange(int(n*SR))/SR;return np.minimum(t/max(a,1e-4),1)*np.exp(-np.maximum(t-a,0)/d)
def ruido(n,lo,hi,a,d,v=1):return bp(rz(n),lo,hi)*env(n,a,d)*v
def modos(n,fs,ds,vs,desl=0):
    t=np.arange(int(n*SR))/SR;k=rg.uniform(.95,1.05);return sum(v*np.sin(2*np.pi*f*k*t*(1+desl*np.exp(-t*40))+rg.uniform(0,.5))*np.exp(-t/d)for f,d,v in zip(fs,ds,vs))
def soma(*P):
    n=max(int(o*SR)+len(p)for o,p in P);x=np.zeros(n)
    for o,p in P:i=int(o*SR);x[i:i+len(p)]+=p
    return x
def sala(x,q=.10,t=.16):# ambiente seco, gravado no arquivo
    n=int(t*SR);ir=bp(rg.standard_normal(n),250,3800)*np.exp(-np.arange(n)/SR/(t/4));ir/=np.sqrt((ir**2).sum());y=np.convolve(x,ir)*q;y[:len(x)]+=x;return y
def salva(nome,x,pico=.6,ogg=False,mono=True):
    x=np.asarray(x,'f8');x=x-x.mean(0);x=x/(abs(x).max()+1e-9)*pico
    if not ogg:
        f=int(.004*SR);x[-f:]*=np.linspace(1,0,f) 
        wavfile.write(D+'/%s.wav'%nome,SR,(x*32767).astype(np.int16))
    else:
        wavfile.write('/tmp/o.wav',SR,(x*32767).astype(np.int16));subprocess.run(['ffmpeg','-y','-loglevel','error','-i','/tmp/o.wav','-c:a','libvorbis','-q:a','3',D+'/%s.ogg'%nome],check=True)
def var(nome,f,pico=.6,n=5,q=.10):
    for i in range(n):salva('%s_%d'%(nome,i),sala(f(i),q),pico*rg.uniform(.9,1))
def eventos(a,n,dur,ante=.004,minimo=.12):# recorta os n ataques mais fortes
    e=np.convolve(abs(a),np.ones(220)/220,'same');d=np.maximum(np.diff(e,prepend=e[0]),0);d=np.convolve(d,np.ones(200),'same');L=[]
    for i in np.argsort(-d):
        if i+int(dur*SR)<len(a)and all(abs(i-j)>minimo*SR for j in L):L.append(i)
        if len(L)>=n:break
    r=[]
    for i in L:
        s=max(0,i-int(.012*SR));c=a[s:s+int(dur*SR)].copy();f=int(ante*SR);c[:f]*=np.linspace(0,1,f);c*=np.linspace(1,0,len(c))**.6;r.append(c/(abs(c).max()+1e-6))
    while len(r)<n:r.append(r[len(r)%max(1,len(L))])
    return r
def volta(a,x=.35):# laco sem emenda
    k=int(x*SR);w=np.linspace(0,1,k);b=a[:-k].copy();b[:k]=a[:k]*np.sqrt(w)+a[-k:]*np.sqrt(1-w);return b
def plano(a,j=.25):# nivela o volume
    k=int(j*SR);e=np.sqrt(np.convolve(a**2,np.ones(k)/k,'same'))+1e-3;return a/e
# --- gravacoes
clique=[c for n in('5-232802-A-31','2-119139-A-31','4-204612-A-31')for c in eventos(esc(n),4,.07)]
madeira=[c for n in('1-103999-A-30','2-133889-A-30')for c in eventos(esc(n),4,.2,minimo=.2)]
gota=[c for n in('4-197871-A-15','3-156907-A-15','4-188293-A-15')for c in eventos(esc(n),3,.3,minimo=.3)]
estalo=[c for n in('4-181563-A-12','3-145774-A-12')for c in eventos(esc(n),12,.03,.001,.05)]
E=lambda L:L[rg.integers(len(L))]
grav=lambda a,lo,hi,v=1:bp(a,lo,hi)*v
# --- travas e lancheira
var('unha',lambda i:soma((0,ruido(.03,1500,6000,.001,.006,.5)),(0,modos(.05,[1900,3100],[.008,.005],[.5,.3]))),.10)
var('rangido',lambda i:soma(*[(k*rg.uniform(.004,.007),ruido(.012,900,2600,.001,.003,.6))for k in range(4)],(0,modos(.05,[620,1240],[.012,.008],[.4,.2]))),.14)
def clec(i):
    a=soma((0,ruido(.02,1800,None,.0004,.0035,1.2)),(0,modos(.16,[1650,2480,940,430],[.014,.009,.024,.045],[.5,.3,.6,.75],.06)),(0,grav(E(clique),300,9000,.7)));b=soma((0,ruido(.02,1200,7000,.0004,.003,.5)),(0,modos(.1,[1320,760,340],[.012,.02,.035],[.25,.4,.35])));return soma((0,a),(rg.uniform(.038,.05),b*.55))
var('clec',clec,.72);var('clac',lambda i:soma((0,ruido(.02,1500,None,.0004,.004,1)),(0,modos(.18,[1380,820,300,190],[.012,.024,.05,.06],[.45,.6,.8,.5],.05)),(.01,grav(E(clique),300,9000,.6))),.72)
var('assenta',lambda i:soma((0,ruido(.09,None,500,.002,.02,1.4)),(0,modos(.14,[165,290,540],[.05,.03,.015],[1,.5,.2]))),.34)
var('tampa_bate',lambda i:soma((0,ruido(.16,None,650,.003,.03,2)),(0,modos(.25,[118,235,470],[.08,.045,.02],[1,.6,.3])),(.02,grav(E(madeira),None,900,.35))),.55)
var('dobradica',lambda i:soma(*[(k*rg.uniform(.006,.011),ruido(.014,700,1900,.001,.004,.5))for k in range(3)]),.09)
var('nao_cabe',lambda i:modos(.12,[230,345],[.035,.02],[1,.4]),.22)
# --- maos e balcao
var('pega',lambda i:soma((0,ruido(.06,500,2600,.012,.014,.8)),(0,modos(.05,[420],[.015],[.25]))),.16)
var('arrasta',lambda i:ruido(.09,250,1700,.025,.022,1),.13,6)
var('madeira',lambda i:grav(E(madeira),90,2600),.36)
# --- comida
var('polvilho',lambda i:soma(*[(rg.uniform(0,.07),grav(E(estalo),700,9500,rg.uniform(.3,1)))for _ in range(10)],(0,modos(.06,[520,900],[.014,.008],[.4,.2]))),.40)
var('batata',lambda i:soma((0,ruido(.1,None,900,.003,.02,1.8)),(0,modos(.1,[210,130],[.03,.04],[.8,.5],.1))),.40)
var('pote',lambda i:soma((0,ruido(.03,500,4000,.0008,.006,.7)),(0,modos(.16,[540,880,260],[.03,.018,.045],[.6,.3,.7]))),.42)
var('descasca',lambda i:soma(*[(rg.uniform(0,.05),grav(E(estalo),350,3800,rg.uniform(.2,.7)))for _ in range(5)],(0,ruido(.08,400,2200,.015,.018,.9))),.22,8,.05)
var('solta_casca',lambda i:soma((0,ruido(.14,300,1800,.02,.03,1)),(.07,modos(.1,[180],[.04],[.7],.2)),(.07,ruido(.08,None,700,.003,.02,1.2))),.32)
var('faca',lambda i:soma((0,ruido(.13,500,2600,.05,.02,.7)),(0,ruido(.13,None,500,.03,.03,.6))),.26);var('tabua',lambda i:soma((0,grav(E(madeira),110,3200)),(0,modos(.12,[310,640],[.03,.015],[.5,.25])),(0,ruido(.012,2500,None,.0005,.002,.3))),.50)
var('amassa',lambda i:soma(*[(rg.uniform(0,.12),ruido(.03,350,1900,.006,.007,rg.uniform(.3,1)))for _ in range(9)]),.22);var('ploc',lambda i:(lambda t,f:np.sin(2*np.pi*np.cumsum(f*(1+1.5*np.minimum(t/.05,1)))/SR)*np.minimum(t/.002,1)*np.exp(-t/.028))(np.arange(int(.14*SR))/SR,rg.uniform(330,420)),.45)
var('poc',lambda i:soma((0,ruido(.05,None,900,.001,.01,1.6)),(0,modos(.18,[205,410,640],[.05,.02,.012],[1,.4,.2],.5)),(.006,ruido(.02,1500,6000,.0005,.003,.4))),.55)
var('rosca',lambda i:soma((0,grav(E(clique),900,9000,.6)),(0,modos(.04,[1500,2300],[.006,.004],[.4,.3]))),.22)
# --- papel, tecido, adesivo
var('papel',lambda i:soma(*[(rg.uniform(0,.16),ruido(.03,1800,9000,.004,.007,rg.uniform(.2,.8)))for _ in range(12)]),.22);var('giz',lambda i:ruido(.06,1700,5200,.015,.015,1)*(1+.5*np.sign(np.sin(np.arange(int(.06*SR))*rg.uniform(.05,.08)))),.13,8,.03)
var('dobra',lambda i:soma((0,ruido(.22,250,2300,.07,.05,1)),(.13,ruido(.1,None,450,.01,.03,.9))),.26);var('pano',lambda i:ruido(.13,400,2600,.045,.03,1),.17,6,.05)
var('descola',lambda i:soma(*[(k*.011+rg.uniform(0,.004),ruido(.018,1300,6500,.001,.004,.4+.05*k))for k in range(14)]),.30);var('alisa',lambda i:soma((0,ruido(.2,900,4200,.06,.05,.7)),(.0,ruido(.05,None,700,.003,.014,1.2))),.26)
var('zip',lambda i:soma((0,grav(E(clique),1500,11000,.8)),(0,modos(.022,[2600,3900,5200],[.004,.003,.002],[.5,.35,.2]))),.20,8,.03);var('mochila',lambda i:soma((0,ruido(.26,None,700,.03,.07,1.6)),(.02,ruido(.2,500,1900,.05,.04,.5))),.34)
# --- agua e limpeza
var('gota',lambda i:grav(gota[i%len(gota)],200,8000),.30);var('esguicho',lambda i:soma(*[(rg.uniform(0,.2),ruido(.05,300,1500,.01,.014,rg.uniform(.3,1)))for _ in range(9)]),.24)
var('espuma',lambda i:soma(*[(rg.uniform(0,.11),(lambda t,f:np.sin(2*np.pi*f*(1+2*t/.03)*t)*np.exp(-t/.007))(np.arange(int(.04*SR))/SR,rg.uniform(500,1300))*rg.uniform(.1,.5))for _ in range(14)],(0,ruido(.12,300,1500,.03,.03,.6))),.22,6);var('registro',lambda i:soma((0,modos(.14,[720,1130],[.03,.02],[.5,.3])),(0,ruido(.08,400,2500,.02,.02,.6))),.24)
var('lixo',lambda i:soma((0,ruido(.09,None,800,.002,.02,1.4)),(0,modos(.4,[840,1290,2150],[.09,.06,.03],[.4,.25,.12]))),.32);var('iman',lambda i:soma((0,grav(E(clique),500,8000,.8)),(0,modos(.12,[980,410],[.03,.03],[.4,.5]))),.36);var('folha',lambda i:soma(*[(rg.uniform(0,.2),ruido(.05,1500,6500,.012,.012,rg.uniform(.2,.7)))for _ in range(8)]),.15);var('interruptor',lambda i:soma((0,grav(E(clique),300,9000)),(0,modos(.08,[640,290],[.02,.03],[.6,.6])),(.05,grav(E(clique),500,8000,.4))),.46)
# Liquidos: gravacoes quase sem processamento. (Nunca nivelar volume de trecho com silencio: vira chiado.)
def trecho(n,i,f,lo,hi,e=.08):x=bp(esc(n)[int(i*SR):int(f*SR)],lo,hi);k=int(e*SR);x[:k]*=np.linspace(0,1,k);x[-k:]*=np.linspace(1,0,k);return x
def lento(x,q):# mais grave e mais lento
    n=int(len(x)*q);return np.interp(np.linspace(0,len(x)-1,n),np.arange(len(x)),x)
def coco_a():return trecho('1-51436-A-17',.35,4.9,180,5200)
def coco_b():return trecho('5-205589-A-17',.75,4.9,180,4200)
def coco_c():return trecho('4-182839-A-17',.2,4.7,150,2600)
def glub(f,d=.16):t=np.arange(int(d*SR))/SR;return np.sin(2*np.pi*np.cumsum(f*(1+.9*(t/d)**1.5))/SR)*np.minimum(t/.018,1)*np.exp(-t/.045)
def iog(base,q,hi,nv,ng,seed):
    g=np.random.default_rng(seed);x=volta(lento(bp(esc(base),110,hi*q),q)[int(.3*SR):int(4.6*SR)],.5);x=bp(x,90,hi);x=x/abs(x).max()*nv
    for k in range(ng):
        i=int((k+g.uniform(.1,.9))/ng*(len(x)-SR*.2));w=glub(g.uniform(120,210))*g.uniform(.25,.6);x[i:i+len(w)]+=w
    return x
def iog_a():return iog('4-182839-A-17',1.7,620,.30,9,1)
def iog_b():return iog('4-182839-A-17',1.4,900,.55,4,2)
def iog_c():return iog('1-51436-A-17',1.9,520,.18,13,3)
def pele(lo,hi,tq,vt,seed):# fibra macia: ruido grave que respira, com estalinhos raros
    g=np.random.default_rng(seed);n=int(3.2*SR);x=bp(g.standard_normal(n),lo,hi,2);f=bp(g.standard_normal(n),None,22,1);f=f/f.std();x=x/x.std()*np.clip(.55+.28*f,.08,1.4)*.16
    for i in range(tq):
        k=int(g.uniform(0,3.0)*SR);w=bp(gota[g.integers(len(gota))],300,2400)[:int(.05*SR)].copy();w*=np.exp(-np.arange(len(w))/SR/.010);x[k:k+len(w)]+=w*vt*g.uniform(.3,1)
    return volta(x,.4)
def casca_a():return pele(180,1300,10,.22,5)
def casca_b():
    sr,c=wavfile.read(D+'/fontes_cc0/cardboard_cut.wav');c=c.astype('f4').mean(1);c=resample_poly(c/abs(c).max(),2,1);return volta(bp(lento(c,2.3),160,1700)[int(.15*SR):],.4)
def casca_c():return pele(120,700,22,.34,6)
if __name__=='__main__' or True:
    salva('coco',coco_a(),.30,True);salva('iogurte',iog_a(),.26,True);salva('casca',casca_a(),.17,True)
    salva('esfrega',volta(bp(esc('4-154405-A-27'),250,5200)),.26,True);salva('torneira',volta(bp(esc('5-205589-A-17'),150,5200)[int(1.6*SR):int(4.7*SR)],.5),.20,True);salva('enxague',volta(bp(esc('1-51433-A-17'),180,5500)[int(.2*SR):int(3.2*SR)],.5),.20,True)
    var('solta_casca',lambda i:soma((0,ruido(.10,200,1100,.02,.03,.5)),(.04,modos(.14,[165,110],[.05,.05],[.7,.5],.12)),(.04,ruido(.08,None,520,.004,.02,1.0))),.26)
    var('banana',lambda i:soma((0,ruido(.12,None,430,.006,.028,1.6)),(0,modos(.14,[128,86],[.05,.06],[.8,.6],.1))),.34)
a=esc('4-187769-A-14')*.8;salva('amb_passaros',volta(bp(a,700,9000),.8),.11,True);salva('amb_mar',volta(bp(esc('2-125966-A-11'),60,1600),1.0),.09,True)
t=np.arange(int(4*SR))/SR;salva('amb_geladeira',volta((np.sin(2*np.pi*60*t)+.4*np.sin(2*np.pi*120*t)+.2*np.sin(2*np.pi*180*t))*(1+.1*np.sin(2*np.pi*.25*t))+bp(rz(4),40,400)*.5,.5),.05,True)
# --- notas e musica: a melodia unica do jogo (composicao propria), kalimba + caixinha
def kal(f,d=1.1,v=1):
    t=np.arange(int(d*2.2*SR))/SR;x=np.sin(2*np.pi*f*t)*np.exp(-t/(d*.42))+.28*np.sin(2*np.pi*f*2.98*t)*np.exp(-t/.07)+.12*np.sin(2*np.pi*f*5.9*t)*np.exp(-t/.03);x+=np.concatenate([bp(rz(.02),800,4000)*env(.02,.001,.004)*.25,np.zeros(len(t)-int(.02*SR))]);return x*np.minimum(t/.002,1)*v
def cx(f,d=1.6,v=1):t=np.arange(int(d*2*SR))/SR;return(np.sin(2*np.pi*f*t)*np.exp(-t/(d*.35))+.35*np.sin(2*np.pi*f*4.02*t)*np.exp(-t/.18))*np.minimum(t/.002,1)*v
hz=lambda m:440*2**((m-69)/12)
MEL=[67,69,72,76,74,72,69,72]# sol la do mi re do la do
for i,m in enumerate(MEL):salva('nota_%d'%i,sala(kal(hz(m+0)),.18,.5),.34)
def frase(ns,bpm=58):
    b=60/bpm;P=[(o*b+rg.uniform(0,.02),(kal if k==0 else cx)(hz(m),1.3,v)) for o,m,v,k in ns];return sala(bp(soma(*P),90,4200),.42,1.4)
F=[[(0,67,.8,0),(1,69,.7,0),(2,72,.9,0),(3.5,76,.7,0),(0,48,.35,0)],[(0,74,.8,0),(1,72,.7,0),(2,69,.7,0),(3,72,.8,0),(0,53,.35,0)],[(0,79,.5,1),(1.5,76,.5,1),(3,72,.6,1),(3,55,.3,0)],[(0,60,.5,0),(.5,64,.4,0),(1,67,.6,0),(2.5,72,.5,1)],[(0,72,.6,0),(1,76,.6,0),(2,74,.6,0),(3.5,67,.6,0),(1,57,.35,0)],[(0,84,.35,1),(2,81,.35,1),(4,79,.4,1),(0,60,.3,0)]]
for i,f in enumerate(F):salva('musica_%d'%i,frase(f),.20,True)
print(len(os.listdir(D)),'arquivos',sum(os.path.getsize(D+'/'+f)for f in os.listdir(D))//1024,'KB')
