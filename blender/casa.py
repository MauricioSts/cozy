# Pecas da casa: geladeira, janela, prateleira, potes, roupas e enfeites. Frente = -Y do Blender (+Z do Godot).
from forno import *
from materiais import *
from materiais import madeira,plastico,esm,cromo,ceramica
_torno=torno
def torno(pf,m,n=72,*a,**k): # objetos de fundo: perfil enxuto e menos gomos, sem mudar a silhueta
    return _torno(enxuga(pf,.0024,.30 if k.get('def_')or k.get('masc')else .60),m,min(n,48),*a,**k)
FR=(math.pi/2,0,0) # deita o prisma: extrusao aponta para a frente
def frente(pts,h,m,x=0,y=0,z=0,**k):
    'prisma no plano XZ; y = profundidade de onde comeca, extruda para a frente (-Y)'
    return macio(pts,h,m,loc=(x,y,z),rot=FR,**k)
@peca('geladeira',1024,dist=2.5)
def _():
    e=esm('#F5EAC8',.20,.5,quina=.12);cr=cromo();bor=osl('cor=#8D8574;rug=.8;','bor')
    frente(rr(8.9,14.5,1.45,12),1.95,e,0,1.6,7.65,b=.10,b2=.45,seg=6,aneis=3,peso=.5)       # corpo: y 1.6 -> -.35
    frente(rr(8.6,14.2,1.35,10),.16,bor,0,-.32,7.65,b=.02,seg=2,aneis=2)                    # borracha
    frente(rr(9.0,14.55,1.50,14),.36,e,0,-.44,7.72,b=.30,b2=.05,seg=8,aneis=5)              # porta: frente em y=-.8
    for x in(-3.4,3.4):macio(rr(1.1,.9,.3,6),.5,osl('cor=#55514A;rug=.7;','pe'),b=.08,seg=2,loc=(x,.4,0),peso=.4)
    # friso cromado, abaixo da area dos desenhos
    varre([(-4.32,-.80,2.05),(4.32,-.80,2.05)],.085,cr,k=12,seco=lambda a,t:(math.cos(a)*.75,math.sin(a)*1.25))
    varre([(-4.32,-.80,1.78),(4.32,-.80,1.78)],.045,cr,k=8)
    # puxador: barra curva com dois apoios, a esquerda
    pts=curva([(-4.02,-.72,6.9),(-4.02,-1.12,7.35),(-4.02,-1.30,8.6),(-4.02,-1.30,9.6),(-4.02,-1.12,10.85),(-4.02,-.72,11.3)],8);varre(pts,lambda t:.15+.045*math.sin(math.pi*t),cr,k=16,seco=lambda a,t:(math.cos(a)*1.25,math.sin(a)*.8),cima=(0,-1,0))
    for z in(6.95,11.25):o=torno(bez([(0,.12),(.20,.12,.07),(.27,0,.05),(.27,-.05)][::-1],4),cr,24,loc=(-4.02,-.80,z),rot=FR)
    o=torno(bez([(.42,-.02),(.42,.05,.05),(0,.08)],5),cr,40,loc=(0,-.80,14.15),rot=FR,esc=(1.5,1,.55))
TINTA='''
float m=fbm(Q*.9,3);float pin=fbm(vector($g),3);float cl=fbm(Q*1.9+vector(5),4);float am=quina*.60+.46*cl+.14*sn(Q*8);float las=sm(.50,.54,am);float bor=sm(.42,.50,am);
float fio=fbm(vector($g)*2.2,3);color mad=mix(#C99C68,#9C6E42,.5+fio);color c=$c*(1+.045*m+.035*pin);c=mix(c,$c*.86,bor*.5);cor=mix(c,mad,las);rug=mix(.42+.06*pin,.8,las);alt=.0045*pin+.003*fbm(Q*2,2)-.012*las+.004*fio*las;'''
def tinta(c,g='Q[0]*1.2,Q[1]*14,Q[2]*14',quina=.10):return osl(TINTA,'tinta',quina=quina,c=c,g=g)
def moldura(w,h,pf,m,r=.0,peso=1.,nome='mold'):
    'moldura retangular com cantos em meia-esquadria. pf: (d para fora do vao, y para frente)'
    vs=[];fs=[];L=[];k=len(pf)
    for sx,sz in((1,1),(-1,1),(-1,-1),(1,-1)):
        a=[]
        for d,y in pf:a.append(len(vs));vs.append((sx*(w/2+d),-y,sz*(h/2+d)))
        L.append(a)
    ix=[]
    for i in range(4):
        a,b=L[i],L[(i+1)%4]
        for j in range(k):fs.append((a[j],a[(j+1)%k],b[(j+1)%k],b[j]));ix.append(i%2)
    o=malha(vs,(fs,ix),m,nome,peso=peso,vira=True);o.data.set_sharp_from_angle(angle=.6);return o
@peca('janela',1024,dist=1.5)
def _():
    c='#F2EBDA';h=tinta(c);v=tinta(c,'Q[0]*14,Q[1]*14,Q[2]*1.2');pf=bez([(0,-.45),(.0,.12,.05),(.10,.20,.04),(.16,.20,.03),(.22,.34,.10),(.44,.38,.12),(.60,.30,.10),(.60,-.45)],5)
    moldura(16.4,10,pf[::-1],[h,v])
    s=lambda a,t:(math.copysign(abs(math.cos(a))**.6,math.cos(a)),math.copysign(abs(math.sin(a))**.6,math.sin(a)))
    varre([(0,0,-5.05),(0,0,5.05)],.14,v,k=20,seco=s,topo=False);varre([(-8.25,.0,1.6),(8.25,0,1.6)],.11,h,k=20,seco=s,topo=False)
    # travessa de baixo da folha: fecha o vao entre a paisagem e o peitoril
    varre([(-8.25,0,-4.79),(8.25,0,-4.79)],.15,h,k=24,seco=lambda a,t:(s(a,t)[0],s(a,t)[1]*1.55),topo=False)
    for x in(-1,1):varre([(x*4.1,0,1.6),(x*4.1,0,5.05)],.075,v,k=14,seco=s,topo=False)
    # peitoril fundo com pingadeira e testeira embaixo
    macio(rr(18.9,2.05,.22,6),.42,h,b=.16,b2=.10,seg=5,loc=(0,-.575,-5.42),aneis=3);frente(rr(17.8,.55,.08,4),.30,h,0,.0-.02,-5.68,b=.07,seg=3,aneis=2)
    varre([(8.0,-.44,-.6),(8.0,-.62,-.6)],.09,cromo('#C8A24E',.3),k=12);varre(curva([(8.0,-.60,-.62),(8.0,-.66,-.4),(8.02,-.62,-.05)],5),.06,cromo('#C8A24E',.3),k=10)
