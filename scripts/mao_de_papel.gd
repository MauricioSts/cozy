class_name MaoDePapel extends Node3D
## A mao dela, riscada em volta e recortada numa folha de caderno. Fechada, cada dedo dobra sobre a palma; aberta, mostra o que tem escrito.
## Quem olha ve a palma: o polegar fica a direita. -z = para onde os dedos apontam.
const DEDOS := [ ## raiz, rumo (0 = para o fundo, positivo = para a direita), meia largura, comprimento. Do mindinho ao polegar
	[Vector2(-0.80, -0.50), -0.30, 0.215, 1.02], [Vector2(-0.31, -0.71), -0.09, 0.240, 1.42], [Vector2(0.23, -0.75), 0.05, 0.245, 1.56], [Vector2(0.74, -0.60), 0.22, 0.235, 1.36], [Vector2(0.99, 0.10), 1.02, 0.250, 0.98]]
const ORDEM := [4, 0, 1, 3, 2] ## em que ordem eles se dobraram: o ultimo fica por cima. Para abrir, do ultimo para o primeiro
const PALMA := [Vector2(0.60, 0.89), Vector2(0.36, 0.90), Vector2(-0.36, 0.90), Vector2(-0.60, 0.88), Vector2(-0.74, 0.74), Vector2(-0.90, 0.40), Vector2(-1.01, 0.02), Vector2(-1.02, -0.26)] ## o punho e o lado do mindinho
const ESP := 0.012
var dobra := PackedFloat32Array([1.0, 1.0, 1.0, 1.0, 1.0]) ## 1 = dobrado sobre a palma, 0 = esticado
var recheio := 1.0 ## tem alguma coisa la dentro: os dedos nao encostam na palma
var _dedo: Array[MeshInstance3D] = []
var _s: ShaderMaterial
var adesivo: Node3D
var laco: Node3D
var carta: MeshInstance3D
static var _palma_feita: Mesh
func _init(fechada := true, amassada := 0.0) -> void:
	_s = Liquido.mat("mao_papel", {"amassada": amassada})
	if _palma_feita == null: _palma_feita = _palma()
	var p := MeshInstance3D.new()
	p.mesh = _palma_feita; p.material_override = _s; p.position.y = 0.012
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	add_child(p)
	for i in 5:
		var d := MeshInstance3D.new()
		d.mesh = ArrayMesh.new(); d.material_override = _s
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		add_child(d); _dedo.append(d)
		if not fechada: dobra[i] = 0.0
		refaz(i)
	_caixa()
func _caixa() -> void: ## o tamanho dela, para a mao e para a sombra
	var alto := 0.0
	for x in dobra: alto = maxf(alto, x)
	set_meta("aabb", AABB(Vector3(-1.15, 0, -0.90), Vector3(2.32, 0.36, 1.80)) if alto > 0.9 else AABB(Vector3(-1.4, 0, -2.4), Vector3(3.3, 0.36, 3.3)))
static func _raiz(i: int) -> Array: ## os dois cantos da raiz do dedo i, da esquerda para a direita
	var lado := Vector2(cos(DEDOS[i][1]), sin(DEDOS[i][1])) * (DEDOS[i][2] as float)
	return [DEDOS[i][0] - lado, DEDOS[i][0] + lado]
static func _palma() -> Mesh: ## um leque de aneis em volta do meio. COLOR.r = 0 na beira recortada, 1 longe dela
	var o: Array = [] # [ponto, beira recortada?]
	for p: Vector2 in PALMA: o.append([p, true])
	for i in 4:
		var r := _raiz(i)
		if i > 0: # a pele entre dois dedos e um arco
			var a: Vector2 = o[-1][0]
			var b: Vector2 = r[0]
			for k in range(1, 4): var t := k / 4.0; o.append([a.lerp(b, t) + Vector2(0, 0.10) * 4.0 * t * (1.0 - t), true])
		o.append([r[0], true])
		for k in range(1, 6): o.append([(r[0] as Vector2).lerp(r[1], k / 6.0), false])
		o.append([r[1], true])
	var t4 := _raiz(4)
	for p: Vector2 in [Vector2(1.03, -0.36), Vector2(0.98, -0.20)]: o.append([p, true])
	o.append([t4[0], true])
	for k in range(1, 6): o.append([(t4[0] as Vector2).lerp(t4[1], k / 6.0), false])
	o.append([t4[1], true])
	for p: Vector2 in [Vector2(1.02, 0.46), Vector2(0.86, 0.72)]: o.append([p, true])
	o.append(o[0])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const MEIO := Vector2(0.0, 0.12)
	const ANEIS := [0.0, 0.35, 0.65, 0.85, 0.93, 1.0]
	for e: float in ANEIS:
		for x: Array in o:
			var p := MEIO.lerp(x[0], e)
			st.set_color(Color(clampf((1.0 - e) * (x[0] as Vector2).distance_to(MEIO) / 0.12, 0.0, 1.0) if x[1] else 1.0, 0, 0))
			st.set_uv(p); st.add_vertex(Vector3(p.x, 0, p.y))
	return Pecas.tece(st, ANEIS.size() - 1, o.size() - 1)
