class_name Mexerica extends Node3D
## Mexerica de verdade: casca em cinco petalas presas no fundo, que enrolam para fora conforme a mao puxa, e oito gomos
## grudados pelas costas: fecham numa bola, deitam numa tira e se separam entre um e outro.
const PASSO := 0.6 ## largura de um gomo: uma celula da lancheira
const N := 8
const R := PASSO * N / TAU ## raio da bola sem casca
const ALT := 0.70 ## da quina ate as costas do gomo
const RC := 0.815 ## raio da casca, por fora
const LC := PI * RC ## do fundo ao topo, por cima dela
const PET := 5
const GIRO := 0.586 ## assim o vao entre duas petalas fica voltado para onde a bola pula
var ini := 0
var fim := N
var petalas := [0.0, 0.0, 0.0, 0.0, 0.0]
var casca: Node3D ## so existe na que ainda nao foi descascada
var _g: Array[MeshInstance3D] = []
var _dentro := Node3D.new()
var _p: Array[MeshInstance3D] = []
var _cabo: MeshInstance3D
var volta := 0.0 ## 1 = fechada numa bola, 0 = tira
var pe := 0.0 ## 1 = de pe, 0 = deitada
var _sobe := 0.0 ## dentro da casca ela fica um pouco mais alta
func _init(a := 0, b := N, c := true) -> void:
	ini = a; fim = b
	add_child(_dentro)
	for i in range(ini, fim):
		var x := Pecas.criar("gomo")
		_dentro.add_child(x); _g.append(x)
	if c:
		casca = Node3D.new()
		casca.set_meta("sem_corpo", true)
		add_child(casca)
		var k := Liquido.mat("casca_mexerica")
		for i in PET:
			var x := MeshInstance3D.new()
			x.material_override = k; x.set_meta("sem_corpo", true)
			casca.add_child(x); _p.append(x)
		_cabo = MeshInstance3D.new()
		_cabo.mesh = _estrelinha()
		_cabo.material_override = Pecas.fosco(Color(0.20, 0.30, 0.10), 0.8); _cabo.set_meta("sem_corpo", true)
		casca.add_child(_cabo)
		for i in PET: puxa(i, 0.0)
		_sobe = 0.09
		dispoe(1.0, 1.0)
	else: dispoe(0.0, 0.0)
static var _estr: Mesh
static func _estrelinha() -> Mesh: ## o calice verde, de cinco pontas, com o toco do cabinho
	if _estr: return _estr
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const L := 40
	var perfil: Array = [[0.0, 0.085], [0.32, 0.080], [0.40, 0.030], [0.80, 0.014], [1.0, -0.012], [0.0, -0.03]] # raio relativo, altura
	for a: Array in perfil:
		for i in L + 1:
			var t := TAU * i / L
			var ponta := 0.10 + 0.075 * pow(absf(cos(t * 2.5)), 1.6)
			var r: float = a[0] * (ponta if a[0] > 0.6 else 0.13)
			st.set_uv(Vector2(float(i) / L, a[0])); st.add_vertex(Vector3(cos(t) * r, a[1], sin(t) * r))
	for k in perfil.size() - 1:
		for i in L:
			var q := k * (L + 1) + i
			for z: int in [q, q + 1, q + L + 1, q + 1, q + L + 2, q + L + 1]: st.add_index(z)
	st.generate_normals()
	_estr = st.commit()
	return _estr
# ---------------------------------------------------------------- gomos
## enrola a tira ate fechar a volta, e a poe de pe ou deitada. O ponto mais baixo encosta na mesa
func dispoe(v: float, e: float) -> void:
	volta = v; pe = e
	var k := v / R
	var gira := Basis(Vector3.RIGHT, -PI / 2 * e)
	var chao := 1e9
	var l: Array[Transform3D] = []
	for i in _g.size():
		var c := i - (_g.size() - 1) / 2.0
		var a := c * PASSO * k
		var o := Vector3(c * PASSO, 0, 0) if k < 0.001 else Vector3(sin(a) / k, -(1.0 - cos(a)) / k, 0)
		if _vao >= 0: o.x += (0.5 if i + ini >= _vao else -0.5) * _abre
		o += Vector3(0, R * v, 0) # o centro da bola fica na origem
		var t := Transform3D(gira, Vector3.ZERO) * Transform3D(Basis(Vector3.BACK, -a), o)
		for q: Vector3 in [Vector3(0, 0, 0.30), Vector3(0, 0, -0.30), Vector3(0, -ALT, 0.30), Vector3(0, -ALT, -0.30), Vector3(0, -ALT * 0.5, 0.56), Vector3(0, -ALT * 0.5, -0.56)]: chao = minf(chao, (t * q).y)
		l.append(t)
	for i in _g.size(): _g[i].transform = l[i].translated(Vector3(0, _sobe - chao, 0))
	if v < 0.01: set_meta("barra", "bola")
	elif has_meta("barra"): remove_meta("barra")
var _vao := -1
var _abre := 0.0
func destaca(k: int, q := 0.12) -> void: ## o vao k se abre um pouco: e ali que vai separar
	if k == _vao: return
	if k >= 0: _vao = k
	var w := create_tween()
	w.tween_method(func(x: float) -> void: _abre = x; dispoe(volta, pe), _abre, q if k >= 0 else 0.0, 0.08)
	if k < 0: w.tween_callback(func() -> void: _vao = -1)
