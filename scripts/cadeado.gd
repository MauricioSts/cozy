class_name Cadeado extends Node3D
## O cadeado de numeros da bolsa: abre com o numero da casa amarela da Bia. A origem e a parte de dentro do arco: filho da argola (ou de um gancho), ele pendura e balanca em volta dela.
## As rodas sao continuas: a mao gira quanto quiser, e so sozinhas elas param em numero.
const SENHA: Array[int] = [2, 7]
const VAO := 0.34 ## do meio do corpo ao meio de cada roda
const EIXO := Vector3(0, 0.66, 0.06) ## o eixo das duas rodas, no corpo
const RAIO := 0.42
const MEIA := 0.24 ## meia largura de uma roda
const ARCO := 1.40 ## altura do topo do corpo, de onde o arco sai
const PENDE := 2.13 ## da base do corpo ate a parte de dentro do arco
const PULA := 0.28 ## quanto o arco salta ao abrir
const ABRE_S := 0.55 ## segundos ate o arco parar de lado
const FECHA_S := 0.34 ## segundos ate travar
var aberto := false
var _gira := Node3D.new() ## o eixo do balanco, na origem
var _corpo := Node3D.new()
var _arco: Node3D
var _roda: Array[Node3D] = []
var _v: Array[float] = [0.0, 0.0] ## em numeros, continuo
var _w: Array[float] = [0.0, 0.0] ## numeros por segundo
var _toque: Array[int] = [-1, -1] ## ultimo quadro em que a mao mexeu em cada uma
var _corre: Array[bool] = [false, false] ## correndo sozinha para outro numero
var _h := 0.0 ## arco para cima
var _g := 0.0 ## arco para o lado
var _tw: Tween
var _ang := 0.0
var _vel := 0.0
var _onde := Vector3.INF
var _anda := 0.0
func _init() -> void:
	add_child(_gira); _gira.add_child(_corpo)
	_corpo.add_child(_peca("cadeado_corpo"))
	_arco = _peca("cadeado_arco"); _corpo.add_child(_arco)
	for i in 2:
		_roda.append(_peca("cadeado_roda")); _corpo.add_child(_roda[i])
		_roda[i].position = EIXO + Vector3(VAO * (i * 2 - 1), 0, 0)
		_mostra(i)
	set_meta("aabb", AABB(Vector3(-0.85, -2.20, -0.42), Vector3(1.70, 2.36, 0.94)))
	set_notify_transform(true)
	_poe()
func _notification(q: int) -> void: if q == NOTIFICATION_TRANSFORM_CHANGED: set_process(true) ## mexeram nele, ou na bolsa
# ---------------------------------------------------------------- as rodas (0 = a da esquerda)
func numero(i: int) -> int: return posmod(roundi(_v[i]), 10)
func certo() -> bool: return range(2).all(func(i: int) -> bool: return numero(i) == SENHA[i] and absf(_v[i] - roundf(_v[i])) < 0.25)
func gira(i: int, quanto: float) -> void: ## em numeros. Enquanto a mao segura, chame a cada quadro, mesmo com 0: a roda fica presa nela
	_toque[i] = Engine.get_process_frames(); _corre[i] = false
	_w[i] = lerpf(_w[i], quanto / maxf(get_process_delta_time(), 0.004), 0.35)
	_roda_anda(i, quanto)
func _roda_anda(i: int, quanto: float) -> void:
	var a := roundi(_v[i]); _v[i] += quanto
	if roundi(_v[i]) != a:
		Som.toca("cadeado_tique", clampf(0.55 + absf(_w[i]) * 0.03, 0.55, 1.0), 1.0 + 0.05 * i)
		empurra(0.05 * signf(quanto) * (i * 2 - 1))
	if absf(_v[i]) > 500.0: _v[i] = fposmod(_v[i], 10.0)
	_mostra(i)
func _mostra(i: int) -> void: _roda[i].rotation.x = (_v[i] - sin(TAU * _v[i]) * 0.085) * TAU / 10.0 ## cada numero segura um pouco a roda antes de deixar passar
func assenta(dt: float, presa := -1) -> bool: ## leva cada roda solta ao numero mais perto, com mola. true = as duas pararam
	var quietas := true
	for i in 2:
		if i == presa or _corre[i] or _toque[i] == Engine.get_process_frames(): quietas = false; continue
		if _w[i] == 0.0 and _v[i] == roundf(_v[i]): continue
		var n := clampi(ceili(dt / 0.008), 1, 8); var h := dt / n
		for k in n:
			if absf(_w[i]) > 7.0: _w[i] *= exp(-4.5 * h) # embalada pela mao: passa pelos numeros perdendo forca
			else: _w[i] += ((roundf(_v[i]) - _v[i]) * 900.0 - _w[i] * 34.0) * h
			_roda_anda(i, _w[i] * h)
		if absf(_v[i] - roundf(_v[i])) < 0.005 and absf(_w[i]) < 0.15: _v[i] = roundf(_v[i]); _w[i] = 0.0; _mostra(i)
		else: quietas = false
	return quietas
