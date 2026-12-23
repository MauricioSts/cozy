# Funcoes de modelagem procedural (1 unidade = 3 cm)
import bpy,bmesh,math,random,sys
from mathutils import Vector as V, noise, Matrix
random.seed(4)
bpy.ops.wm.read_factory_settings(use_empty=True)
S=bpy.context.scene;C=S.collection
def lin(h):
    c=[int(h[i:i+2],16)/255 for i in(1,3,5)]
    return [x/12.92 if x<=.04045 else((x+.055)/1.055)**2.4 for x in c]+[1]
def mat(n,c,rough=.5,sss=0,rad=(1,.4,.2),coat=0,c2=None,scale=5,bump=0,bs=20,stretch=None,lo=.35,hi=.65):
    m=bpy.data.materials.new(n);m.use_nodes=True;t=m.node_tree;N=t.nodes;L=t.links
    b=next(x for x in N if x.type=='BSDF_PRINCIPLED');I=b.inputs
    I['Base Color'].default_value=lin(c);I['Roughness'].default_value=rough
    if sss:I['Subsurface Weight'].default_value=sss;I['Subsurface Radius'].default_value=rad;I['Subsurface Scale'].default_value=.12
    if coat:I['Coat Weight'].default_value=coat;I['Coat Roughness'].default_value=.12
    tc=N.new('ShaderNodeTexCoord');mp=N.new('ShaderNodeMapping');L.new(tc.outputs['Object'],mp.inputs[0])
    if stretch:mp.inputs['Scale'].default_value=stretch
    if c2:
        n1=N.new('ShaderNodeTexNoise');n1.inputs['Scale'].default_value=scale;n1.inputs['Detail'].default_value=6
        r=N.new('ShaderNodeValToRGB');r.color_ramp.elements[0].color=lin(c);r.color_ramp.elements[1].color=lin(c2)
        r.color_ramp.elements[0].position=lo;r.color_ramp.elements[1].position=hi
        L.new(mp.outputs[0],n1.inputs['Vector']);L.new(n1.outputs[0],r.inputs[0]);L.new(r.outputs[0],I['Base Color'])
    if bump:
        n2=N.new('ShaderNodeTexNoise');n2.inputs['Scale'].default_value=bs;n2.inputs['Detail'].default_value=5
        bp=N.new('ShaderNodeBump');bp.inputs['Strength'].default_value=bump;bp.inputs['Distance'].default_value=.04
        L.new(mp.outputs[0],n2.inputs['Vector']);L.new(n2.outputs[0],bp.inputs['Height']);L.new(bp.outputs[0],I['Normal'])
    return m
def add(bm,n,m,loc=(0,0,0),rot=(0,0,0),sm=True,bev=0,seg=4):
    me=bpy.data.meshes.new(n);bm.normal_update();bm.to_mesh(me);bm.free();o=bpy.data.objects.new(n,me);C.objects.link(o)
    o.location=loc;o.rotation_euler=rot
    for x in(m if isinstance(m,list) else[m]):me.materials.append(x)
    for p in me.polygons:p.use_smooth=sm
    if bev:
        b=o.modifiers.new('b','BEVEL');b.width=bev;b.segments=seg;b.limit_method='ANGLE';b.angle_limit=.7
        w=o.modifiers.new('w','WEIGHTED_NORMAL')
    return o
def prism(pts,h):
    bm=bmesh.new();a=[bm.verts.new((x,y,0))for x,y in pts];b=[bm.verts.new((x,y,h))for x,y in pts]
    bm.faces.new(a[::-1]);bm.faces.new(b);n=len(pts)
    for i in range(n):bm.faces.new((a[i],a[(i+1)%n],b[(i+1)%n],b[i]))
    return bm
def rr(w,d,r,n=10):
    return[(sx*(w/2-r)+r*math.cos(a),sy*(d/2-r)+r*math.sin(a))for sx,sy,q in((1,1,0),(-1,1,1),(-1,-1,2),(1,-1,3))for a in[(q+i/n)*math.pi/2 for i in range(n+1)]]
def ball(f,u=48,v=32):
    bm=bmesh.new();bmesh.ops.create_uvsphere(bm,u_segments=u,v_segments=v,radius=1)
    for x in bm.verts:x.co=f(x.co.copy())
    return bm
