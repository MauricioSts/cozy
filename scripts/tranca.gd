class_name Tranca extends Node3D
## A tranca de queijo. Na tabua sao tres tiras mornas presas num nozinho: a mao leva a da beirada por cima da do meio, uma vez de cada lado.
## Fazendo, a malha e fixa e a forma nasce no sombreador. Pronta, a mesma conta e feita aqui, uma vez: a sombra, o fantasma do encaixe e o corte usam malha de verdade.
const NOS := 10
const CEL := 0.6 ## comprimento de um no: uma casa da lancheira
const MEIA := NOS * CEL * 0.5
const LADO := 1.14
const ALT := 0.95
const MAO := 1.3 ## a mao pega a tira a esta distancia do cruzamento, em nos
var ini := 0
var fim := NOS
var pronta := true
var feita := 0.0 ## quantos nos ja estao trancados; a parte quebrada e o cruzamento em curso
var morno := 0.0: set = _morno ## 1 = acabou de sair da agua quente: mole, brilhante
var _atras := 0.0 ## as pontas soltas chegam um pouco depois da mao
var _m := MeshInstance3D.new()
var _mat: ShaderMaterial
func _init(de := 0, ate := NOS, pronta_ := true) -> void:
	ini = de; fim = ate; pronta = pronta_
	_mat = Liquido.mat("tranca")
	_m.material_override = _mat
	add_child(_m)
	set_process(false)
	if pronta: _vira_pronta(); return
	_m.mesh = _crua()
	_m.custom_aabb = AABB(Vector3(-MEIA, 0, -2.2), Vector3(MEIA * 2.0, 1.35, 4.4))
	set_meta("aabb", AABB(Vector3(-MEIA, 0, -2.1), Vector3(MEIA * 2.0, 0.5, 4.2)))
	set_meta("sem_contato", true) # a pegada de tres tiras que se mexem nao e um retangulo
	_mat.set_shader_parameter("fazendo", 1.0)
	_pedaco(de, ate) # a pronta ja fica assada: no fim, a troca nao engasga
	refaz()
func _vira_pronta() -> void: ## vinda do gesto, troca as manchas pela sombra de uma peca so; quem a segura no mundo passa a ve-la do tamanho certo
	pronta = true
	feita = NOS
	_mat.set_shader_parameter("fazendo", 0.0)
	_m.mesh = _pedaco(ini, fim); _m.custom_aabb = AABB()
	_m.position.x = MEIA - (ini + fim) * CEL * 0.5
	set_meta("aabb", AABB(Vector3(-(fim - ini) * CEL * 0.5, 0, -LADO * 0.5), Vector3((fim - ini) * CEL, ALT, LADO)))
	remove_meta("sem_contato"); set_meta("barra", true)
	for s in _som: s.queue_free()
	_som.clear()
	if _j and _j.fis.c.has(self): _j.fis.c[self].lim = get_meta("aabb")
func _morno(x: float) -> void: morno = x; _mat.set_shader_parameter("morno", x)
# ---------------------------------------------------------------- na mao
func refaz() -> void: ## depois de mudar feita. No ultimo no, quando as pontas param, ela vira a tranca pronta sozinha: a forma e a mesma
	if pronta: return
	feita = clampf(feita, 0.0, NOS)
	_atras = clampf(_atras, feita - 0.6, feita + 0.6) if is_inside_tree() and absf(feita - _atras) < 1.5 else feita
	_mat.set_shader_parameter("feita", feita); _mat.set_shader_parameter("atras", _atras)
	_assombra()
	set_process(true)
func _process(dt: float) -> void:
	if absf(feita - _atras) > 0.002:
		_atras = lerpf(_atras, feita, 1.0 - exp(-dt * 7.0))
		_mat.set_shader_parameter("atras", _atras)
		_assombra()
		return
	_atras = feita
	_mat.set_shader_parameter("atras", _atras)
	set_process(false)
	if feita >= NOS: _vira_pronta()
