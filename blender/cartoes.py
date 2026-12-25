# Os cartoes da geladeira: giz de cera de uma crianca de 4 anos, que cresce um ano a cada dia. uso: python3 blender/cartoes.py [nome ...]  (numpy + pycairo + ffmpeg)
# O giz deposita cera nos altos do papel: quanto mais forte a mao, mais fundo ela chega. E isso que da a textura.
# pedido_* = a pista de cada lancheira (as janelas da casa e do predio repetem as divisorias); volta_* = o que ela traz; mae = o ultimo.
import os,sys,math,random,subprocess,zlib,numpy as np,cairo
from multiprocessing import Pool
A=os.environ.get('SAIDA') or os.path.dirname(os.path.abspath(__file__))+'/../arte';PX=240;F=24;W,H=5.0,3.8;L,A_=int(W*PX),int(H*PX);TAU=2*math.pi
def hx(h):return np.array([int(h[i:i+2],16)/255 for i in(1,3,5)],'f4')
def borra(a,sx,sy=None):
    sy=sx if sy is None else sy;fx=np.fft.rfftfreq(a.shape[1])[None,:];fy=np.fft.fftfreq(a.shape[0])[:,None]
    return np.fft.irfft2(np.fft.rfft2(a)*np.exp(-2*(math.pi**2)*((fx*sx)**2+(fy*sy)**2)),a.shape).astype('f4')
def comeca(nome):
    global im,GRAO,MAO,CERA,G
    random.seed(zlib.crc32(nome.encode()));G=np.random.default_rng(zlib.crc32(nome.encode())+1)
    def ruido(sx,sy=None):a=borra(G.random((A_,L)).astype('f4'),sx,sy);return(a-a.mean())/a.std()
    GRAO=np.clip(.5+.20*ruido(1.5)+.10*ruido(3.4)+.07*ruido(16,1.6),0,1) # altura do papel, 0 = fundo
    MAO=ruido(26);CERA=ruido(2.2);im=hx('#FBF4E3')*(1+.012*ruido(1.2)+.014*ruido(14,1.4))[...,None]
def traco(pts,cor,larg=.10,forca=.72,passes=2,tr=.014):
    'passa o giz pelos pontos; cada passada treme de um jeito'
    for v in range(passes):
        a,b=random.random()*9,random.random()*9;q=[(x+tr*math.sin(i*.31+a)+random.gauss(0,tr*.25),y+tr*math.cos(i*.27+b)+random.gauss(0,tr*.25))for i,(x,y)in enumerate(pts)]
        x0=max(0,int((min(p[0]for p in q)-larg)*PX+L/2));x1=min(L,int((max(p[0]for p in q)+larg)*PX+L/2)+1);y0=max(0,int(A_/2-(max(p[1]for p in q)+larg)*PX));y1=min(A_,int(A_/2-(min(p[1]for p in q)-larg)*PX)+1);w,h=x1-x0,y1-y0
        if w<2 or h<2:continue
        s=cairo.ImageSurface(cairo.FORMAT_A8,w+2*F,h+2*F);c=cairo.Context(s);c.translate(L/2-x0+F,A_/2-y0+F);c.scale(PX,-PX);c.set_line_cap(1);c.set_line_join(1)
        c.set_line_width(larg*random.uniform(.78,1.05));c.move_to(*q[0]);[c.line_to(*p)for p in q[1:]];c.stroke();s.flush()
        m=np.frombuffer(s.get_data(),np.uint8).reshape(h+2*F,s.get_stride())[:,:w+2*F].astype('f4')/255;z=(slice(y0,y1),slice(x0,x1))
        p=borra(m,larg*PX*.13)[F:F+h,F:F+w]*(forca+.09*MAO[z]+random.uniform(-.06,.06))
        d=np.clip((p-(1-GRAO[z])*.92+.16)/.20,0,1)*np.clip(p*5,0,1);d=(d*d*(3-2*d)*.93)[...,None] # cera que ficou
        k=hx(cor)*(1+.05*np.roll(CERA,random.randrange(900),v)[z])[...,None];im[z]=im[z]*(1-d)+k*(.80+.20*im[z])*d
# ---------------------------------------------------------------- formas tortas
def el(x,y,a,b,n=44,de=0.,ate=TAU*1.06):return[(x+a*math.cos(t),y+b*math.sin(t))for t in[de+(ate-de)*i/n for i in range(n+1)]]
def torto(p,k=.022):
    f,g=random.random()*9,random.random()*9;return[(x+k*math.sin(i*.42+f)+k*.6*math.sin(i*.93),y+k*math.cos(i*.37+g))for i,(x,y)in enumerate(p)]
def reta(a,b,n=9,barriga=.03):
    k=random.uniform(-barriga,barriga);dx,dy=b[0]-a[0],b[1]-a[1];return[(a[0]+dx*t-dy*k*4*t*(1-t),a[1]+dy*t+dx*k*4*t*(1-t))for t in[i/n for i in range(n+1)]]
def curva(P,n=8):# passa por todos os pontos
    P=[P[0]]+list(P)+[P[-1]];o=[]
    for a,b,c,d in zip(P,P[1:],P[2:],P[3:]):
        for i in range(n):t=i/n;o.append(tuple(.5*(2*b[k]+(c[k]-a[k])*t+(2*a[k]-5*b[k]+4*c[k]-d[k])*t*t+(3*b[k]-a[k]-3*c[k]+d[k])*t**3)for k in(0,1)))
    return o+[P[-1]]
def poli(P,n=7):o=[];[o.extend(reta(a,b,n,.015))for a,b in zip(P,P[1:]+P[:1])];return o
def pinta(P,cor,ang=.85,passo=.085,larg=.12,forca=.62):
    'vai e vem de crianca dentro de um contorno, que escapa um pouco da borda'
    dx,dy=math.cos(ang),math.sin(ang);R=[(x*dx+y*dy,-x*dy+y*dx)for x,y in P];lo,hi=min(r[1]for r in R),max(r[1]for r in R);v=lo+passo*.4;k=0;z=[]
    while v<hi:
        X=sorted(a[0]+(b[0]-a[0])*(v-a[1])/(b[1]-a[1])for a,b in zip(R,R[1:]+R[:1])if(a[1]<=v)!=(b[1]<=v))
        if len(X)>1:
            u=[(X[0]-random.uniform(-.03,.04),v),(X[-1]+random.uniform(-.03,.04),v)];z+=u if k%2 else u[::-1];k+=1
        v+=passo
    z=[(a*dx-b*dy,a*dy+b*dx)for a,b in z];p=[]
    for a,b in zip(z,z[1:]):p+=reta(a,b,7,.02)
    if p:traco(p,cor,larg,forca,1,.008)
def forma(P,borda,meio=None,larg=.09,ang=.85,forca=.62,passo=.085):
    if meio:pinta(P,meio,ang,passo,.12,forca)
    traco(torto(poli(P)if len(P)<14 else P+P[:2],.012),borda,larg,.84,2)
def ret(x,y,a,b):return[(x-a,y-b),(x+a,y-b),(x+a,y+b),(x-a,y+b)]
def estrela(x,y,r,cor='#F39A2B',borda='#E27A18',larg=.07,giro=0.):
    P=[(x+r*(1 if i%2==0 else .46)*math.cos(math.pi/2+giro+i*math.pi/5),y+r*(1 if i%2==0 else .46)*math.sin(math.pi/2+giro+i*math.pi/5))for i in range(10)];forma(P,borda,cor,larg,.4,.72,.07)
def banana(x,y,r,giro=0.,abre=1.25,gordo=.30,larg=.075):# lua ou sorriso: crescente amarelo de pontinhas marrons
    c,s=math.cos(giro),math.sin(giro);R=lambda p:(x+p[0]*c-p[1]*s,y+p[0]*s+p[1]*c);n=14;k=lambda t:gordo*r*(1-abs(t)**2.6)+.05*r
    fora=[R(((r+k(t))*math.sin(t*abre),-(r+k(t))*math.cos(t*abre)+r*.62))for t in[-1+2*i/n for i in range(n+1)]];den=[R(((r-k(t)*.75)*math.sin(t*abre),-(r-k(t)*.75)*math.cos(t*abre)+r*.62))for t in[1-2*i/n for i in range(n+1)]]
    forma(fora+den,'#E9B21E','#F8D648',larg,.3+giro,.74,.06)
    for t in(-1,1):p=R((r*math.sin(t*abre*1.05),-r*math.cos(t*abre*1.05)+r*.62));traco([p,(p[0]+.01,p[1]+.012)],'#6B4425',larg*1.5,.95,2,.003)
def anel(x,y,r,larg=.13):traco(torto(el(x,y,r,r*.97),.010),'#C98F45',larg*1.35,.86,2);traco(torto(el(x,y,r,r*.97),.010),'#E8BE78',larg*.8,.80,1)
def coracao(x,y,r,cor='#D8432F',meio='#E8604B'):P=[(x+r*math.sin(t)**3,y+r*(13*math.cos(t)-5*math.cos(2*t)-2*math.cos(3*t)-math.cos(4*t))/16)for t in[i/40*TAU for i in range(41)]];forma(P,cor,meio,.08,.7,.68,.075)
def sol(x,y,r=.34):
    pinta(el(x,y,r*.9,r*.86),'#F3B22F',.5,.085,.12,.70);traco(torto(el(x,y,r,r*.95)),'#F0A21F',.11,.80,2)
    for i in range(9):a=i*TAU/9+.25;traco(reta((x+r*1.45*math.cos(a),y+r*1.40*math.sin(a)),(x+r*random.uniform(1.95,2.25)*math.cos(a+.05),y+r*random.uniform(1.85,2.15)*math.sin(a+.05))),'#F0A21F',.095,.76,2)
def nuvem(x,y,s=1.):traco(torto(curva([(x-.45*s,y),(x-.42*s,y+.18*s),(x-.20*s,y+.20*s),(x-.08*s,y+.36*s),(x+.18*s,y+.32*s),(x+.24*s,y+.16*s),(x+.45*s,y+.14*s),(x+.44*s,y-.02*s),(x-.45*s,y)],6),.008),'#6FA9D8',.085,.78,2)
def grama(y=-1.36,cor='#5A9E43'):
    for i in range(34):x=-2.36+i*.143+random.uniform(-.03,.03);traco(reta((x,y),(x+random.uniform(-.09,.09),y-.02-random.uniform(.16,.40))),cor,.085,.66,1)
    traco(torto([(-2.42+i*.05,y+.01+.05*math.sin(i*.37))for i in range(98)]),'#4F9440',.14,.80,2)
def flor(x,y,cor):
    traco(reta((x,y),(x+.02,y+.24)),'#4F9440',.06,.8,2)
    for k in range(5):a=k*TAU/5;traco(el(x+.02+.075*math.cos(a),y+.31+.075*math.sin(a),.03,.03,8),cor,.06,.9,1,.003)
    traco(el(x+.02,y+.31,.018,.018,8),'#F3B22F',.06,.95,1,.002)
# ---------------------------------------------------------------- gente
PELE,FUNDO,CAB='#B5714A','#E2AA80','#3E2417'
COURO=['#B5714A','#E2AA80'] # contorno e meio da pele de quem esta sendo desenhado
def rosto(x,y,s,mae=False,olhos=True):
    pinta(el(x,y,.30*s,.29*s,24),COURO[1],-.5,.07,.12,.60);traco(torto(el(x,y,.33*s,.32*s),.014),COURO[0],.075,.74,2)
    if not olhos:return
    for d in(-1,1):
        traco(el(x+d*.125*s,y+.05*s,.020*s,.026*s,12),'#2A1B14',.07*max(s,.9),.95,2,.004);pinta(el(x+d*.21*s,y-.07*s,.055*s,.045*s,12),'#F0826E',.3,.05,.06,.62)
        if mae:
            for k in(-.5,.1,.7):traco([(x+d*(.125+.05*math.sin(k))*s,y+(.05+.06*math.cos(k))*s),(x+d*(.125+.115*math.sin(k))*s,y+(.05+.125*math.cos(k))*s)],'#2A1B14',.028*s,.95,1,.002)
    boca=[(x+.15*s*math.cos(k),y-.055*s+.13*s*math.sin(k))for k in[math.pi*1.06+i/14*math.pi*.88 for i in range(15)]];traco(boca,'#D8432F',.085*s if mae else .07,.92,2,.005)
def corpo(x,y,s,cor,meio,saia=.50,bolas=None):# vestido em triangulo
    for d in(-1,1):traco(reta((x+d*.15*s,y-1.10*s),(x+d*.17*s,y-1.50*s)),COURO[0],.09,.80,2);traco(reta((x+d*.15*s,y-1.51*s),(x+d*.33*s,y-1.50*s),5),'#C8452F'if bolas else'#3A3A44',.10,.88,2)
    P=[(x-.15*s,y-.34*s),(x+.15*s,y-.34*s),(x+.24*s,y-.62*s),(x+saia*s,y-1.16*s),(x-saia*s,y-1.16*s),(x-.24*s,y-.62*s)];forma(P,cor,meio,.095,1.2,.72)
    if bolas:
        for a,b in((-.10,-.56),(.09,-.68),(-.16,-.84),(.14,-.94),(-.30,-1.03),(-.02,-1.04),(.34,-1.06)):traco(el(x+a*s,y+b*s,.018*s,.018*s,8),bolas,.065*s,.96,2,.003)
def mao(x,y,a,s=1):
    for d in(-.7,-.1,.5):traco(reta((x,y),(x+.10*s*math.cos(a+d),y+.10*s*math.sin(a+d)),4),COURO[0],.05,.85,2,.004)
def braco(x,y,s,d,p,dedos=True):# ombro ate o ponto p
    o=(x+d*.17*s,y-.46*s);traco(torto(reta(o,p,12),.010),COURO[0],.09,.82,2)
    if dedos:mao(p[0],p[1],math.atan2(p[1]-o[1],p[0]-o[0]),.9+.3*s)
def cabelao(x,y,s,cor=CAB):# cabelo comprido da mae: mechas que caem dos dois lados ate o meio do vestido
    for d in(-1,1):
        for i in range(7):o=.27+.036*i;traco(torto(curva([(x+d*s*.05*i,y+s*(.41-.012*i)),(x+d*s*o,y+s*(.29-.035*i)),(x+d*s*(o+.09),y-s*.12),(x+d*s*(o+.04),y-s*(.46+.02*i)),(x+d*s*(o+.10+.012*i),y-s*(.72+.012*i))],7),.010),cor,.085*max(s,.8),.84,2)
def franja(x,y,s,cor=CAB):# repartido no meio
    for d in(-1,1):
        for i in range(4):traco(torto(curva([(x,y+s*(.41-.03*i)),(x+d*s*.15,y+s*(.37-.045*i)),(x+d*s*(.31+.01*i),y+s*(.17-.05*i))],7),.006),cor,.075*max(s,.8),.86,2)
def mae(x,y,s,maos=(None,None),olhos=True,vestido=True):
    cabelao(x,y,s)
    if vestido:
        corpo(x,y,s,'#23786E','#3BA396',.56,'#F6D65A')
        for d,p in zip((-1,1),maos):
            if p:braco(x,y,s,d,p)
    rosto(x,y,s,True,olhos);franja(x,y,s)
    for d in(-1,1):traco(el(x+d*.345*s,y-.13*s,.02*s,.02*s,8),'#F0B21F',.075*s,.97,2,.003)# brincos
def ela(x,y,s,maos=(None,None)):# maria-chiquinha e vestido rosa
    for d in(-1,1):
        for i in range(6):a=.9-i*.36;traco(torto(curva([(x+d*.30*s,y+.16*s),(x+d*(.46+.05*math.cos(a))*s,y+(.20+.10*math.sin(a))*s),(x+d*(.52+.14*math.cos(a))*s,y+(.06+.26*math.sin(a))*s)],6),.008),CAB,.075,.86,2)
    corpo(x,y,s,'#D23E6B','#F07FA0')
    for d,p in zip((-1,1),maos):
        if p:braco(x,y,s,d,p)
    rosto(x,y,s)
    for i in range(8):a=.62+i*.272;traco(torto(curva([(x+.34*s*math.cos(a),y+.33*s*math.sin(a)),(x+.29*s*math.cos(a+.1),y+.29*s*math.sin(a+.1)),(x+.25*s*math.cos(a+.22),y+.255*s*math.sin(a+.22))],5),.004),CAB,.075*max(s,.72),.86,2)
    traco(torto(el(x,y,.335*s,.33*s,20,.30,math.pi-.30),.006),CAB,.095*max(s,.72),.86,2)
    for d in(-1,1):traco(el(x+d*.345*s,y+.17*s,.025*s,.03*s,8),'#F0B21F',.08,.96,2,.003)
def bia(x,y,s,maos=(None,None),cor=('#D99A14','#F7CF55')):# a amiga: cabelo enrolado
    global COURO
    COURO=['#6E4128','#A5714C'];corpo(x,y,s,*cor)
    for d,p in zip((-1,1),maos):
        if p:braco(x,y,s,d,p)
    rosto(x,y,s)
    for i in range(13):a=-.35+i*.32;traco(torto(el(x+.37*s*math.cos(a),y+(.05+.34*math.sin(a))*s,.085*s,.085*s,14),.006),'#221611',.075,.88,2)
    COURO=[PELE,FUNDO]
def menino(x,y,s,maos=(None,None),cor=('#3F7FC0','#8DBBE6')):# cabelo em pe, camiseta e calcao
    P=[(x-.17*s,y-.34*s),(x+.17*s,y-.34*s),(x+.27*s,y-.90*s),(x-.27*s,y-.90*s)]
    for d in(-1,1):traco(reta((x+d*.13*s,y-1.05*s),(x+d*.15*s,y-1.50*s)),PELE,.09,.80,2);traco(reta((x+d*.13*s,y-1.51*s),(x+d*.31*s,y-1.50*s),5),'#3A3A44',.10,.88,2);pinta(ret(x+d*.13*s,y-1.02*s,.12*s,.14*s),'#5B5148',.2,.07,.11,.78)
    forma(P,*cor,.09,1.2,.72)
    for d,p in zip((-1,1),maos):
        if p:braco(x,y,s,d,p)
    rosto(x,y,s)
    for i in range(9):a=.45+i*.28;traco(reta((x+.27*s*math.cos(a),y+.27*s*math.sin(a)),(x+.47*s*math.cos(a-.08),y+.46*s*math.sin(a-.08)),6),'#8A5A2B',.075,.86,2)
def tranca(x,y,s,maos=(None,None),cor=('#4F9440','#93C97A')):# cabelo liso e claro, na altura do ombro
    for d in(-1,1):
        for i in range(4):traco(torto(curva([(x+d*s*.06*i,y+s*.38),(x+d*s*(.30+.03*i),y+s*.20),(x+d*s*(.34+.03*i),y-s*.12),(x+d*s*(.33+.03*i),y-s*.40)],6),.008),'#A8742E',.08*s+.01,.84,2)
    corpo(x,y,s,*cor)
    for d,p in zip((-1,1),maos):
        if p:braco(x,y,s,d,p)
    rosto(x,y,s);franja(x,y,s*.96,'#A8742E')
def lancheira(x=-1.93,y=-.89):# no canto de sempre: o jogo pinta essa area com a cor escolhida (Papelaria.desenho)
    V='#2F8F84'
    for i in range(5):traco(reta((x-.23,y-.16+i*.075),(x+.23,y-.14+i*.075),8),V,.10,.74,1)
    q=[(x-.27,y-.21),(x+.27,y-.21),(x+.27,y+.21),(x-.27,y+.21),(x-.27,y-.23)];b=[]
    for u,v in zip(q,q[1:]):b+=reta(u,v,9,.01)
    traco(b,'#1F6F66',.075,.90,2,.006)
    for d in(-.12,.12):traco(reta((x+d,y-.23),(x+d,y-.13),4),'#E2503A',.085,.95,2,.003)
    traco(el(x,y+.23,.10,.09,14,0,math.pi),'#1F6F66',.06,.90,2,.004)
def janela(x,y,a,b,luz='#FCE58F'):forma(ret(x,y,a,b),'#7B4A2A',luz,.075,.2,.60,.08)
def carinha(x,y,s,cor='#2A1B14'):
    for d in(-1,1):traco(el(x+d*.07*s,y+.03*s,.008,.010,8),cor,.045*s,.95,1,.002)
    traco([(x+.06*s*math.cos(k),y-.02*s+.05*s*math.sin(k))for k in[math.pi*1.1+i/8*math.pi*.8 for i in range(9)]],cor,.035*s,.95,1,.002)
