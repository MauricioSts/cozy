class_name Etapas extends Node
## As 12 etapas da fase, em ordem. Cada gesto espera a mao do jogador.
## O ritual e o mesmo todo dia; o que muda (o que se prepara, o que volta, o tempo la fora) esta em funcoes que cada dia troca.
## Aqui mora o primeiro dia. Os outros estendem esta classe: ver etapas_chuva.gd.
signal quadro(dt: float)
const CEL := 0.6
var j: Jogo
var m: Mao
var pecas: Array[Dictionary] = []
var grade: Grade
var pediu_desfazer := false
var historico: Array = []
var bowl: MeshInstance3D
var tabua: MeshInstance3D
var faca: Node3D
var garrafa: Node3D
var trouxa: Node3D
var pote: Node3D
var _res := 0.0
func _init(jogo: Jogo) -> void:
	j = jogo; m = jogo.mao
	grade = Grade.new(j.fase)
var _de := 0 ## etapa em que o jogo recomeca
func monta(n: int) -> void: ## poe tudo no lugar, ainda atras da tela de abertura
	bowl = poe("composteira", Vector3(-12.9, 0, -2.6))
	tabua = poe("tabua", Vector3(-7.2, 0, 0.3))
	tabua.set_meta("chao", true)
	j.fis.poe(tabua, "madeira", 5.0)
	j.fis.poe(bowl, "metal", 5.0, false, _tigela())
	if n >= 12: n = 0; Salvo.zera_fase()
	_de = n
	poe_mesa(n)
	if n > 0: arruma(n)
func comeca() -> void:
	var n := _de
	if n > 0: toque_inicial()
	elif not j.arg.has("robo") or j.arg.has("abertura"): await abertura()
	var nomes := ["abrir", "preparar", "encaixar", "completar", "fechar", "personalizar", "bilhete", "entregar", "dia", "volta", "lavar", "guardar"]
	for i in range(n, 12):
		j.etapa = i
		print("ETAPA ", i + 1, " ", nomes[i], " t=", Time.get_ticks_msec() / 1000.0)
		await call(["abrir", "preparar", "encaixar", "completar", "fechar", "personalizar", "bilhete_etapa", "entregar", "dia", "lancheira_volta", "lavar", "guardar"][i])
		j.guia = {}
		Salvo.dados.etapa = i + 1
		Salvo.grava()
	print("FASE COMPLETA t=", Time.get_ticks_msec() / 1000.0)
	await fim()
## a cozinha inteira amanhecendo, o nome do jogo, e a camera desce ate a lancheira. Um toque encurta.
func abertura() -> void:
	j.olha(Vector3(-3.2, 12.2, 25.5), Vector3(-3.2, 6.6, -8), 45.0, 0.0)
	j.hora(0.0)
	j.create_tween().tween_method(j.hora, 0.0, 0.10, 4.5)
	j.hud.titulo(true)
	var s := 0.0
	while s < 3.0:
		var dt: float = await quadro
		s += dt
		if not m.apertou or j.hud.ocupado(): continue
		if await no_vidro(): s = minf(s, 0.4); continue
		if j.escolhe(j.brinq) == null: break # tocar no vazio pula a abertura; tocar numa coisa da casa conta algo sobre ela
		j.brinca(); s = minf(s, 0.4)
	j.hud.titulo(false)
	if j.cartoes.novo(): await j.cartoes.visita(true) # o dia comeca no desenho que ela deixou
	j.vai("abrir", 2.2)
	await espera(2.1)
## o toque foi no vidro da janela, e hoje da para mexer nele? Devolve se foi
func no_vidro() -> bool: return false
# ---------------------------------------------------------------- a bancada posta
## Tudo o que a manha usa ja esta sobre o balcao desde a abertura. Nada surge: cada coisa sai do seu lugar e, se nao foi usada, volta.
const MESA := {"jarra": [Vector3(-12.7, 0, 0.75), 0.0, "plastico"], "coco": [Vector3(-16.3, 0, -2.7), 0.0, "madeira"],
	"cortador": [Vector3(-10.95, 0, 3.9), 0.3, "metal"], "colher": [Vector3(-16.0, 0.14, 3.4), 0.75, "madeira"],
	"pote_tampa": [Vector3(-12.7, 0.05, 3.3), 0.0, "plastico"], "garrafa_tampa": [Vector3(-14.1, 0, -0.5), 0.0, "plastico"],
	"prato": [Vector3(-8.85, 0, -4.25), 0.0, "plastico"], "saco_polvilho": [Vector3(-7.6, 0, -6.9), 0.25, "mole"], "batata": [Vector3(-1.9, 0, -6.0), -0.5, "mole"]}
const BANANA := Vector3(-12.7, 0, -5.95) ## onde ela espera a vez
const TABUA := Vector3(-7.2, 0.3, 0.3) ## meio da tabua: onde cada coisa e preparada
const LEMBRA := {"jarra": "L_JARRA", "coco": "L_COCO", "cortador": "L_CORTADOR", "saco_polvilho": "L_POLVILHO"} ## ditas ao tocar, ou na primeira vez que a mao leva
var mesa := {} ## nome -> no
func poe_mesa(n: int) -> void:
	if n >= 9: return # a tarde o balcao ja foi arrumado
	for k: String in ["jarra", "coco", "saco_polvilho", "batata"] + (["cortador", "colher", "prato"] if n < 4 else []) + (["pote_tampa", "garrafa_tampa"] if n < 2 else []): poe_coisa(k, MESA[k], LEMBRA.get(k, ""))
	if n >= 4: return
	poe_faca(Vector3(-11.25, 0.16, -0.2))
	poe_guardanapo(Vector3(-14.85, 0, 4.55)) # com a colher em cima
	if n >= 2: return
	mesa["fatias"] = []
	for i in 4:
		var fa := poe("fatia", lugar_da_fatia(i), i * 1.3)
		fa.name = "fatia%d" % i
		j.fis.poe(fa, "mole", 1.0); j.fis.modo(fa, Fisica.FIXO) # paradas, mas quem passa desvia delas
		mesa.fatias.append(fa)
	pote = faz_pote(Vector3(-5.1, 0, -3.7))
	garrafa = faz_garrafa(Vector3(-15.6, 0, 0.4))
	mesa["banana"] = Banana.new()
	j.add_child(mesa.banana)
	mesa.banana.position = BANANA; mesa.banana.rotation.y = 0.07 # o cabinho passa por tras do prato
	bolachas()
func poe_coisa(k: String, l: Array, lembra := "") -> MeshInstance3D: ## l = [lugar, giro, familia do toque]
	var o := poe(j.peca(k), l[0], l[1])
	o.name = k
	o.set_meta("som", "toque_" + l[2])
	if lembra != "": o.set_meta("lembra", lembra)
	if k == "prato": # raso: o que se prepara pousa no fundo dele
		var f := CylinderShape3D.new()
		f.radius = 1.9; f.height = 0.10
		j.fis.poe(o, l[2], 1.0, false, [[f, Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0))]]); o.set_meta("chao", true)
	else: j.fis.poe(o, l[2], 1.0)
	j.brinq.append(o)
	mesa[k] = o
	return o
func poe_faca(p: Vector3) -> void:
	var f := Node3D.new()
	j.add_child(f)
	f.name = "faca"
	f.add_child(Pecas.criar("faca"))
	f.position = p; f.rotation = Vector3(PI / 2, PI / 2, 0)
	f.set_meta("casa", [f.position, f.rotation])
	j.fis.poe(f, "metal", 1.0)
	mesa["faca"] = f
func novo_guardanapo() -> PanoDobra: return PanoDobra.new() ## a estampa e do dia
func poe_guardanapo(p: Vector3) -> void: ## dobrado em quatro
	var g := novo_guardanapo()
	g.dobras = [[Vector3.ZERO, Vector3(1, 0, 0), 1.0], [Vector3.ZERO, Vector3(0, 0, 1), 1.0]]
	g.refaz(); j.add_child(g); g.position = p
	mesa["guardanapo"] = g
static func no_prato(i: int) -> Vector3: return (MESA.prato[0] as Vector3) + Vector3(-0.64 if i % 2 == 0 else 0.64, 0.10, -0.62 if i < 2 else 0.62)
func tira_da_mesa(k: String) -> void:
	if not mesa.has(k): return
	var n: Variant = mesa[k]
	mesa.erase(k)
	if is_instance_valid(n) and n is Node3D: j.fis.tira(n); j.brinq.erase(n); (n as Node3D).queue_free()
# ---------------------------------------------------------------- ajudas
const AREA := Rect2(-12.2, -5.1, 8.2, 9.8) ## parte do balcao que aparece ao lado da lancheira
const BALCAO := Rect2(-18.4, -5.0, 14.4, 9.9) ## o balcao todo, a esquerda da lancheira
func _tigela() -> Array: ## fundo e parede em gomos, para as cascas caberem dentro
	var r: Array = []
	var f := CylinderShape3D.new()
	f.radius = 1.2; f.height = 0.2
	r.append([f, Transform3D(Basis.IDENTITY, Vector3(0, 0.08, 0))])
	for i in 14:
		var a := TAU * i / 14.0
		r.append([Jogo._cx(0.12, 1.55, 0.78), Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.BACK, -0.30), Vector3(cos(a) * 1.46, 0.80, sin(a) * 1.46))])
		r.append([Jogo._cx(0.12, 0.40, 0.62), Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.BACK, -0.656), Vector3(cos(a) * 1.167, 0.253, sin(a) * 1.167))]) # o canto do fundo e redondo: sem isto, uma ponta fina passava por ele
	return r
func poe(nome: String, p: Vector3, ry := 0.0, pai: Node3D = null) -> MeshInstance3D:
	var o := Pecas.criar(nome)
	(pai if pai else j).add_child(o)
	o.position = p; o.rotation.y = ry
	return o
func _na_tela(n: Node3D) -> bool: ## o meio dele esta onde a mao alcanca com folga?
	var q := j.na_tela(meio_de(n)) / j.get_viewport().get_visible_rect().size
	return q.x > 0.03 and q.x < 0.97 and q.y > 0.04 and q.y < 0.96
func meio_de(n: Node3D) -> Vector3: return n.global_transform * Pecas.limites(n).get_center()
func espera(s: float) -> void: await j.get_tree().create_timer(s).timeout
func anda(n: Node3D, p: Vector3, s := 0.35, r: Variant = null) -> Tween:
	var t := j.create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(n, "global_position", p, s)
	if r != null: t.tween_property(n, "rotation", r, s)
	_troca(n, t)
	return t
## escorrega pelo balcao sem sair dele: atrito, um tranco leve e o som de arrastar
func desliza(n: Node3D, p: Vector3, s: float) -> void:
	j.fis.modo(n, Fisica.FIXO)
	var a := n.global_position
	var ant := a
	var t := 0.0
	while t < 1.0:
		var dt: float = await quadro
		t = minf(1.0, t + dt / s)
		var q := a.lerp(p, smoothstep(0.0, 1.0, t))
		_atrito(n, q - ant, dt)
		n.global_position = q + Vector3.UP * _apoio(n)
		ant = q
	_atrito(n, Vector3.ZERO, 1.0)
	n.rotation.x = 0.0; n.rotation.z = 0.0
	n.global_position = p
var _raspa := 0.0
func _atrito(n: Node3D, d: Vector3, dt: float) -> void:
	var v := d.length() / maxf(dt, 0.0001)
	if Som._lacos.has("arrasto"): Som.laco("arrasto", clampf(v * 0.13, 0.0, 1.0), -1.0, clampf(0.82 + v * 0.028, 0.82, 1.25))
	else:
		_raspa += d.length()
		if _raspa > 0.28: _raspa = 0.0; Som.toca("arrasta", clampf(v * 0.10, 0.2, 1.0), clampf(0.85 + v * 0.015, 0.85, 1.25))
	var k := 1.0 - exp(-dt * 12.0) # trepida de leve e empina contra o movimento
	n.rotation.z = lerpf(n.rotation.z, clampf(d.x / maxf(dt, 0.0001) * 0.0016, -0.022, 0.022) * (0.75 + 0.25 * sin(n.position.x * 9.0)), k)
func _apoio(n: Node3D) -> float: return absf(sin(n.rotation.z)) * 3.8 ## inclinada, a lancheira gira sobre a quina de baixo: sem isto a quina entraria no balcao
## sobe, atravessa e desce: nunca corta a borda da cuba nem o balcao
func arco(n: Node3D, p: Vector3, s := 0.9, rot: Variant = null, alto := 0.8, por: Variant = null) -> Tween: ## por = giro no meio do caminho
	var a := n.global_position
	var r0 := n.quaternion
	var r1 := Quaternion.from_euler(rot) if rot != null else r0
	var y1 := maxf(maxf(a.y, p.y), 0.0) + alto
	var t := j.create_tween()
	t.tween_method(func(x: float) -> void:
		var h := smoothstep(0.22, 0.80, x)
		var y := lerpf(a.y, y1, smoothstep(0.0, 0.32, x)) if x < 0.5 else lerpf(y1, p.y, smoothstep(0.68, 1.0, x))
		n.global_position = Vector3(lerpf(a.x, p.x, h), y, lerpf(a.z, p.z, h))
		if x >= 1.0 and rot != null: n.rotation = rot
		elif por != null:
			var rm := Quaternion.from_euler(por)
			n.quaternion = r0.slerp(rm, h * 2.0) if h < 0.5 else rm.slerp(r1, h * 2.0 - 1.0)
		else: n.quaternion = r0.slerp(r1, h), 0.0, 1.0, s)
	_troca(n, t)
	return t
## o jogador empurra a peca pelo balcao ate perto do alvo. Ela so desliza: nao levanta nem afunda. A camera acompanha.
func empurra(n: Node3D, alvo: Vector3, faixa: Callable, frente := 3.5) -> void:
	var lado := signf(alvo.x - n.position.x)
	var foco := func() -> Vector3: return Vector3(n.position.x + lado * frente, 0, n.position.z * 0.5 + 0.3)
	j.olha(foco.call() + Jogo.INCL, foco.call(), 30.0, 1.0)
	await espera(0.9)
	while (alvo.x - n.position.x) * lado > 0.08:
		var falta := absf(alvo.x - n.position.x)
		var c := n.position + Vector3(0, 1.3, 0.4)
		guia(j.base, c, c + Vector3(lado * minf(falta + 1.5, 9.0), 0, 0))
		await pega([n], 0.05)
		Som.toca("pega", 0.8)
		var dif := n.position.x - m.plano(1.3).x
		var quer := n.position.x
		var na_mao := true
		while (na_mao or (quer - n.position.x) * lado > 0.05) and (alvo.x - n.position.x) * lado > 0.08: # solta depressa, ela ainda escorrega ate onde a mao a mandou
			var dt: float = await quadro
			if j._cam_t and j._cam_t.is_valid(): j._cam_t.kill()
			if not na_mao and m.apertou and j.sobre(n, 0.05) >= 0.0: na_mao = true; dif = n.position.x - m.plano(1.3).x # pega no meio do caminho
			if na_mao: quer = m.plano(1.3).x + dif; na_mao = m.segura
			var x := lerpf(n.position.x, quer, 1.0 - exp(-dt * 6.5))
			x = n.position.x + clampf(x - n.position.x, -17.0 * dt, 17.0 * dt)
			x = clampf(x, minf(alvo.x, 0.0), maxf(alvo.x, 0.0))
			var p := Vector3(x, 0.0, faixa.call(x))
			_atrito(n, Vector3(p.x - n.position.x, 0.0, p.z - n.position.z), dt)
			n.position = p + Vector3.UP * _apoio(n)
			j.cam.position = j.cam.position.lerp(foco.call() + Jogo.INCL, 1.0 - exp(-dt * 4.0))
		_atrito(n, Vector3.ZERO, 1.0)
		n.position.y = _apoio(n)
	n.rotation.z = 0.0
	n.position.y = 0.0
	m.treme(0.3, 0.06)
func _troca(n: Node3D, t: Tween) -> void: ## um movimento por vez em cada objeto
	if n.has_meta("tw"):
		var a: Tween = n.get_meta("tw")
		if a and a.is_valid(): a.kill()
	t.bind_node(n) # some junto com o objeto: desfazer o corte pode apagar um pedaco no ar
	n.set_meta("tw", t)
	j.fis.modo(n, Fisica.FIXO)
	if j.fis.tem(n): j.fis.c[n].vai = null
func some(n: Node3D, p: Vector3, s := 0.5) -> void: ## sai de cena de verdade, nao fica escondido no balcao
	if n: anda(n, p, s).chain().tween_callback(n.queue_free)
func pula(n: Node3D, p: Vector3, alto := 1.6, s := 0.45) -> Tween:
	var a := n.global_position
	var t := j.create_tween()
	t.tween_method(func(x: float) -> void: n.global_position = a.lerp(p, x) + Vector3.UP * alto * 4.0 * x * (1.0 - x), 0.0, 1.0, s)
	_troca(n, t)
	return t
## pula ate p (ou o lugar vago mais perto) e assenta com peso. Se a linha reta corta algo alto, como a tampa aberta, contorna
func pousa(n: Node3D, p: Vector3, alto := 1.2, s := 0.4, area := AREA) -> Vector3: ## devolve onde vai cair
	var a := n.global_position
	var q := j.fis.vaga(n, p, area) + Vector3.UP * 0.10
	var ponto := func(k: Array, x: float) -> Vector3: # k = quando x anda, quando z anda, altura do salto, quanto vem para a frente antes e, se houver, a altura que ele mantem no caminho todo
		var y: float = lerpf(a.y, q.y, x) + k[4] * 4.0 * x * (1.0 - x) if k.size() < 7 else lerpf(lerpf(a.y, k[6], smoothstep(0.0, 0.20, x)), q.y, smoothstep(0.82, 1.0, x))
		return Vector3(lerpf(a.x, q.x, smoothstep(k[0], k[1], x)), y, lerpf(a.z + k[5] * smoothstep(0.0, 0.25, x), q.z, smoothstep(k[2], k[3], x)))
	var vai: Array = []
	var menos := 1 << 30
	var passos := clampi(ceili(a.distance_to(q) / 0.45), 16, 30) # de longe, 16 pontos pulavam a quina da tampa
	var onde_ve: Array = range(1, passos).map(func(i: int) -> float: return i / float(passos)) + [0.03, 0.87, 0.89, 0.91, 0.925, 0.94, 0.96, 0.975] # rente ao pouso, mais de perto: ali um passo inteiro pulava o vizinho
	for k: Array in [
			[0.0, 1.0, 0.0, 1.0, 1.0, 0.0], [0.0, 1.0, 0.0, 1.0, 1.7, 0.0], # reto; reto e mais alto
			[0.0, 0.6, 0.4, 1.0, 1.0, 0.0], [0.4, 1.0, 0.0, 0.6, 1.0, 0.0], # primeiro x; primeiro z
			[0.10, 0.62, 0.5, 1.0, 1.0, maxf(0.0, -0.9 - a.z)], # pela frente
			[0.12, 0.50, 0.50, 0.86, 1.0, 0.0, 0.0], [0.16, 0.52, 0.52, 0.88, 1.0, maxf(0.0, -0.9 - a.z), 0.0], # um lado de cada vez e por cima de tudo: quem mora encostado na tampa so vai para o fundo depois de passar por ela
			[0.0, 1.0, 0.0, 1.0, 0.0, 0.0], [0.0, 0.6, 0.4, 1.0, 0.0, 0.0]]: # rasteiro: atras da tampa inclinada, qualquer salto bate nela
		k[4] = maxf(alto, j.fis.topo(n, ponto.call(k, 0.5)) * 0.6) * k[4] if k[4] > 0.0 else 0.12
		if k.size() > 6:
			for i in 7: k[6] = maxf(k[6], j.fis.topo(n, ponto.call(k, 0.2 + 0.1 * i)) + 0.30)
		var bate := 0 # atravessar conta muito; raspar conta pouco, mas conta: quem voa empurra quem esta no balcao para dentro da tabua
		for x: float in onde_ve:
			var q0: Vector3 = ponto.call(k, x)
			if j.fis.toca(n, q0, 0.03): bate += 100 if j.fis.toca(n, q0) else 1
		if bate < menos: menos = bate; vai = k
		if bate == 0: break
	var t := j.create_tween()
	var voa := func(x: float) -> void:
		var ir: Vector3 = ponto.call(vai, x)
		var espere := j.fis.cede(n, ir)
		t.set_speed_scale(0.1 if espere else 1.0)
		if not espere: n.global_position = ir
	t.tween_method(voa, 0.0, 1.0, s * (1.5 if vai[1] <= vai[2] else 1.0 if vai[3] == 1.0 and vai[1] == 1.0 else 1.3))
	_troca(n, t)
	if j.fis.tem(n): j.fis.c[n].vai = q
	t.tween_callback(j.fis.larga.bind(n))
	return q
## peca solta que foi empurrada para fora da tela volta sozinha para onde a mao alcanca: sem isto a fase ficaria sem saida
var _resgate: Tween
func _resgata(l: Array) -> void:
	if j.camera_anda() or (_resgate and _resgate.is_running()): return # um de cada vez, para nao se cruzarem no ar
	var t := j.get_viewport().get_visible_rect().size
	for n: Node3D in l:
		if not j.fis.tem(n) or j.fis.c[n].modo != Fisica.SOLTO: continue
		var q := j.na_tela(meio_de(n)) / t
		if q.x > 0.04 and q.x < 0.96 and q.y > 0.06 and q.y < 0.88: continue
		if (n.get_meta("resgate", Vector3.INF) as Vector3).distance_to(n.global_position) < 0.5: continue
		q = q.clamp(Vector2(0.14, 0.16), Vector2(0.86, 0.78)) * t
		var o := j.cam.project_ray_origin(q)
		var d := j.cam.project_ray_normal(q)
		var p := o - d * (o.y / d.y)
		var area: Rect2 = {"balcao": AREA, "preparo": AREA, "bancada": BALCAO, "escolha": BALCAO}.get(j.vista, Rect2(p.x - 1.5, p.z - 1.5, 3.0, 3.0))
		Som.toca_em("pega", j.lado(p), 0.6)
		n.set_meta("resgate", pousa(n, p, 1.2, 0.5, area))
		_resgate = n.get_meta("tw")
		return