var _som: Array[Node3D] = [] ## manchas da sombra de contato: uma para o que ja esta trancado, tres para cada tira solta
var _j: Jogo
func _ready() -> void:
	var p := get_parent()
	while p and not p is Jogo: p = p.get_parent()
	_j = p as Jogo
	if pronta or _j == null or _j.contato == null: return
	for i in 10:
		var s := Node3D.new()
		s.set_meta("barra", true); s.set_meta("aabb", AABB(Vector3(-0.2, 0, -0.2), Vector3(0.4, 0.3, 0.4))) # com a margem da pegada (0,8), meia mancha mede 1
		add_child(s); _som.append(s); _j.contato.soltos.append(s)
	_assombra()
func _assombra() -> void:
	if _som.is_empty(): return
	var de := clampf(_frente(feita), 0.6, NOS)
	var bo := lerpf(0.2, 0.8, minf(de / 6.0, 1.0)) # curta, a mancha tem a beirada curta: senao sairia da tabua
	_som[0].transform = Transform3D(Basis.from_scale(Vector3(de * CEL * 0.5 + bo, 1.0, LADO * 0.5 + bo)), Vector3(-MEIA + de * CEL * 0.5, 0, 0))
	for k in 3:
		var a := _tira(k, de, feita, _atras)
		for i in 3:
			var b := _tira(k, lerpf(de, NOS, (i + 1) / 3.0), feita, _atras)
			var v := Vector3(b[0] - a[0], 0, b[2] - a[2])
			var s := _som[1 + k * 3 + i]
			s.visible = v.length() > 0.15
			if s.visible: s.transform = Transform3D(Basis(v * 0.5 + v.normalized() * 0.28, Vector3.UP, v.normalized().cross(Vector3.UP) * 0.52), Vector3((a[0] + b[0]) * 0.5, maxf(0.0, (a[1] - a[4] + b[1] - b[4]) * 0.5), (a[2] + b[2]) * 0.5))
			a = b
func vez() -> int: return -1 if mini(int(feita + 0.0001), NOS - 1) % 2 == 0 else 1 ## qual tira cruza agora: -1 a de tras, 1 a da frente
func _solta(lado: float) -> Vector3: ## a tira solta daquele lado (0 = a do meio), em descanso, no ponto em que a mao pega
	var n := minf(feita + MAO, NOS - 0.4)
	var d0 := maxf(n - maxf(_frente(feita), 0.55), 0.0) * CEL
	var d := sqrt(d0 * d0 + 0.09) - 0.3
	return Vector3(-MEIA + CEL * n - 0.32 * lado * lado * (1.0 - exp(-d / 2.5)), 0.45, lado * (0.27 + 1.62 * (1.0 - exp(-d / 1.9))))
func pega_em(lado: int) -> Vector3: return global_transform * _solta(lado) ## onde a mao pega a tira daquele lado
func aberta() -> float: return _solta(1.0).z ## a que distancia do meio a ponta solta esta: perto do fim elas ficam curtas
func leva_a() -> Vector3: return global_transform * (_solta(0.0) + Vector3(0, 0.12, 0)) ## o meio, por cima da outra: ali o cruzamento se completa
# ---------------------------------------------------------------- a forma. O mesmo calculo esta em tranca.gdshader: mexeu aqui, mexa la
static func _aperta(n: float) -> float:
	if n < 1.0: return n * n * (2.0 - n)
	if n > 9.0: var m := 10.0 - n; return 10.0 - m * m * (2.0 - m)
	return n
