# Alimentos do dia de chuva: sanduiche em camadas, palitinho, mexerica em gomos, maca seca, e o que vem com eles.
from forno import *
from comida import FUNDA
from materiais import ESM
CORTE=.86 # x do corte: as metades sao iguais, uma girada meia volta, e se encostam aqui
def corta(o,x=CORTE,masc=None):
    '''corta a malha no plano x e fecha com uma tampa de quina viva. Inteiras, as metades encostam sem emenda;
    separadas, a face cortada tem normal propria e nao parece derretida.'''
    me=o.data;bm=bmesh.new();bm.from_mesh(me);r=bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],dist=1e-5,plane_co=(x,0,0),plane_no=(1,0,0),clear_outer=True)
    E=[e for e in r['geom_cut']if isinstance(e,bmesh.types.BMEdge)and len(e.link_faces)==1];b2=bmesh.new();mp={}
    for e in E:
        for v in e.verts:
            if v not in mp:mp[v]=b2.verts.new((x,v.co.y,v.co.z))
        if mp[e.verts[0]]is not mp[e.verts[1]]and not b2.edges.get((mp[e.verts[0]],mp[e.verts[1]])):b2.edges.new((mp[e.verts[0]],mp[e.verts[1]]))
    bmesh.ops.triangle_fill(b2,use_beauty=True,use_dissolve=False,edges=b2.edges[:],normal=(1,0,0));bm.to_mesh(me);bm.free()
    b2.verts.index_update();vs=[tuple(v.co)for v in b2.verts];fs=[tuple(v.index for v in f.verts)if f.normal.x>0 or f.calc_area()<1e-9 else tuple(v.index for v in f.verts)[::-1]for f in b2.faces];b2.free()
    P=np.array(vs,'f4');n=np.tile(np.array([1,0,0],'f4'),(len(P),1));k=malha(vs,fs,list(me.materials),'tampa',nor=n,masc=masc(P,n)if masc else None);k['peso']=o.get('peso',1.);return k
def ret2(q,a,b,r):
    'retangulo de cantos redondos: a = canto de baixo, b = canto de cima'
    c=(np.array(a,'f4')+np.array(b,'f4'))/2;m=(np.array(b,'f4')-np.array(a,'f4'))/2;d=np.abs(q-c)-m+r;return np.hypot(np.maximum(d[:,0],0),np.maximum(d[:,1],0))+np.minimum(d.max(1),0)-r
# ---- pao de forma caseiro. M.x = distancia ate a casca, M.y = 1 onde a farinha caiu
PAO='''
point p=Q+vector($s);float g=fbm(p*.9,3);float b=M[0]+.022*sn(p*6)+.010*sn(p*17);
point w=p+.05*vector(sn(p*4),sn(p*4+vector(4)),sn(p*4+vector(8)));
float d1,d2,id;cel(w*vector(4.6,3.6,4.6),1,d1,d2,id);float po=sm(.40,.14,d1+.10*sn(p*13))*step(.46,id);
float e1,e2,ie;cel(w*vector(10,8.5,10),1,e1,e2,ie);float pm=sm(.46,.16,e1)*step(.30,ie);float fi=fbm(p*21,3);
color mi=mix(#F3DDB2,#FFF3DA,sm(-.35,.45,g+.25*fi));mi=mix(mi,#D3AA6C,po*.62);mi=mix(mi,#E4C592,pm*.42);
float gr=poco(p*5.5,.06,.13,.16);mi=mix(mi,#A8743C,gr*.65);
mi=mix(mi,#E0B473,sm(.26,.06,b)*.55);
float ca=sm(.085,.035,b);float m2=fbm(p*vector(2.2,2.2,4),4);float lado=1-fabs(Nn[2]);
color k=mix(#C07D38,#8A4C1E,sm(-.45,.45,m2+.3*lado-.15));k=mix(k,#DDA459,sm(.15,.55,fbm(p*5+vector(3),3))*.5);k=mix(k,#6E3814,sm(.35,.6,sn(p*3.1+vector(5)))*.35);
cor=mix(mi,k,ca);rug=mix(.93,.62,ca);alt=mix(-.017*po-.009*pm+.0035*fi+.004*gr,.006*m2+.0025*sn(p*24),ca);'''
def d_pao(p):
    x,y=p[:,0],p[:,1];cint=.030*(1+np.cos(np.pi*np.clip((x-CORTE)/1.72,-1,1)));q=np.stack([x,y*(1+cint/1.14)],1);return ret2(q,(-.86,-1.14),(2.58,1.14),.34)
HP=.24
def f_pao(p):
    d=d_pao(p)+.012*ondas(p*[1,1,.3],2.6,2,5);z=p[:,2]+.010*ondas(p*[1,1,0],2.2,2,9);return extr(d,z,HP,.045)
