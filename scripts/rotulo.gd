class_name Rotulo extends Node3D
## O bilhete da manha, cortado e amarrado no gargalo do vidro. Por cima do que a mao desenhou, a letra dela: de quem e o mel.
## Embaixo, na beirada branca, umas letras miudas demais para ler sem a lupa.
const TAM := Vector2(1.22, 0.86)
const PX := Vector2i(1024, 722)
const LINHA := 0.86 * ((722 * 0.78 + 76.0) / 722.0 - 0.5) ## onde a linha miuda fica, do meio da folha para baixo
var folha: MeshInstance3D
var tex: ImageTexture ## o que se ve no papel
var _perto: ImageTexture ## o que a lupa mostra
var _im: Image ## a folha antes das letras
var _nome: Image ## a folha com o nome escrito, ainda sem as letrinhas
var _dito := ""
var _fio := MeshInstance3D.new()
func _init(im: Image = null, calma := false) -> void: ## calma = quem chama pede as letras depois, uma parte por quadro
	if im == null: # sem bilhete guardado, papel liso
		im = Image.create_empty(512, 512, false, Image.FORMAT_RGBA8)
		im.fill(Etapas.PAPEIS[0])
	im.convert(Image.FORMAT_RGBA8)
	im = im.get_region(Rect2i(0, 90, 512, 361))
	im.resize(PX.x, PX.y, Image.INTERPOLATE_BILINEAR)
	im.fill_rect(Rect2i(0, int(PX.y * 0.78), PX.x, PX.y), Color(0.985, 0.965, 0.90)) # a beirada que ela deixou em branco
	im.fill_rect(Rect2i(0, int(PX.y * 0.78) - 3, PX.x, 4), Color(0.80, 0.42, 0.30))
	_im = im
	tex = ImageTexture.create_from_image(_im)
	folha = Papelaria.folha(TAM, tex, {"onda": 0.0, "raio": 0.4, "pontas": Vector4(0.02, 0.03, 0.05, 0.04)}, 0.05)
	folha.set_meta("sem_corpo", true)
	add_child(folha)
	_fio.material_override = Pecas.fosco(Color(0.80, 0.62, 0.40), 0.9)
	_fio.set_meta("sem_corpo", true)
	add_child(_fio)
	set_meta("sem_corpo", true)
	deita(0.0)
	if not calma: escreve()
func _notification(o_que: int) -> void:
	if o_que == NOTIFICATION_TRANSLATION_CHANGED and _dito != "": escreve()
func escreve(espera := Callable()) -> void: ## espera = o que fazer entre uma parte e outra; juntas, elas seguram a imagem por 40 ms
	var t := tr("ROTULO")
	if t == _dito: return
	_dito = t
	var im := _im.duplicate() as Image
	var linhas := t.split("|")
	var y := 74.0 if linhas.size() > 2 else 70.0
	var alto := 400.0 / linhas.size() if linhas.size() > 2 else 234.0 # o til de baixo nao encosta na letra de cima
	var letra := minf(144.0, alto * 0.72)
	for l: String in linhas: # duas linhas grandes, com giz de cera
		var larg := minf(116.0, (PX.x - 120.0) / maxf(1.0, l.length() * 1.28))
		var x := (PX.x - Letra.largura(l, Vector2(larg, 1))) * 0.5 + larg * 0.14
		if espera.is_valid(): await espera.call()
		Letra.escreve(im, l, Vector2(x, y), Vector2(larg, letra), Color(1, 1, 1, 0.55), 17.0) # um halo claro separa a letra do desenho
		if espera.is_valid(): await espera.call()
		Letra.escreve(im, l, Vector2(x, y), Vector2(larg, letra), Color(0.56, 0.15, 0.36), 10.0)
		y += alto
	if espera.is_valid(): await espera.call()
	if _dito != t: return # a lingua mudou no meio: quem veio depois ja escreveu
	_nome = im.duplicate() as Image
	_letrinhas(im, 6.0, false) # so o risco da mao: nem numa tela grande se le sem a lupa
	im.generate_mipmaps()
	tex.set_image(im)
	if _perto: de_perto()
func de_perto() -> ImageTexture: ## a mesma folha, com as letrinhas em tamanho de ler: e o que aparece na lente
	var im := _nome.duplicate() as Image
	_letrinhas(im, 13.0, true)
	if _perto: _perto.set_image(im)
	else: _perto = ImageTexture.create_from_image(im)
	return _perto
func _letrinhas(im: Image, larg: float, legivel: bool) -> void:
	var mi := tr("MIUDO").split("|") # em linhas curtas: a frase tem de caber inteira na lente, senao a lupa mostra o contrario do que ela escreveu
	var alto := larg * 1.6
	for i in mi.size():
		var x := (PX.x - Letra.largura(mi[i], Vector2(larg, 1))) * 0.5
		var y := PX.y * 0.78 + 76.0 - alto * 0.5 + larg * 2.6 * (i - 0.5 * (mi.size() - 1))
		if legivel: Letra.escreve(im, mi[i], Vector2(x, y), Vector2(larg, alto), Color(0.24, 0.17, 0.42), 1.3, 0.5)
		else: Letra.rabisca(im, mi[i], Vector2(x, y), Vector2(larg, alto), Color(0.24, 0.17, 0.42, 0.45), 0.7)
var _d := -1.0
func deita(k: float) -> void: ## 0 = pendurado na frente do vidro; 1 = por cima da tampa, como viajou
	if k == _d: return
	_d = k
	var pe := Transform3D(Basis(Vector3.RIGHT, PI / 2 - 0.05), Vector3(0, 0.40, 0.925))
	var de := Transform3D(Basis(Vector3.UP, 0.10), Vector3(0.02, 1.115, 0.02))
	folha.transform = pe.interpolate_with(de, k)
	folha.position += Vector3(0, 0.30, 0.55) * sin(k * PI) # passa por fora da beirada da tampa
	var f := func(p: Vector3) -> Vector3: return folha.transform * p
	var l := PackedVector3Array()
	for i in 41: l.append(Vector3(sin(TAU * i / 40.0) * 0.745, 0.815 + 0.012 * sin(i * 0.7), cos(TAU * i / 40.0) * 0.745)) # a volta no gargalo
	l.append(Vector3(0.05, 0.80, 0.78)); l.append(f.call(Vector3(0.16, 0.02, -TAM.y * 0.5 + 0.05))); l.append(f.call(Vector3(0.0, 0.03, -TAM.y * 0.5 + 0.07))); l.append(f.call(Vector3(-0.16, 0.02, -TAM.y * 0.5 + 0.05))); l.append(Vector3(-0.05, 0.80, 0.78))
	_fio.mesh = Etapas.tubo(l, 0.016)