static func _frente(f: float) -> float: return f + 0.9 * smoothstep(8.6, 10.0, f)
static func _tira(k: int, n: float, f: float, atras: float) -> PackedFloat32Array: ## a tira k no no n: x, y, z do meio, meia largura, meia altura, e 0 onde a ponta fecha
	var fi := 10.0 - 0.10 * absf(k - 1.0) - (0.12 if k == 2 else 0.0)
	var de := 0.05 * (k * 2 % 3)
	var ra := maxf(n - 9.0, 0.0)
	n = maxf(n - (10.0 - fi) * ra * ra, de)
	var fr := _frente(f)
	var t := n - fr
	var w := _aperta(n)
	var alvo := lerpf(fr, _frente(atras), smoothstep(0.8, 5.0, t))
	var q := w - alvo
	var e := w if q <= -0.5 else alvo if q >= 0.5 else alvo - (0.5 - q) * (0.5 - q) * 0.5
	var a := (e + 5.0 - 2.0 * k) * 1.0471976
	var s := sin(a)
	var slot := clampf(s / 0.8660254, -1.0, 1.0)
	var z := 0.300 * (s + 0.06 * sin(3.0 * a)) / 0.94 + 0.008 * sin(n * 2.9 + k * 2.7)
	var topo := 0.655 - 0.250 * sin(2.0 * a) + 0.012 * sin(n * 2.3 + k * 1.9)
	var fundo := 0.40 * pow(cos(a - 2.6529), 4.0)
	var lar := 0.243 + 0.024 * cos(2.0 * a - 4.36) + 0.010 * sin(n * 1.7 + k * 4.1)
	var no := 1.0 - smoothstep(0.35, 0.95, n)
	var b := exp(-pow((n - 0.42) / 0.15, 2.0))
	z = lerpf(z, slot * (0.185 - 0.060 * b), no); topo = lerpf(topo, 0.56 - 0.07 * b, no); fundo = lerpf(fundo, 0.02 + 0.03 * b, no); lar = lerpf(lar, 0.165 - 0.020 * b, no)
	var so := n - maxf(fr, 0.55)
	var d0 := maxf(so, 0.0) * 0.6
	var dv := sqrt(d0 * d0 + 0.09)
	var d := dv - 0.3
	var ab := exp(-d / 1.9)
	var p := clampf(fposmod(a / PI, 1.0) * 3.0 - 2.0, 0.0, 1.0)
	var sobe := smoothstep(0.0, 0.3, p) * (1.0 - smoothstep(0.7, 1.0, p)) * (0.50 + 0.22 * exp(-pow((t - 1.3) / 1.5, 2.0)))
	var pt := smoothstep(9.35, 10.0, n)
	var sol := maxf(smoothstep(-0.1, 1.3, so), pt)
	z += slot * (1.62 * (1.0 - ab) + 0.045 * pt) + 0.05 * sin(n * 1.3 + k * 2.0) * minf(d, 1.0)
	topo = lerpf(topo, sobe + 0.45, sol); fundo = lerpf(fundo, sobe, sol); lar = lerpf(lar, (0.232 + 0.012 * sin(n * 1.9 + k * 3.3)) * sqrt(1.0 + pow(0.853 * slot * ab * d0 / dv, 2.0)), sol)
	var af := 1.0 - 0.30 * smoothstep(8.9, 9.9, n)
	var u := 1.0 - minf((n - de) / 0.16, 1.0)
	var v := clampf((n - fi + 0.24) / 0.24, 0.0, 1.0)
	var red := sqrt(maxf(0.0, 1.0 - u * u)) * pow(maxf(0.0, 1.0 - v * v * v), 0.4)
	return PackedFloat32Array([-MEIA + CEL * n - 0.32 * slot * slot * (1.0 - exp(-d / 2.5)), fundo + (topo - fundo) * af * 0.5, z, lar * af * red, (topo - fundo) * af * 0.5 * red, red])
