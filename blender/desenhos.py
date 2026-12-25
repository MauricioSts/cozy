# Desenhos 2D do jogo (adesivos e bottoms). uso: python3 blender/desenhos.py [nome ...]  (numpy + pycairo; sem nome, todos)
import os,sys,math,random,zlib,struct,numpy as np,cairo as ca
A=(os.environ.get('SAIDA')or os.path.dirname(os.path.abspath(__file__))+'/../arte')+'/';random.seed(4)
def hx(h):return tuple(int(h[i:i+2],16)/255 for i in(1,3,5))
def png(nome,a):# a = altura x largura x RGBA, sem premultiplicar
    h,w=a.shape[:2];b=b''.join(b'\0'+a[y].tobytes()for y in range(h));t=lambda k,d:struct.pack('>I',len(d))+k+d+struct.pack('>I',zlib.crc32(k+d))
    open(A+nome+'.png','wb').write(b'\x89PNG\r\n\x1a\n'+t(b'IHDR',struct.pack('>IIBBBBB',w,h,8,6,0,0,0))+t(b'IDAT',zlib.compress(b,9))+t(b'IEND',b''))
def engorda(a,r):# maximo dentro de um disco de raio r
    o=a.copy();n=a.shape[0]
    for dy in range(-r,r+1):
        for dx in range(-r,r+1):
            if dx*dx+dy*dy<=r*r+r*.5:o[max(0,dy):n+min(0,dy),max(0,dx):n+min(0,dx)]=np.maximum(o[max(0,dy):n+min(0,dy),max(0,dx):n+min(0,dx)],a[max(0,-dy):n+min(0,-dy),max(0,-dx):n+min(0,-dx)])
    return o
def borra(a,s):
    k=np.exp(-.5*(np.arange(-5,6)/s)**2);k/=k.sum()
    for e in(0,1):a=np.apply_along_axis(lambda v:np.convolve(np.pad(v,5,mode='edge'),k,'valid'),e,a)
    return a
def el(x,y,a,b,n=60,r=0,a0=0,a1=6.2832):return[(x+a*math.cos(t)*math.cos(r)-b*math.sin(t)*math.sin(r),y+a*math.cos(t)*math.sin(r)+b*math.sin(t)*math.cos(r))for t in[a0+(a1-a0)*i/n for i in range(n+1)]]
def cor(x,y,s):return[(x+s*16*math.sin(t)**3/16,y+s*(13*math.cos(t)-5*math.cos(2*t)-2*math.cos(3*t)-math.cos(4*t))/16)for t in[i/60*6.2832 for i in range(60)]]
def est(x,y,R,r,n=5):return[(x+(R if i%2==0 else r)*math.sin(i*math.pi/n),y+(R if i%2==0 else r)*math.cos(i*math.pi/n))for i in range(2*n)]
class Q:
    def __init__(s,n=256):s.n=n;s.su=ca.ImageSurface(ca.FORMAT_ARGB32,n,n);c=s.c=ca.Context(s.su);c.translate(n/2,n/2);c.scale(n/2,-n/2);c.set_line_cap(1);c.set_line_join(1)
    def f(s,p,h,o=None,w=.05,fe=True):
        c=s.c;c.new_path();[c.line_to(*q)for q in p]
        if fe:c.close_path()
        if h:c.set_source_rgba(*hx(h),1);c.fill_preserve()
        if o:c.set_source_rgba(*hx(o),1);c.set_line_width(w);c.stroke()
        c.new_path()
    def rosto(s,x,y,k=1):
        for d in(-1,1):s.f(el(x+d*.2*k,y,.05*k,.065*k),'#4a2c18');s.f(el(x+d*.34*k,y-.11*k,.08*k,.05*k),'#f29a86')
        s.f([(x+.12*k*math.cos(t),y-.07*k-.1*k*abs(math.sin(t)))for t in[math.pi+i/12*math.pi for i in range(13)]],None,'#4a2c18',.035*k,False)
    def arr(s):return np.frombuffer(s.su.get_data(),np.uint8).reshape(s.n,s.n,4).copy()
    def salva(s,nome,borda=True):
        a=s.arr().astype('f8');al=a[...,3];rgb=a[...,2::-1]
        if borda:o=np.dstack([rgb+(1-al[...,None]/255)*np.array([252,247,238]),borra(engorda(al,int(s.n*.045)),1.1)]) # beirada branca de adesivo cortado
        else:o=np.dstack([rgb/np.maximum(al[...,None]/255,1e-3),al])
        png(nome,np.clip(o,0,255).astype(np.uint8))