@peca('prateleira',512,dist=1.2)
def _():
    m=madeira('#C99763','#94623A',s=3,h=1.4,quina=.08);n=madeira('#B98550','#855430',e='Q[2],Q[0],Q[1]',s=9,k=7,quina=.05)
    p=[(-4.5,0),(-4.5,-1.35),(-4.25,-1.6),(4.25,-1.6),(4.5,-1.35),(4.5,0)];q=[]
    for i,(x,y)in enumerate(p):q.append((x,y))
    q=[(a[0]+(b[0]-a[0])*t/6,a[1]+(b[1]-a[1])*t/6)for a,b in zip(p,p[1:]+p[:1])for t in range(6)];macio(q,.26,m,b=.085,b2=.085,seg=5,loc=(0,0,-.26),aneis=3)
    s=lambda a,t:(math.copysign(abs(math.cos(a))**.55,math.cos(a))*.85,math.copysign(abs(math.sin(a))**.55,math.sin(a))*1.15)
    for x in(-3.2,3.2):
        varre([(x,-.13,-.30),(x,-.13,-1.75)],.13,n,k=16,seco=s,cima=(0,-1,0));varre([(x,-.05,-.37),(x,-1.38,-.37)],.11,n,k=16,seco=s)
        varre(curva([(x,-.16,-1.62),(x,-.42,-1.28),(x,-.62,-.92),(x,-.92,-.60),(x,-1.28,-.42)],7),lambda t:.095+.02*math.sin(math.pi*t),n,k=14,seco=s)
        o=ball(lambda p:p*.125,18,12);add(o,'b',n,(x,-.13,-1.86))
    for x in(-3.2,3.2):o=torno(bez([(.055,0),(.055,.02,.015),(0,.028)],3),cromo('#B9A88A',.35),14,loc=(x,-.26,-1.0),rot=FR)
# ---- potes de mantimento: conteudo pintado atras de um vidro liso
VIDRO='''
float a=atan2(Q[1],Q[0]);float x=a*.80*$k,y=Q[2]*$k;float niv=$n+.030*sn(vector(a*2.3,1,$s))+.015*sn(vector(a*7,2,$s));float dentro=sm(.012,-.012,Q[2]-niv);float fora=sm(.0,.10,Q[2]-.02);
float h,id,gu,gv;graos(x+3.1,y+1.7,$L,$W,h,id,gu,gv);color g;$recheio
float fundo=sm(.02,.40,h);g=g*mix($esc,1.0,fundo);
color vazio=mix(#CBD8CE,#E6ECE2,sm(niv,2.1,Q[2])+.15*sn(vector(a*3,Q[2]*2,2)));vazio=mix(vazio,g*.9+color(.05),.25*sm(.25,.0,Q[2]-niv));
color c=mix(vazio,g,dentro);c=mix(c,#DCE9DF,sm(.10,.02,Q[2])*.75);c=mix(c,#F4F8F0,linha(Q[2]-niv,.020)*.35);
/* reflexo macio da janela pintado no vidro */
float br=sm(.20,.10,fabs(a+2.05))*sm(.25,.5,Q[2])*sm(1.95,1.6,Q[2])*.30;c=mix(c,#FFFFFF,br*.55);cor=c;rug=.10;alt=0;'''
ARROZ='g=mix(#EADFC4,#FFFBEE,.35+.65*h);g=mix(g,#D9C79E,sm(.5,1,id)*.25);'
FEIJ='g=mix(#241A1D,#54424A,sm(.2,1.1,h));g=mix(g,#A8979C,sm(.42,.0,hypot(gu+.25,(gv-.38)*1.2))*.62);g=mix(g,#E8DFD0,sm(.16,.06,hypot(gu*.9,(gv-.80)*1.3))*step(.35,id)*.8);'
FUSI='float tw=sin(gu*13+gv*2.2);g=mix(#D29A3E,#F6D27E,sm(-.8,.7,tw)*.75+.25*h);g=mix(g,#A86F22,sm(.55,1,fabs(gv))*.5);'
def pote_m(n,corpo,L,W,k,niv,tampa,esc):
    m=osl(VIDRO,'vid',esc=esc,recheio=corpo,L=L,W=W,k=k,n=niv,s=n*3+1)
    pf=bez([(0,.0),(.70,.0,.10),(.80,.14,.12),(.80,1.72,.16),(.70,1.98,.10),(.70,2.06)],8);torno(fino(pf,.16),m,56)
    if tampa=='rolha':
        r=osl('float d1,d2,id;cel(Q*9,1,d1,d2,id);float p=poco(Q*8,.10,.40,.5);color c=mix(#C99F6C,#E0BE8E,.5+fbm(Q*4,3));c=mix(c,#A67A48,step(.7,id)*.35);c=mix(c,#7E5732,p*.6);cor=c;rug=.86;alt=-.022*p+.006*fbm(Q*9,3);','rolha');torno(bez([(.0,1.98),(.70,1.98,.02),(.73,2.10,.03),(.76,2.36,.07),(.70,2.40,.05),(0,2.415)],6),r,56)
    else:
        e=esm(tampa,.24,1,s=n+2,quina=.06);torno(bez([(.66,2.0),(.76,2.0,.02),(.78,2.05,.03),(.78,2.20,.09),(.60,2.27,.10),(.18,2.29,.03),(0,2.29)],6),e,56);o=torno(bez([(.10,2.27),(.09,2.31,.03),(.15,2.36,.05),(.10,2.42,.05),(0,2.42)],5),e,28)
        varre([(.785*math.cos(i/56*TAU),.785*math.sin(i/56*TAU),2.03)for i in range(56)],.028,e,k=8,fecha=True)
