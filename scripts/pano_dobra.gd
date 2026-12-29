class_name PanoDobra extends MeshInstance3D
## Guardanapo que dobra por linhas ou veste o relevo. Cada dobra: [ponto, normal, quanto]. A malha e fixa, o shader dobra.
const TAM := 4.6
const UM := 26 ## o mapa de umidade do pano, visto aberto
var dobras: Array = []
var peso := 0.0 ## quanta agua ele ja bebeu, 0..1
var _s: ShaderMaterial
var _um := PackedByteArray()
var _uim: Image
var _utex: ImageTexture
var _uk := 0
var _pinga := 0.0
static var _malha: ArrayMesh
func _init() -> void:
	var tr: Texture2D = load("res://arte/tecido_normal.webp") if ResourceLoader.exists("res://arte/tecido_normal.webp") else null
	_s = Liquido.mat("pano", {"trama": tr} if tr else {})
	material_override = _s
	_um.resize(UM * UM)
	_uim = Image.create_from_data(UM, UM, false, Image.FORMAT_R8, _um)
	_utex = ImageTexture.create_from_image(_uim)
	_s.set_shader_parameter("umido", _utex)
	if _malha == null: _malha = _faz()
	mesh = _malha
	custom_aabb = AABB(Vector3(-5, -3, -5), Vector3(10, 8, 10))
	refaz()
static func _faz() -> ArrayMesh:
	const N := 56
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var n := PackedVector3Array()
	var i := PackedInt32Array()
	for a in N + 1:
		for b in N + 1:
			v.append(Vector3((float(a) / N - 0.5) * TAM, 0, (float(b) / N - 0.5) * TAM)); u.append(Vector2(float(a) / N, float(b) / N)); n.append(Vector3.UP)
	for a in N:
		for b in N:
			var q := a * (N + 1) + b
			i.append_array([q, q + N + 1, q + 1, q + 1, q + N + 1, q + N + 2])
	var m := []
	m.resize(Mesh.ARRAY_MAX)
	m[Mesh.ARRAY_VERTEX] = v; m[Mesh.ARRAY_TEX_UV] = u; m[Mesh.ARRAY_NORMAL] = n; m[Mesh.ARRAY_INDEX] = i
	var t := PackedFloat32Array()
	for x in v: t.append_array([1.0, 0.0, 0.0, 1.0])
	m[Mesh.ARRAY_TANGENT] = t
	var r := ArrayMesh.new()
	r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m)
	return r
func setas() -> void: _s.set_shader_parameter("seta", 1.0); cores(Color(0.985, 0.955, 0.89), Color(0.16, 0.42, 0.56)) ## a estampa do dia de vento
func cores(a: Color, b: Color) -> void: _s.set_shader_parameter("cor", a); _s.set_shader_parameter("cor2", b)
func refaz() -> void:
	var l := []
	var q := Vector4.ZERO
	for k in dobras.size():
		var o: Vector3 = dobras[k][0]
		var n: Vector3 = dobras[k][1]
		l.append(Vector4(o.x, o.z, n.x, n.z)); q[k] = dobras[k][2]
	while l.size() < 4: l.append(Vector4.ZERO)
	_s.set_shader_parameter("nd", dobras.size()); _s.set_shader_parameter("dob", l); _s.set_shader_parameter("qt", q)
	var cx := AABB(_onde(Vector3.ZERO), Vector3.ZERO)
	for a in 9: for b in 9: cx = cx.expand(_onde(Vector3((a / 8.0 - 0.5) * TAM, 0, (b / 8.0 - 0.5) * TAM)))
	set_meta("aabb", cx.grow(0.03))
func _onde(p: Vector3) -> Vector3: ## a mesma dobra do shader, para a mao saber onde o pano esta
	for d: Array in dobras:
		var x: float = (p - (d[0] as Vector3)).dot(d[1])
		if x > 0.0 and d[2] > 0.0:
			var b := p - (d[1] as Vector3) * x
			p = Vector3(b.x, 0, b.z) + (d[1] as Vector3) * x * cos(d[2] * PI) + Vector3.UP * x * sin(d[2] * PI)
	return p
const MEIO := -0.95 ## a linha do meio da trouxa, no pano
var trouxa := {"w": 1.0, "alto": 0.40, "em": Vector3(0, 0.1, MEIO)} ## a largura dela, a altura por onde a fita passa e onde pousa o que vai dentro
## o que vai no meio manda no tamanho da trouxa, e as dobras seguintes passam por cima dele. y = onde ele pousa; e = escala
func embrulha(nome: String, y: float, e: float) -> void:
	var t: ImageTexture = load("res://arte/vulto_%s.res" % nome)
	var c: Vector3 = t.get_meta("centro") * e
	trouxa = {"w": maxf(1.0, (t.get_meta("tam").z + 0.35 * t.get_meta("tam").y) * e + 0.15), "alto": y + t.get_meta("alto") * e + 0.08, "em": Vector3(-c.x, y, MEIO - c.z), "h": t.get_meta("h"), "e": e}
	_s.set_shader_parameter("vulto", t); _s.set_shader_parameter("lugar", Vector4(0.0, MEIO, 2.0 * e, 1.1 * e)); _s.set_shader_parameter("alto", Vector2(e, y - 0.03))
