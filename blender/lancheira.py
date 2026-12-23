# Lancheira: tres bases, tampa oca e trava. Mesma medida de sempre; tudo em superficie implicita, com filetes largos.
from forno import *
from materiais import *
from materiais import plastico
W,D,H=7.6,5.6,1.15;PISO=.225
CEL=[(-1.95,0,3.1,4.95),(1.65,1.3,3.7,2.4),(1.65,-1.3,3.7,2.4)]
CEL4=[(-1.95,1.3,3.1,2.4),(-1.95,-1.3,3.1,2.4)]+CEL[1:]
CEL3=[(-2.27,0,2.46,4.95),(.35,0,2.46,4.95),(2.62,0,1.86,4.95)]
TEAL,CREME='#4FA79B','#F3E9D5'
def rr2(x,y,w,d,r):a=np.abs(x)-w/2+r;b=np.abs(y)-d/2+r;return np.hypot(np.maximum(a,0),np.maximum(b,0))+np.minimum(np.maximum(a,b),0)-r
OSLRR='float rrd(float x,float y,float w,float d,float r){float a=fabs(x)-w/2+r;float b=fabs(y)-d/2+r;return hypot(max(a,0),max(b,0))+min(max(a,b),0)-r;}\n'
import materiais;materiais.CAB+=OSLRR
# plastico injetado: cor quase lisa, brilho com riscos finos de uso; creme por dentro. $dentro devolve distancia (<0 = creme), $junta = sulco
LANCH='''
float m=fbm(Q*.55+vector(2),3);float ri=fbm(vector(Q[0]*2+Q[1]*.8,Q[1]*16-Q[0]*6,Q[2]*12),4);float ri2=fbm(vector(Q[0]*9-Q[1]*5,Q[1]*2.4+Q[0],Q[2]*8+3),4);float uso=max(sm(.16,.52,ri),sm(.22,.56,ri2)*.7);
float d=$dentro;float cr=sm(.012,-.012,d);
color a=#4FA79B*(1+.030*m);a=mix(a,#7CC4B8,quina*.22);color b=#F3E9D5*(1+.022*m);b=mix(b,#E9D9BC,sm(.15,.7,m)*.25);
cor=mix(a,b,cr);tinta=1-cr;rug=mix(.33,.40,cr)+.045*m+.10*uso;alt=$rel;'''
def base(cel):
    def pocos(p):
        x,y=p[:,0],p[:,1];return np.minimum.reduce([rr2(x-a,y-b,w,d,.40)for a,b,w,d in cel])
    def f(p):
        x,y,z=p.T;d=extr(rr2(x,y,W,D,.95),z,H,.13)
        # apoios das travas e dobradicas, fundidos no corpo
        for s in(-2,2):
            d=su(d,caixa(p,(s,-D/2-.02,.45),(.75,.15,.17),.10),.07)
            for t in(-.5,.5):
                q=np.hypot(y-D/2-.1,z-H+.08);d=su(d,np.maximum(np.hypot(np.maximum(q-.09,0),np.maximum(np.abs(x-s-t)-.21,0))-.04,-9),.05)
        w=pocos(p);# poco com filete no fundo e labio arredondado
        a=w+.16;b=PISO-z+.16;poco_=np.minimum(np.maximum(a,b),0)+np.hypot(np.maximum(a,0),np.maximum(b,0))-.16
        return ss(d,poco_,.085)
    dn='min('*(len(cel)-1)+'rrd(Q[0]-(%g),Q[1]-(%g),%g,%g,.40)'%cel[0]+''.join(',rrd(Q[0]-(%g),Q[1]-(%g),%g,%g,.40))'%c for c in cel[1:])
    m=osl(LANCH.replace('$dentro','max(%s-.006,Q[2]-1.085)'%dn).replace('$rel','-.007*linha(d,.022)*step(.5,Q[2])-.006*linha(Q[2]-.17,.018)*step(0,rrd(Q[0],Q[1],7.5,5.5,.9))'),'lanch',quina=.08)
    implicita(f,(-3.9,-3.05,-.06),(3.9,3.1,1.24),m,.042,16500)
    v=osl('cor=#FBF6EA*(1+.02*fbm(Q*2,2));rug=.55;alt=0;','veda');P=rr(W-.2,D-.2,.86,9);varre([(x,y,H+.005)for x,y in P],.045,v,k=8,fecha=True)