func guia(no: Node3D, de: Vector3, para: Variant = null, segura := 0.0) -> void:
	j.guia = {"no": no, "de": de, "segura": segura}
	if para != null: j.guia["para"] = para
	if de.distance_to(meio_de(no)) < 0.01: j.guia["segue"] = true
var _pego: Node3D ## ja esta na mao: a proxima espera recebe este objeto sem outro clique
## espera a mao pegar um destes objetos. depois = outras listas, que so contam se nada de l estiver debaixo da mao
func pega(l: Array, folga := 0.15, depois: Array = []) -> Node3D:
	if is_instance_valid(_pego):
		var n := _pego
		_pego = null
		if n in l and m.segura: j.guia = {}; return n
	while true:
		var ja := _cedo and m.segura
		_cedo = false
		if not ja: await quadro
		_resgata(l)
		if (m.apertou or ja) and not j.hud.ocupado():
			var n := j.escolhe(l, folga)
			for x: Array in depois:
				if n == null: n = j.escolhe(x, 0.05)
			if n:
				if not j.guia.get("esfrega", false): j.guia = {}
				return n
			j.brinca()
	return null
## gesto que acaba no proprio clique
func clica(l: Array, folga := 0.15, depois: Array = []) -> Node3D:
	var n := await pega(l, folga, depois)
	m.larga()
	return n
var _cedo := false ## a mao apertou de novo enquanto o objeto terminava o caminho: a proxima espera recebe este aperto
## puxar, abrir, enrolar: o objeto tem peso e vem atras da mao, mas vale onde ela aponta. Quem puxa e solta depressa nao perde o que pediu: ele termina o caminho sozinho.
## x = onde ele esta; ate = dali em diante a mao ja nao precisa; leve = quao depressa ele vem; veloz = o maximo por segundo;
## pede() = ate onde a mao o quer agora; anda(x, quanto andou, dt) = poe o objeto la. Devolve onde ele ficou
func acompanha(x: float, ate: float, leve: float, veloz: float, pede: Callable, anda_: Callable) -> float:
	var quer := x
	var na_mao := true
	while x < ate and (na_mao or quer - x > 0.008):
		var dt: float = await quadro
		if na_mao: quer = pede.call(); na_mao = m.segura
		elif m.apertou: _cedo = true
		var a := x
		x = minf(lerpf(a, quer, 1.0 - exp(-dt * (leve if na_mao else maxf(leve, 14.0)))), a + veloz * dt)
		anda_.call(x, x - a, dt)
	return x
var _mira := Vector3.ZERO ## para onde a mao quer levar, mesmo com o objeto preso num ima
var _pega := Vector3.ZERO ## em que ponto da peca a mao segura
var _roda := false ## a peca na mao ainda esta girando
## gira na mao ate o angulo pedido. Se ali dentro bateria em alguem, espera subir (leva() cuida disso) e so depois vira
func vira_na_mao(n: Node3D, ang: float, dt: float) -> void:
	var a := lerp_angle(n.rotation.y, ang, 1.0 - exp(-dt * 16.0))
	_roda = absf(angle_difference(n.rotation.y, ang)) > 0.03
	if not _roda or not j.fis.toca_em(n, Transform3D(Basis(Vector3.UP, a), n.global_position)): n.rotation.y = a
## puxao de ima para p: enquanto esta baixa, a peca sobe antes de ir para o lado. Assim nao atravessa quem esta no caminho
func ima(n: Node3D, p: Vector3, k: float) -> void:
	var q := n.global_position
	var lado := k * clampf(1.0 - maxf(0.0, p.y - 0.15 - q.y) * 5.0, 0.0, 1.0)
	n.global_position = Vector3(lerpf(q.x, p.x, lado), lerpf(q.y, p.y, k), lerpf(q.z, p.z, lado))
## leva o objeto com a mao ate soltar; o objeto tem peso, passa por cima do que encontra e pende com o movimento.
## resta = segundos em que ele, ja solto, ainda termina o que a mao pediu (ver Mao.ainda); extra poe _feito = true quando nao falta mais nada
var _feito := false
func leva(n: Node3D, alto := 1.0, extra := Callable(), resta := 0.0) -> void:
	Som.toca("pega", 0.8)
	if n.has_meta("lembra") and not n.has_meta("lembrada"): n.set_meta("lembrada", true); j.lembra(n)
	m.treme(0.15, 0.03)
	var voava: bool = n.has_meta("tw") and (n.get_meta("tw") as Tween).is_valid()
	if voava: (n.get_meta("tw") as Tween).kill()
	var corpo := j.fis.tem(n)
	var solido := corpo or j.fis.c.keys().any(func(o: Variant) -> bool: return is_instance_valid(o) and n.is_ancestor_of(o))
	var lim := Transform3D(n.global_basis, Vector3.ZERO) * Pecas.limites(n)
	var y0 := n.global_position.y
	var chao := j.fis.chao(n.global_position) if voava else maxf(y0, 0.0) # pega no ar, a mao trabalha na altura do balcao, nao na do voo
	var c := meio_de(n)
	var dif := n.global_position - m.plano(c.y)
	dif.y = 0.0
	var t := 0.0
	var preso := false
	var pende := Vector2.ZERO
	var vp := Vector2.ZERO
	var y := y0
	var muro := 0.0
	_roda = false
	var bal := minf(1.0, 1.3 / maxf(lim.size.x, lim.size.z)) # peca comprida balanca menos: a ponta dela anda mais
	_feito = false
	while m.ainda(resta) and (m.segura or not _feito):
		var dt: float = await quadro
		t = minf(1.0, t + dt * 7.0)
		_pega = dif * (1.0 - 0.5 * t)
		var a := m.plano(chao + alto) + _pega
		var quer := lerpf(y0, chao + alto, t)
		if solido:
			a.z = maxf(a.z, Jogo.fundo(a.x + lim.position.x, a.x + lim.end.x) - lim.position.z)
			var logo := n.global_position.move_toward(Vector3(a.x, n.global_position.y, a.z), 1.1) # quem esta no caminho: sobe antes de esbarrar
			var borda := maxf(maxf(muro, j.fis.topo(n, logo)), maxf(j.fis.topo(n, n.global_position), j.fis.topo(n, a))) + 0.22
			if _roda: borda = maxf(borda, j.fis.topo(n, n.global_position, true) + 0.22)
			quer = maxf(quer, borda)
			var solta := 1.0 - clampf((borda - 0.30 - y) * 1.6, 0.0, 0.97) # obstaculo mais alto que a mao: primeiro sobe, depois passa por cima
			a.x = lerpf(n.global_position.x, a.x, solta); a.z = lerpf(n.global_position.z, a.z, solta)
		y = lerpf(y, quer, 1.0 - exp(-dt * 16.0))
		a.y = y
		_mira = a
		if not preso:
			if corpo:
				j.fis.modo(n, Fisica.MAO)
				j.fis.puxa(n, a)
			else:
				var q := n.global_position.lerp(a, 1.0 - exp(-dt * 17.0))
				muro = j.fis.barra(n, q) if solido else 0.0
				if muro > 0.0: q.x = n.global_position.x; q.z = n.global_position.z # sem corpo nao ha quem o segure: so anda depois de subir o bastante
				n.global_position = q
		preso = extra.is_valid() and extra.call(dt) == true
		if preso and corpo: j.fis.modo(n, Fisica.FIXO)
		if corpo: # balanco de mola: atrasa e passa um pouco do ponto
			var d := minf(dt, 0.033)
			vp += ((m.vel * 0.16).limit_length(0.30) - pende) * 150.0 * d - vp * 15.0 * d
			pende += vp * d
			n.rotation.x = -pende.y * 0.7 * bal; n.rotation.z = -pende.x * bal
	j.fis.modo(n, Fisica.FIXO)
	if corpo: n.rotation = Vector3(0, n.rotation.y, 0)
func volta(n: Node3D, p: Vector3, som := "nao_cabe", area := AREA) -> void:
	Som.toca(som, 0.7)
	if j.fis.tem(n): pousa(n, p, 0.9, 0.34, area)
	else: arco(n, p, 0.42, null, 0.5) # por cima do que estiver no caminho
func perto(n: Node3D, p: Vector3, r: float) -> bool:
	var c := meio_de(n)
	return Vector2(c.x - p.x, c.z - p.z).length() < r
func leva_ate(l: Array, alvo: Vector3, raio: float, chegou: Callable, alto := 1.3) -> void:
	while not l.is_empty():
		guia(l[0], meio_de(l[0]), alvo)
		var n: Node3D = await pega(l)
		if n.has_meta("tw") and (n.get_meta("tw") as Tween).is_running(): (n.get_meta("tw") as Tween).kill()
		var p: Vector3 = n.get_meta("casa", n.global_position)
		n.set_meta("casa", p)
		await leva(n, alto)
		var q := m.plano(alvo.y + 0.6) ## vale onde a mao aponta ou onde o objeto esta
		if perto(n, alvo, raio) or Vector2(q.x - alvo.x, q.z - alvo.z).length() < raio:
			l.erase(n)
			await chegou.call(n)
		else: volta(n, p, "pega", BALCAO if BALCAO.has_point(Vector2(p.x, p.z)) else Rect2(p.x - 1.5, p.z - 1.5, 3.0, 3.0)) # longe da lancheira (mochila), volta para perto de onde estava: nunca para fora da tela
func aparas_na_tigela() -> int: return j.fis.c.keys().filter(func(n: Variant) -> bool: return is_instance_valid(n) and (n as Node).has_meta("no_lixo")).size() + bowl.get_child_count()
func no_lixo(n: Node3D, corpo := Callable()) -> void: ## cai na composteira e se acomoda la dentro. corpo(escala) = a forma de quem um cilindro nao descreve
	j.fis.tira(n)
	var k := 0.52 if n.name.begins_with("casca") else 0.62
	var es := n.scale * k
	var a := Pecas.limites(n)
	var f: Shape3D
	var em := Transform3D(Basis.IDENTITY, a.get_center() * es)
	var t := a.size * es
	if corpo.is_valid(): f = corpo.call(es.x); em = Transform3D.IDENTITY
	elif maxf(t.x, t.z) > 2.2 * maxf(t.y, minf(t.x, t.z)): # palito: comprido e fino
		f = CapsuleShape3D.new()
		f.radius = maxf(0.06, maxf(t.y, minf(t.x, t.z)) * 0.5); f.height = maxf(t.x, t.z)
		em.basis = Basis(Vector3.BACK if t.x > t.z else Vector3.RIGHT, PI / 2)
	else:
		f = CylinderShape3D.new()
		f.radius = clampf(maxf(t.x, t.z) * 0.5, 0.12, 0.72); f.height = clampf(t.y, 0.10, 0.45)
	var vai := bowl.global_position + Vector3(randf_range(-0.3, 0.3), 1.35, randf_range(-0.25, 0.25)) + (n.global_position - meio_de(n)) * k
	var sobe := func(p: Vector3) -> Vector3: # por cima do que ja esta la dentro, e nao no meio dele
		for i in 24:
			if j.fis.cabe(f, Transform3D(n.global_basis.orthonormalized(), p) * em): break
			p.y += 0.10
		return p
	n.create_tween().tween_property(n, "scale", es, 0.25)
	pula(n, sobe.call(vai), 0.7, 0.28)
	await espera(0.29)
	if not is_instance_valid(n): return
	n.global_position = sobe.call(n.global_position)
	j.fis.poe(n, "mole", 0.6, true, [[f, em]])
	n.set_meta("ignora_topo", true)
	j.fis.larga(n)
	n.set_meta("no_lixo", true)
	Som.toca("lixo", 0.8)
	j.quica(bowl, 0.03)
func leva_tigela(p: Vector3, s := 0.6) -> void: ## o que esta dentro vai junto
	for n: Variant in j.fis.c.keys():
		if is_instance_valid(n) and (n as Node).has_meta("no_lixo"):
			j.fis.tira(n)
			(n as Node3D).reparent(bowl)
	anda(bowl, p, s)
func esvazia_tigela() -> void:
	for n in bowl.get_children(): n.queue_free()
func migalhas(p: Vector3, n := 7, cor := Color(0.93, 0.80, 0.55)) -> void:
	for i in n:
		var c := Pecas.migalha(randf_range(0.04, 0.11), cor)
		j.add_child(c)
		c.global_position = p + Vector3(randf_range(-0.2, 0.2), 0.3, randf_range(-0.2, 0.2))
		c.rotation = Vector3(randf(), randf(), randf()) * 3.0
		var d := p + Vector3(randf_range(-0.9, 0.9), 0.02, randf_range(-0.7, 0.8))
		pula(c, d, 0.5, randf_range(0.2, 0.4))
		var t := j.create_tween()
		t.tween_property(c, "scale", Vector3.ZERO, 0.5).set_delay(2.5)
		t.tween_callback(c.queue_free)
static func tubo(pts: PackedVector3Array, r: float) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in pts.size():
		var t := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var a := t.cross(Vector3.RIGHT if absf(t.x) < 0.8 else Vector3.UP).normalized()
		var b := t.cross(a)
		for k in 13:
			var f := TAU * k / 12.0
			st.set_uv(Vector2(k / 12.0, i * 0.4))
			st.set_normal(a * cos(f) + b * sin(f))
			st.add_vertex(pts[i] + (a * cos(f) + b * sin(f)) * r)
	for i in pts.size() - 1:
		for k in 12:
			var q := i * 13 + k
			for x: int in [q, q + 13, q + 1, q + 1, q + 13, q + 14]: st.add_index(x)
	return st.commit()
# ---------------------------------------------------------------- 1. abrir
func abrir(continua := false) -> void:
	j.vai("abrir", 0.0 if not continua else 1.0)
	if not continua: j.hud.mostra("COMECA")
	await solta_travas()
	j.hud.mostra("TAMPA")
	await levanta_tampa()
	j.hud.mostra("")
	await espera(0.5)
func solta_travas() -> void: ## puxar com a unha, como na vida real, ou so clicar
	var aberta := [false, false]
	while false in aberta:
		var k := aberta.find(false)
		var c := meio_de(j.travas[k])
		guia(j.travas[k], c, c + Vector3(0, 0, 2.6) if k == 0 else null, 0.15)
		var n := await pega(j.travas.filter(func(x: Node3D) -> bool: return not aberta[j.travas.find(x)]), 0.25)
		k = j.travas.find(n)
		Som.liga()
		Som.toca("unha", 0.8)
		var p0 := m.pos
		var z0 := m.plano(0.6).z
		var clique: bool = Salvo.op("clicar")
		if clique: m.larga()
		var x := 0.0
		var tique := 0.0
		var preso := 0.0
		while x < 0.93:
			var dt: float = await quadro
			preso += dt
			var puxou := (m.plano(0.6).z - z0) / 1.7
			if not m.segura and not clique:
				if puxou < 0.15 and m.pos.distance_to(p0) > 14.0: break # a mao foi para outro lado
				clique = true # soltou no lugar, ou deu um puxao depressa: ela termina de abrir sozinha
			var alvo := 1.02 if clique else clampf(puxou, 0.0, 1.0) + preso * 0.12
			var a := x
			x = lerpf(a, minf(alvo, 1.02), 1.0 - exp(-dt * 12.0))
			n.rotation.x = 0.20 * x * (2.0 - x)
			n.scale.y = 1.0 - 0.035 * x
			tique += absf(x - a)
			if tique > 0.11: tique = 0.0; Som.toca("rangido", 0.4 + 0.6 * x, 0.9 + 0.35 * x)
		if x >= 0.93:
			aberta[k] = true
			Som.toca("clec", 1.0)
			Som.silencio(0.3)
			m.treme(0.8, 0.06)
			n.scale.y = 1.0
			j.hud.riscos(meio_de(n))
			(n as Trava).abre()
			j.balanca(0.022)
			get_tree().create_timer(0.32).timeout.connect(func() -> void: Som.toca("assenta", 0.9))
		else:
			j.create_tween().tween_property(n, "rotation:x", 0.0, 0.12).set_trans(Tween.TRANS_BACK)
			j.create_tween().tween_property(n, "scale:y", 1.0, 0.1)
	await espera(0.45)
