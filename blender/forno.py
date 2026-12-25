# Forno: junta as partes num so mesh, desdobra, assa as texturas e exporta GLB + WebP.
import json,time
from formas import *
from imagem import *
from materiais import osl,liga
S.render.engine='CYCLES';S.cycles.device='CPU';S.render.bake.margin=16;S.cycles.shading_system=True
if not S.world:S.world=bpy.data.worlds.new('w')
LIM=json.load(open(RAIZ+'/blender/limites.json'))
def junta(nome):
    'uma malha so, triangulada, com normais por canto e atributos loc/masc/peso'
    bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get();CO=[];TR=[];NO=[];LO=[];MA=[];PE=[];IX=[];mats=[];nv=0
    for k,o in enumerate(list(C.objects)):
        if o.type not in('MESH','CURVE')or o.name.split('.')[0]=='cut':continue
        e=o.evaluated_get(dg);me=bpy.data.meshes.new_from_object(e);mw=np.array(o.matrix_world,'f4');n=len(me.vertices)
        if not n:continue
        co=np.empty(n*3,'f4');me.vertices.foreach_get('co',co);co=co.reshape(-1,3);me.calc_loop_triangles();lt=len(me.loop_triangles);tv=np.empty(lt*3,'i4');me.loop_triangles.foreach_get('vertices',tv);tl=np.empty(lt*3,'i4');me.loop_triangles.foreach_get('loops',tl);mi=np.empty(lt,'i4');me.loop_triangles.foreach_get('material_index',mi)
        cn=np.empty(len(me.loops)*3,'f4');me.corner_normals.foreach_get('vector',cn);cn=cn.reshape(-1,3)[tl]
        def atr(x):
            a=me.attributes.get(x)
            if not a or a.domain!='POINT':return None
            v=np.empty(n*3,'f4');a.data.foreach_get('vector',v);return v.reshape(-1,3)
        if atr('nor')is not None and not o.modifiers:cn=atr('nor')[tv]
        w=co@mw[:3,:3].T+mw[:3,3];nm=np.linalg.inv(mw[:3,:3]).T;cn=cn@nm.T;cn/=np.maximum(np.linalg.norm(cn,axis=1,keepdims=True),1e-6);tv=tv.reshape(-1,3);cn=cn.reshape(-1,3,3)
        if np.linalg.det(mw[:3,:3])<0:tv=tv[:,::-1];cn=cn[:,::-1]
        ms=list(me.materials)or[s.material for s in o.material_slots]or list(o.data.materials);mp=[]
        for x in ms:
            if x not in mats:mats.append(x)
            mp.append(mats.index(x))
        fn=np.cross(w[tv[:,1]]-w[tv[:,0]],w[tv[:,2]]-w[tv[:,0]]);ar=np.linalg.norm(fn,axis=1);ok=ar>1e-9
        vi=(fn*cn.mean(1)).sum(1)<-.25*ar;tv[vi]=tv[vi][:,::-1];cn[vi]=cn[vi][:,::-1] # face dobrada para dentro: segue a normal suave
        CO.append(w);TR.append(tv[ok]+nv);NO.append(cn[ok]);LO.append(atr('loc')if atr('loc')is not None else(co+np.array(o.get('semente',(k*3.7,k*1.3,0)),'f4')if o.get('local')else w));MA.append(atr('masc')if atr('masc')is not None else np.zeros((n,3),'f4'));PE.append(np.full(ok.sum(),o.get('peso',1.)));IX.append(np.array(mp)[np.clip(mi[ok],0,len(mp)-1)]);nv+=n
        if vol(w,tv)<-1e-4:print('  AVISO',nome,o.name,'virado do avesso?',round(float(vol(w,tv)),4))
    CO,TR,NO,LO,MA,PE,IX=[np.concatenate(x)for x in(CO,TR,NO,LO,MA,PE,IX)]
    for o in list(C.objects):C.objects.unlink(o)
    us=np.unique(TR);mp=np.zeros(len(CO),'i4');mp[us]=np.arange(len(us));CO,LO,MA=CO[us],LO[us],MA[us];TR=mp[TR]
    iu=np.sort(np.unique(np.sort(TR,1),axis=0,return_index=True)[1]) # duas faces iguais (sobra da reducao): o Blender apagaria uma e as normais perderiam a conta
    TR,NO,PE,IX=TR[iu],NO[iu],PE[iu],IX[iu]
    me=bpy.data.meshes.new(nome);me.vertices.add(len(CO));me.vertices.foreach_set('co',CO.ravel());me.loops.add(len(TR)*3);me.loops.foreach_set('vertex_index',TR.ravel());me.polygons.add(len(TR));me.polygons.foreach_set('loop_start',np.arange(len(TR))*3);me.polygons.foreach_set('material_index',IX);me.polygons.foreach_set('use_smooth',np.ones(len(TR),bool))
    for m in mats:me.materials.append(m)
    me.update(calc_edges=True);me.validate()
    for n,d in(('loc',LO),('masc',MA)):a=me.attributes.new(n,'FLOAT_VECTOR','POINT');a.data.foreach_set('vector',d.ravel())
    me.normals_split_custom_set(NO.reshape(-1,3).tolist());o=bpy.data.objects.new(nome,me);C.objects.link(o);return o,PE
