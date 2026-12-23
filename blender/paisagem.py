# Vista da janela (arte/paisagem.png): a vila de praia la embaixo, com mar, morros, coqueiros, casinhas e a escola.
# E uma maquete 3D em metros, renderizada no Cycles com ceu transparente (quem pinta o ceu e shaders/ceu.gdshader)
# e acabada com um filtro de pincel. uso: blender -b -t 8 -P blender/paisagem.py -- [rascunho] [saida=arquivo.png]
import sys,os;sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from formas import *
from materiais import osl
import imagem as im
ARG=sys.argv[sys.argv.index('--')+1:]if'--'in sys.argv else[]
RAS='rascunho'in ARG;SAIDA=next((x[6:]for x in ARG if x.startswith('saida=')),im.ARTE+'paisagem.png')
LAR,ALT_=2240,1280;HOR=.5375;OLHO=12.;K=math.tan(math.radians(25));AR='#B4D2DF'
G=np.random.default_rng(11);passo=im.passo;S.render.engine='CYCLES';S.cycles.device='CPU';S.cycles.shading_system=True   # antes dos materiais: o no de OSL so compila com o Cycles ativo
def lugar(u,d):return u*d*K,d                                   # u = -1..1 na largura do quadro, d = distancia

# ---- materiais: a cor vem do OSL; o ar clareia tudo com a distancia
def pinta(corpo,nome='m',q='obj',trans=0,emis=False,**par):
    m=osl(corpo,nome,**par);t=m.node_tree;N=t.nodes;L=t.links;s=N['osl']
    if q!='loc':
        for l in list(s.inputs['Q'].links):L.remove(l)
        n=N.new('ShaderNodeTexCoord'if q=='obj'else'ShaderNodeNewGeometry');L.new(n.outputs['Object'if q=='obj'else'Position'],s.inputs['Q'])
    L.new(s.outputs['cor'],N['dif'].inputs['Color']);b=N['dif'].outputs[0]
    if trans:
        r=N.new('ShaderNodeBsdfTranslucent');L.new(s.outputs['cor'],r.inputs['Color']);x=N.new('ShaderNodeMixShader');x.inputs[0].default_value=trans;L.new(b,x.inputs[1]);L.new(r.outputs[0],x.inputs[2]);b=x.outputs[0]
    if emis:L.new(s.outputs['cor'],N['emi'].inputs[0]);b=N['emi'].outputs[0]
    v=N.new('ShaderNodeCameraData').outputs['View Distance']
    for op,k in(('SUBTRACT',80),('MAXIMUM',0),('DIVIDE',-1700),('EXPONENT',0)):a=N.new('ShaderNodeMath');a.operation=op;L.new(v,a.inputs[0]);a.inputs[1].default_value=k;v=a.outputs[0]
    e=N.new('ShaderNodeEmission');e.inputs[0].default_value=lin(AR);x=N.new('ShaderNodeMixShader');L.new(v,x.inputs[0]);L.new(e.outputs[0],x.inputs[1]);L.new(b,x.inputs[2]);L.new(x.outputs[0],N['sai'].inputs[0]);return m
COSTA='float ys=112+9*sin(Q[0]*.028+.4)+20.4*log(1+exp((Q[0]-2)/8.));float dy=.252*cos(Q[0]*.028+.4)+2.55/(1+exp(-(Q[0]-2)/8.));'
def costa(x):x=np.asarray(x,'f8');return 112+9*np.sin(x*.028+.4)+20.4*np.logaddexp(0,(x-2)/8)
def seco(x,y):x=np.asarray(x,'f8');dy=.252*np.cos(x*.028+.4)+2.55/(1+np.exp(-(x-2)/8));return(costa(x)-y)/np.sqrt(1+dy*dy) # metros para dentro da praia
def terra(x,y):
    s=seco(x,y);h=np.where(s>0,1.9*(1-np.exp(-np.maximum(s,0)/14)),s*.08)+1.0*passo(12,40,s)
    h+=8.2*np.exp(-(((x-58)/25)**2+((y-182)/32)**2))*passo(1,16,s)+3.5*np.exp(-(((x-88)/30)**2+((y-120)/40)**2));p=np.stack([x,y,x*0],-1).reshape(-1,3)
    return h+(.13*ondas(p,.16,2,3)*passo(3,12,s).reshape(-1)).reshape(np.shape(x))
def verde(x,y): # onde a restinga cobre a areia
    p=np.stack([x,y,x*0],-1).reshape(-1,3);s=seco(x,y);n=ondas(p,.11,3,8).reshape(np.shape(x));xp=1.2+3.4*np.sin(y*.045+.4)
    c=1-passo(1.0,2.6,np.abs(x-xp)+.5*n);c=np.maximum(c,(1-passo(.8,2.2,np.abs(y-(57.5+1.6*np.sin(x*.12)))+.5*n))*(np.abs(x)<34));return passo(9,17,s+6*n)*(1-c*(s>4))
def chao_z(x,y):return float(terra(np.array([x*1.]),np.array([y*1.]))[0])
def grade(U,D,f,m,nome,masc=None):
    u,d=np.meshgrid(U,D);x=u*d*K;y=d;z=f(x,y);n=len(U);k=len(D);i=(np.arange(k-1)[:,None]*n+np.arange(n-1)).ravel();fs=np.stack([i,i+1,i+n+1,i+n],1)
    M=np.stack([masc(x,y),x*0,x*0],-1).reshape(-1,3)if masc else None;return malha(np.stack([x,y,z],-1).reshape(-1,3),fs.tolist(),m,nome,masc=M)