func levanta_tampa() -> void:
	while true:
		var c := meio_de(j.tampa_m)
		guia(j.tampa_m, c + Vector3(0, 0, 1.6), c + Vector3(0, 0, -3.4))
		await pega([j.tampa_m, j.base], 0.1)
		Som.toca("pega", 0.8)
		var y0 := m.pos.y
		var h := j.get_viewport().get_visible_rect().size.y
		var a := 0.0
		var alvo := 0.0 # ate onde a mao a quer: ao soltar vale isto, e nao onde a tampa, que vem atras, ja chegou
		var tq := 0.0
		while m.segura:
			var dt: float = await quadro
			alvo = clampf((y0 - m.pos.y) / (h * 0.42), 0.0, 1.0)
			var b := lerpf(a, alvo, 1.0 - exp(-dt * 9.0))
			tq += absf(b - a); a = b
			j.tampa.rotation.x = -a * 1.92
			if tq > 0.05: tq = 0.0; Som.toca("dobradica", 0.9, 0.9 + a * 0.3)
			if a > 0.97: break
		if alvo > 0.42:
			var w := j.create_tween()
			w.tween_property(j.tampa, "rotation:x", -1.98, 0.30 * (1.0 - a) + 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			w.tween_property(j.tampa, "rotation:x", -1.90, 0.12)
			await espera(0.30 * (1.0 - a) + 0.1)
			Som.toca("assenta", 1.0); m.treme(0.3, 0.05)
			return
		j.create_tween().tween_property(j.tampa, "rotation:x", 0.0, 0.2)
		await espera(0.18)
		Som.toca("tampa_bate", 0.5)
# ---------------------------------------------------------------- 2. preparar
var _ultimo_id := 0
func nova(tipo: String, no: Node3D, w: int, h: int, alt: int, p: Vector3) -> Dictionary:
	var a: Dictionary = j.alim[tipo]
	var d := {"no": no, "tipo": tipo, "w": w, "h": h, "alt": alt, "fragil": a.fragil, "classe": int(a.get("classe", Grade.SECO)), "som": a.som, "espera": p, "id": _ultimo_id + 1, "posta": false, "rot": 0}
	_ultimo_id += 1 # em sequencia: sorteado, dois alimentos podiam sair com o mesmo numero
	pecas.append(d)
	no.name = tipo
	j.fis.poe(no, {"iogurte": "plastico", "vidro_de_mel": "plastico"}.get(tipo, "mole"), 1.4 if tipo in ["iogurte", "vidro_de_mel"] else 0.5)
	return d
func bolachas(ja := false) -> void:
	for i in 5:
		var p := Vector3(-9.5 + i * 1.24, 0, 3.72) # longe da borda de baixo: mais perto dela, o resgate as levaria embora
		var o := poe("polvilho%d" % (i % 3), p, i * 1.1)
		nova("polvilho", o, 2, 2, 1, p)
		j.fis.larga(o)
## cada coisa na ordem que a mao quiser: comeca aquela em que ela mexer
var _falta := {} ## o que ainda nao foi preparado -> objetos que comecam aquilo
func a_preparar() -> Dictionary: ## nome do gesto (e da funcao que o conduz) -> objetos que comecam aquilo
	return {"batata": [mesa.cortador] + mesa.fatias, "iogurte": [mesa.jarra, pote, mesa.pote_tampa], "coco": [mesa.coco, garrafa, mesa.garrafa_tampa], "banana": [mesa.banana]}
func antes_de(q: String) -> void: ## a tabua e de quem esta sendo preparado
	if q != "batata" and _falta.has("batata"): await empilha_fatias()
func preparou() -> void:
	var b: Node3D = mesa.banana
	if absf(b.position.x + 7.2) > 0.5: # se nao foi a ultima, ela esperou fora da tabua
		await traz(b, Vector3(-7.2, 0.3, 0.5), 1.4, "banana")
		j.fis.larga(b)
func preparar() -> void:
	_falta = a_preparar()
	while not _falta.is_empty():
		var q: String = _falta.keys()[0]
		if _falta.size() > 1:
			j.vai("escolha", 1.1)
			j.hud.mostra("PREPARA", _falta.keys().map(func(k: String) -> String: return "N_" + k.to_upper()))
			q = await escolhe_ordem(_falta)
		_falta.erase(q)
		await antes_de(q)
		await call(q)
	await preparou()
## ops = nome -> objetos que valem por ele. A geladeira tambem esta a um toque. O robo segue --ordem=nome,nome
func escolhe_ordem(ops: Dictionary, folga := 0.15) -> String:
	var l: Array = []
	for k: String in ops: l.append_array(ops[k])
	var vez: String = ops.keys()[0]
	for k: String in j.arg.get("ordem", "").split(",", false):
		if ops.has(k): vez = k; break
	var n: Node3D = null
	j.hud.gela.visible = true
	while n == null:
		if j.camera_anda(): j.guia = {}
		else: guia(ops[vez][0], meio_de(ops[vez][0]))
		await quadro
		_resgata(l)
		if await espia(): continue
		if not m.apertou or j.hud.ocupado(): continue
		n = j.escolhe(l, folga)
		if n == null: j.brinca()
	j.hud.gela.visible = false
	j.guia = {}
	for k: String in ops:
		if n in ops[k]: vez = k
	_pego = n # se for a ferramenta certa, o mesmo gesto ja vale
	return vez
## as fatias esperam empilhadas no prato
func empilha_fatias() -> void:
	var fat: Array = mesa.fatias
	if fat.is_empty() or fat[0].has_meta("na_pilha"): return
	for i in fat.size():
		var f: Node3D = fat[i]
		f.set_meta("na_pilha", true)
		var h: float = Pecas.limites(f).size.y
		arco(f, (MESA.prato[0] as Vector3) + Vector3(sin(i * 2.4) * 0.16, 0.10 + i * (h + 0.01), cos(i * 2.4) * 0.16), 0.55, null, 1.0 + i * 0.35)
		await espera(0.10)
	await espera(0.36)
	Som.toca_em("batata", j.lado(MESA.prato[0]), 0.7)
func espalha_fatias() -> void:
	var fat: Array = mesa.fatias
	if not fat[0].has_meta("na_pilha"): return
	for i in range(fat.size() - 1, -1, -1): # a de cima primeiro
		var f: Node3D = fat[i]
		f.remove_meta("na_pilha")
		arco(f, lugar_da_fatia(i), 0.55, null, 0.9)
		await espera(0.12)
	await espera(0.40)
	Som.toca_em("batata", j.lado(TABUA), 0.7)
static func lugar_da_fatia(i: int) -> Vector3: return Vector3([-8.5, -5.9][i % 2], 0.3, [-0.75, 1.55][i / 2])
func batata() -> void:
	var fat: Array = mesa.fatias
	j.vai("preparo", 0.9)
	await espalha_fatias()
	var cor: Node3D = mesa.cortador
	var casa := cor.position
	var aparas: Array = []
	var est := 0
	j.hud.mostra("CORTADOR")
	while not fat.is_empty():
		guia(cor, meio_de(cor), meio_de(fat[0]))
		await pega([cor])
		var alvo: Array = [null]
		await leva(cor, 0.9, func(dt: float) -> bool:
			alvo[0] = null
			for f: Node3D in fat:
				if Vector2(_mira.x - f.position.x, _mira.z - f.position.z).length() < 1.0: alvo[0] = f
			if alvo[0]: ima(cor, alvo[0].position + Vector3(0, 0.62, 0), 1.0 - exp(-dt * 16.0)); cor.rotation.y = lerp_angle(cor.rotation.y, 0.0, 1.0 - exp(-dt * 14.0))
			return alvo[0] != null)
		if alvo[0] == null: volta(cor, casa, "pega", BALCAO); continue
		var f: Node3D = alvo[0]
		j.fis.tira(cor) # a estrela nasce dentro dele
		Som.toca("amassa", 0.9)
		var w := j.create_tween()
		w.tween_property(cor, "position", f.position + Vector3(0, 0.24, 0), 0.16).set_trans(Tween.TRANS_QUAD)
		w.tween_property(cor, "position", f.position + Vector3(0, 0.02, 0), 0.20).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		j.create_tween().tween_property(f, "scale", Vector3(1.03, 0.93, 1.03), 0.3)
		await espera(0.36)
		Som.toca("tabua", 0.55, 1.2); m.treme(0.4, 0.05)
		await espera(0.12)
		fat.erase(f); j.fis.tira(f)
		var fu := poe("fatia_furo", f.position, f.rotation.y)
		var es := poe("estrela", f.position, f.rotation.y)
		f.queue_free()
		aparas.append(fu)
		var w2 := j.create_tween()
		w2.tween_property(cor, "position", f.position + Vector3(0, 1.1, 0), 0.22).set_trans(Tween.TRANS_BACK)
		Som.toca("ploc", 1.0)
		var d := no_prato(est)
		nova("estrela", es, 2, 2, 1, d)
		pousa(es, d, 1.8, 0.5)
		est += 1
		await espera(0.5)
		Som.toca("batata", 0.8); j.quica(es)
		j.fis.poe(cor, "metal", 1.0)
		arco(cor, casa, 0.45, Vector3(0, MESA.cortador[1], 0), 0.3)
	j.hud.mostra("APARAS")
	await leva_ate(aparas, bowl.position, 2.3, no_lixo)
## segura a fonte sobre o vaso: ela sobe, inclina no ar e so entao desce ate a boca. Nunca encosta.
func derrama(fonte: Node3D, vaso: Node3D, o: Dictionary, nivel: Callable) -> void:
	var casa := fonte.position
	var n := 0.0
	var fio := Liquido.fio(o.cor, o.raio, o.grosso)
	fio.visible = false
	j.add_child(fio)
	var fs := fio.material_override as ShaderMaterial
	var gotas := Liquido.respingos(Color(o.cor, 0.6), 12, 3.2, 0.028)
	j.add_child(gotas)
	var cabeca := 0.0 # ate onde o fio ja caiu
	var cauda := 1.0 # de onde ele se soltou
	var bico: Vector3 = o.bico
	var v0 := vaso.global_position
	var forca_ := 0.0
	var avisou := false
	while n < 1.0:
		guia(fonte, meio_de(fonte), v0 + Vector3(-0.8, o.boca + 0.5, 0), 5.5)
		await pega([fonte])
		Som.toca("pega", 0.8)
		var dif := fonte.position - m.plano(o.boca + 0.6)
		dif.y = 0.0
		var perto_ := false
		while m.segura and not perto_: # levar: primeiro sobe
			var dt: float = await quadro
			dif = dif.lerp(Vector3(0, 0, 0), 1.0 - exp(-dt * 3.0))
			var a := m.plano(o.boca + 0.6) + dif
			var alto: bool = fonte.position.y > o.boca + 0.4
			if not alto: a.x = fonte.position.x; a.z = fonte.position.z # sobe no lugar, para nao raspar em ninguem
			fonte.position.y = lerpf(fonte.position.y, o.boca + 0.75, 1.0 - exp(-dt * 12.0))
			fonte.position.x = lerpf(fonte.position.x, a.x, 1.0 - exp(-dt * 13.0))
			fonte.position.z = lerpf(fonte.position.z, a.z, 1.0 - exp(-dt * 13.0))
			perto_ = alto and Vector2(a.x + 0.6 - v0.x, a.z - v0.z).length() < 2.3
		if perto_:
			var c: Array = o.cam
			j.olha(v0 + c[0] + c[1], v0 + c[0], c[2], 0.9)
			var ang := 0.0
			var desce := 0.0
			while true:
				var dt: float = await quadro
				var quer := m.segura and n < 1.0
				if quer:
					ang = minf(1.0, ang + dt * 1.25)
					if ang > 0.85: desce = minf(1.0, desce + dt * 2.2)
				else:
					desce = maxf(0.0, desce - dt * 2.6)
					if desce < 0.25: ang = maxf(0.0, ang - dt * 1.7)
				var g: float = -o.inc * smoothstep(0.0, 1.0, ang)
				var boca := v0 + Vector3(o.dx, o.boca + o.folga + bico.y * 1.15 * (1.0 - smoothstep(0.0, 1.0, desce)), 0)
				var ideal := boca - Basis(Vector3.BACK, g) * bico
				fonte.position = fonte.position.lerp(ideal, 1.0 - exp(-dt * 10.0))
				fonte.rotation.z = g
				var sai := quer and desce > 0.92
				var queda: float = lerpf(5.5, 3.2, o.grosso) * dt
				if sai:
					if cauda > 0.0: cabeca = 0.0; cauda = 0.0
					cabeca = minf(1.0, cabeca + queda)
				elif cabeca > 0.0 and cauda < 1.0: # solta em cima e termina de cair
					cabeca = minf(1.0, cabeca + queda); cauda = minf(1.0, cauda + queda * 1.1)
				var corre := cabeca >= 1.0 and cauda < 1.0
				fio.visible = cabeca > 0.0 and cauda < 1.0
				gotas.emitting = corre and o.grosso < 0.5
				Som.laco(o.som, 1.0 if corre else 0.0, n)
				if corre: n = minf(1.0, n + dt * (1.0 if sai else 0.35) / float(o.dura))
				forca_ = lerpf(forca_, 1.0 if corre else 0.0, 1.0 - exp(-dt * 7.0))
				nivel.call(n, forca_)
				if fio.visible:
					var b := fonte.global_transform * bico
					var fim_ := v0 + Vector3(0, lerpf(o.fundo, o.cheio, n), 0)
					var lado := Vector3(signf(v0.x - b.x + 0.001) * 0.42, 0, 0)
					Liquido.leva_curva(fio, b, b + lado + Vector3(0, -0.04, 0), Vector3(v0.x, lerpf(b.y, fim_.y, 0.45), v0.z), fim_)
					fs.set_shader_parameter("cabeca", cabeca); fs.set_shader_parameter("cauda", cauda)
					gotas.global_position = fim_
				if n >= 1.0 and not avisou: avisou = true; Som.toca("gota", 0.7, o.tom)
				if not quer and ang <= 0.02 and not fio.visible: break
			j.vai(o.get("vista", "preparo"), 0.8)
		Som.laco(o.som, 0.0)
		fio.visible = false
		fonte.rotation.z = 0.0
		arco(fonte, casa, 0.75, Vector3.ZERO, 0.25)
		await espera(0.62)
		Som.puro("assenta", 0.6)
		await espera(0.14)
	for k in 30: # a superficie se acalma
		forca_ *= 0.85
		nivel.call(n, forca_)
		await quadro
	fio.queue_free(); gotas.queue_free()
func disco(r: float, cor: Color, rug := 0.35) -> MeshInstance3D:
	var d := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r; c.bottom_radius = r; c.height = 0.04; c.radial_segments = 48
	d.mesh = c
	var s := StandardMaterial3D.new()
	s.albedo_color = cor; s.roughness = rug
	d.material_override = s
	return d
func faz_pote(p: Vector3, cheio := false) -> Node3D:
	var n := Node3D.new()
	j.add_child(n)
	n.position = p
	var c := Pecas.criar("pote")
	n.add_child(c)
	var i := Liquido.superficie(Color(0.975, 0.945, 0.885), 1.0)
	i.set_meta("sem_corpo", true)
	i.name = "conteudo"; i.position.y = 0.72 if cheio else 0.12; i.visible = cheio
	i.scale = Vector3(1.0, 1.0, 1.0)
	n.add_child(i)
	if cheio:
		var t := Pecas.criar("pote_tampa")
		t.name = "tampinha"; t.position.y = 0.98
		n.add_child(t)
	return n
func iogurte() -> void:
	j.hud.mostra("IOGURTE")
	j.vai("preparo", 0.9)
	await traz(pote, TABUA)
	var ja: Node3D = mesa.jarra
	var con: Node3D = pote.get_node("conteudo")
	var cs := con.get("material_override") as ShaderMaterial
	await derrama(ja, pote, {"bico": Vector3(0.75, 2.75, 0), "inc": 1.45, "boca": 1.0, "folga": 0.85, "dx": -0.25, "fundo": 0.12, "cheio": 0.72, "raio": 0.15, "grosso": 1.0, "cor": Color(0.975, 0.945, 0.885), "som": "iogurte", "tom": 0.6, "dura": 4.0, "cam": [Vector3(-0.7, 1.5, 0), Vector3(1.5, 9.0, 9.5), 30.0]},
		func(v: float, f: float) -> void:
			con.visible = v > 0.0; con.position.y = lerpf(0.10, 0.72, v)
			var r := lerpf(0.55, 1.0, minf(1.0, v * 5.0)) * lerpf(0.95, 1.0, v) # primeiro uma poca, depois encosta nas bordas
			con.scale = Vector3(r, 1, r)
			cs.set_shader_parameter("giro", v * 4.0); cs.set_shader_parameter("cai", f))
	j.hud.mostra("TAMPINHA")
	await leva_ate([mesa.pote_tampa], pote.position, 1.3, func(n: Node3D) -> void:
		j.fis.tira(n); j.brinq.erase(n)
		n.reparent(pote)
		var w := j.create_tween()
		w.tween_property(n, "position", Vector3(0, 1.22, 0), 0.12)
		w.tween_property(n, "position", Vector3(0, 0.95, 0), 0.10).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		w.tween_property(n, "position", Vector3(0, 0.98, 0), 0.08)
		n.rotation = Vector3.ZERO; n.name = "tampinha"
		await espera(0.21)
		Som.toca("poc", 1.0); m.treme(0.5, 0.06); j.quica(pote, 0.07), 1.9)
	await espera(0.35)
	var p := Vector3(-5.1, 0, -3.7)
	nova("iogurte", pote, 4, 4, 3, p)
	pousa(pote, p, 0.8, 0.45)
	await espera(0.45)
	Som.toca("pote", 0.7)
func faz_garrafa(p: Vector3, cheia := false) -> Node3D:
	var n := Node3D.new()
	j.add_child(n)
	n.position = p
	var a := Agua.new()
	a.name = "agua"
	n.add_child(a)
	a.nivel = 1.55 if cheia else 0.0
	n.add_child(Pecas.criar(j.peca("garrafa")))
	if cheia:
		var t := Pecas.criar(j.peca("garrafa_tampa"))
		t.position.y = 2.02
		n.add_child(t)
	return n
func coco() -> void:
	j.hud.mostra("COCO")
	j.vai("bancada", 0.9)
	await traz(garrafa, TABUA, 3.1)
	await enche(mesa.coco, {"bico": Vector3(0.35, 2.95, 0), "inc": 2.1, "boca": 2.45, "folga": 0.85, "dx": -0.12, "fundo": 0.10, "cheio": 1.62, "raio": 0.085, "grosso": 0.0, "cor": Color(0.93, 0.98, 0.93, 0.30), "som": "coco", "tom": 1.0, "dura": 4.2, "vista": "bancada", "cam": [Vector3(-0.6, 2.3, 0), Vector3(1.2, 4.0, 13.5), 31.0]})
## derrama ate encher a garrafinha, fecha com a rosca e a deixa esperando a mochila
func enche(fonte: Node3D, o: Dictionary) -> void:
	var ag: Agua = garrafa.get_node("agua")
	await derrama(fonte, garrafa, o, func(v: float, f: float) -> void:
		ag.nivel = 1.55 * v; ag.agita = maxf(ag.agita, f * 0.75)
		if o.has("vaza"): (o.vaza as Callable).call(v)) # a fonte e aberta: da para ver o que sai dela
	await fecha_garrafa()
func fecha_garrafa() -> void:
	j.hud.mostra("ROSCA")
	var t: Node3D = mesa.garrafa_tampa
	await leva_ate([t], garrafa.position, 1.2, func(n: Node3D) -> void:
		j.fis.tira(n); j.brinq.erase(n)
		var boca := garrafa.global_position + Vector3(0, 2.32, 0)
		if n.global_position.distance_to(boca) > 1.2: # largada de longe: vai por cima da jarra, e nao atraves dela
			arco(n, boca, 0.3, null, 0.6)
			await espera(0.3)
		n.reparent(garrafa)
		j.create_tween().tween_property(n, "position", Vector3(0, 2.32, 0), 0.15)
		Som.toca("rosca", 1.0)
		await espera(0.15)
		n.position = Vector3(0, 2.32, 0), 3.1) # largada de longe, no ultimo quadro ela ainda vinha, e a dica apontava para o lado da garrafa
	var g := 0.0
	var ac := 0.0
	while g < 1.0:
		var c := meio_de(t)
		guia(t, c + Vector3(-1.0, 0, 0), c + Vector3(1.8, 0, 0))
		await pega([garrafa], 0.5)
		var x := m.pos.x
		var quer := g
		while g < 1.0 and (m.segura or quer - g > 0.008): # mao rapida: a tampinha termina de girar o que ela pediu
			var dt: float = await quadro
			if m.segura and not m.apertou or m.soltou: quer += absf(m.pos.x - x) / j.get_viewport().get_visible_rect().size.y * 2.2
			x = m.pos.x
			var d := minf(quer - g, dt * 3.0)
			g += d; ac += d
			t.rotation.y -= d * 9.0
			t.position.y = lerpf(2.32, 2.02, minf(g, 1.0))
			if ac > 0.075: ac = 0.0; Som.toca("rosca", 0.7 + g * 0.3, 0.9 + g * 0.25)
	Som.puro("clac", 0.5, 1.4); j.quica(garrafa, 0.06)
	await espera(0.35)
	arco(garrafa, GARRAFA, 0.8, null, 1.7)
func banana() -> void:
	j.hud.mostra("DESCASCA")
	j.vai("preparo", 0.9)
	var b: Banana = mesa.banana
	await traz(b, Vector3(-7.2, 0.3, 0.5), 1.4, "banana")
	for i: int in [0, 1, 2]:
		j.hud.mostra(["DESCASCA", "DESCASCA2", "DESCASCA3"][i])
		var quer: float = b.tiras[i]
		var v := 0.0
		while b.tiras[i] < Banana.FIM:
			if not m.segura: # pode soltar e pegar de novo, ou seguir puxando sem soltar
				Som.laco("casca", 0.0)
				guia(b, b.na_casca(i), b.na_casca(i) + Vector3(6.2 * (1.0 - b.tiras[i]) + 1.5, 0, 0.2))
				await pega([b, tabua], 0.5)
				Som.toca("unha", 0.6)
			var ant := m.plano(0.8)
			while (m.segura or quer - b.tiras[i] > 0.01) and b.tiras[i] < Banana.FIM: # solta no meio, a casca ainda desce ate onde a mao puxou
				var dt: float = await quadro
				var p := m.plano(0.8)
				if m.segura and not m.apertou or m.soltou: quer = minf(Banana.FIM + 0.03, quer + (maxf(0.0, p.x - ant.x) + 0.4 * absf(p.z - ant.z)) / Banana.L * 1.15)
				ant = p
				var a: float = b.tiras[i]
				var q := minf(lerpf(a, quer, 1.0 - exp(-dt * 10.0)), a + dt * 1.6)
				v = lerpf(v, (q - a) / maxf(dt, 0.0001), 1.0 - exp(-dt * 18.0))
				Som.laco("casca", clampf(v * 1.1, 0.0, 1.0), -1.0, 0.88 + 0.22 * clampf(v, 0.0, 1.0))
				b.puxa(i, minf(q, Banana.FIM))
		Som.laco("casca", 0.0)
		b.puxa(i, Banana.FIM)
		Som.toca("solta_casca", 0.8); m.treme(0.3, 0.04)
		j.quica(b, 0.03)
		await espera(0.2)
	j.hud.mostra("CASCA")
	var c := b.casca
	c.name = "casca"
	c.reparent(j)
	await leva_ate([c], bowl.position, 3.0, func(n: Node3D) -> void: # murcha e se acomoda no fundo
		pula(n, bowl.global_position + Vector3(0, 0.20 + 0.10 * aparas_na_tigela(), 0), 1.0, 0.36)
		var t := j.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
		t.tween_method(b.murcha, 0.0, 1.0, 0.36)
		t.tween_property(n, "scale", Vector3.ONE * 0.50, 0.36)
		t.tween_property(n, "rotation", Vector3.ZERO, 0.36)
		await espera(0.38)
		n.reparent(bowl)
		Som.toca("lixo", 0.9); j.quica(bowl, 0.03))
	nova("banana", b, 9, 3, 2, Vector3(-7.2, 0.3, 0.5))
	pecas[-1]["ini"] = 0; pecas[-1]["fim"] = 9
	if _falta.is_empty(): j.fis.larga(b)
	else: # outra coisa ainda precisa da tabua
		pousa(b, BANANA, 1.2, 0.5, Rect2(BANANA.x - 0.3, BANANA.z - 0.15, 0.6, 0.3))
		await espera(0.55)
		Som.toca_em("banana", j.lado(BANANA), 0.8); j.quica(b, 0.05)
	faca = mesa.faca
	await espera(0.3)
const GARRAFA := Vector3(-4.6, 0, -6.3) ## onde a garrafinha cheia espera a mochila
## a peca que ja estava no balcao vai ate a tabua
func traz(n: Node3D, p: Vector3, alto := 1.2, som := "pote") -> void:
	Som.toca("pega", 0.6)
	arco(n, p, 0.7, Vector3.ZERO, alto)
	await espera(0.66)
	Som.toca_em(som, j.lado(p), 0.8); j.quica(n, 0.05)
	await espera(0.06)
# ---------------------------------------------------------------- 3. encaixar
func encaixar() -> void:
	j.vai("balcao")
	j.hud.mostra("ENCAIXA")
	await arranja()
	Salvo.dados.arrumo = anota()
	j.hud.mostra("")
	await espera(0.4)
func mundo(d: Dictionary) -> Vector3:
	var c: Dictionary = j.fase.compartimentos[d.c]
	return j.cx.global_transform * Vector3(c.x - c.colunas * CEL / 2 + (d.pos.x + d.pw / 2.0) * CEL, 0.22 + d.base * 0.4, c.z - c.linhas * CEL / 2 + (d.pos.y + d.ph / 2.0) * CEL)
func dims(d: Dictionary) -> Vector2i: return Vector2i(d.w, d.h) if d.rot % 2 == 0 else Vector2i(d.h, d.w)
func onde(d: Dictionary) -> Dictionary: ## encaixe mais proximo da mao, em qualquer compartimento
	var inv := j.cx.global_transform.affine_inverse()
	var p := inv * (m.plano(0.4) + _pega) # onde a mao aponta, mesmo que a peca ainda venha atras
	var sobe := inv * (m.plano(0.8) + _pega) - p # em cima de outra peca, o mesmo ponto da tela fica mais perto de quem olha
	var s := dims(d)
	var melhor := {}
	var md := 2.3
	var nao := {}
	var mn := INF
	for c in j.fase.compartimentos.size():
		var k: Dictionary = j.fase.compartimentos[c]
		var t := Vector2(k.colunas, k.linhas) * CEL
		var r := Rect2(Vector2(k.x, k.z) - t / 2, t).grow(0.35)
		if not r.intersects(Rect2(p.x, p.z, 0, 0).expand(Vector2(p.x + sobe.x * 6.0, p.z + sobe.z * 6.0)).grow(0.01)): continue
		var cel := func(q: Vector3) -> Vector2: return (Vector2(q.x - k.x, q.z - k.z) + t / 2) / CEL - Vector2(s) / 2.0
		var cen: Vector2 = cel.call(p)
		for y in range(floori(cen.y) - 1, floori(cen.y) + 5):
			for x in range(floori(cen.x) - 1, floori(cen.x) + 3):
				var b := grade.testa(d.id, c, Vector2i(x, y), s.x, s.y, d.alt, d.fragil)
				if b < 0: continue
				var a := p + sobe * b
				var dist := Vector2(x, y).distance_to(cel.call(a)) + b * 0.25
				if dist < md and r.has_point(Vector2(a.x, a.z)): md = dist; melhor = {"c": c, "pos": Vector2i(x, y), "base": b, "pw": s.x, "ph": s.y, "ok": true}
		var fora := Vector2(p.x - k.x, p.z - k.z).abs() - t / 2
		if r.has_point(Vector2(p.x, p.z)) and maxf(fora.x, fora.y) < mn:
			mn = maxf(fora.x, fora.y)
			nao = {"c": c, "pos": Vector2i(clampi(roundi(cen.x), 0, maxi(0, int(k.colunas) - s.x)), clampi(roundi(cen.y), 0, maxi(0, int(k.linhas) - s.y))), "base": 0, "pw": s.x, "ph": s.y, "ok": false}
	return melhor if not melhor.is_empty() else nao
## marca do encaixe: a silhueta do proprio alimento, nunca um quadrado
func fantasma(n: Node3D) -> Node3D:
	var f := Node3D.new()
	j.add_child(f)
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/encaixe.gdshader")
	var l: Array = n.find_children("*", "MeshInstance3D", true, false)
	if n is MeshInstance3D: l.append(n)
	for x: MeshInstance3D in l:
		if x.mesh == null or not x.visible: continue
		var k := MeshInstance3D.new()
		k.mesh = x.mesh; k.material_override = s
		k.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var tr := Transform3D.IDENTITY
		var p: Node3D = x
		while p != n: tr = p.transform * tr; p = p.get_parent()
		f.add_child(k)
		k.transform = tr
	f.scale = Vector3(1.0, 0.02, 1.0)
	f.set_meta("mat", s)
	return f
func poe_na(d: Dictionary, o: Dictionary, ja := false) -> void:
	for k: String in ["c", "pos", "base", "pw", "ph"]: d[k] = o[k]
	d.base = grade.poe(d.id, d.c, d.pos, d.pw, d.ph, d.alt, d.fragil, d.classe, d.tipo)
	d.posta = true
	var n: Node3D = d.no
	var p := mundo(d)
	n.reparent(j.cx)
	j.fis.modo(n, Fisica.FIXO); j.fis.dorme(n)
	if ja: n.global_position = p; return
	var falta := Vector2(n.global_position.x - p.x, n.global_position.z - p.z).length()
	if falta > 0.8 or n.global_position.y < p.y + 0.2: # soltou antes de a peca alcancar a mao: ela termina o caminho por cima das paredes
		var s := clampf(0.18 + falta * 0.035, 0.18, 0.36)
		arco(n, p, s, null, 0.9)
		await espera(s)
	else:
		var w := j.create_tween()
		w.tween_property(n, "global_position", p + Vector3(0, 0.45, 0), 0.07)
		w.tween_property(n, "global_position", p, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await espera(0.16)
	Som.toca_em(d.som, j.lado(p), 1.0); m.treme(0.35, 0.04)
	j.quica(n, 0.13)
	if d.fragil: migalhas(p, 4, farelo_de(d.tipo))
func farelo_de(_tipo: String) -> Color: return Color(0.93, 0.80, 0.55)
func sai(d: Dictionary) -> void:
	grade.tira(d.id)
	d.posta = false
	(d.no as Node3D).reparent(j)
	j.fis.dorme(d.no, false)
## com a mao vazia, da para ir ver os cartoes na geladeira e voltar para o mesmo lugar
func espia() -> bool:
	if not j.hud.quer_geladeira: return false
	await j.cartoes.visita()
	return true
## a mao arruma ate dizer que esta pronto: com tudo dentro, ainda da para trocar o que quiser de lugar
func arranja() -> void:
	var falhou := false
	var h := j.hud
	h.gela.visible = true
	if Salvo.estrelas(j.cartoes.qual()).size() < 3: h.chama(h.gela)
	_agradou = agrada()
	h.pronto.text = tr("PRONTO"); h.clicou = false
	while true:
		var fal := pecas.filter(func(d: Dictionary) -> bool: return not d.posta)
		var pronta := completa()
		h.pronto.visible = pronta
		if pronta:
			if h.clicou: break
			h.mostra("ARRUMOU"); j.guia = {"botao": true}
		h.desfaz.visible = not historico.is_empty()
		if not pronta: _dica_encaixe(fal, falhou)
		var l: Array = []
		for d in pecas:
			if not (d.posta and grade.apoiadas(d.id)): l.append(d.no)
		if faca: l.append(faca)
		var n: Node3D = null
		while n == null:
			await quadro
			_resgata(l)
			if h.clicou or await espia(): break
			if (m.desfaz or pediu_desfazer) and not historico.is_empty(): cola(); break
			if m.apertou and not j.hud.ocupado():
				n = j.escolhe(l, 0.06)
				if n == null and pronta and j.escolhe(j.travas + [j.tampa_m], 0.12): # tudo dentro: tocar na trava ou na tampa ja diz que esta pronta
					Som.toca("unha", 0.7); h.clicou = true; m.larga()
					break
				if n == null: j.brinca()
		j.guia = {}
		pediu_desfazer = false
		if n == null: continue
		if n == faca: await corta(); continue
		var d: Dictionary = pecas.filter(func(x: Dictionary) -> bool: return x.no == n)[0]
		if await toque(d): continue
		if d.posta: sai(d)
		else: d.espera = n.global_position
		var f := fantasma(n)
		var o := [{}]
		var ult := [Vector2i(-9, -9)]
		await leva(n, 1.5, func(dt: float) -> void:
			if m.gira != 0: d.rot = (d.rot + m.gira + 4) % 4; Som.toca("pega", 0.9, 1.2)
			vira_na_mao(n, -d.rot * PI / 2, dt)
			o[0] = onde(d)
			f.visible = not o[0].is_empty()
			if f.visible:
				var q: Dictionary = o[0]
				(f.get_meta("mat") as ShaderMaterial).set_shader_parameter("ok", 1.0 if q.ok else 0.0)
				(f.get_meta("mat") as ShaderMaterial).set_shader_parameter("molha", 1.0 if q.ok and molharia(d, q) else 0.0)
				var q3 := mundo(q) + Vector3(0, 0.03, 0)
				f.global_position = f.global_position.lerp(q3, 1.0 - exp(-dt * 26.0)) if ult[0].x > -9 else q3
				f.rotation.y = lerp_angle(f.rotation.y, -d.rot * PI / 2, 1.0 - exp(-dt * 20.0))
				if q.pos != ult[0]: ult[0] = q.pos; Som.toca("unha", 0.4)
			else: ult[0] = Vector2i(-9, -9))
		f.queue_free()
		n.rotation = Vector3(0, -d.rot * PI / 2, 0)
		if not o[0].is_empty() and o[0].ok: await poe_na(d, o[0]); _brilha()
		elif not o[0].is_empty():
			if d.has("ini") and d.fim - d.ini >= int(j.alim[d.tipo].segmentos): falhou = true
			volta(n, d.espera)
			await espera(0.15)
		else:
			var aqui := n.global_position
			if not j.fis.livre(n, j.fis.vaga(n, aqui, AREA)): aqui = d.espera # mesa cheia: volta para onde estava, que continua sendo dele
			pousa(n, aqui, 0.35, 0.16)
			await espera(0.10)
	h.desfaz.visible = false; h.gela.visible = false; h.pronto.visible = false
	h.clicou = false
## peca que ninguem pede: da para mandar a lancheira sem ela
func opcional(tipo: String) -> bool: return (j.fase.get("opcional", []) as Array).any(func(x: Array) -> bool: return x[0] == tipo)
func completa() -> bool: return pecas.all(func(d: Dictionary) -> bool: return d.posta or opcional(d.tipo)) ## tudo o que precisa ir ja esta dentro
## um toque sem arrastar, em cima de uma peca, faz alguma coisa? Devolve se fez
func toque(_d: Dictionary) -> bool: return false
## posta em q, esta peca molharia alguma coisa que nao pode molhar (ou se molharia)?
func molharia(_d: Dictionary, _q: Dictionary) -> bool: return false
## os gostos dela que a arrumacao de agora atende
func agrada() -> Dictionary:
	var ps := pecas.filter(func(d: Dictionary) -> bool: return d.posta)
	return Gostos.conta(j.cartoes.qual(), ps, j.fase.compartimentos, completa())
var _agradou := {}
func _brilha() -> void: ## acertou um gosto: sem uma palavra, as pecas que o formam pulam em ordem, com notas que sobem
	var antes := _agradou
	_agradou = agrada()
	var tudo := false # dois gostos que pegam a lancheira inteira brilham juntos
	var dentro := pecas.filter(func(d: Dictionary) -> bool: return d.posta).size()
	for g: String in _agradou:
		if antes.has(g): continue
		var l: Array = _agradou[g]
		var todas := l.size() == dentro
		if todas and tudo: continue
		tudo = tudo or todas
		for i in l.size():
			var n: Variant = l[i].no
			if is_instance_valid(n):
				j.quica(n, 0.30); j.hud.faiscas(meio_de(n), 1 if todas else 3)
				Som.nota(i if todas else i * 2, 0.6 if todas else 0.85)
			await espera(0.09 if todas else 0.16)
		await espera(0.25)
func anota() -> Array: ## onde ficou cada coisa, so com numeros: o salvo e JSON
	return pecas.filter(func(d: Dictionary) -> bool: return d.posta).map(func(d: Dictionary) -> Array: return [d.tipo, d.c, d.pos.x, d.pos.y, d.rot, d.base, d.get("ini", 0), d.get("fim", 0)])
## espaco que a comida ocupa: colunas, linhas, altura. ini e fim = o pedaco, nas que se dividem
func forma(tipo: String, ini := 0, fim := 0) -> Vector3i:
	if tipo == "banana": return Grade.forma_banana(fim - ini)
	return Vector3i(j.alim[tipo].celulas[0], j.alim[tipo].celulas[1], j.alim[tipo].altura)
func pedaco(_tipo: String, ini: int, fim: int) -> Node3D: return Banana.new(ini, fim, false)
func tem_segmentos(tipo: String) -> bool: return j.alim[tipo].has("segmentos")
## a arrumacao guardada, se ainda serve: todos os alimentos, cada um onde cabe
func _guardada() -> Array:
	var g := Grade.new(j.fase)
	var r: Array = []
	var tem := {}
	var precisa := {}
	for x: Array in j.fase.alimentos + j.fase.get("opcional", []):
		if int(j.alim[x[0]].altura) == 0: continue # a bebida viaja fora da lancheira
		tem[x[0]] = 0; precisa[x[0]] = Grade.quanto(x[0], int(j.alim[x[0]].segmentos)) if tem_segmentos(x[0]) else int(x[1])
	for x: Variant in Salvo.dados.arrumo:
		if not (x is Array and x.size() == 8 and tem.has(x[0])): return []
		var seg := tem_segmentos(x[0])
		var f := forma(x[0], int(x[6]), int(x[7]))
		var rot := posmod(int(x[4]), 4)
		r.append({"tipo": x[0], "c": int(x[1]), "pos": Vector2i(int(x[2]), int(x[3])), "rot": rot, "base": int(x[5]), "ini": int(x[6]), "fim": int(x[7]),
			"pw": f.x if rot % 2 == 0 else f.y, "ph": f.y if rot % 2 == 0 else f.x, "alt": f.z, "forma": f})
		tem[x[0]] += Grade.quanto(x[0], int(x[7]) - int(x[6])) if seg else 1
	for k: String in tem:
		if tem[k] != precisa[k] and not (opcional(k) and tem[k] < precisa[k]): return []
	r.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.base < b.base)
	for i in r.size():
		var q: Dictionary = r[i]
		if q.c < 0 or q.c >= g.comps.size() or g.poe(i, q.c, q.pos, q.pw, q.ph, q.alt, j.alim[q.tipo].fragil) != q.base: return []
	return r
func _dica_encaixe(fal: Array, falhou: bool) -> void:
	var b: Array = fal.filter(func(d: Dictionary) -> bool: return d.tipo == "banana" and d.fim - d.ini == 9)
	if not b.is_empty() and (falhou or fal.size() == 1):
		if falhou: j.hud.mostra("NAO_CABE")
		guia(faca, meio_de(faca), (b[0].no as Banana).marca(5))
		return
	j.hud.mostra("ENCAIXA")
	# resolve o que falta a partir de onde o jogador esta. A banana inteira nao cabe em lugar nenhum: conta como cortada em 5 e 4
	var ps: Array = []
	for d: Dictionary in fal:
		if d in b:
			for n: int in [5, 4]:
				var f := Grade.forma_banana(n)
				ps.append({"id": -n, "w": f.x, "h": f.y, "alt": f.z, "fragil": d.fragil})
		else: ps.append({"id": d.id, "w": d.w, "h": d.h, "alt": d.alt, "fragil": d.fragil})
	fal = fal.filter(func(d: Dictionary) -> bool: return not d in b)
	var r := grade.resolve(ps)
	if r.is_empty(): ## sem saida daqui: o jogo diz, e mostra o que mexer
		var postas: Array = pecas.filter(func(x: Dictionary) -> bool: return x.posta)
		var ban: Array = pecas.filter(func(x: Dictionary) -> bool: return x.tipo == "banana" and not x.posta and x.fim - x.ini > 1)
		ban.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.fim - x.ini > y.fim - y.ini)
		if faca and b.is_empty() and Grade.new(j.fase).resolve(ps + postas).is_empty(): # nem comecando de novo caberia: o problema e o corte
			for x: Dictionary in ban: # um corte a mais resolve? entao mostra onde
				var resto: Array = (ps + postas).filter(func(y: Dictionary) -> bool: return y.id != x.id)
				for k in range(x.ini + 1, x.fim):
					var duas: Array = [k - x.ini, x.fim - k].map(func(n: int) -> Dictionary:
						var f := Grade.forma_banana(n)
						return {"id": -n - (100 if n == k - x.ini else 0), "w": f.x, "h": f.y, "alt": f.z, "fragil": x.fragil})
					if Grade.new(j.fase).resolve(resto + duas, 1000).is_empty(): continue
					j.hud.mostra("CORTA_MAIS")
					guia(faca, meio_de(faca), (x.no as Banana).marca(k))
					return
			if not historico.is_empty(): # picou demais: a saida e colar de volta
				j.hud.mostra("COLA"); j.hud.chama(j.hud.desfaz)
				j.guia = {"desfaz": true}
				return
		var mex: Array = postas.filter(func(x: Dictionary) -> bool: return not grade.apoiadas(x.id) and x.tipo != "polvilho")
		mex += postas.filter(func(x: Dictionary) -> bool: return not grade.apoiadas(x.id) and x.tipo == "polvilho") # biscoito por ultimo: e o que menos atrapalha
		if mex.is_empty(): return
		var id: Variant = grade.culpada(ps, mex)
		var sai_esta: Dictionary = mex[0]
		for x: Dictionary in mex:
			if x.id == id: sai_esta = x
		j.hud.mostra("TROCA")
		guia(sai_esta.no, meio_de(sai_esta.no), Vector3(-9.0, 0, 4.2))
		return
	for d: Dictionary in fal:
		if r[d.id].base > 0: continue ## primeiro o fundo
		_guia_peca(d, r[d.id]); return
	_guia_peca(fal[0], r[fal[0].id])