func poe(a: int, b: int) -> void: _v = [float(a), float(b)]; _w = [0.0, 0.0]; _corre = [false, false]; _mostra(0); _mostra(1) ## sem gesto: ja estava assim
func embaralha(ja := false) -> void: ## as rodas correm para outros numeros. Nenhuma das duas para no da senha, nem ao lado dele
	for i in 2:
		var l := range(10).filter(func(n: int) -> bool: return mini(posmod(n - SENHA[i], 10), posmod(SENHA[i] - n, 10)) >= 2 and n != numero(i))
		var de := roundf(_v[i]); var lado := 1 - i * 2
		var ate := de + lado * (posmod(((l[randi() % l.size()] as int) - numero(i)) * lado, 10) + 10 * (1 + i))
		_w[i] = 0.0
		if ja or not is_inside_tree(): _v[i] = ate; _mostra(i); continue
		_corre[i] = true
		var t := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		t.tween_method(func(x: float) -> void: if _corre[i]: _roda_anda(i, x - _v[i]), _v[i], ate, 0.75 + 0.30 * i)
		t.tween_callback(func() -> void: _corre[i] = false)
func correndo() -> bool: return _corre[0] or _corre[1]
func roda(i: int) -> Vector3: ## no mundo, o ponto da roda i mais virado para a camera de agora, sempre dentro da janela: para a dica e o robo apontarem
	var c := get_viewport().get_camera_3d() if is_inside_tree() else null; var g := 0.0
	if c: var o := _corpo.to_local(c.global_position) - EIXO; g = clampf(atan2(o.y, o.z), -0.5, 0.5)
	return _corpo.to_global(EIXO + Vector3(VAO * (i * 2 - 1), sin(g) * RAIO, cos(g) * RAIO))
## em que roda bate o olhar (origem e direcao globais), ou -1. Cada roda e um cilindro fechado: vale o ponto em que o olhar entra nela, seja pela volta ou pela face de lado.
## Num plano reto, ou na caixa, quem olha de cima acertaria a vizinha
func qual(o: Vector3, d: Vector3, folga := 0.0) -> int:
	var t := _corpo.global_transform.affine_inverse(); var a := t * o - EIXO; var r := t.basis * d
	var q := maxf(r.y * r.y + r.z * r.z, 1e-9); var b := a.y * r.y + a.z * r.z; var k := b * b - q * (a.y * a.y + a.z * a.z - pow(RAIO + folga, 2.0))
	if k < 0.0: return -1
	var de := -(b + sqrt(k)) / q; var ate := (sqrt(k) - b) / q # o olhar esta dentro da volta entre estes dois
	var perto := INF; var quem := -1
	for i in 2:
		var x := a.x - VAO * (i * 2 - 1); var e := de; var s := ate
		if absf(r.x) > 1e-7: var u := (-(MEIA + folga) - x) / r.x; var v := (MEIA + folga - x) / r.x; e = maxf(e, minf(u, v)); s = minf(s, maxf(u, v))
		elif absf(x) > MEIA + folga: continue
		if e <= s and s > 0.0 and e < perto: perto = e; quem = i
	return quem
func regua(o: Vector3, d: Vector3) -> float: ## onde o olhar toca a roda, em numeros: cresce para baixo. A diferenca de um quadro para o outro e o quanto girar, e o numero fica debaixo do dedo
	var t := _corpo.global_transform.affine_inverse(); var a := t * o - EIXO; var r := t.basis * d
	var q := maxf(r.y * r.y + r.z * r.z, 1e-9); var b := a.y * r.y + a.z * r.z; var k := b * b - q * (a.y * a.y + a.z * a.z - RAIO * RAIO)
	var u := -(b + sqrt(maxf(k, 0.0))) / q
	var p := Vector2(a.z + r.z * u, a.y + r.y * u)
	var g := p.angle()
	if k < 0.0: g += (p.length() - RAIO) / RAIO * (1.0 if p.x * r.y - p.y * r.z > 0.0 else -1.0) # passou da beira da roda: continua contando, como se ela fosse plana dali em diante
	return -g / (TAU / 10.0)
