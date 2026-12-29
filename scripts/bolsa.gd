class_name Bolsa extends Node3D
## A bolsa de lona que se prende na bicicleta. Fica no lugar da mochila no dia de vento e responde pelas mesmas perguntas (mochila.gd).
## A aba e uma tira de pano com peso, costurada nas costas: a forma dela para cada lugar da mao foi achada antes, por uma conta de repouso, e mora em DOBRA so como angulos.
## Por isso o pano nunca estica nem atravessa a bolsa, e abrir ou fechar so manda 33 pontos para o sombreador (bolsa.gdshader).
const MX := 4.6
const ALT := 6.6
const PROF := 2.25
const COMP := 8.8 ## da costura ate a ponta da lingueta
const PANO := 8.0 ## onde acaba a lona e a lingueta segue sozinha
const LARG := 4.72 ## meia largura da aba
const FURO := 8.2 ## o ilhos, por onde a argola passa
const RAIZ := Vector2(-2.36, 6.12) ## a costura, nas costas: z e y
const GRAMPO := 3.77 ## altura da argola na frente
## rumo do pano em graus (90 = para cima, 0 = para a frente, -90 = para baixo). Linhas: aba de 0 a 1; colunas: da costura ate a ponta
const DOBRA := [
	[87, 126, 159, 186, 225, 259, 267, 269, 270, 271, 271, 271, 271, 272, 272, 271, 271], [88, 113, 137, 159, 202, 253, 272, 282, 288, 292, 295, 292, 282, 259, 226, 192, 176],
	[88, 115, 140, 165, 207, 257, 276, 286, 292, 295, 294, 284, 260, 218, 166, 126, 112], [88, 117, 143, 168, 209, 253, 271, 281, 284, 282, 271, 244, 200, 146, 102, 78, 71],
	[88, 117, 142, 167, 204, 241, 258, 264, 260, 245, 216, 173, 126, 89, 67, 57, 54], [88, 113, 137, 161, 197, 234, 250, 251, 238, 208, 165, 123, 94, 81, 72, 68, 67],
	[88, 110, 132, 156, 192, 225, 236, 228, 201, 160, 120, 94, 87, 83, 80, 78, 77], [88, 109, 131, 154, 184, 207, 210, 194, 163, 128, 100, 89, 85, 81, 77, 75, 74],
	[88, 111, 130, 147, 165, 175, 174, 163, 146, 125, 105, 90, 78, 70, 64, 62, 61], [88, 108, 125, 138, 150, 156, 153, 143, 130, 114, 99, 86, 75, 68, 64, 62, 61],
	[89, 106, 119, 130, 139, 141, 137, 127, 115, 102, 90, 79, 72, 66, 63, 61, 61], [89, 103, 114, 122, 127, 127, 121, 112, 101, 90, 80, 72, 66, 62, 60, 59, 59],
	[89, 100, 108, 114, 117, 114, 107, 97, 87, 77, 69, 63, 59, 57, 56, 56, 56], [89, 98, 104, 106, 106, 100, 91, 81, 72, 64, 58, 54, 52, 51, 51, 51, 52],
	[90, 95, 98, 97, 93, 83, 73, 63, 55, 49, 46, 44, 45, 46, 47, 48, 49], [90, 92, 91, 87, 78, 65, 53, 43, 37, 35, 34, 36, 39, 42, 45, 47, 48],
	[91, 86, 78, 69, 55, 39, 27, 21, 19, 22, 25, 30, 37, 43, 47, 51, 52], [92, 76, 57, 44, 29, 16, 9, 8, 11, 17, 20, 24, 32, 39, 44, 47, 49],
	[94, 69, 39, 26, 11, 1, -3, -1, 4, 12, 10, 12, 22, 28, 34, 37, 39], [96, 63, 21, 10, -5, -14, -15, -12, -6, 3, -4, -3, 7, 15, 21, 26, 28],
	[98, 59, 11, 5, -6, -10, -9, -6, -3, 1, -20, -26, -18, -13, -8, -4, -1], [99, 55, 2, 1, -6, -6, -4, -2, 0, -1, -33, -40, -32, -29, -25, -22, -20],
	[99, 58, 1, 1, -7, -9, -5, 0, 2, -1, -48, -63, -53, -45, -36, -27, -22], [100, 58, -3, -1, -7, -6, -2, 1, 3, -1, -59, -81, -72, -64, -54, -43, -38],
	[100, 58, -5, -2, -7, -5, -1, 1, 3, -1, -64, -91, -85, -81, -74, -67, -64], [100, 57, -6, -2, -6, -4, 0, 1, 3, -2, -69, -95, -90, -90, -89, -89, -89]]