func vao_de(p: Vector3) -> int: ## o vao mais perto deste ponto do mundo
	return clampi(roundi(to_local(p).x / PASSO + (ini + fim) / 2.0), ini + 1, fim - 1)
func marca(k: int) -> Vector3: return global_transform * Vector3((k - (ini + fim) / 2.0) * PASSO, ALT, 0) ## entre o gomo k - 1 e o k, no mundo
func direcao(_k: int) -> Vector3: return global_basis.x.normalized()
func formas() -> Array:
	if volta < 0.01: return [[Jogo._cx((fim - ini) * PASSO - 0.06, ALT - 0.02, 1.04), Transform3D(Basis.IDENTITY, Vector3(0, ALT * 0.5, 0))]]
	var c := CylinderShape3D.new()
	c.radius = RC if casca else R; c.height = 1.28 if casca else 1.12
	return [[c, Transform3D(Basis.IDENTITY, Vector3(0, c.height * 0.5, 0))]]
# ---------------------------------------------------------------- casca
static func rumo(i: int) -> float: return GIRO + TAU * i / PET
func na_petala(i: int) -> Vector3: ## onde a unha pega: a ponta, no alto
	var a := rumo(i)
	return global_transform * Vector3(cos(a) * 0.30, 1.20, sin(a) * 0.30)
func puxa(i: int, p: float) -> void:
	petalas[i] = p
	_p[i].mesh = _petala(i, p, petalas_max())
	if i == 0: _cabo.transform = _topo
func petalas_max() -> float: return petalas.max()
const S := 22
const U := 8
var _topo := Transform3D.IDENTITY
## p = 0 colada na fruta, 1 = aberta no balcao, com a ponta enrolada
func _petala(i: int, p: float, _m: float) -> Mesh:
	var a := rumo(i)
	var er := Vector3(cos(a), 0, sin(a))
	var et := Vector3(-sin(a), 0, cos(a))
	var h := PI / PET
	var sa := lerpf(LC, -0.35, p)
	var ac := lerpf(0.80, 0.94, p) # a fruta e achatada
	var c := Vector2.ZERO
	var ant := 0.0
	var v := PackedVector3Array()
	var f := PackedVector3Array()
	for x in S + 1:
		var s := LC * x / S
		var w := 0.0
		var psi := 0.0
		for q in 3: # integra em passos curtos: a curva fecha no topo
			var t := lerpf(ant, s, (q + 0.5) / 3.0)
			w = smoothstep(0.0, 0.55, t - sa)
			psi = lerpf(t / RC, 0.05 + 3.0 * smoothstep(0.7, LC * 1.15, t), w)
			c += Vector2(cos(psi), sin(psi)) * (s - ant) / 3.0
		ant = s
		w = smoothstep(0.0, 0.55, s - sa)
		var ro := RC * sin(s / RC)
		var n := (er * -sin(psi) + Vector3.UP * cos(psi)).normalized()
		if x == S and i == 0: _topo = Transform3D(Basis(et, -n, et.cross(-n)), er * c.x + Vector3.UP * c.y * ac)
		var den := 1.0 + w * (0.05 * sin(s * 7.0 + i * 2.1) + 0.03 * sin(s * 17.0 + i)) # a borda rasga torta
		var esp := 0.060 * smoothstep(-0.10, 0.25, minf(s, LC - s))
		var fora: Array[Vector3] = []
		var dentro: Array[Vector3] = []
		for k in U + 1:
			var u := 2.0 * k / U - 1.0
			var lat := ro * sin(h * u) * den
			var fundo := ro * (1.0 - cos(h * u))
			var colada := er * (c.x - fundo) + et * lat
			var livre := er * (c.x - sin(psi) * fundo * 0.7) + et * lat + Vector3.UP * cos(psi) * fundo * 0.7
			var o := colada.lerp(livre, w) + Vector3.UP * c.y * ac
			fora.append(o)
			dentro.append(o + n * esp * (1.0 - 0.45 * pow(absf(u), 4.0)))
		dentro.reverse()
		v.append_array(PackedVector3Array(fora + dentro + [fora[0]]))
	const L := (U + 1) * 2 + 1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in S + 1:
		for k in L:
			var d := 1.0 if k > U and k < L - 1 else 0.0
			var u := float(k if k <= U else L - 2 - k) / U if k < L - 1 else 0.0
			st.set_color(Color(d, 0, 0)); st.set_uv(Vector2(float(x) / S, (i + u) / PET))
			st.add_vertex(v[x * L + k])
	for x in S:
		for k in L - 1:
			var q := x * L + k
			for z: int in [q, q + L, q + 1, q + 1, q + L, q + L + 1]: st.add_index(z)
	st.generate_normals()
	return st.commit()
func fora_da_casca() -> void: ## a bola saiu: assenta por conta propria
	_sobe = 0.0
	dispoe(1.0, 1.0)
func encolhe(k: float) -> void: ## na composteira as petalas se fecham um pouco
	for i in PET: puxa(i, lerpf(1.0, 0.62, k))