# ---------------------------------------------------------------- os cartoes
def pedido_tres():# noite: a lua banana dorme entre duas estrelas; a casa tem as janelas da lancheira, uma estrela em cada
    pinta(ret(0,1.02,2.42,.80),'#7F90D2',.12,.075,.13,.60);pinta(ret(0,.98,2.40,.82),'#6272B8',-.35,.11,.12,.42)
    grama();banana(0,1.30,.46,.10,1.25,.34);estrela(-1.18,1.22,.31,giro=.1);estrela(1.20,1.26,.31,giro=-.12)
    forma(ret(0,-.72,1.18,.62),'#B4553A','#F4B58C',.095,.5,.66);forma([(-1.42,-.10),(1.42,-.12),(.02,.72)],'#A93427','#E0543E',.11,.35,.74)
    janela(-.62,-.72,.38,.48);janela(.52,-.44,.46,.225);janela(.52,-1.01,.46,.225)
    estrela(-.62,-.70,.25,giro=.08,larg=.06);estrela(.56,-.45,.15,giro=-.1,larg=.05);estrela(.48,-1.02,.15,giro=.15,larg=.05)
    flor(-1.75,-1.34,'#E0527A');flor(1.72,-1.35,'#8E63C0');flor(2.12,-1.34,'#E0527A')
def pedido_quatro():# predio da amiga: cada um na sua janela, na posicao das divisorias
    grama();sol(1.98,1.32,.28);forma(ret(-.50,.02,1.42,1.36),'#4B6FA8','#A9C6E6',.10,.7,.62);o=-.45
    traco(reta((-1.2,1.40),(-1.2,1.72)),'#3A3A44',.06,.9,2);traco(reta((-1.4,1.70),(-1.0,1.72)),'#3A3A44',.06,.9,2)
    janela(o-.76,.66,.52,.47);janela(o+.56,.66,.64,.47);janela(o-.76,-.56,.52,.47);janela(o+.56,-.56,.64,.47)
    estrela(o-.98,.85,.17,larg=.05,giro=.1);estrela(o-.54,.86,.17,larg=.05,giro=-.1);estrela(o-.98,.46,.17,larg=.05);estrela(o-.54,.46,.17,larg=.05,giro=.2)
    forma([(o+.30,.34),(o+.82,.34),(o+.88,.80),(o+.24,.80)],'#8C8478','#FFFFFF',.06,.3,.70);forma(ret(o+.56,.88,.36,.075),'#D79C1C','#F6CF4A',.06,.1,.8,.06);carinha(o+.56,.58,1.5)
    banana(o-.76,-.50,.34,.12,1.2,.36,.06);carinha(o-.75,-.64,1.0)
    for x,y in((.18,-.38),(.57,-.36),(.96,-.38),(.37,-.77),(.77,-.78)):anel(o+x,y,.115,.085)
    ela(1.72,-.28,.72,((1.28,-.66),(2.20,-.12)));flor(-2.24,-1.33,'#F0A21F')
def pedido_colunas():# trem de quatro rodas de biscoito; a mae dirige, com olhos de estrela e boca de banana
    nuvem(-1.35,1.42,.8)
    traco(torto([(-2.42+i*.06,-1.47)for i in range(82)],.010),'#6B5A4A',.08,.84,2)
    for i in range(17):traco(reta((-2.35+i*.295,-1.44),(-2.39+i*.295,-1.72)),'#8A6242',.085,.80,1)
    forma(ret(-1.05,-.48,1.05,.42),'#A93427','#E0543E',.10,.25,.74);forma([(-1.72,-.04),(-1.38,-.04),(-1.30,.46),(-1.80,.46)],'#3A3A44','#6A6A78',.08,.4,.74)
    for k,(x,y,r)in enumerate(((-1.35,.78,.13),(-1.02,1.02,.17),(-.60,1.16,.21))):traco(torto(el(x,y,r,r*.85,30,0,TAU*1.9),.012),'#8B95A5',.075,.66,1)
    forma(ret(1.05,.18,1.08,1.10),'#A93427','#E0543E',.10,.25,.74);forma([(-.20,1.30),(2.30,1.30),(2.18,1.56),(-.08,1.56)],'#23786E','#3BA396',.09,.1,.76)
    forma(ret(1.05,.34,.86,.78),'#7B4A2A','#CDE6F5',.08,.6,.62)
    x,y,s=1.05,.36,1.80;cabelao(x,y+.02,s*.80);rosto(x,y,s,False,False);franja(x,y,s)
    for d in(-1,1):pinta(el(x+d*.42,y-.15,.09,.07,12),'#F0826E',.3,.05,.06,.62);estrela(x+d*.225,y+.13,.18,larg=.05,giro=d*.08);traco(el(x+d*.62,y-.22,.03,.03,8),'#F0B21F',.11,.97,2,.003)
    banana(x,y-.27,.31,0,1.10,.30,.055)
    for x in(-1.72,-.74,.42,1.62):anel(x,-1.11,.29,.17)
    traco(torto([(-1.72,-1.10),(-.74,-1.11)],.006),'#3A3A44',.05,.8,1);traco(el(-2.16,-.42,.07,.09,14),'#F3B22F',.10,.92,2,.004)
def volta_tres():# primeiro dia: de maos dadas
    grama();sol(1.93,1.32);mae(-.72,.62,1.28,((-1.42,-.30),(.10,-.36)));ela(.98,-.20,.80,((.16,-.42),(1.62,-.12)));coracao(.28,1.05,.30);lancheira()
def volta_quatro():# amiga nova: metade do anel para cada uma
    grama();nuvem(-1.55,1.35,.9);sol(2.02,1.42,.27);ela(-.62,.12,1.02,((-1.20,-.55),(.10,-.06)));bia(1.16,.10,1.04,((.46,-.06),(1.86,.10)));anel(.28,.06,.17,.11)
    coracao(.28,.78,.20);lancheira();flor(2.05,-1.34,'#E0527A')
def volta_colunas():# recreio: um trem de gente, quatro em fila
    grama();sol(-2.02,1.40,.27);nuvem(1.55,1.42,.8);y=-.18;s=.80
    menino(2.02,y,s,((1.42,-.50),None));tranca(1.08,y+.03,s,((.50,-.48),None));bia(.14,y,s,((-.42,-.50),None));ela(-.82,y+.02,s,((-1.36,-.12),None))
    forma([(-1.06,.15),(-.58,.15),(-.62,.38),(-1.02,.38)],'#23786E','#3BA396',.07,.1,.80,.06);traco(reta((-1.16,.13),(-.50,.14)),'#23786E',.08,.9,2)
    for x,y0,r in((-1.55,.52,.10),(-1.80,.78,.13)):traco(torto(el(x,y0,r,r*.85,24,0,TAU*1.7),.010),'#8B95A5',.07,.66,1)
    lancheira()
def tudo():# a mae, do tamanho que a filha ve
    for i in range(9):a=math.pi*(1.03-i*1.06/8);estrela(2.08*math.cos(a),-.06+1.62*math.sin(a),.24 if i%2 else.28,giro=random.uniform(-.2,.2),larg=.06)
    grama();mae(-.28,.42,1.18,((-1.02,-.30),(.52,-.44)));x=-.28;forma([(x-.30,.88),(x-.33,1.20),(x-.16,1.04),(x,1.27),(x+.16,1.04),(x+.33,1.20),(x+.30,.88)],'#D79C1C','#F8D648',.07,.2,.82,.06)
    ela(1.02,-.34,.68,((.58,-.48),(1.52,-.30)));coracao(-1.25,.42,.21);coracao(.80,.62,.17)
# ---------------------------------------------------------------- dia de chuva, cinco anos
LAR=('#DD741A','#F8A63E')
def pingos(evita=(),passo=(.36,.40),x0=-2.4,x1=2.4,y0=-1.2,y1=1.85):# chuva em riscos curtos; evita = [(x,y,a,b)] retangulos onde nao chove
    j=0;y=y1
    while y>y0:
        x=x0+(j%2)*passo[0]*.5
        while x<x1:
            u,v=x+random.uniform(-.06,.06),y+random.uniform(-.07,.07)
            if not any(abs(u-a)<c and abs(v-b)<d for a,b,c,d in evita):traco(reta((u,v),(u-.045,v-random.uniform(.13,.21)),4),random.choice(('#6FA9D8','#4F8FCB','#8DBBE6')),.055,.80,1)
            x+=passo[0]
        y-=passo[1];j+=1
def guarda(x,y,r,cores,borda,alt=1.05,cabo=True,veia=None):# guarda-chuva de gomos: a barra ondulada embaixo, o bico em cima
    n=len(cores)
    if cabo:
        g=.11*r+.05;traco(torto([(x,y+r*.9),(x+.01,y-alt+g)]+[(x+g-g*math.cos(t),y-alt+g-g*math.sin(t))for t in[i/8*math.pi for i in range(9)]],.006),'#6B4425',.075,.92,2,.005)
    P=lambda f,u:(x+f*r*math.sin(u),y+r*.92*math.cos(u))
    for i,c in enumerate(cores):
        a,b=2*i/n-1,2*(i+1)/n-1;U=[k/9*math.pi/2 for k in range(10)];on=[(x+r*(b+(a-b)*k/7),y+.10*r*math.sin(math.pi*k/7))for k in range(1,7)]
        forma([P(a,u)for u in U][::-1]+[P(b,u)for u in U]+on,borda,c,.075*max(.75,min(1,r)),.9+i*.35,.74,.07)
        if veia:m=(a+b)/2;traco([P(m,u)for u in U[3:9]],veia,.035,.80,1,.005)
    traco(reta((x,y+r*.92),(x,y+r*1.08),4),borda,.075,.9,2,.004)
def maca(x,y,r,cara=True):# rodela de maca seca: aro vermelho e a estrelinha das sementes
    pinta(el(x,y,r*.92,r*.9,24),'#F8E3AE',.6,.06,.10,.72);traco(torto(el(x,y,r,r*.97),.006),'#C8352B',.085,.88,2);estrela(x,y+(.16*r if cara else 0),.36*r,'#A8743A','#7B4A22',.035)
    if cara:carinha(x,y-.34*r,r*3.4)
def maca_seca(x,y,s=1.):# em todo pedido: a maca embaixo do guarda-chuva dela
    guarda(x,y+.28*s,.50*s,['#3BA396','#F6E9C8','#3BA396','#F6E9C8'],'#23786E',.02,False);traco(reta((x+.30*s,y+.30*s),(x+.31*s,y-.36*s)),'#6B4425',.055,.9,2);maca(x-.02*s,y-.10*s,.27*s)
def lagarta(P,r,pes=None):# do rabo para a cabeca; cada gomo e um pedaco do corpo
    for i,(x,y)in enumerate(P):
        d=(P[i][0]-P[i-1][0],P[i][1]-P[i-1][1])if i else(P[1][0]-x,P[1][1]-y);a=math.atan2(d[1],d[0]);f=i==len(P)-1;c,z=math.cos(a),math.sin(a);u,v=(r*1.02,r*1.12)if f else(r*.74,r*1.18)
        if pes and not f:
            traco(reta((x,y-r*.9),(x,y-r*1.55),4),'#B5571A',.06,.85,2);pinta(ret(x+.03,y-r*1.62,r*.34,r*.26),pes,.2,.05,.08,.85)
        forma([(x+p*c-q*z,y+p*z+q*c)for p,q in el(0,0,u,v,22)],LAR[0],LAR[1],.07,.5+i*.5,.76,.06)
        if not f:traco([(x+p*c-q*z,y+p*z+q*c)for p,q in((0,-v*.55),(.03,0),(0,v*.55))],'#FCE0A8',.035,.85,1,.004)
    x,y=P[-1]
    for k in(-1,1):traco(curva([(x+k*r*.35,y+r*.95),(x+k*r*.55,y+r*1.5),(x+k*r*.95,y+r*1.75)],5),'#6B4425',.045,.9,2,.004);traco(el(x+k*r*.95,y+r*1.78,.02,.02,6),'#D8432F',.075,.95,1,.002)
    carinha(x,y+r*.05,r*4.2)
def ela_capa(x,y,s,maos=(None,None)):# capa amarela com capuz e galochas vermelhas
    for d in(-1,1):
        for i in range(5):a=.7-i*.36;traco(torto(curva([(x+d*.36*s,y+.02*s),(x+d*(.52+.05*math.cos(a))*s,y+(.05+.10*math.sin(a))*s),(x+d*(.57+.13*math.cos(a))*s,y+(-.10+.24*math.sin(a))*s)],6),.008),CAB,.075,.86,2)
    pinta(el(x,y+.03*s,.42*s,.43*s,26),'#F7CF55',.4,.07,.12,.74);corpo(x,y,s,'#D99A14','#F7CF55',.52)
    for k in(-.58,-.78,-.98):traco(el(x,y+k*s,.018,.018,8),'#C8452F',.075*s+.01,.96,2,.003)
    for d in(-1,1):forma(ret(x+d*.18*s,y-1.42*s,.085*s,.13*s),'#A93427','#E0543E',.06,.3,.8,.05)
    for d,p in zip((-1,1),maos):
        if p:o=(x+d*.17*s,y-.46*s);braco(x,y,s,d,p);traco(torto(reta(o,(o[0]+(p[0]-o[0])*.66,o[1]+(p[1]-o[1])*.66),9),.008),'#E9B21E',.13*max(s,.8),.86,2)
    rosto(x,y-.02*s,s*.92);traco(torto(el(x,y+.03*s,.42*s,.44*s,34,-.9,math.pi+.9),.010),'#D99A14',.10,.86,2)
    for i in range(7):a=.75+i*.27;traco(torto(curva([(x+.29*s*math.cos(a),y+.27*s*math.sin(a)),(x+.24*s*math.cos(a+.15),y+.21*s*math.sin(a+.15))],5),.004),CAB,.07*max(s,.72),.86,2)
def poca(x,y,a,b=.16):pinta(el(x,y,a*.95,b*.9,30),'#8DBBE6',.05,.05,.11,.72);traco(torto(el(x,y,a,b,40),.012),'#4F8FCB',.075,.82,2)
def sanduba(x,y,a=.30,b=.34):# metade do sanduiche, com as camadas aparecendo no corte
    forma(ret(x,y,a,b),'#A8692C','#F6DDA8',.07,.3,.72,.07)
    for k,c in((-.42,'#6FAE3F'),(-.60,'#D8432F'),(-.78,'#F3C22F')):traco(torto(reta((x-a*.92,y+k*b),(x+a*.92,y+k*b),12),.012),c,.06,.95,2)
def espeto(x,y,n,passo,em_pe=False,uva=True,r=.11):# palitinho: queijo e uva
    q=(n-1)/2*passo+r*2.1;e=(lambda k:(x,y+k))if em_pe else(lambda k:(x+k,y));traco(reta(e(-q),e(q)),'#A8742E',.055,.92,2);traco(el(*e(q if not em_pe else-q),.02,.02,8),'#F3B22F',.09,.97,2,.002)
    for i in range(n):
        u,v=e((i-(n-1)/2)*passo)
        if(i%2==0)==uva:forma(el(u,v,r,r*.92,16),'#4B1F4A','#8A3D80',.055,.6,.82,.05)
        else:forma(ret(u,v,r*.88,r*.88),'#D79C1C','#FBE38A',.05,.3,.8,.05)
def fila_gomos(x,y,n,r=.12):
    for i in range(n):u=x+(i-(n-1)/2)*r*1.75;forma(el(u,y,r*.80,r*1.45,18),LAR[0],LAR[1],.05,.6,.8,.05);traco([(u,y-r*.7),(u+.012,y),(u,y+r*.7)],'#FCE0A8',.028,.8,1,.003)
def girassol(x,y0,y1):# o talo em pe onde as lagartas sobem
    traco(torto(reta((x,y0),(x+.03,y1),30),.02),'#4F9440',.15,.86,2)
    for d,y in((1,-.95),(1,.15)):forma([(x+.03,y),(x+d*.22,y+.17),(x+d*.50,y+.16),(x+d*.62,y+.02),(x+d*.36,y-.08)],'#4F9440','#8CC168',.06,.4,.72,.06)
    for i in range(12):a=i*TAU/12;forma(el(x+.03+.33*math.cos(a),y1+.30*math.sin(a),.10,.10,10),'#E0A21F','#F8D648',.05,.4,.8,.05)
    pinta(el(x+.03,y1,.20,.19,20),'#7B4A22',.5,.05,.09,.85);carinha(x+.03,y1,1.5,'#FBF4E3')
def pedido_2_tres():# duas lagartas de mexerica sobem o talo: a grande na frente, a pequena atras
    pingos(((-1.05,0,.62,2.2),(.98,-.02,1.02,1.12),(-.35,-.42,.45,1.6)));nuvem(1.75,1.52,1.);nuvem(.35,1.58,.8);grama()
    girassol(-1.05,-1.35,1.36);x=-1.27;r=.165
    lagarta([(x,-.05+i*.265)for i in range(4)]+[(x+.02,1.02)],r);lagarta([(x,-1.13),(x,-.865),(x+.02,-.57)],r*.96)
    maca_seca(.98,-.30,1.55);traco(reta((.80,-.86),(.77,-1.33),6),'#C8352B',.06,.88,2);traco(reta((1.12,-.86),(1.16,-1.33),6),'#C8352B',.06,.88,2)
    flor(2.12,-1.34,'#E0527A');flor(-2.12,-1.33,'#8E63C0')
def pedido_2_quatro():# a lancheira vista de cima: a fila da Bia igual a fila dela
    pingos(((-.25,-.18,1.62,1.32),(1.85,-.2,.75,1.5),(-2.02,-.55,.50,.95)));V='#23786E'
    forma(ret(-.25,-.18,1.42,1.16),V,'#7CC9BD',.12,.5,.60)
    for y in(.36,-.72):janela(-.95,y,.50,.45,'#FFF6DC');janela(.44,y,.70,.45,'#FFF6DC');sanduba(-1.08,y,.27,.33);maca(-.63,y+.18,.12,False);maca(-.63,y-.18,.12,False);espeto(.44,y+.19,4,.27);fila_gomos(.44,y-.19,4,.10)
    bia_c,ela_c=(1.80,.50),(1.80,-.78);global COURO
    COURO=['#6E4128','#A5714C'];rosto(*bia_c,.92)
    for i in range(13):a=-.35+i*.32;traco(torto(el(bia_c[0]+.34*math.cos(a),bia_c[1]+(.05+.31*math.sin(a)),.078,.078,14),.006),'#221611',.07,.88,2)
    COURO=[PELE,FUNDO];x,y,s=*ela_c,.92
    for d in(-1,1):
        for i in range(6):a=.9-i*.36;traco(torto(curva([(x+d*.30*s,y+.16*s),(x+d*(.44+.05*math.cos(a))*s,y+(.20+.10*math.sin(a))*s),(x+d*(.48+.12*math.cos(a))*s,y+(.06+.24*math.sin(a))*s)],6),.008),CAB,.07,.86,2)
    rosto(x,y,s)
    for i in range(8):a=.62+i*.272;traco(torto(curva([(x+.34*s*math.cos(a),y+.33*s*math.sin(a)),(x+.29*s*math.cos(a+.1),y+.29*s*math.sin(a+.1)),(x+.25*s*math.cos(a+.22),y+.255*s*math.sin(a+.22))],5),.004),CAB,.07,.86,2)
    for d in(-1,1):traco(el(x+d*.345*s,y+.17*s,.025*s,.03*s,8),'#F0B21F',.08,.96,2,.003)
    maca_seca(-2.02,-.55,.86);nuvem(-1.95,1.42,.8);nuvem(.95,1.50,.9);coracao(-.25,1.32,.20)
def pedido_2_colunas():# o guarda-chuva: quatro gomos em cima, o palitinho e o cabo
    pingos(((0,.62,1.78,1.25),(0,-.75,1.45,1.0)));nuvem(-1.95,1.52,.9);nuvem(1.98,1.55,.9);grama()
    guarda(0,.52,1.55,[LAR[1],'#FBB658',LAR[1],'#FBB658'],LAR[0],.0,False,'#FDE6BC')
    espeto(0,-.28,4,.33,True,True,.145);traco(torto(reta((0,-.95),(0,-1.30),6),.004),'#A8742E',.06,.9,2)
    ela_capa(-.72,-.36,.66,((-1.16,-.80),(-.12,-.62)));bia(.74,-.36,.66,((.14,-.62),(1.18,-.80)));maca(-1.72,-.98,.23);maca(1.74,-.98,.23)
    guarda(-1.72,-.70,.36,['#3BA396','#F6E9C8','#3BA396'],'#23786E',.02,False);guarda(1.74,-.70,.36,['#3BA396','#F6E9C8','#3BA396'],'#23786E',.02,False)