AD={}
def ad(n):
    def d(f):AD[n]=f
    return d
@ad('sol')
def _(q):
    for i in range(12):a=i/12*6.283;q.f([(.52*math.cos(a-.16),.52*math.sin(a-.16)),(.8*math.cos(a),.8*math.sin(a)),(.52*math.cos(a+.16),.52*math.sin(a+.16))],'#f29a3c')
    q.f(el(0,0,.55,.55),'#f8cb4a');q.rosto(0,.05,1.2)
@ad('flor')
def _(q):
    for i in range(6):a=i/6*6.283;q.f(el(.42*math.cos(a),.42*math.sin(a),.32,.27,r=a),'#ef8fa0')
    q.f(el(0,0,.27,.27),'#f8cb4a');q.rosto(0,.03,.62)
@ad('estrela')
def _(q):q.f(est(0,-.05,.8,.42),'#f8cb4a','#f8cb4a',.16);q.rosto(0,0,1)
@ad('coracao')
def _(q):q.f(cor(0,.05,.75),'#e2513f');q.f(el(-.36,.33,.13,.08,r=.7),'#f79c8a')
@ad('banana')
def _(q):
    p=[(.72*math.cos(t),.35+.95*math.sin(t))for t in[math.pi*1.02+i/30*math.pi*.96 for i in range(31)]]+[(.60*math.cos(t),.42+.42*math.sin(t))for t in[math.pi*1.98-i/30*math.pi*.96 for i in range(31)]];q.f(p,'#f8d34e','#e0ad35',.03);q.f(el(-.68,.38,.07,.1),'#7a5a2c');q.f(el(.68,.38,.06,.07),'#7a5a2c');q.rosto(0,-.28,.9)
@ad('caju')
def _(q):q.f(el(.28,.52,.34,.17,r=.7),'#8a8c52');q.f([(x*(1+.25*y),y-.12)for x,y in el(0,0,.5,.62)],'#ec6a35');q.f(el(-.2,.1,.09,.17,r=-.2),'#f7a57c');q.rosto(.02,-.12,.95)
@ad('peixe')
def _(q):q.f([(.45,0),(.85,.4),(.75,0),(.85,-.4)],'#2f8f86');q.f(el(-.1,0,.65,.42),'#4fb3a6');q.f(el(-.42,.08,.07,.08),'#24323a');[q.f(el(x,0,.12,.2,a0=-1.3,a1=1.3),None,'#2f8f86',.04,False)for x in(-.1,.12)];q.f(el(-.5,-.1,.07,.04),'#f29a86')
@ad('concha')
def _(q):
    p=[(0,-.6)]+[(.78*math.cos(t)*(1+.04*math.cos(t*14)),-.05+.62*math.sin(t)*(1+.04*math.cos(t*14)))for t in[-.12+i/60*(math.pi+.24)for i in range(61)]];q.f(p,'#f3b69c');[q.f([(0,-.55),(.62*math.cos(t),.0+.46*math.sin(t))],None,'#dc8d72',.035,False)for t in(.3,.9,1.57,2.24,2.84)]
@ad('arcoiris')
def _(q):
    for r,c in((.78,'#e2513f'),(.64,'#f29a3c'),(.50,'#f8cb4a'),(.36,'#4fb3a6')):q.f(el(0,-.3,r,r,a0=0,a1=math.pi),c)
    q.f(el(0,-.3,.22,.22,a0=0,a1=math.pi),'#eef7fc')
    for x in(-.58,.58):[q.f(el(x+d,-.34+e,.2,.16),'#ffffff')for d,e in((-.12,0),(.12,0),(0,.1))]
@ad('coqueiro')
def _(q):
    q.f([(-.12,-.75),(.1,-.75),(.12,-.1),(.02,.3),(-.06,.3),(0,-.1)],'#a9713f')
    for a in(-.5,.2,.9,2.2,2.9,3.6):q.f([(0,.3)]+[(.8*t*math.cos(a)+.0,.3+.8*t*math.sin(a)-.5*t*t+.12*math.sin(math.pi*t))for t in[i/12 for i in range(13)]]+[(.8*t*math.cos(a),.3+.8*t*math.sin(a)-.5*t*t-.1*math.sin(math.pi*t))for t in[1-i/12 for i in range(13)]],'#4c9a4a')
    [q.f(el(x,.26,.08,.08),'#7a5030')for x in(-.08,.08)]
