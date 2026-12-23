class_name Agua extends MeshInstance3D
## Coluna de agua que balanca quando a garrafa se mexe.
var nivel := 0.0: set = _nivel
var agita := 0.0
var _v := Vector3.ZERO
var _p := Vector3.ZERO
var _inc := Vector2.ZERO
var _vi := Vector2.ZERO
var _s: ShaderMaterial
func _init() -> void:
	var c := CylinderMesh.new()
	c.top_radius = 0.61; c.bottom_radius = 0.58; c.height = 1.0; c.rings = 3; c.radial_segments = 40
	mesh = c
	_s = Liquido.mat("agua")
	material_override = _s
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	set_meta("sem_corpo", true)
	position.y = 0.08; visible = false
func _ready() -> void: _p = global_position
func _nivel(x: float) -> void:
	nivel = x; visible = x > 0.004
	_s.set_shader_parameter("nivel", x)
	set_meta("aabb", AABB(Vector3(-0.6, 0, -0.6), Vector3(1.2, maxf(x, 0.01), 1.2)))
func _process(dt: float) -> void:
	if not visible or dt <= 0.0: return
	dt = minf(dt, 0.033)
	var v := (global_position - _p) / dt
	_p = global_position
	var ac := (v - _v).limit_length(40.0)
	_v = v
	_vi += -Vector2(ac.x, ac.z) * 0.035 - (_inc * 110.0 + _vi * 3.2) * dt
	_inc = (_inc + _vi * dt).limit_length(0.55)
	agita = lerpf(agita, clampf(_vi.length() * 0.25, 0.0, 1.0), 1.0 - exp(-dt * 3.0))
	_s.set_shader_parameter("inclina", _inc * minf(1.0, nivel * 2.0)); _s.set_shader_parameter("agita", agita)