def puff(pts,h,e=.32,rings=12):
    bm=bmesh.new();n=len(pts);pr=None;first=None
    for j in range(rings+1):
        a=-math.pi/2+math.pi*j/rings;k=math.cos(a);z=h/2+h/2*math.sin(a);R=[]
        for i,(x,y)in enumerate(pts):
            q=V((x,y));t=(V(pts[(i+1)%n])-V(pts[i-1])).normalized();nn=V((t.y,-t.x));p=q-nn*e*(1-k);R.append(bm.verts.new((p.x,p.y,z)))
        if pr:
            for i in range(n):bm.faces.new((pr[i],pr[(i+1)%n],R[(i+1)%n],R[i]))
        else:first=R
        pr=R
    for R,s in((first,-1),(pr,1)):
        c=sum((v.co for v in R),V((0,0,0)))/n;L=R
        for k in(.75,.5,.25):
            M=[bm.verts.new(c+(v.co-c)*k+V((0,0,s*.09*(1-k*k)))) for v in R]
            for i in range(n):
                f=(L[i],L[(i+1)%n],M[(i+1)%n],M[i]);bm.faces.new(f if s>0 else f[::-1])
            L=M
        cc=bm.verts.new(c+V((0,0,s*.09)))
        for i in range(n):
            f=(L[i],L[(i+1)%n],cc);bm.faces.new(f if s>0 else f[::-1])
    return bm
def bread(s=1):
    p=[]
    for i in range(140):
        a=i/140*2*math.pi;c,q=math.cos(a),math.sin(a);e=.42
        x=1.24*math.copysign(abs(c)**e,c);y=1.3*math.copysign(abs(q)**e,q)
        if y>0:g=math.exp(-((y-.8)/.42)**2);x*=1+.15*g
        if y>.6:y+=.16*math.sin(min(1,(y-.6)/.7)*1.57)*(1-math.exp(-(x/.42)**2))
        p.append((x*s,y*s))
    return p
def heart(s):
    return[(s*16*math.sin(t)**3/16,s*(13*math.cos(t)-5*math.cos(2*t)-2*math.cos(3*t)-math.cos(4*t))/16)for t in[-i/64*2*math.pi for i in range(64)]]
def area(l,e,s,c):
    d=bpy.data.lights.new('a','AREA');d.shape='DISK';d.energy=e;d.size=s;d.color=c;o=bpy.data.objects.new('a',d);C.objects.link(o);o.location=l;o.rotation_euler=(-V(l)).to_track_quat('-Z','Y').to_euler()
def liso(o,v=.016):
    m=o.modifiers.new('r','REMESH');m.mode='VOXEL';m.voxel_size=v;m.use_smooth_shade=True
    m=o.modifiers.new('s','SMOOTH');m.factor=.5;m.iterations=14

def cel(cells,W,D,H,R,r,m,mi,liner=True):
    box=add(prism(rr(W,D,R,9),H),'box',m)
    for x,y,w,d in cells:
        c=add(prism(rr(w,d,r,6),H),'cut',m,(x,y,.18));c.hide_render=True
        q=box.modifiers.new('c','BOOLEAN');q.object=c;q.operation='DIFFERENCE';q.solver='EXACT'
    b=box.modifiers.new('b','BEVEL');b.width=.075;b.segments=5;b.limit_method='ANGLE';b.angle_limit=.7;box.modifiers.new('w','WEIGHTED_NORMAL')
    if liner:
        for x,y,w,d in cells:
            bm=bmesh.new();pts=rr(w,d,r,16);n=len(pts);ro=[[bm.verts.new((p,q,z))for p,q in pts]for z in(.2,H-.1)]
            for i in range(n):bm.faces.new((ro[0][i],ro[0][(i+1)%n],ro[1][(i+1)%n],ro[1][i]))
            bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=.0005)
            o=add(bm,'forro',mi,(x,y,0));q=o.modifiers.new('s','SOLIDIFY');q.thickness=.07;q.offset=-1
            add(prism(rr(w-.02,d-.02,r-.01,16),.05),'fundo',mi,(x,y,.18))
    return box
def sf(p,k):
    a=math.acos(max(-1,min(1,p.z)));u=(1-math.cos(a))/2;r=math.sin(a)*(1.04-.30*u-.16*u**3);l=math.hypot(p.x,p.y)or 1
    return V((p.x/l*r,p.y/l*r,p.z*(.86 if p.z>0 else 1.12)))*k
