class_name Vidro extends Node3D
## O vidro da geleia. De manha se esvazia; lavado, espera no balcao; a tarde ganha o feijao que ela plantou na escola,
## e dali em diante o broto cresce um pouco a cada dia.
const FUNDO := 0.10
const CHEIO := 1.10 ## altura da geleia com o vidro cheio
const RAIO := 0.85
var nivel := 0.0: set = _nivel
var feijao: Feijao
var _geleia: MeshInstance3D
func _init(cheio := 0.0, f: Feijao = null) -> void:
	add_child(Pecas.criar("vidro_geleia"))
	_geleia = MeshInstance3D.new()
	_geleia.mesh = _massa(); _geleia.set_meta("sem_corpo", true)
	_geleia.material_override = Liquido.mat("geleia", {"cheio": CHEIO})
	_geleia.position.y = FUNDO
	add_child(_geleia)
	nivel = cheio
	if f: planta(f)
	set_meta("barra", "bola"); set_meta("som", "toque_plastico")
static var _me: Mesh
static func _massa() -> Mesh: ## a beirada de cima arredondada e o meio cavado pela colher
	if _me == null: _me = Papelaria.torno([[0.0, 0.0], [0.80, 0.0], [0.97, 0.06], [1.0, 0.16], [1.0, 0.92], [0.97, 0.985], [0.86, 0.99], [0.55, 0.90], [0.25, 0.84], [0.0, 0.83]].map(func(p: Array) -> Array: return [p[0] * RAIO, p[1]]), 40)
	return _me
func _nivel(x: float) -> void:
	nivel = x
	if _geleia == null: return
	_geleia.visible = x > 0.01
	_geleia.scale.y = maxf(0.02, x * CHEIO)
	(_geleia.material_override as ShaderMaterial).set_shader_parameter("nivel", x)
func planta(f: Feijao) -> void: ## o algodao no fundo, a plaquinha encostada na boca
	feijao = f
	if f.get_parent(): f.get_parent().remove_child(f)
	add_child(f)
	f.transform = Transform3D(Basis.IDENTITY, Vector3(0, FUNDO, 0))
	f.deita(0.0)
	set_meta("lembra", "L_FEIJAO")
func formas() -> Array:
	var c := CylinderShape3D.new()
	c.radius = 0.93; c.height = 1.9
	return [[c, Transform3D(Basis.IDENTITY, Vector3(0, 0.95, 0))]]
