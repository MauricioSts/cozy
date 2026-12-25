class_name Varal extends MeshInstance3D
## O cordao de bandeirinhas da festa. Um pedaco so de barbante, com peso: puxado por uma ponta, ele se desenrola sozinho; preso nas duas, faz a barriga que o comprimento pedir.
## A do meio e recortada do bilhete da manha. As tres ultimas tem letras, e depois delas o barbante foi cortado: a outra metade foi com a Bia.
const N := 42
const COMP := 14.6
const QUANTAS := 9
const BILHETE := 4 ## qual delas e o bilhete
const TAM := Vector2(1.25, 1.60)
const VAO := 1.55 ## de uma ao meio da outra
const VARAO := Vector2(14.76, -6.74) ## altura e fundo do varao da cortina, onde ele se prende
const FRENTE := -6.28 ## a barriga dele passa na frente da cortina
var p := PackedVector3Array()
var preso: Array = [null, null] ## onde cada ponta esta segura, ou nada
var solto := false ## com vida propria: cai, balanca e se desenrola. Pendurado noutro dia, e so um desenho
var _q := PackedVector3Array()
var _b := PackedFloat32Array()
var _ar := PackedFloat32Array() ## um sopro em cada folha
var _s: ShaderMaterial
var _t := 0.0
static var _malha: ArrayMesh
static var _fio: StandardMaterial3D
func _init(im: Image = null) -> void:
	if _malha == null: _malha = _faz()
	mesh = _malha
	_s = Liquido.mat("varal", {"folhas": _folhas(im), "comp": COMP, "brisa": 0.4 if Salvo.op("reduzir") else 1.0})
	material_override = _s
	p.resize(N); _q.resize(N); _b.resize(QUANTAS); _b.fill(0.0); _ar.resize(QUANTAS); _ar.fill(0.0)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	set_meta("sem_corpo", true)
	enrola(Transform3D.IDENTITY)
static func onde(i: int) -> float: return (COMP - VAO * (QUANTAS - 1)) * 0.5 + VAO * i ## em que ponto do barbante a bandeirinha i foi colada
static func material_do_fio() -> StandardMaterial3D:
	if _fio == null:
		var im := Image.create_empty(16, 16, false, Image.FORMAT_RGB8) # duas pernas torcidas, uma mais clara do que a outra
		for y in 16:
			for x in 16:
				var w := fposmod((x + y * 2.0) / 8.0, 1.0)
				im.set_pixel(x, y, Color(0.70, 0.57, 0.39).lerp(Color(0.93, 0.86, 0.72), clampf(sin(PI * w) * 1.3, 0.0, 1.0)))
		im.generate_mipmaps()
		_fio = StandardMaterial3D.new()
		_fio.albedo_texture = ImageTexture.create_from_image(im); _fio.uv1_scale = Vector3(1.0, 3.0, 1.0); _fio.roughness = 0.95; _fio.metallic_specular = 0.2
	return _fio
static func _faz() -> ArrayMesh:
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var u2 := PackedVector2Array()
	var idx := PackedInt32Array()
	const A := 200
	const L := 7
	for i in A + 1:
		for k in L + 1: u.append(Vector2(float(i) / A, float(k) / L)); u2.append(Vector2(-1, 0)); v.append(Vector3(0, 0, 0))
	for i in A:
		for k in L:
			var q := i * (L + 1) + k
			idx.append_array([q, q + L + 1, q + 1, q + 1, q + L + 1, q + L + 2])
	var ys: Array = [-1.24, -1.0, -0.75, -0.5, -0.25] # a dobra por cima do fio
	const B := 12
	const C := 10
	for f in QUANTAS:
		var base := v.size()
		for y in ys.size() + B + 1:
			for x in C + 1:
				var k := float(x) / C - 0.5
				var fundo := TAM.y - 0.46 * (1.0 - absf(k) * 2.0) # o corte em V
				u.append(Vector2(k * TAM.x, ys[y] if y < ys.size() else fundo * (y - ys.size()) / B)); u2.append(Vector2(f, onde(f) / COMP)); v.append(Vector3.ZERO)
		for y in ys.size() + B:
			for x in C:
				var q := base + y * (C + 1) + x
				idx.append_array([q, q + 1, q + C + 1, q + 1, q + C + 2, q + C + 1])
	var m := []
	m.resize(Mesh.ARRAY_MAX)
	var nm := PackedVector3Array(); nm.resize(v.size()); nm.fill(Vector3.BACK)
	m[Mesh.ARRAY_VERTEX] = v; m[Mesh.ARRAY_NORMAL] = nm; m[Mesh.ARRAY_TEX_UV] = u; m[Mesh.ARRAY_TEX_UV2] = u2; m[Mesh.ARRAY_INDEX] = idx
	var r := ArrayMesh.new()
	r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m)
	return r