CHAO=pinta(COSTA+'''float s=(ys-Q[1])/sqrt(1+dy*dy);float g=fbm(Q*.22,4);float f=fbm(Q*1.7,3);
color a=mix(#F2DFB4,#E3C78F,clamp(.45+.7*g+.25*f,0,1));a=mix(a,#C9AE80,poco(Q*vector(1.1,1.1,0),.16,.34,.35)*.35);
float w=1-sm(1.0,5.5+2*fbm(Q*.16,2),s);a=mix(a,#C7AA7C,w*.75);a=mix(a,#BFD8D6,w*sm(.1,.5,fbm(vector(Q[0]*.09,Q[1]*.3,2),2)+.25)*.45);
float e=1-sm(0,.45+.5*un(Q*.35),fabs(s-.9-1.1*sn(vector(Q[0]*.13,Q[1]*.05,1))));a=mix(a,#FFFDF4,e*.8);
color ve=mix(#8FAE5C,#5E8F48,clamp(.5+.9*fbm(Q*.35,4),0,1));ve=mix(ve,#C2BE72,sm(.05,.5,fbm(Q*.12+vector(9),3))*.6);ve*=1+.25*f;
cor=mix(a,ve,sm(.25,.75,M[0]+.35*f));alt=.05*f+.03*g;''','chao','mundo')
MAR=pinta(COSTA+'''float s=(Q[1]-ys)/sqrt(1+dy*dy);float d=hypot(Q[0],Q[1]);float ux=Q[0]/Q[1];float l=log(d);float n=fbm(vector(Q[0]*.045,Q[1]*.022,3),3);
color c=mix(#BFE7D6,#5DBDBD,sm(0,26,s+8*n));c=mix(c,#2F97A9,sm(16,95,s+26*n));c=mix(c,#2A86A6,sm(120,420,d)*.6);c=mix(c,#9BD0D8,sm(500,9000,d));
c*=1+.10*fbm(vector(ux*7,l*6,1),4);float px=2402*12/d;
float o=sn(vector(ux*26,pow(px,.72)*.62,2))+.5*sn(vector(ux*70,pow(px,.72)*1.3,5));float lon=sm(4,30,px);c=mix(c,c*1.22+color(.03),sm(.25,.75,o)*.55*lon);c=mix(c,c*.84,sm(.3,.8,-o)*.5*lon);
float br=sm(.35,.62,sn(vector(ux*120,pow(px,.8)*1.1,9)))*exp(-pow((ux+.17)/.13,2))*sm(3,16,px);c=mix(c,#FFF6DC,br*.55);
float e=0;for(int k=0;k<4;k++){float j=k;float m=fbm(vector(Q[0]*.055,Q[1]*.055,11+j*3),3);float p=.4+j*5.2+j*j*1.5+m*(1.6+2.6*j);float g=.75+.35*j;float x=s-p;float corpo=x<0?1-sm(0,g*.55,-x):1-sm(0,g*2.4,x);
 float tem=k==0?1:sm(.36+.06*j,.60,un(vector(Q[0]*.045,Q[1]*.045,20+j*5))+.18*un(Q*.5));e=max(e,corpo*tem*(1-.12*j));if(k>0)c=mix(c,c*.86,(1-sm(0,g*1.2,fabs(x-g*2.2)))*tem*.4);}
e*=.72+.4*un(Q*1.3);c=mix(c,#FFFFFA,clamp(e,0,1)*.92);c=mix(c,#E9F3E4,(1-sm(0,3.4,s))*.45);cor=c;''','mar','mundo',emis=True)
def folha(a,b,c=None,trans=.35):return pinta('float r=M[0];color c=mix($a,$b,clamp(r*1.15-.08+.22*(M[1]-.5),0,1));c=mix(c,$c,sm(.90,.97,r));c*=.72+.42*M[1];cor=c;','folha','loc',trans,a=a,b=b,c=c or b)
F1=folha('#3F7A3E','#7FB04E');F2=folha('#2F6A45','#5F9C55');F3=folha('#5B8B3C','#B2C25A','#D9CE6C');FB=folha('#C23F79','#F08AB0','#FFD3DE');FL=folha('#4B8A43','#9CBF55','#FFF3E6');FE=folha('#5A9A45','#A6CB58','#D3BE5C',.45)
MIOLO=pinta('cor=#2B5636*(1+.3*fbm(Q*1.4,3));','miolo')
TRONCO=pinta('float a=Q[0]/.30+.25*sn(vector(Q[1]*3,Q[2]*3,floor(Q[0]/.30)));float r=a-floor(a);color c=mix(#B08E68,#8C6A4A,clamp(.5+fbm(Q*vector(.8,5,5),3),0,1));c=mix(c,#5F4632,1-sm(0,.28,r));cor=c;alt=.05*r;','tronco','loc')
MADE=pinta('cor=mix(#A9835C,#7D5A3C,clamp(.5+.9*fbm(Q*vector(3,3,.7),3),0,1));','madeira')
BRANCO=pinta('cor=#FBF5E8*(1+.05*fbm(Q*2,2));','branco');VIDRO=pinta('cor=mix(#4E7282,#9CC4CE,sm(-.35,.5,Q[2]*1.1+Q[0]*.6+.2*sn(Q*3)));','vidro')
def tinta(c):return pinta('cor=$c*(1+.10*fbm(Q*2.2,3));','tinta',c=c)
def reboco(c,b='#FFFFFF',hb=.0):return pinta('float n=fbm(Q*.9,4);color c=$c*(1+.07*n);c=mix(c,$c*color(.80,.78,.76),sm(.12,.5,fbm(vector(Q[0]*1.6,Q[1]*1.6,Q[2]*.35),3))*.16);c=mix(c,$b*(1+.05*n),1-sm($h-.03,$h+.03,Q[2]+.02*n));c*=.86+.14*sm(0,.7,Q[2]);cor=c;alt=.02*n;','reboco',c=c,b=b,h=hb)
def telha(tom=0.):return pinta('''float i=floor(Q[0]/.46),ag=fabs(Q[1])*1.13/.52;float j=floor(ag);float r=noise("hash",vector(i,j,sign(Q[1])*3+7));float n=fbm(Q*.7+vector(5),3);color c=mix(#C9694A,#E0906A,r);c=mix(c,#A9523A,sm(.72,.95,r)*.7);c=mix(c,#8E6B55,sm(.12,.5,n)*.45);
float fv=ag-floor(ag);c*=.80+.24*sm(0,.25,1-fv);c=mix(c,color(.62,.40,.30)*(.7+.5*r),max(0,$t));c=mix(c,color(.86,.50,.26)*(.75+.4*r),max(0,-($t)));cor=c;''','telha',t=float(tom))
TELHA=telha()

# ---- folhagem: losangos dobrados, cada um com seu tom
def folhas(P,N_,tam,m,sem=0,larg=.5,esp=.45,alt=None):
    g=np.random.default_rng(sem);n=len(P);N_=N_+g.normal(0,esp,(n,3));N_/=np.linalg.norm(N_,axis=1,keepdims=True);T=np.cross(N_,g.normal(size=(n,3)));T/=np.linalg.norm(T,axis=1,keepdims=True)+1e-9;B=np.cross(N_,T);L=(tam*g.uniform(.65,1.35,n))[:,None]
    q=np.stack([P-T*L*.5,P+B*L*larg*.5+N_*L*.06,P+T*L*.5-N_*L*.16,P-B*L*larg*.5+N_*L*.06],1).reshape(-1,3);r=np.repeat(g.random(n),4);a=np.repeat(np.ones(n)*.5 if alt is None else alt,4);i=np.arange(n)*4
    return malha(q,np.stack([i,i+1,i+2,i+3],1).tolist(),m,'folhas',masc=np.stack([r,a,r*0],1),liso_=False)
def copa(bolas,n,tam,m,sem=0,larg=.5,miolo=True):
    'bolas = [(x,y,z,r)...]: folhas na casca, miolo escuro por dentro'
    g=np.random.default_rng(sem);b=np.array(bolas,'f8');w=b[:,3]**2;i=g.choice(len(b),n,p=w/w.sum());v=g.normal(size=(n,3));v[:,2]+=.35;v/=np.linalg.norm(v,axis=1,keepdims=True);P=b[i,:3]+v*b[i,3:4]*g.uniform(.82,1.05,(n,1))
    ok=np.ones(n,bool)
    for x,y,z,r in b:ok&=np.linalg.norm(P-[x,y,z],axis=1)>r*.80
    P=P[ok];v=v[ok];z0,z1=P[:,2].min(),P[:,2].max();folhas(P,v,tam,m,sem,larg,alt=(P[:,2]-z0)/(z1-z0+1e-6))
    if miolo:
        for x,y,z,r in b:add(ball(lambda p:p*r*.86,16,10),'miolo',MIOLO,(x,y,z))
def moita(x,y,r,m=None,sem=0,alt=.8,n=None):
    g=random.Random(sem);z=chao_z(x,y);B=[(x+g.uniform(-.7,.7)*r,y+g.uniform(-.4,.4)*r,z+r*alt*g.uniform(.25,.62),r*g.uniform(.42,.68))for _ in range(5)];copa(B,n or int(900*r),.30,m or F1,sem)