func altura(x: float, z: float) -> float: ## o alto da trouxa pronta neste ponto
	if not trouxa.has("h"): return 0.20
	var c := Vector2i((Vector2(x, z - MEIO) / (float(trouxa.e) * 0.05) + Vector2(40, 22)).floor())
	if c.x < 0 or c.x > 79 or c.y < 0 or c.y > 43: return 0.20
	var h: float = trouxa.h[c.y * 80 + c.x] * float(trouxa.e)
	return 0.20 + h + 0.13 * smoothstep(0.0, 0.08, h)
func vincos() -> Array: ## as tres dobras da trouxa: ao meio, a frente por cima e o fundo por cima
	var w: float = trouxa.w
	return [[Vector3(0, 0, maxf(0.25, 2.0 * w - 2.1)), Vector3(0, 0, 1), 1.0], [Vector3(0, 0, MEIO + w * 0.5), Vector3(0, 0, 1), 1.0], [Vector3(0, 0, MEIO - w * 0.5), Vector3(0, 0, -1), 1.0]]
var _mapas := {}
## passa a vestir o relevo da peca
func veste(ma: Mascara, me: Node3D) -> void:
	if ma == null: _s.set_shader_parameter("mole", 0.0); return
	var e := signf(me.global_basis.z.z)
	var c := me.global_position + Vector3(ma.centro.x, 0, ma.centro.y * e)
	if not _mapas.has(ma): _mapas[ma] = ma.mapa()
	_s.set_shader_parameter("relevo", _mapas[ma]); _s.set_shader_parameter("mole", 1.0); _s.set_shader_parameter("espelha", e)
	_s.set_shader_parameter("mapa", Vector4(c.x, c.z, ma.meio.x + 0.8, ma.meio.y + 0.8)); _s.set_shader_parameter("chao", me.global_position.y)
func aperta(v: float) -> void: _s.set_shader_parameter("aperto", v)

## bebe a agua da peca onde encosta. Cada ponto do pano molha por conta propria e a umidade se espalha pela trama.
func bebe(ma: Mascara, me: Node3D, raio: float, gotas: Gotas, dt: float) -> void:
	var t := me.global_transform.affine_inverse() * global_transform
	_uk = (_uk + 1) % 3
	for y in range(_uk, UM, 3):
		for x in UM:
			var i := y * UM + x
			var u := float(_um[i])
			var l := Vector3((float(x) + 0.5) / UM - 0.5, 0, (float(y) + 0.5) / UM - 0.5) * TAM
			if l.length() * scale.x < raio:
				var f := ma.valor(t * l, 2)
				if f > 0.05: u = minf(255.0, u + f * dt * 620.0 * (1.0 - u / 290.0) * (0.55 + 0.9 * _sede(x, y)))
			var viz := (float(_um[i - 1 if x > 0 else i]) + float(_um[i + 1 if x < UM - 1 else i]) + float(_um[i - UM if y > 0 else i]) + float(_um[i + UM if y < UM - 1 else i])) * 0.25
			_um[i] = int(clampf(lerpf(u, viz, minf(1.0, dt * 2.6)), 0.0, 255.0))
	if gotas and is_instance_valid(gotas):
		var c := me.to_local(global_position)
		for q: Array in gotas.bebe(Vector2(c.x, c.z), raio, dt * 0.55): # gota inteira: mancha escura na hora
			var p: Vector3 = to_local(me.global_transform * Vector3(q[0].x, 0, q[0].y)) / TAM
			_mancha(Vector2(p.x + 0.5, p.z + 0.5) * UM, 1.2 + float(q[1]) * 9.0, dt * 900.0)
	_manda()
static func _sede(x: int, y: int) -> float: return 0.5 + 0.5 * sin(x * 0.9 + 1.7 * sin(y * 0.55)) * cos(y * 0.8 + sin(x * 0.4)) ## a trama puxa mais em uns pontos
func _mancha(c: Vector2, r: float, k: float) -> void:
	for y in range(maxi(0, int(c.y - r)), mini(UM, int(c.y + r) + 1)):
		for x in range(maxi(0, int(c.x - r)), mini(UM, int(c.x + r) + 1)):
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c) / r
			if d < 1.0: _um[y * UM + x] = int(minf(255.0, _um[y * UM + x] + k * (1.0 - d)))
func _manda() -> void:
	var t := 0
	for i in range(0, _um.size(), 7): t += _um[i]
	peso = float(t) / (_um.size() / 7.0) / 255.0
	_uim.set_data(UM, UM, false, Image.FORMAT_R8, _um)
	_utex.update(_uim)
	_s.set_shader_parameter("peso", peso)
## encharcado, ele pinga quando a mao levanta
func pinga(gotas: Gotas, dt: float) -> void:
	_pinga += dt * maxf(0.0, peso - 0.25) * 9.0
	if _pinga > 1.0 and gotas and is_instance_valid(gotas):
		_pinga = 0.0
		var a := randi() % 4
		gotas.solta_pingo(global_transform * (Vector3([-1, 1, 1, -1][a], 0, [-1, -1, 1, 1][a]) * TAM * 0.42) - Vector3(0, 0.1, 0), randf_range(0.05, 0.09))
func molha_tudo(v: float) -> void:
	for y in UM:
		for x in UM: _um[y * UM + x] = int(255.0 * clampf(v + 0.35 * sin(x * 0.7 + y * 0.3) * cos(y * 0.6), 0.0, 1.0))
	_manda()
