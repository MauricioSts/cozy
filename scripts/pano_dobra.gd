class_name PanoDobra extends MeshInstance3D
## Guardanapo que dobra por linhas. Cada dobra: [ponto, normal, quanto]
var tam := 4.6
var dobras: Array = []
func _init() -> void:
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/tecido.gdshader")
	s.set_shader_parameter("cor", Color(0.985, 0.95, 0.88))
	s.set_shader_parameter("cor2", Color(0.90, 0.46, 0.40))
	s.set_shader_parameter("padrao", 1)
	s.set_shader_parameter("trama", 70.0)
	material_override = s
	refaz()
func refaz() -> void:
	const N := 36
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in N + 1:
		for j in N + 1:
			var p := Vector3((float(i) / N - 0.5) * tam, 0.03, (float(j) / N - 0.5) * tam)
			p.y += 0.02 * sin(p.x * 2.1 + p.z) * sin(p.z * 1.7)
			for k in dobras.size():
				var d: Array = dobras[k]
				var o: Vector3 = d[0]
				var n: Vector3 = d[1]
				var x := (p - o).dot(n)
				if x > 0.0 and d[2] > 0.0:
					var a: float = d[2] * PI
					var y := p.y
					var b := p - n * x
					var g := 0.05 * (k + 1)
					var e := clampf(x / 0.12, 0.0, 1.0)
					p = Vector3(b.x, 0, b.z) + n * (x * cos(a) - y * sin(a)) + Vector3.UP * (x * sin(a) + lerpf(y, g + 0.05 - y, (1.0 - cos(a)) * 0.5 * e))
			st.set_uv(Vector2(float(i) / N, float(j) / N))
			st.set_color(Color.WHITE)
			st.add_vertex(p)
	for i in N:
		for j in N:
			var q := i * (N + 1) + j
			for x: int in [q, q + N + 1, q + 1, q + 1, q + N + 1, q + N + 2]: st.add_index(x)
	st.generate_normals()
	mesh = st.commit()