def arvore(x,y,h,r,m=None,sem=0):
    g=random.Random(sem);z=chao_z(x,y);varre([(x,y,z-.2),(x+.1,y,z+h*.3),(x-.1*h*.2,y,z+h*.62)],lambda t:.30-.12*t,TRONCO,k=8,m_locs=True)
    B=[(x+r*g.uniform(-.8,.8),y+r*g.uniform(-.6,.6),z+h*.62+r*g.uniform(.0,.75),r*g.uniform(.45,.72))for _ in range(8)];copa(B,int(1500*r),.42,m or F2,sem)
def capim(n,sem,u0,u1,d0,d1,m,h=.6,cond=None):
    g=np.random.default_rng(sem);u=g.uniform(u0,u1,n);d=np.exp(g.uniform(math.log(d0),math.log(d1),n));x=u*d*K;y=d;v=verde(x,y);ok=(v>.45)&(g.random(n)<v)if cond is None else cond(x,y,v);x=x[ok];y=y[ok];z=terra(x,y);n=len(x);k=6;x,y,z=(np.repeat(a,k)for a in(x,y,z));n*=k
    a=g.uniform(0,TAU,n);l=h*g.uniform(.5,1.2,n);b=np.stack([x+g.normal(0,.10,n),y+g.normal(0,.10,n),z-.03],1);i=np.stack([np.cos(a)*.42*l,np.sin(a)*.42*l,l],1);s=np.stack([-np.sin(a),np.cos(a),a*0],1)*.045
    q=np.stack([b-s,b+s,b+i*[.45,.45,.62]+s*.7,b+i],1).reshape(-1,3);r=np.repeat(g.random(n),4);t=np.tile([.2,.2,.7,1.],n);j=np.arange(n)*4;malha(q,np.stack([j,j+1,j+2,j+3],1).tolist(),m,'capim',masc=np.stack([r,t,r*0],1),liso_=False)
# ---- coqueiro: folhas pinadas de verdade, cocos e tronco com aneis
def coqueiro(u,d,topo,incl=0.,sem=0,esc=1.,nf=19,lados=46):
    'topo = altura do olho da copa no mundo; incl = quanto o tronco deita em x'
    g=np.random.default_rng(sem);x,y=lugar(u,d);z=chao_z(x,y)-.2;H=topo-z;P=[(x-incl*(1-t)**1.7*1.,y+.4*math.sin(t*2.5),z+H*t)for t in np.linspace(0,1,14)];varre(P,lambda t:esc*(.15+.05*(1-t)+.16*max(0,1-t*9)**2),TRONCO,k=10,m_locs=True);c=np.array(P[-1]);V_=[];F_=[];M_=[]
    for i in range(nf):
        az=i*2.39996+g.uniform(-.25,.25);id_=i/(nf-1);el=math.radians(78-100*id_**.8+g.uniform(-6,6));L=esc*g.uniform(3.5,4.3)*(.72+.28*min(1,id_*3));q=.18+.42*math.cos(el)*(1-.3*id_);h=np.array([math.cos(az),math.sin(az),0]);up=np.array([0,0,1.]);T=np.linspace(0,1,lados);R=c+h*(math.cos(el)*L*T)[:,None]+up*(math.sin(el)*L*T-q*L*T**2)[:,None]
        varre([tuple(p)for p in R[::5]],lambda t:esc*(.045*(1-t)+.012),FE,k=5,topo=False,masc=lambda p:(.55,.75,0));tg=np.gradient(R,axis=0);tg/=np.linalg.norm(tg,axis=1,keepdims=True);lat=np.cross(tg,up);lat/=np.linalg.norm(lat,axis=1,keepdims=True)+1e-9;tom=g.random()
        for s in(-1,1):
            for j in range(3,lados):
                t=T[j];l=esc*.95*math.sin(math.pi*min(1,t*.86+.12))**.6*g.uniform(.85,1.1);cai=.30+.55*id_+g.uniform(-.1,.1);dr=lat[j]*s*.86+tg[j]*.55-up*cai*.5;dr/=np.linalg.norm(dr);a=R[j];b=a+dr*l*.5-up*cai*l*.06;e=a+dr*l-up*cai*l*.34;w=tg[j]*esc*.052;k=len(V_)
                V_+=[a-w*.6,a+w*.6,b+w,b-w,e];F_+=[(k,k+1,k+2,k+3),(k+3,k+2,k+4)];r=min(.88,max(0,tom*.5+g.random()*.4+(.12 if id_<.4 else 0)));r=.95 if id_>.93 else r;M_+=[(r,.55,0)]*2+[(r,.85,0)]*2+[(r,1,0)]
    malha(V_,F_,FE,'copa',masc=M_,liso_=False)
    for i in range(7):a=i*TAU/7+.3;add(ball(lambda p:V((p.x,p.y,p.z*1.18))*.17*esc,14,10),'coco',COCO,(c[0]+.24*esc*math.cos(a),c[1]+.24*esc*math.sin(a),c[2]-.22*esc-.1*(i%2)))
COCO=pinta('cor=mix(#7E9A3E,#B59A4C,un(Q*3));','coco')
# ---- casinhas: cumeeira no eixo x local; lado='frente' poe a fachada na agua do telhado, 'oitao' na empena
def bloco(lo,hi,m,b=.03):
    x0,y0,z0=lo;x1,y1,z1=hi;c=((x0+x1)/2,(y0+y1)/2,(z0+z1)/2);a=[(x-c[0],y-c[1],z-c[2])for x,y,z in((x0,y0,z0),(x1,y0,z0),(x1,y1,z0),(x0,y1,z0),(x0,y0,z1),(x1,y0,z1),(x1,y1,z1),(x0,y1,z1))]
    o=malha(a,[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],m,'bloco',liso_=False);o.location=c
    if b:q=o.modifiers.new('b','BEVEL');q.width=min(b,.3*min(x1-x0,y1-y0,z1-z0));q.segments=2
    return o
def monta(f,x,y,z,rot,esc=1.):
    a=set(C.objects);f();M=Matrix.Translation((x,y,z))@Matrix.Rotation(rot,4,'Z')@Matrix.Scale(esc,4)
    for o in set(C.objects)-a:o.matrix_world=M@o.matrix_basis
def telhado(w,d,h,a,bx=.4,by=.55,m=None):
    m=m or TELHA
    b=math.atan2(a,d/2);L=(d/2+by)/math.cos(b);nx=round((w+2*bx)/.46);nv=round(L/.52);X=np.linspace(-w/2-bx,w/2+bx,nx*6+1);fr=np.array([0,.5,.97]);v=np.concatenate([k+fr for k in range(nv)])
    for s in(-1,1):
        x,vv=np.meshgrid(X,v);al=.10*np.abs(np.sin(np.pi*(x+w/2+bx)/.46))**.75+.07*(vv-np.floor(vv));t=vv/nv*L;P=np.stack([x,s*(t*math.cos(b)+al*math.sin(b)),h+a+.06-t*math.sin(b)+al*math.cos(b)],-1).reshape(-1,3);n=len(X);i=(np.arange(len(v)-1)[:,None]*n+np.arange(n-1)).ravel();fs=np.stack([i,i+n,i+n+1,i+1],1)if s<0 else np.stack([i,i+1,i+n+1,i+n],1)
        o=malha(P,fs.tolist(),m,'telhado');q=o.modifiers.new('s','SOLIDIFY');q.thickness=.07;q.offset=-1
    X=np.linspace(-w/2-bx,w/2+bx,round((w+2*bx)/.5)*3+1);varre([(x,0,h+a+.13+.03*(i%3==0))for i,x in enumerate(X)],.17,m,k=10)
