class_name Cartoes extends Node3D
## A porta da geladeira conta a historia: os cartoes que a filha da. Cada lancheira tem um pedido, que mostra sem dizer
## o jeito de que ela gosta, e uma resposta, onde ela cola as estrelas. O ultimo cartao so vem com todas elas.
const Z := -6.735 ## face da porta
const FOLHA := Vector2(5.0, 3.8)
const VISTA := [Vector3(-13.3, 9.5, 6.0), Vector3(-13.3, 9.15, -8.0), 40.0]
const LUGAR := { # centro na porta, giro, tamanho em relacao a folha, ima. O numero e a vez da lancheira em Gostos: cada dia tem as suas tres
	"pedido_0": [Vector2(-15.9, 12.15), 0.045, 0.50, "ad_caju"],
	"pedido_1": [Vector2(-13.25, 12.30), -0.030, 0.50, "ad_peixe"],
	"pedido_2": [Vector2(-10.65, 12.12), 0.025, 0.50, "ad_concha"],
	"volta_0": [Vector2(-15.85, 9.70), -0.030, 0.50, "bottom_c"],
	"volta_1": [Vector2(-13.25, 9.85), 0.035, 0.50, "bottom_b"],
	"volta_2": [Vector2(-10.65, 9.68), -0.020, 0.50, "ad_flor"],
	"tudo": [Vector2(-12.05, 6.90), 0.030, 0.66, "ad_coracao"]}
const PILHA := [Vector2(-10.15, 7.35), 0.31] ## os cartoes dos outros dias, um sobre o outro num ima so
const MAO := [Vector2(-10.15, 5.35), 0.05, 0.46] ## embaixo da pilha, a mao de papel aberta: desde o dia da festa
const VAGA := [-0.75, 0.35, 1.45] ## onde ficam as tres estrelas, no pe da folha
var j: Jogo
var no := {} ## nome -> folha. O nome leva o dia: pedido_tres no primeiro, pedido_2_tres no segundo
var ima := {}
var _lug := {} ## nome -> lugar na porta
func _init(jogo: Jogo) -> void: j = jogo
func _ready() -> void:
	var d := Salvo.dados
	var guardados := _guardados()
	for v: String in LUGAR:
		var n := nome(v)
		_lug[n] = LUGAR[v]
		if v == "tudo" and (fase() > 1 or not guardados.is_empty()): _lug[n] = [Vector2(-12.65, 6.90), 0.030, 0.66, LUGAR[v][3]] # abre espaco para a pilha
		var c := Papelaria.cartao(n)
		add_child(c)
		c.name = n; c.transform = _casa(n)
		c.set_meta("som", "papel"); c.set_meta("lembra", n.to_upper()); c.set_meta("parado", true)
		no[n] = c
		var t := 0.62 if (_lug[n][3] as String).begins_with("bottom") else 0.80
		var i := Pecas.placa(load("res://arte/%s.png" % _lug[n][3]), Vector2(t, t))
		add_child(i)
		i.rotation.x = PI / 2; i.position = _prende(n)
		i.set_meta("som", "iman"); i.set_meta("lembra", "L_IMA")
		ima[n] = i
		c.visible = false
		if n.begins_with("volta"):
			_vagas(c, n.trim_prefix("volta_"))
			c.visible = (d.voltas as Dictionary).has(n.trim_prefix("volta_"))
		elif n.begins_with("pedido"): c.visible = n.trim_prefix("pedido_") in d.pedidos or n == pedido()
		else: c.visible = d.get(n, false)
		j.brinq.append(i); j.brinq.append(c)
	if not guardados.is_empty(): _pilha(guardados.slice(-3))
	if int(d.mao) > 0 and (fase() != 6 or int(d.etapa) >= 10):
		var ma := MaoDePapel.new(false, 0.2 if int(d.mao) == 1 else 1.0)
		ma.escreve(int(d.mao) == 2)
		add_child(ma)
		ma.transform = _casa_da_mao()
		_ima_da_mao(ma)
func fase() -> int: return int(j.fase.id)
func nome(v: String) -> String: ## o cartao daquela vaga da porta, neste dia
	if v == "tudo": return v if fase() == 1 else "tudo_%d" % fase()
	return v.get_slice("_", 0) + "_" + str(Gostos.da_fase(fase())[int(v.get_slice("_", 1))])
