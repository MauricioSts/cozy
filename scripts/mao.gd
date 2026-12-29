class_name Mao extends Node
## Uma mao so: mouse, toque, controle e robo de teste escrevem aqui.
var cam: Camera3D
var pos := Vector2(640, 400)
var vel := Vector2.ZERO ## alturas de tela por segundo
var segura := false
var apertou := false
var soltou := false
var gira := 0
var desfaz := false
var controle := false
var robo := false
var parada := 0.0
var imas: Array[Vector2] = []
var _ant := Vector2.ZERO
var _p := false
var _solta := INF ## ha quanto tempo a mao soltou
var _onde := Vector2.ZERO ## e onde
var _fixa := false ## a mira esta presa ali: ver ainda()
var _pediu := false
var _toque := false ## apertou desde o ultimo quadro, mesmo que ja tenha soltado: num touchpad ou num computador lento o toque inteiro cabe entre dois quadros
var _bruto := false
func _input(e: InputEvent) -> void:
	if robo: return
	if e is InputEventMouseMotion:
		pos = e.position; controle = false; parada = 0.0
	elif e is InputEventMouseButton:
		controle = false; parada = 0.0
		if e.button_index == MOUSE_BUTTON_LEFT:
			pos = e.position
			_aciona(e.pressed)
		elif e.pressed and e.button_index in [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_WHEEL_UP]: gira = 1
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN: gira = -1
	elif e is InputEventScreenTouch and e.index == 1 and e.pressed: gira = 1 ## segundo dedo gira
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_R: gira = 1
		if e.keycode == KEY_Z: desfaz = true
	elif e is InputEventJoypadButton:
		controle = true; parada = 0.0
		if e.button_index == JOY_BUTTON_A: _aciona(e.pressed)
		if e.pressed and e.button_index in [JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_RIGHT_SHOULDER]: gira = 1
		if e.pressed and e.button_index in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_LEFT_SHOULDER]: gira = -1
		if e.pressed and e.button_index == JOY_BUTTON_X: desfaz = true
	elif e is InputEventJoypadMotion and e.axis == JOY_AXIS_TRIGGER_RIGHT:
		var b: bool = e.axis_value > 0.45
		if b != _bruto: _bruto = b; controle = true; _aciona(b)
func _notification(q: int) -> void: ## trocar de janela no meio de um gesto solta o objeto
	if q == NOTIFICATION_APPLICATION_FOCUS_OUT and not robo: _p = false; _bruto = false; _toque = false
func _aciona(b: bool) -> void:
	if Salvo.op("clicar"):
		if b: _p = not _p
	else:
		_p = b
		if b: _toque = true
func larga() -> void: ## o gesto acabou no clique: em "clicar para pegar e soltar", o proximo clique ja e outro gesto
	if Salvo.op("clicar"): _p = false
## chamado pelo jogo no comeco de cada quadro
func atualiza(dt: float) -> void:
	var e := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	var tam := cam.get_viewport().get_visible_rect().size
	if e.length() > 0.16 and not robo:
		controle = true; parada = 0.0
		var f := 1.0
		if not segura:
			for i in imas:
				if i.distance_to(pos) < tam.y * 0.06: f = 0.45
		pos += e * e.length() * dt * tam.y * 1.15 * f
	elif controle and not segura:
		for i in imas:
			if i.distance_to(pos) < tam.y * 0.06: pos = pos.lerp(i, 1.0 - exp(-dt * 6.0))
	pos = pos.clamp(Vector2.ZERO, tam)
	var p := _p or _toque
	_toque = false
	apertou = p and not segura
	soltou = segura and not p
	segura = p
	if soltou: _solta = 0.0; _onde = pos
	else: _solta += dt
	_fixa = _pediu and not segura
	_pediu = false
	vel = vel.lerp((pos - _ant) / tam.y / maxf(dt, 0.001), 1.0 - exp(-dt * 25.0))
	_ant = pos
	parada += dt
	if segura and vel.length() > 0.02: parada = 0.0
func fim_quadro() -> void:
	gira = 0; desfaz = false
## o gesto ainda vale? Enquanto a mao segura e, se s > 0, por mais s segundos: quem tem pressa aponta e solta, e a ferramenta termina ali o que ele pediu,
## em vez de voltar para casa no meio do caminho. Nesse resto a mira fica presa onde a mao soltou, e apertar de novo continua o mesmo gesto
func ainda(s := 0.0) -> bool:
	if segura: return true
	if _solta >= s: return false
	_pediu = true
	return true
func mira() -> Vector2: return _onde if _fixa else pos
var _dedo := false
func forca(p: Vector2, b: bool) -> void: ## o robo. Em "clicar para pegar e soltar" ele tambem clica duas vezes
	pos = p.clamp(Vector2.ZERO, cam.get_viewport().get_visible_rect().size) # como a de gente, a mao dele nao sai da tela
	if not Salvo.op("clicar"): _p = b
	elif b != _dedo and (b or _p): _aciona(true)
	_dedo = b
func plano(y := 0.0) -> Vector3:
	var o := cam.project_ray_origin(mira())
	var d := cam.project_ray_normal(mira())
	if absf(d.y) < 0.0001: return o
	return o + d * ((y - o.y) / d.y)
func plano_z(z: float) -> Vector3:
	var o := cam.project_ray_origin(mira())
	var d := cam.project_ray_normal(mira())
	return o + d * ((z - o.z) / d.z)
func treme(forte: float, s: float) -> void:
	if controle: Input.start_joy_vibration(0, forte * 0.5, forte, s)
	elif robo: return
	elif OS.has_feature("web") or OS.has_feature("mobile"): Input.vibrate_handheld(int(s * 1000.0), forte)