def m_pao(v,n):return np.stack([np.maximum(-d_pao(v),0),v[:,0]*0,v[:,0]*0],1)
@peca('pao_meia',1024,dist=.7,folga=True)
def _():corta(implicita(f_pao,(-.92,-1.2,-.04),(1.02,1.2,.29),osl(PAO+FUNDA,'pao',s='0,0,0'),.026,5200,masc=m_pao),masc=m_pao)
# ---- queijo prato fatiado, com olhaduras
QUEIJO='''
float g=fbm(Q*1.2+vector(3),4);float fi=fbm(Q*vector(3,14,14),3);color c=mix(#F2B42C,#FFD66B,sm(-.45,.5,g));c=mix(c,#FFE394,quina*.35);c=mix(c,#E09A1C,M[0]*.55);
cor=c;rug=.40+.08*g;alt=.0022*fi+.0016*sn(Q*9);'''
FUROS=[(-.42,.52,.135),(.10,-.60,.10),(-.16,-.08,.165),(.46,.34,.085),(.56,-.80,.065),(-.58,-.74,.085),(.30,.82,.07),(-.62,.10,.05),(.52,-.24,.05)]
def f_queijo(p):
    z=p[:,2]+.012*ondas(p*[1,1,0],1.7,2,3)*np.clip((CORTE-p[:,0])/.4,0,1);d=extr(ret2(p[:,:2],(-.81,-1.08),(2.4,1.08),.07),z,.07,.018)
    for x,y,r in FUROS:d=ss(d,np.hypot(p[:,0]-x,(p[:,1]-y)*1.1)-r,.02)
    return d
def m_queijo(v,n):return np.stack([np.clip(1-min_furo(v)/.05,0,1),v[:,0]*0,v[:,0]*0],1)
def min_furo(v):return np.min([np.abs(np.hypot(v[:,0]-x,(v[:,1]-y)*1.1)-r)for x,y,r in FUROS],0)
@peca('queijo_meia',512,dist=.5,folga=True)
def _():corta(implicita(f_queijo,(-.88,-1.14,-.04),(1.0,1.14,.12),osl(QUEIJO+FUNDA,'queijo',quina=.03),.02,3600,masc=m_queijo),masc=m_queijo)
# ---- tomate: seis rodelas na camada inteira; as do meio a faca parte
ROD=[(.86,.55,.53),(.86,-.55,.53),(-.205,.56,.535),(-.205,-.56,.535)]
TOMATE='''
float cx[4]={%s};float cy[4]={%s};float cr[4]={%s};float r=9,a=0;int q=0;
for(int i=0;i<4;i++){float d=hypot(Q[0]-cx[i],Q[1]-cy[i])/cr[i];if(d<r){r=d;q=i;a=atan2(Q[1]-cy[i],Q[0]-cx[i]);}}
float n=5+(q==2?1:0);float f=q*1.9+.25*sn(vector(cos(a)*1.2,sin(a)*1.2,q*3));float on=cos(a*n+f*n);
float ra=r+.030*sn(vector(cos(a)*3,sin(a)*3,q));float cam=sm(.0,.13,.215-fabs(ra-.555)+.060*on)*sm(-.62,-.22,on);
float g=fbm(Q*3,3);float fib=fbm(vector(cos(a)*9,sin(a)*9,r*2.4+q),3);
color c=mix(#D9301C,#F2664A,sm(-.4,.5,g*.7+fib*.7));c=mix(c,#F59A7C,sm(.24,.04,r)*.75);c=mix(c,#F7B59C,pow(1-fabs(fib),7)*.30*sm(.9,.6,r));
color ge=mix(#C2461A,#E58A2E,sm(-.4,.5,sn(Q*5+vector(2))));ge=mix(ge,#9FA03A,sm(.1,.6,sn(Q*2.1+vector(6)))*.45);
/* sementes deitadas no gel, com a ponta para o centro */
float uu=(a*n+f*n)/6.2832;uu=(uu-floor(uu+.5));float s1=hypot((ra-.50)*cr[q]/.050,(uu-.13)*6.2832/n*r*cr[q]/.032);float s2=hypot((ra-.60)*cr[q]/.052,(uu+.12)*6.2832/n*r*cr[q]/.034);float s3=hypot((ra-.665)*cr[q]/.045,(uu-.03)*6.2832/n*r*cr[q]/.032);float se=sm(1.05,.75,min(s1,min(s2,s3)))*cam;
c=mix(c,ge,cam);c=mix(c,#F3DFA0,se*.92);float pele=sm(.945,.975,r);c=mix(c,#A81408,pele);
cor=c;rug=mix(mix(.30,.12,cam),.20,pele);alt=.0035*fib*(1-cam)-.012*cam+.010*se+.002*g;'''%tuple(','.join('%.4f'%c[i]for c in ROD)for i in range(3))
def f_tomate(p):
    d=np.full(len(p),9.,'f4')
    for i,(x,y,r)in enumerate(ROD):
        a=np.arctan2(p[:,1]-y,p[:,0]-x);z=p[:,2]-.006*np.sin(i*2.1+a*2)*np.clip(np.abs(p[:,0]-CORTE)/.3,0,1);d=np.minimum(d,extr(np.hypot(p[:,0]-x,p[:,1]-y)-r*(1+.012*np.cos(a*5+i)),z,.10,.030))
    return d
