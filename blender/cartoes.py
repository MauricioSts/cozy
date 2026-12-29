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
# ---------------------------------------------------------------- dia de vento, dez anos: a mao ja nao treme, o que esta na frente tapa o que esta atras, e o que vai para longe afina
def folha7():global PAPEL;PAPEL=im.copy() # o papel antes do primeiro risco
def area(Ps):# formas cheias, em pixels da folha
    s=cairo.ImageSurface(cairo.FORMAT_A8,L,A_);c=cairo.Context(s);c.translate(L/2,A_/2);c.scale(PX,-PX)
    for P in Ps:c.move_to(*P[0]);[c.line_to(*p)for p in P[1:]];c.close_path();c.fill()
    s.flush();return np.frombuffer(s.get_data(),np.uint8).reshape(A_,s.get_stride())[:,:L].astype('f4')/255
class limpo: # a figura nasce em papel limpo e entra por cima do que ja havia: o fundo para um fio antes dela, como quem pinta em volta
    def __init__(s,*Ps,r=2.6):s.P,s.r=Ps,r
    def __enter__(s):global im;s.f=im;im=PAPEL.copy()
    def __exit__(s,*e):
        global im;m=(np.abs(im-PAPEL).max(2)>.03).astype('f4')
        if s.P:m=np.maximum(m,area(s.P))
        m=np.clip((borra(m,s.r)-.24)/.14,0,1)[...,None];im=s.f*(1-m)+im*m
class so: # o giz so pega dentro destas formas; fora=True, so em volta
    def __init__(s,*Ps,fora=False):m=np.clip((borra(area(Ps),1.5)-.5)*2.6+.5+.07*CERA,0,1)[...,None];s.m=1-m if fora else m
    def __enter__(s):s.a=im.copy()
    def __exit__(s,*e):global im;im=s.a*(1-s.m)+im*s.m
def vista(x,y,s,gira=0.,sobe=0.,tomba=0.,d=1,foco=0.):# leva um ponto da bicicleta (para a frente, para cima, para o lado de ca) para a folha. gira>0 vem para ca, gira<0 vai embora; d=-1 anda para a esquerda
    cg,sg,cs,ss,ct,st=math.cos(gira),math.sin(gira),math.cos(sobe),math.sin(sobe),math.cos(tomba),math.sin(tomba);f,g=random.random()*6,random.random()*6
    def T(a,b,l=0.):
        b,l=b*ct-l*st,b*st+l*ct;u,w=a*cg-l*sg,a*sg+l*cg;v,w=b*cs-w*ss,b*ss+w*cs;k=foco/(foco-w)if foco else 1.
        return(x+(d*u*k+.030*math.sin(1.9*v+f)+.018*math.sin(2.3*u+g))*s,y+(v*k+.028*math.sin(2.1*u+g)+.016*math.sin(2.7*v+f))*s) # nenhuma roda dela e um circulo de compasso
    T.u=s;return T
def membro(P,W,n=7):# braco, perna, mecha: o contorno de um caminho que engrossa e afina
    c=curva(P,n);m=len(c);w=np.interp([i/(m-1)for i in range(m)],[i/(len(W)-1)for i in range(len(W))],W);a,b=[],[]
    for i in range(m):p,q=c[max(0,i-1)],c[min(m-1,i+1)];h=math.dist(p,q)or 1;x,y=-(q[1]-p[1])/h*w[i],(q[0]-p[0])/h*w[i];a.append((c[i][0]+x,c[i][1]+y));b.append((c[i][0]-x,c[i][1]-y))
    h=math.dist(p,c[-1])or 1;return a+[(c[-1][0]+(c[-1][0]-p[0])/h*w[-1]*.8,c[-1][1]+(c[-1][1]-p[1])/h*w[-1]*.8)]+b[::-1]
def cheio(P,cor,ang=.7,forca=.80,passo=.048,larg=.085):pinta(P,cor,ang,passo,larg,forca)
def figura(P,borda,cor,larg=.05,ang=.7,forca=.80):cheio(P,cor,ang,forca);traco(torto(P+P[:2],.004),borda,larg,.92,2,.003) # contorno fino e firme
def fio(P,cor,larg=.036,forca=.95,passes=2):traco(P,cor,larg,forca,passes,.002)
def roda7(T,a,k=1.,raios=12,gira=.2,pneu='#33333C',aro='#A3ACB8'):
    C=lambda q,n=46:[T(a+q*math.cos(t),1+q*math.sin(t))for t in[i/n*TAU*1.02 for i in range(n+1)]]
    for i in range(raios):t=gira+i*TAU/raios;o=.55 if i%2 else-.55;traco([T(a+.10*math.cos(t+o),1+.10*math.sin(t+o)),T(a+.84*math.cos(t),1+.84*math.sin(t))],aro,.021*k,.85,1,.002)
    traco(C(.82),aro,.030*k,.92,1,.002);traco(torto(C(.94),.004),pneu,.076*k,.92,2,.003);traco(C(.05,8),'#6B7480',.05*k,.95,1,.001)
def tubo(P,cor,claro,larg):traco(P,cor,larg,.93,2,.003);traco([(x-.10*larg,y+.18*larg)for x,y in P],claro,larg*.26,.80,1,.001) # cano pintado, com o risquinho de luz em cima
NOVA=('#C8352B','#F59A86');VELHA=('#2B3346','#93A2BA');PALHA=('#A8702E','#E2B570')
def bici7(T,k=1.,cor=NOVA,ped=-1.1,velha=False,garupa=True):# as medidas sao de verdade: a roda vale 1, e entre os eixos cabem tres e um pouco
    q=lambda *P:[T(*p)for p in P];M=lambda P,w,c=cor:tubo(curva(P,6)if len(P)>2 else reta(*P,6,.003),*c,w*k)
    R_,F_,B_,S_=(-1.55,1),(1.55,1),(-.28,.88),(-.70,2.24);p=lambda t,l,o=0.:T(B_[0]+.52*math.cos(t)+o,B_[1]+.52*math.sin(t),l)
    fio([T(*B_,-.18),p(ped+math.pi,-.20)],'#6B7480',.05*k);fio([p(ped+math.pi,-.34,-.18),p(ped+math.pi,-.34,.18)],'#33333C',.06*k)
    roda7(T,-1.55,k,gira=.3);roda7(T,1.55,k,gira=.1)
    if velha:
        for t in(1.95,2.25,2.55,2.85):fio([T(-1.55+.16*math.cos(t),1+.16*math.sin(t)),T(-1.55+1.02*math.cos(t),1+1.02*math.sin(t))],'#C9B98C',.018*k,.8,1)
        for a,t0,t1 in((-1.55,.55,3.15),(1.55,.70,3.0)):c=[T(a+1.10*math.cos(t),1+1.10*math.sin(t))for t in[t0+(t1-t0)*i/18 for i in range(19)]];fio(c,'#A08C58',.088*k);fio(c,'#FFF6DC',.052*k,.98)
    if garupa:fio(q((-.76,2.10),(-2.20,2.16)),'#6B7480',.052*k);fio(q(R_,(-1.86,2.12)),'#6B7480',.036*k);fio(q(R_,(-1.30,2.12)),'#6B7480',.036*k)
    if not velha:[fio(q((-1.55,1+o*.13),(B_[0],B_[1]+o*.33)),'#4A4A54',.024*k,.92,1)for o in(-1,1)]
    M(q(R_,S_),.060);M(q(R_,B_),.060);M(q(B_,S_),.080)
    if velha:M(q((1.05,2.48),(.52,1.78),(-.12,1.52),(-.50,1.60)),.076);M(q((1.13,2.16),(.62,1.34),(.12,.96),B_),.080)
    else:M(q(S_,(1.04,2.40)),.080);M(q((1.12,2.12),B_),.088)
    M(q((1.18,2.0),(1.32,1.50),F_),.070);M(q((1.02,2.52),(1.17,2.02)),.098)
    if velha:
        c=curva(q((-1.66,1.18),(-.9,1.24),(-.20,1.30),(.10,1.02),(-.04,.62),(-.34,.52),(-1.0,.72),(-1.68,.84),(-1.66,1.18)),5);figura(c,*cor[:1],'#4A5672',.032*k,.2,.92);fio(curva(q((-1.5,1.02),(-.9,1.04),(-.36,1.04)),5),'#FFF6DC',.026*k)
        c=el(*T(1.42,2.20),.13*T.u,.12*T.u,14);cheio(c,'#FFF3B8',.3,.95,.03,.05*k);fio(c,'#6B7480',.034*k)
    else:traco([T(B_[0]+.33*math.cos(t),B_[1]+.33*math.sin(t),.05)for t in[i/20*TAU for i in range(22)]],'#5A626E',.045*k,.95,2,.002)
    fio([T(*B_,.12),p(ped,.20)],'#7C8490',.055*k);fio([p(ped,.34,-.18),p(ped,.34,.18)],'#33333C',.065*k)
    fio(q(S_,(-.80,2.60)),'#7C8490',.055*k);c=q((-1.28,2.80),(-1.24,2.60),(-.80,2.56),(-.32,2.66),(-.32,2.76),(-.80,2.80));b=('#5B2F14','#A8642E')if velha else('#241A14','#4A3A32');cheio(c,b[1],.1,.95,.03,.05*k);fio(c+c[:2],b[0],.042*k)
    if velha:[fio([T(u+.06*(1 if i%2 else-1),2.56-.07*i)for i in range(5)],'#7C8490',.024*k)for u in(-1.10,-.92)]
def cestinha7(T,k):# de vime, na frente, com o que ela achou no caminho
    q=lambda *P:[T(*p)for p in P]
    for i,(a,b,cor)in enumerate(((1.42,3.36,'#E0527A'),(1.70,3.50,'#FFFFFF'),(1.98,3.44,'#F0863A'),(1.56,3.62,'#F2B838'),(1.86,3.66,'#8E63C0'))):x,y=T(a,b,.2);fio([(x,y),T(a*.9+.17,3.0,.2)],'#4F9440',.026*k);petalas7(x,y,.115*T.u,cor)
    P=q((1.30,3.02,.4),(2.18,3.10,.4),(2.02,2.34,.4),(1.42,2.30,.4));figura(P,*PALHA,.044*k,.2,.88)
    for i in(1,2,3):t=i/4;fio([T(1.30+.12*t,3.02-.72*t,.4),T(2.18-.16*t,3.10-.76*t,.4)],PALHA[0],.020*k,.85,1)
    for i in range(1,5):t=i/5;fio([T(1.30+.88*t,3.02+.08*t,.4),T(1.42+.60*t,2.30+.04*t,.4)],PALHA[0],.020*k,.85,1)
    fio(q((1.26,3.04,.4),(2.22,3.12,.4)),PALHA[0],.058*k)
def petalas7(x,y,r,cor,miolo='#F6B52E'):
    for g in range(5):a=g*TAU/5+.4;fio([(x+r*.95*math.cos(a),y+r*.95*math.sin(a))]*2,cor,r*1.45,.97,2)
    fio([(x,y)]*2,miolo,r*1.0,.98)
def guidao7(T,k=1.,velha=False,campa=False):
    q=lambda *P:[T(*p)for p in P]
    if velha:fio(q((1.02,2.52),(.98,2.96)),'#8C95A2',.060*k);fio(curva(q((.98,2.96,0),(1.20,3.12,.34),(.92,3.18,.70),(.50,3.08,.82)),6),'#8C95A2',.050*k);fio(q((.66,3.12,.80),(.40,3.05,.83)),'#7B4A2A',.088*k);return
    fio(q((1.02,2.52),(.97,2.84)),'#7C8490',.060*k);fio(curva(q((.97,2.84,-.05),(1.04,2.98,.30),(.98,3.0,.55),(.80,2.99,.80)),5),'#7C8490',.052*k);fio(q((.90,3.0,.66),(.70,2.98,.92)),'#33333C',.085*k)
    if campa:w=campa*T.u;x,y=T(1.04,3.10+.03*campa,.40);c=[(x+.15*w*math.cos(t),y+(.15 if math.sin(t)>0 else.05)*w*math.sin(t))for t in[i/18*TAU for i in range(19)]];cheio(c,'#DDE4EA',.3,.97,.02,.035);fio(c,'#6B7480',.026*k*campa**.5);fio([(x-.07*w,y+.05*w),(x-.03*w,y+.09*w)],'#FFFFFF',.03*k*campa**.5)
VERDE,CORAL,JEANS=('#2B8F80','#8FDACC'),('#CC4F38','#F78E72'),('#2C4A7C','#6C92C6')
def joelho(h,p,a,b,d=1):# onde dobra
    x,y=p[0]-h[0],p[1]-h[1];D=min(math.hypot(x,y),(a+b)*.999);g=math.atan2(y,x)+d*math.acos(max(-1,min(1,(a*a+D*D-b*b)/(2*a*D))));return(h[0]+a*math.cos(g),h[1]+a*math.sin(g))
def perna7(T,k,ped,l,cor=JEANS,tenis=('#C8352B','#FFFDF6'),nua=False,h=(-.66,2.96),larg=(.30,.235,.15)):
    b=(-.28+.52*math.cos(ped),.88+.52*math.sin(ped));e=(b[0]-.20,b[1]+.40);j=joelho(h,e,1.30,1.22);u=T.u
    figura(membro([T(*h,l*.7),T(*j,l),T(*e,l)],[w*u for w in larg]),*(COURO if nua else cor),.048*k)
    if not nua:fio([T(e[0]-.13,e[1]-.02,l),T(e[0]+.14,e[1]+.02,l)],'#FFFDF6',.075*k)
    S=[T(b[0]+x,b[1]+y,l)for x,y in(((-.36,.05),(-.40,.22),(-.30,.28),(-.10,.16),(.10,.22),(.34,.18),(.44,.10),(.40,.04))if nua else((-.36,.05),(-.38,.30),(-.30,.40),(-.08,.40),(.06,.27),(.34,.20),(.42,.10),(.38,.04)))];cheio(S,tenis[1],.2,.95,.03,.05);fio(torto(S+S[:2],.002),tenis[0],.042*k);fio([T(b[0]-.36,b[1]+.03,l),T(b[0]+.40,b[1]+.03,l)],tenis[0],.052*k)
