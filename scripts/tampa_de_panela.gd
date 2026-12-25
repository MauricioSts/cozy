class_name TampaDePanela extends Node3D
## Aro e puxador de metal; no meio, uma cupula de vidro que embaca enquanto cozinha.
const FLECHA := 0.44 ## quanto o vidro sobe no meio
var _vidro: StandardMaterial3D
var _salto := 0.0
var _vs := 0.0
static var _cupula: Mesh
func _init() -> void:
	add_child(Pecas.criar("panela_tampa"))
	if _cupula == null:
		var pf: Array = []
		for i in 13:
			var a := i / 12.0
			pf.append([1.42 * sqrt(1.0 - a * a) if i < 12 else 0.0, 0.06 + FLECHA * a])
		_cupula = Papelaria.torno(pf, 56)
	var v := MeshInstance3D.new()
	v.mesh = _cupula
	_vidro = StandardMaterial3D.new()
	_vidro.albedo_color = Color(0.86, 0.94, 0.95, 0.13); _vidro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; _vidro.roughness = 0.04; _vidro.metallic_specular = 0.8
	_vidro.rim_enabled = true; _vidro.rim = 0.5; _vidro.rim_tint = 0.1; _vidro.cull_mode = BaseMaterial3D.CULL_DISABLED
	v.material_override = _vidro; v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; v.name = "vidro"; v.set_meta("sem_corpo", true)
	add_child(v)
func embaca(k: float) -> void: _vidro.albedo_color.a = lerpf(0.13, 0.27, k); _vidro.roughness = lerpf(0.04, 0.45, k)
func salta(forca: float) -> void: _vs = maxf(_vs, forca * 14.0)
func _process(dt: float) -> void: ## as pipocas batem por baixo e ela pula no aro
	if _vs == 0.0 and _salto == 0.0: return
	_vs -= 16.0 * dt
	_salto = maxf(0.0, _salto + _vs * dt)
	if _salto == 0.0: _vs = 0.0 if _vs < 0.0 else _vs
	if get_parent() is PanelaDePipoca: position.y = PanelaDePipoca.BOCA + _salto
func formas() -> Array:
	var c := CylinderShape3D.new()
	c.radius = 1.5; c.height = 0.5
	return [[c, Transform3D(Basis.IDENTITY, Vector3(0, 0.25, 0))]]