var aba := 0.0 ## 0 = jogada para tras, 1 = fechada na frente. Mude e chame refaz()
var ziper: float: ## a mochila conta de -1 (aberta) a 1 (fechada): aqui quem fecha e a aba
	get: return aba * 2.0 - 1.0
	set(v): aba = clampf((v + 1.0) * 0.5, 0.0, 1.0)
var argola: Node3D ## onde o cadeado pendura: pousado na perna de baixo do grampo, na frente da lingueta
var puxador: Node3D ## a lingueta de couro, no meio da beirada: e por ela que a mao pega a aba
var _mats: Array[ShaderMaterial] = []
var _q := 0.0
static var _prontas: Array[Mesh] = [] ## tecidas uma vez so: a segunda bolsa sai de graca
const TROUXA := 0.62 ## a campainha faz a trouxa mais gorda do que o vao na frente da lata: la no fundo, onde a mao ja nao a ve, ela se aperta
func lugar(qual: String) -> Array: return [Vector3(-1.15, 0.55, 0.92), Vector3(PI / 2, 0, 0)] if qual == "trouxa" else Mochila.LUGAR[qual] ## viajam as mesmas coisas, nos mesmos lugares
func topo() -> float: return ALT
func meia() -> float: return MX
func _init() -> void:
	var cx := AABB(Vector3(-MX, 0, -PROF - 0.2), Vector3(MX * 2, ALT, PROF * 2 + 0.4))
	if _prontas.is_empty(): _prontas = [_corpo(), _aba(), _solto()]
	var ms := _prontas
	for k in 3:
		var m := MeshInstance3D.new()
		var s := Liquido.mat("bolsa", {"parte": k, "comp": COMP, "t_cor": load("res://arte/tecido_cor.webp"), "t_normal": load("res://arte/tecido_normal.webp"), "t_estrela": load("res://arte/ad_estrela.png")})
		m.mesh = ms[k]; m.material_override = s; m.set_meta("aabb", cx)
		if k == 0: s.set_shader_parameter("quinas", ms[0].get_meta("quinas"))
		m.custom_aabb = AABB(Vector3(-5.6, -0.2, -8.0), Vector3(11.2, 14.8, 14.6)) if k == 1 else AABB(Vector3(-5.4, -0.2, -3.6), Vector3(10.8, 7.4, 7.0))
		_mats.append(s); add_child(m)
	puxador = Node3D.new(); puxador.name = "lingueta"; puxador.set_meta("aabb", AABB(Vector3(-0.62, -0.55, -0.30), Vector3(1.24, 1.10, 0.60)))
	argola = Node3D.new(); argola.name = "argola"
	add_child(puxador); add_child(argola)
	set_process(false)
	pende(0.0); refaz()
# ---------------------------------------------------------------- a aba
static func curva(a: float) -> PackedVector3Array: ## z, y e rumo do pano em 33 pontos, da costura ate a ponta. A conta de cada trecho e a mesma do sombreador
	var x := clampf(a, 0.0, 1.0) * (DOBRA.size() - 1)
	var i := mini(int(x), DOBRA.size() - 2)
	var u := x - i
	var p0: Array = DOBRA[maxi(i - 1, 0)]; var p1: Array = DOBRA[i]; var p2: Array = DOBRA[i + 1]; var p3: Array = DOBRA[mini(i + 2, DOBRA.size() - 1)]
	var r := PackedVector3Array(); r.resize(33)
	var z := RAIZ.x; var y := RAIZ.y; var g := deg_to_rad(cubic_interpolate(p1[0], p2[0], p0[0], p3[0], u))
	const D := COMP / 32.0
	r[0] = Vector3(z, y, g)
	for k in range(1, 17):
		var g2 := deg_to_rad(cubic_interpolate(p1[k], p2[k], p0[k], p3[k], u))
		var dg := (g2 - g) * 0.5
		var m := g + dg * 0.5
		z += cos(m) * D; y += sin(m) * D; r[k * 2 - 1] = Vector3(z, y, g + dg)
		m += dg
		z += cos(m) * D; y += sin(m) * D; r[k * 2] = Vector3(z, y, g2)
		g = g2
	return r
