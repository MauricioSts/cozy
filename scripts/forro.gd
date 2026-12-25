class_name Forro extends MeshInstance3D
## O papel que forra a forma da barrinha. Dentro dela sobe pelas paredes e dobra para fora na beirada; quando a barrinha sai, ele se abre no balcao.
const FUNDO := 0.60 ## metade da largura no fundo
const PAREDE := 0.46
const ABA := 0.27
const COMP := 5.86
var aberto := 0.0: set = _abre
var _am := ArrayMesh.new()
func _init() -> void:
	mesh = _am
	var s := StandardMaterial3D.new()
	s.vertex_color_use_as_albedo = true; s.roughness = 0.82; s.cull_mode = BaseMaterial3D.CULL_DISABLED
	s.albedo_color = Color(0.94, 0.84, 0.66) if Jogo.rico() else Color(0.97, 0.91, 0.78)
	s.backlight_enabled = true; s.backlight = Color(0.16, 0.12, 0.06)
	material_override = s
	set_meta("sem_corpo", true)
	aberto = 0.0
func _abre(k: float) -> void:
	aberto = k
	var l: Array = [] # corte de lado: [z, y, quanto o mel manchou]
	for lado: float in [-1.0, 1.0]:
		var p := Vector2(FUNDO, 0.012)
		var m: Array = [[p, 1.0]]
		var a := lerpf(1.52, 0.10 if lado > 0.0 else 0.62, k) # o lado de tras encosta na tabua e nao deita de todo
		for i in 5: p += Vector2(cos(a), sin(a)) * PAREDE / 5.0; m.append([p, 0.8 - 0.18 * i])
		var b := lerpf(-0.10, a - 0.06, k)
		for i in 3: p += Vector2(cos(b), sin(b)) * ABA / 3.0; m.append([p, 0.0])
		if lado < 0.0: m.reverse()
		for x: Array in m: l.append([x[0].x * lado, x[0].y, x[1]])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const A := 26
	for i in A + 1:
		var x := (float(i) / A - 0.5) * COMP
		for q: Array in l:
			var v := 0.5 + 0.5 * sin(x * 1.9 + q[0] * 2.0) * sin(x * 0.7 + 1.0)
			var y: float = q[1] + (0.020 * v * k if absf(q[0]) > FUNDO else 0.0)
			st.set_color(Color.WHITE.lerp(Color(0.86, 0.66, 0.40), clampf(float(q[2]) * k * (0.35 + 0.65 * v), 0.0, 1.0)))
			st.set_uv(Vector2(x, q[0])); st.add_vertex(Vector3(x, y, q[0]))
	_am.clear_surfaces()
	var novo := Pecas.tece(st, A, l.size() - 1) as ArrayMesh
	_am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, novo.surface_get_arrays(0))