def volta_2_tres():# a grande leva a pequena por cima da poca
    pingos(((.1,-.35,1.75,1.15),(-1.93,-.9,.5,.5),(1.95,-.4,.6,1.1)),y0=.1);nuvem(-1.6,1.45,.95);nuvem(.9,1.55,.85);grama();poca(.02,-1.34,1.45,.17)
    lagarta([(-1.02+i*.40,-.62+.03*math.sin(i*2))for i in range(4)]+[(.66,-.46)],.245,'#C8452F');lagarta([(-.72,-.10),(-.41,-.07),(-.06,.02)],.17)
    for x,y in((-1.35,-1.02),(-1.22,-.86),(1.18,-1.05),(1.02,-.88)):traco(reta((x,y),(x+.02,y-.12),4),'#4F8FCB',.06,.85,1)
    coracao(.35,.52,.16);ela_capa(1.98,-.28,.66,((1.52,-.10),(2.36,-.06)));lancheira()
def volta_2_quatro():# um sanduiche, duas metades
    nuvem(-1.55,1.42,.9);sol(2.02,1.42,.27);grama();poca(-1.12,-1.42,.55,.11);ela(-.72,.10,1.0,((-1.30,-.10),(-.20,-.28)));bia(1.16,.08,1.02,((.62,-.28),(1.80,-.06)))
    sanduba(-.02,-.30,.21,.27);sanduba(.46,-.30,.21,.27);coracao(.22,.62,.22);maca(-1.42,.10,.15,False);maca(1.94,.12,.15,False);lancheira();flor(2.22,-1.34,'#E0527A')
def volta_2_colunas():# voltando do patio no mesmo guarda-chuva; o braco de fora molhou
    pingos(((.10,.95,1.42,.95),(.08,-.55,1.10,1.0),(-1.93,-.9,.5,.5)));nuvem(-1.95,1.52,.8);nuvem(2.05,1.5,.7);grama()
    guarda(.10,.62,1.22,['#E0543E','#F6E9C8','#E0543E','#F6E9C8'],'#A93427',1.05);ela_capa(-.55,-.32,.76,((-1.22,-.40),(.04,-.36)));bia(.78,-.32,.76,((.18,-.36),(1.30,-.72)))
    for x,y in((-1.30,-.22),(-1.42,-.42),(-1.18,-.60),(-1.02,-.24),(-1.34,-.70)):traco(reta((x,y),(x-.02,y-.10),4),'#2F6FB0',.075,.95,2,.004)
    poca(1.72,-1.40,.55,.12);coracao(.12,.02,.13);lancheira()
def tudo_2():# arco-iris, a mae e ela pulando na poca
    for i,c in enumerate(('#D8432F','#F08A2E','#F6CF4A','#5FA84C','#4F8FCB','#8E63C0')):r=2.28-i*.15;traco(torto([(r*math.cos(a),-1.02+r*1.16*math.sin(a))for a in[math.pi*(.985-k*.97/60)for k in range(61)]],.014),c,.155,.80,2)
    grama();poca(.02,-1.42,1.55,.17);mae(-.42,.12,1.06,((-1.10,.02),(.34,-.40)));ela_capa(.98,-.30,.72,((.42,-.44),(1.52,-.02)))
    for x,y,d in((-.98,-1.18,-1),(-.72,-1.06,-1),(.08,-1.10,1),(.62,-1.20,-1),(1.42,-1.12,1),(1.62,-1.24,1)):traco(reta((x,y),(x+d*.09,y+.15),4),'#4F8FCB',.07,.88,2)
    for x,y,r in((-2.12,.90,.20),(2.12,.92,.20),(-1.62,1.55,.18),(1.64,1.54,.18)):estrela(x,y,r,giro=random.uniform(-.2,.2),larg=.05)
    coracao(.36,.62,.18);forma([(-2.20,-1.08),(-1.62,-1.08),(-1.74,-1.30),(-2.08,-1.30)],'#4B6FA8','#FBF4E3',.06,.2,.5);forma([(-1.98,-1.05),(-1.84,-1.05),(-1.91,-.78)],'#4B6FA8','#FBF4E3',.05,.4,.5)
# ---------------------------------------------------------------- dia de calor, seis anos: o traco ja obedece mais, e as coisas ganham detalhe
MASSA,GOIABA=('#A8692C','#EFC27C'),'#C8352B'
def solzao(x=1.86,y=1.36,r=.52):# ocupa o canto todo, de oculos escuros
    pinta(el(x,y,r*.94,r*.92),'#F8C52F',.5,.075,.12,.78);traco(torto(el(x,y,r,r*.97)),'#F0A21F',.11,.84,2)
    for i in range(15):a=i*TAU/15+.1;k=1.62 if i%2 else 1.92;traco(reta((x+r*1.22*math.cos(a),y+r*1.20*math.sin(a)),(x+r*k*math.cos(a+.03),y+r*k*math.sin(a+.03))),'#F0A21F'if i%2 else'#E2651F',.09,.8,2)
    for d in(-1,1):pinta(el(x+d*r*.38,y+r*.16,r*.29,r*.22,20),'#2A1B14',.2,.045,.09,.95)
    traco(reta((x-r*.7,y+r*.27),(x+r*.7,y+r*.27),8),'#2A1B14',.055,.95,2,.004);traco([(x+r*.36*math.cos(k),y-r*.22+r*.26*math.sin(k))for k in[math.pi*1.08+i/12*math.pi*.84 for i in range(13)]],'#D8432F',.06,.92,2,.004)
def espiral(x,y,r,voltas=2.3,gira=0.,sent=1,larg=.055):# o recheio enrolado, de dentro para fora
    n=46;traco([(x+r*(.08+.80*i/n)*math.cos(gira+sent*i/n*voltas*TAU),y+r*(.08+.80*i/n)*math.sin(gira+sent*i/n*voltas*TAU))for i in range(n+1)],GOIABA,larg,.92,2,.005)
def fatia(x,y,r,gira=0.,sent=1):pinta(el(x,y,r*.94,r*.94,26),MASSA[1],.7,.06,.11,.8);traco(torto(el(x,y,r,r*.98,34),.006),MASSA[0],.075,.88,2);espiral(x,y,r,2.3,gira,sent,.05+.02*min(1,r/.4))
def caracol(x,y,r,sorri=True):# anda para a direita, com a fatia nas costas
    P=[(x-r*1.55,y-r*.98),(x-r*.9,y-r*.80),(x+r*.75,y-r*.78),(x+r*1.05,y-r*.35),(x+r*1.10,y+r*.10),(x+r*1.42,y+r*.34),(x+r*1.80,y+r*.10),(x+r*1.82,y-r*.45),(x+r*1.55,y-r*1.02),(x,y-r*1.10)]
    c=curva(P+P[:1],7);pinta(c,'#C9D98A',.2,.055,.10,.8);traco(torto(c,.006),'#7E9A3A',.065,.88,2);fatia(x,y,r)
    for d,h in((-.10,.52),(.26,.50)):u,v=x+r*(1.42+d),y+r*.36;traco(reta((u,v),(u+r*d*.9,v+r*h),5),'#7E9A3A',.045,.9,2,.004);traco(el(u+r*d*.9,v+r*h,.016,.016,8),'#2A1B14',.07,.96,2,.002)
    if sorri:carinha(x+r*1.44,y-r*.10,r*3.0)
def neve(x,y,r):
    for i in range(3):a=i*math.pi/3+.26;traco(reta((x-r*math.cos(a),y-r*math.sin(a)),(x+r*math.cos(a),y+r*math.sin(a)),5),'#8DBBE6',.045,.9,2,.003)
def ovinho(x,y,s,cara=True):# metade cozida, de pe
    P=[(x+.27*s*math.cos(t)*(1-.13*math.sin(t)),y+.36*s*math.sin(t))for t in[i/34*TAU for i in range(35)]];pinta(P,'#FFFDF4',.6,.05,.12,.95);traco(torto(P,.005),'#9FB4C4',.06,.88,2)
    pinta(el(x,y-.05*s,.150*s,.150*s,20),'#F8B62B',.5,.045,.09,.9);traco(torto(el(x,y-.05*s,.158*s,.158*s,22),.004),'#E9921C',.045,.88,2)
    if cara:carinha(x,y-.045*s,1.5*s)
def pinguim(x,y,s,asas=(None,None),cachecol=False):# y = meio da cabeca, como nas pessoas
    A_z=('#2C5C9E','#5C93D0');P=[(x+.40*s*math.cos(t)*(1.12 if math.sin(t)<0 else .92),y-.52*s+(.74 if math.sin(t)<0 else .92)*s*math.sin(t))for t in[i/40*TAU for i in range(41)]]
    for d in(-1,1):forma(el(x+d*.19*s,y-1.27*s,.17*s,.075*s,16),'#E27A18','#F8A63E',.055,.1,.85,.05)
    for d,p in zip((-1,1),asas):
        o=(x+d*.37*s,y-.42*s);p=p or(x+d*.66*s,y-.86*s);n=(-(p[1]-o[1]),p[0]-o[0]);k=.10*s/max(.01,math.hypot(*n));forma([(o[0]-n[0]*k,o[1]-n[1]*k),((o[0]+p[0])/2-n[0]*k*1.1,(o[1]+p[1])/2-n[1]*k*1.1),p,((o[0]+p[0])/2+n[0]*k*1.1,(o[1]+p[1])/2+n[1]*k*1.1),(o[0]+n[0]*k,o[1]+n[1]*k)],*A_z,.06,.4,.78,.055)
    forma(P,*A_z,.09,1.1,.78,.07);pinta(el(x,y-.68*s,.30*s,.47*s,26),'#FFFDF4',.3,.05,.12,.95);pinta(el(x,y-.02*s,.25*s,.22*s,22),'#FFFDF4',.3,.05,.11,.95)
    for d in(-1,1):traco(el(x+d*.105*s,y+.05*s,.018*s,.024*s,10),'#1E1A22',.065*max(s,.8),.96,2,.003);pinta(el(x+d*.19*s,y-.06*s,.045*s,.035*s,10),'#F0826E',.3,.045,.05,.6)
    forma([(x-.075*s,y-.03*s),(x+.075*s,y-.03*s),(x,y-.13*s)],'#E27A18','#F8A63E',.045,.3,.9,.04)
    if cachecol:
        traco(torto(reta((x-.30*s,y-.27*s),(x+.30*s,y-.27*s),12),.012),'#D9482F',.16*s,.94,2)
        for k in(-.2,-.05,.1,.24):traco(el(x+k*s,y-.27*s,.012,.012,6),'#FFF1DC',.05*s,.97,1,.002)
def ventila(x,y,r,h=.0,ar=0):# a fatia e a helice; h = altura do pe; ar = de que lado sopra
    if h:traco(reta((x,y-r),(x,y-r-h),6),'#4F98A4',.085,.92,2);traco(torto(el(x,y-r-h,r*.72,.045,20),.004),'#4F98A4',.09,.92,2)
    fatia(x,y,r*.80);traco(torto(el(x,y,r,r*.98,34),.006),'#4F98A4',.065,.9,2)
    for i in range(8):a=i*TAU/8+.2;traco([(x+r*.84*math.cos(a),y+r*.84*math.sin(a)),(x+r*.98*math.cos(a),y+r*.98*math.sin(a))],'#4F98A4',.04,.85,1,.003)
    for k in(-1,0,1):
        if ar:traco(torto([(x+ar*(r*1.25+.05*i),y+k*r*.52+.035*math.sin(i*1.1+k))for i in range(8)],.004),'#7DB4DC',.05,.82,1)
def morango(x,y,r,cara=False):
    P=[(x,y-r*1.15),(x-r*.55,y-r*.62),(x-r*.90,y+r*.05),(x-r*.80,y+r*.55),(x-r*.35,y+r*.72),(x,y+r*.62),(x+r*.35,y+r*.72),(x+r*.80,y+r*.55),(x+r*.90,y+r*.05),(x+r*.55,y-r*.62)];c=curva(P+P[:1],5);pinta(c,'#E8402F',.8,.055,.11,.86);traco(torto(c,.005),'#B8241C',.06,.9,2)
    for a,b in((-.45,.25),(.02,.30),(.46,.22),(-.24,-.12),(.26,-.14),(0,-.55)):traco([(x+a*r,y+b*r),(x+a*r+.004,y+b*r-.03)],'#FBE38A',.035,.96,1,.001)
    for k in(-.62,-.22,.22,.62):traco(reta((x,y+r*.62),(x+k*r,y+r*(1.02-.35*abs(k))),4),'#4F9440',.07,.92,2,.003)
def picole(x,y,r=.27,palito=.95):# quatro morangos num bloco e o palito de panqueca
    traco(torto(reta((x,y-r*1.7),(x,y-r*1.7-palito),12),.004),MASSA[0],.22,.92,2);traco(torto(reta((x,y-r*1.7),(x,y-r*1.7-palito+.03),12),.003),MASSA[1],.13,.95,2);traco(reta((x+.01,y-r*2.1),(x+.01,y-r*1.7-palito+.12),8),GOIABA,.032,.9,1,.004)
    for a,b in((-.92,1.0),(.92,1.0),(-.92,-1.0),(.92,-1.0)):morango(x+a*r,y+b*r,r)
def chapeu(x,y,s):# de palha, com fita
    forma(el(x,y+.24*s,.56*s,.11*s,30),'#B98228','#F3D27A',.06,.1,.82,.05);forma([(x+.27*s*math.cos(t),y+.27*s+.27*s*math.sin(t))for t in[i/14*math.pi for i in range(15)]],'#B98228','#F3D27A',.06,.9,.82,.05);traco(torto(reta((x-.26*s,y+.31*s),(x+.26*s,y+.31*s),8),.004),'#D8432F',.075,.94,2)
def ela_sol(x,y,s,maos=(None,None)):ela(x,y,s,maos);chapeu(x,y,s)
def suor(x,y,n=3):
    for i in range(n):a=.9+i*.55;traco(reta((x+.10*math.cos(a),y+.10*math.sin(a)),(x+.19*math.cos(a),y+.19*math.sin(a)),3),'#4F8FCB',.055,.92,2,.003)
def pedido_3_tres():# tres caracois em fila; o pinguim abraca o ovo
    solzao();grama()
    for x,r in((-1.94,.25),(-1.04,.26),(-.13,.27)):caracol(x,-.98+r*.6,r)
    pinguim(1.28,-.10,.96,(None,(1.80,-.78)));ovinho(2.00,-.98,.98);neve(.72,.12,.12);neve(1.86,.02,.10);neve(2.22,-.40,.08);nuvem(-1.62,1.18,.8);flor(-2.26,-1.34,'#E0527A')
def pedido_3_quatro():# a casa vista de frente: um ventilador em cada quarto, menos no do pinguim
    solzao(2.02,1.42,.40);grama(-1.42);V='#C2613C';forma(ret(-.25,-.42,1.50,1.10),V,'#F3C9A2',.11,.5,.62);forma([(-1.98,.70),(-.25,1.66),(1.48,.70)],'#A93427','#E0543E',.11,.15,.72)
    for y in(.12,-.92):janela(-1.00,y,.52,.44,'#FFF6DC');janela(.44,y,.72,.44,'#DCEEF8'if y>0 else'#FFF6DC')
    ventila(-1.00,.20,.26,.06);ventila(-1.00,-.84,.26,.06);ventila(.44,-.84,.26,.06)
    pinguim(.16,.36,.44,(None,(.46,.08)));ovinho(.66,.00,.74);neve(1.00,.38,.07);neve(-.14,.42,.06);carinha(-.25,1.06,2.0,'#FFF6DC')
    for x,y in((-1.86,1.20),(-2.12,.72)):nuvem(x,y,.55)
    flor(1.80,-1.38,'#E0527A');flor(2.16,-1.40,'#8E63C0');coracao(1.98,-.35,.15)
def pedido_3_colunas():# o picole maior do que ela
    solzao();grama();picole(-.62,.62,.34,1.12)
    ela_sol(-1.62,-.36,.66,((-2.06,-.72),(-1.14,-.56)));pinguim(1.16,-.10,.92,(None,(1.68,-.76)));ovinho(1.88,-.98,.96);neve(.62,.12,.11);neve(1.74,.0,.10);neve(2.14,-.44,.08)
    coracao(.42,1.06,.15);flor(.42,-1.34,'#E0527A');nuvem(-1.86,1.30,.7)
def volta_3_tres():# a sombra do bebedouro, cheia de caracol
    solzao();grama();x=-.20
    forma([(x-.62,-.12),(x+.62,-.12),(x+.50,.12),(x-.50,.12)],'#6B7C8C','#C3D0DA',.08,.1,.8);forma(ret(x,-.72,.27,.58),'#6B7C8C','#DCE5EB',.08,1.2,.8);traco(reta((x-.38,.12),(x-.38,.34),4),'#6B7C8C',.08,.92,2)
    traco(curva([(x-.36,.36),(x-.20,.60),(x+.08,.52),(x+.22,.14)],7),'#5AA9E0',.075,.92,2)
    pinta(ret(x+.02,-1.30,1.02,.10),'#6B7C99',.05,.05,.10,.45)
    caracol(x-.92,-1.08,.20);caracol(x-.02,-1.08,.20);caracol(x+.84,-1.08,.20)
    ela_sol(1.60,-.30,.74,((1.02,-.56),(2.14,-.16)));bia(-1.52,.02,.70,((-1.96,.22),(-.98,-.22)))
    coracao(.72,.86,.15);lancheira()
def volta_3_quatro():# a sala: o vento vai para la e vem para ca
    traco(torto(reta((-2.42,-1.36),(2.42,-1.36),40),.012),'#A8692C',.12,.86,2);forma(ret(-1.78,1.22,.52,.38),'#7B4A2A','#3F7F6A',.08,.3,.8);traco(reta((-2.06,1.10),(-1.50,1.10),6),'#FBF4E3',.05,.9,1);estrela(-1.78,1.30,.12,'#FBE38A','#F6CF4A',.04)
    for i in range(4):a=i*TAU/4+.5;c,z=math.cos(a),math.sin(a);forma([(.06+p*c-q*z,1.0+p*z+q*c)for p,q in el(.22,.03,.17,.10,18)],'#4F98A4','#8CC8CE',.055,a,.8,.05)
    traco(torto(el(.06,1.0,.46,.45,36),.006),'#6B7C8C',.065,.9,2);traco(el(.06,1.0,.05,.05,10),'#D8432F',.11,.95,2,.003);traco(reta((.06,1.47),(.06,1.86),4),'#6B7C8C',.09,.92,2)
    for d in(-1,1):
        P=curva([(.06+d*.60,1.16),(.06+d*.88,1.04),(.06+d*1.04,.70)],7);traco(P,'#5AA9E0',.07,.9,2);q=P[-1];traco([(q[0]-d*.02+.10,q[1]+.12),q,(q[0]-d*.02-.12,q[1]+.10)],'#5AA9E0',.07,.9,2,.003)
    menino(-1.02,-.22,.76,((-1.52,.02),None));bia(1.02,-.22,.76,(None,(1.56,.02)));ela(.02,-.26,.74,((-.30,-.92),(.34,-.92)));suor(.30,.10)
    lancheira();tranca(2.02,-.30,.66)
def volta_3_colunas():# um derreteu, o outro nao
    solzao();grama();ela_sol(-.72,-.02,.92,((-1.26,-.40),(-.06,-.28)));picole(.00,.36,.155,.42);bia(1.36,-.06,.92,((.70,-.24),(1.90,-.52)))
    x,y=.70,.04;traco(reta((x,y-.40),(x,y-.02),5),'#A8742E',.075,.92,2);P=curva([(x-.17,y+.44),(x+.02,y+.52),(x+.17,y+.40),(x+.20,y+.10),(x+.10,y-.10),(x+.03,y+.02),(x-.06,y-.16),(x-.12,y+.02),(x-.20,y+.06),(x-.17,y+.44)],6);pinta(P,'#F07FA0',.8,.055,.11,.86);traco(torto(P,.006),'#D23E6B',.06,.9,2)
    for a,b in((-.06,-.30),(.10,-.24),(-.03,-.52),(.08,-.78)):traco(el(x+a,y+b,.012,.02,8),'#D23E6B',.07,.94,2,.003)
    pinta(el(x+.02,-1.36,.34,.07,24),'#F07FA0',.05,.04,.09,.85);traco(torto(el(x+.02,-1.36,.35,.08,26),.006),'#D23E6B',.05,.88,2);coracao(-1.60,.82,.16);lancheira()