peca('mantimento0',512,dist=.8)(lambda:pote_m(0,ARROZ,.86,.27,8.0,1.62,'rolha',.74));peca('mantimento1',512,dist=.8)(lambda:pote_m(1,FEIJ,.74,.47,5.2,1.40,'#C9523E',.30));peca('mantimento2',512,dist=.8)(lambda:pote_m(2,FUSI,1.0,.34,2.9,1.72,'#5E9BA3',.55))
ESMB='''
float m=fbm(Q*1.4,3);float bo=Q[2]+.012*sn(Q*3.5);float az=sm($z-.012,$z+.012,bo);float cl=.5*fbm(Q*3.2+vector($s),4)+.5;float pe=sm(.70,.75,cl+.18*az-.05+.10*sn(Q*9))*sm($z-.10,$z+.02,Q[2]);float bd=sm(.64,.71,cl+.18*az-.05+.10*sn(Q*9))*sm($z-.10,$z+.02,Q[2]);
float pt=poco(Q*4.2+vector($s),.05,.12,.12);color c=$c*(1+.04*m);c=mix(c,$b,az);c=mix(c,#2E3440,bd*.35);c=mix(c,#33363C,pe);c=mix(c,#6B5A50,pt*.6);cor=c;rug=mix(.16+.04*m,.6,pe);alt=-.010*pe;'''
@peca('caneca',512,dist=1.)
def _():
    m=osl(ESMB,'esmalte',c='#F6F1E4',b='#2F5F96',z=1.28,s=4);torno(fino(bez([(0,0),(.60,0,.09),(.68,.12,.08),(.69,1.30,.02),(.735,1.345,.035),(.70,1.39,.03),(.64,1.34,.03),(.63,.14,.09),(.52,.07,.05),(0,.07)],6),.12),m,60)
    varre(curva([(.66,0,1.12),(.98,0,1.17),(1.13,0,.86),(1.02,0,.50),(.67,0,.30)],8),lambda t:.075+.02*abs(2*t-1)**3,osl(ESMB,'asa',c='#F6F1E4',b='#2F5F96',z=9,s=2),k=16,seco=lambda a,t:(math.cos(a)*1.35,math.sin(a)*.75),cima=(0,0,1))
PRATO='''
float r=hypot(Q[0],Q[1]);float m=fbm(Q*1.0+vector($s),4);float w=.012*sn(vector(Q[0]*2.2,Q[1]*2.2,$s));color c=#F5EEDF*(1+.035*m);float cima=sm(-.1,.3,Nn[2]);
c=mix(c,$c,sm(1.60,1.625,r+w));c=mix(c,$c,linha(r+w-1.42,.020)*.85);cor=c;rug=.18+.05*m;alt=0;'''
@peca('pratos',512,dist=1.)
def _():
    for i,(c,dx,dy)in enumerate((('#5F9DA6',0,0),('#D98E4A',.03,-.02),('#5F9DA6',-.035,.02),('#C9604A',.02,.03))):
        torno(bez([(0,.03),(.82,.03,.03),(.88,0,.02),(.96,0,.02),(1.02,.05,.05),(1.30,.14,.12),(1.72,.30,.03),(1.755,.335,.03),(1.70,.355,.04),(1.28,.205,.14),(.95,.105,.10),(0,.10)],2),osl(PRATO,'pr',c=c,s=i*3+1),52,loc=(dx,dy,i*.155),rot=(0,0,i*1.3),peso=1 if i==3 else .7)