# ---------------------------------------------------------------- os do dia de chuva
def pingo(x,y,r,cor):# a ponta para cima, tangente ao bojo
    t=math.acos(.54);return[(x,y+r*1.85)]+[(x+r*math.sin(a),y+r*math.cos(a))for a in[t+i/40*(2*math.pi-2*t)for i in range(41)]],cor
@ad('guarda_chuva')
def _(q):
    q.c.scale(.93,.93);q.f([(0,.7),(0,.9)],None,'#8a5a34',.07,False);q.f([(0,.3),(0,-.58)]+[(.14-.14*math.cos(t),-.58-.14*math.sin(t))for t in[i/14*math.pi for i in range(15)]],None,'#8a5a34',.075,False)
    v=lambda x:[(x*math.sin(t),.02+.76*math.cos(t))for t in[i/16*math.pi/2 for i in range(17)]]
    X=[-.84,-.44,0,.44,.84]
    for i,(a,b)in enumerate(zip(X,X[1:])):q.f(v(a)+[(a+(b-a)*t,.02+.11*math.sin(math.pi*t))for t in[k/12 for k in range(1,12)]]+v(b)[::-1],['#e2513f','#fbe3c8','#e2513f','#fbe3c8'][i],['#e2513f','#fbe3c8','#e2513f','#fbe3c8'][i],.012)
    for x in X[1:-1]:q.f(v(x),None,'#c23f30',.022,False)
@ad('nuvem')
def _(q):
    for x,y in((-.42,-.52),(0,-.66),(.42,-.52)):q.f(*pingo(x,y,.105,'#4f9fd0'))
    for c,d in(('#a9cfe3',-.05),('#d5e9f3',0)):[q.f(el(x,y+d,a,b),c)for x,y,a,b in((-.46,.12,.32,.27),(-.08,.32,.42,.37),(.42,.14,.34,.29),(0,.02,.62,.24))]
    q.rosto(-.02,.14,1.05)
@ad('gota')
def _(q):q.f(*pingo(0,-.24,.56,'#5aa9d6'));q.f(el(-.29,-.02,.07,.15,r=-.45),'#cfeaf7');q.rosto(.02,-.24,1.05)
@ad('sapo')
def _(q):
    for d in(-1,1):q.f(el(d*.42,.40,.27,.27),'#6fb85a')
    q.f(el(0,-.12,.80,.58),'#6fb85a');q.f(el(0,-.36,.52,.28),'#a5d68a')
    for d in(-1,1):q.f(el(d*.42,.43,.17,.17),'#ffffff');q.f(el(d*.39,.42,.085,.095),'#33261c');q.f(el(d*.42,.46,.03,.03),'#ffffff');q.f(el(d*.56,-.10,.11,.07),'#f29a86');q.f(el(d*.07,.10,.02,.026),'#4c8a3c')
    q.f([(.40*math.cos(t),-.10-.20*abs(math.sin(t)))for t in[math.pi+i/20*math.pi for i in range(21)]],None,'#33261c',.045,False)
@ad('barco')
def _(q):
    q.c.scale(.86,.86);q.f([(0,.60),(0,.90)],None,'#8a5a34',.04,False);q.f([(0,.90),(.27,.80),(0,.69)],'#e2513f')
    q.f([(-.42,-.10),(0,.64),(0,-.2)],'#fbe39a');q.f([(0,.64),(.42,-.10),(0,-.2)],'#f0c65c')
    q.f([(-.88,.04),(0,-.12),(.88,.04),(.48,-.52),(-.48,-.52)],'#f8d774');q.f([(-.88,.04),(0,-.12),(-.48,-.52)],'#fbe39a')
    o=lambda y,f:[(x,y+.055*math.sin(x*11+f))for x in[-.92+i/40*1.84 for i in range(41)]]
    q.f(o(-.44,.4)+[(.80,-.74),(-.80,-.74)],'#4f9fd0');q.f(o(-.60,2.2),None,'#a9d5ec',.04,False)