func qual() -> String: return Salvo.chave(Salvo.caixa(fase(), j.arg.get("lancheira", "")), fase())
## os desenhos dos outros dias ficam guardados na porta, um por cima do outro
func _guardados() -> Array[String]:
	var l: Array[String] = []
	for f in range(1, Salvo.FASES + 1):
		if f == fase(): continue
		for k: String in Gostos.da_fase(f):
			if (Salvo.dados.voltas as Dictionary).has(k): l.append("volta_" + k)
		if Salvo.dados.get("tudo" if f == 1 else "tudo_%d" % f, false): l.append("tudo" if f == 1 else "tudo_%d" % f)
	return l
func _pilha(l: Array[String]) -> void:
	var o := Node3D.new()
	add_child(o)
	o.name = "pilha"
	for i in l.size():
		var c := Papelaria.cartao(l[i])
		o.add_child(c)
		c.transform = Transform3D(Basis(Vector3.BACK, [0.10, -0.07, 0.03][i + 3 - l.size()]) * Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3.ONE * (PILHA[1] as float)), Vector3(PILHA[0].x + [0.07, -0.05, 0.0][i + 3 - l.size()], PILHA[0].y, Z + 0.012 * i))
	var im := Pecas.placa(load("res://arte/ad_sol.png"), Vector2(0.66, 0.66))
	o.add_child(im)
	im.rotation.x = PI / 2; im.position = Vector3(PILHA[0].x, PILHA[0].y + FOLHA.y * 0.5 * (PILHA[1] as float) - 0.06, Z + 0.13)
	o.set_meta("som", "papel"); o.set_meta("lembra", "L_PILHA"); o.set_meta("parado", true)
	j.brinq.append(o)
func pedido() -> String: return "pedido_" + qual()
func resposta() -> String: return "volta_" + qual()
func novo() -> bool: return not qual() in Salvo.dados.pedidos ## o pedido de hoje ainda nao foi lido
func _casa(n: String) -> Transform3D:
	var l: Array = _lug[n]
	return Transform3D(Basis(Vector3.BACK, l[1]) * Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3.ONE * l[2]), Vector3(l[0].x, l[0].y, Z))
func _prende(n: String) -> Vector3: ## o ima segura a folha pelo meio de cima
	var l: Array = _lug[n]
	var p: Vector2 = l[0] + Vector2(0.0, FOLHA.y * 0.5 * l[2] - 0.10).rotated(l[1])
	return Vector3(p.x, p.y, Z + 0.10)
# ---------------------------------------------------------------- estrelas
func _vagas(c: Node3D, l: String) -> void:
	for i in 3:
		var v := Pecas.placa(load("res://arte/estrela_lapis.png"), Vector2(0.92, 0.92))
		c.add_child(v)
		v.position = _vaga(i); v.rotation.y = [0.10, -0.06, 0.13][i]
		v.name = "vaga%d" % i
		if Gostos.DE[l][i] in Salvo.estrelas(l): _poe_estrela(c, i)
func _vaga(i: int) -> Vector3: return Vector3(VAGA[i], 0.055, 1.50)
func _poe_estrela(c: Node3D, i: int) -> MeshInstance3D:
	var e := Pecas.placa(load("res://arte/ad_estrela.png"), Vector2(1.16, 1.16))
	c.add_child(e)
	e.position = _vaga(i) + Vector3(0, 0.03, 0); e.rotation.y = [0.16, -0.12, 0.08][i]
	(c.get_node("vaga%d" % i) as Node3D).visible = false
	return e
## o cartao de hoje vem dentro da lancheira, com a cor que ela levou. Repetindo a lancheira, e o mesmo cartao que volta
func chega() -> MeshInstance3D:
	var c: MeshInstance3D = no[resposta()]
	(c.material_override as ShaderMaterial).set_shader_parameter("area_cor", Papelaria.giz_de(int(Salvo.dados.cor)))
	c.reparent(j.cx, false); c.visible = true
	c.transform = Transform3D(Basis(Vector3.UP, 0.16).scaled(Vector3.ONE * 0.52), Vector3(0.5, 1.30, 0.0))
	return c
func _casa_da_mao() -> Transform3D: return Transform3D(Basis(Vector3.BACK, MAO[1]) * Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3.ONE * (MAO[2] as float)), Vector3(MAO[0].x, MAO[0].y, Z + 0.01))
func _ima_da_mao(ma: MaoDePapel) -> void:
	var i := Pecas.placa(load("res://arte/bottom_b.png"), Vector2(0.46, 0.46))
	add_child(i)
	var p: Vector2 = MAO[0] + (Vector2(0.40, 1.74) * (MAO[2] as float)).rotated(MAO[1]) # na ponta do dedo do meio: a palma tem o endereco
	i.rotation.x = PI / 2; i.position = Vector3(p.x, p.y, Z + 0.09)
	i.set_meta("som", "iman"); i.set_meta("lembra", "L_IMA")
	ma.set_meta("som", "papel"); ma.set_meta("lembra", "L_MAO_ABERTA" if int(Salvo.dados.mao) == 1 else "L_MAO_BORRADA"); ma.set_meta("parado", true)
	j.brinq.append(i); j.brinq.append(ma)
