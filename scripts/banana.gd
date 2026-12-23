class_name Banana extends Node3D
## Banana de verdade: tres tiras de casca presas no cabinho, que enrolam conforme a mao puxa, e polpa que pode ser cortada em 9 pontos.
const L := 5.4
const ARCO := 1.25
const R := 0.42
const FIM := 1.0 ## a casca sai inteira, ate o cabinho: nao sobra nada na fruta
var ini := 0
var fim := 9
var tiras := [0.0, 0.0, 0.0]
var casca: Node3D ## so existe na banana com casca
var _t: Array[MeshInstance3D] = []
var _polpa := MeshInstance3D.new()
var _cabo: MeshInstance3D
var com_casca := true
func _init(a := 0, b := 9, c := true) -> void:
	ini = a; fim = b; com_casca = c
	add_child(_polpa)
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/polpa.gdshader")
	_polpa.material_override = s
	if c: casca = Node3D.new(); add_child(casca)
	refaz()
	if c:
		var k := ShaderMaterial.new()
		k.shader = load("res://shaders/casca.gdshader")
		for i in 3:
			var m := MeshInstance3D.new()
			m.material_override = k
			casca.add_child(m)
			_t.append(m)
			puxa(i, 0.0)
		_cabo = MeshInstance3D.new()
		_cabo.mesh = _faz_cabo(); _cabo.material_override = k
		var e := eixo(0.985)
		_cabo.transform = Transform3D(Basis(e[1], Vector3.UP, e[2]), (e[0] as Vector3) + Vector3.UP * R)
		casca.add_child(_cabo)
## cabinho: nasce largo na fruta, afina, entorta um pouco para cima e termina no corte escuro. Vai embora com a casca.
static func _faz_cabo() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const A := 12
	const B := 14
	for i in A + 1:
		var x := float(i) / A
		var r := lerpf(0.125, 0.082, smoothstep(0.0, 0.45, x)) + 0.026 * smoothstep(0.82, 0.97, x) - 0.022 * smoothstep(0.97, 1.0, x)
		for k in B + 1:
			var f := TAU * k / B
			var q := r * (1.0 + 0.09 * cos(f * 5.0))
			st.set_uv(Vector2(1.0 + 0.12 * x, float(k) / B))
			st.add_vertex(Vector3(x * 0.66, 0.16 * x * x + sin(f) * q, cos(f) * q))
	for i in A:
		for k in B:
			var p := i * (B + 1) + k
			for q: int in [p, p + 1, p + B + 1, p + 1, p + B + 2, p + B + 1]: st.add_index(q)
	var c := (A + 1) * (B + 1)
	st.set_uv(Vector2(1.121, 0.5)); st.add_vertex(Vector3(0.665, 0.16, 0))
	for k in B: for q: int in [c, A * (B + 1) + k, A * (B + 1) + k + 1]: st.add_index(q)
	st.generate_normals()
	return st.commit()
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
		for j in M + 1:
			var f := TAU * j / M
			st.set_uv(Vector2(s, float(j) / M))
			st.set_uv2(Vector2.ZERO)
			st.set_color(Color(0, 0, 0))
			st.set_smooth_group(0)
			st.add_vertex(ponto(s, f, raio(s) * 0.90))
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
	if is_instance_valid(casca): casca.transform = _polpa.transform
const N := 34
const K := 8
func puxa(i: int, p: float) -> void:
	tiras[i] = p
	_monta(i, _forma(i, p))
func _forma(i: int, p: float) -> PackedVector3Array: ## a tira descolada ate p, enrolando para tras
	var fc := [PI * 0.5, PI * 7.0 / 6.0, PI * 11.0 / 6.0][i] as float
	var r := PackedVector3Array()
	var ro := 0.55 + 0.5 * p
	for a in N + 1:
		var s := lerpf(0.004, 0.996, float(a) / N)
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
				v.y = maxf(v.y, 0.035 + 0.02 * i + 1.0 * smoothstep(2.75, 3.25, v.x)) # a borda da lancheira esta ali: a tira passa por cima
			r.append(v)
	return r
