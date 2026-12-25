class_name Bolo extends Node3D
## O bolo de fuba, quadrado. A faca o divide para os dois lados: cada pedaco e um retangulo do bolo inteiro, com os dois cantos no codigo de Grade.canto().
## O acucar mora no bolo, e nao no pedaco: cortado, cada um leva as bandeirinhas que ja estavam em cima dele.
const N := 6
const INTEIRO := 66
const PASSO := 0.6
const MEIA := N * PASSO * 0.5
const ALT := 0.80
const CANTO := 0.30 ## os cantos que nasceram na forma sao redondos
const BEIRA := 0.11 ## e a beirada de cima tambem
var ini := 0
var fim := INTEIRO
var _m := MeshInstance3D.new()
func _init(a := 0, b := INTEIRO, na_forma := false) -> void:
	ini = a; fim = b
	_m.mesh = _bloco(a, b)
	_m.material_override = Liquido.mat("bolo", {"meio": _meio(a, b), "na_forma": 1.0 if na_forma else 0.0, "acucar": neve(), "t_cor": load("res://arte/bolo.webp"), "t_normal": load("res://arte/bolo_normal.webp"), "t_orm": load("res://arte/bolo_orm.webp")})
	add_child(_m)
	set_meta("barra", true)
static func _meio(a: int, b: int) -> Vector2: return (Vector2(Grade.canto(a) + Grade.canto(b)) * 0.5 - Vector2(N, N) * 0.5) * PASSO ## o meio do pedaco, no bolo
static func deitado(k: int) -> bool: return k < 10 ## o corte k corre da esquerda para a direita? Os outros vao do fundo para a frente
# ---------------------------------------------------------------- o corpo
static var _feitos := {}
## por onde passa a malha entre a e b, em unidades do bolo: mais pontos nas beiradas que nasceram na forma
static func _linhas(a: int, b: int) -> PackedFloat32Array:
	var l := PackedFloat32Array()
	var x0 := a * PASSO - MEIA
	var x1 := b * PASSO - MEIA
	var de := x0
	var ate := x1
	if a == 0:
		for i in 9: l.append(x0 + CANTO * (1.0 - cos(PI / 2 * i / 8.0)))
		de = x0 + CANTO
	else: l.append(x0)
	var fecho := PackedFloat32Array([x1])
	if b == N:
		fecho = PackedFloat32Array()
		for i in 9: fecho.append(x1 - CANTO * (1.0 - cos(PI / 2 * (8 - i) / 8.0)))
		ate = x1 - CANTO
	var n := maxi(1, ceili((ate - de) / 0.15))
	for i in range(1, n): l.append(lerpf(de, ate, float(i) / n))
	l.append_array(fecho)
	return l
## o quadrado vira quadrado de cantos redondos; xy = lugar, z = altura ali
static func _molda(x: float, z: float) -> Vector3:
	var q := Vector2(absf(x), absf(z)) - Vector2.ONE * (MEIA - CANTO)
	var d := MEIA - maxf(absf(x), absf(z)) # quanto falta para a beira
	if q.x > 0.0 and q.y > 0.0:
		var r := q * maxf(q.x, q.y) / maxf(q.length(), 0.0001)
		d = CANTO - r.length()
		x = signf(x) * (MEIA - CANTO + r.x); z = signf(z) * (MEIA - CANTO + r.y)
	var k := clampf(1.0 - d / BEIRA, 0.0, 1.0)
	return Vector3(x, ALT - BEIRA * (1.0 - sqrt(1.0 - k * k)), z)
static func _bloco(a: int, b: int) -> Mesh: ## COLOR.r = face cortada, onde se ve o miolo
	var chave := a * 100 + b
	if _feitos.has(chave): return _feitos[chave]
	var p := Grade.canto(a)
	var q := Grade.canto(b)
	var xs := _linhas(p.x, q.x)
	var zs := _linhas(p.y, q.y)
	var me := _meio(a, b)
	var o := Vector3(me.x, 0, me.y)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var nz := zs.size()
	for x in xs: # em cima, ja com a beirada redonda
		for z in zs: st.set_color(Color.BLACK); st.add_vertex(_molda(x, z) - o)
	for i in xs.size() - 1:
		for k in nz - 1:
			var v := i * nz + k
			for t: int in [v, v + nz, v + 1, v + 1, v + nz, v + nz + 1]: st.add_index(t)
	var base := xs.size() * nz
	const H := 6
	for lado in 4: # as quatro paredes, de cima para baixo
		var l: Array = Array(xs if lado < 2 else zs)
		var em: float = [zs[0], zs[-1], xs[0], xs[-1]][lado]
		var corte: bool = [p.y > 0, q.y < N, p.x > 0, q.x < N][lado]
		st.set_smooth_group(1 + lado)
		for c: float in l:
			var t := _molda(c, em) if lado < 2 else _molda(em, c)
			for h in H + 1:
				var v := Vector3(t.x, t.y * (1.0 - float(h) / H), t.z)
				if not corte: # a parede da forma e um pouco inclinada, e a beira de baixo tambem e macia
					var e := smoothstep(0.10, 0.0, v.y) * 0.035
					v.x -= signf(v.x) * e * smoothstep(0.0, 1.0, absf(t.x) / MEIA * 6.0 - 5.0); v.z -= signf(v.z) * e * smoothstep(0.0, 1.0, absf(t.z) / MEIA * 6.0 - 5.0)
				st.set_color(Color(1.0 if corte else 0.0, 0, 0)); st.add_vertex(v - o)
		for i in l.size() - 1:
			for h in H:
				var v := base + i * (H + 1) + h
				for t: int in ([v, v + H + 1, v + 1, v + 1, v + H + 1, v + H + 2] if lado in [1, 2] else [v, v + 1, v + H + 1, v + 1, v + H + 2, v + H + 1]): st.add_index(t)
		base += l.size() * (H + 1)
	st.generate_normals()
	_feitos[chave] = st.commit()
	return _feitos[chave]