def tudo_3():# a mae, ela e o pinguim de cachecol
    solzao(0,1.42,.50);grama()
    for x,y in((-1.70,1.30),(1.72,1.32)):nuvem(x,y,.75)
    mae(-1.18,.16,1.06,((-1.86,-.06),(-.42,-.52)));ela_sol(1.24,-.26,.80,((.52,-.52),(1.84,-.04)));pinguim(.05,-.22,.86,((-.42,-.50),(.52,-.50)),True)
    for x,y,r in((-2.20,.52,.17),(2.20,.44,.17)):estrela(x,y,r,giro=random.uniform(-.2,.2),larg=.05)
    coracao(.05,.56,.17);flor(2.16,-1.34,'#E0527A');flor(-2.12,-1.33,'#8E63C0')
# ---------------------------------------------------------------- dia de frio, sete anos: ela desenha o que veste cada um, e a sombra das coisas no chao
CZ=('#5E6877','#A9B3C1')
def vapor(x,y,h=.42,n=2,cor='#A9C4DA'):# fumacinha: o ar quente se ve no frio
    for i in range(n):a=x+(i-(n-1)/2)*.20;traco(torto([(a+.055*math.sin(k*.75+i*2),y+h*k/11)for k in range(12)],.004),cor,.05,.82,1)
def pote(x,y,s=1.,fumo=True):# y = o topo da tampa vermelha
    forma(ret(x,y-.33*s,.60*s,.19*s),'#A98A5C','#F4E8CE',.06,.2,.8,.06);forma(ret(x,y-.07*s,.66*s,.075*s),'#A93427','#E0543E',.065,.1,.88,.05)
    if fumo:vapor(x+.52*s,y+.05*s,.40*s,1)
def gato(x,y,s=1.):# enroscado, dormindo; y = onde ele deita
    c=el(x,y+.24*s,.52*s,.25*s,34);pinta(c,CZ[1],.35,.055,.12,.86);traco(torto(c,.007),CZ[0],.075,.9,2)
    hx_,hy=x-.32*s,y+.31*s
    for d in(-1,1):forma([(hx_+d*.21*s,hy+.09*s),(hx_+d*.19*s,hy+.36*s),(hx_+d*.05*s,hy+.20*s)],*CZ,.05,.4,.88,.05)
    c=el(hx_,hy,.25*s,.20*s,26);pinta(c,CZ[1],.35,.055,.12,.88);traco(torto(c,.006),CZ[0],.065,.9,2)
    for d in(-1,1):traco([(hx_+d*.10*s+.055*s*math.cos(k),hy+.02*s+.040*s*math.sin(k))for k in[math.pi+i/8*math.pi for i in range(9)]],'#2A1B14',.038,.95,1,.002);traco(reta((hx_+d*.13*s,hy-.06*s),(hx_+d*.32*s,hy-.03*s),4),CZ[0],.024,.85,1,.003)
    traco(el(hx_,hy-.055*s,.018,.012,8),'#E2786A',.05,.95,1,.002)
    for k in(-.02,.14,.30):traco(reta((x+k*s,y+.47*s),(x+(k+.03)*s,y+.34*s),4),CZ[0],.05,.85,1,.004)
    traco(torto(curva([(x+.48*s,y+.16*s),(x+.36*s,y+.02*s),(x+.05*s,y+.0*s),(x-.14*s,y+.05*s)],7),.005),CZ[0],.15*max(s,.7),.88,2);traco(torto(curva([(x+.46*s,y+.15*s),(x+.35*s,y+.03*s),(x+.05*s,y+.01*s),(x-.12*s,y+.05*s)],7),.004),CZ[1],.07*max(s,.7),.9,1)
def sono(x,y,s=1.):# z z z
    for i in range(3):
        r=(.040+.016*i)*s;a,b=x+(.15*i+.015*i*i)*s,y+(.15*i+.012*i*i)*s;traco([(a-r,b+r),(a+r,b+r),(a-r,b-r),(a+r,b-r)],'#6F7FA8',.032,.94,1,.002)
def gato_no_pote(x,y,s=1.):pote(x,y,s);gato(x-.02*s,y+.015,s*.94);sono(x+.12*s,y+.66*s,s)
def gorro(x,y,s,cores=('#A93427','#E0543E'),faixa='#F6E9C8',pompom=True):# enterrado ate as sobrancelhas
    y+=.085*s
    P=[(x+.37*s*math.cos(t),y+.15*s+.37*s*math.sin(t))for t in[i/16*math.pi for i in range(17)]];forma(P+[(x-.38*s,y+.10*s),(x+.38*s,y+.10*s)],*cores,.075*max(s,.72),.9,.88,.05)
    if pompom:c=el(x,y+.60*s,.12*s,.11*s,16);pinta(c,'#FFF9EA',.6,.045,.10,.95);traco(torto(c,.008),'#C9B184',.05,.88,2)
    traco(torto(reta((x-.37*s,y+.15*s),(x+.37*s,y+.15*s),12),.006),'#B99B66',.17*s,.88,2);traco(torto(reta((x-.36*s,y+.15*s),(x+.36*s,y+.15*s),12),.004),faixa,.115*s,.97,2)
def cachecol(x,y,s,ponta=None,cor=('#C98A12','#F2B938')):# y = meio da cabeca; ponta = por onde a sobra voa
    P=ponta or[(x+.16*s,y-.40*s),(x+.20*s,y-.62*s),(x+.16*s,y-.86*s)];c=curva(P,7);traco(torto(c,.005),cor[0],.19*s,.9,2);traco(torto(c,.004),cor[1],.125*s,.95,2)
    q=c[-1];r=c[-3];a=math.atan2(q[1]-r[1],q[0]-r[0])
    for k in(-.055,0,.055):traco(reta((q[0]-k*s*math.sin(a),q[1]+k*s*math.cos(a)),(q[0]-k*s*math.sin(a)+.11*s*math.cos(a),q[1]+k*s*math.cos(a)+.11*s*math.sin(a)),3),cor[0],.032,.9,1,.003)
    for i in range(2,len(c)-2,5):traco([c[i],(c[i][0]+.002,c[i][1]-.002)],'#2F6C86',.12*s,.95,1,.002)
    traco(torto(reta((x-.24*s,y-.36*s),(x+.24*s,y-.36*s),10),.006),cor[0],.19*s,.9,2);traco(torto(reta((x-.23*s,y-.36*s),(x+.23*s,y-.36*s),10),.004),cor[1],.125*s,.95,2)
def agasalha(x,y,s,maos,luvas='#2F6C86',cal='#3F5F8E',ponta=None,g=None,c=None):# por cima de quem ja foi desenhado
    for d in(-1,1):traco(reta((x+d*.15*s,y-1.14*s),(x+d*.17*s,y-1.46*s)),cal,.12*max(s,.75),.93,2);traco(reta((x+d*.15*s,y-1.51*s),(x+d*.35*s,y-1.50*s),5),'#7B4A2A',.12*max(s,.75),.93,2)
    for d,p in zip((-1,1),maos):
        if p:o=(x+d*.17*s,y-.46*s);traco(reta(o,(o[0]+(p[0]-o[0])*.88,o[1]+(p[1]-o[1])*.88),8),c or'#D23E6B',.13*max(s,.75),.90,2);pinta(el(p[0],p[1],.075*s+.02,.075*s+.02,14),luvas,.4,.045,.10,.95);traco(el(p[0],p[1],.08*s+.02,.08*s+.02,16),luvas,.05,.9,1)
    cachecol(x,y,s,ponta);gorro(x,y,s,*(g or()))
def ela_frio(x,y,s,maos=(None,None),ponta=None):ela(x,y,s,maos);agasalha(x,y,s,maos,ponta=ponta)
def bia_frio(x,y,s,maos=(None,None)):bia(x,y,s,maos,('#23786E','#3BA396'));agasalha(x,y,s,maos,'#C8452F','#5B5148',None,(('#8A5A12','#F2B938'),'#FBF4E3'),'#23786E')
def frio(y=1.75):# o ceu branco e as nuvens baixas de uma manha de nevoa
    for i in range(5):traco(torto([(-2.42+k*.10,y-i*.17+.035*math.sin(k*.5+i))for k in range(49)],.01),'#C9D8E4',.12,.42,1)
def chao(y=-1.42,cor='#A99C88'):traco(torto([(-2.42+i*.05,y+.02*math.sin(i*.37))for i in range(98)]),cor,.10,.80,2)
def secas(P):# folhas no chao
    for x,y in P:c=random.choice(('#E0802F','#C9592A','#D9A233'));traco(el(x,y,.055,.030,10),c,.055,.92,1,.004);traco(reta((x+.05,y),(x+.12,y+.02),3),'#7B4A22',.022,.9,1,.002)
def arvore(x,y,s=1.):# sem folhas
    traco(torto(reta((x,y),(x+.03*s,y+1.0*s),12),.012),'#7B5A3E',.13*s,.86,2)
    for a,b,c,d in((0,.62,-.42,1.12),(.02,.80,.40,1.30),(.03,.98,-.10,1.48),(-.22,.88,-.52,.92),(.22,1.06,.52,1.06)):traco(torto(reta((x+a*s,y+b*s),(x+c*s,y+d*s),6),.008),'#7B5A3E',.065*s,.84,2)
def quadrado(x,y,a,n=None,b=None):# de giz na calcada
    b=b or a;P=ret(x,y,a,b);pinta(P,'#FFFFFF',.7,.055,.13,.92);traco(torto(poli(P),.007),'#6F86A8',.065,.88,2)
    N={1:[(-.10,.12),(.02,.22),(.02,-.22)],2:[(-.12,.12),(0,.22),(.12,.10),(-.12,-.20),(.13,-.20)],3:[(-.11,.18),(.06,.20),(.10,.08),(-.02,.01),(.12,-.09),(.03,-.21),(-.12,-.17)],4:[(.06,-.22),(.06,.22),(-.13,-.06),(.14,-.06)]}
    if n:traco([(x+u*a*2.1,y+v*b*1.9)for u,v in N[n]],'#D8432F',.065,.92,2,.004)
def rodakiwi(x,y,r):# metade de kiwi, com os raios e as sementes
    pinta(el(x,y,r*.92,r*.92,30),'#9CCB3B',.5,.055,.12,.88);traco(torto(el(x,y,r,r*.98,36),.006),'#7B5A2E',.10,.9,2);pinta(el(x,y,r*.28,r*.27,16),'#FBF6D6',.4,.045,.09,.95)
    for i in range(10):a=i*TAU/10+.2;traco(reta((x+r*.34*math.cos(a),y+r*.34*math.sin(a)),(x+r*.84*math.cos(a),y+r*.84*math.sin(a)),4),'#D9EC9A',.030,.85,1,.003);b=a+TAU/20;traco([(x+r*.50*math.cos(b),y+r*.50*math.sin(b)),(x+r*.55*math.cos(b),y+r*.55*math.sin(b))],'#2A1B14',.045,.95,1,.001)
def cesta(x,y,a=.24,b=.20):# copinho listrado, cheio de milho
    for i in range(9):u=x+(i%5-2)*a*.42+(.05 if i>4 else 0);v=y+b+(.02 if i<5 else.09);traco(el(u,v,.03,.026,8),'#F6C22F',.075,.95,1,.003)
    forma([(x-a,y+b),(x+a,y+b),(x+a*.84,y-b),(x-a*.84,y-b)],'#A93427','#FFF6E2',.055,.2,.88,.05)
    for k in(-.62,-.21,.21,.62):traco(reta((x+k*a,y+b*.9),(x+k*a*.88,y-b*.9),4),'#E0543E',.055,.92,1,.003)
def bicicleta(x,y,r,cesto=True,giro=0.,rodas=True):# y = centro das rodas; de lado, andando para a direita
    c,z=math.cos(giro),math.sin(giro);T=lambda u,v:(x+(u*c-v*z)*r,y+(u*z+v*c)*r)
    for u in(-1.55,1.55):rodakiwi(*T(u,0),r)
    A_,B_,C_,D_,E_,G_=(-1.55,0),(1.55,0),(-.78,1.55),(.98,1.62),(-.10,-.02),(.86,2.10)
    for a,b in((A_,C_),(C_,E_),(E_,D_),(C_,D_),(B_,G_)):traco(reta(T(*a),T(*b),8,.004),'#C8352B',.085,.94,2,.004)
    traco(reta(T(-.78,1.5),T(-.86,1.95),4),'#6B7C8C',.07,.92,2,.003);traco(reta(T(-1.30,2.04),T(-.46,1.98),5),'#4A2C18',.14,.95,2,.003);traco([T(.86,2.10),T(.80,2.42),T(1.20,2.52)],'#6B7C8C',.07,.92,2,.003)
    if cesto:cesta(*T(.0,-.02),r*.56,r*.50)
def pedido_4_tres():# o sorriso: em cima falta o do meio; embaixo sao tres
    frio();chao(-1.62);x,y=-.74,-.16;R=1.06
    for d in(-1,1):
        for i in range(7):a=.8-i*.30;traco(torto(curva([(x+d*.92*R,y+.02),(x+d*(1.20+.12*math.cos(a)),y+(-.10+.26*math.sin(a))),(x+d*(1.34+.26*math.cos(a)),y+(-.34+.56*math.sin(a)))],7),.010),CAB,.095,.88,2)
        traco(el(x+d*1.06,y+.02,.05,.06,10),'#F0B21F',.10,.95,2,.003)
    pinta(el(x,y,R*.95,R*.92,40),FUNDO,-.5,.075,.13,.74);traco(torto(el(x,y,R,R*.97,54),.012),PELE,.085,.86,2)
    for d in(-1,1):pinta(el(x+d*.36,y+.12,.105,.135,16),'#2A1B14',.3,.045,.09,.97);traco(el(x+d*.36+.035,y+.17,.018,.018,8),'#FFFDF4',.05,.98,1,.002);pinta(el(x+d*.66,y-.20,.16,.13,16),'#F0826E',.3,.06,.09,.66)
    traco([(x+.05*math.cos(k),y-.10+.04*math.sin(k))for k in[math.pi+i/8*math.pi for i in range(9)]],PELE,.05,.9,1,.003)
    B=[(x-.50,y-.26),(x+.50,y-.26)]+[(x+.50*math.cos(t),y-.30-.52*math.sin(t))for t in[i/16*math.pi for i in range(1,16)]];pinta(B,'#8E2A22',.2,.05,.11,.95);traco(torto(poli(B,4),.006),'#D8432F',.075,.92,2)
    dn=lambda u,v,a=.115,b=.10:(pinta(ret(u,v,a,b),'#FFFFFF',.2,.04,.10,.99),pinta(ret(u,v,a,b),'#FFFFFF',1.4,.04,.10,.99),pinta(ret(u,v,a*.9,b*.9),'#FFFFFF',.8,.04,.10,.99),traco(torto(poli(ret(u,v,a,b),5),.004),'#8E9FAE',.036,.85,2))
    for u in(-.28,.28):dn(x+u,y-.365)
    for u in(-.245,0,.245):dn(x+u,y-.62,.105,.090)
    G_=[(x+1.08*math.cos(t),y+.46+1.02*math.sin(t))for t in[i/26*math.pi for i in range(27)]];pinta(G_,'#E0543E',.9,.065,.13,.88);traco(torto(G_,.01),'#A93427',.085,.88,2)
    traco(torto(reta((x-1.12,y+.48),(x+1.12,y+.48),18),.010),'#B99B66',.36,.86,2);traco(torto(reta((x-1.10,y+.48),(x+1.10,y+.48),18),.008),'#F6E9C8',.28,.97,2)
    for i in range(13):u=x-1.02+i*.17;traco(reta((u,y+.36),(u,y+.60),4),'#D9C08E',.03,.85,1,.003)
    traco([(x-.92+i*.23,y+.90+(.09 if i%2 else-.09))for i in range(9)],'#F6E9C8',.075,.95,2,.006);c=el(x,y+1.62,.27,.24,24);pinta(c,'#FFF9EA',.6,.055,.13,.97);traco(torto(c,.014),'#C9B184',.06,.88,2)
    traco(torto(reta((x-.62,y-1.14),(x+.62,y-1.14),14),.008),'#C98A12',.32,.88,2);traco(torto(reta((x-.60,y-1.14),(x+.60,y-1.14),14),.006),'#F2B938',.23,.95,2)
    gato_no_pote(1.62,-.98,.98);secas([(.62,-1.56),(2.28,-1.60),(1.02,-1.66)])
def pedido_4_quatro():# os quadrados na calcada, um, dois lado a lado, um; e o gato no lugar quentinho
    frio();pinta(ret(0,-.98,2.42,.80),'#D3C9B8',.06,.085,.13,.55);traco(torto(reta((-2.42,-.16),(2.42,-.16),40),.012),'#8E8371',.09,.84,2);arvore(-2.02,-.14,.92)
    a=.335
    for i,(x,y)in enumerate(((-1.36,-.98),(-.68,-.63),(-.68,-1.33),(.0,-.98))):quadrado(x,y,a,i+1)
    ela_frio(-1.12,.62,.70,((-1.66,.58),(-.56,.66)),[(-1.26,.36),(-1.58,.26),(-1.86,.32)])
    for d in(-1,1):traco([(-1.36+d*.30,-.44),(-1.36+d*.38,-.54)],'#6F86A8',.04,.85,1)
    forma([(.72,-.24),(2.22,-.24),(2.22,-.12),(.72,-.12)],'#7B4A2A','#C98F55',.07,.1,.85,.05)
    for x in(.92,2.02):traco(reta((x,-.26),(x,-.80),5),'#7B4A2A',.10,.9,2)
    gato_no_pote(1.47,.42,1.06);secas([(1.30,-1.10),(1.86,-1.36),(.70,-1.52),(-2.10,-1.40)]);nuvem(.50,1.40,.7)
def pedido_4_colunas():# duas rodas de kiwi e o cestinho de milho bem no meio
    frio();chao(-1.42);arvore(-2.10,-1.40,.86);r=.50;x,y=-.42,-.90;bicicleta(x,y,r)
    s=.78;px,py=x-.36,y+1.52;ela_frio(px,py,s,((px-.02,py-.70),(x+.52,y+1.22)),[(px-.14,py-.30),(px-.56,py-.20),(px-.98,py-.34)])
    traco(reta((px+.12,py-1.0*s),(x-.02,y-.02),6),'#3F5F8E',.12,.93,2);traco(reta((x-.04,y-.05),(x+.12,y-.05),4),'#7B4A2A',.12,.93,2)
    for k in range(3):traco(reta((x-1.62-.10*k,y+.30-k*.26),(x-1.98-.12*k,y+.30-k*.26),5),'#A9C4DA',.05,.85,1)
    gato_no_pote(1.62,-.46,1.0);forma([(.98,-1.02),(2.28,-1.02),(2.28,-.88),(.98,-.88)],'#7B4A2A','#C98F55',.07,.1,.85,.05);[traco(reta((u,-1.04),(u,-1.42),4),'#7B4A2A',.10,.9,2)for u in(1.12,2.14)]
    nuvem(1.45,1.35,.8);secas([(-1.60,-1.52),(.62,-1.58),(1.60,-1.60)])
    for u in(2.02,2.22):traco(el(u,-1.62,.075,.07,14),'#6B7C8C',.05,.9,2) # as rodinhas ficaram para tras
def dentinho(x,y,s=1.):
    c=curva([(x-.10*s,y+.09*s),(x,y+.06*s),(x+.10*s,y+.09*s),(x+.12*s,y-.02*s),(x+.07*s,y-.14*s),(x+.02*s,y-.05*s),(x-.02*s,y-.05*s),(x-.07*s,y-.14*s),(x-.12*s,y-.02*s),(x-.10*s,y+.09*s)],5);pinta(c,'#FFFFFF',.4,.035,.09,.99);traco(c,'#7E93A6',.035,.9,2,.003)
    for i in range(7):a=i*TAU/7+.3;traco(reta((x+.20*s*math.cos(a),y+.20*s*math.sin(a)),(x+.29*s*math.cos(a),y+.29*s*math.sin(a)),3),'#F0A21F',.04,.92,1,.002)
def volta_4_tres():# a Bia procura no chao com a lupa; o dente estava na mao dela
    frio();grama();arvore(-1.96,-.52,.78);ela_frio(.42,.10,1.0,((-.12,-.40),(1.08,.34)));dentinho(1.12,.62,1.15)
    bia_frio(-1.02,-.20,.80,((-1.46,-.52),(-.66,-.86)));traco(torto(el(-.52,-1.10,.17,.16,24),.005),'#6B7C8C',.07,.94,2);pinta(el(-.52,-1.10,.13,.12,16),'#DCEEF8',.4,.045,.09,.8);traco(reta((-.63,-.98),(-.69,-.86),3),'#7B4A2A',.09,.94,2)
    for u,v in((1.62,1.10),(1.86,.90)):estrela(u,v,.10,larg=.035)
    secas([(-.10,-1.30),(1.62,-1.36),(1.30,-1.20)]);gato(1.86,-1.12,.62);sono(1.96,-.74,.8);lancheira()