def braco7(T,k,mao_,l,ombro=(-.26,4.14),cor=CORAL,d=-1,larg=(.19,.17,.135),a=.86,b=.84):
    j=joelho(ombro,mao_[:2],a,b,d);m=mao_[2]if len(mao_)>2 else l*1.6;figura(membro([T(*ombro,l),T(*j,(l+m)/2),T(*mao_[:2],m)],[w*T.u for w in larg]),*cor,.048*k);return T(*mao_[:2],m)
def mao7(x,y,s,a=0.):# fechada, com os dedos por cima
    P=el(x,y,.115*s,.095*s,16);cheio(P,COURO[1],.3,.93,.028,.045);fio(torto(P,.002),COURO[0],.038)
    for i in(-1,0,1):fio([(x+i*.048*s,y+.035*s),(x+i*.048*s,y-.05*s)],COURO[0],.018,.9,1)
def tronco7(T,k,cor=VERDE,infla=.0,pts=None):
    P=pts or[(-1.02,3.0),(-1.0-.62*infla,3.40),(-.82-.60*infla,3.92),(-.50,4.32),(-.18,4.40),(.04,4.20),(.04,3.80),(-.10,3.36),(-.28,2.92),(-.64,2.78)];c=curva([T(*p)for p in P]+[T(*P[0])],5);figura(c,*cor,.050*k,1.1);return c
def rosto7(x,y,s,vira=0.,boca='sorri',mae=False,orelha=True):# vira: para que lado olha, de -1 a 1
    P=el(x+vira*.01*s,y,.325*s,.335*s,36,0,TAU);X=x+vira*.095*s;Y=y-.075*s
    if orelha and abs(vira)>.2:o=el(x-math.copysign(.30,vira)*s,y-.05*s,.07*s,.09*s,14);cheio(o,COURO[1],.3,.9,.03,.045);fio(o,COURO[0],.036)
    cheio(P,COURO[1],-.5,.78,.044,.08)
    with so(P):cheio(el(x-(vira or 1)*.30*s,y-.24*s,.22*s,.26*s,18),'#CF8F62',.9,.42,.05,.07)
    traco(torto(P,.004),COURO[0],.052,.88,2,.003)
    for d in(-1,1):
        u=X+d*(.128-.024*vira*d)*s;fio(el(u,Y+.080*s,.014*s,.026*s,12),'#2A1B14',.058*max(s,.8),.97);s>.5 and fio([(u-.012*s,Y+.100*s)]*2,'#FFFDF4',.022*max(s,.8),.98,1)
        if mae:[fio([(u+d*.035*s*math.cos(g),Y+.075*s+.045*s*math.sin(g)),(u+d*.085*s*math.cos(g),Y+.075*s+.095*s*math.sin(g))],'#2A1B14',.020*max(s,.8),.95,1)for g in(.30,.85,1.40)]
        cheio(el(X+d*(.205-.045*vira*d)*s,Y-.055*s,.052*s,.040*s,12),'#F0826E',.3,.62,.035,.055)
    fio([(X+vira*.035*s,Y+.035*s),(X+vira*.07*s+.014*s,Y-.020*s),(X+vira*.02*s,Y-.030*s)],COURO[0],.024*max(s,.8),.9)
    B=[(X+.135*s*math.cos(t),Y-.070*s+.115*s*math.sin(t))for t in[math.pi*1.05+i/14*math.pi*.90 for i in range(15)]]
    if boca=='ri':
        B=[(X+.160*s*math.cos(t),Y-.080*s+.150*s*math.sin(t))for t in[math.pi+i/16*math.pi for i in range(17)]];cheio(B,'#7E1D18',.2,.98,.018,.03)
        if s>.5:
            with so(B):cheio(el(X,Y-.215*s,.085*s,.045*s,12),'#F0826E',.1,.95,.02,.035);cheio([(X-.17*s,Y-.070*s),(X+.17*s,Y-.070*s),(X+.13*s,Y-.122*s),(X-.13*s,Y-.122*s)],'#FFFFFF',.05,.99,.016,.028)
        fio(torto(B+B[:1],.001),'#C8352B',.026*max(s,.8))
    elif boca=='sorri':fio(B,'#D8432F',.058*max(s,.8))
    elif boca=='triste':fio([(X+.105*s*math.cos(t),Y-.185*s+.075*s*math.sin(t))for t in[.45+i/10*2.25 for i in range(11)]],'#D8432F',.052*max(s,.8))
    elif boca=='o':c=el(X,Y-.13*s,.042*s,.052*s,14);cheio(c,'#8A231C',.4,.97,.02,.03);fio(c,'#D8432F',.030*max(s,.8))
    return X,Y
def capacete7(x,y,s,vira=0.,cor=('#C98A12','#FBD03F')):# respiros, a tira do queixo e a borda
    f=lambda t:(x-vira*.04*s+.375*s*math.cos(t),y+.205*s+(.300 if math.sin(t)>0 else .050)*s*math.sin(t)-vira*.05*s*math.cos(t));P=[f(i/34*TAU)for i in range(35)]
    for d in(-1,1):fio([(x+vira*.03*s+d*.300*s,y+.10*s),(x+vira*.05*s+d*.215*s,y-.23*s),(x+vira*.08*s+d*.05*s,y-.335*s)],'#6B5B4A',.018*max(s,.8),.9,1)
    figura(P,*cor,.052,.9,.88)
    for u in(-.20,0,.20):X=x+(vira*.10+u)*s;c=[(X-.030*s,y+.275*s),(X-.024*s-u*.10*s,y+.405*s-abs(u)*.18*s),(X+.024*s-u*.10*s,y+.405*s-abs(u)*.18*s),(X+.030*s,y+.275*s)];cheio(c,'#8A5A12',1.4,.95,.02,.03)
def mecha(x,y,s,a,compr,n=6,abre=.13,lado=1,larg=.052):# cabelo que o vento leva: a = para onde
    for i in range(n):
        g=a+(i-(n-1)/2)*abre;q=compr*(1-.07*abs(i-(n-1)/2))*s;traco(torto(curva([(x,y),(x+q*.45*math.cos(g+.34*lado),y+q*.45*math.sin(g+.34*lado)),(x+q*.80*math.cos(g+.02*lado),y+q*.80*math.sin(g+.02*lado)),(x+q*math.cos(g+.10*lado),y+q*math.sin(g+.10*lado))],5),.004),CAB,larg*max(s,.8),.92,2,.004)
def cabeleira(x,y,s,a,compr=1.30,n=7,parte=0):# o cabelo comprido, inteiro no vento: mechas que ondulam juntas, cada uma um feixe de riscos que se junta na ponta
    c,z=math.cos(a),math.sin(a)
    for i in(range(n)if parte==0 else range(n-3,n)):
        v=.30-.105*i;q=compr*(1-.05*abs(i-(n-1)/2))*(1+.09*math.sin(i*2.4));R=lambda t,o=0.:(lambda h,w:(x+(h*c-w*z)*s,y+(h*z+w*c)*s))(t*q,-(v*(1+.22*t)+.10*math.sin(1.2+t*5.0+i*.18)*t**.8)+o*.085*(1-t**2.2))
        for o in(-1.,-.5,0,.5,1.):traco([R(j/11*(1-.10*abs(o)-.03*(i%2)),o)for j in range(12)],CAB if o else'#5B3A28',.058*max(s,.8),.93,1,.004)
def chiquinha(x,y,s,a,compr=.60,lado=1):mecha(x,y,s,a,compr,6,.12,lado);c=el(x,y,.050*s,.060*s,10);cheio(c,'#F0B21F',.3,.97,.02,.045);fio(c,'#C98A12',.024,.9,1)
def ela7(T,k,ped=-1.1,vira=.6,boca='sorri',maos=(None,None),sopra=math.pi,infla=.5,bolsa=None,cabeca=(-.02,5.06),r=.74,campa=False,frente=None):# pedalando: primeiro o que fica do lado de la
    u=T.u;s=r*u/.33;x,y=T(*cabeca);G=maos[0]or(.80,3.02,-.80)
    with limpo():braco7(T,k,G,-.40);mao7(*T(*G),s*.9)
    with limpo():perna7(T,k,ped+math.pi,-.20)
    with limpo():bici7(T,k,ped=ped)
    if bolsa:bolsa()
    with limpo():chiquinha(x-.22*s,y+.02*s,s,sopra-.36,.58,-1);vira<0 and chiquinha(x-.29*s,y-.05*s,s,sopra+.20,.62,1)
    with limpo():perna7(T,k,ped,.20)
    with limpo():figura(membro([T(-.24,4.2),T(-.08,4.62)],[.14*u,.14*u]),*COURO,.036*k);c=tronco7(T,k,infla=infla);[fio(torto(curva([T(-1.0-.50*infla+.05*i,3.35+.30*i),T(-.66-.2*infla,3.50+.30*i),T(-.40,3.44+.30*i)],5),.003),VERDE[0],.024*k,.75,1)for i in(0,1)];fio([T(-1.02,3.04),T(-.64,2.84),T(-.28,2.96)],CORAL[0],.060*k)
    with limpo():figura(curva([T(-.66,4.18),T(-.78,4.52),T(-.40,4.62),T(-.02,4.46),T(.07,4.20),T(-.24,4.12),T(-.66,4.18)],5),*CORAL,.044*k)
    with limpo():rosto7(x,y,s,vira,boca);capacete7(x,y,s,vira)
    if vira>=0:
        with limpo():chiquinha(x-.30*s,y-.06*s,s,sopra+.12,.62,1)
    with limpo():guidao7(T,k,campa=campa)
    if frente:frente()
    with limpo():
        p=braco7(T,k,maos[1]or(.80,3.02,.80),.42);mao7(*p,s*.95)
