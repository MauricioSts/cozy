class_name EtapasFrio extends Etapas
## O quarto dia: neblina, frio e um dente mole. Pao de queijo no forno, abobora amassada, milho debulhado, kiwi que abre em flor e
## cha de maca. O pote sai fumegando: o que viaja em cima dele continua quente.
const POTE := Vector3(-9.1, 0, -4.3)
const ASSADEIRA := Vector3(-7.4, 0, 3.75)
const QUEIJOS := Vector3(-5.6, 0, -4.2)
const KIWI := Vector3(-13.4, 0.09, 1.3)
const METADES := [Vector3(-5.05, 0.3, -1.25), Vector3(-5.05, 0.3, 0.75)] ## o kiwi aberto espera na ponta da tabua
const COPO := Vector3(-9.2, 0.3, 1.95)
const ESPIGA := Vector3(-8.2, 1.02, -1.2) ## meio da espiga, deitada na tabua
const MONTE := Vector3(-8.1, 0.3, 0.55) ## onde os graos caem
const COLHERZINHA := Vector3(-6.4, 0.3, 2.35)
const GARRAFINHA := Vector3(-15.4, 0, -0.35)
const CHALEIRA := Vector3(-17.25, 0, -2.9)
const SAQUINHO := Vector3(-16.2, 0.09, 0.95) ## deitado, com o fio para o fundo
const RELOGIO := Vector3(-12.3, 0, -5.6)
const MOEDA := Vector3(-14.9, 0, -5.85)
const COISAS := {"massa_tigela": [Vector3(-12.3, 0, 3.95), 0.0, "plastico"], "termico_tampa": [Vector3(-16.6, 0, 2.55), 0.0, "plastico"], "garrafa_tampa": [Vector3(-13.95, 0, -0.62), 0.0, "plastico"],
	"pires": [Vector3(-13.4, 0, 1.3), 0.0, "plastico"], "luvas": [Vector3(-15.2, 0.14, 5.3), 0.3, "mole"]}
const DIZ := {"massa_tigela": "L_MASSA", "termico_tampa": "L_TERMICO", "luvas": "L_LUVAS"}
const CHA := Color(0.86, 0.44, 0.12, 0.72)
var forno: Forno
var galinha: Node3D ## a do relogio: de costas quando os paes entram, de frente quando ficam prontos
var moeda: Node3D
var vidro_frio: Embacado
func _init(jogo: Jogo) -> void:
	super(jogo)
	casa_tira = ASSADEIRA + Vector3(0, 0.10, 0)
	quadro.connect(_ao_quadro)
func _ao_quadro(dt: float) -> void:
	if is_instance_valid(vidro_frio): vidro_frio.hora(j.agora); vidro_frio.forca = 1.0 - smoothstep(0.22, 0.48, j.agora) + 0.9 * smoothstep(0.82, 0.98, j.agora) # o sol limpa o vidro; a noite fria o embaca de novo
	if _assando: _assa(dt)
	if j.etapa == 4: # a tampa encosta no pao que ficou em cima do pote, e ele cede em vez de atravessa-la
		var k := 1.0 - smoothstep(0.0, 0.11, absf(j.tampa.rotation.x))
		for d: Dictionary in pecas:
			if d.no is Paes and d.no.position.y > 0.6: (d.no as Paes).aperto = k
# ---------------------------------------------------------------- a bancada posta
func poe_mesa(n: int) -> void:
	forno = Forno.new()
	j.add_child(forno)
	vidro_frio = Embacado.new()
	j.add_child(vidro_frio)
	moeda = poe("moeda", MOEDA, 0.7)
	moeda.set_meta("som", "toque_metal"); moeda.set_meta("lembra", "L_MOEDA")
	j.fis.poe(moeda, "metal", 0.3); j.brinq.append(moeda)
	if n >= 9: return
	_chaleira(); _relogio()
	if n >= 4: return
	var t := poe("assadeira", ASSADEIRA)
	t.name = "assadeira"; t.set_meta("som", "toque_metal"); t.set_meta("chao", true); t.set_meta("lembra", "L_ASSADEIRA")
	_firma(t)
	j.brinq.append(t); mesa["assadeira"] = t
	var p := Papelaria.folha(Vector2(3.0, 3.0), null, {"cor": Color(0.96, 0.92, 0.82), "pontas": Vector4(0.05, 0.03, 0.02, 0.06)})
	j.add_child(p)
	p.name = "papel"; p.position = QUEIJOS + Vector3(0, 0.004, 0); p.rotation.y = 0.05
	mesa["papel"] = p
	poe_coisa("pires", COISAS.pires, "L_PIRES")
	(mesa.pires as Node3D).set_meta("chao", true) # o kiwi espera em cima dele
	poe_faca(Vector3(-11.25, 0.16, 0.1))
	poe_guardanapo(Vector3(-15.2, 0, 5.3)) # com as luvas em cima
	poe_coisa("luvas", COISAS.luvas, DIZ.luvas)
	if n >= 2: return
	for k: String in ["massa_tigela", "termico_tampa", "garrafa_tampa"]: poe_coisa(k, COISAS[k], DIZ.get(k, ""))
	var ma := Pecas.criar("massa")
	ma.name = "massa"; ma.set_meta("sem_corpo", true)
	(mesa.massa_tigela as Node3D).add_child(ma)
	var cru := Paes.new(0, Paes.N, true)
	cru.name = "paes"; cru.position.y = 0.09; cru.set_meta("sem_corpo", true)
	t.add_child(cru); mesa["paes"] = cru
	var te := Termico.new(false)
	j.add_child(te)
	te.name = "termico"; te.position = POTE; te.set_meta("lembra", "L_ABOBORA"); te.set_meta("som", "toque_plastico")
	j.fis.poe(te, "plastico", 1.6); mesa["termico"] = te
	var am := poe("amassador", Vector3.ZERO)
	am.name = "amassador"; am.set_meta("sem_corpo", true); am.transform = _no_pote()
	mesa["amassador"] = am
	var mi := Milho.new(false, ESPIGA - COPO, MONTE - COPO)
	j.add_child(mi)
	mi.name = "milho"; mi.position = COPO; mi.set_meta("lembra", "L_MILHO"); mi.set_meta("som", "toque_mole")
	mi.sabugo.set_meta("barra", true); j.contato.soltos.append(mi.sabugo)
	j.fis.poe(mi, "mole", 0.8, false, mi.formas() + [[_espeto(), Transform3D(Basis(Vector3.BACK, PI / 2), ESPIGA - COPO)]]); mesa["milho"] = mi
	var ki := Kiwi.new()
	j.add_child(ki)
	ki.name = "kiwi"; ki.position = KIWI; ki.set_meta("lembra", "L_KIWI"); ki.set_meta("som", "toque_mole")
	j.fis.poe(ki, "mole", 0.6); mesa["kiwi"] = ki
	garrafa = faz_garrafa(GARRAFINHA)
	j.fis.poe(garrafa, "plastico", 1.0)
	_saquinho()
	prontas()
static func _espeto() -> Shape3D:
	var c := CapsuleShape3D.new()
	c.radius = 0.70; c.height = Milho.COMP + 0.3
	return c
func _firma(t: Node3D) -> void: j.fis.poe(t, "metal", 3.0, false, [[Jogo._cx(6.5, 0.08, 1.9), Transform3D(Basis.IDENTITY, Vector3(0, 0.04, 0))]])
const DEITADO := Vector3(-PI / 2, 0.5, 0)
func _saquinho() -> void:
	poe_coisa("saquinho", [SAQUINHO, 0.5, "mole"], "L_SAQUINHO")
	var s: Node3D = mesa.saquinho
	s.rotation = DEITADO
	var f := Pecas.criar("saquinho_fio")
	f.name = "fio"; f.position = Vector3(0, 0.77, 0.012); f.set_meta("sem_corpo", true)
	s.add_child(f)
func _chaleira() -> void: ## o bico olha para a garrafinha
	var c := Node3D.new()
	j.add_child(c)
	c.name = "chaleira"; c.position = CHALEIRA
	var x := Pecas.criar("chaleira")
	x.rotation.y = PI
	c.add_child(x)
	c.set_meta("som", "toque_metal"); c.set_meta("lembra", "L_CHALEIRA")
	var f := CylinderShape3D.new()
	f.radius = 1.45; f.height = 2.4
	j.fis.poe(c, "metal", 4.0, false, [[f, Transform3D(Basis.IDENTITY, Vector3(0, 1.2, 0))]])
	var v := Vapor.new(Vector2(0.08, 0.08), 5, false, 0.9)
	v.name = "vapor"; v.position = BICO
	c.add_child(v); v.emitting = true
	j.brinq.append(c); mesa["chaleira"] = c
const BICO := Vector3(2.28, 1.92, 0)
func _relogio() -> void: ## relogio de cozinha em forma de galinha: ela da a volta enquanto o forno trabalha
	var r := Node3D.new()
	j.add_child(r)
	r.name = "relogio_galinha"; r.position = RELOGIO
	r.add_child(Pecas.criar("galinha_base"))
	galinha = Pecas.criar("galinha")
	galinha.name = "galinha"
	r.add_child(galinha)
	r.set_meta("som", "galinha"); r.set_meta("lembra", "L_GALINHA")
	var f := CylinderShape3D.new()
	f.radius = 0.80; f.height = 1.7
	j.fis.poe(r, "plastico", 1.0, false, [[f, Transform3D(Basis.IDENTITY, Vector3(0, 0.85, 0))]])
	j.brinq.append(r); mesa["relogio"] = r
func _no_pote() -> Transform3D: return Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, -0.62), POTE + Vector3(-0.70, 0.24, 0.10)) ## o amassador descansa encostado na borda
func prontas() -> void: ## o que ja esta pronto: o queijo em cubos e a colherzinha
	for i in 4:
		var p := QUEIJOS + Vector3([-0.66, 0.66][i % 2], 0.02, [-0.66, 0.66][i / 2])
		var o := poe("queijo_branco", p, i * PI / 2)
		o.set_meta("lembra", "L_QUEIJO")
		nova("queijo_branco", o, 2, 2, 2, p)
		j.fis.larga(o)
	var c := poe("colherzinha", COLHERZINHA)
	nova("colherzinha", c, 5, 1, 1, COLHERZINHA)
	j.fis.larga(c)
# ---------------------------------------------------------------- 2. preparar
func a_preparar() -> Dictionary:
	return {"pao": [mesa.massa_tigela, mesa.assadeira], "creme": [mesa.termico, mesa.amassador, mesa.termico_tampa], "milho": [mesa.milho], "kiwi": [mesa.kiwi], "cha": [mesa.chaleira, garrafa, mesa.saquinho, mesa.garrafa_tampa]}
