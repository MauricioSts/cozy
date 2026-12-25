class_name SacoDePipoca extends Node3D
## O saquinho listrado, aberto, com o monte de pipoca dentro.
var flores: Pipocas
func _init(cheio := false) -> void:
	add_child(Pecas.criar("saco_pipoca"))
	flores = Pipocas.new("saco", cheio)
	add_child(flores)
func formas() -> Array: return [[Jogo._cx(1.66, 0.96, 1.66), Transform3D(Basis.IDENTITY, Vector3(0, 0.48, 0))]]