static var _trilho := PackedVector2Array() ## por onde a ponta passa (z, y), de cem em cem
static func trilho() -> PackedVector2Array:
	if _trilho.is_empty():
		var t := PackedVector2Array(); t.resize(101)
		for i in 101: t[i] = _na(curva(i / 100.0), COMP, 0.14)
		_trilho = t
	return _trilho
static func _na(c: PackedVector3Array, s: float, fora := 0.0) -> Vector2: ## ponto (z, y) a s da costura, um pouco para fora do pano
	var w := clampf(s / COMP, 0.0, 0.99999) * 32.0
	var a := c[int(w)]; var b := c[int(w) + 1]
	var g := lerpf(a.z, b.z, w - int(w)); var p := Vector2(a.x, a.y).lerp(Vector2(b.x, b.y), w - int(w))
	return p + Vector2(-sin(g), cos(g)) * fora
func borda(x := aba) -> Vector3: ## posicao global da ponta da lingueta, no meio da beirada livre, quando a aba vale x
	var t := trilho(); var w := clampf(x, 0.0, 1.0) * 100.0; var i := mini(int(w), 99)
	var p := t[i].lerp(t[i + 1], w - i)
	return to_global(_pendida(Vector3(0, p.y, p.x)))
func quanto(p: Vector3) -> float: ## o valor de aba cuja beirada fica mais perto do ponto global p
	var l := to_local(p); var q := Vector2(l.z, l.y); var t := trilho()
	var m := INF; var r := 0.0
	for i in 100:
		var d := t[i + 1] - t[i]
		var u := clampf((q - t[i]).dot(d) / d.length_squared(), 0.0, 1.0)
		var e := (t[i] + d * u).distance_squared_to(q)
		if e < m: m = e; r = (i + u) / 100.0
	return r
func mira(o: Vector3, d: Vector3, perto := -1.0) -> float: ## o valor de aba que passa mais perto do olhar (origem e direcao globais). Com perto, procura so em volta dele: o caminho dobra sobre si mesmo na tela
	var lo := to_local(o); var ld := (global_basis.inverse() * d).normalized(); var t := trilho()
	var m := INF; var r := maxf(perto, 0.0)
	for i in 101:
		if perto >= 0.0 and absf(i / 100.0 - perto) > 0.30: continue
		var q := Vector3(0, t[i].y, t[i].x) - lo
		var e := (q - ld * q.dot(ld)).length()
		if e < m: m = e; r = i / 100.0
	return r
func refaz() -> void:
	var c := curva(aba)
	var s := _mats[1]
	s.set_shader_parameter("dobra", c)
	s.set_shader_parameter("senta", smoothstep(0.75, 1.0, aba))
	var ar := smoothstep(0.03, 0.22, aba) * smoothstep(1.0, 0.80, aba) # no ar, os cantos da beirada pesam
	s.set_shader_parameter("mole", Vector2(0.0, -0.55 * ar))
	var p := _na(c, FURO, 0.17); var g := lerpf(c[29].z, c[30].z, 0.8)
	puxador.transform = Transform3D(Basis(Vector3.RIGHT, -g - PI / 2), _pendida(Vector3(0, p.y, p.x)))
