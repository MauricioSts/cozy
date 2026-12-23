# Modela, faz bake e exporta as pecas da fase 1.  uso: python3 blender/fase01.py [nome ...]
import os,sys,json,time
RAIZ=os.path.dirname(os.path.dirname(os.path.abspath(__file__)));SO=sys.argv[1:]
exec(open(RAIZ+'/blender/base_modelagem.py').read())
import numpy as np,cv2
S.render.engine='CYCLES';S.cycles.device='CPU';S.render.bake.margin=6
if not S.world:S.world=bpy.data.worlds.new('w')
def torno(pf,m,n=64,nome='torno',loc=(0,0,0),lados=None):
    bm=bmesh.new();pr=None
    for r,z in pf:
        R=[bm.verts.new((max(r,.0005)*math.cos(i/n*2*math.pi),max(r,.0005)*math.sin(i/n*2*math.pi),z))for i in range(n)]
        if pr:
            for i in range(n):bm.faces.new((pr[i],pr[(i+1)%n],R[(i+1)%n],R[i]))
        pr=R
    bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=.0008)
    if pf[0][1]>pf[-1][1]:bmesh.ops.reverse_faces(bm,faces=bm.faces)
    return add(bm,nome,m,loc)
def sub(o,l=1):q=o.modifiers.new('q','SUBSURF');q.levels=l;q.render_levels=l;return o
def tubo(pts,r,m,ciclo=False,rot=(0,0,0),loc=(0,0,0),res=5):
    cu=bpy.data.curves.new('t','CURVE');cu.dimensions='3D';cu.bevel_depth=r;cu.bevel_resolution=res;cu.use_fill_caps=True;sp=cu.splines.new('POLY');sp.points.add(len(pts)-1);sp.use_cyclic_u=ciclo
    for i,p in enumerate(pts):sp.points[i].co=(*p,1)
    o=bpy.data.objects.new('t',cu);C.objects.link(o);cu.materials.append(m);o.rotation_euler=rot;o.location=loc;return o
def risco(m,forca=.05):# microrriscos
    t=m.node_tree;N,L=t.nodes,t.links;b=bsdf(m);tc=N.new('ShaderNodeTexCoord');mp=N.new('ShaderNodeMapping');mp.inputs['Scale'].default_value=(1.5,22,8);mp.inputs['Rotation'].default_value=(0,0,.5);n=N.new('ShaderNodeTexNoise');n.inputs['Scale'].default_value=2.2;n.inputs['Detail'].default_value=8
    L.new(tc.outputs['Object'],mp.inputs[0]);L.new(mp.outputs[0],n.inputs['Vector']);r=N.new('ShaderNodeMapRange');r.inputs[1].default_value=.35;r.inputs[2].default_value=.75;r.inputs[3].default_value=.30;r.inputs[4].default_value=.52;L.new(n.outputs[0],r.inputs[0]);L.new(r.outputs[0],b.inputs['Roughness']);return m
P={}
def peca(nome,res=512,ao=24):
    def d(f):P[nome]=(f,res,ao);return f
    return d
teal=lambda:risco(mat('teal','#4FA79B',.36,bump=.04,bs=60));creme=lambda:mat('creme','#F1E6CF',.5,bump=.05,bs=40);verm=lambda:mat('verm','#DE4A34',.34,bump=.03,bs=50);sil=lambda:mat('sil','#F7F1E4',.7)
bamb=lambda:mat('mad','#C08A50',.6,c2='#DBB07A',scale=2.2,stretch=(.35,5,1),bump=.25,bs=9)
W,D,H=7.6,5.6,1.15
CEL=[(-1.95,0,3.1,4.95),(1.65,1.3,3.7,2.4),(1.65,-1.3,3.7,2.4)]
CEL4=[(-1.95,1.3,3.1,2.4),(-1.95,-1.3,3.1,2.4)]+CEL[1:]
CEL3=[(-2.27,0,2.46,4.95),(.35,0,2.46,4.95),(2.62,0,1.86,4.95)]
def base(CEL):
    t=teal();c=creme();cel(CEL,W,D,H,.95,.36,t,c)
    p=rr(W-.2,D-.2,.86,14);tubo([(x,y,H+.005)for x,y in p],.045,sil(),True)
    for x in(-2,2):
        add(prism(rr(1.5,.3,.1),.34),'enc',t,(x,-D/2-.02,.28),bev=.06)
        for s in(-.5,.5):
            bm=bmesh.new();bmesh.ops.create_cone(bm,segments=20,radius1=.13,radius2=.13,depth=.5,cap_ends=True);add(bm,'dob',t,(x+s,D/2+.1,H-.08),(0,math.pi/2,0),bev=.03)