static func _junta(a: float, b: float, k: float) -> float:
	var x := clampf(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
	return lerpf(b, a, x) - k * x * (1.0 - x)
static func _tres(n: float, f := 10.0, atras := 10.0) -> Array: ## o corte das tres tiras no no n, e as paredes onde uma encosta na outra
	var t := [_tira(0, n, f, atras), _tira(1, n, f, atras), _tira(2, n, f, atras)]
	var pl := [[], [], []]
	for k in 3:
		var r := Vector2(t[k][3], t[k][4])
		for i: int in [1, 2]:
			var o: PackedFloat32Array = t[(k + i) % 3]
			var u := Vector2(o[2] - t[k][2], o[1] - t[k][1])
			var l := maxf(u.length(), 1e-4)
			u /= l
			var si := (u * r).length()
			var sj := (u * Vector2(o[3], o[4])).length()
			pl[k].append([u, maxf(0.5 * (l + si - sj) - 0.004, 0.02), exp(-maxf(l - si - sj, 0.0) / 0.12)])
	return [t, pl, n]
static func _pele(c: Array, k: int, volta: float) -> Vector4: ## o ponto da pele da tira k; w = sombra entre elas
	var t: PackedFloat32Array = c[0][k]
	var g := volta * TAU - PI * 0.5
	var v := Vector2(cos(g) * t[3], sin(g) * t[4]) * (0.97 + 0.022 * sin(g * 3.0 + c[2] * 1.3 + k * 2.0) + 0.014 * sin(g * 5.0 - c[2] * 0.9 + k))
	var ro := 1.0
	var som := 1.0
	for x: Array in c[1][k]:
		var du: float = (x[0] as Vector2).dot(v)
		var m: float = x[1]
		if du > 1e-4: ro = _junta(ro, m / du, 0.10)
		som *= 1.0 - 0.8 * exp(-maxf(m - du * minf(ro, m / maxf(du, 1e-4)), 0.0) / 0.07) * float(x[2])
	v *= ro
	som *= 1.0 - 0.45 * exp(-maxf(t[1] + v.y, 0.0) / 0.08) * (0.5 - 0.5 * sin(g))
	return Vector4(t[0] - 0.096 * smoothstep(9.3, 10.0, c[2]) * (1.0 + t[5] * (0.6 * sin(g * 2.0 + k * 2.1) + 0.4 * sin(g * 5.0 + k * 4.0))), maxf(t[1] + v.y, 0.0), t[2] + v.x, som)
# ---------------------------------------------------------------- malhas
class Feixe: ## uma malha em construcao
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var u2 := PackedVector2Array()
	var cor := PackedColorArray()
	var ix := PackedInt32Array()
	func ponto(p: Vector3, nn: Vector3, u: Vector2, w: Vector2, c: Color) -> void: v.append(p); n.append(nn); uv.append(u); u2.append(w); cor.append(c)
	func tece(q: int, aneis: int, l: int, vira := false) -> void: ## costura aneis de l + 1 pontos, a partir do ponto q
		for i in aneis:
			for s in l:
				var a := q + i * (l + 1) + s
				if vira: ix.append_array([a, a + l + 1, a + 1, a + 1, a + l + 1, a + l + 2])
				else: ix.append_array([a, a + 1, a + l + 1, a + 1, a + l + 2, a + l + 1])
	func fatia(o: Feixe, de: int, ate: int) -> void: v.append_array(o.v.slice(de, ate)); n.append_array(o.n.slice(de, ate)); uv.append_array(o.uv.slice(de, ate)); u2.append_array(o.u2.slice(de, ate)); cor.append_array(o.cor.slice(de, ate))
	func alisa(q: int, aneis: int, l: int, roda: bool) -> void: ## normais de um tubo de aneis fechados. roda = o tubo tambem fecha sobre si
		for i in aneis + 1:
			for s in l + 1:
				var a := q + i * (l + 1) + s
				var dn := v[a + l + 1 if i < aneis else q + l + 1 + s if roda else a] - v[a - l - 1 if i > 0 else q + (aneis - 1) * (l + 1) + s if roda else a]
				var x := dn.cross(v[a + 1 if s < l else a - l + 1] - v[a - 1 if s > 0 else a + l - 1])
				n[a] = x.normalized() if x.length() > 1e-9 else Vector3.LEFT if i < aneis / 2 else Vector3.RIGHT
	func malha() -> ArrayMesh:
		var m := []
		m.resize(Mesh.ARRAY_MAX)
		m[Mesh.ARRAY_VERTEX] = v; m[Mesh.ARRAY_NORMAL] = n; m[Mesh.ARRAY_TEX_UV] = uv; m[Mesh.ARRAY_TEX_UV2] = u2; m[Mesh.ARRAY_COLOR] = cor; m[Mesh.ARRAY_INDEX] = ix
		var r := ArrayMesh.new()
		r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m)
		return r