func _aberta(i: int) -> PackedVector3Array: ## murcha dentro da tigela: abre no fundo, sobe a parede e a ponta cai para dentro
	var an := TAU * i / 3.0 + 0.4
	var dir := Vector3(cos(an), 0, sin(an))
	var lado := Vector3(-sin(an), 0, cos(an))
	var meio: Array[Vector3] = []
	var nor: Array[Vector3] = []
	var p := Vector2(0.10, 0.10 + 0.05 * i)
	var ant := 0.0
	for a in N + 1:
		var d := float(a) / N * (FIM * L)
		var h := 1.22 * smoothstep(1.0, 2.1, d) + 1.9 * smoothstep(3.0, 4.6, d) + 0.10 * sin(d * 2.3 + i)
		p += Vector2(cos(h), sin(h)) * (d - ant); ant = d
		meio.append(dir * p.x + Vector3.UP * p.y); nor.append(dir * -sin(h) + Vector3.UP * cos(h))
	var r := PackedVector3Array()
	for a in N + 1:
		var s := lerpf(0.004, 0.996, float(a) / N)
		var q := N - a # s cresce para o talo, que fica no meio
		for j in K + 1:
			var x := (float(j) / K - 0.5) * 2.0
			r.append(meio[q] - lado * x * raio(s) * 0.86 + nor[q] * x * x * 0.16)
	return r
var _solta: Array = []
var _cabo0 := Transform3D.IDENTITY
## 0 = como saiu da fruta, 1 = murcha na tigela
func murcha(k: float) -> void:
	if _solta.is_empty():
		for i in 3: _solta.append([_forma(i, FIM), _aberta(i)])
		_cabo0 = _cabo.transform
	_cabo.transform = _cabo0.interpolate_with(Transform3D(Basis(Vector3.BACK, 1.25), Vector3(0.0, 0.10, 0.0)), k)
	for i in 3:
		var v := PackedVector3Array(_solta[i][0])
		for q in v.size(): v[q] = v[q].lerp(_solta[i][1][q], k)
		_monta(i, v)
func _monta(i: int, v: PackedVector3Array) -> void:
	var fc := [PI * 0.5, PI * 7.0 / 6.0, PI * 11.0 / 6.0][i] as float
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for a in N + 1:
		for j in K + 1:
			st.set_uv(Vector2(lerpf(0.004, 0.996, float(a) / N), (fc + (float(j) / K - 0.5) * TAU / 3.0) / TAU))
			st.add_vertex(v[a * (K + 1) + j])
	for a in N:
		for j in K:
			var q := a * (K + 1) + j
			for x: int in [q, q + 1, q + K + 1, q + 1, q + K + 2, q + K + 1]: st.add_index(x)
	st.generate_normals()
	_t[i].mesh = st.commit()
func formas() -> Array: ## capsulas ao longo da curva, para a fisica
	var r: Array = []
	if fim - ini <= 2: # rodela
		var y := CylinderShape3D.new()
		y.radius = R * 0.9; y.height = (fim - ini) * L / 9.0
		r.append([y, Transform3D(Basis(Vector3.BACK, PI / 2) if fim - ini == 2 else Basis.IDENTITY, Vector3(0, R if fim - ini == 2 else L / 18.0, 0))])
		return r
	var k := maxi(2, (fim - ini + 1) / 2)
	for i in k:
		var a := lerpf(float(ini), float(fim), float(i) / k) / 9.0
		var b := lerpf(float(ini), float(fim), float(i + 1) / k) / 9.0
		var pa: Vector3 = eixo(a)[0]
		var pb: Vector3 = eixo(b)[0]
		var s := CapsuleShape3D.new()
		s.radius = R * 0.90; s.height = maxf(pa.distance_to(pb), s.radius * 2.0 + 0.01)
		var d := (pb - pa).normalized()
		r.append([s, _polpa.transform * Transform3D(Basis(Quaternion(Vector3.UP, d)), (pa + pb) * 0.5 + Vector3.UP * R)])
	return r
func na_casca(i: int) -> Vector3: ## ponto da frente da casca, no mundo
	var fc := [PI * 0.5, PI * 7.0 / 6.0, PI * 11.0 / 6.0][i] as float
	return casca.global_transform * ponto(maxf(tiras[i], 0.02), fc, 0.42)
func marca(k: int) -> Vector3: ## marca de corte k (0..9), no mundo
	return _polpa.global_transform * ponto(float(k) / 9.0, PI * 0.5, 0.42)
func direcao(k: int) -> Vector3: return (_polpa.global_transform.basis * (eixo(float(k) / 9.0)[1] as Vector3)).normalized()