# ---------------------------------------------------------------- o arco
func abre(ja := false) -> void: ## o arco salta e gira para o lado; pendurado, quem desce e o corpo
	aberto = true
	if _tw: _tw.kill()
	if ja or not is_inside_tree(): _h = 1.0; _g = 1.0; _poe(); return
	Som.toca("cadeado_abre", 1.0); empurra(1.3)
	_tw = create_tween()
	_tw.tween_method(func(x: float) -> void: _h = x; _poe(), _h, 1.0, 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.tween_method(func(x: float) -> void: _g = x; _poe(), _g, 1.0, ABRE_S - 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
func fecha(ja := false) -> void: ## o arco volta por cima do furo, desce e trava
	aberto = false
	if _tw: _tw.kill()
	if ja or not is_inside_tree(): _h = 0.0; _g = 0.0; _poe(); return
	_tw = create_tween()
	_tw.tween_method(func(x: float) -> void: _g = x; _poe(), _g, 0.0, FECHA_S - 0.10).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tw.tween_method(func(x: float) -> void: _h = x; _poe(), _h, 0.0, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tw.tween_callback(func() -> void: Som.toca("cadeado_fecha", 1.0); empurra(-0.9))
func _poe() -> void:
	const PERNA := Vector3(-0.44, 0, 0) # a perna que fica presa, e em volta de que o arco gira
	var g := Basis(Vector3.UP, -1.25 * _g)
	_arco.transform = Transform3D(g, Vector3(0, ARCO + PULA * _h, 0) + PERNA - g * PERNA)
	_corpo.position = Vector3(0.30 * _g, -PENDE - PULA * _h, 0) # aberto, ele fica pendurado pela curva do arco, do lado da perna presa
# ---------------------------------------------------------------- pendurado
func empurra(v: float) -> void: _vel += v * (0.3 if Salvo.op("reduzir") else 1.0); set_process(true) ## um toque: para a direita, para a esquerda
func _process(dt: float) -> void:
	var p := global_position
	var vx := 0.0 if _onde == Vector3.INF else (p - _onde).dot(global_basis.x.normalized()) / maxf(dt, 0.001)
	_onde = p
	_vel -= clampf(vx - _anda, -12.0, 12.0) * (0.12 if Salvo.op("reduzir") else 0.40); _anda = vx # a argola andou, e o corpo ficou para tras
	var prumo := -asin(clampf(global_basis.x.normalized().y, -1.0, 1.0)) # bolsa torta, cadeado reto
	var n := clampi(ceili(dt / 0.008), 1, 8); var h := dt / n
	for i in n: _vel += ((prumo - _ang) * 150.0 - _vel * 3.0) * h; _ang = clampf(_ang + _vel * h, prumo - 0.5, prumo + 0.5)
	_gira.rotation = Vector3(0, _ang * 0.22, _ang)
	if vx == 0.0 and absf(_vel) < 0.02 and absf(prumo - _ang) < 0.002: _vel = 0.0; set_process(false)
# ---------------------------------------------------------------- as pecas
static func _peca(nome: String) -> Node3D:
	if ResourceLoader.exists("res://arte/%s.glb" % nome): return Pecas.criar(nome)
	return _faz(nome)
static func _faz(nome: String) -> Node3D: ## enquanto a peca do Blender nao chega: as medidas dela, em formas simples
	var latao := Pecas.fosco(Color(0.80, 0.60, 0.26), 0.38); latao.metallic = 0.8
	var aco := Pecas.fosco(Color(0.72, 0.72, 0.70), 0.30); aco.metallic = 0.85
	if nome == "cadeado_arco":
		var p := PackedVector3Array([Vector3(-0.44, -0.30, 0)])
		for i in 13: var g := PI - PI * i / 12.0; p.append(Vector3(0.44 * cos(g), 0.40 + 0.44 * sin(g), 0))
		p.append(Vector3(0.44, -0.30, 0))
		var a := MeshInstance3D.new(); a.mesh = Etapas.tubo(p, 0.11); a.material_override = aco
		return a
	var r := Node3D.new()
	if nome == "cadeado_corpo":
		var c := Pecas.caixa(Vector3(1.6, 1.4, 0.70), Color.WHITE); c.material_override = latao; c.position = Vector3(0, 0.7, 0)
		r.add_child(c)
		for l: float in [-VAO, VAO]: var j := Pecas.caixa(Vector3(0.54, 0.80, 0.02), Color(0.10, 0.07, 0.05)); j.position = Vector3(l, 0.66, 0.35); r.add_child(j)
		return r
	var y := CylinderMesh.new(); y.top_radius = RAIO; y.bottom_radius = RAIO; y.height = MEIA * 2.0; y.radial_segments = 10; y.rings = 1
	var m := MeshInstance3D.new(); m.mesh = y; m.rotation.z = PI / 2; m.material_override = Pecas.fosco(Color(0.93, 0.88, 0.76), 0.6)
	r.add_child(m)
	for k in 10:
		var t := Label3D.new(); t.text = str(k); t.font_size = 64; t.pixel_size = 0.0052; t.modulate = Color(0.16, 0.10, 0.07); t.outline_size = 0
		var g := k * TAU / 10.0 # o numero k fica k x 36 graus acima do zero
		t.transform = Transform3D(Basis(Vector3.RIGHT, -g), Vector3(0, sin(g), cos(g)) * (RAIO + 0.006))
		r.add_child(t)
	return r