def lampada(p):o=bpy.data.objects.new('lampada',None);C.objects.link(o);o.location=p   # so acende de noite
def fachada(M,itens,cj,cp):
    'itens = [(tipo,a,...)] num plano: a = ao longo da parede, z = altura, para fora = -y'
    a_=set(C.objects)
    for t,a,*r in itens:
        if t=='p':
            bloco((a-.62,-.09,0),(a+.62,.1,2.30),BRANCO);bloco((a-.47,-.13,.02),(a+.47,0,2.14),cp)
            for z in(.55,1.42):bloco((a-.30,-.16,z-.32),(a+.30,0,z+.32),cp,.05)
            add(ball(lambda p:p*.05,8,6),'macaneta',DOURADO,(a+.36,-.17,1.05));bloco((a-.9,-.75,-.5),(a+.9,.1,.02),PEDRA,.05);lampada((a+.92,-.42,2.25))
        else:
            z=r[0]if r else 1.45;l=r[1]if len(r)>1 else .56;bloco((a-l-.10,-.08,z-.66),(a+l+.10,.1,z+.66),BRANCO);bloco((a-l,-.10,z-.56),(a+l,0,z+.56),VIDRO,0)
            for k in(-l/2,0,l/2)if l>.8 else(0,):bloco((a+k-.03,-.13,z-.56),(a+k+.03,0,z+.56),BRANCO,.01)
            bloco((a-l,-.13,z-.03),(a+l,0,z+.03),BRANCO,.01);bloco((a-l-.2,-.24,z-.76),(a+l+.2,.1,z-.66),BRANCO)
            if t=='j':
                for s in(-1,1):
                    bloco((a+s*(l+.36)-.27,-.15,z-.60),(a+s*(l+.36)+.27,-.04,z+.60),cj)
                    for k in range(6):bloco((a+s*(l+.36)-.20,-.185,z-.47+k*.18),(a+s*(l+.36)+.20,-.1,z-.36+k*.18),cj,.02)
            if t=='f':
                bloco((a-.62,-.42,z-.90),(a+.62,-.10,z-.68),MADE);g=np.random.default_rng(int(abs(a)*90)+3);n=170;P=np.stack([g.uniform(a-.62,a+.62,n),g.uniform(-.48,-.12,n),z-.66+g.uniform(0,.36,n)],1);folhas(P,np.tile([0,-.4,1.],(n,1)),.17,F1,3);n=60;P=np.stack([g.uniform(a-.62,a+.62,n),g.uniform(-.52,-.16,n),z-.50+g.uniform(0,.30,n)],1);folhas(P,np.tile([0,-1.,.6],(n,1)),.17,FB,4,.9)
    for o in set(C.objects)-a_:o.matrix_basis=M@o.matrix_basis
PEDRA=pinta('cor=mix(#CFC3AE,#B0A28C,un(Q*2.5));','pedra');DOURADO=pinta('cor=mix(#D9A23A,#FFD978,sm(-.3,.6,Nn[2]+.5*Nn[0]*-1));','dourado')
def casa(w,d,h,a,parede,itens,cj,cp,lado='frente',barra=None,extra=None,tom=0.):
    m=reboco(parede,*((barra,.75)if barra else()));pf=[(-d/2,-2.2),(d/2,-2.2),(d/2,h),(0,h+a),(-d/2,h)];vs=[(s*w/2,y,z)for s in(-1,1)for y,z in pf];o=malha(vs,[(4,3,2,1,0),(5,6,7,8,9)]+[(i,(i+1)%5,5+(i+1)%5,5+i)for i in range(5)],m,'corpo',liso_=False);q=o.modifiers.new('b','BEVEL');q.width=.05;q.segments=2;telhado(w,d,h,a,m=telha(tom)if tom else None)
    cj=tinta(cj);cp=tinta(cp);F=Matrix.Translation((0,-d/2,0));E=Matrix.Translation((w/2,0,0))@Matrix.Rotation(math.pi/2,4,'Z');O=Matrix.Translation((-w/2,0,0))@Matrix.Rotation(-math.pi/2,4,'Z')
    for k,l in itens.items():fachada({'f':F,'d':E,'e':O}[k],l,cj,cp)
    if extra:extra()
def vila(u,d,rot,*a,esc=1.,**k):
    x,y=lugar(u,d);monta(lambda:casa(*a,**k),x,y,chao_z(x,y),rot,esc);return x,y
def escola():
    casa(15,7.5,3.7,2.1,'#FBF3E0',{'f':[('v',-5.9,1.75,.85),('v',-3.3,1.75,.85),('p',0),('v',3.3,1.75,.85),('v',5.9,1.75,.85)],'e':[('v',-1.8,1.75,.8),('v',1.8,1.75,.8)],'d':[('v',-1.8,1.75,.8),('v',1.8,1.75,.8)]},'#3F86B3','#3F86B3',barra='#5FA3C6')
    # sineira com o sino dourado
    m=reboco('#FBF3E0');y0=-4.15;arco=[(-1.55,3.2),(1.55,3.2),(1.55,6.7)]+[(1.55*math.cos(t),6.7+.55*math.sin(t))for t in np.linspace(.25,math.pi-.25,9)]+[(-1.55,6.7)];vao=[(.80,4.3)]+[(.80*math.cos(t),5.75+.80*math.sin(t))for t in np.linspace(0,math.pi,15)]+[(-.80,4.3)]
    bm=bmesh.new();A=[bm.verts.new((x,z,0))for x,z in arco];B=[bm.verts.new((x,z,0))for x,z in vao];ed=[bm.edges.new((q[i],q[(i+1)%len(q)]))for q in(A,B)for i in range(len(q))];bmesh.ops.triangle_fill(bm,use_beauty=True,edges=ed);r=bmesh.ops.extrude_face_region(bm,geom=bm.faces[:]);bmesh.ops.translate(bm,verts=[v for v in r['geom']if isinstance(v,bmesh.types.BMVert)],vec=(0,0,.95));bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:]);add(bm,'sineira',m,(0,y0+.95,0),(math.pi/2,0,0),sm=False)
    for s in(-1,1):o=bloco((-1.12,-.72,-.12),(1.12,.72,.12),TELHA);o.location=(s*.93,y0+.47,7.17);o.rotation_euler=(0,s*.40,0)
    torno(bez([(.62,0),(.60,.06,.03),(.43,.34,.2),(.36,.70,.15),(.22,.90,.12),(0,.94)],5),DOURADO,28,loc=(0,y0+.47,4.72));add(ball(lambda p:p*.11,10,8),'badalo',DOURADO,(0,y0+.47,4.70));varre([(-.8,y0+.47,5.72),(.8,y0+.47,5.72)],.06,MADE,k=8)
    # mastro com bandeira
    varre([(9.6,-5.5,0),(9.6,-5.5,8.6)],.07,BRANCO,k=8);n=16;P=[(9.68+2.5*i/n,-5.5+.16*math.sin(i*.8),8.3-1.5*j/6-.10*math.sin(i*.55))for j in range(7)for i in range(n+1)];malha(P,[(j*(n+1)+i,(j+1)*(n+1)+i,(j+1)*(n+1)+i+1,j*(n+1)+i+1)for j in range(6)for i in range(n)],pinta('float x=(Q[0]-10.93)/1.15,y=(Q[2]-7.5)/.68;float r=fabs(x)+fabs(y);cor=mix(#F6CF45,#3D9A57,sm(.86,.92,r));cor=mix(#2F5F9E,cor,sm(.34,.40,hypot(x*1.15,y*.68)));','bandeira'),'bandeira')
