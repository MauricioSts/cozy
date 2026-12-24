class_name Barco extends Node3D
## O bilhete da manha, dobrado em barco. O que a mao desenhou aparece no casco.
const TAM := 0.85
func _init(im: Image) -> void:
	var s := Liquido.mat("barco")
	if im == null: # sem bilhete guardado, papel liso
		im = Image.create_empty(8, 8, false, Image.FORMAT_RGB8)
		im.fill(Etapas.PAPEIS[0])
	s.set_shader_parameter("t", ImageTexture.create_from_image(im))
	s.set_shader_parameter("papel", im.get_pixel(3, 3))
	var o := MeshInstance3D.new()
	o.mesh = _malha(); o.material_override = s
	add_child(o)
	scale = Vector3.ONE * TAM
	set_meta("barra", true)
static var _m: Mesh
## casco de duas abas que se abrem no meio, e a vela no centro. Sentado na quilha
static func _malha() -> Mesh:
	if _m: return _m
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var g := 0
	for l: float in [1.0, -1.0]:
		var proa := Vector3(-0.95, 0.56, 0)
		var popa := Vector3(0.95, 0.56, 0)
		var qa := Vector3(-0.46, 0.0, 0.13 * l)
		var qb := Vector3(0.46, 0.0, 0.13 * l)
		_folha(st, [qa, qb, popa, proa], Vector3(0, -0.06, 0.40 * l), [Vector2(0.24, 0.80), Vector2(0.76, 0.80), Vector2(1.0, 0.38), Vector2(0.0, 0.38)], l, g) # casco por fora
		_folha(st, [Vector3(-0.60, 0.40, 0.030 * l), Vector3(0.60, 0.40, 0.030 * l), Vector3(0.05, 1.12, 0.026 * l), Vector3(-0.05, 1.12, 0.026 * l)], Vector3(0, 0, 0.03 * l), [Vector2(0.18, 0.40), Vector2(0.82, 0.40), Vector2(0.51, 0.0), Vector2(0.49, 0.0)], l, g + 1) # vela
		g += 2
	_folha(st, [Vector3(-0.46, 0.0, 0.13), Vector3(0.46, 0.0, 0.13), Vector3(0.46, 0.0, -0.13), Vector3(-0.46, 0.0, -0.13)], Vector3.ZERO, [Vector2(0.24, 0.9), Vector2(0.76, 0.9), Vector2(0.76, 1.0), Vector2(0.24, 1.0)], 1.0, g) # quilha
	for l: float in [1.0, -1.0]: # as pontas, da quilha ate a proa e a popa
		var q := Vector3(0.46 * l, 0.0, 0.13)
		var bico := Vector3(0.95 * l, 0.56, 0)
		_folha(st, [q, q * Vector3(1, 1, -1), bico, bico], Vector3.ZERO, [Vector2(0.76, 0.9), Vector2(0.76, 1.0), Vector2(0.98, 0.95), Vector2(0.98, 0.95)], l, g + 1)
		g += 1
	st.generate_normals()
	_m = st.commit()
	return _m
static func _folha(st: SurfaceTool, q: Array, barriga: Vector3, uv: Array, l: float, g: int) -> void:
	const A := 14
	const B := 6
	st.set_smooth_group(g)
	var p := func(i: int, k: int) -> Array:
		var x := float(i) / A
		var y := float(k) / B
		var o: Vector3 = (q[0] as Vector3).lerp(q[1], x).lerp((q[3] as Vector3).lerp(q[2], x), y)
		return [o + barriga * sin(PI * x) * y, (uv[0] as Vector2).lerp(uv[1], x).lerp((uv[3] as Vector2).lerp(uv[2], x), y), Vector2(x, y)]
	for i in A:
		for k in B:
			var c: Array = [p.call(i, k), p.call(i + 1, k), p.call(i + 1, k + 1), p.call(i, k + 1)]
			for z: int in ([0, 2, 1, 0, 3, 2] if l > 0.0 else [0, 1, 2, 0, 2, 3]):
				st.set_uv(c[z][1]); st.set_uv2(c[z][2]); st.add_vertex(c[z][0])
