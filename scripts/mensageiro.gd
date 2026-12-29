class_name Mensageiro extends Node3D
## O mensageiro dos ventos que ela fez na escola: cinco canos num disco de madeira, um badalo no meio e, embaixo, a vela, que e o bilhete da manha. E o papel que pega o vento:
## ele puxa o badalo, e o badalo, ao encostar num cano, toca a nota dele. A origem e onde o gancho abraca o varao; o braco de arame traz tudo para a frente, para nao bater nas bandeirinhas.
## Oito pendulos, contas simples. Parado, sem vento e sem mao, dorme e nao custa nada.
signal tocou(i: int, forca: float)
const CANO: Array[float] = [2.60, 2.35, 2.10, 1.90, 1.70]
const BRACO := Vector3(0, -0.22, 1.80) ## da origem ate a ponta do gancho
const CORDA := 0.62 ## da ponta do gancho ao disco
const ROSCA := 0.62 ## raio em que os furos do disco estao
const FIO := 0.42 ## do alto do disco ao alto de cada cano
const BADALO := 1.48 ## do alto do disco ao badalo
const VELA := 3.32 ## do alto do disco ao alto da vela
const FOLHA := Vector2(1.5, 1.5)
const TOCA := 0.36 + 0.11 ## a esta distancia, badalo e cano se encostam
const G := 62.0 ## gravidade mansa: com a de verdade, no tamanho dele, seria um tremelique
var vento := 0.0: ## 0 a 1. As rajadas sao dele
	set(v): vento = v; if v > 0.0: set_process(true)
var na_mao := false: ## a mao o leva pelo gancho
	set(v): na_mao = v; set_process(true)
var juntos := 0.0: ## 1 = recolhido, chato e de canos paralelos, como vem na bolsa
	set(v): juntos = clampf(v, 0.0, 1.0); _poe(); _mede(); set_process(true)
var _peca: Array[Node3D] = [] ## 0 disco, 1 a 5 canos, 6 badalo, 7 vela
var _fios: Array[Node3D] = [] ## o cordao de cada um, que encolhe quando ele vem recolhido
var _gancho: Node3D
var _papel: ShaderMaterial
var _a := PackedVector2Array() ## inclinacao de cada pendulo, para x e para z
var _v := PackedVector2Array()
var _tor := 0.0 ## a vela gira no fio
var _vtor := 0.0
var _onde := Vector3.INF
var _vel := Vector3.ZERO
var _mudo := PackedFloat32Array([0, 0, 0, 0, 0])
var _t := randf() * 60.0
var _calmo := 0.0
func _init(bilhete: Image = null) -> void:
	_a.resize(8); _v.resize(8)
	_gancho = _faz_gancho(); add_child(_gancho)
	var barbante := Varal.material_do_fio()
	for i in 8:
		var n := Node3D.new(); add_child(n); _peca.append(n)
		var x: Node3D = _folha(bilhete) if i == 7 else _modelo("mensageiro_disco" if i == 0 else "mensageiro_badalo" if i == 6 else "mensageiro_tubo%d" % (i - 1))
		n.add_child(x)
		if i == 7: _papel = (x as MeshInstance3D).material_override
		var c: float = [CORDA, FIO - 0.10, FIO - 0.10, FIO - 0.10, FIO - 0.10, FIO - 0.10, BADALO - 0.12, VELA - BADALO + 0.10][i]
		var f := MeshInstance3D.new(); var y := CylinderMesh.new(); y.top_radius = 0.021; y.bottom_radius = 0.021; y.height = 1.0; y.radial_segments = 5; y.rings = 0; y.cap_top = false; y.cap_bottom = false
		f.mesh = y; f.material_override = barbante; f.scale.y = c; f.position.y = c * 0.5; f.set_meta("c", c); n.add_child(f); _fios.append(f)
	_mede(); set_meta("sem_corpo", true)
	set_notify_transform(true)
	_poe()