func _guia_peca(d: Dictionary, q: Dictionary) -> void:
	guia(d.no, meio_de(d.no), mundo(q) + Vector3(0, 0.2, 0))
	j.guia["gira"] = (int(q.rot) - d.rot + 4) % 2
func corta() -> void:
	var al := [null, 0]
	j.fis.tira(faca)
	await _corta(al)
	var tw: Tween = faca.get_meta("tw")
	if tw.is_running(): await tw.finished
	j.fis.poe(faca, "metal", 1.0)
func _corta(al: Array) -> void:
	var casa: Array = faca.get_meta("casa")
	await leva(faca, 1.4, func(dt: float) -> bool:
		var mira := mira_corte(m.plano(0.9))
		al[0] = mira[0] if not mira.is_empty() else null
		if al[0]: al[1] = mira[1]
		var r: Vector3 = Vector3(0.12, giro_da_faca(), 0)
		if al[0]:
			var b: Node3D = al[0].no
			var v: Vector3 = b.call("direcao", al[1])
			r.y = angulo_da_faca(v)
			ima(faca, b.call("marca", al[1]) + Vector3(0, 0.35, 0), 1.0 - exp(-dt * 22.0))
		faca.rotation = faca.rotation.lerp(r, 1.0 - exp(-dt * 14.0))
		return al[0] != null)
	if al[0] == null:
		Som.toca("pega", 0.6); anda(faca, casa[0], 0.3, casa[1]); return
	var d: Dictionary = al[0]
	var b: Node3D = d.no
	var q: Vector3 = b.call("marca", al[1])
	await talho(b, q)
	Som.toca("tabua", 1.0); m.treme(0.6, 0.05)
	Som.silencio(0.2)
	parte(d, al[1])
	await espera(0.16)
	Som.toca("faca", 0.5, 1.2)
	anda(faca, faca.global_position + Vector3(0, 1.2, 0.4), 0.16)
	await espera(0.16)
	anda(faca, casa[0], 0.35, casa[1])
	Plataforma.conquista("PRIMEIRO_CORTE")
## a marca mais perto da mao, nas comidas que se dividem: [peca, marca], ou nada se a mao esta longe de todas
func mira_corte(p: Vector3) -> Array:
	var r: Array = []
	var md := 1.5
	for d in pecas:
		if not tem_segmentos(d.tipo) or d.posta or not d.no.visible: continue
		for k in range(d.ini + 1, d.fim):
			var q: Vector3 = d.no.call("marca", k)
			var x := Vector2(q.x - p.x, q.z - p.z).length()
			if x < md: md = x; r = [d, k]
	return r