@peca('utensilios',512,dist=1.)
def _():
    m=osl('float m=fbm(Q*1.3,4);float z=Q[2]+.03*sn(vector(Q[0]*2,Q[1]*2,1));float a=atan2(Q[1],Q[0]);float esc=sm(.62,.66,z+.05*sn(vector(a*3,0,1)));color c=mix(#C98F62,#F1E7D2,esc);float p=poco(Q*5,.05,.16,.4);c=mix(c,#7C5434,p*.5*esc);c=mix(c,#6E9FA0,linha(z-1.32,.055)*.85);c=mix(c,#6E9FA0,linha(z-1.18,.016)*.8);cor=c*(1+.05*m);rug=mix(.75,.24,esc)+.05*m;alt=.006*sin(Q[2]*42+m)*.35+.006*esc+.004*fbm(Q*2.4,3);','jarro')
    torno(fino(bez([(0,0),(.58,0,.08),(.70,.18,.25),(.79,.80,.40),(.70,1.45,.12),(.76,1.62,.05),(.71,1.68,.04),(.64,1.60,.05),(.62,1.42,.12),(.66,.8,.3),(.55,.2,.15),(0,.18)],7),.18),m,44)
    w1=madeira('#D8AA72','#A87442',e='Q[2],Q[0],Q[1]',s=2,quina=.03);w2=madeira('#B47E4C','#83532D',e='Q[2],Q[0],Q[1]',s=7,quina=.03)
    def olha(d,gira=0):
        z=d;y=V((math.sin(gira),-math.cos(gira),0));y=(y-z*y.dot(z)).normalized();x=y.cross(z);return Matrix((x,y,z)).transposed().to_4x4()
    def colher(b,t,m,w,gira,oco=True):
        b=V(b);t=V(t);d=(t-b).normalized();varre([b+(t-b)*i/8 for i in range(9)],lambda q:.062-.010*math.sin(q*math.pi),m,k=12)
        f=lambda p:V((p.x*w*(1+.0*p.z),(p.y*.10 if p.y<0 else p.y*.10-.085*max(0,1-1.25*(p.x*p.x+p.z*p.z))),p.z*w*1.42));o=add(ball(f,20,13),'c',m);o.matrix_world=Matrix.Translation(t+d*w*1.15)@olha(d,gira)
    colher((.10,.15,.25),(-.62,.12,3.05),w1,.27,-.25);colher((-.12,-.05,.25),(.34,.34,3.35),w2,.26,.2)
    # espatula com fenda
    b,t=V((.15,-.1,.25)),V((.80,-.12,2.75));d=(t-b).normalized();varre([b,b.lerp(t,.5),t],.058,w1,k=12);M=Matrix.Translation(t-d*.05)@olha(d,.25)
    f=lambda p:ss(extr(poli2([(-.10,0),(.10,0),(.27,.30),(.29,1.0),(-.29,1.05),(-.27,.30)])(p[:,[0,2]])-.03,p[:,1]+.035,.07,.03),capsula(p*np.array([1,.0,1],'f4'),(0,0,.45),(0,0,.80),.05),.03)
    o=implicita(f,(-.42,-.08,-.1),(.42,.08,1.2),w1,.026,1500);o.matrix_world=M
    # batedor de arame
    b,t=V((-.10,.12,.3)),V((-.20,-.42,2.35));d=(t-b).normalized();cr=cromo(r=.22);varre([b,b.lerp(t,.6),t],lambda q:.065+.012*math.sin(q*9),w2,k=12);M=Matrix.Translation(t)@d.to_track_quat('Z','Y').to_matrix().to_4x4()
    for i in range(4):
        a=i/4*math.pi;P=[M@V((r*math.cos(a),r*math.sin(a),z))for r,z in[(.03,-.02),(.10,.25),(.24,.62),(.27,.86),(.17,1.07),(0,1.14),(-.17,1.07),(-.27,.86),(-.24,.62),(-.10,.25),(-.03,-.02)]];varre(curva(P,3),.016,cr,k=5)
LARANJA='float p=poco(Q*13,.12,.40,.8);float m=fbm(Q*1.8+vector($s),3);color c=mix(#EC8420,#FBAA3C,.5+m);c=mix(c,#C9661A,p*.35);c=mix(c,#8F9A3E,sm(.10,.02,length(Q-point($t)))*.8);cor=c;rug=.42+.1*p;alt=-.006*p+.004*fbm(Q*3,2);'
@peca('fruteira',512,dist=1.)
def _():
    ces=osl('float a=atan2(Q[1],Q[0]);float f=fbm(vector(a*30,Q[2]*4,1),3);float g=fbm(vector(a*5,Q[2]*28,hypot(Q[0],Q[1])*12),3);color c=mix(#B98449,#E0B77C,.5+.7*g);c=mix(c,#8A5A2E,sm(.05,.6,-M[0]));c=mix(c,#EBCB94,sm(.4,1,M[0])*.4);cor=c;rug=.72+.08*g;alt=.008*g+.003*f;','vime')
    A,Z=80,20;vs=[];ma=[]
    def raio(z):return 1.35+.62*math.sin(min(1,z/1.05)*math.pi/2)
    ZL=(Z,7)
    for lado in(0,1):
        for k in range(ZL[lado]+1):
            z=k/ZL[lado]*1.05;fila=k/2.0
            for i in range(A):
                a=i/A*TAU;o=math.sin(a*20)*(1 if int(fila)%2 else -1)*abs(math.sin(math.pi*(fila%1)))**.5;r=raio(z)+(.045*o if not lado else -.10+.045*o);vs.append((r*math.cos(a),r*math.sin(a),z if not lado else z+.05));ma.append((o if not lado else .15,0,0))
    fs=[]
    for lado in(0,1):
        for k in range(ZL[lado]):
            for i in range(A):b_=lado*(Z+1)*A+k*A;q=(b_+i,b_+(i+1)%A,b_+A+(i+1)%A,b_+A+i);fs.append(q if not lado else q[::-1])
    malha(vs,fs,ces,masc=ma);torno([(1.36,0),(1.0,.0),(0,0)][::-1]and[(0,.0),(1.0,.0),(1.38,.02)],ces,48,peso=.3);torno([(1.30,.07),(0,.07)],ces,48,peso=.4)
    for f in(0,math.pi):
        n=92;varre([((1.93+.055*math.cos(i/n*TAU*15+f))*math.cos(i/n*TAU),(1.93+.055*math.cos(i/n*TAU*15+f))*math.sin(i/n*TAU),1.07+.055*math.sin(i/n*TAU*15+f))for i in range(n)],.064,ces,k=6,fecha=True,masc=lambda p:(.6,0,0))
    # laranjas
    for (x,y,z,r,s)in((-.72,-.42,.86,.66,1),(.05,.72,.84,.64,5)):
        t=V((.25,-.3,1)).normalized()*r;o=add(ball(lambda p:p*r*(1-.05*math.exp(-((p-t/r).length/.12)**2)),26,17),'l',osl(LARANJA,'lar',s=s,t='%f,%f,%f'%(x+t.x*.95,y+t.y*.95,z+t.z*.95)),(x,y,z));add(ball(lambda p:V((p.x*.05,p.y*.05,p.z*.03)),10,6),'c',osl('cor=#6E7A35;rug=.8;','cb'),V((x,y,z))+t*.955)
    # penca de bananas
    ban=osl('float t=M[0];float a=M[1];float m=fbm(Q*2.2,3);color c=mix(#EFB92E,#FBD757,.5+m);c=mix(c,#B9B544,sm(.17,.06,t)*.6+sm(.90,.97,t)*.3);c=mix(c,#5C4322,sm(.965,.985,t)+sm(.03,.012,t));float man=sm(.34,.5,fbm(Q*7+vector(3),3));c=mix(c,#8A5E28,man*.65);c=mix(c,#D9A028,pow(fabs(cos(a*2.5)),14)*.45);cor=c;rug=.46+.06*m;alt=.004*fbm(Q*4,2);','ban')
    pz=V((1.25,.72,1.55))
    for i in range(4):
        a=-2.55+i*.30;d=V((math.cos(a),math.sin(a),0));l=V((-d.y,d.x,0));q=[pz+d*x+l*(i-1.5)*(.05+.10*x)+V((0,0,z))for x,z in((0,0),(.25,-.02),(.75,-.10+.02*i),(1.35,-.36+.02*i),(1.85,-.60),(2.05,-.68))]
        q=[pz+d*x+l*(i-1.5)*(.06+.16*math.sin(min(1,x/1.6)*1.57))+V((0,0,z))for x,z in((0,0),(.22,.06),(.70,.10),(1.30,-.04),(1.85,-.36),(2.12,-.58))]
        P=curva(q,4);n=len(P);o=varre(P,lambda t:.07+.20*max(0,math.sin(math.pi*min(1,max(0,(t-.10)/.88))))**.45 if t<.965 else .055,ban,k=12,seco=lambda a,t:(math.cos(a)*(1+.05*math.cos(5*a)),math.sin(a)*(1+.05*math.cos(5*a))))
        nv=len(o.data.vertices)//12;at=o.data.attributes.new('masc','FLOAT_VECTOR','POINT');at.data.foreach_set('vector',np.array([(min(1,max(0,(v//12-4)/(n-1))),v%12/12*TAU,0)for v in range(len(o.data.vertices))],'f4').ravel())
    # caju: fruto e castanha
    cj=osl('float z=M[0];float m=fbm(Q*2,3);color c=mix(#F2A03A,#DE4A2C,sm(-.5,.6,z+.35*m));c=mix(c,#F8C860,poco(Q*9,.05,.16,.5)*.5);cor=c;rug=.26;alt=.004*fbm(Q*2.5,2);','caju');ct=osl('float m=fbm(Q*6,3);cor=mix(#6E6A4A,#9A9468,.5+m);rug=.5;alt=.006*m;','cast')
    R_=Matrix.Translation((.72,-.72,1.02))@Matrix.Rotation(1.2,4,'Y')@Matrix.Rotation(.5,4,'X');o=add(ball(lambda p:V((p.x*(.40-.07*p.z),p.y*(.40-.07*p.z),p.z*.56)),26,18),'cj',cj);at=o.data.attributes.new('masc','FLOAT_VECTOR','POINT');at.data.foreach_set('vector',np.array([(v.co.z/.56,0,0)for v in o.data.vertices],'f4').ravel());o.matrix_world=R_
    o=varre(curva([(-.20,0,.60),(-.08,0,.70),(.10,0,.70),(.20,0,.56)],5),lambda t:.12+.05*math.sin(math.pi*t),ct,k=14);o.matrix_world=R_
