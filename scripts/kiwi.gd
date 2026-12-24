class_name Kiwi extends Node3D
## Kiwi em pe no pires. A ponta da faca da a volta no meio dele em zigue-zague; a mao torce, e ele se abre em duas flores.
const ALTO := 1.80
const MEIO := 0.90 ## altura da linha do corte
const R := 0.86
const DENTES := 10
const AMP := 0.15 ## meia altura do zigue-zague
var corte := 0.0: set = _corte ## 0 a 1: quanto da volta a faca ja deu
var torce := 0.0: set = _torce ## giro da metade de cima
var _baixo: MeshInstance3D
var _cima: MeshInstance3D
func _init() -> void:
	for q: float in [-1.0, 1.0]:
		var x := MeshInstance3D.new()
		x.mesh = Pecas.malha("kiwi")
		x.material_override = _mat(q)
		add_child(x)
		if q < 0.0: _baixo = x
		else: _cima = x; x.set_meta("sem_corpo", true)
static func _mat(lado: float) -> ShaderMaterial: ## as duas metades sao a mesma malha: cada uma so desenha o seu lado do corte
	var p := {"lado": lado, "meio": MEIO, "dentes": float(DENTES), "amp": AMP}
	if ResourceLoader.exists("res://arte/kiwi_cor.webp"):
		for x: String in ["cor", "normal", "orm"]: p["t_" + x] = load("res://arte/kiwi_%s.webp" % x)
	return Liquido.mat("kiwi", p)
func _corte(x: float) -> void:
	corte = x
	for m: MeshInstance3D in [_baixo, _cima]: (m.material_override as ShaderMaterial).set_shader_parameter("corte", x)
func _torce(x: float) -> void:
	torce = x
	_cima.rotation.y = x
	(_cima.material_override as ShaderMaterial).set_shader_parameter("torce", x)
static func dente(a: float) -> float: return absf(fposmod(a / TAU * DENTES, 1.0) * 2.0 - 1.0) * 2.0 - 1.0 ## -1 a 1: o zigue-zague
func cima() -> MeshInstance3D: return _cima
static func meia() -> MeshInstance3D: ## a metade pronta, de face para cima
	var m := Pecas.criar("kiwi_meia")
	m.name = "kiwi"
	return m
