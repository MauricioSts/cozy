import cairocffi as ca,numpy as np,cv2,math,random
random.seed(7);np.random.seed(7);PX=170
def hx(h):return tuple(int(h[i:i+2],16)/255 for i in(1,3,5))
GR=cv2.GaussianBlur(np.random.rand(2400,3800).astype('f4'),(0,0),.75);GR=(GR-GR.mean())/GR.std()
FI=cv2.GaussianBlur(np.random.rand(2400,3800).astype('f4'),(0,0),sigmaX=9,sigmaY=1);FI=(FI-FI.mean())/FI.std()
class T:
    # peca: w,h em unidades, origem no centro
    def __init__(s,w,h,papel):
        s.w,s.h=w,h;s.W,s.H=int(w*PX),int(h*PX);s.im=np.ones((s.H,s.W,3),'f4')*np.array(hx(papel),'f4');g=GR[:s.H,:s.W,None];f=FI[:s.H,:s.W,None];s.im*=1+.012*g+.014*f;s.new()
    def new(s):
        s.su=ca.ImageSurface(ca.FORMAT_ARGB32,s.W,s.H);c=s.c=ca.Context(s.su);c.translate(s.W/2,s.H/2);c.scale(PX,-PX);c.set_line_cap(1);c.set_line_join(1);return c
    def flush(s,grao=.55,op=1):
        a=np.frombuffer(s.su.get_data(),np.uint8).reshape(s.H,s.W,4).astype('f4')/255;al=a[...,3:];rgb=a[...,2::-1]/np.maximum(al,1e-3)
        k=np.clip(1-grao*.5+GR[:s.H,:s.W,None]*grao*.42,0,1);al=al*k*op;s.im=s.im*(1-al)+rgb*al;s.new()
    def path(s,p):
        s.c.new_path()
        for q in p:s.c.line_to(*q)
        s.c.close_path()
    def fill(s,p,cor,a=.9,grao=.5):s.path(p);s.c.set_source_rgba(*hx(cor),a);s.c.fill();s.flush(grao)
    def hach(s,p,cor,ang=.9,esp=.045,w=.035,a=.5,grao=.72,box=None,jit=.12,curva=.05):
        c=s.c;c.save();s.path(p);c.clip();R=max(s.w,s.h)*.75;x0,y0=0,0
        if box:x0,y0,R=box
        n=int(2*R/esp)
        for i in range(n):
            o=-R+i*esp+random.uniform(-.3,.3)*esp;aa=ang+random.uniform(-jit,jit)*.5;l=random.uniform(.5,1)*R;m=random.uniform(-.3,.3)*R
            dx,dy=math.cos(aa),math.sin(aa);nx,ny=-dy,dx;c.set_line_width(w*random.uniform(.6,1.3));c.set_source_rgba(*hx(cor),a*random.uniform(.55,1.1))
            P=lambda t,b:(x0+dx*t+nx*(o+b),y0+dy*t+ny*(o+b));c.move_to(*P(m-l,0));c.curve_to(*P(m-l/3,curva),*P(m+l/3,curva),*P(m+l,0));c.stroke()
        c.restore();s.flush(grao)
    def linha(s,p,cor,w=.05,fecha=False,a=.85,vezes=2,grao=.8,tr=.018):
        if fecha:p=list(p)+[p[0]]
        for v in range(vezes):
            fa,fb=random.random()*9,random.random()*9;s.c.set_source_rgba(*hx(cor),a)
            for i in range(len(p)-1):
                q=[(x+tr*math.sin(j*.23+fa),y+tr*math.cos(j*.19+fb))for j,(x,y)in((i,p[i]),(i+1,p[i+1]))];s.c.set_line_width(w*(.8+.35*math.sin(i*.17+fa)));s.c.move_to(*q[0]);s.c.line_to(*q[1]);s.c.stroke()
        s.flush(grao)
    def ponto(s,x,y,r,cor,a=.95,e=1,rot=0):
        s.c.save();s.c.translate(x,y);s.c.rotate(rot);s.c.scale(1,e);s.c.arc(0,0,r,0,7);s.c.restore();s.c.set_source_rgba(*hx(cor),a);s.c.fill()
    def giz(s,p,cor,w=.09,a=.85):
        for v in range(3):s.linha(p,cor,w*random.uniform(.5,1),False,a*.7,1,1.7,.03)
    def save(s,f):cv2.imwrite(f,(np.clip(s.im,0,1)[...,::-1]*255).astype(np.uint8))
