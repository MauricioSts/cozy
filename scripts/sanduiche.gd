class_name Sanduiche extends Node3D
## Metade de um sanduiche, com os recheios na ordem em que a mao os pos. A face cortada olha para +x.
var camadas: Array
func _init(l: Array) -> void:
	camadas = l
	set_meta("barra", true)
	var y := 0.0
	for t: String in ["pao"] + l + ["pao"]:
		var x := Pecas.criar(t + "_meia")
		x.position.y = y
		add_child(x)
		y += Recheio.ESP[t]
func formas() -> Array: return Recheio.caixa_de(self)