@peca('chaleira',512,dist=1.)
def _():
    e=esm('#4F8F96',.18,.8,f='#2C3036',s=4,quina=.06);cr=cromo(r=.25);w=madeira('#B47E4C','#7C4C28',s=5,quina=.03);C_='#4F8F96'
    torno(fino(bez([(0,.0),(1.18,.0,.12),(1.45,.28,.35),(1.52,.85,.55),(1.18,1.55,.40),(.72,1.78,.10),(.70,1.80)],7),.30),e,60)
    torno(bez([(.74,1.76),(.76,1.80,.03),(.70,1.86,.05),(.40,1.99,.20),(0,2.04)],6),e,56);torno(bez([(.10,2.0),(.07,2.10,.04),(.15,2.18,.06),(.13,2.30,.07),(0,2.33)],6),w,28);varre([(.745*math.cos(i/60*TAU),.745*math.sin(i/60*TAU),1.795)for i in range(60)],.030,cr,k=8,fecha=True)
    f=lambda p:su(capsula(p,(-1.15,0,.70),(-1.86,0,1.34),.30,.17),capsula(p,(-1.86,0,1.34),(-2.12,0,1.68),.165,.125),.10)
    f2=lambda p:ss(f(p),capsula(p,(-1.95,0,1.45),(-2.35,0,1.97),.085,.11),.03);implicita(f2,(-2.42,-.42,.3),(-.9,.42,2.0),e,.03,2200)
    varre(curva([(1.02,0,1.58),(1.16,0,2.2),(.72,0,2.92),(0,0,3.12),(-.72,0,2.92),(-1.16,0,2.2),(-1.02,0,1.58)],7),.060,cr,k=12,seco=lambda a,t:(math.cos(a)*1.3,math.sin(a)*.8),cima=(1,0,0))
    varre(curva([(.62,0,2.98),(.32,0,3.09),(0,0,3.12),(-.32,0,3.09),(-.62,0,2.98)],6),lambda t:.125+.03*math.sin(math.pi*t),w,k=18,cima=(0,0,1))
    for x in(-1,1):add(ball(lambda p:V((p.x*.10,p.y*.13,p.z*.13)),16,12),'re',cr,(x*1.03,0,1.58))
