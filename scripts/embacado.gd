class_name Embacado extends MeshInstance3D
## O vidro da janela embacado de frio. O dedo desenha nele; no meio do dia o sol o limpa, e de noite, quando o vidro embaca
## de novo, o desenho da manha reaparece, como acontece de verdade. E ao lado dele, o que ela desenhou.
const TAM := Vector2(16.4, 10.0)
const L := 512
const A := 312
var forca := 1.0: set = _forca
var riscado := 0.0 ## quanto a mao ja desenhou
var _d := PackedByteArray()
var _im: Image
var _t: ImageTexture
var _s: ShaderMaterial
var _sujo := false
func _init() -> void:
	name = "embacado"
	var q := QuadMesh.new()
	q.size = TAM
	mesh = q
	_d.resize(L * A * 2)
	_im = Image.create_from_data(L, A, false, Image.FORMAT_RG8, _d)
	_t = ImageTexture.create_from_image(_im)
	_s = Liquido.mat("embacado", {"dedo": _t})
	material_override = _s
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	position = Jogo.JANELA + Vector3(0, 0, -0.42)
func _forca(x: float) -> void:
	forca = x
	_s.set_shader_parameter("forca", x)
	visible = x > 0.004
## o veu nao tem luz propria: de dia ele acende com a rua, de noite so guarda um resto da luz da cozinha
func hora(h: float) -> void: _s.set_shader_parameter("cor", Color(0.86, 0.91, 0.95).lerp(Color(1.0, 0.86, 0.76), 0.6 * smoothstep(0.55, 0.78, h)).lerp(Color(0.30, 0.36, 0.47), smoothstep(0.80, 0.97, h)))
func dentro(p: Vector3, folga := 0.0) -> bool:
	var l := p - position
	return absf(l.x) < TAM.x * 0.5 - 0.45 + folga and absf(l.y) < TAM.y * 0.5 - 0.45 + folga
## p no mundo. O dedo limpa um risco; a agua se junta na beirada dele
func passa(a: Vector3, b: Vector3, raio := 0.20) -> void:
	riscado += a.distance_to(b)
	var esc := L / TAM.x
	var n := maxi(1, ceili(a.distance_to(b) / 0.09))
	for i in n:
		var p := a.lerp(b, (i + 1.0) / n) - position
		var c := Vector2(p.x + TAM.x * 0.5, TAM.y * 0.5 - p.y) * esc
		var r := raio * esc
		for y in range(maxi(0, int(c.y - r - 2)), mini(A, int(c.y + r) + 3)):
			for x in range(maxi(0, int(c.x - r - 2)), mini(L, int(c.x + r) + 3)):
				var d := Vector2(x + 0.5, y + 0.5).distance_to(c)
				var k := clampf((r - d) / 1.6 + 0.5, 0.0, 1.0)
				var q := (y * L + x) * 2
				if k > 0.0: _d[q] = maxi(_d[q], int(k * 255.0))
	_sujo = true
func pinta() -> void: ## uma vez por quadro
	if not _sujo: return
	_sujo = false
	_im.set_data(L, A, false, Image.FORMAT_RG8, _d)
	_t.update(_im)
## o que ela desenhou de tarde: um sorriso com uma janelinha
func dela() -> void:
	var c := position + Vector3(4.3, 0.6, 0)
	var arco := func(o: Vector3, r: float, a: float, b: float) -> void:
		var ant := o + Vector3(cos(a), sin(a), 0) * r
		for i in 26:
			var t := lerpf(a, b, (i + 1.0) / 26.0)
			var q := o + Vector3(cos(t), sin(t), 0) * r * (1.0 + 0.02 * sin(t * 5.0))
			passa(ant, q, 0.13); ant = q
	arco.call(c, 1.75, 0.3, TAU + 0.42)
	for x: float in [-0.62, 0.62]: passa(c + Vector3(x, 0.62, 0), c + Vector3(x + 0.03, 0.34, 0), 0.17)
	arco.call(c + Vector3(0, -0.02, 0), 1.05, PI + 0.32, TAU - 0.32) # a boca
	passa(c + Vector3(-0.98, -0.36, 0), c + Vector3(0.98, -0.32, 0), 0.10)
	for x: float in [-0.52, -0.16, 0.20, 0.56]: passa(c + Vector3(x, -0.36, 0), c + Vector3(x + 0.02, -0.80 - 0.12 * (1.0 - absf(x)), 0), 0.07)
	for y in 5: passa(c + Vector3(-0.10, -0.44 - y * 0.10, 0), c + Vector3(0.14, -0.44 - y * 0.10, 0), 0.07) # o dente que falta
	pinta()
