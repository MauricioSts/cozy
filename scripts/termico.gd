class_name Termico extends Node3D
## O pote que guarda o calor. Aberto, mostra os pedacos de abobora virando creme sob o amassador; fechado, solta um vaporzinho.
const TAM := Vector2(3.44, 2.24)
const VAO := Vector2(1.50, 0.90) ## metade do vao de dentro
const FUNDO := 0.10
const TOPO := 0.78 ## em cima da tampa: e ali que os paes pousam
var creme: MeshInstance3D
var tampa: MeshInstance3D
var vapor: Vapor
var _ped: Array = [] ## [no, quanto falta amassar]
var _s: ShaderMaterial
func _init(fechado := true, com_vapor := true) -> void:
	add_child(Pecas.criar("termico"))
	if com_vapor:
		vapor = Vapor.new(Vector2(1.1, 0.6), 10, false, 1.0) if not fechado else Vapor.new(Vector2(0.06, 0.06), 4, false, 0.8)
		vapor.position = Vector3(0, 0.6, 0) if not fechado else Vector3(1.22, TOPO, -0.66)
		add_child(vapor)
		vapor.emitting = true
	if fechado: fecha(); return
	creme = MeshInstance3D.new()
	creme.mesh = _folha()
	_s = Liquido.mat("creme")
	creme.material_override = _s
	creme.set_meta("sem_corpo", true)
	add_child(creme)
	var g := RandomNumberGenerator.new()
	g.seed = 5
	for i in 15:
		var x := Pecas.criar("abobora%d" % (i % 3))
		x.position = Vector3((i % 5 - 2) * 0.60 + g.randf_range(-0.05, 0.05), FUNDO, (i / 5 - 1) * 0.58 + g.randf_range(-0.05, 0.05))
		x.rotation.y = g.randf() * TAU
		x.set_meta("sem_corpo", true)
		add_child(x); _ped.append([x, 1.0])
	_nivel()
static var _m: ArrayMesh
static func _folha() -> ArrayMesh: ## retangulo de cantos redondos em aneis, para a superficie poder afundar
	if _m: return _m
	_m = Papelaria.chapa(VAO * 2.0, 0.34) as ArrayMesh
	return _m
func liso() -> float: ## 0 = so pedacos, 1 = creme
	var s := 0.0
	for p: Array in _ped: s += p[1]
	return 1.0 - s / maxf(1.0, _ped.size())
func _nivel() -> void:
	var v := liso()
	creme.position.y = lerpf(FUNDO + 0.03, 0.44, v)
	_s.set_shader_parameter("liso", v)
func falta(perto: Vector3) -> Vector3: ## onde ainda ha pedaco, de preferencia perto daqui (no espaco do pote)
	var m := Vector3.ZERO
	var md := 99.0
	for p: Array in _ped:
		if p[1] < 0.08: continue
		var d := Vector2(p[0].position.x - perto.x, p[0].position.z - perto.z).length()
		if d < md: md = d; m = p[0].position
	return m
## o amassador bateu aqui: o que esta embaixo dele se desmancha. Devolve quanto
func amassa(l: Vector3, forca := 0.85) -> float:
	var r := 0.0
	for p: Array in _ped:
		var x: MeshInstance3D = p[0]
		var v := Vector2(x.position.x - l.x, x.position.z - l.z)
		var k := smoothstep(1.05, 0.45, v.length()) * forca
		if k <= 0.0 or p[1] <= 0.0: continue
		var a: float = p[1]
		p[1] = maxf(0.0, a - k)
		if p[1] < 0.12: p[1] = 0.0
		r += a - p[1]
		var t := x.create_tween().set_parallel()
		var e: float = p[1]
		var foge := v.normalized() * 0.10 * k
		t.tween_property(x, "scale", Vector3(1.0 + 0.55 * (1.0 - e), 0.16 + 0.84 * e, 1.0 + 0.55 * (1.0 - e)), 0.08)
		t.tween_property(x, "position", Vector3(clampf(x.position.x + foge.x, -VAO.x + 0.3, VAO.x - 0.3), x.position.y, clampf(x.position.z + foge.y, -VAO.y + 0.25, VAO.y - 0.25)), 0.08)
		if e <= 0.0: t.chain().tween_callback(x.hide)
	_s.set_shader_parameter("toque", Vector4(l.x, l.z, 1.0, 0.0))
	var w := creme.create_tween()
	w.tween_method(func(q: float) -> void: _s.set_shader_parameter("toque", Vector4(l.x, l.z, q, 0.0)), 1.0, 0.25, 0.9)
	_nivel()
	return r
func alisa() -> void: ## terminou: some com o que sobrou e assenta a superficie
	for p: Array in _ped: p[1] = 0.0; (p[0] as Node3D).hide()
	_nivel()
func fecha(t: MeshInstance3D = null) -> void:
	tampa = t if t else Pecas.criar("termico_tampa")
	if t: return
	tampa.name = "tampinha"
	tampa.position.y = TOPO - 0.18
	add_child(tampa)
func formas() -> Array: return [[Jogo._cx(TAM.x, TOPO if tampa else 0.60, TAM.y), Transform3D(Basis.IDENTITY, Vector3(0, (TOPO if tampa else 0.60) * 0.5, 0))]]
