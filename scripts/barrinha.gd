class_name Barrinha extends Node3D
## A barrinha de aveia. Solta na forma, recebe o fio de mel, que entra devagar e se espalha; a palma prensa; pronta, a faca a divide.
const N := 10
const PASSO := 0.6
const MEIA := N * PASSO * 0.5
const ALT := 0.40
const LARG := 1.16
var ini := 0
var fim := N
var solta := false
var _m := MeshInstance3D.new()
func _init(a := 0, b := N, na_forma := false) -> void:
	ini = a; fim = b; solta = na_forma
	_m.mesh = _bloco(a, b)
	var p := {"t_cor": load("res://arte/aveia.webp"), "t_normal": load("res://arte/aveia_normal.webp"), "t_orm": load("res://arte/aveia_orm.webp"), "x0": ((a + b) * 0.5 - N * 0.5) * PASSO, "pronta": 0.0 if solta else 1.0}
	if solta:
		_d.resize(GX * GY * 3)
		_im = Image.create_from_data(GX, GY, false, Image.FORMAT_RGB8, _d)
		_tex = ImageTexture.create_from_image(_im)
		p["massa"] = _tex; p["folga"] = 1.0
	_m.material_override = Liquido.mat("aveia", p)
	add_child(_m)
	set_meta("barra", true)
static var _feitos := {}
## um bloco de cantos macios, em aneis ao longo do comprimento. COLOR.r = face cortada, COLOR.g = quanto o topo solto pode subir
static func _bloco(a: int, b: int) -> Mesh:
	var chave := a * 100 + b
	if _feitos.has(chave): return _feitos[chave]
	var comp := (b - a) * PASSO
	var per: Array = [] # contorno, visto de frente: [z, y, topo]
	const RC := 0.10
	const RB := 0.05
	var hz := LARG * 0.5
	for i in 5: var t := PI / 2 * i / 4.0; per.append([hz - RB + RB * sin(t), RB - RB * cos(t), 0.0])
	for i in 3: per.append([hz, lerpf(RB, ALT - RC, (i + 1) / 4.0), 0.0])
	for i in 5: var t := PI / 2 * i / 4.0; per.append([hz - RC + RC * cos(t), ALT - RC + RC * sin(t), 0.45 + 0.55 * i / 4.0])
	for i in 15: per.append([lerpf(hz - RC, -hz + RC, (i + 1) / 16.0), ALT, 1.0])
	for i in 5: var t := PI / 2 * i / 4.0; per.append([-hz + RC - RC * sin(t), ALT - RC + RC * cos(t), 1.0 - 0.55 * i / 4.0])
	for i in 3: per.append([-hz, lerpf(ALT - RC, RB, (i + 1) / 4.0), 0.0])
	for i in 5: var t := PI / 2 * i / 4.0; per.append([-hz + RB - RB * sin(t), RB - RB * cos(t), 0.0])
	for i in 4: per.append([lerpf(-hz + RB, hz - RB, (i + 1) / 4.0), 0.0, 0.0])
	var V := per.size() - 1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	const RP := 0.12 # canto da ponta que nasceu na forma
	var xs: Array = [] # [lugar, quanto encolhe]
	for i in 6: xs.append([RP * (1.0 - cos(PI / 2 * i / 5.0)), RP * (1.0 - sin(PI / 2 * i / 5.0))] if a == 0 else [0.012 * i / 5.0, 0.012 * (1.0 - i / 5.0)])
	var meio := maxi(2, (b - a) * 5)
	var x0: float = xs[-1][0]
	var x1 := comp - (RP if b == N else 0.012)
	for i in range(1, meio): xs.append([lerpf(x0, x1, float(i) / meio), 0.0])
	for i in 6: xs.append([comp - RP + RP * sin(PI / 2 * i / 5.0), RP * (1.0 - cos(PI / 2 * i / 5.0))] if b == N else [comp - 0.012 * (1.0 - i / 5.0), 0.012 * i / 5.0])
	var poe := func(x: float, e: float, q: Array, k: float) -> void:
		st.add_vertex(Vector3(x - comp * 0.5, ALT * 0.5 + (q[1] - ALT * 0.5) * (1.0 - e * 0.9 / ALT) * k, q[0] * (hz - e) / hz * k))
	for s: Array in xs:
		for q: Array in per:
			st.set_color(Color(0, q[2] * smoothstep(RP, 0.0, s[1]), 0)); st.set_uv(Vector2(s[0], q[0]))
			poe.call(s[0], s[1], q, 1.0)
	for i in xs.size() - 1:
		for v in V:
			var q := i * (V + 1) + v
			for z: int in [q, q + 1, q + V + 1, q + 1, q + V + 2, q + V + 1]: st.add_index(z)
	var base := xs.size() * (V + 1)
	const AN := 5
	for l in 2: # as duas pontas
		st.set_smooth_group(1 + l)
		var s: Array = xs[0] if l == 0 else xs[-1]
		var cortada := (a > 0) if l == 0 else (b < N)
		for i in AN + 1:
			for q: Array in per:
				st.set_color(Color(1 if cortada else 0, 0, 0)); st.set_uv(Vector2(s[0], q[0]))
				poe.call(s[0], s[1], q, float(i) / AN)
		for i in AN:
			for v in V:
				var q := base + i * (V + 1) + v
				for z: int in ([q, q + 1, q + V + 1, q + 1, q + V + 2, q + V + 1] if l == 0 else [q, q + V + 1, q + 1, q + 1, q + V + 1, q + V + 2]): st.add_index(z)
		base += (AN + 1) * (V + 1)
	st.generate_normals()
	_feitos[chave] = st.commit()
	return _feitos[chave]