func _mede() -> void: ## a caixa dele: comprida e la na frente quando pende, curta e chata quando vem recolhido
	var j := smoothstep(0.0, 1.0, juntos); var a := Vector3(-0.95, -5.75, 0.80).lerp(Vector3(-0.86, -4.85, -0.08), j)
	set_meta("aabb", AABB(a, Vector3(0.95, 0.10, 2.75).lerp(Vector3(0.86, 0.35, 0.72), j) - a))
func _notification(q: int) -> void: if q == NOTIFICATION_TRANSFORM_CHANGED: set_process(true)
# ---------------------------------------------------------------- o que o move
func sopra(forca: float) -> void: ## um sopro so, da janela para dentro
	var k := forca * (0.2 if Salvo.op("reduzir") else 1.0)
	_v[7] += Vector2(randf_range(-0.6, 0.6), 3.4) * k; _v[6] += Vector2(randf_range(-0.2, 0.2), 0.8) * k; _vtor += randf_range(-4.0, 4.0) * k; set_process(true)
func mexe(p: Vector3, v: Vector3) -> void: ## a mao passou em p (global), com velocidade v: empurra os canos daquele lado, ou a vela
	var l := to_local(p); var w := (global_basis.inverse() * v).limit_length(14.0) * (0.25 if Salvo.op("reduzir") else 1.0); var foi := false
	var d := BRACO + Vector3(_a[0].x * CORDA, -CORDA, _a[0].y * CORDA)
	for i in 5:
		var h := _furo(i); var y := d.y - FIO
		if l.y > y + 0.3 or l.y < y - CANO[i] - 0.3: continue
		var x := d.x + h.x + _a[i + 1].x * (d.y - l.y)
		var k := clampf(1.0 - absf(l.x - x) / 0.45, 0.0, 1.0) * (0.75 + 0.4 * h.y / ROSCA)
		if k > 0.0: _v[i + 1] += Vector2(w.x, w.z + absf(w.x) * 0.08 * signf(h.y + 0.1)) * k * 0.13; foi = true
	if l.y < d.y - VELA + 0.2 and l.y > d.y - VELA - FOLHA.y - 0.2 and absf(l.x - d.x - _a[7].x * VELA) < FOLHA.x * 0.5 + 0.2:
		_v[7] += Vector2(w.x, w.z) * 0.05; _vtor += w.x * 0.10; foi = true
	if foi: set_process(true)