for nb,cb in(('base',CEL),('base_quatro',CEL4),('base_colunas',CEL3)):peca(nb,1024,48)(lambda cb=cb:base(cb))
@peca('tampa',1024,48)
def _():# origem na dobradica
    t=teal();y0=-D/2-.1
    add(prism(rr(W+.08,D+.08,.99,14),.42),'t',t,(0,y0,0),bev=.13,seg=6);add(prism(rr(W-1.0,D-1.0,.62,12),.08),'rel',t,(0,y0,.40),bev=.06,seg=4)
    add(prism(rr(W-.42,D-.42,.76,12),.06),'int',creme(),(0,y0,-.05),bev=.02)
    bm=bmesh.new();bmesh.ops.create_cone(bm,segments=20,radius1=.12,radius2=.12,depth=.46,cap_ends=True)
    for x in(-2,2):
        bm=bmesh.new();bmesh.ops.create_cone(bm,segments=20,radius1=.12,radius2=.12,depth=.46,cap_ends=True);add(bm,'d',t,(x,0,-.02),(0,math.pi/2,0),bev=.03)
        add(prism(rr(1.3,.22,.08),.1),'dente',t,(x,-D-.18,.2),bev=.04)
@peca('trava',512)
def _():# origem no pino de baixo; em pe = fechada
    v=verm();add(prism(rr(1.2,1.3,.2,8),.2),'c',v,(0,0,.62),(math.pi/2,0,0),bev=.075,seg=5);add(prism(rr(.8,.16,.07),.1),'g1',v,(0,-.2,.42),(math.pi/2,0,0),bev=.04);add(prism(rr(.8,.16,.07),.1),'g2',v,(0,-.2,.66),(math.pi/2,0,0),bev=.04)
    add(prism(rr(1.1,.34,.1),.13),'gan',v,(0,.06,1.14),bev=.05)
def poros(m,sc=16,st=.8,prof=.05):
    t=m.node_tree;N,L=t.nodes,t.links;b=bsdf(m);tc=N.new('ShaderNodeTexCoord');v=N.new('ShaderNodeTexVoronoi');v.inputs['Scale'].default_value=sc;n=N.new('ShaderNodeTexNoise');n.inputs['Scale'].default_value=sc*.25;ad=N.new('ShaderNodeMix');ad.data_type='VECTOR';ad.inputs[0].default_value=.12
    L.new(tc.outputs['Object'],n.inputs['Vector']);L.new(tc.outputs['Object'],ad.inputs[4]);L.new(n.outputs[1],ad.inputs[5]);L.new(ad.outputs[1],v.inputs['Vector']);r=N.new('ShaderNodeValToRGB');r.color_ramp.elements[0].position=.1;r.color_ramp.elements[1].position=.42;L.new(v.outputs[0],r.inputs[0]);bp=N.new('ShaderNodeBump');bp.inputs['Strength'].default_value=st;bp.inputs['Distance'].default_value=prof;L.new(r.outputs[0],bp.inputs['Height']);L.new(bp.outputs[0],b.inputs['Normal']);return m
def rosca(s):
    m=poros(mat('polv','#F3E2BC',.9,c2='#D9A862',scale=1.6,lo=.42,hi=.78),9,.7,.06);bm=bmesh.new();A,B=64,28;G=[];of=V((s*5,s*2,0))
    for i in range(A):
        a=i/A*2*math.pi;R=.385*(1+.05*math.sin(a*2+s)+.05*noise.noise(V((math.cos(a),math.sin(a),s))));r=.205*(1+.16*noise.noise(V((math.cos(a)*2,math.sin(a)*2,s+4))))
        l=[]
        for j in range(B):
            b=j/B*2*math.pi;p=V(((R+r*math.cos(b))*math.cos(a),(R+r*math.cos(b))*math.sin(a),r*.92*math.sin(b)));p*=1+.05*noise.noise(p*5+of);p.z=max(p.z,-.16)+.16;l.append(bm.verts.new(p))
        G.append(l)
    for i in range(A):
        for j in range(B):bm.faces.new((G[i][j],G[(i+1)%A][j],G[(i+1)%A][(j+1)%B],G[i][(j+1)%B]))
    add(bm,'r',m)
