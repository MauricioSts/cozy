# Desenhos 2D do jogo (adesivos, desenho da menina, azulejo, paisagem). uso: python3 blender/desenhos.py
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
# desenho da menina, 4 anos: vocês dois
lapis.PX=150
t=T(5,3.8,'#FBF6EA');L=lambda p,c,w=.07:t.giz(p,c,w)
def tr(p,k=.05):return[(x+random.uniform(-k,k)*.4,y+random.uniform(-k,k)*.4)for x,y in p]
L([(-2.4+i*.05,-1.35+.06*math.sin(i*.4))for i in range(97)],'#5fa04a',.12)
for i in range(26):x=-2.3+i*.18;L([(x,-1.35),(x+random.uniform(-.08,.08),-1.35-random.uniform(.2,.4))],'#5fa04a',.08)
L(tr(el(1.95,1.35,.36,.33)),'#f0b63a',.1);[L([(1.95+.5*math.cos(a),1.35+.5*math.sin(a)),(1.95+.75*math.cos(a+.1),1.35+.75*math.sin(a))],'#f0b63a',.08)for a in[i*.7+2.4 for i in range(6)]]
def gente(x,y,s,c,cab):
    t.hach(el(x,y-.62*s,.34*s,.42*s),c,.8,.07,.07,.7,1.0);L(tr(el(x,y-.62*s,.36*s,.44*s)),c,.07);L(tr(el(x,y,.34*s,.33*s)),'#7a4a2c',.07)
    for i in range(16):a=.2+i*.17;L([(x+.3*s*math.cos(a),y+.28*s*math.sin(a)),(x+(.5+.1*random.random())*s*math.cos(a),y+(.42+.12*random.random())*s*math.sin(a))],cab,.07)
    for d in(-1,1):t.ponto(x+d*.12*s,y+.05*s,.045*s,'#33241c');L([(x+d*.15*s,y-1.0*s),(x+d*.2*s,y-1.5*s)],'#7a4a2c',.07)
    t.flush(.3);L([(x+.17*s*math.cos(k),y-.06*s+.15*s*math.sin(k))for k in[math.pi*1.05+i/10*math.pi*.9 for i in range(11)]],'#d9533f',.06)
gente(-.85,.75,1.35,'#3f8f86','#4a2f20');gente(.75,-.15,.82,'#e2607a','#4a2f20');L([(-.4,.05),(0,-.25),(.48,-.55)],'#7a4a2c',.08);L([(-1.3,0),(-1.65,-.35)],'#7a4a2c',.08);L([(1.03,-.55),(1.35,-.3)],'#7a4a2c',.08)
L(cor(.05,.95,.26),'#d9533f',.07);p=rr_=[(-2.1,-1.0),(-1.75,-1.0),(-1.75,-.75),(-2.1,-.75),(-2.1,-1.0)];t.hach(p,'#3fa596',.3,.05,.06,.8);L(p,'#2f7f74',.05);t.save(A+'desenho_menina.png')
# azulejo (4x4, um lascado)
n=1024;im=np.ones((n,n,3),'f4')*np.array([.93,.95,.93],'f4');su=ca.ImageSurface(ca.FORMAT_ARGB32,n,n);c=ca.Context(su);k=n/4
for i in range(4):
    for j in range(4):
        c.save();c.translate((i+.5)*k,(j+.5)*k);c.scale(k/2,k/2);v=random.uniform(-.015,.015);c.rectangle(-.965,-.965,1.93,1.93);c.set_source_rgba(.955+v,.945+v,.90+v,1);c.fill()
        c.set_source_rgba(.42,.66,.68,.55)
        for q in range(4):
            c.save();c.rotate(q*math.pi/2);c.arc(.965,.965,.52,math.pi,math.pi*1.5);c.set_line_width(.07);c.stroke();c.move_to(0,0);c.curve_to(.18,.12,.18,.34,0,.46);c.curve_to(-.18,.34,-.18,.12,0,0);c.fill();c.restore()
        if(i,j)==(2,1):c.set_source_rgba(.80,.74,.64,1);c.move_to(.965,.965);c.line_to(.965,.60);c.line_to(.80,.68);c.line_to(.74,.82);c.line_to(.55,.965);c.close_path();c.fill()
        c.restore()
