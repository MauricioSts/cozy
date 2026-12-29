class_name EtapasVento extends Etapas
## O setimo dia: vento, e ela vai sozinha de bicicleta. A lancheira agora e a lata amassada que ja foi de quem prepara o lanche: solta no balcao, ela
## pende para o lado mais pesado, e a mao aprende a equilibrar. O queijo se tranca, o arroz se aperta, o melao sai em bolinhas e a vitamina se bate na manivela.
const COMPOSTEIRA := Vector3(-17.3, 0, 4.3)
const ARROZ := Vector3(-12.75, 0, -3.6)
const MELAO := Vector3(-13.6, 0, 2.75)
const JARRA := Vector3(-17.0, 0, -1.0)
const ABACATE: Array[Vector3] = [Vector3(-13.75, 0, -0.45), Vector3(-17.1, 0, 1.4)]
const CARAMANHOLA := Vector3(-16.7, 0, -3.6)
const BICO := Vector3(-15.2, 0, -2.15) ## a tampa dela
const ENCHE := Vector3(-14.2, 0, -0.8) ## onde ela espera a vitamina
const PAPEL := Vector3(-5.52, 0, 3.68)
const NAPA := Vector3(-7.9, 0, -6.55)
const FORA := Vector3(-26.0, 0.4, 2.0)
const NO_GANCHO := 0.6 ## no tamanho de verdade ele encosta no capacete e tapa a manga do corta-vento
const NO_BALCAO := Vector3(10.6, 0.40, 1.2) ## o cadeado aberto, deitado ao lado da bolsa
static func lugar_do_arroz(i: int) -> Vector3: return Vector3(-9.25 + 1.9 * i, 0, -3.9)
static func lugar_da_bola(i: int) -> Vector3: return Vector3(-10.75 + 1.12 * i, 0, 3.62)
static func lugar_do_biju(i: int) -> Vector3: return Vector3(-6.33 + 0.54 * i, 0.04, 3.64)
static func cova(i: int) -> Vector3: return MELAO + Vector3(sin(i * TAU / 5.0) * 1.24, CORTE, cos(i * TAU / 5.0) * 1.24)
const CORTE := 1.42 ## altura do corte do melao
var cadeado: Cadeado
var mensageiro: Mensageiro
func _init(jogo: Jogo) -> void:
	super(jogo)
	casa_tira = TABUA
	quadro.connect(_ao_quadro)
func _ao_quadro(dt: float) -> void: ## o que continua acontecendo mesmo com a mao longe
	if _solta: _oscila(dt)
	if is_instance_valid(_leite): _anda_leite(dt)
	if is_instance_valid(cadeado): cadeado.assenta(dt, _na_roda)
	if not _riscos.is_empty(): _clareia()
# ---------------------------------------------------------------- a bancada posta
func novo_guardanapo() -> PanoDobra:
	var g := PanoDobra.new()
	g.setas()
	return g
func poe_mesa(n: int) -> void:
	bowl.position = COMPOSTEIRA
	_pendura_cadeado()
	_risca()
	if n >= 4: return
	poe_faca(Vector3(-11.25, 0.16, -0.5))
	poe_guardanapo(NAPA) # com a campainha em cima
	var ca := poe_coisa("campainha", [NAPA + Vector3(0, 0.12, 0), -0.5, "metal"], "L_CAMPAINHA")
	ca.set_meta("som", "campainha")
	poe("campainha_alavanca", Vector3(0.62, 0.22, 0.30), 0.0, ca)
	var pa := poe("papel_de_biju", PAPEL)
	pa.scale = Vector3(0.78, 1.0, 0.78); pa.set_meta("som", "papel"); pa.set_meta("lembra", "L_PAPEL_BIJU"); pa.set_meta("ignora_topo", true)
	j.brinq.append(pa); mesa["papel_de_biju"] = pa
	if n >= 2: return
	_poe_tranca(); _poe_arroz(); _poe_melao(); _poe_vitamina()
	prontas()
func _some_com(n: Node3D, k: String, giro: Variant = null, alto := 1.7) -> void: ## a ferramenta ja serviu: vai para a pia
	mesa.erase(k); j.fis.tira(n); j.brinq.erase(n)
	arco(n, FORA, 0.85, giro, alto)
	j.create_tween().tween_callback(n.queue_free).set_delay(0.9)
func _coisa(n: Node3D, k: String, p: Vector3, som: String, massa: float, lembra := "", formas: Array = []) -> void: ## um objeto feito aqui entra na bancada
	if n.get_parent() == null: j.add_child(n)
	n.name = k; n.position = p; n.set_meta("som", "toque_" + som)
	if lembra != "": n.set_meta("lembra", lembra)
	j.fis.poe(n, som, massa, false, formas)
	j.brinq.append(n); mesa[k] = n
func _poe_tranca() -> void:
	var t := Tranca.new(0, 10, false)
	t.morno = 1.0
	_coisa(t, "tranca", TABUA, "mole", 0.6, "L_TRANCA")
func _poe_arroz() -> void:
	var ti := Node3D.new()
	ti.add_child(Pecas.criar("arroz_tigela"))
	var mo := Pecas.criar("arroz_monte")
	mo.name = "monte"; mo.position.y = 0.42
	ti.add_child(mo)
	_coisa(ti, "arroz", ARROZ, "madeira", 2.0, "L_ARROZ")
	var va := Vapor.new(Vector2(0.9, 0.9), 5)
	va.position.y = 1.5; ti.add_child(va)
	mesa["algas"] = []
	for i in 3:
		var a := Alga.new()
		j.add_child(a)
		a.position = lugar_do_arroz(i); a.set_meta("som", "alga"); a.set_meta("lembra", "L_ALGA")
		j.brinq.append(a); mesa.algas.append(a)
func _poe_melao() -> void:
	var me := Node3D.new()
	me.add_child(Pecas.criar("melao_meia"))
	mesa["tampoes"] = []
	for i in 5:
		var t := Pecas.criar("melao_tampao")
		me.add_child(t)
		t.position = cova(i) - MELAO; t.rotation.y = i * TAU / 5.0
		mesa.tampoes.append(t)
	_coisa(me, "melao", MELAO, "mole", 3.0, "L_MELAO")
	var bo := Pecas.criar("boleador")
	bo.rotation = Vector3(0, GIRO, ENCOSTA)
	bo.name = "boleador"; j.add_child(bo); bo.position = MELAO + Vector3(0, 1.12, 0)
	bo.set_meta("som", "toque_metal"); bo.set_meta("lembra", "L_BOLEADOR"); bo.set_meta("sem_corpo", true)
	j.brinq.push_front(bo); mesa["boleador"] = bo
func _poe_vitamina() -> void:
	poe_coisa("jarra", [JARRA, 0.0, "plastico"], "L_JARRA_LEITE")
	_leite = Liquido.superficie(LEITE, 0.8)
	_leite.set_meta("sem_corpo", true)
	_leite.position.y = 2.46; _leite.scale = Vector3(0.84, 1.0, 0.84)
	(mesa.jarra as Node3D).add_child(_leite)
	_copo = {"gira": 0.0, "ang": 0.0, "pronto": 0.0, "boia": []}
	var ba := Node3D.new()
	ba.add_child(Pecas.criar("batedor_corpo"))
	var ro := Pecas.criar("batedor_roda")
	ro.name = "roda"; ro.position = Vector3(0, 3.05, 0.30); ro.rotation.z = 0.7
	ba.add_child(ro)
	for i in 2:
		var p := Pecas.criar("batedor_pa")
		p.name = "pa%d" % i; p.position = Vector3(0.27 * (i * 2 - 1), 1.60, 0); p.rotation.y = i * PI / 4
		ba.add_child(p)
	j.add_child(ba)
	ba.name = "batedor"; ba.transform = _batedor(0.13); ba.set_meta("som", "toque_metal"); ba.set_meta("lembra", "L_BATEDOR"); ba.set_meta("sem_corpo", true)
	j.brinq.push_front(ba); mesa["batedor"] = ba
	mesa["abacates"] = []
	for i in 2:
		var a := poe("abacate_meia", ABACATE[i], PI / 2)
		a.set_meta("som", "toque_mole"); a.set_meta("lembra", "L_ABACATE")
		j.fis.poe(a, "mole", 0.8); j.brinq.append(a); mesa.abacates.append(a)
	var co := Pecas.criar("colher")
	j.add_child(co)
	co.name = "colher"; co.transform = _colher(_na_polpa(0), 2.214, -0.30); co.set_meta("som", "toque_madeira"); co.set_meta("sem_corpo", true)
	j.brinq.push_front(co); mesa["colher"] = co
	var ca := poe("caroco", bowl.position + Vector3(-0.3, 0.30, -0.2), 0.8) # o primeiro caroco ja foi
	ca.scale = Vector3.ONE * 0.62; ca.reparent(bowl)
	garrafa = _cor_da_vitamina(faz_garrafa(CARAMANHOLA))
	j.fis.poe(garrafa, "plastico", 1.0)
	garrafa.set_meta("som", "toque_plastico"); garrafa.set_meta("lembra", "L_CARAMANHOLA"); j.brinq.append(garrafa)
	poe_coisa("garrafa_tampa", [BICO, 0.4, "plastico"])
