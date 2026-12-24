class_name Milho extends Node3D
## Milho cozido. A espiga deitada na tabua perde os graos conforme a faca corre por cima; eles caem num monte, a mao os
## leva aos punhados e eles enchem o copinho. Os graos sao sempre os mesmos do comeco ao fim: nenhum some nem aparece.
const FILAS := 16 ## fileiras em volta do sabugo; a faca leva um quarto por vez
const COLS := 22
const N := FILAS * COLS
const COMP := 3.9
const R := 0.60 ## do meio da espiga ate o meio do grao
const COPO := Vector2(0.72, 0.43) ## metade do vao do copinho
var copo: MeshInstance3D
var sabugo: Node3D ## gira na tabua; so existe enquanto a espiga nao foi debulhada
var graos: MultiMeshInstance3D
var no_copo := 0
var _lugar: Array[Transform3D] = [] ## onde cada grao esta, no espaco deste no
var _voo: Array = [] ## [grao, de, para, tempo, dura, alto, giro]
var _solto := PackedByteArray() ## 0 = na espiga, 1 = caiu
var _monte: Array[int] = [] ## os que estao no monte, do fundo para cima
var _vaga_monte: Array[Vector3] = []
var _vaga_copo: Array[Vector3] = []
var _mao: Array[int] = [] ## os que a mao leva
var _onde_monte := Vector3.ZERO
var _giro := 0.0
var _rng := RandomNumberGenerator.new()
static var _mat: StandardMaterial3D
## cheio = ja no copinho. Senao: onde ficam a espiga e o monte, em relacao ao copinho
func _init(cheio := true, espiga := Vector3.ZERO, monte := Vector3.ZERO) -> void:
	_rng.seed = 11
	copo = Pecas.criar("copinho")
	add_child(copo)
	graos = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = Pecas.malha("grao_milho")
	mm.instance_count = N
	graos.multimesh = mm
	graos.material_override = _material()
	graos.set_meta("sem_corpo", true)
	graos.custom_aabb = AABB(Vector3(-6, -1, -6), Vector3(12, 5, 12))
	add_child(graos)
	_solto.resize(N)
	_vagas_do_copo()
	for i in N:
		_lugar.append(Transform3D.IDENTITY)
		var c := _rng.randf()
		mm.set_instance_color(i, Color(1.0, lerpf(0.90, 1.0, c), lerpf(0.72, 1.0, c * c)))
	if cheio:
		no_copo = N
		for i in N: _solto[i] = 1; _poe(i, Transform3D(_tomba(), _vaga_copo[i]))
		return
	_onde_monte = monte
	_vagas_do_monte()
	sabugo = Node3D.new()
	sabugo.name = "sabugo"
	sabugo.position = espiga
	sabugo.set_meta("sem_corpo", true)
	sabugo.add_child(Pecas.criar("sabugo"))
	add_child(sabugo)
	gira(0.0)
static func _material() -> Material:
	var m := Pecas.material("grao_milho")
	if m is StandardMaterial3D and _mat == null:
		_mat = (m as StandardMaterial3D).duplicate()
		_mat.vertex_color_use_as_albedo = true
	return _mat if _mat else m
func _tomba() -> Basis: return Basis.from_euler(Vector3(_rng.randf() * TAU, _rng.randf() * TAU, _rng.randf() * TAU))
func _poe(i: int, t: Transform3D) -> void:
	_lugar[i] = t
	graos.multimesh.set_instance_transform(i, t)
func _vagas_do_copo() -> void: ## em camadas, da boca do copinho para baixo sobra o que passar da conta
	var y := 0.13
	while _vaga_copo.size() < N:
		var alto := clampf((y - 0.62) / 0.22, 0.0, 1.0) # acima da borda o monte se fecha
		var e := COPO * (1.0 - 0.55 * alto)
		var l: Array[Vector3] = []
		var x := -e.x
		while x <= e.x + 0.01:
			var z := -e.y
			while z <= e.y + 0.01:
				l.append(Vector3(x + _rng.randf_range(-0.03, 0.03), y + _rng.randf_range(-0.02, 0.02), z + _rng.randf_range(-0.03, 0.03)))
				z += 0.152
			x += 0.160
		for k in range(l.size() - 1, 0, -1):
			var q := _rng.randi_range(0, k)
			var t := l[k]; l[k] = l[q]; l[q] = t
		_vaga_copo.append_array(l)
		y += 0.102
	_vaga_copo.resize(N)
func _vagas_do_monte() -> void:
	var y := 0.07
	while _vaga_monte.size() < N:
		var k := sqrt(maxf(0.10, 1.0 - y / 0.72))
		var a := 1.80 * k
		var b := 0.70 * k
		var l: Array[Vector3] = []
		var x := -a
		while x <= a:
			var z := -b
			while z <= b:
				if (x / a) * (x / a) + (z / b) * (z / b) <= 1.0: l.append(_onde_monte + Vector3(x + _rng.randf_range(-0.04, 0.04), y + _rng.randf_range(-0.02, 0.02), z + _rng.randf_range(-0.04, 0.04)))
				z += 0.165
			x += 0.175
		for q in range(l.size() - 1, 0, -1):
			var w := _rng.randi_range(0, q)
			var t := l[q]; l[q] = l[w]; l[w] = t
		_vaga_monte.append_array(l)
		y += 0.115
	_vaga_monte.resize(N)
