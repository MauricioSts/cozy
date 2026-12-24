# Depois de "godot --import": sobe a qualidade das texturas 3D e desliga a troca automatica para VRAM (que cria blocos). WebP sem perda importa sem perda.  python3 blender/ajusta_import.py
import glob,os,re
A=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/arte/'
# pecas pequenas com muito mais textura do que qualquer tela mostra (acima de 260 pixels de textura por unidade; a camera mais perto usa 226 em 4K)
MEIA=('estrela_cor','estrela_normal','estrela_mordida_cor','estrela_mordida_normal','polvilho0_cor','polvilho0_normal','polvilho1_cor','polvilho1_normal','polvilho2_cor','polvilho2_normal','faca_cor','faca_normal','detergente_cor','detergente_normal')
n=0
for f in glob.glob(A+'*.webp.import')+[A+'paisagem.png.import']:
    s=open(f).read();t=re.sub(r'compress/lossy_quality=[\d.]+','compress/lossy_quality=0.97',s);sem=open(f[:-7],'rb').read(16)[12:]==b'VP8L';t=re.sub(r'compress/mode=\d','compress/mode=%d'%(0 if sem else 1),t);t=re.sub(r'detect_3d/compress_to=\d','detect_3d/compress_to=0',t)
    if os.path.basename(f)[:-12]in MEIA:t=re.sub(r'process/size_limit=\d+','process/size_limit=512',t)
    if t!=s:open(f,'w').write(t);n+=1
# a casca de colisao e a sombra de contato saem prontas da importacao: calculadas com o jogo aberto, travariam o quadro (ate 0,2 s por peca)
for f in glob.glob(A+'*.glb.import'):
    s=open(f).read();t=s.replace('import_script/path=""','import_script/path="res://arte/ao_importar.gd"')
    if t!=s:open(f,'w').write(t);n+=1
print('ajustados',n)