a=np.frombuffer(su.get_data(),np.uint8).reshape(n,n,4).astype('f4')/255;im=im*0+np.array([.70,.69,.64]);im=im*(1-a[...,3:])+a[...,2::-1];cv2.imwrite(A+'azulejo.webp',(im[...,::-1]*255).astype(np.uint8),[cv2.IMWRITE_WEBP_QUALITY,88])
# paisagem: camadas em alfa (mar/areia/casas/coqueiros); o ceu e do shader
w,h=1400,800;su=ca.ImageSurface(ca.FORMAT_ARGB32,w,h);c=ca.Context(su)
def pol(p,cr,a=1):c.new_path();[c.line_to(*q)for q in p];c.close_path();c.set_source_rgba(*hx(cr),a);c.fill()
pol([(0,430),(w,430),(w,640),(0,640)],'#3f9fae')
for i in range(60):y=440+i*3.2;x=random.uniform(-50,w);l=random.uniform(40,220);pol([(x,y),(x+l,y+1),(x+l,y+3),(x,y+2.5)],'#8fd0d2',.45)
pol([(0,600)]+[(x,585+14*math.sin(x*.008)+4*math.sin(x*.03))for x in range(0,w+1,10)]+[(w,h),(0,h)],'#eed8a8');pol([(0,604)]+[(x,582+14*math.sin(x*.008)+4*math.sin(x*.03))for x in range(0,w+1,10)][::-1]+[(0,592)],'#ffffff',.7)
pol([(0,430)]+[(x,430-38*math.exp(-((x-1150)/190)**2)-22*math.exp(-((x-900)/120)**2))for x in range(0,w+1,10)]+[(w,430)],'#7fae86')
for x,y,l,al,cr,te in((60,640,170,120,'#f0b9a0','#b5593c'),(250,655,140,100,'#a9d3cb','#b5593c'),(1130,650,190,125,'#f3d98f','#a9502f'),(980,670,130,90,'#e8a98d','#b5593c')):
    pol([(x,y),(x+l,y),(x+l,y+al+80),(x,y+al+80)],cr);pol([(x-14,y+4),(x+l*.5,y-48),(x+l+14,y+4)],te);pol([(x+l*.18,y+34),(x+l*.40,y+34),(x+l*.40,y+74),(x+l*.18,y+74)],'#5f7f86');pol([(x+l*.62,y+40),(x+l*.84,y+40),(x+l*.84,y+al+80),(x+l*.62,y+al+80)],'#7c5a3c')
def coq(x,y,H,s,cr='#4b8f4c'):
    pt=[(x+s*30*(i/20)**2,y-H*i/20)for i in range(21)];pol([(a-7+i*.15,b)for i,(a,b)in enumerate(pt)]+[(a+7-i*.15,b)for i,(a,b)in enumerate(pt)][::-1],'#8a6442');tx,ty=pt[-1]
    for a in(-.35,.25,.8,1.5,2.2,2.8,3.4):
        up=[];dn=[]
        for i in range(17):u=i/16;X=tx+125*u*math.cos(a);Y=ty-95*u*math.sin(a)+95*u*u;up.append((X,Y-15*math.sin(math.pi*u)));dn.append((X,Y+(13+9*(i%2))*math.sin(math.pi*u)))
        pol(up+dn[::-1],cr)
    for d in(-9,8,0):c.arc(tx+d,ty+8+abs(d)*.3,8,0,7);c.set_source_rgba(*hx('#6f8f3c'),1);c.fill()
coq(470,800,430,1,'#4b8f4c');coq(860,800,350,-1,'#569a50');coq(395,800,300,-.7,'#5fa457')
a=np.frombuffer(su.get_data(),np.uint8).reshape(h,w,4);cv2.imwrite(A+'paisagem.png',a)
print('ok')
