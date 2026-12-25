class_name VidroMel extends Node3D
## O vidro baixo de mel, com a tampa da abelha. De manha guarda o ultimo mel da casa; a tarde o mesmo vidro volta cheio, com nome amarrado.
const FUNDO := 0.105
const ALTO := 0.74 ## do fundo ate onde o mel chega com o vidro cheio
const TAMPA := 0.845 ## altura em que a tampa assenta
var nivel := 0.0: set = _nivel
const BOCA := 1.0 ## altura da beirada
const RAIO := 0.62 ## vao da boca
var tampa: Node3D
var rotulo: Rotulo ## so de tarde: o bilhete da manha amarrado no gargalo
var _mel := MeshInstance3D.new()
var _vidro: MeshInstance3D
var _cava := Vector4.ZERO
func _init(quanto := 0.0, fechado := false) -> void:
	_vidro = Pecas.criar("vidro_mel")
	add_child(_vidro)
	if _me == null: _me = Papelaria.torno([[0.0, 0.0], [0.86, 0.0], [0.97, 0.02], [1.0, 0.08], [1.0, 0.25], [1.0, 0.42], [1.0, 0.58], [1.0, 0.74], [1.0, 0.88], [1.0, 0.975], [0.965, 0.998], [0.90, 1.0], [0.75, 1.0], [0.60, 1.0], [0.46, 1.0], [0.34, 1.0], [0.24, 1.0], [0.15, 1.0], [0.07, 1.0], [0.0, 1.0]], 44)
	_mel.mesh = _me; _mel.set_meta("sem_corpo", true)
	_mel.material_override = Liquido.mat("mel_vidro")
	_mel.position.y = FUNDO; _mel.set_meta("aabb", AABB(Vector3(-0.78, 0, -0.78), Vector3(1.56, ALTO, 1.56))); _mel.custom_aabb = _mel.get_meta("aabb")
	add_child(_mel)
	nivel = quanto
	if fechado: fecha()
	set_meta("barra", "bola"); set_meta("som", "toque_plastico")
static var _me: Mesh
func _nivel(x: float) -> void:
	nivel = x
	_mel.visible = x > 0.004
	(_mel.material_override as ShaderMaterial).set_shader_parameter("alto", maxf(0.012, x * ALTO))
	(_vidro.material_override as ShaderMaterial).set_shader_parameter("cor", Color(0.72, 0.90, 0.92).lerp(Color(0.99, 0.78, 0.42), smoothstep(0.0, 0.35, x))) # com mel dentro, a parede tambem fica dourada
func topo() -> float: return FUNDO + maxf(0.012, nivel * ALTO) ## altura da superficie do mel
func fecha(t: Node3D = null) -> void: ## com a tampa que ja esta na mao, ou com uma nova
	tampa = t if t else Pecas.criar("vidro_mel_tampa")
	tampa.set_meta("sem_corpo", true)
	if t: return
	tampa.name = "tampinha"; tampa.position.y = TAMPA
	add_child(tampa)
func rotula(im: Image, calma := false) -> void:
	rotulo = Rotulo.new(im, calma)
	add_child(rotulo)
func mexe(l: Vector3, quanto: float, dt: float) -> void: ## o pegador entra e sai, ou o fio cai: a superficie afunda, e o mel fecha devagar
	_cava.x = l.x; _cava.y = l.z
	_cava.z = lerpf(_cava.z, quanto, 1.0 - exp(-dt * 6.0)); _cava.w += dt * 9.0
	(_mel.material_override as ShaderMaterial).set_shader_parameter("cava", _cava)
func formas() -> Array:
	var c := CylinderShape3D.new()
	c.radius = 0.85; c.height = 1.08 if tampa else 0.98
	return [[c, Transform3D(Basis.IDENTITY, Vector3(0, c.height * 0.5, 0))]]