@peca('tomate_meia',1024,dist=.4,folga=True)
def _():corta(implicita(f_tomate,(-.82,-1.16,-.04),(1.45,1.16,.15),osl(TOMATE+FUNDA,'tomate'),.0215,5600))
# ---- alface crespa: folha fina de verdade, frente e verso, que franze para fora do pao
ALFACE='''
float e=M[0];float g=fbm(Q*1.6,4);float ner=M[1];float re=pow(1-fabs(sn(vector(Q[0]*3.4,Q[1]*3.4,2)+.35*vector(sn(Q*5)))),7);float r2=pow(1-fabs(sn(vector(Q[0]*8,Q[1]*8,5))),7);
color c=mix(#6FA52E,#A9CE55,sm(-.45,.5,g));c=mix(c,#4E8A1E,sm(.30,.0,e)*.55);c=mix(c,#D5E59A,re*.42+r2*.20);c=mix(c,#EDF3CF,ner*.75);c=mix(c,#86B63C,sm(.2,.6,fbm(Q*6,3))*.4);
cor=c;rug=.42+.10*g;alt=.009*re+.0045*r2+.014*ner+.002*sn(Q*19);'''
@peca('alface_meia',1024,dist=.4,folga=True)
def _():
    NX,NY=30,92;ap=lambda t,k:np.sign(t)*(1-(1-np.abs(t))**k);U_,V_=np.meshgrid(ap(np.linspace(0,1,NX),1.7),ap(np.linspace(-1,1,NY),1.35),indexing='ij');L_=1.80
    k=U_*L_;half=1.205*np.power(np.clip(1-np.power(U_*.985,5.5),1e-4,1),.42);per=np.where(np.abs(V_)>.0,V_*half,0) # contorno: reto no corte, redondo do outro lado
    x=CORTE-k;y=per.copy();ex=np.minimum((1-U_)*L_,(1-np.abs(V_))*half+.0);e=np.clip(ex,0,9) # e = distancia ate a borda
    s=np.where((1-np.abs(V_))*half<(1-U_)*L_,x*np.sign(V_+1e-9)*1.,y+3.)                                         # anda ao longo da borda
    lar=np.clip((CORTE-x)/.30,0,1);bo=np.exp(-e/.16)*lar;bo2=np.exp(-e/.40)*lar
    fr=np.sin(s*15+2.0*np.sin(s*3.1+1))+.55*np.sin(s*31+1.7*np.sin(s*5));P0=np.stack([x.ravel(),y.ravel(),x.ravel()*0],1).astype('f4')
    fora=np.clip(1-e/.09,0,1)*lar;z=.055+.040*fr*bo+.022*ondas(P0,3.2,3,7).reshape(NX,NY)*np.clip(bo2+.35,0,1)*(.3+.7*lar)+.030*fr*fora-.028*fora
    y=y+np.sign(V_)*(.035*np.sin(s*9+.8)+.020*np.sin(s*21))*bo*(np.abs(V_)>.5);x=x-(.040*np.sin(y*8+2)+.020*np.sin(y*19))*bo*(U_>.6)
    z=np.where(e>.12,np.clip(z,.012,.108),z);P=np.stack([x,y,z],-1);du=np.gradient(P,axis=0);dv=np.gradient(P,axis=1);n=np.cross(du,dv);n/=np.maximum(np.linalg.norm(n,axis=-1,keepdims=True),1e-9);n*=np.sign(n[...,2:3]+1e-9)
    g=.011*np.clip(e/.05,.12,1)[...,None];A=(P+n*g).reshape(-1,3);B=(P-n*g).reshape(-1,3);N_=NX*NY;i,j=np.meshgrid(np.arange(NX-1),np.arange(NY-1),indexing='ij');a=(i*NY+j).ravel();q=np.stack([a,a+1,a+NY+1,a+NY],1)
    vs=np.concatenate([A,B]);fs=[tuple(t)for t in q]+[tuple(t[::-1]+N_)for t in q];bor=[k_ for k_ in range(NY)]+[r*NY+NY-1 for r in range(1,NX)]+[(NX-1)*NY+k_ for k_ in range(NY-2,-1,-1)]+[r*NY for r in range(NX-2,0,-1)]
    fs+=[(bor[t],bor[t-1],bor[t-1]+N_,bor[t]+N_)for t in range(len(bor))];ner=np.exp(-(y/(.030+.045*np.clip(1-U_,0,1)))**2);
    for d,w in((.9,.7),(1.9,.55),(2.8,.4)):ner=np.maximum(ner,.6*np.exp(-((np.abs(y)-(U_*L_-d*.45)*.75)/.022)**2)*(U_*L_>d*.45))
    M_=np.stack([e,np.clip(ner,0,1),e*0],-1).reshape(-1,3);o=malha(vs,fs,osl(ALFACE+FUNDA,'alface'),'alface',masc=np.concatenate([M_,M_]),nor=np.concatenate([n.reshape(-1,3),-n.reshape(-1,3)]),vira=True);q_=o.modifiers