static func _furo(i: int) -> Vector2: return Vector2(sin(TAU * i / 5.0), cos(TAU * i / 5.0)) * ROSCA ## x e z do furo i: o primeiro em +z
func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	var manso: bool = Salvo.op("reduzir")
	var p := global_position; var vel := (p - _onde) / maxf(dt, 0.001) if _onde != Vector3.INF else Vector3.ZERO
	var andou := vel != Vector3.ZERO or _vel != Vector3.ZERO
	var b := global_basis.inverse(); var ac := (b * (vel - _vel) / maxf(dt, 0.001)).limit_length(90.0) * (0.15 if manso else 1.0)
	_onde = p; _vel = vel
	if juntos >= 1.0: # recolhido, vai como uma coisa so
		for i in 8: _a[i] = Vector2.ZERO; _v[i] = Vector2.ZERO
		_papel.set_shader_parameter("bate", 0.0); _papel.set_shader_parameter("curva", 0.0)
		if not andou: set_process(false)
		return
	_t += dt
	# rajada: com pouco vento, quase nada e de vez em quando um sopro; com muito, sopra sempre e as vezes mais
	var n := 0.5 + 0.5 * (0.6 * sin(_t * 0.83) + 0.4 * sin(_t * 1.91 + 1.3) * sin(_t * 0.31 + 0.4))
	var sopro := sqrt(vento) * lerpf(2.6 * pow(n, 5.0), 0.35 + 0.65 * n, sqrt(vento)) * (0.10 if manso else 1.0)
	var rumo := 1.9 * sin(_t * 0.47) + 1.1 * sin(_t * 1.37 + 0.8) # ele rodopia no vao da janela, e assim os cinco canos tem a sua vez
	var ar := Vector2(sin(rumo), cos(rumo)) * sopro * (26.0 + 5.0 * sin(_t * 7.3))
	var ps := clampi(ceili(dt / 0.009), 1, 6); var h := dt / ps
	var a0 := Vector2(-ac.x, -ac.z)
	for q in ps:
		var ad := (a0 - _a[0] * G) / 1.5 - _v[0] * 1.6 - (_a[0] - _a[7]) * 0.8
		_v[0] += ad * h; _a[0] = (_a[0] + _v[0] * h).limit_length(0.7)
		var pux := a0 - ad * CORDA # o disco andou, e o que pende dele ficou
		for i in range(1, 6):
			var l := FIO + CANO[i - 1] * 0.62
			_v[i] += ((pux - _a[i] * G + ar * 0.05) / l - _v[i] * 0.9) * h; _a[i] = (_a[i] + _v[i] * h).limit_length(0.8)
		_v[6] += ((pux - _a[6] * G) / BADALO + (_a[7] - _a[6]) * 34.0 - _v[6] * 1.1) * h; _a[6] = (_a[6] + _v[6] * h).limit_length(0.8)
		_v[7] += ((pux - _a[7] * G + ar) / 2.6 - _v[7] * 1.9) * h; _a[7] = (_a[7] + _v[7] * h).limit_length(0.95)
		_vtor += (-_tor * 7.0 - _vtor * 1.3 + sopro * 16.0 * sin(_t * 2.9 + 3.0 * sin(_t * 0.7))) * h; _tor = clampf(_tor + _vtor * h, -1.3, 1.3)
		_encosta()
	for i in 5: _mudo[i] = maxf(0.0, _mudo[i] - dt)
	_papel.set_shader_parameter("bate", clampf(sopro * 1.1 + _v[7].length() * 0.10, 0.0, 1.0) if sopro > 0.002 or _v[7].length() > 0.02 else 0.0)
	_papel.set_shader_parameter("curva", clampf(ar.y * 0.012 - _v[7].y * 0.05, -0.30, 0.42))
	_poe()
	var agito := absf(_vtor) + absf(_tor) * 2.0
	for i in 8: agito += _v[i].length() + _a[i].length() * 3.0
	_calmo = _calmo + dt if agito < 0.05 and not andou and vento <= 0.0 else 0.0
	if _calmo > 0.3: _calmo = 0.0; _papel.set_shader_parameter("bate", 0.0); _papel.set_shader_parameter("curva", 0.0); set_process(false)
func _encosta() -> void: ## badalo com cano, e cano com o vizinho
	var pb := _a[6] * BADALO
	for i in 5:
		var braco := BADALO - 0.16; var d := pb - _furo(i) - _a[i + 1] * braco
		var l := d.length()
		if l < TOCA and l > 0.001:
			var n := d / l; var vr := (_v[6] * BADALO - _v[i + 1] * braco).dot(n)
			_a[6] += n * (TOCA - l) * 0.35 / BADALO; _a[i + 1] -= n * (TOCA - l) * 0.65 / braco
			if vr < 0.0: _v[6] -= n * vr * 0.85 / BADALO; _v[i + 1] += n * vr * 0.95 / braco; _bate(i, -vr)
			pb = _a[6] * BADALO
		var k := (i + 1) % 5; var m := 1.3 # os dois canos no meio da altura
		var e := _furo(i) + _a[i + 1] * m - _furo(k) - _a[k + 1] * m; var le := e.length()
		if le < 0.225 and le > 0.001:
			var u := e / le; var ve := (_v[i + 1] - _v[k + 1]).dot(u) * m
			_a[i + 1] += u * (0.225 - le) * 0.5 / m; _a[k + 1] -= u * (0.225 - le) * 0.5 / m
			if ve < 0.0: _v[i + 1] -= u * ve * 0.8 / m; _v[k + 1] += u * ve * 0.8 / m; _bate(i, -ve * 0.7); _bate(k, -ve * 0.5)
