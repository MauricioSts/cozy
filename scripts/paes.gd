class_name Paes extends Node3D
## Paes de queijo. Crus, sao bolinhas na assadeira; no forno crescem, douram e se encostam. Saem grudados numa tira:
## um toque entre dois os separa, e o queijo ainda estica um fio.
const N := 5
const PASSO := 1.2 ## um pao ocupa duas celulas da lancheira
const ALT := 0.52
var ini := 0
var fim := N
var assa := 1.0: set = _assa ## 0 = massa crua, 1 = dourado
var duro := 0.0: set = _duro ## longe do vapor ele esfria, murcha e endurece
var aperto := 0.0: set = _aperto ## a tampa da lancheira desce sobre o que ficou em cima do pote: ele e macio e cede
var tem: Array[float] = [] ## 0 = lugar vazio na assadeira, 1 = a bolinha esta la
var redondo: Array[float] = [] ## 0 = torrao como saiu da tigela, 1 = bola lisa
var _p: Array[MeshInstance3D] = []
var _rasgos: Array[MeshInstance3D] = []
func _init(a := 0, b := N, cru := false) -> void:
	ini = a; fim = b
	for i in range(a, b):
		var x := MeshInstance3D.new()
		x.mesh = Pecas.malha("pao")
		x.material_override = massa(i)
		add_child(x); _p.append(x)
		tem.append(0.0 if cru else 1.0); redondo.append(0.0 if cru else 1.0)
	for k: Array in [[a > 0, -1.0], [b < N, 1.0]]: # onde ele foi separado do vizinho, o miolo aparece
		if not k[0]: continue
		var r := Pecas.criar("pao_rasgo")
		r.position = Vector3(((b - a) * 0.5 * PASSO - 0.045) * float(k[1]), 0.02, 0); r.rotation.y = 0.0 if k[1] > 0.0 else PI
		r.set_meta("sem_corpo", true)
		add_child(r); _rasgos.append(r)
	set_meta("barra", true)
	assa = 0.0 if cru else 1.0
static func massa(i: int) -> ShaderMaterial: ## cada bolinha com o seu material: cada uma cresce por sua conta
	var p := {"semente": float(i) * 3.7, "assa": 1.0}
	if ResourceLoader.exists("res://arte/pao_cor.webp"):
		for x: String in ["cor", "normal", "orm"]: p["t_" + x] = load("res://arte/pao_%s.webp" % x)
	return Liquido.mat("pao", p)
var _vao := -1
var _abre := 0.0
func dispoe() -> void:
	var n := _p.size()
	for i in n:
		var c := i - (n - 1) / 2.0
		var x := _p[i]
		var k := smoothstep(0.18, 0.95, clampf(assa * 1.12 - 0.05 * sin((i + ini) * 2.7), 0.0, 1.0)) # um cresce antes do outro
		var larg := lerpf(0.66, 1.0, k) * (1.0 - 0.10 * aperto) # e se encolhe um nada: no canto, o forro tambem e redondo
		var alto := lerpf(1.22, 1.0, k) * (1.0 + 0.10 * sin(PI * clampf(k, 0.0, 1.0))) * (1.0 - 0.06 * duro) * (1.0 - CEDE * aperto)
		var t := tem[i]
		x.visible = t > 0.01
		x.position = Vector3(c * PASSO + ((0.5 if i + ini >= _vao else -0.5) * _abre if _vao >= 0 else 0.0), 0, 0)
		x.basis = Basis(Vector3.UP, (i + ini) * 2.4 + _gira[i] if i < _gira.size() else (i + ini) * 2.4).scaled_local(Vector3(larg, alto, larg) * maxf(t, 0.01))
		var s := x.material_override as ShaderMaterial
		s.set_shader_parameter("assa", k); s.set_shader_parameter("torto", 1.0 - redondo[i]); s.set_shader_parameter("duro", duro)
var _gira: Array[float] = []
func rola(i: int, d: float) -> void: ## a palma faz a bolinha girar enquanto alisa
	while _gira.size() < _p.size(): _gira.append(0.0)
	_gira[i] += d
func _assa(x: float) -> void: assa = x; dispoe()
func _duro(x: float) -> void: duro = x; dispoe()
const CEDE := 0.34 ## o bastante para os paes da beirada, onde o forro da tampa ja desce em curva. Fechada, ninguem ve
func _aperto(x: float) -> void:
	if x == aperto: return
	aperto = x; dispoe()
	for r in _rasgos: r.scale = Vector3(1.0 - 0.6 * x, 1.0 - CEDE * x, 1.0 - 0.3 * x)
func lugar(i: int) -> Vector3: return global_transform * Vector3((i - (_p.size() - 1) / 2.0) * PASSO, 0, 0)
func destaca(k: int, q := 0.16) -> void: ## o vao k se abre um pouco: e ali que vai separar
	if k == _vao: return
	if k >= 0: _vao = k
	var w := create_tween()
	w.tween_method(func(x: float) -> void: _abre = x; dispoe(), _abre, q if k >= 0 else 0.0, 0.08)
	if k < 0: w.tween_callback(func() -> void: _vao = -1)
func vao_de(p: Vector3) -> int: return clampi(roundi(to_local(p).x / PASSO + (ini + fim) / 2.0), ini + 1, fim - 1)
func marca(k: int) -> Vector3: return global_transform * Vector3((k - (ini + fim) / 2.0) * PASSO, ALT * 0.8, 0)
func direcao(_k: int) -> Vector3: return global_basis.x.normalized()
func formas() -> Array: return [[Jogo._cx((fim - ini) * PASSO - 0.06, ALT - 0.02, 1.12), Transform3D(Basis.IDENTITY, Vector3(0, ALT * 0.5, 0))]]