# ---------------------------------------------------------------- os do dia de calor
@ad('picole')
def _(q):
    q.c.rotate(-.16);q.c.scale(.94,.94);q.f([(-.10,-.40),(.10,-.40),(.10,-.82)]+[(.10*math.cos(t),-.82-.10*math.sin(t))for t in[i/10*math.pi for i in range(11)]]+[(-.10,-.82)],'#e8bd80');q.f([(0,-.52),(0,-.80)],None,'#c98f4e',.03,False)
    p=[(.46*math.cos(t),.44+.46*math.sin(t))for t in[i/20*math.pi for i in range(21)]]+[(-.46,-.38),(-.38,-.48),(.38,-.48),(.46,-.38)];q.f(p,'#e2513f')
    q.f([(.46*math.cos(t),.44+.46*math.sin(t))for t in[i/20*math.pi for i in range(21)]]+[(-.46,.30)]+[(-.46+.92*k/16,.26-.07*abs(math.sin(k/16*math.pi*3)))for k in range(17)]+[(.46,.30)],'#f79c8a')
    q.f(el(-.27,.52,.055,.17,r=-.18),'#fbd3c6');q.rosto(.02,-.06,.95)
    for x,y in((-.32,-.34),(.30,-.36),(.33,.12),(-.34,.10)):q.f(el(x,y,.022,.034),'#fbe39a')
@ad('caracol')
def _(q):
    q.f([(-.86,-.62),(-.60,-.44),(.30,-.44),(.40,-.18),(.42,.10),(.56,.24),(.76,.20),(.84,.02),(.80,-.30),(.66,-.56),(.44,-.64)],'#a5d68a')
    for x,y,u,v in((.54,.20,.46,.50),(.70,.20,.76,.50)):q.f([(x,y),(u,v)],None,'#a5d68a',.055,False);q.f(el(u,v,.055,.055),'#4a2c18')
    q.f(el(-.16,.06,.56,.56),'#e8bd80');q.f([(-.16+.50*(1-k/70)*math.cos(k/70*14.2+.4),.06+.50*(1-k/70)*math.sin(k/70*14.2+.4))for k in range(69)],None,'#d2503c',.075,False);q.f(el(-.44,.38,.11,.05,r=.75),'#f6dcb0')
    for d in(-1,1):q.f(el(.62+d*.085,.02,.030,.040),'#4a2c18')
    q.f([(.62+.07*math.cos(t),-.09-.055*abs(math.sin(t)))for t in[math.pi+i/12*math.pi for i in range(13)]],None,'#4a2c18',.028,False);q.f(el(.76,-.07,.05,.032),'#f29a86')
@ad('pinguim')
def _(q):
    q.c.translate(0,.04);q.c.scale(.92,.92)
    for d in(-1,1):q.f(el(d*.28,-.86,.24,.11),'#f29a3c');q.f(el(d*.60,-.22,.15,.36,r=d*.42),'#2f67a6')
    q.f([(.62*math.cos(t)*(1 if math.sin(t)<0 else .88),-.12+(.72 if math.sin(t)<0 else 1.0)*math.sin(t))for t in[i/60*6.2832 for i in range(61)]],'#3f7cc0')
    q.f(el(0,-.34,.42,.44),'#f7fafc');[q.f(el(d*.17,.36,.22,.25),'#f7fafc')for d in(-1,1)];q.f(el(0,.24,.30,.18),'#f7fafc')
    for d in(-1,1):q.f(el(d*.17,.40,.050,.066),'#33261c');q.f(el(d*.17+.016,.425,.016,.018),'#ffffff');q.f(el(d*.31,.25,.075,.048),'#f29a86')
    q.f([(-.12,.30),(.12,.30),(.02,.17),(-.02,.17)],'#f29a3c','#f29a3c',.03)
    q.f([(-.44,-.02),(.44,-.02),(.42,.10),(-.42,.10)],'#e2513f','#e2513f',.05);q.f([(.16,-.04),(.34,-.04),(.32,-.36),(.18,-.36)],'#e2513f','#e2513f',.05);[q.f(el(x,.04,.030,.030),'#fbe3c8')for x in(-.32,-.14,.04,.40)];q.f(el(.25,-.22,.030,.030),'#fbe3c8')
