class_name EtapasChuva extends Etapas
## O segundo dia: chove desde cedo. Sanduiche em camadas, palitinho, mexerica, e a maca seca, que nao pode encostar em nada molhado.
const TRAV := Vector3(-8.85, 0, -4.25) ## meio da travessa
const POSTOS := {"moringa": [Vector3(-16.5, 0, -3.0), 0.0, "madeira"], "pao_forma": [Vector3(-13.1, 0, -5.68), 0.06, "mole"], "pires": [Vector3(-5.2, 0, -3.95), 0.0, "plastico"],
	"garrafa_tampa": [Vector3(-14.8, 0, -0.55), 0.0, "plastico"], "meias": [Vector3(-15.2, 0.14, 4.6), 0.5, "mole"]}
const DIZ := {"moringa": "L_MORINGA", "pao_forma": "L_PAO", "meias": "L_MEIAS"}
const MESA_PAO := {"pao_a": Vector3(-8.3, 0.3, -0.95), "pao_b": Vector3(-8.3, 0.3, 1.5), "queijo": Vector3(-5.46, 0.3, -1.02), "tomate": Vector3(-5.2, 0.12, -3.95), "alface": Vector3(-5.48, 0.3, 1.46)}
const METADES := [Vector3(-8.45, 0.3, -0.85), Vector3(-5.95, 0.3, -0.85)] ## o sanduiche cortado espera no fundo da tabua
const MEXERICA := Vector3(-13.45, 0, 1.45) ## onde ela e descascada
const FORA := Vector3(-12.45, 0, 4.0) ## para onde a bola pula quando sai da casca
const ESPERA := Vector3(-2.0, 0, -6.0) ## o barco de papel espera a noite no balcao, embaixo da janela
const PEITORIL := Vector3(-2.5, 4.0, -7.08)
var palitos: Array[Palitinho] = []
var graos: Array[Node3D] = []
var camadas: Array = []
var barco: Barco
func _init(jogo: Jogo) -> void:
	super(jogo)
	casa_tira = Vector3(-7.2, 0.3, 1.55)
# ---------------------------------------------------------------- a bancada posta
func poe_mesa(n: int) -> void:
	if n >= 9: return
	for k: String in ["moringa", "pao_forma"] + (["pires"] if n < 4 else []) + (["garrafa_tampa"] if n < 2 else []): poe_coisa(k, POSTOS[k], DIZ.get(k, ""))
	if n >= 4: return
	var t := poe("travessa", TRAV)
	t.name = "travessa"; t.set_meta("som", "toque_plastico"); t.set_meta("chao", true)
	j.fis.poe(t, "plastico", 3.0, false, [[Jogo._cx(4.3, 0.08, 3.6), Transform3D(Basis.IDENTITY, Vector3(0, 0.04, 0))]])
	j.brinq.append(t); mesa["travessa"] = t
	(mesa.pires as Node3D).set_meta("chao", true)
	poe_faca(Vector3(-11.25, 0.16, 0.1))
	poe_guardanapo(Vector3(-15.2, 0, 4.6)) # com as meias em cima
	poe_coisa("meias", POSTOS.meias, DIZ.meias)
	if n >= 2: return
	for k: String in MESA_PAO:
		var r := Recheio.new(k.get_slice("_", 0), 1.0 if k.begins_with("pao") else 0.0)
		j.add_child(r)
		r.name = k; r.position = MESA_PAO[k]
		if not k.begins_with("pao"): r.set_meta("lembra", "L_" + k.to_upper())
		j.fis.poe(r, "mole", 0.4)
		mesa[k] = r
	for i in 2: palitos.append(_novo_palito(i, []))
	for i in 8:
		var q: String = ["uva", "queijo"][(i + i / 4) % 2]
		var g := Palitinho.grao(q)
		j.add_child(g)
		g.name = q; g.set_meta("tipo", q)
		var a := Pecas.limites(g)
		g.position = TRAV + Vector3(-1.23 + (i % 4) * 0.82, 0.08 - a.position.y, -1.32 + (i / 4) * 0.70); g.rotation.y = giro_do_grao(i)
		g.set_meta("casa", g.position)
		j.fis.poe(g, "mole", 0.2)
		graos.append(g)
	mesa["mexerica"] = Mexerica.new()
	j.add_child(mesa.mexerica)
	mesa.mexerica.position = MEXERICA; mesa.mexerica.set_meta("lembra", "L_MEXERICA")
	garrafa = _garrafa_dagua(faz_garrafa(Vector3(-16.3, 0, -0.3)))
	for n3: Node3D in [garrafa, mesa.mexerica]: j.fis.poe(n3, "mole" if n3 != garrafa else "plastico", 1.0)
	macas()
func _garrafa_dagua(g: Node3D) -> Node3D: ## agua, nao agua de coco: transparente, com um tico de azul
	((g.get_node("agua") as Agua).material_override as ShaderMaterial).set_shader_parameter("cor", Color(0.80, 0.93, 1.0, 0.15))
	return g
func macas() -> void:
	for i in 6:
		var p := Vector3(-10.3 + i * 1.24, 0, 3.8)
		var o := poe("maca%d" % (i % 3), p, i * 1.1)
		nova("maca", o, 2, 2, 1, p)
		j.fis.larga(o)
static func giro_do_grao(i: int) -> float: return PI / 2 + sin(i * 2.7) * 0.16 # deitados ao comprido: sobra lugar para os palitos prontos
func casa_do_palito(i: int) -> Vector3: return TRAV + Vector3(0.05, 0.08, [0.20, 1.12][i])
func _novo_palito(i: int, l: Array) -> Palitinho:
	var p := Palitinho.new(l)
	j.add_child(p)
	p.name = "palito%d" % i; p.position = casa_do_palito(i); p.set_meta("casa", p.position)
	j.fis.poe(p, "madeira", 0.3)
	return p
