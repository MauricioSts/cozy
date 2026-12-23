class_name Trava extends Node3D
## Trava da lancheira. Aberta, fica solta na dobradica: cai, quica e se apoia no que houver embaixo. Nunca entra no balcao, na cuba nem no escorredor.
const LIMITE := 1.86 ## ate onde a dobradica abre
const LADO := 0.6 ## meia largura
const CONTORNO: Array[Vector2] = [Vector2(-0.030, 0.075), Vector2(0.027, -0.067), Vector2(0.020, 0.169), Vector2(1.181, -0.220), Vector2(1.229, -0.207), Vector2(1.268, 0.049), Vector2(1.272, 0.113), Vector2(1.250, 0.202), Vector2(1.212, 0.263), Vector2(1.155, 0.287)] ## vista de lado, em pe: altura e frente
const CUBA: Array[Vector2] = [Vector2(3.60, -2.32), Vector2(3.80, -2.25), Vector2(3.90, -2.17), Vector2(3.95, -2.11), Vector2(4.00, -2.02), Vector2(4.05, -0.96), Vector2(4.10, 0.01)] ## canto da cuba: distancia do meio e altura
var solta := false:
	set(v): solta = v; _dorme = false
var _w := 0.0 ## velocidade do giro
var _ant := Transform3D()
var _dorme := false ## apoiada, com a lancheira parada: nao gasta conta
func abre(ja := false) -> void: ## ja = sem animacao, para retomar uma etapa salva
	solta = true
	_w = 0.0 if ja else 16.0
	if ja: rotation.x = LIMITE
func fecha() -> void: solta = false; rotation.x = 0.0
func _init() -> void: set_notify_transform(true)
func _notification(q: int) -> void: ## a lancheira anda depois da conta do giro: confere de novo antes de desenhar
	if q != NOTIFICATION_TRANSFORM_CHANGED or not solta: return
	var b := _eixo()
	var a := rotation.x
	if not _entra(b, a): return
	while a > 0.12 and _entra(b, a): a -= 0.015
	rotation.x = a; _w = minf(_w, 0.0)
func _eixo() -> Transform3D: return (get_parent() as Node3D).global_transform * Transform3D(Basis.IDENTITY, position)
func _process(dt: float) -> void:
	if not solta: return
	var b := _eixo()
	var parada := b.is_equal_approx(_ant)
	if parada and _dorme: return
	_ant = b
	var g := b.basis.inverse() * Vector3.DOWN
	var a := rotation.x
	var n := clampi(ceili(dt / 0.009), 1, 8)
	var bateu := false
	for i in n:
		_w = (_w + (g.z * cos(a) - g.y * sin(a)) * 75.0 * dt / n) * exp(-2.5 * dt / n)
		a = maxf(a + _w * dt / n, 0.12)
		bateu = a > LIMITE
		a = minf(a, LIMITE)
		while a > 0.12 and _entra(b, a): a -= 0.015; bateu = true
		if bateu: _w = -_w * 0.3 if _w > 2.5 else minf(_w, 0.0)
	rotation.x = a
	_dorme = parada and bateu and _w == 0.0
static func _entra(b: Transform3D, a: float) -> bool:
	if b.origin.y > 2.2: return false
	var s := sin(a)
	var c := cos(a)
	for q in CONTORNO:
		for x: float in [-LADO, LADO]:
			var p := b * Vector3(x, q.x * c - q.y * s, q.x * s + q.y * c)
			if p.y < _piso(p) + 0.012: return true
	return false
static func _piso(p: Vector3) -> float: ## altura do que ha embaixo do ponto
	var x := absf(p.x - Pia.MEIO.x)
	var z := absf(p.z)
	if x < 6.3 and z < 4.6:
		if x > 5.9 or z >= CUBA[-1].x: return 0.06
		for i in range(1, CUBA.size()):
			if z < CUBA[i].x: return lerpf(CUBA[i - 1].y, CUBA[i].y, clampf(inverse_lerp(CUBA[i - 1].x, CUBA[i].x, z), 0.0, 1.0))
	var e := p - Jogo.ESC
	if absf(e.x) < 4.3 and absf(e.z) < 3.35: return 0.62 if absf(e.z) < 2.97 else 0.28
	return 0.0
