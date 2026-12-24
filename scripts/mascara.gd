class_name Mascara extends RefCounted
## Mapa visto de cima: mancha (0), espuma (1), agua (2) e crosta (3). A sujeira some onde a mao passa.
const LX := 128
const LY := 96
var d := PackedByteArray()
var somas: Array[float] = [0.0, 0.0, 0.0, 0.0]
var tex: ImageTexture
var meio: Vector2
var centro: Vector2
var rel: Relevo ## altura da superficie, para esponja, pano e agua nao atravessarem nada
var _im: Image
func _init(m: MeshInstance3D, r: Relevo = null) -> void:
	rel = r
	d.resize(LX * LY * 4)
	var s := m.material_override as ShaderMaterial
	meio = s.get_shader_parameter("meio"); centro = s.get_shader_parameter("centro")
	_im = Image.create_from_data(LX, LY, false, Image.FORMAT_RGBA8, d)
	tex = ImageTexture.create_from_image(_im)
	s.set_shader_parameter("mascara", tex)
func uv(l: Vector3) -> Vector2: return ((Vector2(l.x, l.z) - centro) / meio * 0.5 + Vector2(0.5, 0.5)) * Vector2(LX, LY)
func dentro(l: Vector3, folga := 0.0) -> bool: return absf(l.x - centro.x) < meio.x + folga and absf(l.z - centro.y) < meio.y + folga
## aproxima os canais de alvo dentro do raio; alvo < 0 = nao mexe
func pincel(l: Vector3, raio: float, alvo: Vector4, forca: float) -> void:
	var c := uv(l)
	var r := raio / meio.x * 0.5 * LX
	for y in range(maxi(0, int(c.y - r)), mini(LY, int(c.y + r) + 2)):
		for x in range(maxi(0, int(c.x - r)), mini(LX, int(c.x + r) + 2)):
			var q := ((x - c.x) * (x - c.x) + (y - c.y) * (y - c.y)) / (r * r)
			if q >= 1.0: continue
			var k := forca * minf(1.0, (1.0 - q) * 1.6)
			var i := (y * LX + x) * 4
			for a in 4:
				var v := alvo[a]
				if v < 0.0: continue
				var o := d[i + a]
				var n := int(lerpf(o, v * 255.0, k) + (0.5 if v > 0.0 else 0.0))
				d[i + a] = n; somas[a] += n - o
## tira mancha e crosta de fora do contorno (meia largura, meio fundo, raio do canto). O mapa e visto de cima: sem isto, a mancha que passa
## da beira desceria em faixa pelo lado de fora da parede
func apara(a: Vector2, raio: float) -> void:
	for y in LY:
		for x in LX:
			var p := (Vector2(x + 0.5, y + 0.5) / Vector2(LX, LY) - Vector2(0.5, 0.5)) * 2.0 * meio + centro
			var qx := absf(p.x) - a.x + raio
			var qy := absf(p.y) - a.y + raio
			if qx < raio and qy < raio and (qx < 0.0 or qy < 0.0 or qx * qx + qy * qy < raio * raio): continue
			var i := (y * LX + x) * 4
			somas[0] -= d[i]; d[i] = 0
			somas[3] -= d[i + 3]; d[i + 3] = 0
## uma passada de esponja: faz espuma, leva a mancha, e a crosta so cede onde ja ha espuma. Devolve [mancha, crosta] tiradas
func esfrega(l: Vector3, raio: float, forca: float) -> Vector2:
	var c := uv(l)
	var r := raio / meio.x * 0.5 * LX
	var tirou := Vector2.ZERO
	for y in range(maxi(0, int(c.y - r)), mini(LY, int(c.y + r) + 2)):
		for x in range(maxi(0, int(c.x - r)), mini(LX, int(c.x + r) + 2)):
			var q := ((x - c.x) * (x - c.x) + (y - c.y) * (y - c.y)) / (r * r)
			if q >= 1.0: continue
			var k := forca * minf(1.0, (1.0 - q) * 1.6)
			var i := (y * LX + x) * 4
			var e := d[i + 1]
			var o := d[i]
			if o > 0:
				var n := int(o * (1.0 - k)); d[i] = n; somas[0] += n - o; tirou.x += o - n
			o = d[i + 3]
			if o > 0 and e > 90:
				var n := maxi(0, int(o - 255.0 * k * 0.22)); d[i + 3] = n; somas[3] += n - o; tirou.y += o - n
			if e < 244:
				var n := int(e + (246 - e) * minf(1.0, k * 0.8) + 0.9); d[i + 1] = n; somas[1] += n - e
	return tirou