# ---------------------------------------------------------------- o que entra, e o peso
var _quem: Node3D ## o que esta passando pela boca
var _onde := Transform3D()
func passa(n: Node3D) -> void: ## a lona da frente cede em volta do que nao passa folgado, e continua cedendo enquanto ele estiver la dentro; null = saiu
	_quem = n; set_process(n != null)
	if n: _onde = Transform3D(Basis.IDENTITY, Vector3.INF); _acompanha()
	else: for k in 2: _mats[k].set_shader_parameter("cede", Vector3.ZERO)
func _process(_dt: float) -> void: _acompanha()
func _acompanha() -> void:
	if not is_instance_valid(_quem): passa(null); return
	var t := global_transform.affine_inverse() * _quem.global_transform
	if t == _onde: return
	_onde = t
	var b := t * Pecas.limites(_quem)
	var folga := b.end.z + 0.07 - (PROF - 0.17)
	for k in 2:
		_mats[k].set_shader_parameter("cede", Vector3(b.get_center().x, b.size.x * 0.95 + 0.1, clampf(folga, 0.0, 0.9)))
		_mats[k].set_shader_parameter("cede_y", Vector2(b.position.y, b.end.y))
func pende(q: float) -> void: ## a bolsa cheia inclina para um lado, de -1 a 1. O fundo fica no balcao: quem anda e o topo
	_q = clampf(q, -1.0, 1.0)
	for m in _mats: m.set_shader_parameter("pende", _q)
	argola.position = _pendida(Vector3(0, GRAMPO - 0.10, 2.88)); argola.rotation = Vector3(-0.10, 0, -_q * 0.085)
	if puxador.position != Vector3.ZERO: refaz()
func _pendida(p: Vector3) -> Vector3: ## o mesmo calculo esta no sombreador
	var al := maxf(p.y, 0.0) / 6.6
	return p + Vector3(_q * 0.52 * al * sqrt(al), 0, 0)
# ---------------------------------------------------------------- as malhas
class Tear: ## junta grades de pontos numa malha so. pt.call(i, k) devolve [ponto, uv, tipo]; espelho = malha que o sombreador vai virar do avesso (a aba)
	var v := PackedVector3Array(); var n := PackedVector3Array(); var tg := PackedFloat32Array(); var uv := PackedVector2Array(); var u2 := PackedVector2Array(); var ix := PackedInt32Array()
	var espelho := false
	func grade(a: int, b: int, volta: bool, pt: Callable, vira := false) -> void:
		var q0 := v.size(); var s := b + 1
		for i in a + 1:
			for k in s:
				var x: Array = pt.call(i % a if volta else i, k)
				v.append(x[0]); u2.append(x[2])
				var t: Vector2 = x[1]
				if volta and i == a: t = pt.call(a, k)[1]
				uv.append(t)
		for i in a + 1:
			var ia := (i - 1 if i > 0 else (a - 1 if volta else 0)) * s + q0; var ib := (i + 1 if i < a else (1 if volta else a)) * s + q0
			for k in s:
				var du := v[ib + k] - v[ia + k]; var dk := v[i * s + q0 + mini(k + 1, b)] - v[i * s + q0 + maxi(k - 1, 0)]
				var m := du.cross(dk).normalized()
				if m == Vector3.ZERO: m = Vector3.DOWN if v[i * s + q0 + k].y < 0.05 else Vector3.UP
				n.append(-m if vira else m)
				var u := du.normalized() if du.length_squared() > 1e-9 else Vector3.RIGHT
				tg.append_array([u.x, u.y, u.z, 1.0])
		var c := vira != espelho
		for i in a:
			for k in b:
				var q := q0 + i * s + k
				if c: ix.append_array([q, q + s, q + 1, q + 1, q + s, q + s + 1])
				else: ix.append_array([q, q + 1, q + s, q + 1, q + s + 1, q + s])
	func fita(m: Mesh, larg: float) -> void: ## couro feito com Pecas.fita: troca o UV2 pelo tipo e pela distancia ate a beira
		var ar := m.surface_get_arrays(0); var q0 := v.size(); var t: PackedVector2Array = ar[Mesh.ARRAY_TEX_UV2]
		v.append_array(ar[Mesh.ARRAY_VERTEX]); n.append_array(ar[Mesh.ARRAY_NORMAL]); tg.append_array(ar[Mesh.ARRAY_TANGENT]); uv.append_array(ar[Mesh.ARRAY_TEX_UV])
		for x in t: u2.append(Vector2(2.0, minf(x.x, 1.0 - x.x) * larg))
		for i: int in ar[Mesh.ARRAY_INDEX]: ix.append(q0 + i)
	func tubo(p: PackedVector3Array, r: float, lado: Vector3, tipo: float) -> void: ## arame dobrado num plano; lado = a normal desse plano
		grade(p.size() - 1, 10, false, func(i: int, k: int) -> Array:
			var d := (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]).normalized(); var x := d.cross(lado).normalized(); var g := TAU * k / 10.0
			return [p[i] + (x * cos(g) + lado * sin(g)) * r, Vector2(i * 0.1, k * 0.1), Vector2(tipo, -1.0)], true)
	func botao(c: Vector3, z: Vector3, r: float, alto: float) -> void: ## cabeca de rebite
		var x := z.cross(Vector3.UP if absf(z.y) < 0.9 else Vector3.RIGHT).normalized(); var y := z.cross(x)
		grade(12, 4, true, func(i: int, k: int) -> Array:
			var g := TAU * i / 12.0; var f := PI * 0.5 * k / 4.0
			return [c + (x * cos(g) + y * sin(g)) * r * cos(f) + z * alto * sin(f), Vector2(i, k) * 0.1, Vector2(3.0, -1.0)])
	func malha() -> ArrayMesh:
		var m := []; m.resize(Mesh.ARRAY_MAX)
		m[Mesh.ARRAY_VERTEX] = v; m[Mesh.ARRAY_NORMAL] = n; m[Mesh.ARRAY_TANGENT] = tg; m[Mesh.ARRAY_TEX_UV] = uv; m[Mesh.ARRAY_TEX_UV2] = u2; m[Mesh.ARRAY_INDEX] = ix
		var r := ArrayMesh.new(); r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m); return r