func prende_mao(ma: MaoDePapel) -> void: ## o endereco da Bia fica onde da para ver
	ma.reparent(self)
	await voa(ma, _casa_da_mao(), 0.8)
	Som.toca_em("iman", j.lado(ma.global_position), 0.8)
	_ima_da_mao(ma)
## a mao abriu o papel: ela conta o que desenhou e cola as estrelas
func conta(c: Node3D) -> void:
	c.reparent(self)
	await voa(c, perto(), 0.7)
	if not (Salvo.dados.voltas as Dictionary).has(qual()): await le(c)
	await premia()
## ela cola, uma por uma, as estrelas que esta lancheira ganhou hoje
func premia() -> void:
	var l := qual()
	var c: Node3D = no[resposta()]
	var ja: Array = Salvo.estrelas(l)
	var hoje: Array = ["mandou"] + (Salvo.dados.gostos as Array)
	var n := 0
	for i in 3:
		var g: String = Gostos.DE[l][i]
		if g in ja or not g in hoje: continue
		ja.append(g)
		var e := _poe_estrela(c, i)
		var b := e.transform
		var a := Transform3D(Basis(Vector3.UP, 1.6).scaled(Vector3.ONE * 1.25), Vector3(3.4, 1.2, 2.6)) # entra pelo canto de baixo, por cima da folha
		e.transform = a
		Som.toca("descola", 0.9)
		var t := j.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		t.tween_method(func(x: float) -> void: e.transform = a.interpolate_with(b, x), 0.0, 1.0, 0.55)
		await t.finished
		Som.toca("cola", 1.0); Som.nota([0, 2, 4][i], 0.9); j.mao.treme(0.3, 0.06)
		j.quica(e, 0.25)
		j.hud.fala("G_" + g.to_upper())
		n += 1
		await _calma(2.6)
	Salvo.dados.estrelas[l] = ja
	Salvo.grava()
	if ja.size() < 3 or n == 0: # o que ainda falta, ou o elogio de quem ja tem as tres
		j.hud.fala("FALTA" if ja.size() < 3 else "G_COMPLETA")
		await _calma(2.4)
	j.hud.fala("")
	if ja.size() == 3: Plataforma.conquista("GOSTOU_" + l.to_upper())
## um tempo para ler; um clique encurta
func _calma(s: float) -> void:
	var t := 0.0
	while t < s:
		t += await j.etapas.quadro
		if t > 0.35 and j.mao.apertou and not j.hud.ocupado(): j.mao.larga(); break
# ---------------------------------------------------------------- ver de perto
func perto() -> Transform3D: ## na frente da camera, um pouco acima do meio: a folha ocupa 64% da altura da tela
	var d := FOLHA.y / (0.64 * 2.0 * tan(deg_to_rad(j.cam.fov) / 2.0))
	return j.cam.global_transform * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, FOLHA.y * 0.115, -d))
func voa(c: Node3D, b: Transform3D, s: float) -> void:
	var a := c.global_transform
	var t := j.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_method(func(x: float) -> void: c.global_transform = a.interpolate_with(b, x), 0.0, 1.0, s)
	await t.finished
func le(c: Node3D) -> void: ## o que ela ditou, ate o proximo clique
	j.hud.fala(c.name.to_upper())
	while j.mao.segura: await j.etapas.quadro
	j.guia = {"no": c, "de": c.global_position}
	var t := 0.0
	while true:
		t += await j.etapas.quadro
		if t > 0.4 and j.mao.apertou and not j.hud.ocupado(): break
	j.mao.larga()
	j.guia = {}
	j.hud.fala("")
func abre(n: String) -> void:
	var c: Node3D = no[n]
	Som.toca("iman", 0.5, 1.15); Som.toca("papel", 0.9)
	await voa(c, perto(), 0.6)
	await le(c)
	Som.toca("papel", 0.7)
	await voa(c, _casa(n), 0.5)
	Som.toca("iman", 0.8)
	if n == pedido() and novo(): (Salvo.dados.pedidos as Array).append(qual()); Salvo.grava()
