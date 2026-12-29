class_name EtapasPasseio extends Etapas
## O quinto dia: a escola vai de onibus a um sitio de abelhas. O ultimo mel da casa vira barrinha de aveia, a cenoura se descasca em
## fitas e o maracuja passa na peneira. A pera so viaja abracada: uma casa vazia encostada nela, e ela danca o caminho todo.
const FORMA := Vector3(-7.4, 0, 3.75)
const VIDRO := Vector3(-12.3, 0, 3.95)
const PRATO := Vector3(-9.1, 0, -4.25)
const PERA := Vector3(-5.5, 0, -4.2)
const CENOURA := Vector3(-7.2, 0.3, -0.55)
const DESCASCADOR := Vector3(-8.2, 0.3, 1.95)
const JARRA := Vector3(-16.4, 0, -2.7)
const METADES := [Vector3(-17.95, 0, -0.15), Vector3(-17.80, 0, 1.62)]
const GARRAFINHA := Vector3(-15.1, 0, -0.35)
const COISAS := {"vidro_mel_tampa": [Vector3(-14.2, 0, 3.05), 0.0, "plastico"], "garrafa_tampa": [Vector3(-13.9, 0, -0.62), 0.0, "plastico"], "colher": [Vector3(-14.65, 0, 1.40), 0.16, "madeira"]}
const DIZ := {"vidro_mel_tampa": "L_TAMPA_MEL"}
const PALITOS := [Vector3(-8.55, 0.3, -1.30), Vector3(-5.85, 0.3, -1.30), Vector3(-8.55, 0.3, -0.45), Vector3(-5.85, 0.3, -0.45)]
const SUCO := Color(1.0, 0.60, 0.03, 0.95)
var vidro: VidroMel
func _init(jogo: Jogo) -> void:
	super(jogo)
	casa_tira = FORMA + Vector3(0, 0.03, 0)
	quadro.connect(_ao_quadro)
func _ao_quadro(dt: float) -> void:
	if is_instance_valid(_fio): _anda_fio(dt)
# ---------------------------------------------------------------- a bancada posta
func poe_mesa(n: int) -> void:
	if n >= 9: return
	if n >= 4: return
	poe_coisa("prato", [PRATO, 0.0, "plastico"])
	poe_faca(Vector3(-11.25, 0.16, 0.1))
	poe_guardanapo(Vector3(-15.2, 0, 4.75)) # com a lupa em cima
	var lu := Lente.new()
	j.add_child(lu)
	lu.name = "lupa"; lu.position = Vector3(-16.75, 0.14, 3.95); lu.rotation.y = 0.45
	j.fis.poe(lu, "plastico", 0.6); j.brinq.append(lu); mesa["lupa"] = lu
	if n >= 2: # a barrinha ja saiu da forma: o papel esta aberto embaixo dela
		var p := Forro.new()
		p.name = "papel"; p.position = FORMA; p.aberto = 1.0
		j.add_child(p); mesa["papel"] = p
		return
	for k: String in COISAS: poe_coisa(k, COISAS[k], DIZ.get(k, ""))
	_poe_mel(); _poe_cenoura(); _poe_maracuja()
	prontas()
func _poe_mel() -> void:
	var f := poe("forma_barra", FORMA)
	f.name = "forma_barra"; f.set_meta("som", "toque_metal"); f.set_meta("chao", true); f.set_meta("lembra", "L_AVEIA")
	j.fis.poe(f, "metal", 3.0, false, [[Jogo._cx(6.5, 0.52, 1.7), Transform3D(Basis.IDENTITY, Vector3(0, 0.26, 0))]])
	j.brinq.append(f); mesa["forma_barra"] = f
	var p := Forro.new()
	p.name = "papel"; p.position = FORMA + Vector3(0, 0.05, 0)
	j.add_child(p); mesa["papel"] = p
	var b := Barrinha.new(0, Barrinha.N, true)
	b.name = "aveia"; b.position = FORMA + Vector3(0, 0.06, 0); b.set_meta("sem_corpo", true)
	j.add_child(b); mesa["aveia"] = b
	vidro = VidroMel.new(NIVEL)
	j.add_child(vidro)
	vidro.name = "vidro_de_mel"; vidro.position = VIDRO; vidro.set_meta("lembra", "L_MEL")
	j.fis.poe(vidro, "plastico", 2.0); j.brinq.append(vidro); mesa["vidro_mel"] = vidro
	var pg := Pegador.new()
	pg.name = "pegador"; pg.set_meta("sem_corpo", true); pg.carga = 1.0
	j.add_child(pg); mesa["pegador"] = pg
	pg.transform = _no_mel()
func _poe_cenoura() -> void:
	var c := Cenoura.new()
	c.name = "cenoura"; c.position = CENOURA; c.set_meta("som", "toque_mole"); c.set_meta("lembra", "L_CENOURA")
	j.add_child(c)
	j.fis.poe(c, "mole", 1.0); mesa["cenoura"] = c
	poe_coisa("descascador", [DESCASCADOR, 0.12, "metal"], "L_DESCASCADOR")
	(mesa.descascador as Node3D).set_meta("casa", [DESCASCADOR, Vector3(0, 0.12, 0)])
func _poe_maracuja() -> void:
	poe_coisa("jarrinha", [JARRA, 0.0, "plastico"], "L_JARRINHA")
	var su := Liquido.superficie(SUCO, 0.6)
	su.name = "suco"; su.set_meta("sem_corpo", true); su.visible = false
	(mesa.jarrinha as Node3D).add_child(su)
	var pe := poe("peneira", JARRA + Vector3(0, NA_JARRA, 0), 1.66)
	pe.name = "peneira"; pe.set_meta("sem_corpo", true); pe.set_meta("som", "toque_metal"); mesa["peneira"] = pe
	for i in 2:
		var l := poe("maracuja_meia", METADES[i], [0.3, 2.0][i])
		l.name = "maracuja%d" % i; l.set_meta("casa", l.position); l.set_meta("lembra", "L_MARACUJA"); l.set_meta("som", "toque_mole")
		j.fis.poe(l, "mole", 0.6); j.brinq.append(l)
		mesa["maracuja%d" % i] = l
	garrafa = _cor_do_suco(faz_garrafa(GARRAFINHA))
	j.fis.poe(garrafa, "plastico", 1.0)
func _cor_do_suco(g: Node3D) -> Node3D:
	((g.get_node("agua") as Agua).material_override as ShaderMaterial).set_shader_parameter("cor", SUCO)
	return g
func prontas() -> void: ## o que ja esta pronto: a pera, que so precisa de cuidado, e as amoras lavadas
	var p := poe("pera", PERA)
	p.set_meta("lembra", "L_PERA")
	nova("pera", p, 4, 2, 3, PERA)
	j.fis.larga(p)
	for i in 6:
		var q := PRATO + Vector3((i % 3 - 1) * 1.02, 0.10, -0.52 if i < 3 else 0.52)
		var o := poe("amora", q, i * 1.7)
		o.set_meta("lembra", "L_AMORA")
		nova("amora", o, 2, 2, 2, q)
		j.fis.larga(o)
# ---------------------------------------------------------------- 2. preparar
func a_preparar() -> Dictionary:
	return {"barrinha": [mesa.pegador, vidro, mesa.forma_barra, mesa.vidro_mel_tampa], "cenoura": [mesa.descascador, mesa.cenoura], "maracuja": [mesa.maracuja0, mesa.maracuja1, mesa.peneira, mesa.jarrinha, mesa.colher, garrafa, mesa.garrafa_tampa]}
func antes_de(_q: String) -> void: pass
func preparou() -> void: faca = mesa.faca
func segue_(p: Vector3) -> void: ## a mao esfrega: a dica acompanha o ponto que falta
	if j.guia.has("no"): j.guia["para"] = p
# ---------------------------------------------------------------- o mel
## O fio nao obedece na hora: cada pedacinho cai do lugar de onde se soltou. Por isso a mao rega devagar, e o mel vem atras.
const NIVEL := 0.42 ## o que resta no vidro
const FALTA := 0.90 ## daqui para a frente o mel se espalha sozinho
const ALTO_MEL := 1.75 ## a cabeca do pegador, acima de onde o fio cai
const RUMO := Vector3(0.45, 0, -0.9) ## o cabo tomba para a direita e para perto de quem joga
var _fio: FioMel
var _onde_cai := Callable()
var _bebe: Barrinha ## a aveia que ainda esta sugando o mel
func _no_mel() -> Transform3D: return Transform3D(Basis(RUMO.normalized(), 0.30), vidro.position + Vector3(-0.16, 0.16, -0.10)) ## descansando no vidro, encostado na boca
func _liga_mel(chao: float, cai: Callable) -> void:
	_fio = FioMel.new()
	j.add_child(_fio)
	_fio.chao = chao; _onde_cai = cai
	_fio.ponta = (mesa.pegador as Pegador).pinga()
func _desliga_mel() -> void:
	while is_instance_valid(_fio) and _fio.visible: await quadro
	_fio.queue_free(); _fio = null; _onde_cai = Callable()