def berry(x,y,z,k,rot,straw,seed,leaf,stem,ns=34,ds=1,wob=0,nl=6,wl=.3,sid=0):
    sd=[];of=V((sid*5,sid*3,1))
    for i in range(ns):
        zz=.66-1.56*(i+.5)/ns;a=i*2.39996;q=math.sqrt(1-zz*zz);sd.append(V((q*math.cos(a),q*math.sin(a),zz)))
    F=lambda p:sf(p,k)*(1+wob*noise.noise(p*1.4+of))
    def g(p):m=min((p-s).length for s in sd);return F(p)*(1-.05*ds**.5*math.exp(-(m/(.13*ds))**2))
    o=add(ball(g,140,96),'morango',straw,(x,y,z),rot);bm=bmesh.new()
    for s in sd:
        p=F(s);M=Matrix.Translation(p*(1-.035*ds**.5))@V((p.x,p.y,p.z*.5)).to_track_quat('Z','Y').to_matrix().to_4x4()@Matrix.Diagonal((.036*ds,.056*ds,.03*ds,1));bmesh.ops.create_uvsphere(bm,u_segments=12,v_segments=8,radius=1,matrix=M)
    add(bm,'sem',seed).parent=o;bm=bmesh.new()
    for i in range(nl):
        a=i/nl*6.283+random.uniform(-.2,.2);L=k*random.uniform(.8,1);pr=None;cu=random.uniform(-.12,.2)
        for j in range(10):
            t=j/9;w=wl*k*math.sin(math.pi*(.12+.86*t))**.75*(1-t*.3);q=L*t;zz=k*(.88+.10*math.sin(t*3)-(.40-cu)*t*t)
            A=[bm.verts.new((q*math.cos(a)-u*w*math.sin(a),q*math.sin(a)+u*w*math.cos(a),zz-.05*(1-abs(u))))for u in(-1,-.5,0,.5,1)]
            if pr:
                for u in range(4):bm.faces.new((pr[u],A[u],A[u+1],pr[u+1]))
            pr=A
    l=add(bm,'folha',leaf);l.parent=o;l.modifiers.new('s','SOLIDIFY').thickness=.03;l.modifiers.new('q','SUBSURF').render_levels=1
    t=add(ball(lambda p:V((p.x*.055,p.y*.055,p.z*.2)),20,14),'cb',stem);t.parent=o;t.location=(0,0,k)
    return o
def folha(loc,rot,leaf,L=1.25):
    bm=bmesh.new();pr=None
    for j in range(16):
        t=j/15;w=.33*L/1.25*math.sin(math.pi*(.03+.95*t))**.8;A=[bm.verts.new((L*t,u*w,.16*math.sin(t*2.6)+.10*abs(u)))for u in(-1,-.5,0,.5,1)]
        if pr:
            for u in range(4):bm.faces.new((pr[u],A[u],A[u+1],pr[u+1]))
        pr=A
    o=add(bm,'f',leaf,loc,rot);o.modifiers.new('s','SOLIDIFY').thickness=.04;o.modifiers.new('q','SUBSURF').render_levels=1;return o
def cil(R,h,n=64):return prism([(R*math.cos(i/n*6.2832),R*math.sin(i/n*6.2832))for i in range(n)],h)
def bsdf(m):return next(x for x in m.node_tree.nodes if x.type=='BSDF_PRINCIPLED')
def cam_(loc,tgt,lens,dof=None,f=4):
    cd=bpy.data.cameras.new('c');cd.lens=lens;cam=bpy.data.objects.new('c',cd);C.objects.link(cam);cam.location=loc;cam.rotation_euler=(V(tgt)-V(loc)).to_track_quat('-Z','Y').to_euler();S.camera=cam
    if dof:cd.dof.use_dof=True;cd.dof.focus_distance=(V(dof)-V(loc)).length;cd.dof.aperture_fstop=f
def mundo(c,s,hdr=None,rz=0):
    w=bpy.data.worlds.new('w');S.world=w;w.use_nodes=True;t=w.node_tree;bg=next(x for x in t.nodes if x.type=='BACKGROUND');bg.inputs[0].default_value=(*c,1);bg.inputs[1].default_value=s
    if hdr:
        e=t.nodes.new('ShaderNodeTexEnvironment');e.image=bpy.data.images.load(hdr);m=t.nodes.new('ShaderNodeMapping');k=t.nodes.new('ShaderNodeTexCoord')
        m.inputs['Rotation'].default_value=(0,0,rz);t.links.new(k.outputs['Generated'],m.inputs[0]);t.links.new(m.outputs[0],e.inputs[0]);t.links.new(e.outputs[0],bg.inputs[0])
def sai(vt,look=None,ex=0):
    S.render.engine='CYCLES';S.cycles.device='CPU';S.cycles.samples=int(sys.argv[2]);S.cycles.use_denoising=True;S.cycles.max_bounces=6
    k=float(sys.argv[1]);S.render.resolution_x=int(1600*k);S.render.resolution_y=int(1000*k);S.view_settings.view_transform=vt;S.view_settings.exposure=ex
    if look:S.view_settings.look=look
    S.render.filepath=sys.argv[3];bpy.ops.render.render(write_still=True)