static func _barriga(p: Vector2, y: float) -> float: ## a lona cheia estufa na frente, afunda nos lados e enruga perto dos cantos; a costura do fundo e a da boca seguram
	var t := sin(PI * pow(clampf(y / 6.4, 0.0, 1.0), 0.72))
	var fx := maxf(0.0, 1.0 - pow(p.x / MX, 2.0)); var fz := maxf(0.0, 1.0 - pow(p.y / PROF, 2.0)); var canto := smoothstep(0.55, 0.85, absf(p.x) / MX) * (1.0 - fz)
	return t * (0.04 + 0.12 * fx - 0.17 * fz * (1.0 - fx) + 0.022 * sin(p.x * 1.9 + y * 1.1 + 0.7) * sin(y * 1.7 - p.x * 0.6 + p.y) + 0.035 * canto * sin(y * 2.6 + p.x * 3.1 + signf(p.x) * 1.4))
static func _corpo() -> ArrayMesh: ## uma pele so: fundo, parede de fora, debrum da boca, forro e chao de dentro
	const RC := 1.0 # raio dos cantos em pe
	const AX := MX - RC
	const AZ := PROF - RC
	var an := [] # [ponto, normal], a partir do meio das costas, onde a emenda da trama nao aparece
	var reta := func(a: Vector2, b: Vector2, k: int, nn: Vector2) -> void: for i in k: an.append([a.lerp(b, float(i) / k), nn])
	var canto := func(c: Vector2, g0: float) -> void: for g: float in [0.0, 0.16, 0.32, 0.44, 0.50, 0.56, 0.68, 0.84]: var nn := Vector2.from_angle(g0 - PI / 2 * g); an.append([c + nn * (RC + (0.025 if g == 0.5 else 0.0)), nn])
	reta.call(Vector2(0, -PROF), Vector2(-AX, -PROF), 8, Vector2.UP); canto.call(Vector2(-AX, -AZ), -PI / 2)
	reta.call(Vector2(-MX, -AZ), Vector2(-MX, AZ), 5, Vector2.LEFT); canto.call(Vector2(-AX, AZ), PI)
	reta.call(Vector2(-AX, PROF), Vector2(AX, PROF), 18, Vector2.DOWN); canto.call(Vector2(AX, AZ), PI / 2)
	reta.call(Vector2(MX, AZ), Vector2(MX, -AZ), 5, Vector2.RIGHT); canto.call(Vector2(AX, -AZ), 0.0)
	reta.call(Vector2(AX, -PROF), Vector2(0, -PROF), 8, Vector2.UP)
	var n := an.size(); var arco := PackedFloat32Array([0.0])
	for i in n: arco.append(arco[i] + (an[(i + 1) % n][0] as Vector2).distance_to(an[i][0]))
	var pf := [[0.0, 0.0, 0.02, 2, 1.2], [0.6, 0.0, 0.01, 2, 1.2]] # [escala, para fora, altura, tipo, distancia ate a beira do couro]
	for i in 5: var g := PI / 2 * i / 4.0; pf.append([1.0, -0.26 + 0.30 * sin(g), 0.30 * (1.0 - cos(g)), 2, 1.2])
	pf.append_array([[1.0, 0.04, 0.75, 2, 0.5], [1.0, 0.04, 1.05, 2, 0.20], [1.0, 0.04, 1.23, 2, 0.02], [1.0, 0.025, 1.262, 2, 0.0], [1.0, 0.0, 1.27, 2, 0.0]])
	for y: float in [1.27, 1.7, 2.2, 2.7, 3.2, 3.7, 4.2, 4.7, 5.2, 5.6, 5.9, 6.03]: pf.append([1.0, 0.0, y, 0, 0.0])
	pf.append_array([[1.0, 0.0, 6.03, 2, 0.0], [1.0, 0.025, 6.04, 2, 0.0], [1.0, 0.04, 6.07, 2, 0.04], [1.0, 0.04, 6.30, 2, 0.27], [1.0, 0.04, 6.47, 2, 0.4]])
	for i in range(1, 6): var g := PI * i / 6.0; pf.append([1.0, -0.075 + 0.115 * cos(g), 6.485 + 0.115 * sin(g), 2, 0.5])
	pf.append_array([[1.0, -0.19, 6.47, 2, 0.4], [1.0, -0.19, 6.07, 2, 0.04], [1.0, -0.175, 6.04, 2, 0.0], [1.0, -0.16, 6.03, 2, 0.0]])
	for y: float in [6.03, 5.6, 5.0, 4.3, 3.6, 2.9, 2.2, 1.5, 0.8, 0.35]: pf.append([1.0, -0.16, y, 1, 0.0])
	pf.append_array([[0.96, -0.16, 0.13, 1, 0.0], [0.96, -0.16, 0.13, 1, 1.0], [0.5, 0.0, 0.10, 1, 1.0], [0.0, 0.0, 0.10, 1, 1.0]]) # o chao tem a trama dele
	var alt := PackedFloat32Array([0.0]) # a trama segue o contorno, nao a altura
	for k in range(1, pf.size()): alt.append(alt[k - 1] + Vector2(pf[k][1] + pf[k][0] * PROF, pf[k][2]).distance_to(Vector2(pf[k - 1][1] + pf[k - 1][0] * PROF, pf[k - 1][2])))
	var te := Tear.new()
	te.grade(n, pf.size() - 1, true, func(i: int, k: int) -> Array:
		var a: Array = an[i % n]; var f: Array = pf[k]; var p: Vector2 = a[0]; var y: float = f[2]
		var q: Vector2 = p * (f[0] as float) + (a[1] as Vector2) * ((f[1] as float) + _barriga(p, y))
		y -= clampf(p.y / PROF, 0.0, 1.0) * maxf(0.0, 1.0 - pow(p.x / MX, 2.0)) * 0.15 * smoothstep(4.0, 6.4, y) # a boca cede um pouco na frente
		return [Vector3(q.x, y, q.y), Vector2(q.x + 40.0, q.y) if f[3] == 1 and f[4] > 0.0 else Vector2(arco[i], alt[k]), Vector2(f[3], f[4])])
	var r := te.malha()
	r.set_meta("quinas", Vector4(arco[12], arco[25], arco[51], arco[64])) # o meio de cada canto: por ali passa o vivo
	return r
