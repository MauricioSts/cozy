# O desenho que volta na lancheira: giz de cera de uma crianca de 4 anos. uso: python3 blender/desenho_menina.py  (numpy + pycairo)
# O giz deposita cera nos altos do papel: quanto mais forte a mao, mais fundo ela chega. E isso que da a textura.
import os,math,random,numpy as np,cairo
A=os.path.dirname(os.path.abspath(__file__))+'/../arte/';random.seed(11);G=np.random.default_rng(11)
PX=240;F=24;W,H=5.0,3.8;L,A_=int(W*PX),int(H*PX);TAU=2*math.pi
def hx(h):return np.array([int(h[i:i+2],16)/255 for i in(1,3,5)],'f4')
def borra(a,sx,sy=None):
    sy=sx if sy is None else sy;fx=np.fft.rfftfreq(a.shape[1])[None,:];fy=np.fft.fftfreq(a.shape[0])[:,None]
    return np.fft.irfft2(np.fft.rfft2(a)*np.exp(-2*(math.pi**2)*((fx*sx)**2+(fy*sy)**2)),a.shape).astype('f4')
def normal(a):return(a-a.mean())/a.std()
def ruido(sx,sy=None):return normal(borra(G.random((A_,L)).astype('f4'),sx,sy))
GRAO=np.clip(.5+.20*ruido(1.5)+.10*ruido(3.4)+.07*ruido(16,1.6),0,1) # altura do papel, 0 = fundo
MAO=ruido(26);PAPEL=hx('#FBF4E3')*(1+.012*ruido(1.2)+.014*ruido(14,1.4))[...,None]
im=PAPEL.copy()
def traco(pts,cor,larg=.10,forca=.72,passes=2,tr=.014):
    'passa o giz pelos pontos; cada passada treme de um jeito'
    global im
    for v in range(passes):
        s=cairo.ImageSurface(cairo.FORMAT_A8,L+2*F,A_+2*F);c=cairo.Context(s);c.translate(L/2+F,A_/2+F);c.scale(PX,-PX);c.set_line_cap(1);c.set_line_join(1)
        a,b=random.random()*9,random.random()*9;q=[(x+tr*math.sin(i*.31+a)+random.gauss(0,tr*.25),y+tr*math.cos(i*.27+b)+random.gauss(0,tr*.25))for i,(x,y)in enumerate(pts)]
        c.set_line_width(larg*random.uniform(.78,1.05));c.move_to(*q[0]);[c.line_to(*p)for p in q[1:]];c.stroke();s.flush()
        m=np.frombuffer(s.get_data(),np.uint8).reshape(A_+2*F,s.get_stride())[:,:L+2*F].astype('f4')/255
        p=borra(m,larg*PX*.13)[F:-F,F:-F]*(forca+.09*MAO+random.uniform(-.06,.06))
        d=np.clip((p-(1-GRAO)*.92+.16)/.20,0,1)*np.clip(p*5,0,1);d=(d*d*(3-2*d)*.93)[...,None] # cera que ficou
        k=hx(cor)*(1+.05*ruido(2.2))[...,None];im=im*(1-d)+k*(.80+.20*im)*d
def el(x,y,a,b,n=52,de=0.,ate=TAU*1.06):return[(x+a*math.cos(t),y+b*math.sin(t))for t in[de+(ate-de)*i/n for i in range(n+1)]]
def torto(p,k=.022):
    f,g=random.random()*9,random.random()*9;return[(x+k*math.sin(i*.42+f)+k*.6*math.sin(i*.93),y+k*math.cos(i*.37+g))for i,(x,y)in enumerate(p)]
def reta(a,b,n=9,barriga=.03):
    k=random.uniform(-barriga,barriga);dx,dy=b[0]-a[0],b[1]-a[1];return[(a[0]+dx*t-dy*k*4*t*(1-t),a[1]+dy*t+dx*k*4*t*(1-t))for t in[i/n for i in range(n+1)]]
def pinta(x,y,a,b,cor,ang=.85,passo=.085,larg=.12,forca=.62):
    'vai e vem de crianca, que escapa um pouco da borda'
    dx,dy=math.cos(ang),math.sin(ang);z=[]
    n=int(2*max(a,b)/passo)
    for i in range(n+1):
        o=-max(a,b)+i*passo;ox,oy=x-dy*o,y+dx*o
        # corda da elipse nessa direcao
        A2=(dx/a)**2+(dy/b)**2;B=2*((ox-x)*dx/a**2+(oy-y)*dy/b**2);C=((ox-x)/a)**2+((oy-y)/b)**2-1;D=B*B-4*A2*C
        if D<=0:continue
        t0,t1=(-B-math.sqrt(D))/(2*A2),(-B+math.sqrt(D))/(2*A2);u=[(ox+dx*(t0-random.uniform(-.02,.05)),oy+dy*(t0-random.uniform(-.02,.05))),(ox+dx*(t1+random.uniform(-.02,.05)),oy+dy*(t1+random.uniform(-.02,.05)))]
        z+=u if i%2 else u[::-1]
    p=[]
    for a_,b_ in zip(z,z[1:]):p+=reta(a_,b_,7,.02)
    traco(p,cor,larg,forca,1,.008)