# ---- uva sem semente cortada ao comprido, deitada de face para baixo
UVA='''
point p=Q;float bai=sm(-.35,-.75,Nn[2])*sm(-.128,-.140,Q[2]);float r=hypot(Q[0]/.31,Q[1]/.425);float g=fbm(p*2.6,4);float fi=fbm(vector(p[0]*5,p[1]*22,p[2]*5),3);
color c=mix(#3E1026,#7C2448,sm(-.45,.5,g+.2*fi));c=mix(c,#A8455A,sm(.25,.6,sn(p*2.2+vector(4)))*.45);float bl=sm(-.15,.5,fbm(p*3.3+vector(8),4))*sm(-.2,.8,Nn[2]);c=mix(c,#9A86A8,bl*.36);
float pt=poco(p*16,.08,.20,.30);c=mix(c,#C99AA0,pt*.35);float cab=sm(.075,.035,hypot(Q[0],Q[2]+.02))*step(.30,Q[1]);c=mix(c,#8A6A3C,cab*.9);
float a=atan2(Q[1],Q[0]);float ra=fbm(vector(cos(a)*7,sin(a)*7,r*1.5),3);color m=mix(#B9A24A,#E6DA94,sm(-.4,.5,ra+.4*g));m=mix(m,#F4EDC4,sm(.30,.05,r)*.6);m=mix(m,#7A2A44,sm(.90,.985,r));
cor=mix(c,m,bai);rug=mix(.26+.30*bl,.16,bai);alt=mix(.003*fi+.002*pt-.006*cab,.004*ra,bai);'''
@peca('uva_meia',512,dist=.5,folga=True)
def _():
    f=lambda p:si(elips(p,(0,0,-.15),(.31,.425,.335))+.006*ondas(p,5,2,4),-.148-p[:,2],.022);implicita(f,(-.36,-.48,-.20),(.36,.48,.24),osl(UVA+FUNDA,'uva'),.022,1900)
# ---- cubinho de queijo
CUBO='''
float g=fbm(Q*2.2+vector(5),4);float fi=fbm(Q*vector(5,5,26),3);float pr=poco(Q*7,.05,.14,.16);color c=mix(#F4D58A,#FFEFC2,sm(-.45,.5,g));c=mix(c,#FFF6DD,quina*.45);c=mix(c,#D9AE58,pr*.55);
cor=c;rug=.46+.08*g;alt=.004*fi-.010*pr+.002*sn(Q*12);'''
@peca('queijo_cubo',512,dist=.4,folga=True)
def _():
    f=lambda p:caixa(p+np.stack([.012*np.sin(p[:,2]*7),.010*np.sin(p[:,0]*6+1),p[:,0]*.03],1),(0,0,0),(.255,.255,.25),.045)+.006*ondas(p,4,2,6);implicita(f,(-.32,-.32,-.32),(.32,.32,.32),osl(CUBO+FUNDA,'cubo',quina=.03),.022,1500)
# ---- palito de bambu de ponta mansa, com uma conta no cabo
@peca('palito',512,dist=.3,folga=True)
def _():
    m=osl('''float ve=fbm(vector(Q[0]*1.6,Q[1]*70,Q[2]*70),4);float no=linha(Q[0]-.55,.035);color c=mix(#C89A5A,#EBCB92,sm(-.4,.5,ve));c=mix(c,#8E6330,no*.55+sm(.3,.6,ve)*.25);c=mix(c,#A87A44,sm(-1.55,-1.74,Q[0])*.4);cor=c;rug=.62;alt=.0022*ve+.004*no;''','bambu')
    varre([(x,0,0)for x in np.r_[np.linspace(-1.74,-1.46,7),np.linspace(-1.2,1.72,8)]],lambda t:.045*min(1,.36+.64*max(0,min(1,(t*3.46)/.28))**.7),m,k=12)
    torno([(0,-.105),(.052,-.092),(.092,-.052),(.105,0),(.092,.052),(.052,.092),(0,.105)],osl('float g=fbm(Q*7,3);cor=mix(#F3B51E,#FFD04A,sm(-.4,.5,g));cor=mix(cor,#FFE9A6,sm(.3,.7,quina)*.3);rug=.30+.05*g;alt=.001*g;','conta',quina=.02),24,loc=(1.70,0,0),rot=(0,math.pi/2,0))
# ---- gomo de mexerica. A origem fica no alto das costas; a quina do miolo, 0,70 abaixo
RG=.6*8/TAU
GOMO='''
float r=hypot(Q[0],Q[2]+$r);float y=Q[1];float an=atan2(Q[0],Q[2]+$r);float cos_=sm(.58,.72,r);float g=fbm(Q*2.0+vector(3),3);
/* garrafinhas de suco atras da pele: mal aparecem, compridas do miolo para as costas */
float d1,d2,id;cel(vector(an*9+.12*sn(Q*6),y*9.5-(r-.4)*y*3.5,r*3.0),.9,d1,d2,id);float veu=sm(.0,.34,d2-d1);
color c=mix(#F0830E,#FFAA2E,sm(-.45,.5,g+(id-.5)*.55));c=mix(c,#FFBE55,(1-veu)*.22);c=mix(c,#FFDDA0,sm(.30,.08,r)*.75);
/* fios brancos: correm ao comprido, somem e voltam; nas quinas ha um tronco */
float tor=.30*sn(Q*3.1)+.12*sn(Q*8+vector(4));float f1=pow(1-fabs(sn(vector(an*6.0+tor,y*.9,3))),22);float f2=pow(1-fabs(sn(vector(an*2.6-y*2.4+tor*1.4,y*1.5+an*2,8))),26);
float tr=sm(.050,.0,fabs(fabs(an+.10*tor*.4)-.335)*r)*sm(-.35,.35,sn(vector(y*4,Q[0]*2,3)));float ma=sm(-.35,.30,fbm(Q*1.5+vector(9),3));
float w=max(max(f1*ma*.8,f2*.75*ma),tr*.65)*sm(.36,.60,r);w=max(w,.55*sm(.46,.58,fabs(y))*sm(.2,.6,un(Q*9)));c=mix(c,#FFF0D6,w*.80);
cor=c;rug=.34+.08*g+.22*w;alt=.0022*veu+.0065*w+.0012*sn(Q*17);'''
def f_gomo(p):
    x,y,z=p[:,0],p[:,1],p[:,2]+RG;r=np.hypot(x,z);t=math.tan(math.pi/8)
    e_=2.6;k_=np.power(np.power(r/RG,e_)+np.power(np.abs(y)/.575,e_)+1e-9,1/e_);fora=(k_-1)*np.minimum(RG,.60);lado=(np.abs(x)-z*t)*math.cos(math.pi/8)-.004;d=si(fora,lado,.055);d=si(d,.075-z,.05);return d+.006*ondas(p,4.2,2,8)