func _bate(i: int, v: float) -> void:
	if v < 0.10 or _mudo[i] > 0.0 or juntos > 0.5: return
	_mudo[i] = 0.13
	var f := clampf(v / 2.6, 0.06, 1.0)
	tocou.emit(i, f); _canta(i, 0.18 + 0.82 * f)
func _canta(i: int, vol: float) -> void: ## os cinco canos sao variacoes de um som so (tubo_0 a tubo_4): aqui cada um escolhe o seu
	if not is_inside_tree() or not Som.ligado: return
	var l: Array = Som._var.get("tubo", [])
	if i < l.size(): Som._dispara("tubo%d" % i, l[i], vol, 1.0, "Efeitos")
# ---------------------------------------------------------------- a forma
static func _tomba(a: Vector2) -> Basis: return Basis(Quaternion(Vector3.DOWN, Vector3(a.x, -1.0, a.y).normalized())) ## de pe para a inclinacao a
func _poe() -> void:
	if _peca.size() < 8: return
	var j := smoothstep(0.0, 1.0, juntos)
	var bd := _tomba(_a[0] * 0.55); var d := BRACO + _tomba(_a[0]) * Vector3(0, -CORDA, 0)
	var t: Array[Transform3D] = [Transform3D(bd, d)]
	for i in 5:
		var h := _furo(i); var b := _tomba(_a[i + 1])
		t.append(Transform3D(b, d + bd * Vector3(h.x, -0.13, h.y) + b * Vector3(0, 0.13 - FIO, 0)))
	var bb := _tomba(_a[6]); t.append(Transform3D(bb, d + bb * Vector3(0, -BADALO, 0)))
	var pv := d + bb * Vector3(0, -BADALO, 0) + _tomba(_a[7]) * Vector3(0, BADALO - VELA, 0)
	t.append(Transform3D(_tomba(_a[7]) * Basis(Vector3.UP, _tor), pv))
	if j > 0.0: # recolhido: chato, com z para quem olha
		var plano := _chato()
		for i in 8: t[i] = t[i].interpolate_with(plano[i], j)
	for i in 8:
		_peca[i].transform = t[i]
		var f := _fios[i]; var c: float = lerpf(f.get_meta("c"), 0.24, j); f.scale.y = c; f.position.y = c * 0.5
	_gancho.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * j), Vector3(0, 0, 0.30 * j))
static func _chato() -> Array[Transform3D]:
	var r: Array[Transform3D] = [Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, -2.05, 0.16))]
	for i in 5: r.append(Transform3D(Basis(Vector3.BACK, 0.02 * (i - 2)), Vector3((i - 2) * 0.24, -2.30 - 0.05 * (i % 2), 0.28)))
	r.append(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.04, -2.78, 0.47)))
	r.append(Transform3D(Basis(Vector3.BACK, 0.07), Vector3(0.02, -3.22, 0.50)))
	return r
## a que distancia o olhar passa por ele, ou -1. A caixa inteira taparia a janela: aqui valem o cordao, o disco, cada cano e a folha
func sobre(o: Vector3, d: Vector3, folga: float) -> float:
	var t := global_transform; var r := -1.0
	var l: Array = [[Vector3.ZERO, BRACO, 0.06], [BRACO, _peca[0].position, 0.04], [_peca[0].transform * Vector3(-0.5, -0.08, 0), _peca[0].transform * Vector3(0.5, -0.08, 0), 0.34],
		[_peca[6].position, _peca[7].position, 0.04], [_peca[7].transform * Vector3(0, -0.5, 0), _peca[7].transform * Vector3(0, -FOLHA.y + 0.5, 0), 0.62]]
	for i in 5: l.append([_peca[i + 1].position, _peca[i + 1].transform * Vector3(0, -CANO[i], 0), 0.11])
	for s: Array in l:
		var a: Vector3 = t * (s[0] as Vector3); var ab: Vector3 = t * (s[1] as Vector3) - a; var ao := o - a
		var e := ab.dot(ab); var f := ab.dot(d); var g := ab.dot(ao); var c := d.dot(ao); var q := e - f * f
		var u := clampf((g - f * c) / q, 0.0, 1.0) if q > 1e-6 else 0.0
		var x := maxf(0.0, f * u - c)
		if (o + d * x).distance_to(a + ab * u) < folga + (s[2] as float) and (r < 0.0 or x < r): r = x
	return r