func manda() -> void:
	_im.set_data(LX, LY, false, Image.FORMAT_RGBA8, d)
	tex.update(_im)
func valor(l: Vector3, canal: int) -> float: ## 0..1 naquele ponto
	var c := uv(l)
	if c.x < 0.0 or c.y < 0.0 or c.x >= LX or c.y >= LY: return 0.0
	return d[(int(c.y) * LX + int(c.x)) * 4 + canal] / 255.0
func soma(canal: int) -> float: return somas[canal]
func tudo(canal: int, v: float) -> void:
	var b := int(v * 255.0)
	for i in range(canal, d.size(), 4): d[i] = b
	somas[canal] = float(b) * LX * LY
## ponto mais marcado de um canal, para a dica e o robo
func maior(canal: int) -> Vector3:
	var m := 0
	var r := Vector2(LX, LY) / 2.0
	for y in range(1, LY, 3):
		var i := (y * LX + 1) * 4 + canal
		for x in range(1, LX, 3):
			if d[i] > m: m = d[i]; r = Vector2(x, y)
			i += 12
	var q := (r / Vector2(LX, LY) - Vector2(0.5, 0.5)) * 2.0 * meio + centro
	return Vector3(q.x, 0, q.y)
func alt(l: Vector3) -> float: return rel.alt(l.x, l.z) if rel else 0.0
## altura que uma peca de meia largura (a, b) precisa para nao entrar em nada, e a inclinacao que ela pega
func apoio(l: Vector3, a: float, b: float) -> Vector3:
	var e := alt(l + Vector3(-a, 0, 0)); var f := alt(l + Vector3(a, 0, 0))
	var g := alt(l + Vector3(0, 0, -b)); var h := alt(l + Vector3(0, 0, b))
	var c := alt(l)
	for x: float in [-a, a]: for z: float in [-b, b]: c = maxf(c, alt(l + Vector3(x, 0, z) * 0.85))
	return Vector3(clampf((g - h) * 0.12, -0.16, 0.16), maxf(c, maxf(maxf(e, f), maxf(g, h))), clampf((f - e) * 0.12, -0.16, 0.16))
func mapa() -> ImageTexture: ## relevo para o pano vestir: folgado nas quinas (maximo dos vizinhos e depois suaviza)
	const A := 96
	const B := 72
	var g := PackedFloat32Array()
	g.resize(A * B)
	for y in B:
		for x in A:
			var q := (Vector2(x + 0.5, y + 0.5) / Vector2(A, B) - Vector2(0.5, 0.5)) * 2.0 * (meio + Vector2(0.8, 0.8)) + centro
			g[y * A + x] = alt(Vector3(q.x, 0, q.y))
	for passo in 4: # 0,1 = maximo em x,y; 2,3 = media em x,y
		var h := g.duplicate()
		var e := 1 if passo % 2 == 0 else A
		for i in range(2 * A, (B - 2) * A):
			if passo < 2: g[i] = maxf(maxf(maxf(h[i - e], h[i + e]), maxf(h[i - 2 * e], h[i + 2 * e])), h[i])
			else: g[i] = (h[i - 2 * e] + 2.0 * h[i - e] + 3.0 * h[i] + 2.0 * h[i + e] + h[i + 2 * e]) / 9.0
	return ImageTexture.create_from_image(Image.create_from_data(A, B, false, Image.FORMAT_RF, g.to_byte_array()))
## some aos poucos com o restinho que ficou
func desvanece(canal: int, k: float) -> void:
	var t := 0
	for i in range(canal, d.size(), 4):
		if d[i] > 0: d[i] = int(d[i] * k); t += d[i]
	somas[canal] = t