PELE,CAB,VERDE,ROSA='#7A4527','#3E2417','#2F8F84','#E0527A'
# chao, grama e sol
for i in range(34):x=-2.36+i*.143+random.uniform(-.03,.03);traco(reta((x,-1.36),(x+random.uniform(-.09,.09),-1.38-random.uniform(.16,.40))),'#5A9E43',.085,.66,1)
traco(torto([(-2.42+i*.05,-1.35+.05*math.sin(i*.37))for i in range(98)]),'#4F9440',.14,.80,2)
pinta(1.93,1.32,.30,.28,'#F3B22F',.5,.085,.12,.70);traco(torto(el(1.93,1.32,.36,.34)),'#F0A21F',.11,.80,2)
for i in range(9):a=i*TAU/9+.25;x,y=1.93+.50*math.cos(a),1.32+.48*math.sin(a);traco(reta((x,y),(1.93+random.uniform(.68,.80)*math.cos(a+.05),1.32+random.uniform(.64,.76)*math.sin(a+.05))),'#F0A21F',.095,.76,2)
def gente(x,y,s,roupa,saia=False):
    for d in(-1,1):
        traco(reta((x+d*.15*s,y-1.10*s),(x+d*.19*s,y-1.50*s)),PELE,.10,.80,2);traco(reta((x+d*.17*s,y-1.51*s),(x+d*.34*s,y-1.50*s),5),'#3A3A44',.10,.84,2)
    pinta(x,y-.77*s,.33*s,.38*s,roupa,.8,.088,.125,.70);traco(torto(el(x,y-.77*s,.36*s,.41*s)),roupa,.105,.84,2)
    pinta(x,y,.29*s,.28*s,'#D99C72',-.5,.10,.13,.46);traco(torto(el(x,y,.34*s,.33*s)),PELE,.095,.82,2)
    for i in range(19):
        a=.06+i*.166;r=random.uniform(.50,.62);traco(torto(reta((x+.30*s*math.cos(a),y+.28*s*math.sin(a)),(x+r*s*math.cos(a+random.uniform(-.1,.1)),y+(r-.04)*s*math.sin(a)),7,.10),.012),CAB,.085,.84,2)
    for d in(-1,1):
        traco(el(x+d*.125*s,y+.05*s,.022*s,.026*s,12),'#2A1B14',.075*max(s,.9),.95,2,.004);pinta(x+d*.22*s,y-.07*s,.055*s,.045*s,'#F0826E',.3,.05,.06,.62)
    traco([(x+.155*s*math.cos(k),y-.045*s+.15*s*math.sin(k))for k in[math.pi*1.06+i/14*math.pi*.88 for i in range(15)]],'#D8432F',.07,.90,2,.006)
def mao(x,y,a,s=1):
    for d in(-.7,-.1,.5):traco(reta((x,y),(x+.10*s*math.cos(a+d),y+.10*s*math.sin(a+d)),4),PELE,.05,.85,2,.004)
gente(-.85,.75,1.35,VERDE);gente(.75,-.15,.82,ROSA)
traco(torto(reta((-.45,-.10),(.03,-.50),14),.012),PELE,.10,.82,2);traco(torto(reta((.48,-.68),(.04,-.52),12),.012),PELE,.09,.82,2) # maos dadas
traco(reta((-1.27,-.12),(-1.68,-.44),10),PELE,.10,.82,2);mao(-1.69,-.45,-2.4,1.2);traco(reta((1.02,-.68),(1.36,-.30),10),PELE,.09,.82,2);mao(1.37,-.29,.8)
co=[(.13+.30*math.sin(t)**3,.99+.30*(13*math.cos(t)-5*math.cos(2*t)-2*math.cos(3*t)-math.cos(4*t))/16)for t in[i/54*TAU*1.04 for i in range(55)]]
pinta(.13,1.0,.17,.15,'#E0503C',.7,.08,.11,.70);traco(torto(co,.010),'#D8432F',.095,.88,2)
# a lancheira, no canto de sempre
for i in range(5):traco(reta((-2.16,-1.05+i*.075),(-1.70,-1.03+i*.075),8),VERDE,.10,.74,1)
q=[(-2.20,-1.10),(-1.66,-1.10),(-1.66,-.68),(-2.20,-.68),(-2.20,-1.12)];b=[]
for u,v in zip(q,q[1:]):b+=reta(u,v,9,.01)
traco(b,'#1F6F66',.075,.90,2,.006)
for x in(-2.05,-1.81):traco(reta((x,-1.12),(x,-1.02),4),'#E2503A',.085,.95,2,.003)
traco(el(-1.93,-.66,.10,.09,14,0,math.pi),'#1F6F66',.06,.90,2,.004)
b=np.dstack([(np.clip(im[...,::-1],0,1)*255+.5).astype(np.uint8),np.full((A_,L),255,np.uint8)]).copy()
cairo.ImageSurface.create_for_data(b,cairo.FORMAT_RGB24,L,A_,L*4).write_to_png(os.environ.get('SAIDA',A+'desenho_menina.png'));print('ok')
