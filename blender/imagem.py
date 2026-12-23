# Imagens so com numpy e bpy (sem cv2, PIL ou scipy). Linha 0 = topo da imagem, valores 0..1.
import bpy,os,numpy as np
RAIZ=os.path.dirname(os.path.dirname(os.path.abspath(__file__)));ARTE=RAIZ+'/arte/'
def le(cam,canais=3):
    im=bpy.data.images.load(cam);im.colorspace_settings.name='Non-Color';w,h=im.size;a=np.empty(w*h*im.channels,'f4');im.pixels.foreach_get(a);a=a.reshape(h,w,im.channels)[::-1,:,:canais].copy();bpy.data.images.remove(im);return a
def salva(cam,a,q=97):
    'q=100 grava WebP sem perda'
    a=np.clip(np.asarray(a,'f4'),0,1);h,w=a.shape[:2]
    if a.ndim==2:a=np.dstack([a]*3)
    alfa=a.shape[2]==4
    if not alfa:a=np.dstack([a,np.ones((h,w),'f4')])
    im=bpy.data.images.new('sai',w,h,alpha=alfa);im.colorspace_settings.name='Non-Color';im.alpha_mode='STRAIGHT' if alfa else 'NONE'
    im.pixels.foreach_set(a[::-1].astype('f4').ravel());im.file_format='PNG' if cam.endswith('.png') else 'WEBP';im.save(filepath=cam,quality=q);bpy.data.images.remove(im)
def gauss(a,s,sy=None,volta=False):
    'desfoque gaussiano separavel; volta=True trata a imagem como azulejo'
    sy=s if sy is None else sy;a=np.asarray(a,'f4');b=a if a.ndim==3 else a[...,None]
    for eixo,sg in((1,s),(0,sy)):
        if sg<=0:continue
        r=max(1,int(sg*3+.5));k=np.exp(-.5*(np.arange(-r,r+1)/sg)**2).astype('f4');k/=k.sum();n=b.shape[eixo];p=[(0,0)]*3;p[eixo]=(r,r);e=np.pad(b,p,'wrap' if volta else 'edge');o=np.zeros_like(b)
        for i,x in enumerate(k):o+=x*(e[:,i:i+n] if eixo==1 else e[i:i+n])
        b=o
    return b if a.ndim==3 else b[...,0]
def metade(a):h,w=a.shape[:2];a=a[:h//2*2,:w//2*2];return(a[::2,::2]+a[1::2,::2]+a[::2,1::2]+a[1::2,1::2])/4
def hsv(a):
    mx=a.max(-1);mn=a.min(-1);d=mx-mn+1e-9;r,g,b=a[...,0],a[...,1],a[...,2]
    h=np.where(mx==r,(g-b)/d%6,np.where(mx==g,(b-r)/d+2,(r-g)/d+4))*60;return np.dstack([h,d/(mx+1e-9),mx])
def lum(a):return a[...,0]*.299+a[...,1]*.587+a[...,2]*.114
def de_hex(h):return np.array([int(h[i:i+2],16)/255 for i in(1,3,5)],'f4')
def mistura(a,b,t):
    t=np.asarray(t,'f4');t=t[...,None] if t.ndim==2 else t;return np.asarray(a,'f4')*(1-t)+np.asarray(b,'f4')*t
def passo(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
# ruido que fecha nas bordas (espectro de Fourier): escala em ciclos por imagem
def ruido(h,w,fx,fy,sem=0,exp=1.0,banda=None):
    'ruido periodico com queda 1/f^exp a partir das frequencias fx,fy; media 0, desvio 1'
    g=np.random.default_rng(sem);z=np.fft.rfft2(g.standard_normal((h,w)));kx=np.fft.rfftfreq(w)*w/fx;ky=(np.fft.fftfreq(h)*h/fy)[:,None];k=np.sqrt(kx*kx+ky*ky)
    f=np.exp(-.5*((k-1)/banda)**2) if banda else 1/(1+k**2)**(exp/2+.5)
    f=np.array(f);f[0,0]=0;a=np.fft.irfft2(z*f,(h,w));a-=a.mean();return(a/a.std()).astype('f4')
def normal_de(alt,px):
    'mapa de normais OpenGL (+Y para cima) de uma altura periodica; alt em unidades, px = pixels por unidade'
    gx=(np.roll(alt,-1,1)-np.roll(alt,1,1))*px/2;gy=(np.roll(alt,1,0)-np.roll(alt,-1,0))*px/2
    n=np.dstack([-gx,-gy,np.ones_like(alt)]);n/=np.linalg.norm(n,axis=2,keepdims=True);return n*.5+.5