def volta_4_quatro():# chegou no ultimo quadrado; a ponta do cachecol ficou na linha
    frio();pinta(ret(.25,-1.02,2.15,.72),'#D3C9B8',.06,.085,.13,.50);a=.31
    for i,(x,y)in enumerate(((-1.12,-1.02),(-.48,-.70),(-.48,-1.34),(.16,-1.02))):quadrado(x,y,a,i+1)
    ela_frio(.20,.20,.80,((-.38,.58),(.80,.58)),[(.08,-.10),(-.34,-.22),(-.80,-.62),(-.80,-1.02),(-.82,-1.20)])
    bia_frio(1.66,.02,.82,((1.28,.02),(2.02,.02)));traco(el(1.20,.18,.02,.02,8),'#F0A21F',.05,.9,1)
    for u,v,b in((-.30,.86,.9),(.86,.90,.9),(1.62,.92,.8)):estrela(u,v,.10*b,larg=.035)
    traco(el(-.81,-1.22,.13,.10,20),'#D8432F',.045,.9,2);arvore(-2.02,-.26,.72);secas([(1.16,-1.36),(2.10,-1.44),(.80,-.62)]);lancheira()
def volta_4_colunas():# o portao aberto, a bicicleta deitada, e ela sentada de bracos para cima
    frio();chao(-1.42);x=1.70
    for u in(x-.66,x+.62):forma(ret(u,-.60,.11,.86),'#8E5A3A','#D69A6C',.07,.2,.82,.06);forma(ret(u,.32,.16,.07),'#8E5A3A','#F3C9A2',.06,.1,.85,.05)
    for k in range(5):u=x-.44+k*.21;traco(reta((u,-1.38),(u,.10+.14*math.sin(k/4*math.pi)),7),'#2F6C86',.06,.92,2,.004)
    for v in(-1.10,-.22):traco(reta((x-.52,v),(x+.50,v),7),'#2F6C86',.06,.92,2,.004)
    traco(torto([(-2.3+i*.12,-1.56+.035*math.sin(i*.9))for i in range(22)],.004),'#8B95A5',.045,.8,1);bicicleta(-.44,-1.02,.33,True,.16)
    s=.82;px,py=.48,.02;ela_frio(px,py,s,((px-.52,py+.32),(px+.50,py+.34)),[(px+.12,py-.32),(px+.18,py-.60),(px+.10,py-.80)])
    traco(reta((px+.10,py-1.28*s),(px+.13,py-1.28*s),2),'#F6E9C8',.12,.98,2,.002);traco(reta((px+.09,py-1.28*s),(px+.15,py-1.28*s),3),'#D8432F',.030,.95,1,.001)
    for u,v in((-.18,.98),(.50,1.18),(1.16,.96)):estrela(u,v,.11,larg=.04)
    nuvem(-1.62,1.18,.8);coracao(-.72,.62,.15);secas([(-1.30,-1.62),(.96,-1.62)]);lancheira()
def nuvenzona(x,y,G_):# contorno de varias bolas juntas, visto do meio
    o=[]
    for i in range(121):
        a=i*TAU/120;dx,dy=math.cos(a),math.sin(a);m=.05
        for u,v,r in G_:
            b=u*dx+v*dy;d=b*b-(u*u+v*v-r*r)
            if d>0:m=max(m,b+math.sqrt(d))
        o.append((x+m*dx,y+m*dy))
    return o
def tudo_4():# a nuvem quente sai da lancheira aberta, e o gato ja achou o lugar dele
    frio();grama(-1.44)
    c=nuvenzona(.04,.30,((-.56,-.10,.36),(-.34,.24,.38),(.12,.36,.40),(.50,.12,.38),(.62,-.18,.30),(.02,-.12,.50),(-.30,-.24,.30),(.32,-.24,.30)));pinta(c,'#FBC99A',.45,.075,.14,.80);pinta([(.04+(u-.04)*.74,.30+(v-.30)*.70)for u,v in c],'#F9A66C',-.4,.085,.13,.55);traco(torto(c,.008),'#E2793A',.095,.88,2);vapor(-.86,.58,.40,1,'#E9A878');vapor(1.06,.46,.40,1,'#E9A878')
    V='#23786E';forma([(-.62,-1.18),(.66,-1.18),(.66,-.72),(-.62,-.72)],V,'#5DBBAA',.085,.1,.85);forma([(-.62,-.70),(.66,-.70),(.80,-.42),(-.76,-.42)],V,'#A5DDD2',.07,.1,.8);[traco(reta((u,-.80),(u,-.66),3),'#E2503A',.10,.95,2,.003)for u in(-.30,.34)]
    gato(.14,.98,.92);sono(.62,1.30,.8);coracao(.04,.26,.24)
    mae(-1.62,.10,1.04,((-2.20,-.12),(-.84,-.52)));m_=-1.62;cachecol(m_,.10,1.04,None,('#A93427','#E0543E'));ela_frio(1.64,-.22,.86,((1.00,-.62),(2.16,-.04)))
    for u,v in((-1.02,1.46),(1.32,1.40),(2.12,1.10)):estrela(u,v,.15,giro=random.uniform(-.2,.2),larg=.045)
    flor(2.26,-1.42,'#E0527A')
# ---------------------------------------------------------------- dia de passeio, oito anos: o que esta longe fica pequeno e la em cima, e o caminho afina ate sumir
ROXO=('#3E1B4A','#7B3A86');PERA=('#7E9A2C','#C9D65A');BONE=('#23566C','#3B86A6')
def amora(x,y,r,cara=False,folha=True):# gominhos redondos, um encostado no outro
    pinta(el(x,y,r*.92,r*.92,28),ROXO[1],.6,.05,.12,.92)
    for n,q in((1,0),(6,.42),(11,.80)):
        for i in range(n):a=i*TAU/n+q;traco(torto(el(x+q*r*math.cos(a),y+q*r*math.sin(a),r*.20,r*.20,12),.004),ROXO[0],.042*max(1,r/.36),.88,1);traco([(x+(q*math.cos(a)-.05)*r,y+(q*math.sin(a)+.07)*r),(x+(q*math.cos(a)-.03)*r,y+(q*math.sin(a)+.08)*r)],'#C58BCB',.035,.85,1,.001)
    if folha:
        for a in(.9,1.57,2.24):traco(reta((x,y+r*.92),(x+r*.42*math.cos(a),y+r*(.92+.42*math.sin(a))),4),'#4F9440',.075,.92,2,.004)
    if cara:carinha_clara(x,y,r)
def carinha_clara(x,y,r):# olhos e sorriso por cima de fruta escura
    c=el(x,y-.02*r,r*.60,r*.46,24);pinta(c,'#C58BCB',.4,.045,.10,.92)
    for d in(-1,1):traco(el(x+d*.24*r,y+.10*r,.018,.026,8),'#2A1B14',.055,.97,2,.002);pinta(el(x+d*.42*r,y-.12*r,.045,.035,10),'#F0826E',.3,.04,.05,.8)
    traco([(x+.22*r*math.cos(k),y-.08*r+.18*r*math.sin(k))for k in[math.pi*1.08+i/10*math.pi*.84 for i in range(11)]],'#2A1B14',.042,.95,2,.002)
def flocos(P,n,solta=random):# aveia e sementinha
    xs=[p[0]for p in P];ys=[p[1]for p in P];x0,x1,y0,y1=min(xs)+.06,max(xs)-.06,min(ys)+.05,max(ys)-.05
    for i in range(n):
        u,v,a=random.uniform(x0,x1),random.uniform(y0,y1),random.random()*3
        traco([(u-.030*math.cos(a),v-.030*math.sin(a)),(u+.030*math.cos(a),v+.030*math.sin(a))],'#F8E9C0'if i%4 else'#6B4425',.062 if i%4 else .036,.95,1,.002)
def bojudo(x,y,a,b,k):return[(x-a+.03,y-b),(x+a-.03,y-b),(x+a+k,y-b*.4),(x+a+k,y+b*.4),(x+a-.03,y+b),(x-a+.03,y+b),(x-a-k,y+b*.4),(x-a-k,y-b*.4)]
def barrinha(x,y,a,b,n=0,k=0):P=bojudo(x,y,a,b,k)if k else ret(x,y,a,b);pinta(P,'#D9A24E',.3,.055,.13,.90);flocos(P,n or int(a*b*170));traco(torto(poli(P),.008),'#A06A28',.075,.90,2)
def palito(x,y,a,b,k=0):# cenoura: lisa, com o miolo mais claro
    P=bojudo(x,y,a,b,k)if k else ret(x,y,a,b);pinta(P,'#F0862A',.2 if a>b else 1.4,.05,.12,.92);e=a>b
    for k in(-.25,.25):traco(torto(reta((x-a*.86,y+k*b),(x+a*.86,y+k*b),9)if e else reta((x+k*a,y-b*.86),(x+k*a,y+b*.86),9),.006),'#FBB866',.045,.85,1)
    traco(torto(poli(P),.008),'#CC5C14',.075,.90,2)
def pera(x,y,s,cara=True):# y = meio da barriga
    c=curva([(x,y+.62*s),(x+.14*s,y+.54*s),(x+.17*s,y+.32*s),(x+.33*s,y+.05*s),(x+.31*s,y-.22*s),(x,y-.36*s),(x-.31*s,y-.22*s),(x-.33*s,y+.05*s),(x-.17*s,y+.32*s),(x-.14*s,y+.54*s),(x,y+.62*s)],6)
    pinta(c,PERA[1],.5,.055,.13,.94);pinta(el(x+.14*s,y-.02*s,.12*s,.16*s,14),'#F2B65C',.4,.05,.10,.55);traco(torto(c,.006),PERA[0],.075,.90,2);traco(reta((x,y+.62*s),(x+.05*s,y+.80*s),4),'#6B4425',.065,.94,2,.003)
    c=el(x+.17*s,y+.76*s,.12*s,.055*s,14);pinta(c,'#6FAE4A',.3,.04,.08,.9);traco(c,'#4F9440',.04,.9,1,.003)
    if cara:
        for d in(-1,1):traco([(x+d*.13*s+.055*s*math.cos(k),y+.06*s+.045*s*math.sin(k))for k in[i/8*math.pi for i in range(9)]],'#2A1B14',.042,.95,1,.002);pinta(el(x+d*.21*s,y-.07*s,.055*s,.042*s,10),'#F0826E',.3,.04,.055,.82)
        traco([(x+.09*s*math.cos(k),y-.05*s+.07*s*math.sin(k))for k in[math.pi*1.05+i/10*math.pi*.9 for i in range(11)]],'#D8432F',.046,.94,2,.002)
def abraco(x,y,s=1.,banco=True):# a pera apertada no meio, sem vao nenhum: a amora de um lado, a cenoura do outro, e os bracos das duas por cima
    if banco:forma(ret(x,y-.40*s,1.02*s,.07*s),'#7B4A2A','#C98F55',.06,.1,.88,.05);[traco(reta((x+d*.80*s,y-.46*s),(x+d*.80*s,y-.78*s),4),'#7B4A2A',.095,.92,2,.004)for d in(-1,1)]
    amora(x-.60*s,y+.02*s,.33*s,True);palito(x+.52*s,y+.12*s,.17*s,.44*s)
    for d in(-1,1):traco(el(x+.52*s+d*.065*s,y+.32*s,.014,.022,8),'#2A1B14',.045,.96,1,.002)
    traco([(x+.52*s+.07*s*math.cos(k),y+.21*s+.05*s*math.sin(k))for k in[math.pi+i/8*math.pi for i in range(9)]],'#2A1B14',.038,.95,1,.002)
    pera(x,y,s*.98)
    for a,b,m,c in((-.36,.10,-.16,ROXO[0]),(.40,.10,-.15,'#CC5C14')):P=torto(curva([(x+a*s,y+(b-.10)*s),(x+a*.62*s,y+m*s),(x+a*.05*s,y+(m-.03)*s)],7),.004);traco(P,c,.085*s,.94,2)
    traco(torto(reta((x-.10*s,y-.185*s),(x+.10*s,y-.185*s),3),.003),'#F0826E',.055*s,.9,1)
def abelha(x,y,s=1.,d=1,rastro=None):# d = para que lado voa; sem ferrao
    if rastro:
        for i,(u,v)in enumerate(curva(rastro,7)):
            if i%2==0:traco([(u,v),(u+.012,v+.004)],'#8A7A60',.034,.85,1,.001)
    for k in(-.04,.12):c=el(x-d*k*s,y+.19*s,.085*s,.14*s,16);pinta(c,'#DCEEF8',.4,.04,.08,.9);traco(c,'#7FA9C4',.034,.88,1,.003)
    c=el(x,y,.20*s,.135*s,22);pinta(c,'#F6C233',.4,.045,.10,.95)
    for k in(-.07,.05):traco(reta((x-d*k*s,y+.12*s),(x-d*k*s,y-.12*s),4),'#33261A',.055*s+.01,.94,2,.002)
    traco(torto(c,.004),'#8A5A12',.042,.9,2);traco(el(x+d*.135*s,y+.025*s,.010,.014,6),'#2A1B14',.034,.96,1,.001)
    for k in(.10,.17):traco(curva([(x+d*k*s,y+.11*s),(x+d*(k+.03)*s,y+.19*s),(x+d*(k+.07)*s,y+.21*s)],4),'#33261A',.026,.92,1,.002)
def colmeia(x,y,s=1.):# caixinha de madeira com telhado, em cima de um pe; y = o chao
    traco(reta((x,y),(x,y+.36*s),4),'#7B4A2A',.10*s,.92,2);forma(ret(x,y+.60*s,.30*s,.24*s),'#8E5A2E','#E0AE6C',.06*max(s,.8),.1,.88,.05);traco(reta((x-.29*s,y+.60*s),(x+.29*s,y+.60*s),5),'#8E5A2E',.035,.85,1)
    forma([(x-.40*s,y+.84*s),(x+.40*s,y+.84*s),(x,y+1.10*s)],'#A93427','#E0543E',.06*max(s,.8),.2,.9,.05);traco(el(x,y+.46*s,.035*s,.030*s,8),'#33261A',.05*s,.95,2,.002)
def morros(y=.10,cores=('#7DB05A','#A9CC7E')):# dois morros ao longe
    for a,b,h,c,m in((-2.45,.70,.62,*cores),(-.30,2.45,.48,*cores)):P=[(a+(b-a)*i/20,y+h*math.sin(i/20*math.pi)**.8)for i in range(21)];pinta(P,m,.35,.075,.13,.62);traco(torto(P,.010),c,.08,.82,2)
def campo(y=.10):# o pasto daqui ate os morros
    pinta(ret(0,(y-1.86)/2,2.44,(y+1.86)/2),'#CFE3A6',.08,.10,.14,.50)
def tufos(P,cor='#5A9E43'):
    for x,y in P:[traco(reta((x+d*.05,y),(x+d*.10,y+random.uniform(.12,.18)),3),cor,.045,.85,1,.003)for d in(-1,0,1)]
def bone(x,y,s,cores=BONE,aba='#E9A834',d=1):# enterrado ate as sobrancelhas; d = para onde aponta a aba
    y+=.085*s;P=[(x+.36*s*math.cos(t),y+.13*s+.31*s*math.sin(t))for t in[i/16*math.pi for i in range(17)]];forma(P,*cores,.075*max(s,.72),.9,.90,.05)
    traco(torto(curva([(x-d*.05*s,y+.44*s),(x+d*.03*s,y+.30*s),(x+d*.04*s,y+.13*s)],5),.003),cores[0],.034,.85,1)
    c=curva([(x-d*.10*s,y+.15*s),(x+d*.30*s,y+.17*s),(x+d*.62*s,y+.06*s),(x+d*.60*s,y+.0*s),(x+d*.30*s,y+.06*s),(x-d*.10*s,y+.07*s),(x-d*.10*s,y+.15*s)],5);pinta(c,aba,.2,.04,.09,.96);traco(torto(c,.003),'#B97A12',.045*max(s,.8),.9,2);traco(el(x,y+.45*s,.02*s,.016*s,8),aba,.055*s,.95,1,.002)
def cracha(x,y,s):# pendurado no pescoco; y = meio da cabeca
    for d in(-1,1):traco(reta((x+d*.13*s,y-.36*s),(x+.02*s,y-.60*s),5),'#D8452F',.045*max(s,.8),.94,1,.003)
    forma(ret(x+.02*s,y-.70*s,.095*s,.115*s),'#8A93A0','#FFFFFF',.034,.3,.97,.04);traco(el(x+.02*s,y-.665*s,.022*s,.022*s,8),'#B5714A',.045*s,.92,1,.002);traco(reta((x-.03*s,y-.765*s),(x+.07*s,y-.765*s),3),'#3E4C78',.024,.9,1,.001)
def passeio(x,y,s,d=1,cores=BONE):cracha(x,y,s);bone(x,y,s,cores,d=d)
def ela_p(x,y,s,maos=(None,None),d=1):ela(x,y,s,maos);passeio(x,y,s,d)
def bia_p(x,y,s,maos=(None,None),d=1):bia(x,y,s,maos);passeio(x,y,s,d,('#A93427','#E0543E'))
def estrada(y=-1.50,b=.27):# asfalto com a faixa no meio
    pinta(ret(0,y,2.44,b),'#A9AEB8',.05,.075,.14,.78)
    for d in(-1,1):traco(torto(reta((-2.44,y+d*b),(2.44,y+d*b),40),.008),'#7C828E',.07,.85,2)
    for i in range(8):x=-2.2+i*.63;traco(torto(reta((x,y),(x+.34,y),4),.003),'#FFFBEA',.075,.95,2)
def vento(P):# riscos que passam
    for x,y,k in P:traco(torto(curva([(x,y),(x+.26*k,y+.05),(x+.52*k,y),(x+.60*k,y+.08),(x+.52*k,y+.13),(x+.46*k,y+.08)],6),.004),'#9CC3DE',.045,.80,1)
def pedido_5_tres():# o onibus e uma barrinha, com duas amoras de roda; na janela do meio, a pera abracada
    campo(.02);morros(.0);sol(2.0,1.46,.24);nuvem(-1.75,1.48,.7);vento(((-.55,1.62,1.),(.70,1.34,.8)));colmeia(-2.02,.16,.44);colmeia(-1.62,.10,.36);estrada()
    x0,x1=-1.98,1.86;A_M,A_m='#D08A12','#F7C53A'
    P=[(x0,-.30),(x1,-.30),(x1,.42),(x1-.16,1.02),(x0+.10,1.02),(x0,.90)];pinta(P,A_m,.12,.06,.13,.95);traco(torto(poli(P),.008),A_M,.09,.9,2)
    traco(torto(reta((x0+.05,1.10),(x1-.22,1.10),18),.006),'#C8452F',.12,.9,2)
    for a,b in((-1.80,-1.04),(-.90,.86),(1.02,1.68)):pinta(ret((a+b)/2,.36,(b-a)/2,.50),'#DDF0F8',.4,.05,.13,.97)
    s=.80;x,y=-1.42,.28
    for f,u in((ela,-1.42),(bia,1.35)):# so da cintura para cima: o resto a barrinha tapa
        f(u,.34,.70,(None,None))
    bone(-1.42,.34,.70);bone(1.35,.34,.70,('#A93427','#E0543E'));abraco(-.02,.26,.86,False)
    for a,b in((-1.80,-1.04),(-.90,.86),(1.02,1.68)):traco(torto(poli(ret((a+b)/2,.36,(b-a)/2,.50)),.006),A_M,.075,.9,2)
    barrinha(-.06,-.62,1.96,.38);traco(el(1.80,-.52,.05,.06,10),'#FFF3B8',.09,.97,2,.002);traco(torto(reta((-2.10,-.96),(1.98,-.96),20),.005),'#6B7C8C',.07,.88,2)
    for u in(-1.22,1.10):amora(u,-1.12,.42,False,False);traco(el(u,-1.12,.06,.06,10),'#EADCEE',.07,.95,2,.002)
    for k in range(3):traco(reta((-2.16-.02*k,-.52-k*.17),(-2.42,-.52-k*.17),4),'#A9B7C6',.05,.85,1)