const SG := 20 ## pontos em volta de cada tira
const RN := 12 ## aneis por no
const VK := (NOS * RN + 1) * (SG + 1) ## pontos de uma tira inteira
const FS := 5 ## lados de um fiapo
const FIOS := [[2, 0.75, 1.75, 0.44, 0.37, 0.020, 0.055, 0], [1, 1.70, 2.60, 0.44, 0.50, 0.018, 0.050, 1], [0, 2.60, 3.55, 0.40, 0.46, 0.020, 0.045, 0], [2, 3.75, 4.50, 0.50, 0.43, 0.016, 0.050, 0], [1, 4.55, 5.65, 0.37, 0.44, 0.020, 0.060, 1], [2, 6.55, 7.60, 0.45, 0.38, 0.020, 0.055, 0], [1, 7.65, 8.45, 0.44, 0.50, 0.016, 0.050, 0]] ## fiapos que se soltaram da pele: tira, de que no a que no, de que lado a que lado, grossura, quanto a ponta se levanta, 1 = a ponta livre e a de tras
static var _in: Feixe
static var _fi: Feixe
static var _cr: ArrayMesh
static var _feitos := {}
static func _onde(i: int) -> float: ## no em que fica o anel i: mais juntos nas pontas, que sao redondas
	var x := float(i) / RN
	if x < 1.0: return (pow(x, 1.6) + x) * 0.5
	if x > NOS - 1: return NOS - pow(NOS - x, 1.6)
	return x
static func _aneis_do_fio(f: Array) -> PackedFloat32Array: ## em oitavos de no: passa por todo no inteiro, onde a faca pode cortar
	var r := PackedFloat32Array([f[1]])
	for i in range(ceili(f[1] * 8.0 + 0.2), floori(f[2] * 8.0 - 0.2) + 1): r.append(i / 8.0)
	r.append(f[2])
	return r
static func _assa() -> void: ## a tranca inteira, uma vez so: os pedacos sao fatias dela
	_in = Feixe.new()
	var cs: Array = []
	for i in NOS * RN + 1: cs.append(_tres(_onde(i)))
	for k in 3:
		for i in NOS * RN + 1:
			for s in SG + 1:
				var p := _pele(cs[i], k, float(s) / SG)
				_in.ponto(Vector3(p.x, p.y, p.z), Vector3.UP, Vector2(_onde(i) * CEL * 1.15, float(s) / SG), Vector2.ZERO, Color(0, p.w, k / 3.0, 1))
		_in.alisa(k * VK, NOS * RN, SG, false)
	_fi = Feixe.new()
	for f: Array in FIOS:
		for n: float in _aneis_do_fio(f):
			var x: float = (n - f[1]) / (f[2] - f[1])
			var volta := lerpf(f[3], f[4], x)
			var c := _tres(n)
			var p := _xyz(_pele(c, f[0], volta))
			var dv := _xyz(_pele(c, f[0], volta + 0.025)) - _xyz(_pele(c, f[0], volta - 0.025))
			var nn := (_xyz(_pele(_tres(n + 0.05), f[0], volta)) - _xyz(_pele(_tres(n - 0.05), f[0], volta))).cross(dv).normalized()
			for s in FS + 1:
				var q := _fio(f, x, s)
				var g := TAU * s / FS
				var o := p + nn * q.y + dv.normalized() * q.x
				if absf(n - roundf(n)) < 1e-3: o.x = p.x
				_fi.ponto(o, nn * sin(g) + dv.normalized() * cos(g), Vector2(n * CEL * 1.15, float(s) / FS), Vector2.ZERO, Color(0, 1, f[0] / 3.0, 1))
static func _xyz(p: Vector4) -> Vector3: return Vector3(p.x, p.y, p.z)
static func _fio(f: Array, x: float, s: int) -> Vector2: ## nasce rente a pele, afina e se levanta na ponta livre
	x = 1.0 - x if f[7] else x
	var r: float = f[5] * (1.0 - 0.72 * x)
	return Vector2(cos(TAU * s / FS) * r * 1.4, maxf(lerpf(-r * 0.6, r * 0.6, smoothstep(0.0, 0.3, x)) + f[6] * x * x + sin(TAU * s / FS) * r, 0.0005))