@peca('gomo',512,dist=.45,folga=True)
def _():implicita(f_gomo,(-.36,-.62,-.76),(.36,.62,.06),osl(GOMO+FUNDA,'gomo',r='%.4f'%RG),.024,2600)
# ---- maca seca: tres rodelas finas empilhadas, com a estrela do miolo. M.x = raio relativo, M.y = angulo, M.z = distancia da estrela
MACA='''
float r=M[0];float a=atan2(M[2],M[1]);float es=r*.52-(.070+.095*pow(fabs(cos(a*2.5)),2.2));float g=fbm(Q*2.2+vector($s),4);float ru=fbm(vector(cos(a)*5,sin(a)*5,r*1.6+$s),4);float ru2=fbm(vector(cos(a)*15,sin(a)*15,r*3+$s),3);
color c=mix(#E6BC78,#FCE8B8,sm(-.4,.5,g*.8+ru*.6));c=mix(c,#C08A44,sm(.05,.5,-ru)*.45);c=mix(c,#B97C38,sm(.72,.98,r)*.50);c=mix(c,#8A5426,sm(.075,.012,es)*.75);c=mix(c,#FFF0CC,sm(.25,.6,ru2)*.30);
float pe=sm(.955,.985,r+.012*sn(Q*9));color k=mix(#8E1F16,#C2482C,sm(-.4,.5,fbm(vector(cos(a)*3,sin(a)*3,Q[2]*9+$s),3)));c=mix(c,k,pe);
float po=poco(Q*13,.06,.16,.16);c=mix(c,#A8703A,po*.4);cor=c;rug=mix(.72-.10*g,.45,pe);alt=.012*ru+.005*ru2-.004*po;'''
def maca(s):
    g=np.random.default_rng(40+s);R_=[(g.uniform(-.035,.035),g.uniform(-.035,.035),g.uniform(.505,.535),g.uniform(0,TAU),g.uniform(-.05,.05),g.uniform(-.05,.05),g.uniform(0,TAU))for _ in range(3)];H_=[.035,.140,.245]
    def um(p,i):
        x0,y0,R,f,ix,iy,f2=R_[i];x,y=p[:,0]-x0,p[:,1]-y0;a=np.arctan2(y,x)+f;r=np.hypot(x,y);rr=R*(1+.018*np.cos(a*3+f2)+.012*np.cos(a*5+1));t=r/rr
        z=p[:,2]-H_[i]-(.034*np.cos(2*a+f2)+.016*np.cos(3*a+2*f2))*np.clip(t,0,1.1)**2*(.55 if i==0 else 1)-(.018 if i else .008)*np.clip(t,0,1.1)**3-ix*x-iy*y
        es=.070+.095*np.power(np.abs(np.cos(a*2.5)),2.2);furo=r-es*(1+.05*np.sin(a*3))   # cinco pontas arredondadas
        return x,y,r,t,a,z,furo
    def f(p):
        d=np.full(len(p),9.,'f4')
        for i in range(3):
            x,y,r,t,a,z,fu=um(p,i);R=R_[i][2];q=ss(extr((t-1)*R,z+.031,.062-.012*0,.022),fu*.8,.015);d=np.minimum(d,q)
        return d*.86
    def masc(v,n):
        B=np.full(len(v),9.);O=np.zeros((len(v),3))
        for i in range(3):
            x,y,r,t,a,z,fu=um(v,i);d=np.abs(z)+np.maximum(t-1,0);m=d<B;B=np.where(m,d,B);O[m]=np.stack([t,np.cos(a),np.sin(a)],1)[m]
        return O
    implicita(f,(-.62,-.62,-.06),(.62,.62,.40),osl(MACA+FUNDA,'maca',s='%.1f'%(s*3.7)),.0175,6200,masc=masc)