for k in range(3):peca('polvilho%d'%k,512,24)(lambda k=k:rosca(k+1))
def estr(R=.58,r=.36,n=5,arr=.10):
    p=[]
    for i in range(n*2):a=math.pi/2+i*math.pi/n;q=R if i%2==0 else r;p.append(V((q*math.cos(a),q*math.sin(a))))
    o=[]
    for i in range(len(p)):
        a,b,c=p[i-1],p[i],p[(i+1)%len(p)];u=(a-b).normalized();w=(c-b).normalized();k=arr*(1.5 if i%2==0 else 1)
        for t in[j/5 for j in range(6)]:o.append(tuple((b+u*k)*(1-t)**2+2*b*t*(1-t)+(b+w*k)*t*t))
    return o
def batata():
    m=mat('bat','#E8822E',.55,c2='#F3A24C',scale=2.4,bump=.18,bs=14);t=m.node_tree;return m
casca=lambda:mat('casca','#8E3F48',.7,c2='#A85A58',scale=4,bump=.4,bs=10)
def disco(furo):
    p=[(1.02*(1+.035*math.sin(a*2+1)+.03*math.sin(a*3))*math.cos(a),1.02*(1+.035*math.sin(a*2+1)+.03*math.sin(a*3))*math.sin(a))for a in[i/72*2*math.pi for i in range(72)]]
    c=casca();o=add(prism(p,.36),'d',[batata(),c],bev=.045,seg=3)
    for f in o.data.polygons:f.material_index=1 if abs(f.normal.z)<.5 else 0
    if furo:
        k=add(prism(estr(.6,.38),1),'cut',o.data.materials[0],(0,0,-.3));k.hide_render=True;q=o.modifiers.new('c','BOOLEAN');q.object=k;q.solver='EXACT';q.operation='DIFFERENCE'
        while o.modifiers[0].type!='BOOLEAN':o.modifiers.move(len(o.modifiers)-1,0)if hasattr(o.modifiers,'move')else o.modifiers.remove(o.modifiers[0])
peca('fatia',512)(lambda:disco(False));peca('fatia_furo',512)(lambda:disco(True))
peca('estrela',512)(lambda:add(prism(estr(),.36),'e',batata(),bev=.06,seg=4))
@peca('estrela_mordida',512)
def _():
    m=batata();o=add(prism(estr(),.36),'e',m)
    for x,y,r in((.40,.34,.17),(.22,.44,.15),(.50,.16,.14)):
        k=add(prism([(r*math.cos(i/24*6.2832),r*math.sin(i/24*6.2832))for i in range(24)],1),'cut',m,(x,y,-.3));k.hide_render=True;q=o.modifiers.new('c','BOOLEAN');q.object=k;q.solver='EXACT';q.operation='DIFFERENCE'
    b=o.modifiers.new('b','BEVEL');b.width=.04;b.segments=3;b.limit_method='ANGLE';b.angle_limit=.7
@peca('cortador',256)
def _():
    m=mat('metal','#D4D6D8',.3);o=add(prism(estr(.62,.40),.62),'c',m);k=add(prism(estr(.585,.365),1),'cut',m,(0,0,-.2));k.hide_render=True;q=o.modifiers.new('c','BOOLEAN');q.object=k;q.solver='EXACT';q.operation='DIFFERENCE'
    p=estr(.63,.41);tubo([(x,y,.62)for x,y in p],.06,verm(),True)
@peca('tabua',1024,32)
def _():
    m=bamb();o=add(prism(rr(6.2,4.9,.55,12),.3),'t',m,bev=.09,seg=4);k=add(prism(rr(.9,.34,.16),1),'cut',m,(2.35,1.95,-.3));k.hide_render=True;q=o.modifiers.new('c','BOOLEAN');q.object=k;q.solver='EXACT';q.operation='DIFFERENCE'
@peca('faca',512)
def _():# lamina para -Y local? origem no meio do fio
    me=mat('metal','#D8DADC',.25);c=verm();p=[(-1.5,0)]+[(x/20*1.0,0)for x in range(-20,20)]+[(1.2+.28*math.sin(t),.30-.30*math.cos(t))for t in[i/10*math.pi*.9 for i in range(1,11)]]+[(-1.5,.6)];add(prism(p,.05),'l',me,(0,.025,0),(math.pi/2,0,0),bev=.012,seg=2)
    add(prism(rr(1.9,.52,.24,8),.3),'cabo',c,(-2.4,.15,.36),(math.pi/2,0,0),bev=.1,seg=5)