# ---------------------------------------------------------------- o acucar
const GN := 56 ## o mapa do acucar cobre o molde inteiro, um pouco maior do que o bolo
const LADO := 4.2
static var _d := PackedByteArray()
static var _im: Image
static var _tex: ImageTexture
static var _cobertas := 0
static func neve() -> ImageTexture:
	if _tex == null: limpa(false)
	return _tex
static func limpa(cheia: bool) -> void: ## sem acucar nenhum, ou ja pronto
	_d.resize(GN * GN); _d.fill(235 if cheia else 0)
	_cobertas = _dentro() if cheia else 0
	if _im == null:
		_im = Image.create_from_data(GN, GN, false, Image.FORMAT_R8, _d)
		_tex = ImageTexture.create_from_image(_im)
	else: _manda()
static func _manda() -> void:
	_im.set_data(GN, GN, false, Image.FORMAT_R8, _d)
	_tex.update(_im)
static func _no_bolo(x: int, y: int) -> bool: return absf((x + 0.5) / GN - 0.5) * LADO < MEIA - 0.1 and absf((y + 0.5) / GN - 0.5) * LADO < MEIA - 0.1
static var _quantas := 0
static func _dentro() -> int:
	if _quantas == 0:
		for y in GN:
			for x in GN: _quantas += 1 if _no_bolo(x, y) else 0
	return _quantas
static func neva(l: Vector3, raio: float, quanto: float) -> void: ## l = em relacao ao meio do bolo inteiro
	var c := Vector2(l.x / LADO + 0.5, l.z / LADO + 0.5) * GN
	var r := raio / LADO * GN
	for y in range(maxi(0, int(c.y - r)), mini(GN, int(c.y + r) + 2)):
		for x in range(maxi(0, int(c.x - r)), mini(GN, int(c.x + r) + 2)):
			var q := ((x + 0.5 - c.x) * (x + 0.5 - c.x) + (y + 0.5 - c.y) * (y + 0.5 - c.y)) / (r * r)
			if q >= 1.0: continue
			var i := y * GN + x
			var o := _d[i]
			var n := mini(255, int(o + quanto * (1.0 - q * 0.75) * 255.0 + 0.5))
			if n == o: continue
			_d[i] = n
			if o < 120 and n >= 120 and _no_bolo(x, y): _cobertas += 1
	_manda()
static func coberto() -> float: return float(_cobertas) / _dentro()
static func falta(perto_de: Vector3) -> Vector3: ## o lugar mais perto da mao aonde a neve ainda nao chegou
	var melhor := Vector3.ZERO
	var md := INF
	for y in range(5, GN - 4, 4):
		for x in range(5, GN - 4, 4):
			if _d[y * GN + x] >= 120: continue
			var l := Vector3((float(x) / GN - 0.5) * LADO, ALT, (float(y) / GN - 0.5) * LADO)
			var q := Vector2(l.x - perto_de.x, l.z - perto_de.z).length()
			if q < md: md = q; melhor = l
	return melhor
static func completa_neve(k: float) -> void: ## o restinho vai sozinho
	for i in _d.size():
		if _d[i] < 225: _d[i] = int(lerpf(_d[i], 225.0, k))
	_manda()
# ---------------------------------------------------------------- pronto
func marca(k: int) -> Vector3: ## o meio do corte, em cima do pedaco
	var p := Vector2(Grade.canto(ini)); var q := Vector2(Grade.canto(fim)); var c := (p + q) * 0.5
	return global_transform * (Vector3(0, ALT - 0.04, (k - c.y) * PASSO) if deitado(k) else Vector3((k / 10 - c.x) * PASSO, ALT - 0.04, 0))
func direcao(k: int) -> Vector3: return (global_basis.z if deitado(k) else global_basis.x).normalized() ## de um lado do corte para o outro
func cortes(k_deitado: bool) -> Array: ## todas as marcas que passam por dentro deste pedaco, para um lado
	var p := Grade.canto(ini); var q := Grade.canto(fim)
	return range(p.y + 1, q.y) if k_deitado else range(p.x + 1, q.x).map(func(x: int) -> int: return x * 10)
func tamanho() -> Vector2: return Vector2(Grade.canto(fim) - Grade.canto(ini)) * PASSO
func formas() -> Array:
	var t := tamanho()
	return [[Jogo._cx(t.x - 0.05, ALT - 0.01, t.y - 0.05), Transform3D(Basis.IDENTITY, Vector3(0, ALT * 0.5, 0))]]
