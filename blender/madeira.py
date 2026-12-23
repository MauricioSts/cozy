# ANTIGO: substituido por superficies.py. Rodar este arquivo estragaria as texturas novas.
raise SystemExit("substituido por blender/superficies.py")
# Balcao: tabuas com veio nitido e marcas de uso (cor, vista de cima). uso: python3 blender/madeira.py
import os,re;RAIZ=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
import sys;sys.argv=['x','1','1','x'];exec(open(RAIZ+'/blender/base_modelagem.py').read())
import cv2,numpy as np
def nos(m):t=m.node_tree;return t.nodes,t.links,bsdf(m)
def wood(i,a,b2):
    m=mat('w%d'%i,a,.5);N,L,b=nos(m);tc=N.new('ShaderNodeTexCoord');mp=N.new('ShaderNodeMapping');mp.inputs['Scale'].default_value=(.16,1.5,1);mp.inputs['Location'].default_value=(i*3.1,i*1.7,i);L.new(tc.outputs['Object'],mp.inputs[0])
    n=N.new('ShaderNodeTexNoise');n.inputs['Scale'].default_value=1.1;n.inputs['Detail'].default_value=3;n.inputs['Distortion'].default_value=.6;L.new(mp.outputs[0],n.inputs['Vector'])
    k=N.new('ShaderNodeMath');k.operation='MULTIPLY';k.inputs[1].default_value=11;L.new(n.outputs[0],k.inputs[0]);p=N.new('ShaderNodeMath');p.operation='PINGPONG';p.inputs[1].default_value=1;L.new(k.outputs[0],p.inputs[0])
    m2=N.new('ShaderNodeMapping');m2.inputs['Scale'].default_value=(.5,14,1);L.new(tc.outputs['Object'],m2.inputs[0]);f=N.new('ShaderNodeTexNoise');f.inputs['Scale'].default_value=6;f.inputs['Detail'].default_value=6;L.new(m2.outputs[0],f.inputs['Vector'])
    x=N.new('ShaderNodeMix');x.inputs[0].default_value=.55;L.new(p.outputs[0],x.inputs[2]);L.new(f.outputs[0],x.inputs[3])
    r=N.new('ShaderNodeValToRGB');r.color_ramp.elements[0].color=lin(b2);r.color_ramp.elements[1].color=lin(a);r.color_ramp.elements[0].position=.12;r.color_ramp.elements[1].position=.62;L.new(x.outputs[0],r.inputs[0]);L.new(r.outputs[0],b.inputs['Base Color'])
    bp=N.new('ShaderNodeBump');bp.inputs['Strength'].default_value=.25;bp.inputs['Distance'].default_value=.02;L.new(f.outputs[0],bp.inputs['Height']);L.new(bp.outputs[0],b.inputs['Normal']);return m
WW=[wood(i,a,b)for i,(a,b)in enumerate([('#C99A68','#A5764A'),('#D0A372','#AD7F52'),('#C39360','#9D6E43'),('#CC9E6C','#A87A4D')])]
random.seed(2);y=-10
i=0
while y<10:
    h=2.9;x=-16+random.uniform(0,5)
    while x<9:
        l=random.uniform(9,14);o=add(prism(rr(l-.03,h-.035,.05),.3),'t',WW[random.randrange(4)],(x+l/2,y+h/2,-.3),bev=.03,seg=3);x+=l
    y+=h
add(prism(rr(60,60,.1),.1),'fundo',mat('esc','#5A3A20',.9),(0,0,-.42))
cd=bpy.data.cameras.new('c');cd.type='ORTHO';cam=bpy.data.objects.new('c',cd);C.objects.link(cam);cam.location=(0,0,20);cd.ortho_scale=18;S.camera=cam;mundo((1,1,1),1.05)
S.render.engine='CYCLES';S.cycles.device='CPU';S.cycles.samples=20;S.cycles.use_denoising=True;S.render.resolution_x=1536;S.render.resolution_y=1536;S.view_settings.view_transform='Standard';S.render.filepath='/tmp/mad.png';bpy.ops.render.render(write_still=True)
im=cv2.imread('/tmp/mad.png');k=1536/18;im=im[round((9-7.4)*k):round((9+7.1)*k)];im=np.hstack([im,im[:,::-1]]);# 5 tabuas exatas, espelhado: sem emenda
cv2.imwrite(RAIZ+'/arte/madeira.webp',im,[cv2.IMWRITE_WEBP_QUALITY,88]);print('MADEIRA',im.shape)