def vol(v,t):return np.einsum('ij,ij->i',v[t[:,0]],np.cross(v[t[:,1]],v[t[:,2]])).sum()/6
def ilhas(uv,vi):
    'numero da ilha de cada face (liga faces que dividem vertice com a mesma uv)'
    n=len(uv);pai=list(range(n));viz={};q=np.round(uv*8192).astype(int).tolist();vl=vi.tolist()
    def ach(x):
        while pai[x]!=x:pai[x]=pai[pai[x]];x=pai[x]
        return x
    for f in range(n):
        for k in range(3):
            c=(vl[f][k],q[f][k][0],q[f][k][1])
            if c in viz:pai[ach(f)]=ach(viz[c])
            else:viz[c]=f
    return np.array([ach(f)for f in range(n)])
def separa(uv,vi,co,g=900):
    '''smart project pode dobrar uma ilha sobre ela mesma (parede do furo atras da borda). Pinta cada face numa grade,
    da mais alta para a mais funda, e muda de lugar as que caem em cima de outra.'''
    uv=uv.copy();tot=0;desl=2.
    for volta in range(3):
        r=ilhas(uv,vi);A=co[vi];fn=np.cross(A[:,1]-A[:,0],A[:,2]-A[:,0]);cen=A.mean(1);muda=[]
        # cada ilha usa a propria janela da grade
        for i in np.unique(r):
            s=np.flatnonzero(r==i)
            if len(s)<12:continue
            d=fn[s].sum(0);d=d/max(1e-9,np.linalg.norm(d));q=uv[s];lo=q.min((0,1));T=(q-lo)/max(1e-9,np.ptp(q,axis=(0,1)).max())*min(g,max(60,int(14*len(s)**.5)));dono=np.full((g+2,g+2),-1,'i4')
            for k in np.argsort(-(cen[s]@d)):
                a,b,c=T[k];x0,y0=np.floor(T[k].min(0)).astype(int);x1,y1=np.ceil(T[k].max(0)).astype(int);X,Y=np.meshgrid(np.arange(x0,x1)+.5,np.arange(y0,y1)+.5);de=(b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1])
                if abs(de)<1e-6 or X.size==0:continue
                w1=((X-a[0])*(c[1]-a[1])-(c[0]-a[0])*(Y-a[1]))/de;w2=((b[0]-a[0])*(Y-a[1])-(X-a[0])*(b[1]-a[1]))/de;m=(w1>.02)&(w2>.02)&(w1+w2<.98)
                if not m.any():continue
                z=dono[y0:y1,x0:x1];oc=(z[m]>=0).mean()
                if oc>.34 and m.sum()>1:muda.append(s[k])
                else:z[m]=k
        if not muda:break
        tot+=len(muda);uv[muda]+=np.array([desl,0],'f4');desl+=2.
    if tot:print('  uv: %d faces dobradas separadas'%tot)
    return uv
