class_name Liquido extends RefCounted
## Pecas de liquido prontas: fio, superficie, agua da garrafa, respingos e pocas.
static var _tubo: ArrayMesh
static var _topo: ArrayMesh
static func mat(nome: String, p := {}) -> ShaderMaterial:
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/%s.gdshader" % nome)
	for k: String in p: s.set_shader_parameter(k, p[k])
	return s
## tubo unitario; a curva e feita no shader
static func tubo() -> ArrayMesh:
	if _tubo: return _tubo
	const A := 48
	const L := 14
	var v := PackedVector3Array()
	var i := PackedInt32Array()
	for a in A + 1:
		for k in L + 1: v.append(Vector3(cos(TAU * k / L), float(a) / A, sin(TAU * k / L)))
	for a in A:
		for k in L:
			var q := a * (L + 1) + k
			i.append_array([q, q + L + 1, q + 1, q + 1, q + L + 1, q + L + 2])
	var m := []
	m.resize(Mesh.ARRAY_MAX)
	m[Mesh.ARRAY_VERTEX] = v; m[Mesh.ARRAY_NORMAL] = v; m[Mesh.ARRAY_INDEX] = i
	_tubo = ArrayMesh.new()
	_tubo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m)
	return _tubo
static var _grade: ArrayMesh
static func grade() -> ArrayMesh: ## folha de 0 a 1, para o lencol de agua
	if _grade: return _grade
	const A := 18
	const B := 22
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var i := PackedInt32Array()
	for a in A + 1:
		for b in B + 1: v.append(Vector3(float(a) / A, float(b) / B, 0)); n.append(Vector3.BACK)
	for a in A:
		for b in B:
			var q := a * (B + 1) + b
			i.append_array([q, q + B + 1, q + 1, q + 1, q + B + 1, q + B + 2])
	var m := []
	m.resize(Mesh.ARRAY_MAX)
	m[Mesh.ARRAY_VERTEX] = v; m[Mesh.ARRAY_NORMAL] = n; m[Mesh.ARRAY_INDEX] = i
	_grade = ArrayMesh.new()
	_grade.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m)
	return _grade
## disco com aneis, para ondular
static func disco() -> ArrayMesh:
	if _topo: return _topo
	const A := 26
	const L := 56
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var i := PackedInt32Array()
	for a in A + 1:
		for k in L + 1:
			var r := float(a) / A
			v.append(Vector3(cos(TAU * k / L) * r, 0, sin(TAU * k / L) * r)); n.append(Vector3.UP)
	for a in A:
		for k in L:
			var q := a * (L + 1) + k
			i.append_array([q, q + L + 1, q + 1, q + 1, q + L + 1, q + L + 2])
	var m := []
	m.resize(Mesh.ARRAY_MAX)
	m[Mesh.ARRAY_VERTEX] = v; m[Mesh.ARRAY_NORMAL] = n; m[Mesh.ARRAY_INDEX] = i
	_topo = ArrayMesh.new()
	_topo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m)
	return _topo
static func curvo(material: ShaderMaterial) -> MeshInstance3D: ## a malha real sai do lugar: a caixa de corte acompanha
	var o := MeshInstance3D.new()
	o.mesh = tubo(); o.material_override = material
	o.set_meta("sem_corpo", true)
	o.custom_aabb = AABB(Vector3(-60, -10, -20), Vector3(120, 40, 40))
	return o
static func leva_curva(o: MeshInstance3D, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var s := o.material_override as ShaderMaterial
	s.set_shader_parameter("p0", a); s.set_shader_parameter("p1", b); s.set_shader_parameter("p2", c); s.set_shader_parameter("p3", d)
	var x := AABB(a, Vector3.ZERO).expand(b).expand(c).expand(d).grow(0.3)
	o.set_meta("aabb", x); o.custom_aabb = x
static func fio(cor: Color, raio: float, grosso: float) -> MeshInstance3D:
	var o := curvo(mat("fio", {"cor": cor, "raio": raio, "grosso": grosso}))
	if grosso < 0.5: o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return o
static func superficie(cor: Color, grosso: float) -> MeshInstance3D:
	var o := MeshInstance3D.new()
	o.mesh = disco(); o.material_override = mat("superficie", {"cor": cor, "grosso": grosso})
	return o
static func respingos(cor: Color, qtd := 18, forca := 7.0, tam := 0.05) -> GPUParticles3D:
	var g := GPUParticles3D.new()
	var p := ParticleProcessMaterial.new()
	p.direction = Vector3.UP; p.spread = 62.0
	p.initial_velocity_min = forca * 0.45; p.initial_velocity_max = forca
	p.gravity = Vector3(0, -42, 0)
	p.scale_min = 0.35; p.scale_max = 1.0
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; p.emission_sphere_radius = 0.10
	g.process_material = p
	g.amount = qtd; g.lifetime = 0.42; g.explosiveness = 0.05; g.randomness = 1.0
	var e := SphereMesh.new()
	e.radius = tam; e.height = tam * 2.0; e.radial_segments = 10; e.rings = 5
	var s := StandardMaterial3D.new()
	s.albedo_color = cor; s.roughness = 0.05; s.metallic_specular = 0.8
	if cor.a < 1.0: s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	e.material = s
	g.draw_pass_1 = e
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.visibility_aabb = AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8))
	g.emitting = false
	return g
static func poca(raio: float) -> MeshInstance3D:
	var o := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(raio, raio) * 2.0
	o.mesh = q; o.material_override = mat("poca")
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return o