@ad('oculos')
def _(q):
    q.c.scale(.84,.84)
    q.f([(-.40,.14),(.40,.14)],None,'#f29a3c',.16,False)
    for d in(-1,1):
        q.f([(d*.86,.20),(d*.96,.30)],None,'#f29a3c',.13,False);q.f(el(d*.46,-.02,.45,.40),'#f29a3c');q.f(el(d*.46,-.03,.32,.28),'#2f5f73');q.f([(d*.46-.20,.02),(d*.46-.02,.20)],None,'#7fb6c4',.075,False);q.f([(d*.46-.06,-.02),(d*.46+.09,.14)],None,'#7fb6c4',.04,False)
# ---------------------------------------------------------------- os do dia de frio
@ad('gorro')
def _(q):
    q.c.scale(.92,.92);q.c.translate(0,-.06);p=[(.70*math.cos(t),-.30+.92*math.sin(t))for t in[i/40*math.pi for i in range(41)]];q.f(p+[(-.70,-.36),(.70,-.36)],'#d5452e')
    q.f([(x,-.02+.075*(1 if i%2 else-1))for i,x in enumerate([-.66+k*.132 for k in range(11)])],None,'#fbe3c8',.075,False)
    q.f([(x,y)for x,y in el(0,-.44,.80,.20)],'#fbe3c8')
    for i in range(9):x=-.60+i*.15;q.f([(x,-.33),(x,-.56)],None,'#e3c08e',.035,False)
    for i in range(9):a=i/9*6.283;q.f(el(.15*math.cos(a),.72+.15*math.sin(a),.12,.12),'#fff6e4')
    q.f(el(0,.72,.17,.17),'#fff6e4');[q.f(el(x,y,.05,.05,a0=.4,a1=3),None,'#e8cfa4',.03,False)for x,y in((-.10,.74),(.08,.80),(.03,.63))]
@ad('luva')
def _(q):
    q.c.rotate(.14);q.c.scale(.92,.92);q.f([(.36,-.16),(.62,.16),(.78,.12),(.80,-.04),(.56,-.40),(.34,-.52)],'#2f6c86','#2f6c86',.14)
    q.f([(-.46,-.46),(-.48,.30)]+[(.02+.50*math.cos(t),.34+.46*math.sin(t))for t in[math.pi-i/20*math.pi for i in range(21)]]+[(.50,-.46)],'#2f6c86','#2f6c86',.06)
    q.f(cor(.0,.16,.27),'#fbe3c8');q.f([(-.52,-.42),(.54,-.42),(.52,-.80),(-.50,-.80)],'#d5452e','#d5452e',.10);q.f([(-.50,-.46),(.52,-.46)],None,'#fbe3c8',.09,False)
    for i in range(6):x=-.40+i*.165;q.f([(x,-.58),(x,-.80)],None,'#ad3423',.035,False)
@ad('dente')
def _(q):
    p=[(-.02,.40),(-.26,.56),(-.58,.50),(-.70,.16),(-.58,-.20),(-.50,-.62),(-.36,-.78),(-.22,-.62),(-.14,-.30),(0,-.20),(.14,-.30),(.22,-.62),(.36,-.78),(.50,-.62),(.58,-.20),(.70,.16),(.58,.50),(.26,.56)];n=len(p);c=[]
    for i in range(n):
        a,b,d,e=[p[(i+k-1)%n]for k in range(4)]
        for t in[k/8 for k in range(8)]:c.append(tuple(.5*(2*b[z]+(d[z]-a[z])*t+(2*a[z]-5*b[z]+4*d[z]-e[z])*t*t+(3*b[z]-a[z]-3*d[z]+e[z])*t**3)for z in(0,1)))
    q.f(c,'#fffaf0','#c9d6de',.045);q.f(el(-.40,.30,.09,.15,r=-.5),'#ffffff');q.rosto(0,.10,1.15)
    for x,y,r in((.74,.66,.15),(-.78,-.46,.11)):q.f(est(x,y,r,r*.36,4),'#f8cb4a')