def barco(x,y,rot,c1,c2,esc=1.,z=None):
    def f():
        R=[]
        for t in np.linspace(-1,1,25):
            w=.80*max(.02,(1-abs(t)**2.6))**.8;zt=.62+.55*t*t+.10*t;zb=.40*abs(t)**4;q=[];K_=np.linspace(-1,1,13)
            for k in K_:a=k*math.pi/2;q.append((t*3.1,w*math.sin(a),zb+(zt-zb)*(1-abs(math.cos(a))**.75)))
            for k in K_[::-1]:a=k*math.pi/2;q.append((t*3.02,(w-.07)*math.sin(a)if w>.09 else .005*math.sin(a),zb+.09+(zt-zb-.09)*(1-abs(math.cos(a))**.75)))
            R.append(q)
        loft(R,pinta('float z=Q[2]-.55*pow(Q[0]/3.1,2)-.1*Q[0]/3.1;color c=mix($b,$a,sm(.20,.23,z));c=mix(c,#FFF8EA,sm(.44,.46,z));cor=c*(1+.08*fbm(Q*3,3));','barco',a=c1,b=c2),'barco')
        for t in(-1.5,-.2,1.2):bloco((t-.14,-.70,.50),(t+.14,.70,.56),MADE)
    monta(f,x,y,chao_z(x,y)-.05 if z is None else z,rot,esc)
def jangada(u,d,cor,vira=1,esc=1.):
    def f():
        for i in range(6):varre([(-2.9,-.75+i*.3,.12),(2.6,-.75+i*.3,.12),(3.1,-.72+i*.29,.28)],.15,MADE,k=8)
        varre([(.9,0,.2),(.5,0,3.2),(-.2,0,6.6)],lambda t:.08-.04*t,MADE,k=8);n=14;P=[];I={}
        for i in range(n+1):
            for j in range(n+1-i):a=i/n;b=j/n;c=1-a-b;p=np.array([.86,0,.9])*c+np.array([-.2,0,6.5])*a+np.array([-4.3,0,1.3])*b;p[1]+=-1.0*(a*b+b*c+c*a)*1.4;I[i,j]=len(P);P.append(p)
        F_=[(I[i,j],I[i+1,j],I[i,j+1])for i in range(n)for j in range(n-i)]+[(I[i+1,j],I[i+1,j+1],I[i,j+1])for i in range(n)for j in range(n-i-1)]
        malha(P,F_,pinta('color c=mix(#FFF6E2,$c,sm(.98,1.02,Q[2]*.5+.02*Q[0])*(1-sm(1.55,1.6,Q[2]*.5+.02*Q[0])));cor=c*(1+.05*fbm(Q*1.5,3));','vela',trans=.3,c=cor),'vela')
    x,y=lugar(u,d);monta(f,x,y,0,0 if vira>0 else math.pi-.5,esc)
def guardasol(x,y,c1,c2,esc=1.):
    def f():
        varre([(0,0,-.2),(.05,0,2.0)],.035,BRANCO,k=8);n=48;pf=[(1.35,1.62),(1.1,1.86),(.75,2.05),(.38,2.17),(0,2.2)];torno(pf,pinta('float a=atan2(Q[1],Q[0])/6.28318*8;cor=mix($a,$b,step(.5,(a-floor(a))));','sol',trans=.25,a=c1,b=c2),n,ang=3,def_=lambda p:V((p.x,p.y,p.z-.06*abs(math.sin(math.atan2(p.y,p.x)*4))*(p.xy.length/1.3)**2)))
    monta(f,x,y,chao_z(x,y),.3,esc)
def cerca(P,m,passo_=.42,h=1.05):
    P=curva([(x,y,0)for x,y in P],14);ac=0;an=P[0]
    for p in P:
        ac+=(p-an).length;an=p
        if ac>=passo_:ac=0;z=chao_z(p.x,p.y);g=random.uniform(-.04,.04);bloco((p.x-.11,p.y-.03,z-.1),(p.x+.11,p.y+.03,z+h+g),m,.03)
    for q in(.35,.70):varre([(p.x,p.y+.05,chao_z(p.x,p.y)+q)for p in P[::4]],.055,m,k=6)
def varal(a,b,cores):
    (x0,y0),(x1,y1)=a,b;z0,z1=chao_z(*a),chao_z(*b);p=lambda t:V((x0+(x1-x0)*t,y0+(y1-y0)*t,(z0+(z1-z0)*t)+2.15-.45*4*t*(1-t)*.6))
    for t,z in((0,z0),(1,z1)):q=p(t);varre([(q.x,q.y,z-.2),(q.x,q.y,q.z+.1)],.05,MADE,k=6)
    varre([p(t)for t in np.linspace(0,1,20)],.012,BRANCO,k=5);n=len(cores)
    for i,c in enumerate(cores):
        t0=(i+.12)/n;t1=t0+.68/n;l=random.uniform(.8,1.25);k=12;P=[]
        for r in range(6):
            for j in range(k+1):q=p(t0+(t1-t0)*j/k);f=r/5;P.append((q.x,q.y+.10*math.sin(j*1.1+i)*f+.18*f*f,q.z-l*f))
        malha(P,[(r*(k+1)+j,(r+1)*(k+1)+j,(r+1)*(k+1)+j+1,r*(k+1)+j+1)for r in range(5)for j in range(k)],pinta('cor=$c*(1+.08*fbm(Q*3,2));','pano',trans=.3,c=c),'pano')
# ---- morros ao longe
def morro(U,D,f,cores,copa_,nome,campo=.25):
    a,b,c=cores
    def z(x,y):
        p=np.stack([x,y,x*0],-1).reshape(-1,3);h=f(x/(y*K),y);n=(ondas(p,.9/copa_,2,5)*.30+ondas(p,.16/copa_,3,6)).reshape(np.shape(x));return h*(1+.16*n)+copa_*.16*ondas(p,2.6/copa_,2,7).reshape(np.shape(x))*(h>1)-1.5
    m=pinta('float d1,d2,i;cel(vector(Q[0],Q[1],0)/$k,.9,d1,d2,i);float n=fbm(Q/($k*9),4);color c=mix($a,$b,clamp(.45+.9*n+.35*(i-.5),0,1));c=mix(c,$c,sm(.18,.34,fbm(Q/($k*16)+vector(4),3))*$f);c*=1.12-.42*d1;cor=c;alt=$k*.22*(1-d1);',nome,'mundo',a=a,b=b,c=c,k=float(copa_),f=float(campo));grade(U,D,z,m,nome)
def sino(x,c,l):return np.exp(-((x-c)/l)**2)