# ---------------------------------------------------------------- 2. preparar
func a_preparar() -> Dictionary:
	return {"sanduiche": MESA_PAO.keys().map(func(k: String) -> Node3D: return mesa[k]), "palitinho": palitos + graos, "mexerica": [mesa.mexerica], "agua": [mesa.moringa, garrafa, mesa.garrafa_tampa]}
func antes_de(_q: String) -> void: pass # cada coisa tem o seu canto do balcao
func preparar() -> void:
	await super()
	Salvo.dados.feito = {"camadas": camadas, "palitos": palitos.map(func(p: Palitinho) -> Array: return p.itens)}
## camadas: qualquer recheio, em qualquer ordem. A de cima pode sair de novo. Fechado com a outra fatia, a faca corta ao meio
func sanduiche() -> void:
	j.vai("preparo", 0.9)
	var paes: Array = [mesa.pao_a, mesa.pao_b]
	var rec: Array = [mesa.queijo, mesa.tomate, mesa.alface]
	var base: Recheio = null
	var pilha: Array[Recheio] = []
	while true:
		var fora: Array = rec.filter(func(x: Recheio) -> bool: return not x in pilha)
		var tampas: Array = paes.filter(func(x: Recheio) -> bool: return x != base)
		j.hud.mostra("RECHEIO" if pilha.is_empty() else "RECHEIO2" if not fora.is_empty() else "FECHA_PAO")
		var vez: Recheio = fora[0] if not fora.is_empty() else tampas[0]
		guia(vez, meio_de(vez), (base if base else mesa.pao_a as Node3D).position)
		var n := await pega(fora + tampas + (pilha.slice(-1) if not pilha.is_empty() else [])) as Recheio
		if n in pilha: # a de cima sai de novo
			pilha.erase(n)
			n.reparent(j)
			j.fis.poe(n, "mole", 0.4); _corpo_novo(base)
			if pilha.is_empty(): base = null
		var pao := n in paes
		var alvo: Array = [null]
		await leva(n, 1.2, func(dt: float) -> bool:
			alvo[0] = null
			for x: Recheio in ([base] if base and not pao else paes):
				if x != n and Vector2(_mira.x - x.position.x, _mira.z - x.position.z).length() < 1.45: alvo[0] = x
			var k := 1.0 - exp(-dt * 15.0)
			if not pao: n.abre(lerpf(n.aberta, 0.55 if alvo[0] else 0.0, k))
			if alvo[0]:
				var x: Recheio = alvo[0]
				ima(n, x.position + Vector3(0, Pecas.limites(x).end.y + 0.42, 0), k)
				n.rotation.y = lerp_angle(n.rotation.y, 0.0, k)
			return alvo[0] != null)
		if alvo[0] == null or pao and pilha.is_empty():
			if alvo[0]: j.hud.mostra("SEM_RECHEIO"); Som.toca("nao_cabe", 0.8)
			if not pao: n.create_tween().tween_method(n.abre, n.aberta, 0.0, 0.2)
			volta(n, MESA_PAO[n.name], "pega")
			await espera(0.25 if not alvo[0] else 0.9)
			continue
		base = alvo[0]
		await _pousa_camada(n, base)
		if pao: break
		pilha.append(n)
	camadas = pilha.map(func(x: Recheio) -> String: return x.tipo)
	for x: Recheio in rec: # o que ela nao quis volta para a geladeira
		if not x in pilha: j.fis.tira(x); some(x, x.position + Vector3(0, 0, 14), 0.8)
	for k: String in MESA_PAO: mesa.erase(k)
	await _serra(base)
func _corpo_novo(n: Node3D) -> void: ## mudou de tamanho: o corpo acompanha
	j.fis.tira(n); j.fis.poe(n, "mole", 0.6)