@ad('gato')
def _(q):
    q.c.translate(-.05,.04);q.c.scale(.90,.90);q.f([(.44,-.62),(.80,-.56),(.84,-.20),(.66,-.02)],None,'#8a94a3',.20,False);q.f(el(0,-.42,.68,.40),'#9aa5b4')
    for d in(-1,1):q.f([(d*.52,.10),(d*.56,.66),(d*.16,.44)],'#9aa5b4','#9aa5b4',.05);q.f([(d*.46,.28),(d*.48,.54),(d*.27,.42)],'#f2b3a4')
    q.f(el(0,.10,.60,.46),'#9aa5b4')
    for x in(-.14,0,.14):q.f([(x,.54),(x*.8,.36)],None,'#6f7a8a',.05,False)
    q.f(el(0,-.08,.27,.19),'#eef1f4')
    for d in(-1,1):
        q.f(el(d*.27,.16,.10,.07,a0=math.pi,a1=6.2832),None,'#3a2a20',.045,False);q.f(el(d*.40,-.03,.09,.055),'#f29a86')
        for y in(-.02,-.12):q.f([(d*.34,y),(d*.70,y+.03)],None,'#6f7a8a',.022,False)
    q.f([(-.06,.04),(.06,.04),(0,-.03)],'#e2786a','#e2786a',.03);q.f([(-.12,-.09),(-.06,-.14),(0,-.09),(.06,-.14),(.12,-.09)],None,'#3a2a20',.032,False)
    for d in(-1,1):q.f(el(d*.22,-.70,.18,.10),'#eef1f4')
@ad('bicicleta')
def _(q):
    q.c.scale(.92,.92);q.c.translate(0,.03)
    for x in(-.50,.50):q.f(el(x,-.32,.40,.40),'#6b4a26');q.f(el(x,-.32,.33,.33),'#93c22f');[q.f([(x+.12*math.cos(a),-.32+.12*math.sin(a)),(x+.32*math.cos(a),-.32+.32*math.sin(a))],None,'#c7de72',.03,False)for a in[k/8*6.283 for k in range(8)]];q.f(el(x,-.32,.10,.10),'#f4f2cc');[q.f(el(x+.17*math.cos(a+.39),-.32+.17*math.sin(a+.39),.022,.022),'#2a2014')for a in[k/8*6.283 for k in range(8)]]
    A_,B_,C_,D_,E_=(-.50,-.32),(.50,-.32),(-.22,.28),(.34,.30),(-.02,-.32)
    for a,b in((A_,C_),(C_,E_),(A_,E_),(E_,D_),(C_,D_),(B_,(.28,.52))):q.f([a,b],None,'#e2513f',.095,False)
    q.f([(-.22,.28),(-.26,.44)],None,'#7a7f88',.07,False);q.f([(-.42,.50),(-.10,.46)],None,'#4a2c18',.13,False);q.f([(.28,.52),(.24,.68),(.46,.72)],None,'#7a7f88',.075,False);q.f([(.40,.72),(.52,.72)],None,'#4a2c18',.11,False)
    q.f([(.46,.52),(.88,.52),(.80,.16),(.52,.16)],'#fbe3c8','#d8a765',.04);[q.f([(x,.50),(x*.9+.06,.18)],None,'#d8a765',.03,False)for x in(.58,.68,.78)];[q.f(el(x,y,.075,.065),'#f8cb4a')for x,y in((.56,.56),(.68,.60),(.80,.56))]
@ad('folha')
def _(q):
    q.c.scale(.88,.88);q.c.rotate(-.30);q.f([(0,-.50),(.03,-.72),(-.04,-.92)],None,'#a8602a',.08,False)
    P=[(0,.92),(.14,.60),(.34,.70),(.32,.40),(.70,.46),(.58,.22),(.86,.06),(.56,-.06),(.60,-.34),(.30,-.26),(0,-.56)];p=P+[(-x,y)for x,y in P[-2:0:-1]];q.f(p,'#e8823a','#e8823a',.09);q.f([(0,.62),(0,-.52)],None,'#f6b26a',.05,False)
    for d in(-1,1):
        for(a,b)in(((0,-.30),(d*.46,-.20)),((0,-.12),(d*.58,.10)),((0,.10),(d*.44,.34))):q.f([a,b],None,'#f6b26a',.04,False)
    q.rosto(0,.06,.95)
