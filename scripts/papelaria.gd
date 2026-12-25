class_name Papelaria extends RefCounted
## A gaveta de papel: folhas, blocos de recado, giz de cera e potinhos de tinta.
static var _cache := {}
## contorno de um retangulo de cantos redondos, com pontos a cada d no lado reto
static func contorno(m: Vector2, canto: float, d := 0.4) -> PackedVector2Array:
	var o := PackedVector2Array()
	for q in 4:
		var c := Vector2([1, 1, -1, -1][q], [1, -1, -1, 1][q]) * (m - Vector2(canto, canto))
		for i in 6:
			var a := PI * 0.5 * (1 - q - i / 5.0)
			var p := c + Vector2(cos(a), sin(a)) * canto
			if i == 0 and q > 0:
				var ant := o[-1]
				var n := int(ant.distance_to(p) / d)
				for k in range(1, n): o.append(ant.lerp(p, float(k) / n))
			o.append(p)
	var n := int(o[-1].distance_to(o[0]) / d)
	var fim := o[-1]
	for k in range(1, n): o.append(fim.lerp(o[0], float(k) / n))
	o.append(o[0])
	return o
## folha em aneis, para poder curvar no sombreador
static func chapa(tam: Vector2, canto := 0.05) -> Mesh:
	var k := [tam, canto]
	if _cache.has(k): return _cache[k]
	var o := contorno(tam * 0.5, canto, maxf(tam.x, tam.y) / 14.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const A := 9
	for i in A + 1:
		for p in o:
			var x := p * i / A
			st.set_uv(x / tam + Vector2(0.5, 0.5)); st.add_vertex(Vector3(x.x, 0, x.y))
	_cache[k] = Pecas.tece(st, A, o.size() - 1)
	return _cache[k]
static func folha(tam: Vector2, tex: Texture2D = null, op := {}, canto := 0.05) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = chapa(tam, canto)
	var u := {"tam": tam}
	if tex: u.t = tex
	u.merge(op, true)
	n.material_override = Liquido.mat("papel", u)
	n.extra_cull_margin = 0.5
	return n
## um cartao da filha. Nas respostas, a lancheira que ela desenhou no canto tem a cor daquele dia
static func cartao(nome: String) -> MeshInstance3D:
	var u := {"raio": 1.6, "vinco": 0.03, "onda": 0.035, "brilho": 0.10}
	if nome.begins_with("volta"): u.merge({"area": Vector4(0.045, 0.625, 0.180, 0.810), "area_cor": giz_de(int((Salvo.dados.voltas as Dictionary).get(nome.trim_prefix("volta_"), 0)))})
	var arq := "res://arte/cartao_%s.jpg" % nome
	if nome == "tudo_6" and not TranslationServer.get_locale().begins_with("pt"): arq = "res://arte/cartao_tudo_6_en.jpg" # a palavra do varal esta desenhada
	return folha(Vector2(5.0, 3.8), load(arq), u)
static func giz_de(cor: int) -> Color: return Jogo.CORES[cor] * Color(0.86, 0.86, 0.86) ## a cor da lancheira, no giz dela
## solido de revolucao em volta de y. pf = [raio, altura, tom]; dois pontos iguais = quina viva
static func torno(pf: Array, gomos := 28, deitado := false) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in pf.size():
		for k in gomos + 1:
			var a := TAU * k / gomos
			var t: float = pf[i][2] if pf[i].size() > 2 else 1.0
			st.set_color(Color(t, t, t)); st.set_uv(Vector2(float(k) / gomos, float(i) / pf.size()))
			var p := Vector3(cos(a) * pf[i][0], pf[i][1], sin(a) * pf[i][0])
			st.add_vertex(Vector3(p.x, p.z, -p.y) if deitado else p)
	return Pecas.tece(st, pf.size() - 1, gomos)
const GIZ := 2.2 ## comprimento; a ponta olha para -z
const _CERA := [[0.0, 1.10, 0.80], [0.045, 1.095, 0.80], [0.075, 1.07, 0.80], [0.135, 0.86, 0.84], [0.150, 0.835, 0.84], [0.172, 0.83, 0.80], [0.182, 0.815, 0.80], [0.182, 0.74, 0.80],
	[0.182, 0.739, 1.0], [0.196, 0.736, 1.0], [0.197, 0.66, 1.0], [0.197, 0.659, 0.42], [0.197, 0.625, 0.42], [0.197, 0.624, 1.0], [0.197, 0.585, 1.0], [0.197, 0.584, 0.42], [0.197, 0.565, 0.42], [0.197, 0.564, 1.0],
	[0.197, -0.58, 1.0], [0.197, -0.581, 0.42], [0.197, -0.60, 0.42], [0.197, -0.601, 1.0], [0.197, -0.64, 1.0], [0.197, -0.641, 0.42], [0.197, -0.675, 0.42], [0.197, -0.676, 1.0], [0.196, -0.86, 1.0], [0.182, -0.863, 1.0],
	[0.182, -0.864, 0.80], [0.182, -1.05, 0.80], [0.165, -1.09, 0.80], [0.13, -1.10, 0.80], [0.0, -1.10, 0.80]]
static func giz(cor: Color) -> MeshInstance3D:
	if not _cache.has("giz"):
		var pf := _CERA.duplicate()
		pf.reverse() # de baixo para cima: e o que poe a face para fora
		_cache.giz = torno(pf, 22, true)
	var n := MeshInstance3D.new()
	n.mesh = _cache.giz
	var s := StandardMaterial3D.new()
	s.vertex_color_use_as_albedo = true
	s.albedo_color = cor; s.roughness = 0.5
	n.material_override = s
	return n
## bloquinho de recado: camadas um pouco tortas e a folha de cima se soltando
static func bloco(cor: Color, lado := 1.0) -> Node3D:
	var n := MeshInstance3D.new()
	if not _cache.has("bloco"):
		var o := contorno(Vector2(0.5, 0.5), 0.035, 0.5)
		o.reverse()
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var g := RandomNumberGenerator.new()
		g.seed = 7
		var l := 0
		for i in 6:
			var v := Vector2(g.randf_range(-0.012, 0.012), g.randf_range(-0.012, 0.012))
			var a := g.randf_range(-0.022, 0.022)
			for x: Array in [[0.982, 0.0, 0.72], [1.0, 0.005, 1.0], [1.0, 0.031, 1.0], [0.982, 0.036, 0.72]]:
				for p in o:
					var q := p.rotated(a) * (x[0] as float) + v
					st.set_color(Color(x[2], x[2], x[2])); st.set_uv(p + Vector2(0.5, 0.5)); st.add_vertex(Vector3(q.x, i * 0.036 + x[1], q.y))
				l += 1
		_cache.bloco = Pecas.tece(st, l - 1, o.size() - 1)
	n.mesh = _cache.bloco
	var s := StandardMaterial3D.new()
	s.vertex_color_use_as_albedo = true
	s.albedo_color = cor; s.roughness = 0.95
	n.material_override = s
	var f := folha(Vector2(1.0, 1.0), null, {"cor": cor, "pontas": Vector4(0.0, 0.0, 0.10, 0.17), "onda": 0.0}, 0.035)
	f.position.y = 0.218
	n.add_child(f)
	n.scale = Vector3.ONE * lado
	return n
## potinho de louca com tinta ate a borda
static func tinta(cor: Color) -> Node3D:
	if not _cache.has("pote"):
		_cache.pote = torno([[0.0, 0.0], [0.40, 0.0], [0.45, 0.02], [0.475, 0.06], [0.52, 0.27], [0.53, 0.33], [0.52, 0.365], [0.495, 0.375], [0.47, 0.36], [0.46, 0.33], [0.45, 0.24]], 40)
		_cache.cheio = torno([[0.457, 0.305], [0.44, 0.292], [0.40, 0.286], [0.26, 0.284], [0.20, 0.290], [0.14, 0.284], [0.07, 0.288], [0.0, 0.296]], 40)
	var n := MeshInstance3D.new()
	n.mesh = _cache.pote
	var l := StandardMaterial3D.new()
	l.albedo_color = Color(0.93, 0.90, 0.84); l.roughness = 0.28
	n.material_override = l
	var d := MeshInstance3D.new()
	d.mesh = _cache.cheio
	var s := StandardMaterial3D.new()
	s.albedo_color = cor; s.roughness = 0.16
	d.material_override = s
	n.add_child(d)
	return n
# ---------------------------------------------------------------- riscar
const RAIO := 9 ## da ponta do giz, em pixels do papel
static var _grao: Image ## onde o papel segura a cera; repete a cada 64
static var _pontas := {} ## cor -> [cera nos altos do papel, cera no fundo]
static func risca(im: Image, a: Vector2, b: Vector2, cor: Color) -> void:
	const L := RAIO * 2 + 1
	if _grao == null:
		var r := FastNoiseLite.new()
		r.noise_type = FastNoiseLite.TYPE_SIMPLEX; r.frequency = 0.17; r.fractal_octaves = 2
		var s := r.get_seamless_image(64, 64)
		_grao = Image.create_empty(64 + L, 64 + L, false, Image.FORMAT_RGBA8)
		for y in 64 + L:
			for x in 64 + L: _grao.set_pixel(x, y, Color(1, 1, 1, 1.0 if s.get_pixel(x & 63, y & 63).r > 0.42 else 0.0))
	if not _pontas.has(cor):
		var p: Array[Image] = []
		for f: float in [0.42, 0.05]:
			var q := Image.create_empty(L, L, false, Image.FORMAT_RGBA8)
			for y in L:
				for x in L: q.set_pixel(x, y, Color(cor, f * clampf((RAIO - Vector2(x - RAIO, y - RAIO).length()) * 0.42, 0.0, 1.0)))
			p.append(q)
		_pontas[cor] = p
	var n := maxi(1, int(a.distance_to(b) / 2.5))
	for k in n:
		var o := Vector2i(a.lerp(b, float(k + 1) / n)) - Vector2i(RAIO, RAIO)
		im.blend_rect_mask(_pontas[cor][0], _grao.get_region(Rect2i(o.x & 63, o.y & 63, L, L)), Rect2i(0, 0, L, L), o)
		im.blend_rect(_pontas[cor][1], Rect2i(0, 0, L, L), o)