PANO='''
float pu=Q[0],pv=M[0];float tra=.5+.5*sin(pu*150)*sin(pv*150);float m=fbm(vector(pu,pv,1)*1.6,3);float f1=fbm(vector(pu*40,pv*3,2),2),f2=fbm(vector(pu*3,pv*40,3),2);color c=#F6EEDD*(1+.03*m+.05*f1+.05*f2);
float d=pv+.008*sn(vector(pu*4,0,1));float l=0;l=max(l,sm(.085,.075,fabs(d-2.45)));l=max(l,sm(.030,.022,fabs(d-2.66)));l=max(l,sm(.030,.022,fabs(d-2.24)));l=max(l,sm(.035,.025,fabs(fabs(pu)-.62))*.9);c=mix(c,$c,l*(.82+.12*tra));cor=c*(.93+.07*tra);rug=.92;alt=.0045*tra+.005*fbm(vector(pu*2,pv*2,4),3);'''
@peca('pano_prato',512,dist=1.)
def _():
    w=madeira('#C99763','#94623A',s=2,quina=.03);varre([(-1.0,-.20,-.09),(1.0,-.20,-.09)],.075,w,k=16)
    for x in(-.93,.93):varre([(x,0,-.09),(x,-.20,-.09)],.062,w,k=14);o=torno(bez([(.13,0),(.13,.05,.03),(0,.06)],4),w,24,loc=(x,0,-.09),rot=FR)
    U,Vn=32,52;vs=[];lo=[];g=lambda x,v:.105*math.sin(x*5.6+.7*math.sin(v*1.1))*min(1,v/1.0)**.8+.045*math.sin(x*11+v*.8)*min(1,v/1.6)
    def lado(esp):
        for j in range(Vn+1):
            v=j/Vn*5.4-2.05                    # v<0: pano de tras; 0: em cima do varao; v>0: frente
            for i in range(U+1):
                x=(i/U-.5)*1.74;e=esp;R=.082+e
                if abs(v)<.13:a=v/.13*math.pi/2;y=-.20-R*math.sin(a);z=-.09+R*math.cos(a);xx=x
                else:
                    s=1 if v>0 else -1;d=abs(v)-.13;y=-.20-s*(R+(.02*min(1,d)))-(g(x,d)+.05*min(1,d/1.5) if s>0 else .35*g(x+1,d));z=-.09-d*1.0;xx=x*(1-.045*min(1,d/1.5)*math.sin(min(1,d/3)*math.pi))+.012*math.sin(d*2.1)
                    if s<0:y=min(y,-.044+e)
                    z+=.02*math.sin(x*3+1)*min(1,d/2.5)
                vs.append((xx,y,z));lo.append((x,0,0))
    ma=[];lado(.030);lado(.0);n=(U+1)*(Vn+1);fs=[]
    for k in(0,1):
        for j in range(Vn):
            for i in range(U):a=k*n+j*(U+1)+i;q=(a,a+1,a+U+2,a+U+1);fs.append(q[::-1] if k==0 else q)
    for j in range(Vn):
        for i in(0,U):a=j*(U+1)+i;q=(a,a+U+1,a+U+1+n,a+n);fs.append(q if i==0 else q[::-1])
    for i in range(U):
        for j in(0,Vn):a=j*(U+1)+i;q=(a,a+1,a+1+n,a+n);fs.append(q[::-1] if j==0 else q)
    malha(vs,fs,vira=True,m=osl(PANO,'pano',c='#C8584A'),loc=lo,masc=[((j/Vn*5.4-2.05)if j/Vn*5.4>2.05 else 2.6+(j/Vn*5.4-2.05)*.5,0,0)for k in(0,1)for j in range(Vn+1)for i in range(U+1)])
@peca('luminaria',512,dist=1.5,baixo=.9)
def _():
    e=esm('#3F8A83',.20,.7,s=3,f='#DDD8C8',quina=.05);i=osl('float m=fbm(Q*1.1,3);cor=#FFF1D0*(1+.03*m);rug=.30;','dentro');cr=cromo('#C8A24E',.28)
    torno(fino(bez([(1.46,-1.92),(1.50,-1.90,.02),(1.50,-1.86,.02),(1.44,-1.80,.03),(1.30,-1.34,.35),(.78,-.86,.30),(.34,-.62,.10),(.30,-.44,.04),(.22,-.40)],6),.25),e,60)
    torno(fino(bez([(.20,-.70),(.36,-.70,.06),(.76,-.92,.30),(1.26,-1.38,.35),(1.40,-1.84,.03),(1.46,-1.92)],6),.25),i,60)
    torno(bez([(.23,-.42),(.23,-.20,.05),(.12,-.12,.05),(.06,-.08,.02),(.045,0),(0,0)],5),cr,32);torno(bez([(0,-1.62),(.16,-1.60,.10),(.31,-1.30,.22),(.20,-.98,.12),(.13,-.80,.03),(.13,-.66)],7),osl('cor=mix(#FFF6DC,#FFE2A0,sm(-1.0,-1.6,Q[2]));rug=.12;','lamp'),32)
@peca('relogio',512,dist=.8)
def _():
    m=osl('''float r=hypot(Q[0],Q[2]);float a=atan2(Q[0],Q[2]);float m=fbm(Q*1.4,4);color c=#F8F1DF*(1+.03*m);float h=a/6.28318*12;float hf=h-floor(h+.5);float q=a/6.28318*60;float qf=q-floor(q+.5);float g4=a/6.28318*4;float g4f=g4-floor(g4+.5);
float dx=hf/12*6.28318*r;float dz=qf/60*6.28318*r;float dg=g4f/4*6.28318*r;float t=0;t=max(t,sm(.034,.024,fabs(dx))*sm(.105,.095,fabs(r-.80)));t=max(t,sm(.011,.006,fabs(dz))*sm(.025,.018,fabs(r-.905)));color ti=#4A3A30;c=mix(c,ti,t);c=mix(c,#C8584A,sm(.060,.050,hypot(dg,r-.80)));c=mix(c,#5F9DA6,linha(r-.985,.012)*.7);c=mix(c,#D9A95A,linha(r-.36,.010)*.6);c=c*(1-.10*sm(.86,1.05,r));cor=c;rug=.35;alt=0;''','mostr')
    e=esm('#C9604A',.22,.6,f='#E9DDC4',s=6,quina=.05);torno([(1.06,0),(.7,0),(.35,0),(0,0)],m,72,rot=FR);torno(bez([(1.02,-.34),(1.12,-.34,.05),(1.20,-.20,.12),(1.20,.02,.10),(1.13,.13,.06),(1.06,.12,.04),(1.035,-.02)],7),e,80,rot=FR)
    torno([(0,-.33),(1.04,-.33)],e,40,rot=FR,peso=.2);torno(bez([(.06,-.01),(.055,.025,.01),(0,.03)],3),cromo('#C8A24E',.3),20,rot=FR)
