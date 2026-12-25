class_name Pegador extends Node3D
## O pegador de mel: a cabeca com gomos na origem, o cabo para cima. O mel fica agarrado nela e engrossa do lado de baixo.
const COMP := 2.62
var carga := 0.0: set = _carga
var _capa := MeshInstance3D.new()
func _init() -> void:
	add_child(Pecas.criar("pegador"))
	if _me == null:
		var l := [[0.0, -0.012], [0.09, -0.010], [0.155, 0.03]]
		for i in 25:
			var y := 0.05 + 0.60 * i / 24.0
			var r := 0.200 - 0.045 * absf(y - 0.32) / 0.28 - 0.012 * (0.5 - 0.5 * cos((y - 0.096) / 0.088 * TAU))
			l.append([r * (1.0 - 0.55 * smoothstep(0.58, 0.66, y)), y])
		l.append([0.0, 0.70])
		_me = Papelaria.torno(l, 28)
	_capa.mesh = _me; _capa.material_override = Liquido.mat("mel_corpo"); _capa.set_meta("sem_corpo", true)
	add_child(_capa)
	carga = 0.0
	set_meta("som", "toque_madeira")
static var _me: Mesh
func _carga(x: float) -> void:
	carga = x
	_capa.visible = x > 0.02
	(_capa.material_override as ShaderMaterial).set_shader_parameter("carga", x)
func pinga() -> Vector3: ## o ponto mais baixo da cabeca: e dali que o fio se solta
	var d := global_basis.inverse() * Vector3.DOWN
	(_capa.material_override as ShaderMaterial).set_shader_parameter("baixo", d.normalized())
	var xz := Vector2(d.x, d.z)
	return global_transform * (Vector3(0, 0.02, 0) if xz.length() < 0.12 else Vector3(xz.x * 0.16, 0.08, xz.y * 0.16))
func formas() -> Array:
	var c := CapsuleShape3D.new()
	c.radius = 0.12; c.height = COMP
	return [[c, Transform3D(Basis.IDENTITY, Vector3(0, COMP * 0.5, 0))]]