func refaz(i: int) -> void: ## o papel dobra em curva na raiz, e nao em quina
	var raiz: Vector2 = DEDOS[i][0]
	var a0: float = DEDOS[i][1]
	var hw: float = DEDOS[i][2]
	var comp: float = DEDOS[i][3]
	var k := dobra[i]
	var ang := k * PI * 0.985
	var r := 0.055 + 0.022 * ORDEM.find(i) + 0.045 * recheio
	var frente := Vector2(sin(a0), -cos(a0))
	var lado := Vector2(cos(a0), sin(a0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const A := 26
	const L := [-1.0, -0.86, -0.72, -0.40, 0.0, 0.40, 0.72, 0.86, 1.0]
	for n in A + 1:
		var s := comp * (1.0 - pow(1.0 - float(n) / A, 1.35)) # mais pontos na raiz, onde ele dobra... e na ponta redonda
		var falta := comp - s
		var w := hw * (1.0 + 0.05 * sin(PI * s / comp)) * (sqrt(maxf(0.0, 1.0 - pow(1.0 - falta / hw, 2.0))) if falta < hw else 1.0)
		var b := minf(s / r, ang)
		var reto := maxf(0.0, s - ang * r)
		var u := r * sin(b) + reto * cos(ang)
		var y := r * (1.0 - cos(b)) + reto * sin(ang)
		for v: float in L:
			var f := raiz + frente * s + lado * v * w # onde este ponto estava na folha
			var p := raiz + frente * u + lado * v * w
			st.set_color(Color(clampf(minf((1.0 - absf(v)) * w, falta) / 0.12, 0.0, 1.0), 0, 0))
			st.set_uv(f); st.add_vertex(Vector3(p.x, y + 0.012 + 0.0015 * i, p.y))
	var am: ArrayMesh = _dedo[i].mesh
	am.clear_surfaces()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, Pecas.tece(st, A, L.size() - 1).surface_get_arrays(0))
func estica(i: int, k: float) -> void:
	dobra[i] = k
	refaz(i)
	_caixa()
func ponta(i: int) -> Vector3: ## o meio do dedo i, onde quer que ele esteja: a mao puxa por ai
	var a0: float = DEDOS[i][1]
	var ang := dobra[i] * PI
	var s: float = DEDOS[i][3] * 0.7
	var p: Vector2 = DEDOS[i][0] + Vector2(sin(a0), -cos(a0)) * s * cos(ang)
	return to_global(Vector3(p.x, 0.12 + s * sin(ang), p.y))
func gruda() -> void: ## o adesivo que segura os cinco dedos
	adesivo = Pecas.placa(load("res://arte/ad_estrela.png"), Vector2(0.86, 0.86))
	adesivo.position = Vector3(0.12, 0.345, -0.02); adesivo.rotation.y = -0.2; adesivo.set_meta("sem_corpo", true)
	add_child(adesivo)
func amarra() -> void: ## de volta, vem com um pedaco do barbante das bandeirinhas em volta
	laco = Node3D.new()
	laco.set_meta("sem_corpo", true)
	add_child(laco)
	var mt := Varal.material_do_fio()
	var volta_ := PackedVector3Array()
	for i in 41:
		var a := TAU * i / 40.0
		volta_.append(Vector3(0.12 + 0.02 * sin(a * 2.0), 0.18 + 0.20 * signf(cos(a)) * pow(absf(cos(a)), 0.45), 0.0 + 0.93 * signf(sin(a)) * pow(absf(sin(a)), 0.45)))
	var curvas: Array = [volta_]
	for l: float in [-1.0, 1.0]: # as duas orelhas do laco e as duas pontas
		var o := PackedVector3Array()
		for i in 21:
			var t := i / 20.0
			o.append(Vector3(0.12 + l * 0.52 * sin(PI * t), 0.40 + 0.05 * sin(PI * t), -0.02 + 0.20 * sin(TAU * t)))
		curvas.append(o)
		var q := PackedVector3Array()
		for i in 13: var t := i / 12.0; q.append(Vector3(0.12 + l * 0.42 * t, 0.40 - 0.02 * t, 0.02 + 0.42 * t + 0.05 * sin(t * 5.0)))
		curvas.append(q)
	for c: PackedVector3Array in curvas:
		var n := MeshInstance3D.new()
		n.mesh = Etapas.tubo(c, 0.028); n.material_override = mt; n.set_meta("sem_corpo", true)
		laco.add_child(n)
	var no_ := MeshInstance3D.new()
	var e := SphereMesh.new()
	e.radius = 0.062; e.height = 0.11; e.radial_segments = 12; e.rings = 6
	no_.mesh = e; no_.material_override = mt; no_.position = Vector3(0.12, 0.41, 0.0); no_.set_meta("sem_corpo", true)
	laco.add_child(no_)
# ---------------------------------------------------------------- o que a Bia escreveu
const PAPEL := Vector2i(512, 350) ## a palma, da raiz dos dedos ate o punho: 1,92 de largura
func escreve(borrada: bool) -> void: ## na palma, com outra caneta e outra letra. borrada = o suor levou o numero
	var im := Image.create_empty(PAPEL.x, PAPEL.y, false, Image.FORMAT_RGBA8)
	im.fill(Color(0.42, 0.16, 0.52, 0.0))
	var cor := Color(0.42, 0.16, 0.52)
	var l: Array = tr("ENDERECO").to_upper().replace("J", "Ĵ").split("/")
	var alto := float(PAPEL.y) / (l.size() + 0.3)
	for i in l.size():
		var tx: String = l[i]
		var z := alto * (i + 0.28)
		var w := minf(38.0, lerpf(462.0, 356.0, clampf((z - 190.0) / 120.0, 0.0, 1.0)) / (tx.length() * 1.28)) # a palma afina perto do punho
		var o := Vector2(PAPEL.x * 0.5 - Letra.largura(tx, Vector2(w, 0)) * 0.5 + w * 0.14, z)
		Letra.escreve(im, tx, o, Vector2(w, minf(alto * 0.62, w * 1.7)), cor, 3.0, 0.45)
		if borrada and tx.is_valid_int(): _borra(im, Rect2(o - Vector2(26, 16), Vector2(Letra.largura(tx, Vector2(w, 0)) + 50, alto + 12)), cor)
	im.generate_mipmaps()
	if carta: carta.queue_free()
	carta = Pecas.placa(ImageTexture.create_from_image(im), Vector2(1.92, 1.92 * PAPEL.y / PAPEL.x))
	carta.position = Vector3(0.0, 0.020, 0.21); carta.set_meta("sem_corpo", true)
	carta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(carta); move_child(carta, 1)
const FOLHA := Color(0.943, 0.936, 0.910) ## o tom do papel, visto pelo material da letra
static func _borra(im: Image, r: Rect2, cor: Color) -> void: ## o suor desmanchou a tinta: uma mancha seca, mais escura na beira, e nenhum numero
	im.fill_rect(Rect2i(r), Color(cor, 0.0))
	var g := FastNoiseLite.new()
	g.seed = 27; g.frequency = 0.042; g.fractal_octaves = 3
	var c := r.get_center()
	var m := r.size * Vector2(0.60, 0.52)
	var o := Vector2i(c - m * 1.45)
	var t := Vector2i(m * 1.45) # metade do tamanho: o dobro depois, sem pesar no quadro em que ela aparece
	var a := Image.create_empty(t.x, t.y, false, Image.FORMAT_RGBA8)
	for y in t.y:
		for x in t.x:
			var q := (Vector2(o) + Vector2(x, y) * 2.0 - c) / m
			var n := g.get_noise_2d(x, y)
			var d := q.length() + n * 0.62
			if d > 1.0: a.set_pixel(x, y, Color(FOLHA, 0.0)); continue
			var k := 0.15 + 0.30 * smoothstep(0.78, 0.99, d) + 0.24 * smoothstep(0.62, 0.0, (q - Vector2(-0.22, 0.10)).length() - n * 0.8)
			a.set_pixel(x, y, Color(FOLHA.lerp(cor, k), 1.0))
	a.resize(t.x * 2, t.y * 2, Image.INTERPOLATE_BILINEAR)
	var limpo := im.get_region(Rect2i(o, a.get_size())) # as outras linhas ficam por cima da mancha
	im.blend_rect(a, Rect2i(Vector2i.ZERO, a.get_size()), o)
	im.blend_rect(limpo, Rect2i(Vector2i.ZERO, limpo.get_size()), o)
func formas() -> Array: return [[Jogo._cx(2.22, 0.34, 1.72), Transform3D(Basis.IDENTITY, Vector3(0.02, 0.18, 0))]]