def pedido_5_quatro():# a professora e um palito em pe; atras dela, as amoras de duas em duas, de maos dadas
    campo(.28);morros(.26);sol(-2.02,1.48,.22);nuvem(.95,1.52,.6);vento(((-1.05,1.50,.9),))
    P=[(-2.44,-1.62),(-2.44,-.98),(-.6,-.44),(.92,.12),(1.30,.30),(1.44,.30),(1.40,.10),(1.12,-.50),(1.18,-1.20),(1.30,-1.86),(-2.44,-1.86)];pinta(P,'#EAD3A2',.12,.08,.14,.86)
    traco(torto(curva([(-2.44,-.98),(-.6,-.44),(.92,.12),(1.30,.30)],10),.008),'#C9A46A',.06,.85,2);traco(torto(curva([(1.44,.30),(1.40,.10),(1.12,-.50),(1.18,-1.20),(1.32,-1.86)],10),.008),'#C9A46A',.06,.85,2)
    c=ret(1.72,.52,.34,.17);pinta(c,'#F7C53A',.2,.05,.11,.95);traco(torto(poli(c),.005),'#D08A12',.05,.9,2);[pinta(ret(u,.58,.055,.06),'#DDF0F8',.2,.04,.07,.95)for u in(1.50,1.67,1.84)];[traco(el(u,.33,.05,.05,10),'#33261A',.05,.92,2,.002)for u in(1.52,1.92)]
    colmeia(-2.02,-.62,.74);abelha(-1.62,.42,.62,-1,[(-1.50,.46),(-1.20,.62),(-1.05,.44),(-1.22,.34)])
    x,y=-1.14,-.28;palito(x,y,.21,.96)
    traco(torto(reta((x-.10,y-.96),(x-.12,y-1.18),3),.003),'#CC5C14',.075,.92,2);traco(torto(reta((x+.10,y-.96),(x+.12,y-1.18),3),.003),'#CC5C14',.075,.92,2)
    for d in(-1,1):traco(torto(el(x+d*.085,y+.60,.075,.07,14),.003),'#3A3A44',.036,.95,2);traco(el(x+d*.085,y+.60,.012,.016,8),'#2A1B14',.042,.97,1,.001);pinta(el(x+d*.13,y+.46,.045,.035,10),'#F0826E',.3,.04,.055,.85);traco(reta((x+d*.06,y+.96),(x+d*.16,y+1.16),4),'#4F9440',.075,.92,2,.004)
    traco(reta((x,y+.96),(x,y+1.22),4),'#4F9440',.08,.92,2,.004);traco([(x+.09*math.cos(k),y+.44+.07*math.sin(k))for k in[math.pi*1.05+i/10*math.pi*.9 for i in range(11)]],'#A93427',.046,.94,2,.002)
    traco(torto(curva([(x-.20,y+.10),(x-.42,y+.22),(x-.60,y+.52)],6),.004),'#CC5C14',.075,.92,2);traco(reta((x-.60,y+.44),(x-.62,y+.98),5),'#7B4A2A',.055,.92,2);forma([(x-.62,y+.98),(x-.96,y+.86),(x-.62,y+.72)],'#A93427','#E0543E',.05,.2,.92,.045)
    for i,u in enumerate((-.43,.50)):
        for v in(.18,-.80):
            for d in(-1,1):traco(torto(reta((u+d*.13,v-.34),(u+d*.14,v-.52),3),.003),ROXO[0],.065,.92,2)
        amora(u,.18,.40,True);amora(u,-.80,.40,True)
        traco(torto(curva([(u-.33,.02),(u-.45,-.30),(u-.33,-.62)],6),.004),ROXO[0],.085,.94,2);traco(el(u-.445,-.30,.03,.03,8),'#C58BCB',.06,.95,1,.002)
    abraco(1.76,-.92,.70);tufos(((-2.2,-.30),(1.95,.02),(2.2,-.36),(-1.72,-.88)));flor(2.24,-1.72,'#E0527A')
def pedido_5_colunas():# vista de cima, subindo: quatro listras do mesmo tamanho, cenoura, barrinha, cenoura, barrinha
    campo(-.86);sol(2.02,1.46,.24);nuvem(-2.0,1.50,.6);vento(((.62,1.54,.9),))
    x,y=-.86,.10;a=.70
    for d in(-1,1):
        for u,v,p,q,r in((.98,.50,.62,.30,.42),(.90,-.02,.46,.20,-.20)):
            c=[(x+d*(u+p*math.cos(t)*math.cos(r)-q*math.sin(t)*math.sin(r)),y+v+p*math.cos(t)*math.sin(r)+q*math.sin(t)*math.cos(r))for t in[i/36*TAU for i in range(38)]];pinta(c,'#DCEEF8',.5,.06,.13,.95);traco(torto(c,.008),'#6FA0C0',.065,.9,2)
        for k in range(3):o=y+.20-k*.42;traco(torto(curva([(x+d*a,o),(x+d*(a+.16),o-.08),(x+d*(a+.20),o-.24)],5),.004),'#33261A',.06,.92,2)
    t=y-1.13;c=[(x-a*.72,t+.20),(x+a*.72,t+.20),(x+a*.42,t-.10),(x,t-.24),(x-a*.42,t-.10)];pinta(c,'#6B4425',.2,.05,.12,.92);traco(torto(poli(c),.006),'#33261A',.07,.9,2)
    v=y+.70
    for i,h in enumerate((.135,.27,.135,.27)):
        v-=h;(palito if i%2==0 else barrinha)(x,v,a,h,k=.07);v-=h
    c=el(x,y+1.08,.46,.40,32);pinta(c,'#F6C233',.4,.055,.13,.95);traco(torto(c,.008),'#33261A',.075,.9,2)
    for d in(-1,1):
        traco(el(x+d*.17,y+1.12,.035,.05,10),'#2A1B14',.085,.97,2,.002);traco(el(x+d*.17+.015,y+1.145,.008,.008,6),'#FFFDF4',.030,.98,1,.001);pinta(el(x+d*.31,y+.98,.07,.055,12),'#F0826E',.3,.045,.07,.85)
        traco(torto(curva([(x+d*.14,y+1.46),(x+d*.22,y+1.62),(x+d*.40,y+1.66)],6),.004),'#33261A',.05,.92,2);traco(el(x+d*.41,y+1.66,.025,.025,8),'#33261A',.075,.95,1,.002)
    traco([(x+.15*math.cos(k),y+1.0+.10*math.sin(k))for k in[math.pi*1.05+i/12*math.pi*.9 for i in range(13)]],'#A93427',.06,.94,2,.003)
    abraco(1.52,-.62,.92);flor(.42,-1.52,'#8E63C0');flor(.74,-1.62,'#E0527A');flor(-2.10,-1.58,'#E0527A');flor(-1.72,-1.68,'#F3B22F');abelha(1.30,.70,.62,1,[(.30,.40),(.62,.70),(.92,.56),(1.10,.66)]);tufos(((-.1,-1.58),(2.24,-1.50),(1.16,-1.62)))
def nota(x,y,s=1.,cor='#3E4C78'):# de musica
    pinta(el(x,y,.055*s,.042*s,12),cor,.3,.035,.06,.96);traco(reta((x+.05*s,y),(x+.06*s,y+.26*s),4),cor,.040,.94,2,.002);traco(torto(curva([(x+.06*s,y+.26*s),(x+.13*s,y+.20*s),(x+.15*s,y+.12*s)],5),.002),cor,.040,.94,2)
def tapa_boca(x,y,s):# a pele por cima do sorriso, para desenhar outra boca
    for g in(.3,1.5):pinta(el(x,y-.12*s,.18*s,.10*s,18),COURO[1],g,.035,.08,.96)
def canta(x,y,s):# aberta, cantando
    tapa_boca(x,y,s);c=[(x+.115*s*math.cos(t),y-.085*s+(.155 if math.sin(t)<0 else .012)*s*math.sin(t))for t in[i/28*TAU for i in range(30)]];pinta(c,'#7A1F1A',.4,.03,.06,.97);pinta(el(x,y-.195*s,.055*s,.028*s,10),'#F0826E',.2,.03,.05,.95);traco(c,'#C23A2A',.032*max(s,.8),.93,2,.003)
def boquinha(x,y,s):# em forma de o
    tapa_boca(x,y,s);c=el(x,y-.15*s,.045*s,.055*s,14);pinta(c,'#7A1F1A',.4,.03,.055,.97);traco(c,'#C23A2A',.028*max(s,.8),.93,2,.003)
def dorme(x,y,s):# olhos fechados
    for d in(-1,1):pinta(el(x+d*.125*s,y+.05*s,.075*s,.075*s,14),COURO[1],.3,.035,.07,.97);traco([(x+d*.125*s+.065*s*math.cos(k),y+.055*s+.045*s*math.sin(k))for k in[math.pi+i/8*math.pi for i in range(9)]],'#2A1B14',.045,.95,2,.002)
def volta_5_tres():# a volta, com o sol se pondo: ela canta, e a Bia dormiu no ombro dela
    global COURO
    for i,c in enumerate(('#F7C9A0','#F9B98C','#F6A48C','#EFA0A8')):
        for k in range(2):traco(torto(reta((-2.44,1.80-i*.26-k*.13),(2.44,1.80-i*.26-k*.13),30),.012),c,.15,.62,1)
    pinta(el(-1.70,1.12,.26,.25,22),'#F2852F',.4,.055,.12,.9)
    x0,x1=-1.42,2.30;A_M,A_m='#D08A12','#F7C53A';P=[(x0,-1.16),(x1,-1.16),(x1,1.18),(x0+.24,1.18),(x0,.72)];pinta(P,A_m,.12,.065,.13,.95);traco(torto(poli(P),.008),A_M,.09,.9,2);traco(torto(reta((x0+.20,1.27),(x1-.05,1.27),18),.006),'#C8452F',.13,.9,2)
    J=ret(.12,.30,1.12,.66);pinta(J,'#FBE9BE',.3,.055,.13,.97);K=ret(1.80,.30,.36,.66);pinta(K,'#FBE9BE',.3,.055,.13,.97)
    s=1.16;ela(-.34,.24,s);cracha(-.34,.24,s);bone(-.34,.24,s,d=-1);canta(-.34,.24,s)
    COURO=['#6E4128','#A5714C'];bia(.56,.02,1.02);COURO=['#6E4128','#A5714C'];dorme(.56,.02,1.02);COURO=[PELE,FUNDO];cracha(.56,.02,1.02);sono(.86,.50,1.05)
    menino(1.80,.14,.86);canta(1.80,.14,.86)
    for g in(1.4,.12):pinta(ret(.44,-.79,1.84,.37),A_m,g,.05,.13,.98)
    pinta(ret(.44,-1.48,1.9,.30),'#FBF4E3',.1,.05,.14,.99);estrada(-1.52,.26);traco(torto(reta((x0,-1.16),(x1,-1.16),20),.005),A_M,.09,.9,2);traco(torto(reta((x0+.04,-.42),(x1-.04,-.42),20),.005),A_M,.08,.9,2);traco(torto(reta((x0+.04,-.80),(x1-.04,-.80),20),.005),'#C8452F',.10,.9,2)
    for Q in(J,K):traco(torto(poli(Q),.006),A_M,.08,.9,2)
    traco(el(x0+.08,-.62,.05,.07,10),'#FFF3B8',.10,.97,2,.002)
    for u in(-.72,1.62):c=el(u,-1.24,.32,.32,28);pinta(c,'#4A4A54',.4,.05,.12,.94);traco(torto(c,.006),'#2A2A30',.07,.92,2);pinta(el(u,-1.24,.13,.13,14),'#D9DEE4',.3,.04,.09,.95)
    for u,v,k in((-1.20,1.52,1.1),(-.62,1.62,1.),(.10,1.55,1.2),(1.44,1.60,1.)):nota(u,v,k)
    estrela(2.16,1.62,.10,larg=.035);lancheira()
def espirra(x,y,s,d):# olhos apertados, boca aberta, e o espirro indo para o lado d
    pinta(el(x,y-.02*s,.26*s,.21*s,22),COURO[1],.3,.045,.10,.97)
    for e in(-1,1):traco([(x+e*.19*s,y+.10*s),(x+e*.09*s,y+.05*s),(x+e*.19*s,y+.0*s)],'#2A1B14',.048,.95,2,.002);pinta(el(x+e*.20*s,y-.10*s,.055*s,.045*s,12),'#F0826E',.3,.045,.06,.75)
    boquinha(x+d*.02*s,y,s)
    for k in range(5):a=-.10+(k-2)*.24;traco(reta((x+d*(.50+.05*(k%2))*s*math.cos(a),y+(-.12+.50*math.sin(a))*s),(x+d*(.74+.10*(k%2))*s*math.cos(a),y+(-.12+.78*math.sin(a))*s),4),'#6FA9D8',.05,.9,1,.003)
    for k in range(6):traco(el(x+d*(.86+.14*(k%3))*s,y+(-.34+.13*k)*s,.012,.012,6),'#6FA9D8',.045,.9,1,.001)
def volta_5_quatro():# o passeio inteiro de maos dadas, menos um segundo
    campo(.02);morros(.0);sol(2.06,1.48,.22);nuvem(-1.90,1.50,.6)
    for u,v,s in((-1.50,-.06,.50),(-1.02,.04,.42),(-.62,.10,.36)):colmeia(u,v,s)
    abelha(-1.80,.86,.5,-1);abelha(-.30,.98,.45,1);grama(-1.44)
    ela_p(-.02,.06,1.0,((-.44,-.10),(.44,-.42)),-1);espirra(-.02,.06,1.0,-1);bone(-.02,.06,1.0,d=-1)
    bia_p(1.36,-.02,.96,((.84,-.44),(1.90,-.60)),1)
    for a in(.6,1.57,2.5):traco(reta((.64+.12*math.cos(a),-.34+.12*math.sin(a)),(.64+.24*math.cos(a),-.34+.24*math.sin(a)),3),'#F0A21F',.045,.92,1,.002)
    for u,c in((-1.30,'#E0527A'),(-1.02,'#8E63C0'),(2.16,'#E0527A'),(1.92,'#F3B22F')):flor(u,-1.42,c)
    lancheira()
def volta_5_colunas():# virou estatua: num pedestal, com a abelha no dedo e um passarinho no bone
    global COURO
    campo(-.10);morros(-.12);sol(-2.04,1.48,.22);nuvem(1.80,1.50,.6);colmeia(-1.28,-.16,.48);colmeia(-.86,-.10,.40);grama(-1.46)
    x,y=.22,.42;s=.86
    forma([(x-.42,-1.44),(x+.42,-1.44),(x+.36,-1.06),(x-.36,-1.06)],'#7C828E','#C3C8D0',.07,.2,.9,.055);forma(ret(x,-.98,.48,.08),'#7C828E','#D9DDE3',.065,.1,.9,.05);[traco(reta((x-.20+k*.2,-1.34),(x-.16+k*.2,-1.22),3),'#9AA1AC',.035,.85,1,.002)for k in range(3)]
    ela_p(x,y,s,((x-.46,y-.70),(x+.80,y+.02)),1);traco(reta((x+.80,y+.02),(x+.86,y+.12),3),PELE,.06,.92,2,.002);abelha(x+.92,y+.24,.72,-1)
    c=el(x-.06,y+.62,.13,.10,16);pinta(c,'#8DBBE6',.4,.04,.09,.95);traco(torto(c,.004),'#3F7FC0',.045,.9,2);c=el(x-.18,y+.72,.075,.07,12);pinta(c,'#8DBBE6',.4,.035,.07,.95);traco(c,'#3F7FC0',.04,.9,1,.003);traco(el(x-.20,y+.735,.008,.010,6),'#2A1B14',.030,.96,1,.001);traco([(x-.25,y+.71),(x-.32,y+.70)],'#F0A21F',.05,.95,1,.001);traco(reta((x+.06,y+.62),(x+.20,y+.68),3),'#3F7FC0',.055,.92,1,.002)
    bia_p(1.78,-.16,.80,((1.62,-.30),(1.94,-.30)),-1);COURO=['#6E4128','#A5714C'];boquinha(1.78,-.16,.80);COURO=[PELE,FUNDO]
    for u,v in((-.52,.92),(-.60,.60),(1.36,1.10)):estrela(u,v,.075,larg=.03)
    for u,c in((-1.36,'#E0527A'),(1.08,'#8E63C0'),(2.24,'#F3B22F')):flor(u,-1.44,c)
    lancheira()
def moca(x,y,s):# a moca das abelhas: chapeu de tela e roupa branca
    corpo(x,y,s,'#9AA1AC','#FBFBF6',.44);braco(x,y,s,-1,(x-.42*s,y-.62*s));braco(x,y,s,1,(x+.46*s,y-.30*s));rosto(x,y,s);c=el(x,y-.04*s,.40*s,.42*s,26);traco(torto(c,.004),'#8A93A0',.04,.75,1)
    for k in(-.2,0,.2):traco(reta((x+k*s,y+.26*s),(x+k*1.1*s,y-.40*s),5),'#B7BEC8',.022,.6,1,.002)
    traco(torto(reta((x-.52*s,y+.24*s),(x+.52*s,y+.24*s),9),.004),'#C98F45',.12*s,.92,2);forma([(x-.26*s,y+.28*s),(x+.26*s,y+.28*s),(x+.20*s,y+.52*s),(x-.20*s,y+.52*s)],'#C98F45','#EBCB8C',.05,.2,.9,.045)
def vidro(x,y,s=1.,cheio=True):# de mel, com a tampa amarela; y = o fundo
    P=[(x-.20*s,y),(x+.20*s,y),(x+.23*s,y+.10*s),(x+.23*s,y+.34*s),(x+.16*s,y+.42*s),(x-.16*s,y+.42*s),(x-.23*s,y+.34*s),(x-.23*s,y+.10*s)];pinta(P,'#F0981F',.4,.045,.11,.95);traco(torto(poli(P,4),.004),'#B96A0C',.055,.9,2);traco(reta((x-.12*s,y+.12*s),(x-.12*s,y+.30*s),3),'#FCD98A',.05,.92,1,.002);forma(ret(x,y+.48*s,.21*s,.06*s),'#B98A12','#F6D046',.05,.1,.95,.04)
def tudo_5():# a mae de asas e listras, entregando a lancheira; ao longe, a moca e as caixinhas
    campo(.0);morros(-.02);sol(2.04,1.48,.22);x,y,s=-.98,.22,1.14
    colmeia(1.74,.0,.50);colmeia(2.20,-.06,.42);moca(1.22,.62,.40);abelha(1.96,.92,.42,1);abelha(1.52,1.14,.36,-1);grama(-1.50)
    for d in(-1,1):
        for u,v,p,q,r in((.74,-.10,.56,.30,.50),(.70,-.56,.42,.22,-.12)):
            c=[(x+d*(u+p*math.cos(t)*math.cos(r)-q*math.sin(t)*math.sin(r)),y+v+p*math.cos(t)*math.sin(r)+q*math.sin(t)*math.cos(r))for t in[i/36*TAU for i in range(38)]];pinta(c,'#DCEEF8',.5,.06,.13,.95);traco(torto(c,.008),'#6FA0C0',.06,.9,2)
    cabelao(x,y,s);corpo(x,y,s,'#8A5A12','#F6C233',.56);L_=lambda k:.24+(k-.62)/.54*.32
    for k in(.72,.90,1.08):w=L_(k)*s-.04;traco(torto(reta((x-w,y-k*s),(x+w,y-k*s),9),.004),'#33261A',.095,.92,2)
    braco(x,y,s,-1,(x-.62,y-.86));braco(x,y,s,1,(.12,-.62));rosto(x,y,s,True);franja(x,y,s)
    for d in(-1,1):traco(el(x+d*.345*s,y-.13*s,.02*s,.02*s,8),'#F0B21F',.075*s,.97,2,.003);traco(torto(curva([(x+d*.10*s,y+.40*s),(x+d*.16*s,y+.60*s),(x+d*.32*s,y+.66*s)],6),.004),'#33261A',.05,.93,2);traco(el(x+d*.33*s,y+.66*s,.028,.028,8),'#33261A',.08,.95,1,.002)
    V='#23786E';forma(ret(.44,-.78,.36,.22),V,'#5DBBAA',.075,.1,.9);[traco(reta((u,-.90),(u,-1.0),3),'#E2503A',.09,.95,2,.003)for u in(.28,.60)];traco(torto(reta((.09,-.72),(.79,-.72),8),.004),V,.055,.9,2);vidro(.44,-.55,.86)
    ela_p(1.62,-.36,.86,((.86,-.66),(2.12,.0)),-1);coracao(.44,.42,.19)
    for u,c in((-2.22,'#E0527A'),(-1.86,'#8E63C0'),(.98,'#F3B22F'),(2.30,'#E0527A')):flor(u,-1.48,c)