# ================= a vista
grade(np.linspace(-1.3,1.3,420),np.exp(np.linspace(math.log(33),math.log(640),520)),terra,CHAO,'chao',verde)
U_=np.linspace(-1.4,1.4,12);grade(U_,np.exp(np.linspace(math.log(60),math.log(40000),40)),lambda x,y:x*0,MAR,'mar')
morro(np.linspace(-.22,1.35,600),np.linspace(560,1050,150),lambda u,y:np.maximum(-3,-3+(15*sino(u,-.02,.055)+34*sino(u,.20,.13)+46*sino(u,.66,.25)+30*sino(u,1.15,.3))*sino(y,790,150)),('#5E9457','#8DB465','#C9CF87'),9.,'morro1',.7)
morro(np.linspace(-.35,1.4,420),np.linspace(1350,2300,90),lambda u,y:np.maximum(-5,-5+(100*sino(u,.36,.17)+62*sino(u,.80,.22)+70*sino(u,1.2,.2))*sino(y,1800,300)),('#5F9478','#86AF80','#A9C48F'),26.,'morro2',.25)
morro(np.linspace(-1.1,1.4,420),np.linspace(3300,4700,60),lambda u,y:np.maximum(-9,-9+(150*sino(u,.98,.22)+88*sino(u,.10,.16)+70*sino(u,-.74,.10)+44*sino(u,-.60,.09))*sino(y,4000,420)),('#6E9C98','#8DB5A6','#A5C6B2'),70.,'morro3',.2)
# farol na ponta do morro
def farol():
    c=pinta('float k=floor(Q[2]/3.2);cor=mix(#FBF5E8,#D8604A,step(.5,k*.5-floor(k*.5)));','farol');torno(bez([(2.4,-3),(1.6,13)],4),c,24);torno([(2.1,13),(2.1,13.5),(1.2,13.5),(1.2,15.6),(1.7,15.7),(0,17.6)],tinta('#C7503E'),24)
x,y=lugar(-.025,770);monta(farol,x,y,11,0,1.15)
# casinhas da ponta e da encosta
R_=random.Random(8);COR=['#F9B39C','#F8D98A','#AEDCD1','#FAEEDA','#F0988A','#A3CDE4','#DFBEDC']
for u,d in((.30,640),(.345,655),(.40,640),(.47,650),(.53,640),(.60,655),(.67,640),(.75,650),(.83,640),(.91,650),(.50,700),(.63,715),(.78,705)):
    x,y=lugar(u,d);monta(lambda:(bloco((-5,-4,-4),(5,4,4.4),reboco(R_.choice(COR)),0),telhado(10,8,4.4,2.6,.5,.7)),x,y,1.0 if d<660 else 9.,R_.uniform(-.3,.3),1.25)
# vila do meio, seguindo a praia
for i,(u,d,r)in enumerate(((.42,98,.10),(.60,108,-.12),(.80,104,.05),(.985,98,-.1),(.50,136,.2),(.90,136,-.12),(1.04,150,0),(.47,232,.25),(.545,262,.1),(.62,250,-.1),(.70,262,.1),(.79,246,0),(.88,262,0),(.97,240,.1),(-.97,86,.18),(-.58,92,.12),(-.80,98,-.1))):
    g=random.Random(i+40);c=COR[i%7];t=g.choice(['j','v']);w=g.uniform(6.4,8.2)
    if i%3==1:vila(u,d,r-math.pi/2+.1,w,6.0,3.0,1.8,c,{'d':[(t,-1.6),('p',.5),(t,2.1,1.45,.4)]if g.random()<.5 else[('p',-1.3),(t,1.2)],'f':[('v',-1),('v',1.4)],'e':[('v',0)]},g.choice(['#3F7F8C','#5C8F58','#C65B45']),g.choice(['#8A5A3C','#3F7F8C','#C65B45']),barra=g.choice([None,'#FFF8EA',COR[(i+2)%7]]),tom=g.choice((0,.4,-.4,.7)))
    else:vila(u,d,r,w,6.0,3.0,1.8,c,{'f':[(t,-2.1),('p',0),(t,2.1)],'d':[('v',0)],'e':[('v',0)]},g.choice(['#3F7F8C','#5C8F58','#C65B45']),g.choice(['#8A5A3C','#3F7F8C','#C65B45']),barra=g.choice([None,'#FFF8EA',COR[(i+2)%7]]),tom=g.choice((0,.4,-.4,.7)))
# as quatro casas da frente
AZ=lambda:(torno(bez([(.62,0),(.72,.95,.06),(.76,.98,.02),(.74,1.06,.04),(0,1.16)],4),tinta('#4C8FC4'),32,loc=(1.9,1.2,4.7)),bloco((1.2,.5,4.2),(2.6,1.9,4.72),PEDRA))
vila(-.80,63,.13,8.4,6.4,3.2,2.0,'#F9AF98',{'f':[('f',-2.5),('p',-.2),('j',2.35)],'d':[('v',-1.4),('v',1.4)]},'#3F8C86','#3F8C86',barra='#FFF6E4')
vila(-.49,69,-math.pi/2-.10,7.0,6.0,3.0,2.1,'#AEDDD1',{'d':[('j',-1.55),('p',.95),('v',0,3.55,.38)],'f':[('v',-1.5),('v',1.5)],'e':[('v',0)]},'#D26A4E','#8A5A3C',barra=None,tom=.45)
vila(.47,66,.10,6.6,5.8,3.0,1.9,'#F5A188',{'f':[('j',-1.75),('p',.7),('v',2.35,1.45,.40)],'e':[('v',-1.2),('v',1.3)],'d':[('v',0)]},'#FBF5E8','#5C8F58',barra='#FFF6E4',tom=-.45)
vila(.79,67,-.10,8.8,6.6,3.3,2.1,'#FADA86',{'f':[('j',-2.6),('p',.1),('f',2.6)],'e':[('v',-1.5),('v',1.5)]},'#4C86AE','#4C86AE',barra=None,extra=AZ)
x,y=lugar(.665,172);monta(escola,x,y,chao_z(x,y)-.1,-.16,1.22)
# arvores e moitas
for i,(u,d,h,r)in enumerate(((.80,170,7.5,3.6),(.545,176,6.,2.9),(.90,176,8,3.8),(.73,196,8,3.6),(.60,200,7,3.2),(1.0,120,7,3.4),(.70,122,6.5,3.0),(-.68,80,6.,2.7),(-1.0,74,7.,3.1),(.985,72,7.5,3.3),(.62,82,6,2.5),(.93,215,8,4.),(.56,300,8,4.),(.66,320,8,4.),(.77,300,8,4.),(.88,330,9,4.5),(.98,300,9,4.5))):arvore(*lugar(u,d),h,r,[F2,F1,F3][i%3],i)
for i in range(26):u=.02+1.0*R_.random();d=R_.uniform(330,560);x,y=lugar(u,d);(seco(np.array(x),np.array(y))>14)and arvore(x,y,8,4.6,[F2,F1,F3][i%3],60+i)
for i,(u,d,r)in enumerate(((-.62,59,1.1),(-1.0,60,1.4),(-.93,57.5,1.0),(-.37,66,1.1),(.33,63,1.0),(.60,61,1.0),(.62,64,1.3),(1.0,61,1.5),(.95,59,1.0),(.36,92,1.3),(.52,92,1.2),(.70,96,1.5),(.30,120,1.6),(.40,150,1.8),(.47,160,2.),(.58,160,1.6),(.75,162,1.8),(.84,160,2.),(-.45,86,1.2),(-.70,88,1.3),(-.88,82,1.3),(-.31,80,.9),(.24,78,.9),(-.24,72,.8),(.17,70,.8),(.55,150,2.),(.68,150,2.),(.95,150,2.2))):moita(*lugar(u,d),r,[F1,F3,F2,FL][i%4],i,n=int(700*r))
# primeiro plano: buganvilia, moitas e capim emoldurando sem tapar o meio
for i,(u,d,r,m)in enumerate(((-1.02,41,1.7,F1),(-.86,40,1.25,FB),(-.70,39.5,.95,F3),(-1.05,46,1.7,FB),(-.55,39.5,.7,F2),(1.04,42,1.8,F2),(.90,40,1.3,F1),(.77,39.5,1.0,FB),(.62,39.4,.8,F3),(1.06,47,1.6,FL),(.49,39.3,.55,F1),(-.42,39.3,.5,FL))):moita(*lugar(u,d),r,m,80+i,n=int(1500*r))
tufos=lambda k,f:lambda x,y,v:(v>.5)&(ondas(np.stack([x,y,x*0],-1),f,2,k).reshape(-1)>.02+.25*G.random(len(x)))
capim(4200,1,-1.15,1.15,33,62,F3,.34,tufos(21,.5));capim(3000,4,-1.15,1.15,33,62,F1,.42,tufos(22,.35));capim(5200,2,-1.15,1.15,60,125,F1,.6,tufos(23,.3));capim(5000,3,.05,1.1,110,330,F3,1.0)
def flores(n,sem,u0,u1,d0,d1,m,f,tam=.17):
    g=np.random.default_rng(sem);d=np.exp(g.uniform(math.log(d0),math.log(d1),n));x=g.uniform(u0,u1,n)*d*K;ok=(verde(x,d)>.55)&(ondas(np.stack([x,d,x*0],-1),f,2,sem).reshape(-1)>.28);x=x[ok];d=d[ok];n=len(x);c=np.stack([x,d,terra(x,d)+g.uniform(.20,.46,n)],-1);nn=np.array([0,-.75,.8])+g.normal(0,.35,(n,3));nn/=np.linalg.norm(nn,axis=1,keepdims=True);t_=np.cross(nn,[1,.2,.1]);t_/=np.linalg.norm(t_,axis=1,keepdims=True);b=np.cross(nn,t_);r=tam*g.uniform(.6,1.15,n)[:,None];Q_=[];tom=g.random(n)
    for k in range(5):
        a=[t_*math.cos(k*TAU/5+o)+b*math.sin(k*TAU/5+o)for o in(-.52,0,.52)];Q_+=[c,c+r*.72*a[0]+nn*r*.12,c+r*a[1]+nn*r*.2,c+r*.72*a[2]+nn*r*.12]
    q=np.stack(Q_,1).reshape(-1,3);i=np.arange(n*5)*4;malha(q,np.stack([i,i+1,i+2,i+3],1).tolist(),m,'flor',masc=np.stack([np.repeat(tom,20)*.85,np.tile([.35,.9,1.,.9],n*5),np.zeros(n*20)],1),liso_=False)