func _cor_da_vitamina(g: Node3D) -> Node3D: ## grossa e verde: nao se ve atraves dela
	((g.get_node("agua") as Agua).material_override as ShaderMaterial).set_shader_parameter("cor", Color(VITAMINA, 0.98))
	for v: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
		var s := v.material_override as ShaderMaterial
		if s and s.shader.resource_path.ends_with("/vidro.gdshader"): s.set_shader_parameter("limpo", 0.0); s.set_shader_parameter("cor", Color(0.90, 0.93, 0.88)) # plastico leitoso, de bicicleta
	return g
func prontas() -> void: ## o que ja esta pronto: os bijus, no papel do moco
	for i in 4:
		var q := lugar_do_biju(i)
		var o := poe("biju", q, -PI / 2)
		o.set_meta("lembra", "L_BIJU")
		nova("biju", o, 3, 1, 1, q)
		pecas[-1].rot = 1
		j.fis.larga(o)
# ---------------------------------------------------------------- 2. preparar
func a_preparar() -> Dictionary:
	return {"tranca": [mesa.tranca], "arroz": [mesa.arroz] + mesa.algas, "melao": [mesa.boleador, mesa.melao],
		"vitamina": [mesa.colher] + mesa.abacates + [mesa.batedor, mesa.jarra, garrafa, mesa.garrafa_tampa]}
func antes_de(_q: String) -> void: pass
func preparar() -> void:
	_matraca()
	await super()
func _matraca() -> void: ## o moco do biju ja vai longe
	await espera(2.6)
	Som.toca_em("matraca", 0.8, 0.55)
	await espera(5.5)
	Som.toca_em("matraca", 1.0, 0.28)
func preparou() -> void:
	faca = mesa.faca
	await espera(0.25)
func segue_(p: Vector3) -> void: ## a dica acompanha o ponto que falta
	if j.guia.has("no"): j.guia["para"] = p
# ---------------------------------------------------------------- a tranca
const CRUZA := 0.60 ## quanto a mao anda, no maximo, para uma tira passar por cima da do meio. No fim as pontas sao curtas, e ir da ponta ao meio tem de bastar
func tranca() -> void: ## um ziguezague so: a mao busca a tira de tras, traz ao meio, busca a da frente, traz ao meio
	j.vai("tranca", 0.9)
	j.hud.mostra("TRANCA")
	var t: Tranca = mesa.tranca
	j.create_tween().tween_property(t, "morno", 0.0, 14.0)
	while t.feita < Tranca.NOS:
		guia(t, t.pega_em(t.vez()), t.leva_a())
		j.guia["esfrega"] = true
		await pega([t, tabua], 0.5)
		Som.toca("pega", 0.35)
		var i := int(t.feita + 0.0001) ## o cruzamento em curso
		var quer := float(i)
		var longe := -INF ## ate onde a mao foi buscar
		var busca := true
		var puxou := false
		while (m.ainda(0.30) and i < Tranca.NOS) or absf(quer - t.feita) > 0.01:
			var dt: float = await quadro
			if i < Tranca.NOS and m.ainda(0.30):
				var lado := -1.0 if i % 2 == 0 else 1.0
				var z := lado * t.to_local(m.plano(TABUA.y + 0.45)).z
				longe = maxf(longe, z)
				var aberta := t.aberta()
				var q := clampf((longe - z) / minf(CRUZA, aberta * 0.85), 0.0, 1.0)
				quer = i + q * 0.96
				if q > 0.16 and not puxou: puxou = true; Som.toca("estica_queijo", 0.75, 0.94 + 0.014 * i)
				if z > minf(0.45, aberta * 0.75): busca = false
				if q >= 0.9:
					i += 1; quer = i
					Som.toca("no_queijo", 0.9, 0.90 + 0.032 * i); m.treme(0.2, 0.04)
					longe = -INF; busca = true; puxou = false
				segue_(t.pega_em(t.vez()) if busca else t.leva_a())
			elif i < Tranca.NOS: quer = i + (1.0 if quer - i > 0.45 else 0.0) # soltou no meio: a tira cai para o lado mais perto
			var a := t.feita
			t.feita = clampf(lerpf(a, quer, 1.0 - exp(-dt * 14.0)), a - dt * 9.0, a + dt * 9.0)
			if absf(quer - t.feita) < 0.012: t.feita = quer
			t.refaz()
	j.guia = {}
	while not t.pronta: await quadro
	while m.segura: await quadro
	j.hud.mostra("")
	_tranca_pronta(t)
	Som.toca("queijo_tranca", 0.9); Som.nota(4, 0.45); j.quica(t, 0.07)
	await espera(0.3)
func _tranca_pronta(t: Tranca) -> void:
	mesa.erase("tranca"); j.fis.tira(t); j.brinq.erase(t)
	t.set_meta("lembra", "L_TRANCA")
	nova("queijo_tranca", t, 10, 2, 2, TABUA)
	pecas[-1]["ini"] = 0; pecas[-1]["fim"] = 10
	j.fis.larga(t)
# ---------------------------------------------------------------- o bolinho de arroz
const APERTOS: Array[int] = [3, 2, 2] ## o primeiro ensina
const GRAO := Color(0.97, 0.96, 0.92)
func arroz() -> void: ## do monte para a alga, da alga para a mao: cada um no seu tempo, na ordem que a mao quiser
	j.vai("arroz", 0.9)
	var ti: Node3D = mesa.arroz
	var l: Array = []
	for i in 3: l.append({"alga": mesa.algas[i], "em": lugar_do_arroz(i), "no": null, "falta": APERTOS[i], "foi": false, "ang": 0.0})
	mesa.erase("algas")
	while true:
		var faltam := l.filter(func(x: Dictionary) -> bool: return not x.foi)
		if faltam.is_empty(): break
		var vez: Dictionary = faltam[0]
		var ops: Array = []
		for x: Dictionary in faltam:
			if x.no == null:
				if not ti in ops: ops.append(ti)
			else:
				ops.append(x.no)
				if x.falta == 0: ops.append(x.alga)
		if vez.no == null: j.hud.mostra("ARROZ"); guia(ti, ti.position + Vector3(0, 1.3, 0), vez.em + Vector3(0, 0.4, 0))
		elif vez.falta > 0: j.hud.mostra("APERTA_ARROZ"); guia(vez.no, meio_de(vez.no))
		else: j.hud.mostra("ALGA"); guia(vez.alga, (vez.alga as Alga).ponta(), (vez.alga as Alga).ponta(0.9))
		var n := await pega(ops, 0.12)
		if n == ti: await _punhado(l); continue
		for x: Dictionary in faltam:
			if n != x.no and n != x.alga: continue
			if x.falta > 0: await _aperta(x)
			else: await _veste(x)
	j.hud.mostra("")
	_some_com(ti, "arroz")
	await espera(0.2)