@peca('pote',512,48)
def _():sub(torno([(0,0),(.95,0),(1.03,.03),(1.10,.12),(1.13,.9),(1.13,.98),(1.08,1.0),(1.03,.97),(1.01,.88),(.97,.16),(.88,.09),(0,.08)],mat('pt','#F4F6F4',.28,bump=.02)),1)
@peca('pote_tampa',512)
def _():
    a=mat('tp','#F2B63C',.38,bump=.03);sub(torno([(0,.20),(.9,.20),(.98,.23),(1.10,.23),(1.17,.19),(1.18,.1),(1.17,-.04),(1.13,-.06),(1.11,-.02),(1.10,.10),(0,.10)],a),1);tubo([(.62*math.cos(i/50*6.2832),.62*math.sin(i/50*6.2832),.205)for i in range(50)],.03,a,True)
@peca('jarra',512)
def _():# pote grande de iogurte natural, origem na base
    v=mat('vid','#EDF1EA',.2);sub(torno([(0,0),(.9,0),(1.0,.06),(1.05,.3),(1.05,2.0),(.98,2.25),(.86,2.4),(.86,2.7),(.93,2.74),(.93,2.80),(.82,2.80),(.78,2.72),(.78,2.38),(0,2.36)],v),1)
    r=mat('rot','#7FB7D8',.7);torno([(1.062,.7),(1.066,.72),(1.066,1.75),(1.062,1.77)],r);tubo([(.93*math.cos(i/50*6.2832),.93*math.sin(i/50*6.2832),2.43)for i in range(50)],.045,bamb(),True)
@peca('coco',512)
def _():
    m=mat('coco','#5E9A3C',.45,c2='#86B84E',scale=1.3,bump=.15,bs=7);b=mat('cocob','#F5EEDB',.8);bf=mat('fib','#C9A46E',.95,bump=.5,bs=20)
    f=lambda p:V((p.x*(1+.05*math.cos(3*math.atan2(p.y,p.x))),p.y*(1+.05*math.cos(3*math.atan2(p.y,p.x))),min(p.z*1.12,.88)))*1.5
    o=add(ball(f,72,48),'c',m,(0,0,1.62));torno([(0,2.955),(.42,2.955),(.44,2.965),(.60,2.965),(.70,2.95)],b);torno([(.68,2.955),(.80,2.965),(.98,2.94),(1.0,2.9)],bf);torno([(0,2.972),(.30,2.972),(.33,2.97)],mat('furo','#8C8A6E',.5))
@peca('garrafa',512)
def _():sub(torno([(0,0),(.55,0),(.66,.05),(.70,.2),(.70,1.5),(.68,1.75),(.52,2.02),(.44,2.12),(.44,2.42),(.40,2.45),(.36,2.42),(.36,2.1),(0,2.0)],mat('gar','#A9DCEB',.18)),1)
@peca('garrafa_tampa',256)
def _():
    v=verm();sub(torno([(0,.5),(.42,.5),(.52,.45),(.55,.35),(.55,.02),(.53,0),(.48,0),(.47,.4),(0,.4)],v),1)
    for i in range(22):a=i/22*6.2832;add(prism(rr(.05,.05,.02),.34),'e',v,(.55*math.cos(a),.55*math.sin(a),.05))
    tubo([(-.25,0,.5),(-.2,0,.68),(0,0,.76),(.2,0,.68),(.25,0,.5)],.07,v)
@peca('colher',256)
def _():
    m=mat('col','#F0A73A',.36);bm=ball(lambda p:V((p.x*.52,p.y*.38,(p.z*.16 if p.z<0 else -p.z*.10))),40,24);o=add(bm,'b',m,(1.3,0,.17));o.modifiers.new('s','SOLIDIFY').thickness=.03
    tubo([(.85,0,.14),(.4,0,.12),(-.4,0,.1),(-1.3,0,.1),(-1.75,0,.12)],.085,m)
@peca('composteira',512)
def _():sub(torno([(0,.0),(1.0,0),(1.25,.08),(1.6,1.25),(1.72,1.5),(1.66,1.55),(1.55,1.5),(1.18,.2),(0,.14)],mat('cer','#E8DFCB',.32,c2='#D8CBB0',scale=1.2,lo=.5,hi=.9)),1)
@peca('esponja',512)
def _():
    y=poros(mat('esp','#F4C542',.95),9,1,.10);g=mat('fib','#4F9A52',.98,bump=1,bs=28);add(prism(rr(1.9,1.25,.2),.5),'a',y,(0,0,.16),bev=.08);add(prism(rr(1.9,1.25,.2),.18),'b',g,bev=.04)