def ponteiro(L,w):
    m=osl('cor=#3E322B*(1+.06*fbm(Q*3,2));rug=.38;','pont');p=[(w*.62,-.16*L),(w*.45,0),(w,.45*L),(w*.35,.94*L),(0,L),(-w*.35,.94*L),(-w,.45*L),(-w*.45,0),(-w*.62,-.16*L),(0,-.20*L)]
    d=poli2(p);f=lambda q:extr(su(d(q[:,[0,2]])-.004,np.hypot(q[:,0],q[:,2])-w*1.25,.03),-q[:,1]-.0,.05,.016)
    implicita(f,(-.2,-.08,-.35),(.2,.03,L+.1),m,.0125,1400)
peca('ponteiro_h',256)(lambda:ponteiro(.52,.050));peca('ponteiro_m',256)(lambda:ponteiro(.78,.038))
@peca('ganchos',512,dist=.8)
def _():
    w=madeira('#D3A36C','#9F6E42',s=4,quina=.06,h=1.2);frente(rr(5,.72,.24,8),.24,w,0,0,0,b=.08,b2=.02,seg=5,aneis=3)
    for i,x in enumerate((-1.65,0,1.65)):
        P=[(x,-.20,0),(x,-.38,.0),(x,-.58,.05),(x,-.78,.13)];varre(curva(P,5),lambda t:.095-.012*math.sin(t*3.1),w,k=16);o=torno(bez([(0,.0),(.10,0,.03),(.17,.05,.05),(.17,.11,.05),(0,.15)],6),esm(('#C9604A','#E3B04B','#5F9DA6')[i],.28,.8,f='#D9B27C',s=i,quina=.04),28,loc=(x,-.74,.115),rot=(math.pi/2-.35,0,0));torno(bez([(.17,0),(.16,.03,.02),(.10,.05,.03)],4),w,24,loc=(x,-.23,0),rot=FR)
    for x in(-2.2,2.2):torno(bez([(.06,0),(.055,.02,.015),(0,.028)],3),cromo('#B9A88A',.35),14,loc=(x,-.24,0),rot=FR)
CAPA='''
float m=fbm(Q*1.2,3);float ru=fbm(vector(Q[0]*4,Q[1]*4,Q[2]*.9),3);color c=mix(#EDB021,#FFD14A,.55+.6*m+.25*ru);c=mix(c,#C98A16,sm(.05,.5,-ru)*.35);
float co=linha(fabs(Q[0]-.10)-.17,.012)*M[0];float bar=linha(Q[2]+4.28+.02*sn(vector(Q[0]*3,0,0)),.014);float tr=step(.35,abs(sin(Q[2]*42)));float tr2=step(.35,abs(sin(Q[0]*42)));c=mix(c,#B87A12,max(co*tr,bar*tr2)*.75);cor=c;rug=.24+.08*ru;alt=.012*ru+.004*fbm(Q*3.4,3)-.004*max(co,bar);'''
def f_capa(p):
    'capa infantil pendurada pela alca da gola: tronco em trapezio, mangas caidas, capuz caido na frente'
    x,y,z=p[:,0],-p[:,1],p[:,2];t=np.clip((-.95-z)/3.4,0,1);dob=.085*np.sin(x*4.3+1.2*np.sin(z*.8))*t+.045*np.sin(x*9.1+z*.7)*t
    w=.80+.50*t**.8;ombro=np.clip((z+1.35)/.45,0,1);w=w-.52*ombro**2;esp=.17+.18*t+.05*np.sin(np.clip(-z/2,0,1)*3);q=np.stack([x/w,(y-.36-dob)/esp],1);r=(np.abs(q[:,0])**2.6+np.abs(q[:,1])**2.6)**(1/2.6);cor=(r-1)*np.minimum(esp,.3)*.8;cor=si(cor,np.abs(z+2.62)-1.86+.04*np.sin(x*3),.09);cor=ss(cor,np.maximum(cor+.13,z+4.25),.06)
    d=cor
    for s in(-1,1):
        P=[(s*.62,-.36,-1.05),(s*1.02,-.38,-1.75),(s*1.20,-.44,-2.55),(s*1.24,-.50,-3.05)];b=np.minimum(np.minimum(capsula(p,P[0],P[1],.25,.25),capsula(p,P[1],P[2],.25,.255)),capsula(p,P[2],P[3],.255,.27));b=b+.02*np.sin(z*11+x*3);b=si(b,-(z+3.12),.09)
        d=su(d,b,.12)
    cap=elips(p*np.array([1,1,1]),(0,-.40,-.80),(.60,.32,.46));oco=elips(p,(0,-.74,-.72),(.40,.26,.36));cap=ss(cap,oco,.08);d=su(d,cap,.10)
    # aba dos botoes
    d=su(d,caixa(np.stack([x-.10,y-.36-dob-esp*.96,z+2.62],1),(0,0,0),(.16,.035,1.72),.03),.03);return d
@peca('capa',512,dist=1.)
def _():
    y=osl(CAPA,'capa');implicita(f_capa,(-1.62,-1.15,-4.62),(1.62,.10,-.2),y,.05,9000,masc=lambda v,n:np.stack([(n[:,1]<-.3)*1.,v[:,0]*0,v[:,0]*0],1))
    for i in range(4):
        z=-1.62-i*.70;t=min(1,max(0,(-.95-z)/3.4));dob=.085*math.sin(.10*4.3+1.2*math.sin(z*.8))*t+.045*math.sin(.91+z*.7)*t;esp=.17+.18*t+.05*math.sin(min(1,-z/2)*3);torno(bez([(.095,0),(.095,.035,.02),(.06,.045,.01),(.05,.035,.005),(0,.035)],4),osl('cor=#F3EAD6;rug=.3;','bot'),20,loc=(.10,-(.36+dob+esp*.96+.03),z),rot=FR)
    varre(curva([(-.16,-.30,-.42),(-.13,-.22,-.18),(0,-.18,-.02),(.13,-.22,-.18),(.16,-.30,-.42)],6),.035,osl('cor=#D99A1C;rug=.4;','alca'),k=10,seco=lambda a,t:(math.cos(a)*1.5,math.sin(a)*.6))