# ---------------------------------------------------------------- os do dia de passeio
@ad('abelha')
def _(q):
    q.c.rotate(.10);q.c.scale(.90,.90)
    for x,a,b,r in((-.06,.24,.42,.42),(.26,.22,.40,-.10)):q.f(el(x,.50,a,b,r=r),'#dceff8','#9cc6de',.045)
    for u,v,w in((-.74,.60,-.50),(-.46,.74,-.30)):q.f([((1-k)**2*-.44+2*k*(1-k)*w+k*k*u,(1-k)**2*.26+2*k*(1-k)*(v+.04)+k*k*v)for k in[i/14 for i in range(15)]],None,'#4a2c18',.055,False);q.f(el(u,v,.06,.06),'#4a2c18')
    p=el(0,-.14,.80,.50);q.c.save();q.c.new_path();[q.c.line_to(*k)for k in p];q.c.close_path();q.c.clip();q.f(p,'#f8cb4a')
    for x in(.04,.36,.68):q.f([(x+.11*math.cos((y+.14)*2.2),y)for y in[-.70+i/20*1.12 for i in range(21)]]+[(x+.17+.11*math.cos((y+.14)*2.2),y)for y in[.42-i/20*1.12 for i in range(21)]],'#5a3a20')
    q.c.restore();q.c.save();q.c.translate(-.40,-.12);q.rosto(0,.04,1.0);q.c.restore()
@ad('onibus')
def _(q):
    q.c.scale(.94,.94);q.c.translate(0,.04)
    q.f([(-.78,-.46),(-.78,.46),(-.66,.62),(.60,.62),(.74,.50),(.82,.10),(.82,-.46)],'#f8cb4a','#f8cb4a',.10);q.f([(-.66,.68),(.58,.68)],None,'#e2513f',.13,False)
    for a,b in((-.68,-.30),(-.20,.18),(.28,.68)):q.f([(a,.10),(b,.10),(b,.44),(a,.44)],'#dceff8','#dceff8',.06)
    for x,c,h in((-.49,'#e2aa80','#3e2417'),(-.01,'#a5714c','#221611'),(.46,'#e2aa80','#8a5a2b')):q.f(el(x,.24,.13,.14,a0=0,a1=6.2832),h);q.f(el(x,.19,.115,.115),c);[q.f(el(x+d*.045,.20,.016,.020),'#4a2c18')for d in(-1,1)];q.f(el(x,.155,.045,.035,a0=3.3,a1=6.1),None,'#c9402a',.022,False)
    q.f([(-.80,-.06),(.82,-.06)],None,'#e2513f',.07,False);q.f(el(.78,-.24,.055,.07),'#fff6d8');q.f([(-.10,-.20),(.12,-.20)],None,'#d99a14',.05,False)
    for x in(-.44,.44):q.f(el(x,-.50,.25,.25),'#3a3a44');q.f(el(x,-.50,.11,.11),'#d9dee4')
@ad('lupa')
def _(q):
    q.c.scale(.92,.92);q.c.rotate(-.78);q.f([(0,-.30),(0,-.46)],None,'#c3cad2',.20,False);q.f([(0,-.56),(0,-.92)],None,'#c98f4e',.24,False);q.f([(-.045,-.58),(-.045,-.88)],None,'#e3b67c',.05,False)
    q.f(el(0,.22,.58,.58),'#e2513f');q.f(el(0,.22,.45,.45),'#dceff8');q.c.save();q.c.translate(0,.20);q.c.rotate(.78)
    for x in(-.12,.02,.15):
        for d in(-1,1):q.f([(x*.6,0),(x*1.25,d*.10),(x*1.7,d*.20)],None,'#5a3a20',.030,False)
    for x,r in((-.23,.105),(-.04,.070),(.17,.125)):q.f(el(x,0,r*1.12,r),'#5a3a20')
    for d in(-1,1):q.f([(-.30,.05),(-.36,.07+d*.075+.03)],None,'#5a3a20',.026,False)
    q.f(el(-.27,.03,.016,.018),'#ffffff');q.c.restore();q.f(el(0,.22,.36,.36,a0=1.9,a1=2.9),None,'#ffffff',.06,False)
# ---------------------------------------------------------------- os do dia da festa
def suave(p,k=8):# contorno fechado que passa pelos pontos
    n=len(p);c=[]
    for i in range(n):
        a,b,d,e=[p[(i+j-1)%n]for j in range(4)]
        for t in[j/k for j in range(k)]:c.append(tuple(.5*(2*b[z]+(d[z]-a[z])*t+(2*a[z]-5*b[z]+4*d[z]-e[z])*t*t+(3*b[z]-a[z]-3*d[z]+e[z])*t**3)for z in(0,1)))
    return c