# ---------------------------------------------------------------- na espiga
## o grao i na espiga, com ela girada de a
func _na_espiga(i: int, a: float) -> Transform3D:
	var f := i / COLS
	var c := i % COLS
	var ang := TAU * (f + 0.5) / FILAS + a
	var u := (c + 0.5 + (0.25 if f % 2 else -0.25)) / COLS * 2.0 - 1.0
	var fino := 1.0 - 0.34 * pow(absf(u), 5.0) - 0.10 * maxf(0.0, u) # afina nas pontas
	var fora := Vector3(0, cos(ang), sin(ang))
	var b := Basis(Vector3.RIGHT, ang).scaled_local(Vector3.ONE * lerpf(1.0, fino, 0.8))
	return Transform3D(b, sabugo.position + Vector3(u * COMP * 0.5, 0, 0) + fora * R * fino)
func gira(a: float) -> void: ## rola a espiga: os graos que ainda estao nela vao junto
	_giro = a
	(sabugo.get_child(0) as Node3D).rotation.x = a
	for i in N:
		if _solto[i] == 0: _poe(i, _na_espiga(i, a))
func quarto(k: int) -> float: return -TAU * (k * 4 + 2) / FILAS ## giro que poe o k-esimo quarto para cima
func x_da(c: int) -> float: return (float(c) / COLS - 0.5) * COMP
## a faca chegou a x0 no quarto k, indo para a direita ou voltando: solta os graos que ficaram para tras. Devolve quantos
func corta(k: int, x0: float, indo: bool) -> int:
	var n := 0
	for f in range(k * 4, k * 4 + 4):
		for x in COLS:
			var i := f * COLS + x
			if _solto[i] or (x_da(x) > x0 - 0.05 if indo else x_da(x + 1) < x0 + 0.05): continue
			_solto[i] = 1; n += 1
			_monte.append(i)
			_voa(i, _vaga_monte[mini(_monte.size() - 1, N - 1)], _rng.randf_range(0.30, 0.50), 0.35 + _rng.randf() * 0.5)
	return n
func _voa(i: int, para: Vector3, s: float, alto: float, espera := 0.0) -> void:
	_voo.append([i, _lugar[i], Transform3D(_tomba(), para), -espera, s, alto])
	set_process(true)
# ---------------------------------------------------------------- do monte para o copinho
func no_monte() -> int: return _monte.size()
func meio_do_monte() -> Vector3: return to_global(_onde_monte + Vector3(0, 0.30, 0))
func na_mao() -> int: return _mao.size()
func punhado(q: int) -> void: ## a mao leva os de cima
	for i in mini(q, _monte.size()): _mao.append(_monte.pop_back())
	_voo = _voo.filter(func(v: Array) -> bool: return not v[0] in _mao)
	set_process(true)
func leva_mao(p: Vector3, dt: float) -> void: ## p no mundo: cada grao segue no seu tempo, como um punhado de verdade
	var c := to_local(p)
	for k in _mao.size():
		var i := _mao[k]
		var h := (k * 0.754877) - floorf(k * 0.754877)
		var a := k * 2.39996
		var r := 0.62 * sqrt(float(k) / maxf(1.0, _mao.size()))
		var q := c + Vector3(cos(a) * r, (h - 0.5) * 0.55 * (1.2 - r), sin(a) * r * 0.8)
		var t := _lugar[i]
		t.origin = t.origin.lerp(q, 1.0 - exp(-dt * (9.0 + 12.0 * h)))
		_poe(i, t)
func solta_mao(no_copinho: bool) -> void:
	for k in _mao.size():
		var i := _mao[k]
		if no_copinho:
			_voa(i, _vaga_copo[no_copo], 0.22 + 0.10 * _rng.randf(), 0.16, 0.42 * k / maxf(1.0, _mao.size()))
			no_copo += 1
		else:
			_monte.append(i)
			_voa(i, _vaga_monte[_monte.size() - 1], 0.22 + 0.12 * _rng.randf(), 0.25)
	_mao.clear()
func voando() -> int: return _voo.size()
var caiu := 0 ## quantos pousaram desde a ultima vez que alguem perguntou: e o som deles
func _process(dt: float) -> void:
	if _voo.is_empty(): set_process(false); return
	var fica: Array = []
	for v: Array in _voo:
		v[3] += dt
		if v[3] < 0.0: fica.append(v); continue
		var x := minf(1.0, v[3] / v[4])
		var a: Transform3D = v[1]
		var b: Transform3D = v[2]
		var t := Transform3D(Basis(a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), x)), a.origin.lerp(b.origin, x))
		t.origin.y = lerpf(a.origin.y, b.origin.y, x * x) + v[5] * 4.0 * x * (1.0 - x) * 0.5
		_poe(v[0], t)
		if x < 1.0: fica.append(v)
		else: caiu += 1
	_voo = fica
func formas() -> Array: return [[Jogo._cx(1.66, 0.74, 1.06), Transform3D(Basis.IDENTITY, Vector3(0, 0.37, 0))]]