@peca('galocha',512,dist=1.)
def _():
    m=osl('float m=fbm(Q*1.6,3);float s=M[0];float br=max(sm(.010,-.010,fabs(Q[2]-1.605)-.068),sm(.145,.128,Q[2]))*(1-sm(.45,.55,s));color c=mix(#C73A2E,#DE5240,.5+.6*m);c=mix(c,#F0E3CC,br*.95);c=mix(c,#7E211B,sm(.45,.55,s));c=mix(c,#6B2A22,sm(.10,.0,Q[2])*.4);cor=c;rug=mix(.20,.7,s)+.03*m;alt=0;','gal')
    def bota(cx,g):
        c,s=math.cos(g),math.sin(g)
        def loc(p):x=p[:,0]-cx;y=p[:,1]-.10;return np.stack([x*c-y*s,x*s+y*c,p[:,2]],1)
        def f(p):
            q=loc(p);x,y,z=q.T;cano=np.hypot(x/(.335+.03*np.clip((z-1)/.7,0,1)),(y-.28)/(.36+.03*np.clip((z-1)/.7,0,1)))-1;cano=cano*.33;cano=np.maximum(cano,np.abs(z-.95)-.74);pe=su(elips(q,(0,-.42,.27),(.34,.47,.30)),elips(q,(0,.18,.30),(.32,.46,.34)),.18);d=su(cano,pe,.20)
            d=np.maximum(d,-(z-.05));sola=extr(np.minimum(np.hypot(x,(y+.38)*.80)-.37,np.minimum(np.hypot(x,y-.22)-.36,caixa(np.stack([x,y+.08,x*0],1),(0,0,0),(.34,.32,9),.05))),z,.13,.035);d=su(d,sola,.012);d=np.minimum(d,np.hypot(cano,z-1.60)-.055)
            return ss(d,np.maximum(np.hypot(x/.275,(y-.28)/.30)*.275-.275,.30-z),.03)
        def ma(v,n):
            q=loc(v);dn=(np.hypot(q[:,0]/.302,(q[:,1]-.28)/.327)<1)&(q[:,2]>.28)&(q[:,2]<1.60);return np.stack([dn*1.,((np.abs(q[:,2]-1.60)<.075)|(q[:,2]<.135))*1.,dn*0],1)
        implicita(f,(cx-.62,-1.0,-.05),(cx+.62,.95,1.75),m,.034,5200,masc=ma)
    bota(-.46,.10);bota(.46,-.12)
@peca('porta_giz',512,dist=.8)
def _():
    l=osl('float a=atan2(Q[1],Q[0]);float m=fbm(Q*2,3);float z=Q[2];color c=#6FAFB0*(1+.05*m);float o=sin(a*7)*.03;c=mix(c,#F5E9CF,sm(.012,-.012,fabs(z-.62)-.24));float e=0;float k=a/6.28318*7;float kf=(k-floor(k+.5))/7*6.28318*.62;float d=hypot(kf,z-.62);float an=atan2(kf,z-.62);e=sm(.012,-.006,d-.105*(1+.32*cos(an*5)));c=mix(c,#E0A23A,e*step(.5,fabs(k-floor(k/2+.01)*2)));c=mix(c,#D0604A,e*step(fabs(k-floor(k/2+.01)*2),.5));float gas=sm(.58,.66,.5+.5*fbm(Q*4,4)+.25*sm(1.10,1.2,z));c=mix(c,#A9A6A0,gas*.8);cor=c;rug=mix(.3,  .42,gas);metal=gas*.8;alt=.003*m-.003*gas;','lata')
    torno(fino(bez([(0,0),(.60,0,.03),(.63,.05,.02),(.61,.09,.02),(.61,1.10,.02),(.645,1.14,.02),(.645,1.19,.025),(.60,1.20,.02),(.575,1.14,.02),(.575,.10,.03),(0,.08)],3),.25),l,48)
    cs=['#D9483B','#F0A530','#F5D04A','#5FA850','#3F8FB5','#7A5BA6','#E587A0','#8A5A3A'];r=random.Random(3)
    for i,c in enumerate(cs):
        a=i/7*TAU if i<7 else 0;R=.36 if i<7 else .02;b=V((R*.75*math.cos(a+.3),R*.75*math.sin(a+.3),.12));t=V((R*1.10*math.cos(a),R*1.10*math.sin(a),1.60+r.uniform(0,.21)));d=(t-b).normalized();M=Matrix.Translation(b)@d.to_track_quat('Z','Y').to_matrix().to_4x4();L=(t-b).length
        m=osl('float p=sm($L-.30,$L-.29,M[0]);float z=M[0];float m=fbm(Q*7,3);color c=mix($c*.92,$c*1.06,p);float l=max(linha(z-($L-.36),.012),linha(z-($L-.42),.007));c=mix(c,#2F2A28,l*(1-p)*.75);cor=c*(1+.06*m);rug=mix(.75,.5,p);alt=.004*m*p-.002*l;','giz%d'%i,c=c,L=round(L,3))
        o=torno(bez([(0,0),(.115,0,.01),(.115,L-.30,.005),(.105,L-.295,.004),(.102,L-.13,.02),(.045,L+.10,.03),(0,L+.11)],2),m,14,masc=lambda v:(v.z,0,0));o.matrix_world=M