static func _laco(m: Feixe) -> void: ## o nozinho: um fio de queijo que da a volta nas tres
	const A := 28
	const B := 10
	var q := m.v.size()
	for i in A + 1:
		var a := TAU * i / A
		var lg := 0.125 + 0.022 * sin(a * 2.0 + 0.6)
		var gr := 0.074 + 0.012 * sin(a * 3.0 + 2.0)
		for s in B + 1:
			var b := TAU * s / B
			var fo := Vector3(0, sin(a), cos(a))
			var p := Vector3(-MEIA + 0.255 + 0.030 * sin(a + 0.9) - sin(b) * lg, 0.285 + 0.272 * sin(a), 0.330 * cos(a)) + fo * cos(b) * gr
			p.y = maxf(p.y, 0.004)
			m.ponto(p, Vector3.UP, Vector2(a * 0.32, float(s) / B), Vector2.ZERO, Color(0, lerpf(0.25, 1.0, smoothstep(-0.7, 0.4, cos(b))) * (1.0 - 0.45 * exp(-p.y / 0.08)), 1.0, 0))
	m.alisa(q, A, B, true)
	m.tece(q, A, B)
static func _crua() -> ArrayMesh:
	if _cr: return _cr
	var m := Feixe.new()
	for k in 3:
		for i in NOS * RN + 1:
			for s in SG + 1: m.ponto(Vector3(_onde(i), float(s) / SG, k), Vector3.UP, Vector2(_onde(i) * CEL * 1.15, float(s) / SG), Vector2.ZERO, Color(0, 1, k / 3.0, 1))
		m.tece(k * VK, NOS * RN, SG)
	for f: Array in FIOS:
		var q := m.v.size()
		var l := _aneis_do_fio(f)
		for n: float in l:
			var x: float = (n - f[1]) / (f[2] - f[1])
			for s in FS + 1: m.ponto(Vector3(n, lerpf(f[3], f[4], x), f[0]), Vector3.UP, Vector2(n * CEL * 1.15, float(s) / FS), _fio(f, x, s), Color(0, 1, f[0] / 3.0, 1))
		m.tece(q, l.size() - 1, FS)
	_laco(m)
	_cr = m.malha()
	return _cr
static func _pedaco(a: int, b: int) -> ArrayMesh:
	var chave := a * 100 + b
	if _feitos.has(chave): return _feitos[chave]
	if _in == null: _assa()
	var m := Feixe.new()
	var na := (b - a) * RN
	for k in 3:
		var q := k * VK + a * RN * (SG + 1)
		m.tece(m.v.size(), na, SG)
		m.fatia(_in, q, q + (na + 1) * (SG + 1))
	for l in 2: # a beirada do corte e um nada mais macia
		if (a if l == 0 else b) in [0, NOS]: continue
		for k in 3:
			for s in SG + 1: m.v[k * (na + 1) * (SG + 1) + (0 if l == 0 else na * (SG + 1)) + s].x += 0.012 if l == 0 else -0.012
	var g := 0
	for f: Array in FIOS:
		var l := _aneis_do_fio(f)
		var de := -1
		var ate := -1
		for i in l.size():
			if l[i] >= a - 1e-3 and l[i] <= b + 1e-3: de = i if de < 0 else de; ate = i
		if ate > de: m.tece(m.v.size(), ate - de, FS); m.fatia(_fi, g + de * (FS + 1), g + (ate + 1) * (FS + 1))
		g += l.size() * (FS + 1)
	if a == 0: _laco(m)
	for l in 2:
		var em := a if l == 0 else b
		if em in [0, NOS]: continue
		var fora := -1.0 if l == 0 else 1.0
		var t: Array = _tres(em)[0]
		for k in 3:
			var c := Vector3(t[k][0], t[k][1], t[k][2])
			var q := m.v.size()
			for ro: float in [1.0, 0.955, 0.6, 0.0]:
				for s in SG + 1:
					var o := k * VK + em * RN * (SG + 1) + s
					var p := c + (_in.v[o] - c) * ro
					var raio := Vector3(0, p.y - c.y, p.z - c.z)
					p.x = c.x - fora * (0.012 if ro == 1.0 else 0.002)
					m.ponto(p, (Vector3(fora, 0, 0) + (raio.normalized() * 0.8 if ro == 1.0 else Vector3.ZERO)).normalized(), Vector2.ZERO, Vector2(raio.z, raio.y) / 0.25, Color(1, lerpf(_in.cor[o].g, 1.0, 1.0 - ro * 0.8), k / 3.0, ro))
			m.tece(q, 3, SG, l == 0)
	_feitos[chave] = m.malha()
	return _feitos[chave]
