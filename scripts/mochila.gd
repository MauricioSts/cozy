class_name Mochila extends Node3D
## Mochila em pe vista de cima, com boca de ziper. ziper: -1 aberta ... 1 fechada
const MX := 4.6
const ALT := 4.6
var ziper := -1.0
var _corpo := MeshInstance3D.new()
var _dentes := MultiMeshInstance3D.new()
var puxador: MeshInstance3D
func _init() -> void:
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/tecido.gdshader")
	s.set_shader_parameter("cor", Color(0.94, 0.70, 0.27))
	s.set_shader_parameter("dentro", Color(0.62, 0.43, 0.22))
	s.set_shader_parameter("trama", 70.0)
	_corpo.material_override = s
	add_child(_corpo)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var b := BoxMesh.new()
	b.size = Vector3(0.075, 0.12, 0.2)
	mm.mesh = b
	mm.instance_count = 160
	_dentes.multimesh = mm
	var d := StandardMaterial3D.new()
	d.albedo_color = Color(0.93, 0.78, 0.42); d.metallic = 0.7; d.roughness = 0.35
	_dentes.material_override = d
	add_child(_dentes)
	puxador = Pecas.criar("puxador")
	add_child(puxador)
	# bolso da frente com estrela
	var bo := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(5.6, 2.7, 0.9)
	bo.mesh = _fofo(Vector3(5.6, 2.7, 1.3))
	var bs := s.duplicate() as ShaderMaterial
	bs.set_shader_parameter("cor", Color(0.86, 0.36, 0.28))
	bs.set_shader_parameter("trama", 42.0)
	bo.material_override = bs
	bo.position = Vector3(0, 1.55, 2.35)
	add_child(bo)
	var e := Pecas.placa(load("res://arte/ad_estrela.png"), Vector2(1.5, 1.5))
	e.position = Vector3(1.5, 2.62, 3.02); e.rotation.x = PI * 0.27
	add_child(e)
	var al := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.62; t.outer_radius = 0.92
	al.mesh = t; al.material_override = bs
	al.position = Vector3(0, ALT + 0.1, -2.1); al.rotation.x = PI * 0.4
	add_child(al)
	refaz()
static func _fofo(t: Vector3) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const A := 40
	const B := 20
	for i in B + 1:
		for j in A + 1:
			var u := PI * i / B - PI / 2
			var v := TAU * j / A
			var f := func(x: float, e: float) -> float: return signf(x) * pow(absf(x), e)
			st.set_uv(Vector2(float(j) / A, float(i) / B)); st.set_color(Color.WHITE)
			st.add_vertex(Vector3(f.call(cos(u), 0.45) * f.call(cos(v), 0.45) * t.x, f.call(sin(u), 0.6) * t.y, f.call(cos(u), 0.45) * f.call(sin(v), 0.45) * t.z) * 0.5)
	for i in B:
		for j in A:
			var q := i * (A + 1) + j
			for x: int in [q, q + 1, q + A + 1, q + 1, q + A + 2, q + A + 1]: st.add_index(x)
	st.generate_normals()
	return st.commit()
func abertura(x: float) -> float: ## meia largura da boca em x
	var c := sqrt(maxf(0.0, 1.0 - pow(x / MX, 2.0)))
	var s := lerpf(-MX - 1.8, MX, (ziper + 1.0) * 0.5)
	return 0.07 + 2.05 * c * smoothstep(0.0, 2.2, x - s)
func refaz() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const NX := 44
	const NY := 16
	var idx := 0
	for lado: float in [1.0, -1.0]:
		for i in NX + 1:
			var x := -MX + 2.0 * MX * i / NX
			var ab := abertura(x)
			var c := pow(maxf(0.0, 1.0 - pow(absf(x) / (MX + 0.02), 5.0)), 0.5)
			for j in NY + 1:
				var v := float(j) / NY
				var y := v * ALT
				var barriga := 2.25 * c * (0.88 + 0.12 * sin(v * PI))
				var z := lerpf(barriga, ab, smoothstep(0.55, 1.0, v))
				y += (0.12 * sin(x * 1.3) - 0.25 * pow(absf(x) / MX, 3.0)) * v
				var sh := 1.0 - 0.10 * sin(x * 2.2 + v * 4.0) * v
				st.set_color(Color(sh, sh, sh))
				st.set_uv(Vector2(float(i) / NX, v * 0.6))
				st.add_vertex(Vector3(x * (0.96 + 0.04 * v), y, z * lado))
		for i in NX:
			for j in NY:
				var q := idx + i * (NY + 1) + j
				var o := [q, q + 1, q + NY + 1, q + 1, q + NY + 2, q + NY + 1] if lado > 0.0 else [q, q + NY + 1, q + 1, q + 1, q + NY + 1, q + NY + 2]
				for a: int in o: st.add_index(a)
		idx += (NX + 1) * (NY + 1)
	st.generate_normals()
	_corpo.mesh = st.commit()
	for k in 160:
		var l := 1.0 if k % 2 == 0 else -1.0
		var x := lerpf(-MX * 0.97, MX * 0.97, float(k) / 159.0)
		var y := ALT + 0.12 * sin(x * 1.3) - 0.25 * pow(absf(x) / MX, 3.0)
		_dentes.multimesh.set_instance_transform(k, Transform3D(Basis.IDENTITY, Vector3(x, y, l * abertura(x))))
	var px := lerpf(-MX, MX, (ziper + 1.0) * 0.5) * 0.95
	puxador.position = Vector3(px, ALT + 0.03 + 0.12 * sin(px * 1.3) - 0.25 * pow(absf(px) / MX, 3.0), 0)
	puxador.rotation.y = PI * 0.5
	puxador.scale = Vector3.ONE * 1.25
