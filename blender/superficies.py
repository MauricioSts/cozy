# Superficies que se repetem, so com numpy: madeira, azulejo, parede, tecido.  uso: blender -b -P blender/superficies.py -- [madeira azulejo parede tecido]
import os,sys;sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from imagem import *
import cairo as ca,math
SO=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [];faz=lambda n:not SO or n in SO
def rampa(x,pts):
    x=np.clip(x,0,1);k=np.array([p for p,_ in pts],'f4');c=np.stack([de_hex(h)for _,h in pts]);return np.dstack([np.interp(x,k,c[:,i])for i in range(3)]).astype('f4')
def grava(nome,cor,alt,rug,px,q=95,meia=True,ao=None):
    'alt em unidades; px pixels por unidade; normal e orm saem na metade da resolucao'
    if meia:
        a=metade(alt);r=metade(rug);px=px/2;o=metade(ao)if ao is not None else None
    else:a,r,o=alt,rug,ao
    salva(ARTE+nome+'.webp',cor,q);salva(ARTE+nome+'_normal.webp',normal_de(a,px),95);salva(ARTE+nome+'_orm.webp',np.dstack([np.ones_like(a)if o is None else o,r,a*0]),92);print('SUP',nome,cor.shape,flush=True)
# ---- madeira: 5 tabuas de 2.9 unidades em 36 x 14.5, periodica de verdade nos dois sentidos
if faz('madeira'):
    W,H=4096,1650;px=W/36;h=H//5;cor=np.zeros((H,W,3),'f4');alt=np.zeros((H,W),'f4');rug=np.zeros((H,W),'f4');g=np.random.default_rng(12)
    JUN=[(5.2,17.0,28.6),(0.8,12.9,23.8),(8.7,20.4,32.7),(3.1,15.2,26.4),(10.6,22.3,34.2)] # emendas por fileira
    TOM=[('#E2C196','#CBA273','#A98055'),('#DDB98B','#C59A6A','#A0774C'),('#E6C8A0','#D0AA7C','#AE875C'),('#D8B384','#BF9463','#9A7047'),('#E0BE92','#C89F71','#A57C52')]
    nb=0
    for f in range(5):
        for j,x0 in enumerate(JUN[f]):
            L=(JUN[f][(j+1)%3]-x0)%36;w=int(round(L*px));nb+=1;s=nb*17;x=(np.arange(w)/px)[None,:];y=((np.arange(h)+.5)/px)[:,None]
            wl=lambda fx,fy,k,e=1.:ruido(h,w,fx*L,fy*2.9,s+k,e)
            # tora: distancia ao miolo inclinado -> catedrais; ruidos largos entortam os aneis
            yc=g.uniform(-.6,3.5);dp=g.uniform(.5,1.6);inc=g.choice([-1,1])*g.uniform(.03,.10);torto=wl(.10,.35,1,2.2)*.16+wl(.35,.8,2,1.6)*.045
            yy=y+torto;prof=dp+inc*(x-L/2);nos=[]
            if nb%2==1:nos=[(g.uniform(.2,.8)*L,g.uniform(.7,2.2),g.uniform(.10,.17))]
            r=np.sqrt((yy-yc)**2+prof**2)
            dn=np.full((h,w),9.,'f4')
            for nx,ny,nr in nos:
                d=np.sqrt(((x-nx)*.42)**2+(yy-ny)**2);dn=np.minimum(dn,d/nr);r=r+.42*np.exp(-(d/(nr*2.6))**2)*np.sign(yy-ny+1e-4)*(1-np.exp(-(np.abs(yy-ny)/nr)**2))
            an=(r*g.uniform(4.6,6.2)+wl(.2,1.2,3,1.5)*.10)%1;tardio=np.where(an<.80,(an/.80)**2.2,1-passo(.80,1.,an))
            forca=.55+.45*passo(-1,1,wl(.12,.7,4,1.6))
            fio=wl(.9,26,5,.7);fio2=wl(2.2,60,6,.4);manch=wl(.10,.5,7,1.8)
            poro=np.clip(wl(3.2,48,8,.3)-1.35,0,1.2)*(.4+.6*tardio)
            v=.40+.13*manch-.30*(tardio-.35)*forca+.060*fio+.045*fio2
            a_,b_,c_=TOM[g.integers(5)];c=rampa(1-v+g.uniform(-.09,.09),[(.25,a_),(.62,b_),(1.05,c_)]);c=mistura(c,de_hex(c_)*.80,poro*.42)
            if nos:c=mistura(c,de_hex('#7E5634'),passo(1.15,.55,dn)*.72);c=mistura(c,de_hex('#8F6640'),np.exp(-((dn-1.15)/.22)**2)*.38)
            ht=-.0045*tardio*forca+.0016*fio+.0010*fio2-.007*poro+.004*wl(.15,.5,9,2)
            # borda gasta: arredonda e escurece de leve; fresta fina
            by=np.minimum(y,2.9-y)+.0035*wl(.8,1.5,10,1.8);bx=np.minimum(x,L-x)+.003*wl(1.5,3,11,1.8);bd=np.minimum(by,bx+.004);gasto=1-passo(0,.085,bd)
            ht=ht-.028*gasto**2;fr=1-passo(.008,.021,bd);ht=ht-.03*fr;c=mistura(c,c*np.array([.80,.74,.68],'f4'),gasto*.55);c=mistura(c,de_hex('#5E4029'),fr*.86)
            ru=.50+.05*manch+.10*tardio*forca-.05*fio*.5+.12*gasto+.25*fr
            col=(int(round(x0*px))+np.arange(w))%W;cor[f*h:(f+1)*h,col]=c;alt[f*h:(f+1)*h,col]=ht;rug[f*h:(f+1)*h,col]=ru
    # marcas de faca e de uso, bem de leve
    su=ca.ImageSurface(ca.FORMAT_A8,W,H);c=ca.Context(su);c.set_line_cap(1)
    for i in range(46):
        x,y=g.uniform(0,W),g.uniform(0,H);a=g.normal(.5,.5);l=g.uniform(.25,1.5)*px;c.set_source_rgba(0,0,0,g.uniform(.25,.9));c.set_line_width(g.uniform(1.0,2.0))
        for ox in(-W,0,W):
            for oy in(-H,0,H):c.move_to(x+ox,y+oy);c.curve_to(x+ox+l*.3*math.cos(a),y+oy+l*.3*math.sin(a)+4,x+ox+l*.6*math.cos(a),y+oy+l*.6*math.sin(a)+4,x+ox+l*math.cos(a),y+oy+l*math.sin(a));c.stroke()
    k=np.frombuffer(su.get_data(),np.uint8).reshape(H,su.get_stride())[:,:W].astype('f4')/255;cor=mistura(cor,cor*1.10,k*.55);alt=alt-.0045*k
    gr=ruido(H,W,2.2,1,77,2.);cor*=(1+.028*gr)[...,None];rug=rug+.05*ruido(H,W,5,2.4,78,1.6);grava('madeira',cor,alt,np.clip(rug,.36,.85),px)