func giro_da_faca() -> float: return PI / 2 ## para que lado ela aponta enquanto nao ha o que cortar embaixo
func angulo_da_faca(v: Vector3) -> float: return atan2(-v.z, v.x) + PI / 2 ## v = de um lado do corte para o outro
func talho(b: Node3D, q: Vector3) -> void: ## a faca desce ate a tabua
	Som.toca("faca", 1.0)
	var w := j.create_tween()
	w.tween_property(faca, "global_position", q + Vector3(0, -0.05, 0), 0.07)
	w.tween_property(faca, "global_position", Vector3(q.x, b.global_position.y + 0.03, q.z), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await espera(0.23)
## os dois lados do corte: [de, ate, para que lado sai, comprimento]
func metades(d: Dictionary, k: int) -> Array: return [[d.ini, k, -1.0, k - d.ini], [k, d.fim, 1.0, d.fim - k]]
func parte(d: Dictionary, k: int, guarda := true) -> Array: ## vale para tudo o que se divide: a peca sabe onde e a marca k e para que lado ela corre
	var b: Node3D = d.no
	var v: Vector3 = b.call("direcao", k)
	var q: Vector3 = b.call("marca", k)
	var novas: Array = []
	for x: Array in metades(d, k):
		var n := pedaco(d.tipo, x[0], x[1])
		j.add_child(n)
		var f := forma(d.tipo, x[0], x[1])
		var meio: float = x[3] * passo_de(d.tipo) * 0.5
		var p := Vector3(q.x, b.global_position.y, q.z) + v * float(x[2]) * (meio + 0.16)
		n.global_position = p
		n.rotation.y = b.rotation.y
		var e := nova(d.tipo, n, f.x, f.y, f.z, p)
		e.ini = x[0]; e.fim = x[1]; e.rot = d.rot
		var ocupado := pecas.any(func(o: Dictionary) -> bool: return not o.posta and o.id != d.id and not o.id in novas and o.id != e.id and j.fis.caixa(n).grow(0.02).intersects(j.fis.caixa(o.no)))
		if ocupado: n.global_position = p - v * float(x[2]) * 0.16 # ha alguem do lado: nasce onde ja estava, e o talho a empurra, com o vizinho junto
		j.fis.larga(n)
		if ocupado: (j.fis.c[n].corpo as RigidBody3D).linear_velocity = v * float(x[2]) * 3.6
		novas.append(e.id)
	pecas.erase(d)
	b.queue_free()
	if guarda: historico.append([d.ini, d.fim, novas, d.id, d.tipo])
	return novas
func passo_de(_tipo: String) -> float: return CEL ## comprimento de um segmento
var casa_tira := Vector3(-7.2, 0.3, 0.5) ## onde a comida que se divide espera, inteira
func cola() -> void: ## desfaz o ultimo corte
	var h: Array = historico.pop_back()
	for id: int in h[2]:
		for d in pecas.filter(func(x: Dictionary) -> bool: return x.id == id):
			if d.posta: sai(d)
			pecas.erase(d); (d.no as Node3D).queue_free()
	var n := pedaco(h[4], h[0], h[1])
	j.add_child(n)
	n.position = casa_tira
	var f := forma(h[4], h[0], h[1])
	var e := nova(h[4], n, f.x, f.y, f.z, n.position)
	e.ini = h[0]; e.fim = h[1]
	e.id = h[3] # volta a ser o mesmo pedaco: o corte anterior ainda o conhece por este numero, e sem isto a banana se duplicava
	var q := j.fis.vaga(n, casa_tira, AREA)
	Som.toca("solta_casca", 0.8)
	if Vector2(q.x - casa_tira.x, q.z - casa_tira.z).length() > 1.0 or j.fis.toca(n, q + Vector3.UP * 0.04, 0.03): _abre_lugar(n); return
	n.position = q
	j.fis.larga(n); j.quica(n)
## mesa cheia: quem estava no lugar da comida inteira pula para onde houver espaco, e so entao ela aparece
func _abre_lugar(n: Node3D) -> void:
	n.position = casa_tira
	n.visible = false
	n.set_meta("na_fila", true)
	while pecas.any(func(d: Dictionary) -> bool: return d.no != n and d.no.has_meta("na_fila") and (d.no as Node).get_index() < n.get_index()): # dois cortes desfeitos seguidos: um de cada vez, senao o segundo expulsaria o primeiro, ainda escondido, e ele nunca mais apareceria
		await quadro
		if not is_instance_valid(n) or not j.fis.tem(n): return
	var ali := j.fis.caixa(n).grow(0.06)
	ali.position.y = -1.0; ali.size.y = 9.0
	for d in pecas:
		if not d.posta and d.no != n and d.no.visible and ali.intersects(j.fis.caixa(d.no)): pousa(d.no, (d.no as Node3D).global_position, 1.4, 0.26)
	j.fis.c[n].vai = casa_tira # escondida, ela ja guarda o lugar: quem pousar agora escolhe outro
	var t := 0.0
	while true:
		t += await quadro
		if not is_instance_valid(n) or not j.fis.tem(n): return # desfeito outra vez nesse meio tempo
		if t < 0.42: continue
		var livre := true
		for d in pecas: # na mao, no ar ou empurrada para ca: enquanto houver alguem ali, ela espera. Senao apareceria por dentro
			if d.posta or d.no == n or not d.no.visible or not ali.intersects(j.fis.caixa(d.no)): continue
			livre = false
			if j.fis.c[d.no].modo == Fisica.SOLTO: pousa(d.no, (d.no as Node3D).global_position, 1.4, 0.26)
		if livre: break
	j.fis.c[n].vai = null
	n.remove_meta("na_fila"); n.visible = true; j.quica(n)
	if j.fis.c[n].modo == Fisica.FIXO: j.fis.larga(n)
# ---------------------------------------------------------------- 4. completar
func miolo() -> Dictionary: ## o que vai dentro da trouxa, e o que sai do balcao antes dela
	return {"no": "colher", "dica": "COLHER", "y": 0.14, "som": "pote", "tom": 1.5, "saem": ["cortador", "prato"]}
func completar() -> void:
	j.vai("bancada")
	historico.clear()
	var mi := miolo()
	# tabua, faca e o resto saem juntos pela frente do balcao, para a gaveta
	Som.toca("arrasta", 0.6)
	for x: Node3D in [tabua, mesa.faca] + (mi.saem as Array).map(func(k: String) -> Node3D: return mesa[k]): j.fis.tira(x); j.brinq.erase(x); some(x, x.position + Vector3(0, 0, 14), 0.8)
	faca = null
	await espera(0.55)
	# a colher sai de cima, e o guardanapo se abre no ar
	var co: Node3D = mesa[mi.no]
	j.brinq.erase(co)
	arco(co, mi.get("fora", Vector3(-12.7, 0, 3.7)), 0.5, Vector3(0, 0.9, 0), mi.get("arco", 0.7))
	await espera(0.4)
	Som.toca(mi.som, 0.35, mi.tom)
	var g: PanoDobra = mesa.guardanapo
	Som.toca("dobra", 0.8)
	arco(g, Vector3(-7.4, 0, 0.4), 0.95, null, 3.1)
	var ab := j.create_tween().set_trans(Tween.TRANS_SINE)
	for k: int in [1, 0]: ab.tween_method(func(x: float) -> void: g.dobras[k][2] = x; g.refaz(), 1.0, 0.0, 0.40)
	await espera(0.97)
	Som.toca("pano", 0.8)
	g.dobras.clear(); g.refaz()
	j.vai("preparo", 0.8)
	g.embrulha(mi.no, mi.y, mi.get("escala", 1.0))
	var vi := g.vincos()
	var z0: float = vi[0][0].z
	var zf: float = vi[1][0].z
	var zt: float = vi[2][0].z
	j.hud.mostra("DOBRA")
	await dobra(g, vi[0][0], vi[0][1], Vector3(0, 0, 2.2), Vector3(0, 0, 2.0 * z0 - 2.4))
	j.hud.mostra(mi.dica)
	await leva_ate([co], g.position + Vector3(0, 0, PanoDobra.MEIO), 1.6, func(n: Node3D) -> void:
		j.fis.tira(n)
		n.reparent(g)
		var t := j.create_tween().set_parallel()
		t.tween_property(n, "position", g.trouxa.em, 0.15)
		t.tween_property(n, "rotation", Vector3.ZERO, 0.15)
		await espera(0.15)
		Som.toca("pano", 1.0); Som.toca(mi.som, 0.4, mi.tom))
	j.hud.mostra("DOBRA")
	await dobra(g, vi[1][0], vi[1][1], Vector3(0, 0, z0 - 0.15), Vector3(0, 0, 2.0 * zf - z0 - 0.45))
	await dobra(g, vi[2][0], vi[2][1], Vector3(0, 0, zt * 0.5 - 1.15), Vector3(0, 0, zt * 1.5 + 1.55))
	_laco(g)
	Som.toca("alisa", 1.0)
	trouxa = g
	j.quica(g, 0.08)
	await espera(0.5)
	pula(g, Vector3(-7.4, 0, -4.0), 0.8, 0.45)
	j.hud.mostra("")
	await espera(0.4)
func _laco(g: PanoDobra) -> void: ## fita de cetim em volta da trouxa, com laco
	const X := 0.2 # um pouco a direita do meio
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(0.24, 0.55, 0.52); mt.roughness = 0.42
	mt.rim_enabled = true; mt.rim = 0.55; mt.rim_tint = 0.6
	var fr: float = PanoDobra.MEIO + g.trouxa.w * 0.5
	var tr_: float = PanoDobra.MEIO - g.trouxa.w * 0.5
	var ys: Array = range(9).map(func(i: int) -> float: # por cima ela estica de ponta a ponta: encosta onde o volume sobe e nao cai nos vaos
		var z := lerpf(fr - 0.03, tr_ + 0.03, i / 8.0)
		return maxf(maxf(g.altura(X - 0.15, z), g.altura(X + 0.15, z)), g.altura(X, z)) + 0.05)
	for vez in 12: for i in range(1, 8): ys[i] = maxf(ys[i], (ys[i - 1] + ys[i + 1]) * 0.5)
	var no: float = maxf(0.40, ys[4]) # onde fica o no
	var volta_ := [Vector3(0, 0.02, PanoDobra.MEIO), Vector3(0, 0.03, fr + 0.05), Vector3(0, ys[0] * 0.55, fr + 0.10)]
	for i in 9: volta_.append(Vector3(0, ys[i], lerpf(fr - 0.03, tr_ + 0.03, i / 8.0)))
	volta_ += [Vector3(0, ys[8] * 0.55, tr_ - 0.10), Vector3(0, 0.03, tr_ - 0.05), Vector3(0, 0.02, PanoDobra.MEIO)]
	var no_pano := func(l: Array, folga: float) -> Array: # as alcas e as pontas pousam no volume, sem entrar nele
		return l.map(func(p: Vector3) -> Vector3: return Vector3(p.x, maxf(p.y + no - 0.40, g.altura(p.x + X, p.z) + folga), p.z))
	var l: Array = [Pecas.fita(volta_, 0.34, 0.035, Vector3.RIGHT, 48), Pecas.fita(no_pano.call([Vector3(-0.13, 0.42, -0.95), Vector3(0, 0.50, -0.95), Vector3(0.13, 0.42, -0.95)], 0.0), 0.30, 0.10, Vector3.BACK, 10)]
	for x: float in [-1.0, 1.0]:
		l.append(Pecas.fita(no_pano.call([Vector3(0, 0.43, -0.95), Vector3(0.28 * x, 0.66, -0.97), Vector3(0.70 * x, 0.72, -1.02), Vector3(0.86 * x, 0.54, -1.03), Vector3(0.55 * x, 0.43, -0.98), Vector3(0, 0.43, -0.95)], 0.08), 0.30, 0.03, Vector3(0.0, 0.35, 1.0), 30))
		l.append(Pecas.fita(no_pano.call([Vector3(0, 0.43, -0.95), Vector3(0.16 * x, 0.46, -0.72), Vector3(0.36 * x, 0.41, -0.46), Vector3(0.52 * x, 0.22, -0.24)], 0.07), 0.24, 0.025, Vector3(1.0, 0.0, -0.6 * x), 16))
	for x: Mesh in l:
		var o := MeshInstance3D.new()
		o.mesh = x; o.material_override = mt
		g.add_child(o); o.position.x = X
func dobra(g: PanoDobra, o: Vector3, n: Vector3, de: Vector3, para: Vector3) -> void:
	g.dobras.append([o, n, 0.0])
	var d: Array = g.dobras[-1]
	while d[2] < 1.0:
		guia(g, g.global_transform * de, g.global_transform * para)
		await pega([g], 0.3)
		Som.toca("pano", 0.8)
		var z0 := m.plano(0.1)
		var a := 0.0
		var alvo := 0.0
		var tq := 0.0
		while m.segura:
			var dt: float = await quadro
			alvo = clampf((m.plano(0.1) - z0).dot(-n) / (de - para).length() * 1.1, 0.0, 1.0)
			var b := lerpf(a, alvo, 1.0 - exp(-dt * 10.0))
			tq += absf(b - a)
			if absf(b - float(d[2])) > 0.002: d[2] = b; g.refaz()
			a = b
			if tq > 0.12: tq = 0.0; Som.toca("pano", 0.6)
		var f := 1.0 if alvo > 0.5 else 0.0 # vale onde a mao soltou, mesmo que o pano ainda venha atras
		var s := 0.14 + 0.16 * absf(f - a)
		var t := j.create_tween()
		t.tween_method(func(x: float) -> void: d[2] = x; g.refaz(), a, f, s)
		await espera(s + 0.02)
		Som.toca("dobra", 1.0 if f > 0 else 0.4)
		d[2] = f
# ---------------------------------------------------------------- 5. fechar
## Clicar numa trava basta: a tampa desce sozinha e a trava encaixa. Baixar a tampa com a mao tambem vale,
## e tocar numa comida volta para a arrumacao.
func fechar() -> void:
	j.vai("abrir")
	await espera(0.6)
	var presa := [false, false]
	var desceu := false
	while false in presa:
		j.hud.mostra("TRAVA")
		var k := presa.find(false)
		guia(j.travas[k], meio_de(j.travas[k]))
		var comida: Array = pecas.map(func(d: Dictionary) -> Node3D: return d.no)
		var n := await pega(j.travas.filter(func(x: Node3D) -> bool: return not presa[j.travas.find(x)]), 0.30, [] if desceu else [comida, [j.tampa_m, j.base]])
		if n in comida:
			m.larga()
			await rearranja()
			continue
		if n is Trava: m.larga()
		if not desceu:
			var livre := grade.altos().is_empty()
			if n is Trava: await desce_tampa(livre)
			else:
				_pego = n
				if not await baixa_tampa(livre): continue
			if not livre: await _emperra(); continue
			desceu = true
			for x: Node3D in [j.base, j.tampa_m]: j.fis.tira(x)
			for d in pecas: j.fis.tira(d.no)
		if n is Trava:
			await estala(n)
			presa[j.travas.find(n)] = true
	Salvo.dados.arrumo = anota()
	Salvo.dados.gostos = agrada().keys()
	if j.arg.has("robo"): print("GOSTOS ", Salvo.dados.gostos)
	await espera(0.5)
	j.hud.mostra("")
func estala(n: Trava) -> void: ## a aba sobe, passa do ponto e encaixa
	Som.toca("unha", 0.7)
	n.solta = false
	var w := j.create_tween()
	w.tween_property(n, "rotation:x", 0.12, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	w.tween_property(n, "rotation:x", -0.06, 0.04)
	w.tween_property(n, "rotation:x", 0.0, 0.08)
	await espera(0.15)
	Som.toca("clac", 1.0); Som.silencio(0.3); m.treme(0.8, 0.06); j.balanca(0.018)
	j.hud.riscos(meio_de(n))
func desce_tampa(livre: bool) -> void: ## sozinha: comeca devagar e cai com o proprio peso
	var a := j.tampa.rotation.x
	var fim := 0.0 if livre else -0.16
	var t := 0.0
	var tq := 0.0
	Som.toca("pega", 0.6)
	while t < 1.0:
		var dt: float = await quadro
		t = minf(1.0, t + dt / 0.46)
		var x := lerpf(a, fim, t * t * (1.5 - 0.5 * t))
		tq += absf(x - j.tampa.rotation.x)
		j.tampa.rotation.x = x
		if tq > 0.16: tq = 0.0; Som.toca("dobradica", 0.9, 1.1 - t * 0.2)
	if not livre: return
	Som.toca("tampa_bate", 1.0); m.treme(0.5, 0.06); j.balanca(0.015)
	await espera(0.16)
func _emperra() -> void: ## a tampa bate numa comida alta, volta, e a peca sai para a arrumacao
	j.hud.mostra("ALTO")
	Som.toca("nao_cabe", 1.0)
	var alt := grade.altos()
	var w := j.create_tween()
	for i in 4: w.tween_property(j.tampa, "rotation:x", -0.16 - 0.03 * (i % 2), 0.06)
	w.tween_property(j.tampa, "rotation:x", -1.90, 0.5).set_trans(Tween.TRANS_SINE)
	await espera(0.8)
	for d in pecas:
		if d.id in alt: j.quica(d.no, 0.2); d.espera = Vector3(-7.2, 0, 1.0)
	await espera(0.4)
	await rearranja(alt)
func rearranja(alt := []) -> void: ## volta para a arrumacao; alt = pecas que saem sozinhas
	j.vai("balcao")
	for d in pecas:
		if d.id in alt: sai(d); pousa(d.no, d.espera, 1.8, 0.5); await espera(0.72) # uma de cada vez: a proxima escolhe lugar vendo onde a anterior ficou
	await espera(0.5)
	await arranja()
	j.vai("abrir")
	await espera(0.8)
func baixa_tampa(livre: bool) -> bool: ## com a mao; soltar antes da metade deixa aberta. Devolve se desceu
	await pega([j.tampa_m, j.base])
	Som.toca("pega", 0.8)
	var y0 := m.pos.y
	var h := j.get_viewport().get_visible_rect().size.y
	var a := 0.0
	var quer := 0.0
	var tq := 0.0
	var trava := 0.0 if livre else 0.12
	while m.segura:
		var dt: float = await quadro
		quer = clampf((m.pos.y - y0) / (h * 0.36), 0.0, 1.0 - trava)
		var b := lerpf(a, quer, 1.0 - exp(-dt * 9.0))
		tq += absf(b - a); a = b
		j.tampa.rotation.x = -1.90 * (1.0 - a)
		if tq > 0.05: tq = 0.0; Som.toca("dobradica", 0.9, 1.1 - a * 0.2)
		if a > 0.96 - trava: break
	if quer <= 0.5:
		j.create_tween().tween_property(j.tampa, "rotation:x", -1.90, 0.25)
		return false
	if not livre: # solta depressa, ela ainda cai ate bater na comida alta
		var falta := 0.25 * maxf(0.0, 1.0 - trava - a)
		if falta > 0.01: j.create_tween().tween_property(j.tampa, "rotation:x", -1.90 * trava, falta).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN); await espera(falta)
		return true
	j.create_tween().tween_property(j.tampa, "rotation:x", 0.0, 0.05 + 0.25 * (1.0 - a)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await espera(0.05 + 0.25 * (1.0 - a))
	Som.toca("tampa_bate", 1.0); m.treme(0.5, 0.06); j.balanca(0.015)
	await espera(0.3)
	return true
# ---------------------------------------------------------------- 6. personalizar
func cartela_de() -> Array: return ["ad_sol", "ad_flor", "ad_estrela", "ad_coracao", "ad_banana", "ad_caju", "ad_peixe", "ad_concha", "ad_arcoiris", "ad_coqueiro", "bottom_a", "bottom_b", "bottom_c"]
func carimbos() -> Array: return ["ad_coracao", "ad_sol", "ad_banana", "ad_estrela"]
func nome_bilhete() -> String: return "bilhete_%02d" % int(j.fase.id)
func personalizar() -> void:
	j.vai("enfeite")
	j.hud.mostra("ENFEITA")
	j.adesivos.reparent(j.tampa)
	var folha := Papelaria.folha(Vector2(6.0, 6.2), null, {"cor": Color(0.985, 0.965, 0.92), "pontas": Vector4(0.03, 0.16, 0.10, 0.20), "raio": 1.15, "onda": 0.012}, 0.30)
	j.add_child(folha)
	folha.position = Vector3(-7.6, 0.03, -0.5)
	var nomes := cartela_de()
	var cartela: Array = []
	var mostr := func(i: int) -> Node3D:
		var t := 1.3 if i < 10 else 1.05
		var a := Pecas.placa(load("res://arte/%s.png" % nomes[i]), Vector2(t, t))
		j.add_child(a)
		a.position = Vector3(-9.8 + (i % 4) * 1.45, 0.07, -2.7 + (i / 4) * 1.45)
		a.set_meta("i", i)
		return a
	for i in nomes.size(): cartela.append(mostr.call(i))
	var tintas: Array = []
	for i in 5:
		var t := Papelaria.tinta(Jogo.CORES[i])
		j.add_child(t)
		t.position = Vector3(-10.0 + i * 1.25, 0.0, 3.7)
		t.set_meta("cor", i)
		tintas.append(t)
	j.contato.soltos.assign(tintas)
	entra([folha] + cartela + tintas)
	Som.toca("papel", 0.8)
	await espera(0.6)
	j.hud.pronto.text = tr("PRONTO"); j.hud.pronto.visible = true; j.hud.gela.visible = true
	var robo_n := 0
	while not j.hud.clicou:
		if robo_n < 2: guia(cartela[[3, 9][robo_n]], meio_de(cartela[[3, 9][robo_n]]), j.cx.global_transform * Vector3([-2.1, 2.2][robo_n], 1.6, [-1.0, 0.9][robo_n]))
		elif robo_n == 2: guia(tintas[0], tintas[0].position)
		else: j.guia = {"botao": true}
		await quadro
		if await espia(): continue
		if not m.apertou or j.hud.ocupado(): continue
		var n := j.escolhe(tintas + j.adesivos.get_children() + cartela, 0.03)
		if n == null: j.brinca(); continue
		robo_n += 1
		if n in tintas:
			Som.toca("poc", 0.6, 1.2); j.quica(n, 0.2); j.quica(j.cx, 0.03)
			j.pinta(n.get_meta("cor")); Salvo.dados.cor = n.get_meta("cor")
			continue
		var nova_ := n in cartela
		var nome: String = nomes[n.get_meta("i")] if nova_ else n.get_meta("nome")
		if nova_:
			var i: int = n.get_meta("i")
			cartela[i] = mostr.call(i)
		else: n.reparent(j)
		Som.toca("descola", 1.0, 1.0 if nova_ else 0.9) # da tampa, a cola pega mais
		var w := j.create_tween()
		w.tween_property(n, "rotation:x", 0.35, 0.10); w.tween_property(n, "rotation:x", 0.0, 0.18)
		await leva(n, 1.9, func(_dt: float) -> void:
			if m.gira != 0: n.rotation.y -= m.gira * 0.26; Som.toca("gira_papel", 0.9))
		var p := j.adesivos.global_transform.affine_inverse() * m.plano(j.adesivos.global_position.y)
		var ry := n.rotation.y
		n.queue_free()
		if absf(p.x) < 3.1 and absf(p.z) < 2.1:
			var a := j.poe_adesivo(nome, Vector2(p.x, p.z), ry)
			a.set_meta("rot", ry)
			j.quica(a, 0.10)
			Som.toca("cola" if nome.begins_with("ad") else "broche", 1.0)
			m.treme(0.2, 0.05)
		else: Som.toca("papel", 0.6)
	j.hud.clicou = false
	j.hud.pronto.visible = false; j.hud.gela.visible = false
	var l: Array = []
	for a: Node3D in j.adesivos.get_children(): l.append([a.get_meta("nome"), a.position.x, a.position.z, a.rotation.y])
	Salvo.dados.adesivos = l
	for x: Node3D in cartela + tintas + [folha]: some(x, x.position + Vector3(0, 0, 13), 0.55)
	await espera(0.5)
## o que vem da gaveta entra pela frente do balcao, ja arrumado: desliza junto, nada aparece do nada
func entra(l: Array, s := 0.6) -> void:
	for n: Node3D in l:
		var p := n.position
		n.position = p + Vector3(0, 0, 13)
		anda(n, p, s)
# ---------------------------------------------------------------- 7. bilhete
const PAPEIS := [Color(1.0, 0.88, 0.50), Color(0.98, 0.74, 0.74), Color(0.72, 0.89, 0.84)]
var bilhete: MeshInstance3D
const BIL := Vector3(-7.6, 0.03, -0.6)
func bilhete_no(im: Image) -> MeshInstance3D:
	return Papelaria.folha(Vector2(5.2, 5.2), ImageTexture.create_from_image(im), {"pontas": Vector4(0.02, 0.14, 0.12, 0.26), "raio": 1.7})
## o giz escolhido fica na mao: paira sobre a folha, encosta ao riscar e volta para o lugar. Devolve onde a ponta esta
func _giz_vai(g: Node3D, folha: Node3D, dt: float, escolhido: bool, risca := false) -> Vector3:
	var alvo: Transform3D = g.get_meta("casa")
	if escolhido:
		var p := m.plano(0.06)
		var l := folha.to_local(p)
		if risca or absf(l.x) < 2.7 and absf(l.z) < 2.7:
			var b := Basis.looking_at(Vector3(-0.62, -0.52, -0.58))
			alvo = Transform3D(b, p + Vector3(0, 0.0 if risca else 0.45, 0) + b.z * Papelaria.GIZ * 0.5)
		else: alvo = Transform3D(alvo.basis.rotated(Vector3.RIGHT, 0.14), alvo.origin + Vector3(0, 0.30, -0.24))
	g.transform = g.transform.interpolate_with(alvo, 1.0 - exp(-dt * (42.0 if risca else 13.0)))
	return g.transform * Vector3(0, 0, -Papelaria.GIZ * 0.5)
func bilhete_etapa() -> void:
	j.vai("enfeite")
	j.hud.mostra("BILHETE")
	const T := 512
	var im := Image.create_empty(T, T, false, Image.FORMAT_RGBA8)
	im.fill(PAPEIS[0])
	var folha := bilhete_no(im)
	var tex := (folha.material_override as ShaderMaterial).get_shader_parameter("t") as ImageTexture
	j.add_child(folha)
	folha.position = BIL
	Som.toca("papel", 1.0)
	var gizes: Array = []
	var cores := [Color(0.83, 0.28, 0.22), Color(0.93, 0.58, 0.18), Color(0.22, 0.52, 0.47), Color(0.27, 0.40, 0.68), Color(0.33, 0.21, 0.14)]
	for i in cores.size():
		var c := Papelaria.giz(cores[i])
		j.add_child(c)
		c.rotation.y = [0.07, -0.05, 0.03, -0.08, 0.05][i]
		c.position = Vector3(-9.7 + i * 0.64, 0.197, 3.45 + 0.08 * (i % 2))
		c.set_meta("cor", cores[i]); c.set_meta("casa", c.transform)
		gizes.append(c)
	var blocos: Array = []
	for i in 3:
		var b := Papelaria.bloco(PAPEIS[i])
		j.add_child(b); b.position = Vector3(-11.05, 0.0, -1.1 + i * 1.3); b.rotation.y = [0.06, -0.09, 0.04][i]; b.set_meta("p", i)
		blocos.append(b)
	var carim: Array = []
	for i in 4:
		var n: String = carimbos()[i]
		var a := Pecas.placa(load("res://arte/%s.png" % n), Vector2(0.95, 0.95))
		j.add_child(a); a.position = Vector3(-6.0 + i * 1.0, 0.06, 3.35); a.set_meta("nome", n)
		carim.append(a)
	var ativo: Node3D = gizes[0]
	var fundo: Color = PAPEIS[0]
	j.contato.soltos.assign(gizes + blocos)
	entra([folha] + gizes + blocos + carim)
	await espera(0.6)
	j.hud.pronto.visible = true
	var tracos := 0
	while not j.hud.clicou:
		if tracos < 3: j.guia = {"no": folha, "de": BIL + Vector3(-1.4 + tracos * 0.9, 0, -0.8), "para": BIL + Vector3(-0.6 + tracos * 0.9, 0, 0.9)}
		elif tracos == 3: guia(carim[0], carim[0].position, BIL + Vector3(1.2, 0, 1.4))
		else: j.guia = {"botao": true}
		var dt: float = await quadro
		for g: Node3D in gizes: _giz_vai(g, folha, dt, g == ativo and not j.hud.ocupado())
		if not m.apertou or j.hud.ocupado(): continue
		var n := j.escolhe(gizes.filter(func(g: Node3D) -> bool: return g != ativo) + blocos + carim, 0.10)
		if n in gizes:
			ativo = n; Som.toca("pote", 0.35, 1.7); continue
		if n in blocos: # a folha riscada sai pela frente e outra se solta do bloco
			var velha := bilhete_no(im)
			j.add_child(velha); velha.position = BIL
			some(velha, BIL + Vector3(0, 0.1, 13), 0.55)
			fundo = PAPEIS[n.get_meta("p")]
			im.fill(fundo); tex.update(im); Som.toca("papel", 1.0); j.quica(n, 0.12)
			folha.position = n.position + Vector3(0, 0.30, 0); folha.scale = Vector3.ONE * 0.19
			var w := j.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			w.tween_property(folha, "position", BIL, 0.42); w.tween_property(folha, "scale", Vector3.ONE, 0.42)
			continue
		if n in carim:
			var g := n.duplicate() as Node3D
			j.add_child(g)
			Som.toca("descola", 0.9, 1.06)
			await leva(g, 0.6, func(d: float) -> void: _giz_vai(ativo, folha, d, false))
			var p := folha.to_local(m.plano(0.05)) / 5.2 + Vector3(0.5, 0, 0.5)
			g.queue_free()
			if p.x > 0.05 and p.x < 0.95 and p.z > 0.05 and p.z < 0.95:
				var e := (load("res://arte/%s.png" % n.get_meta("nome")) as Texture2D).get_image()
				if e.is_compressed(): e.decompress()
				e.convert(Image.FORMAT_RGBA8); e.clear_mipmaps(); e.resize(112, 112, Image.INTERPOLATE_LANCZOS)
				im.blend_rect(e, Rect2i(0, 0, 112, 112), Vector2i(int(p.x * T) - 56, int(p.z * T) - 56))
				tex.update(im); Som.toca("cola", 0.9, 0.92)
			tracos += 1
			continue
		if j.sobre(folha, 0.05) < 0.0: j.brinca(); continue
		var ant := Vector2(-1, -1)
		var ac := 0.0
		while m.segura:
			dt = await quadro
			var l := folha.to_local(_giz_vai(ativo, folha, dt, true, true))
			if l.y > 0.16: continue # a ponta ainda esta descendo
			var p := (Vector2(l.x, l.z) / 5.2 + Vector2(0.5, 0.5)) * T
			if ant.x < 0: ant = p
			var d := ant.distance_to(p)
			if d < 1.0 and ac > 0.0: continue
			Papelaria.risca(im, ant, p, ativo.get_meta("cor"))
			tex.update(im)
			ac += d + 0.01
			if ac > 17.0: ac = 0.01; Som.toca("giz", clampf(0.35 + d * 0.022, 0.3, 1.0))
			ant = p
		tracos += 1
	j.hud.clicou = false; j.hud.pronto.visible = false
	im.convert(Image.FORMAT_RGB8)
	Salvo.imagem(nome_bilhete(), im); Salvo.dados.bilhete = true
	for x: Node3D in gizes + blocos + carim: some(x, x.position + Vector3(0, 0, 13), 0.55)
	j.hud.mostra("COLA_BILHETE")
	j.create_tween().tween_property(folha, "scale", Vector3.ONE * 0.36, 0.35).set_trans(Tween.TRANS_BACK)
	Som.toca("papel", 0.9)
	await espera(0.4)
	await leva_ate([folha], j.cx.global_position + Vector3(0, 0, 0), 3.6, func(n: Node3D) -> void:
		n.reparent(j.tampa)
		var p := n.position
		p = Vector3(clampf(p.x, -2.5, 2.5), 0.56, clampf(p.z, 1.6, 4.2))
		anda(n, j.tampa.global_transform * p, 0.12)
		n.rotation.y = randf_range(-0.12, 0.12)
		await espera(0.12)
		Som.toca("cola", 1.0); await espera(0.14); Som.toca("alisa", 0.8))
	bilhete = folha
	await espera(0.4)
# ---------------------------------------------------------------- 8. entregar
func entregar() -> void:
	j.vai("mochila", 1.4)
	j.hud.mostra("LEVA")
	arco(garrafa, Vector3(9.4, 0, -4.0), 1.2, null, 3.6)
	arco(trouxa, Vector3(8.6, 0, 5.4), 1.2, null, 2.6)
	boca(true)
	await espera(0.4)
	await empurra(j.cx, Vector3(7.4, 0, 0), func(_x: float) -> float: return 0.0, 5.0)
	j.vai("mochila", 1.0)
	await guarda(j.cx, "lancheira")
	for n: Node3D in [garrafa, trouxa]: # solidos: a mao passa com eles por cima da boca, nunca atraves da lona
		var c := Pecas.limites(n)
		j.fis.poe(n, "plastico" if n == garrafa else "mole", 0.8, false, [[Jogo._cx(c.size.x, c.size.y, c.size.z), Transform3D(Basis.IDENTITY, c.get_center())]])
	j.hud.mostra("RESTO")
	await leva_ate([garrafa, trouxa], j.mochila.position + Vector3(0, 1.2, 1.0), 4.6, func(n: Node3D) -> void: await guarda(n, "garrafa" if n == garrafa else "trouxa"), 3.0)
	j.hud.mostra("ZIPER")
	await ziper(1.0)
	j.hud.mostra("")
	Som.toca("mochila", 1.0)
	j.quica(j.mochila, 0.05)
	Salvo.dados.enviado = {"pecas": pecas.filter(func(d: Dictionary) -> bool: return d.posta).map(func(d: Dictionary) -> String: return d.tipo)}
	await espera(0.6)
func boca(aberta: bool) -> void: j.mochila.ziper = -1.0 if aberta else 1.0; j.mochila.refaz() ## sem gesto: ja estava assim
## sobe acima da boca, entra de pe e para no lugar dela, sem encostar nas outras
func guarda(n: Node3D, qual: String) -> void:
	var l: Array = j.mochila.lugar(qual)
	j.fis.tira(n)
	var fim := j.mochila.position + (l[0] as Vector3)
	var acima := Vector3(fim.x, fim.y + 6.9, fim.z)
	var s := 0.85 if n == j.cx else 0.55
	anda_giro(n, l[1], s * 0.75)
	var a := n.global_position
	var t := j.create_tween() # primeiro sobe, so depois vai para cima da mochila
	t.tween_method(func(x: float) -> void:
		var h := smoothstep(0.40, 1.0, x)
		n.global_position = Vector3(lerpf(a.x, acima.x, h), lerpf(a.y, acima.y, smoothstep(0.0, 0.55, x)), lerpf(a.z, acima.z, h)), 0.0, 1.0, s)
	_troca(n, t)
	await espera(s + 0.03)
	Som.toca_em("mochila", j.lado(fim), 0.7)
	if qual == "garrafa": j.mochila.passa(n) # e mais larga do que a boca aberta: a lona cede
	j.create_tween().tween_property(n, "global_position", fim, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await espera(0.40)
	Som.toca_em("mochila", j.lado(fim), 1.0); m.treme(0.4, 0.08)
	j.quica(j.mochila, 0.03)
## vira a peca de frente para tras sem mexer no giro dela em pe. Passando de um quarto de volta, rotation.x sozinho pisca: a cada quadro o motor le o mesmo giro de outro jeito
func tomba(n: Node3D, y: float, a: float) -> void: n.basis = (Basis(Vector3.UP, y) * Basis(Vector3.RIGHT, a)).scaled_local(n.scale)
func _giro_de_pe(n: Node3D) -> float: ## para onde aponta a peca, mesmo pega no ar e ainda tombada
	var f := n.global_basis.x
	return atan2(-f.z, f.x)
func anda_giro(n: Node3D, r: Vector3, s: float) -> void:
	var q0 := n.quaternion
	var q1 := Quaternion.from_euler(r)
	var e := n.scale
	j.create_tween().tween_method(func(x: float) -> void: n.basis = Basis(q0.slerp(q1, x)).scaled_local(e), 0.0, 1.0, s).set_trans(Tween.TRANS_SINE)
func ziper(alvo: float) -> void:
	var mo := j.mochila
	var ac := [0.0]
	while absf(mo.ziper - alvo) > 0.02:
		var c: Vector3 = mo.puxador.global_position
		guia(mo.puxador, c, Vector3(mo.position.x + alvo * 5.4, c.y, c.z))
		await pega([mo.puxador], 0.55)
		Som.toca("unha", 1.0)
		var dif: float = mo.puxador.global_position.x - m.plano(mo.topo()).x
		await acompanha(mo.ziper * alvo, 0.98, 13.0, INF, func() -> float: return clampf((m.plano(mo.topo()).x + dif - mo.position.x) / (mo.meia() * 0.95), -1.0, 1.0) * alvo,
			func(z: float, d: float, dt: float) -> void:
				var v := absf(d)
				if v <= 0.0: return
				ac[0] += v
				mo.ziper = z * alvo; mo.refaz()
				while ac[0] > 0.040: ac[0] -= 0.040; Som.toca("zip", clampf(0.45 + v / dt * 0.12, 0.4, 1.0), clampf(0.85 + v / dt * 0.10, 0.85, 1.5)))
	mo.ziper = alvo; mo.refaz()
	Som.toca("rosca", 1.0); m.treme(0.4, 0.05)
	await espera(0.35)
# ---------------------------------------------------------------- 9. o dia passa
func tema_do_dia() -> String: return "tema_dia"
## o dia inteiro pela janela da cozinha. Ela nunca aparece: so se escutam os passinhos, a porta, o sino da escola e o lapis.
func dia() -> void:
	j.guia = {}
	Som.toca("passos", 0.8)
	j.olha(Vector3(2.3, 9.6, 12.6), Vector3(2.3, 8.4, -8), 43.0, 1.8)
	await espera(1.4)
	Som.toca("porta", 0.9)
	await espera(0.8)
	_passeia()
	ela_foi()
	Som.tema(tema_do_dia())
	var t := j.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_method(j.hora, 0.10, 0.76, 11.5)
	ambiente(0)
	await espera(3.4)
	Som.toca("sino", 0.8)
	j.set_meta("sobras", await monta_sobras(true))
	await espera(1.1)
	for i in 6: Som.toca("lapis", 0.45 + 0.08 * (i % 3)); await espera([0.24, 0.30, 0.52][i % 3])
	ambiente(1)
	await espera(4.0)
	Som.toca("porta", 0.9)
	await espera(0.9)
	Som.toca("passos", 0.9)
	await espera(1.0)
	ela_volta()
	Som.toca("mochila_chao", 0.9)
	ambiente(2)
	await espera(0.5)
	_passeando = false
func ambiente(q: int) -> void: ## o som la fora: 0 = ela saiu, 1 = depois do recreio, 2 = ela chegou
	if q == 0: Som.laco("amb_passaros", 0.9)
	elif q == 1: Som.laco("amb_passaros", 0.25); Som.laco("amb_mar", 1.0)
	else: Som.laco("noite", 0.18)
func ela_foi() -> void:
	for n: Node3D in [j.mochila, j.cx, garrafa, trouxa]: # foi tudo com ela
		if is_instance_valid(n): n.visible = false
	# com a camera na janela, a casa se arruma: o que sobrou da manha sai do balcao e a composteira e esvaziada
	for k: String in mesa.keys(): tira_da_mesa(k)
	for n: Variant in j.fis.c.keys():
		if is_instance_valid(n) and (n as Node).has_meta("no_lixo"): j.fis.tira(n); (n as Node).queue_free()
	esvazia_tigela()
var _passeando := false
func _passeia() -> void: ## enquanto ela esta na escola, a mao pode mexer nas coisas da casa
	_passeando = true
	while _passeando:
		await quadro
		if m.apertou and not j.hud.ocupado() and not await no_vidro(): j.brinca()
## a mochila volta com o que ela viveu: a garrafinha vazia e o bilhete grudado na frente, com um adesivo de coracao
func ela_volta() -> void:
	j.mochila.passa(null)
	for n: Variant in [j.mochila, j.cx, garrafa, trouxa]: # a trouxa ja se desfez: o guardanapo foi para a roupa suja
		if is_instance_valid(n): (n as Node3D).visible = true
	if is_instance_valid(garrafa): (garrafa.get_node("agua") as Agua).nivel = 0.07
	if bilhete: volta_bilhete()
func volta_bilhete() -> void:
	bilhete.reparent(j.mochila, false)
	bilhete.transform = Transform3D((Basis(Vector3.RIGHT, PI / 2 - 0.24) * Basis(Vector3.UP, 0.09)).scaled(Vector3.ONE * 0.46), Vector3(0.45, 4.72, 2.95))
	var c := Pecas.placa(load("res://arte/ad_coracao.png"), Vector2(2.0, 2.0))
	c.position = Vector3(0.1, 0.10, -2.35); c.rotation.y = -0.2
	bilhete.add_child(c)
	bilhete.set_meta("som", "papel"); bilhete.set_meta("lembra", "L_BILHETE"); bilhete.set_meta("parado", true) # ela ficou com o bilhete
	j.brinq.push_front(bilhete)
# ---------------------------------------------------------------- 10. a volta
func lugar(tipo: String, k := 0) -> Vector3: ## onde aquela comida viajou, dentro da lancheira
	var l := pecas.filter(func(d: Dictionary) -> bool: return d.tipo == tipo)
	if tipo == "banana": l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.fim > b.fim)
	var p := j.cx.global_transform.affine_inverse() * mundo(l[k % l.size()])
	return Vector3(p.x, 0.22, p.z)
## o canto da lancheira com mais folga para uma coisa de meia largura e; perto = de preferencia ao lado disto. Devolve lugar, giro e folga
func canto_livre(ocupado: Array, meia: Vector2, perto: Variant = null) -> Dictionary:
	var l: Array = ocupado.map(func(n: Node3D) -> AABB: return n.transform * Pecas.limites(n))
	var r := {"p": Vector3.ZERO, "giro": 0.0, "folga": -99.0, "nota": -99.0}
	for c: Dictionary in j.fase.compartimentos:
		for ao_longo: bool in [true, false]:
			var e := meia if ao_longo else Vector2(meia.y, meia.x)
			var f := Vector2(c.colunas, c.linhas) * CEL / 2.0 - e - Vector2(0.10, 0.10)
			if f.x < 0.0 or f.y < 0.0: continue
			for i in 25:
				var p := Vector2(c.x, c.z) + f * Vector2((i % 5) / 2.0 - 1.0, (i / 5) / 2.0 - 1.0)
				var d := 1.0 # mais longe que isso tanto faz
				for a: AABB in l: d = minf(d, maxf(maxf(a.position.x - p.x - e.x, p.x - e.x - a.end.x), maxf(a.position.z - p.y - e.y, p.y - e.y - a.end.z)))
				var nota := d
				if perto != null: nota = minf(d, 0.12) - 0.02 * Vector2(perto.x, perto.z).distance_to(p)
				if nota > r.nota: r = {"p": Vector3(p.x, 0.22, p.y), "giro": 0.0 if ao_longo else PI / 2, "folga": d, "nota": nota}
	return r
func _relevo_de(m: MeshInstance3D) -> Relevo:
	var s := m.material_override as ShaderMaterial
	var v := m == j.tampa_m
	return Relevo.de(m.mesh, s.get_shader_parameter("meio"), s.get_shader_parameter("centro"), -1.0 if v else 1.0, -0.5 if v else 0.0)
func relevos() -> void: ## contas feitas ainda na tela de abertura
	for m: MeshInstance3D in [j.base, j.tampa_m]: _relevo_de(m)
	var q := do_pote()
	if not q.is_empty(): Relevo.de(Pecas.malha(q.peca), q.meio, Vector2.ZERO)
## o pote que viaja na lancheira e volta para ser lavado. meio = metade dele; vao = metade do vao; espera = no balcao, antes da pia; seca = depois dela;
## pano = a que altura fica, de boca para baixo no pano; sobe = quanto a mao o levanta para escorrer
func do_pote() -> Dictionary: return {"peca": "pote", "meio": Vector2(1.2, 1.2), "vao": Vector2(1.1, 1.1), "redondo": true, "espera": Vector3(-20.6, 0, 7.3), "seca": Vector3(-12.4, 0, -1.8), "pano": 1.08, "sobe": 1.75} if int(j.fase.id) == 1 else {}
static func _seca(ma: Mascara, o: Vector3) -> void: ## um borrao puxado para um lado, com respingos em volta
	var d := Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
	for k in 7: ma.pincel(o + d * (k - 2) * 0.085 + Vector3(randf_range(-0.05, 0.05), 0, randf_range(-0.05, 0.05)), 0.25 - 0.024 * k, Vector4(-1, -1, -1, 1.0 - 0.07 * k), 0.95)
	for k in 5: ma.pincel(o + d.rotated(Vector3.UP, randf_range(-1.1, 1.1)) * randf_range(0.42, 0.85), randf_range(0.075, 0.13), Vector4(-1, -1, -1, 0.95), 1.0)
## calma = um pedaco por quadro, feito enquanto a camera olha a janela: pintar todas as manchas de uma vez dava uma parada
func monta_sobras(calma := false) -> Array:
	var s: Array = await restos(calma)
	if calma: await quadro
	await suja_lancheira(calma)
	return s
func restos(calma: bool) -> Array: ## o que ela nao comeu, no lugar em que viajou
	var pb := lugar("banana")
	var pe := lugar("estrela", 1)
	var pi := lugar("iogurte")
	var pp: Array = [lugar("polvilho", 0), lugar("polvilho", 1), lugar("polvilho", 3)]
	for d in pecas: (d.no as Node3D).queue_free()
	pecas.clear()
	var s: Array = []
	var pt := Banana.new(7, 9, false)
	j.cx.add_child(pt); pt.position = pb; pt.rotation = Vector3(0.0, 0.8, 0); s.append(pt); pt.set_meta("lembra", "L_SOBRA_BANANA")
	(pt._polpa.material_override as ShaderMaterial).set_shader_parameter("velha", 1.0)
	var em := poe("estrela_mordida", pe, 0.5, j.cx); s.append(em); em.set_meta("lembra", "L_SOBRA_ESTRELA")
	for i in 14: # farelo do biscoito: uns pedacos maiores e poeira em volta
		var t := randf_range(0.14, 0.26) if i < 4 else randf_range(0.04, 0.10)
		var f := Pecas.migalha(t, Color(0.93, 0.80, 0.56))
		var o := Vector2.from_angle(randf() * TAU) * randf_range(0.0, 0.62)
		j.cx.add_child(f); f.position = pp[i % 3] + Vector3(o.x, t * 0.30, o.y); f.rotation = Vector3(randf_range(-0.3, 0.3), randf() * TAU, 0.0)
	if pote: pote.queue_free()
	pote = Node3D.new()
	j.cx.add_child(pote)
	pote.position = pi
	pote.add_child(Pecas.lavavel("pote", Vector2(1.2, 1.2)))
	((pote.get_child(0) as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("aro", Vector4(1.03, 1.03, 1.03, 0.0))
	if calma: await quadro
	var pt_m: MeshInstance3D = pote.get_child(0)
	var ma := Mascara.new(pt_m, _relevo_de(pt_m))
	for i in 26: ma.pincel(Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)), 0.4, Vector4(0.9, -1, -1, -1), 0.8)
	var fa := randf() * TAU
	for i in 60: # o iogurte secou no rodape do pote, em anel falhado
		var a := TAU * i / 60.0
		var g := 0.5 + 0.5 * sin(a * 3.0 + fa) * sin(a * 2.0 - fa * 1.7)
		if g > 0.30: ma.pincel(Vector3.RIGHT.rotated(Vector3.UP, a) * (0.71 + 0.05 * sin(a * 5.0 + fa)), 0.08 + 0.13 * g, Vector4(-1, -1, -1, 0.55 + 0.45 * g), 0.9)
	for k in 3: # e a colher deixou riscos no fundo
		for i in 12: ma.pincel(Vector3.RIGHT.rotated(Vector3.UP, fa + k * 2.2 + i * 0.075) * (0.24 + 0.12 * k), 0.09 - absf(i - 5.5) * 0.009, Vector4(-1, -1, -1, 0.85), 0.8)
	ma.manda()
	pt_m.set_meta("masc", ma)
	return s
func suja_lancheira(calma: bool) -> void:
	var mb := Mascara.new(j.base, _relevo_de(j.base))
	for c: Dictionary in j.fase.compartimentos:
		if calma: await quadro
		var w: float = c.colunas * CEL / 2.0
		var h: float = c.linhas * CEL / 2.0
		for q: Array in [[-1, -1], [1, -1], [-1, 1], [1, 1]]: mb.pincel(Vector3(c.x + q[0] * w * 0.86, 0, c.z + q[1] * h * 0.86), 0.62, Vector4(1.0, -1, -1, -1), 0.9)
		for i in 5: mb.pincel(Vector3(c.x + randf_range(-w, w) * 0.8, 0, c.z + randf_range(-h, h) * 0.8), randf_range(0.3, 0.55), Vector4(0.85, -1, -1, -1), 0.8)
		for i in 2: # secou e grudou: so sai depois da espuma
			_seca(mb, Vector3(c.x + randf_range(-w, w) * 0.55, 0, c.z + randf_range(-h, h) * 0.55))
	if calma: await quadro
	mb.apara(Vector2(3.50, 2.50), 0.55)
	mb.manda()
	j.base.set_meta("masc", mb)
	if calma: await quadro
	var mt := Mascara.new(j.tampa_m, _relevo_de(j.tampa_m))
	for i in 7: mt.pincel(Vector3((-1.0 if i % 2 else 1.0) * randf_range(2.0, 3.1), 0, 2.9 + randf_range(-2.2, 2.2)), randf_range(0.3, 0.5), Vector4(0.7, -1, -1, -1), 0.7)
	await dedo(mt, calma)
	mt.manda()
	j.tampa_m.set_meta("masc", mt)
func dedo(mt: Mascara, calma: bool) -> void: ## ela desenhou um coracao com o dedo sujo de iogurte
	for i in 90:
		if calma and i % 30 == 0: await quadro
		var a := TAU * i / 90.0
		var x := 16.0 * pow(sin(a), 3.0)
		var y := 13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a)
		mt.pincel(Vector3(x * 0.062 - 0.1, 0, 2.95 + y * 0.062), 0.15 + 0.03 * sin(a * 3.0), Vector4(1.0, -1, -1, -1), 1.0)
func lancheira_volta() -> void:
	j.vai("mochila", 1.6)
	j.hud.mostra("ABRE_ZIPER")
	await espera(1.2)
	await ziper(-1.0)
	j.hud.mostra("TIRA")
	var sob: Array = j.get_meta("sobras") if j.has_meta("sobras") else await monta_sobras()
	j.cx.visible = true
	var b := j.mochila.position
	j.cx.position = b + (j.mochila.lugar("lancheira")[0] as Vector3); j.cx.rotation = j.mochila.lugar("lancheira")[1]
	guia(j.cx, meio_de(j.cx) + Vector3(0, 1.5, 0), Vector3(8.5, 1, 0))
	await pega([j.cx, j.mochila], 0.3)
	Som.toca("mochila", 1.0)
	j.create_tween().tween_property(j.cx, "position:y", 10.4, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT) # sai reta pela boca
	await espera(0.43)
	anda_giro(j.cx, Vector3.ZERO, 0.5)
	var a := j.cx.position
	_troca(j.cx, j.create_tween())
	(j.cx.get_meta("tw") as Tween).tween_method(func(x: float) -> void: # primeiro sai de cima da mochila, so depois desce
		var h := smoothstep(0.0, 0.62, x)
		j.cx.position = Vector3(lerpf(a.x, 7.4, h), lerpf(a.y, 0.0, smoothstep(0.42, 1.0, x)), lerpf(a.z, 0.0, h)), 0.0, 1.0, 0.8)
	await espera(0.8)
	Som.toca("assenta", 1.0); j.balanca(0.02)
	while m.segura: await quadro
	await espera(0.2)
	await desliza(j.cx, Vector3.ZERO, 1.05)
	j.corpos()
	j.vai("abrir", 0.9)
	await espera(0.9)
	j.hud.mostra("ABRE_VOLTA")
	await solta_travas()
	var pap := j.cartoes.chega()
	await levanta_tampa()
	j.hud.mostra("OLHA")
	guia(pap, meio_de(pap))
	await clica([pap], 0.1)
	Som.toca("papel", 1.0)
	Som.tema("tema_desenho")
	j.hud.mostra("")
	await j.cartoes.conta(pap)
	Som.toca("papel", 0.8)
	await j.cartoes.prende()
	await achou()
	j.vai("sobras", 1.3)
	leva_tigela(Vector3(-7.4, 0, 0.6), 0.8)
	await espera(1.2)
	j.set_meta("sobras", sob)
func achou() -> void: pass ## o que mais veio na lancheira, alem do cartao e das sobras
# ---------------------------------------------------------------- 11. lavar
var esp: Node3D
const CASA_ESPONJA := Vector3(-43.4, 0, 2.0)
var bolhas: Bolhas
var pia: Pia
func lavar() -> void:
	var sob: Array = j.get_meta("sobras") if j.has_meta("sobras") else []
	if not sob.is_empty():
		j.vai("sobras", 0.6)
		j.hud.mostra("SOBRAS")
		await leva_ate(sob, bowl.position, 2.4, func(n: Node3D) -> void: n.reparent(j); await no_lixo(n))
	var far := 0
	for c in j.cx.get_children():
		if c.has_meta("migalha"): # o farelo vai junto para a composteira
			c.reparent(j)
			pula(c, bowl.position + Vector3(randf_range(-0.5, 0.5), 0.5, randf_range(-0.5, 0.5)), randf_range(1.0, 1.8), randf_range(0.35, 0.6)).tween_callback(c.queue_free)
			far += 1
	if far > 0: Som.toca_em("polvilho", j.lado(bowl.position), 0.35, 1.3); await espera(0.45)
	if pote: Plataforma.conquista("RASPOU_O_POTE")
	# a lancheira aberta escorrega pelo balcao ate a cuba, com a tampa e o potinho dentro
	leva_tigela(Vector3(-10.6, 0, -4.9), 0.8)
	esp = Node3D.new(); j.add_child(esp)
	bolhas = Bolhas.new(); j.add_child(bolhas)
	esp.add_child(Pecas.criar("esponja")); esp.position = CASA_ESPONJA
	var esb := espuma(46, 0.62)
	esb.name = "sabao"; esb.position.y = 0.66; esb.scale = Vector3.ZERO; esp.add_child(esb)
	var det := poe("detergente", Vector3(-43.6, 0, -2.0))
	var reg := poe("registro", Vector3(-33.8, 0, -5.4))
	var col := poe("registro", Vector3(-36.0, 0, -5.8)); col.scale = Vector3(1.1, 1.0, 1.1); col.visible = false
	pia = Pia.new(); j.add_child(pia)
	for x: Node3D in lavadas().slice(1): x.set_meta("ignora_topo", true)
	j.hud.mostra("LEVA_PIA")
	await empurra(j.cx, Vector3(-25.6, 0, 2.4), func(x: float) -> float: return 2.4 * smoothstep(-0.5, -6.0, x)) # contorna a tigela e o escorredor
	j.hud.mostra("")
	if pote: pote.reparent(j)
	j.tampa.reparent(j)
	var largo := func() -> void: j.olha(Vector3(-22.6, 0, 2.2) + Jogo.INCL * 1.28, Vector3(-22.6, 0, 2.2), 29.5, 1.0) # as tres pecas, lado a lado
	largo.call()
	if pote:
		arco(pote, do_pote().espera, 0.9, Vector3.ZERO, 2.4) # longe das travas abertas da base
		await espera(0.35)
	arco(j.tampa, Vector3(-17.4, 0.50, 5.4), 1.0, Vector3(-PI, 0, 0), 2.4)
	await espera(0.80)
	pia.registro = reg
	var suja := {"base": [j.cx], "tampa": [j.tampa]}
	if pote: suja["pote"] = [pote]
	var primeira := true
	while not suja.is_empty():
		var q: String = suja.keys()[0]
		if suja.size() > 1:
			largo.call()
			j.hud.mostra("LAVA_QUAL")
			q = await escolhe_ordem(suja)
			m.larga(); _pego = null
		j.hud.mostra("")
		j.vai("pia", 1.2)
		if q == "base": await _na_pia(j.cx, Vector3(-36.0, -2.33, -0.25)) # mais para tras: as travas abertas deitam sem encostar na parede da cuba
		elif q == "tampa": await _na_pia(j.tampa, Vector3(-36.0, -1.83, 3.0), null, 2.6) # alto: passa por cima do que seca no escorredor
		else: await _na_pia(pote, Vector3(-36.0, -2.33, 0.2))
		if primeira: await ensaboa(det)
		primeira = false
		if q == "base":
			await lava(j.cx, j.base, 0, j.fase.compartimentos.map(func(c: Dictionary) -> Vector2: return Vector2(c.x, c.z)))
			arco(j.cx, Jogo.ESC + Vector3(0, 0.62, 0), 1.0)
		elif q == "tampa":
			await lava(j.tampa, j.tampa_m, 2, [Vector2(0, 2.9)])
			if suja.has("base"): arco(j.tampa, Vector3(-17.4, 0.50, 5.4), 1.1, null, 2.6) # o escorredor e da base: a tampa volta para o lugar dela
			else: arco(j.tampa, Jogo.ESC + Vector3(0, 2.36, 3.0), 1.0)
		else:
			await lava(pote, pote.get_child(0), 4, [Vector2.ZERO], do_pote())
			arco(pote, do_pote().seca, 1.1)
		suja.erase(q)
		await espera(0.9)
	for i: int in [0, 2, 4, 7]: Som.nota(i, 0.8); await espera(0.26)
	for i in 3: # os ultimos pingos do bico
		await espera(0.25 + i * 0.14)
		pia.paredes.solta_pingo(pia.ponta + Vector3(0, -0.1, 0), 0.10 - i * 0.02)
	await espera(0.4)
	arco(esp, CASA_ESPONJA, 0.5)
func lavadas() -> Array: return [j.base, j.tampa_m] + ([pote.get_child(0)] if pote else []) ## as pecas que vao para a pia
func ensaboa(det: Node3D) -> void: ## o detergente na esponja, uma vez so
	var esb: Node3D = esp.get_node("sabao")
	j.hud.mostra("DETERGENTE")
	var casa := det.position
	var sab := [0.0]
	while sab[0] < 1.0:
		guia(det, meio_de(det), esp.position + Vector3(-0.2, 1.4, -0.4), 1.6)
		await pega([det])
		var ac := [0.0]
		await leva(det, 1.6, func(dt: float) -> bool:
			var ok: bool = Vector2(_mira.x - esp.position.x, _mira.z - esp.position.z).length() < 2.2 and sab[0] < 1.0
			det.rotation.z = lerpf(det.rotation.z, 2.4 if ok else 0.0, 1.0 - exp(-dt * 7.0))
			if ok: det.position = det.position.lerp(esp.position + Vector3(1.6, 2.9, 0), 1.0 - exp(-dt * 8.0))
			if ok and det.rotation.z > 2.0:
				sab[0] += dt / 1.1; ac[0] += dt
				det.scale = Vector3(1.0 - 0.10 * sin(sab[0] * PI), 1, 1)
				esb.scale = Vector3(1.25, 1.0, 0.85) * minf(1.0, sab[0])
				if ac[0] > 0.24:
					ac[0] = 0.0; Som.toca("esguicho", 1.0)
					for i in 3: bolhas.nasce(esp.position + Vector3(randf_range(-0.8, 0.8), 1.0, randf_range(-0.4, 0.4)), randf_range(0.10, 0.2), i == 0)
			return ok)
		det.scale = Vector3.ONE
		anda(det, casa, 0.35, Vector3.ZERO)
	Som.toca("espuma", 1.0); j.quica(esp, 0.2)
func _na_pia(n: Node3D, p: Vector3, rot: Variant = null, alto := 0.8) -> void: ## passa por cima da borda e assenta no fundo da cuba ja vazia
	while pia.fundura() > 0.05: await quadro
	arco(n, p, 1.0, rot, alto)
	await espera(0.94)
	Som.toca("solta_pia", 0.9); Som.toca("assenta", 0.5); m.treme(0.3, 0.05)
	await espera(0.12)
func espuma(n: int, r: float) -> MultiMeshInstance3D: ## bolhinhas de verdade
	var o := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var e := SphereMesh.new()
	e.radial_segments = 14; e.rings = 7
	mm.mesh = e; mm.instance_count = n
	for i in n:
		var a := i * 2.39996
		var d := r * sqrt(float(i) / n)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * randf_range(0.16, 0.42)), Vector3(cos(a) * d, randf_range(0.0, 0.16) * (1.3 - d / r), sin(a) * d)))
		mm.set_instance_custom_data(i, Color(0.62, 0, 0, 0))
	o.multimesh = mm
	o.material_override = Liquido.mat("bolha")
	return o