func _punhado(l: Array) -> void: ## um punhado do monte ate uma das algas
	var mo: Node3D = (mesa.arroz as Node3D).get_node("monte")
	var baixa := func(s: float) -> void: j.create_tween().tween_property(mo, "scale", mo.scale - Vector3(0.0, 0.24, 0.0) * s, 0.2) # a base fica no fundo da tigela: so a altura baixa
	var p := poe("arroz_punhado", Vector3.ZERO)
	p.global_position = m.plano(1.3) - Vector3(0, 0.4, 0); p.rotation.y = randf() * TAU; p.scale = Vector3.ONE * 0.55
	j.create_tween().tween_property(p, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Som.toca("pega_arroz", 1.0)
	baixa.call(1.0)
	var livres := l.filter(func(x: Dictionary) -> bool: return x.no == null)
	var perto_de := func(q: Vector3, r: float) -> Dictionary: ## a alga vazia mais perto da mao
		var fica := {}
		for x: Dictionary in livres:
			var d := Vector2(q.x - x.em.x, q.z - x.em.z).length()
			if d < r: r = d; fica = x
		return fica
	await leva(p, 0.7, func(dt: float) -> bool:
		var x: Dictionary = perto_de.call(m.plano(0.5), 1.2)
		if not x.is_empty(): ima(p, x.em + Vector3(0, 0.40, 0), 1.0 - exp(-dt * 16.0))
		return not x.is_empty())
	var fica: Dictionary = perto_de.call(m.plano(0.5), 2.4)
	if fica.is_empty(): # largou longe: ele volta para o monte
		pula(p, ARROZ + Vector3(0, 1.0, 0), 0.9, 0.32).tween_callback(p.queue_free)
		baixa.call(-1.0)
		await espera(0.32)
		Som.toca("pega_arroz", 0.5)
		return
	fica.no = p; fica.ang = p.rotation.y
	p.set_meta("som", "pega_arroz")
	var s := 0.10 + 0.05 * Vector2(p.position.x - fica.em.x, p.position.z - fica.em.z).length()
	anda(p, fica.em + Vector3(0, 0.03, 0), s)
	await espera(s)
	Som.toca_em("bolinho_de_arroz", j.lado(p.position), 0.8, 0.9)
	j.quica(p, 0.2); migalhas(fica.em + Vector3(0, 0, 0.3), 3, GRAO)
func _aperta(x: Dictionary) -> void: ## as duas maos se fecham em volta dele, e ele gira um terco de volta
	m.larga()
	var n := x.no as MeshInstance3D
	x.falta -= 1
	Som.toca("aperta_arroz", 1.0, 1.10 - 0.09 * x.falta); m.treme(0.35, 0.05)
	n.scale = Vector3.ONE
	var t := j.create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(n, "scale", Vector3(0.84, 1.13, 0.84), 0.08)
	t.tween_callback(func() -> void:
		if x.falta == 1: n.mesh = Pecas.malha("bolinho_sem_alga"); n.material_override = Pecas.material("bolinho_sem_alga"); x.ang = 0.0; n.rotation.y = 0.0
		x.ang += TAU / 3.0
		j.create_tween().tween_property(n, "rotation:y", x.ang, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT))
	t.tween_property(n, "scale", Vector3(1.05, 0.93, 1.05), 0.09)
	t.tween_property(n, "scale", Vector3.ONE, 0.10)
	await espera(0.10)
	if x.falta == 0: Som.toca("aperta_arroz", 0.5, 1.25)
func _veste(x: Dictionary) -> void: ## a ponta da alga sobe pela frente e se deita no arroz
	var a: Alga = x.alga
	var z0 := m.plano(0.5).z
	var d0 := a.dobra
	var quer := [d0]
	var ac := [0.0]
	Som.toca("unha", 0.45)
	await acompanha(d0, 0.985, 13.0, 7.0, func() -> float: quer[0] = clampf(d0 + (z0 - m.plano(0.5).z) / 1.05, 0.0, 1.0); return quer[0],
		func(v: float, d: float, _dt: float) -> void:
			a.dobra = v; ac[0] += absf(d)
			if ac[0] > 0.24: ac[0] = 0.0; Som.toca("alga", 0.45, 0.95 + 0.2 * v))
	var ate := 1.0 if quer[0] > 0.45 else 0.0 # vale ate onde a mao puxou
	if absf(a.dobra - ate) > 0.02:
		var s := 0.05 + 0.16 * absf(a.dobra - ate)
		j.create_tween().tween_property(a, "dobra", ate, s)
		await espera(s + 0.01)
	if ate == 0.0: return
	x.foi = true
	Som.toca("alga", 0.9); m.treme(0.25, 0.04)
	var n := x.no as MeshInstance3D
	n.mesh = Pecas.malha("bolinho_de_arroz"); n.material_override = Pecas.material("bolinho_de_arroz")
	n.rotation = Vector3.ZERO; n.scale = Vector3.ONE; n.position = x.em
	j.brinq.erase(a); a.queue_free()
	n.set_meta("lembra", "L_BOLINHO")
	nova("bolinho_de_arroz", n, 3, 3, 2, x.em)
	j.fis.larga(n); j.quica(n, 0.16)
# ---------------------------------------------------------------- as bolinhas de melao
const GIRO := -0.5 ## para que lado aponta o cabo do boleador
const ENCOSTA := 0.42 ## esquecido no buraco das sementes, ele se apoia na beirada
const FAZ := 0.50 ## segundos que uma bolinha leva para sair
func melao() -> void: ## afunda, da meia volta, e ela sai inteira. A mao pode ir de cova em cova sem soltar
	j.vai("melao", 0.9)
	j.hud.mostra("MELAO")
	var bo: Node3D = mesa.boleador
	var me: Node3D = mesa.melao
	var tampoes: Array = mesa.tampoes
	mesa.erase("tampoes")
	var falta: Array = [0, 1, 4, 2, 3]
	var feitas := 0
	while feitas < 4:
		guia(bo, meio_de(bo), cova(falta[0]) + Vector3(0, 0.2, 0))
		j.guia["esfrega"] = true
		await pega([bo, me], 0.2)
		Som.toca("pega", 0.6)
		var em := -1 ## a cova em que a concha esta
		var f := 0.0 ## quanto desta bolinha ja saiu
		var b: Node3D = null
		var gira_x := 0.0
		while em >= 0 or m.ainda(0.45 if feitas < 4 else 0.0):
			var dt: float = await quadro
			var k := 1.0 - exp(-dt * 17.0)
			if em < 0:
				var p := m.plano(CORTE + 0.2)
				var md := 0.70
				for i: int in falta:
					var c := cova(i)
					var d := Vector2(p.x - c.x, p.z - c.z).length()
					if d < md: md = d; em = i
				f = 0.0; b = null
				gira_x = lerp_angle(gira_x, 0.0, k)
				bo.position = bo.position.lerp((cova(em) if em >= 0 else p) + Vector3(0, 0.75, 0), k); bo.rotation = Vector3(gira_x, GIRO, 0)
				if em < 0: continue
			var c := cova(em)
			var antes := f
			f = minf(1.0, f + dt / FAZ)
			gira_x = PI * smoothstep(0.34, 0.78, f)
			var y := lerpf(0.75, 0.0, smoothstep(0.0, 0.30, f)) + 0.62 * smoothstep(0.76, 1.0, f)
			bo.position = Vector3(lerpf(bo.position.x, c.x, k), c.y + y, lerpf(bo.position.z, c.z, k)); bo.rotation = Vector3(gira_x, GIRO, 0)
			if antes < 0.26 and f >= 0.26: Som.toca("fura_melao", 0.95); m.treme(0.2, 0.04); j.quica(me, 0.02)
			if antes < 0.36 and f >= 0.36: Som.toca("gira_melao", 0.8)
			if antes < 0.56 and f >= 0.56:
				(tampoes[em] as Node3D).visible = false
				b = poe("melao_bola", c, em * 1.3)
			if b: b.position = bo.position - Vector3(0, 0.50, 0)
			if f < 1.0: continue
			falta.erase(em); em = -1; feitas += 1
			Som.toca("solta_melao", 0.9, 0.95 + 0.05 * feitas)
			if feitas <= 4: _bola_pronta(b, feitas - 1, true)
			else: _come(b)
			if feitas == 4: j.guia = {}; j.hud.mostra("")
			elif feitas < 4: segue_(cova(falta[0]) + Vector3(0, 0.2, 0))
			else: break
		if feitas < 4: # largou no ar: a concha volta para o meio do melao
			anda(bo, MELAO + Vector3(0, 1.12, 0), 0.3, Vector3(0, GIRO, ENCOSTA))
			await espera(0.12)
	j.guia = {}
	while m.segura: await quadro
	_some_com(bo, "boleador", Vector3(0, GIRO, 0))
	_some_com(me, "melao")
	await espera(0.2)
func _bola_pronta(b: Node3D, i: int, voa := false) -> void:
	var p := lugar_da_bola(i)
	b.set_meta("lembra", "L_BOLINHA_MELAO")
	nova("melao", b, 2, 2, 2, p)
	if not voa: b.position = p; j.fis.larga(b); return
	pousa(b, p, 1.1, 0.42, Rect2(-12.2, 2.4, 6.4, 1.5)) # se outra ja estiver ali, cai ao lado: em cima, ela a empurraria para dentro da madeira
	(b.get_meta("tw") as Tween).tween_callback(func() -> void: Som.toca_em("melao", j.lado(b.global_position), 0.7); j.quica(b, 0.14))
func _come(b: Node3D) -> void: ## a quinta e de quem faz
	var t := j.create_tween()
	t.tween_property(b, "position", b.position + Vector3(0.4, 3.4, 2.6), 0.30).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(b, "scale", Vector3.ZERO, 0.34).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(func() -> void: Som.toca("melao", 0.8); j.hud.lembra("COMEU_MELAO"); b.queue_free())
# ---------------------------------------------------------------- a vitamina
const LEITE := Color(0.965, 0.955, 0.92)
const VITAMINA := Color(0.66, 0.75, 0.38)
const ALTO := 0.72 ## quanto o batedor fica acima do fundo: a roda passa por cima da beirada da jarra
const VOLTAS := 5.0
var _leite: MeshInstance3D
var _copo := {} ## quanto gira, o angulo a que ja chegou, quanto bateu e o que boia
func _batedor(torto: float) -> Transform3D: return Transform3D(Basis(Vector3.BACK, torto) * Basis(Vector3.RIGHT, -torto * 0.5), JARRA + Vector3(torto * 2.2, ALTO, torto))
static func _na_polpa(i: int) -> Vector3: return ABACATE[i] + Vector3(0.30, 0.62, 0) ## a cova do caroco
static func _colher(p: Vector3, giro: float, inclina: float) -> Transform3D: ## a colher com a concha em p; inclina < 0 = o cabo sobe
	var b := Basis(Vector3.UP, giro) * Basis(Vector3.BACK, inclina)
	return Transform3D(b, p - b * Vector3(1.2, 0.06, 0))
func _anda_leite(dt: float) -> void: ## o redemoinho na jarra continua um pouco depois da mao
	var s := _leite.material_override as ShaderMaterial
	_copo.gira = lerpf(_copo.gira, 0.0, 1.0 - exp(-dt * 2.2))
	_copo.ang += float(_copo.gira) * dt
	var v := clampf(absf(_copo.gira) / 6.0, 0.0, 1.0)
	s.set_shader_parameter("cor", LEITE.lerp(VITAMINA, _copo.pronto)); s.set_shader_parameter("redemoinho", v); s.set_shader_parameter("roda", _copo.ang)
	for x: Array in _copo.boia:
		var n: Node3D = x[0]
		if not is_instance_valid(n) or n.has_meta("cai"): continue
		var a: float = x[1] + float(_copo.ang) * 0.6
		n.position = Vector3(cos(a) * 0.50, 2.30 + 0.02 * sin(Time.get_ticks_msec() * 0.003 + x[1]) - 0.10 * _copo.pronto, sin(a) * 0.50)
		n.rotation = Vector3(0.10 * sin(a), -a, 0.12)
		n.scale = Vector3.ONE * 0.62 * maxf(0.02, 1.0 - 1.15 * _copo.pronto)
		n.visible = _copo.pronto < 0.86
func vitamina() -> void:
	j.vai("vitamina", 0.9)
	j.hud.mostra("ABACATE")
	for i in 2: await _colherada(i)
	_some_com(mesa.colher, "colher", Vector3.ZERO, 3.2)
	mesa.erase("abacates")
	j.hud.mostra("MANIVELA")
	await _manivela()
	j.vai("vitamina", 0.8)
	traz(garrafa, ENCHE, 1.6, "toque_plastico")
	await espera(0.72)
	j.hud.mostra("VIRA_VITAMINA")
	await enche(mesa.jarra, {"bico": Vector3(0.75, 2.75, 0), "inc": 1.45, "boca": 2.45, "folga": 0.85, "dx": -0.12, "fundo": 0.10, "cheio": 1.62, "raio": 0.12, "grosso": 1.0, "cor": VITAMINA, "som": "iogurte", "tom": 0.7, "dura": 3.6,
		"vista": "vitamina", "cam": [Vector3(-0.6, 2.3, 0), Vector3(1.2, 4.0, 13.5), 31.0],
		"vaza": func(v: float) -> void: # a jarra e rasa por dentro: a vitamina nao desce, encolhe ate sobrar uma pocinha do lado do bico
			if v < 0.45 or not is_instance_valid(_leite): return
			var k := smoothstep(0.45, 1.0, v)
			_leite.position = Vector3(0.42 * k, 2.46 - 0.03 * k, 0); _leite.scale = Vector3(lerpf(0.84, 0.34, k), 1.0, lerpf(0.84, 0.46, k))})
	_leite = null
	_some_com(mesa.jarra, "jarra")
	j.hud.mostra("")
	await espera(0.5)
func _colherada(i: int) -> void: ## enche no abacate, atravessa e cai na jarra
	var co: Node3D = mesa.colher
	var me: MeshInstance3D = mesa.abacates[i]
	var polpa := _na_polpa(i)
	if i > 0: # sozinha, ela ja vai para a outra metade
		var de := co.transform
		var ate := _colher(polpa + Vector3(0, 0.1, 0), 0.9, -0.30)
		j.create_tween().tween_method(func(x: float) -> void: co.transform = de.interpolate_with(ate, x); co.position.y += 1.6 * sin(x * PI), 0.0, 1.0, 0.42)
	var carga: Node3D = null
	var foi := [false]
	while not foi[0]:
		guia(co, meio_de(co) if i == 0 or carga else _colher(polpa, 0.9, -0.30) * Vector3(0.2, 0.1, 0), JARRA + Vector3(0.3, 3.1, 0.4))
		await pega([co, me], 0.2)
		if carga == null: # a concha entra na polpa e sobe cheia
			Som.toca("abacate", 0.9, 1.05)
			var giro := 2.214 if i == 0 else 0.9
			var de := co.transform
			var t := j.create_tween()
			t.tween_method(func(x: float) -> void: co.transform = de.interpolate_with(_colher(polpa + Vector3(0.25, -0.10, 0), giro, -0.42), x), 0.0, 1.0, 0.09)
			t.tween_method(func(x: float) -> void: co.transform = _colher(polpa + Vector3(0.25 - 0.5 * x, -0.10 + 0.55 * x * x, 0), giro, -0.42 + 0.50 * x), 0.0, 1.0, 0.13)
			await espera(0.12)
			carga = Pecas.criar("abacate_colherada")
			co.add_child(carga); carga.position = Vector3(1.2, 0.08, 0)
			me.mesh = Pecas.malha("abacate_vazio"); me.material_override = Pecas.material("abacate_vazio")
			await espera(0.11)
		var vira := [0.0]
		var gy := co.rotation.y
		await leva(co, 2.5, func(dt: float) -> bool:
			var q := m.plano(3.0)
			var q2 := m.plano(1.2)
			var em := minf(Vector2(q.x - JARRA.x, q.z - JARRA.z).length(), Vector2(q2.x - JARRA.x, q2.z - JARRA.z).length()) < 1.7
			var k := 1.0 - exp(-dt * 13.0)
			if not em or foi[0]: co.rotation = Vector3(0, lerp_angle(co.rotation.y, gy, k), lerp_angle(co.rotation.z, 0.0, k)); return false
			var alvo := _colher(JARRA + Vector3(0.28, 3.35, 0.40), 2.6, -0.95 * smoothstep(0.45, 1.0, vira[0]))
			var sobe := clampf((co.position.y - 2.3) * 1.2, 0.0, 1.0) # primeiro acima da beirada, depois para o lado
			co.quaternion = co.quaternion.slerp(alvo.basis.get_rotation_quaternion(), k)
			co.position = Vector3(lerpf(co.position.x, alvo.origin.x, k * sobe), lerpf(co.position.y, alvo.origin.y, k), lerpf(co.position.z, alvo.origin.z, k * sobe))
			if Vector2(co.position.x - alvo.origin.x, co.position.z - alvo.origin.z).length() < 0.35: vira[0] += dt / 0.34
			if vira[0] >= 0.80 and not foi[0]: foi[0] = true; _feito = true; _cai_no_leite(carga)
			return true, 0.9)
		if foi[0]: break
		var volta_ := _colher(polpa + Vector3(0, 0.45, 0), gy, 0.05) # largou no caminho: volta cheia para cima da metade
		var de := co.transform
		j.create_tween().tween_method(func(x: float) -> void: co.transform = de.interpolate_with(volta_, x), 0.0, 1.0, 0.3)
		await espera(0.3)
	j.brinq.erase(me)
	me.name = "casca_abacate%d" % i
	no_lixo(me)
	await espera(0.10)
func _cai_no_leite(n: Node3D) -> void:
	var ja: Node3D = mesa.jarra
	n.set_meta("cai", true)
	n.reparent(ja)
	var a := 0.9 + PI * (_copo.boia as Array).size()
	(_copo.boia as Array).append([n, a])
	var em := Vector3(cos(a) * 0.50, 2.30, sin(a) * 0.50)
	var t := j.create_tween()
	t.tween_property(n, "position", em + Vector3(0, -0.15, 0), 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(n, "scale", Vector3.ONE * 0.62, 0.20)
	t.tween_property(n, "position", em, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await espera(0.20)
	Som.toca("ploc", 0.9, 0.85); m.treme(0.2, 0.04)
	var g := Liquido.respingos(Color(LEITE, 0.9), 12, 3.0, 0.035)
	j.add_child(g); g.global_position = ja.global_transform * em; g.one_shot = true; g.emitting = true
	j.create_tween().tween_callback(g.queue_free).set_delay(1.0)
	await espera(0.2)
	n.remove_meta("cai")
static func _na_volta(a: float) -> Vector3: return Vector3(sin(a), cos(a), 0) ## a sentido do relogio, a partir de cima
func _manivela() -> void: ## em circulos, como um pedal: a roda dentada multiplica, e as pas correm uma contra a outra
	var ba: Node3D = mesa.batedor
	var ro: Node3D = ba.get_node("roda")
	j.olha(JARRA + Vector3(1.2, 6.0, 13.0), JARRA + Vector3(0, 3.4, 0), 33.0, 0.9)
	var de := ba.transform
	var a := fposmod(-ro.rotation.z, TAU) ## onde a manivela esta
	var g := 0.0
	var w := 0.0
	var em_pe := 0.0
	while g < TAU * VOLTAS:
		var eixo := JARRA + Vector3(0, ALTO + 3.05, 0.75)
		guia(ba, eixo + _na_volta(a) * 0.70, eixo + _na_volta(a + 1.0) * 0.9)
		j.guia["esfrega"] = true
		await pega([ba, mesa.jarra], 0.6)
		Som.toca("unha", 0.6)
		while m.ainda(0.35) and g < TAU * VOLTAS:
			var dt: float = await quadro
			em_pe = minf(1.0, em_pe + dt * 4.0) # a mao o segura em pe
			ba.transform = de.interpolate_with(_batedor(0.0), smoothstep(0.0, 1.0, em_pe))
			var q := m.plano_z(eixo.z) - eixo
			var d := 0.0
			if Vector2(q.x, q.y).length() > 0.12: d = clampf(angle_difference(a, atan2(q.x, q.y)) * (1.0 - exp(-dt * 22.0)), -14.0 * dt, 14.0 * dt)
			if not m.segura: d = signf(w) * minf(absf(w) * dt, 14.0 * dt) # solta, ela ainda gira um pouco com o embalo
			w = lerpf(w, d / maxf(dt, 0.0001), 1.0 - exp(-dt * 10.0))
			a += d; g += absf(d)
			_gira_batedor(ba, a, d)
			_copo.pronto = clampf(g / (TAU * VOLTAS), 0.0, 1.0)
			_copo.gira = lerpf(_copo.gira, clampf(-w * 1.6, -9.0, 9.0), 1.0 - exp(-dt * 5.0))
			var v := clampf(absf(w) / 11.0, 0.0, 1.0)
			Som.laco("manivela", v, -1.0, 0.75 + 0.45 * v); Som.laco("bate_vitamina", v * 0.9, -1.0, 0.85 + 0.25 * v)
			segue_(eixo + _na_volta(a + (1.0 if w >= -0.5 else -1.0)) * 0.9)
		Som.laco("manivela", 0.0); Som.laco("bate_vitamina", 0.0)
	j.guia = {}
	while absf(w) > 0.4: # para devagar
		var dt: float = await quadro
		w *= exp(-dt * 7.0); a += w * dt
		_gira_batedor(ba, a, w * dt)
	Som.nota(5, 0.5)
	while m.segura: await quadro
	anda(ba, ba.position + Vector3(0, 3.1, 0), 0.34) # sai reto pela boca da jarra
	await espera(0.36)
	for i in 3: Som.toca("gota", 0.35, 0.9 + 0.1 * i); await espera(0.07)
	_some_com(ba, "batedor", Vector3.ZERO, 0.6)
func _gira_batedor(ba: Node3D, a: float, d: float) -> void:
	(ba.get_node("roda") as Node3D).rotation.z = -a
	(ba.get_node("pa0") as Node3D).rotation.y += d * 4.0; (ba.get_node("pa1") as Node3D).rotation.y -= d * 4.0
# ---------------------------------------------------------------- 3. encaixar: a lata pende
const TOMBO := 0.046 ## ate aqui ela inclina: dali em diante a quina ja encosta no balcao
var _solta := false ## do comeco da arrumacao ate os adesivos, ninguem a segura
var _alvo := 0.0
var _ang := 0.0
var _va := 0.0
var _bateu := 0.0
var _quieta := true
func _torta() -> float: return Grade.desnivel(pecas.filter(func(d: Dictionary) -> bool: return d.posta), j.fase.compartimentos) ## < 0 = a esquerda pesa mais
func _pesa(ja := false) -> void:
	var d := _torta()
	var a := 0.0 if absf(d) <= Grade.NIVEL else clampf(-d * 0.0035, -0.042, 0.042)
	if absf(a) < 0.001 and absf(_alvo) > 0.001: _quieta = false # vai sossegar: e isso se ouve
	_alvo = a
	if ja: _ang = a; _va = 0.0; _quieta = true; _inclina()
func _inclina() -> void:
	j.cx.rotation.z = _ang
	j.cx.position.y = absf(sin(j.cx.rotation.x)) * 3.03 + absf(sin(_ang)) * Jogo.QUINA
func _oscila(dt: float) -> void: ## o fundo amassado e uma gangorra: ela balanca, a quina bate na madeira e ela para onde o peso manda
	_bateu = maxf(0.0, _bateu - dt)
	if Salvo.op("reduzir"): _ang = lerpf(_ang, _alvo, 1.0 - exp(-dt * 6.0)); _va = 0.0
	else:
		var n := clampi(ceili(dt / 0.008), 1, 8)
		var h := dt / n
		for i in n:
			var antes := _ang - _alvo
			_va += ((_alvo - _ang) * 95.0 - _va * 4.2) * h
			_ang += _va * h
			if absf(_ang) > TOMBO: _tonc(absf(_va) * 1.6); _ang = TOMBO * signf(_ang); _va *= -0.30
			elif antes * (_ang - _alvo) < 0.0: _tonc(absf(_va) * 0.75) # passou pelo ponto em que ia parar
	if not _quieta and absf(_ang) < 0.004 and absf(_va) < 0.035: _quieta = true; Som.toca("lata_sossega", 0.9)
	if absf(j.cx.rotation.z - _ang) > 0.00005 or j.cx.position.y != 0.0: _inclina()
func _tonc(f: float) -> void:
	if f < 0.10 or _bateu > 0.0: return
	_bateu = 0.11
	Som.toca("lata_tonc", clampf(f, 0.15, 1.0), 1.08 - 0.16 * clampf(f, 0.0, 1.0)); m.treme(0.3 * clampf(f, 0.0, 1.0), 0.04)
func _firma() -> void: ## a mao a calca: dali em diante ela fica reta
	if not _solta: return
	_solta = false
	var de := _ang
	_ang = 0.0; _alvo = 0.0; _va = 0.0
	if absf(de) > 0.001: j.create_tween().tween_method(func(x: float) -> void: _ang = x; _inclina(), de, 0.0, 0.35).set_trans(Tween.TRANS_SINE)
	else: _inclina()
func encaixar() -> void:
	_solta = true
	await super()
func na_lata(d: Dictionary) -> Vector3: ## o mesmo que mundo(), nas contas da propria lata
	var c: Dictionary = j.fase.compartimentos[d.c]
	return Vector3(c.x - c.colunas * CEL / 2 + (d.pos.x + d.pw / 2.0) * CEL, 0.22 + d.base * 0.4, c.z - c.linhas * CEL / 2 + (d.pos.y + d.ph / 2.0) * CEL)
func poe_na(d: Dictionary, o: Dictionary, ja := false) -> void:
	await super(d, o, ja)
	var n: Node3D = d.no
	if not ja: await quadro
	if not is_instance_valid(n): return
	n.position = na_lata(d); n.rotation = Vector3(0, -d.rot * PI / 2, 0) # a lata mexeu enquanto a peca descia: aqui ela assenta de vez
	_pesa(ja)
	if not ja: _va -= n.position.x * 0.045 * Grade.peso(d) / 6.0 # o tranco de quem chega
func sai(d: Dictionary) -> void:
	super(d)
	_pesa()
func forma(tipo: String, ini := 0, fim_ := 0) -> Vector3i: return Grade.forma_tranca(fim_ - ini) if tipo == "queijo_tranca" else super(tipo, ini, fim_)
func pedaco(_tipo: String, ini: int, fim_: int) -> Node3D:
	var n := Tranca.new(ini, fim_)
	n.set_meta("lembra", "L_TRANCA")
	return n
func farelo_de(tipo: String) -> Color: return Color(0.86, 0.62, 0.30) if tipo == "biju" else Color(0, 0, 0, 0)
func migalhas(p: Vector3, n := 7, cor := Color(0.93, 0.80, 0.55)) -> void: ## so o biju solta farelo
	if cor.a > 0.0: super(p, n, cor)
func meio_corte(_d: Dictionary) -> int: return 5
func resolve_tudo() -> Dictionary:
	var r := grade.resolve(pecas.map(medidas), 6000, true)
	return r if not r.is_empty() else super()
func talho(b: Node3D, q: Vector3) -> void: ## entre dois nos, a faca passa sem apertar
	Som.toca("corta_tranca", 1.0)
	var w := j.create_tween()
	w.tween_property(faca, "global_position", q + Vector3(0, -0.05, 0), 0.07)
	w.tween_property(faca, "global_position", Vector3(q.x, b.global_position.y + 0.03, q.z), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await espera(0.25)
var _busca := 0
func _inteira(d: Dictionary) -> bool: return d.tipo == "queijo_tranca" and d.fim - d.ini == 10
func _dica_encaixe(fal: Array, _falhou: bool) -> void: ## a dica leva a uma lata nivelada, sem nunca falar em peso. O desenho ela nao entrega
	_busca += 1
	j.hud.mostra("ENCAIXA")
	if faca and j.cartoes.qual() in j.fase.precisa_dividir:
		for d: Dictionary in fal:
			if not _inteira(d): continue
			j.hud.mostra("CORTA_TRANCA") # nesta lancheira ela nao cabe inteira
			guia(faca, meio_de(faca), (d.no as Tranca).marca(6))
			return
	var ps: Array = fal.map(medidas)
	for nivel: bool in [true, false]:
		var r := grade.resolve(ps, 6000, nivel)
		if not r.is_empty(): _guia_peca(fal[0], r[fal[0].id]); return
	_procura(fal, ps, _busca)
## nao da para terminar daqui: um corte a mais resolve? Um palpite por quadro, para a mao nao sentir
func _procura(fal: Array, ps: Array, vez: int) -> void:
	var tr_: Array = fal.filter(func(d: Dictionary) -> bool: return d.tipo == "queijo_tranca" and d.fim - d.ini > 1)
	tr_.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.w > b.w)
	for nivel: bool in [true, false]:
		if faca == null: break
		for d: Dictionary in tr_:
			var resto: Array = ps.filter(func(x: Dictionary) -> bool: return x.id != d.id)
			for k in range(d.ini + 1, d.fim):
				await quadro
				if vez != _busca or m.segura or not is_instance_valid(d.no) or faca == null: return
				var duas: Array = metades(d, k).map(func(x: Array) -> Dictionary: var f := forma(d.tipo, x[0], x[1]); return {"id": -1 - int(x[0]), "w": f.x, "h": f.y, "alt": f.z, "fragil": false, "classe": Grade.SECO, "tipo": d.tipo})
				if grade.resolve(resto + duas, 1200, nivel).is_empty(): continue
				j.hud.mostra("CORTA_MAIS")
				guia(faca, meio_de(faca), (d.no as Tranca).marca(k))
				return
	await quadro
	if vez != _busca or m.segura: return
	if not historico.is_empty() and Grade.new(j.fase).resolve(pecas.map(medidas)).is_empty(): # nem comecando de novo caberia
		j.hud.mostra("COLA"); j.hud.chama(j.hud.desfaz)
		j.guia = {"desfaz": true}
		return
	var mex: Array = pecas.filter(func(x: Dictionary) -> bool: return x.posta)
	mex.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.w * a.h > b.w * b.h)
	if mex.is_empty(): return
	var id: Variant = grade.culpada(ps, mex)
	var esta: Dictionary = mex[0]
	for x: Dictionary in mex:
		if x.id == id: esta = x
	j.hud.mostra("TROCA")
	guia(esta.no, meio_de(esta.no), Vector3(-9.0, 0, 1.6))
# ---------------------------------------------------------------- 4 a 7
func miolo() -> Dictionary: return {"no": "campainha", "dica": "CAMPAINHA", "y": 0.10, "som": "campainha", "tom": 1.0, "fora": Vector3(-10.4, 0, 3.7), "arco": 2.4, "saem": ["papel_de_biju"]}
func cartela_de() -> Array: return ["ad_pipa", "ad_catavento", "ad_passarinho", "ad_sol", "ad_flor", "ad_estrela", "ad_coracao", "ad_abelha", "ad_gato", "ad_bicicleta", "bottom_a", "bottom_b", "bottom_c"].map(func(n: String) -> String: return n if ResourceLoader.exists("res://arte/%s.png" % n) else "ad_peixe")
func carimbos() -> Array: return ["ad_coracao", "ad_pipa", "ad_bicicleta", "ad_estrela"].map(func(n: String) -> String: return n if ResourceLoader.exists("res://arte/%s.png" % n) else "ad_sol")
func personalizar() -> void:
	_firma()
	await super()
# ---------------------------------------------------------------- 8. a bolsa e o cadeado
var _na_roda := -1 ## a roda que a mao segura
func _pendura_cadeado() -> void: ## no gancho, entre o capacete e o corta-vento
	cadeado = Cadeado.new()
	cadeado.name = "cadeado"
	j.add_child(cadeado)
	cadeado.position = j.casa.CABIDE[1] + Vector3(0, 0.0, 0.16)
	cadeado.scale = Vector3.ONE * NO_GANCHO
	cadeado.poe(2, 7)
	cadeado.set_meta("som", "cadeado_tique"); cadeado.set_meta("lembra", "L_CADEADO"); cadeado.set_meta("parado", true)
	j.brinq.append(cadeado)
func _na_argola() -> void:
	cadeado.reparent(j.mochila.argola, false)
	cadeado.transform = Transform3D.IDENTITY
func bilhete_etapa() -> void: ## os gizes vem da lancheira antiga
	j.create_tween().tween_callback(j.hud.lembra.bind("L_GIZ_7")).set_delay(1.6)
	await super()
func boca(aberta: bool) -> void: ## a aba cai para tras enquanto a lata vem
	if not aberta: super(aberta); return
	var mo: Node3D = j.mochila
	Som.toca_em("lona", 0.6, 0.6)
	j.create_tween().tween_method(func(x: float) -> void: mo.aba = x; mo.refaz(), float(mo.aba), 0.0, 0.8).set_trans(Tween.TRANS_SINE)
func entregar() -> void:
	arco(cadeado, NO_BALCAO, 1.5, Vector3(-PI / 2, 0, 0.35), 1.0)
	cadeado.remove_meta("quica") # o tamanho que o tranco guarda era o do gancho
	j.create_tween().tween_property(cadeado, "scale", Vector3.ONE, 0.6)
	j.create_tween().tween_callback(func() -> void: cadeado.abre()).set_delay(1.7)
	await super()
func guarda(n: Node3D, qual: String) -> void:
	if qual == "trouxa": j.create_tween().tween_property(n, "scale", n.scale * Bolsa.TROUXA, 0.36).set_delay(0.64)
	await super(n, qual)
	if n != j.cx: return
	var d := _torta()
	if absf(d) <= Grade.NIVEL: return
	j.create_tween().tween_method(func(x: float) -> void: j.mochila.pende(x), 0.0, clampf(d / 14.0, -1.0, 1.0), 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT) # o peso todo de um lado: ela sai pendendo
func ziper(alvo: float) -> void: ## aqui quem fecha e a aba, e quem tranca e o cadeado
	if alvo > 0.0:
		j.hud.mostra("ABA")
		await _aba(1.0)
		await _tranca()
	else:
		await _destranca()
		j.hud.mostra("ABRE_ABA")
		await _aba(0.0)
func _aba(alvo: float) -> void: ## a mao leva a lingueta: para a frente fecha, para tras abre
	var mo: Node3D = j.mochila
	var sinal := 1.0 if alvo > 0.5 else -1.0
	var vai := func() -> float: return mo.aba if sinal > 0.0 else 1.0 - float(mo.aba)
	while vai.call() < 0.985:
		guia(mo.puxador, mo.puxador.global_position, mo.borda(alvo))
		await pega([mo.puxador, mo], 0.5)
		Som.toca("lona", 0.5, 1.1)
		var ac := [0.0]
		var quer := [0.0]
		var p0 := m.mira()
		var x0: float = vai.call()
		var v := j.na_tela(mo.borda(alvo)) - j.na_tela(mo.borda(1.0 - alvo)) ## na tela a aba sobe, da a volta e desce: o que vale e quanto a mao anda para o lado de la
		await acompanha(x0, 0.985, 10.0, 3.4, func() -> float: quer[0] = clampf(x0 + (m.mira() - p0).dot(v) / v.length_squared() * 1.15, 0.0, 1.0); return quer[0],
			func(x: float, d: float, _dt: float) -> void:
				if absf(d) < 0.00001: return
				mo.aba = x if sinal > 0.0 else 1.0 - x; mo.refaz()
				ac[0] += absf(d)
				if ac[0] > 0.30: ac[0] = 0.0; Som.toca("lona", 0.45, 0.95 + 0.15 * x))
		var ate := 1.0 if quer[0] > 0.45 or float(vai.call()) > 0.5 else 0.0 # passou do meio: o peso da lona faz o resto
		var de: float = mo.aba
		var fim_ := ate if sinal > 0.0 else 1.0 - ate
		var s := 0.06 + 0.34 * absf(fim_ - de)
		j.create_tween().tween_method(func(x: float) -> void: mo.aba = x; mo.refaz(), de, fim_, s).set_trans(Tween.TRANS_SINE)
		await espera(s + 0.02)
	Som.toca("lona", 0.9); m.treme(0.3, 0.05)
	j.quica(mo, 0.02)
	await espera(0.15)
func _de_perto() -> void: ## baixa e de frente, para ler os numeros
	var a: Vector3 = j.mochila.argola.global_position
	j.olha(a + Vector3(-0.8, 2.6, 9.5), a + Vector3(-0.8, -0.9, 0), 32.0, 0.9)
func _tranca() -> void: ## o cadeado vai do balcao para a argola, e as rodas se embaralham
	j.hud.mostra("CADEADO")
	_de_perto()
	var ar: Node3D = j.mochila.argola
	await espera(0.5)
	while cadeado.get_parent() != ar:
		var a := ar.global_position
		guia(cadeado, meio_de(cadeado), a + Vector3(0, -1.0, 0.3))
		await pega([cadeado], 0.35)
		Som.toca("cadeado_tique", 0.7); m.treme(0.15, 0.03)
		var de := cadeado.transform
		var dif := meio_de(cadeado) - m.plano_z(meio_de(cadeado).z)
		var perto_ := false
		var t := 0.0
		while m.ainda(0.25) and not (perto_ and not m.segura):
			var dt: float = await quadro
			t = minf(1.0, t + dt * 5.0)
			dif = dif.lerp(Vector3.ZERO, 1.0 - exp(-dt * 6.0))
			var q := m.plano_z(a.z + 0.4) + dif
			perto_ = Vector2(q.x - a.x, q.y + 1.0 - a.y).length() < 1.7
			var alvo := a if perto_ else Vector3(q.x, maxf(q.y + 1.0, 2.3), a.z + 0.55) # a mao segura pelo meio do corpo, e a origem e o arco
			cadeado.position = cadeado.position.lerp(alvo, 1.0 - exp(-dt * 15.0))
			cadeado.quaternion = Quaternion.from_euler(de.basis.get_euler()).slerp(Quaternion.IDENTITY, smoothstep(0.0, 1.0, t))
		if perto_:
			var s := 0.04 + 0.04 * cadeado.position.distance_to(a)
			anda(cadeado, a, s, Vector3.ZERO)
			await espera(s + 0.01)
			_na_argola()
		else:
			Som.toca("pega", 0.5)
			arco(cadeado, NO_BALCAO, 0.4, Vector3(-PI / 2, 0, 0.35), 0.4)
			await espera(0.42)
	j.guia = {}
	cadeado.fecha()
	await espera(Cadeado.FECHA_S + 0.12)
	cadeado.embaralha()
	await espera(0.9)
	j.vai("mochila", 0.9)
	await espera(0.3)
func _onde_roda(i: int) -> Vector3: return cadeado.roda(i) ## o meio da frente da roda i, no mundo
func _destranca() -> void: ## o numero da casa amarela
	j.hud.mostra("SENHA")
	_de_perto()
	await espera(0.6)
	while m.segura: await quadro
	while true:
		if not cadeado.certo():
			var i := 0 if cadeado.numero(0) != Cadeado.SENHA[0] else 1
			var falta := wrapf(float(Cadeado.SENHA[i] - cadeado.numero(i)), -5.0, 5.0) # pelo lado mais curto
			var g := absf(falta) * TAU / 10.0
			var anda_ := Cadeado.RAIO * (sin(g) if g < PI / 2 else 1.0 + g - PI / 2) ## quanto a mao desce na tela: na beirada da roda ela segue reta
			var de := _onde_roda(i)
			guia(cadeado, de, de - j.cam.global_basis.y * anda_ * signf(falta))
		await quadro
		if m.apertou and not j.hud.ocupado():
			var o := j.cam.project_ray_origin(m.pos)
			var d := j.cam.project_ray_normal(m.pos)
			var i := cadeado.qual(o, d, 0.12)
			if i < 0:
				if j.escolhe([cadeado], 0.05): cadeado.empurra(0.5); Som.toca("cadeado_tique", 0.4, 0.8)
				else: j.brinca()
				continue
			await _gira_roda(i)
			continue
		if cadeado.certo() and cadeado.assenta(0.0): break
	j.guia = {}
	cadeado.abre(); Som.nota(5, 0.5); m.treme(0.4, 0.05)
	await espera(Cadeado.ABRE_S + 0.15)
	cadeado.reparent(j)
	arco(cadeado, NO_BALCAO, 0.6, Vector3(-PI / 2, 0, 0.35), 0.6)
	j.vai("mochila", 0.9)
	await espera(0.5)
	Som.toca("toque_metal", 0.5)
func _gira_roda(i: int) -> void: ## o numero fica debaixo do dedo. Um toque sem arrastar passa um numero
	_na_roda = i
	j.guia = {}
	var p0 := m.pos
	var regua := func() -> float: return cadeado.regua(j.cam.project_ray_origin(m.pos), j.cam.project_ray_normal(m.pos))
	var ant: float = regua.call()
	var andou := 0.0
	var t := 0.0
	while m.segura or m.soltou:
		var r: float = regua.call()
		cadeado.gira(i, r - ant)
		andou += absf(r - ant); ant = r
		if m.soltou: break
		t += await quadro
	_na_roda = -1
	if andou < 0.25 and t < 0.35 and m.pos.distance_to(p0) < 9.0:
		for k in 6: cadeado.gira(i, 1.0 / 6.0); await quadro
# ---------------------------------------------------------------- 9. o dia passa
func tema_do_dia() -> String: return "tema_vento"
func ambiente(q: int) -> void: ## de manha ela sai em silencio, so a catraca. De tarde, a primeira coisa que se ouve e a campainha, da esquina
	if q == 0: Som.laco("amb_passaros", 0.6); Som.laco("ventania", 0.40); Som.laco("vento", 0.10)
	elif q == 1:
		Som.laco("ventania", 0.26); Som.laco("amb_passaros", 0.35)
		await espera(2.3)
		Som.toca_em("campainha_longe", 0.5, 0.9)
		await espera(0.75)
		Som.toca_em("campainha_longe", 0.3, 1.0)
	else: Som.laco("ventania", 0.10); Som.laco("vento", 0.0); Som.laco("noite", 0.18)
func ela_foi() -> void:
	super()
	for n: Node3D in [j.casa.capa, j.casa.galocha]: n.visible = false
	Som.toca_em("catraca", 0.4, 0.8)
func ela_volta() -> void:
	super()
	j.mochila.pende(0.0)
	if not is_instance_valid(mensageiro): _chega_mensageiro()
	for n: Node3D in [j.casa.capa, j.casa.galocha]: n.visible = true
func volta_bilhete() -> void: # nao veio grudado na bolsa: virou a vela que pega o vento
	bilhete.queue_free(); bilhete = null
const JUNTO := Vector3(8.3, 0.08, -0.8) ## ao lado da bolsa, com os canos juntos
func _chega_mensageiro() -> void:
	mensageiro = Mensageiro.new(Salvo.le_imagem(nome_bilhete()))
	mensageiro.name = "mensageiro"
	j.add_child(mensageiro)
	mensageiro.juntos = 1.0
	mensageiro.position = JUNTO; mensageiro.rotation = Vector3(-PI / 2, 0, 0)
	mensageiro.set_meta("som", "campainha_longe"); mensageiro.set_meta("lembra", "L_MENSAGEIRO"); mensageiro.set_meta("parado", true)
	j.brinq.push_front(mensageiro)
# ---------------------------------------------------------------- 10. a volta
func do_pote() -> Dictionary: return {}
func suja_lancheira(calma: bool) -> void: # a vitamina pingou, e secou
	for n: MeshInstance3D in [j.base, j.tampa_m]:
		var s := n.material_override as ShaderMaterial
		if s == null: continue
		for k: Array in [["mancha_a", Vector3(0.60, 0.70, 0.34)], ["mancha_b", Vector3(0.86, 0.90, 0.66)], ["crosta_a", Vector3(0.62, 0.66, 0.34)], ["crosta_b", Vector3(0.40, 0.46, 0.16)], ["crosta_c", Vector3(0.26, 0.29, 0.09)]]: s.set_shader_parameter(k[0], k[1])
	await super(calma)
func restos(calma: bool) -> Array: ## com a lata torta, os bijus nao chegam inteiros
	var torta := absf(_torta()) > Grade.NIVEL
	var de := {}
	for d in pecas:
		if d.posta:
			if not de.has(d.tipo): de[d.tipo] = []
			var p := na_lata(d)
			de[d.tipo].append({"p": Vector3(p.x, 0.22, p.z), "rot": d.rot, "r": Rect2(p.x - d.pw * CEL / 2, p.z - d.ph * CEL / 2, d.pw * CEL, d.ph * CEL)})
		(d.no as Node3D).queue_free()
	pecas.clear()
	var s: Array = []
	var sobra := func(nome: String, o: Dictionary, giro: float, lembra: String) -> void:
		var n := poe(nome, o.p, giro, j.cx)
		s.append(n); n.set_meta("lembra", lembra)
	sobra.call("alga_resto", de.bolinho_de_arroz[1], 0.7, "L_SOBRA_ALGA")
	sobra.call("melao_mordido", de.melao[0], 1.1, "L_SOBRA_MELAO")
	if torta: for i: int in [0, 2]: sobra.call("biju_quebrado", de.biju[i], -de.biju[i].rot * PI / 2 + 0.12, "L_SOBRA_BIJU")
	if calma: await quadro
	var fi := Tranca.fiapos()
	j.cx.add_child(fi)
	fi.position = de.queijo_tranca[0].p; fi.rotation.y = -de.queijo_tranca[0].rot * PI / 2 + 0.3; fi.set_meta("lembra", "L_SOBRA_TRANCA")
	s.append(fi)
	for k in 4: # farelo de biju onde cada um viajou
		var r: Rect2 = de.biju[k].r
		if calma: await quadro
		for i in 9 if torta else 5:
			var t := randf_range(0.08, 0.15) if i < 2 else randf_range(0.04, 0.08)
			var f := Pecas.migalha(t, farelo_de("biju"))
			j.cx.add_child(f); f.position = Vector3(randf_range(r.position.x, r.end.x), 0.22 + t * 0.30, randf_range(r.position.y, r.end.y)); f.rotation = Vector3(randf_range(-0.3, 0.3), randf() * TAU, 0.0)
	return s
func dedo(mt: Mascara, calma: bool) -> void: ## uma bicicleta, com o dedo sujo de vitamina
	var l: Array = []
	var linha := func(a: Vector2, b: Vector2) -> void:
		var n := maxi(3, int(a.distance_to(b) / 0.055))
		for i in n + 1: l.append(a.lerp(b, i / float(n)))
	for x: float in [-1.25, 1.25]:
		for i in 44: l.append(Vector2(x, -0.55) + Vector2.from_angle(TAU * i / 44.0) * 0.72)
	var eixo := Vector2(-0.18, -0.50)
	for x: Array in [[Vector2(-1.25, -0.55), Vector2(-0.52, 0.45)], [Vector2(-1.25, -0.55), eixo], [eixo, Vector2(-0.58, 0.66)], [Vector2(-0.52, 0.45), Vector2(0.86, 0.52)], [eixo, Vector2(0.86, 0.52)], [Vector2(1.25, -0.55), Vector2(0.80, 0.86)],
			[Vector2(0.80, 0.86), Vector2(0.42, 0.98)], [Vector2(-0.86, 0.70), Vector2(-0.34, 0.68)]]: linha.call(x[0], x[1])
	for i in l.size():
		if calma and i % 30 == 0: await quadro
		mt.pincel(Vector3((l[i] as Vector2).x, 0, 3.0 + (l[i] as Vector2).y), 0.085, Vector4(1.0, -1, -1, -1), 1.0)
# ---------------------------------------------------------------- os riscos na tampa
var _riscos: Array[MeshInstance3D] = [] ## o antigo, feito com prego, e o de hoje
func _risca() -> void: ## do lado de dentro da tampa. De manha o antigo quase nao se ve; o de hoje so aparece quando a espuma sai
	for i in 2:
		var nome := ["riscado_antigo", "riscado_novo"][i] as String
		if not ResourceLoader.exists("res://arte/%s.png" % nome): continue
		var r := MeshInstance3D.new()
		var q := PlaneMesh.new()
		q.size = Vector2(2.7, 2.7)
		r.mesh = q
		r.material_override = Liquido.mat("risco", {"t": load("res://arte/%s.png" % nome), "mostra": 0.0})
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r.set_meta("sem_corpo", true); r.set_meta("i", i)
		r.rotation.x = PI; r.position = Vector3(-1.6 + 3.2 * i, 0.285, 3.0)
		j.tampa_m.add_child(r); _riscos.append(r)
func _clareia() -> void:
	var ma: Mascara = j.tampa_m.get_meta("masc") if j.tampa_m.has_meta("masc") else null
	for r in _riscos:
		var i: int = r.get_meta("i")
		var limpo := 0.30 if i == 0 else 0.0
		if ma:
			var suja := 0.0
			for k in 9:
				var p := r.position + Vector3((k % 3 - 1) * 0.8, 0, (k / 3 - 1) * 0.8)
				suja += minf(1.0, ma.valor(p, 0) + ma.valor(p, 1) + ma.valor(p, 3))
			limpo = maxf(limpo * 0.5, 1.0 - suja / 9.0 * 1.6)
			if j.etapa < 10: limpo = minf(limpo, 0.30 if i == 0 else 0.0) # antes da pia, a sujeira ainda o esconde
		var s := r.material_override as ShaderMaterial
		s.set_shader_parameter("mostra", lerpf(float(s.get_shader_parameter("mostra")), limpo, 0.06))
# ---------------------------------------------------------------- 12. a noite
const VARAO := Vector2(14.76, -6.74) ## altura e fundo do varao da cortina
const NOITE := Vector3(-4.2, 0.08, -4.6) ## o mensageiro no balcao, embaixo da janela
func guardar() -> void:
	_poe_noite() # com a camera na pia
	await super()
func _poe_noite() -> void:
	if not is_instance_valid(mensageiro): _chega_mensageiro()
	mensageiro.position = NOITE; mensageiro.rotation = Vector3(-PI / 2, 0, 0)
func antes_da_luz() -> void: ## no varao, onde a mao quiser: o vento da noite faz o resto
	var me := mensageiro
	j.hud.mostra("MENSAGEIRO")
	var x := 0.0
	while true:
		guia(me, meio_de(me), Vector3(_livre_no_varao(3.4), VARAO.x - 1.6, VARAO.y))
		await pega([me], 0.35)
		Som.tubo(2, 0.4); m.treme(0.15, 0.03)
		var perto_ := false
		var q := me.position
		var dif := meio_de(me) - m.plano_z(-6.2)
		var ergue := 0.0
		while m.ainda(0.25) and not (perto_ and not m.segura):
			var dt: float = await quadro
			ergue = minf(1.0, ergue + dt * 2.6)
			dif = dif.lerp(Vector3.ZERO, 1.0 - exp(-dt * 5.0))
			q = m.plano_z(-6.2) + dif + Vector3(0, 1.6, 0) # a mao segura pelo disco: a argola fica acima dela
			perto_ = q.y > VARAO.x - 2.4
			var alvo := Vector3(_livre_no_varao(q.x), VARAO.x, VARAO.y) if perto_ else Vector3(clampf(q.x, -12.0, 13.0), maxf(q.y, 4.8), -5.6)
			me.position = me.position.lerp(alvo, 1.0 - exp(-dt * 12.0))
			me.rotation.x = lerp_angle(me.rotation.x, 0.0, 1.0 - exp(-dt * 7.0))
			me.juntos = 1.0 - 0.7 * smoothstep(0.0, 1.0, ergue)
		if perto_:
			x = _livre_no_varao(q.x)
			var s := 0.05 + 0.04 * me.position.distance_to(Vector3(x, VARAO.x, VARAO.y))
			anda(me, Vector3(x, VARAO.x, VARAO.y), s, Vector3.ZERO)
			await espera(s + 0.02)
			break
		Som.tubo(0, 0.4)
		arco(me, NOITE, 0.6, Vector3(-PI / 2, 0, 0), 0.5)
		j.create_tween().tween_property(me, "juntos", 1.0, 0.4)
		await espera(0.62)
	j.guia = {}; j.hud.mostra("")
	Som.toca("amarra", 0.9); m.treme(0.3, 0.04)
	j.create_tween().tween_property(me, "juntos", 0.0, 0.7).set_trans(Tween.TRANS_SINE)
	Salvo.dados.mensageiro = [snappedf(x, 0.01)]; Salvo.grava()
	await espera(0.7)
	me.vento = 1.0; me.sopra(1.0) # a vela e o bilhete da manha
	Som.laco("ventania", 0.22)
	await espera(1.6)
	j.hud.fala("MENSAGEIRO_LIDO")
	var t := 0.0
	while t < 6.5:
		t += await quadro
		j.guia = {"no": me, "de": me.global_position + Vector3(0, -2.4, 0.3)}
		if t > 0.8 and m.apertou and not j.hud.ocupado(): break
	m.larga()
	j.guia = {}
	j.hud.fala("")
	Som.laco("ventania", 0.0)
	await espera(0.4)
func _livre_no_varao(x: float) -> float: return j.casa.livre_no_varao(x) if j.casa.has_method("livre_no_varao") else clampf(x, -9.4, 11.4) ## longe da luminaria e do cordao de bandeirinhas
# ---------------------------------------------------------------- retomar de uma etapa salva
func refaz() -> void:
	prontas()
	for i in 3:
		var b := poe("bolinho_de_arroz", lugar_do_arroz(i))
		b.set_meta("lembra", "L_BOLINHO")
		nova("bolinho_de_arroz", b, 3, 3, 2, b.position)
		j.fis.larga(b)
	for i in 4: _bola_pronta(poe("melao_bola", Vector3.ZERO, i * 1.3), i)
	garrafa = _cor_da_vitamina(faz_garrafa(GARRAFA, true))
	var t := Tranca.new(0, 10)
	j.add_child(t); t.position = TABUA
	_tranca_pronta(t)
	faca = mesa.get("faca")
func arruma(n: int) -> void:
	await super(n)
	if n in [2, 3, 4, 5]:
		_solta = n < 5
		if n < 5: _pesa(true)
	if n == 8 or n == 9:
		_na_argola(); cadeado.embaralha(true)
		if n == 8 and absf(_torta()) > Grade.NIVEL: j.mochila.pende(clampf(_torta() / 14.0, -1.0, 1.0))
	elif n >= 10:
		boca(true)
		cadeado.abre(true); cadeado.scale = Vector3.ONE; cadeado.position = NO_BALCAO; cadeado.rotation = Vector3(-PI / 2, 0, 0.35)
func sem_corpo() -> Array: return []
func aquece() -> Array[Callable]: return [func() -> Node3D: return Tranca.new(0, 10, false), func() -> Node3D: return Tranca.new(0, 6), func() -> Node3D: return Alga.new(), func() -> Node3D: return Cadeado.new(), func() -> Node3D: return Bolsa.new(),
	func() -> Node3D: return Mensageiro.new(), func() -> Node3D: return Vapor.new(Vector2(1, 1), 4), func() -> Node3D: return Liquido.superficie(LEITE, 0.8), func() -> Node3D: return Liquido.fio(VITAMINA, 0.12, 1.0),
	Carga._com.bind("encaixe", "biju"), Carga._com.bind("risco", ""), func() -> Node3D: return Papelaria.cartao(j.cartoes.resposta())]