func antes_de(_q: String) -> void: pass
func segue_(p: Vector3) -> void: ## a mao esfrega: a dica acompanha o ponto que falta
	if j.guia.has("no"): j.guia["para"] = p
func preparou() -> void: pass
## leva n ate chega() dizer que sim; solto antes, ele volta para o lugar exato
func _leva_firme(n: Node3D, alvo: Vector3, chega: Callable, alto := 1.3) -> void:
	var casa := n.position
	while true:
		guia(n, meio_de(n), alvo)
		await pega([n])
		await leva(n, alto)
		if chega.call(): return
		Som.toca("pega", 0.6)
		arco(n, casa, 0.40, null, 0.5)
		await espera(0.42)
# ---------------------------------------------------------------- pao de queijo
var _assando := false
var _olhando := false ## a camera esta no forno
var _tique := 0.0
func pao() -> void:
	j.vai("massa", 0.9)
	var a: Node3D = mesa.assadeira
	var p: Paes = mesa.paes
	var t: Node3D = mesa.massa_tigela
	var mo: Node3D = t.get_node("massa")
	j.hud.mostra("MASSA")
	var vazio := func(de: int) -> int: # o lugar vago mais longe da tigela: no caminho a mao enche os outros
		var l := range(Paes.N).filter(func(i: int) -> bool: return p.tem[i] < 0.5)
		return -1 if l.is_empty() else (l[-1] if de < 0 else l[0])
	while vazio.call(-1) >= 0:
		guia(t, meio_de(t) + Vector3(0, 0.4, 0), p.lugar(vazio.call(-1)) + Vector3(0, 0.3, 0))
		await pega([t], 0.05)
		Som.toca("massa", 0.9)
		var b := MeshInstance3D.new()
		b.mesh = Pecas.malha("pao"); b.material_override = Paes.massa(3)
		(b.material_override as ShaderMaterial).set_shader_parameter("assa", 0.0); (b.material_override as ShaderMaterial).set_shader_parameter("torto", 1.0)
		b.set_meta("sem_corpo", true)
		j.add_child(b)
		b.position = t.position + Vector3(0, 0.9, 0); b.scale = Vector3.ONE * 0.05
		j.quica(t, 0.03)
		var ant := m.plano(1.0)
		var estica := 0.0
		var caiu := 0
		while m.ainda(0.45) and vazio.call(-1) >= 0:
			var dt: float = await quadro
			if m.segura: caiu = 0
			elif caiu > 0: break
			var q := m.plano(1.0)
			if not m.segura: # soltou perto de um lugar vago: e para la que ela vai
				for i in Paes.N:
					var l := p.lugar(i)
					if p.tem[i] < 0.5 and Vector2(q.x - l.x, q.z - l.z).length() < 1.0: q = Vector3(l.x, q.y, l.z); break
			var alvo := Vector3(q.x, maxf(1.0, j.fis.topo(b, q) + 0.15), q.z)
			b.position = b.position.lerp(alvo, 1.0 - exp(-dt * 17.0))
			var v := (q - ant) / maxf(dt, 0.0001); ant = q
			estica = lerpf(estica, clampf(v.length() * 0.012, 0.0, 0.30), 1.0 - exp(-dt * 9.0))
			var resta := p.tem.filter(func(x: float) -> bool: return x < 0.5).size()
			var g := 0.62 + 0.10 * resta
			b.scale = b.scale.lerp(Vector3(g * (1.0 + estica), g * (1.25 - estica * 0.6), g * (1.0 - estica * 0.4)), 1.0 - exp(-dt * 14.0))
			if v.length() > 1.0: b.rotation.y = lerp_angle(b.rotation.y, atan2(-v.z, v.x), 1.0 - exp(-dt * 8.0))
			mo.scale = mo.scale.lerp(Vector3.ONE * lerpf(0.30, 1.0, resta / 5.0), 1.0 - exp(-dt * 8.0))
			for i in Paes.N:
				var l := p.lugar(i)
				if p.tem[i] < 0.5 and Vector2(b.position.x - l.x, b.position.z - l.z).length() < 0.60: _cai_massa(p, i); caiu += 1
		if vazio.call(-1) >= 0: # sobrou na mao: volta para a tigela
			pula(b, t.position + Vector3(0, 0.7, 0), 0.9, 0.3).tween_callback(b.queue_free)
			Som.toca("massa", 0.4, 0.9)
			await espera(0.3)
		else: b.queue_free()
	mo.visible = false
	while m.segura: await quadro
	arco(t, Vector3(-26.0, 0.4, 3.0), 0.8, null, 2.6) # vazia, a tigela vai para a pia
	Som.toca_em("arrasta", -0.8, 0.3)
	j.fis.tira(t); j.brinq.erase(t); mesa.erase("massa_tigela")
	j.create_tween().tween_callback(t.queue_free).set_delay(0.9)
	await _enrola_paes(p, a)
	j.hud.mostra("LEVA_FORNO")
	j.fis.tira(a)
	await _leva_firme(a, Vector3(-7.4, 0.6, 6.7), func() -> bool: return a.position.z > 5.2 or m.plano(0.4).z > 5.6)
	await _entra_no_forno(a)
	_falta["forneada"] = [mesa.relogio]