## o bilhete da manha e as tres letras, lado a lado
static func _folhas(im: Image) -> ImageTexture:
	const T := Vector2i(200, 256)
	var a := Image.create_empty(T.x * 4, T.y, false, Image.FORMAT_RGBA8)
	a.fill(Color(0.26, 0.14, 0.10, 0.0))
	var b := Image.create_empty(T.x, T.y, false, Image.FORMAT_RGBA8)
	b.fill(Etapas.PAPEIS[0])
	if im:
		b = im.duplicate()
		if b.is_compressed(): b.decompress()
		b.convert(Image.FORMAT_RGBA8); b.clear_mipmaps()
		var w := b.get_width()
		b = b.get_region(Rect2i(int(w * 0.09), 0, int(w * 0.82), b.get_height())) # a folha era quadrada, e a bandeirinha e mais alta do que larga
		b.resize(T.x, T.y, Image.INTERPOLATE_LANCZOS)
	a.blit_rect(b, Rect2i(Vector2i.ZERO, T), Vector2i.ZERO)
	var x := TranslationServer.translate("VARAL_LETRAS") as String
	for i in mini(3, x.length()):
		Letra.escreve(a, x[i], Vector2(T.x * (i + 1) + 46, 62), Vector2(108, 118), Color(0.24, 0.13, 0.10), 9.0, 0.4)
	a.generate_mipmaps()
	return ImageTexture.create_from_image(a)
func _manda() -> void:
	_s.set_shader_parameter("p", p)
	_s.set_shader_parameter("balanco", _b)
	var cx := AABB(p[0], Vector3.ZERO)
	for x in p: cx = cx.expand(x)
	set_meta("aabb", AABB(cx.position - Vector3(0.1, minf(1.5, maxf(0.05, cx.position.y)), 0.1), cx.size + Vector3(0.2, minf(1.5, maxf(0.05, cx.position.y)) + 0.1, 0.2)))
	custom_aabb = cx.grow(1.8)
# ---------------------------------------------------------------- parado
## dobrado em sanfona, com o bilhete por cima. Em t: x = para o lado, -y = para onde as folhas pendem, z = para quem olha
func enrola(t: Transform3D) -> void:
	for k in N:
		var s := COMP * k / (N - 1)
		var i := clampi(roundi((s - onde(0)) / VAO), 0, QUANTAS - 1)
		var a := s - onde(i)
		var ang := (i - BILHETE) * 0.17 if i != BILHETE else 0.0
		var z := 0.018 * (QUANTAS - absi(i - BILHETE)) # a do bilhete na frente, as outras aos pares atras dela
		p[k] = t * Vector3(a * cos(ang) * (1.0 if i % 2 == 0 else -1.0), a * sin(ang) * (1.0 if i % 2 == 0 else -1.0) - 0.05 * absf(i - BILHETE), z)
	_q = p.duplicate()
	_manda()
## a curva de um fio preso em dois lugares da mesma altura
static func catenaria(x0: float, x1: float) -> PackedVector3Array:
	var r := PackedVector3Array()
	r.resize(N)
	var d := x1 - x0
	var lo := 0.15
	var hi := 4000.0
	for i in 60: # quanto mais aberta a curva, menor o comprimento
		var a := sqrt(lo * hi)
		if 2.0 * a * sinh(minf(d / (2.0 * a), 40.0)) > COMP: lo = a
		else: hi = a
	var alto := lo * (sqrt(1.0 + pow(COMP / (2.0 * lo), 2.0)) - 1.0)
	for k in N:
		var s := COMP * (float(k) / (N - 1) - 0.5)
		var u := float(k) / (N - 1)
		var z := lerpf(VARAO.y, FRENTE, smoothstep(0.0, 0.055, u) * smoothstep(1.0, 0.945, u))
		r[k] = Vector3((x0 + x1) * 0.5 + lo * asinh(s / lo), VARAO.x - alto + lo * (sqrt(1.0 + pow(s / lo, 2.0)) - 1.0), z)
	return r
