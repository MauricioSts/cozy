class_name Rolinho extends Node3D
## Panqueca que se enrola. Aberta, recebe a geleia e segue a mao ate virar rolo; pronta, a faca a divide em oito.
## O pedaco de uma fatia so nao para em pe: tomba, e mostra o caracol.
const N := 8
const PASSO := 0.6 ## largura de uma fatia: uma celula da lancheira
const MEIA := N * PASSO * 0.5
const ESP := 0.18 ## uma volta: massa e geleia
const MASSA := 0.135
const R0 := 0.09 ## o miolo: mais fechado que isto a massa partiria
const RM := 0.48 ## raio do meio da ultima volta
const FORA := RM + ESP * 0.5
const COMP := PI * (RM * RM - R0 * R0) / ESP ## da beira da frente a de tras, aberta
var ini := 0
var fim := N
var aberta := false
var enrolado := 0.0
var _m := MeshInstance3D.new()
var _im: Image ## espessura da geleia, vista de cima
var _tex: ImageTexture
var _d := PackedByteArray()
func _init(a := 0, b := N, abre := false, mordido := false) -> void:
	ini = a; fim = b; aberta = abre
	add_child(_m)
	if abre:
		_m.mesh = _folha()
		_d.resize(GX * GY)
		_im = Image.create_from_data(GX, GY, false, Image.FORMAT_R8, _d)
		_tex = ImageTexture.create_from_image(_im)
		_m.material_override = Liquido.mat("panqueca", {"geleia": _tex, "meio": Vector2(MEIA, COMP * 0.5), "esp": ESP, "r0": R0})
		enrola(0.0)
	else:
		_m.mesh = _rolo(a, b, mordido)
		_m.material_override = Liquido.mat("rolinho", {"esp": ESP, "rm": RM, "velha": 1.0 if mordido else 0.0})
		if b - a == 1: _m.transform = _deitada(1.0)
	set_meta("barra", true)
# ---------------------------------------------------------------- aberta
static func _largo(s: float) -> float: ## meia largura no ponto s do comprimento: os cantos sao redondos
	var c := clampf(minf(s, COMP - s) / 0.62, 0.0, 1.0)
	return MEIA - 0.62 * (1.0 - sqrt(1.0 - (1.0 - c) * (1.0 - c)))
static var _fo: Mesh
static func _folha() -> Mesh: ## duas faces que se encontram numa beirada redonda
	if _fo: return _fo
	const A := 96
	const B := 40
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for l in 2:
		st.set_smooth_group(0)
		for i in A + 1:
			var s := COMP * i / A
			var w := _largo(s)
			for k in B + 1:
				var x := w * sin(PI * (float(k) / B - 0.5)) # mais pontos perto da beirada
				var e := minf(minf(w - absf(x), s), COMP - s)
				var q := sqrt(1.0 - pow(1.0 - clampf(e / 0.11, 0.0, 1.0), 2.0))
				var y := MASSA * (0.36 + 0.64 * q) if l == 0 else MASSA * 0.36 * (1.0 - q)
				st.set_uv(Vector2(x / MEIA * 0.5 + 0.5, 1.0 - s / COMP)); st.set_color(Color(1.0 - l, smoothstep(0.03, 0.16, e), 0))
				st.add_vertex(Vector3(x, y, COMP * 0.5 - s))
	for l in 2:
		for i in A:
			for k in B:
				var q := l * (A + 1) * (B + 1) + i * (B + 1) + k
				for z: int in ([q, q + B + 1, q + 1, q + 1, q + B + 1, q + B + 2] if l == 0 else [q, q + 1, q + B + 1, q + 1, q + B + 2, q + B + 1]): st.add_index(z)
	st.generate_normals()
	_fo = st.commit()
	return _fo
static func raio(s: float) -> float: return sqrt(R0 * R0 + maxf(0.0, s) * ESP / PI) ## do rolo, quando s do comprimento ja virou
func enrola(r: float) -> void:
	enrolado = clampf(r, 0.0, COMP)
	(_m.material_override as ShaderMaterial).set_shader_parameter("enrolado", enrolado)
	var z := COMP * 0.5 - enrolado
	var c := AABB(Vector3(-MEIA, 0, -COMP * 0.5), Vector3(MEIA * 2.0, ESP, COMP))
	if enrolado > 0.01:
		var q := raio(enrolado) + ESP * 0.5
		c = AABB(Vector3(-MEIA, 0, minf(-COMP * 0.5, z - q)), Vector3(MEIA * 2.0, q * 2.0, 0)).expand(Vector3(0, 0, z + q))
	_m.custom_aabb = c; _m.set_meta("aabb", c)