for nb,cb in(('base',CEL),('base_quatro',CEL4),('base_colunas',CEL3)):peca(nb,1024,64,tinta=True,baixo=.15,dist=1.1,forca=.16)(lambda cb=cb:base(cb))
YC=-D/2-.1
@peca('tampa',1024,64,tinta=True,baixo=1.,dist=.9,forca=.16)
def _():# origem na dobradica; oca: teto do vao em z=+.30, borda de baixo em z=-.03
    def f(p):
        x,y,z=p.T;y=y-YC;d2=rr2(x,y,W+.08,D+.08,.99);d=extr(d2,z+.03,.45,.17)
        cr=.018*np.clip(1-(x/3.2)**2,0,1)*np.clip(1-(y/2.2)**2,0,1);d=su(d,extr(rr2(x,y,W-1.0,D-1.0,.62),z-.25-cr,.226,.075),.05)
        for s in(-2,2):
            d=su(d,caixa(np.stack([x-s,y+D/2+.08,z],1),(0,0,.25),(.65,.11,.05),.045),.05)
            q=np.hypot(y-2.9,z+.02);d=su(d,np.hypot(np.maximum(q-.085,0),np.maximum(np.abs(x-s)-.195,0))-.035,.05)
        # vao de baixo com filete largo no teto, e canaleta para a vedacao
        a=rr2(x,y,7.02,5.12,.72)+.20;b=z-.30+.20;v=np.minimum(np.maximum(a,b),0)+np.hypot(np.maximum(a,0),np.maximum(b,0))-.20;d=ss(d,v,.07)
        return ss(d,np.hypot(rr2(x,y,W-.2,D-.2,.86),z+.035)-.055,.02)
    rel=('(-.0085*linha(rrd(Q[0],Q[1]+2.9,5.9,4.0,.50),.030)+.0055*sm(.02,-.02,rrd(Q[0],Q[1]+2.9,5.6,3.7,.42)))*step(Nn[2],-.5)*step(.2,Q[2])'
         '-.006*linha(rrd(Q[0],Q[1]+2.9,6.12,4.12,.42),.022)*step(.5,Nn[2])')
    m=osl(LANCH.replace('$dentro','max(rrd(Q[0],Q[1]+2.9,7.16,5.26,.79),Q[2]-.36)').replace('$rel',rel),'lanch',quina=.08)
    implicita(f,(-3.95,-6.0,-.2),(3.95,.2,.56),m,.040,13500)
@peca('trava',512,dist=.7)
def _():# origem no pino de baixo; em pe = fechada; frente para -Y
    m=osl('''float m=fbm(Q*1.3,3);float ri=fbm(vector(Q[0]*17,Q[1]*3,Q[2]*2.2),4);color c=#DE4A34*(1+.04*m);c=mix(c,#F0705A,quina*.35);cor=c;rug=.32+.10*sm(.15,.5,ri);alt=0;''','tr',quina=.05)
    def f(p):
        x,y,z=p.T;arco=.05*(1-((z-.62)/.65)**2)             # frente levemente bojuda
        d=extr(rr2(x,z-.62,1.165-.03*np.cos(np.clip(z,0,1.3)*4),1.3,.24),-y-.0+arco*.6-arco,.17,.075)
        d=su(d,capsula(p,(-.40,-.195,1.150),(.40,-.195,1.150),.092),.09)                              # aba para o dedo
        d=ss(d,elips(p,(0,-.33,.86),(.40,.215,.19)),.05)                                            # concha do polegar
        for h in(.28,.42,.56):d=su(d,capsula(p,(-.33,-.160,h),(.33,-.160,h),.034),.035)             # frisos
        d=su(d,capsula(p,(-.47,.0,.06),(.47,.0,.06),.075),.05)
        return su(d,caixa(p,(0,.075,1.185),(.54,.145,.06),.05),.05)                                  # gancho atras
    implicita(f,(-.68,-.40,-.08),(.68,.28,1.34),m,.026,6000)
