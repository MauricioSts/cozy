class_name Mascara extends RefCounted
## Mapa de sujeira (r), espuma (g) e agua (b) visto de cima. A sujeira some onde a mao passa.
const LX := 96
const LY := 72
var im := Image.create_empty(LX, LY, false, Image.FORMAT_RGB8)
var tex: ImageTexture
var meio: Vector2
var centro: Vector2
func _init(m: MeshInstance3D) -> void:
	var s := m.material_override as ShaderMaterial
	meio = s.get_shader_parameter("meio"); centro = s.get_shader_parameter("centro")
	tex = ImageTexture.create_from_image(im)
	s.set_shader_parameter("mascara", tex)
func uv(l: Vector3) -> Vector2: return ((Vector2(l.x, l.z) - centro) / meio * 0.5 + Vector2(0.5, 0.5)) * Vector2(LX, LY)
## aproxima os canais de alvo dentro do raio; alvo < 0 = nao mexe
func pincel(l: Vector3, raio: float, alvo: Vector3, forca: float) -> void:
	var c := uv(l)
	var r := raio / meio.x * 0.5 * LX
	for y in range(maxi(0, int(c.y - r)), mini(LY, int(c.y + r) + 2)):
		for x in range(maxi(0, int(c.x - r)), mini(LX, int(c.x + r) + 2)):
			var d := Vector2(x, y).distance_to(c) / r
			if d >= 1.0: continue
			var k := forca * minf(1.0, (1.0 - d) * 2.2)
			var p := im.get_pixel(x, y)
			if alvo.x >= 0: p.r = lerpf(p.r, alvo.x, k)
			if alvo.y >= 0: p.g = lerpf(p.g, alvo.y, k)
			if alvo.z >= 0: p.b = lerpf(p.b, alvo.z, k)
			im.set_pixel(x, y, p)
func manda() -> void: tex.update(im)
func soma(canal: int) -> float:
	var t := 0.0
	for y in range(0, LY, 2):
		for x in range(0, LX, 2):
			var v: float = im.get_pixel(x, y)[canal]
			if v > 0.22: t += v
	return t
func tudo(canal: int, v: float) -> void:
	for y in LY:
		for x in LX:
			var p := im.get_pixel(x, y)
			p[canal] = v
			im.set_pixel(x, y, p)
## ponto mais marcado de um canal, para a dica e o robo
func maior(canal: int) -> Vector3:
	var m := 0.0
	var r := Vector2(LX, LY) / 2.0
	for y in range(0, LY, 3):
		for x in range(0, LX, 3):
			var v: float = im.get_pixel(x, y)[canal]
			if v > m: m = v; r = Vector2(x, y)
	var q := (r / Vector2(LX, LY) - Vector2(0.5, 0.5)) * 2.0 * meio + centro
	return Vector3(q.x, 0, q.y)