# ---------------------------------------------------------------- as pecas
static func _folha(im: Image) -> Node3D:
	const T := 512
	var b := Image.create_empty(T, T, false, Image.FORMAT_RGBA8)
	b.fill(Etapas.PAPEIS[0])
	if im:
		b = im.duplicate()
		if b.is_compressed(): b.decompress()
		b.convert(Image.FORMAT_RGBA8); b.clear_mipmaps()
		if b.get_width() > T: b.resize(T, T, Image.INTERPOLATE_LANCZOS)
	b.generate_mipmaps()
	var n := MeshInstance3D.new()
	n.mesh = Papelaria.chapa(FOLHA, 0.06); n.extra_cull_margin = 0.6
	n.material_override = Liquido.mat("vela", {"t": ImageTexture.create_from_image(b), "tam": FOLHA})
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	n.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.13 - FOLHA.y * 0.5, 0)) # em pe, pendurada pelo furo
	return n
func _faz_gancho() -> Node3D: ## uma argola de arame em volta do varao e um braco que desce para a frente e enrola na ponta
	var r := Node3D.new()
	var p := PackedVector3Array()
	for i in 17: var g := -1.9 + TAU * 0.86 * i / 16.0; p.append(Vector3(0, 0.05 + 0.155 * sin(g), -0.15 + 0.155 * cos(g)))
	p.reverse()
	var de := p[-1]
	for i in range(1, 15):
		var u := i / 14.0
		p.append(Vector3(0, lerpf(de.y, BRACO.y - 0.02, u) - 0.20 * sin(PI * u) * (1.0 - u * 0.4), lerpf(de.z, BRACO.z - 0.04, u)))
	for i in range(1, 9): var g := -PI * 0.5 + PI * 1.15 * i / 8.0; p.append(BRACO + Vector3(0, 0.09 + 0.11 * sin(g), -0.02 + 0.11 * cos(g)))
	var m := MeshInstance3D.new(); m.mesh = Etapas.tubo(p, 0.045)
	var s := Pecas.fosco(Color(0.60, 0.44, 0.22), 0.42); s.metallic = 0.75; m.material_override = s
	r.add_child(m)
	return r
static func _modelo(nome: String) -> Node3D:
	if ResourceLoader.exists("res://arte/%s.glb" % nome): return Pecas.criar(nome)
	var m := MeshInstance3D.new(); var y := CylinderMesh.new(); y.radial_segments = 24; m.mesh = y # enquanto a peca do Blender nao chega
	var r := Node3D.new(); r.add_child(m)
	if nome == "mensageiro_disco": y.top_radius = 0.83; y.bottom_radius = 0.85; y.height = 0.16; m.position.y = -0.08; m.material_override = Pecas.fosco(Color(0.62, 0.40, 0.22), 0.7)
	elif nome == "mensageiro_badalo": y.top_radius = 0.36; y.bottom_radius = 0.36; y.height = 0.14; m.material_override = Pecas.fosco(Color(0.55, 0.34, 0.18), 0.7)
	else:
		var c := CANO[int(nome.right(1))]; y.top_radius = 0.11; y.bottom_radius = 0.11; y.height = c; m.position.y = -c * 0.5
		var s := Pecas.fosco(Color(0.80, 0.82, 0.84), 0.28); s.metallic = 0.85; m.material_override = s
	return r