func _pousa_camada(n: Recheio, base: Recheio) -> void:
	j.fis.tira(n)
	var y := Pecas.limites(base).end.y
	n.reparent(base)
	var w := j.create_tween().set_parallel()
	w.tween_property(n, "position", Vector3(0, y, 0), 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	w.tween_property(n, "rotation", Vector3.ZERO, 0.10)
	if n.tipo != "pao": w.tween_method(n.abre, n.aberta, 1.0, 0.16)
	await espera(0.14)
	Som.toca("pao" if n.tipo == "pao" else n.tipo, 1.0); m.treme(0.25, 0.04)
	j.quica(base, 0.07)
	await espera(0.12)
	n.position = Vector3(0, y, 0)
	_corpo_novo(base)
	if j.fis.toca(base, base.position + Vector3(0, 0.05, 0), 0.03): # montado rente a tigela, o recheio que sobra para fora bateria nela
		pousa(base, MESA_PAO.pao_a, 0.4, 0.3)
		await espera(0.42)
		_corpo_novo(base)
## a faca vai e vem na linha do meio, desce aos poucos e solta farelo
func _serra(base: Recheio) -> void:
	j.hud.mostra("SERRA")
	var f: Node3D = mesa.faca
	var casa: Array = f.get_meta("casa")
	var topo := base.position.y + Pecas.limites(base).end.y
	var g := [0.0, 0.0, 0.0] # quanto cortou, caminho desde o ultimo som, z da ultima vez
	while g[0] < 1.0:
		guia(f, meio_de(f), base.position + Vector3(0, 0.6, 0), 2.8)
		await pega([f])
		j.fis.tira(f)
		var preso := [false]
		await leva(f, 1.7, func(dt: float) -> bool:
			var p := m.plano(topo)
			var em: bool = absf(p.x - base.position.x) < 1.25 and absf(p.z - base.position.z) < 2.4 and g[0] < 1.0
			f.rotation = f.rotation.lerp(Vector3(0.10, PI / 2, 0), 1.0 - exp(-dt * 16.0))
			if not em: preso[0] = false; return false
			var z := clampf(p.z - base.position.z, -0.95, 0.95)
			if not preso[0]: preso[0] = true; g[2] = z
			var d := absf(z - g[2]); g[2] = z
			g[0] = minf(1.0, g[0] + d * 0.26 + dt * 0.34); g[1] += d + dt * 0.25
			f.global_position = f.global_position.lerp(Vector3(base.position.x, lerpf(topo + 0.10, base.position.y + 0.05, g[0]), base.position.z + z + sin(Time.get_ticks_msec() * 0.012) * 0.06), 1.0 - exp(-dt * 24.0))
			if g[1] > 0.42:
				g[1] = 0.0; Som.toca("serra", 0.8, 0.92 + 0.2 * g[0]); m.treme(0.15, 0.03)
				migalhas(Vector3(base.position.x, topo - 0.2, base.position.z + z), 2, farelo_de("sanduiche"))
			if g[0] >= 1.0: m.larga()
			return true)
		if g[0] < 1.0: anda(f, casa[0], 0.35, casa[1]); await espera(0.36); j.fis.poe(f, "metal", 1.0)
	Som.toca("tabua", 1.0); m.treme(0.6, 0.05); Som.silencio(0.2)
	anda(f, f.global_position + Vector3(0, 1.5, 0.3), 0.16)
	var l: Array[Sanduiche] = []
	for i in 2:
		var s := Sanduiche.new(camadas)
		j.add_child(s)
		s.position = base.position + Vector3(Recheio.MEIO * [-1, 1][i], 0, 0); s.rotation.y = PI * i
		l.append(s)
	j.fis.tira(base); base.queue_free()
	await espera(0.17)
	anda(f, casa[0], 0.4, casa[1]).chain().tween_callback(func() -> void: j.fis.poe(f, "metal", 1.0))
	for i in 2: anda(l[i], l[i].position + Vector3([-0.2, 0.2][i], 0, 0), 0.18)
	Plataforma.conquista("PRIMEIRO_CORTE")
	await espera(0.24)
	var meio: Vector3 = (METADES[0] + METADES[1]) * 0.5
	j.olha(meio + Vector3(0.0, 5.6, 13.0), meio + Vector3(0, 0.55, 0), 16.5, 0.8) # de perto e mais baixo: da para ver as camadas que a mao escolheu
	for i in 2: arco(l[i], METADES[i], 0.6, Vector3(0, -PI / 2, 0), 0.5 + 0.5 * i)
	await espera(0.62)
	Som.toca("pao", 0.9)
	for i in 2:
		j.quica(l[i], 0.06)
		var d := nova("sanduiche", l[i], 3, 4, 2, METADES[i])
		d.rot = 1
		j.fis.larga(l[i])
	await espera(1.1)
## palitinho: a ponta e o cursor. Encostou, a pele cede, ploc, e o pedaco corre ate o lugar
const FURA := 0.28
var _fila: Array = [] ## [palito, pedaco], na ordem em que foram espetados
func palitinho() -> void:
	j.vai("travessa", 0.9)
	j.hud.desfaz.text = tr("DESFAZ_PALITO")
	_fila.clear()
	while true:
		var faltam: Array = palitos.filter(func(p: Palitinho) -> bool: return p.nos.size() < Palitinho.CABE)
		if faltam.is_empty(): break
		await _junta_graos()
		j.hud.mostra("ESPETA" if _fila.size() < 2 else "ESPETA2")
		j.hud.desfaz.visible = not _fila.is_empty()
		var vez: Palitinho = faltam[0] if (faltam[0] as Palitinho).nos.size() > 0 or faltam.size() < 2 or (faltam[1] as Palitinho).nos.is_empty() else faltam[1]
		var livres: Array = graos.filter(func(g: Node3D) -> bool: return not g.has_meta("no_palito"))
		guia(vez, meio_de(vez), livres[0].global_position + Vector3(0, 0.3, 0), 0.7)
		var n: Node3D = _pego if is_instance_valid(_pego) and _pego in faltam and m.segura else null
		_pego = null
		while n == null:
			await quadro
			_resgata(faltam)
			if (m.desfaz or pediu_desfazer) and not _fila.is_empty(): break
			if not m.apertou or j.hud.ocupado(): continue
			n = j.escolhe(faltam, 0.16)
			if n == null: j.brinca()
		pediu_desfazer = false
		j.guia = {}
		if n: await _espeta(n)
		else: _tira_do_palito()
	j.hud.desfaz.visible = false
	graos.clear()
	await espera(0.45)
	for p in palitos: nova("palitinho", p, 6, 2, 2, p.get_meta("casa"))
	for i: int in [0, 2]: Som.nota(i, 0.6); j.quica(palitos[i / 2], 0.10); await espera(0.16)
	await espera(0.3)
const TRAVESSA := Rect2(-10.75, -5.75, 3.8, 3.2)
func _junta_graos() -> void: ## um esbarrao jogou uva ou queijo para fora da travessa? Eles pulam de volta: a ponta so alcanca ali
	var algum := false
	for g in graos:
		if g.has_meta("no_palito") or g.global_position.y < 0.7 and TRAVESSA.grow(0.25).has_point(Vector2(g.position.x, g.position.z)): continue
		algum = true
		Som.toca_em("pega", j.lado(g.position), 0.5, 1.2)
		pousa(g, g.get_meta("casa"), 1.0, 0.36, TRAVESSA)
		await espera(0.10)
	if algum: await espera(0.45)
func _na_travessa(p: Vector3) -> Vector3: return Vector3(clampf(p.x, TRAV.x - 2.5, TRAV.x + 2.4), p.y, clampf(p.z, TRAV.z - 1.9, TRAV.z + 2.0))
func _espeta(n: Palitinho) -> void:
	if n.has_meta("tw") and (n.get_meta("tw") as Tween).is_valid(): (n.get_meta("tw") as Tween).kill()
	j.fis.tira(n) # a ponta entra nos pedacos: enquanto esta na mao, ela nao empurra ninguem
	Som.toca("pega", 0.8)
	var b := Palitinho.inclina()
	var alvo: Node3D = null
	var t := 0.0
	var calma := 0.12
	while m.segura and n.nos.size() < Palitinho.CABE:
		var dt: float = await quadro
		calma = maxf(0.0, calma - dt)
		var p := _na_travessa(m.plano(0.45))
		if alvo and Vector2(alvo.position.x - p.x, alvo.position.z - p.z).length() > 0.95: # a mao foi embora antes de furar
			alvo.scale = Vector3.ONE; alvo = null
		if alvo == null and calma <= 0.0:
			var md := 0.55
			for g in graos:
				if g.has_meta("no_palito"): continue
				var d := Vector2(g.position.x - p.x, g.position.z - p.z).length()
				if d < md: md = d; alvo = g
			if alvo: t = 0.0; Som.toca("unha", 0.35, 1.3)
		var ponta := Vector3(p.x, 0.95, p.z)
		if alvo:
			t += dt
			var k := smoothstep(0.10, FURA, t) # encosta, e a pele resiste
			var topo := alvo.position.y + Pecas.limites(alvo).end.y
			alvo.scale = Vector3(1.0 + 0.09 * k, 1.0 - 0.18 * k, 1.0 + 0.09 * k)
			ponta = Vector3(alvo.position.x, topo + 0.55 * (1.0 - smoothstep(0.0, 0.10, t)) - 0.10 * k, alvo.position.z)
		n.leva_ponta(ponta, b, 1.0 - exp(-dt * (30.0 if alvo else 20.0)))
		if alvo and t >= FURA:
			Som.toca("ploc", 1.0, randf_range(0.94, 1.08) if alvo.get_meta("tipo") == "uva" else 0.82)
			Som.toca("espeta", 0.8); Som.silencio(0.2); m.treme(0.4, 0.05)
			alvo.scale = Vector3.ONE
			alvo.set_meta("no_palito", true)
			j.fis.tira(alvo)
			n.espeta(alvo, alvo.get_meta("tipo"))
			_fila.append([n, alvo])
			alvo = null; calma = 0.24
	if alvo: alvo.scale = Vector3.ONE
	if n.nos.size() >= Palitinho.CABE: m.larga(); await espera(0.25)
	_devolve_palito(n)
	await espera(0.12)
func _devolve_palito(n: Palitinho) -> void:
	arco(n, n.get_meta("casa"), 0.42, Vector3.ZERO, 0.7)
	(n.get_meta("tw") as Tween).tween_callback(func() -> void:
		j.fis.tira(n); j.fis.poe(n, "madeira", 0.3)
		Som.toca_em("palitinho", j.lado(n.position), 0.7))
func _tira_do_palito() -> void:
	var x: Array = _fila.pop_back()
	var n: Palitinho = x[0]
	var g: Node3D = n.solta()
	g.remove_meta("no_palito")
	g.reparent(j)
	n._apoia()
	Som.toca("solta_casca", 0.6, 1.3)
	pula(g, g.get_meta("casa"), 1.0, 0.34)
	(g.get_meta("tw") as Tween).tween_callback(func() -> void: g.rotation = Vector3(0, g.rotation.y, 0); j.fis.poe(g, "mole", 0.2); Som.toca_em("toque_mole", j.lado(g.position), 0.6))
	g.create_tween().tween_property(g, "rotation", Vector3(0, giro_do_grao(graos.find(g)), 0), 0.3)
	_corpo_novo(n)
	await espera(0.1)
## mexerica: puxar para fora abre a petala mais perto; rodando a mao em volta, abrem uma depois da outra
func mexerica() -> void:
	j.vai("mexerica", 0.9)
	j.hud.mostra("DESCASCA_M")
	var b: Mexerica = mesa.mexerica
	var quer: Array = b.petalas.duplicate()
	var v := 0.0
	while b.petalas.min() < 1.0:
		var vez: int = b.petalas.find(b.petalas.min())
		for i in Mexerica.PET: # termina antes a que ja comecou
			if b.petalas[i] > 0.02 and b.petalas[i] < 1.0: vez = i
		var r := Vector3(cos(Mexerica.rumo(vez)), 0, sin(Mexerica.rumo(vez)))
		guia(b, b.na_petala(vez), MEXERICA + r * 2.3 + Vector3(0, 0.8, 0), 0.5)
		await pega([b], 0.5)
		Som.toca("unha", 0.6)
		var com := -1
		while m.segura and b.petalas.min() < 1.0:
			var dt: float = await quadro
			var p := m.plano(0.8) - MEXERICA
			var d := Vector2(p.x, p.z).length()
			if com < 0 or b.petalas[com] >= 1.0: # qual petala a mao esta puxando
				com = -1
				var ma := 0.80
				for i in Mexerica.PET:
					var q := absf(angle_difference(atan2(p.z, p.x), Mexerica.rumo(i)))
					if b.petalas[i] < 1.0 and q < ma and d > 0.45: ma = q; com = i
			elif absf(angle_difference(atan2(p.z, p.x), Mexerica.rumo(com))) > 1.0 and b.petalas[com] < 0.5: com = -1
			if com >= 0: quer[com] = maxf(quer[com], clampf((d - 0.40) / 1.25, 0.0, 1.04))
			var maior := 0.0
			for i in Mexerica.PET:
				var a: float = b.petalas[i]
				if a >= 1.0 or quer[i] - a < 0.002: continue
				var x := minf(lerpf(a, quer[i], 1.0 - exp(-dt * 10.0)), a + dt * 2.6)
				maior = maxf(maior, (x - a) / maxf(dt, 0.0001))
				if x > 0.985: x = 1.0; Som.toca("solta_casca", 0.8, 0.95 + 0.05 * i); m.treme(0.3, 0.04); j.quica(b._dentro, 0.04)
				b.puxa(i, x)
			v = lerpf(v, maior, 1.0 - exp(-dt * 16.0))
			Som.laco("casca", clampf(v * 0.8, 0.0, 1.0), -1.0, 0.95 + 0.20 * clampf(v * 0.6, 0.0, 1.0))
		Som.laco("casca", 0.0); v = 0.0
	# a fruta pula para fora da casca, e a casca sai inteira
	j.fis.tira(b)
	await espera(0.15)
	var c := b.casca
	c.reparent(j); c.name = "casca"
	b.casca = null
	pula(b, FORA, 1.7, 0.5)
	var de := b._sobe
	b.create_tween().tween_method(func(x: float) -> void: b._sobe = x; b.dispoe(1.0, 1.0), de, 0.0, 0.3)
	await espera(0.52)
	Som.toca_em("gomo", j.lado(FORA), 0.9); j.quica(b, 0.08)
	j.fis.poe(b, "mole", 0.8)
	j.hud.mostra("CASCA")
	await leva_ate([c], bowl.position, 2.8, func(n: Node3D) -> void:
		pula(n, bowl.global_position + Vector3(0, 0.22 + 0.08 * aparas_na_tigela(), 0), 1.0, 0.36)
		var t := j.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
		t.tween_method(b.encolhe, 0.0, 1.0, 0.36)
		t.tween_property(n, "scale", Vector3.ONE * 0.72, 0.36)
		await espera(0.38)
		n.reparent(bowl)
		Som.toca("lixo", 0.9); j.quica(bowl, 0.03))
	await espera(0.2)
func agua() -> void:
	j.hud.mostra("MORINGA")
	j.vai("moringa", 0.9)
	await enche(mesa.moringa, {"bico": Vector3(0.80, 2.86, 0), "inc": 1.55, "boca": 2.45, "folga": 0.75, "dx": -0.10, "fundo": 0.10, "cheio": 1.62, "raio": 0.085, "grosso": 0.0, "cor": Color(0.90, 0.96, 1.0, 0.30), "som": "coco", "tom": 1.0, "dura": 4.2, "vista": "moringa", "cam": [Vector3(-0.8, 2.3, 0), Vector3(1.2, 4.0, 13.5), 32.0]})
## por fim, com a tabua livre: a bola se deita e se abre numa tira
func preparou() -> void:
	var b: Mexerica = mesa.mexerica
	mesa.erase("mexerica")
	j.vai("preparo", 0.9)
	j.fis.tira(b)
	await traz(b, casa_tira, 1.6, "gomo")
	j.hud.mostra("ABRE_GOMOS")
	var k := 0.0
	var tic := 0
	while k < 1.0:
		guia(b, meio_de(b), meio_de(b) + Vector3(3.4, 0, 0))
		await pega([b], 0.4)
		Som.toca("pega", 0.6)
		var x0 := m.plano(0.8).x
		var k0 := k
		while m.segura and k < 1.0:
			var dt: float = await quadro
			k = maxf(k, lerpf(k, clampf(k0 + absf(m.plano(0.8).x - x0) / 2.5, 0.0, 1.03), 1.0 - exp(-dt * 11.0)))
			if k > 0.985: k = 1.0
			b.dispoe(1.0 - smoothstep(0.20, 1.0, k), 1.0 - smoothstep(0.0, 0.34, k))
			if int(k * 8.0) > tic: tic = int(k * 8.0); Som.toca("gomo", 0.55, 0.92 + 0.03 * tic); m.treme(0.12, 0.03)
	b.dispoe(0.0, 0.0)
	Som.toca("solta_casca", 0.7, 1.2)
	var d := nova("mexerica", b, Mexerica.N, 2, 2, casa_tira)
	d.ini = 0; d.fim = Mexerica.N
	j.quica(b, 0.06)
	j.fis.larga(b)
	await espera(0.4)
# ---------------------------------------------------------------- 3. encaixar
func forma(tipo: String, ini := 0, fim := 0) -> Vector3i: return Grade.forma_gomos(fim - ini) if tipo == "mexerica" else super(tipo, ini, fim)
func pedaco(_tipo: String, ini: int, fim: int) -> Node3D: return Mexerica.new(ini, fim, false)
func farelo_de(tipo: String) -> Color: return Color(0.86, 0.62, 0.34) if tipo == "maca" else Color(0.95, 0.84, 0.62)
func encaixar() -> void:
	j.hud.desfaz.text = tr("DESFAZ_GOMOS")
	await super()
## um toque entre dois gomos separa a tira ali. Quem decide e a distancia que a mao andou, nunca o tempo
func toque(d: Dictionary) -> bool:
	if d.tipo != "mexerica" or d.posta or d.fim - d.ini < 2: return false
	var b: Mexerica = d.no
	var p0 := m.pos
	var k := b.vao_de(m.plano(b.global_position.y + Mexerica.ALT))
	b.destaca(k)
	Som.toca("unha", 0.4)
	while m.segura:
		if m.pos.distance_to(p0) > 11.0 or m.gira != 0: # e para levar
			if m.gira != 0: d.rot = (d.rot + m.gira + 4) % 4; Som.toca("pega", 0.9, 1.2)
			b.destaca(-1)
			return false
		await quadro
	Som.toca("gomo", 1.0); Som.toca("solta_casca", 0.5, 1.3); m.treme(0.4, 0.05)
	parte(d, k)
	Plataforma.conquista("PRIMEIRO_GOMO")
	await espera(0.12)
	return true
func molharia(d: Dictionary, q: Dictionary) -> bool: return grade._molharia(d, q.c, q.pos, q.pw, q.ph, q.base)
func poe_na(d: Dictionary, o: Dictionary, ja := false) -> void:
	await super(d, o, ja)
	ve_murchas(ja)
func sai(d: Dictionary) -> void:
	super(d)
	ve_murchas()
var _avisou := false
func ve_murchas(ja := false) -> void: ## maca que encosta em coisa molhada murcha na hora; longe dela, volta a ficar crocante
	var l: Array = Grade.murchas(pecas.filter(func(d: Dictionary) -> bool: return d.posta)).map(func(d: Dictionary) -> int: return d.id)
	var nova_ := false
	for d in pecas:
		if d.classe != Grade.CROCANTE: continue
		var v: bool = d.id in l
		if v == d.get("murcha", false): continue
		d.murcha = v
		nova_ = nova_ or v
		var s := (d.no as MeshInstance3D).material_override as ShaderMaterial
		if s == null: continue
		if ja: s.set_shader_parameter("murcha", 1.0 if v else 0.0)
		else: (d.no as Node3D).create_tween().tween_property(s, "shader_parameter/murcha", 1.0 if v else 0.0, 0.45).set_trans(Tween.TRANS_SINE)
		if not v and not ja: Som.toca("maca", 0.4, 1.2)
	if not nova_ or ja: return
	Som.toca("murcha", 0.9)
	if not _avisou: _avisou = true; j.hud.lembra("MURCHOU")
func resolve_tudo() -> Dictionary: return _resolve(pecas.map(medidas))
func _resolve(ps: Array) -> Dictionary: ## de preferencia sem molhar nada; se nao der, de qualquer jeito
	var r := grade.resolve(ps, 6000, true)
	return r if not r.is_empty() else grade.resolve(ps)
func _dica_encaixe(fal: Array, falhou: bool) -> void:
	j.hud.mostra("ENCAIXA")
	var ps: Array = fal.map(medidas)
	var r := _resolve(ps)
	var inteira: Array = fal.filter(func(d: Dictionary) -> bool: return d.tipo == "mexerica" and d.fim - d.ini == Mexerica.N)
	if not r.is_empty() and not (falhou and not inteira.is_empty()): # tentou com ela inteira e nao coube: e a hora de contar que ela se separa
		for d: Dictionary in fal:
			if r[d.id].base == 0: _guia_peca(d, r[d.id]); return # primeiro o fundo
		_guia_peca(fal[0], r[fal[0].id]); return
	# inteira ela nao cabe? Mostra onde separar
	var tiras: Array = fal.filter(func(d: Dictionary) -> bool: return d.tipo == "mexerica" and d.fim - d.ini > 1)
	tiras.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.fim - a.ini > b.fim - b.ini)
	for d: Dictionary in tiras:
		var resto: Array = ps.filter(func(x: Dictionary) -> bool: return x.id != d.id)
		var meio: int = (d.ini + d.fim) / 2
		for k: int in [meio, meio - 1, meio + 1, meio - 2]:
			if k <= d.ini or k >= d.fim: continue
			var duas: Array = [[d.ini, k], [k, d.fim]].map(func(x: Array) -> Dictionary: var f := Grade.forma_gomos(x[1] - x[0]); return {"id": -1 - x[0], "w": f.x, "h": f.y, "alt": f.z, "fragil": false, "classe": Grade.MOLHADO})
			if grade.resolve(resto + duas, 2500).is_empty(): continue
			j.hud.mostra("SEPARA")
			guia(d.no, (d.no as Mexerica).marca(k))
			j.guia["marca"] = k
			return
	var mex: Array = pecas.filter(func(x: Dictionary) -> bool: return x.posta and not grade.apoiadas(x.id))
	mex.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.w * a.h > b.w * b.h) # as macas por ultimo: sao as que menos atrapalham
	if mex.is_empty(): return
	var id: Variant = grade.culpada(ps, mex)
	var esta: Dictionary = mex[0]
	for x: Dictionary in mex:
		if x.id == id: esta = x
	j.hud.mostra("TROCA")
	guia(esta.no, meio_de(esta.no), Vector3(-9.0, 0, 1.6))