func _anda_fio(dt: float) -> void:
	var antes := _fio.pousa
	var tinha := _fio.chega
	_fio.ponta = (mesa.pegador as Pegador).pinga()
	_fio.anda(dt)
	if _fio.chega > 0.03 and _onde_cai.is_valid(): _onde_cai.call(antes if tinha > 0.03 else _fio.pousa, _fio.pousa, _fio.chega, dt)
	Som.laco("mel", 0.75 * _fio.chega, -1.0, 0.94 + 0.12 * _fio.chega)
	if is_instance_valid(_bebe): _bebe.assenta(dt)
## a mao com o pegador. Sobre o vidro ele mergulha sozinho; onde o mel e pedido, tomba e solta o fio; no caminho, vai deitado e nao pinga.
## o = {mira: onde a mao aponta, alvo: (ponto) -> onde a cabeca paira, ou null longe dali, falta: para onde a dica leva, pronto: ja basta?, gasta: segundos de uma carga}
func _rega(o: Dictionary) -> void:
	var pg: Pegador = mesa.pegador
	var est := {"vira": 0.0, "dentro": pg.position.distance_to(vidro.position) < 1.0, "tw": null}
	while not o.pronto.call():
		guia(pg, meio_de(pg), o.falta.call())
		j.guia["esfrega"] = true
		await pega([pg, vidro], 0.12)
		Som.toca("pega", 0.5)
		if est.tw: (est.tw as Tween).kill()
		while m.ainda(1.4 if o.alvo.call(o.mira.call()) != null and pg.carga > 0.03 else 0.0) and not o.pronto.call(): # solto em cima, ele ainda escorre ali antes de voltar
			var dt: float = await quadro
			_leva_pegador(pg, o, est, dt)
		_fio.abre = false
		if o.pronto.call(): break
		est.tw = _volta_pegador(pg)
		await espera(0.2)
	j.guia = {}
	_fio.abre = false
func _leva_pegador(pg: Pegador, o: Dictionary, est: Dictionary, dt: float) -> void:
	var q: Vector3 = o.mira.call()
	var c := pg.position - vidro.position
	var longe := Vector2(c.x, c.z).length()
	var no_vao := longe < 0.75 and c.y < VidroMel.BOCA + 0.16 # a cabeca ainda esta para dentro da boca
	var em := Vector2(q.x - vidro.position.x, q.z - vidro.position.z)
	var quer: bool = em.length() < 1.25
	var cai: Variant = o.alvo.call(q)
	var alvo := Vector3(q.x, vidro.position.y + 2.15, q.z)
	var ang := 1.32 # no caminho, quase deitado: o mel nao escorre
	var solta := false
	if quer:
		var l := em.limit_length(0.30)
		alvo = vidro.position + Vector3(l.x, 0.0, l.y)
		alvo.y += maxf(0.13, vidro.topo() - 0.20) if longe < 0.40 else 1.45
		ang = 0.24
	elif cai != null and not no_vao:
		alvo = cai
		var perto_ := Vector2(pg.position.x - alvo.x, pg.position.z - alvo.z).length()
		ang = 0.95 if pg.carga > 0.0 else 1.15
		solta = pg.carga > 0.0 and perto_ < 0.9 and est.vira > 0.55 and est.vira < 1.12
	if no_vao and not quer: alvo = Vector3(pg.position.x, vidro.position.y + 1.5, pg.position.z); ang = 0.24 # primeiro sai pela boca
	est.vira = lerpf(est.vira, ang, 1.0 - exp(-dt * 9.0))
	pg.position = pg.position.lerp(alvo, 1.0 - exp(-dt * (15.0 if quer or no_vao else 13.0)))
	pg.basis = Basis(RUMO.normalized(), est.vira)
	# o vidro: enche a cabeca, e a superficie afunda em volta dela
	var molha: bool = longe < 0.75 and pg.position.y < vidro.position.y + vidro.topo() + 0.06
	if molha != est.dentro:
		est.dentro = molha
		Som.toca("mergulha_mel", 0.8 if molha else 0.6, 1.0 if molha else 1.18)
	vidro.mexe(c, 0.9 if molha else 0.0, dt)
	if molha: pg.carga = minf(1.0, pg.carga + dt * 1.7)
	_fio.abre = solta
	if solta: pg.carga = maxf(0.0, pg.carga - dt / float(o.gasta) * _fio.vazao)
	segue_(vidro.position + Vector3(0, 0.7, 0) if pg.carga < 0.02 or (quer and pg.carga < 0.97) else o.falta.call())
func _volta_pegador(pg: Pegador) -> Tween: ## por cima da boca, e entao para dentro
	var a := pg.transform
	var b := _no_mel()
	var cima := Transform3D(b.basis, b.origin + Vector3(0, 1.5, 0))
	var t := j.create_tween()
	if Vector2(a.origin.x - b.origin.x, a.origin.z - b.origin.z).length() > 0.5 or a.origin.y > vidro.position.y + 1.3:
		t.tween_method(func(x: float) -> void: pg.transform = a.interpolate_with(cima, x); pg.position.y += 0.8 * sin(PI * x), 0.0, 1.0, 0.34).set_trans(Tween.TRANS_SINE)
		a = cima
	t.tween_method(func(x: float) -> void: pg.transform = a.interpolate_with(b, x), 0.0, 1.0, 0.18)
	t.tween_callback(func() -> void: pg.carga = maxf(pg.carga, 0.9); Som.toca_em("mergulha_mel", j.lado(vidro.position), 0.5))
	return t
func barrinha() -> void:
	j.vai("mel", 0.9)
	var b: Barrinha = mesa.aveia
	_bebe = b
	_liga_mel(b.position.y + 0.46, func(de: Vector3, ate: Vector3, quanto: float, dt: float) -> void:
		var n := clampi(ceili(de.distance_to(ate) / 0.10), 1, 12)
		for i in n: b.pinga(b.to_local(de.lerp(ate, (i + 1.0) / n)), quanto * dt * 9.6 / n)
		vidro.nivel = lerpf(vidro.nivel, lerpf(NIVEL, 0.03, clampf(b.coberta() / FALTA, 0.0, 1.0)), 1.0 - exp(-dt * 3.0)))
	j.hud.mostra("MEL")
	await _rega({"gasta": 2.1, "mira": func() -> Vector3: return m.plano(0.6), "pronto": func() -> bool: return b.coberta() >= FALTA,
		"falta": func() -> Vector3: return b.to_global(b.falta(b.to_local(m.plano(0.6)) if m.segura else Vector3(-3, 0, 0))) + Vector3(0, 0.1, 0),
		"alvo": func(q: Vector3) -> Variant:
			var l := q - b.position
			if absf(l.x) > Barrinha.MEIA + 0.8 or absf(l.z) > 1.35: return null
			return b.position + Vector3(clampf(l.x, 0.25 - Barrinha.MEIA, Barrinha.MEIA - 0.25), ALTO_MEL, clampf(l.z, -0.34, 0.34))})
	var pg: Pegador = mesa.pegador
	_volta_pegador(pg)
	Som.nota(1, 0.45)
	j.create_tween().tween_method(func(x: float) -> void: b.completa(1, x), 0.05, 0.5, 0.7)
	while m.segura: await quadro
	await espera(0.5)
	await _desliga_mel()
	await _prensa(b)
	_bebe = null
	await _desenforma(b)
	await _fecha_vidro()
func _prensa(b: Barrinha) -> void: ## a palma assenta os flocos soltos ate virarem uma placa
	j.hud.mostra("PRENSA")
	var f: Node3D = mesa.forma_barra
	while b.prensada() < 0.93:
		var p := b.to_global(b.falta(Vector3(-3, 0, 0), 2))
		guia(f, p, p)
		j.guia["esfrega"] = true
		await pega([f], 0.25)
		Som.toca("prensa", 0.6)
		var ant := m.plano(0.45)
		var vel := 0.0
		var entra := 0.0
		while m.segura and b.prensada() < 0.93:
			var dt: float = await quadro
			var q := m.plano(0.45)
			var l := b.to_local(q)
			var em := Barrinha.dentro(l, 0.35)
			entra = minf(1.0, entra + dt * 5.0) if em else 0.0
			if em:
				l.x = clampf(l.x, -Barrinha.MEIA + 0.2, Barrinha.MEIA - 0.2); l.z = clampf(l.z, -0.30, 0.30)
				b.aperta(l, 0.66, minf(0.5, dt * 5.2 * entra))
			vel = lerpf(vel, q.distance_to(ant) / maxf(dt, 0.0001) if em else 0.0, 1.0 - exp(-dt * 9.0)); ant = q
			Som.laco("palma", clampf(0.12 + vel * 0.07, 0.0, 0.8) if em else 0.0, -1.0, clampf(0.88 + vel * 0.02, 0.88, 1.15))
			segue_(b.to_global(b.falta(l, 2)))
		Som.laco("palma", 0.0)
	j.guia = {}
	j.create_tween().tween_method(func(x: float) -> void: b.completa(2, x); b.completa(1, x), 0.1, 1.0, 0.35)
	j.create_tween().tween_method(b.desgruda, 0.0, 1.0, 0.5)
	Som.nota(3, 0.5)
	while m.segura: await quadro
	await espera(0.45)
