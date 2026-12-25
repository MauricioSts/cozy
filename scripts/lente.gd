class_name Lente extends Node3D
## A lupa do passeio. Deitada, so aumenta um pouco o que esta embaixo; diante do rotulo do mel, mostra o que ela escreveu miudo.
const ESC := 0.76
const R := 0.53 ## raio do vidro
var rotulo: Rotulo: set = _le
var _s: ShaderMaterial
func _init() -> void:
	var lu := Pecas.criar("lupa")
	lu.scale = Vector3.ONE * ESC
	add_child(lu)
	var v := MeshInstance3D.new()
	v.mesh = Liquido.disco()
	v.scale = Vector3(R, 1.0, R); v.position.y = 0.08
	_s = Liquido.mat("lente")
	v.material_override = _s
	v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	v.set_meta("sem_corpo", true)
	add_child(v)
	set_meta("som", "toque_plastico"); set_meta("lembra", "L_LUPA")
func _le(r: Rotulo) -> void:
	rotulo = r
	_s.set_shader_parameter("tem", 1.0 if r else 0.0)
	if r: _s.set_shader_parameter("rotulo", r.de_perto()); _s.set_shader_parameter("tam", Rotulo.TAM); mira()
func mira() -> void: ## o vidro mudou de lugar: a lente precisa saber onde a folha esta
	var t := rotulo.folha.global_transform
	_s.set_shader_parameter("do_rotulo", t); _s.set_shader_parameter("para_rotulo", t.affine_inverse())
func formas() -> Array:
	var c := CylinderShape3D.new()
	c.radius = 0.60; c.height = 0.18
	return [[c, Transform3D(Basis.IDENTITY, Vector3(0, 0.09, 0))], [Jogo._cx(1.06, 0.18, 0.23), Transform3D(Basis.IDENTITY, Vector3(1.13, 0.09, 0))]]
