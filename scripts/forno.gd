class_name Forno extends Node3D
## O forno embaixo do balcao. So existe para a camera quando a mao vai ate ele: a porta tomba para a frente, a assadeira
## entra pela grade e, com a porta fechada, da para ver os paes crescerem pelo vidro.
const EM := Vector3(-7.4, -0.8, 9.35) ## o meio de cima da frente, logo abaixo do tampo
const VISTA := [Vector3(-7.4, 0.2, 38.5), Vector3(-7.4, -6.9, 9.7), 32.0]
const BEIRA := Vector3(-7.4, 0.0, 8.5) ## onde a assadeira espera, na beira do balcao
const NA_GRADE := Vector3(-7.4, -9.45, 5.2) ## e onde ela assa
const FRENTE := 12.9 ## o plano em que a mao leva a assadeira para baixo, por fora do balcao
const DOBRA := Vector3(0, -13.3, 0.30) ## em volta de onde a porta tomba
const ABERTA := 1.24
var porta := Node3D.new()
var aberta := 0.0: set = _abre ## 0 fechada, 1 aberta
var quente := 0.0: set = _quente ## a luz la dentro
var luz := OmniLight3D.new()
var _brasa: StandardMaterial3D
func _init() -> void:
	name = "forno"
	position = EM
	add_child(Pecas.criar("forno"))
	var g := Pecas.criar("forno_grade")
	g.position = Vector3(0, NA_GRADE.y - EM.y - 0.06, -4.3)
	add_child(g)
	for l: float in [-1.0, 1.0]:
		var a := Pecas.criar("armario")
		a.position = Vector3(l * 13.6, 0, 0)
		a.scale.x = l # os puxadores ficam do lado do forno
		add_child(a)
	porta.name = "porta_forno"
	porta.position = DOBRA
	add_child(porta)
	porta.add_child(Pecas.criar("forno_porta"))
	var v := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(10.9, 5.5)
	v.mesh = q
	var s := StandardMaterial3D.new()
	s.albedo_color = Color(0.10, 0.07, 0.05, 0.34); s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.cull_mode = BaseMaterial3D.CULL_DISABLED
	s.roughness = 0.06; s.metallic_specular = 0.6
	v.material_override = s
	v.position = Vector3(0, 4.7, 0.30)
	v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	porta.add_child(v)
	luz.position = Vector3(0, -4.9, -3.0); luz.omni_range = 13.0; luz.omni_attenuation = 1.1
	luz.light_color = Color(1.0, 0.62, 0.28); luz.shadow_enabled = false
	add_child(luz)
	_brasa = StandardMaterial3D.new()
	_brasa.albedo_color = Color(0.20, 0.10, 0.07); _brasa.emission_enabled = true; _brasa.emission = Color(1.0, 0.30, 0.06); _brasa.emission_energy_multiplier = 0.0
	for z: float in [-2.4, -4.6, -6.8]: # a resistencia, no alto
		var r := MeshInstance3D.new()
		var c := CapsuleMesh.new()
		c.radius = 0.09; c.height = 10.4; c.radial_segments = 10; c.rings = 3
		r.mesh = c; r.material_override = _brasa; r.rotation.z = PI / 2
		r.position = Vector3(0, -4.45, z)
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(r)
	quente = 0.0
	visible = false
func _abre(x: float) -> void:
	aberta = x
	porta.rotation.x = ABERTA * x
func _quente(x: float) -> void:
	quente = x
	luz.light_energy = x * (5.0 if Jogo.rico() else 3.2)
	_brasa.emission_energy_multiplier = 2.6 * x
func puxador() -> Vector3: return porta.global_transform * Vector3(0, 8.75, 0.75)