# ---------------------------------------------------------------- 4 a 7
func miolo() -> Dictionary: return {"no": "meias", "dica": "MEIAS", "y": 0.10, "som": "pano", "tom": 1.15, "saem": ["travessa", "pires"]}
func cartela_de() -> Array: return ["ad_guarda_chuva", "ad_nuvem", "ad_gota", "ad_sapo", "ad_barco", "ad_arcoiris", "ad_sol", "ad_coracao", "ad_estrela", "ad_flor", "bottom_a", "bottom_b", "bottom_c"]
func carimbos() -> Array: return ["ad_coracao", "ad_guarda_chuva", "ad_sapo", "ad_barco"]
# ---------------------------------------------------------------- 9. o dia passa
func ambiente(q: int) -> void:
	if q == 0: Som.laco("amb_passaros", 0.0)
	elif q == 1: Som.laco("amb_passaros", 0.6); Som.laco("amb_mar", 1.0)
	else: Som.laco("noite", 0.18)
func ela_foi() -> void:
	super()
	for n: Node3D in [j.casa.capa, j.casa.galocha]: n.visible = false # a capa e a galocha foram com ela
func ela_volta() -> void:
	super()
	for n: Node3D in [j.casa.capa, j.casa.galocha]: n.visible = true
func volta_bilhete() -> void: # nao veio grudado na mochila: esta la dentro, dobrado
	bilhete.queue_free(); bilhete = null
