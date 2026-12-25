# A aveia: flocos de verdade, um por cima do outro, desenhados por numpy num retangulo de 6 x 2 unidades que fecha nas bordas.
# uso: blender -b -P blender/aveia.py
import os,sys;sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from imagem import *
W,H=1536,512;PX=W/6;g=np.random.default_rng(21);alt=np.full((H,W),-.2,'f4');cor=np.zeros((H,W,3),'f4');cor[:]=de_hex('#8A6636');rug=np.full((H,W),.8,'f4')
TOM=[de_hex(x)for x in('#F3E3BF','#EAD3A2','#DEBF86','#CFA866','#F7ECD2','#BE9150')]
fibra=ruido(H,W,30,10,3,.8);gr=ruido(H,W,90,30,4,.6)
def floco(cx,cy,a,L,B,z,tx,ty,c,seme=False):
    r=int(max(L,B)*1.25*PX)+2;iy=np.arange(int(cy*PX)-r,int(cy*PX)+r+1);ix=np.arange(int(cx*PX)-r,int(cx*PX)+r+1);dx=(ix/PX-cx)[None,:];dy=(iy/PX-cy)[:,None];u=dx*np.cos(a)+dy*np.sin(a);v=-dx*np.sin(a)+dy*np.cos(a)
    an=np.arctan2(v/B,u/L);k=1+(0 if seme else .10*np.sin(an*3+z*90)+.07*np.sin(an*5+z*170)+.04*np.sin(an*9+cx*70));d=np.hypot(u/L,v/B)/k;on=d<1
    if seme:h=z+.030*np.sqrt(np.clip(1-d*d,0,1))
    else:h=z+tx*u+ty*v+.012*np.sqrt(np.clip(1-d**4,0,1))-.010*np.exp(-(v/(.012+.006*np.sin(u*40+cx*9)))**2)*(np.abs(u)<L*.8)+.006*np.sin(u*28+cx*31)*np.clip(d,0,1)
    Y=iy%H;X=ix%W;at=alt[np.ix_(Y,X)];m=on&(h>at)
    if not m.any():return
    at=np.where(m,h,at);alt[np.ix_(Y,X)]=at;f=fibra[np.ix_(Y,X)];b=passo(.72,1.,d);vi=np.exp(-(v/.016)**2)*(np.abs(u)<L*.8)
    cc=c[None,None]*(1+.05*f+.04*gr[np.ix_(Y,X)])[...,None]
    if not seme:cc=mistura(cc,de_hex('#A87A3C'),b*.42);cc=mistura(cc,de_hex('#B98D52'),vi*.45);cc=mistura(cc,de_hex('#FFF6DF'),passo(.2,1.4,f)*.25)
    q=cor[np.ix_(Y,X)];q[m]=cc[m];cor[np.ix_(Y,X)]=q;q=rug[np.ix_(Y,X)];q[m]=.30 if seme else .78;rug[np.ix_(Y,X)]=q
N=1500
for i in range(N):
    t=i/N;L=g.uniform(.095,.140);floco(g.uniform(0,6),g.uniform(0,2),g.uniform(0,np.pi),L,L*g.uniform(.62,.80),-.12+.15*t+g.uniform(-.02,.02),g.normal(0,.22),g.normal(0,.26),TOM[g.choice(6,p=[.24,.24,.20,.12,.12,.08])])
for i in range(70):floco(g.uniform(0,6),g.uniform(0,2),g.uniform(0,np.pi),.050,.030,.035,0,0,de_hex(['#5B3A1E','#3C2A1A','#7A4E26'][i%3]),True) # linhaca
fundo=gauss(alt,14,volta=True);ao=np.clip(.92+(alt-fundo)*7.5,.30,1);cor=cor*np.clip(.55+.5*ao,0,1)[...,None]
n=(alt-alt.min())/(alt.max()-alt.min());salva(ARTE+'aveia.webp',cor,94);salva(ARTE+'aveia_normal.webp',normal_de(gauss(alt,.8,volta=True),PX*.62),95);salva(ARTE+'aveia_orm.webp',np.dstack([ao,rug,n]),93);print('AVEIA',cor.shape,round(float(alt.min()),3),round(float(alt.max()),3))