static func _contorno() -> Array: ## a volta da aba, da costura a costura, pelo lado livre: [ponto (x, comprimento), para fora, arco]
	const RC := 1.15
	var r := []
	for i in 38: r.append([Vector2(-LARG, (PANO - RC) * i / 38.0), Vector2.LEFT])
	for i in 9: var d := Vector2.from_angle(PI - PI / 2 * i / 9.0); r.append([Vector2(-LARG + RC, PANO - RC) + d * RC, d])
	for i in 18: r.append([Vector2(lerpf(-LARG + RC, LARG - RC, i / 18.0), PANO), Vector2.DOWN])
	for i in 9: var d := Vector2.from_angle(PI / 2 - PI / 2 * i / 9.0); r.append([Vector2(LARG - RC, PANO - RC) + d * RC, d])
	for i in 39: r.append([Vector2(LARG, (PANO - RC) * (1.0 - i / 38.0)), Vector2.RIGHT])
	var arco := 0.0
	for i in r.size():
		if i > 0: arco += (r[i][0] as Vector2).distance_to(r[i - 1][0])
		r[i].append(arco)
	return r
static func _onda(p: Vector2) -> float: return 0.035 * sin(p.x * 1.05 + 0.4 + 0.3 * p.y) * sin(p.y * 0.9 + 0.8) * smoothstep(0.9, 2.4, p.y) * smoothstep(PANO, PANO - 1.3, p.y) ## a lona nunca e lisa
static func _aba() -> ArrayMesh: ## plana: x, comprimento desde a costura, e espessura (positiva = lona de fora)
	const H := 0.07
	const RC := 1.15
	var te := Tear.new(); te.espelho = true
	for l: float in [1.0, -1.0]: # lona e forro
		te.grade(18, 50, false, func(i: int, k: int) -> Array:
			var s := (PANO - 0.02) * k / 50.0; var c := maxf(0.0, s - (PANO - RC)); var w := LARG - RC + sqrt(RC * RC - c * c)
			var p := Vector3(lerpf(-w, w, i / 18.0) * 0.996, s, H * l)
			p.z += _onda(Vector2(p.x, p.y))
			return [p, Vector2(p.x, p.y), Vector2(0.0 if l > 0.0 else 1.0, 0.0)], l < 0.0)
	var co := _contorno() # debrum de couro, dobrado sobre a beirada
	var pf: Array[Vector2] = [Vector2(-0.30, H - 0.01), Vector2(-0.285, H + 0.024), Vector2(-0.17, H + 0.03), Vector2(-0.05, H + 0.028), Vector2(0.025, H * 0.8), Vector2(0.05, 0), Vector2(0.025, -H * 0.8), Vector2(-0.05, -H - 0.028), Vector2(-0.17, -H - 0.03), Vector2(-0.285, -H - 0.024), Vector2(-0.30, -H + 0.01)]
	te.grade(co.size() - 1, pf.size() - 1, false, func(i: int, k: int) -> Array:
		var p: Vector2 = co[i][0] + co[i][1] * pf[k].x
		return [Vector3(p.x, p.y, pf[k].y + _onda(p)), Vector2(co[i][2], pf[k].x), Vector2(2.0, pf[k].x + 0.30)])
	# a lingueta, costurada por cima da beirada, com o ilhos de latao
	const N0 := H + 0.035
	const N1 := N0 + 0.085
	var raio := func(d: Vector2) -> float: # do ilhos ate a beira da lingueta, no rumo d
		var a := 0.0; var b := 1.6
		for i in 18:
			var m := (a + b) * 0.5; var q := ((Vector2(0, FURO) + d * m) - Vector2(0, 7.95)).abs() - Vector2(0.56, 0.85) + Vector2.ONE * 0.50
			if Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) < 0.50: a = m
			else: b = m
		return a
	var rs: Array = range(45).map(func(i: int) -> float: return raio.call(Vector2.from_angle(TAU * i / 44.0)))
	te.grade(44, 8, true, func(i: int, k: int) -> Array:
		var d := Vector2.from_angle(TAU * i / 44.0); var fu := d * Vector2(0.13, 0.27); var rr: float = rs[i]; var b := d * rr
		var p: Vector2 = [fu, fu, fu.lerp(b, 0.5), b - d * 0.06, b - d * 0.015, b, b, b - d * 0.04, fu][k]
		return [Vector3(p.x, FURO + p.y, [N0, N1, N1 + 0.015, N1, N1 - 0.015, N1 - 0.045, N0 + 0.01, N0, N0][k]), Vector2(p.x * 1.3 + 20.0, p.y * 1.3), Vector2(2.0, rr - p.length())], true)
	te.grade(28, 8, true, func(i: int, k: int) -> Array:
		var d := Vector2.from_angle(TAU * i / 28.0); var g := TAU * k / 8.0; var c := d * Vector2(0.155, 0.295); var o := Vector2(cos(g) * 0.055, sin(g) * 0.04)
		return [Vector3(c.x + d.x * o.x, FURO + c.y + d.y * o.x, N1 + 0.012 + o.y), Vector2(i, k) * 0.1, Vector2(3.0, -1.0)])
	return te.malha()
