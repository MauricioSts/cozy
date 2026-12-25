# As duas peles do bolo de fuba, desenhadas por numpy: em cima da imagem a casca assada, embaixo o miolo com os furos da massa, o grao do fuba e a erva-doce.
# Cada uma cobre 4 x 4 unidades e fecha nas bordas. uso: blender -b -P blender/bolo.py
import os,sys;sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from imagem import *
L=1024;PX=L/4;g=np.random.default_rng(6)
def espalha(alt,cor,rug,n,r0,r1,fundo,tinta,quanto,chato=(.6,1.),beira=None,potencia=2.2):
    'n manchas ovais: afundam (ou sobem) e tingem'
    for _ in range(n):
        r=r0+(r1-r0)*g.random()**potencia;a=g.uniform(0,np.pi);k=g.uniform(*chato);cx,cy=g.uniform(0,4,2);m=int(r*1.35*PX)+2;iy=np.arange(int(cy*PX)-m,int(cy*PX)+m+1);ix=np.arange(int(cx*PX)-m,int(cx*PX)+m+1)
        dx=(ix/PX-cx)[None,:];dy=(iy/PX-cy)[:,None];u=dx*np.cos(a)+dy*np.sin(a);v=-dx*np.sin(a)+dy*np.cos(a);an=np.arctan2(v,u);f=1+.14*np.sin(an*2+cx*9)+.10*np.sin(an*3+cy*7)+.05*np.sin(an*5+cx*31);d=np.hypot(u,v/k)/(r*f);w=1-passo(.55,1.,d)
        if not w.any():continue
        z=np.ix_(iy%L,ix%L);alt[z]+=fundo*r*w;cor[z]=mistura(cor[z],tinta,w*quanto)
        if beira is not None:e=np.exp(-((d-1.02)/.13)**2);cor[z]=mistura(cor[z],beira,e*.35);alt[z]+=.10*r*e
        rug[z]=rug[z]*(1-w*.4)+.95*w*.4
# casca: assada, quase lisa, com poros finos e manchas de forno
n1=ruido(L,L,3,3,1,1.2);n2=ruido(L,L,14,14,2,.9);n3=ruido(L,L,120,120,3,.5);n4=ruido(L,L,46,46,4,.7)
alt=.012*n2+.004*n4+.0022*n3;cor=mistura(np.ones((L,L,1),'f4')*de_hex('#D79A45'),de_hex('#B4702A'),passo(-.6,2.2,n1+.35*n2));cor=mistura(cor,de_hex('#E9BB6C'),passo(.5,2.4,n2+.4*n4)*.55);rug=np.clip(.62+.05*n4,.4,.9)
espalha(alt,cor,rug,1500,.008,.030,-.9,de_hex('#8E5420'),.55);espalha(alt,cor,rug,160,.03,.075,-.35,de_hex('#A9682A'),.35);espalha(alt,cor,rug,700,.006,.016,.5,de_hex('#F0CC86'),.5)
casca=(alt,cor*(1+.035*n3)[...,None],rug)
# miolo: fofo, amarelo, cheio de furos de todo tamanho
m1=ruido(L,L,5,5,11,1.1);m2=ruido(L,L,34,34,12,.8);m3=ruido(L,L,150,150,13,.4)
alt=.010*m1+.016*m2+.006*m3;cor=mistura(np.ones((L,L,1),'f4')*de_hex('#F0CD78'),de_hex('#E2B355'),passo(-.8,2.,m1+.5*m2));cor=mistura(cor,de_hex('#FBE7AE'),passo(.3,2.,m2)*.6);rug=np.full((L,L),.88,'f4')
espalha(alt,cor,rug,2600,.010,.034,-1.1,de_hex('#C48A36'),.60);espalha(alt,cor,rug,430,.030,.085,-.85,de_hex('#B97E30'),.62,(.45,1.),de_hex('#FFEFC0'));espalha(alt,cor,rug,2200,.006,.013,1.1,de_hex('#F6B93A'),.75)
for _ in range(34): # erva-doce: um graozinho comprido e riscado
    cx,cy=g.uniform(0,4,2);a=g.uniform(0,np.pi);l=g.uniform(.055,.085);h=l*.34;m=int(l*1.2*PX)+2;iy=np.arange(int(cy*PX)-m,int(cy*PX)+m+1);ix=np.arange(int(cx*PX)-m,int(cx*PX)+m+1);dx=(ix/PX-cx)[None,:];dy=(iy/PX-cy)[:,None];u=dx*np.cos(a)+dy*np.sin(a);v=-dx*np.sin(a)+dy*np.cos(a);d=(u/l)**2+(v/h)**2;w=1-passo(.75,1.,d)
    z=np.ix_(iy%L,ix%L);alt[z]=alt[z]*(1-w)+w*(.03+.030*np.sqrt(np.clip(1-d,0,1))+.004*np.cos(v/h*9));cor[z]=mistura(cor[z],mistura(de_hex('#8C8A3C')[None,None]*np.ones(w.shape+(1,)),de_hex('#5F5B24'),.5+.5*np.cos(v/h*9)),w*.92)
miolo=(alt,cor*(1+.05*m3)[...,None],rug)
C,N,O=[],[],[]
for a,c,r in(casca,miolo):
    fundo=gauss(a,9,volta=True);ao=np.clip(.94+(a-fundo)*11,.32,1);C.append(c*np.clip(.62+.42*ao,0,1.04)[...,None]);N.append(normal_de(gauss(a,.7,volta=True),PX*.55));O.append(np.dstack([ao,np.clip(r,0,1),np.zeros_like(a)]))
salva(ARTE+'bolo.webp',np.vstack(C),93);salva(ARTE+'bolo_normal.webp',np.vstack(N),94);salva(ARTE+'bolo_orm.webp',np.vstack(O),90);print('BOLO ok',[round(float(x[0].std()),4)for x in(casca,miolo)])