func pendura(x0: float, x1: float) -> void: ## como ficou naquela noite
	p = catenaria(x0, x1); _q = p.duplicate()
	preso = [p[0], p[N - 1]]
	_manda()
	_lacos(x0, x1)
func _lacos(x0: float, x1: float) -> void: ## as duas pontas dao a volta no varao
	for x: float in [x0, x1]: laco(x)
func laco(x: float) -> Node3D:
	var pts := PackedVector3Array()
	for i in 25:
		var a := TAU * i / 12.0
		pts.append(Vector3(x - 0.05 + 0.10 * i / 24.0, VARAO.x + 0.05 + 0.135 * cos(a), -6.89 + 0.135 * sin(a)))
	pts.append(Vector3(x, VARAO.x, VARAO.y))
	var n := MeshInstance3D.new()
	n.mesh = Etapas.tubo(pts, 0.036); n.material_override = material_do_fio(); n.set_meta("sem_corpo", true)
	add_child(n)
	return n
# ---------------------------------------------------------------- com vida
func ponta(k: int) -> Vector3: return p[0 if k == 0 else N - 1]
## a que distancia o olhar passa pelo barbante ou por uma das folhas, ou -1
func sobre(o: Vector3, d: Vector3, folga: float) -> float:
	var r := -1.0
	for i in N + QUANTAS:
		var q := global_transform * p[i if i < N else roundi(onde(i - N) / COMP * (N - 1))]
		if i >= N: # o meio da folha, em pe ou deitada
			var cai := clampf(q.y - _chao, 0.0, TAM.y)
			q += Vector3(0, -cai, sqrt(TAM.y * TAM.y - cai * cai)) * 0.5
		var x := (q - o).dot(d)
		if x > 0.0 and (o + d * x).distance_to(q) < folga + (0.10 if i < N else 0.62) and (r < 0.0 or x < r): r = x
	return r
var _chao := -100.0
func assenta() -> void: _chao = 0.03; _s.set_shader_parameter("chao", _chao) ## perto do balcao, a folha deita nele em vez de atravessar
func acorda() -> void: ## as contas sao todas em lugares do mundo
	solto = true
	assenta()
func sopra(i: int) -> void: _ar[i] = 0.75
func anda(dt: float) -> void:
	_t += dt
	const PASSO := COMP / (N - 1)
	var h := minf(dt, 0.033) * 0.5
	for vez in 2:
		for i in N:
			var a := p[i]
			p[i] = a + ((a - _q[i]) * 0.982).limit_length(34.0 * h) + Vector3(0, -34.0 * h * h, 0) # papel no ar: nada nele corre mais do que isso
			_q[i] = a
		for it in 14:
			if preso[0] != null: p[0] = preso[0]
			if preso[1] != null: p[N - 1] = preso[1]
			for i in N - 1:
				var d := p[i + 1] - p[i]
				var l := d.length()
				var c := d * (0.5 * (l - PASSO) / maxf(l, 0.0001))
				p[i] += c; p[i + 1] -= c
		for i in N:
			var x := p[i]
			if x.y < 0.045: # deitado no balcao, ele para
				x.y = 0.045; _q[i] = _q[i].lerp(x, 0.6)
			var beira := smoothstep(0.0, 2.2, minf(i, N - 1 - i)) if preso[0] != null else 1.0
			var z := lerpf(VARAO.y, FRENTE, beira) if x.y > 3.0 else -7.6 # na frente da cortina e do peitoril
			if x.z < z: x.z = lerpf(x.z, z, 0.5)
			p[i] = x
		if preso[0] != null: p[0] = preso[0]
		if preso[1] != null: p[N - 1] = preso[1]
	for f in QUANTAS: # o papel bate no ar
		var i := roundi(onde(f) / COMP * (N - 1))
		var v := (p[i] - _q[i]) / maxf(h, 0.0001)
		var alvo := clampf(-v.z * 0.10, -0.6, 0.6) + clampf(v.length() * 0.05, 0.0, 0.65) * sin(_t * 9.0 + f * 2.1) + _ar[f]
		_ar[f] *= exp(-dt * 3.4)
		_b[f] = lerpf(_b[f], alvo, 1.0 - exp(-dt * 9.0))
	_manda()
func parado() -> bool:
	for i in range(0, N, 5):
		if p[i].distance_to(_q[i]) > 0.004: return false
	return true
