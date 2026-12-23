class_name Riscos extends Node2D
## O "clique" desenhado: tres tracos em leque que nascem junto da trava, disparam para fora e somem.
const DURA := 0.36
const PERTO := 47.0
var _t := 0.0
func _init(p: Vector2) -> void: position = p
func _process(dt: float) -> void:
	_t += dt / DURA
	if _t >= 1.0: queue_free()
	else: queue_redraw()
func _draw() -> void:
	var fora := 1.0 - pow(1.0 - _t, 3.0) # a ponta de fora dispara e freia
	var dentro := smoothstep(0.34, 1.0, _t) # a de dentro sai depois e alcanca
	for camada: Array in [[16.0, Color(0.29, 0.17, 0.09)], [9.5, Color(1.0, 0.97, 0.88)]]: # contorno escuro, depois o traco claro
		for i in 3:
			var d := Vector2.from_angle(PI / 2 + (i - 1) * 0.66)
			var fim := 104.0 if i == 1 else 92.0
			var a := d * lerpf(PERTO, fim, dentro)
			var b := d * lerpf(PERTO, fim, fora)
			var l: float = camada[0] * (1.0 - 0.55 * dentro)
			draw_line(a, b, camada[1], l, true)
			for p: Vector2 in [a, b]: draw_circle(p, l * 0.5, camada[1], true, -1.0, true)
