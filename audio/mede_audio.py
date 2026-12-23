# Mede audio/: python3 audio/mede_audio.py [pasta]. So numpy + ffmpeg. Resume por nome; nao substitui o ouvido.
import numpy as np,os,subprocess,sys,re,collections
SR=44100;D=sys.argv[1] if len(sys.argv)>1 else os.path.dirname(os.path.abspath(__file__))
def le(f,ch=1):return np.frombuffer(subprocess.run(['ffmpeg','-loglevel','error','-i',f,'-ac',str(ch),'-ar',str(SR),'-f','f32le','-'],capture_output=True,check=True).stdout,'<f4').astype('f8')
def bq(t,f,g=0,q=.707):# biquad RBJ: devolve H na grade de n pontos da FFT
    w=2*np.pi*f/SR;A=10**(g/40);c,al=np.cos(w),np.sin(w)/2/q
    if t=='hs':s=2*np.sqrt(A)*al;b=[A*((A+1)+(A-1)*c+s),-2*A*((A-1)+(A+1)*c),A*((A+1)+(A-1)*c-s)];a=[(A+1)-(A-1)*c+s,2*((A-1)-(A+1)*c),(A+1)-(A-1)*c-s]
    else:b=[(1+c)/2,-(1+c),(1+c)/2];a=[1+al,-2*c,1-al]
    return lambda n:(lambda z:(b[0]+b[1]*z+b[2]*z*z)/(a[0]+a[1]*z+a[2]*z*z))(np.exp(-2j*np.pi*np.arange(n//2+1)/n))
def K(x):n=2**int(np.ceil(np.log2(len(x)+4096)));return np.fft.irfft(np.fft.rfft(x,n)*bq('hs',1682,4,.707)(n)*bq('hp',38,0,.5)(n),n)[:len(x)]
def media(x,w):c=np.cumsum(np.concatenate([np.zeros(w//2+1),x,np.zeros(w-w//2-1)]));return np.maximum(c[w:]-c[:-w],0)/w if len(x)>=w else np.full(len(x),x.mean())# media movel centrada
db=lambda v:20*np.log10(max(v,1e-7))
# nitidez aproximada, em acum (ideia de Zwicker; 0 dBFS = 92 dB SPL): 1 kHz = 1,0; ruido rosa = 2,0; ruido branco = 2,7. Quanto maior, mais chiado e mordida
BK=np.array([20,100,200,300,400,510,630,770,920,1080,1270,1480,1720,2000,2320,2700,3150,3700,4400,5300,6400,7700,9500,12000,15500]);_z=np.arange(24)+.5;_k=np.sqrt(np.maximum(BK[:-1],50)*BK[1:])/1000
_TQ=np.clip(3.64*_k**-.8-6.5*np.exp(-.6*(_k-3.3)**2)+1e-3*_k**4,-5,60);_g=np.where(_z<16,1,.066*np.exp(.171*_z));_MA=np.array([[27*(j-i) if j>i else 12*(i-j) for j in range(24)] for i in range(24)])
def acum(P,f):# P = potencia por ponto de frequencia
    L=10*np.log10(np.array([P[(f>=a)&(f<b)].sum() for a,b in zip(BK[:-1],BK[1:])])+1e-14)+95;M=(L[None,:]-_MA).max(1);n=np.maximum(10**(.023*(M-_TQ))-1,0)*10**(.0115*_TQ);return .11*(n*_g*_z).sum()/(n.sum()+1e-9)
def potencia(x,laco=False):# espectro dos 40 ms mais fortes, ou do laco inteiro
    if laco:n=len(x);return 2*abs(np.fft.rfft(x))**2/n/n,np.fft.rfftfreq(n,1/SR)
    w=1764;c=int(np.argmax(media(K(x)**2,w)));s=np.concatenate([np.zeros(w),x,np.zeros(w)])[c+w//2:c+w//2+w]*np.hanning(w)*1.63;return abs(np.fft.rfft(s,8192))**2*2/8192/w,np.fft.rfftfreq(8192,1/SR)
def mede(x,laco=False):
    k=K(x);w=int(.03*SR);e=np.sqrt(media(k**2,w))
    S=abs(np.fft.rfft(x*np.hanning(len(x)) if laco else x))**2;f=np.fft.rfftfreq(len(x),1/SR);S[f<20]=0;T=S.sum()+1e-20
    b=lambda a,c:100*S[(f>=a)&(f<c)].sum()/T
    g=np.exp(np.log(S[(f>200)&(f<10000)]+1e-20).mean())/(S[(f>200)&(f<10000)].mean()+1e-20)
    def faixa(a,c):# nivel dos 20 ms mais fortes dentro da faixa: a "mordida", que a porcentagem do arquivo inteiro esconde
        m=2**int(np.ceil(np.log2(len(x)+2048)));F=np.fft.rfft(x,m);q=np.fft.rfftfreq(m,1/SR);y=np.fft.irfft(F*((q>=a)&(q<c)),m)[:len(x)]**2;return db(np.sqrt(media(y,882).max()))
    m=2**int(np.ceil(np.log2(len(x)+2048)));hp=K(np.fft.irfft(np.fft.rfft(x,m)*bq('hp',250)(m),m)[:len(x)]);ph=np.sqrt(media(hp**2,w).max())# peq = quanto sobra numa caixinha de notebook
    r=dict(nit=acum(*potencia(x,laco)),mord=faixa(2000,5000),chia=faixa(5000,16000),peq=db(ph)-db(e.max()),dur=len(x)/SR,pico=db(abs(x).max()),L30=db(e.max())-.7,Lint=db(np.sqrt((k**2).mean()))-.7,cent=(f*S).sum()/T,b25=b(2000,5000),b5=b(5000,2e4),grave=b(20,250),plan=g,dc=db(abs(x.mean())),ini=db(abs(x[0])),fim=db(abs(x[-20:]).max()))
    if laco:
        m=int(.05*SR);d=np.diff(x);r['salto']=abs(x[0]-x[-1])/(np.percentile(abs(d),99)+1e-9);r['rms_emenda']=db(np.sqrt((x[:m]**2).mean()))-db(np.sqrt((x[-m:]**2).mean()))
    return r
if __name__=='__main__':
    G=collections.OrderedDict()
    for a in sorted(os.listdir(D)):
        if a.endswith('.wav'):G.setdefault(re.sub(r'_\d+$','',a[:-4]),[]).append(mede(le(D+'/'+a)))
        elif a.endswith('.ogg'):G[a]=[mede(le(D+'/'+a),True)]
    print('%-18s n  %5s %6s %6s %5s %6s %6s %5s %5s %5s %6s %6s %6s %6s'%('nome','dur','pico','L30','±','Lint','cent','m2-5k','m>5k','%<250','nit','DC','ini','fim'))
    for n,l in G.items():
        q=lambda k:np.mean([r[k] for r in l])
        print('%-18s %d %5.2f %6.1f %6.1f %5.1f %6.1f %6.0f %5.1f %5.1f %5.1f %6.2f %6.0f %6.0f %6.0f'%(n,len(l),q('dur'),max(r['pico'] for r in l),q('L30'),np.ptp([r['L30'] for r in l]),q('Lint'),q('cent'),q('mord'),q('chia'),q('grave'),q('nit'),q('dc'),q('ini'),q('fim')),'salto %.2f dRMS %+.1f'%(l[0]['salto'],l[0]['rms_emenda']) if 'salto' in l[0] else '')
    print(sum(os.path.getsize(D+'/'+f) for f in os.listdir(D) if f.endswith(('.wav','.ogg')))//1024,'KB em',sum(f.endswith(('.wav','.ogg')) for f in os.listdir(D)),'arquivos')
