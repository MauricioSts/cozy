# Materiais em OSL: um so texto define cor, rugosidade, metal, tinta e relevo (altura em unidades).
# Entradas: Q = posicao local da peca, M = mascaras por vertice, N = normal. Cores em '#RRGGBB'.
import bpy,os,re
import cycles.osl as _co
# o oslquery do sistema pode nao casar com o OpenImageIO; como a assinatura dos nossos shaders e fixa, criamos os soquetes aqui
def _no(node,report):
    ok,oso,bc,h=_co.update_internal_script(report,node.script)
    if oso and os.path.exists(oso):os.remove(oso) # o Cycles deixa o .oso em /tmp para quem chamou apagar
    if ok:
        node.bytecode=bc;node.bytecode_hash=h
        for l,n,t in((node.inputs,'Q','Vector'),(node.inputs,'M','Vector'),(node.inputs,'Nn','Vector'),(node.inputs,'Nb','Vector'),(node.outputs,'cor','Color'),(node.outputs,'rug','Float'),(node.outputs,'metal','Float'),(node.outputs,'tinta','Float'),(node.outputs,'alt','Float')):
            if n not in l:l.new(type='NodeSocket'+t,name=n,identifier=n)
    return ok
_co.update_script_node=_no
def lin(h):
    c=[int(h[i:i+2],16)/255 for i in(1,3,5)];return[x/12.92 if x<=.04045 else((x+.055)/1.055)**2.4 for x in c]
CAB='''
float sn(point p){return noise("snoise",p);}
float un(point p){return noise("perlin",p)*.5+.5;}
float fbm(point p,int o){float s=0,a=.5;point q=p;for(int i=0;i<o;i++){s+=a*sn(q);q=q*2.03+vector(3.1,7.7,1.3);a*=.5;}return s;}
float sm(float a,float b,float x){float t=clamp((x-a)/(b-a),0,1);return t*t*(3-2*t);}
float linha(float x,float w){return 1-sm(0,w,fabs(x));}
/* celulas: d1 e d2 distancias, id aleatorio da celula */
void cel(point p,float jit,output float d1,output float d2,output float id){
 d1=9;d2=9;id=0;point b=point(floor(p[0]),floor(p[1]),floor(p[2]));
 for(int i=-1;i<=1;i++)for(int j=-1;j<=1;j++)for(int k=-1;k<=1;k++){point c=b+vector(i,j,k);vector r=(vector)noise("hash",c);point o=c+vector(.5)+(r-vector(.5))*jit;float d=distance(o,p);
  if(d<d1){d2=d1;d1=d;id=noise("hash",c+vector(.37));}else if(d<d2)d2=d;}}
/* bolhas: pocinhos redondos de raio aleatorio; devolve 0..1 */
float poco(point p,float r0,float r1,float dens){float s=0;point b=point(floor(p[0]),floor(p[1]),floor(p[2]));
 for(int i=-1;i<=1;i++)for(int j=-1;j<=1;j++)for(int k=-1;k<=1;k++){point c=b+vector(i,j,k);if((float)noise("hash",c+vector(.71))<dens){vector r=(vector)noise("hash",c);float R=mix(r0,r1,(float)noise("hash",c+vector(.13)));s=max(s,1-sm(R*.45,R,distance(c+vector(.5)+(r-vector(.5))*.7,p)));}}return s;}
'''

