class_name Recheio extends Node3D
## Uma camada do sanduiche, feita de duas metades: assim a faca so precisa separar o que ja sao duas coisas, e a emenda nao aparece.
## O pao fica aberto, com as metades lado a lado. O recheio espera com uma em cima da outra e se abre ao pousar.
const ESP := {"pao": 0.24, "queijo": 0.07, "tomate": 0.11, "alface": 0.12}
const MEIO := 0.86 ## do meio do pao ao meio de cada metade
var tipo: String
var aberta := 1.0
var _m: Array[MeshInstance3D] = []
func _init(t: String, k := 0.0) -> void:
	tipo = t
	set_meta("barra", true)
	for i in 2:
		var x := Pecas.criar(t + "_meia")
		add_child(x); _m.append(x)
	abre(k)
func abre(k: float) -> void: ## 0 = empilhadas, 1 = cobrindo o pao inteiro
	aberta = k
	var h: float = ESP[tipo]
	_m[0].position = Vector3(-MEIO * k, 0, 0)
	_m[1].position = Vector3(MEIO * k + 0.07 * (1.0 - k), (h + 0.01) * (1.0 - smoothstep(0.55, 1.0, k)), 0.03 * (1.0 - k)) # so desce depois de passar da borda da outra
	_m[1].rotation.y = PI + 0.045 * (1.0 - k)
func alto() -> float: return ESP[tipo] * (2.0 - smoothstep(0.55, 1.0, aberta))
func formas() -> Array: return caixa_de(self)
## uma caixa so em volta de tudo: basta para o que e reto e baixo
static func caixa_de(n: Node3D) -> Array:
	var a := Pecas.limites(n)
	return [[Jogo._cx(a.size.x - 0.06, a.size.y, a.size.z - 0.06), Transform3D(Basis.IDENTITY, a.get_center())]]
