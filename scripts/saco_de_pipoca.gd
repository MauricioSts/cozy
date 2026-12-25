class_name SacoDePipoca extends Node3D
## O saquinho listrado, aberto, com o monte de pipoca dentro.
var flores: Pipocas
func _init(cheio := false) -> void:
	var papel := Pecas.criar("saco_pipoca")
	papel.scale.y = 0.93 # a quina do papel passa embaixo da curva da tampa, em qualquer canto da lancheira
	add_child(papel)
	flores = Pipocas.new("saco", cheio)
	add_child(flores)
func formas() -> Array: return [[Jogo._cx(1.66, 0.90, 1.66), Transform3D(Basis.IDENTITY, Vector3(0, 0.45, 0))]]