static func _solto() -> ArrayMesh: ## as duas presilhas de tras, que a seguram no bagageiro, e o grampo da frente, onde o cadeado pendura
	var te := Tear.new()
	for l: float in [-1.0, 1.0]:
		te.fita(Pecas.fita([Vector3(2.5 * l, 5.30, -2.36), Vector3(2.5 * l, 5.95, -2.50), Vector3(2.5 * l, 6.55, -2.68), Vector3(2.5 * l, 6.76, -2.88), Vector3(2.5 * l, 6.45, -3.10), Vector3(2.5 * l, 5.2, -3.10), Vector3(2.5 * l, 3.9, -2.90), Vector3(2.5 * l, 3.1, -2.48)], 0.95, 0.13, Vector3.RIGHT, 30), 0.95)
		for x: float in [-0.22, 0.22]: te.botao(Vector3(2.5 * l + x, 5.75, -3.18), Vector3(0, 0.12, -1.0).normalized(), 0.13, 0.07)
	var zf := PROF + _barriga(Vector2(0, PROF), GRAMPO)
	var raio := func(d: Vector2) -> float: return minf(0.34 / maxf(absf(d.x), 0.001), 0.50 / maxf(absf(d.y), 0.001)) * lerpf(1.0, 0.86, pow(absf(sin(2.0 * d.angle())), 2.0))
	te.grade(32, 5, true, func(i: int, k: int) -> Array: # a chapinha do grampo
		var d := Vector2.from_angle(TAU * i / 32.0); var r: float = raio.call(d) * [1.02, 1.02, 0.97, 0.90, 0.5, 0.0][k]
		return [Vector3(d.x * r, GRAMPO + d.y * r, zf + [-0.06, 0.02, 0.05, 0.06, 0.065, 0.065][k]), Vector2(i, k) * 0.1, Vector2(3.0, -1.0)])
	var p := PackedVector3Array()
	p.append(Vector3(0, GRAMPO + 0.17, zf)); p.append(Vector3(0, GRAMPO + 0.17, 2.70)) # em pe, no plano y-z: o arco do cadeado passa de lado a lado
	for i in 11: var g := PI * i / 10.0; p.append(Vector3(0, GRAMPO + 0.17 * cos(g), 2.94 + 0.17 * sin(g)))
	p.append(Vector3(0, GRAMPO - 0.17, 2.70)); p.append(Vector3(0, GRAMPO - 0.17, zf))
	te.tubo(p, 0.065, Vector3.RIGHT, 3.0)
	for y: float in [-0.36, 0.36]: te.botao(Vector3(0, GRAMPO + y, zf + 0.05), Vector3.BACK, 0.075, 0.04)
	return te.malha()
