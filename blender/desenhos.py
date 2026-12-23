# Desenhos 2D do jogo (adesivos e bottoms). uso: python3 blender/desenhos.py
import os,sys,math,random;D=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,D);import lapis;from lapis import*
A=D+'/../arte/';random.seed(4)
def el(x,y,a,b,n=60,r=0,a0=0,a1=6.2832):return[(x+a*math.cos(t)*math.cos(r)-b*math.sin(t)*math.sin(r),y+a*math.cos(t)*math.sin(r)+b*math.sin(t)*math.cos(r))for t in[a0+(a1-a0)*i/n for i in range(n+1)]]
def cor(x,y,s):return[(x+s*16*math.sin(t)**3/16,y+s*(13*math.cos(t)-5*math.cos(2*t)-2*math.cos(3*t)-math.cos(4*t))/16)for t in[i/60*6.2832 for i in range(60)]]
def est(x,y,R,r,n=5):return[(x+(R if i%2==0 else r)*math.sin(i*math.pi/n),y+(R if i%2==0 else r)*math.cos(i*math.pi/n))for i in range(2*n)]
class Q:
    def __init__(s,n=256):s.n=n;s.su=ca.ImageSurface(ca.FORMAT_ARGB32,n,n);c=s.c=ca.Context(s.su);c.translate(n/2,n/2);c.scale(n/2,-n/2);c.set_line_cap(1);c.set_line_join(1)
    def f(s,p,h,o=None,w=.05,fe=True):
        c=s.c;c.new_path();[c.line_to(*q)for q in p]
        if fe:c.close_path()
        if h:c.set_source_rgba(*hx(h),1);c.fill_preserve()
        if o:c.set_source_rgba(*hx(o),1);c.set_line_width(w);c.stroke()
        c.new_path()
    def rosto(s,x,y,k=1):
        for d in(-1,1):s.f(el(x+d*.2*k,y,.05*k,.065*k),'#4a2c18');s.f(el(x+d*.34*k,y-.11*k,.08*k,.05*k),'#f29a86')
        s.f([(x+.12*k*math.cos(t),y-.07*k-.1*k*abs(math.sin(t)))for t in[math.pi+i/12*math.pi for i in range(13)]],None,'#4a2c18',.035*k,False)
    def arr(s):return np.frombuffer(s.su.get_data(),np.uint8).reshape(s.n,s.n,4).copy()
    def salva(s,nome,borda=True):
        a=s.arr();al=a[...,3]
        if borda:
            k=int(s.n*.045)*2+1;d=cv2.GaussianBlur(cv2.dilate(al,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(k,k))),(0,0),1.1);f=al[...,None]/255.;rgb=np.where(True,a[...,:3]+(1-f)*np.array([238,247,252]),0);a=np.dstack([rgb,d]).astype(np.uint8)
        else:
            f=np.maximum(al[...,None]/255.,1e-3);a=np.dstack([np.clip(a[...,:3]/f,0,255),al]).astype(np.uint8)
        cv2.imwrite(A+nome+'.png',a)
AD={}
def ad(n):
    def d(f):AD[n]=f
    return d
@ad('sol')
def _(q):
    for i in range(12):a=i/12*6.283;q.f([(.52*math.cos(a-.16),.52*math.sin(a-.16)),(.8*math.cos(a),.8*math.sin(a)),(.52*math.cos(a+.16),.52*math.sin(a+.16))],'#f29a3c')
    q.f(el(0,0,.55,.55),'#f8cb4a');q.rosto(0,.05,1.2)
@ad('flor')
def _(q):
    for i in range(6):a=i/6*6.283;q.f(el(.42*math.cos(a),.42*math.sin(a),.32,.27,r=a),'#ef8fa0')
    q.f(el(0,0,.27,.27),'#f8cb4a');q.rosto(0,.03,.62)