def desdobra(o,PE,res,baixo=.4):
    'smart project; ilhas viradas para baixo ou com peso menor recebem menos textura'
    bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o;me=o.data
    bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=1.15,island_margin=.002);bpy.ops.object.mode_set(mode='OBJECT')
    n=len(me.polygons);uv=np.empty(n*6,'f4');me.uv_layers.active.data.foreach_get('uv',uv);uv=uv.reshape(n,3,2);vi=np.empty(n*3,'i4');me.loops.foreach_get('vertex_index',vi);vi=vi.reshape(n,3);nz=np.empty(n*3,'f4');me.polygons.foreach_get('normal',nz);nz=nz.reshape(-1,3)[:,2];ar=np.empty(n,'f4');me.polygons.foreach_get('area',ar)
    uv=separa(uv,vi,np.array([v.co for v in me.vertices],'f4'))
    r=ilhas(uv,vi)
    for i in np.unique(r):
        s=r==i;w=float((PE[s]*ar[s]).sum()/ar[s].sum());z=(nz[s]*ar[s]).sum()/ar[s].sum()
        if z<-.55:w*=baixo
        if w!=1:c=uv[s].reshape(-1,2).mean(0);uv[s]=(uv[s]-c)*w+c
    # ilhas mais finas que alguns pixels nao recebem bake: engorda no eixo menor (o material usa posicao 3D, entao nao estica nada visivel)
    d1=uv[:,1]-uv[:,0];d2=uv[:,2]-uv[:,0];minimo=5/(res*math.sqrt(.62/max(1e-9,np.abs(d1[:,0]*d2[:,1]-d1[:,1]*d2[:,0]).sum()/2)))
    ordem=np.argsort(r,kind='stable');ini=np.flatnonzero(np.r_[True,np.diff(r[ordem])!=0]);fim=np.r_[ini[1:],n]
    for a_,b_ in zip(ini,fim):
        s=ordem[a_:b_];q=uv[s].reshape(-1,2);c=q.mean(0);_,e=np.linalg.eigh(np.cov((q-c).T)+np.eye(2)*1e-14);k=(q-c)@e;t=np.ptp(k,axis=0)
        if t.min()<minimo:
            if t[0]<minimo*.05:k[:,0]+=np.tile([0,1.,.5],len(s))*minimo if len(s)<3 else 0
            t=np.ptp(k,axis=0);k=k*np.maximum(1,minimo/np.maximum(t,1e-9));uv[s]=(k@e.T+c).reshape(-1,3,2)
    me.uv_layers.active.data.foreach_set('uv',uv.ravel());bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.select_all(action='SELECT');bpy.ops.uv.pack_islands(rotate=True,scale=True,margin_method='FRACTION',margin=max(.003,5/res),shape_method='CONCAVE' if len(np.unique(r))<120 else 'AABB');bpy.ops.object.mode_set(mode='OBJECT')
def limpa(c,k):
    '''triangulo muito fino da derivada ruim no bump e deixa riscos de 1 ou 2 pixels na normal.
    Troca so o que destoa: inclinado demais no meio de uma vizinhanca plana.'''
    tot=0
    for _ in range(3):
        z=c[...,2]*2-1;y,x=np.nonzero(k&((z<.80)|~np.isfinite(z)))
        if not len(y)or len(y)>k.sum()*.10:break
        h,w=z.shape;d=[(i,j)for i in range(-3,4)for j in range(-3,4)];V_=np.stack([c[np.clip(y+i,0,h-1),np.clip(x+j,0,w-1)]for i,j in d],1);zz=V_[...,2]*2-1;med=np.median(V_,1);ru=(med[:,2]*2-1>.93)&((zz<.80).sum(1)<=17)
        if not ru.any():break
        c[y[ru],x[ru]]=med[ru];tot+=int(ru.sum())
    if tot:print('  normal: %d texels corrigidos'%tot)