## a mao para na frente da geladeira. No comeco do dia, so sai depois de ver o desenho novo
func visita(obriga := false) -> void:
	var h := j.hud
	var antes := [h._chave, h.pronto.visible, h.desfaz.visible, h.pronto.text, j.guia, h.gela.visible, h._itens]
	h.pronto.visible = false; h.desfaz.visible = false; h.gela.visible = false
	j.guia = {}
	var daqui := j.olhar.duplicate()
	j.olha(VISTA[0], VISTA[1], VISTA[2], 2.2 if obriga else 1.2)
	h.mostra("CARTAO_NOVO" if obriga else "CARTOES")
	await j.etapas.espera(2.0 if obriga else 1.1)
	if not obriga: h.pronto.text = tr("VOLTAR_BANCADA"); h.pronto.visible = true
	h.clicou = false
	var falta := [pedido()] if obriga else no.keys().filter(func(n: String) -> bool: return no[n].visible)
	while not h.clicou:
		if falta.is_empty(): j.guia = {"botao": true}
		else: j.guia = {"no": no[falta[0]], "de": (no[falta[0]] as Node3D).global_position}
		await j.etapas.quadro
		if not j.mao.apertou or h.ocupado(): continue
		var c := j.escolhe(no.values().filter(func(x: Node3D) -> bool: return x.visible), 0.0)
		if c == null: j.brinca(); continue
		j.mao.larga()
		h.pronto.visible = false; h.mostra("")
		await abre(c.name)
		falta.erase(String(c.name))
		if obriga and c.name == pedido(): break
		h.pronto.visible = not obriga
	h.clicou = false; h.quer_geladeira = false; h.gela.visible = antes[5]
	h.pronto.text = antes[3]; h.pronto.visible = antes[1]; h.desfaz.visible = antes[2]
	if obriga: return
	h.mostra(antes[0], antes[6]); j.guia = antes[4]
	j.olha(daqui[0], daqui[1], daqui[2], 1.1) # para o ponto exato de antes: nem toda camera tem nome (na escolha do que lavar, as pecas ficavam fora da tela)
	await j.etapas.espera(0.9)
## o cartao que veio na lancheira vai para a porta, ja com as estrelas: a mao so precisa prender com o ima
func prende() -> void:
	var n := resposta()
	var c: Node3D = no[n]
	var i: Node3D = ima[n]
	var casa := _prende(n)
	var m := j.mao
	var canto := Vector3(_lug[n][0].x + (-1.9 if _lug[n][0].x > -13.3 else 1.9), 7.4, casa.z)
	j.etapas.anda(i, canto, 0.6)
	j.olha(VISTA[0], VISTA[1], VISTA[2], 1.3)
	j.hud.mostra("GELADEIRA")
	await voa(c, _casa(n), 1.3)
	while true:
		j.etapas.guia(i, i.position, casa)
		await j.etapas.pega([i], 0.3)
		Som.toca("unha", 1.0)
		var em := i.position ## onde a mao soltou: vale isto, e nao onde o ima, que vem atras, ja chegou
		while m.segura:
			var dt: float = await j.etapas.quadro
			em = m.plano_z(Z + 0.16)
			i.position = i.position.lerp(em, 1.0 - exp(-dt * 16.0))
			i.rotation.y = sin(Time.get_ticks_msec() * 0.01) * 0.1
		var q := Vector2(em.x, em.y) - (_lug[n][0] as Vector2)
		if absf(q.x) < FOLHA.x * 0.30 and absf(q.y) < FOLHA.y * 0.34: break
		Som.toca("iman", 0.5)
	i.rotation.y = 0.0
	j.etapas.anda(i, casa, 0.10)
	await j.etapas.espera(0.10)
	Som.toca("iman", 1.0); m.treme(0.4, 0.04); j.quica(i, 0.2)
	Salvo.dados.voltas[qual()] = int(Salvo.dados.cor)
	Plataforma.conquista("PRIMEIRO_DESENHO")
	j.hud.mostra("")
	await j.etapas.espera(0.8)
	if not Salvo.dados.get(nome("tudo"), false) and Salvo.todas(fase()): await ultimo()
## as nove estrelas: ela corre, volta com mais um cartao e prende sozinha
func ultimo() -> void:
	var n := nome("tudo")
	var c: Node3D = no[n]
	Som.toca("passos", 0.9)
	await j.etapas.espera(1.0)
	c.global_transform = perto() * Transform3D(Basis(Vector3.UP, 0.5), Vector3(6.5, 0, 2.5))
	c.visible = true
	Som.toca("papel", 1.0); Som.tema("tema_fim")
	await voa(c, perto(), 0.9)
	await le(c)
	await voa(c, _casa(n), 0.9)
	Som.toca("iman", 1.0); j.quica(ima[n], 0.25)
	Salvo.dados[n] = true
	Plataforma.conquista("TODAS_AS_ESTRELAS")
	Salvo.grava()
	await j.etapas.espera(1.2)