for s in range(3):peca('maca%d'%s,1024,dist=.4,folga=True)(lambda s=s:maca(s))
# ---- moringa de barro, pintada a mao, com o bico repuxado para +x
BARRO='''
float a=atan2(Q[1],Q[0]);float r=hypot(Q[0],Q[1]);float z=Q[2];float g=fbm(Q*1.3,4);float gr=fbm(Q*13,3);float to=sin(z*42+2.2*sn(vector(z*3,a,1)))*.5+.5;float ent=sm(-.2,.2,-Nn[2]*0+M[1]);
color c=mix(#A6491F,#CC6B36,sm(-.45,.5,g));c=mix(c,#8A3A18,sm(.15,.6,fbm(Q*2.7+vector(7),4))*.45);c=mix(c,#DD8A55,quina*.30);c=mix(c,c*.80,to*.10);
float um_=sm(.95,.15,z+.35*fbm(vector(cos(a)*2,sin(a)*2,z*.6),3));c=mix(c,c*.62,um_*.75);                    /* o barro sua: embaixo fica molhado */
float fa=1-sm(.018,.030,fabs(z-1.80-.010*sn(vector(cos(a)*4,sin(a)*4,1))));fa=max(fa,1-sm(.010,.018,fabs(z-1.905-.008*sn(vector(cos(a)*5,sin(a)*5,4)))));fa=max(fa,1-sm(.016,.026,fabs(z-.52-.010*sn(vector(cos(a)*4,sin(a)*4,7)))));
float u1=a/6.2832*7;float iu=floor(u1);float x=(u1-iu-.5)*6.2832/7*r;float y=z-1.17;float rr=hypot(x,y);float an=atan2(y,x);float pet=.285*(.36+.64*pow(fabs(cos(an*2.5+iu)),.75));float flo=sm(.0,.022,pet-rr)*sm(.060,.085,rr);float mi_=sm(.062,.045,rr);
float u2=a/6.2832*7+.5;float x2=(u2-floor(u2)-.5)*6.2832/7*r;float fol=sm(1.0,.86,hypot((x2)/.075,(y-.02)/.20));fol=max(fol,sm(1.,.8,hypot(x2/.05,(y+.40)/.05)));fol=max(fol,sm(1.,.8,hypot(x2/.05,(y-.40)/.05)));
float u3=a/6.2832*26;float x3=(u3-floor(u3)-.5)*6.2832/26*r;float pin=sm(1.,.7,hypot(x3,z-1.995)/.030)*step(z,2.1);float ga=sm(-.75,-.1,fbm(Q*7+vector(2),3)+.25);
float ex=(1-M[1])*(1-M[0]);color b=mix(#F1E2C6,#FFF6E4,un(Q*4));c=mix(c,b,clamp(max(max(fa,flo),max(fol,pin)),0,1)*ga*ex*.93);c=mix(c,#7A2412,mi_*ex*.9);
c=mix(c,c*.45,M[1]);cor=c;rug=mix(.80+.05*g,.52,um_*.8);alt=.0035*gr+.0030*to+.004*max(max(fa,flo),max(fol,pin))*ex+.008*g;'''
@peca('moringa',1024,dist=1.2,folga=True)
def _():
    m=osl(BARRO+FUNDA,'barro',quina=.05)
    pf=enxuga(bez([(0,.05),(.62,.05,.03),(.68,0,.02),(.80,0,.03),(.86,.07,.05),(1.17,.52,.35),(1.235,1.18,.42),(1.02,1.86,.40),(.50,2.12,.20),(.415,2.42,.22),(.56,2.86,.05),(.535,2.92,.03),(.46,2.885,.05),(.335,2.45,.20),(.30,2.20,.05),(0,2.12)],8),.002,.16)
    def bico(p):
        a=math.atan2(p.y,p.x);k=max(0,1-abs(a)/.62)**1.4*max(0,min(1,(p.z-2.50)/.40))**1.3;q=p.copy();q.x+=.27*k;q.z+=-.02*k;q.y*=1-.42*k;return q
    torno(pf,m,88,def_=bico,masc=lambda v:(0,1. if(math.hypot(v.x,v.y)<.53 and v.z>2.08 and math.hypot(v.x,v.y)<.40+.30*max(0,(v.z-2.45)))else 0,0),ang=1.1)
    varre(curva([(-.545,0,2.60),(-.74,0,2.76),(-1.04,0,2.68),(-1.22,0,2.32),(-1.16,0,1.92),(-.94,0,1.72)],7),lambda t:.115-.018*math.sin(math.pi*t),m,k=14,seco=lambda a,t:(math.cos(a)*1.25,math.sin(a)*.85),cima=(0,1,0),masc=lambda v:(1,0,0))