def assa(o,res,ao,dist=1.,forca=.2,tinta=False,rorm=None,ao_min=0.):
    mats=list(o.data.materials);R={};S.world.light_settings.distance=dist;lisa=bpy.data.materials.get('_lisa')
    if not lisa:lisa=bpy.data.materials.new('_lisa');lisa.use_nodes=True;x=lisa.node_tree.nodes.new('ShaderNodeTexImage');x.name='alvo'
    for passe in('ao','cor','orm','normal'):
        r=res if passe in('cor','normal')else(rorm or res)
        im=bpy.data.images.new(passe,r,r,alpha=True,float_buffer=True);im.colorspace_settings.name='Non-Color';im.generated_color=(0,0,0,0)
        for i,m in enumerate(mats):
            if passe=='ao':o.data.materials[i]=lisa;m=lisa
            else:o.data.materials[i]=m;liga(m,passe)
            t=m.node_tree;t.nodes['alvo'].image=im;t.nodes.active=t.nodes['alvo']
        S.cycles.samples=ao if passe=='ao' else(1 if passe!='cor' else 4);S.render.bake.margin=max(4,r//64)
        bpy.ops.object.bake(type={'ao':'AO','normal':'NORMAL'}.get(passe,'EMIT'))
        a=np.empty(r*r*4,'f4');im.pixels.foreach_get(a);a=a.reshape(r,r,4)[::-1].copy();bpy.data.images.remove(im);k=a[...,3]>.5;c=a[...,:3]
        if passe=='normal':c[~k]=(.5,.5,1.);limpa(c,k)
        c[~k]=c[k].mean(0) if passe!='normal' else (.5,.5,1.);R[passe]=c
    A=ao_min+(1-ao_min)*np.clip(gauss(R['ao'][...,0],1.),0,1);sr=lambda x:np.where(x<=.0031308,x*12.92,1.055*np.maximum(x,1e-9)**(1/2.4)-.055);cor=sr(np.clip(R['cor'],0,1));g=A
    while g.shape[0]<res:g=np.repeat(np.repeat(g,2,0),2,1);g=gauss(g,1.)
    cor=cor*(1-forca+forca*g[...,None]);n=ARTE+o.name;grava(n+'_cor.webp',cor,97);grava(n+'_normal.webp',R['normal'],96);O=np.dstack([A,R['orm'][...,1],R['orm'][...,2]]);salva(n+'_orm.webp',metade(O)if O.shape[0]==res>=1024 else O,94) # sombra e rugosidade sao suaves: meia resolucao poupa memoria de video
    if tinta:# r = luz relativa, g = onde o jogador pinta
        t=R['orm'][...,0];t=t if t.shape[0]==res else np.repeat(np.repeat(t,res//t.shape[0],0),res//t.shape[0],1);l=lum(cor);grava(n+'_tinta.webp',np.dstack([np.clip(l/np.percentile(l[t>.5],80)*.5,0,1),t,t*0]),98)
def grava(cam,a,q):
    'sem perda quando a textura e lisa (e fica pequena); com perda so quando ha detalhe que esconde os blocos'
    salva(cam,a,100)
    if os.path.getsize(cam)>a.shape[0]*a.shape[1]*.30:salva(cam,a,q)
P={}
def peca(nome,res=512,ao=64,**k):
    def d(f):P[nome]=(f,res,ao,k);return f
    return d
def roda(nomes):
    for nome,(f,res,ao,k)in P.items():
        if nomes and nome not in nomes:continue
        t0=time.time();random.seed(3);k=dict(k);baixo=k.pop('baixo',.4);folga=k.pop('folga',False)
        for o in list(C.objects):C.objects.unlink(o)
        f();o,PE=junta(nome);desdobra(o,PE,res,baixo);assa(o,res,ao,**k);co=np.array([v.co for v in o.data.vertices]);lo,hi=co.min(0),co.max(0);cx=[lo[0],hi[0],lo[2],hi[2],-hi[1],-lo[1]]
        m=bpy.data.materials.new('m');o.data.materials.clear();o.data.materials.append(m);[o.data.attributes.remove(o.data.attributes[x])for x in('loc','masc')]
        o.data.polygons.foreach_set('material_index',np.zeros(len(o.data.polygons),'i4'))
        av=''
        if nome in LIM and not folga:
            d=[abs(a-b)for a,b in zip(cx,LIM[nome])];t=max(LIM[nome][i+1]-LIM[nome][i]for i in(0,2,4));av=' MEDIDA FORA %s'%[round(x,3)for x in d]if max(d)>.02*t+.012 else ''
        bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.ops.export_scene.gltf(filepath=ARTE+nome+'.glb',use_selection=True,export_materials='NONE',export_yup=True,export_tangents=True)
        kb=sum(os.path.getsize(ARTE+nome+x)for x in('.glb','_cor.webp','_normal.webp','_orm.webp'))//1024
        print('PECA',nome,len(o.data.polygons),'tris x %.2f..%.2f y %.2f..%.2f z %.2f..%.2f'%tuple(cx),kb,'KB',round(time.time()-t0,1),'s'+av,flush=True)