# ---------------------------------------------------------------- 10. a volta
func lancheira_volta() -> void:
	await _pinga()
	await super()
## um olhar para os ganchos antes de abrir a mochila: a capa e a galocha voltaram encharcadas
func _pinga() -> void:
	var c := j.casa.capa
	var s := c.get_active_material(0)
	if s is StandardMaterial3D: s = s.duplicate(); (s as StandardMaterial3D).roughness = 0.35; c.material_override = s # molhada, ela brilha
	for q: Array in [[Vector3(19.35, 4.9, -7.15), Vector3(0.62, 0.05, 0.36)], [Vector3(16.75, 4.9, -7.0), Vector3(0.40, 0.04, 0.27)]]: # poca na prateleira
		var o := MeshInstance3D.new()
		var e := SphereMesh.new()
		e.radius = 1.0; e.height = 1.0; e.is_hemisphere = true
		o.mesh = e; o.material_override = Liquido.mat("gota"); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		j.casa.add_child(o); o.position = q[0]; o.scale = q[1]
	var g := Gotas.new(c, _relevo_de(j.base))
	g.piso = 4.95
	j.add_child(g)
	j.olha(Vector3(18.6, 10.3, 2.2), Vector3(18.1, 8.35, -8), 46.0, 1.5)
	_passeia()
	var t := 0.0
	var falta := 0.2
	while t < 4.4:
		var dt: float = await quadro
		t += dt; falta -= dt
		if falta > 0.0: continue
		falta = randf_range(0.14, 0.50)
		g.solta_pingo(Vector3(c.position.x + randf_range(-1.05, 1.05), c.position.y - 4.50, c.position.z + randf_range(0.18, 0.42)), randf_range(0.07, 0.125))
	_passeando = false
	j.create_tween().tween_callback(g.queue_free).set_delay(1.2)