# ---- azulejo pintado a mao: 4 x 4 em 7 unidades, almofadado, rejunte fosco
if faz('azulejo'):
    n=2048;t=n//4;px=n/7;g=np.random.default_rng(5);su=ca.ImageSurface(ca.FORMAT_ARGB32,n,n);c=ca.Context(su);c.set_line_cap(1);c.set_line_join(1)
    AZ,AC,OC=(.27,.49,.60),(.44,.66,.70),(.90,.67,.34)
    for oi in range(-1,5):
        for oj in range(-1,5):
            i,j=oi%4,oj%4;q=np.random.default_rng(100+i*4+j);c.save();c.translate((oi+.5)*t,(oj+.5)*t);c.scale(t/2,t/2);dz=lambda s=.012:q.normal(0,s)
            for k in range(4):
                c.save();c.rotate(k*math.pi/2+dz(.015))
                c.set_source_rgba(*AC,.78);c.arc(.98,.98,.56+dz(),math.pi,math.pi*1.5);c.set_line_width(.095+dz());c.stroke()
                c.set_source_rgba(*AZ,.85);c.arc(.98,.98,.43+dz(),math.pi,math.pi*1.5);c.set_line_width(.026+abs(dz(.006)));c.stroke()
                c.set_source_rgba(*AC,.80);c.move_to(0,.07);c.curve_to(.21+dz(),.17,.20+dz(),.37,0,.53+dz());c.curve_to(-.20+dz(),.37,-.21+dz(),.17,0,.07);c.fill()
                c.set_source_rgba(*AZ,.8);c.set_line_width(.022);c.move_to(0,.14);c.line_to(dz(),.40);c.stroke()
                c.set_source_rgba(*OC,.72);c.arc(.98,.98,.235+dz(),math.pi,math.pi*1.5);c.set_line_width(.085);c.stroke();c.restore()
            c.set_source_rgba(*OC,.9);c.arc(dz(),dz(),.060,0,7);c.fill();c.restore()
    a=np.frombuffer(su.get_data(),np.uint8).reshape(n,n,4).astype('f4')/255
    # mao tremida: desloca o desenho com ruido, e a tinta fica rala e escorrida nas pontas
    dx=ruido(n,n,14,14,1,2.4)*3.6;dy=ruido(n,n,14,14,2,2.4)*3.6;yy,xx=np.mgrid[0:n,0:n];a=gauss(a[(yy+dy).round().astype(int)%n,(xx+dx).round().astype(int)%n],1.1,volta=True);al=a[...,3];rgb=a[...,2::-1]/np.maximum(al,.01)[...,None]
    al=np.clip(al*(.80+.13*ruido(n,n,38,38,3,1.6)+.07*ruido(n,n,160,160,4,1.)),0,1)
    u=(xx%t+.5)/t*2-1;v=(yy%t+.5)/t*2-1;tj,ti=yy//t,xx//t;tom=g.normal(0,1,(4,4));tq=g.normal(0,1,(4,4));T_=tom[tj,ti];TQ=tq[tj,ti]
    bamb=.0035*ruido(n,n,10,10,6,2.4);d=.972+bamb-(np.maximum(np.maximum(np.abs(u),np.abs(v)),(np.abs(u)+np.abs(v)-(2*.972-.045))*.7071+.972));lx=ruido(n,n,90,90,8,1.);d=d-(np.clip(ruido(n,n,30,30,7,1.4)-2.35,0,1)*.05)
    # um azulejo lascado no canto
    las=np.hypot(u-.97,v-.97)-.17-.03*ruido(n,n,50,50,9,1.2);lm=((tj==1)&(ti==2));dl=np.where(lm,las,9.)
    peca_=passo(-.006,.012,d);alm=passo(0,.17,d);esm=np.stack([.945+.012*T_+.006*TQ,.930+.012*T_,.875+.012*T_-.014*TQ],-1);poca=ruido(n,n,9,9,10,2.)
    cr=esm*(1+.010*poca[...,None]);cr=mistura(cr,rgb,al*.86);cr=mistura(cr,cr*np.array([.90,.90,.88]),(1-alm)*.55);cr=mistura(cr,np.array([.80,.69,.55])*(1+.05*lx[...,None]),passo(.012,-.012,dl)*.92)
    rj=np.array([.80,.765,.69])*(1+.030*lx+.03*ruido(n,n,12,12,11,1.6))[...,None];cr=mistura(rj,cr,peca_);ht=.030*np.sin(np.clip(alm,0,1)*math.pi/2)*peca_+.0035*poca*alm+.0014*ruido(n,n,30,30,12,2)*alm-.012*(1-peca_)+.0015*lx*(1-peca_)-.012*passo(.02,-.03,dl)*peca_+T_*.003*peca_
    rg=.20+.03*poca+.05*al;rg=np.where(dl<0,.8,rg);rg=rg*peca_+.90*(1-peca_);grava('azulejo',np.clip(cr,0,1),ht,np.clip(rg,.1,1),px,ao=1-.35*(1-peca_)-.15*(1-alm)*peca_)