func lava(no: Node3D, me: MeshInstance3D, nota: int, vaos: Array, po := {}) -> void: ## po = o que do_pote() diz, quando e a vez dele
	var ma: Mascara = me.get_meta("masc")
	pia.recebe(me, ma, vaos, po.get("vao", Vector2(3.7, 2.9)), po.get("redondo", false))
	var s := me.material_override as ShaderMaterial
	var vira := signf(me.global_basis.z.z) # a tampa esta de costas: z ao contrario
	j.hud.mostra("ESFREGA")
	var topo := me.global_position.y + (1.0 if me == j.base else 0.5)
	var total := maxf(ma.soma(0), 1.0)
	var casca := maxf(ma.soma(3), 1.0)
	var falta := func() -> int: return 0 if ma.soma(0) > total * 0.05 else (3 if ma.soma(3) > casca * 0.06 and casca > 600.0 else -1)
	var conf := 0.0
	var tq := 0.0
	var tc := 0.0
	var tb := 0.0
	var canal: int = falta.call()
	while canal >= 0: # esfregar: a espuma leva a mancha; o que secou pede mais algumas passadas
		var alvo := me.global_transform * ma.maior(canal)
		j.guia = {"no": esp, "de": meio_de(esp), "para": Vector3(alvo.x, topo, alvo.z), "esfrega": true, "segue": true} # segue: a dica vai junto quando a esponja volta sozinha para casa
		await pega([esp], 0.3)
		if esp.has_meta("tw"): (esp.get_meta("tw") as Tween).kill() # pega no ar, a caminho de casa
		Som.toca("espuma", 0.8)
		var dif := esp.global_position - m.plano(topo); dif.y = 0
		var vy := 0.0
		var ant := esp.global_position
		while m.segura and canal >= 0:
			var dt: float = await quadro
			dif = dif.lerp(Vector3.ZERO, 1.0 - exp(-dt * 8.0))
			var p := m.plano(topo) + dif
			var g := esp.global_position.lerp(p, 1.0 - exp(-dt * 18.0))
			var ap := ma.apoio(me.to_local(g), 0.85, 0.55)
			var perto := ma.dentro(me.to_local(g), 0.9)
			var chao_ := me.global_position.y + ap.y if perto else (Pia.FUNDO + 0.02 if absf(g.x + 36.0) < 5.4 and absf(g.z) < 3.9 else 0.0)
			vy = lerpf(vy, (chao_ + 0.02 - esp.global_position.y) * 22.0, 1.0 - exp(-dt * 26.0)) # mola: sobe a parede e desce do outro lado
			g.y = maxf(chao_, esp.global_position.y + vy * dt)
			esp.global_position = g
			var v := (g - ant) / maxf(dt, 0.0001); v.y = 0
			var l := me.to_local(g)
			var f := clampf(v.length() / 9.0, 0.0, 1.0) if ma.dentro(l, 0.5) else 0.0
			var k := 1.0 - exp(-dt * 14.0)
			esp.rotation = esp.rotation.lerp(Vector3(ap.x * vira + clampf(v.z * 0.012, -0.14, 0.14), esp.rotation.y, ap.z - clampf(v.x * 0.012, -0.14, 0.14)) if perto else Vector3(0, esp.rotation.y, 0), k)
			esp.scale = esp.scale.lerp(Vector3(1.04 + absf(v.x) * 0.006, 0.84 - 0.06 * f, 1.04 + absf(v.z) * 0.006).clamp(Vector3(1, 0.7, 1), Vector3(1.16, 1, 1.16)), k)
			Som.laco("esfrega", f * 0.9)
			if f > 0.03:
				var tirou := Vector2.ZERO
				var la := me.to_local(ant)
				var n := clampi(int(la.distance_to(l) / 0.6) + 1, 1, 3) # mao rapida nao deixa falha
				for i in n: tirou += ma.esfrega(la.lerp(l, (i + 1.0) / n), 1.05, minf(1.0, dt * (4.0 + 13.0 * f) / n))
				ma.manda()
				tq += dt * f; tb += dt * (0.4 + f); tc += tirou.y
				if tq > 0.20: tq = 0.0; Som.toca("espuma", 0.6)
				if tb > 0.055:
					tb = 0.0
					var b := l + Vector3(randf_range(-1.0, 1.0), 0, randf_range(-0.7, 0.7))
					if ma.dentro(b, -0.15): bolhas.nasce(Vector3((me.global_transform * b).x, me.global_position.y + ma.alt(b), (me.global_transform * b).z), randf_range(0.07, 0.21), randf() < 0.10)
				if tc > 2600.0: tc = 0.0; Som.toca("crosta", 0.8); m.treme(0.12, 0.03)
			ant = g
			conf += dt
			if conf > 0.2:
				conf = 0.0
				canal = falta.call()
				if canal >= 0:
					alvo = me.global_transform * ma.maior(canal)
					j.guia["para"] = Vector3(alvo.x, topo, alvo.z)
					s.set_shader_parameter("mostra", (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)) if ma.soma(canal) < (total if canal == 0 else casca) * 0.25 else 0.0)
		Som.laco("esfrega", 0.0)
		esp.scale = Vector3.ONE
		if canal >= 0 and not _na_tela(esp): arco(esp, CASA_ESPONJA, 0.45, Vector3.ZERO) # largada na beira, some aos poucos para fora: volta para o lugar dela
	s.set_shader_parameter("mostra", 0.0)
	j.guia = {}
	Som.toca("espuma", 1.0)
	for i in 9: ma.desvanece(0, 0.7); ma.desvanece(3, 0.7); ma.manda(); await quadro
	ma.tudo(0, 0.0); ma.tudo(3, 0.0); ma.manda()
	arco(esp, CASA_ESPONJA, 0.5, Vector3.ZERO) # por cima da borda da pia
	while m.segura: await quadro
	j.hud.mostra("ENXAGUA")
	total = maxf(ma.soma(1), 1.0)
	var feito := false
	while not feito: # so agora a agua: ela corre enquanto a mangueirinha esta na mao. Os vaos enchem e a espuma boia
		var alvo := me.global_transform * ma.maior(1)
		j.guia = {"no": pia.bico, "de": Pia.CASA, "para": Vector3(alvo.x, Pia.CASA.y, alvo.z), "esfrega": true} # solta no meio, ela ainda esta voltando para la
		await pega([pia.bico], 0.5, [[me]])
		Som.toca("registro", 0.7)
		pia.abre(); Som.laco("torneira", 0.8)
		while m.ainda(0.9) and not feito: # solta, ela ainda molha um instante onde a mao apontou: a agua leva tempo para chegar
			var dt: float = await quadro
			var p := m.plano(2.2)
			p = Vector3(clampf(p.x, -41.5, -30.5), 2.2, clampf(p.z, -3.8, 3.8))
			pia.ponta = pia.ponta.lerp(p, 1.0 - exp(-dt * 11.0))
			var l := me.to_local(Vector3(pia.ponta.x, topo, pia.ponta.z))
			var dentro := pia.cai() and ma.dentro(l)
			Som.laco("enxague", 0.8 if dentro else 0.0)
			if dentro:
				var antes := ma.soma(1)
				ma.pincel(l, 1.45, Vector4(-1, 0.0, 0.95, -1), minf(1.0, dt * 9.0)); ma.manda()
				pia.sabao = minf(1.0, pia.sabao + (antes - ma.soma(1)) / total * 0.9)
				bolhas.estoura(Vector3(pia.ponta.x, 0, pia.ponta.z), 1.4)
			conf += dt
			if conf > 0.2:
				conf = 0.0
				alvo = me.global_transform * ma.maior(1)
				j.guia["para"] = Vector3(alvo.x, pia.ponta.y, alvo.z)
				feito = ma.soma(1) < total * 0.05
		Som.laco("enxague", 0.0); Som.laco("torneira", 0.0)
		pia.fecha()
		j.create_tween().tween_property(pia, "ponta", Pia.CASA, 0.4).set_trans(Tween.TRANS_SINE)
		if not feito: await espera(0.1)
	j.guia = {}; bolhas.todas()
	for i in 9: ma.desvanece(1, 0.7); ma.manda(); await quadro
	ma.tudo(1, 0.0); ma.tudo(2, 0.9); ma.manda()
	while m.segura: await quadro
	await espera(0.30)
	await levanta(no, me, po.get("sobe", 1.22))
	j.create_tween().tween_method(func(x: float) -> void: s.set_shader_parameter("brilho", x), -1.4, 1.4, 0.7)
	Som.toca("rangido_limpo", 0.8); Som.nota(nota, 1.0); m.treme(0.2, 0.1)
	pia.solta()
	await espera(0.35)