FA=folha('#F6D04A','#FFE793');FV=folha('#E9604C','#FF9A78');flores(2100,31,-1.1,1.1,34,62,folha('#FFFFFF','#FFF3DC'),.55);flores(1500,32,-1.1,1.1,34,60,FA,.6);flores(1100,33,-1.1,1.1,34,58,FB,.5);flores(600,34,-1.1,1.1,36,60,FV,.5)
for i in range(46): # pedras soltas e na beira do caminho
    d=R_.uniform(35,60);xp=1.2+3.4*math.sin(d*.045+.4)+R_.choice((-1,1))*R_.uniform(1.7,2.5);r=R_.uniform(.10,.30);o=add(ball(lambda p:V((p.x*1.3,p.y,p.z*.7))*r*(1+.22*noise.noise(p*1.7+V((i,0,0)))),14,10),'pedra',PEDRA,(xp,d,chao_z(xp,d)+r*.2),(0,0,R_.uniform(0,6)))
# uma mangueira fora do quadro joga sombra pintada no gramado
a_=set(C.objects);copa([(-24,33,17,3.4),(-19,30,18.5,3.),(-28,38,17,3.2),(12,24,20,2.6),(18,27,19,3.)],2600,1.0,F2,77,miolo=False)
for o in set(C.objects)-a_:o.visible_camera=False
# coqueiros: os tres de sempre e os da praia
coqueiro(-.318,46,14.3,-1.5,1,1.10);coqueiro(-.455,49,9.7,.9,2,.98);coqueiro(.205,50,11.4,1.3,3,1.03)
for i,(u,d,t,k)in enumerate(((-.93,88,11,1.),(-.40,97,9.5,-1.2),(.30,132,12,-1.6),(.37,150,13,1.4),(.345,170,11.5,-1.),(.44,192,13,1.),(.405,206,12,-1.5),(.50,205,14,1.),(.93,190,17,1.),(.83,205,17,-1.2),(.535,290,14,1.),(.56,330,14,-1.),(.60,370,15,1.),(.88,84,12.5,-1.2),(.585,92,11,-1.))):coqueiro(u,d,t,k,10+i,1.05,15,26)
# praia e quintais
def poste(u,d,l=1):
    x,y=lugar(u,d);z=chao_z(x,y);varre([(x,y,z-.3),(x+.03,y,z+2.4),(x,y,z+4.5)],lambda t:.10-.03*t,MADE,k=8);varre([(x,y,z+4.25),(x+l*.45,y-.1,z+4.45),(x+l*.95,y-.2,z+4.38)],.035,MADE,k=6);torno([(.34,-.02),(.30,.03),(.10,.20),(.04,.28),(0,.28)],tinta('#3F6F6A'),20,loc=(x+l*.95,y-.2,z+4.12),ang=3);lampada((x+l*.95,y-.2,z+4.02))
poste(-.115,54,-1);poste(.155,60);poste(-.03,82,-1);poste(.62,55.5,-1)
barco(*lugar(.03,95),.5,'#D8604A','#3F86B3');barco(*lugar(.125,103),.25,'#F2C64E','#3D8F6B',.95);barco(*lugar(-.10,108.5),1.0,'#FBF5E8','#C65B45',.85);barco(*lugar(.375,175),1.9,'#5FA3C6','#F2C64E',1.1)
guardasol(*lugar(-.215,100),'#E8674F','#FFF6E4');guardasol(*lugar(-.275,104),'#F2C64E','#FFF6E4');guardasol(*lugar(.20,117),'#4FA79C','#FFF6E4')
jangada(-.16,205,'#E8674F');jangada(-.47,330,'#F2B63C',1);jangada(-.72,240,'#3F86B3',-1);jangada(.12,430,'#E8674F',-1);jangada(-.30,620,'#F7EBD6',1,1.2)
varal(lugar(-.665,55.5),lugar(-.505,56.5),['#FBF5E8','#E8674F','#F2C64E','#5FA3C6','#F7D9D2'])
A_=lambda *p:[lugar(u,d)for u,d in p];cerca(A_((.31,58),(.42,56.6),(.55,56.4),(.66,57.2)),BRANCO);cerca(A_((.70,56.5),(.82,56),(.95,56.2),(1.08,57)),BRANCO);cerca(A_((-1.06,55.8),(-.92,55),(-.80,55)),MADE)

