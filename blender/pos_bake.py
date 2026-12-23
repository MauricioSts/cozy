# ANTIGO: substituido por forno.py. Rodar este arquivo estragaria as texturas novas.
raise SystemExit("substituido por blender/forno.py")
# Mapa de tinta (onde o jogador pinta) e mascara de metal. Rodar depois do bake.
import cv2,numpy as np,os;A=os.path.dirname(os.path.abspath(__file__))+'/../arte/'
for n in('base','base_quatro','base_colunas','tampa'):
    im=cv2.imread(A+n+'_cor.webp').astype('f4');h=cv2.cvtColor((im/255).astype('f4'),cv2.COLOR_BGR2HSV);m=((h[...,0]>140)&(h[...,0]<200)&(h[...,1]>.18)).astype('f4');m=cv2.GaussianBlur(m,(0,0),.8)
    l=cv2.cvtColor((im/255).astype('f4'),cv2.COLOR_BGR2GRAY);r=l/np.percentile(l[m>.5],80)*.5;cv2.imwrite(A+n+'_tinta.webp',(np.dstack([m*0,m,np.clip(r,0,1)])*255).astype(np.uint8),[cv2.IMWRITE_WEBP_QUALITY,95])
for n in('faca','cortador','cuba','torneira','registro','puxador'):
    f=A+n+'_orm.webp'
    if not os.path.exists(f):continue
    o=cv2.imread(f);h=cv2.cvtColor(cv2.imread(A+n+'_cor.webp'),cv2.COLOR_BGR2HSV);lim=130 if n=='puxador' else 40
    o[...,0]=np.where((h[...,1]<lim)|((n=='puxador')&(h[...,0]>15)&(h[...,0]<35)),215,0);cv2.imwrite(f,o,[cv2.IMWRITE_WEBP_QUALITY,95])
