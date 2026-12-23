# Os cartoes da geladeira: giz de cera de uma crianca de 4 anos. uso: python3 blender/cartoes.py [nome ...]  (numpy + pycairo + ffmpeg)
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
TODOS=[pedido_tres,pedido_quatro,pedido_colunas,volta_tres,volta_quatro,volta_colunas,tudo,miudezas]
def faz(n):
    comeca(n);globals()[n]()
    if n=='miudezas':return n
    b=np.dstack([(np.clip(im[...,::-1],0,1)*255+.5).astype(np.uint8),np.full((A_,L),255,np.uint8)]).copy();p='%s/cartao_%s'%(A,n)
    cairo.ImageSurface.create_for_data(b,cairo.FORMAT_RGB24,L,A_,L*4).write_to_png(p+'.tmp.png');subprocess.run(['ffmpeg','-y','-loglevel','error','-i',p+'.tmp.png','-q:v','2','-pix_fmt','yuvj444p',p+'.jpg'],check=True);os.remove(p+'.tmp.png');return n
if __name__=='__main__':
    with Pool(7) as p:
        for n in p.imap_unordered(faz,sys.argv[1:]or[f.__name__ for f in TODOS],1):print(n,end=' ',flush=True)
    print()
