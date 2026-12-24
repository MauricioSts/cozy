class_name Envelope extends Node3D
## O bilhete da manha, dobrado por ela: virou envelope. Por fora, o desenho de quem escreveu e, por cima, para quem e.
## Dentro vem o dente que caiu. A aba abre e fecha; o que esta dentro espia pela boca.
const TAM := Vector2(2.30, 1.62)
const ALT := 0.10
var aba := 0.0: set = _aba ## 0 fechada, 1 aberta
var dentro: Node3D ## o dente, ou a moeda
var _im: Image
var _t: ImageTexture
var _nome := ""
var _pa := Node3D.new()
var _frente: MeshInstance3D
var _tras: MeshInstance3D
var _bico: MeshInstance3D
static var _malhas := {}
## deitado, com o nome para cima; a boca fica para -z
func _init(im: Image = null, escrito := true) -> void:
	if im == null: # sem bilhete guardado, papel liso
		im = Image.create_empty(512, 512, false, Image.FORMAT_RGBA8)
		im.fill(Etapas.PAPEIS[1])
	im.convert(Image.FORMAT_RGBA8)
	im = im.get_region(Rect2i(0, 76, 512, 360)) # o pedaco do desenho que ficou para fora
	_im = im
	_t = ImageTexture.create_from_image(_im)
	_tras = _folha(_retangulo(), 0.006)
	_frente = _folha(_retangulo(0.055), 0.058)
	add_child(_tras); add_child(_frente)
	_pa.position = Vector3(0, 0.034, -TAM.y * 0.5)
	add_child(_pa)
	_bico = _folha(_triangulo(), 0.0) # aberta, a aba mostra o avesso: papel sem desenho
	var liso := Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)
	liso.fill(_papel(_im).lerp(Color.WHITE, 0.10))
	(_bico.material_override as ShaderMaterial).set_shader_parameter("t", ImageTexture.create_from_image(liso))
	_pa.add_child(_bico)
	dentro = Pecas.criar("dente")
	add_child(dentro)
	aba = 0.0
	if escrito: escreve()
	set_meta("som", "papel"); set_meta("lembra", "L_ENVELOPE")
	set_meta("barra", true)
static func _papel(im: Image) -> Color: ## a cor da folha por baixo dos riscos: a que mais se repete na beirada
	var n := {}
	for i in 60:
		var c := im.get_pixel(int((im.get_width() - 1) * fposmod(i * 0.618, 1.0)), 3 if i % 2 else im.get_height() - 4)
		var k := c.to_html(false); n[k] = n.get(k, 0) + 1
	var l := n.keys(); l.sort_custom(func(a: String, b: String) -> bool: return n[a] > n[b])
	return Color.html(l[0])
func _folha(m: Mesh, y: float) -> MeshInstance3D:
	var f := MeshInstance3D.new()
	f.mesh = m
	f.material_override = Liquido.mat("papel", {"t": _t, "tam": TAM, "pontas": Vector4.ZERO, "onda": 0.0, "raio": 0.1})
	f.position.y = y
	return f
static func _retangulo(barriga := 0.0) -> Mesh: ## barriga = o papel da frente estufa um pouco sobre o que esta dentro
	if _malhas.has(barriga): return _malhas[barriga]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const A := 14
	const B := 20
	for i in A + 1:
		for k in B + 1:
			var u := Vector2(float(k) / B, float(i) / A)
			var p := (u - Vector2(0.5, 0.5)) * TAM
			var h := barriga * exp(-(p.x * p.x * 3.2 + p.y * p.y * 4.0)) - 0.040 * (barriga * 18.0) * maxf(pow(absf(p.x) / TAM.x * 2.0, 6.0), pow(maxf(0.0, p.y) / TAM.y * 2.0, 6.0))
			st.set_uv(u); st.add_vertex(Vector3(p.x, h, p.y))
	_malhas[barriga] = Pecas.tece(st, A, B)
	return _malhas[barriga]
static func _triangulo() -> Mesh:
	if _malhas.has("aba"): return _malhas.aba
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const A := 10
	const B := 12
	for i in A + 1:
		var v := float(i) / A
		for k in B + 1:
			var x := (float(k) / B - 0.5) * TAM.x * (1.0 - 0.93 * v)
			st.set_uv(Vector2(x / TAM.x + 0.5, 0.92 - v * 0.5)); st.add_vertex(Vector3(x, 0.018 * sin(v * PI), v * TAM.y * 0.60))
	_malhas["aba"] = Pecas.tece(st, A, B)
	return _malhas.aba
