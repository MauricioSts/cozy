class_name Ventilador extends Node3D
## Ventilador de mesa do dia de calor. Um clique liga ou desliga; o vento chega ate a cortina.
var ligado := true
var forca := 0.0 ## 0 parado, 1 no maximo: a helice embala e perde embalo devagar
var _pa: MeshInstance3D
func _ready() -> void:
	add_child(Pecas.criar("ventilador"))
	_pa = Pecas.criar("helice")
	_pa.position = Vector3(0, 2.72, 0.13); _pa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # girando, obrigaria a lampada a redesenhar a sombra todo quadro
	add_child(_pa)
	forca = 1.0 if ligado else 0.0
func _process(dt: float) -> void:
	forca = move_toward(forca, 1.0 if ligado else 0.0, dt * (0.9 if ligado else 0.45))
	if forca <= 0.0: return
	_pa.rotation.z = fmod(_pa.rotation.z - dt * forca * forca * (2.0 if Salvo.op("reduzir") else 17.0), TAU)
func alterna() -> void:
	ligado = not ligado
	Som.vento = 1.0 if ligado else 0.0
func vento() -> float: return 0.0 if Salvo.op("reduzir") else forca
