class_name Vapor extends GPUParticles3D
## Vapor de comida quente: poucas nuvens macias que sobem, crescem e somem.
static var _tex: GradientTexture2D
static func _nuvem() -> GradientTexture2D:
	if _tex: return _tex
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.20), Color(1, 1, 1, 0.0)])
	_tex = GradientTexture2D.new()
	_tex.gradient = g; _tex.fill = GradientTexture2D.FILL_RADIAL; _tex.fill_from = Vector2(0.5, 0.5); _tex.fill_to = Vector2(0.98, 0.5); _tex.width = 64; _tex.height = 64
	return _tex
## larg = tamanho da boca de onde ele sai; de_uma_vez = um sopro so; tam = tamanho de cada nuvem: de longe, as pequenas parecem bolinhas
func _init(larg := Vector2(1.0, 0.6), qtd := 9, de_uma_vez := false, forte := 1.0, tam := 1.0) -> void:
	var p := ParticleProcessMaterial.new()
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; p.emission_box_extents = Vector3(larg.x, 0.02, larg.y)
	p.direction = Vector3.UP; p.spread = 16.0
	p.initial_velocity_min = 0.45 * forte; p.initial_velocity_max = 0.95 * forte
	p.gravity = Vector3(0.10, 0.12, 0)
	p.angle_min = -180.0; p.angle_max = 180.0; p.angular_velocity_min = -14.0; p.angular_velocity_max = 14.0
	p.scale_min = 0.55 * tam; p.scale_max = tam
	var c := CurveTexture.new()
	c.curve = Curve.new()
	for q: Vector2 in [Vector2(0, 0.35), Vector2(1, 1.0)]: c.curve.add_point(q)
	p.scale_curve = c
	var cor := GradientTexture1D.new()
	cor.gradient = Gradient.new()
	cor.gradient.offsets = PackedFloat32Array([0.0, 0.22, 0.6, 1.0])
	cor.gradient.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.30), Color(1, 1, 1, 0)])
	p.color_ramp = cor
	process_material = p
	amount = qtd; lifetime = 1.3 if de_uma_vez else 2.6; explosiveness = 0.8 if de_uma_vez else 0.0; one_shot = de_uma_vez; randomness = 0.5
	var q := QuadMesh.new()
	q.size = Vector2(1.5, 1.5)
	var s := StandardMaterial3D.new()
	s.albedo_texture = _nuvem(); s.albedo_color = Color(1.0, 0.99, 0.97); s.vertex_color_use_as_albedo = true
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; s.billboard_keep_scale = true
	s.disable_receive_shadows = true
	q.material = s
	draw_pass_1 = q
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 6, 6))
	set_meta("sem_corpo", true)
	emitting = false