# ---------------------------------------------------------------- na forma: o mel e a palma
const GX := 160
const GY := 32
var _d := PackedByteArray() ## tres canais: mel por cima, mel que entrou, aperto da palma
var _im: Image
var _tex: ImageTexture
var _gotas: Array = [] ## cada pingo se espalha por conta propria: [x, y, idade]
var _linha := 0
var _molhadas := 0
var _prensadas := 0
var _relogio := 0.0
static func dentro(l: Vector3, folga := 0.0) -> bool: return absf(l.x) < MEIA - 0.06 + folga and absf(l.z) < LARG * 0.5 - 0.04 + folga
func _uv(l: Vector3) -> Vector2: return Vector2((l.x / 6.0 + 0.5) * GX, (l.z / 1.24 + 0.5) * GY)
func _marca(c: Vector2, r: float, canal: int, v: float, soma: bool) -> void:
	for y in range(maxi(0, int(c.y - r)), mini(GY, int(c.y + r) + 2)):
		for x in range(maxi(0, int(c.x - r)), mini(GX, int(c.x + r) + 2)):
			var q := ((x + 0.5 - c.x) * (x + 0.5 - c.x) + (y + 0.5 - c.y) * (y + 0.5 - c.y)) / (r * r)
			if q >= 1.0: continue
			var i := (y * GX + x) * 3 + canal
			var o := _d[i]
			var n := mini(255, int(o + v * (1.0 - q) * 255.0)) if soma else maxi(o, int(v * 255.0 * minf(1.0, (1.0 - q) * 2.2)))
			if n == o: continue
			_d[i] = n
			if canal == 1 and o < 110 and n >= 110: _molhadas += 1
			if canal == 2 and o < 200 and n >= 200: _prensadas += 1
func pinga(l: Vector3, quanto: float) -> void: ## o fio encosta aqui
	var c := _uv(l)
	_marca(c, 2.4, 0, quanto, true)
	if _gotas.is_empty() or Vector2(_gotas[-1][0], _gotas[-1][1]).distance_to(c) > 2.0 or float(_gotas[-1][2]) > 0.35: _gotas.append([c.x, c.y, 0.0])
func assenta(dt: float) -> void: ## o que esta por cima vai descendo entre os flocos
	_relogio += dt
	for g: Array in _gotas: g[2] += dt
	if _relogio > 0.12:
		_relogio = 0.0
		for g: Array in _gotas: _marca(Vector2(g[0], g[1]), 2.5 + 7.5 * (1.0 - exp(-float(g[2]) * 1.5)), 1, 0.92, false)
		_gotas = _gotas.filter(func(g: Array) -> bool: return g[2] < 2.6)
	for k in 6:
		_linha = (_linha + 1) % GY
		var i := _linha * GX * 3
		for x in GX:
			var o := _d[i]
			if o > 46: _d[i] = o - maxi(1, int((o - 40) * 0.030))
			i += 3
	manda()
func aperta(l: Vector3, r: float, k: float) -> void: ## a palma: assenta os flocos e empurra o mel para dentro
	var c := _uv(l)
	var rx := r / 6.0 * GX
	_marca(c, rx, 2, k, true)
	for y in range(maxi(0, int(c.y - rx)), mini(GY, int(c.y + rx) + 2)):
		for x in range(maxi(0, int(c.x - rx)), mini(GX, int(c.x + rx) + 2)):
			var q := ((x - c.x) * (x - c.x) + (y - c.y) * (y - c.y)) / (rx * rx)
			if q < 1.0: var i := (y * GX + x) * 3; _d[i] = int(_d[i] * (1.0 - 0.64 * k * (1.0 - q)))
func manda() -> void:
	_im.set_data(GX, GY, false, Image.FORMAT_RGB8, _d)
	_tex.update(_im)
func coberta() -> float: return float(_molhadas) / (GX * GY)
func prensada() -> float: return float(_prensadas) / (GX * GY)
func falta(perto_de: Vector3, canal := 1) -> Vector3: ## o lugar mais perto da mao que ainda esta seco (ou solto)
	var melhor := Vector3.ZERO
	var md := INF
	for y in range(3, GY - 2, 5):
		for x in range(4, GX - 3, 8):
			if _d[(y * GX + x) * 3 + canal] >= (110 if canal == 1 else 200): continue
			var l := Vector3((float(x) / GX - 0.5) * 6.0, ALT, (float(y) / GY - 0.5) * 1.24)
			var q := Vector2(l.x - perto_de.x, (l.z - perto_de.z) * 1.6).length()
			if q < md: md = q; melhor = l
	return melhor
func completa(canal: int, k: float) -> void: ## o restinho vai sozinho
	var alvo := 235.0 if canal == 1 else 255.0
	for i in range(canal, _d.size(), 3):
		if _d[i] < alvo: _d[i] = int(lerpf(_d[i], alvo, k))
		if canal == 2: _d[i - 2] = int(_d[i - 2] * (1.0 - k * 0.8))
	manda()
func desgruda(k: float) -> void: (_m.material_override as ShaderMaterial).set_shader_parameter("folga", 1.0 - k) ## prensada, ela se solta das paredes da forma
# ---------------------------------------------------------------- pronta
func marca(k: int) -> Vector3: return global_transform * Vector3((k - (ini + fim) / 2.0) * PASSO, ALT - 0.04, 0)
func direcao(_k: int) -> Vector3: return global_basis.x.normalized()
func formas() -> Array: return [[Jogo._cx((fim - ini) * PASSO - 0.05, ALT - 0.01, LARG - 0.04), Transform3D(Basis.IDENTITY, Vector3(0, ALT * 0.5, 0))]]