# ---------------------------------------------------------------- dia da festa, nove anos: ela desenha a estampa dos panos, a noite em volta da luz, e quem falta
CF=['#D9432F','#F2B838','#3F86BE','#5A9E43','#E0729A','#F0863A']
LETRA={'L':[[(-.34,.5),(-.34,-.5),(.36,-.5)]],'O':[el(0,0,.40,.50,22)],'G':[[(.40*math.cos(t),.50*math.sin(t))for t in[.95+i/18*4.75 for i in range(19)]]+[(.40,.02),(.04,.02)]],'Y':[[(-.38,.5),(0,.02)],[(.38,.5),(0,.02),(0,-.5)]],'U':[curva([(-.36,.5),(-.35,-.18),(0,-.5),(.35,-.18),(.36,.5)],6)],
    'B':[[(-.30,-.5),(-.30,.5)],curva([(-.30,.5),(.18,.40),(.14,.10),(-.28,.04)],5),curva([(-.28,.04),(.34,-.06),(.24,-.44),(-.30,-.5)],5)],'I':[[(0,.5),(0,-.5)]],'A':[[(-.38,-.5),(0,.5),(.38,-.5)],[(-.22,-.10),(.22,-.10)]],'2':[curva([(-.30,.28),(0,.5),(.30,.24),(-.02,-.14),(-.34,-.5)],6)+[(.36,-.5)]],'7':[[(-.34,.5),(.36,.5),(-.08,-.5)]]}
def escreve(t,x,y,h,cor='#2A1B14',larg=.05,passo=.92):
    x-=(len(t)-1)*h*passo/2
    for i,k in enumerate(t):
        for P in LETRA[k]:traco(torto([(x+i*h*passo+u*h*.86,y+v*h)for u,v in P],.004),cor,larg,.95,2,.003)
def bandeira(x,y,a,h,cor,giro=0.,letra=None,larg=.10):# de rabinho, pendurada pelo lado de cima
    c,q=math.cos(giro),math.sin(giro);R=lambda u,v:(x+u*c-v*q,y+u*q+v*c);P=[R(-a,0),R(a,0),R(a*.97,-h),R(0,-h*.70),R(-a*.97,-h)];pinta(P,cor,1.1+giro,.05,larg,.92);traco(torto(poli(P,4),.004),cor,.045,.95,2,.004)
    if letra:escreve(letra,*R(0,-h*.41),h*.60,'#FFFDF4',.052)
def varal(P,n,a=.13,h=.27,cores=CF,ini=0,letras=None,fio='#8A6A42'):# o fio faz a barriga, e cada bandeirinha acompanha
    c=curva(P,14);d=[0]
    for u,v in zip(c,c[1:]):d.append(d[-1]+math.dist(u,v))
    for i in range(n):
        t=(i+.5)/n*d[-1];k=max(1,min(len(c)-1,next((j for j,z in enumerate(d)if z>=t),len(c)-1)));u,v=c[k-1],c[k];bandeira(v[0],v[1],a,h,cores[(i+ini)%len(cores)],math.atan2(v[1]-u[1],v[0]-u[0])*.7+random.uniform(-.06,.06),letras[i]if letras else None)
    traco(torto(c,.003),fio,.036,.92,2,.003)
def noite(y0=1.86,y1=.30,claro=None):# a mao pesa em cima e vai ficando leve; claro = (x,y,raio) onde a luz nao deixa escurecer
    n=0;y=y0
    while y>y1:
        t=(y0-y)/(y0-y1);cor='#2B3A72'if t<.42 else'#4A5796'if t<.75 else'#8389BC';trecho=[]
        for i in range(61):
            x=-2.46+i*.082;v=y+.02*math.sin(i*.4+n)
            if claro and math.hypot((x-claro[0])*.92,v-claro[1])<claro[2]*random.uniform(.94,1.06):
                if len(trecho)>2:traco(trecho,cor,.135,.70-.16*t,1,.008)
                trecho=[]
            else:trecho.append((x,v))
        if len(trecho)>2:traco(trecho,cor,.135,.70-.16*t,1,.008)
        y-=.088;n+=1
def astros(P,r=.055):
    for x,y in P:[traco(reta((x-r*math.cos(t),y-r*math.sin(t)),(x+r*math.cos(t),y+r*math.sin(t)),3),'#FFE79A',.036,.97,2,.001)for t in(0,1.05,2.1)]
def terreiro(y=-1.0,cor='#E3C08A'):pinta(ret(0,(y-1.9)/2,2.46,(y+1.9)/2),cor,.05,.085,.14,.66);traco(torto(reta((-2.46,y),(2.46,y),40),.010),'#B98A4E',.055,.8,2)
def lanterninha(x,y,r,cara=False,cima=False):# a fisalis: bojuda, cinco gomos, uma ponta. De ponta para cima e uma labareda
    d=1 if cima else-1;c=curva([(x,y+d*1.18*r),(x+.36*r,y+d*.62*r),(x+.80*r,y-d*.02*r),(x+.62*r,y-d*.60*r),(x,y-d*.80*r),(x-.62*r,y-d*.60*r),(x-.80*r,y-d*.02*r),(x-.36*r,y+d*.62*r),(x,y+d*1.18*r)],6)
    pinta(c,'#F4A934',.6,.05,.12,.95);pinta(el(x,y-d*.05*r,.40*r,.42*r,18),'#F07E1E',.3,.05,.10,.55)
    for k in(-.42,0,.42):traco(torto(curva([(x+k*.35*r,y-d*.76*r),(x+k*1.25*r,y-d*.10*r),(x+k*.55*r,y+d*.62*r),(x,y+d*1.10*r)],6),.003),'#C9741C',.036,.88,1)
    traco(torto(c,.005),'#B9601A',.062,.92,2)
    if not cima:traco(torto(curva([(x,y+.80*r),(x+.05*r,y+1.02*r),(x+.18*r,y+1.12*r)],4),.003),'#6F8A34',.065,.94,2)
    if cara:
        for e in(-1,1):traco(el(x+e*.25*r,y+.08*r,.012,.018,8),'#2A1B14',.050,.97,2,.002);pinta(el(x+e*.45*r,y-.12*r,.045,.035,10),'#E8604B',.3,.04,.05,.85)
        traco([(x+.17*r*math.cos(k),y-.06*r+.15*r*math.sin(k))for k in[math.pi*1.08+i/10*math.pi*.84 for i in range(11)]],'#8A2A1A',.042,.95,2,.002)
def pamonhona(x,y,a,b):# em pe, amarrada em cima e embaixo
    for d in(-1,1):
        for k in range(7):u=(k-3)/3;traco(torto(reta((x+u*a*.42,y+d*b*.80),(x+u*a*.98,y+d*b*(1.16+.05*(k%2))),4),.004),'#A9B257',.075,.93,2)
    P=bojudo(x,y,a*.86,b*.86,a*.14);pinta(P,'#E0E09A',1.5,.05,.12,.95)
    for k in(-.62,-.32,0,.32,.62):traco(torto(reta((x+k*a,y-b*.80),(x+k*a*1.06,y+b*.80),8),.006),'#AEB65C',.034,.85,1)
    traco(torto(poli(P),.006),'#8A9440',.065,.92,2)
    for d in(-1,1):traco(torto(reta((x-a*.98,y+d*b*.50),(x+a*.98,y+d*b*.50),5),.004),'#8A6A2A',.075,.95,2);traco(torto(el(x+.02,y+d*b*.50,.05,.04,8),.002),'#8A6A2A',.05,.95,1)
def fatiao(x,y,a,b,colunas=1,linhas=3):# pedaco do bolo, com as bandeirinhas de acucar
    P=ret(x,y,a,b);pinta(P,'#F0BE52',.4 if a>b else 1.2,.05,.13,.96)
    for i in range(int(a*b*90)):traco([(random.uniform(x-a*.8,x+a*.8),random.uniform(y-b*.85,y+b*.85))]*2,'#D9983A',.034,.9,1,.001)
    for i in range(colunas):
        for j in range(linhas):u=x-a+(i+.5)/colunas*2*a;v=y-b+(j+.5)/linhas*2*b;w=min(a/colunas,b/linhas)*.62;pinta([(u-w,v+w),(u+w,v+w),(u+w,v-w),(u,v-w*.35),(u-w,v-w)],'#FFFDF6',1.2,.04,.075,.98)
    traco(torto(poli(P),.006),'#A9702A',.066,.92,2)
PAUTA,RISCO='#8DB4DC','#D8432F' # folha de caderno, recortada pelo contorno de giz vermelho
def dedo(x,y,a,c,w,ponta=1.):# do no ate a ponta redonda
    ca,sa=math.cos(a),math.sin(a);R=lambda u,v:(x+u*ca-v*sa,y+u*sa+v*ca);return[R(0,-w)]+[R(c+w*ponta*math.cos(t),w*math.sin(t))for t in[-math.pi/2+i/8*math.pi for i in range(9)]]+[R(0,w)]
def papel(P,larg=.045,pautas=()):
    pinta(P,'#FFFDF8',.5,.045,.11,.99);pinta(P,'#FFFDF8',1.9,.05,.11,.99)
    for u,v,w in pautas:traco(torto(reta((u-w,v),(u+w,v),5),.002),PAUTA,.022,.9,1,.001)
    traco(torto(P+P[:2],.003),RISCO,larg,.96,2,.003)
def punho(x,y,s=1.,raios=True,pernas=False):# a mao de papel: quatro dedos dobrados por cima da palma, o polegar de fora e o adesivo segurando
    if pernas:
        for d in(-1,1):traco(torto(reta((x+d*.12*s,y-.42*s),(x+d*.17*s,y-.70*s),4),.003),RISCO,.055,.95,2);traco(reta((x+d*.17*s,y-.70*s),(x+d*.32*s,y-.69*s),3),RISCO,.070,.95,2,.003)
    w=max(.040,.046*s);papel([(x-.19*s,y-.26*s),(x-.17*s,y-.54*s),(x+.17*s,y-.54*s),(x+.19*s,y-.26*s)],w);papel(dedo(x-.30*s,y-.20*s,2.02,.30*s,.085*s),w)
    papel(curva([(x-.36*s,y+.20*s),(x-.37*s,y-.18*s),(x-.24*s,y-.36*s),(x+.24*s,y-.36*s),(x+.37*s,y-.18*s),(x+.36*s,y+.20*s),(x-.36*s,y+.20*s)],5),w,((x,y-.22*s,.30*s),(x,y-.30*s,.20*s)))
    for i,h in enumerate((.33,.41,.39,.30)):u=x+(-.276+i*.184)*s;c=[(u-.088*s,y-.02*s)]+[(u+.088*s*math.cos(t),y+(h-.07)*s+.085*s*math.sin(t))for t in[math.pi-k/8*math.pi for k in range(9)]]+[(u+.088*s,y-.02*s)]+[(u+.088*s*math.cos(t),y-.02*s+.075*s*math.sin(t))for t in[-k/6*math.pi for k in range(1,6)]];papel(c,w,((u,y+.20*s,.055*s),(u,y+.09*s,.055*s)))
    estrela(x,y-.08*s,.15*s,'#F8C93A','#D9890F',max(.032,.036*s))
    if raios:
        for t in(.20,.62,1.10,2.04,2.52,2.94):traco(reta((x+.56*s*math.cos(t),y+.06*s+.50*s*math.sin(t)),(x+.72*s*math.cos(t),y+.06*s+.66*s*math.sin(t)),3),'#F0A21F',.050,.94,2,.002)
def mao_aberta(x,y,s=1.):# e a dela, aberta
    w=max(.036,.044*s)
    papel([(x-.17*s,y-.24*s),(x-.15*s,y-.54*s),(x+.15*s,y-.54*s),(x+.17*s,y-.24*s)],w)
    for u,v,t,c in((-.25,.16,1.86,.30),(-.09,.22,1.66,.40),(.09,.22,1.46,.38),(.25,.15,1.26,.27),(.27,-.14,.62,.27)):papel(dedo(x+u*s,y+v*s,t,c*s,.080*s),w)
    P=curva([(x-.34*s,y+.18*s),(x-.33*s,y-.18*s),(x-.20*s,y-.34*s),(x+.20*s,y-.34*s),(x+.34*s,y-.18*s),(x+.33*s,y+.18*s),(x,y+.24*s),(x-.34*s,y+.18*s)],5);pinta(P,'#FFFDF8',.5,.04,.13,.99);pinta(P,'#FFFDF8',1.9,.04,.12,.99)
    for v in(.10,.0,-.10,-.20):traco(torto(reta((x-.24*s,y+v*s),(x+.24*s,y+v*s),5),.002),PAUTA,.022,.9,1,.001)
    traco(torto(curva([(x-.34*s,y+.12*s),(x-.33*s,y-.18*s),(x-.18*s,y-.36*s)],6),.003),RISCO,w,.96,2,.003);traco(torto(curva([(x+.18*s,y-.36*s),(x+.32*s,y-.22*s)],5),.003),RISCO,w,.96,2,.003);coracao(x,y-.04*s,.12*s)
def festa(x,y,s,fio='#8A2146',claro='#FBE3E4',remendo='#4FA39A',lenco='#2F6FA8',saia=.50):# por cima do vestido: xadrez, um remendo, o lenco e as pintinhas no rosto
    w=lambda k:(.24+(k-.62)/.54*(saia-.24))*s-.03
    for k in(.70,.84,.98,1.11):traco(torto(reta((x-w(k),y-k*s),(x+w(k),y-k*s),8),.003),fio if k in(.70,.98)else claro,.036*max(1,s),.92,1)
    for u in(-.66,-.22,.22,.66):traco(torto(reta((x+u*w(.62)*.9,y-.56*s),(x+u*w(1.14),y-1.13*s),6),.003),claro if u in(-.22,.66)else fio,.036*max(1,s),.92,1)
    if remendo:forma(ret(x-.19*s,y-.93*s,.095*s,.085*s),'#FBF4E3',remendo,.026,.3,.98,.035)
    if lenco:pinta([(x-.22*s,y-.31*s),(x+.22*s,y-.31*s),(x+.02*s,y-.58*s)],lenco,.3,.035,.08,.97);[traco([(x+u*s,y+v*s)]*2,'#FFFDF4',.036*max(1,s),.97,1,.001)for u,v in((-.08,-.37),(.06,-.37),(.0,-.46))]
    for d in(-1,1):[traco([(x+d*(.17+u)*s,y+(-.045+v)*s)]*2,'#8A4326',.026*max(1,s),.95,1,.001)for u,v in((0,0),(.055,.012),(.03,-.045))]
def ela_f(x,y,s,maos=(None,None)):ela(x,y,s,maos);festa(x,y,s)
def bia_f(x,y,s,maos=(None,None)):bia(x,y,s,maos);festa(x,y,s,'#B9601A','#FFF6D8','#D9432F','#D9432F')
def menino_f(x,y,s,maos=(None,None)):# bigode de rolha queimada
    menino(x,y,s,maos,('#A93427','#E0604A'))
    for k in(.46,.62,.78):traco(torto(reta((x-.21*s,y-k*s),(x+.21*s,y-k*s),5),.003),'#FBE3C8'if k==.62 else'#7A1F1A',.034,.9,1)
    for u in(-.11,.11):traco(torto(reta((x+u*s,y-.38*s),(x+u*s,y-.88*s),5),.003),'#7A1F1A',.034,.9,1)
    for d in(-1,1):traco(torto(curva([(x,y-.055*s),(x+d*.09*s,y-.035*s),(x+d*.17*s,y-.075*s)],4),.002),'#33261A',.045,.95,2,.002)
def labareda(x,y,s,giro=0.,cor='#F2852F',meio='#FBC63C'):# uma lingua de fogo
    c,q=math.cos(giro),math.sin(giro);R=lambda P:[(x+(u*c-v*q)*s,y+(u*q+v*c)*s)for u,v in P];F_=curva([(-.20,0),(-.27,.24),(-.10,.46),(-.03,.80),(.10,.52),(.26,.30),(.20,0),(-.20,0)],5);pinta(R(F_),cor,1.3,.05,.12,.94);pinta(R([(u*.55,v*.62)for u,v in F_]),meio,1.3,.05,.11,.96);traco(torto(R(F_),.004),'#D9531F',.045,.88,1)
def fogueira(x,y,s=1.):# toras cruzadas e o fogo
    for u,g,k in((-.26,.18,.92),(.27,-.16,.96),(0,.02,1.2)):labareda(x+u*s,y+.10*s,k*s,g)
    for d in(-1,1):P=[(x-d*.52*s,y-.06*s),(x-d*.46*s,y-.18*s),(x+d*.54*s,y+.10*s),(x+d*.48*s,y+.22*s)];forma(P,'#5B371D','#9A6234',.05,.3,.94,.05);traco(torto(el(x+d*.51*s,y+.16*s,.04*s,.055*s,10),.002),'#E3B67C',.04,.93,1)
def fagulhas(P):
    for x,y in P:traco(reta((x,y),(x+.02,y+.05),2),'#F6B13A',.045,.96,1,.001)
def cadeado(x,y,s):# segredo
    traco(torto(el(x,y+.10*s,.12*s,.15*s,16,0,math.pi),.002),'#7C828E',.06*s,.95,2,.002);forma(ret(x,y-.05*s,.19*s,.15*s),'#B97A12','#F6C63C',.04*s,.3,.96,.04);coracao(x,y-.05*s,.06*s,'#D8432F','#D8432F')
def balao(x,y,a,b,P):# pensamento
    c=[];n=9
    for i in range(n):t0,t1=i/n*TAU,(i+1)/n*TAU;c+=[((x+a*math.cos(t)*(1+.13*math.sin((t-t0)/(t1-t0)*math.pi))),(y+b*math.sin(t)*(1+.13*math.sin((t-t0)/(t1-t0)*math.pi))))for t in[t0+(t1-t0)*k/6 for k in range(7)]]
    pinta(c,'#FFFDF6',.4,.05,.14,.99);traco(torto(c,.003),'#8FA6C8',.05,.92,2)
    for u,v,r in P:pinta(el(u,v,r,r*.85,12),'#FFFDF6',.3,.04,.07,.99);traco(el(u,v,r,r*.85,14),'#8FA6C8',.04,.92,1,.002)
def pedido_6_quatro():# ela toca uma sanfona de comer: a pamonha em pe sao as teclas, as fatias sao o fole, duas fisalis sao os botoes
    noite(1.86,.42,(0,.55,1.35));astros(((-2.2,1.1),(-1.72,.86),(1.86,1.02),(2.26,.72),(-2.28,.58)));terreiro(-1.06);varal([(-2.5,1.72),(-1.25,1.38),(0,1.72)],7,ini=0);varal([(0,1.72),(1.25,1.38),(2.5,1.72)],7,ini=3)
    x,y,s=0,.68,1.22;ela_f(x,y,s,((-1.36,-.20),(1.34,-.20)))
    for d in(-1,1):traco(torto(curva([(x+d*.22,y-.42*s),(x+d*.36,y-.62*s),(x+d*.46,y-.72*s)],5),.003),'#5B371D',.085,.95,2)
    cy=-.34;h=.50;pinta(ret(.02,cy,1.24,h*.80),'#8E3A2A',.2,.05,.13,.95)
    pamonhona(-.98,cy,.30,h*.98)
    for i in range(6):forma(ret(-1.27,cy-.36+i*.145,.085,.062),'#33261A','#FFFFFF',.030,.2,.98,.04)
    for i,u in enumerate((-.46,-.05,.36)):fatiao(u,cy+.05*(1-abs(i-1)),.165,h,1,3)
    for u in(-.255,.155):
        for k in(-.36,-.12,.12,.36):traco([(u-.03,cy+k-.05),(u+.03,cy+k),(u-.03,cy+k+.05)],'#FBC63C',.034,.93,1,.002)
    for v in(.26,-.32):lanterninha(.92,cy+v-.02,.30)
    for d,u in((-1,-1.40),(1,1.30)):mao(u,-.24,math.pi if d<0 else 0,1.15)
    for u,v,k in((-1.78,.10,1.2),(-1.95,-.44,1.),(1.66,.34,1.2),(2.06,.02,1.1)):nota(u,v,k,'#3E4C78')
    fogueira(-1.98,-1.36,.52);punho(1.92,-1.16,.86)