func eixo() -> Vector3: return global_transform * Vector3(0, raio(enrolado) + ESP * 0.5, COMP * 0.5 - enrolado) ## o meio do rolo, no mundo
# ---- geleia
const GX := 128
const GY := 104
var _tem := 0 ## casas ja cobertas
var _todas := 0
func _uv(l: Vector3) -> Vector2: return Vector2(l.x / MEIA * 0.5 + 0.5, l.z / COMP + 0.5) * Vector2(GX, GY)
static func dentro(l: Vector3, folga := 0.0) -> bool: ## este ponto esta sobre a panqueca?
	var s := COMP * 0.5 - l.z
	return s > -folga and s < COMP + folga and absf(l.x) < _largo(clampf(s, 0.0, COMP)) + folga
## a colher passa: espalha uma faixa e deixa uma crista de cada lado, como de verdade
func passa(l: Vector3, r: float, k: float) -> void:
	var c := _uv(l)
	var rx := r / MEIA * 0.5 * GX
	for y in range(maxi(0, int(c.y - rx)), mini(GY, int(c.y + rx) + 2)):
		for x in range(maxi(0, int(c.x - rx)), mini(GX, int(c.x + rx) + 2)):
			var q := ((x - c.x) * (x - c.x) + (y - c.y) * (y - c.y)) / (rx * rx)
			if q >= 1.0: continue
			var i := y * GX + x
			var o := _d[i]
			var quer := 150.0 + 90.0 * q # raso no meio, crista na beirada
			var v := int(lerpf(o, quer, k * minf(1.0, (1.0 - q) * 2.5)) + 0.5)
			_d[i] = v
			if o < 70 and v >= 70 and _conta(x, y): _tem += 1
func _conta(x: int, y: int) -> bool: return dentro(Vector3((float(x) / GX - 0.5) * 2.0 * MEIA, 0, (float(y) / GY - 0.5) * COMP), -0.14)
func manda() -> void:
	_im.set_data(GX, GY, false, Image.FORMAT_R8, _d)
	_tex.update(_im)
func coberta() -> float:
	if _todas == 0:
		for y in GY:
			for x in GX:
				if _conta(x, y): _todas += 1
	return float(_tem) / _todas
func falta(perto_de: Vector3) -> Vector3: ## onde ainda nao ha geleia: o vazio mais perto da colher, em coordenadas da panqueca
	var melhor := Vector3.ZERO
	var md := INF
	for y in range(3, GY, 6):
		for x in range(3, GX, 6):
			if _d[y * GX + x] >= 70 or not _conta(x, y): continue
			var l := Vector3((float(x) / GX - 0.5) * 2.0 * MEIA, 0, (float(y) / GY - 0.5) * COMP)
			var q := Vector2(l.x - perto_de.x, l.z - perto_de.z).length()
			if q < md: md = q; melhor = l
	return melhor
func completa(k: float) -> void: ## o restinho se espalha sozinho
	for y in GY:
		for x in GX:
			var i := y * GX + x
			if _d[i] < 150: _d[i] = int(lerpf(_d[i], 165.0, k))
	manda()
# ---------------------------------------------------------------- pronta
static func _fora(f: float) -> float: ## raio de fora no angulo f, contado da ponta da panqueca, que fica embaixo
	return FORA - ESP * f / TAU + ESP * smoothstep(TAU - 0.20, TAU, f) + 0.006 * sin(f * 3.0 + 1.0)
static func _dentada(f: float) -> float: ## ate onde a massa vai, no angulo f, depois de uma mordida: tres dentinhos lado a lado
	var r := 9.0
	for q: Array in [[1.95, 0.60, 0.25], [2.42, 0.56, 0.27], [2.90, 0.61, 0.25]]: # angulo, distancia do eixo e raio de cada um
		var s: float = q[1] * sin(f - q[0])
		if absf(s) < q[2] and cos(f - q[0]) > 0.0: r = minf(r, q[1] * cos(f - q[0]) - sqrt(q[2] * q[2] - s * s))
	return r