# ================= luz, camera e pintura
sl=bpy.data.lights.new('s','SUN');sl.energy=3.1;sl.angle=.045;sl.color=(1,.945,.85);so=bpy.data.objects.new('s',sl);C.objects.link(so);so.rotation_mode='QUATERNION';so.rotation_quaternion=V((.52,.60,-.62)).to_track_quat('-Z','Y')
w=bpy.data.worlds.new('w');S.world=w;w.use_nodes=True;b=next(n for n in w.node_tree.nodes if n.type=='BACKGROUND');b.inputs[0].default_value=lin('#C4DCEB');b.inputs[1].default_value=.62
ca=bpy.data.cameras.new('c');co=bpy.data.objects.new('c',ca);C.objects.link(co);S.camera=co;co.location=(0,0,OLHO);co.rotation_euler=(math.pi/2,0,0);ca.sensor_width=36;ca.lens=18/K;ca.shift_y=(HOR-.5)*ALT_/LAR;ca.clip_end=60000;ca.clip_start=1
r=S.render;cy=S.cycles;cy.samples=20 if RAS else 96;cy.use_denoising=True;cy.max_bounces=3;cy.use_adaptive_sampling=True;cy.adaptive_threshold=.03;r.film_transparent=True;r.resolution_x=LAR;r.resolution_y=ALT_;r.resolution_percentage=50 if RAS else 100
S.view_settings.view_transform='Standard';S.view_settings.look='None';r.image_settings.file_format='PNG';r.image_settings.color_mode='RGBA';r.image_settings.color_depth='16';TMP=os.path.join(bpy.app.tempdir,'vista.png');r.filepath=TMP;bpy.ops.render.render(write_still=True)
def pincel(a,raio):
    'Kuwahara de 8 setores: cada pixel fica com a media do setor mais liso, o que da mancha de tinta com borda nitida'
    h,w_=a.shape[:2];R=int(raio*2.2);y,x=np.mgrid[-R:R+1,-R:R+1].astype('f4');gs=np.exp(-(x*x+y*y)/(2*raio*raio));an=np.arctan2(y,x);p=np.pad(a,((R,R),(R,R),(0,0)),'edge');H_,W_=p.shape[:2];F=np.fft.rfft2(p,axes=(0,1));L_=p[...,:3].mean(-1)*.7+p[...,3]*.3;F2_=np.fft.rfft2(L_*L_);F1_=np.fft.rfft2(L_);num=np.zeros_like(p);den=np.zeros((H_,W_),'f4')
    for i in range(8):
        k=gs*np.clip(np.cos((an-i*TAU/8+np.pi)%TAU-np.pi)-.5,0,1)**.8+gs*.02*(x*x+y*y<2);k/=k.sum();q=np.zeros((H_,W_),'f4');q[:2*R+1,:2*R+1]=k;q=np.roll(q,(-R,-R),(0,1));f=np.fft.rfft2(q);m=np.fft.irfft2(F*f[...,None],(H_,W_),axes=(0,1));v=np.clip(np.fft.irfft2(F2_*f,(H_,W_))-np.fft.irfft2(F1_*f,(H_,W_))**2,0,None);pe=(1/(1+(v*9000)**2)).astype('f4');num+=(m*pe[...,None]).astype('f4');den+=pe
    return(num/den[...,None])[R:R+h,R:R+w_]
a=im.le(TMP,4);h,w_=a.shape[:2];a[...,:3]*=a[...,3:];q=pincel(a,3.4*w_/LAR);q=q*.80+a*.20                 # premultiplicado: a borda do ceu continua limpa
al=np.clip(q[...,3],0,1);al=np.where(al<.012,0,np.where(al>.988,1,al));c=q[...,:3]/np.maximum(q[...,3:],1e-3)
n=im.ruido(h,w_,30,30,5,1.4)[...,None]*.014+im.ruido(h,w_,90,220,6,1.8)[...,None]*.006;c=c*(1+n)+n*np.array([.25,0,-.25])     # tinta com carga desigual, quente e fria
f=al[...,None];ce=c*f;pes=f.copy()
for s in(3,12,60):ce=ce+im.gauss(c*f,s)*(1-np.clip(pes,0,1));pes=pes+im.gauss(f,s)*(1-np.clip(pes,0,1))                          # a cor sangra por baixo do ceu: sem halo escuro no mipmap
c=np.where(f>.02,c,ce/np.maximum(pes,1e-3));c=np.round(np.clip(c,0,1)*127)/127
if not RAS:c=np.where(f>0,c,np.array([.74,.86,.87]))
if'luz'not in ARG:im.salva(SAIDA,np.dstack([c,al]));print('PAISAGEM',SAIDA,os.path.getsize(SAIDA)//1024,'KB')
# ================= as luzes da vila de noite (arte/paisagem_luz.webp, para somar no shader do ceu): a mesma cena so com as lampadas
for m in bpy.data.materials:
    if not m.node_tree:continue
    N=m.node_tree.nodes;L=m.node_tree.links
    for n in N:
        if n.type=='EMISSION':n.inputs[1].default_value=0
    if m.name.split('.')[0]=='vidro':
        k=pinta('float r=noise("hash",floor(Q/vector(5.5,9,9)));cor=mix(#FFA646,#FFD98C,r)*(Q[1]<150&&r>.25?1:.02);','janela acesa','mundo').node_tree.nodes['osl'].script;o=N['osl'];o.script=k
        g=N.new('ShaderNodeNewGeometry');L.new(g.outputs['Position'],o.inputs['Q']);e=N.new('ShaderNodeEmission');L.new(o.outputs['cor'],e.inputs[0]);L.new(e.outputs[0],next(n for n in N if n.type=='OUTPUT_MATERIAL').inputs[0])
bpy.context.view_layer.update();BULBO=pinta('cor=#FFE9B8;','bulbo');n_=BULBO.node_tree.nodes;e=n_.new('ShaderNodeEmission');e.inputs[0].default_value=lin('#FFE9B8');BULBO.node_tree.links.new(e.outputs[0],n_['sai'].inputs[0])
def acende(p,w_,raio,cor=(1,.66,.32)):l=bpy.data.lights.new('l','POINT');l.energy=w_;l.shadow_soft_size=.12;l.color=cor;o=bpy.data.objects.new('l',l);C.objects.link(o);o.location=p;o.visible_camera=False;add(ball(lambda q:q*raio,12,8),'bulbo',BULBO,p).visible_shadow=False
for o in list(C.objects):
    if o.name.startswith('lampada'):
        p=o.matrix_world.translation;alto=p.z-chao_z(p.x,p.y)>3.3
        if p.y<190:acende(p,(250 if alto else 40)*(1+p.y/220),.085+p.y*.0006)
x,y=lugar(-.025,770);acende((x,y-3,11+14.6*1.15),0,3.0);x,y=lugar(.665,172);acende((x-.75,y-6.2,chao_z(x,y)+9.6),130,.16)
for u,d in((.30,632),(.345,645),(.40,632),(.47,640),(.53,632),(.60,645),(.67,632),(.75,640),(.83,632)):x,y=lugar(u,d);acende((x,y-1,4.5),0,.95)
b.inputs[1].default_value=0;sl.energy=0;cy.samples=160;r.resolution_percentage=50;bpy.ops.render.render(write_still=True);a=im.le(TMP,4);a=a[...,:3]*a[...,3:]
h_,w_=a.shape[:2];q=pincel(np.dstack([a,np.ones((h_,w_),'f4')]),2.0)[...,:3];q=q*.7+a*.3;g=q+im.gauss(q,2.2)*.16+im.gauss(q,8)*.26+im.gauss(q,26)*.40;im.salva(im.ARTE+'paisagem_luz.webp',np.clip(g,0,1),96);print('LUZES',os.path.getsize(im.ARTE+'paisagem_luz.webp')//1024,'KB')