@peca('detergente',512)
def _():
    m=mat('det','#8FCB6B',.2);p=torno([(0,0),(.55,0),(.62,.06),(.62,1.4),(.5,1.75),(.26,1.95),(.24,2.1),(0,2.1)],m);p.scale=(1,.68,1);sub(p,1);q=torno([(.27,2.05),(.29,2.1),(.29,2.35),(.14,2.42),(.12,2.7),(0,2.72)],verm());sub(q,1);e=torno([(.635,.45),(.64,.47),(.64,1.15),(.635,1.17)],mat('rot','#FFF6E0',.8));e.scale=(1,.68,1)
@peca('cuba',1024,48)
def _():# pia: tampo com cuba rebaixada. origem no nivel do balcao
    m=mat('ix','#C6CACC',.3,bump=.05,bs=3,stretch=(1,30,1));W2,D2=11.5,8.2;R=[(rr(W2+1,D2+1,1.0,10),.0),(rr(W2+.9,D2+.9,.95,10),.06),(rr(W2+.1,D2+.1,.9,10),.06),(rr(W2,D2,.85,10),0),(rr(W2-.25,D2-.25,.8,10),-1.9),(rr(W2-.7,D2-.7,.7,10),-2.25),(rr(1.2,1.2,.59,10),-2.4),(rr(.3,.3,.14,10),-2.42)]
    bm=bmesh.new();pr=None
    for p,z in R:
        v=[bm.verts.new((x,y,z))for x,y in p]
        if pr:
            for i in range(len(p)):bm.faces.new((pr[i],pr[(i+1)%len(p)],v[(i+1)%len(p)],v[i]))
        pr=v
    bm.faces.new(pr);add(bm,'c',m);torno([(0,-2.36),(.42,-2.36),(.5,-2.33),(.56,-2.38)],mat('ralo','#8E9498',.35))
@peca('torneira',512)
def _():
    m=mat('cro','#D9DCDE',.15);torno([(0,.5),(.42,.5),(.5,.42),(.55,0)],m);tubo([(0,0,.4),(0,0,2.6)]+[(0,-1.3+1.3*math.cos(a),2.6+1.3*math.sin(a))for a in[i/14*math.pi for i in range(15)]]+[(0,-2.6,2.3)],.2,m);torno([(0,0),(.27,0),(.29,.1),(.27,.35),(.2,.36)],m,loc=(0,-2.6,2.0))
@peca('registro',256)
def _():
    m=verm();torno([(0,.42),(.25,.42),(.32,.36),(.32,0)],mat('cro','#D9DCDE',.15));add(prism(rr(1.3,.34,.16),.22),'h',m,(.35,0,.34),bev=.08)
@peca('escorredor',512)
def _():
    m=mat('ar','#F4F1E8',.45);b=bamb();add(prism(rr(8.6,6.6,.5),.18),'b',b,bev=.07)
    for x in[-3.6+i*.8 for i in range(10)]:tubo([(x,-2.9,.25),(x,-2.9,.55),(x,2.9,.55),(x,2.9,.25)],.055,m,res=3)
    for y in(-2.9,2.9):tubo([(-4,y,.55),(4,y,.55)],.075,m)
@peca('planta',512)
def _():
    v=mat('vaso','#C96F4A',.8,c2='#D98A62',scale=2,bump=.15);torno([(0,0),(.75,0),(.8,.04),(1.02,1.3),(1.12,1.32),(1.12,1.6),(1.0,1.62),(.95,1.4),(0,1.38)],v);f=mat('fl','#4E8F3A',.5,c2='#7DB552',scale=2)
    for i in range(19):a=i*2.4;r=.2+.045*i;folha((r*.5*math.cos(a),r*.5*math.sin(a),1.45+.03*(19-i)),(0,-1.15+.045*i,a),f,1.1+.03*i)
@peca('puxador',256)
def _():
    m=mat('zp','#E9C15A',.35);add(prism(rr(.62,.5,.14),.16),'c',m,bev=.05);tubo([(-.12,0,.16),(-.12,0,.3),(.12,0,.3),(.12,0,.16)],.05,m);tubo([(0,0,.26),(0,-.3,.24)],.05,m);add(prism(rr(.34,1.0,.15),.09),'p',verm(),(0,-.75,.18),bev=.035)