static var _feitos := {}
static func _rolo(a: int, b: int, mordido := false) -> Mesh:
	var chave := a * 100 + b + (10000 if mordido else 0)
	if _feitos.has(chave): return _feitos[chave]
	var V := 160 if mordido else 64
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var meio := (a + b) * PASSO * 0.5
	var xs: Array[float] = []
	var n := (b - a) * 4
	for i in n + 1: xs.append(lerpf(a * PASSO, b * PASSO, float(i) / n) - MEIA)
	var ponto := func(x: float, f: float, k: float) -> Vector3: # k = quanto do raio
		var r := _fora(f) * k
		if mordido: r = minf(r, _dentada(f) * minf(1.0, k + 0.025))
		return Vector3(x, FORA - r * cos(f), r * sin(f))
	var beira := func(x: float, f: float) -> float: # as pontas da panqueca tem cantos redondos: a ultima volta e mais estreita
		var s := maxf(COMP - f / TAU * TAU * RM, 0.0)
		return clampf(x, -_largo(s) + 0.012 * sin(f * 5.0), _largo(s) + 0.012 * sin(f * 4.0 + 1.0))
	st.set_smooth_group(0)
	for i in n + 1:
		var fino := 0.975 if i in [0, n] else 1.0
		for v in V + 1:
			var f := TAU * v / V
			var x: float = beira.call(xs[i], f)
			var p: Vector3 = ponto.call(x, f, fino)
			st.set_color(Color(1 if mordido and _dentada(f) < _fora(f) - 0.02 else 0, 0, 0)); st.set_uv(Vector2(x, -f * RM)); st.set_uv2(Vector2(p.z, p.y - FORA))
			st.add_vertex(p - Vector3(meio - MEIA, 0, 0))
	for i in n:
		for v in V:
			var q := i * (V + 1) + v
			for z: int in [q, q + 1, q + V + 1, q + 1, q + V + 2, q + V + 1]: st.add_index(z)
	var base := (n + 1) * (V + 1)
	const AN := 6
	for l in 2: # as duas pontas, em aneis
		st.set_smooth_group(1 + l)
		var x := xs[0] if l == 0 else xs[-1]
		var natural := (a == 0) if l == 0 else (b == N)
		for i in AN + 1:
			for v in V + 1:
				var f := TAU * v / V
				var k := 0.975 * i / AN
				var xx: float = lerpf(x, beira.call(x, f), smoothstep(0.55, 0.975, k)) if natural else x
				var p: Vector3 = ponto.call(xx, f, k)
				st.set_color(Color(1, 1 if natural else 0, 0)); st.set_uv(Vector2.ZERO); st.set_uv2(Vector2(p.z, p.y - FORA))
				st.add_vertex(p - Vector3(meio - MEIA, 0, 0))
		for i in AN:
			for v in V:
				var q := base + i * (V + 1) + v
				for z: int in ([q, q + 1, q + V + 1, q + 1, q + V + 2, q + V + 1] if l == 0 else [q, q + V + 1, q + 1, q + 1, q + V + 1, q + V + 2]): st.add_index(z)
		base += (AN + 1) * (V + 1)
	st.generate_normals()
	_feitos[chave] = st.commit()
	return _feitos[chave]
func _deitada(k: float) -> Transform3D: ## a fatia sozinha: 0 = de pe, como saiu do rolo, 1 = tombada
	var a := PI / 2 * k
	var c := Vector3(0, lerpf(FORA, PASSO * 0.5, k) + 0.16 * sin(PI * k), 0)
	return Transform3D(Basis(Vector3.BACK, a), c) * Transform3D(Basis.IDENTITY, Vector3(0, -FORA, 0))
## deitada, a fatia ocupa mais que em pe: o corpo ja nasce no lugar vago ao lado, e o desenho escorrega ate ele enquanto cai. de = de onde ela saiu, visto do lugar novo
const TOMBO := FORA - PASSO * 0.5
func tomba(de := Vector3.ZERO) -> void: ## acabou de ser cortada: balanca e cai de lado
	var cai := func(k: float) -> void: _m.transform = _deitada(k).translated(de * (1.0 - k))
	cai.call(0.0)
	var t := create_tween()
	t.tween_method(cai, 0.0, 1.0, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).set_delay(0.10)
	t.tween_callback(func() -> void: Som.toca("rolinho", 0.7, 1.15))
func gira(a: float) -> void: _m.transform = Transform3D(Basis.IDENTITY, Vector3(0, FORA, 0)) * Transform3D(Basis(Vector3.RIGHT, a), Vector3(0, -FORA, 0)) ## o rolo rodando sobre a tabua
func marca(k: int) -> Vector3: return global_transform * Vector3((k - (ini + fim) / 2.0) * PASSO, FORA * 2.0 - 0.10, 0) ## em cima do corte k, no mundo
func direcao(_k: int) -> Vector3: return global_basis.x.normalized()
func formas() -> Array:
	if aberta: return [[Jogo._cx(MEIA * 2.0 - 0.1, ESP, COMP - 0.1), Transform3D(Basis.IDENTITY, Vector3(0, ESP * 0.5, 0))]]
	var c := CylinderShape3D.new()
	if fim - ini == 1:
		c.radius = 0.52; c.height = PASSO - 0.03
		return [[c, Transform3D(Basis.IDENTITY, Vector3(0, PASSO * 0.5, 0))]]
	c.radius = 0.50; c.height = (fim - ini) * PASSO - 0.05
	return [[c, Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0, 0.515, 0))]]