func _cai_massa(p: Paes, i: int) -> void:
	p.tem[i] = 0.55
	j.create_tween().tween_method(func(x: float) -> void: p.tem[i] = x; p.dispoe(), 0.55, 1.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Som.toca_em("ploc", j.lado(p.lugar(i)), 0.7, 0.72 + 0.05 * i); m.treme(0.12, 0.03)
func _enrola_paes(p: Paes, a: Node3D) -> void: ## a palma, em circulos, alisa um por um
	j.hud.mostra("ENROLA_PAO")
	var falta := func() -> int: return p.redondo.find_custom(func(x: float) -> bool: return x < 0.999)
	while falta.call() >= 0:
		guia(a, p.lugar(falta.call()) + Vector3(0, 0.4, 0), p.lugar(falta.call()) + Vector3(0, 0.4, 0))
		j.guia["esfrega"] = true
		await pega([a], 0.3)
		Som.toca("massa", 0.4, 1.1)
		var ant := m.plano(0.5)
		var vel := 0.0
		while m.segura and falta.call() >= 0:
			var dt: float = await quadro
			var q := m.plano(0.5)
			var d := minf(q.distance_to(ant), dt * 22.0)
			ant = q
			var pegou := false
			for i in p.redondo.size():
				var l := p.lugar(i)
				var k := smoothstep(1.05, 0.35, Vector2(q.x - l.x, q.z - l.z).length())
				if k <= 0.0 or d <= 0.0: continue
				pegou = true
				p.rola(i, d * 2.6 * k)
				if p.redondo[i] >= 1.0: continue
				p.redondo[i] = minf(1.0, p.redondo[i] + d * k * 0.46)
				if p.redondo[i] > 0.965:
					p.redondo[i] = 1.0
					Som.nota(i, 0.35); Som.toca("ploc", 0.4, 1.2)
			if pegou: p.dispoe()
			vel = lerpf(vel, d / maxf(dt, 0.0001) if pegou else 0.0, 1.0 - exp(-dt * 9.0))
			Som.laco("massinha", clampf(vel * 0.09, 0.0, 0.8), -1.0, clampf(0.85 + vel * 0.02, 0.85, 1.15))
			var w: int = falta.call()
			if w >= 0: segue_(p.lugar(w) + Vector3(0, 0.4, 0))
		Som.laco("massinha", 0.0)
	j.guia = {}
	await espera(0.25)
func _ve_forno(s := 1.2) -> void:
	forno.visible = true; _olhando = true
	j.vista = "forno"
	j.olha(Forno.VISTA[0], Forno.VISTA[1], Forno.VISTA[2], s)
	Som.laco("forno", 0.55)
func _sai_do_forno(v := "escolha", s := 1.1) -> void:
	_olhando = false
	j.vai(v, s)
	Som.laco("forno", 0.18 if _assando else 0.0)
	await espera(s)
	if not _olhando: forno.visible = false
func _porta(abre: bool) -> void: ## a mao no puxador: para baixo abre, para cima fecha; solta no meio, ela termina sozinha para o lado mais perto
	var fim_ := 1.0 if abre else 0.0
	j.hud.mostra("ABRE_FORNO" if abre else "FECHA_FORNO")
	var h := j.get_viewport().get_visible_rect().size.y
	while absf(forno.aberta - fim_) > 0.01:
		var pu := forno.puxador()
		guia(forno.porta, pu, pu + Vector3(0, -9.0 if abre else 9.0, 0))
		await pega([forno.porta], 0.4)
		Som.toca("puxador", 0.7)
		var y0 := m.pos.y
		var a0 := forno.aberta
		var quer := a0
		while m.segura:
			var dt: float = await quadro
			quer = clampf(a0 + (m.pos.y - y0) / (h * 0.36), 0.0, 1.0)
			forno.aberta = lerpf(forno.aberta, quer, 1.0 - exp(-dt * 10.0)) # pesada: atrasa, mas vale onde a mao a deixou
			if absf(forno.aberta - fim_) < 0.03: break
		var vai_: float = fim_ if absf(quer - fim_) < 0.62 else 1.0 - fim_
		var w := j.create_tween()
		w.tween_property(forno, "aberta", vai_, 0.10 + 0.34 * absf(forno.aberta - vai_)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await w.finished
		Som.toca("forno_abre" if vai_ > 0.5 else "forno_fecha", 1.0); m.treme(0.35, 0.05)
	j.guia = {}
	while m.segura: await quadro
func _entra_no_forno(a: Node3D) -> void:
	arco(a, Forno.BEIRA, 0.6, null, 0.5)
	_ve_forno(1.3)
	forno.quente = 1.0
	await espera(1.25)
	await _porta(true)
	Som.toca("calor", 0.6)
	j.hud.mostra("POE_FORNO")
	while true:
		guia(a, meio_de(a), Vector3(Forno.NA_GRADE.x, Forno.NA_GRADE.y + 0.4, Forno.FRENTE))
		await pega([a], 0.4)
		Som.toca("toque_metal", 0.6)
		if await _leva_na_frente(a): break
		await _volta_beira(a)
	anda(a, Forno.NA_GRADE, 0.34, Vector3.ZERO)
	Som.toca("grade", 0.9)
	await espera(0.36)
	await _porta(false)
	j.create_tween().tween_property(forno, "quente", 0.62, 0.8)
	_assando = true
	Som.laco("tique", 0.5)
	var g := galinha
	j.create_tween().tween_property(g, "rotation:y", PI, 0.7).set_trans(Tween.TRANS_SINE) # corda dada: de costas
	Som.toca("corda", 0.8)
	await espera(0.5)
	j.hud.mostra("")
	await _sai_do_forno()
## a assadeira na mao, diante do forno. Devolve se ficou com ela la dentro ao soltar
func _leva_na_frente(a: Node3D, sobe := false) -> bool: ## sobe = esta saindo do forno. Solta com pressa, ela ainda termina o caminho: nunca atravessa a frente do balcao
	var dentro := false
	var falta := func() -> bool: return a.position.y > Forno.NA_GRADE.y + 1.0 or a.position.z > 9.2 if dentro else sobe and m.plano_z(Forno.FRENTE).y > -2.5 and a.position.y < -2.4
	while m.ainda(0.9 if falta.call() else 0.0):
		var dt: float = await quadro
		var p := m.plano_z(Forno.FRENTE)
		var q := a.position
		dentro = p.y < -5.4 and p.y > -13.5 and absf(p.x - Forno.NA_GRADE.x) < 5.0
		var al := Vector3(clampf(p.x, -12.6, -2.2), clampf(p.y, -11.0, 2.6), Forno.FRENTE)
		if q.z < 11.6: # ainda sobre o balcao (ou dentro do forno): primeiro sai, depois desce ou sobe
			if q.y > -1.0: al.y = maxf(al.y, 0.5)
			elif not dentro: al.x = q.x; al.y = Forno.NA_GRADE.y + 0.25
		if dentro:
			al.x = Forno.NA_GRADE.x; al.y = Forno.NA_GRADE.y + 0.25
			if absf(q.y - al.y) < 0.8 and absf(q.x - al.x) < 0.8: al.z = 8.4
		a.position = q.lerp(al, 1.0 - exp(-dt * 11.0))
		a.rotation.z = lerpf(a.rotation.z, clampf((al.x - q.x) * -0.03, -0.12, 0.12), 1.0 - exp(-dt * 8.0))
		a.rotation.x = lerpf(a.rotation.x, clampf((al.y - q.y) * 0.02, -0.08, 0.08), 1.0 - exp(-dt * 8.0))
	return dentro
func _volta_beira(a: Node3D) -> void:
	if a.position.y < 0.4:
		anda(a, Vector3(a.position.x, maxf(a.position.y, 0.0) + 0.9, Forno.FRENTE), 0.22, Vector3.ZERO)
		await espera(0.23)
	arco(a, Forno.BEIRA, 0.3, Vector3.ZERO, 0.4)
	await espera(0.32)
	Som.toca("toque_metal", 0.5)
const ASSA := 15.0 ## segundos, com a mao ocupada em outra coisa
func _assa(dt: float) -> void: ## sem pressa e sem susto: nada queima
	var p: Paes = mesa.get("paes")
	if not is_instance_valid(p): _assando = false; return
	p.assa = minf(1.0, p.assa + dt * (1.8 if _olhando or _falta.is_empty() else 1.0) / ASSA)
	galinha.rotation.y = PI * (1.0 - smoothstep(0.0, 1.0, p.assa)) + 0.02 * sin(p.assa * 260.0)
	if p.assa < 1.0: return
	_assando = false
	Som.laco("tique", 0.0)
	Som.toca_em("plim", 0.0 if _olhando else j.lado(RELOGIO), 1.0)
	if not _olhando: j.hud.lembra("PRONTO_FORNO")
	var r: Node3D = mesa.relogio
	var x0 := r.position.x
	var t := j.create_tween()
	t.tween_method(func(x: float) -> void: r.position.x = x0 + 0.05 * sin(x * 70.0) * (1.0 - x); r.rotation.z = 0.05 * sin(x * 61.0) * (1.0 - x), 0.0, 1.0, 1.1)
## abrir, tirar e trazer de volta para o balcao
func forneada() -> void:
	var a: Node3D = mesa.assadeira
	var p: Paes = mesa.paes
	_ve_forno(1.2)
	await espera(1.1)
	if _assando: j.hud.mostra("ESPIA_FORNO" if not _falta.is_empty() else "ESPERA_FORNO")
	while _assando:
		await quadro
		if _falta.is_empty() or not m.apertou or j.hud.ocupado(): continue
		if j.escolhe([forno.porta, forno], 0.0) == null or m.plano_z(Forno.EM.z).y > -0.8: # tocou fora do forno: a mao volta para o que estava fazendo
			m.larga()
			_falta["forneada"] = [mesa.relogio]
			await _sai_do_forno()
			return
		Som.toca("toque_metal", 0.4)
	await _porta(true)
	var v := Vapor.new(Vector2(2.7, 0.5), 18, true, 1.7, 2.7)
	j.add_child(v)
	v.position = Vector3(-7.4, -6.0, 10.2); v.emitting = true
	j.create_tween().tween_callback(v.queue_free).set_delay(2.4)
	Som.toca("calor", 0.9)
	j.create_tween().tween_property(forno, "quente", 1.0, 0.4)
	j.hud.mostra("TIRA_FORNO")
	while true:
		guia(a, meio_de(a), Vector3(-7.4, 2.2, Forno.FRENTE))
		await pega([a], 0.4)
		Som.toca("grade", 0.7, 1.1)
		if not await _leva_na_frente(a, true) and a.position.y > -2.5: break
		anda(a, Vector3(Forno.NA_GRADE.x, Forno.NA_GRADE.y + 0.25, Forno.FRENTE), 0.22, Vector3.ZERO) # soltou antes de chegar em cima: volta para a grade
		await espera(0.24)
		anda(a, Forno.NA_GRADE, 0.24)
		await espera(0.26)
	await _volta_beira(a)
	j.create_tween().tween_property(forno, "aberta", 0.0, 0.5).set_trans(Tween.TRANS_SINE)
	j.hud.mostra("")
	await espera(0.45)
	Som.toca("forno_fecha", 0.7)
	forno.quente = 0.0
	arco(a, ASSADEIRA, 0.8, Vector3.ZERO, 0.8)
	await _sai_do_forno("massa", 1.1)
	Som.toca("toque_metal", 0.6)
	_firma(a)
	# os cinco cresceram ate se encostar: agora sao uma tira so
	mesa.erase("paes"); p.queue_free()
	_poe_tira()
	j.quica(pecas[-1].no, 0.10); Som.nota(3, 0.5)
	await espera(0.4)
func _poe_tira() -> void:
	var n := Paes.new()
	j.add_child(n)
	n.position = casa_tira; n.set_meta("lembra", "L_PAO_QUEIJO")
	var d := nova("pao_de_queijo", n, Paes.N * 2, 2, 1, casa_tira)
	d.ini = 0; d.fim = Paes.N
	j.fis.larga(n)
# ---------------------------------------------------------------- creme de abobora
func creme() -> void:
	j.vai("creme", 0.9)
	var p: Termico = mesa.termico
	var a: Node3D = mesa.amassador
	j.hud.mostra("AMASSA")
	var h := j.get_viewport().get_visible_rect().size.y
	while p.liso() < 0.93:
		var f := p.falta(p.to_local(a.position))
		guia(a, a.position + a.basis.y * 1.6, p.to_global(f) + Vector3(0, 1.4, 0))
		j.guia["esfrega"] = true
		await pega([a, p], 0.2)
		Som.toca("pega", 0.7)
		var ant := m.pos
		var alto := 0.7
		var y := 1.0
		var fase_ := 0.0
		var xz := Vector2(a.position.x, a.position.z)
		var desceu := false
		while m.ainda(0.30) and p.liso() < 0.93:
			var dt: float = await quadro
			var d := (m.mira() - ant) / h; ant = m.mira()
			if not m.segura: alto = 0.0 # soltou: ele ainda desce uma vez ali
			elif absf(d.y) > absf(d.x) * 0.7: alto = clampf(alto - d.y * 8.0, 0.0, 1.0); fase_ = acos(clampf(alto * 2.0 - 1.0, -1.0, 1.0)) # a mao desce, o amassador desce
			else: fase_ += absf(d.x) * 38.0; alto = 0.5 + 0.5 * cos(fase_) # de lado, ele sobe e desce no proprio passo
			var q := m.plano(1.4)
			var l := p.to_local(q)
			var al := Vector2(p.position.x + clampf(l.x, -Termico.VAO.x + 0.55, Termico.VAO.x - 0.55), p.position.z + clampf(l.z, -Termico.VAO.y + 0.50, Termico.VAO.y - 0.50))
			xz.x = lerpf(xz.x, al.x, 1.0 - exp(-dt * 13.0)); xz.y = lerpf(xz.y, al.y, 1.0 - exp(-dt * 5.0))
			var chao := 0.16 + 0.26 * p.liso()
			y = lerpf(y, chao + 1.15 * alto, 1.0 - exp(-dt * 26.0))
			var de := Transform3D(Basis(Vector3.RIGHT, 0.10) * Basis(Vector3.BACK, clampf((al.x - xz.x) * -0.12, -0.25, 0.25)), Vector3(xz.x, y, xz.y))
			a.transform = a.transform.interpolate_with(de, 1.0 - exp(-dt * 24.0))
			if y < chao + 0.16 and not desceu:
				desceu = true
				var foi := p.amassa(p.to_local(Vector3(xz.x, 0, xz.y)))
				Som.toca("amassa", clampf(0.45 + foi * 0.5, 0.45, 1.0), lerpf(0.92, 1.12, p.liso())); m.treme(0.10 + 0.12 * minf(1.0, foi), 0.04)
				j.quica(p, 0.012)
				if foi > 0.5: respinga(p.to_global(p.to_local(Vector3(xz.x, 0, xz.y))) + Vector3(0, 0.5, 0))
			elif y > chao + 0.42: desceu = false
			var g := p.falta(p.to_local(Vector3(xz.x, 0, xz.y)))
			segue_(p.to_global(g) + Vector3(0, 1.4, 0))
		if p.liso() < 0.93: _volta_amassador(a); await espera(0.36)
	j.guia = {}
	p.alisa()
	Som.nota(2, 0.5)
	for i in 2: # bate na borda para soltar o creme
		anda(a, POTE + Vector3(1.0, 1.9, -0.2), 0.12); await espera(0.13)
		anda(a, POTE + Vector3(1.0, 1.35, -0.2), 0.07); await espera(0.07)
		Som.toca("toque_plastico", 0.6, 1.1); m.treme(0.15, 0.03)
	arco(a, Vector3(-27.0, 0.6, -1.0), 0.8, null, 2.4) # e vai para a pia
	mesa.erase("amassador")
	j.create_tween().tween_callback(a.queue_free).set_delay(0.9)
	while m.segura: await quadro
	j.vai("bancada", 0.8)
	j.hud.mostra("FECHA_POTE")
	await leva_ate([mesa.termico_tampa], POTE, 1.9, func(n: Node3D) -> void:
		j.fis.tira(n); j.brinq.erase(n); mesa.erase("termico_tampa")
		n.reparent(p)
		var w := j.create_tween()
		w.tween_property(n, "position", Vector3(0, 1.0, 0), 0.12)
		w.tween_property(n, "position", Vector3(0, Termico.TOPO - 0.22, 0), 0.10).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		w.tween_property(n, "position", Vector3(0, Termico.TOPO - 0.18, 0), 0.08)
		n.rotation = Vector3.ZERO; n.name = "tampinha"
		await espera(0.21)
		Som.toca("poc", 1.0, 0.85); m.treme(0.5, 0.06), 1.9)
	mesa.erase("termico"); j.fis.tira(p); p.queue_free()
	_poe_pote()
	j.quica(pote_cheio, 0.06)
	await espera(0.45)
var pote_cheio: Termico ## o que viaja; depois da aula volta o pote sujo
func _poe_pote() -> void:
	var p := Termico.new(true)
	j.add_child(p)
	p.position = POTE; p.set_meta("lembra", "L_TERMICO")
	nova("creme_de_abobora", p, 6, 4, 2, POTE)
	j.fis.larga(p)
	pote_cheio = p
func _volta_amassador(a: Node3D) -> void:
	var de := a.transform
	var t := j.create_tween()
	t.tween_method(func(x: float) -> void: a.transform = de.interpolate_with(_no_pote(), smoothstep(0.0, 1.0, x)); a.position.y += 0.8 * sin(PI * x), 0.0, 1.0, 0.34)
	a.set_meta("tw", t)
func respinga(p: Vector3) -> void: ## umas gotinhas de creme saltam e somem no proprio pote
	for i in 3:
		var c := Pecas.migalha(randf_range(0.05, 0.10), Color(0.98, 0.58, 0.12))
		j.add_child(c)
		c.global_position = p
		var d := Vector3(clampf(p.x + randf_range(-0.8, 0.8), POTE.x - 1.3, POTE.x + 1.3), 0.40, clampf(p.z + randf_range(-0.6, 0.6), POTE.z - 0.75, POTE.z + 0.75))
		pula(c, d, 0.6, randf_range(0.22, 0.32)).tween_callback(c.queue_free)
# ---------------------------------------------------------------- milho
func milho() -> void:
	j.vai("debulha", 0.9)
	var g: Milho = mesa.milho
	var f: Node3D = mesa.faca
	var casa: Array = f.get_meta("casa")
	j.hud.mostra("DEBULHA")
	quadro.connect(_som_graos)
	var q := 0
	var fio := ESPIGA + Vector3(0, 0.60, 0) # a altura em que a lamina corre
	var frente := [g.x_da(0) - 0.15] # onde a lamina esta
	while q < 4:
		var pra := 1.0 if q % 2 == 0 else -1.0
		guia(f, meio_de(f), fio + Vector3(frente[0], 0, 0))
		j.guia["esfrega"] = true
		await pega([f])
		j.fis.tira(f)
		var est := [q, 0.0, 0.0, 0.0] # quarto da vez, quanto ja encostou, quanto ainda gira a espiga, caminho desde o ultimo som
		await leva(f, 1.9, func(dt: float) -> bool:
			var k := 1.0 - exp(-dt * 18.0)
			if est[0] >= 4: return true
			var lado: float = 1.0 if est[0] % 2 == 0 else -1.0
			var p := m.plano(fio.y)
			if est[2] > 0.0: # a espiga rola um quarto de volta para mostrar a proxima face
				est[2] = maxf(0.0, est[2] - dt / 0.34)
				g.gira(lerpf(g.quarto(est[0]), g.quarto(est[0] - 1), smoothstep(0.0, 1.0, est[2])))
				est[1] = 0.0
			var perto_: bool = absf(p.z - fio.z) < 1.7 and absf(p.x - fio.x) < 3.6
			est[1] = minf(1.0, est[1] + dt * 6.0) if perto_ and est[2] <= 0.0 else maxf(0.0, est[1] - dt * 5.0)
			var fim_: float = lado * (Milho.COMP * 0.5 + 0.20)
			if est[1] >= 1.0:
				var antes: float = frente[0]
				var quer := clampf(p.x - fio.x, minf(antes, fim_), maxf(antes, fim_)) if lado > 0.0 else clampf(p.x - fio.x, minf(fim_, antes), maxf(fim_, antes))
				frente[0] = move_toward(antes, quer, dt * 5.5)
				_feito = is_equal_approx(frente[0], quer)
				est[3] += absf(frente[0] - antes)
				var n := g.corta(est[0], frente[0], lado > 0.0)
				if n > 0 and est[3] > 0.16: est[3] = 0.0; Som.toca("debulha", 0.75, randf_range(0.92, 1.10)); m.treme(0.08, 0.02)
				if absf(frente[0] - fim_) < 0.02:
					est[0] += 1
					Som.nota(est[0] - 1, 0.4)
					if est[0] < 4: est[2] = 1.0; Som.toca("rolinho", 0.5, 1.1)
					else: m.larga(); j.guia = {}; return true
			segue_(fio + Vector3(clampf(frente[0] + lado * 0.9, -2.3, 2.3), 0, 0))
			if perto_ or est[2] > 0.0:
				var r := Vector3(-lado * (PI / 2 - 0.22), PI / 2, 0.0)
				f.quaternion = f.quaternion.slerp(Quaternion.from_euler(r), k)
				var alto := lerpf(0.75, 0.0, est[1])
				f.global_position = f.global_position.lerp(fio + Vector3(frente[0], alto, 0) - f.global_basis * MEIO_LAMINA, 1.0 - exp(-dt * 24.0))
				return true
			f.quaternion = f.quaternion.slerp(Quaternion.from_euler(Vector3(0.10, PI / 2, 0)), k)
			return false, 1.0)
		q = est[0]
		if q < 4:
			anda(f, f.global_position + Vector3(0, 0.9, 0.2), 0.14); await espera(0.15)
			f.quaternion = f.quaternion.normalized()
			anda(f, casa[0], 0.35, casa[1]); await espera(0.36)
			j.fis.poe(f, "metal", 1.0)
	j.guia = {}
	anda(f, f.global_position + Vector3(0, 1.0, 0.3), 0.16)
	await espera(0.17)
	anda(f, casa[0], 0.35, casa[1]).chain().tween_callback(func() -> void: j.fis.poe(f, "metal", 1.0))
	Som.nota(4, 0.5)
	while m.segura: await quadro
	# o sabugo vai para a composteira
	j.fis.tira(g)
	var s := g.sabugo
	s.reparent(j); s.remove_meta("sem_corpo"); s.name = "casca_sabugo"
	g.sabugo = null
	j.vai("preparo", 0.7)
	j.hud.mostra("SABUGO")
	await leva_ate([s], bowl.position, 2.4, func(n: Node3D) -> void: await no_lixo(n))
	await _enche_copinho(g)
	quadro.disconnect(_som_graos)
	mesa.erase("milho")
	nova("milho", g, 3, 2, 2, COPO)
	j.quica(g, 0.08); Som.nota(5, 0.5)
	j.fis.larga(g)
	await espera(0.35)
const MEIO_LAMINA := Vector3(0.10, 0.06, 0) ## o ponto da lamina que corre pela espiga
var _t_grao := 0.0
func _som_graos(dt: float) -> void: ## cada punhado de graos que pousa faz a sua chuvinha
	var g: Variant = mesa.get("milho")
	if not is_instance_valid(g): return
	_t_grao += dt
	if (g as Milho).caiu > 0 and _t_grao > 0.055:
		Som.toca_em("grao", j.lado((g as Node3D).position), clampf(0.25 + (g as Milho).caiu * 0.05, 0.25, 0.8), randf_range(0.9, 1.15))
		(g as Milho).caiu = 0; _t_grao = 0.0
func _enche_copinho(g: Milho) -> void:
	j.hud.mostra("JUNTA_MILHO")
	var monte := Node3D.new() # onde a mao pega
	j.add_child(monte)
	monte.position = MONTE; monte.set_meta("aabb", AABB(Vector3(-1.9, 0, -0.85), Vector3(3.8, 0.75, 1.7)))
	while g.no_monte() > 0:
		guia(monte, g.meio_do_monte(), COPO + Vector3(0, 1.3, 0))
		await pega([monte], 0.1)
		g.punhado(ceili(Milho.N / 2.0))
		Som.toca("graos", 0.9); m.treme(0.12, 0.03)
		var p := m.plano(1.6)
		while m.segura:
			var dt: float = await quadro
			p = m.plano(1.75)
			g.leva_mao(Vector3(p.x, 1.75, p.z), dt)
		var ok := Vector2(p.x - COPO.x, p.z - COPO.z).length() < 1.5
		g.solta_mao(ok)
		if ok: Som.toca("graos", 0.8, 1.15); j.quica(g.copo, 0.05)
		while g.voando() > 0: await quadro
	monte.queue_free()
# ---------------------------------------------------------------- kiwi
func kiwi() -> void:
	j.vai("kiwi", 0.9)
	var k: Kiwi = mesa.kiwi
	var f: Node3D = mesa.faca
	var casa: Array = f.get_meta("casa")
	j.hud.mostra("CORTA_KIWI")
	var meio := KIWI + Vector3(0, Kiwi.MEIO, 0)
	while k.corte < 1.0:
		guia(f, meio_de(f), meio + Vector3(0, 0, 0.9))
		j.guia["esfrega"] = true
		await pega([f])
		j.fis.tira(f)
		var est := [0.0, m.plano(meio.y), 0, 0.0, 0.0] # quanto ja encostou, onde a mao estava, ultimo dente, tremor, quanto a mao ja pediu e a faca ainda nao cortou
		await leva(f, 1.8, func(dt: float) -> bool:
			var q := m.plano(meio.y)
			var d := q - (est[1] as Vector3); d.y = 0.0
			est[1] = q
			var perto_: bool = Vector2(q.x - meio.x, q.z - meio.z).length() < (3.4 if est[0] > 0.5 else 2.3)
			est[0] = minf(1.0, est[0] + dt * 5.0) if perto_ else maxf(0.0, est[0] - dt * 6.0)
			if est[0] <= 0.0:
				f.quaternion = f.quaternion.slerp(Quaternion.from_euler(Vector3(0.10, PI / 2, 0)), 1.0 - exp(-dt * 14.0))
				return false
			est[4] = minf(est[4] + d.length(), 1.3)
			if est[0] >= 1.0:
				var passo := minf(est[4], dt * 14.0)
				est[4] -= passo
				_feito = est[4] <= 0.0
				k.corte = minf(1.0, k.corte + passo / 5.2)
				k.rotation.y = -k.corte * TAU
				est[3] = lerpf(est[3], passo / maxf(dt, 0.0001), 1.0 - exp(-dt * 10.0))
				var de := int(k.corte * Kiwi.DENTES * 2.0)
				if de != est[2]: est[2] = de; Som.toca("fura_kiwi", 0.8, 1.06 if de % 2 else 0.94); m.treme(0.10, 0.02)
				if k.corte >= 1.0: m.larga(); j.guia = {}
			var a := PI / 2 # a faca entra pela frente
			var dente := Kiwi.dente(a + k.corte * TAU)
			var fundo: float = 0.42 * absf(cos(k.corte * Kiwi.DENTES * TAU)) * est[0] # a cada ponta, entra; no meio, quase sai
			var alvo := meio + Vector3(0, Kiwi.AMP * dente, Kiwi.R + 0.10 - fundo + 0.9 * (1.0 - est[0]))
			f.quaternion = f.quaternion.slerp(Quaternion.from_euler(Vector3(0.45 * signf(sin(k.corte * Kiwi.DENTES * TAU)), PI / 2, -0.36)), 1.0 - exp(-dt * 16.0))
			f.global_position = f.global_position.lerp(alvo - f.global_basis * EtapasCalor.PONTA, 1.0 - exp(-dt * 26.0))
			return true, 0.5)
		anda(f, f.global_position + Vector3(0, 0.9, 0.8), 0.16); await espera(0.17)
		anda(f, casa[0], 0.4, casa[1])
		await espera(0.41)
		j.fis.poe(f, "metal", 1.0)
	j.guia = {}
	k.rotation.y = 0.0
	Som.nota(2, 0.5)
	await _torce_kiwi(k)
func _torce_kiwi(k: Kiwi) -> void:
	j.hud.mostra("TORCE_KIWI")
	var h := j.get_viewport().get_visible_rect().size.y
	const CEDE := 0.72
	while absf(k.torce) < CEDE:
		var c := KIWI + Vector3(0, 1.5, 0)
		guia(k, c, c + Vector3(2.6, 0, 0))
		await pega([k], 0.35)
		Som.toca("pega", 0.7)
		var x0 := m.pos.x
		var tic := 0.0
		var quer := 0.0
		while (m.segura or absf(quer) >= 0.55) and absf(k.torce) < CEDE: # torceu o bastante e soltou: a fruta ainda cede sozinha
			var dt: float = await quadro
			var a := k.torce
			if m.segura or m.soltou: quer = clampf((m.pos.x - x0) / (h * 0.30), -1.0, 1.0) * 0.85
			if not m.segura and absf(quer) >= 0.55: quer = 0.85 * signf(quer)
			k.torce = lerpf(a, quer, 1.0 - exp(-dt * (6.0 if m.segura else 12.0))) # a fruta segura, e vai cedendo
			tic += absf(k.torce - a)
			k.scale = Vector3(1.0 + 0.05 * absf(k.torce), 1.0 - 0.06 * absf(k.torce), 1.0 + 0.05 * absf(k.torce))
			if tic > 0.10: tic = 0.0; Som.toca("torce_kiwi", 0.45 + 0.5 * absf(k.torce), 0.9 + 0.3 * absf(k.torce)); m.treme(0.12, 0.03)
		if absf(k.torce) < CEDE:
			j.create_tween().tween_property(k, "torce", 0.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			j.create_tween().tween_property(k, "scale", Vector3.ONE, 0.22)
			await espera(0.24)
	j.guia = {}
	Som.toca("abre_kiwi", 1.0); m.treme(0.5, 0.05)
	var gi := k.torce
	mesa.erase("kiwi"); j.fis.tira(k); k.queue_free()
	var l: Array[MeshInstance3D] = []
	for i in 2:
		var x := Kiwi.meia()
		j.add_child(x); l.append(x)
		x.set_meta("lembra", "L_KIWI")
	l[0].position = KIWI
	var de := KIWI + Vector3(0, Kiwi.ALTO, 0)
	l[1].position = de; l[1].rotation = Vector3(PI, gi, 0)
	# a de cima sobe, vira no ar e mostra a flor
	var w := j.create_tween()
	w.tween_method(func(x: float) -> void:
		l[1].position = de.lerp(KIWI + Vector3(1.0, 1.5, 0.4), smoothstep(0.0, 1.0, x)) + Vector3(0, 1.3 * sin(PI * x), 0)
		l[1].quaternion = Quaternion.from_euler(Vector3(PI, gi, 0)).slerp(Quaternion.IDENTITY, smoothstep(0.15, 0.9, x)), 0.0, 1.0, 0.55)
	await espera(0.62)
	Som.nota(4, 0.5)
	j.vai("bancada", 0.9)
	await espera(0.35)
	for i in 2:
		arco(l[1 - i], METADES[i], 0.6, Vector3(0, 0.6 * i, 0), 1.2 + 0.4 * i)
		await espera(0.12)
	await espera(0.52)
	Som.toca("toque_mole", 0.8)
	for i in 2:
		nova("kiwi", l[1 - i], 3, 3, 2, METADES[i])
		j.quica(l[1 - i], 0.06); j.fis.larga(l[1 - i])
	await espera(0.35)
# ---------------------------------------------------------------- cha
func cha() -> void:
	j.vai("cha", 0.9)
	j.hud.mostra("CHA")
	var ag: Agua = garrafa.get_node("agua")
	var c: Node3D = mesa.chaleira
	(c.get_node("vapor") as Vapor).emitting = false # inclinada, o vapor sairia pelo lado errado
	var v := Vapor.new(Vector2(0.16, 0.16), 7, false, 1.0)
	garrafa.add_child(v)
	v.position = Vector3(0, 2.3, 0)
	await derrama(c, garrafa, {"bico": BICO, "inc": 0.86, "boca": 2.45, "folga": 0.40, "dx": -0.05, "fundo": 0.10, "cheio": 1.62, "raio": 0.085, "grosso": 0.0, "cor": Color(0.93, 0.97, 1.0, 0.30), "som": "coco", "tom": 1.0, "dura": 3.6, "vista": "cha",
		"cam": [Vector3(-1.0, 2.6, 0), Vector3(1.4, 4.6, 14.5), 32.0]}, func(x: float, f: float) -> void:
			ag.nivel = 1.55 * x; ag.agita = maxf(ag.agita, f * 0.75); v.emitting = x > 0.15)
	(c.get_node("vapor") as Vapor).emitting = true
	await _mergulha(ag)
	v.emitting = false
	j.create_tween().tween_callback(v.queue_free).set_delay(3.0)
	await fecha_garrafa()
func _mergulha(ag: Agua) -> void: ## o saquinho entra e sai, e a cor desce
	var s: Node3D = mesa.saquinho
	j.hud.mostra("MERGULHA")
	j.olha(GARRAFINHA + Vector3(0.6, 7.2, 13.0), GARRAFINHA + Vector3(-0.1, 1.7, 0), 25.0, 0.9)
	var boca := GARRAFINHA + Vector3(0, 3.35, 0)
	var tinge := 0.0
	_tom_do_cha(garrafa, 0.0)
	var larga := func() -> void: arco(s, SAQUINHO, 0.4, DEITADO, 0.6)
	var na_boca := false
	while tinge < 1.0:
		guia(s, meio_de(s), GARRAFINHA + Vector3(0, 1.0, 0) if na_boca else boca)
		j.guia["esfrega"] = true
		await pega([s], 0.3, [[garrafa]] if na_boca else [])
		Som.toca("toque_mole", 0.6)
		j.fis.tira(s)
		var ant := s.position.y
		var molhou := false
		while m.ainda(1.1 if absf(m.plano_z(GARRAFINHA.z).x - GARRAFINHA.x) < 1.3 else 0.0) and tinge < 1.0:
			var dt: float = await quadro
			var q := m.plano_z(GARRAFINHA.z)
			if not na_boca:
				var al := Vector3(q.x, maxf(q.y, 0.3), GARRAFINHA.z)
				if absf(q.x - GARRAFINHA.x) < 1.3 and (q.y > 1.6 or not m.segura): al = boca
				if absf(al.x - s.position.x) > 0.3: al.y = maxf(al.y, 3.0) # por cima do gargalo, nunca pelo vidro
				if s.position.y < 2.6 and absf(s.position.x - GARRAFINHA.x) < 1.5: al.x = s.position.x
				s.position = s.position.lerp(al, 1.0 - exp(-dt * 14.0))
				s.rotation = Vector3(lerp_angle(s.rotation.x, 0.0, 1.0 - exp(-dt * 9.0)), lerp_angle(s.rotation.y, 0.0, 1.0 - exp(-dt * 9.0)), 0) # levantado pelo fio, ele fica em pe
				na_boca = s.position.distance_to(boca) < 0.25
				ant = s.position.y
				continue
			if absf(q.x - GARRAFINHA.x) > 2.4 and s.position.y > 2.5: na_boca = false; break # puxou para fora
			var y := clampf(q.y - 0.4, 0.28, 3.3) if m.segura else 0.9 # solto, ele desce e fica de molho
			s.position = s.position.lerp(Vector3(GARRAFINHA.x, y, GARRAFINHA.z), 1.0 - exp(-dt * 13.0))
			var d := absf(s.position.y - ant); ant = s.position.y
			var dentro := s.position.y < 1.35
			if dentro != molhou:
				molhou = dentro
				Som.toca("gota" if not dentro else "ploc", 0.6, 1.2); ag.agita = 0.6
			if dentro:
				tinge = minf(1.0, tinge + d * 0.105 + dt * 0.045)
				_tom_do_cha(garrafa, tinge)
				ag.agita = maxf(ag.agita, minf(0.5, d * 6.0))
			s.rotation.z = lerpf(s.rotation.z, 0.12 * sin(Time.get_ticks_msec() * 0.004), 1.0 - exp(-dt * 5.0))
			segue_(GARRAFINHA + Vector3(0, (1.05 + 0.75 * sin(Time.get_ticks_msec() * 0.007)) + 0.4, 0))
		if tinge < 1.0 and not na_boca: # largado fora da garrafa: volta para o balcao. Dentro dela, fica de molho, esperando a mao
			larga.call()
			await espera(0.42)
	j.guia = {}
	Som.nota(2, 0.5)
	anda(s, boca + Vector3(0, 0.3, 0), 0.35)
	await espera(0.36)
	for i in 2: Som.toca("gota", 0.5, 1.1 + 0.1 * i); await espera(0.14)
	mesa.erase("saquinho"); j.brinq.erase(s)
	s.name = "casca_cha"
	j.vai("cha", 0.8)
	var fio: Node3D = s.get_node("fio")
	var w := s.create_tween().set_parallel().set_trans(Tween.TRANS_SINE) # solto da mao, o fio dobra em cima dele
	w.tween_property(fio, "rotation:x", 2.95, 0.40); w.tween_property(fio, "scale:y", 0.36, 0.40)
	arco(s, bowl.position + Vector3(0, 2.6, 0), 0.55, Vector3(0.4, 0.5, 0.3), 0.9)
	await espera(0.56)
	await no_lixo(s)
	while m.segura: await quadro
func _tom_do_cha(g: Node3D, x: float) -> void: ## x = quanto a agua ja tomou de cor. O tom do computador (AgX) lava o ambar: la ele e mais fundo
	var mt := (g.get_node("agua") as Agua).material_override as ShaderMaterial
	mt.set_shader_parameter("tinge", x)
	if Jogo.rico(): mt.set_shader_parameter("cha", Color(0.87, 0.51, 0.02, 0.82))
	for v: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false) + ([g] if g is MeshInstance3D else []): # com cor la dentro, a parede de vidro nao pode embacar
		var s := v.material_override as ShaderMaterial
		if s and s.shader.resource_path.ends_with("/vidro.gdshader"): s.set_shader_parameter("limpo", x); s.set_shader_parameter("cor", Color(0.72, 0.90, 0.92).lerp(Color(0.98, 0.84, 0.60), x))
func _cor_do_cha(g: Node3D) -> Node3D:
	_tom_do_cha(g, 1.0)
	return g
# ---------------------------------------------------------------- 3. encaixar
func forma(tipo: String, ini := 0, fim := 0) -> Vector3i: return Grade.forma_paes(fim - ini) if tipo == "pao_de_queijo" else super(tipo, ini, fim)
func pedaco(_tipo: String, ini: int, fim: int) -> Node3D:
	var n := Paes.new(ini, fim)
	n.set_meta("lembra", "L_PAO_QUEIJO")
	return n
func passo_de(_tipo: String) -> float: return Paes.PASSO
func farelo_de(_tipo: String) -> Color: return Color(0.95, 0.80, 0.45)
func mundo(d: Dictionary) -> Vector3: return super(d) - Vector3(0, 0.02 if d.base >= 2 else 0.0, 0) ## o que pousa em cima assenta de verdade
func encaixar() -> void:
	j.hud.desfaz.text = tr("DESFAZ_PAES")
	await super()
	j.hud.desfaz.text = tr("DESFAZ")
## um toque entre dois paes os separa; arrastar leva a tira
func toque(d: Dictionary) -> bool:
	if d.tipo != "pao_de_queijo" or d.posta or d.fim - d.ini < 2: return false
	var b: Paes = d.no
	var p0 := m.pos
	var k := b.vao_de(m.plano(b.global_position.y + Paes.ALT))
	b.destaca(k)
	Som.toca("unha", 0.4)
	while m.segura:
		if m.pos.distance_to(p0) > 11.0 or m.gira != 0:
			if m.gira != 0: d.rot = (d.rot + m.gira + 4) % 4; Som.toca("pega", 0.9, 1.2)
			b.destaca(-1)
			return false
		await quadro
	Som.toca("separa_pao", 1.0); m.treme(0.4, 0.05)
	parte(d, k)
	await espera(0.12)
	return true
func parte(d: Dictionary, k: int, guarda := true) -> Array:
	var r := super(d, k, guarda)
	var l: Array = pecas.filter(func(x: Dictionary) -> bool: return x.id in r).map(func(x: Dictionary) -> Node3D: return x.no)
	if guarda and l.size() == 2: _fio_de_queijo(l[0], l[1])
	return r
func _fio_de_queijo(um: Paes, outro: Paes) -> void: ## o queijo ainda estica entre os dois e arrebenta
	var fios: Array[MeshInstance3D] = []
	for i in 4:
		var x := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.028; c.bottom_radius = 0.028; c.height = 1.0; c.radial_segments = 8; c.rings = 1
		x.mesh = c; x.material_override = Pecas.fosco(Color(1.0, 0.93, 0.70), 0.4); x.set_meta("sem_corpo", true)
		j.add_child(x); fios.append(x)
	var t := j.create_tween()
	var dois: Array = [um, outro] # na lista, e nao soltos: outro corte logo depois pode apagar um deles
	t.tween_method(func(q: float) -> void:
		if not is_instance_valid(dois[0]) or not is_instance_valid(dois[1]):
			for x in fios: x.visible = false
			return
		var a: Paes = dois[0]
		var b: Paes = dois[1]
		var pa := a.global_transform * Vector3((a.fim - a.ini) * Paes.PASSO * 0.5 - 0.08, 0, 0)
		var pb := b.global_transform * Vector3(-(b.fim - b.ini) * Paes.PASSO * 0.5 + 0.08, 0, 0)
		for i in 4:
			var o := Vector3(0, 0.12 + 0.07 * i, 0) + a.global_basis.z * (0.20 * (i - 1.5)) * 0.7
			var u := pa + o
			var v := pb + o + Vector3(0, 0.03 * sin(i * 2.0), 0)
			var y := v - u
			var some_ := clampf(1.0 - (q - 0.35 - 0.12 * i) * 4.0, 0.0, 1.0)
			fios[i].visible = some_ > 0.0
			var ey := y.normalized() if y.length() > 0.01 else Vector3.RIGHT
			var ex := ey.cross(Vector3.UP).normalized() if absf(ey.y) < 0.95 else Vector3.RIGHT
			fios[i].global_transform = Transform3D(Basis(ex * some_, ey * maxf(0.02, y.length()), ex.cross(ey) * some_), (u + v) * 0.5 - Vector3(0, 0.05 * q, 0)), 0.0, 1.0, 0.9)
	t.tween_callback(func() -> void:
		for x in fios: x.queue_free())
func poe_na(d: Dictionary, o: Dictionary, ja := false) -> void:
	await super(d, o, ja)
	ve_vapor(ja)
func sai(d: Dictionary) -> void:
	super(d)
	ve_vapor()
var _esfriou := false
func ve_vapor(ja := false) -> void: ## em cima do pote quente o pao fica macio na hora; com tudo arrumado, o que ficou longe esfria
	var postas := pecas.filter(func(d: Dictionary) -> bool: return d.posta)
	var frias: Array = Grade.frias(postas).map(func(d: Dictionary) -> int: return d.id)
	var tudo := postas.size() == pecas.size()
	var esfriou := false
	for d in pecas:
		if d.tipo != "pao_de_queijo": continue
		var q: bool = d.posta and not d.id in frias
		var f: bool = d.posta and tudo and not q
		if d.get("quente", false) != q:
			d["quente"] = q
			if q and not ja: _afofa(d.no)
		if d.get("frio", false) != f:
			d["frio"] = f
			if ja: (d.no as Paes).duro = 1.0 if f else 0.0
			else: (d.no as Node3D).create_tween().tween_property(d.no, "duro", 1.0 if f else 0.0, 0.7).set_trans(Tween.TRANS_SINE)
			esfriou = esfriou or f
	if ja or not esfriou: return
	Som.toca("murcha", 0.6, 0.8)
	if not _esfriou: _esfriou = true; j.hud.lembra("ESFRIOU")
func _afofa(n: Node3D) -> void: ## uma nuvenzinha sobe em volta dele
	var a := Pecas.limites(n).size
	var v := Vapor.new(Vector2(maxf(0.4, a.x * 0.42), 0.4), 5 + int(a.x * 2.0), true, 1.1)
	j.add_child(v)
	v.global_position = n.global_position + Vector3(0, 0.35, 0); v.rotation.y = n.rotation.y
	v.emitting = true
	Som.toca("vapor", 0.9)
	j.create_tween().tween_callback(v.queue_free).set_delay(2.0)
	await espera(0.10)
	if is_instance_valid(n): j.quica(n, 0.16)
func resolve_tudo() -> Dictionary: return _resolve(pecas.map(medidas))
func _resolve(ps: Array) -> Dictionary: ## de preferencia com os paes no vapor
	var r := grade.resolve(ps, 6000, true)
	return r if not r.is_empty() else grade.resolve(ps)
func _dica_encaixe(fal: Array, falhou: bool) -> void:
	j.hud.mostra("ENCAIXA")
	var ps: Array = fal.map(medidas)
	var tiras: Array = fal.filter(func(d: Dictionary) -> bool: return d.tipo == "pao_de_queijo" and d.fim - d.ini > 1)
	var inteira: bool = not tiras.is_empty() and tiras[0].fim - tiras[0].ini == Paes.N
	var r := {} if inteira else _resolve(ps) # os cinco grudados nao cabem em lancheira nenhuma: nem procura, porque a busca inteira custaria um engasgo
	if not r.is_empty():
		for d: Dictionary in fal:
			if r[d.id].base == 0: _guia_peca(d, r[d.id]); return # primeiro o fundo
		_guia_peca(fal[0], r[fal[0].id]); return
	tiras.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.fim - a.ini > b.fim - b.ini)
	for seco: bool in [true, false]: # onde separar: de preferencia um corte que ainda deixe todos no vapor
		for d: Dictionary in tiras:
			var resto: Array = ps.filter(func(x: Dictionary) -> bool: return x.id != d.id)
			var meio: int = (d.ini + d.fim) / 2
			for k: int in [meio, meio + 1, meio - 1, meio + 2]:
				if k <= d.ini or k >= d.fim: continue
				var duas: Array = [[d.ini, k], [k, d.fim]].map(func(x: Array) -> Dictionary: var f := Grade.forma_paes(x[1] - x[0]); return {"id": -1 - x[0], "w": f.x, "h": f.y, "alt": f.z, "fragil": true, "classe": Grade.SECO, "tipo": "pao_de_queijo"})
				if grade.resolve(resto + duas, 2500, seco).is_empty(): continue
				j.hud.mostra("SEPARA_PAO")
				guia(d.no, (d.no as Paes).marca(k))
				j.guia["marca"] = k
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
# ---------------------------------------------------------------- 4 a 7
func miolo() -> Dictionary: return {"no": "luvas", "dica": "LUVAS", "y": 0.10, "som": "pano", "tom": 1.1, "fora": Vector3(-10.4, 0, 3.7), "arco": 2.3, "saem": ["assadeira", "pires", "papel"]}
func cartela_de() -> Array: return ["ad_gorro", "ad_luva", "ad_dente", "ad_gato", "ad_bicicleta", "ad_folha", "ad_coracao", "ad_estrela", "ad_flor", "ad_sol", "bottom_a", "bottom_b", "bottom_c"]
func carimbos() -> Array: return ["ad_coracao", "ad_dente", "ad_gato", "ad_estrela"]
func fechar() -> void:
	if is_instance_valid(pote_cheio) and pote_cheio.vapor: pote_cheio.vapor.emitting = false
	await super()
# ---------------------------------------------------------------- 9. o dia passa
func ambiente(q: int) -> void:
	if q == 0: Som.laco("amb_passaros", 0.35); Som.laco("vento", 0.7)
	elif q == 1: Som.laco("amb_passaros", 0.15); Som.laco("vento", 0.4); Som.laco("amb_mar", 0.8)
	else: Som.laco("vento", 0.25); Som.laco("noite", 0.15)
func no_vidro() -> bool: ## o dedo no vidro embacado
	var v := vidro_frio
	if not is_instance_valid(v) or v.forca < 0.22: return false
	var p := m.plano_z(v.position.z)
	if not v.dentro(p) or j.escolhe(j.brinq.filter(func(n: Variant) -> bool: return is_instance_valid(n) and not str((n as Node).get_meta("lembra", "")).begins_with("L_JANELA")), 0.0): return false
	Som.toca("unha", 0.3, 0.8)
	v.passa(p, p)
	var vel := 0.0
	while m.segura:
		var dt: float = await quadro
		var q := m.plano_z(v.position.z)
		if v.dentro(q, 0.3): v.passa(p, q)
		v.pinta()
		vel = lerpf(vel, p.distance_to(q) / maxf(dt, 0.0001), 1.0 - exp(-dt * 12.0))
		Som.laco("dedo_vidro", clampf(vel * 0.05, 0.0, 0.8), -1.0, clampf(0.85 + vel * 0.012, 0.85, 1.25))
		p = q
	Som.laco("dedo_vidro", 0.0)
	return true
func ela_foi() -> void:
	super()
	for n: Node3D in [j.casa.capa, j.casa.galocha]: n.visible = false # o gorro e o cachecol foram com ela
	forno.queue_free()
func ela_volta() -> void:
	super()
	for n: Node3D in [j.casa.capa, j.casa.galocha]: n.visible = true
	vidro_frio.dela() # ela desenhou no vidro; so aparece quando ele embacar de novo
func volta_bilhete() -> void: # nao veio grudado na mochila: virou envelope
	bilhete.queue_free(); bilhete = null
# ---------------------------------------------------------------- 10. a volta
var envelope: Envelope
var tampinha: Node3D ## a tampa vermelha, que volta embaixo do pote
var colherinha: Node3D
func do_pote() -> Dictionary: return {"peca": "termico", "meio": Vector2(1.80, 1.20), "vao": Vector2(1.52, 0.92), "redondo": false, "espera": Vector3(-20.4, 0, 7.4), "seca": Vector3(-12.6, 0.17, -1.8), "pano": 0.70, "sobe": 1.35}
func suja_lancheira(calma: bool) -> void: # hoje a sujeira e creme de abobora
	for n: MeshInstance3D in [j.base, j.tampa_m, pote.get_child(0)]:
		var s := n.material_override as ShaderMaterial
		for k: Array in [["mancha_a", Vector3(1.0, 0.72, 0.28)], ["mancha_b", Vector3(0.96, 0.52, 0.10)], ["crosta_a", Vector3(0.94, 0.56, 0.14)], ["crosta_b", Vector3(0.80, 0.38, 0.06)], ["crosta_c", Vector3(0.54, 0.24, 0.04)]]: s.set_shader_parameter(k[0], k[1])
	await super(calma)
func restos(calma: bool) -> Array: ## o pao que ficou no vapor ela comeu; o que esfriou voltou inteiro, duro demais para um dente mole
	var dentro := j.cx.global_transform.affine_inverse()
	var frias: Array = Grade.frias(pecas).map(func(d: Dictionary) -> int: return d.id)
	var de := {}
	for d in pecas:
		if not de.has(d.tipo): de[d.tipo] = []
		var p: Vector3 = dentro * mundo(d)
		de[d.tipo].append({"p": Vector3(p.x, 0.22, p.z), "rot": d.rot, "frio": d.id in frias, "ini": d.get("ini", 0), "fim": d.get("fim", 0), "pw": d.pw, "ph": d.ph})
		(d.no as Node3D).queue_free()
	pecas.clear()
	var s: Array = []
	# o pote aberto, com a tampa embaixo, como um pires, e a colherzinha dentro
	var po: Dictionary = de.creme_de_abobora[0]
	tampinha = poe("termico_tampa", po.p, -po.rot * PI / 2, j.cx)
	tampinha.set_meta("sem_corpo", true)
	pote = Node3D.new()
	j.cx.add_child(pote)
	pote.position = po.p + Vector3(0, 0.17, 0); pote.rotation.y = -po.rot * PI / 2
	pote.add_child(Pecas.lavavel("termico", do_pote().meio))
	var pm: MeshInstance3D = pote.get_child(0)
	(pm.material_override as ShaderMaterial).set_shader_parameter("aro", Vector4(1.70, 1.10, 0.42, 0.0))
	colherinha = poe("colherzinha", Vector3(0.10, 0.28, 0.05), 0.35, pote)
	colherinha.rotation.z = 0.16; colherinha.set_meta("sem_corpo", true)
	if calma: await quadro
	_suja_pote(pm)
	if calma: await quadro
	var tomado: Array = [pote]
	for o: Dictionary in de.kiwi: # so a casquinha, raspada de colher
		var c := poe("kiwi_casca", o.p, -o.rot * PI / 2, j.cx); s.append(c); c.set_meta("lembra", "L_SOBRA_KIWI")
	var cp := poe("copinho", de.milho[0].p, -de.milho[0].rot * PI / 2, j.cx); s.append(cp); cp.set_meta("lembra", "L_SOBRA_MILHO")
	for i in 5: # uns graos no fundo do copinho
		var g := Pecas.criar("grao_milho")
		g.position = Vector3(0.24 * sin(i * 2.4), 0.13, 0.18 * cos(i * 1.9)); g.rotation = Vector3(i, i * 2.0, 0.5); g.set_meta("sem_corpo", true)
		cp.add_child(g)
	var qj: Dictionary = de.queijo_branco[-1]
	var q := poe("queijo_mordido", qj.p, 0.5, j.cx); s.append(q); q.set_meta("lembra", "L_SOBRA_QUEIJO")
	if calma: await quadro
	var ocupa := func(p: Vector3, m2: Vector2) -> bool: # alguem ja esta nesse chao?
		return (tomado + s).any(func(n: Node3D) -> bool: var a := (n.transform * Pecas.limites(n)); return absf(a.get_center().x - p.x) < a.size.x * 0.5 + m2.x and absf(a.get_center().z - p.z) < a.size.z * 0.5 + m2.y)
	for o: Dictionary in de.pao_de_queijo:
		if not o.frio: continue
		var n := Paes.new(o.ini, o.fim)
		n.duro = 1.0
		var m2 := Vector2(o.pw, o.ph) * CEL * 0.5 - Vector2(0.05, 0.05)
		var p: Vector3 = o.p
		var gi: float = -o.rot * PI / 2
		if ocupa.call(p, m2): # viajou em cima de alguem: agora desceu para um canto
			var c := canto_livre(tomado + s, Vector2((o.fim - o.ini) * Paes.PASSO * 0.5 - 0.04, 0.56))
			if c.folga < 0.0: n.free(); continue
			p = c.p; gi = c.giro
		j.cx.add_child(n)
		n.position = p; n.rotation.y = gi; s.append(n); n.set_meta("lembra", "L_SOBRA_PAO")
	if calma: await quadro
	envelope = Envelope.new(Salvo.le_imagem(nome_bilhete()))
	j.cx.add_child(envelope)
	var c := canto_livre(tomado + s, Envelope.TAM * 0.5, pote.position)
	while c.folga < 0.0 and s.size() > 1: # nao sobrou chao: ela comeu o queijo todo
		var x: Node3D = s.pop_back(); x.queue_free()
		c = canto_livre(tomado + s, Envelope.TAM * 0.5, pote.position)
	envelope.position = c.p; envelope.rotation.y = c.giro + 0.06
	if calma: await quadro
	var livre := func(p: Vector3, r: float) -> bool: return (tomado + s + [envelope]).all(func(n: Node3D) -> bool: return not (n.transform * Pecas.limites(n)).grow(r).has_point(p + Vector3(0, 0.1, 0)))
	for o: Dictionary in de.pao_de_queijo: # migalhas onde ela comeu
		for i in 5:
			var t := randf_range(0.05, 0.13)
			var p: Vector3 = o.p + Vector3(randf_range(-0.9, 0.9), t * 0.3, randf_range(-0.8, 0.8))
			if o.frio or not livre.call(p, 0.12) or absf(p.x) > 3.2 or absf(p.z) > 2.2: continue
			var f := Pecas.migalha(t, Color(0.95, 0.78, 0.42))
			j.cx.add_child(f); f.position = p; f.rotation = Vector3(randf_range(-0.3, 0.3), randf() * TAU, 0.0)
	return s
func _suja_pote(pm: MeshInstance3D) -> void: ## raspado de colher: riscos no fundo e creme seco no canto
	var ma := Mascara.new(pm, _relevo_de(pm))
	for i in 30: ma.pincel(Vector3(randf_range(-1.35, 1.35), 0, randf_range(-0.8, 0.8)), 0.42, Vector4(0.9, -1, -1, -1), 0.8)
	var fa := randf() * TAU
	for i in 74:
		var a := TAU * i / 74.0
		var g := 0.5 + 0.5 * sin(a * 3.0 + fa) * sin(a * 2.0 - fa * 1.7)
		if g < 0.28: continue
		var e := Vector2(signf(cos(a)) * pow(absf(cos(a)), 0.5) * 1.34, signf(sin(a)) * pow(absf(sin(a)), 0.5) * 0.74)
		ma.pincel(Vector3(e.x, 0, e.y), 0.09 + 0.13 * g, Vector4(-1, -1, -1, 0.55 + 0.45 * g), 0.9)
	for k in 4:
		for i in 14: ma.pincel(Vector3(-0.9 + i * 0.13, 0, -0.5 + k * 0.32 + 0.10 * sin(i * 0.5 + k)), 0.09 - absf(i - 6.5) * 0.007, Vector4(-1, -1, -1, 0.85), 0.8)
	ma.manda()
	pm.set_meta("masc", ma)
func dedo(mt: Mascara, calma: bool) -> void: ## um sorriso com janelinha, com o dedo sujo de creme
	var l: Array = []
	for i in 44: l.append([Vector2(cos(lerpf(PI + 0.22, TAU - 0.22, i / 43.0)), sin(lerpf(PI + 0.22, TAU - 0.22, i / 43.0))) * 1.15, 0.13])
	for i in 30: l.append([Vector2(lerpf(-1.10, 1.10, i / 29.0), -0.24 + 0.03 * sin(i * 0.6)), 0.10])
	for x: float in [-0.66, -0.24, 0.24, 0.66]:
		for i in 7: l.append([Vector2(x, -0.24 - i * 0.07 * (1.15 - absf(x))), 0.07])
	for i in 16: l.append([Vector2(0.0 + 0.13 * sin(i * 2.1), -0.36 - i * 0.032), 0.09]) # o dente que falta
	for x: float in [-0.55, 0.55]:
		for i in 6: l.append([Vector2(x, 0.62 - i * 0.05), 0.13])
	for i in l.size():
		if calma and i % 30 == 0: await quadro
		mt.pincel(Vector3((l[i][0] as Vector2).x, 0, 2.80 + (l[i][0] as Vector2).y), l[i][1], Vector4(1.0, -1, -1, -1), 1.0)
func achou() -> void: ## o envelope vem a mao, mostra para quem e, e abre so o bastante para se ver o que tem dentro
	if not is_instance_valid(envelope): return
	j.vai("abrir", 1.1)
	j.hud.mostra("OLHA_ENVELOPE")
	await espera(1.1)
	guia(envelope, meio_de(envelope))
	await clica([envelope], 0.25)
	j.hud.mostra("")
	Som.toca("papel", 1.0)
	envelope.reparent(j)
	var a := envelope.global_transform
	var dist := 2.3 / tan(deg_to_rad(j.cam.fov) / 2.0)
	var b := j.cam.global_transform * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.05, -dist))
	j.hud.fala("ENVELOPE")
	var fala2 := false
	var t := 0.0
	while t < 12.0:
		t += await quadro
		var o := b
		o.basis = b.basis * Basis(Vector3.BACK, 0.05 * sin(t * 1.1)) * Basis(Vector3.RIGHT, 0.05 * sin(t * 0.8))
		envelope.global_transform = a.interpolate_with(o, smoothstep(0.0, 0.8, t))
		if m.apertou and not j.hud.ocupado() and t > 0.9:
			m.larga()
			if fala2: break
			fala2 = true; t = 1.0
			Som.toca("dobra", 0.8); Som.toca("dente", 0.7)
			j.create_tween().tween_property(envelope, "aba", 1.0, 0.45).set_trans(Tween.TRANS_SINE)
			j.hud.fala("DENTE")
		j.guia = {"no": envelope, "de": envelope.global_position}
	j.guia = {}
	j.hud.fala("")
	Som.toca("dobra", 0.6, 1.1)
	j.create_tween().tween_property(envelope, "aba", 0.0, 0.3)
	await espera(0.3)
	j.olha(FADA[0], FADA[1], FADA[2], 1.3) # e vai para a porta da geladeira, esperar a noite
	await j.cartoes.voa(envelope, NA_PORTA, 1.2)
	Som.toca("iman", 1.0)
	_iman()
	await espera(0.5)
	Salvo.dados.fada = Salvo.dados.get("fada", false)