@ad('estrela')
def _(q):q.f(est(0,-.05,.8,.42),'#f8cb4a','#f8cb4a',.16);q.rosto(0,0,1)
@ad('coracao')
def _(q):q.f(cor(0,.05,.75),'#e2513f');q.f(el(-.36,.33,.13,.08,r=.7),'#f79c8a')
@ad('banana')
def _(q):
    p=[(.72*math.cos(t),.35+.95*math.sin(t))for t in[math.pi*1.02+i/30*math.pi*.96 for i in range(31)]]+[(.60*math.cos(t),.42+.42*math.sin(t))for t in[math.pi*1.98-i/30*math.pi*.96 for i in range(31)]];q.f(p,'#f8d34e','#e0ad35',.03);q.f(el(-.68,.38,.07,.1),'#7a5a2c');q.f(el(.68,.38,.06,.07),'#7a5a2c');q.rosto(0,-.28,.9)
@ad('caju')
def _(q):q.f(el(.28,.52,.34,.17,r=.7),'#8a8c52');q.f([(x*(1+.25*y),y-.12)for x,y in el(0,0,.5,.62)],'#ec6a35');q.f(el(-.2,.1,.09,.17,r=-.2),'#f7a57c');q.rosto(.02,-.12,.95)
@ad('peixe')
def _(q):q.f([(.45,0),(.85,.4),(.75,0),(.85,-.4)],'#2f8f86');q.f(el(-.1,0,.65,.42),'#4fb3a6');q.f(el(-.42,.08,.07,.08),'#24323a');[q.f(el(x,0,.12,.2,a0=-1.3,a1=1.3),None,'#2f8f86',.04,False)for x in(-.1,.12)];q.f(el(-.5,-.1,.07,.04),'#f29a86')
@ad('concha')
def _(q):
    p=[(0,-.6)]+[(.78*math.cos(t)*(1+.04*math.cos(t*14)),-.05+.62*math.sin(t)*(1+.04*math.cos(t*14)))for t in[-.12+i/60*(math.pi+.24)for i in range(61)]];q.f(p,'#f3b69c');[q.f([(0,-.55),(.62*math.cos(t),.0+.46*math.sin(t))],None,'#dc8d72',.035,False)for t in(.3,.9,1.57,2.24,2.84)]
@ad('arcoiris')
def _(q):
    for r,c in((.78,'#e2513f'),(.64,'#f29a3c'),(.50,'#f8cb4a'),(.36,'#4fb3a6')):q.f(el(0,-.3,r,r,a0=0,a1=math.pi),c)
    q.f(el(0,-.3,.22,.22,a0=0,a1=math.pi),'#eef7fc')
    for x in(-.58,.58):[q.f(el(x+d,-.34+e,.2,.16),'#ffffff')for d,e in((-.12,0),(.12,0),(0,.1))]
@ad('coqueiro')
def _(q):
    q.f([(-.12,-.75),(.1,-.75),(.12,-.1),(.02,.3),(-.06,.3),(0,-.1)],'#a9713f')
    for a in(-.5,.2,.9,2.2,2.9,3.6):q.f([(0,.3)]+[(.8*t*math.cos(a)+.0,.3+.8*t*math.sin(a)-.5*t*t+.12*math.sin(math.pi*t))for t in[i/12 for i in range(13)]]+[(.8*t*math.cos(a),.3+.8*t*math.sin(a)-.5*t*t-.1*math.sin(math.pi*t))for t in[1-i/12 for i in range(13)]],'#4c9a4a')
    [q.f(el(x,.26,.08,.08),'#7a5030')for x in(-.08,.08)]
for n,f in AD.items():q=Q();f(q);q.salva('ad_'+n)
for n,(c,b)in{'bottom_a':('#e2513f','estrela'),'bottom_b':('#4fb3a6','sol'),'bottom_c':('#f2b63c','coracao')}.items():
    q=Q();q.f(el(0,0,.92,.92),'#d9d4c8');q.f(el(0,0,.86,.86),c);q.c.save();q.c.scale(.62,.62);AD[b](q);q.c.restore();q.f(el(-.42,.55,.26,.09,r=.6),'#ffffff');q.salva(n,False)
# o desenho da menina sai de desenho_menina.py
# o azulejo agora sai de superficies.py e a vista da janela de paisagem.py (os dois rodam dentro do Blender)
print('ok')