## o bilhete da manha voltou dobrado em barco, num canto livre da lancheira
func _poe_barco(s: Array) -> void:
	if is_instance_valid(barco): barco.queue_free()
	barco = Barco.new(Salvo.le_imagem(nome_bilhete()))
	barco.set_meta("som", "papel"); barco.set_meta("lembra", "L_BARCO")
	j.cx.add_child(barco)
	var l: Array[AABB] = []
	for n: Node3D in s: l.append(n.transform * Pecas.limites(n))
	var folga := -99.0
	for c: Dictionary in j.fase.compartimentos:
		for ao_longo: bool in [true, false]:
			var e := Vector2(0.95, 0.40) * Barco.TAM # metade do que ele ocupa
			if not ao_longo: e = Vector2(e.y, e.x)
			var f := Vector2(c.colunas, c.linhas) * CEL / 2.0 - e - Vector2(0.10, 0.10)
			if f.x < 0.0 or f.y < 0.0: continue
			for i in 25:
				var p := Vector2(c.x, c.z) + f * Vector2((i % 5) / 2.0 - 1.0, (i / 5) / 2.0 - 1.0)
				var d := 1.0 # mais longe que isso tanto faz
				for a in l: d = minf(d, maxf(maxf(a.position.x - p.x - e.x, p.x - e.x - a.end.x), maxf(a.position.z - p.y - e.y, p.y - e.y - a.end.z)))
				if d <= folga: continue
				folga = d
				barco.position = Vector3(p.x, 0.22, p.y); barco.rotation.y = 0.0 if ao_longo else PI / 2