# ---- parede caiada: nuvens de cal, passadas largas de brocha na cor, relevo macio de reboco
if faz('parede'):
    n=1024;px=n/10;yy,xx=np.mgrid[0:n,0:n];m=ruido(n,n,1.6,1.6,1,2.2);lom=ruido(n,n,5,5,6,2.4);gr=ruido(n,n,16,16,8,2.0);f=ruido(n,n,120,120,5,.8)
    b1=ruido(n,n,2.5,16,2,1.6);b2=ruido(n,n,16,2.5,3,1.6);w=passo(-.8,.8,ruido(n,n,3,3,4,2.4));pinc=b1*w+b2*(1-w)
    v=.016*m+.009*pinc+.008*lom+.003*f;c=np.array([.945,.905,.835])*(1+v[...,None]);c=mistura(c,np.array([.915,.855,.765]),passo(.6,2.4,m)*.35)
    fur=np.clip(ruido(n,n,30,30,7,1.6)-3.0,0,1);grava('parede',np.clip(c-.05*fur[...,None],0,1),.010*lom+.0022*gr+.00022*f-.010*fur,np.clip(.90+.02*pinc,.7,1),px,meia=False)
# ---- tecido: trama simples de algodao, 64 fios por lado
if faz('tecido'):
    n=1024;K=64;yy,xx=np.mgrid[0:n,0:n]/n*K;wx=ruido(n,n,7,7,1,1.8)*.10;wy=ruido(n,n,7,7,2,1.8)*.10;x=xx+wx;y=yy+wy;cx=x%1-.5;cy=y%1-.5;par=((np.floor(x)+np.floor(y))%2)
    gx=ruido(n,n,2,40,3,.6);gy=ruido(n,n,40,2,4,.6)
    urd=np.sqrt(np.clip(1-(cx/(.47+.03*gy))**2,0,1))*(.60+.40*np.cos(cy*math.pi)*np.where(par==0,1,-.7));tra=np.sqrt(np.clip(1-(cy/(.47+.03*gx))**2,0,1))*(.60+.40*np.cos(cx*math.pi)*np.where(par==1,1,-.7));alt=np.maximum(urd,tra);cima=urd>tra
    fib=np.where(cima,ruido(n,n,190,60,5,.3),ruido(n,n,60,190,6,.3));alt=gauss(alt+.05*fib,.8,volta=True);fio=np.where(cima,gy,gx);c=.52+.20*(alt-alt.mean())+.022*fio+.018*fib
    salva(ARTE+'tecido_normal.webp',normal_de(alt*.42,n/K),95);salva(ARTE+'tecido_cor.webp',c,95);print('SUP tecido media',c.mean())