# ---------------------------------------------------------------- pronta
func marca(k: int) -> Vector3: return global_transform * Vector3((k - (ini + fim) / 2.0) * CEL, ALT - 0.16, 0) ## em cima do corte entre o no k-1 e o k, no mundo
func direcao(_k: int) -> Vector3: return global_basis.x.normalized()
func formas() -> Array:
	if pronta: return [[Jogo._cx((fim - ini) * CEL - 0.05, ALT - 0.07, LADO - 0.06), Transform3D(Basis.IDENTITY, Vector3(0, (ALT - 0.07) * 0.5, 0))]]
	var c := ConvexPolygonShape3D.new() # o leque aberto
	var v := PackedVector3Array()
	for p: Vector2 in [Vector2(-MEIA, 0.35), Vector2(-1.2, 1.25), Vector2(MEIA - 0.3, 1.95)]:
		for z: float in [-p.y, p.y]: v.append_array([Vector3(p.x, 0, z), Vector3(p.x, 0.42, z)])
	c.points = v
	return [[c, Transform3D.IDENTITY]]
## o que sobra de tarde: tres fiapos que ela puxou e nao comeu, secos no fundo da lata. O maior se abriu em dois
static func fiapos() -> Node3D:
	const A := 24
	const B := 7
	var m := Feixe.new()
	var onde := PackedVector2Array()
	for l: Array in [[Vector2(-0.66, -0.14), -0.25, 1.28, 0.75, 0.037], [null, 0.95, 0.46, -0.9, 0.022], [Vector2(0.64, 0.46), 3.05, 0.96, 0.5, 0.032], [Vector2(-0.64, 0.18), 0.55, 0.44, 1.2, 0.025]]: # de onde sai (null = do meio do anterior), para que lado, comprimento, quanto se curva, grossura
		var q := m.v.size()
		var c: Vector2 = l[0] if l[0] else onde[int(A * 0.62)]
		onde.clear()
		for i in A + 1:
			var x := float(i) / A
			var gi: float = l[1] + l[3] * x + 0.42 * sin(x * 6.5 + l[1] * 5.0) * smoothstep(0.0, 0.3, x)
			c += Vector2.from_angle(gi) * l[2] / A
			onde.append(c)
			var r: float = l[4] * pow(maxf(sin(PI * lerpf(0.05, 0.99, x)), 0.0), 0.3) * (1.0 + 0.14 * sin(x * 13.0 + l[1] * 3.0)) * (0.0 if i in [0, A] else 1.0)
			var la := Vector2.from_angle(gi + PI * 0.5)
			for s in B + 1:
				var g := TAU * s / B - PI * 0.5
				m.ponto(Vector3(c.x + la.x * cos(g) * r * 1.15, maxf(0.003, r * 0.8 + 0.09 * x * x * x * l[2] + sin(g) * r * 0.85), c.y + la.y * cos(g) * r * 1.15), Vector3.UP, Vector2(x * l[2] * 1.15, float(s) / B * 0.3), Vector2.ZERO, Color(0, 0.45 + 0.55 * smoothstep(-0.9, 0.4, sin(g)), 1.0 / 3.0, 1))
		m.alisa(q, A, B, false)
		m.tece(q, A, B)
	var o := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = m.malha()
	mi.material_override = Liquido.mat("tranca", {"velha": 1.0})
	o.add_child(mi)
	o.set_meta("aabb", mi.mesh.get_aabb())
	return o