def pedido_6_tres():# a tora e uma fatia deitada; duas fisalis acesas embaixo e uma so na ponta
    noite(1.86,-.62,(-.62,-.10,1.42));astros(((-2.2,1.02),(-1.9,.42),(1.05,1.0),(1.62,1.16),(2.24,.86),(-2.26,-.12)));terreiro(-.98);varal([(-2.5,1.78),(-1.2,1.44),(.2,1.80)],7,ini=1);varal([(.2,1.80),(1.4,1.48),(2.5,1.76)],6,ini=2)
    x=-.62
    for u,v,k,g in((-1.02,-.70,.80,.30),(1.02,-.70,.80,-.28),(-.60,-.30,1.15,.16),(.62,-.30,1.15,-.16),(0,.10,1.62,0)):labareda(x+u,v,k,g,'#F6A84A','#FDDC7A')
    for u,g in((-.92,.10),(-.30,-.06),(.34,.06),(.94,-.10)):traco(torto(el(x+u,-1.20,.10,.10,14),.003),'#5B371D',.07,.94,2);pinta(el(x+u,-1.20,.08,.08,12),'#C98F55',.3,.05,.08,.9)
    fatiao(x,-.90,1.16,.23,5,1)
    for u in(-.42,.42):lanterninha(x+u,-.26,.44,True,True)
    lanterninha(x,.52,.44,True,True);fagulhas(((-.95,1.28),(-.40,1.36),(-.20,1.12),(-1.18,1.02),(.08,.92),(-1.46,.66)))
    ela_f(1.40,.06,.96,((.92,-.62),(2.04,-.70)));punho(2.06,-.40,.62)
def par(x,y,r,abre,topo):# duas lanterninhas de frente uma para a outra, com as maos dadas la em cima
    for d in(-1,1):
        for e in(-1,1):traco(torto(reta((x+d*abre+e*.22*r,y-.70*r),(x+d*abre+e*.26*r,y-1.12*r),3),.003),'#B9601A',.062,.94,2);traco(reta((x+d*abre+e*.26*r,y-1.12*r),(x+d*abre+e*.50*r,y-1.11*r),3),'#5B371D',.075,.94,2,.002)
        lanterninha(x+d*abre,y,r,True);traco(torto(curva([(x+d*(abre-.62*r),y+.26*r),(x+d*abre*.62,y+(topo-y)*.72),(x+d*.03,topo)],7),.004),'#B9601A',.080,.95,2)
        traco(torto(curva([(x+d*(abre+.66*r),y+.10*r),(x+d*(abre+1.10*r),y-.10*r),(x+d*(abre+1.18*r),y-.42*r)],5),.003),'#B9601A',.070,.94,2)
    traco(el(x,topo,.035,.035,8),'#F4A934',.08,.96,2,.002)
def pedido_6_colunas():# o tunel: um par la atras, a mao de papel no meio, e outro par na frente
    noite(1.86,.86);astros(((-2.2,1.12),(-1.4,1.02),(1.42,1.06),(2.2,1.10)));terreiro(.72)
    for d in(-1,1):traco(torto(curva([(d*2.30,-1.86),(d*1.36,-.60),(d*.72,.70)],10),.008),'#B98A4E',.06,.82,2)
    varal([(-2.5,1.80),(-1.25,1.46),(0,1.78)],7,ini=4);varal([(0,1.78),(1.25,1.46),(2.5,1.80)],7,ini=1)
    par(0,.66,.27,.50,1.30);punho(0,-.02,.66,True,True)
    par(0,-1.16,.44,1.10,-.56)
    for u,v,k in((-1.9,.36,1.1),(-1.56,-.10,1.),(1.62,.30,1.1),(1.98,-.16,1.)):nota(u,v,k)
    for u,v in((-.24,-1.50),(.16,-1.62),(-.10,-1.76)):traco(torto(el(u,v,.05,.028,8),.002),'#B98A4E',.05,.85,1)
def carteira(x,y,s=1.):# mesa da escola, vista de frente; y = o tampo
    for d in(-1,1):traco(reta((x+d*.46*s,y-.06*s),(x+d*.50*s,y-.74*s),5),'#7C828E',.075,.93,2)
    forma(ret(x,y,.60*s,.075*s),'#8E5A2E','#E0AE6C',.055,.1,.94,.05)
def cadeira(x,y,s=1.):# o encosto aparece por cima da mesa
    for d in(-1,1):traco(reta((x+d*.24*s,y+.70*s),(x+d*.26*s,y-.72*s),6),'#7C828E',.07,.93,2)
    forma(ret(x,y+.52*s,.32*s,.20*s),'#2F6FA8','#7FB2DC',.06,.1,.94,.05)
def volta_6_quatro():# a cadeira da Bia, guardada: bandeirinhas, o lenco dela e uma flor
    pinta(ret(0,-1.40,2.46,.48),'#EAD3A2',.05,.085,.14,.72);traco(torto(reta((-2.46,-.92),(2.46,-.92),30),.008),'#B98A4E',.06,.85,2)
    Q=ret(.10,1.12,1.12,.52);pinta(Q,'#3C6B58',.2,.05,.14,.96);traco(torto(poli(Q),.006),'#8E5A2E',.10,.93,2)
    traco(torto(el(-.55,1.22,.15,.14,18),.003),'#FBF4E3',.035,.85,1);[traco(reta((-.55+.21*math.cos(t),1.22+.20*math.sin(t)),(-.55+.30*math.cos(t),1.22+.29*math.sin(t)),3),'#FBF4E3',.032,.85,1)for t in[k*TAU/8 for k in range(8)]]
    traco(torto(curva([(-.05,.94),(.20,.86),(.55,.86),(.78,.94),(-.05,.94)],5),.003),'#FBF4E3',.035,.85,1);traco(reta((.36,.94),(.36,1.40),4),'#FBF4E3',.035,.85,1);traco([(.38,1.38),(.66,1.04),(.38,1.02)],'#FBF4E3',.035,.85,1,.003);traco(torto(curva([(-.90,.76),(-.5,.72),(0,.78),(.6,.72),(1.10,.78)],6),.004),'#FBF4E3',.032,.8,1)
    janela(2.02,1.10,.34,.50,'#CFE6F5');traco(reta((2.02,.62),(2.02,1.58),6),'#7B4A2A',.05,.9,2);sol(2.08,1.22,.11)
    ela_f(-.86,.10,.92,((-1.34,-.50),(-.12,-.30)));[pinta(ret(-.86,-1.09,.58,.32),'#EAD3A2',g,.06,.14,.99)for g in(.05,1.3)];traco(torto(reta((-1.44,-.92),(-.28,-.92),12),.006),'#B98A4E',.05,.8,1);carteira(-.86,-.64,1.02)
    for d in(-1,1):traco(reta((-.86+d*.14,-1.12),(-.86+d*.16,-1.34),4),PELE,.085,.9,2);traco(reta((-.86+d*.16,-1.36),(-.86+d*.32,-1.35),3),'#3A3A44',.09,.9,2)
    c=[(1.02+1.12*math.cos(t),-.32+.92*math.sin(t))for t in[i/40*TAU for i in range(42)]];pinta(c,'#FCE9A6',.5,.09,.14,.60)
    x=1.02;cadeira(x,-.62,1.30);varal([(x-.50,.24),(x,.06),(x+.50,.24)],5,.085,.17,ini=0);[traco(torto(el(x+d*.50,.27,.04,.03,8),.002),'#D9432F',.05,.95,1)for d in(-1,1)]
    carteira(x,-.72,1.06);P=ret(x-.17,-.52,.37,.155);pinta(P,'#FFFFFF',.2,.045,.11,.99);pinta(P,'#FFFFFF',1.5,.045,.11,.99);traco(torto(poli(P,5),.003),'#8A8FA3',.040,.93,2);escreve('BIA',x-.17,-.52,.20,'#3F7FC0',.042,1.02)
    c=[(x+.36,-.64),(x+.33,-.42),(x+.53,-.42),(x+.50,-.64)];flor(x+.42,-.46,'#E0527A');pinta(c,'#8DBBE6',.3,.04,.09,.96);traco(torto(poli(c,4),.002),'#3F7FC0',.04,.95,2)
    for t in(.5,1.1,2.04,2.64):traco(reta((x+1.06*math.cos(t),-.30+.98*math.sin(t)),(x+1.24*math.cos(t),-.30+1.14*math.sin(t)),3),'#F0A21F',.05,.92,1,.002)
    lancheira()
def volta_6_tres():# as duas de olhos fechados, com o mesmo pedido trancado
    global COURO
    noite(1.86,-.70,(.30,-.30,1.50));astros(((-2.2,1.30),(-2.26,.36),(2.26,1.44),(2.2,.10),(.32,1.62)));terreiro(-1.0)
    balao(-.98,1.16,.44,.34,((-.66,.78,.055),(-.56,.68,.035)));cadeado(-.98,1.14,.92);balao(1.56,1.16,.44,.34,((1.24,.78,.055),(1.14,.68,.035)));cadeado(1.56,1.14,.92)
    ela_f(-.26,.20,.98,((-.74,-.40),(.28,-.42)));dorme(-.26,.20,.98);bia_f(.84,.18,.98,((.32,-.42),(1.34,-.44)));COURO=['#6E4128','#A5714C'];dorme(.84,.18,.98);COURO=[PELE,FUNDO];traco(el(.30,-.42,.04,.04,8),PELE,.09,.95,2,.002)
    fogueira(.30,-1.40,.80);fagulhas(((-.06,-.44),(.66,-.52),(.14,-.62),(.52,-.70),(1.72,.40),(-1.10,.30)));lancheira()
def volta_6_colunas():# as duas maos la em cima nao soltam, e a fila espera
    noite(1.86,1.00);terreiro(.16);varal([(-2.5,1.80),(-1.25,1.52),(0,1.80)],7,ini=2);varal([(0,1.80),(1.25,1.52),(2.5,1.80)],7,ini=5)
    t=(.42,1.06);tranca(.66,.34,.44,((.54,.06),(.78,.06)));boquinha(.66,.34,.44)
    menino_f(.20,.06,.60,((.04,-.30),(.36,-.30)))
    for u in(.02,.17,.32):traco(el(u,.50,.014,.014,6),'#5B5148',.055,.95,1,.002)
    ela_f(-.86,.02,1.08,((-1.40,-.44),t));bia_f(1.70,.0,1.08,(t,(2.24,-.52)))
    traco(el(t[0],t[1],.06,.05,10),PELE,.12,.96,2,.003)
    for a in(.45,1.0,1.57,2.14,2.69):traco(reta((t[0]+.17*math.cos(a),t[1]+.15*math.sin(a)),(t[0]+.31*math.cos(a),t[1]+.28*math.sin(a)),3),'#F0A21F',.052,.95,2,.002)
    for u,v,k in((-1.96,.62,1.1),(-1.62,.44,.9),(2.24,.64,1.0)):nota(u,v,k)
    lancheira()
def jabuticabeira(x,y,s=1.):# a fruta nasce no tronco
    for P in([(x,y),(x+.02*s,y+.60*s),(x-.06*s,y+1.20*s)],[(x+.01*s,y+.55*s),(x+.20*s,y+.92*s),(x+.36*s,y+1.22*s)],[(x+.0*s,y+.62*s),(x-.24*s,y+.96*s),(x-.40*s,y+1.18*s)]):traco(torto(curva(P,7),.004),'#8A5A2E',.13*s,.94,2)
    for u,v,r in((-.34,1.40,.32),(.02,1.62,.38),(.40,1.42,.31)):c=el(x+u*s,y+v*s,r*s,r*.80*s,20);pinta(c,'#6FAE4A',.6,.06,.13,.88);traco(torto(c,.008),'#4F9440',.05,.85,1)
    for u,v in((-.05,.16),(.06,.26),(-.04,.38),(.05,.48),(-.03,.60),(.10,.72),(-.12,.78),(.20,.92),(-.22,.96),(.0,.92)):pinta(el(x+u*s,y+v*s,.05*s,.05*s,10),'#33183A',.3,.035,.06,.97);traco([(x+(u-.015)*s,y+(v+.02)*s)]*2,'#C58BCB',.020,.9,1,.001)
def carta(palavra):# desenhado pela Bia, em papel de carta: a casa amarela, e na janela a outra metade do varal
    global COURO
    for i in range(13):traco(torto(reta((-2.46,1.66-i*.27),(2.46,1.66-i*.27),24),.003),'#BBD3EA',.026,.8,1,.002)
    traco(reta((-2.12,1.88),(-2.12,-1.88),20),'#E79AA6',.026,.8,1,.002)
    P=[(-1.50,-1.34),(1.42,-1.34),(1.42,1.02),(-1.50,1.02)];pinta(P,'#F6CF45',.3,.06,.15,.95);traco(torto(poli(P,16),.008),'#C98A12',.08,.92,2)
    P=[(-1.78,1.02),(1.70,1.02),(1.34,1.72),(-1.42,1.72)];pinta(P,'#C8523A',.1,.06,.14,.94);traco(torto(poli(P,12),.006),'#8E2F20',.07,.92,2);[traco(torto(reta((-1.66+.09*k,1.20+.17*k),(1.58-.09*k,1.20+.17*k),20),.006),'#8E2F20',.036,.85,1)for k in range(3)]
    J=ret(-.10,-.02,1.02,.70);pinta(J,'#FFF6DC',.4,.055,.14,.99)
    for d in(-1,1):
        c=curva([(-.10+d*1.0,.66),(-.10+d*.56,.60),(-.10+d*.70,.10),(-.10+d*.90,-.24),(-.10+d*1.0,-.30),(-.10+d*1.0,.66)],6);pinta(c,'#8DBBE6',1.4,.05,.12,.94);traco(torto(c,.005),'#3F7FC0',.05,.9,2)
    COURO=['#6E4128','#A5714C'];bia(-.10,-.25,.92,(None,(.64,-.06)));pinta(ret(-.10,-1.04,1.10,.27),'#F6CF45',.3,.05,.15,.99);COURO=['#6E4128','#A5714C'];braco(-.10,-.25,.92,-1,(-.58,-.66));COURO=[PELE,FUNDO]
    traco(torto(poli(J,14),.006),'#FBFBF6',.15,.98,2);traco(torto(poli(ret(-.10,-.02,1.10,.78),14),.005),'#8E5A2E',.045,.9,2)
    n=len(palavra);varal([(-1.30,.78),(-.62,.62),(.10,.56),(.62,.62),(1.08,.78)],n,.175 if n==4 else .20,.36,['#D9432F','#3F86BE','#5A9E43','#E0729A'],0,palavra)
    traco(torto(curva([(-1.30,.78),(-1.38,.66),(-1.36,.50),(-1.42,.40)],5),.003),'#8A6A42',.036,.92,2);[traco(reta((-1.42,.40),(-1.42+u,.31),2),'#8A6A42',.022,.9,1)for u in(-.04,0,.04)];traco(torto(el(1.10,.80,.04,.04,8),.002),'#8E5A2E',.05,.94,1)
    forma(ret(-.10,-.90,1.02,.13),'#8E5A2E','#D9A066',.055,.1,.94,.05);[flor(u,-.80,c)for u,c in((-.96,'#E0527A'),(-.72,'#8E63C0'),(-.49,'#E0527A'),(.27,'#F0863A'),(.50,'#8E63C0'),(.75,'#E0527A'))]
    forma(ret(1.20,-.42,.17,.13),'#23566C','#3B86A6',.04,.2,.95,.045);escreve('27',1.20,-.42,.15,'#FFFDF4',.036)
    traco(torto(reta((-2.46,-1.36),(2.46,-1.36),30),.008),'#4F9440',.10,.85,2);[traco(reta((u,-1.36),(u+random.uniform(-.06,.06),-1.20),3),'#5A9E43',.045,.85,1,.003)for u in(-2.3,-2.0,-1.75,1.62,2.36)]
    jabuticabeira(2.02,-1.36,1.02);mao_aberta(-1.96,-.74,.86);coracao(-1.98,.18,.12);coracao(-1.86,.52,.07);estrela(-1.96,1.30,.13,larg=.04)
    c=ret(.0,-1.64,.38,.17);pinta(c,'#FFFFFF',.2,.045,.10,.99);traco(torto(poli(c,5),.003),'#8A8FA3',.045,.93,2);traco([(-.38,-1.48),(0,-1.68),(.38,-1.48)],'#8A8FA3',.036,.9,1,.003);coracao(0,-1.62,.06)
def tudo_6():carta('LOGO')
def tudo_6_en():carta('YOU')
def miudezas():# estrela que ainda falta, a lapis, e o icone do botao da geladeira
    n=160;s=cairo.ImageSurface(cairo.FORMAT_ARGB32,n,n);c=cairo.Context(s);c.set_line_cap(1);c.set_line_join(1)
    for v in range(3):
        for i in range(10):
            r=lambda k:62*(1 if k%2==0 else .46)*random.uniform(.96,1.04);a,b=i,i+1;p=lambda k:(80+r(k)*math.cos(-math.pi/2+k*math.pi/5),84+r(k)*math.sin(-math.pi/2+k*math.pi/5));(x0,y0),(x1,y1)=p(a),p(b)
            c.move_to(x0,y0);c.curve_to(x0+(x1-x0)*.3+random.uniform(-3,3),y0+(y1-y0)*.3+random.uniform(-3,3),x0+(x1-x0)*.7+random.uniform(-3,3),y0+(y1-y0)*.7+random.uniform(-3,3),x1,y1);c.set_source_rgba(.33,.33,.40,random.uniform(.40,.62));c.set_line_width(random.uniform(3.2,5.2));c.stroke()
    s.write_to_png(A+'/estrela_lapis.png');n=96;s=cairo.ImageSurface(cairo.FORMAT_ARGB32,n,n);c=cairo.Context(s);c.set_line_join(1);c.set_line_cap(1)
    def caixa(x,y,w,h,r):c.new_sub_path();[c.arc(px,py,r,a*math.pi/2,(a+1)*math.pi/2)for px,py,a in((x+w-r,y+r,3),(x+w-r,y+h-r,0),(x+r,y+h-r,1),(x+r,y+r,2))];c.close_path()
    caixa(21,7,54,82,11);c.set_source_rgb(1,.985,.93);c.fill_preserve();c.set_source_rgb(.29,.17,.09);c.set_line_width(5.5);c.stroke();c.move_to(30,26);c.line_to(30,44);c.set_line_width(5.5);c.stroke()
    c.save();c.translate(52,40);c.rotate(-.12);c.rectangle(-14,-11,28,22);c.set_source_rgb(.99,.86,.46);c.fill_preserve();c.set_line_width(3.2);c.set_source_rgb(.29,.17,.09);c.stroke();c.restore()
    c.set_source_rgb(.86,.30,.24);c.move_to(52,46);c.curve_to(40,37,46,29,52,35);c.curve_to(58,29,64,37,52,46);c.fill();c.arc(51,26,4,0,TAU);c.set_source_rgb(.18,.56,.52);c.fill();c.move_to(30,89);c.line_to(30,92);c.move_to(66,89);c.line_to(66,92);c.set_source_rgb(.29,.17,.09);c.set_line_width(5.5);c.stroke();s.write_to_png(A+'/icone_geladeira.png')
TODOS=[pedido_tres,pedido_quatro,pedido_colunas,volta_tres,volta_quatro,volta_colunas,tudo,pedido_2_tres,pedido_2_quatro,pedido_2_colunas,volta_2_tres,volta_2_quatro,volta_2_colunas,tudo_2,pedido_3_tres,pedido_3_quatro,pedido_3_colunas,volta_3_tres,volta_3_quatro,volta_3_colunas,tudo_3,pedido_4_tres,pedido_4_quatro,pedido_4_colunas,volta_4_tres,volta_4_quatro,volta_4_colunas,tudo_4,pedido_5_tres,pedido_5_quatro,pedido_5_colunas,volta_5_tres,volta_5_quatro,volta_5_colunas,tudo_5,pedido_6_tres,pedido_6_quatro,pedido_6_colunas,volta_6_tres,volta_6_quatro,volta_6_colunas,tudo_6,tudo_6_en,miudezas]
def faz(n):
    comeca(n);globals()[n]()
    if n=='miudezas':return n
    b=np.dstack([(np.clip(im[...,::-1],0,1)*255+.5).astype(np.uint8),np.full((A_,L),255,np.uint8)]).copy();p='%s/cartao_%s'%(A,n)
    cairo.ImageSurface.create_for_data(b,cairo.FORMAT_RGB24,L,A_,L*4).write_to_png(p+'.tmp.png');subprocess.run(['ffmpeg','-y','-loglevel','error','-i',p+'.tmp.png','-q:v','2','-pix_fmt','yuvj444p',p+'.jpg'],check=True);os.remove(p+'.tmp.png');return n
if __name__=='__main__':
    with Pool(7) as p:
        for n in p.imap_unordered(faz,sys.argv[1:]or[f.__name__ for f in TODOS],1):print(n,end=' ',flush=True)
    print()
