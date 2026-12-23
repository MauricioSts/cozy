# Previa do que o motor ve: GLB + texturas exportadas. blender -b -P blender/previa.py -- saida.png [zoom=1] [cam=66] [mesa=1] peca[@x,y,z[,giroY]] ...
import sys,os;sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from base_modelagem import *
from imagem import *
A_=sys.argv[sys.argv.index('--')+1:];sai_=A_[0];op=dict(x.split('=')for x in A_[1:]if '='in x);L_=[x for x in A_[1:]if '='not in x];rot=float(op.get('cam',66))
def img(c,nc):i=bpy.data.images.load(c,check_existing=True);i.colorspace_settings.name='Non-Color' if nc else 'sRGB';return i
def material(cor,nor,orm,esc=None,tinta=(1,1,1)):
    m=bpy.data.materials.new('p');m.use_nodes=True;t=m.node_tree;N=t.nodes;L=t.links;b=bsdf(m);tc=N.new('ShaderNodeTexCoord');mp=N.new('ShaderNodeMapping');L.new(tc.outputs['UV'],mp.inputs[0])
    if esc:mp.inputs['Scale'].default_value=esc
    def tex(c,nc):x=N.new('ShaderNodeTexImage');x.image=img(c,nc);L.new(mp.outputs[0],x.inputs[0]);return x
    x=tex(cor,False);mu=N.new('ShaderNodeMix');mu.data_type='RGBA';mu.blend_type='MULTIPLY';mu.inputs[0].default_value=1;mu.inputs[7].default_value=(*tinta,1);L.new(x.outputs[0],mu.inputs[6]);L.new(mu.outputs[2],b.inputs['Base Color'])
    if os.path.exists(nor):n=N.new('ShaderNodeNormalMap');L.new(tex(nor,True).outputs[0],n.inputs['Color']);L.new(n.outputs[0],b.inputs['Normal'])
    if os.path.exists(orm):s=N.new('ShaderNodeSeparateColor');L.new(tex(orm,True).outputs[0],s.inputs[0]);L.new(s.outputs[1],b.inputs['Roughness']);L.new(s.outputs[2],b.inputs['Metallic'])
    # costas transparentes, como o motor
    g=N.new('ShaderNodeNewGeometry');tr=N.new('ShaderNodeBsdfTransparent');ms=N.new('ShaderNodeMixShader');L.new(g.outputs['Backfacing'],ms.inputs[0]);L.new(b.outputs[0],ms.inputs[1]);L.new(tr.outputs[0],ms.inputs[2]);o=next(n for n in N if n.type=='OUTPUT_MATERIAL');L.new(ms.outputs[0],o.inputs[0]);return m
cx,mx=0,0;ob=[]
def poe(n,x=None,y=0,z=0,ry=0):
    global cx
    bpy.ops.import_scene.gltf(filepath=ARTE+n+'.glb');o=bpy.context.selected_objects[0];o=o if o.type=='MESH' else o.children[0];o.data.materials.clear();o.data.materials.append(material(ARTE+n+'_cor.webp',ARTE+n+'_normal.webp',ARTE+n+'_orm.webp'))
    if x is None:x=cx-min(v.co.x for v in o.data.vertices)+.25;cx=x+max(v.co.x for v in o.data.vertices)
    o.rotation_mode='XYZ';o.rotation_euler=(0,0,0)if abs(o.matrix_world[1][1])>.5 else(math.pi/2,0,0);o.matrix_world=Matrix.Translation((x,-z,y))@Matrix.Rotation(ry,4,'Z')@o.matrix_world.to_3x3().to_4x4();ob.append(o)
for x in L_:
    n,_,c=x.partition('@');c=[float(q)for q in c.split(',')]if c else[];poe(n,*c)
bpy.context.view_layer.update();pts=[o.matrix_world@V(c)for o in ob for c in o.bound_box];lo=V([min(p[i]for p in pts)for i in range(3)]);hi=V([max(p[i]for p in pts)for i in range(3)]);ce=(lo+hi)/2
if op.get('mesa','1')=='1':
    o=add(prism([(-60,-60),(60,-60),(60,60),(-60,60)],.01),'mesa',material(ARTE+'madeira.webp',ARTE+'madeira_normal.webp',ARTE+'madeira_orm.webp',(1/36,1/14.5,1)),(0,0,-.011),sm=False);u=o.data.uv_layers.new()
    for l in o.data.loops:c=o.data.vertices[l.vertex_index].co;u.data[l.index].uv=(c.x,c.y)
a=math.radians(rot);d=V((0,-math.cos(a),math.sin(a)));W=max(hi.x-lo.x,((hi.y-lo.y)*math.sin(a)+(hi.z-lo.z)*math.cos(a))*1.6)/float(op.get('zoom',1))*1.12
cam_(ce+d*W*2.2,ce,36*2.2);mundo((1,1,1),.55,ARTE+'luz_sala.hdr')
sl=bpy.data.lights.new('s','SUN');sl.energy=float(op.get('sol',2.6));sl.angle=.10;sl.color=(1,.93,.84);so=bpy.data.objects.new('s',sl);C.objects.link(so);so.rotation_euler=(.62,.0,.62-math.pi)if op.get('luz')=='tras' else(-.55,-.35,0)
S.render.engine='CYCLES';S.cycles.device='CPU';S.cycles.samples=int(op.get('am',48));S.cycles.use_denoising=True;S.cycles.max_bounces=4;S.render.resolution_x=int(op.get('w',1500));S.render.resolution_y=int(op.get('h',940));S.view_settings.view_transform='Standard';S.view_settings.exposure=float(op.get('ex',-.15));S.render.filepath=sai_;bpy.ops.render.render(write_still=True)