CAB+='''
/* graos espalhados em 2D (arroz, feijao, massa): elipses giradas com ordem de altura. alt 0..1, id, u ao longo, v atraves */
void graos(float x,float y,float L,float W,output float h,output float id,output float gu,output float gv){h=0;id=0;gu=0;gv=0;float bx=floor(x),by=floor(y);
 for(int c=0;c<3;c++)for(int i=-1;i<=1;i++)for(int j=-1;j<=1;j++){point k=point(bx+i,by+j,c*7+1);vector r=(vector)noise("hash",k);float a=(float)noise("hash",k+vector(.4))*3.1416;float dx=x-(k[0]+r[0]),dy=y-(k[1]+r[1]);float u=(dx*cos(a)+dy*sin(a))/L,v=(-dx*sin(a)+dy*cos(a))/W;float d=u*u+v*v;
  if(d<1){float z=sqrt(1-d)*.6+c*.18+r[2]*.15;if(z>h){h=z;id=r[2];gu=u;gv=v;}}}}
'''
_n=[0]
def osl(corpo,nome='m',quina=0,**par):
    'corpo atribui cor,rug,metal,tinta,alt. par: numeros ou cores substituidos no texto como $nome'
    for k,v in sorted(par.items(),key=lambda x:-len(x[0])):corpo=corpo.replace('$'+k,str(v))
    hexa=lambda m:'color(%.5f,%.5f,%.5f)'%tuple(lin(m.group(0)));corpo=re.sub('#[0-9A-Fa-f]{6}',hexa,corpo);_n[0]+=1;nm='m%d'%_n[0]
    tx=bpy.data.texts.new(nm+'.osl');tx.write('#include "stdosl.h"\n'+CAB+'shader %s(point Q=point(0,0,0),vector M=vector(0),vector Nn=vector(0,0,1),vector Nb=vector(0,0,1),output color cor=color(.8),output float rug=.5,output float metal=0,output float tinta=0,output float alt=0){\n%s\n}'%(nm,('float quina=clamp((1-dot(Nb,Nn))*6,0,1);' if quina else 'float quina=0;')+corpo))
    m=bpy.data.materials.new(nome);m.use_nodes=True;t=m.node_tree;N=t.nodes;L=t.links;N.clear();s=N.new('ShaderNodeScript');s.name='osl';s.mode='INTERNAL';s.script=tx
    if 'Q' not in s.inputs: # mostra o erro do oslc com a linha
        import tempfile,subprocess;f=tempfile.NamedTemporaryFile('w',suffix='.osl',delete=False);f.write(tx.as_string());f.close()
        try:e=subprocess.run(['oslc','-o',f.name+'.oso',f.name],capture_output=True,text=True);e=e.stdout+e.stderr
        except OSError:e=''
        for x in(f.name,f.name+'.oso'):
            if os.path.exists(x):os.remove(x)
        raise RuntimeError('OSL nao compilou: '+nome+'\n'+corpo+'\n'+e)
    for soq,atr in(('Q','loc'),('M','masc')):a=N.new('ShaderNodeAttribute');a.attribute_name=atr;L.new(a.outputs['Vector'],s.inputs[soq])
    g=N.new('ShaderNodeNewGeometry');L.new(g.outputs['Normal'],s.inputs['Nn'])
    if quina:e=N.new('ShaderNodeBevel');e.samples=8;e.inputs['Radius'].default_value=quina;L.new(e.outputs[0],s.inputs['Nb'])
    b=N.new('ShaderNodeBump');b.name='rel';b.inputs['Strength'].default_value=1;b.inputs['Distance'].default_value=1;L.new(s.outputs['alt'],b.inputs['Height'])
    d=N.new('ShaderNodeBsdfDiffuse');d.name='dif';L.new(b.outputs[0],d.inputs['Normal']);e=N.new('ShaderNodeEmission');e.name='emi'
    k=N.new('ShaderNodeCombineColor');k.name='orm';L.new(s.outputs['rug'],k.inputs[1]);L.new(s.outputs['metal'],k.inputs[2]);L.new(s.outputs['tinta'],k.inputs[0])
    o=N.new('ShaderNodeOutputMaterial');o.name='sai';im=N.new('ShaderNodeTexImage');im.name='alvo';return m