# ---- pires de louca
@peca('pires',512,dist=.7,folga=True)
def _():
    m=osl('''float a=atan2(Q[1],Q[0]);float r=hypot(Q[0],Q[1]);float g=fbm(Q*1.1,4);float cima=step(0,Nn[2]);float pi_=poco(Q*4.5+vector(3),.04,.10,.25);float on=.006*sn(vector(cos(a)*2.4,sin(a)*2.4,1));
color c=mix(#FBF6EA,#EFE6D4,sm(-.35,.55,g));c=mix(c,#A88B68,pi_*.35);float f1=sm(.030,.020,fabs(r-1.225-on))*cima;float f2=sm(.010,.004,fabs(r-1.155-on*1.3))*cima;color ag=mix(#C8452F,#E2705A,sm(-.45,.45,fbm(vector(cos(a)*3.5,sin(a)*3.5,r*30),4)));
c=mix(c,ag,f1*.94);c=mix(c,#D9826C,f2*.8);float cru=sm(.010,.004,Q[2])*sm(.70,.73,r);c=mix(c,#D9B48C,cru);cor=c;rug=mix(.18+.06*g,.8,cru);alt=.001*sin(r*50)*sm(.05,.3,r)+.003*g;''','pires',quina=.04)
    torno(enxuga(bez([(0,.026),(.70,.026,.02),(.73,0,.015),(.80,0,.015),(.84,.026,.03),(1.06,.050,.08),(1.24,.118,.07),(1.292,.152,.015),(1.290,.172,.012),(1.264,.176,.012),(1.20,.140,.07),(1.06,.092,.07),(.98,.082,.02),(0,.082)],7),.0008,.4),m,96,ang=1.2)
# ---- travessa de agata branca, com o filete azul e as lascas do uso
@peca('travessa',1024,dist=.8,folga=True)
def _():
    m=osl(ESM.replace('cor=c;','float bo=sm(.158,.172,Q[2]+.004*sn(Q*3));c=mix(c,mix(#2C5C9E,#3F77BC,un(Q*1.7)),bo*(1-lasca));cor=c;')+'alt+=.0022*fbm(Q*3,3);','agata',quina=.05,c='#F4F1E8',r=.20,l=1,f='#3B4048',mf=0,s=4)
    def anel(d,z,n=14):
        a,b,r=2.20-d,1.85-d,max(.46-d,.10);P_=[]
        for cx,cy,a0 in((a-r,b-r,0),(-a+r,b-r,.5),(-a+r,-b+r,1),(a-r,-b+r,1.5)):
            for i in range(n+1):t=(a0+.5*i/n)*math.pi;P_.append((cx+r*math.cos(t),cy+r*math.sin(t),z))
        return P_
    pf=[(1.2,0),(.42,0),(.30,0),(.245,.006),(.20,.030),(.13,.110),(.07,.165),(.02,.192),(.0,.200),(-.004,.208),(.004,.218),(.020,.220),(.040,.214),(.085,.182),(.150,.122),(.205,.090),(.26,.080),(.36,.080),(.7,.080),(1.2,.080)]
    loft([anel(d,z)for d,z in pf],m,'chapa',ang=1.2)
# ---- o resto do pao: a face cortada olha para a frente e mostra de onde sairam as fatias
@peca('pao_forma',1024,dist=1.2,folga=True)
def _():
    def sec(q):return ret2(np.stack([q[:,0],q[:,1]*(1+.03*np.cos(q[:,0]*1.4))],1),(-1.72,.0),(1.72,2.28),.36)
    F=[(-1.17,.225,.012,.03,-.02),(-.86,.225,-.03,.05,.035),(-.36,.60,.0,.0,.0)] # centro, meia largura, desvios
    F[2]=(.30,.86,.0,.0,.0)
    def um(p,i):
        c,h,dx,gi,_=F[i];x,y,z=p.T;yy=y-c-gi*(x*.6)-(.05*(z-1.1)if i<2 else 0);d=sec(np.stack([x-dx,z],1))+.014*ondas(p*[1,.3,1],2.2,2,i+2);a=d+.05;b=np.abs(yy)-h*(1.0 if i==2 else .52)+.05+(.0 if i<2 else .10*np.clip(yy/h,0,1)**4);return np.minimum(np.maximum(a,b),0)+np.hypot(np.maximum(a,0),np.maximum(b,0))-.05,d
    f=lambda p:np.min([um(p,i)[0]for i in range(3)],0)
    def masc(v,n):
        D=np.stack([um(v,i)[0]for i in range(3)]);k=D.argmin(0);d=np.stack([um(v,i)[1]for i in range(3)])[k,np.arange(len(v))];b=np.maximum(-d,0);tras=np.clip((v[:,1]-.95)/.12,0,1);return np.stack([b*(1-tras),v[:,0]*0,v[:,0]*0],1)
    implicita(f,(-1.84,-1.36,-.06),(1.84,1.26,2.38),osl(PAO.replace('float lado=1-fabs(Nn[2]);','float lado=sm(.4,1.,Nn[2]);').replace('#C07D38,#8A4C1E','#D3954A,#A5662A').replace('#6E3814,sm(.35,.6,sn(p*3.1+vector(5)))*.35','#8E5422,sm(.35,.6,sn(p*3.1+vector(5)))*.30')+FUNDA,'pao',s='2,5,1'),.040,9000,masc=masc)