@peca('radio',512)
def _():
    m=mat('rd','#D9775A',.42,bump=.03);c=mat('cr','#F3E7CC',.6);add(prism(rr(3.2,2.0,.4),1.0),'c',m,(0,0,1.0),(math.pi/2,0,0),bev=.12);add(prism(rr(1.5,1.4,.2),.06),'f',c,(-.65,-1.0,1.0),(math.pi/2,0,0),bev=.02)
    for i in range(6):add(prism(rr(1.2,.07,.03),.05),'g',mat('gg','#6B4A35',.8),(-.65,-1.05,.6+i*.16),(math.pi/2,0,0))
    for z in(.65,1.35):o=torno([(0,.2),(.25,.2),(.3,.15),(.32,0)],c,loc=(.9,-1.0,z));o.rotation_euler=(math.pi/2,0,0)
    tubo([(1.2,0,2.0),(2.0,.2,3.9)],.03,mat('an','#C9CDD0',.3))
# ---------- bake e exportacao
def junta(nome):
    dg=bpy.context.evaluated_depsgraph_get();L=[]
    for o in list(C.objects):
        if o.type not in('MESH','CURVE')or o.name.split('.')[0]=='cut':continue
        me=bpy.data.meshes.new_from_object(o.evaluated_get(dg));me.transform(o.matrix_world);n=bpy.data.objects.new('j',me);L.append(n)
        if not me.materials and o.data.materials:me.materials.append(o.data.materials[0])
    for o in list(C.objects):C.objects.unlink(o)
    for n in L:C.objects.link(n)
    bpy.ops.object.select_all(action='DESELECT')
    for n in L:n.select_set(True)
    bpy.context.view_layer.objects.active=L[0]
    if len(L)>1:bpy.ops.object.join()
    o=bpy.context.view_layer.objects.active;o.name=nome;return o
def assa(o,res,ao):
    bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.normals_make_consistent(inside=False) if False else None;bpy.ops.uv.smart_project(angle_limit=1.15,island_margin=.006);bpy.ops.object.mode_set(mode='OBJECT')
    R={}
    for tipo,am in(('cor',1),('normal',1),('rug',1),('ao',ao)):
        im=bpy.data.images.new(tipo,res,res,float_buffer=False);im.colorspace_settings.name='sRGB' if tipo=='cor' else 'Non-Color'
        for m in o.data.materials:
            t=m.node_tree;n=t.nodes.get('alvo')or t.nodes.new('ShaderNodeTexImage');n.name='alvo';n.image=im;t.nodes.active=n
        S.cycles.samples=am;kw={'cor':dict(type='DIFFUSE',pass_filter={'COLOR'}),'normal':dict(type='NORMAL'),'rug':dict(type='ROUGHNESS'),'ao':dict(type='AO')}[tipo];bpy.ops.object.bake(**kw)
        a=np.empty(res*res*4,'f4');im.pixels.foreach_get(a);R[tipo]=a.reshape(res,res,4)[::-1,:,:3].copy();bpy.data.images.remove(im)
    A=cv2.GaussianBlur(R['ao'][...,0],(0,0),1.2);A=np.clip(A*1.08,0,1);k=.30 if o.name[:4]in('base','tamp')else .48;cor=R['cor']*(1-k+k*A[...,None])
    d=RAIZ+'/arte/';q=[cv2.IMWRITE_WEBP_QUALITY,88];b8=lambda x:(np.clip(x,0,1)*255+.5).astype(np.uint8)
    cv2.imwrite(d+o.name+'_cor.webp',b8(cor[...,::-1]),q);cv2.imwrite(d+o.name+'_normal.webp',b8(R['normal'][...,::-1]),q);cv2.imwrite(d+o.name+'_orm.webp',b8(np.dstack([np.zeros_like(A),R['rug'][...,0],A])),q)
for nome,(f,res,ao) in P.items():
    if SO and nome not in SO:continue
    t0=time.time();random.seed(3)
    for o in list(C.objects):C.objects.unlink(o)
    f();bpy.context.view_layer.update();o=junta(nome);assa(o,res,ao);m=bpy.data.materials.new('m');o.data.materials.clear();o.data.materials.append(m)
    bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.ops.export_scene.gltf(filepath=RAIZ+'/arte/%s.glb'%nome,use_selection=True,export_materials='NONE',export_yup=True,export_tangents=True)
    print('PECA',nome,len(o.data.vertices),'v',round(time.time()-t0,1),'s',flush=True)
