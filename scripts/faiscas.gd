class_name Faiscas extends Node2D
## Um brilho miudo sobre uma peca: estrelinhas de quatro pontas que abrem e fecham em volta dela.
const DURA := 0.70
const ONDE := [[Vector2(24, -24), 25.0, 0.0], [Vector2(-25, -14), 16.0, 0.16], [Vector2(22, 17), 12.0, 0.32]] ## lugar, tamanho, atraso
var _t := 0.0
var _n := 3
func _init(p: Vector2, quantas := 3) -> void: position = p; _n = quantas
func _process(dt: float) -> void:
	_t += dt / DURA
	if _t >= 1.0: queue_free()
	else: queue_redraw()
func _draw() -> void:
	for f: Array in ONDE.slice(0, _n):
		var x := clampf((_t - f[2]) / 0.66, 0.0, 1.0)
		var r: float = f[1] * sin(x * PI)
		if r < 1.0: continue
		for camada: Array in [[r * 1.12 + 5.0, Color(0.50, 0.29, 0.11)], [r, Color(1.0, 0.96, 0.78)]]:
			var pts := PackedVector2Array()
			for i in 32: # astroide: quatro pontas finas e lados cavados
				var a := TAU * i / 32.0
				pts.append((f[0] as Vector2) * (0.9 + 0.1 * x) + Vector2(pow(absf(cos(a)), 2.6) * signf(cos(a)), pow(absf(sin(a)), 2.6) * signf(sin(a))) * (camada[0] as float))
			draw_colored_polygon(pts, camada[1])