## sai da agua para nao voltar: sobe com a mao (ou sozinha, depois de um toque), tomba no ar, despeja, endireita e fica la em cima
func levanta(no: Node3D, me: MeshInstance3D, maximo: float) -> void:
	var g := pia.gotas
	var b := me.global_transform * me.mesh.get_aabb()
	var t0 := no.global_transform
	var eixo := Vector3(b.get_center().x, b.position.y, b.end.z) # quina de baixo, na frente: e por ela que a agua cai
	var folga := clampf(b.size.z / 6.0, 0.35, 1.0)
	var alto := 1.1 - b.position.y # o fundo da peca para acima da borda da cuba
	var poe_em := func(h: float, a: float) -> void:
		no.global_transform = Transform3D(Basis.IDENTITY, eixo + Vector3(0, alto * h, -1.5 * folga * smoothstep(0.0, maximo, a))) * Transform3D(Basis(Vector3.RIGHT, a), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -eixo) * t0
	j.hud.mostra("LEVANTA")
	var c := meio_de(no)
	guia(no, c, c + Vector3(0, 3.6, 0))
	await pega([no], 0.3)
	Som.toca("pega", 0.8); Som.toca("respingo", 0.8)
	pia.cuba.agita = 1.0
	var y0 := m.pos.y
	var tela := j.get_viewport().get_visible_rect().size.y
	var quer := 0.0
	var h := 0.0
	var a := 0.0
	var caiu := false
	while h < 0.995 or pia.cheia() > 0.06 and a < maximo * 0.98:
		var dt: float = await quadro
		quer = maxf(quer, clampf((y0 - m.pos.y) / (tela * 0.20), 0.0, 1.0) if m.segura else 1.0) # so cresce: ela nunca volta a afundar
		h = minf(1.0, h + clampf((quer - h) * (1.0 - exp(-dt * 7.0)) + dt * 0.02, 0.0, dt * 1.9))
		if h > 0.45 and pia.cheia() > 0.03: a = lerpf(a, maximo, 1.0 - exp(-dt * 3.4 * smoothstep(0.45, 0.9, h)))
		poe_em.call(h, a)
		if not caiu and a > 0.45: caiu = true; Som.toca("despeja", 1.0); m.treme(0.25, 0.25); g.cobre(26)
	while m.segura and not caiu: await quadro
	g.cobre(46) # o que fica para tras: gotas, que escorrem enquanto a peca ainda esta tombada
	for i in 18:
		for p in pia.vaos: p.vol *= 0.82
		await quadro
	pia.esvazia()
	await espera(0.35)
	var de := a
	var t := 0.0
	while t < 1.0:
		var dt: float = await quadro
		t = minf(1.0, t + dt / 0.5)
		a = de * (1.0 - smoothstep(0.0, 1.0, t))
		poe_em.call(1.0, a)
	while m.segura: await quadro