const NA_PORTA := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0)), Vector3(-12.9, 4.15, Cartoes.Z)) ## em pe, de boca para cima
const FADA := [Vector3(-13.6, 5.2, 7.0), Vector3(-13.6, 3.7, -8.0), 34.0]
func _iman() -> void:
	var i := Pecas.placa(load("res://arte/bottom_a.png"), Vector2(0.42, 0.42))
	j.add_child(i)
	i.rotation.x = PI / 2; i.position = NA_PORTA.origin + Vector3(-0.80, 0.59, 0.12) # no canto, acima do nome e abaixo da aba
	i.name = "iman_envelope"
	j.quica(i, 0.2)
# ---------------------------------------------------------------- 11 e 12
func lavar() -> void:
	_tampinha_vai()
	await super()
func _tampinha_vai() -> void: ## a tampa e a colherzinha, que ela lambeu, esperam o pote onde ele vai secar
	while is_instance_valid(pote) and pote.get_parent() != j: await quadro
	tampinha.reparent(j); colherinha.reparent(j)
	arco(tampinha, do_pote().seca - Vector3(0, 0.17, 0), 1.0, Vector3.ZERO, 2.4)
	arco(colherinha, do_pote().seca + Vector3(0.0, -0.17, 1.65), 1.05, Vector3(0, 0.08, 0), 2.6)
	await espera(1.05)
	Som.toca_em("toque_plastico", j.lado(do_pote().seca), 0.4)