func _desenforma(b: Barrinha) -> void: ## a placa sobe pelo papel, a forma sai de baixo, e o papel se abre no balcao
	var f: Node3D = mesa.forma_barra
	var p: Forro = mesa.papel
	j.fis.tira(f); j.brinq.erase(f)
	Som.toca("papel", 0.7); Som.toca("prensa", 0.5, 1.2)
	for x: Array in [[p, 0.05], [b, 0.06]]: j.create_tween().tween_property(x[0], "position:y", 1.35 + float(x[1]), 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await espera(0.30)
	arco(f, Vector3(-26.0, 0.4, 3.0), 0.9, null, 0.3)
	Som.toca_em("arrasta", -0.8, 0.3)
	await espera(0.42)
	for x: Array in [[p, 0.0], [b, casa_tira.y]]: j.create_tween().tween_property(x[0], "position:y", x[1], 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await espera(0.26)
	Som.toca("barrinha", 0.9); m.treme(0.3, 0.04)
	j.create_tween().tween_property(p, "aberto", 1.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Som.toca("papel", 0.6, 1.1)
	b.queue_free(); mesa.erase("aveia"); f.queue_free(); mesa.erase("forma_barra")
	var n := _poe_tira()
	j.quica(n, 0.05)
	await espera(0.4)
func _poe_tira() -> Node3D:
	var n := Barrinha.new()
	j.add_child(n)
	n.position = casa_tira
	var d := nova("barrinha", n, Barrinha.N, 2, 1, casa_tira)
	d.ini = 0; d.fim = Barrinha.N
	n.set_meta("lembra", "L_BARRINHA")
	j.fis.larga(n)
	return n
func _fecha_vidro() -> void: ## o mel acabou: raspado e tampado, o vidro tambem viaja
	var pg: Pegador = mesa.pegador
	mesa.erase("pegador")
	arco(pg, Vector3(-26.0, 0.4, 2.0), 0.8, null, 2.4)
	j.create_tween().tween_callback(pg.queue_free).set_delay(0.85)
	j.create_tween().tween_property(vidro, "nivel", 0.03, 0.4)
	j.hud.mostra("TAMPA_MEL")
	await leva_ate([mesa.vidro_mel_tampa], VIDRO, 1.3, func(n: Node3D) -> void:
		j.fis.tira(n); j.brinq.erase(n); mesa.erase("vidro_mel_tampa")
		arco(n, VIDRO + Vector3(0, VidroMel.TAMPA, 0), 0.2, Vector3.ZERO, 0.3)
		await espera(0.21)
		n.reparent(vidro); n.name = "tampinha"
		vidro.fecha(n)
		Som.toca("rosca", 0.7); Som.toca("vidro", 0.7)
		var g := n.rotation.y
		j.create_tween().tween_property(n, "rotation:y", g - 1.2, 0.3).set_trans(Tween.TRANS_SINE)
		await espera(0.3))
	_vidro_pronto()
	await espera(0.3)
func _vidro_pronto() -> void:
	j.fis.tira(vidro); j.brinq.erase(vidro); mesa.erase("vidro_mel")
	vidro.set_meta("lembra", "L_MEL_RASPADO"); vidro.remove_meta("lembrada")
	nova("vidro_de_mel", vidro, 3, 3, 3, vidro.position)
	j.fis.larga(vidro)
	j.quica(vidro, 0.05)
# ---------------------------------------------------------------- a cenoura
func cenoura() -> void:
	j.vai("cenoura", 0.9)
	var c: Cenoura = mesa.cenoura
	var f: Node3D = mesa.descascador
	var casa: Array = f.get_meta("casa")
	j.hud.mostra("DESCASCA_CENOURA")
	var eixo := CENOURA + Vector3(0, Cenoura.EIXO, 0)
	var est := [0, 0.0, 0.0, 0.0, null] # faixa da vez, quanto ja encostou, quanto ainda gira a cenoura, quanto da faixa saiu, a fita
	while est[0] < Cenoura.N:
		guia(f, meio_de(f), eixo + Vector3(Cenoura.frente(est[0], est[3]), c.raio(0.0), 0))
		j.guia["esfrega"] = true
		await pega([f])
		j.fis.tira(f)
		await leva(f, 1.9, func(dt: float) -> bool: return _corre_lamina(c, f, est, eixo, dt), 1.0)
		Som.laco("descascador", 0.0)
		if est[0] < Cenoura.N:
			anda(f, f.global_position + Vector3(0, 0.9, 0.2), 0.14); await espera(0.15)
			f.quaternion = f.quaternion.normalized()
			anda(f, casa[0], 0.35, casa[1]); await espera(0.36)
			j.fis.poe(f, "metal", 1.0)
	j.guia = {}
	mesa.erase("descascador"); j.brinq.erase(f)
	arco(f, Vector3(-26.0, 0.4, 2.0), 0.85, Vector3(0, 0.6, 0.2), 1.6)
	j.create_tween().tween_callback(f.queue_free).set_delay(0.9)
	Som.nota(5, 0.5)
	while m.segura: await quadro
	await _corta_cenoura(c)
func _corre_lamina(c: Cenoura, f: Node3D, est: Array, eixo: Vector3, dt: float) -> bool:
	var k := 1.0 - exp(-dt * 18.0)
	if est[0] >= Cenoura.N: return true
	var lado := 1.0 if est[0] % 2 == 0 else -1.0
	var p := m.plano(eixo.y + 0.45)
	if est[2] > 0.0: # a cenoura rola para mostrar a proxima faixa
		est[2] = maxf(0.0, est[2] - dt / 0.30)
		c.giro = lerpf(Cenoura.rumo(est[0]), Cenoura.rumo(est[0] - 1), smoothstep(0.0, 1.0, est[2]))
		est[1] = 0.0
	var perto_: bool = absf(p.z - eixo.z) < 1.8 and absf(p.x - eixo.x) < 3.8
	est[1] = minf(1.0, est[1] + dt * 6.5) if perto_ and est[2] <= 0.0 else maxf(0.0, est[1] - dt * 5.0)
	var x := Cenoura.frente(est[0], est[3])
	if est[1] >= 1.0:
		if est[4] == null:
			var fi := c.nova_fita(est[0])
			j.add_child(fi); est[4] = fi
		var quer := clampf((p.x - eixo.x - Cenoura.X0) / (Cenoura.X1 - Cenoura.X0), 0.0, 1.0)
		if lado < 0.0: quer = 1.0 - quer
		var antes: float = est[3]
		est[3] = move_toward(antes, maxf(antes, quer), dt * 1.35)
		_feito = est[3] >= quer
		var v: float = (est[3] - antes) / maxf(dt, 0.0001)
		Som.laco("descascador", clampf(v * 0.85, 0.0, 0.9), -1.0, 0.92 + 0.14 * clampf(v, 0.0, 1.35))
		x = Cenoura.frente(est[0], est[3])
		c.descasca(est[0], est[3])
		var fita: MeshInstance3D = est[4]
		fita.position = eixo + Vector3(x, c.raio(x) + 0.05, 0)
		(fita.material_override as ShaderMaterial).set_shader_parameter("comp", maxf(0.02, est[3] * (Cenoura.X1 - Cenoura.X0) * 0.97))
		if est[3] > 0.995:
			c.descasca(est[0], 1.0)
			_solta_fita(fita, est[0])
			est[0] += 1; est[3] = 0.0; est[4] = null
			Som.laco("descascador", 0.0); Som.nota(est[0] - 1, 0.4); m.treme(0.12, 0.03)
			if est[0] < Cenoura.N: est[2] = 1.0; Som.toca("rolinho", 0.35, 1.25)
			else: m.larga(); j.guia = {}; return true
	else: Som.laco("descascador", 0.0)
	segue_(eixo + Vector3(clampf(x + lado * 1.0, -2.4, 2.4), 0.45, 0))
	if perto_ or est[2] > 0.0:
		var alto := lerpf(0.85, 0.0, est[1])
		f.quaternion = f.quaternion.slerp(Quaternion.from_euler(Vector3(0.0, 0.0, 0.42)), k)
		f.global_position = f.global_position.lerp(eixo + Vector3(x, c.raio(x) - 0.06 + alto, 0), 1.0 - exp(-dt * 26.0))
		return true
	f.quaternion = f.quaternion.slerp(Quaternion.from_euler(Vector3(0, 0.12, 0.1)), k)
	return false
const CASCAS := [Vector3(-8.95, 0.3, 1.36), Vector3(-6.95, 0.3, 1.30), Vector3(-8.75, 0.3, 0.70), Vector3(-6.85, 0.3, 0.66), Vector3(-7.95, 0.62, 1.02)] ## onde cada fita cai
func _solta_fita(n: MeshInstance3D, k: int) -> void: ## ela afrouxa no ar e se deita na frente da tabua
	var s := n.material_override as ShaderMaterial
	j.create_tween().tween_method(func(x: float) -> void: s.set_shader_parameter("solta", x), 0.0, 1.0, 0.5).set_trans(Tween.TRANS_SINE)
	arco(n, CASCAS[k], 0.52, Vector3(0, [0.25, -0.2, 0.1, -0.35, 0.3][k], 0), 0.9)
	await espera(0.5)
	Som.toca_em("fita", j.lado(CASCAS[k]), 0.5)
func _corta_cenoura(c: Cenoura) -> void:
	j.hud.mostra("CORTA_PONTAS")
	var faltam: Array = range(2)
	var eixo := CENOURA + Vector3(0, Cenoura.EIXO, 0)
	while not faltam.is_empty():
		var i: int = await _faca_em(faltam.map(func(q: int) -> Array: return [eixo + Vector3(Cenoura.CORTES[q], 0.42, 0), PI / 2, q]))
		if i < 0: continue
		if c.partes.has("cenoura"): c.reparte()
		var nome: String = ["cenoura_topo", "cenoura_ponta"][i]
		faltam.erase(i)
		var n: Node3D = c.partes[nome]
		n.reparent(j); n.name = "casca_" + nome; n.set_meta("sem_corpo", true)
		c.partes.erase(nome)
		c.fitas.append(n)
		arco(n, [Vector3(-9.62, 0.76, 0.86), Vector3(-4.72, 0.68, 0.80)][i], 0.34, n.rotation + Vector3(1.1, [0.35, -0.4][i], 0), 0.25) # rola para a frente da tabua: ali atras vao ficar os palitos
		await _faca_volta()
	j.hud.mostra("CORTA_PALITO")
	while await _faca_em([[eixo + Vector3(-0.06, 0.45, 0), 0.0, 0]]) < 0: pass
	var meio: Node3D = c.partes.cenoura_meio
	meio.visible = false
	var l: Array = []
	for i in 4: # o meio se abre nos quatro palitos, dois em cima e dois embaixo
		var n := Cenoura.palito(i)
		j.add_child(n)
		n.position = eixo + Vector3(-0.06, [-0.42, -0.42, 0.0, 0.0][i], [-0.27, 0.27, -0.27, 0.27][i])
		l.append(n)
	j.fis.tira(c); c.visible = false
	await _faca_volta(func() -> void:
		for i in 4: arco(l[i], PALITOS[i], 0.36 + 0.05 * i, Vector3.ZERO, 0.5 + 0.15 * i))
	Som.toca("cenoura", 0.8); Som.nota(4, 0.4)
	for i in 4:
		nova("cenoura", l[i], 4, 1, 1, PALITOS[i])
		j.fis.larga(l[i])
	mesa.erase("cenoura")
	await _junta_cascas(c)
	c.queue_free()
	await espera(0.2)
## leva a faca ate uma destas marcas ([lugar, giro, nome]) e corta. Devolve o nome, ou -1 se a mao a largou longe
func _faca_em(marcas: Array) -> int:
	var f: Node3D = mesa.faca
	var casa: Array = f.get_meta("casa")
	guia(f, meio_de(f), marcas[0][0])
	await pega([f])
	j.fis.tira(f)
	var al := [null]
	await leva(f, 1.9, func(dt: float) -> bool:
		var p := m.plano(marcas[0][0].y)
		var md := 1.5
		al[0] = null
		for x: Array in marcas:
			var d := Vector2(x[0].x - p.x, (x[0].z - p.z) * (0.5 if x[1] != 0.0 else 1.0)).length()
			if d < md: md = d; al[0] = x
		var r := Vector3(0.12, PI / 2, 0)
		if al[0]:
			r.y = al[0][1]
			ima(f, al[0][0] + Vector3(0, 0.42, 0) - Basis.from_euler(r) * Vector3(0.10, 0, 0), 1.0 - exp(-dt * 22.0))
		f.quaternion = f.quaternion.slerp(Quaternion.from_euler(r), 1.0 - exp(-dt * 14.0))
		return al[0] != null)
	if al[0] == null:
		Som.toca("pega", 0.6)
		anda(f, casa[0], 0.3, casa[1]); await espera(0.32)
		j.fis.poe(f, "metal", 1.0)
		return -1
	var q := f.global_position
	Som.toca("faca", 0.7)
	var w := j.create_tween()
	w.tween_property(f, "global_position", Vector3(q.x, CENOURA.y + 0.04, q.z), 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await espera(0.12)
	Som.toca("corta_cenoura", 1.0)
	await espera(0.04)
	m.treme(0.5, 0.05)
	return al[0][2]
func _faca_volta(antes := Callable()) -> void:
	var f: Node3D = mesa.faca
	var casa: Array = f.get_meta("casa")
	await espera(0.10)
	if antes.is_valid(): antes.call()
	anda(f, f.global_position + Vector3(0, 1.3, 0.2), 0.18)
	await espera(0.19)
	anda(f, casa[0], 0.34, casa[1])
	await espera(0.36)
	j.fis.poe(f, "metal", 1.0)
func _junta_cascas(c: Cenoura) -> void: ## as fitas e as pontas, de uma vez so
	j.vai("preparo", 0.8)
	j.hud.mostra("CASCAS_CENOURA")
	var monte := Node3D.new()
	j.add_child(monte)
	monte.name = "cascas"; monte.position = Vector3(-7.4, 0.3, 1.0)
	monte.set_meta("aabb", AABB(Vector3(-2.6, 0, -1.4), Vector3(5.2, 0.7, 2.2)))
	for n: Node3D in c.fitas: n.reparent(monte)
	var casas: Array = c.fitas.map(func(n: Node3D) -> Vector3: return n.position)
	while true:
		guia(monte, monte.position + Vector3(0, 0.3, 0.2), bowl.position)
		await pega([monte] + c.fitas, 0.1)
		Som.toca("fita", 0.8)
		var junto := 0.0
		var p := monte.position
		while m.segura:
			var dt: float = await quadro
			junto = minf(1.0, junto + dt * 4.0)
			var q := m.plano(1.6)
			p = p.lerp(Vector3(q.x, 2.1, q.z), 1.0 - exp(-dt * 13.0))
			monte.position = p
			for i in c.fitas.size(): (c.fitas[i] as Node3D).position = (casas[i] as Vector3).lerp(Vector3(-0.8 + 0.10 * (i % 3), 0.16 * (i / 2), -0.3 + 0.22 * (i % 3)) + (Vector3(0.75, 0, 0) if i > 4 else Vector3.ZERO), smoothstep(0.0, 1.0, junto))
		var a := m.plano(0.8)
		if Vector2(a.x - bowl.position.x, a.z - bowl.position.z).length() < 2.6: break
		var t := j.create_tween().set_parallel()
		t.tween_property(monte, "position", Vector3(-7.4, 0.3, 1.0), 0.35).set_trans(Tween.TRANS_SINE)
		for i in c.fitas.size(): t.tween_property(c.fitas[i], "position", casas[i], 0.35)
		await espera(0.36)
	j.guia = {}
	for n: Node3D in c.fitas: n.reparent(j); no_lixo(n); await espera(0.05)
	await espera(0.3)
	monte.queue_free()
# ---------------------------------------------------------------- o suco
const NA_JARRA := 1.02 ## a peneira, apoiada na beirada da jarrinha
func maracuja() -> void:
	j.vai("peneira", 0.9)
	var ja: Node3D = mesa.jarrinha
	var pe: Node3D = mesa.peneira
	var su: MeshInstance3D = ja.get_node("suco")
	var polpa: Node3D = null
	j.hud.mostra("POLPA")
	for vez in 2:
		var l: Array = [mesa.get("maracuja0"), mesa.get("maracuja1")].filter(func(x: Variant) -> bool: return is_instance_valid(x))
		var n: Node3D = null
		while n == null:
			guia(l[0], meio_de(l[0]), pe.position + Vector3(0, 1.2, 0))
			var x := await pega(l)
			j.fis.tira(x); j.brinq.erase(x)
			var em := [false, 0.0]
			var y := _giro_de_pe(x)
			await leva(x, 1.9, func(dt: float) -> bool:
				var q := m.plano(1.4)
				em[0] = Vector2(q.x - pe.position.x, q.z - pe.position.z).length() < 1.7
				em[1] = lerpf(em[1], 1.0 if em[0] else 0.0, 1.0 - exp(-dt * 11.0))
				tomba(x, y, 2.7 * em[1]) # a face para baixo
				if em[0]: ima(x, pe.position + Vector3(0, 1.75, 0), 1.0 - exp(-dt * 18.0))
				return em[0])
			if em[0]: n = x
			else:
				arco(x, x.get_meta("casa"), 0.4, Vector3(0, y, 0), 0.5)
				await espera(0.42); j.fis.poe(x, "mole", 0.6); j.brinq.append(x)
		await _cai_polpa(n, pe, polpa)
		if polpa == null: polpa = pe.get_node("polpa")
	await _esfrega_polpa(pe, polpa, su)
	await _tira_peneira(pe)
	Som.nota(2, 0.5)
	j.hud.mostra("DESPEJA_JARRA")
	await enche(ja, {"bico": Vector3(1.20, 1.02, 0), "inc": 1.15, "boca": 2.45, "folga": 0.45, "dx": -0.05, "fundo": 0.10, "cheio": 1.62, "raio": 0.11, "grosso": 0.35, "cor": SUCO, "som": "coco", "tom": 0.92, "dura": 4.0, "vista": "peneira", "cam": [Vector3(-0.8, 2.3, 0), Vector3(1.2, 4.6, 13.5), 32.0],
		"vaza": func(v: float) -> void: _na_jarra(su, 1.0 - v, 0.0, ja.rotation.z)})
func _cai_polpa(n: Node3D, pe: Node3D, tem: Node3D) -> void: ## a mao aperta, a polpa se solta inteira e a casca vai embora
	var w := j.create_tween()
	w.tween_property(n, "scale", Vector3(0.86, 1.10, 1.04), 0.10)
	w.tween_property(n, "scale", Vector3.ONE, 0.16)
	await espera(0.08)
	Som.toca("polpa", 1.0); m.treme(0.3, 0.05)
	var va := poe("maracuja_vazio", n.position)
	va.rotation = n.rotation; va.name = "casca_maracuja"
	mesa.erase("maracuja0" if n == mesa.get("maracuja0") else "maracuja1")
	n.queue_free()
	var po := poe("maracuja_polpa", pe.to_local(va.position + Vector3(0, -0.15, 0)), randf() * TAU, pe)
	po.set_meta("sem_corpo", true)
	po.scale = Vector3.ONE * 0.86
	var fica := Vector3(-0.10, -0.40, 0.05) if tem == null else Vector3(0.12, -0.12, -0.05)
	j.create_tween().tween_property(po, "position", fica, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await espera(0.18)
	Som.toca("ploc", 0.7, 0.75)
	var t := j.create_tween()
	t.tween_property(po, "scale", Vector3(1.08, 0.58, 1.08), 0.07)
	t.tween_property(po, "scale", Vector3(0.96, 0.92, 0.96), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if tem == null: po.name = "polpa"
	else: # as duas viram um monte so
		t.tween_callback(po.queue_free)
		j.create_tween().tween_property(tem, "scale", Vector3(1.26, 1.22, 1.26), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		j.create_tween().tween_property(tem, "position", Vector3(0, -0.42, 0), 0.22)
	arco(va, bowl.position + Vector3(0, 2.6, 0), 0.5, Vector3(0.4, 0.3, 0), 1.0)
	await espera(0.45)
	await no_lixo(va)
func _esfrega_polpa(pe: Node3D, polpa: Node3D, su: MeshInstance3D) -> void: ## as costas da colher, em circulos: o suco desce, as sementes ficam
	j.hud.mostra("PENEIRA")
	var c: Node3D = mesa.colher
	var casa := c.transform
	j.fis.tira(c); j.brinq.erase(c)
	var se := Pecas.criar("maracuja_sementes")
	se.name = "sementes"; se.set_meta("sem_corpo", true); se.visible = false
	pe.add_child(se)
	se.position = Vector3(0, -0.45, 0)
	var g := 0.0
	var ang := 0.0
	var fundo := pe.position + Vector3(0, -0.22, 0)
	while g < 1.0:
		guia(c, meio_de(c), fundo + Vector3(0.5, 0.2, 0))
		j.guia["esfrega"] = true
		await pega([c, pe], 0.12)
		Som.toca("pega", 0.6)
		var ant := m.plano(fundo.y)
		var vel := 0.0
		while m.ainda(0.4) and g < 1.0:
			var dt: float = await quadro
			var q := m.plano(fundo.y)
			var l := Vector2(q.x - fundo.x, q.z - fundo.z)
			var em := l.length() < 1.6
			var r := l.limit_length(0.52)
			var de := Transform3D(Basis(Vector3.UP, 2.5) * Basis(Vector3.BACK, -0.62), Vector3(fundo.x + r.x, fundo.y - 0.12 + r.length_squared() * 0.55, fundo.z + r.y) if em else Vector3(q.x, 1.9, q.z))
			de.origin -= de.basis * Vector3(1.27, 0.03, 0) # quem segue a mao e a concha
			c.transform = c.transform.interpolate_with(de, 1.0 - exp(-dt * 20.0))
			var d := minf(q.distance_to(ant), dt * 14.0) if em else 0.0
			ant = q
			vel = lerpf(vel, d / maxf(dt, 0.0001), 1.0 - exp(-dt * 9.0))
			g = minf(1.0, g + d * 0.036)
			ang += d * 0.35
			Som.laco("peneira", clampf(vel * 0.10, 0.0, 0.9), -1.0, 0.92 + 0.012 * vel)
			_na_jarra(su, g, clampf(vel * 0.05, 0.0, 0.6))
			var s := 1.0 - g
			polpa.scale = Vector3(1.26 * lerpf(0.72, 1.0, s), maxf(0.06, 1.22 * s), 1.26 * lerpf(0.72, 1.0, s)); polpa.rotation.y = ang
			polpa.position = Vector3(r.x * 0.16, lerpf(-0.47, -0.42, s), r.y * 0.16) if em else polpa.position
			polpa.visible = s > 0.10
			se.visible = g > 0.35; se.rotation.y = ang; se.position.x = polpa.position.x; se.position.z = polpa.position.z
			var a := g * 2.2 + ang * 0.5 + 0.9
			segue_(fundo + Vector3(cos(a * 6.0) * 0.55, 0, sin(a * 6.0) * 0.55))
		Som.laco("peneira", 0.0)
		if g < 1.0:
			var de := c.transform
			j.create_tween().tween_method(func(x: float) -> void: c.transform = de.interpolate_with(casa, smoothstep(0.0, 1.0, x)); c.position.y += 1.2 * sin(PI * x), 0.0, 1.0, 0.4)
			await espera(0.41)
	j.guia = {}
	mesa.erase("colher")
	while m.segura: await quadro
	arco(c, Vector3(-26.0, 0.4, 2.0), 0.8, null, 1.6)
	j.create_tween().tween_callback(c.queue_free).set_delay(0.85)
func _tira_peneira(pe: Node3D) -> void: ## as sementes vao para a composteira, e a peneira, para a pia
	var se: Node3D = pe.get_node("sementes")
	if pe.has_node("polpa"): pe.get_node("polpa").queue_free()
	mesa.erase("peneira")
	arco(pe, bowl.position + Vector3(-0.3, 3.1, 0.2), 0.55, Vector3(0, 0.62, 0), 0.9)
	Som.toca("toque_metal", 0.5)
	await espera(0.56)
	anda_giro(pe, Vector3(0, 0.62, -2.3), 0.26)
	await espera(0.2)
	se.reparent(j); se.name = "casca_sementes"
	no_lixo(se)
	Som.toca("graos", 0.6, 1.1); Som.toca("toque_metal", 0.4, 1.2)
	await espera(0.22)
	arco(pe, Vector3(-26.0, 0.4, 1.0), 0.8, Vector3(0, 0.62, 0), 0.8)
	j.create_tween().tween_callback(pe.queue_free).set_delay(0.85)
func _na_jarra(s: MeshInstance3D, v: float, agita: float, inc := 0.0) -> void: ## o suco na jarrinha; inclinada, ele corre para o bico
	s.visible = v > 0.015
	var cai := absf(sin(inc))
	s.position = Vector3(0.40 * cai, lerpf(0.14, 0.60, v) + 0.16 * cai, 0)
	s.rotation.z = -inc * 0.45
	s.scale = Vector3(lerpf(0.62, 0.86, v) * (1.0 - 0.34 * cai), 1.0, lerpf(0.62, 0.86, v) * (1.0 - 0.12 * cai))
	(s.material_override as ShaderMaterial).set_shader_parameter("cai", agita)
# ---------------------------------------------------------------- 3. encaixar
func forma(tipo: String, ini := 0, fim_ := 0) -> Vector3i: return Grade.forma_barra(fim_ - ini) if tipo == "barrinha" else super(tipo, ini, fim_)
func pedaco(_tipo: String, ini: int, fim_: int) -> Node3D:
	var n := Barrinha.new(ini, fim_)
	n.set_meta("lembra", "L_BARRINHA")
	return n
func farelo_de(tipo: String) -> Color: return Color(0.88, 0.72, 0.44) if tipo == "barrinha" else Color(0, 0, 0, 0)
func migalhas(p: Vector3, n := 7, cor := Color(0.93, 0.80, 0.55)) -> void: ## pera e amora nao soltam farelo
	if cor.a > 0.0: super(p, n, cor)
func parte(d: Dictionary, k: int, guarda := true) -> Array:
	if guarda: migalhas((d.no as Barrinha).marca(k) - Vector3(0, 0.3, 0), 9, farelo_de("barrinha"))
	return super(d, k, guarda)
func poe_na(d: Dictionary, o: Dictionary, ja := false) -> void:
	await super(d, o, ja)
	ve_abraco(ja)
func sai(d: Dictionary) -> void:
	if d.tipo == "pera": _para(d.no)
	super(d)
	ve_abraco()
func a_pera() -> Dictionary: return pecas.filter(func(d: Dictionary) -> bool: return d.tipo == "pera")[0]
func soltas() -> Array[Vector3i]: return Grade.soltas(pecas.filter(func(d: Dictionary) -> bool: return d.posta), j.fase.compartimentos) ## as casas vazias encostadas na pera
var _abracada := false
var _dancou := false
func ve_abraco(ja := false) -> void: ## sem nenhum vao em volta, ela se ajeita no lugar; com tudo dentro e algum vao, danca
	var p := a_pera()
	var q: bool = p.posta and soltas().is_empty()
	var antes := _abracada
	_abracada = q
	if ja or not p.posta: return
	if q:
		if not antes: _aconchega(p.no)
		return
	if not pecas.all(func(d: Dictionary) -> bool: return d.posta): return
	_danca(p)
	if not _dancou: _dancou = true; j.hud.lembra("PERA_DANCA")
func _aconchega(n: Node3D) -> void:
	_para(n)
	await espera(0.12)
	if not is_instance_valid(n) or not _abracada: return
	Som.toca("aconchega", 0.8)
	j.quica(n, 0.10)
func _para(n: Node3D) -> void:
	if not n.has_meta("danca"): return
	var x: Array = n.get_meta("danca")
	n.remove_meta("danca")
	(x[0] as Tween).kill()
	n.position = x[1]; n.quaternion = x[2]
func _danca(d: Dictionary, vol := 0.9) -> void: ## ela tomba para onde ha vao, volta e bate: toc, toc, toc
	var n: Node3D = d.no
	_para(n)
	var conta := {}
	for q in soltas():
		var l := Vector2i(signi(q.y - d.pos.x) if q.y < d.pos.x or q.y >= d.pos.x + d.pw else 0, signi(q.z - d.pos.y) if q.z < d.pos.y or q.z >= d.pos.y + d.ph else 0)
		conta[l] = conta.get(l, 0) + 1
	if conta.is_empty(): return
	var lado: Vector2i = conta.keys().reduce(func(a: Vector2i, b: Vector2i) -> Vector2i: return b if conta[b] > conta[a] else a)
	var p0 := mundo(d) if n.get_parent() != j.cx else j.cx.to_local(mundo(d))
	var q0 := Quaternion.from_euler(Vector3(0, -d.rot * PI / 2, 0))
	var meia: float = (d.pw if lado.x != 0 else d.ph) * CEL * 0.5 - 0.06
	var eixo := Vector3(lado.y, 0, -lado.x)
	var est := [0]
	var t := j.create_tween()
	t.tween_method(func(x: float) -> void:
		var k := absf(sin(x * PI * 3.0)) * (1.0 - 0.72 * x) # so para o lado vazio: do outro ha comida ou parede
		var a := 0.17 * k
		n.quaternion = Quaternion(eixo, a) * q0
		n.position = p0 + Vector3(lado.x, 0, lado.y) * 0.13 * k + Vector3(0, sin(a) * meia, 0)
		if int(x * 3.0) > est[0]:
			est[0] = int(x * 3.0)
			Som.toca_em("toc", j.lado(n.global_position), vol * (1.15 - 0.28 * est[0]), 1.0 + 0.06 * est[0]); m.treme(0.3 * vol, 0.04), 0.0, 1.0, 1.05)
	t.tween_callback(func() -> void: _para(n))
	n.set_meta("danca", [t, p0, q0])
func resolve_tudo() -> Dictionary: return _resolve(pecas.map(medidas))
func _resolve(ps: Array) -> Dictionary: ## de preferencia com a pera abracada
	var r := grade.resolve(ps, 6000, true)
	return r if not r.is_empty() else grade.resolve(ps)
func _dica_encaixe(fal: Array, _falhou: bool) -> void:
	j.hud.mostra("ENCAIXA")
	var ps: Array = fal.map(medidas)
	var tiras: Array = fal.filter(func(d: Dictionary) -> bool: return d.tipo == "barrinha" and d.fim - d.ini > 1)
	tiras.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.fim - a.ini > b.fim - b.ini)
	var inteira: bool = not tiras.is_empty() and tiras[0].fim - tiras[0].ini == Barrinha.N
	var r := {} if inteira else _resolve(ps) # inteira ela nao cabe em lancheira nenhuma: nem procura
	if not r.is_empty():
		for d: Dictionary in fal:
			if r[d.id].base == 0: _guia_peca(d, r[d.id]); return # primeiro o fundo
		_guia_peca(fal[0], r[fal[0].id]); return
	for seco: bool in ([true, false] if faca else []): # onde cortar: de preferencia num tamanho que ainda feche os vaos da pera. Ao fechar a tampa, a faca ja foi para a gaveta
		for d: Dictionary in tiras:
			var resto: Array = ps.filter(func(x: Dictionary) -> bool: return x.id != d.id)
			var meio: int = (d.ini + d.fim) / 2
			for k: int in [meio, meio + 1, meio - 1, meio + 2, meio - 2, meio + 3]:
				if k <= d.ini or k >= d.fim: continue
				var duas: Array = [[d.ini, k], [k, d.fim]].map(func(x: Array) -> Dictionary: var f := Grade.forma_barra(x[1] - x[0]); return {"id": -1 - x[0], "w": f.x, "h": f.y, "alt": f.z, "fragil": false, "classe": Grade.SECO, "tipo": "barrinha"})
				if grade.resolve(resto + duas, 2500, seco).is_empty(): continue
				j.hud.mostra("CORTA_BARRINHA" if inteira else "CORTA_MAIS")
				guia(faca, meio_de(faca), (d.no as Barrinha).marca(k))
				return
	if not historico.is_empty() and Grade.new(j.fase).resolve(pecas.map(medidas)).is_empty(): # nem comecando de novo caberia
		j.hud.mostra("COLA"); j.hud.chama(j.hud.desfaz)
		j.guia = {"desfaz": true}
		return
	var mex: Array = pecas.filter(func(x: Dictionary) -> bool: return x.posta and not grade.apoiadas(x.id))
	mex.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.w * a.h > b.w * b.h)
	if mex.is_empty(): return
	var id: Variant = grade.culpada(ps, mex)
	var esta: Dictionary = mex[0]
	for x: Dictionary in mex:
		if x.id == id: esta = x
	j.hud.mostra("TROCA")
	guia(esta.no, meio_de(esta.no), Vector3(-9.0, 0, 1.6))
# ---------------------------------------------------------------- 4 a 8
func miolo() -> Dictionary: return {"no": "lupa", "dica": "LUPA", "y": 0.12, "escala": Lente.ESC, "som": "toque_plastico", "tom": 1.2, "saem": ["prato", "papel"]}
func cartela_de() -> Array: return ["ad_abelha", "ad_onibus", "ad_lupa", "ad_folha", "ad_flor", "ad_sol", "ad_coracao", "ad_estrela", "ad_bicicleta", "ad_gato", "bottom_a", "bottom_b", "bottom_c"]
func carimbos() -> Array: return ["ad_coracao", "ad_abelha", "ad_flor", "ad_estrela"]
func fechar() -> void:
	await super()
	if not soltas().is_empty(): await _bate_dentro()
func _bate_dentro() -> void: ## fechada, ainda se escuta a pera
	for i in 2:
		Som.toca("toc", 0.75 - 0.25 * i, 0.86); j.balanca(0.014 - 0.005 * i)
		await espera(0.34)
# ---------------------------------------------------------------- 9. o dia passa
func ambiente(q: int) -> void:
	if q == 0: Som.laco("amb_passaros", 0.8); Som.laco("vento", 0.30)
	elif q == 1: Som.laco("amb_passaros", 0.45); Som.laco("vento", 0.20); Som.laco("abelhas", 0.6)
	else: Som.laco("abelhas", 0.0); Som.laco("vento", 0.0); Som.laco("noite", 0.18)
func ela_foi() -> void:
	super()
	for n: Node3D in [j.casa.capa, j.casa.galocha]: n.visible = false # o bone e o cracha foram com ela
	vidro = null
func ela_volta() -> void:
	super()
	for n: Node3D in [j.casa.capa, j.casa.galocha]: n.visible = true
func volta_bilhete() -> void: # nao veio grudado na mochila: virou o rotulo do vidro
	bilhete.queue_free(); bilhete = null
# ---------------------------------------------------------------- 10. a volta
const POTE_NOITE := Vector3(-3.4, 0, -5.2) ## no balcao, encostado na parede, ate a noite
func do_pote() -> Dictionary: return {}
func suja_lancheira(calma: bool) -> void: # hoje a sujeira e amora e mel
	for n: MeshInstance3D in [j.base, j.tampa_m]:
		var s := n.material_override as ShaderMaterial
		for k: Array in [["mancha_a", Vector3(0.62, 0.20, 0.50)], ["mancha_b", Vector3(0.96, 0.62, 0.12)], ["crosta_a", Vector3(0.86, 0.50, 0.08)], ["crosta_b", Vector3(0.42, 0.08, 0.32)], ["crosta_c", Vector3(0.24, 0.03, 0.18)]]: s.set_shader_parameter(k[0], k[1])
	await super(calma)
func restos(calma: bool) -> Array: ## a pera que viajou abracada ela comeu ate o miolo; a que foi batendo voltou inteira e machucada
	var dentro := j.cx.global_transform.affine_inverse()
	var solta_ := not soltas().is_empty()
	var de := {}
	for d in pecas:
		if not de.has(d.tipo): de[d.tipo] = []
		var p: Vector3 = dentro * mundo(d)
		de[d.tipo].append({"p": Vector3(p.x, 0.22, p.z), "rot": d.rot, "r": Rect2(p.x - d.pw * CEL / 2, p.z - d.ph * CEL / 2, d.pw * CEL, d.ph * CEL), "base": d.base})
		(d.no as Node3D).queue_free()
	pecas.clear()
	var s: Array = []
	var po: Dictionary = de.vidro_de_mel[0] # no mesmo lugar em que foi vazio
	vidro = VidroMel.new(1.0, true)
	j.cx.add_child(vidro)
	vidro.name = "vidro_de_mel"; vidro.position = po.p; vidro.set_meta("sem_corpo", true)
	if calma: await quadro
	var im := Salvo.le_imagem(nome_bilhete())
	if calma: await quadro
	vidro.rotula(im, calma); vidro.rotulo.deita(1.0)
	if calma: await vidro.rotulo.escreve(func() -> void: await quadro)
	if calma: await quadro
	var pe: Dictionary = de.pera[0]
	var pn := poe("pera" if solta_ else "pera_miolo", pe.p, -pe.rot * PI / 2, j.cx); s.append(pn)
	if solta_: (pn.material_override as ShaderMaterial).set_shader_parameter("machuca", 1.0)
	pn.set_meta("lembra", "L_SOBRA_PERA_SOLTA" if solta_ else "L_SOBRA_PERA")
	var ce: Dictionary = de.cenoura[-1]
	var cn := poe("cenoura_mordida", ce.p, -ce.rot * PI / 2, j.cx); s.append(cn); cn.set_meta("lembra", "L_SOBRA_CENOURA")
	var ocupado: Array[Rect2] = [ce.r, pe.r, po.r]
	var am: Array = de.amora.filter(func(o: Dictionary) -> bool: return not ocupado.any(func(r: Rect2) -> bool: return r.grow(-0.04).intersects(o.r)))
	if not am.is_empty(): # uma amora escapou da mao e foi pisada pelas outras
		var a := poe("amora", (am[-1] as Dictionary).p, 0.7, j.cx); s.append(a); a.set_meta("lembra", "L_SOBRA_AMORA")
		a.scale = Vector3(1.14, 0.52, 1.10)
		ocupado.append((am[-1] as Dictionary).r)
	if calma: await quadro
	for o: Dictionary in de.barrinha: # farelo de aveia onde ela comeu
		for i in 9:
			var t := randf_range(0.10, 0.17) if i < 2 else randf_range(0.04, 0.09)
			var r: Rect2 = o.r
			var p := Vector2(randf_range(r.position.x, r.end.x), randf_range(r.position.y, r.end.y))
			if ocupado.any(func(x: Rect2) -> bool: return x.grow(0.05).has_point(p)): continue
			var f := Pecas.migalha(t, farelo_de("barrinha"))
			j.cx.add_child(f); f.position = Vector3(p.x, 0.22 + t * 0.30, p.y); f.rotation = Vector3(randf_range(-0.3, 0.3), randf() * TAU, 0.0)
	return s
func dedo(mt: Mascara, calma: bool) -> void: ## uma abelha, com o dedo sujo de amora
	var l: Array = []
	for i in 60: # o corpo, deitado
		var a := TAU * i / 60.0
		l.append([Vector2(cos(a) * 0.92, sin(a) * 0.58), 0.11])
	for x: float in [-0.36, 0.02, 0.40]: # as listras
		var h_ := 0.58 * sqrt(1.0 - pow(x / 0.92, 2.0))
		for i in 14: l.append([Vector2(x + 0.06 * sin(i * 0.4), lerpf(-h_, h_, i / 13.0)), 0.11])
	for x: Array in [[-0.10, -0.98, -0.35], [0.42, -0.90, 0.30]]: # as asas
		for i in 34:
			var a := TAU * i / 34.0
			l.append([Vector2(x[0], x[1]) + (Vector2(cos(a) * 0.27, sin(a) * 0.46)).rotated(x[2]), 0.09])
	for i in 6: l.append([Vector2(-0.98 - i * 0.07, -0.34 - i * 0.09), 0.07]) # a antena
	l.append([Vector2(-0.62, -0.10), 0.13]) # o olho
	for i in 22: # o caminho que ela fez no ar
		if i % 3 != 2: l.append([Vector2(1.15 + i * 0.075, 0.10 + 0.34 * sin(i * 0.55)), 0.07])
	for i in l.size():
		if calma and i % 30 == 0: await quadro
		mt.pincel(Vector3((l[i][0] as Vector2).x - 0.25, 0, 3.05 + (l[i][0] as Vector2).y), l[i][1], Vector4(1.0, -1, -1, -1), 1.0)
func achou() -> void: ## o vidro vem a mao: cheio, com nome, e com uma linha que nao da para ler
	if not is_instance_valid(vidro): return
	j.vai("abrir", 1.1)
	j.hud.mostra("OLHA_MEL")
	await espera(1.1)
	guia(vidro, meio_de(vidro))
	await clica([vidro], 0.25)
	j.hud.mostra("")
	Som.toca("vidro", 0.9)
	vidro.reparent(j)
	var a := vidro.global_transform
	var dist := 1.45 / tan(deg_to_rad(j.cam.fov) / 2.0)
	var b := j.cam.global_transform * Transform3D(Basis(Vector3.RIGHT, 0.20), Vector3(0, -0.56, -dist))
	j.hud.fala("MEL_VOLTA")
	j.create_tween().tween_method(vidro.rotulo.deita, 1.0, 0.0, 0.7).set_delay(0.35).set_trans(Tween.TRANS_SINE)
	j.create_tween().tween_callback(func() -> void: Som.toca("papel", 0.6)).set_delay(0.5)
	var fala2 := false
	var t := 0.0
	while t < 12.0:
		t += await quadro
		var o := b
		o.basis = b.basis * Basis(Vector3.UP, 0.16 * sin(t * 0.9)) * Basis(Vector3.BACK, 0.03 * sin(t * 1.3))
		vidro.global_transform = a.interpolate_with(o, smoothstep(0.0, 0.8, t))
		if m.apertou and not j.hud.ocupado() and t > 1.1:
			m.larga()
			if fala2: break
			fala2 = true; t = 1.1
			Som.toca("papel", 0.4, 1.2)
			j.hud.fala("LINHA_MIUDA")
		j.guia = {"no": vidro, "de": vidro.global_position + Vector3(0, 0.3, 0)}
	j.guia = {}
	j.hud.fala("")
	vidro.quaternion = vidro.quaternion.normalized()
	arco(vidro, POTE_NOITE, 0.9, Vector3.ZERO, 0.6)
	await espera(0.92)
	Som.toca("vidro", 0.8)
	_vidro_na_mesa()
func _vidro_na_mesa() -> void:
	vidro.transform = Transform3D(Basis.IDENTITY, POTE_NOITE)
	vidro.rotulo.deita(0.0)
	vidro.remove_meta("sem_corpo"); vidro.set_meta("lembra", "L_MEL_MAMAE")
	j.fis.poe(vidro, "plastico", 2.0); j.brinq.append(vidro)
# ---------------------------------------------------------------- 12. a noite
const CANECA := Vector3(-6.3, 0, -5.0)
const CHA := 1.10 ## altura do cha na caneca
const LUPA_NOITE := Vector3(-1.9, 0, -3.7)
const PEGADOR_NOITE := [Vector3(-8.75, 0.19, -3.7), Vector3(0, 0.30, -PI / 2 + 0.07)]
const AFASTA := 1.0 ## a lente, da folha ate a mao: mais perto, o aro bateria no balcao antes de chegar na linha miuda
const LER := [Vector3(-3.0, 3.6, 3.4), Vector3(-3.1, 0.55, -4.6), 27.0]
const ADOCA := [Vector3(-4.7, 4.9, 4.6), Vector3(-4.7, 1.05, -5.1), 32.0]
func guardar() -> void:
	_poe_noite() # com a camera na pia: a caneca desceu da prateleira, e a lupa ficou por perto
	await super()
func _poe_noite() -> void:
	if not is_instance_valid(vidro): return
	j.casa.caneca.visible = false
	var ca := Node3D.new()
	j.add_child(ca)
	ca.name = "caneca"; ca.position = CANECA; ca.rotation.y = PI - 0.5; ca.set_meta("som", "pote"); ca.set_meta("lembra", "L_CANECA_NOITE")
	ca.add_child(Pecas.criar("caneca"))
	var ch := Liquido.superficie(Color(0.52, 0.22, 0.05, 0.96), 0.7)
	ch.name = "cha"; ch.position.y = CHA; ch.scale = Vector3(0.615, 1.0, 0.615); ch.set_meta("sem_corpo", true)
	ca.add_child(ch)
	var va := Vapor.new(Vector2(0.30, 0.30), 7, false, 0.8, 0.75)
	va.name = "vapor"; va.position.y = CHA + 0.1; va.set_meta("sem_corpo", true); va.emitting = false
	ca.add_child(va)
	j.fis.poe(ca, "plastico", 1.5); j.brinq.append(ca); mesa["caneca"] = ca
	var lu := Lente.new()
	j.add_child(lu)
	lu.name = "lupa"; lu.position = LUPA_NOITE; lu.rotation.y = -0.4
	j.fis.poe(lu, "plastico", 0.6); j.brinq.append(lu); mesa["lupa"] = lu
	var pg := Pegador.new()
	j.add_child(pg)
	pg.name = "pegador"; pg.position = PEGADOR_NOITE[0]; pg.rotation = PEGADOR_NOITE[1]; pg.set_meta("sem_corpo", true)
	mesa["pegador"] = pg
	luzinha = OmniLight3D.new()
	luzinha.light_color = Color(1.0, 0.74, 0.42); luzinha.light_energy = 0.0; luzinha.omni_range = 13.0; luzinha.omni_attenuation = 1.0; luzinha.light_size = 0.3; luzinha.visible = false
	luzinha.shadow_enabled = Jogo.rico() and j.nivel >= 1
	luzinha.position = Vector3(-5.2, 6.4, -0.6)
	j.add_child(luzinha)
var luzinha: OmniLight3D ## a luz do fogao, so para esta hora
func _clareia(v: float, s: float) -> void:
	luzinha.visible = true
	var t := j.create_tween()
	t.tween_property(luzinha, "light_energy", v * (3.4 if Jogo.rico() else 2.2), s)
	if v == 0.0: t.tween_callback(func() -> void: luzinha.visible = false)
func antes_da_luz() -> void: ## a lupa le o que ela escreveu, e a mao obedece
	if not is_instance_valid(vidro): return
	(mesa.caneca.get_node("vapor") as Vapor).emitting = true
	j.olha(LER[0], LER[1], LER[2], 1.9)
	_clareia(1.0, 1.6)
	j.hud.mostra("LUPA_NOITE")
	Som.tema("tema_desenho", 0.5)
	await espera(1.7)
	await _le_rotulo()
	await _adoca()
	Salvo.dados.mel = true; Salvo.grava()
	_clareia(0.0, 1.4)
	j.olha(Vector3(0.0, 9.4, 14.0), Vector3(-1.0, 7.9, -8), 47.0, 1.6)
	await espera(1.5)
func _le_rotulo() -> void:
	var lu: Lente = mesa.lupa
	j.fis.tira(lu); j.brinq.erase(lu)
	lu.rotulo = vidro.rotulo
	var casa := lu.transform
	var fo := vidro.rotulo.folha
	var linha := fo.global_transform * Vector3(0, 0, Rotulo.LINHA)
	var pe := Basis(Vector3.RIGHT, PI / 2 - 0.30) * Basis(Vector3.UP, 0.62) # de pe, de frente para quem le, com o cabo para baixo
	var lido := 0.0
	while lido < 1.0:
		guia(lu, meio_de(lu), linha, 2.6)
		await pega([lu], 0.2)
		Som.toca("pega", 0.6)
		while m.segura and lido < 1.0:
			var dt: float = await quadro
			var q := m.plano_z(linha.z + AFASTA)
			var perto_ := smoothstep(2.6, 1.3, Vector2(q.x - linha.x, q.y - linha.y).length())
			var al := Transform3D(pe, Vector3(q.x, maxf(q.y, 0.60), linha.z + lerpf(AFASTA + 0.5, AFASTA, perto_)))
			lu.transform = lu.transform.interpolate_with(al, 1.0 - exp(-dt * 14.0))
			var c := j.na_tela(lu.position).distance_to(j.na_tela(linha))
			if c < j.na_tela(linha).distance_to(j.na_tela(linha + Vector3(Rotulo.TAM.x * 0.42, 0, 0))): lido += dt / 1.8
	j.hud.mostra("")
	Som.nota(3, 0.5)
	j.hud.fala("MIUDO_LIDO")
	while m.segura: # enquanto a mao segura, ela le quantas vezes quiser
		var dt: float = await quadro
		var q := m.plano_z(linha.z + AFASTA)
		lu.transform = lu.transform.interpolate_with(Transform3D(pe, Vector3(q.x, maxf(q.y, 0.60), linha.z + AFASTA)), 1.0 - exp(-dt * 14.0))
	var t := 0.0
	while t < 5.0: # soltou: a lente espera ali, e qualquer clique segue
		t += await quadro
		j.guia = {"no": lu, "de": lu.position}
		if m.apertou and not j.hud.ocupado(): break
	m.larga()
	j.guia = {}
	j.hud.fala("")
	lu.quaternion = lu.quaternion.normalized()
	arco(lu, casa.origin, 0.6, casa.basis.get_euler(), 0.8)
	await espera(0.62)
	Som.toca("toque_plastico", 0.5)
	j.fis.poe(lu, "plastico", 0.6); j.brinq.append(lu)
	lu.rotulo = null
func _adoca() -> void: ## o primeiro mel do vidro novo cai na caneca de quem prepara a lancheira
	var ca: Node3D = mesa.caneca
	var pg: Pegador = mesa.pegador
	var ch: MeshInstance3D = ca.get_node("cha")
	j.olha(ADOCA[0], ADOCA[1], ADOCA[2], 1.3)
	var ta := vidro.tampa
	Som.toca("rosca", 0.7)
	j.create_tween().tween_property(ta, "rotation:y", ta.rotation.y + 1.2, 0.3)
	await espera(0.30)
	var ta0 := ta.global_transform
	var ta1 := Transform3D(Basis(Vector3.UP, 0.4), Vector3(-1.55, 0, -5.45))
	j.create_tween().tween_method(func(x: float) -> void: ta.global_transform = ta0.interpolate_with(ta1, x); ta.global_position.y += 1.0 * sin(PI * x), 0.0, 1.0, 0.55).set_trans(Tween.TRANS_SINE)
	await espera(0.60)
	Som.toca("toque_plastico", 0.5)
	j.hud.mostra("MEL_MAE")
	var g := [0.0]
	var meio := CANECA + Vector3(0, CHA, 0)
	_liga_mel(meio.y, func(_de: Vector3, _ate: Vector3, quanto: float, dt: float) -> void: g[0] += quanto * dt / 1.5)
	var cor0 := Color(0.52, 0.22, 0.05, 0.96)
	await _rega({"gasta": 2.4, "mira": func() -> Vector3: return m.plano_z(-5.1), "pronto": func() -> bool:
			(ch.material_override as ShaderMaterial).set_shader_parameter("cor", cor0.lerp(Color(0.86, 0.44, 0.07, 0.96), clampf(g[0], 0.0, 1.0)))
			return g[0] >= 1.0,
		"falta": func() -> Vector3: return meio + Vector3(0, 1.2, 0),
		"alvo": func(q: Vector3) -> Variant:
			var l := Vector2(q.x - CANECA.x, q.z - CANECA.z)
			if l.length() > 1.5: return null
			l = l.limit_length(0.30)
			return meio + Vector3(l.x, 1.55, l.y)})
	while m.segura: await quadro
	arco(pg, PEGADOR_NOITE[0], 0.6, PEGADOR_NOITE[1], 0.8)
	await _desliga_mel()
	Som.toca("toque_madeira", 0.4)
	var de := ta.global_transform
	var ate := vidro.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, VidroMel.TAMPA, 0))
	j.create_tween().tween_method(func(x: float) -> void: ta.global_transform = de.interpolate_with(ate, x); ta.global_position.y += 1.0 * sin(PI * x), 0.0, 1.0, 0.5).set_trans(Tween.TRANS_SINE)
	await espera(0.52)
	Som.toca("rosca", 0.6); Som.toca("vidro", 0.4)
	Som.nota(4, 0.5); Som.nota(7, 0.35)
	j.hud.mostra(""); j.hud.faiscas(meio + Vector3(0, 0.5, 0), 3)
	j.quica(ca, 0.05)
	await espera(1.2)
# ---------------------------------------------------------------- retomar de uma etapa salva
func refaz() -> void:
	prontas()
	for i in 4:
		var n := Cenoura.palito(i)
		j.add_child(n); n.position = PALITOS[i]
		nova("cenoura", n, 4, 1, 1, PALITOS[i])
	vidro = VidroMel.new(0.03, true)
	j.add_child(vidro)
	vidro.position = VIDRO; vidro.set_meta("lembra", "L_MEL_RASPADO")
	nova("vidro_de_mel", vidro, 3, 3, 3, VIDRO)
	garrafa = _cor_do_suco(faz_garrafa(GARRAFA, true))
	_poe_tira()
	faca = mesa.get("faca")
func arruma(n: int) -> void:
	await super(n)
	if n >= 10 and is_instance_valid(vidro): vidro.reparent(j); _vidro_na_mesa() # a tarde ja comecou
func sem_corpo() -> Array: return []
func aquece() -> Array[Callable]: return [func() -> Node3D: return Barrinha.new(1, 3), func() -> Node3D: return Barrinha.new(0, Barrinha.N, true), func() -> Node3D: return Cenoura.new(), func() -> Node3D: return Cenoura.fita(0),
	func() -> Node3D: var p := Pegador.new(); p.carga = 1.0; return p, func() -> Node3D: return FioMel.new(), func() -> Node3D: return VidroMel.new(0.5, true), func() -> Node3D: return Lente.new(), func() -> Node3D: return Forro.new(), func() -> Node3D: return Rotulo.new(),
	func() -> Node3D: return Vapor.new(Vector2(1, 1), 4), Carga._com.bind("encaixe", "pera"), func() -> Node3D: return Papelaria.cartao(j.cartoes.resposta())]
