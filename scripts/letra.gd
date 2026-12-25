class_name Letra extends RefCounted
## A letra dela aos oito anos: maiusculas de traco solto, cada uma um pouco torta. Escreve direto numa imagem, com a ponta que se pedir.
const TRACOS := { ## as que o feijao e o envelope ainda nao tinham; coordenadas de 0 a 1
	"M": [[[0.02, 1.0], [0.12, 0.0], [0.50, 0.62], [0.88, 0.02], [0.98, 1.0]]],
	"E": [[[0.88, 0.02], [0.10, 0.0], [0.08, 1.0], [0.94, 0.96]], [[0.10, 0.50], [0.74, 0.46]]],
	"L": [[[0.12, 0.0], [0.10, 0.98], [0.88, 0.96]]],
	"N": [[[0.06, 1.0], [0.10, 0.0], [0.88, 1.0], [0.92, 0.0]]],
	"H": [[[0.10, 0.0], [0.08, 1.0]], [[0.90, 0.0], [0.92, 1.0]], [[0.10, 0.52], [0.90, 0.46]]],
	"S": [[[0.88, 0.14], [0.56, 0.0], [0.18, 0.12], [0.14, 0.36], [0.50, 0.50], [0.86, 0.64], [0.84, 0.88], [0.46, 1.0], [0.08, 0.86]]],
	"T": [[[0.02, 0.03], [0.98, 0.0]], [[0.50, 0.02], [0.48, 1.0]]],
	"U": [[[0.08, 0.0], [0.08, 0.66], [0.30, 0.98], [0.66, 0.98], [0.90, 0.66], [0.92, 0.0]]],
	"G": [[[0.92, 0.18], [0.62, 0.0], [0.24, 0.10], [0.05, 0.48], [0.18, 0.88], [0.56, 1.0], [0.90, 0.82], [0.92, 0.54], [0.58, 0.54]]],
	"P": [[[0.10, 1.0], [0.10, 0.0], [0.66, 0.04], [0.90, 0.26], [0.66, 0.50], [0.12, 0.54]]],
	"V": [[[0.02, 0.0], [0.48, 1.0], [0.98, 0.0]]],
	"É": [[[0.88, 0.02], [0.10, 0.0], [0.08, 1.0], [0.94, 0.96]], [[0.10, 0.50], [0.74, 0.46]], [[0.36, -0.12], [0.66, -0.34]]],
	"'": [[[0.52, -0.06], [0.42, 0.24]]],
	"B": [[[0.10, 1.0], [0.10, 0.0], [0.62, 0.04], [0.80, 0.24], [0.60, 0.46], [0.14, 0.50]], [[0.60, 0.46], [0.90, 0.70], [0.68, 0.96], [0.10, 1.0]]],
	"W": [[[0.02, 0.0], [0.24, 1.0], [0.50, 0.36], [0.76, 1.0], [0.98, 0.0]]],
	"2": [[[0.12, 0.22], [0.36, 0.0], [0.76, 0.06], [0.84, 0.34], [0.50, 0.66], [0.10, 0.98], [0.92, 0.96]]],
	"7": [[[0.08, 0.02], [0.92, 0.0], [0.56, 0.46], [0.38, 1.0]], [[0.30, 0.52], [0.76, 0.48]]],
	"Ĵ": [[[0.36, 0.02], [0.94, 0.0]], [[0.68, 0.0], [0.70, 0.74], [0.54, 0.98], [0.24, 0.96], [0.08, 0.74]]], ## o J da Bia, que ja sai para o lado certo
	",": [[[0.44, 0.92], [0.34, 1.18]]],
	"!": [[[0.50, 0.0], [0.47, 0.68]], [[0.46, 0.94], [0.47, 0.98]]]}
static func _tracos(c: String) -> Array: return TRACOS.get(c, Envelope.TRACOS.get(c, Feijao.TRACOS.get(c, [])))
static var _pontas := {}
static func _ponta(r: float, cor: Color) -> Image: ## um disco de beirada macia
	var k := [r, cor]
	if not _pontas.has(k):
		var n := ceili(r) * 2 + 3
		var im := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
		var c := Vector2(n, n) * 0.5
		for y in n:
			for x in n: im.set_pixel(x, y, Color(cor, clampf(r + 0.5 - c.distance_to(Vector2(x + 0.5, y + 0.5)), 0.0, 1.0) * cor.a))
		_pontas[k] = im
	return _pontas[k]
static func largura(texto: String, letra: Vector2) -> float: return texto.length() * letra.x * 1.28 ## quanto o texto ocupa
## o = canto de cima, a esquerda; letra = tamanho de cada uma; torto = quanto elas sobem, descem e tombam
static func escreve(im: Image, texto: String, o: Vector2, letra: Vector2, cor: Color, r: float, torto := 1.0) -> void:
	var p := _ponta(r, cor)
	var m := Vector2(p.get_size()) * 0.5
	for i in texto.length():
		var z := o + Vector2(i * letra.x * 1.28, torto * letra.y * [0.03, -0.07, 0.06, -0.03, 0.01][i % 5])
		var t := letra * Vector2(1.0, 1.0 + torto * [0.0, 0.08, -0.06, 0.05, -0.03][i % 5])
		var g: float = torto * [0.03, -0.05, 0.04, -0.02, 0.06][i % 5]
		if texto[i] == "I": z.x -= letra.x * 0.10
		for s: Array in _tracos(texto[i]):
			for k in s.size() - 1:
				var a := z + (Vector2(s[k][0], s[k][1]) * t).rotated(g)
				var b := z + (Vector2(s[k + 1][0], s[k + 1][1]) * t).rotated(g)
				var n := maxi(1, ceili(a.distance_to(b) / maxf(0.6, r * 0.45)))
				for q in n + 1: im.blend_rect(p, Rect2i(Vector2i.ZERO, p.get_size()), Vector2i((a.lerp(b, float(q) / n) - m).round()))
## letra pequena demais para ler: so o sobe e desce da mao, do tamanho de cada palavra
static func rabisca(im: Image, texto: String, o: Vector2, letra: Vector2, cor: Color, r: float) -> void:
	var p := _ponta(r, cor)
	var m := Vector2(p.get_size()) * 0.5
	var passos := ceili(letra.x * 8.0)
	for i in texto.length():
		if texto[i] == " ": continue
		var alto: float = [0.62, 1.0, 0.70, 0.85, 0.55, 0.95, 0.66][i * 5 % 7]
		var volta: float = [1.0, 1.5, 2.0][i * 7 % 3]
		for q in passos:
			var k := float(q) / passos
			im.blend_rect(p, Rect2i(Vector2i.ZERO, p.get_size()), Vector2i((o + Vector2((i + k) * letra.x * 1.28, letra.y * (1.0 - alto * (0.5 - 0.5 * cos(TAU * volta * k)))) - m).round()))
