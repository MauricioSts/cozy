class_name Cenoura extends Node3D
## A cenoura deitada na tabua. O descascador leva a casca em cinco fitas; depois a faca tira as pontas e abre o meio em quatro palitos.
const N := 5
const X0 := -2.27 ## onde a casca comeca, do lado do talo
const X1 := 2.23
const EIXO := 0.475 ## altura do meio dela, deitada
const CORTES := [-1.32, 1.20]
const MEIOS := {"cenoura_topo": -1.76, "cenoura_meio": -0.06, "cenoura_ponta": 1.70}
var quanto := PackedFloat32Array([0, 0, 0, 0, 0])
var giro := 0.0: set = _giro
var corpo := Node3D.new() ## o que rola
var partes := {} ## nome -> malha
var fitas: Array[MeshInstance3D] = []
var _mats: Array[ShaderMaterial] = []
func _init() -> void:
	corpo.position.y = EIXO
	add_child(corpo)
	_poe("cenoura", 0.0)
static func fita_malha() -> Mesh:
	if _fm == null:
		var p := PlaneMesh.new()
		p.size = Vector2.ONE; p.subdivide_width = 110; p.subdivide_depth = 5
		_fm = p
	return _fm
static var _fm: Mesh
func _poe(nome: String, x: float) -> void:
	var m := MeshInstance3D.new()
	m.name = nome; m.mesh = Pecas.malha(nome); m.position.x = x
	var s := Liquido.mat("cenoura", {"meio": x, "quanto": quanto})
	for k: String in ["cor", "normal", "orm"]: s.set_shader_parameter("t_" + k, load("res://arte/%s_%s.webp" % [nome, k]))
	m.material_override = s
	corpo.add_child(m)
	partes[nome] = m; _mats.append(s)
func _giro(x: float) -> void:
	giro = x
	corpo.rotation.x = x
static func rumo(k: int) -> float: return -TAU * k / N ## quanto ela gira para a faixa k ficar para cima
func descasca(k: int, v: float) -> void:
	quanto[k] = v
	for s in _mats: s.set_shader_parameter("quanto", quanto)
static func frente(k: int, v: float) -> float: return lerpf(X0, X1, v) if k % 2 == 0 else lerpf(X1, X0, v) ## onde a lamina esta
func raio(x: float) -> float: return 0.475 - 0.022 * (x - X0) - 0.10 * smoothstep(1.7, 2.3, x) ## a altura da casca naquele ponto
func nova_fita(k: int) -> MeshInstance3D:
	fitas.append(fita(k))
	return fitas[-1]
static func fita(k: int) -> MeshInstance3D:
	var f := MeshInstance3D.new()
	f.mesh = fita_malha()
	f.material_override = Liquido.mat("fita_casca", {"comp": 0.02, "lado": 1.0 if k % 2 == 0 else -1.0, "larg": 0.52 - 0.03 * (k % 3), "jeito": k * 0.37})
	f.name = "casca_cenoura%d" % k
	f.set_meta("sem_corpo", true); f.set_meta("aabb", AABB(Vector3(-0.30, 0, -0.34), Vector3(2.1, 0.62, 0.68)))
	f.custom_aabb = AABB(Vector3(-1.4, -0.4, -1.0), Vector3(4.4, 2.0, 2.0))
	return f
func reparte() -> void: ## antes do primeiro corte: a malha inteira da lugar a tres, no mesmo lugar
	(partes.cenoura as Node3D).queue_free(); partes.clear(); _mats.clear()
	for n: String in MEIOS: _poe(n, MEIOS[n])
func formas() -> Array:
	var c := CapsuleShape3D.new()
	c.radius = 0.46; c.height = 4.7
	return [[c, Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(-0.1, EIXO, 0))]]
static func palito(i: int) -> MeshInstance3D:
	var m := Pecas.criar("palito_cenoura%d" % (i % 2))
	m.name = "cenoura"; m.set_meta("lembra", "L_CENOURA")
	return m