## de madrugada, quem passa pela geladeira e a mao que joga
func antes_da_luz() -> void:
	if not is_instance_valid(envelope): return
	j.olha(FADA[0], FADA[1], FADA[2], 1.7)
	j.hud.mostra("FADA_DENTE")
	Som.tema("tema_desenho", 0.5)
	await espera(1.5)
	Som.toca("dobra", 0.7)
	j.create_tween().tween_property(envelope, "aba", 1.0, 0.4).set_trans(Tween.TRANS_SINE)
	await espera(0.45)
	var d := envelope.dentro
	var boca := NA_PORTA.origin + Vector3(0, Envelope.TAM.y * 0.5 + 0.1, 0.3)
	var casa := d.global_transform
	while true:
		guia(d, meio_de(d), boca + Vector3(2.4, 1.6, 0))
		await pega([d], 0.35)
		Som.toca("dente", 0.6)
		d.reparent(j)
		var aponta := Vector3.ZERO ## onde a mao soltou: o dente ainda vinha atras dela
		while m.segura:
			var dt: float = await quadro
			var q := m.plano_z(Cartoes.Z + 0.6)
			aponta = q
			if d.position.y < boca.y - 0.05 and absf(q.x - boca.x) > 0.25: q.x = d.position.x # sai pela boca, e nao pelo papel
			d.position = d.position.lerp(Vector3(q.x, q.y, Cartoes.Z + (0.6 if d.position.y > boca.y else 0.12)), 1.0 - exp(-dt * 14.0))
		if d.position.distance_to(boca) > 0.9 and d.position.y > boca.y - 0.4: break
		if Vector2(d.position.x - boca.x, d.position.y - boca.y).length() > 0.9: break
		if aponta.y > boca.y - 0.4 and Vector2(aponta.x - boca.x, aponta.y - boca.y).length() > 0.9: anda(d, boca + Vector3(0, 0.5, 0.3), 0.14); await espera(0.15); break # puxou depressa: ele termina de sair pela boca
		var de := d.transform
		j.create_tween().tween_method(func(x: float) -> void: d.global_transform = de.interpolate_with(casa, x), 0.0, 1.0, 0.25)
		await espera(0.26)
		d.reparent(envelope)
	j.guia = {}
	# guardado no bolso do avental
	arco(d, j.cam.global_position + j.cam.global_basis * Vector3(0.6, -3.4, -5.0), 0.7, null, 0.4)
	Som.toca("pano", 0.5, 1.2)
	await espera(0.72)
	d.visible = false
	j.hud.mostra("FADA_MOEDA")
	j.fis.tira(moeda); j.brinq.erase(moeda)
	var mc := moeda.transform
	while true:
		guia(moeda, meio_de(moeda), boca + Vector3(0, 0.3, 0))
		await pega([moeda], 0.4)
		Som.toca("moeda", 0.7)
		var al := moeda.position
		while m.segura:
			var dt: float = await quadro
			var q := m.plano_z(Cartoes.Z + 0.5)
			al = Vector3(q.x, maxf(q.y, 0.15), Cartoes.Z + 0.5)
			moeda.position = moeda.position.lerp(al, 1.0 - exp(-dt * 13.0))
			moeda.rotation.x = lerpf(moeda.rotation.x, PI / 2, 1.0 - exp(-dt * 8.0))
		if Vector2(al.x - boca.x, al.y - boca.y).length() < 1.3: # vale onde a mao a soltou
			var falta := moeda.position.distance_to(boca)
			if falta > 1.3: anda(moeda, Vector3(boca.x, boca.y + 0.4, al.z), 0.05 + 0.03 * falta, Vector3(PI / 2, moeda.rotation.y, moeda.rotation.z)); await espera(0.06 + 0.03 * falta)
			break
		var de := moeda.transform
		j.create_tween().tween_method(func(x: float) -> void: moeda.transform = de.interpolate_with(mc, smoothstep(0.0, 1.0, x)), 0.0, 1.0, 0.35)
		await espera(0.36)
		Som.toca("moeda", 0.4, 0.9)
	j.guia = {}
	envelope.engole(moeda, 0.42, 0.07)
	await espera(0.30)
	Som.toca("papel", 0.5)
	await espera(0.34)
	Som.toca("moeda", 0.5, 1.2)
	j.create_tween().tween_property(envelope, "aba", 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	Som.nota(4, 0.5); Som.nota(7, 0.35)
	j.hud.mostra(""); j.hud.faiscas(envelope.global_position, 3)
	Salvo.dados.fada = true; Salvo.grava()
	await espera(1.1)
	j.olha(Vector3(0.0, 9.4, 14.0), Vector3(-1.0, 7.9, -8), 47.0, 1.6)
	await espera(1.5)
# ---------------------------------------------------------------- retomar de uma etapa salva
func refaz() -> void:
	prontas()
	_poe_pote()
	var g := Milho.new()
	j.add_child(g); g.position = COPO
	nova("milho", g, 3, 2, 2, COPO)
	for i in 2:
		var k := Kiwi.meia()
		j.add_child(k); k.position = METADES[i]; k.set_meta("lembra", "L_KIWI")
		nova("kiwi", k, 3, 3, 2, METADES[i])
	garrafa = _cor_do_cha(faz_garrafa(GARRAFA, true))
	_poe_tira()
func arruma(n: int) -> void:
	await super(n)
	if n >= 4 and n < 9 and is_instance_valid(pote_cheio) and pote_cheio.vapor: pote_cheio.vapor.emitting = false
	if n >= 10 and is_instance_valid(envelope): # a tarde ja comecou: o envelope espera na porta
		envelope.reparent(j); envelope.transform = NA_PORTA
		_iman()
	if n >= 11:
		tampinha.reparent(j); tampinha.transform = Transform3D(Basis.IDENTITY, do_pote().seca - Vector3(0, 0.17, 0))
		colherinha.reparent(j); colherinha.transform = Transform3D(Basis(Vector3.UP, 0.08), do_pote().seca + Vector3(0.0, -0.17, 1.65))
func sem_corpo() -> Array: return []
func aquece() -> Array[Callable]: return [func() -> Node3D: return Termico.new(false), func() -> Node3D: return Termico.new(true), func() -> Node3D: return Paes.new(1, 3), func() -> Node3D: return Milho.new(), func() -> Node3D: return Kiwi.new(),
	func() -> Node3D: return Vapor.new(Vector2(1, 1), 4, true), func() -> Node3D: return Envelope.new(null, false), func() -> Node3D: return Embacado.new(), func() -> Node3D: var f := Forno.new(); f.quente = 0.01; return f,
	Carga._com.bind("encaixe", "queijo_branco"), func() -> Node3D: return Papelaria.cartao(j.cartoes.resposta())]