# ---- meias secas, dobradas uma sobre a outra
MEIA='''
float uu=M[0];float vv=M[1];float ca=sm(.0,.02,-.42-uu);float fu=(uu+1)*27.0;float fv=vv*24+.5*floor(fu);float px=fu-floor(fu)-.5,py=fv-floor(fv)-.5;float pt=sm(.62,.10,hypot(px*1.05,py*1.15+.55*fabs(px)));float re=sin(vv*44)*.5+.5;
float li=uu*3.6+.2;float fa=li-floor(li);color a=mix(#D8392B,#E95B46,un(Q*3));color b=mix(#F7EBD0,#FFF7E6,un(Q*3));color am=mix(#F2B021,#FFCB4C,un(Q*3));
color c=mix(b,a,sm(.46,.50,fa)*sm(1.,.96,fa));c=mix(c,am,max(ca,max(sm(.70,.73,uu),sm(.23,.19,hypot((uu-.10)*1.25,vv-.27)))));
float fel=fbm(Q*16,3);c*=.90+.12*pt+.05*fel;cor=c;rug=.95;alt=mix(.0075*pt,.016*re,ca)+.003*fel;'''
@peca('meias',1024,dist=.6,folga=True)
def _():
    P=[(-1.12,.38),(-.35,.40),(.16,.36),(.50,.12),(.70,-.26),(.86,-.62)]
    C_=np.array([(p.x,p.y)for p in curva([(a,b,0)for a,b in P],10)],'f4');S_=np.r_[0,np.cumsum(np.linalg.norm(np.diff(C_,axis=0),axis=1))];S_=S_/S_[-1]*2-1
    def um(p,i):
        a=[.03,-.07][i];dx,dy=[(0,.0),(.05,.05)][i];x=(p[:,0]-dx)*math.cos(a)+(p[:,1]-dy)*math.sin(a);y=-(p[:,0]-dx)*math.sin(a)+(p[:,1]-dy)*math.cos(a);q=np.stack([x,y],1);D=np.full(len(p),9.,'f4');U=np.zeros(len(p));V__=np.zeros(len(p))
        for k in range(len(C_)-1):
            A,B=C_[k],C_[k+1];e=B-A;t=np.clip((q-A)@e/(e@e),0,1);w=q-A-t[:,None]*e;d=np.hypot(w[:,0],w[:,1]);m=d<D;D=np.where(m,d,D);U=np.where(m,S_[k]+(S_[k+1]-S_[k])*t,U);V__=np.where(m,(e[0]*w[:,1]-e[1]*w[:,0])/np.hypot(*e),V__)
        cano=np.clip((-.42-U)/.03,0,1);raio=.300+.022*cano-.03*np.clip(U-.5,0,1)+.075*np.exp(-((U-.12)/.16)**2)*np.clip(V__/.2+.2,0,1);z=p[:,2]-[.0,.235][i]-.014*np.sin(p[:,0]*3+i);h=.245;d2=D-raio;d2=np.maximum(d2,-(x+1.20));return extr(d2,z,h,.095)+.007*ondas(p,4,2,i+3),U,V__
    f=lambda p:np.minimum(um(p,0)[0],um(p,1)[0])
    def masc(v,n):
        a,b=um(v,0),um(v,1);k=a[0]<b[0];return np.stack([np.where(k,a[1],b[1]),np.where(k,a[2],b[2]),k*1.],1)
    E=.82;implicita(lambda p:f(p/E)*E,(-1.12,-.88,-.05),(1.14,.77,.49),osl(MEIA,'meia'),.026,7000,masc=lambda v,n:masc(v/E,n))
# ---- o que volta: a casquinha do pao e as sementes
@peca('casquinha',512,dist=.4,folga=True)
def _():
    m=osl(PAO+FUNDA,'pao',s='4,1,2');ce=V((.02,.93))
    def f(p):
        q=p+np.array([-.10,.93,0],'f4');d=f_pao(q);d=si(d,q[:,0]-.62,.02);bo=q[:,1]*0+9
        for i,(x,y,r)in enumerate(((-.66,.62,.20),(-.40,.56,.21),(-.13,.60,.20),(.12,.55,.215),(.36,.60,.20),(.60,.57,.20))):bo=np.minimum(bo,np.hypot(q[:,0]-x,q[:,1]-y)-r)
        bo=np.minimum(bo,q[:,1]-.60);bo=np.minimum(bo,np.hypot(q[:,0]-.72,q[:,1]-.90)-.20);return ss(d,bo,.02)+.008*ondas(p,9,2,3)*(bo<.06)
    implicita(f,(-.98,-.46,-.05),(.60,.30,.30),m,.022,3200,masc=lambda v,n:np.stack([np.maximum(-d_pao(v+np.array([-.10,.93,0])),0),v[:,0]*0,v[:,0]*0],1))
@peca('sementes',256,dist=.2,folga=True)
def _():
    m=osl('float g=fbm(Q*9,3);float ve=fbm(vector(Q[0]*30,Q[1]*30,Q[2]*30),2);cor=mix(#D9C48E,#F4E7C0,sm(-.4,.5,g));cor=mix(cor,#A88850,sm(.2,.6,ve)*.35);rug=.40;alt=.002*ve;'+FUNDA,'semente');g=np.random.default_rng(5)
    for x,y,a in((-.16,.08,.4),(.05,.15,1.9),(.17,-.02,2.8),(-.03,-.06,1.1),(-.20,-.13,2.2),(.12,-.18,.1)):
        d=V((math.cos(a),math.sin(a),0))*.062;varre([V((x,y,.042))-d,V((x,y,.046)),V((x,y,.040))+d],lambda t:.040*(1-.62*t),m,k=10)
