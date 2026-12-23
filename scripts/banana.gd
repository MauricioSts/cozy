class_name Banana extends Node3D
## Banana de verdade: tres tiras de casca que enrolam conforme a mao puxa, e polpa que pode ser cortada em 9 pontos.
const L := 5.4
const ARCO := 1.25
const R := 0.42
const FIM := 0.889
var ini := 0
var fim := 9
var tiras := [0.0, 0.0, 0.0]
var casca := Node3D.new()
var _t: Array[MeshInstance3D] = []
var _polpa := MeshInstance3D.new()
var com_casca := true
func _init(a := 0, b := 9, c := true) -> void:
	ini = a; fim = b; com_casca = c
	add_child(_polpa)
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/polpa.gdshader")
	_polpa.material_override = s
	refaz()
	if c:
		add_child(casca)
		var k := ShaderMaterial.new()
		k.shader = load("res://shaders/casca.gdshader")
		for i in 3:
			var m := MeshInstance3D.new()
			m.material_override = k
			casca.add_child(m)
			_t.append(m)
			puxa(i, 0.0)
static func raio(s: float) -> float:
	var a := clampf(s / 0.13, 0.0, 1.0)
	var b := clampf((1.0 - s) / 0.09, 0.0, 1.0)
	return R * (0.16 + 0.84 * sqrt(1.0 - pow(1.0 - a, 2.2))) * (0.20 + 0.80 * sqrt(1.0 - pow(1.0 - b, 2.0)))
static func eixo(s: float) -> Array: ## centro, tangente, lado (plano do balcao)
	var t := (s - 0.5) * ARCO
	var q := L / ARCO
	return [Vector3(sin(t) * q, 0.0, (1.0 - cos(t)) * -q), Vector3(cos(t), 0.0, -sin(t)), Vector3(sin(t), 0.0, cos(t))]
static func ponto(s: float, f: float, r: float) -> Vector3:
	var e := eixo(s)
	var k := r * (1.0 + 0.035 * cos(5.0 * f))
	return (e[0] as Vector3) + (e[2] as Vector3) * cos(f) * k + Vector3.UP * (sin(f) * k + R)
func refaz() -> void:
	var a := float(ini) / 9.0
	var b := float(fim) / 9.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := maxi(5, (fim - ini) * 6)
	const M := 30
	for i in n + 1:
		var s := lerpf(a, b, float(i) / n)
		s = clampf(s, 0.004, 0.996)
		var ponta := s >= FIM - 0.001 and fim == 9
		for j in M + 1:
			var f := TAU * j / M
			st.set_uv(Vector2(s, float(j) / M))
			st.set_uv2(Vector2.ZERO)
			st.set_color(Color(0, 1.0 if ponta else 0.0, 0))
			st.set_smooth_group(0)
			st.add_vertex(ponto(s, f, raio(s) * (1.0 if ponta else 0.90)))
	for i in n:
		for j in M:
			var p := i * (M + 1) + j
			for q: int in [p, p + 1, p + M + 1, p + 1, p + M + 2, p + M + 1]: st.add_index(q)
	var base := (n + 1) * (M + 1)
	for l in 2:
		var s := clampf(a if l == 0 else b, 0.004, 0.996)
		var e := eixo(s)
		var r := raio(s) * 0.90
		st.set_smooth_group(1 + l)
		st.set_color(Color(1, 0, 0))
		st.set_uv(Vector2(s, 0)); st.set_uv2(Vector2.ZERO)
		st.add_vertex((e[0] as Vector3) + Vector3.UP * R)
		for j in M + 1:
			var f := TAU * j / M
			st.set_uv(Vector2(s, 0)); st.set_uv2(Vector2(cos(f), sin(f)))
			st.add_vertex(ponto(s, f, r))
		for j in M:
			var c := base + l * (M + 2)
			if l == 0: for q: int in [c, c + j + 2, c + j + 1]: st.add_index(q)
			else: for q: int in [c, c + j + 1, c + j + 2]: st.add_index(q)
	st.generate_normals()
	var m := st.commit()
	_polpa.mesh = m
	# recentra: o meio do pedaco fica na origem, alinhado ao eixo x
	var s2 := (a + b) * 0.5
	var ang := (s2 - 0.5) * ARCO
	_polpa.transform = Transform3D(Basis(Vector3.UP, -ang), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -(eixo(s2)[0] as Vector3))
	if fim - ini == 1: # rodela deitada
		_polpa.transform = Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(R, L / 18.0, 0)) * _polpa.transform
	else:
		var fl := pow(float(fim - ini) * 0.6, 2.0) / (8.0 * L / ARCO)
		_polpa.position.z += fl * 0.5
	casca.transform = _polpa.transform
func puxa(i: int, p: float) -> void:
	tiras[i] = p
	var fc := [PI * 0.5, PI * 7.0 / 6.0, PI * 11.0 / 6.0][i] as float
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 34
	const K := 8
	var ro := 0.55 + 0.5 * p
	for a in N + 1:
		var s := lerpf(0.004, FIM + 0.004, float(a) / N)
		for j in K + 1:
			var f := fc + (float(j) / K - 0.5) * TAU / 3.0
			var v: Vector3
			if s >= p: v = ponto(s, f, raio(s))
			else:
				var fr := ponto(p, f, raio(p))
				var e := eixo(p)
				var nn := ((e[2] as Vector3) * cos(fc) + Vector3.UP * sin(fc)).normalized()
				var d := (p - s) * L
				var am := minf(d / ro, PI * 0.93)
				var resto := maxf(0.0, d - am * ro)
				v = fr - (e[1] as Vector3) * (ro * sin(am) + resto * cos(am)) + nn * (ro * (1.0 - cos(am)) + resto * sin(am))
				var larg := raio(s) / maxf(raio(p), 0.05)
				var cen := ponto(p, fc, raio(p))
				v += (fr - cen) * (larg - 1.0)
				v.y = maxf(v.y, 0.035 + 0.02 * i)
			st.set_uv(Vector2(s, f / TAU))
			st.add_vertex(v)
	for a in N:
		for j in K:
			var q := a * (K + 1) + j
			for x: int in [q, q + 1, q + K + 1, q + 1, q + K + 2, q + K + 1]: st.add_index(x)
	st.generate_normals()
	_t[i].mesh = st.commit()
func na_casca(i: int) -> Vector3: ## ponto da frente da casca, no mundo
	var fc := [PI * 0.5, PI * 7.0 / 6.0, PI * 11.0 / 6.0][i] as float
	return casca.global_transform * ponto(maxf(tiras[i], 0.02), fc, 0.42)
func marca(k: int) -> Vector3: ## marca de corte k (0..9), no mundo
	return _polpa.global_transform * ponto(float(k) / 9.0, PI * 0.5, 0.42)
func direcao(k: int) -> Vector3: return (_polpa.global_transform.basis * (eixo(float(k) / 9.0)[1] as Vector3)).normalized()