func _aba(x: float) -> void: ## fechada, ela fica enfiada para dentro; ao abrir, desdobra da boca para fora, sem passar por cima do nome
	aba = x
	_pa.visible = x > 0.0
	_pa.basis = Basis(Vector3.RIGHT, -lerpf(1.25, PI - 0.25, x)) * Basis.from_scale(Vector3(1, 1, maxf(0.01, smoothstep(0.0, 0.5, x))))
	if not is_instance_valid(dentro) or dentro.get_parent() != self: return
	dentro.visible = x > 0.03 # fechado, o papel esconde o que guarda
	var c := lerpf(VAO / 0.30, 1.0, smoothstep(0.90, 1.0, x))
	dentro.transform = Transform3D(Basis(Vector3.RIGHT, RUMO, NORMAL * c), _na_aba(lerpf(-0.86, 0.02, x)) + NORMAL * 0.15 * c)
## Tudo entra e sai escorregando por cima da aba aberta. Enquanto passa entre as duas folhas, fica fino como o vao: papel nenhum e furado
const RUMO := Vector3(0, 0.2474, -0.9689) ## para onde a aba aberta aponta
const NORMAL := Vector3(0, 0.9689, 0.2474) ## o lado dela que se ve
const VAO := 0.022
func _na_aba(s: float) -> Vector3: return Vector3(0, 0.036, -TAM.y * 0.5) + RUMO * s ## a uma distancia da boca; negativa = atras do papel
func engole(n: Node3D, raio: float, alto: float) -> Tween: ## uma coisa chata pousa na aba, escorrega e some atras do papel
	if is_instance_valid(dentro): dentro.queue_free()
	dentro = null
	n.reparent(self)
	var de := n.transform
	var ba := Basis(Vector3.RIGHT, NORMAL * (VAO / alto), -RUMO)
	var t := create_tween()
	t.tween_method(func(x: float) -> void: n.transform = de.interpolate_with(Transform3D(ba, _na_aba(raio + 0.06)), x), 0.0, 1.0, 0.22).set_trans(Tween.TRANS_SINE)
	t.tween_method(func(x: float) -> void: n.transform = Transform3D(ba, _na_aba(lerpf(raio + 0.06, -raio - 0.18, x))), 0.0, 1.0, 0.40).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(n.hide)
	return t
const TRACOS := { ## as letras que o feijao nao tem
	"F": [[[0.10, 0.0], [0.06, 1.0]], [[0.04, 0.03], [0.96, 0.0]], [[0.08, 0.48], [0.74, 0.44]]],
	"D": [[[0.10, 0.0], [0.08, 1.0]], [[0.02, 0.02], [0.52, 0.06], [0.92, 0.36], [0.90, 0.68], [0.52, 0.96], [0.02, 1.0]]],
	"I": [[[0.50, 0.0], [0.46, 1.0]]],
	"R": [[[0.10, 0.0], [0.08, 1.0]], [[0.04, 0.03], [0.62, 0.04], [0.86, 0.24], [0.62, 0.48], [0.10, 0.52]], [[0.36, 0.52], [0.94, 1.0]]],
	"Y": [[[0.04, 0.0], [0.48, 0.48]], [[0.96, 0.02], [0.48, 0.50], [0.46, 1.0]]]}
func _notification(o_que: int) -> void:
	if o_que == NOTIFICATION_TRANSLATION_CHANGED and _nome != "": escreve()
func escreve() -> void:
	var nome := tr("NOME_ENVELOPE")
	if nome == _nome: return
	_nome = nome
	var im := _im.duplicate() as Image
	var cor := Color(0.62, 0.16, 0.42)
	var l := 512.0 / (nome.length() + 0.9)
	for i in nome.length():
		var o := Vector2(l * (i + 0.62), 96.0 + [4.0, -10.0, 8.0, -6.0, 2.0][i % 5])
		var t := Vector2(l * 0.66, 150.0 + [0.0, 14.0, -8.0, 10.0, 4.0][i % 5])
		var g: float = [0.03, -0.05, 0.04, -0.02, 0.06][i % 5]
		for r: Array in TRACOS.get(nome[i], Feijao.TRACOS.get(nome[i], [])):
			for k in r.size() - 1:
				var a := o + (Vector2(r[k][0], r[k][1]) * t).rotated(g)
				var b := o + (Vector2(r[k + 1][0], r[k + 1][1]) * t).rotated(g)
				for d: Vector2 in [Vector2(-4, -3), Vector2(4, 3), Vector2(0, 4)]: Papelaria.risca(im, a + d, b + d, cor)
	_t.update(im)
func formas() -> Array: return [[Jogo._cx(TAM.x, ALT, TAM.y), Transform3D(Basis.IDENTITY, Vector3(0, ALT * 0.5, 0))]]