# ---------------------------------------------------------------- 12. guardar
func enxuga(pn: PanoDobra, me: MeshInstance3D) -> void:
	var ma: Mascara = me.get_meta("masc")
	var topo := me.global_position.y + (1.35 if me == j.base else 0.5)
	var casa := pn.position
	var g := _gotas_de(me)
	g.piso = 0.02
	var total := maxf(ma.soma(2), 1.0)
	var ok := false
	var conf := 0.0
	var seco := 0.0
	var canta := 0.0
	var vel := Vector3.ZERO ## da mao, para o som
	var agua := 0.0 ## quanta agua ha debaixo do pano agora: o som conta onde ainda falta
	var rumo := Vector3.ZERO
	var vira := 0.0
	while not ok:
		var alvo := me.global_transform * ma.maior(2)
		j.guia = {"no": pn, "de": meio_de(pn), "para": Vector3(alvo.x, topo, alvo.z), "esfrega": true}
		await pega([pn], 0.3)
		Som.toca("pano", 1.0)
		var ap := 0.0
		var veste := false
		while m.segura and not ok:
			var dt: float = await quadro
			var a := pn.global_position
			pn.global_position = a.lerp(m.plano(topo) + Vector3(0, 0.1, 0), 1.0 - exp(-dt * 15.0))
			var d := a.distance_to(pn.global_position)
			pn.rotation.y += d * 0.05
			var l := me.to_local(pn.global_position)
			var em := ma.dentro(l, 0.6)
			if em != veste: veste = em; pn.veste(ma if em else null, me) # o pano molda no que esta embaixo
			ap = lerpf(ap, clampf(d / maxf(dt, 0.0001) / 10.0, 0.0, 1.0), 1.0 - exp(-dt * 6.0))
			pn.aperta(ap)
			vel = vel.lerp((pn.global_position - a) / maxf(dt, 0.0001) if em else Vector3.ZERO, 1.0 - exp(-dt * 16.0))
			_som_pano(vel.length(), 0.85 * agua + 0.35 * smoothstep(0.2, 0.6, pn.peso))
			vira += dt
			if vel.length() > 2.5:
				if vel.normalized().dot(rumo) < -0.2 and vira > 0.2: vira = 0.0; Som.toca("pano", 0.38, randf_range(0.8, 0.95) if pn.peso > 0.3 else randf_range(0.98, 1.14)) # a volta da mao: o pano dobra e assenta de novo
				rumo = vel.normalized()
			if ma.dentro(l, 0.4):
				var antes := ma.soma(2)
				pn.bebe(ma, me, 1.30, g, dt)
				ma.pincel(l, 1.35, Vector4(-1, -1, 0.0, -1), minf(1.0, dt * 11.0 * (1.0 - 0.35 * pn.peso))); ma.manda()
				seco = seco + d if antes - ma.soma(2) < 40.0 else 0.0
				agua = lerpf(agua, clampf((antes - ma.soma(2)) / (d * 45000.0 + 200.0), 0.0, 1.0), 1.0 - exp(-dt * 7.0))
				canta += dt
				if seco > 2.4 and canta > 1.3: seco = 0.0; canta = 0.0; Som.toca("rangido_limpo", 0.32, randf_range(0.95, 1.1)) # ja esta seco: canta
			else: pn.pinga(g, dt)
			conf += dt
			if conf > 0.2:
				conf = 0.0
				alvo = me.global_transform * ma.maior(2)
				j.guia["para"] = Vector3(alvo.x, topo, alvo.z)
				ok = ma.soma(2) < total * 0.05
		pn.veste(null, me)
		vel = Vector3.ZERO; _som_pano(0.0, 0.0)
	j.guia = {}
	for i in 9: ma.desvanece(2, 0.7); ma.manda(); await quadro
	ma.tudo(2, 0.0); ma.manda()
	g.some()
	while m.segura: await quadro
	var s := me.material_override as ShaderMaterial
	j.create_tween().tween_method(func(x: float) -> void: s.set_shader_parameter("brilho", x), -1.4, 1.4, 0.6)
	Som.toca("rangido_limpo", 0.9); Som.nota(5, 0.7)
	anda(pn, casa, 0.35)
	await espera(0.4)
## o atrito do pano e um som so, que segue a mao: grave e pesado onde ha agua, leve onde ja secou
func _som_pano(v: float, molhado: float) -> void:
	var c := clampf(v / 17.0, 0.0, 1.0)
	var mol := clampf(molhado, 0.0, 1.0)
	Som.laco("pano_umido", 1.2 * pow(c, 0.7) * sqrt(mol), -1.0, 0.84 + 0.30 * c)
	Som.laco("pano_seco", 1.0 * pow(c, 0.7) * sqrt(1.0 - mol), -1.0, 0.82 + 0.36 * c)
func _gotas_de(me: MeshInstance3D) -> Gotas:
	if not me.has_meta("gotas") or not is_instance_valid(me.get_meta("gotas")): Pia.molhada(j, me, (me.get_meta("masc") as Mascara).rel).cobre(70)
	return me.get_meta("gotas")
func guardar() -> void:
	j.vai("escorre", 1.4)
	j.hud.mostra("SECA")
	var pn := PanoDobra.new()
	j.add_child(pn)
	pn.scale = Vector3.ONE * 0.55
	pn.cores(Color(0.97, 0.95, 0.90), Color(0.36, 0.64, 0.60))
	pn.position = Vector3(-17.0, 0.05, -1.2)
	pn.rotation.y = 0.25
	# a base escorre no meio; a tampa e o potinho esperam no balcao
	j.cx.position = Jogo.ESC + Vector3(0, 0.62, 0)
	arco(j.tampa, Vector3(-6.4, 0.50, 6.6), 0.8, Vector3(-PI, 0, 0))
	await espera(1.2)
	await enxuga(pn, j.base)
	arco(j.cx, Vector3(-14.4, 0, 3.4), 1.0, null, 2.4)
	await espera(0.55)
	arco(j.tampa, Jogo.ESC + Vector3(0, 1.12, 2.9), 0.9, Vector3(-PI, 0, 0), 2.6)
	await espera(0.95)
	await enxuga(pn, j.tampa_m)
	arco(j.tampa, Vector3(-23.6, 0.15, 0.7), 1.0, Vector3.ZERO, 1.2, Vector3(-PI / 2, 0, 0)) # vira como pagina de livro
	j.hud.mostra("ESCORRE")
	j.olha(Vector3(-19.4, 0, -0.3) + Jogo.INCL * 1.28, Vector3(-19.4, 0, -0.3), 29.0, 0.9)
	await espera(1.05)
	Som.toca("toque_plastico" if j.peca("tampa") == "tampa" else "toque_metal", 0.5)
	await leva_ate([j.cx], Jogo.ESC + Vector3(0, 0, 0.8), 3.8, func(n: Node3D) -> void: # encostada na parede, boca para tras
		anda(n, Jogo.ESC + Vector3(0, 3.7, 1.7), 0.28, Vector3(-0.75, 0, 0))
		await espera(0.28)
		anda(n, Jogo.ESC + Vector3(0, 3.36, -1.05), 0.25, Vector3(-1.15, 0, 0))
		await espera(0.25); Som.toca("assenta", 1.0); Som.toca("toque_metal", 0.5))
	await leva_ate([j.tampa], Jogo.ESC + Vector3(0, 0, 0.8), 3.8, func(n: Node3D) -> void: # a tampa se apoia nela
		anda(n, Jogo.ESC + Vector3(0, 6.2, 1.6), 0.28, Vector3(1.0, 0, 0))
		await espera(0.28)
		anda(n, Jogo.ESC + Vector3(0, 5.90, 0.34), 0.22, Vector3(1.10, 0, 0))
		await espera(0.22); Som.toca("assenta", 0.9); Som.toca("toque_metal", 0.4, 1.2))
	if pote: # o pano molhado fica estendido e vira a cama do pote
		await leva_ate([pote], pn.position, 1.6, func(n: Node3D) -> void:
			arco(n, Vector3(pn.position.x, do_pote().pano, pn.position.z), 0.45, Vector3(PI, 0, 0), 1.0) # vira no alto: a boca nao raspa no balcao
			await espera(0.45); Som.toca("pote", 0.7); Som.toca("toque_mole", 0.6))
	await espera(0.5)
	# noite: apaga a luz
	j.olha(Vector3(0.0, 9.4, 14.0), Vector3(-1.0, 7.9, -8), 47.0, 1.8)
	var t := j.create_tween()
	t.tween_method(j.hora, 0.76, 1.0, 2.0)
	j.casa.acende(1.0, 1.6)
	var fio := j.casa.cordao
	var bola: MeshInstance3D = fio.get_node("bola")
	var alto := fio.position.y
	var pz := fio.position.z
	Som.laco("amb_passaros", 0.0); Som.laco("noite", 0.9); Som.laco("amb_mar", 0.5)
	await espera(1.9)
	await antes_da_luz()
	j.hud.mostra("LUZ")
	while true:
		guia(bola, bola.global_position, bola.global_position + Vector3(0, -2.6, 0))
		await pega([bola], 0.4)
		var y0 := m.plano_z(pz).y
		var p := 0.0
		var quer := 0.0
		while m.segura and p < 0.95:
			var dt: float = await quadro
			quer = clampf((y0 - m.plano_z(pz).y) / 1.6, 0.0, 1.0)
			p = lerpf(p, quer, 1.0 - exp(-dt * 12.0))
			fio.position.y = alto - p * 0.9
		var valeu := quer > 0.5 # vale o puxao da mao: a cordinha ainda corre atras dela
		if valeu and p < 0.95:
			j.create_tween().tween_property(fio, "position:y", alto - 0.9, 0.10 * (1.0 - p))
			await espera(0.10 * (1.0 - p))
		j.create_tween().tween_property(fio, "position:y", alto, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		if valeu: break
	Som.toca("interruptor", 1.0); m.treme(0.4, 0.04)
	j.casa.acende(0.0, 0.12)
	j.hud.mostra("")
	await espera(0.9)
	Som.tema("tema_fim")
	await espera(2.4)
func antes_da_luz() -> void: pass ## a ultima coisa do dia, com a cozinha ja escura
const LAJE := Vector3(3.58, 4.0, -6.40) ## o peitoril: a face de baixo, a de cima e a beirada da frente
const VIZINHO := 2.0 ## do meio do barco ao meio do vidro: no peitoril cabem os dois, lado a lado
## o que ela trouxe ganha um lugar no peitoril, onde a mao quiser, menos onde o outro ja mora. Devolve o x em que ficou.
## q = casa (onde espera, no balcao), gira, z (em cima do peitoril), frente (diante dele), meia (metade da profundidade), alto, pontas (ate onde vai),
## outro (x de quem ja mora la), alca (altura do meio), mao (quanto a mao segura acima da base), pende, pega/volta/pousa = [[som, volume, tom]]
func no_peitoril(o: Node3D, q: Dictionary) -> float:
	var toca := func(l: Array, em := Vector3.INF) -> void:
		for x: Array in l: Som.toca_em(x[0], 0.0 if em == Vector3.INF else j.lado(em), x[1], x[2])
	j.fis.tira(o)
	var mira := Vector3.ZERO ## para onde a mao apontava ao soltar
	while true:
		guia(o, o.position + Vector3(0, q.alca, 0), Vector3(ao_lado(-2.5, -2.5, q), LAJE.y + q.alca + 0.9, q.z))
		await pega([o], 0.4)
		toca.call(q.pega)
		m.treme(0.12, 0.03)
		while m.segura:
			var dt: float = await quadro
			var k := 1.0 - exp(-dt * 13.0)
			var a := o.position
			mira = m.plano_z(LAJE.z)
			var fica := ao_lado(mira.x, a.x, q)
			var sobe := smoothstep(LAJE.y - 0.1, LAJE.y + 0.35, a.y) # sobe pela frente do peitoril e so entao passa por cima
			var al := Vector3(fica, clampf(mira.y - q.mao, 0.0, 9.0), lerpf(q.frente, q.z, sobe))
			if absf(a.x - q.outro) < VIZINHO - 0.06 or (a.x > q.outro) != (fica > q.outro): # para trocar de lado, sai do peitoril e da a volta pela frente do outro
				al.z = q.frente
				if sobe > 0.0 and a.z < q.frente - 0.12: al.x = a.x
			var p := a.lerp(al, k)
			if p.z - q.meia < LAJE.z: p.y = maxf(p.y, LAJE.y) if a.y >= LAJE.y - 0.01 else minf(p.y, maxf(a.y, LAJE.x - 0.04 - q.alto)) # nem por dentro da laje, nem para dentro dela
			o.rotation.z = lerpf(o.rotation.z, clampf((al.x - a.x) * -q.pende, -0.2, 0.2), 1.0 - exp(-dt * 8.0))
			o.position = p
		if mira.y > LAJE.y: break
		if o.position.z < q.frente - 0.1: anda(o, Vector3(o.position.x, o.position.y, q.frente), 0.14); await espera(0.14)
		var s := 0.22 + 0.05 * o.position.distance_to(q.casa) # desce pela frente e so entao entra embaixo do peitoril
		anda(o, Vector3(q.casa.x, 0.35, q.frente), s, Vector3(0, q.gira, 0)); await espera(s)
		arco(o, q.casa, 0.24, null, 0.0); await espera(0.24)
		toca.call(q.volta, q.casa)
	j.guia = {}
	var fim_ := Vector3(ao_lado(mira.x, o.position.x, q), LAJE.y, q.z)
	if o.position.y < LAJE.y and o.position.z < q.frente - 0.1: anda(o, Vector3(o.position.x, o.position.y, q.frente), 0.14); await espera(0.14) # solto depressa, ainda embaixo do peitoril: primeiro sai para a frente
	if o.position.y < LAJE.y or absf(o.position.x - fim_.x) > 0.1: # ainda embaixo, ou diante do outro: primeiro o lugar, depois para dentro
		var s := 0.16 + 0.10 * absf(o.position.x - fim_.x)
		anda(o, Vector3(fim_.x, maxf(o.position.y, LAJE.y + 0.45), q.frente), s); await espera(s)
	arco(o, fim_, 0.36, Vector3(0, 0.12, 0), 0.25)
	await espera(0.36)
	toca.call(q.pousa, fim_)
	j.hud.mostra("")
	return fim_.x
func ao_lado(x: float, estava: float, q: Dictionary) -> float: ## o lugar mais perto de x em que nao se encosta no outro
	x = clampf(x, q.pontas.x, q.pontas.y)
	if absf(x - q.outro) >= VIZINHO: return x
	var direita: bool = x > q.outro if absf(x - q.outro) > 0.6 else estava > q.outro # no meio, fica do lado em que ja esta
	if direita and q.outro + VIZINHO > q.pontas.y: direita = false
	elif not direita and q.outro - VIZINHO < q.pontas.x: direita = true
	return q.outro + (VIZINHO if direita else -VIZINHO)
func fim() -> void:
	Plataforma.conquista(j.fase.conquista)
	if int(Salvo.dados.feijao) in [1, 2] and int(j.fase.id) != 3: Salvo.dados.feijao = int(Salvo.dados.feijao) + 1; Salvo.grava() # o broto no peitoril cresce um pouco por dia
	j.hud.mostra("FIM")
	if j.arg.has("robo") and not j.arg.has("menu"):
		print("ROBO TERMINOU A FASE")
		if not OS.has_feature("web"): await espera(3.0); get_tree().quit(0); return
	await j.hud.boa_noite()
# ---------------------------------------------------------------- retomar de uma etapa salva
func refaz() -> void: ## tudo o que se prepara de manha, ja pronto sobre o balcao
	bolachas()
	for i in 4:
		var p := no_prato(i)
		nova("estrela", poe("estrela", p), 2, 2, 1, p)
	pote = faz_pote(Vector3(-5.1, 0, -3.7), true)
	nova("iogurte", pote, 4, 4, 3, pote.position)
	garrafa = faz_garrafa(GARRAFA, true)
	var b := Banana.new(0, 9, false)
	j.add_child(b); b.position = Vector3(-7.2, 0.3, 0.5)
	var d := nova("banana", b, 9, 3, 2, b.position); d.ini = 0; d.fim = 9
	faca = mesa.get("faca")
static func medidas(d: Dictionary) -> Dictionary: return {"id": d.id, "w": d.w, "h": d.h, "alt": d.alt, "fragil": d.fragil, "classe": d.classe, "tipo": d.tipo}
func resolve_tudo() -> Dictionary: return grade.resolve(pecas.map(medidas))
func meio_corte(d: Dictionary) -> int: return int(j.alim[d.tipo].segmentos + 1) / 2 ## por onde dividir a comida de um salvo antigo, que nao guardava a arrumacao
func arruma(n: int) -> void:
	Som.ligado = false
	for t: Trava in j.travas: t.abre(true)
	j.tampa.rotation.x = -1.90
	if n == 1: return
	refaz()
	if n == 2:
		for x in pecas: j.fis.larga(x.no)
		return
	var r := {}
	var g0 := _guardada()
	var d: Dictionary = pecas.filter(func(x: Dictionary) -> bool: return x.has("ini"))[0] # a que se divide, ainda inteira
	if g0.is_empty(): # salvo de antes de o jogo guardar a arrumacao
		parte(d, meio_corte(d), false)
		r = resolve_tudo()
	else:
		pecas.erase(d); (d.no as Node3D).queue_free()
		for q: Dictionary in g0:
			var livre := pecas.filter(func(x: Dictionary) -> bool: return x.tipo == q.tipo and not r.has(x.id))
			if tem_segmentos(q.tipo):
				var nb := pedaco(q.tipo, q.ini, q.fim)
				j.add_child(nb)
				var e := nova(q.tipo, nb, q.forma.x, q.forma.y, q.forma.z, Vector3.ZERO)
				e.ini = q.ini; e.fim = q.fim
				livre = [e]
			r[livre[0].id] = q
	for x in pecas:
		if not r.has(x.id): continue # ficou de fora, e ninguem reclamou
		x.rot = r[x.id].rot; x.espera = Vector3(-7.2, 0, 1.0)
		(x.no as Node3D).rotation.y = -x.rot * PI / 2
	pecas.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return r.get(x.id, {"base": 99}).base < r.get(y.id, {"base": 99}).base)
	for x in pecas:
		if r.has(x.id): poe_na(x, r[x.id], true)
	if n == 3: return
	j.fis.tira(tabua); tabua.queue_free()
	var g := novo_guardanapo()
	var mi := miolo()
	g.embrulha(mi.no, mi.y, mi.get("escala", 1.0))
	g.dobras = g.vincos()
	g.refaz(); j.add_child(g); g.position = Vector3(-7.4, 0, -4.0); trouxa = g
	poe(mi.no, g.trouxa.em, 0.0, g).scale = Vector3.ONE * mi.get("escala", 1.0); _laco(g)
	if n >= 5:
		for x: Node3D in [j.base, j.tampa_m]: j.fis.tira(x)
		for d2 in pecas: j.fis.tira(d2.no)
		j.tampa.rotation.x = 0
		for t: Trava in j.travas: t.fecha()
	if n >= 7 and Salvo.dados.bilhete:
		var im := Salvo.le_imagem(nome_bilhete())
		if im:
			bilhete = bilhete_no(im); j.tampa.add_child(bilhete); bilhete.scale = Vector3.ONE * 0.36; bilhete.position = Vector3(1.6, 0.56, 3.4)
	if n >= 8:
		for x: Array in [[garrafa, "garrafa"], [trouxa, "trouxa"], [j.cx, "lancheira"]]:
			(x[0] as Node3D).position = j.mochila.position + (j.mochila.lugar(x[1])[0] as Vector3); (x[0] as Node3D).rotation = j.mochila.lugar(x[1])[1]
		j.mochila.passa(garrafa)
		boca(false)
	if n >= 9: j.hora(0.76); ela_volta()
	if n == 9: j.set_meta("sobras", await monta_sobras())
	if n >= 10:
		(j.cartoes.no[j.cartoes.resposta()] as Node3D).visible = true
		j.cx.position = Vector3.ZERO; j.cx.rotation = Vector3.ZERO
		for t: Trava in j.travas: t.abre(true)
		j.tampa.rotation.x = -1.90
		j.set_meta("sobras", await monta_sobras())
		bowl.position = Vector3(-7.4, 0, 0.6)
		j.corpos()
	if n >= 11:
		for x: Node3D in j.get_meta("sobras"): x.queue_free()
		for x in j.cx.get_children():
			if x.has_meta("migalha"): x.queue_free()
		if pote: pote.reparent(j)
		j.tampa.reparent(j)
		for x: MeshInstance3D in lavadas():
			var ma: Mascara = x.get_meta("masc")
			ma.tudo(0, 0.0); ma.tudo(3, 0.0); ma.tudo(2, 0.9); ma.manda()
		j.cx.position = Jogo.ESC + Vector3(0, 0.62, 0)
		j.tampa.position = Jogo.ESC + Vector3(0, 2.36, 3.0); j.tampa.rotation = Vector3(-PI, 0, 0)
		bowl.position = Vector3(-10.6, 0, -4.9)
		if pote: pote.position = do_pote().seca
## para o robo vigiar: objetos da bancada que por ora so se mexem por animacao
func sem_corpo() -> Array: return ([pote, garrafa, mesa.get("banana")] + mesa.get("fatias", [])).filter(func(n: Variant) -> bool: return is_instance_valid(n) and not j.fis.tem(n))
## o que mais este dia desenha, alem das pecas de arte: passa uma vez pela tela de abertura para nada ser compilado no meio de um gesto
func aquece() -> Array[Callable]: return [func() -> Node3D: return Banana.new(), Carga._com.bind("encaixe", "estrela"), func() -> Node3D: return Papelaria.cartao(j.cartoes.resposta())]
## no navegador o som so acorda depois de um toque
func toque_inicial() -> void:
	j.vai("abrir", 0.0)
	Som.liga()
	if j.arg.get("etapa", str(int(Salvo.dados.etapa))).to_int() >= 9: Som.laco("amb_passaros", 0.2); Som.laco("noite", 0.3)
