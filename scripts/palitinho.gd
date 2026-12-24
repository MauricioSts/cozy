class_name Palitinho extends Node3D
## Palito com ate quatro pedacos espetados, na ordem em que a mao os pegou. A ponta olha para -x, a conta amarela para +x.
const CABE := 4
const PASSO := 0.72
const MEIO := 1.75 ## da metade ate a ponta
const ALT := 0.27 ## o palito passa a esta altura quando ha pedacos: eles e que encostam na mesa
var itens: Array = [] ## nomes, do cabo para a ponta
var nos: Array[Node3D] = []
var eixo := Node3D.new()
func _init(l: Array = []) -> void:
	set_meta("barra", true)
	add_child(eixo)
	eixo.add_child(Pecas.criar("palito"))
	for t: String in l:
		var g := grao(t)
		eixo.add_child(g)
		g.position.x = vaga(nos.size())
		itens.append(t); nos.append(g)
	_apoia()
static func grao(t: String) -> MeshInstance3D: return Pecas.criar({"uva": "uva_meia", "queijo": "queijo_cubo"}[t])
static func vaga(i: int) -> float: return 1.08 - PASSO * i
func _apoia() -> void: eixo.position.y = ALT if not nos.is_empty() else 0.05
func formas() -> Array: return Recheio.caixa_de(self)
## na mao: inclinado, com a ponta para baixo e o cabo na direcao de quem segura
static func inclina() -> Basis:
	var x := Vector3(0.55, 0.75, 0.35).normalized()
	var z := x.cross(Vector3.UP).normalized()
	return Basis(x, z.cross(x), z)
func leva_ponta(p: Vector3, b: Basis, k: float) -> void: ## k = quanto anda neste quadro, 0 a 1
	quaternion = quaternion.slerp(b.get_rotation_quaternion(), k)
	global_position = global_position.lerp(p - Basis(quaternion) * Vector3(-MEIO, eixo.position.y, 0), k)
func ponta() -> Vector3: return global_transform * Vector3(-MEIO, eixo.position.y, 0)
## o pedaco entra pela ponta e corre ate o seu lugar
func espeta(g: Node3D, t: String) -> void:
	var fim := vaga(nos.size())
	itens.append(t); nos.append(g)
	g.reparent(eixo)
	var y0 := eixo.position.y
	_apoia()
	g.position.y += y0 - eixo.position.y
	var a := g.transform
	var w := g.create_tween()
	w.tween_method(func(x: float) -> void:
		var b := a.basis.get_rotation_quaternion().slerp(Quaternion.IDENTITY, smoothstep(0.0, 0.45, x))
		var p := a.origin.lerp(Vector3(-MEIO + 0.16, 0, 0), smoothstep(0.0, 0.40, x)) if x < 0.40 else Vector3(lerpf(-MEIO + 0.16, fim, smoothstep(0.40, 1.0, x)), 0, 0)
		g.transform = Transform3D(Basis(b), p), 0.0, 1.0, 0.24)
func solta() -> Node3D: ## devolve o ultimo pedaco
	var g: Node3D = nos.pop_back()
	itens.pop_back()
	return g