@ad('bandeirinha')
def _(q):
    b=lambda x,y,a,h,r:[(x+u*math.cos(r)-v*math.sin(r),y+u*math.sin(r)+v*math.cos(r))for u,v in((-a,0),(a,0),(a,-h),(0,-h*.72),(-a,-h))]
    q.c.translate(0,-.02);q.c.scale(.90,.90);q.f(b(-.66,.50,.21,.60,-.20),'#4fb3a6','#4fb3a6',.05);q.f(b(.66,.50,.21,.60,.20),'#f8cb4a','#f8cb4a',.05);q.f([(x,.66-.22*(1-(x/.94)**2))for x in[-.94+i/24*1.88 for i in range(25)]],None,'#8a5a34',.055,False)
    q.f(b(0,.42,.42,1.16,0),'#e2513f','#e2513f',.07);q.f([(-.42,.34),(.42,.34)],None,'#f79c8a',.05,False);q.rosto(0,-.04,.98)
@ad('fogueira')
def _(q):
    q.c.translate(0,.02);q.c.scale(.94,.94)
    for d in(-1,1):q.f([(-d*.74,-.86),(-d*.68,-.62),(d*.72,-.42),(d*.78,-.66)],'#a9713f','#a9713f',.08);q.f(el(d*.75,-.54,.085,.125,r=d*.14),'#e3b67c')
    q.f(suave([(-.50,-.52),(-.64,-.12),(-.46,.24),(-.32,.02),(-.14,.44),(.0,.94),(.20,.46),(.34,.14),(.48,.34),(.64,-.10),(.48,-.52),(0,-.62)]),'#f0703a');q.f(suave([(-.34,-.52),(-.44,-.18),(-.22,.08),(.0,.46),(.24,.08),(.44,-.18),(.34,-.52),(0,-.58)]),'#f8cb4a');q.rosto(0,-.18,1.0)
    for x,y in((-.60,.62),(.58,.70),(-.30,.80)):q.f(el(x,y,.045,.06),'#f29a3c')
@ad('sanfona')
def _(q):
    q.c.rotate(.10);q.c.scale(.90,.90)
    for i in range(6):x=-.40+i*.16;q.f([(x-.08,.44+.05*abs(i-2.5)-.05),(x,.52-.04*abs(i-2.5)),(x+.08,.44+.05*abs(i-2.5)-.05),(x+.08,-.50),(x,-.58),(x-.08,-.50)],'#fbe3c8'if i%2 else'#f3b69c','#fbe3c8'if i%2 else'#f3b69c',.02)
    q.f([(-.44,.58),(-.94,.50),(-.94,-.62),(-.44,-.66)],'#e2513f','#e2513f',.09);q.f([(.50,.58),(.92,.50),(.92,-.62),(.50,-.66)],'#e2513f','#e2513f',.09)
    q.f([(-.93,.42),(-.70,.44),(-.70,-.56),(-.93,-.54)],'#fffaf0','#fffaf0',.03);[q.f([(-.93,.42-i*.165),(-.70,.42-i*.165)],None,'#d9cbb0',.02,False)for i in range(1,6)];[q.f([(-.90,.42-i*.165),(-.80,.42-i*.165)],None,'#3a2a20',.07,False)for i in(1,2,4,5)]
    for y in(.32,.08,-.16,-.40):
        for x in(.62,.80):q.f(el(x,y,.055,.055),'#f8cb4a')
    q.rosto(.02,-.04,.92)
SO=sys.argv[1:]
for n,f in AD.items():
    if not SO or n in SO:q=Q();f(q);q.salva('ad_'+n)
for n,(c,b)in{'bottom_a':('#e2513f','estrela'),'bottom_b':('#4fb3a6','sol'),'bottom_c':('#f2b63c','coracao')}.items():
    if SO and n not in SO:continue
    q=Q();q.f(el(0,0,.92,.92),'#d9d4c8');q.f(el(0,0,.86,.86),c);q.c.save();q.c.scale(.62,.62);AD[b](q);q.c.restore();q.f(el(-.42,.55,.26,.09,r=.6),'#ffffff');q.salva(n,False)
# os cartoes dela saem de cartoes.py
# o azulejo agora sai de superficies.py e a vista da janela de paisagem.py (os dois rodam dentro do Blender)
print('ok')