func achou() -> void:
	if not is_instance_valid(barco): return
	j.vai("abrir", 1.1)
	j.hud.mostra("OLHA_BARCO")
	await espera(1.1)
	guia(barco, meio_de(barco))
	await clica([barco], 0.25)
	j.hud.mostra("")
	Som.toca("papel", 1.0)
	barco.reparent(j)
	# chega perto da camera e balanca, como se ainda houvesse agua embaixo
	var a := barco.global_transform
	var b := j.cam.global_transform * Transform3D(Basis(Vector3.RIGHT, 0.30) * Basis(Vector3.UP, 0.42) * Basis.from_scale(barco.scale), Vector3(0.0, -0.45, -1.95 / tan(deg_to_rad(j.cam.fov) / 2.0)))
	j.hud.lembra("BARCO")
	var t := 0.0
	while t < 7.0 and not (t > 1.0 and m.apertou and not j.hud.ocupado()):
		t += await quadro
		var o := b
		o.basis = b.basis * Basis(Vector3.BACK, 0.13 * sin(t * 1.9)) * Basis(Vector3.UP, 0.30 * sin(t * 0.8))
		o.origin += j.cam.global_basis.y * 0.10 * sin(t * 1.9 + 0.9)
		barco.global_transform = a.interpolate_with(o, smoothstep(0.0, 0.8, t))
	m.larga()
	Som.toca("papel", 0.7)
	arco(barco, ESPERA, 0.9, Vector3(0, 0.22, 0), 1.0)
	await espera(0.9)
	Som.toca_em("papel", j.lado(ESPERA), 0.5, 1.2)
	_barco_espera()
func _barco_espera() -> void: ## no balcao, embaixo da janela, ate a noite
	barco.position = ESPERA; barco.rotation = Vector3(0, 0.22, 0)
	j.fis.poe(barco, "mole", 0.1)
	j.brinq.append(barco)
## a ultima coisa do dia: o barco ganha um lugar no peitoril, onde a mao quiser
func antes_da_luz() -> void:
	if not is_instance_valid(barco): return
	j.fis.tira(barco)
	j.hud.mostra("BARCO_JANELA")
	var meia := 0.40 * Barco.TAM
	while true:
		guia(barco, meio_de(barco), PEITORIL + Vector3(0, 0.9, 0))
		await pega([barco], 0.4)
		Som.toca("papel", 0.7)
		m.treme(0.12, 0.03)
		while m.segura:
			var dt: float = await quadro
			var q := m.plano_z(-6.4)
			var entra_ := smoothstep(PEITORIL.y - 0.1, PEITORIL.y + 0.35, barco.position.y) # sobe pela frente do peitoril e so entao passa por cima
			var al := Vector3(clampf(q.x, -5.8, 4.2), clampf(q.y - 0.4, 0.0, 9.0), lerpf(-5.70, PEITORIL.z, entra_))
			var p := barco.position.lerp(al, 1.0 - exp(-dt * 13.0))
			if p.z - meia < -6.35: p.y = maxf(p.y, PEITORIL.y)
			barco.rotation.z = lerpf(barco.rotation.z, clampf((al.x - barco.position.x) * -0.22, -0.35, 0.35), 1.0 - exp(-dt * 8.0))
			barco.position = p
		if barco.position.y > PEITORIL.y - 0.4 and m.plano_z(-6.4).y > PEITORIL.y: break
		arco(barco, ESPERA, 0.5, Vector3(0, 0.22, 0), 0.3)
		await espera(0.5)
		Som.toca_em("papel", j.lado(ESPERA), 0.5)
	j.guia = {}
	var fim_ := Vector3(barco.position.x, PEITORIL.y, PEITORIL.z)
	if barco.position.y < PEITORIL.y + 0.4: anda(barco, Vector3(fim_.x, PEITORIL.y + 0.45, -5.70), 0.16); await espera(0.16)
	arco(barco, fim_, 0.34, Vector3(0, 0.12, 0), 0.25)
	await espera(0.34)
	Som.toca_em("papel", j.lado(fim_), 0.7, 1.1); Som.toca_em("toque_madeira", j.lado(fim_), 0.25, 1.4)
	j.hud.mostra("")
	Salvo.dados.barco = true; Salvo.dados.barco_x = fim_.x; Salvo.grava()
	await espera(0.9)