def mae7(T,k,ped=-1.1,vira=.6,boca='sorri',maos=(None,None),sopra=math.pi,cabeca=(-.14,5.42),r=.68,bone=True):# de vestido e cabelo comprido, na bicicleta que ja era dela
    u=T.u;s=r*u/.33;x,y=T(*cabeca);V=('#23786E','#3BA396');G=maos[0]or(.52,3.10,-.82)
    with limpo():braco7(T,k,G,-.40,(-.34,4.44),COURO,larg=(.15,.125,.10),a=.95,b=.92);mao7(*T(*G),s*.9)
    with limpo():perna7(T,k,ped+math.pi,-.20,nua=True,tenis=('#A93427','#E0543E'),larg=(.25,.19,.12))
    with limpo():bici7(T,k,VELHA,ped,True)
    with limpo():cestinha7(T,k)
    with limpo():cabeleira(x,y,s,sopra)
    with limpo():perna7(T,k,ped,.20,nua=True,tenis=('#A93427','#E0543E'),larg=(.25,.19,.12))
    P=[(-1.02,3.10),(-.98,3.66),(-.86,4.20),(-.56,4.62),(-.26,4.68),(-.02,4.46),(.0,4.04),(-.18,3.58),(-.22,3.20)];S_=[(-.94,3.42),(-.22,3.36),(.30,3.0),(.66,2.60),(.52,2.16),(.10,1.96),(-.34,2.10),(-.80,1.92),(-1.30,2.10),(-1.86,2.02),(-1.62,2.44),(-1.22,2.92)]
    with limpo():
        figura(membro([T(-.34,4.5),T(-.18,5.0)],[.13*u,.12*u]),*COURO,.036*k);a=curva([T(*p)for p in P]+[T(*P[0])],5);b=curva([T(*p)for p in S_]+[T(*S_[0])],5);figura(b,*V,.050*k,1.2);figura(a,*V,.050*k,1.1)
        with so(a,b):
            for i in range(40):c=T(-1.86+(i%7)*.40+(.20 if i//7%2 else 0),2.10+(i//7)*.42);fio([c]*2,'#F6D65A',.062*k,.97,2)
        for A1,B1 in(((-.60,3.10),(-.66,2.16)),((-.10,3.02),(.0,2.10)),((-1.0,2.96),(-1.32,2.22))):fio(torto(reta(T(*A1),T(*B1),7),.004),V[0],.026*k,.8,1)
        fio(reta(T(-.98,3.36),T(-.20,3.32),6),V[0],.056*k)
    with limpo():
        rosto7(x,y,s,vira,boca,True)
        if bone:capacete7(x,y,s,vira,('#8E3A2A','#F2ECDC'))
        else:
            for d in(-1,1):[traco(torto(curva([(x+vira*.05*s,y+s*(.36-.03*i)),(x+vira*.05*s+d*s*.17,y+s*(.33-.05*i)),(x+d*s*(.31+.01*i),y+s*(.12-.05*i))],7),.005),CAB,.075*max(s,.8),.9,2)for i in range(4)]
    with limpo():cabeleira(x-.16*s,y-.02*s,s,sopra,1.06,7,1);fio([(x-.31*s,y-.24*s)]*2,'#F0B21F',.085*s,.97)
    with limpo():guidao7(T,k,True)
    with limpo():
        p=braco7(T,k,maos[1]or(.52,3.10,.82),.42,(-.34,4.44),COURO,larg=(.15,.125,.10),a=.95,b=.92);mao7(*p,s*.95);figura(membro([T(-.36,4.56,.36),T(-.22,4.20,.44)],[.21*u,.23*u]),*V,.044*k)
# ---- a comida vista de cima, no tamanho das casas da lata (c = uma casa)
def arroz7(x,y,c,rot=0,alga=True):# bolinho de arroz: rot 0 = ponta para cima, 1 para a direita, 3 para a esquerda
    g=-rot*math.pi/2;R=lambda u,v:(x+(u*math.cos(g)-v*math.sin(g))*c,y+(u*math.sin(g)+v*math.cos(g))*c)
    P=[];Q_=[(0,1.40),(1.42,-1.34),(-1.42,-1.34)]
    for i in range(3):
        a,b,d=Q_[i-1],Q_[i],Q_[(i+1)%3];k=.24;p=(b[0]+(a[0]-b[0])*k,b[1]+(a[1]-b[1])*k);q=(b[0]+(d[0]-b[0])*k,b[1]+(d[1]-b[1])*k);P+=[((1-t)**2*p[0]+2*t*(1-t)*b[0]+t*t*q[0],(1-t)**2*p[1]+2*t*(1-t)*b[1]+t*t*q[1])for t in[j/6 for j in range(7)]]
        P+=[(q[0]+(d[0]+(b[0]-d[0])*k-q[0])*t,q[1]+(d[1]+(b[1]-d[1])*k-q[1])*t)for t in(.33,.66)]
    P=[R(*p)for p in P];cheio(P,'#FFFFFF',.5,.98,.035,.07);cheio(P,'#FFFFFF',1.7,.98,.035,.07)
    with so(P):
        for i in range(26):u=-1.2+(i*.618%1)*2.4;v=-1.25+(i*.382%1)*2.5;a=i*1.3;fio([R(u,v),R(u+.13*math.cos(a),v+.13*math.sin(a))],'#D3CCBC',.022,.75,1)
        cheio([R(*p)for p in((-1.5,-1.4),(1.5,-1.4),(1.5,-1.08),(-1.5,-1.12))],'#DAD2C2',g,.55,.05,.07)
    if alga:
        A_g=[R(*p)for p in((-.58,-1.50),(.58,-1.50),(.54,-.52),(-.54,-.52))]
        with so(P):cheio(A_g,'#2F5A40',g+1.2,.96,.030,.055);fio(torto(poli(A_g,4),.002),'#173524',.034);[fio([R(u,-1.35),R(u*.95,-.62)],'#6E9A78',.016,.7,1)for u in(-.26,.12)]
    traco(torto(P+P[:2],.003),'#7A705C',.046,.94,2,.003)
def tranca7(x,y,c,n,rot=0):# queijo trancado, n nos ao comprido: gomos que se cruzam
    g=rot*math.pi/2;R=lambda u,v:(x+(u*math.cos(g)-v*math.sin(g))*c,y+(u*math.sin(g)+v*math.cos(g))*c);a=n/2
    B=[R(-a+.17+(2*a-.34)*i/(n*6),(.86+.10*abs(math.sin(math.pi*i/6)))*k)for k,I in((1,range(n*6+1)),(-1,range(n*6,-1,-1)))for i in I];cheio(B,'#FBE8AE',g+.2,.94,.04,.075)
    for i in range(n):
        for d in(-1,1):
            u=-a+.5+i+(.25 if d<0 else-.25);G=[R(u+p*math.cos(d*.72)-q*math.sin(d*.72),d*.40+p*math.sin(d*.72)*1.0+q*math.cos(d*.72))for p,q in el(0,0,.66,.30,20)]
            with so(B):cheio(G,'#FFF4CE',g+d*.7,.93,.035,.06);fio(torto(G,.002),'#C9963A',.030,.9,2)
    traco(torto(B+B[:2],.003),'#A8742A',.048,.93,2,.003)
def biju7(x,y,c,rot=0):# canudo de biju: a emenda em espiral e as pontas abertas
    g=-rot*math.pi/2;R=lambda u,v:(x+(u*math.cos(g)-v*math.sin(g))*c,y+(u*math.sin(g)+v*math.cos(g))*c)
    P=[R(u,v)for u,v in((-1.36,-.40),(1.30,-.40),(1.44,0),(1.30,.40),(-1.36,.40),(-1.46,0))];cheio(P,'#E3AE58',g+.1,.93,.035,.065)
    with so(P):
        fio([R(-1.3,.17),R(1.25,.17)],'#F8DDA0',.050*c/.25,.75,1)
        for u in(-1.0,-.45,.10,.65):fio(torto(curva([R(u,-.42),R(u+.26,-.05),R(u+.44,.42)],4),.002),'#A9702A',.028,.9,1)
    fio(torto(poli(P,4),.003),'#8A5A1E',.044);e=[R(1.30+.13*math.cos(t),.33*math.sin(t))for t in[i/12*TAU for i in range(13)]];cheio(e,'#7A4A18',.3,.95,.02,.03);fio(e,'#8A5A1E',.022)
def melao7(x,y,c):# bolinha de melao, molhada
    P=el(x,y,.90*c,.90*c,26,0,TAU);cheio(P,'#F9A65A',.6,.92,.04,.07)
    with so(P):cheio(el(x+.30*c,y-.36*c,.62*c,.50*c,16),'#EE8436',.7,.55,.05,.07)
    traco(torto(P+P[:2],.003),'#CC6A1C',.046,.93,2,.003);fio([(x-.42*c+.30*c*math.cos(t),y+.22*c+.34*c*math.sin(t))for t in(1.5,1.9,2.3,2.7)],'#FFF0DC',.050*c/.25,.95)
ESMALTE=('#1F6F66','#6FC4B6','#23786E');MARINHO='#2A3A66'
def lata7(x,y,m,espacos,fundo='#F4F0E2',alt=.20):# a lata aberta, vista de cima e um pouco de frente: aro, espacos, as duas presilhas. m = quanto vale uma unidade do jogo; devolve onde fica a casa (espaco, coluna, linha)
    V=lambda u,v:(x+u*m,y-v*m);arr=lambda a,b,w,h,r:[V(a+sx*(w-r)+r*math.cos(t),b+sy*(h-r)-r*math.sin(t))for sx,sy,t0 in((1,-1,0),(-1,-1,1),(-1,1,2),(1,1,3))for t in[(t0+i/5)*math.pi/2 for i in range(6)]]
    pinta([V(-3.3,3.15+alt/m),V(4.25,3.15+alt/m),V(4.45,2.7+alt/m*.6),V(3.6,2.7+alt/m*.6)],'#6F9A58',.05,.045,.08,.80)
    F_=[V(-3.75,2.2),V(3.75,2.2),V(3.72,3.0+alt/m*.8),V(3.40,3.0+alt/m*1.25),V(-3.40,3.0+alt/m*1.25),V(-3.72,3.0+alt/m*.8)];A1=arr(0,-.03,3.80,3.0,.62)
    with limpo(F_,A1):
        cheio(F_,ESMALTE[2],.05,.93,.045,.08);fio(torto(poli(F_[1:]+F_[:1],8),.003),'#154F48',.050)
        cheio(A1,ESMALTE[1],.5,.92,.045,.08);traco(torto(A1+A1[:2],.004),MARINHO,.075,.95,2,.003)
    for X,Z,c,l,cor in espacos:
        P=arr(X,Z,c*.3+(.13 if len(espacos)==2 and l>4 else .05),l*.3+(.09 if l>4 else .05),.30)
        with limpo(P):
            cheio(P,cor or fundo,.2,.93,.045,.09)
            if not cor or cor==fundo:
                for i in range(int(c*l*.7)):u,v=V(X+random.uniform(-.9,.9)*c*.3,Z+random.uniform(-.92,.92)*l*.3);fio([(u,v)]*2,'#A79F8C',random.uniform(.010,.020),.8,1)
            fio(torto(P+P[:2],.003),ESMALTE[0],.042);fio([p for p in P if p[1]>y-(Z-l*.3+.3)*m],'#8FA39A',.030,.6,1)
    for u in(-2.1,2.1):
        P=[V(u-.55,2.62),V(u+.55,2.62),V(u+.50,3.0+alt/m*.95),V(u-.50,3.0+alt/m*.95)]
        with limpo(P):
            cheio(P,'#C9CDD0',.1,.95,.03,.05);fio([V(u-.40,2.74),V(u+.40,2.74)],'#F4F5F5',.030);fio(torto(poli(P,4),.002),'#6E757C',.040)
            for z in(.10,.32,.54):fio([V(u-.27,3.0+alt/m*z),V(u+.27,3.0+alt/m*z)],'#7E858C',.020)
        fio([V(u-.45,-3.05),V(u+.45,-3.05)],'#8E959C',.075)
    for a,b in((-3.45,2.72),(3.52,-2.72),(3.62,2.4)):fio(torto([V(a,b),V(a+.16,b+.12),V(a+.10,b+.24)],.003),'#3A2A22',.064,.92);fio([V(a+.08,b+.12),V(a+.10,b+.16)],'#A8542A',.026) # as lascas, com a ferrugem no meio
    return lambda e,c,l:V(espacos[e][0]+(c-espacos[e][2]/2)*.6,espacos[e][1]+(l-espacos[e][3]/2)*.6)
METADES=[(-1.8,0,5,8,None),(1.8,0,5,8,None)];PISTAS=[(0,-1.3,11,4,None),(0,1.3,11,4,None)];ASAS=[(-2.25,0,4,8,None),(0,0,3,8,None),(2.25,0,4,8,None)]
# ---- o ceu de agosto, a casa 27 e o recado da bicicleta
def nuvem7(x,y,s=1.,d=1):# a nuvem que corre: redonda na frente, puxada atras, chata embaixo. d = para que lado o vento sopra
    return[(u,max(v,y-.13*s))for u,v in nuvenzona(x,y,[(a*s*d,b*s,r*s)for a,b,r in((.42,-.02,.16),(.18,.09,.22),(-.10,.10,.18),(-.34,.01,.14),(-.54,-.04,.09),(-.72,-.07,.055))])]
def ceu7(y0,N=(),cor='#BADDF4',topo='#93C6EC'):# a mao vai de lado a lado e pula as nuvens, que ficam da cor do papel
    with so(*N,fora=True):pinta(ret(0,(1.98+y0)/2,2.62,(1.98-y0)/2),cor,.06,.085,.13,.64);pinta(ret(0,1.66,2.62,.36),topo,.03,.12,.13,.42)
    for c in N:fio(torto(c,.006),'#7FB2DC',.040,.80,1)
def sopro7(P,cor='#4F97CF',larg=.036):# o vento, que passa e enrola. k<0 sopra para a esquerda
    for x,y,k in P:h=abs(k);fio(torto(curva([(x,y),(x+.30*k,y+.05*h),(x+.62*k,y-.02*h),(x+.86*k,y+.05*h),(x+.90*k,y+.17*h),(x+.78*k,y+.21*h),(x+.71*k,y+.13*h),(x+.78*k,y+.08*h)],6),.004),cor,larg,.95,2)
def folhinha7(P):# folha solta, no ar
    for x,y,a in P:c=random.choice((('#A8641E','#E8A23C'),('#8E3A2A','#D9653C'),('#4F7A34','#93BE5A')));q=[(x+u*math.cos(a)-v*math.sin(a),y+u*math.sin(a)+v*math.cos(a))for u,v in curva([(-.10,0),(-.02,.045),(.09,0),(-.02,-.045),(-.10,0)],4)];cheio(q,c[1],a,.95,.025,.04);fio(q,c[0],.022);fio([(x-.15*math.cos(a),y-.15*math.sin(a)),(x+.06*math.cos(a),y+.06*math.sin(a))],c[0],.016,.9,1)
def chao7(y=-1.10,rua=(-1.62,.23)):# a grama do outro lado, o meio-fio e a rua
    pinta(ret(0,(y-1.95)/2,2.6,(y+1.95)/2),'#B7DB8C',.05,.07,.13,.80);traco(torto(reta((-2.6,y),(2.6,y),40),.008),'#5A9E43',.06,.88,2)
    if rua:
        v,b=rua
        with limpo(ret(0,v,2.7,b)):
            pinta(ret(0,v,2.7,b),'#B3B6BE',.03,.06,.13,.90);traco(torto(reta((-2.6,v-b),(2.6,v-b),40),.006),'#7C828E',.05,.85,2);traco(torto(reta((-2.6,v+b+.03),(2.6,v+b+.03),40),.006),'#E9DFC9',.075,.95,2);traco(torto(reta((-2.6,v+b-.02),(2.6,v+b-.02),40),.006),'#7C828E',.032,.85,1)
            for i in range(7):u=-2.30+i*.76;cheio([(u,v-.022),(u+.40,v-.022),(u+.43,v+.022),(u+.03,v+.022)],'#FFFBEA',.02,.97,.022,.035)
def placa7(x,y,h,t='27'):# cada numero no seu quadradinho azul: na porta os dois estao escritos, no cadeado estao em branco
    w=h*1.02
    for i,k in enumerate(t):
        P=ret(x+(i-(len(t)-1)/2)*w,y,w*.45,h*.66);cheio(P,'#3B86A6',.3,.97,.03,.05);fio(torto(poli(P,4),.002),'#1D4A5E',.040)
        if k!=' ':escreve(k,x+(i-(len(t)-1)/2)*w,y,h*.92,'#FFFDF4',.050)
def cadeado7(x,y,s=1.):# de numeros, do tamanho de uma pessoa; y = o chao
    A1=[(x+.26*s*math.cos(t),y+.80*s+.32*s*math.sin(t))for t in[i/16*math.pi for i in range(17)]];A1=[(x+.26*s,y+.62*s)]+A1+[(x-.26*s,y+.62*s)]
    with limpo():traco(A1,'#767E88',.13*s,.95,2,.002);traco([(u-.012,v+.012)for u,v in A1],'#DDE2E7',.040*s,.90,1,.002)
    P=arredonda(x,y+.39*s,.43*s,.41*s,.10*s)
    with limpo(P):
        cheio(P,'#F2C04C',.5,.95,.035,.06)
        with so(P):cheio(ret(x,y+.01*s,.5*s,.07*s),'#C98F2A',.2,.75,.04,.06);fio([(x-.34*s,y+.755*s),(x+.30*s,y+.755*s)],'#FFF0B8',.032*s,.9,1)
        fio(torto(P+P[:2],.003),'#8A5A12',.055*s);placa7(x,y+.39*s,.30*s,'  ')
        for d in(-1,1):
            for v in(-1,1):u=x+d*.155*s;z=y+.39*s+v*.275*s;fio([(u-.062*s,z-v*.022*s),(u,z+v*.030*s),(u+.062*s,z-v*.022*s)],'#7A4A10',.040*s)
def arredonda(x,y,a,b,r):return[(x+sx*(a-r)+r*math.cos(t),y+sy*(b-r)+r*math.sin(t))for sx,sy,t0 in((1,1,0),(-1,1,1),(-1,-1,2),(1,-1,3))for t in[(t0+i/5)*math.pi/2 for i in range(6)]]
def casa7(x,y,s=1.,quem=True):# a casa amarela da Bia, vista um pouco de lado; y = o chao
    global COURO
    R=lambda *P:[(x+a*s,y+b*s)for a,b in P];F_=R((-.62,0),(.50,0),(.50,.90),(-.62,.90));L_=R((.50,0),(.78,.05),(.78,.85),(.50,.90))
    with limpo(F_,L_):
        cheio(F_,'#F8D24A',.4,.93,.045,.08);cheio(L_,'#DFAE30',1.2,.93,.04,.07);fio(torto(poli(L_,6),.003),'#B97F14',.046);fio(torto(poli(F_,8),.004),'#B97F14',.050)
        T_=R((-.76,.86),(.55,.86),(.40,1.30),(-.56,1.30));U_=R((.55,.86),(.90,.80),(.40,1.30));cheio(U_,'#8E2F20',.9,.93,.04,.07);cheio(T_,'#CF5840',.06,.94,.045,.08);[fio(torto(reta(*R((-.72+.055*k,.97+.11*k),(.51-.040*k,.97+.11*k)),12),.003),'#8E2F20',.026,.85,1)for k in range(3)];fio(torto(poli(U_,6),.003),'#74241A',.044);fio(torto(poli(T_,8),.004),'#8E2F20',.052)
        D_=R((-.54,0),(.02,0),(.02,.76),(-.54,.76));cheio(D_,'#B9743C',1.55,.95,.04,.07);[fio(R((u,.04),(u,.72)),'#8E5A2E',.020,.8,1)for u in(-.40,-.26,-.12)];fio(torto(poli(D_,6),.003),'#6B3A1C',.050);placa7(x-.26*s,y+.47*s,.245*s);fio(R((-.055,.20),(-.055,.21)),'#F6D65A',.055*s,.97)
        J=R((.08,.32),(.45,.32),(.45,.76),(.08,.76));cheio(J,'#FFF6DC',.4,.98,.04,.07)
        if quem:
            with so(J):COURO=['#6E4128','#A5714C'];rosto7(x+.265*s,y+.525*s,.40*s,-.2);[fio(torto(el(x+.265*s+.148*s*math.cos(a),y+(.545+.138*math.sin(a))*s,.030*s,.030*s,10),.002),'#221611',.050,.92,2)for a in[-.35+i*.32 for i in range(13)]];COURO=[PELE,FUNDO]
        fio(torto(poli(J,5),.002),'#6B3A1C',.040);cheio(R((.05,.21),(.48,.21),(.48,.30),(.05,.30)),'#B9743C',.1,.95,.03,.05)
        for u,c in((.10,'#E0527A'),(.20,'#8E63C0'),(.33,'#F0863A'),(.43,'#E0527A')):fio([(x+u*s,y+.33*s)]*2,c,.070*s,.96)
def risca7(x,y,a,b):# assim nao
    for d in(-1,1):traco(torto(reta((x-d*a,y+b),(x+d*a,y-b),12),.006),'#E03A2A',.085,.95,2,.004)
def tras7(x,y,s,tomba=0.,esq=(),dire=(),boca='ri',vira=.35,asas=None,mao_=None,sopra=0.):# a bicicleta vista de tras, com a lata atravessada no bagageiro: e daqui que se ve para que lado ela pende. y = onde a roda pisa
    c,z=math.cos(tomba),math.sin(tomba);R=lambda a,b:(x+(a*c-b*z)*s,y+(a*z+b*c)*s);q=lambda *P:[R(*p)for p in P];k=max(.55,s/.24);u=s
    with limpo():fio(curva(q((-1.30,3.52),(-.8,3.70),(.8,3.70),(1.30,3.52)),5),'#7C8490',.045*k)
    for d,J,P in((-1,(-.92,2.20),(-.52,1.55)),(1,(.80,1.75),(.52,.62))):
        with limpo():figura(membro([R(d*.30,2.95),R(*J),R(P[0],P[1]+.22)],[w*u for w in(.30,.27,.19)]),*JEANS,.036*k);fio(q((P[0]-.26,P[1]),(P[0]+.26,P[1])),'#33333C',.07*k);fio(q((P[0]-.16,P[1]+.14),(P[0]+.20,P[1]+.14)),'#C8352B',.105*k)
    with limpo():
        W=[R(.19*math.cos(t),1+1.0*math.sin(t))for t in[i/26*TAU for i in range(27)]];cheio(W,'#4A4A54',tomba+1.57,.95,.03,.05);fio(W,'#26262E',.040*k);[fio(q((o*.4,.25),(o,1.0),(o*.4,1.75)),'#8A8A96',.016*k,.8,1)for o in(-.07,.07)]
        for d in(-1,1):tubo(q((d*.25,1.0),(d*.13,2.35)),*NOVA,.050*k)
    with limpo():
        t_=curva(q((-.62,2.95),(-.74,3.55),(-.78,4.20),(-.45,4.48),(.45,4.48),(.78,4.20),(.74,3.55),(.62,2.95),(-.62,2.95)),4);figura(t_,*VERDE,.040*k,1.2+tomba);fio(q((-.74,3.62),(.74,3.62)),CORAL[0],.060*k)
    for d in(-1,1):
        with limpo():
            if mao_ and d==mao_[0]:p=mao_[1];figura(membro([R(d*.62,4.20),((R(d*.62,4.2)[0]+p[0])/2+d*.10*u,(R(0,4.2)[1]+p[1])/2-.14*u),p],[w*u for w in(.24,.22,.16)]),*CORAL,.036*k);mao7(*p,u*2.2)
            else:figura(membro([R(d*.66,4.20),R(d*1.34,3.98),R(d*1.12,3.50)],[w*u for w in(.24,.23,.17)]),*CORAL,.036*k);fio(q((d*1.02,3.50),(d*1.42,3.42)),'#33333C',.075*k)
    hx_,hy_=R(0,5.28);g=u*.80/.33
    with limpo():[chiquinha(hx_+d*.33*g,hy_+.0*g,g,(sopra if sopra else(0 if d>0 else math.pi))+tomba-d*.30*(not sopra),.52,d)for d in(-1,1)]
    with limpo():rosto7(hx_,hy_,g,vira,boca,orelha=False);capacete7(hx_,hy_+.02*g,g*.98,vira*.5)
    with limpo():
        for d in(-1,1):fio(q((d*.24,1.06),(d*.60,2.20)),'#6B7480',.034*k)
        if asas:[asa7(*R(d*1.45,2.72),a*s,d,tomba)for d,a in zip((-1,1),asas)]
    B=q((-1.62,2.24),(1.62,2.24),(1.70,2.92),(-1.70,2.92));I_=q((-1.70,2.92),(1.70,2.92),(1.52,3.24),(-1.52,3.24))
    with limpo(B,I_):
        cheio(I_,'#FBF3DF',tomba,.95,.03,.05);fio(torto(poli(I_,6),.002),ESMALTE[0],.034*k)
        for d,F_ in((-1,esq),(1,dire)):
            for a,b,t,e in F_:comidinha7(*R(d*a,3.10+b),e*s,t,tomba)
        cheio(B,ESMALTE[1],tomba+.05,.95,.035,.06);fio(torto(poli(B,8),.003),ESMALTE[0],.048*k);fio(q((0,2.94),(0,3.22)),ESMALTE[0],.040*k)
        for d in(-1,1):fio(q((d*.95,3.0),(d*.95,2.58)),'#8E959C',.085*k);fio(q((d*.95,2.96),(d*.95,2.64)),'#E3E6E8',.040*k)
def comidinha7(x,y,e,t,g=0.):# a mesma comida, miudinha, aparecendo por cima da beirada
    if t=='arroz':
        P=[(x+(u*math.cos(g)-v*math.sin(g))*e,y+(u*math.sin(g)+v*math.cos(g))*e)for u,v in curva([(0,.95),(.42,.30),(.72,-.25),(0,-.32),(-.72,-.25),(-.42,.30),(0,.95)],3)];cheio(P,'#FFFFFF',.4,.98,.03,.05);cheio([(x+(u*math.cos(g)-v*math.sin(g))*e,y+(u*math.sin(g)+v*math.cos(g))*e)for u,v in((-.30,-.34),(.30,-.34),(.28,.18),(-.28,.18))],'#2F5A40',g,.97,.03,.045);fio(P,'#7A705C',.030)
    else:P=el(x,y+.06*e,.40*e,.40*e,16);cheio(P,'#F9A65A',.4,.95,.03,.05);fio(P,'#CC6A1C',.032)
def asa7(x,y,s,d,g=0.):# de passaro: tres carreiras de penas
    R=lambda a,b:(x+(d*a*math.cos(g)-b*math.sin(g))*s,y+(d*a*math.sin(g)+b*math.cos(g))*s)
    P=curva([R(*p)for p in((0,-.25),(.0,.35),(.55,.95),(1.35,1.35),(2.30,1.42),(2.62,1.20),(2.30,.95),(2.38,.62),(1.98,.50),(1.95,.18),(1.50,.16),(1.40,-.12),(.92,-.05),(.70,-.28),(0,-.25))],5);cheio(P,'#FFFFFF',.5,.98,.035,.06);cheio(P,'#E9F2FA',.9+d*.5,.5,.06,.05)
    for A1 in((( .30,.50),(1.05,.62),(1.90,.98)),((.25,.15),(.85,.24),(1.50,.55)),((.60,.92),(1.3,1.05),(2.05,1.22))):fio(curva([R(*p)for p in A1],5),'#8FA6C8',.022,.85,1)
    fio(P,'#5E7BA6',.040)
# ---- a volta: a lata no canto, a bolsa de lona, quem espera no portao
def lata_canto():# fechada, no canto de sempre: e ali que o jogo pinta com a cor da lancheira (Papelaria.cartao). So ela pode ser verde naquele pedaco
    x,y=-1.935,-1.115;R=lambda *P:[(x+a*.93,y+b)for a,b in P]
    F_=R((-.265,.0),(.265,.0),(.295,.05),(.295,.265),(-.295,.265),(-.295,.05));T_=R((-.295,.265),(.295,.265),(.255,.50),(.225,.525),(-.225,.525),(-.255,.50))
    fio(R((-.24,-.025),(.36,-.02)),'#A5957E',.060,.75)
    with limpo(F_,T_):
        cheio(F_,'#2F8F84',.1,.95,.030,.05);cheio(T_,'#4FA99D',.1,.95,.030,.05);fio(torto(poli(T_,4),.002),'#1F6F66',.036);fio(torto(poli(F_,4),.002),'#1F6F66',.044)
        fio(R((-.20,.31),(.20,.31),(.18,.47),(-.18,.47),(-.20,.31)),'#2F8F84',.016,.8,1);fio(R((-.295,.185),(.295,.185)),MARINHO,.030)
        for u in(-.150,.150):
            c=R((u-.055,.085),(u+.055,.085),(u+.055,.245),(u-.055,.245))
            with limpo(c,r=1.4):cheio(c,'#D9D2C8',.2,.98,.02,.03);fio(c+c[:1],'#77716A',.022)
        for a,b in((-.262,.035),(.235,.48),(.27,.12)):fio(R((a,b),(a+.02,b+.02)),'#3A2A22',.032)
def bolsa7(T,k=1.):# de lona, no bagageiro, com a aba e o cadeado
    q=lambda *P:[T(*p)for p in P];P=curva(q((-2.30,2.36,.40),(-.98,2.36,.40),(-.90,1.40,.52),(-1.12,1.04,.52),(-2.08,1.02,.52),(-2.36,1.36,.52),(-2.30,2.36,.40)),3);A1=q((-2.34,2.52,-.30),(-.96,2.52,-.30),(-.92,2.44,.40),(-.92,1.86,.60),(-1.62,1.70,.62),(-2.34,1.84,.60),(-2.38,2.44,.40))
    with limpo(P,A1):
        cheio(P,'#C9B07A',.4,.94,.035,.06);fio(P,'#6E5426',.044*k);cheio(A1,'#E6D3A2',.2,.96,.032,.055);fio(torto(poli(A1,4),.002),'#6E5426',.040*k);fio(q((-2.34,2.44,.40),(-.94,2.44,.40)),'#B39A62',.024*k,.8,1)
        for a in(-2.02,-1.22):fio(q((a,2.42,.42),(a,1.52,.62)),CORAL[0],.060*k)
        c=q((-1.76,1.74,.66),(-1.48,1.74,.66),(-1.48,1.44,.66),(-1.76,1.44,.66));fio(curva(q((-1.70,1.72,.66),(-1.62,1.92,.66),(-1.54,1.72,.66)),4),'#767E88',.028*k);cheio(c,'#F2C04C',.2,.97,.02,.035);fio(c+c[:1],'#8A5A12',.026*k)
def mae_longe(x,y,h,mao_=(.30,1.08),sopra=-1):# pequenininha, com a mao no ar; y = onde pisa, h = o tamanho dela
    k=max(.5,h/.9)
    with limpo():
        for i in range(6):v=.93-.055*i;fio(torto(curva([(x,y+v*h),(x+sopra*.17*h,y+(v-.02)*h),(x+sopra*(.34+.03*(i%3))*h,y+(v-.07+.03*math.sin(i*2))*h),(x+sopra*(.50+.04*(i%2))*h,y+(v-.10)*h)],5),.002),CAB,.055*k)
    with limpo():
        for d in(-1,1):fio([(x+d*.07*h,y+.24*h),(x+d*.075*h,y+.03*h)],PELE,.045*k);fio([(x+d*.075*h,y+.01*h),(x+d*.13*h,y+.01*h)],'#A93427',.040*k)
        o=(x+.09*h,y+.62*h);m=(x+mao_[0]*h,y+mao_[1]*h);fio(curva([o,((o[0]+m[0])/2+.05*h,(o[1]+m[1])/2-.03*h),m],5),PELE,.046*k)
        for g in(.35,.85,1.35,1.85,2.45):fio([m,(m[0]+.085*h*math.cos(g),m[1]+.085*h*math.sin(g))],PELE,.022*k)
        fio(curva([(x-.09*h,y+.62*h),(x-.20*h,y+.50*h),(x-.11*h,y+.42*h)],5),PELE,.042*k)
        P=[(x-.08*h,y+.67*h),(x+.08*h,y+.67*h),(x+.11*h,y+.48*h),(x+.25*h,y+.20*h),(x-.25*h,y+.20*h),(x-.11*h,y+.48*h)];cheio(P,'#3BA396',1.2,.95,.024,.04);[fio([(x+a*h,y+b*h)]*2,'#F6D65A',.022*k)for a,b in((-.03,.56),(.05,.46),(-.08,.38),(.04,.33),(-.14,.27),(.13,.26),(-.01,.25))];fio(torto(poli(P,4),.002),'#23786E',.030*k)
    with limpo():
        P=el(x,y+.82*h,.145*h,.150*h,20);cheio(P,COURO[1],.3,.92,.025,.04);fio(P,COURO[0],.026*k)
        for d in(-1,1):fio([(x+.02*h+d*.05*h,y+.835*h)]*2,'#2A1B14',.030*k);fio(torto(curva([(x,y+.975*h),(x+d*.09*h,y+.95*h),(x+d*.145*h,y+.86*h)],5),.002),CAB,.050*k)
        fio([(x+.02*h+.058*h*math.cos(g),y+.785*h+.040*h*math.sin(g))for g in[math.pi*1.05+i/8*math.pi*.9 for i in range(9)]],'#D8432F',.024*k)
def portao7(x,y,s):# o de casa, aberto; y = o chao
    with limpo():
        for d in(-1,1):P=ret(x+d*.50*s,y+.40*s,.09*s,.42*s);cheio(P,'#D69A6C',.1,.95,.028,.05);fio(torto(poli(P,4),.002),'#8E5A3A',.034*max(s,.8));fio([(x+d*.50*s-.12*s,y+.85*s),(x+d*.50*s+.12*s,y+.85*s)],'#8E5A3A',.055*s)
        for d in(-1,1):
            for i in range(4):u=x+d*(.41-.055*i)*s;fio([(u,y+(.04+.02*i)*s),(u,y+(.66-.03*i)*s)],'#2F6C86',.022*max(s,.8),.95,1)
            for v in(.14,.52):fio([(x+d*.42*s,y+v*s),(x+d*.23*s,y+(v+.02)*s)],'#2F6C86',.022*max(s,.8),.95,1)
def arvore7(x,y,s=1.,d=1):# o vento empurra a copa para o lado d
    with limpo():fio(curva([(x,y),(x+.03*d*s,y+.42*s),(x+.12*d*s,y+.80*s)],6),'#8A5A2E',.115*s);fio(curva([(x+.04*d*s,y+.50*s),(x+.24*d*s,y+.76*s)],4),'#8A5A2E',.055*s)
    c=[(u,v)for u,v in nuvenzona(x+.20*d*s,y+1.10*s,[(-.26*d*s,-.04*s,.26*s),(.0,.12*s,.33*s),(.30*d*s,.02*s,.27*s),(.52*d*s,-.08*s,.17*s),(.10*d*s,-.14*s,.26*s)])]
    with limpo(c):
        cheio(c,'#7DB856',.5+.2*d,.92,.045,.08)
        with so(c):cheio(el(x+.10*d*s,y+.92*s,.62*s,.20*s,20),'#4F9440',.4,.55,.05,.07);[fio(curva([(x+(a-.10)*d*s,y+b*s),(x+a*d*s,y+(b+.05)*s),(x+(a+.12)*d*s,y+(b+.02)*s)],4),'#A9D67E',.030,.85,1)for a,b in((-.05,1.30),(.25,1.24),(.48,1.10),(.05,1.12))]
        fio(torto(c,.005),'#4A8A3A',.046)
def casa_longe7(x,y,s):# a casa dela, la no fim da rua
    P=ret(x,y+.36*s,.42*s,.36*s);cheio(P,'#FFF3D6',.3,.95,.035,.06);fio(torto(poli(P,5),.003),'#B08A50',.034);P=[(x-.54*s,y+.70*s),(x+.54*s,y+.70*s),(x+.34*s,y+1.04*s),(x-.34*s,y+1.04*s)];cheio(P,'#E08A4A',.1,.95,.035,.06);fio(torto(poli(P,5),.003),'#A8541E',.036)
    P=ret(x-.05*s,y+.40*s,.17*s,.15*s);cheio(P,'#FFFDF4',.3,.98,.03,.05);[fio([(x-.05*s+d*.15*s,y+.54*s),(x-.05*s+d*.06*s,y+.44*s),(x-.05*s+d*.15*s,y+.30*s)],'#E0543E',.040)for d in(-1,1)];fio(torto(poli(P,4),.002),'#7B4A2A',.030)
def passarada7(P,cor='#5B4A6A'):
    for x,y,k in P:fio(curva([(x-.13*k,y+.05*k),(x-.05*k,y+.06*k),(x,y),(x+.06*k,y+.075*k),(x+.14*k,y+.05*k)],5),cor,.026*k**.5,.95,2)
def gaivota7(P):
    for x,y,k in P:fio(curva([(x-.13*k,y+.02*k),(x-.07*k,y+.07*k),(x,y),(x+.07*k,y+.07*k),(x+.13*k,y+.02*k)],5),'#5E7BA6',.028,.95,2)
def pipa7(x,y,a,b,d=-1,rabo=1.1,cores=('#D9432F','#F2B838','#3F86BE','#F6E9C8')):# de papel de seda, deitada no vento: ponta para um lado, rabiola para o outro (d)
    C,E,S,I=(x-d*a,y),(x+d*a*.86,y+.02),(x,y+b),(x,y-b);R=curva([E,(E[0]+d*rabo*.30,y+.10),(E[0]+d*rabo*.62,y-.05),(E[0]+d*rabo,y+.07)],7)
    with limpo():
        fio(torto(R,.002),'#5B4636',.024,.95,2)
        for i in(4,9,14,19):
            u,v=R[i]
            for o in(-1,1):q=[(u,v),(u+o*.035+d*.05,v+o*.10),(u-o*.01+d*.09,v+o*.075)];cheio(q,cores[(i//5)%3],.6,.96,.022,.035);fio(q+q[:1],'#5B4636',.012,.8,1)
    with limpo([C,S,E,I]):
        for T_,k in(((C,S,(x,y)),0),((S,E,(x,y)),1),((E,I,(x,y)),2),((I,C,(x,y)),3)):cheio(list(T_),cores[k],.5+k,.95,.032,.055)
        fio([C,E],'#5B4636',.028);fio([S,I],'#5B4636',.028);fio(torto(poli([C,S,E,I],5),.002),'#5B2A1C',.042)
    return(x-d*a*.30,y)
def catavento7(x,y,r,gira=.3,cores=('#D9432F','#F2B838','#3F86BE','#5A9E43'),cabo=None):# de papel dobrado: cada pa comeca onde a outra acaba
    if cabo:tubo([cabo,(x,y)],'#8E5A2E','#D9A066',.050)
    for i in range(4):
        g=gira+i*TAU/4;R=lambda u,v:(x+(u*math.cos(g)-v*math.sin(g))*r,y+(u*math.sin(g)+v*math.cos(g))*r);P=curva([R(0,0),R(.52,.02),R(1.0,.10),R(.86,.52),R(.52,.62),R(.30,.40),R(0,0)],4)
        with limpo(P):cheio(P,cores[i],g,.95,.030,.05);cheio(curva([R(0,0),R(.52,.02),R(1.0,.10),R(.60,.24),R(0,0)],4),'#FFFDF4',g,.55,.04,.05);fio(torto(P,.002),'#4A2C18',max(.018,min(.034,.09*r)))
    c=el(x,y,.12*r,.12*r,10);cheio(c,'#F6D65A',.3,.97,.02,.04);fio(c,'#8A5A12',.022)
def fundo7(N,sopra=(),rua=(-1.62,.23)):folha7();ceu7(-1.10,N);sopro7(sopra);chao7(rua=rua)
def rua27(x=1.68,s=.86):casa7(x,-1.14,s);cadeado7(x-.965,-1.33,.76)
def menino7(x,y,s,vira=-.35):# pulando, de bracos para cima; y = meio da cabeca
    q=lambda *P:[(x+a*s,y+b*s)for a,b in P]
    with limpo():
        for d,J,P in((-1,(-.34,-1.06),(-.20,-1.40)),(1,(.30,-1.16),(.40,-1.50))):figura(membro(q((d*.11,-.90),J,P),[.095*s,.085*s,.070*s]),*COURO,.040);S=q((P[0]-.10,P[1]-.10),(P[0]+.15,P[1]-.10),(P[0]+.13,P[1]+.0),(P[0]+.04,P[1]+.06),(P[0]-.09,P[1]+.06));cheio(S,'#FFFDF6',.2,.95,.025,.04);fio(S+S[:1],'#3A3A44',.040);fio(q((P[0]-.09,P[1]+.10),(P[0]+.07,P[1]+.10)),'#FFFDF6',.060)
    with limpo():figura(q((-.21,-.80),(.21,-.80),(.30,-1.10),(.06,-1.12),(.0,-.98),(-.08,-1.10),(-.32,-1.04)),'#4A4038','#8A7B6A',.040)
    with limpo():
        P=curva(q((-.17,-.36),(.17,-.36),(.25,-.60),(.24,-.88),(-.24,-.88),(-.25,-.60),(-.17,-.36)),4);figura(P,'#2F6FA8','#8DBBE6',.044,1.2)
        with so(P):[fio(q((-.3,v),(.3,v)),'#FFFDF4',.045*s,.95,2)for v in(-.56,-.70)]
        fio(P,'#2F6FA8',.040)
    for d,M in((-1,(-.56,.46)),(1,(.50,.56))):
        with limpo():figura(membro(q((d*.17,-.44),(d*.47,-.14),M),[.080*s,.070*s,.055*s]),*COURO,.038);m=q(M)[0];[fio([m,(m[0]+.11*s*math.cos(g),m[1]+.11*s*math.sin(g))],PELE,.030)for g in(.55,1.05,1.57,2.1,2.7)]
    with limpo():
        for i in range(11):a=.25+i*.265;fio(torto(curva([(x+.26*s*math.cos(a),y+.26*s*math.sin(a)),(x+.40*s*math.cos(a+.05),y+.42*s*math.sin(a+.05)),(x+.50*s*math.cos(a-.06),y+.54*s*math.sin(a-.06))],4),.002),'#8A5A2B',.062*s+.012,.93,2)
        rosto7(x,y,s,vira,'ri');[fio(torto(curva([(x+.31*s*math.cos(a),y+.31*s*math.sin(a)),(x+.27*s*math.cos(a+.10),y+.21*s*math.sin(a+.10))],4),.002),'#8A5A2B',.060*s,.93,2)for a in(.55,.85,1.15,1.45,1.75,2.05,2.35,2.62)]
def vassoura7(p,q_,abre=.17,compr=.34):# de palha, usada de lanca: p = o cabo, q_ = onde comeca a palha
    g=math.atan2(q_[1]-p[1],q_[0]-p[0]);R=lambda u,v:(q_[0]+u*math.cos(g)-v*math.sin(g),q_[1]+u*math.sin(g)+v*math.cos(g))
    with limpo():tubo([p,q_],'#8E5A2E','#E0AE6C',.058)
    P=[R(-.06,-.045),R(-.06,.045),R(compr*.4,abre*.75),R(compr,abre),R(compr*1.04,0),R(compr,-abre),R(compr*.4,-abre*.75)]
    with limpo(P):
        cheio(P,'#EBC25E',g,.94,.03,.05);[fio(torto(reta(R(0,k*.05),R(compr*random.uniform(.93,1.06),k*abre),5),.003),'#B8842A',.022,.9,1)for k in(-.95,-.65,-.35,-.05,.25,.55,.9)];fio(torto(poli(P,3),.003),'#8A5A1E',.030)
        for u in(.03,.10):fio([R(u,-.075-u*.5),R(u,.075+u*.5)],'#C8352B',.034)
def ceroula7(x,y,s,sopra=.14):# de bolinhas, no varal, cheia de vento
    P=curva([(x-.24*s,y),(x+.24*s,y),(x+(.40+sopra)*s,y-.30*s),(x+(.42+sopra*1.8)*s,y-.60*s),(x+(.14+sopra*1.8)*s,y-.64*s),(x+(.02+sopra)*s,y-.38*s),(x+(-.12+sopra*1.8)*s,y-.66*s),(x+(-.40+sopra*1.8)*s,y-.62*s),(x+(-.38+sopra)*s,y-.30*s),(x-.24*s,y)],4)
    with limpo(P):
        cheio(P,'#FFFFFF',.4,.98,.03,.05)
        with so(P):[coracao(x+a*s,y+b*s,.045*s,'#E0527A','#E0527A')for a,b in((-.14,-.16),(.16,-.14),(.34,-.40),(-.14,-.42),(.06,-.28),(.44,-.54),(-.08,-.60))];fio([(x-.26*s,y-.05*s),(x+.26*s,y-.05*s)],'#8DBBE6',.040*s)
        fio(torto(P,.003),'#7F8FB0',.034)
def meia7(x,y,s,cor=('#C8352B','#FFFDF4'),g=0.):# listrada
    R=lambda u,v:(x+(u*math.cos(g)-v*math.sin(g))*s,y+(u*math.sin(g)+v*math.cos(g))*s);P=curva([R(*p)for p in((-.07,0),(.07,0),(.08,-.26),(.24,-.36),(.22,-.47),(.02,-.46),(-.08,-.36),(-.07,0))],4)
    with limpo(P):
        cheio(P,cor[1],.3+g,.97,.026,.045)
        with so(P):[fio([R(-.12,v),R(.12,v)],cor[0],.050*s,.95,1)for v in(-.03,-.13,-.23)];fio([R(.17,-.30),R(.24,-.50)],cor[0],.10*s,.95,1)
        fio(torto(P,.002),'#5B4636',.026)
def camisa7(x,y,s,cor=('#C98A12','#F7CF55')):# pendurada pela barra, de cabeca para baixo
    P=[(x-.24*s,y),(x+.24*s,y),(x+.32*s,y-.42*s),(x+.52*s,y-.34*s),(x+.58*s,y-.52*s),(x+.30*s,y-.66*s),(x+.14*s,y-.62*s),(x-.02*s,y-.66*s),(x-.24*s,y-.58*s),(x-.36*s,y-.44*s),(x-.24*s,y-.34*s)]
    with limpo(P):figura(P,*cor,.036,1.2,.9)
def pedido_7_metades():# o veleiro navega numa das metades; na outra, comida que pesa igual
    fundo7([nuvem7(-1.90,1.62,.60),nuvenzona(1.44,1.0,[(-.46,.02,.56),(-.10,.18,.60),(.34,.16,.62),(.60,-.02,.50),(-.05,-.20,.55),(.44,-.24,.50)])],((-1.02,1.60,.85),(.50,.16,.55)))
    m=.368;c=.6*m;q=lata7(-1.02,.16,m,[METADES[0][:4]+('#F4F0E2',),METADES[1][:4]+('#BFE1F5',)])
    for a in range(3):u,v=q(1,.25,6.75+.45*a);fio(torto([(u+i*c*4.5/16,v+.020*math.sin(i*1.5+a*2))for i in range(17)],.002),'#5FA3D6',.034,.9,1)
    gaivota7([(*q(1,.95,1.2),.8),(*q(1,4.2,2.0),.7)]);u,v=q(1,2.5,.95);fio([(u,v),q(1,2.5,.25)],'#7B4A2A',.026);P=[(u,v+.17),(u-.20,v+.11),(u,v+.05)];cheio(P,'#E0432F',.2,.97,.025,.04);fio(P,'#A62A1C',.022)
    with limpo():arroz7(*q(1,2.5,2.5),c)
    with limpo():tranca7(*q(1,2.5,5.0),c,5)
    with limpo():biju7(*q(1,2.5,6.5),c)
    with limpo():arroz7(*q(0,1.5,1.5),c,3);melao7(*q(0,4,1),c)
    with limpo():arroz7(*q(0,3.5,4.5),c,1);melao7(*q(0,1,5),c)
    with limpo():biju7(*q(0,2.5,7.5),c)
    tras7(1.02,.40,.200,.30,((.62,.10,'arroz',1.),(1.22,.04,'melao',1.)),(),'triste');risca7(1.00,.80,.36,.40)
    tras7(1.98,.38,.200,0,((.85,.08,'arroz',1.05),),((.85,.08,'arroz',1.05),),'sorri');coracao(1.52,1.60,.085)
    folhinha7(((-1.16,1.44,.4),(.56,.02,-.5),(2.30,.10,.7)));rua27()
def pedido_7_pistas():# a pipa de arroz na pista de cima; a de verdade voa igual, com a rabiola para o mesmo lado
    folha7();ceu7(-1.16,[nuvem7(-2.05,1.66,.55,-1),nuvem7(.98,1.70,.50,-1),nuvem7(2.05,.95,.80,-1)]);sopro7(((.42,1.10,-.55),(1.14,.32,-.60)));chao7(-1.16,(-1.72,.18))
    k=pipa7(-.78,1.47,.40,.27,-1,1.05)
    m=.368;c=.6*m;q=lata7(-1.02,-.10,m,[PISTAS[0][:4]+('#BFE1F5',),PISTAS[1][:4]+('#F4F0E2',)])
    with limpo():arroz7(*q(0,5.5,1.9),c,3)
    with limpo():arroz7(*q(0,8.5,1.9),c,1)
    with limpo():biju7(*q(0,2.5,1.9),c,2)
    for a,b in((.55,.9),(.35,1.9),(.55,2.9)):u,v=q(0,a,b);w=q(0,1.0,1.9);fio([(u,v),(u+(w[0]-u)*.45,v+(w[1]-v)*.45)],'#A9702A',.026)
    with limpo():tranca7(*q(1,4,1),c,4)
    with limpo():melao7(*q(1,4,3),c)
    h=(.90,1.16);tras7(1.52,.18,.232,0,((.85,.08,'arroz',1.05),),((.48,.02,'melao',.92),(1.20,.02,'melao',.92),(.84,.46,'melao',.92)),'sorri',-.4,None,(-1,h),math.pi-.15)
    fio(curva([k,(-.05,1.38),(.50,1.24),h],6),'#5B4636',.020,.95,2);folhinha7(((.56,.62,.5),(2.26,.44,-.6),(.62,-.14,2.4)));rua27()
def pedido_7_asas():# quatro bijus correndo em volta de uma bolinha
    fundo7([nuvem7(-1.95,1.64,.58),nuvem7(1.05,.34,.80),nuvem7(1.98,.26,.75)],((-1.02,1.60,.85),))
    m=.368;c=.6*m;q=lata7(-1.02,.16,m,[ASAS[0][:4]+('#F4F0E2',),ASAS[1][:4]+('#F4F0E2',),ASAS[2][:4]+('#BFE1F5',)]);K=2
    u,v=q(2,2,2+K)
    with limpo():melao7(u,v,c)
    for a,b,r in((1.5,.5+K,0),(3.5,1.5+K,1),(2.5,3.5+K,2),(.5,2.5+K,3)):
        with limpo():biju7(*q(2,a,b),c,r)
    for i in(0,1):
        s=1-2*i;A1=[(u-s*c*1.62*math.cos(t),v+s*c*(2.22+.95*math.sin(t)))for t in[.25+j/12*2.45 for j in range(13)]];fio(A1,'#3F7FC0',.034);(p0,r0),(p1,r1)=A1[-3],A1[-1];g=math.atan2(r1-r0,p1-p0);fio([(p1-.11*math.cos(g+o),r1-.11*math.sin(g+o))if o else(p1,r1)for o in(.6,0,-.6)],'#3F7FC0',.034)
    with limpo():tranca7(*q(1,1,3.5),c,3,1)
    with limpo():arroz7(*q(0,2.5,4),c,0)
    tras7(1.50,.32,.205,0,((.85,.08,'arroz',1.05),),((.48,.02,'melao',.92),(1.20,.02,'melao',.92),(.84,.46,'melao',.92)),'sorri',.35,(1.,1.));catavento7(1.06,1.36,.19,.3,cabo=(1.22,1.02))
    folhinha7(((-.62,1.44,.5),(.62,1.50,-.4),(2.32,1.62,.6)));rua27()
def volta_7_metades():# a rua inteira atras dela, e a mae la no portao, do tamanho que o longe faz
    folha7();H=.36;Vx,Vy=-1.42,.44;ceu7(H,[nuvem7(-1.35,1.52,.80),nuvem7(1.90,1.62,.70),nuvem7(.05,1.02,.42)]);sopro7(((-2.35,1.10,.70),(.55,1.70,.62),(-.62,.72,.55)))
    c=[(-2.6,H),(-2.6,.62),(-2.1,.70),(-1.5,.60),(-.7,.68),(.2,.58),(1.1,.66),(1.9,.56),(2.6,.62),(2.6,H)];c=curva(c,5);cheio(c,'#A9CC7E',.2,.80,.05,.09);fio(c[6:-6],'#7DB05A',.040,.85)
    pinta(ret(0,(H-1.95)/2,2.6,(H+1.95)/2),'#BFDE92',.05,.075,.13,.80)
    A1=[(Vx-.20,H-.10),(Vx+.22,H-.10),(2.7,-.30),(2.7,-1.95),(-1.18,-1.95)]
    with limpo(A1):cheio(A1,'#B9B7BC',.04,.90,.055,.11);fio(torto(reta((Vx-.20,H-.10),(-1.18,-1.95),20),.004),'#7F7C84',.050);fio(torto(reta((Vx+.22,H-.10),(2.7,-.30),20),.004),'#7F7C84',.044)
    C_=[(-2.6,-.02),(Vx-.24,H-.10),(-1.24,-1.95),(-2.6,-1.95)]
    with limpo(C_):cheio(C_,'#EAD9B4',.05,.90,.055,.10);[fio(torto(reta((Vx-.21,H-.12),(u,-1.95),14),.003),'#C9B083',.022,.8,1)for u in(-1.95,-2.9)];[fio(torto(reta((-2.6,v),(Vx+(v-Vy)*-.098-.02,v),6),.003),'#C9B083',.022,.8,1)for v in(-.12,-.40)]
    for x,y,s in((-.62,.20,.34),(-.06,.12,.46)):arvore7(x,y,s)
    arvore7(2.12,-.12,1.02)
    with limpo():casa_longe7(-2.02,.24,.86)
    portao7(Vx,H-.12,.62);mae_longe(Vx+.02,H-.20,.66)
    k=[(Vx+.02,H-.22),(-1.18,.02),(-1.02,-.20),(-.52,-.48),(-.34,-.74),(.12,-.96)];fio(torto(curva(k,9),.003),'#8B8792',.032,.85,2)
    T=vista(.74,-.95,.405,gira=.48,sobe=.10);pinta(el(.78,-.98,.86,.085,20),'#8B8792',.02,.04,.07,.70);ela7(T,1.,-.75,.55,'ri',campa=1.,infla=.8,bolsa=lambda:bolsa7(T))
    folhinha7(((-.42,.42,.5),(1.72,.40,-.4),(-1.02,-.72,.3),(2.18,-.62,.8),(2.06,-1.10,-.3)));lata_canto()
def volta_7_pistas():# de lanca em riste contra a pipa presa no varal, no meio da roupa
    folha7();H=-.14;ceu7(H,[nuvem7(-2.02,.92,.56),nuvem7(1.62,.62,.62),nuvem7(.42,.34,.44)]);sopro7(((-.95,1.72,.75),(-2.35,.24,.50)))
    pinta(ret(0,(H-.9)/2,2.6,(H+.9)/2),'#BFDE92',.05,.075,.13,.80);c=[(-2.6+i*.26,H+.035*math.sin(i*1.3))for i in range(21)];fio(c,'#7DB05A',.050,.85)
    A1=ret(0,-1.21,2.7,.77)
    with limpo(A1):cheio(A1,'#EAD9B4',.05,.90,.055,.10);fio(torto(reta((-2.6,-.45),(2.6,-.45),30),.005),'#C9B083',.036,.85);[fio(torto(reta((u,-.45),(u*1.45,-1.95),8),.003),'#C9B083',.022,.8,1)for u in(-1.30,-.42,.46,1.34,2.2)];fio(torto(reta((-2.6,-.86),(2.6,-.86),30),.004),'#C9B083',.020,.7,1)
    F_=curva([(-2.7,1.66),(-1.55,1.47),(-.45,1.42),(.62,1.44),(1.55,1.50),(2.7,1.70)],8)
    for x,y in((-2.36,1.60),(2.38,1.64)):
        with limpo():tubo([(x,-.40),(x+.01,y+.12)],'#7B4A2A','#C98F55',.085);fio([(x-.10,y+.02),(x+.10,y+.02)],'#7B4A2A',.060)
    fio(torto(F_,.003),'#7F6A50',.026);ceroula7(-1.72,1.49,.98);meia7(.06,1.425,1.0);meia7(.33,1.43,1.0,('#2F6FA8','#FFFDF4'),.10);camisa7(1.98,1.56,.84)
    for u,v in((-1.90,1.53),(-1.54,1.47),(.06,1.43),(.33,1.43),(1.83,1.54),(2.13,1.60)):fio([(u,v+.05),(u,v-.055)],'#B9743C',.040)
    K=(.93,1.30);R=lambda a,b,g=.62:(K[0]+a*math.cos(g)-b*math.sin(g),K[1]+a*math.sin(g)+b*math.cos(g));Q=[R(-.40,0),R(0,.29),R(.34,0),R(0,-.29)]
    with limpo(Q):
        for T_,cor in(((Q[0],Q[1],K),'#D9432F'),((Q[1],Q[2],K),'#F2B838'),((Q[2],Q[3],K),'#3F86BE'),((Q[3],Q[0],K),'#F6E9C8')):cheio(list(T_),cor,.7,.95,.032,.055)
        fio([Q[0],Q[2]],'#5B4636',.026);fio([Q[1],Q[3]],'#5B4636',.026);fio(torto(poli(Q,5),.002),'#5B2A1C',.042)
    r_=curva([Q[2]]+[(Q[2][0]+.045*i,1.47+.008*i+.105*math.sin(i*1.05+.6))for i in range(12)],4);fio(torto(r_,.002),'#5B4636',.024)
    for i,cor in((10,'#D9432F'),(24,'#3F86BE'),(40,'#F2B838')):
        u,v=r_[i];[cheio(q_,cor,.6,.96,.02,.035)for o in(-1,1)for q_ in[[(u,v),(u+o*.09,v+.055),(u+o*.09,v-.055)]]]
    fio(curva([R(-.05,-.05),(.62,1.02),(.50,.94),(.46,.74),(.56,.66)],6),'#5B4636',.018,.9,1)
    pinta(el(-.62,-1.05,.82,.075,20),'#B39A6E',.02,.04,.07,.70);T=vista(-.62,-1.01,.360,gira=.22,sobe=.06);p,b=(-1.06,-.18),(.54,.93)
    ela7(T,1.,-.35,.6,'ri',campa=1.,infla=.7,bolsa=lambda:bolsa7(T),maos=(None,(.62,3.34,.75)),frente=lambda:vassoura7(p,b));u,v=T(-.02,5.06);meia7(u-.20,v+.42,.86,('#5A9E43','#FFFDF4'),1.35)
    for a,b in((-1.72,-.26),(-1.84,-.40)):fio(torto(reta((a-.26,b),(a+.10,b+.01),5),.004),'#FFFDF4',.040,.95);fio(torto(reta((a-.26,b-.03),(a+.10,b-.02),5),.004),'#8FA6C8',.022,.9)
    pinta(el(1.70,-1.02,.36,.06,16),'#B39A6E',.02,.04,.07,.75);menino7(1.68,.14,.74)
    for d in(-1,1):fio(curva([(1.72+d*.34,-.88),(1.72+d*.40,-.95),(1.72+d*.50,-.96)],4),'#8A7348',.026)
    folhinha7(((.62,-.02,.5),(2.26,.36,-.4),(.90,-.66,.9)));lata_canto()
def sino7(P,cores=('#E0432F','#F2A51F')):# trim-trim: o som sai aos arcos, dobra a esquina e entra pela janela. P = (x,y,para onde vai,tamanho,achatado)
    for i,(x,y,g,h,e)in enumerate(P):
        A1=[(x+h*e*math.cos(t)*math.cos(g)-h*math.sin(t)*math.sin(g),y+h*e*math.cos(t)*math.sin(g)+h*math.sin(t)*math.cos(g))for t in[-1.0+j/10*2.0 for j in range(11)]];A1=[(u+.018*(1 if j%2 else-1)*math.cos(g),v+.018*(1 if j%2 else-1)*math.sin(g))for j,(u,v)in enumerate(A1)];fio(A1,'#FFFDF4',.075,.95,1);fio(A1,cores[i%2],.042,.97)
def volta_7_asas():# o som da campainha dobra a esquina antes dela
    folha7();H=.02
    for y0,y1,cor in((1.96,1.30,'#D98BA6'),(1.34,.86,'#F0A08C'),(.92,.42,'#F8BE7E'),(.48,H-.05,'#FBDD92')):pinta(ret(0,(y0+y1)/2,2.62,(y0-y1)/2),cor,.05,.080,.13,.74)
    s_=el(-2.02,.22,.30,.30,26,0,TAU)
    with limpo(s_):cheio(s_,'#F7A93B',.3,.95,.04,.07);fio(torto(s_,.003),'#E07F1F',.040)
    for y,x0,x1 in((.98,-2.5,-1.5),(1.52,-1.3,-.2),(1.16,-.9,-.35)):fio(torto(reta((x0,y),(x1,y+.03),9),.010),'#FBE3C8',.075,.85,1)
    passarada7(((-1.62,1.36,1.1),(-1.30,1.50,.8),(-1.92,1.60,.7)))
    c=curva([(-2.6,H),(-2.6,.16),(-2.2,.22),(-1.7,.14),(-1.2,.24),(-.8,.18),(-.6,H)],5)
    with limpo(c):cheio(c,'#8E7BA6',.2,.90,.040,.08)
    c=ret(0,(H-1.95)/2,2.62,(H+1.95)/2)
    with limpo(c):pinta(c,'#B8A9B8',.04,.060,.12,.88)
    X=.66;b0,t0=-.86,1.50;E_=lambda x,y:(x,y+(.08-y)*((X-x)/4.6 if x<X else(x-X)/3.7)) # a quina e o que esta mais perto: as duas paredes fogem dela
    C_=[E_(-2.7,b0-.02),(X,b0-.05),E_(2.7,b0-.02),(2.7,-1.12),(X+.05,-1.38),(-2.7,-1.12)]
    with limpo(C_):cheio(C_,'#E6CFA8',.04,.92,.050,.09);fio(torto(reta((-2.7,-1.12),(X+.05,-1.38),20),.004),'#A98C66',.050);fio(torto(reta((X+.05,-1.38),(2.7,-1.12),14),.004),'#A98C66',.050)
    L_=[(X,b0),(X,t0),E_(-1.10,t0),E_(-1.10,b0)];R_=[(X,b0),(X,t0),E_(2.7,t0),E_(2.7,b0)]
    with limpo(L_,R_):
        cheio(L_,'#F6D9A6',.2,.93,.045,.08);cheio(R_,'#B58FA6',.9,.93,.045,.08)
        for v in(-.62,):fio(torto(reta((X,v),E_(-1.10,v),12),.004),'#D9A86A',.030,.85);fio(torto(reta((X,v),E_(2.7,v),12),.004),'#8E6A86',.030,.85)
        fio(torto(poli([L_[0],L_[3],L_[2]],8)[:16],.003),'#B07F42',.040);fio(torto(reta(R_[0],R_[3],12),.003),'#7A5672',.040);fio(torto(reta((X,b0),(X,t0),12),.003),'#8E5A4A',.050)
    T1=[(X+.02,t0-.06),E_(-1.32,t0-.06),E_(-.86,t0+.42),(X-.10,1.98),(X+.02,1.98)];T2=[(X+.02,t0-.06),E_(2.8,t0-.06),(2.8,1.98),(X-.02,1.98)]
    with limpo(T1,T2):
        cheio(T1,'#D9764A',.08,.94,.045,.08);cheio(T2,'#A8504A',.5,.94,.045,.08)
        for i in range(1,9):u=X-.24*i;fio(torto(reta(E_(u,t0-.04),(u+.18,min(1.96,E_(u,t0+.44)[1])),6),.003),'#A8501E',.024,.85,1)
        for i in range(1,9):u=X+.25*i;fio(torto(reta(E_(u,t0-.04),(u-.10,1.98),6),.003),'#7A2F30',.024,.85,1)
        fio(torto(reta((X+.02,t0-.06),E_(-1.32,t0-.06),14),.004),'#8E3A1C',.055);fio(torto(reta((X+.02,t0-.06),E_(2.8,t0-.06),14),.004),'#6A2628',.055);fio(torto(reta(E_(-1.32,t0-.06),E_(-.86,t0+.42),6),.003),'#8E3A1C',.046)
    J=[E_(1.12,1.06),E_(2.24,1.06),E_(2.24,-.20),E_(1.12,-.20)]
    for g in(0,.5,1.0,1.57,2.2,2.7,3.14,-.45,-2.7):u,v=1.66+.80*math.cos(g),.40+.72*math.sin(g);fio([(u,v),(u+.15*math.cos(g),v+.13*math.sin(g))],'#FBD96A',.050,.95)
    with limpo(J):
        cheio(J,'#FCE58F',.3,.97,.04,.07)
        with so(J):
            cheio(el(1.64,.62,.44,.40,20),'#FFF6CC',.6,.80,.05,.08);fio([(1.40,1.0),(1.40,.80)],'#7B4A2A',.022);cheio([(1.26,.72),(1.54,.72),(1.45,.84),(1.35,.84)],'#D9432F',.2,.97,.025,.04)
            x,y,s=1.74,.27,.84
            with limpo():
                for d in(-1,1):
                    for i in range(6):fio(torto(curva([(x+d*.05*i*s,y+.38*s),(x+d*(.24+.028*i)*s,y+.24*s),(x+d*(.27+.03*i)*s,y-.10*s),(x+d*(.25+.03*i)*s,y-.52*s)],5),.003),CAB,.062,.93,2)
            P=[(x-.17*s,y-.32*s),(x+.17*s,y-.32*s),(x+.32*s,y-.80*s),(x-.32*s,y-.80*s)]
            with limpo():figura(P,'#23786E','#3BA396',.040,1.2);[fio([(x+a*s,y+b*s)]*2,'#F6D65A',.040)for a,b in((-.10,-.44),(.08,-.50),(-.16,-.62),(.02,-.64),(.18,-.62))]
            with limpo():rosto7(x,y,s,-.55,'sorri',True);[fio(torto(curva([(x-.02*s,y+s*(.35-.03*i)),(x+d*s*.17,y+s*(.32-.05*i)),(x+d*s*(.31+.01*i),y+s*(.12-.05*i))],6),.004),CAB,.066,.92,2)for d in(-1,1)for i in range(4)]
            with limpo():figura(membro([(x-.20*s,y-.44*s),(x-.52*s,y-.34*s),(x-.44*s,y-.06*s)],[.062*s,.056*s,.046*s]),*COURO,.036);m=(x-.42*s,y-.02*s);[fio([m,(m[0]+.10*s*math.cos(g),m[1]+.10*s*math.sin(g))],PELE,.028)for g in(1.0,1.45,1.9,2.4)]
        for a in((J[0],J[1],J[2],J[3]),):fio(torto(poli(list(a),6),.003),'#7B4A2A',.065)
        fio([E_(1.05,-.22),E_(2.32,-.22)],'#8E5A2E',.085)
    for u,cor in((1.24,'#E0527A'),(1.40,'#F0863A')):a,b=E_(u,-.14);fio([(a,b),(a,b+.10)],'#4F9440',.030);[fio([(a+.045*math.cos(g),b+.14+.045*math.sin(g))]*2,cor,.050,.97)for g in(0,1.26,2.5,3.77,5.03)];fio([(a,b+.14)]*2,'#F6D65A',.035,.97)
    with limpo():tubo([(-2.28,-.84),(-2.28,1.10)],'#4A4A5E','#8A8AA0',.055);fio(curva([(-2.28,1.08),(-2.24,1.24),(-2.06,1.24)],5),'#4A4A5E',.045);P=[(-2.18,1.22),(-1.94,1.22),(-1.98,1.12),(-2.14,1.12)];cheio(P,'#4A4A5E',.1,.97,.02,.03)
    c=el(-2.06,1.06,.085,.075,14);cheio(c,'#FFF3B0',.3,.98,.025,.04);fio(c,'#E9A834',.022)
    pinta(el(-.62,-1.03,.80,.075,20),'#A98C66',.02,.04,.07,.72);T=vista(-.62,-.99,.365,gira=.26,sobe=.07);ela7(T,1.,-.75,.6,'sorri',campa=2.6,infla=.5,bolsa=lambda:bolsa7(T))
    x,y=T(1.04,3.12+.10,.40)
    for g in(.55,1.1,1.65,2.2):fio([(x+.24*math.cos(g),y+.20*math.sin(g)),(x+.34*math.cos(g),y+.29*math.sin(g))],'#E0432F',.036)
    sino7(((x+.26,y+.10,.25,.13,.45),(x+.42,y+.15,.25,.16,.45),(x+.58,y+.19,.18,.18,.42),(.52,.42,.05,.20,.30),(.74,.44,-.05,.20,.30),(.90,.42,-.08,.18,.42),(1.05,.40,-.10,.16,.45)));lata_canto()
# ---- domingo: a estrada, o mar, o farol
def flor7(x,y,h,cor,d=-1):# no vento
    c=curva([(x,y),(x+d*.03*h,y+.5*h),(x+d*.16*h,y+h)],5);fio(c,'#4F8F3C',.030+.02*h);fio(curva([c[4],(c[4][0]+.10*h,c[4][1]+.10*h),(c[4][0]+.20*h,c[4][1]+.08*h)],4),'#4F8F3C',.034);petalas7(*c[-1],.17*h,cor)
def capim7(P,cor='#5A9E43',d=-1):
    for x,y,h in P:
        for i in range(5):u=x+(i-2)*.035;fio(curva([(u,y),(u+d*.05*h,y+.6*h),(u+d*(.22+.10*(i%2))*h,y+h*(1-.12*abs(i-2)))],4),cor if i%2 else'#7DB856',.026,.92,1)
def pipa_no_ar7(x,y,s,g,cores,fim,rabo=1.,coracao_=False):# g = para onde aponta o bico; fim = a mao que segura la embaixo
    R=lambda a,b:(x+(a*math.cos(g)-b*math.sin(g))*s,y+(a*math.sin(g)+b*math.cos(g))*s)
    if fim:fio(curva([(x,y),((x+fim[0])/2+.06,(y+fim[1])/2-.10),fim],10),'#7A6A5A',.014,.9,1)
    if coracao_:P=[R(.95*(13*math.cos(t)-5*math.cos(2*t)-2*math.cos(3*t)-math.cos(4*t))/16-.1,.95*math.sin(t)**3)for t in[i/30*TAU for i in range(31)]];S=R(-1.05,0)
    else:P=[R(.80,0),R(0,.62),R(-1.0,0),R(0,-.62)];S=P[2]
    r_=curva([S,(S[0]-.42*rabo*s,S[1]-.10*s),(S[0]-.85*rabo*s,S[1]+.16*s),(S[0]-1.35*rabo*s,S[1]-.08*s),(S[0]-1.75*rabo*s,S[1]+.10*s)],6)
    with limpo():
        fio(torto(r_,.002),'#5B4636',.018)
        for i in range(5,25,6):
            u,v=r_[i]
            for o in(-1,1):cheio([(u,v),(u-.10*s,v+o*.22*s),(u+.10*s,v+o*.20*s)],cores[(i//6)%len(cores)],.6,.96,.018,.030)
    with limpo(P):
        if coracao_:cheio(P,cores[0],g,.96,.028,.05)
        else:
            for i in range(4):cheio([P[i],P[(i+1)%4],(x,y)],cores[i%len(cores)],g+i*.8,.96,.026,.045)
            fio([P[0],P[2]],'#5B4636',.018);fio([P[1],P[3]],'#5B4636',.018)
        fio(torto(P+P[:1]if coracao_ else poli(P,4),.002),'#5B2A1C',.030)
def farol7(x,y,s):
    P=[(x-.14*s,y),(x+.14*s,y),(x+.085*s,y+.86*s),(x-.085*s,y+.86*s)]
    for g in(.12,-.14,3.02,3.28):fio(torto(reta((x+.16*s*math.cos(g),y+(1.0+.16*math.sin(g))*s),(x+.52*s*math.cos(g),y+(1.0+.52*math.sin(g))*s),4),.003),'#FFF3B8',.045,.95,1)
    with limpo(P):
        cheio(P,'#FFFDF6',1.5,.97,.03,.05)
        with so(P):
            for a in(.10,.38,.66):cheio(ret(x,y+(a+.06)*s,.2*s,.065*s),'#D9432F',.05,.97,.026,.045)
            cheio([(x+.05*s,y),(x+.16*s,y),(x+.10*s,y+.86*s),(x+.035*s,y+.86*s)],'#A9B6C8',1.5,.42,.04,.05)
        fio(torto(poli(P,5),.002),'#7A4038',.028)
    with limpo():fio([(x-.13*s,y+.88*s),(x+.13*s,y+.88*s)],'#4A4A5E',.045);P=ret(x,y+.98*s,.065*s,.075*s);cheio(P,'#FFE88F',.3,.98,.02,.03);fio(P+P[:1],'#4A4A5E',.022);P=[(x-.10*s,y+1.06*s),(x+.10*s,y+1.06*s),(x,y+1.20*s)];cheio(P,'#D9432F',.3,.97,.02,.03);fio(P+P[:1],'#7A2A1C',.022)
def coqueiro7(x,y,s,d=-1):
    c=curva([(x,y),(x+d*.03*s,y+.40*s),(x+d*.16*s,y+.82*s)],6)
    with limpo():fio(c,'#8A5A2E',.060*s+.012);[fio([(c[i][0]-.03*s,c[i][1]),(c[i][0]+.03*s,c[i][1]+.01)],'#C98F55',.014,.8,1)for i in range(2,11,2)]
    u,v=c[-1]
    for g,q in((2.75,.52),(3.25,.56),(2.30,.44),(3.75,.44),(1.55,.34),(.75,.34),(.15,.30)):
        a=curva([(u,v),(u+q*.5*s*math.cos(g),v+(q*.5*math.sin(g)+.10)*s),(u+(q*math.cos(g)+d*.06)*s,v+(q*math.sin(g)-.04)*s)],5);fio(a,'#3F8A3A',.026)
        for i in range(1,11,1):e=a[i];h=.13*s*math.sin((i+1.5)/12.5*math.pi)+.02;fio([e,(e[0]+d*.05*s,e[1]-h)],'#5A9E43'if i%2 else'#7DB856',.022,.92,1)
    for o in(-.03,.035):fio([(u+o*s,v-.045*s)]*2,'#7B4A2A',.060*s)
def casinha7(x,y,s,parede,telha=('#A8402A','#D9674A'),porta='#3B86A6'):
    F_=[(x-.42*s,y),(x+.26*s,y),(x+.26*s,y+.50*s),(x-.42*s,y+.50*s)];L_=[(x+.26*s,y),(x+.50*s,y+.04*s),(x+.50*s,y+.46*s),(x+.26*s,y+.50*s)];T_=[(x-.52*s,y+.47*s),(x+.29*s,y+.47*s),(x+.18*s,y+.80*s),(x-.38*s,y+.80*s)];U_=[(x+.29*s,y+.47*s),(x+.58*s,y+.42*s),(x+.18*s,y+.80*s)]
    with limpo(F_,L_,T_,U_):
        cheio(F_,parede[1],.4,.95,.028,.05);cheio(L_,parede[0],1.2,.80,.030,.05);cheio(U_,telha[0],.9,.95,.026,.045);cheio(T_,telha[1],.06,.95,.028,.05)
        for q_,cor in((L_,parede[0]),(F_,parede[0]),(U_,telha[0]),(T_,telha[0])):fio(torto(poli(q_,3),.002),cor,.022)
        P=ret(x-.24*s,y+.17*s,.085*s,.17*s);cheio(P,porta,.3,.97,.02,.035);P=ret(x+.06*s,y+.28*s,.09*s,.085*s);cheio(P,'#FFF6DC',.3,.98,.02,.03);fio(P+P[:1],porta,.018)
def lata_garupa7(T,k=1.):# a lata, amarrada no bagageiro
    q=lambda *P:[T(*p)for p in P];l=.46;F_=q((-2.34,2.24,l),(-.94,2.24,l),(-.88,2.34,l),(-.88,2.92,l),(-2.40,2.92,l),(-2.40,2.34,l));T_=q((-2.40,2.92,l),(-.88,2.92,l),(-.96,3.10,-l),(-2.32,3.10,-l))
    with limpo(F_,T_):
        cheio(T_,'#8AD3C6',.1,.96,.028,.05);cheio(F_,ESMALTE[1],.1,.96,.028,.05);fio(torto(poli(T_,4),.002),ESMALTE[0],.034*k);fio(torto(poli(F_,4),.002),ESMALTE[0],.042*k);fio(q((-2.40,2.68,l+.02),(-.88,2.68,l+.02)),MARINHO,.034*k)
        for a in(-2.02,-1.26):c=q((a-.13,2.42,l+.05),(a+.13,2.42,l+.05),(a+.13,2.80,l+.05),(a-.13,2.80,l+.05));cheio(c,'#DDE1E4',.2,.98,.018,.03);fio(c+c[:1],'#6E757C',.022*k)
        fio(q((-1.64,2.20,l+.06),(-1.64,2.94,l+.06),(-1.64,3.10,-l)),CORAL[0],.046*k)
def gentinha7(P):# la na praia, do tamanho que o longe faz
    for x,y,h,cor,m in P:
        with limpo():
            for d in(-1,1):fio([(x,y+.42*h),(x+d*.09*h,y)],PELE,.085*h)
            for d in(-1,1):fio([(x+d*.05*h,y+.66*h),(x+(d*.26 if d==m else d*.20)*h,y+(1.02 if d==m else.44)*h)],PELE,.075*h)
            fio([(x,y+.62*h),(x,y+.46*h)],cor,.26*h,.97);fio([(x,y+.84*h)]*2,PELE,.25*h,.97);fio([(x-.05*h,y+.95*h),(x+.05*h,y+.95*h)],CAB,.13*h,.97)
def tudo_7():# o convite: domingo, as duas, a descida ate o mar. O lanche vai na garupa dela
    folha7();H=.50;N=[nuvem7(-1.62,1.42,.86,-1),nuvem7(.62,1.00,.60,-1),nuvem7(1.98,1.74,.46,-1)]
    with so(*N,fora=True):
        for y0,y1,cor,f in((1.98,1.36,'#82BDE9',.76),(1.42,1.02,'#AFDAF2',.74),(1.06,.80,'#FCEDC4',.78),(.84,H-.04,'#FAD595',.82)):pinta(ret(0,(y0+y1)/2,2.62,(y0-y1)/2),cor,.05,.076,.13,f)
    for c in N:
        with so(c):cheio(ret(0,min(v for u,v in c)+.03,2.6,.05),'#F7CDBB',.05,.70,.04,.07)
        fio(torto(c,.005),'#7FB2DC',.038,.85,1)
    sx=1.22;s_=el(sx,H+.09,.25,.25,28,0,TAU)
    for i in range(13):a=.10+i*(math.pi-.20)/12;fio([(sx+.33*math.cos(a),H+.09+.33*math.sin(a)),(sx+(.45+.05*(i%2))*math.cos(a),H+.09+(.45+.05*(i%2))*math.sin(a))],'#F5A62C',.040,.92,1)
    with limpo(s_):cheio(s_,'#FBC23C',.4,.96,.035,.06);fio(torto(s_,.003),'#EE9A24',.044)
    M_=ret(0,(H-.45)/2,2.62,(H+.45)/2)
    with limpo(M_):
        pinta(M_,'#63BFCB',.02,.058,.12,.90);cheio(ret(0,H-.03,2.62,.05),'#3A98B4',.01,.75,.04,.07)
        for i in range(30):x=-2.4+(i*.618%1)*4.9;y=H-.06-(i*.382%1)*.52;fio(curva([(x,y),(x+.05,y+.018),(x+.10,y),(x+.15,y+.018),(x+.20,y)],3),'#3A95B0'if i%3 else'#D9F1F2',.020,.9,1)
        for j in range(9):
            y=H-.02-.055*j;w=.11+.020*j
            for o in(-1,0,1):u=sx+o*w*.95+.03*math.sin(j*2.1+o);fio([(u-w*.40,y),(u+w*.40,y)],'#FFF3BC',.038,.98,2)
    # o barco: a vela de arroz, com a tirinha de alga
    x,y=-.22,H-.10
    with limpo():fio([(x,y),(x,y+.36)],'#7B4A2A',.022);P=[(x-.17,y+.06),(x+.17,y+.06),(x,y+.36)];cheio(P,'#FFFFFF',.5,.98,.026,.045);cheio([(x-.055,y+.05),(x+.055,y+.05),(x+.055,y+.14),(x-.055,y+.14)],'#2F5A40',.2,.97,.018,.03);fio(P+P[:1],'#7A705C',.022);P=[(x-.24,y+.04),(x+.24,y+.04),(x+.15,y-.06),(x-.15,y-.06)];cheio(P,'#F2CE73',.1,.97,.02,.035);fio(P+P[:1],'#A8742A',.024)
    fio([(x-.32,y-.075),(x+.32,y-.075)],'#D9F1F2',.024)
    C_=curva([(2.7,H-.18),(1.74,H-.17),(1.80,H+.06),(2.02,H+.20),(2.32,H+.24),(2.7,H+.30)],6)+[(2.7,H-.2)]
    with limpo(C_):
        cheio(C_,'#8FBF66',.3,.94,.035,.06)
        with so(C_):cheio([(1.6,H-.2),(2.7,H-.2),(2.7,H-.02),(1.95,H-.02),(1.80,H+.02)],'#B08D6A',.1,.92,.035,.06);[fio([(u,H-.17),(u+.05,H-.04)],'#7E5F44',.018,.85,1)for u in(1.86,2.04,2.2,2.38)]
        fio(torto(C_[:-1],.003),'#4F7F3A',.030)
    farol7(2.12,H+.19,.84);gaivota7(((1.66,1.02,.9),(1.84,1.16,.7),(-.52,.92,.7)))
    A1=curva([(2.7,.20),(2.1,.13),(1.5,.06),(.9,.02),(.3,-.03),(-.4,-.02),(-1.2,.04)],7)+[(-1.2,-.8),(2.7,-.8)]
    with limpo(A1):cheio(A1,'#F6E0A8',.05,.93,.045,.08)
    fio(torto([(u,v+.012)for u,v in A1[:-2]],.006),'#FFFFFF',.044,.98);fio(torto([(u,v+.055)for u,v in A1[:-2]],.008),'#D9F1F2',.020,.9,1)
    G=((1.52,-.24,.24,'#D9432F',-1),(1.98,-.16,.24,'#3F86BE',-1),(1.76,-.13,.20,'#8E63C0',-1),(2.22,-.20,.25,'#F2B838',-1));M=[(x-.26*h,y+1.02*h)for x,y,h,c,m in G]
    pipa_no_ar7(-.36,1.44,.24,.80,('#F2B838','#D9432F','#3F86BE','#FFF6E2'),M[1],1.05);pipa_no_ar7(.50,1.60,.18,1.0,('#E0527A','#F2B838','#8E63C0'),M[2],1.05,True);pipa_no_ar7(-1.02,1.74,.15,.70,('#5A9E43','#F2B838','#F0863A','#FFF6E2'),M[0],1.)
    pipa_no_ar7(1.42,1.42,.17,.95,('#8E63C0','#F2B838','#D9432F','#FFF6E2'),M[3],1.);gentinha7(G)
    G_=curva([(-2.7,.52),(-2.1,.50),(-1.4,.36),(-.7,.10),(.0,-.16),(.7,-.36),(1.25,-.44),(1.7,-.36),(2.2,-.26),(2.7,-.20)],7)+[(2.7,-2),(-2.7,-2)]
    with limpo(G_):
        cheio(G_,'#A9D07C',.25,.92,.050,.09);fio(torto(G_[:-2],.004),'#6FA34C',.040)
        with so(G_):cheio([(-2.7,.1),(-1.0,-.1),(.6,-.7),(2.7,-.6),(2.7,-2),(-2.7,-2)],'#8CC063',.35,.55,.06,.09)
    casinha7(-2.14,.02,.72,('#C98A12','#F8D24A'));casinha7(-.66,-.02,.40,('#2B8F80','#A9E0D2'),porta='#B9743C');casinha7(-.24,-.16,.34,('#CC4F38','#F7A48E'))
    coqueiro7(2.40,-.32,.66)
    E1=curva([(-2.8,-1.05),(-.6,-1.05),(.9,-1.05),(1.52,-1.01),(1.82,-.88),(1.76,-.72),(1.50,-.55),(1.36,-.40),(1.42,-.27),(1.64,-.16)],8)+curva([(1.74,-.18),(1.58,-.29),(1.58,-.40),(1.84,-.53),(2.24,-.72),(2.42,-1.05),(2.20,-1.44),(1.50,-1.74),(.6,-1.84),(-.8,-1.85),(-2.8,-1.84)],8)
    with limpo(E1):cheio(E1,'#EFD49C',.04,.94,.045,.08);fio(torto(E1,.004),'#B98F52',.034)
    with so(E1):
        for i in range(26):x=-2.4+(i*.618%1)*4.2;y=-1.72+(i*.382%1)*.62;fio([(x,y),(x+.05,y+.004)],'#CBA566',.022,.8,1)
        cheio(el(-1.08,-1.36,1.02,.075,24),'#B58F58',.02,.80,.035,.06);cheio(el(.66,-1.60,.92,.075,24),'#B58F58',.02,.80,.035,.06)
    T=vista(-1.20,-1.28,.415,gira=.16,sobe=.06);mae7(T,1.,-.95,.60,'ri',sopra=math.pi-.06)
    T=vista(.58,-1.52,.375,gira=.22,sobe=.07);ela7(T,.95,-2.45,-.50,'ri',maos=((1.36,4.62,-.55),None),campa=1.2,infla=.7,bolsa=lambda:lata_garupa7(T));x,y=T(1.36,4.62,-.55);fio([(x+.02,y+.01),(x+.15,y+.05)],COURO[0],.052);fio([(x+.02,y+.015),(x+.14,y+.05)],COURO[1],.022)
    for x,y,g,cor in((-1.72,.20,.6,'#F7A9BE'),(-2.30,-.36,-.4,'#F2B838'),(-.44,.74,-.3,'#F7A9BE'),(-1.86,-.62,.3,'#F7A9BE')):fio([(x,y),(x+.05*math.cos(g),y+.05*math.sin(g))],cor,.055,.97)
    capim7(((-2.36,-1.86,.26),(-1.96,-1.90,.20),(2.30,-1.70,.28),(1.80,-1.88,.22),(-.30,-1.93,.16)))
    for x,y,h,cor in((-2.26,-1.90,.40,'#E0432F'),(-2.06,-1.93,.30,'#FFFFFF'),(-2.44,-1.88,.28,'#F2B838'),(2.18,-1.86,.40,'#E0527A'),(2.40,-1.82,.32,'#FFFFFF'),(1.96,-1.92,.28,'#F0863A')):flor7(x,y,h,cor)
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
TODOS=[pedido_tres,pedido_quatro,pedido_colunas,volta_tres,volta_quatro,volta_colunas,tudo,pedido_2_tres,pedido_2_quatro,pedido_2_colunas,volta_2_tres,volta_2_quatro,volta_2_colunas,tudo_2,pedido_3_tres,pedido_3_quatro,pedido_3_colunas,volta_3_tres,volta_3_quatro,volta_3_colunas,tudo_3,pedido_4_tres,pedido_4_quatro,pedido_4_colunas,volta_4_tres,volta_4_quatro,volta_4_colunas,tudo_4,pedido_5_tres,pedido_5_quatro,pedido_5_colunas,volta_5_tres,volta_5_quatro,volta_5_colunas,tudo_5,pedido_6_tres,pedido_6_quatro,pedido_6_colunas,volta_6_tres,volta_6_quatro,volta_6_colunas,tudo_6,tudo_6_en,pedido_7_metades,pedido_7_pistas,pedido_7_asas,volta_7_metades,volta_7_pistas,volta_7_asas,tudo_7,miudezas]
def faz(n):
    comeca(n);globals()[n]()
    if n=='miudezas':return n
    b=np.dstack([(np.clip(im[...,::-1],0,1)*255+.5).astype(np.uint8),np.full((A_,L),255,np.uint8)]).copy();p='%s/cartao_%s'%(A,n)
    cairo.ImageSurface.create_for_data(b,cairo.FORMAT_RGB24,L,A_,L*4).write_to_png(p+'.tmp.png');subprocess.run(['ffmpeg','-y','-loglevel','error','-i',p+'.tmp.png','-q:v','2','-pix_fmt','yuvj444p',p+'.jpg'],check=True);os.remove(p+'.tmp.png');return n
if __name__=='__main__':
    with Pool(7) as p:
        for n in p.imap_unordered(faz,sys.argv[1:]or[f.__name__ for f in TODOS],1):print(n,end=' ',flush=True)
    print()