def liga(m,passe):
    t=m.node_tree;N=t.nodes;L=t.links
    if passe=='normal':L.new(N['dif'].outputs[0],N['sai'].inputs[0]);return
    L.new(N['osl'].outputs['cor'] if passe=='cor' else N['orm'].outputs[0],N['emi'].inputs[0]);L.new(N['emi'].outputs[0],N['sai'].inputs[0])

# ---- modelos de material. $e troca os eixos para o veio correr na direcao certa
MAD='''
point q=point($e);point w=q+vector($s);float t=fbm(vector(w[0]*.22,w[1]*.8,w[2]*.8),3)*.42;float r=hypot(w[1]+t+$o,w[2]+t*.6+1.1+.05*w[0]);float an=r*$k+.12*sn(vector(w[0]*.4,w[1]*2,w[2]*2));an=an-floor(an);float tar=an<.8?pow(an/.8,2.2):1-sm(.8,1,an);
float fio=fbm(vector(w[0]*1.6,w[1]*26,w[2]*26),3);float man=fbm(w*.8,3);float poro=sm(.30,.62,sn(vector(w[0]*2.6,w[1]*42,w[2]*42)))*(.4+.6*tar);
color c=mix($a,$b,clamp(.30+.62*tar+.35*fio-.25*man,0,1));c=mix(c,$b*.62,poro*.35);c=mix(c,$a*1.12,quina*.35);
cor=c;rug=$r+.07*tar+.05*fio;alt=(-.0035*tar+.0030*fio-.0045*poro)*$h;'''
ESM='''
float m=fbm(Q*.6+vector($s),3);float cl=fbm(Q*2.2+vector($s),4);float lasca=quina>0?sm(.62,.72,quina*.55+.42*cl+.16*sn(Q*7)):0;lasca*=$l;float bor=quina>0?sm(.50,.62,quina*.55+.42*cl+.16*sn(Q*7))*$l:0;
color c=$c*(1+.05*m);c=mix(c,$c*1.10,quina*.30*(1-lasca));c=mix(c,$c*.74,bor*.5);c=mix(c,$f,lasca);cor=c;rug=mix($r+.05*m,.62,lasca);metal=lasca*$mf;alt=-.010*lasca;'''
CROMO='''float m=fbm(Q*1.3,3);float ri=fbm(vector(Q[0]*3,Q[1]*30,Q[2]*3),3);cor=$c*(1+.04*m);metal=.55;rug=$r+.05*m+.04*ri;alt=0;'''
CER='''
float m=fbm(Q*1.1+vector($s),4);float pint=poco(Q*5.5+vector($s),.05,.17,.35);float d=fbm(Q*7,3);color c=$c*(1+.05*m);c=mix(c,$p,pint*$q);cor=c;rug=$r+.06*m;alt=0;'''
PLAS='''float m=fbm(Q*.9+vector(4),3);float ri=fbm(vector(Q[0]*2+Q[1],Q[1]*19,Q[2]*17),3);color c=$c*(1+.030*m);c=mix(c,$c*1.13,quina*.35);cor=c;rug=$r+.05*m+.05*ri;alt=0;'''
def esm(c,r=.24,l=1,f='#4A4E55',mf=0,s=1,quina=.09):return osl(ESM,'esm',quina=quina,c=c,r=r,l=l,f=f,mf=mf,s=s)
def madeira(a='#D9AE78',b='#A8774A',e='Q[0],Q[1],Q[2]',k=5.5,r=.55,h=1,s=0,o=.3,quina=.06):return osl(MAD,'mad',quina=quina,a=a,b=b,e=e,k=k,r=r,h=h,s=s,o=o)
def cromo(c='#D3DADF',r=.20):return osl(CROMO,'cro',c=c,r=r)
def ceramica(c,r=.26,p='#8A6A4C',q=0,s=1):return osl(CER,'cer',c=c,r=r,p=p,q=q,s=s)
def plastico(c,r=.36,quina=.07,extra=''):return osl(PLAS+extra,'pla',quina=quina,c=c,r=r)
