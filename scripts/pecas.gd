class_name Pecas extends RefCounted
## Carrega as pecas do Blender (GLB + texturas do bake) e guarda em cache.
static var _malhas := {}
static var _mats := {}
static func malha(nome: String) -> Mesh:
	if not _malhas.has(nome):
		var c: Node = (load("res://arte/%s.glb" % nome) as PackedScene).instantiate()
		var m: MeshInstance3D = c.find_children("*", "MeshInstance3D", true, false)[0] if not c is MeshInstance3D else c
		_malhas[nome] = m.mesh
		c.free()
	return _malhas[nome]
static func material(nome: String) -> StandardMaterial3D:
	if not _mats.has(nome):
		var s := StandardMaterial3D.new()
		s.albedo_texture = load("res://arte/%s_cor.webp" % nome)
		s.normal_enabled = true
		s.normal_texture = load("res://arte/%s_normal.webp" % nome)
		var o: Texture2D = load("res://arte/%s_orm.webp" % nome)
		s.roughness_texture = o
		s.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		s.metallic_texture = o
		s.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		s.metallic = 1.0
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if nome == "garrafa":
			s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.albedo_color.a = 0.42
		if nome in ["cuba", "registro"]: s.albedo_color = Color(0.86, 0.95, 1.0)
		if nome.begins_with("polvilho"): s.albedo_color = Color(1.0, 0.86, 0.72)
		_mats[nome] = s
	return _mats[nome]
static func criar(nome: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = nome
	m.mesh = malha(nome)
	m.material_override = material(nome)
	return m
## plastico com cor, sujeira, espuma e agua
static func lavavel(nome: String, meio: Vector2, centro := Vector2.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = nome
	m.mesh = malha(nome)
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/lancheira.gdshader")
	for x: String in ["cor", "normal", "orm"]: s.set_shader_parameter("t_" + x, load("res://arte/%s_%s.webp" % [nome, x]))
	if ResourceLoader.exists("res://arte/%s_tinta.webp" % nome): s.set_shader_parameter("t_tinta", load("res://arte/%s_tinta.webp" % nome))
	else: s.set_shader_parameter("t_tinta", ImageTexture.create_from_image(Image.create_empty(4, 4, false, Image.FORMAT_RGB8)))
	s.set_shader_parameter("meio", meio)
	s.set_shader_parameter("centro", centro)
	m.material_override = s
	return m
static func placa(tex: Texture2D, tam: Vector2, alfa := true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = tam
	m.mesh = q
	var s := StandardMaterial3D.new()
	s.albedo_texture = tex
	s.roughness = 0.55
	s.cull_mode = BaseMaterial3D.CULL_DISABLED
	if alfa:
		s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		s.alpha_scissor_threshold = 0.5
		s.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
	m.material_override = s
	return m
static func caixa(tam: Vector3, cor: Color, rug := 0.7) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	m.mesh = b
	var s := StandardMaterial3D.new()
	s.albedo_color = cor
	s.roughness = rug
	m.material_override = s
	return m
static func limites(n: Node3D) -> AABB:
	var r := AABB()
	var tem := false
	var l: Array = n.find_children("*", "MeshInstance3D", true, false)
	if n is MeshInstance3D: l.append(n)
	for m: MeshInstance3D in l:
		if not m.is_visible_in_tree() or m.mesh == null: continue
		var t := Transform3D.IDENTITY
		var p: Node3D = m
		while p != n: t = p.transform * t; p = p.get_parent()
		var a := t * m.mesh.get_aabb()
		r = r.merge(a) if tem else a
		tem = true
	return r