func suja_lancheira(calma: bool) -> void: # hoje a sujeira e suco de mexerica
	for n: MeshInstance3D in [j.base, j.tampa_m]:
		var s := n.material_override as ShaderMaterial
		for k: Array in [["mancha_a", Vector3(0.99, 0.75, 0.33)], ["mancha_b", Vector3(0.95, 0.56, 0.17)], ["crosta_a", Vector3(0.95, 0.68, 0.30)], ["crosta_b", Vector3(0.87, 0.50, 0.16)], ["crosta_c", Vector3(0.62, 0.31, 0.10)]]: s.set_shader_parameter(k[0], k[1])
	await super(calma)
func restos(_calma: bool) -> Array:
	var ps := lugar("sanduiche")
	var pm := lugar("mexerica")
	var pa: Array = [lugar("palitinho", 0), lugar("palitinho", 1)]
	var ro: Array = pecas.filter(func(d: Dictionary) -> bool: return d.tipo == "palitinho").map(func(d: Dictionary) -> int: return d.rot)
	var mu: Array = Grade.murchas(pecas).map(func(d: Dictionary) -> Vector3: return j.cx.global_transform.affine_inverse() * mundo(d))
	for d in pecas: (d.no as Node3D).queue_free()
	pecas.clear()
	var s: Array = []
	var cr := poe("casquinha", ps + Vector3(0.1, 0, 0.3), 0.7, j.cx); s.append(cr); cr.set_meta("lembra", "L_SOBRA_CASQUINHA")
	for i in 2:
		var p := Palitinho.new([])
		j.cx.add_child(p); p.position = pa[i] + Vector3(0, 0.02, 0.1 - 0.2 * i); p.rotation.y = -ro[i] * PI / 2 + [0.10, -0.14][i]; s.append(p)
	var se := poe("sementes", pm, 0.4, j.cx); s.append(se); se.set_meta("lembra", "L_SOBRA_SEMENTES")
	for i in mini(mu.size(), 3): # a que molhou voltou sem mordida
		var o := poe("maca%d" % i, Vector3(mu[i].x, 0.22, mu[i].z), i * 1.3, j.cx)
		if o.material_override is ShaderMaterial: (o.material_override as ShaderMaterial).set_shader_parameter("murcha", 1.0)
		s.append(o); o.set_meta("lembra", "L_SOBRA_MACA")
	for i in 12:
		var t := randf_range(0.12, 0.22) if i < 3 else randf_range(0.04, 0.09)
		var f := Pecas.migalha(t, farelo_de("sanduiche") if i % 3 else farelo_de("maca"))
		var o := Vector2.from_angle(randf() * TAU) * randf_range(0.0, 0.8)
		j.cx.add_child(f); f.position = ps + Vector3(o.x, t * 0.30, o.y); f.rotation = Vector3(randf_range(-0.3, 0.3), randf() * TAU, 0.0)
	_poe_barco(s)
	return s
func dedo(mt: Mascara, calma: bool) -> void: ## um guarda-chuva, com o dedo sujo de suco
	for i in 80:
		if calma and i % 30 == 0: await quadro
		var x := i / 80.0
		var p: Vector2
		if x < 0.45: var a := PI * (1.0 - x / 0.45); p = Vector2(cos(a) * 1.0, -sin(a) * 0.95) # copa
		elif x < 0.70: var y := (x - 0.45) / 0.25; p = Vector2(1.0 - 2.0 * y, -0.16 * absf(sin(y * PI * 3.0))) # barra em ondas
		elif x < 0.90: p = Vector2(0.0, (x - 0.70) / 0.20 * 0.95) # cabo
		else: var a := (x - 0.90) / 0.10 * PI; p = Vector2(-0.17 + 0.17 * cos(a), 0.95 + 0.17 * sin(a)) # gancho
		mt.pincel(Vector3(p.x - 0.1, 0, 2.95 - p.y), 0.13 + 0.02 * sin(x * 40.0), Vector4(1.0, -1, -1, -1), 1.0)
# ---------------------------------------------------------------- 12. guardar
# ---------------------------------------------------------------- retomar de uma etapa salva
func refaz() -> void:
	macas()
	var f: Dictionary = Salvo.dados.get("feito", {})
	camadas = f.get("camadas", ["queijo", "tomate", "alface"])
	for i in 2:
		var s := Sanduiche.new(camadas)
		j.add_child(s); s.position = METADES[i]; s.rotation.y = -PI / 2
		nova("sanduiche", s, 3, 4, 2, METADES[i]).rot = 1
	var pl: Array = f.get("palitos", [["uva", "queijo", "uva", "queijo"], ["queijo", "uva", "queijo", "uva"]])
	palitos.clear()
	for i in 2:
		var p := _novo_palito(i, pl[i])
		palitos.append(p)
		nova("palitinho", p, 6, 2, 2, p.position)
	garrafa = _garrafa_dagua(faz_garrafa(GARRAFA, true))
	var b := Mexerica.new(0, Mexerica.N, false)
	j.add_child(b); b.position = casa_tira
	var d := nova("mexerica", b, Mexerica.N, 2, 2, b.position); d.ini = 0; d.fim = Mexerica.N
func arruma(n: int) -> void:
	await super(n)
	if n >= 10: barco.reparent(j); _barco_espera()
func sem_corpo() -> Array: return []
func aquece() -> Array[Callable]: return [func() -> Node3D: return Mexerica.new(), Carga._com.bind("encaixe", "maca0"), func() -> Node3D: return Papelaria.cartao(j.cartoes.resposta()), func() -> Node3D: return Barco.new(null)]
