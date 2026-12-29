class_name EtapasFesta extends Etapas
## O sexto dia: a festa junina da escola, que e tambem a despedida da Bia. O bolo sai da forma, ganha bandeirinhas de acucar e se corta para
## os dois lados; o milho estoura na panela; o quentao de uva vai de concha para a garrafinha. E uma mao de papel, fechada, precisa de um lugar.
const BOLO := Vector3(-7.2, 0.3, 0.3)
const FOGO := Vector3(-15.6, 0, -3.0)
const BRASA := 0.085 ## a serpentina, acima da chapa: as panelas pousam nela
const DEITA := 1.31 ## o que esta encostado na geladeira, em radianos acima do balcao
const MOLDE := Vector3(-10.5, 2.05, -6.14)
const TAMPA := Vector3(-14.2, 1.47, -6.24)
const PIRES := Vector3(-15.9, 0, 1.25)
const COPINHO := Vector3(-12.25, 0, -0.55)
const SACO := Vector3(-10.95, 0, -4.0)
const PAMONHA := Vector3(-8.65, 0, -4.15)
const MAO := Vector3(-5.75, 0, -3.85)
const MAO_FORA := Vector3(4.7, 0, 4.7) ## quem ficou de fora espera do outro lado, a vista
const GARRAFINHA := Vector3(-17.2, 0, -0.35)
const TIGELA := Vector3(-13.45, 0, 3.2)
const NAPA := Vector3(-16.15, 0, 4.85)
const NOVELO := Vector3(-17.3, 0.13, 3.7)
const UVA := Color(0.43, 0.06, 0.20, 0.95) ## antes de apurar
const QUENTAO := Color(0.25, 0.015, 0.08, 0.97)
const FORA := Vector3(-26.0, 0.4, 2.0)
var varal: Varal
func _init(jogo: Jogo) -> void:
	super(jogo)
	casa_tira = BOLO
	quadro.connect(_ao_quadro)
func _ao_quadro(dt: float) -> void: ## o que continua acontecendo mesmo com a mao longe
	var pa: Variant = mesa.get("panela")
	if is_instance_valid(pa):
		(pa as PanelaDePipoca).anda(dt)
		if _milho >= 0.0: _estoura(pa, dt)
	var sa: Variant = mesa.get("saco")
	if is_instance_valid(sa): (sa as SacoDePipoca).flores.anda(dt)
	if is_instance_valid(mesa.get("panelinha")): _caldo(dt)
	if is_instance_valid(varal) and varal.solto:
		varal.anda(dt)
		if j.guia.has("ponta"): j.guia.de = varal.ponta(j.guia.ponta) # a ponta balanca: a dica vai com ela
	if is_instance_valid(_perdida) and m.apertou and not j.hud.ocupado() and j.escolhe([_perdida], 0.10): _come()
# ---------------------------------------------------------------- a bancada posta
func poe_mesa(n: int) -> void:
	bowl.position = TIGELA
	if n >= 4: return
	poe_faca(Vector3(-11.25, 0.16, 0.1))
	poe_guardanapo(NAPA) # com o novelo de barbante em cima
	poe_coisa("barbante", [NOVELO, 0.4, "mole"], "L_BARBANTE")
	if n >= 2: return
	Bolo.limpa(false)
	_poe_bolo(); _poe_fogareiro(); _poe_quentao()
	prontas()
func _some_com(n: Node3D, k: String, giro: Variant = null) -> void: ## a ferramenta ja serviu: vai para a pia
	mesa.erase(k); j.fis.tira(n); j.brinq.erase(n)
	arco(n, FORA, 0.85, giro, 1.7)
	j.create_tween().tween_callback(n.queue_free).set_delay(0.9)
func _coisa(n: Node3D, k: String, p: Vector3, som: String, massa: float, lembra := "") -> void: ## um objeto feito aqui entra na bancada
	if n.get_parent() == null: j.add_child(n)
	n.name = k; n.position = p; n.set_meta("som", "toque_" + som)
	if lembra != "": n.set_meta("lembra", lembra)
	j.fis.poe(n, som, massa)
	j.brinq.append(n); mesa[k] = n
func _poe_bolo() -> void:
	var f := Node3D.new()
	f.add_child(Pecas.criar("forma_bolo"))
	var b := Bolo.new(0, Bolo.INTEIRO, true)
	b.name = "dentro"; b.position.y = 0.09
	f.add_child(b)
	j.add_child(f)
	f.name = "forma_bolo"; f.position = BOLO; f.set_meta("som", "toque_metal"); f.set_meta("lembra", "L_FORMA_BOLO")
	j.fis.poe(f, "metal", 2.0, false, [[Jogo._cx(4.1, 0.94, 4.1), Transform3D(Basis.IDENTITY, Vector3(0, 0.49, 0))]])
	j.brinq.append(f); mesa["forma_bolo"] = f
	var mo := Molde.new()
	mo.basis = Basis(Vector3.RIGHT, DEITA)
	_coisa(mo, "molde", MOLDE, "mole", 0.3, "L_MOLDE"); mo.set_meta("som", "papel"); mo.set_meta("ignora_topo", true)
	poe_coisa("pires", [PIRES, 0.0, "plastico"])
	var pe := poe("peneira", PIRES + Vector3(0, 0.70, 0), 0.10)
	var ac := MeshInstance3D.new()
	ac.name = "acucar"; ac.set_meta("sem_corpo", true)
	ac.mesh = Papelaria.torno([[0.84, -0.26], [0.74, -0.13], [0.52, -0.03], [0.24, 0.03], [0.0, 0.045]], 36)
	var s := Pecas.fosco(Color(0.95, 0.93, 0.90), 1.0)
	s.normal_enabled = true; s.normal_texture = load("res://arte/bolo_normal.webp"); s.normal_scale = 0.5
	ac.material_override = s
	pe.add_child(ac)
	pe.name = "peneira"; pe.set_meta("som", "toque_metal"); pe.set_meta("lembra", "L_PENEIRA_ACUCAR")
	var c := CylinderShape3D.new()
	c.radius = 1.05; c.height = 0.52
	j.fis.poe(pe, "metal", 0.6, false, [[c, Transform3D(Basis.IDENTITY, Vector3(0, -0.24, 0))]])
	j.brinq.append(pe); mesa["peneira"] = pe
func _poe_fogareiro() -> void:
	var fo := Fogareiro.new()
	_coisa(fo, "fogareiro", FOGO, "metal", 8.0, "L_FOGAREIRO")
	_coisa(PanelaDePipoca.new(), "panela", _na_boca(1), "metal", 3.0, "L_PANELA_PIPOCA")
	var ta := TampaDePanela.new()
	ta.basis = Basis(Vector3.RIGHT, DEITA)
	_coisa(ta, "panela_tampa", TAMPA, "metal", 1.0, "L_TAMPA_PANELA"); ta.set_meta("ignora_topo", true)
	var co := Node3D.new()
	co.add_child(Pecas.criar("copinho_milho"))
	co.add_child(_graos())
	_coisa(co, "copinho_milho", COPINHO, "plastico", 0.6, "L_MILHO_PIPOCA")
	_coisa(SacoDePipoca.new(), "saco", SACO, "mole", 0.4, "L_SAQUINHO_PIPOCA"); mesa.saco.set_meta("som", "papel")
static func _na_boca(i: int) -> Vector3: return FOGO + (Fogareiro.BOCAS[i] as Vector3) + Vector3(0, BRASA, 0)
static func _graos() -> MultiMeshInstance3D: ## o milho cru, no copinho
	var g := MultiMesh.new()
	g.transform_format = MultiMesh.TRANSFORM_3D
	g.mesh = Pecas.malha("pirua")
	g.instance_count = 70
	var a := RandomNumberGenerator.new()
	a.seed = 4
	for i in 70:
		var r := 0.50 * sqrt((i + 0.5) / 70.0)
		g.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(a.randf() * TAU, a.randf() * TAU, 0)), Vector3(cos(i * 2.39996) * r, 0.70 + 0.12 * (1.0 - r * 2.0) + a.randf() * 0.05, sin(i * 2.39996) * r)))
	var n := MultiMeshInstance3D.new()
	n.name = "graos"; n.multimesh = g; n.material_override = Pecas.material("pirua")
	return n
func _poe_quentao() -> void:
	var po := Node3D.new()
	po.add_child(Pecas.criar("panelinha"))
	var su := Liquido.superficie(UVA, 0.6)
	su.name = "suco"; su.set_meta("sem_corpo", true)
	po.add_child(su)
	var va := Vapor.new(Vector2(0.55, 0.55), 12, false, 1.0, 0.95)
	va.name = "vapor"; va.position.y = 1.0
	po.add_child(va)
	j.add_child(po)
	po.name = "panelinha"; po.position = _na_boca(0); po.set_meta("som", "toque_metal"); po.set_meta("lembra", "L_PANELINHA")
	var c := CylinderShape3D.new()
	c.radius = 1.04; c.height = 1.12
	j.fis.poe(po, "metal", 3.0, false, [[c, Transform3D(Basis.IDENTITY, Vector3(0, 0.57, 0))]])
	j.brinq.append(po); mesa["panelinha"] = po
	var co := Node3D.new()
	co.add_child(Pecas.criar("concha"))
	var ch := Liquido.superficie(QUENTAO, 0.6)
	ch.name = "cheia"; ch.position.y = 0.23; ch.scale = Vector3(0.30, 0.5, 0.30); ch.visible = false; ch.set_meta("sem_corpo", true)
	co.add_child(ch)
	j.add_child(co)
	co.name = "concha"; co.set_meta("sem_corpo", true); co.set_meta("som", "toque_metal"); co.transform = _concha_dentro()
	mesa["concha"] = co
	poe_coisa("laranja_rodela", [Vector3(-15.55, 0, -0.70), 0.5, "mole"], "L_LARANJA_CRAVO")
	poe_coisa("canela", [Vector3(-14.0, 0, -0.62), 0.12, "madeira"], "L_CANELA")
	poe_coisa("garrafa_tampa", [Vector3(-12.2, 0, 0.98), 0.0, "plastico"])
	garrafa = _cor_da_uva(faz_garrafa(GARRAFINHA))
	j.fis.poe(garrafa, "plastico", 1.0)
	_sopa = {"nivel": 0.84, "gira": 0.0, "ang": 0.0, "pronto": 0.0, "boia": []}
	_caldo(0.0)
func _concha_dentro() -> Transform3D: return Transform3D(Basis(Vector3.UP, -0.5) * Basis(Vector3.RIGHT, -0.52), _na_boca(0) + Vector3(0.10, 0.12, 0.28)) ## esquecida na panela, com o cabo na beirada
var _vidro: ShaderMaterial ## a parede da garrafinha
func _cor_da_uva(g: Node3D) -> Node3D:
	var ag := g.get_node("agua") as Agua
	(ag.material_override as ShaderMaterial).set_shader_parameter("cor", Color(0.31, 0.006, 0.095, 0.97) if Jogo.rico() else Color(0.30, 0.012, 0.095, 0.97)) # o tom do computador (AgX) lava o vinho
	for v: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
		var s := v.material_override as ShaderMaterial
		if s and s.shader.resource_path.ends_with("/vidro.gdshader"): _vidro = s
	_tinge_vidro(clampf(ag.nivel, 0.0, 1.0))
	return g
func _tinge_vidro(x: float) -> void: ## com cor la dentro, a parede de vidro nao pode embacar
	_vidro.set_shader_parameter("limpo", x); _vidro.set_shader_parameter("cor", Color(0.72, 0.90, 0.92).lerp(Color(0.82, 0.56, 0.66), x))
func prontas() -> void: ## o que ja esta pronto: a pamonha na palha, as fisalis de lanterninha e a mao dela
	var p := poe("pamonha", PAMONHA)
	p.set_meta("lembra", "L_PAMONHA")
	nova("pamonha", p, 4, 2, 2, PAMONHA)
	j.fis.larga(p)
	for i in 5:
		var q := Vector3(-9.5 + i * 1.24, 0, 3.72)
		var o := poe("fisalis", q, i * 1.3)
		o.set_meta("lembra", "L_FISALIS")
		nova("fisalis", o, 2, 2, 2, q)
		j.fis.larga(o)
	var ma := MaoDePapel.new()
	ma.gruda()
	j.add_child(ma)
	ma.position = MAO; ma.set_meta("lembra", "L_MAO_PAPEL")
	nova("mao_de_papel", ma, 4, 3, 1, MAO)
	j.fis.larga(ma)
# ---------------------------------------------------------------- 2. preparar
func a_preparar() -> Dictionary:
	var fo: Fogareiro = mesa.fogareiro
	return {"bolo": [mesa.forma_bolo, mesa.molde, mesa.peneira], "pipoca": [mesa.copinho_milho, mesa.panela, mesa.panela_tampa, mesa.saco, fo.botao[1]],
		"quentao": [mesa.laranja_rodela, mesa.canela, mesa.panelinha, mesa.concha, garrafa, mesa.garrafa_tampa, fo.botao[0]]}
func antes_de(_q: String) -> void: pass
func preparou() -> void:
	faca = mesa.faca
	Som.toca_em("arrasta", j.lado(FOGO), 0.4)
	_some_com(mesa.fogareiro, "fogareiro")
	await espera(0.35)
func segue_(p: Vector3) -> void: ## a mao esfrega: a dica acompanha o ponto que falta
	if j.guia.has("no"): j.guia["para"] = p
## o que esta encostado na geladeira se deita na mao. Largado longe do alvo, volta a se encostar
func _leva_encostado(n: Node3D, alvo: Vector3, raio: float, alto: float) -> void:
	var casa := n.transform
	while true:
		guia(n, meio_de(n), alvo)
		await pega([n])
		j.fis.tira(n)
		var em := [false]
		await leva(n, alto, func(dt: float) -> bool:
			n.quaternion = n.quaternion.slerp(Quaternion.IDENTITY, 1.0 - exp(-dt * 11.0))
			var q := m.plano(alvo.y)
			em[0] = Vector2(q.x - alvo.x, q.z - alvo.z).length() < raio
			if em[0]: n.global_position = n.global_position.lerp(alvo + Vector3(0, 0.40, 0), 1.0 - exp(-dt * 16.0))
			return em[0])
		if em[0]: break
		Som.toca("pega", 0.5)
		var a := n.transform
		j.create_tween().tween_method(func(x: float) -> void: n.transform = a.interpolate_with(casa, x), 0.0, 1.0, 0.36).set_trans(Tween.TRANS_SINE)
		await espera(0.38)
		j.fis.poe(n, "mole", 0.5)
	n.quaternion = Quaternion.IDENTITY
	var b := n.global_position
	var t := j.create_tween()
	t.tween_method(func(x: float) -> void: n.global_position = b.lerp(alvo, x), 0.0, 1.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await espera(0.15)
# ---------------------------------------------------------------- o bolo
func bolo() -> void:
	j.vai("bolo", 0.9)
	var f: Node3D = mesa.forma_bolo
	j.fis.tira(f); j.brinq.erase(f)
	j.hud.mostra("VIRA_FORMA")
	await _vira_forma(f)
	j.hud.mostra("BATE_FORMA")
	await _bate_forma(f)
	j.hud.mostra("LEVANTA_FORMA")
	await _levanta_forma(f)
	j.hud.mostra("MOLDE")
	var mo: Molde = mesa.molde
	await _leva_encostado(mo, BOLO + Vector3(0, Bolo.ALT + 0.015, 0), 2.3, 0.4)
	j.brinq.erase(mo)
	Som.toca("papel", 0.9); Som.toca("alisa", 0.4)
	j.vai("neve", 0.8)
	j.hud.mostra("NEVA")
	await _neva()
	j.hud.mostra("TIRA_MOLDE")
	await _tira_molde(mo)
	var b: Bolo = mesa.bolo
	mesa.erase("bolo")
	_bolo_pronto(b)
	j.quica(b, 0.04)
	Som.nota(4, 0.5); Som.nota(7, 0.35)
	j.hud.faiscas(BOLO + Vector3(0, 1.4, 0), 4)
	await espera(0.6)
func _bolo_pronto(b: Bolo) -> void:
	b.set_meta("lembra", "L_BOLO")
	var d := nova("bolo_de_fuba", b, Bolo.N, Bolo.N, 2, BOLO)
	d.ini = 0; d.fim = Bolo.INTEIRO
	j.fis.larga(b)
## a mao puxa para um lado e a forma da meia-volta por cima dele, em volta do proprio meio e alta o bastante para a quina nao entrar na tabua
func _gira_forma(f: Node3D, k: float, lado: float) -> void:
	var a := lado * PI * k
	var r := Basis(Vector3.BACK, a)
	f.transform = Transform3D(r, BOLO + Vector3(0, 0.49 * absf(cos(a)) + 2.03 * absf(sin(a)) + 0.22 * sin(PI * k), 0) - r * Vector3(0, 0.49, 0))
func _vira_forma(f: Node3D) -> void:
	var k := 0.0
	var lado := 1.0
	while k < 1.0:
		guia(f, BOLO + Vector3(0.6, 0.9, 0.4), BOLO + Vector3(-4.4, 0.9, 0.4))
		await pega([f])
		Som.toca("pega", 0.8); Som.toca("toque_metal", 0.3, 0.9)
		var x0 := m.plano(1.2).x
		var quer := 0.0
		while m.segura and k < 1.0:
			var dt: float = await quadro
			var d := m.plano(1.2).x - x0
			if k < 0.05 and absf(d) > 0.12: lado = -signf(d) # vira para o lado em que a mao puxa
			quer = clampf(-d * lado / 3.4, 0.0, 1.0)
			k = lerpf(k, quer, 1.0 - exp(-dt * 9.0))
			if k > 0.985: k = 1.0
			_gira_forma(f, k, lado)
		if k < 1.0:
			var ate := 1.0 if quer > 0.45 else 0.0
			var s := 0.12 + 0.34 * absf(ate - k)
			j.create_tween().tween_method(func(x: float) -> void: _gira_forma(f, x, lado), k, ate, s).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			await espera(s + 0.02)
			k = ate
			if k == 0.0: Som.toca("toque_metal", 0.5)
	_gira_forma(f, 1.0, lado)
	Som.toca("tabua", 0.9); Som.toca("toque_metal", 0.7, 0.8); m.treme(0.5, 0.06)
	(f.get_node("dentro") as Node3D).queue_free() # la embaixo, ninguem ve: o fundo dele agora e o lado de cima
	var b := Bolo.new()
	b.name = "bolo"; b.position = BOLO; b.set_meta("som", "bolo")
	j.add_child(b); mesa["bolo"] = b
	await espera(0.25)
func _bate_forma(f: Node3D) -> void: ## tres palmadas: o som vai ficando oco, porque o bolo se soltou
	for i in 3:
		guia(f, BOLO + Vector3([-0.5, 0.6, 0.0][i], 1.28, [0.3, -0.2, 0.2][i]))
		await clica([f])
		Som.toca("bate_forma", 0.9, 0.86 + 0.13 * i); m.treme(0.35, 0.05)
		var w := j.create_tween()
		w.tween_property(f, "position:y", BOLO.y + 0.93, 0.05)
		w.tween_property(f, "position:y", BOLO.y + 0.98 + 0.03 * i, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await espera(0.18)
	Som.toca("desenforma", 0.9)
	await espera(0.12)
func _levanta_forma(f: Node3D) -> void:
	var casa := BOLO + Vector3(0, 0.98, 0)
	var va := Vapor.new(Vector2(1.5, 1.5), 16, false, 1.0, 1.3)
	j.add_child(va)
	va.position = BOLO + Vector3(0, Bolo.ALT, 0)
	while true:
		guia(f, meio_de(f), BOLO + Vector3(-6.2, 0, 1.4))
		await pega([f])
		va.emitting = true
		Som.toca("toque_metal", 0.4, 1.2)
		await leva(f, 1.7)
		if Vector2(f.position.x - BOLO.x, f.position.z - BOLO.z).length() > 1.5: break
		anda(f, casa, 0.25)
		await espera(0.26)
		Som.toca("toque_metal", 0.5)
	_some_com(f, "forma_bolo")
	j.create_tween().tween_callback(func() -> void: va.emitting = false).set_delay(2.0)
	j.create_tween().tween_callback(va.queue_free).set_delay(6.0)
static func _po_de_acucar() -> GPUParticles3D: ## o acucar que passa pela tela da peneira
	var g := GPUParticles3D.new()
	var p := ParticleProcessMaterial.new()
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; p.emission_box_extents = Vector3(0.62, 0.02, 0.62)
	p.direction = Vector3.DOWN; p.spread = 5.0; p.initial_velocity_min = 0.6; p.initial_velocity_max = 1.6; p.gravity = Vector3(0, -11, 0)
	p.scale_min = 0.5; p.scale_max = 1.2
	g.process_material = p; g.amount = 170; g.lifetime = 0.34; g.randomness = 1.0
	var q := QuadMesh.new()
	q.size = Vector2(0.045, 0.045)
	var s := StandardMaterial3D.new()
	s.albedo_color = Color(1.0, 0.99, 0.96, 0.85); s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = s; g.draw_pass_1 = q
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.visibility_aabb = AABB(Vector3(-2, -3, -2), Vector3(4, 4, 4)); g.set_meta("sem_corpo", true); g.emitting = false
	return g
const NEVADO := 0.93 ## daqui para a frente o acucar se espalha sozinho
func _neva() -> void: ## a peneira treme na mao, e o acucar cai onde ela passa
	var pe: Node3D = mesa.peneira
	var casa := pe.transform
	var ac: Node3D = pe.get_node("acucar")
	j.fis.tira(pe); j.brinq.erase(pe)
	var po := _po_de_acucar()
	j.add_child(po)
	var topo := BOLO + Vector3(0, Bolo.ALT, 0)
	var ALTO := Vector3(0, 1.25, 0)
	var t := 0.0
	while Bolo.coberto() < NEVADO:
		guia(pe, meio_de(pe), topo + ALTO + Bolo.falta(Vector3.ZERO) - Vector3(0, Bolo.ALT, 0))
		j.guia["esfrega"] = true
		await pega([pe], 0.15)
		Som.toca("pega", 0.6)
		var ant := m.plano(topo.y + ALTO.y)
		var vel := 0.0
		while m.ainda(0.4) and Bolo.coberto() < NEVADO:
			var dt: float = await quadro
			t += dt
			var q := m.plano(topo.y + ALTO.y)
			vel = lerpf(vel, minf(q.distance_to(ant) / maxf(dt, 0.0001), 12.0), 1.0 - exp(-dt * 9.0)); ant = q
			var l := q - topo
			var em := absf(l.x) < 2.7 and absf(l.z) < 2.7
			pe.position = pe.position.lerp(Vector3(q.x, topo.y + ALTO.y + (0.0 if em else 0.35), q.z), 1.0 - exp(-dt * 18.0))
			var tr_ := clampf(vel * 0.012, 0.0, 0.05)
			pe.rotation = Vector3(sin(t * 47.0) * tr_, casa.basis.get_euler().y, sin(t * 39.0 + 1.0) * tr_)
			po.position = pe.position + Vector3(0, -0.52, 0); po.emitting = em and vel > 0.25; po.amount_ratio = clampf(vel * 0.25, 0.15, 1.0)
			if em: Bolo.neva(pe.position - topo, 0.82, dt * (0.25 + 1.15 * minf(vel, 5.0)))
			Som.laco("peneira", clampf(vel * 0.09, 0.0, 0.8) if em else 0.0, -1.0, 1.10 + 0.012 * vel)
			ac.scale = Vector3.ONE * lerpf(1.0, 0.45, Bolo.coberto())
			segue_(topo + ALTO + Bolo.falta(l) - Vector3(0, Bolo.ALT, 0))
		Som.laco("peneira", 0.0)
		po.emitting = false
		if Bolo.coberto() < NEVADO:
			var de := pe.transform
			j.create_tween().tween_method(func(x: float) -> void: pe.transform = de.interpolate_with(casa, smoothstep(0.0, 1.0, x)); pe.position.y += 0.8 * sin(PI * x), 0.0, 1.0, 0.4)
			await espera(0.42)
	j.guia = {}
	for i in 24: Bolo.completa_neve(0.16); await quadro
	while m.segura: await quadro
	_some_com(pe, "peneira"); _some_com(mesa.pires, "pires")
	po.queue_free()
	Som.nota(2, 0.4)
func _tira_molde(mo: Molde) -> void: ## solta uma beirada e o papel vem inteiro: ficam as bandeirinhas
	while mo.solta < 1.0:
		guia(mo, mo.position + Vector3(1.6, 0.05, 0.3), mo.position + Vector3(-2.7, 0.05, 0.3))
		await pega([mo], 0.12)
		Som.toca("unha", 0.6)
		var q0 := m.plano(mo.position.y)
		var tq := 0.0
		var quer := 0.0
		while m.segura and mo.solta < 1.0:
			var dt: float = await quadro
			var q := m.plano(mo.position.y)
			quer = clampf(Vector2(q.x - q0.x, q.z - q0.z).length() / 3.5, 0.0, 1.0)
			var v := lerpf(mo.solta, quer, 1.0 - exp(-dt * 8.0))
			tq += absf(v - mo.solta)
			mo.solta = 1.0 if v > 0.985 else v
			if tq > 0.14: tq = 0.0; Som.toca("papel", 0.35, 1.1)
		if mo.solta < 1.0:
			var ate := 1.0 if quer > 0.5 else 0.0
			var s := 0.10 + 0.35 * absf(ate - mo.solta)
			j.create_tween().tween_property(mo, "solta", ate, s)
			await espera(s + 0.02)
			mo.solta = ate
	Som.toca("papel", 0.9)
	(mo.material_override as ShaderMaterial).set_shader_parameter("curva", 0.7)
	_some_com(mo, "molde")
	await espera(0.35)
# ---------------------------------------------------------------- a pipoca
var _milho := -1.0 ## quanto o milho ja cozinhou; negativo = fora do fogo
var _agito := 0.0 ## quanto a mao sacode
var _ultima := 0.0
var _perdida: Node3D ## a pipoca que caiu fora do saquinho
func _acende(i: int) -> void:
	var fo: Fogareiro = mesa.fogareiro
	j.hud.mostra("ACENDE")
	guia(fo.botao[i], meio_de(fo.botao[i]))
	await clica([fo.botao[i]], 0.24)
	fo.liga(i)
	j.hud.mostra("")
	await espera(0.7)
func pipoca() -> void:
	j.vai("fogareiro", 0.9)
	var pa: PanelaDePipoca = mesa.panela
	j.hud.mostra("MILHO")
	await leva_ate([mesa.copinho_milho], pa.position, 2.1, func(n: Node3D) -> void: await _cai_milho(n, pa))
	j.hud.mostra("TAMPA_PANELA")
	var ta: TampaDePanela = mesa.panela_tampa
	await _leva_encostado(ta, pa.position + Vector3(0, PanelaDePipoca.BOCA, 0), 2.1, 1.2)
	j.brinq.erase(ta); mesa.erase("panela_tampa")
	ta.reparent(pa); pa.tampa = ta
	Som.toca("tampa_bate", 0.5, 1.35); Som.toca("toque_metal", 0.5, 1.2); m.treme(0.3, 0.05)
	await _acende(1)
	j.hud.mostra("SACODE")
	await _sacode(pa)
	j.hud.mostra("DESPEJA_PIPOCA")
	await _enche_saco(pa)
func _cai_milho(n: Node3D, pa: PanelaDePipoca) -> void:
	j.fis.tira(n); j.brinq.erase(n)
	arco(n, pa.position + Vector3(-1.15, 2.15, 0), 0.28, Vector3.ZERO, 0.12)
	await espera(0.29)
	var graos: MultiMeshInstance3D = n.get_node("graos")
	var foram := 0
	var t := 0.0
	Som.toca("graos", 0.8)
	while foram < PanelaDePipoca.GRAOS:
		var dt: float = await quadro
		t += dt
		n.rotation.z = -1.95 * smoothstep(0.0, 0.40, t)
		var quer := int(clampf((t - 0.24) / 0.70, 0.0, 1.0) * PanelaDePipoca.GRAOS)
		while foram < quer:
			pa.cai(foram, pa.to_local(n.global_transform * Vector3(0.58 + randf_range(-0.05, 0.05), 0.84, randf_range(-0.30, 0.30))))
			foram += 1
			if foram == 24: Som.toca("graos", 1.0, 1.05)
		graos.multimesh.visible_instance_count = 70 - int(70.0 * foram / PanelaDePipoca.GRAOS)
	await espera(0.12)
	_some_com(n, "copinho_milho", Vector3.ZERO)
	await espera(0.25)
## como pega(), mas desiste quando basta() diz que ja nao precisa. Devolve se a mao pegou
func _pega_ou(l: Array, folga: float, basta: Callable) -> bool:
	while not basta.call():
		await quadro
		if not m.apertou or j.hud.ocupado(): continue
		if j.escolhe(l, folga): return true
		j.brinca()
	return false
func _sacode(pa: PanelaDePipoca) -> void: ## de um lado para o outro: assim nenhum grao queima. Parada, ela tambem estoura, so que devagar
	var casa := pa.position
	_milho = 0.0; _ultima = 0.0
	var basta := func() -> bool: return pa.flores.cheio()
	while not basta.call():
		guia(pa, meio_de(pa), casa + Vector3(0.35, 1.2, 0))
		j.guia["esfrega"] = true
		if not await _pega_ou([pa], 0.20, basta): break
		Som.toca("pega", 0.5)
		var q0 := m.plano(1.6)
		var ant := pa.position
		while m.segura and not basta.call():
			var dt: float = await quadro
			var d := m.plano(1.6) - q0
			pa.position = pa.position.lerp(casa + Vector3(clampf(d.x, -0.20, 0.72), 0, clampf(d.z, -0.30, 0.30)), 1.0 - exp(-dt * 22.0))
			var v := pa.position.distance_to(ant) / maxf(dt, 0.0001)
			ant = pa.position
			_agito = maxf(_agito, lerpf(_agito, minf(v, 6.0), 1.0 - exp(-dt * 12.0)))
			Som.laco("arrasto", clampf(v * 0.05, 0.0, 0.35), -1.0, 1.15)
		Som.laco("arrasto", 0.0)
		j.create_tween().tween_property(pa, "position", casa, 0.18).set_trans(Tween.TRANS_SINE)
		await espera(0.12)
	j.guia = {}
	_milho = -1.0
	Som.laco("milho", 0.0)
	while m.segura: await quadro
	pa.position = casa
	await espera(0.45)
func _estoura(pa: PanelaDePipoca, dt: float) -> void: ## um estouro sozinho, uma chuva deles, e o ultimo, que sempre atrasa
	_milho += dt * (0.045 + 0.20 * clampf(_agito / 3.0, 0.0, 1.0))
	_agito = lerpf(_agito, 0.0, 1.0 - exp(-dt * 4.0))
	Som.laco("milho", clampf(pa.rola * 0.35, 0.0, 0.8), -1.0, 1.0)
	var x := clampf((_milho - 0.24) / 0.76, 0.0, 1.0)
	var quer := 0 if _milho < 0.10 else maxi(1, int((pa.flores.quantas - 1) * x * x * (3.0 - 2.0 * x)))
	if x >= 1.0:
		_ultima += dt
		if _ultima > 1.0: quer = pa.flores.quantas
	var antes := pa.flores.n
	while pa.flores.n < quer and pa.estoura(1.25 if quer == 1 or _ultima > 1.0 else 1.0): pass
	if pa.flores.n > antes:
		var so := antes == 0 or _ultima > 1.0
		Som.toca("estouro", 1.0 if so else randf_range(0.45, 0.85), randf_range(0.86, 1.18))
		if so: m.treme(0.35, 0.05)
	if pa.tampa: (pa.tampa as TampaDePanela).embaca(smoothstep(0.05, 0.6, _milho))
func _enche_saco(pa: PanelaDePipoca) -> void: ## a tampa sai sozinha, a panela tomba e as pipocas escolhem o saquinho
	var sa: SacoDePipoca = mesa.saco
	var casa := pa.position
	j.fis.tira(pa); j.brinq.erase(pa); j.brinq.erase(sa)
	var vira := 0.0
	var cai := 0.0
	while not sa.flores.cheio():
		guia(pa, meio_de(pa), sa.position + Vector3(-0.5, 1.6, 0), 2.4)
		await pega([pa], 0.10)
		Som.toca("pega", 0.7)
		if pa.tampa: _destampa(pa)
		var dif := pa.position - m.plano(pa.position.y + 0.6)
		while m.segura and not sa.flores.cheio():
			var dt: float = await quadro
			dif = dif.lerp(Vector3.ZERO, 1.0 - exp(-dt * 4.0))
			var q := m.plano(1.6) + dif
			var em := Vector2(q.x - sa.position.x, q.z - sa.position.z).length() < 2.0
			var alvo := sa.position + Vector3(-1.72, 2.25, 0) if em else Vector3(q.x, 2.1, q.z)
			if pa.position.y < 1.5: alvo.x = pa.position.x; alvo.z = pa.position.z # primeiro sai do fogareiro
			pa.position = pa.position.lerp(alvo, 1.0 - exp(-dt * 11.0))
			vira = move_toward(vira, 1.0 if em and pa.position.distance_to(alvo) < 0.5 else 0.0, dt * 2.6)
			pa.rotation.z = -1.22 * smoothstep(0.0, 1.0, vira)
			if vira < 0.75: continue
			cai += dt
			while cai > 0.030 and not sa.flores.cheio():
				cai -= 0.030
				sa.flores.voa(sa.to_local(pa.global_transform * Vector3(1.30, 1.26, randf_range(-0.5, 0.5))), 0.10, 0.30)
				pa.flores.tira(); pa.flores.tira()
				if sa.flores.n % 5 == 0: Som.toca("pipoca", 0.7, randf_range(0.92, 1.1))
		if not sa.flores.cheio():
			vira = 0.0
			arco(pa, casa, 0.45, Vector3.ZERO, 0.4)
			await espera(0.46)
	j.guia = {}
	_cai_uma(sa)
	while m.segura: await quadro
	_some_com(pa, "panela", Vector3.ZERO)
	(mesa.fogareiro as Fogareiro).liga(1, false)
	await espera(0.35) # as ultimas ainda estao no ar
	mesa.erase("saco"); j.fis.tira(sa)
	_saco_pronto(sa)
	Som.toca("saco_pipoca", 0.7); j.quica(sa, 0.06)
	await espera(0.3)
func _saco_pronto(sa: SacoDePipoca) -> void:
	sa.set_meta("lembra", "L_PIPOCA"); sa.remove_meta("lembrada")
	nova("pipoca", sa, 3, 3, 3, SACO)
	j.fis.larga(sa)
func _destampa(pa: PanelaDePipoca) -> void:
	var ta := pa.tampa
	pa.tampa = null
	ta.reparent(j)
	Som.toca("toque_metal", 0.6, 1.25)
	var va := Vapor.new(Vector2(0.9, 0.9), 14, true, 1.3, 1.1)
	j.add_child(va); va.position = pa.position + Vector3(0, 1.3, 0); va.emitting = true
	j.create_tween().tween_callback(va.queue_free).set_delay(3.0)
	arco(ta, FORA, 0.95, null, 1.5)
	j.create_tween().tween_callback(ta.queue_free).set_delay(1.0)
func _cai_uma(sa: Node3D) -> void: ## uma sempre cai fora
	var p := Pecas.criar("pipoca1")
	j.add_child(p)
	p.name = "pipoca_perdida"; p.position = sa.position + Vector3(0.2, 1.5, 0.4); p.set_meta("som", ""); p.set_meta("lembra", "L_PIPOCA_PERDIDA")
	_perdida = p
	pula(p, Vector3(-11.9, 0.13, -1.95), 0.7, 0.42)
	j.create_tween().tween_property(p, "rotation", Vector3(2.0, 1.0, 5.0), 0.42)
	await espera(0.42)
	Som.toca("pipoca", 0.5, 1.2)
func _come() -> void: ## ninguem viu
	var p := _perdida
	_perdida = null
	m.larga()
	Som.toca("crocante", 0.9)
	j.lembra(p)
	var t := j.create_tween()
	t.tween_property(p, "position", p.position + Vector3(0, 1.6, 1.8), 0.22).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(p, "scale", Vector3.ZERO, 0.24)
	t.tween_callback(p.queue_free)
# ---------------------------------------------------------------- o quentao de uva
var _sopa := {} ## nivel, quanto gira, o angulo a que ja chegou, quanto apurou e o que boia
func _caldo(dt: float) -> void: ## a superficie na panelinha: o redemoinho continua um pouco depois da mao
	var po: Node3D = mesa.panelinha
	var su: MeshInstance3D = po.get_node("suco")
	var s := su.material_override as ShaderMaterial
	_sopa.gira = lerpf(_sopa.gira, 0.0, 1.0 - exp(-dt * 1.3))
	_sopa.ang += float(_sopa.gira) * dt
	var v := clampf(absf(_sopa.gira) / 5.0, 0.0, 1.0)
	su.position.y = _sopa.nivel; su.scale = Vector3(0.965, 1.0, 0.965)
	s.set_shader_parameter("cor", UVA.lerp(QUENTAO, _sopa.pronto)); s.set_shader_parameter("redemoinho", v); s.set_shader_parameter("roda", _sopa.ang)
	for x: Array in _sopa.boia: # a rodela e o pau de canela vao na corrente
		var n: Node3D = x[0]
		if not is_instance_valid(n) or n.has_meta("cai"): continue
		var a: float = x[1] + float(_sopa.ang)
		var r: float = x[2] * (1.0 - 0.25 * v)
		n.position = Vector3(cos(a) * r, _sopa.nivel - 0.08 - 0.07 * v + 0.012 * sin(Time.get_ticks_msec() * 0.002 + x[1]), sin(a) * r)
		n.rotation = Vector3(0.05 * sin(a), -a, 0.10 * v)
	(po.get_node("vapor") as Vapor).emitting = (mesa.fogareiro as Fogareiro).calor[0] > 0.6 if mesa.has("fogareiro") else false
func quentao() -> void:
	j.vai("quentao", 0.9)
	var po: Node3D = mesa.panelinha
	await _acende(0)
	j.hud.mostra("ESPECIARIAS")
	await leva_ate([mesa.laranja_rodela, mesa.canela], po.position, 1.9, func(n: Node3D) -> void: await _mergulha(n, po))
	mesa.erase("laranja_rodela"); mesa.erase("canela")
	j.hud.mostra("MEXE")
	await _mexe(po)
	j.hud.mostra("CONCHA")
	await _serve(po)
	(mesa.fogareiro as Fogareiro).liga(0, false)
	_some_com(mesa.concha, "concha", Vector3.ZERO)
	_some_com(po, "panelinha")
	await fecha_garrafa()
func _mergulha(n: Node3D, po: Node3D) -> void:
	j.fis.tira(n); j.brinq.erase(n)
	n.set_meta("cai", true)
	n.reparent(po)
	var a := PI * 0.25 + PI * (_sopa.boia as Array).size()
	var r := 0.40
	(_sopa.boia as Array).append([n, a - float(_sopa.ang), r])
	var em := Vector3(cos(a) * r, float(_sopa.nivel) - 0.08, sin(a) * r)
	var t := j.create_tween()
	t.tween_property(n, "position", em + Vector3(0, 0.9, 0), 0.12)
	t.tween_property(n, "position", em + Vector3(0, -0.18, 0), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(n, "position", em, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await espera(0.24)
	Som.toca("ploc", 0.9, 0.8); m.treme(0.2, 0.04)
	var g := Liquido.respingos(Color(UVA, 0.8), 14, 3.6, 0.035)
	j.add_child(g); g.global_position = po.global_transform * em; g.one_shot = true; g.emitting = true
	j.create_tween().tween_callback(g.queue_free).set_delay(1.0)
	await espera(0.28)
	n.remove_meta("cai")
func _pose_concha(c: Vector3, vira := 0.0) -> Transform3D: return Transform3D(Basis(Vector3.UP, -0.5) * Basis(Vector3.BACK, -vira), c) ## a mao segura pelo cabo; vira = quanto ela tomba para servir
func _mexe(po: Node3D) -> void: ## em circulos: a cor apura e o cheiro sobe
	var co: Node3D = mesa.concha
	var fundo := po.position + Vector3(0, 0.26, 0)
	var g := 0.0
	while g < 1.0:
		guia(co, po.position + Vector3(0.1, 1.1, 0.1), fundo + Vector3(0.5, 0.6, 0))
		j.guia["esfrega"] = true
		await pega([co, po], 0.10)
		Som.toca("pega", 0.5)
		var ant := m.plano(fundo.y + 0.6)
		var vel := 0.0
		while m.ainda(0.3) and g < 1.0:
			var dt: float = await quadro
			var q := m.plano(fundo.y + 0.6)
			var l := Vector2(q.x - fundo.x, q.z - fundo.z)
			var r := l.limit_length(0.46)
			co.transform = co.transform.interpolate_with(_pose_concha(fundo + Vector3(r.x, 0, r.y)), 1.0 - exp(-dt * 16.0))
			var em := l.length() < 2.2
			var d := minf(q.distance_to(ant), dt * 12.0) if em else 0.0
			vel = lerpf(vel, d / maxf(dt, 0.0001), 1.0 - exp(-dt * 9.0))
			var w := r.cross(Vector2(q.x - ant.x, q.z - ant.z)) / maxf(0.10, r.length_squared()) / maxf(dt, 0.0001) if em else 0.0
			ant = q
			_sopa.gira = lerpf(_sopa.gira, clampf(-w, -6.0, 6.0) * 0.8, 1.0 - exp(-dt * 3.0))
			g = minf(1.0, g + d * 0.042)
			_sopa.pronto = g
			Som.laco("mexe", clampf(vel * 0.12, 0.0, 0.85), -1.0, 0.92 + 0.014 * vel)
			var a := g * 40.0
			segue_(fundo + Vector3(cos(a) * 0.5, 0.6, sin(a) * 0.5))
		Som.laco("mexe", 0.0)
		if g < 1.0:
			var de := co.transform
			j.create_tween().tween_method(func(x: float) -> void: co.transform = de.interpolate_with(_concha_dentro(), x), 0.0, 1.0, 0.25)
			await espera(0.26)
	j.guia = {}
	Som.nota(3, 0.45)
	while m.segura: await quadro
const BOCA_GARRAFA := 2.42
const CONCHAS := 3 ## quantas enchem a garrafinha
func _serve(po: Node3D) -> void: ## enche na panela, atravessa e vira na boca da garrafa
	var co: Node3D = mesa.concha
	var ag: Agua = garrafa.get_node("agua")
	var cheia: MeshInstance3D = co.get_node("cheia")
	var fio := Liquido.fio(QUENTAO, 0.075, 0.25)
	fio.visible = false
	j.add_child(fio)
	var fs := fio.material_override as ShaderMaterial
	var boca := garrafa.position + Vector3(0, BOCA_GARRAFA, 0)
	var e := {"carga": 0.0, "foi": 0.0, "vira": 0.0, "cabeca": 0.0, "cauda": 1.0}
	while e.foi < 0.995:
		guia(co, meio_de(co), po.position + Vector3(0, 0.8, 0) if e.carga < 0.05 else boca)
		j.guia["esfrega"] = true
		await pega([co, po], 0.10)
		Som.toca("pega", 0.4)
		while m.ainda(2.4 if _mira_boca(po, boca) and (e.carga > 0.02 or _no_vao(co, po)) else 0.0) and e.foi < 0.995: # solta sobre a garrafa, ela enche, serve e so entao volta
			var dt: float = await quadro
			_leva_concha(co, po, boca, e, dt)
			cheia.visible = e.carga > 0.02
			cheia.position.y = lerpf(0.06, 0.24, e.carga); cheia.scale = Vector3.ONE * lerpf(0.18, 0.31, e.carga)
			_corre_fio(fio, fs, co, boca, e, ag, dt)
		if e.foi < 0.995: # largou: ela volta para a panela, com o que tiver
			fio.visible = false; e.cabeca = 0.0; e.cauda = 1.0; Som.laco("coco", 0.0)
			var de := co.transform
			var cima := Transform3D(_pose_concha(Vector3.ZERO).basis, po.position + Vector3(0.1, 1.9, 0.2))
			var t := j.create_tween()
			if co.position.y > po.position.y + 0.9 or Vector2(de.origin.x - po.position.x, de.origin.z - po.position.z).length() > 0.7: t.tween_method(func(x: float) -> void: co.transform = de.interpolate_with(cima, x), 0.0, 1.0, 0.25); de = cima
			t.tween_method(func(x: float) -> void: co.transform = de.interpolate_with(_concha_dentro(), x), 0.0, 1.0, 0.22)
			e.carga = 0.0; e.vira = 0.0; cheia.visible = false
			await espera(0.5)
	j.guia = {}
	Som.laco("coco", 0.0)
	fio.queue_free()
	Som.toca("gota", 0.6)
	while m.segura: await quadro
	var de2 := co.transform
	j.create_tween().tween_method(func(x: float) -> void: co.transform = de2.interpolate_with(_pose_concha(boca + Vector3(-0.6, 1.2, 0)), x), 0.0, 1.0, 0.2)
	await espera(0.22)
func _no_vao(co: Node3D, po: Node3D) -> bool: ## a concha ainda esta para dentro da panela?
	var c := co.position - po.position
	return Vector2(c.x, c.z).length() < 0.80 and c.y < 1.25
func _mira_boca(po: Node3D, boca: Vector3) -> bool: ## a mao aponta para a garrafa, e nao para a panela?
	var q := m.plano(1.6)
	var b := Vector2(q.x - boca.x, q.z - boca.z).length()
	return b < (1.6 if m.segura else 2.8) and b < Vector2(q.x - po.position.x, q.z - po.position.z).length() # quem soltou cheia no caminho queria servir
func _leva_concha(co: Node3D, po: Node3D, boca: Vector3, e: Dictionary, dt: float) -> void:
	var q := m.plano(1.6)
	var lp := Vector2(q.x - po.position.x, q.z - po.position.z)
	var lb := Vector2(q.x - boca.x, q.z - boca.z)
	var c := co.position - po.position
	var no_vao := _no_vao(co, po)
	var no_pote: bool = lp.length() < 1.25 and lp.length() < lb.length()
	if not m.segura and no_vao and e.carga < 0.95: no_pote = true; lp = Vector2.ZERO # a mao foi depressa demais: primeiro ela enche
	var na_boca: bool = not no_pote and e.carga > 0.0 and _mira_boca(po, boca)
	var alvo := Vector3(q.x, 2.75, q.z)
	var ang := 0.0
	if no_pote:
		var l := lp.limit_length(0.42)
		alvo = po.position + Vector3(l.x, clampf(float(_sopa.nivel) - 0.44, 0.08, 0.24) if Vector2(c.x, c.z).length() < 0.55 else 1.45, l.y) # quanto menos suco, mais fundo ela vai
	elif na_boca:
		var vb := co.basis * Vector3(0.36, 0.30, 0.0)
		alvo = Vector3(boca.x - vb.x, boca.y + 0.30 - minf(vb.y, 0.0), boca.z - vb.z)
		if Vector2(co.position.x - alvo.x, co.position.z - alvo.z).length() < 0.35: ang = 1.25
	if no_vao and not no_pote: alvo = Vector3(co.position.x, po.position.y + 1.75, co.position.z) # primeiro sai por cima
	elif not no_pote and co.position.y < boca.y + 0.25: alvo.x = lerpf(co.position.x, alvo.x, 0.35); alvo.z = lerpf(co.position.z, alvo.z, 0.35)
	e.vira = lerpf(e.vira, ang, 1.0 - exp(-dt * 6.0))
	var p := co.position.lerp(alvo, 1.0 - exp(-dt * 13.0))
	co.transform = Transform3D(co.basis.orthonormalized().slerp(_pose_concha(Vector3.ZERO, e.vira).basis, 1.0 - exp(-dt * 16.0)), p)
	if no_vao and c.y + 0.30 < float(_sopa.nivel) and e.carga < 1.0: # a borda afundou: enche
		if e.carga == 0.0: Som.toca("concha", 0.8)
		e.carga = minf(1.0, e.carga + dt * 3.2)
	segue_(po.position + Vector3(0, 0.9, 0) if e.carga < 0.02 or (no_pote and e.carga < 0.98) else boca + Vector3(0, -0.8, 0))
func _corre_fio(fio: MeshInstance3D, fs: ShaderMaterial, co: Node3D, boca: Vector3, e: Dictionary, ag: Agua, dt: float) -> void:
	var labio := co.global_transform * Vector3(0.34, 0.27, 0.0)
	var sai: bool = e.vira > 0.75 and e.carga > 0.0
	if sai:
		if e.cauda > 0.0: e.cabeca = 0.0; e.cauda = 0.0
		e.cabeca = minf(1.0, e.cabeca + dt * 5.0)
		var g := minf(e.carga, dt / 1.05)
		e.carga -= g
		e.foi = minf(1.0, e.foi + g / CONCHAS * 1.01)
		_sopa.nivel = lerpf(0.84, 0.42, e.foi)
	elif e.cabeca > 0.0 and e.cauda < 1.0: e.cabeca = minf(1.0, e.cabeca + dt * 5.0); e.cauda = minf(1.0, e.cauda + dt * 5.5)
	var corre: bool = e.cabeca >= 1.0 and e.cauda < 1.0
	fio.visible = e.cabeca > 0.0 and e.cauda < 1.0
	ag.nivel = 1.55 * float(e.foi); ag.agita = maxf(ag.agita, 0.7 if corre else 0.0)
	_tinge_vidro(clampf(ag.nivel, 0.0, 1.0))
	Som.laco("coco", 0.9 if corre else 0.0, e.foi)
	if fio.visible:
		var fim_ := Vector3(boca.x, garrafa.position.y + maxf(0.12, ag.nivel), boca.z)
		Liquido.leva_curva(fio, labio, labio + Vector3((boca.x - labio.x) * 0.6, 0.02, (boca.z - labio.z) * 0.6), Vector3(boca.x, lerpf(labio.y, fim_.y, 0.4), boca.z), fim_)
		fs.set_shader_parameter("cabeca", e.cabeca); fs.set_shader_parameter("cauda", e.cauda)
# ---------------------------------------------------------------- 3. encaixar
func forma(tipo: String, ini := 0, fim_ := 0) -> Vector3i: return Grade.forma_bolo(fim_ - ini) if tipo == "bolo_de_fuba" else super(tipo, ini, fim_)
func pedaco(_tipo: String, ini: int, fim_: int) -> Node3D:
	var n := Bolo.new(ini, fim_)
	n.set_meta("lembra", "L_BOLO")
	return n
func farelo_de(tipo: String) -> Color: return Color(0.93, 0.74, 0.34) if tipo == "bolo_de_fuba" else Color(0, 0, 0, 0)
func migalhas(p: Vector3, n := 7, cor := Color(0.93, 0.80, 0.55)) -> void: ## so o bolo solta farelo
	if cor.a > 0.0: super(p, n, cor)
func a_mao() -> Dictionary: ## a mao de papel; vazio depois que ela foi e voltou
	for d in pecas:
		if d.tipo == "mao_de_papel": return d
	return {}
var _deitada := false ## a faca corta da esquerda para a direita? O botao de girar troca
func giro_da_faca() -> float: return 0.0 if _deitada else PI / 2
func angulo_da_faca(v: Vector3) -> float: return wrapf(super(v), -PI / 4, PI * 0.75) ## pedaco virado ao contrario: o cabo continua deste lado
static func _linhas(b: Bolo, deitada: bool) -> Array: ## as marcas deste pedaco que correm para este lado, como ele esta agora no balcao
	return (b.cortes(false) + b.cortes(true)).filter(func(k: int) -> bool: var v := b.direcao(k); return (absf(v.z) > absf(v.x)) == deitada)
func mira_corte(p: Vector3) -> Array: ## o pedaco debaixo da mao, na linha mais perto dela
	if m.gira != 0: _deitada = not _deitada; Som.toca("pega", 0.9, 1.2)
	var r: Array = []
	var md := 0.9
	for d in pecas:
		if d.tipo != "bolo_de_fuba" or d.posta or not d.no.visible: continue
		var b: Bolo = d.no
		var l := b.to_local(Vector3(p.x, b.global_position.y, p.z))
		var t := b.tamanho() * 0.5
		var fora := Vector2(maxf(0.0, absf(l.x) - t.x), maxf(0.0, absf(l.z) - t.y)).length()
		if fora >= md: continue
		var ks := _linhas(b, _deitada)
		if ks.is_empty(): ks = _linhas(b, not _deitada)
		if ks.is_empty(): continue
		var longe := func(k: int) -> float: return absf((b.marca(k) - p).dot(b.direcao(k)))
		var k: int = ks[0]
		for x: int in ks:
			if longe.call(x) < longe.call(k): k = x
		md = fora; r = [d, k]
	return r
func talho(b: Node3D, q: Vector3) -> void: ## bolo macio: a faca serra, sem apertar
	var v := (faca.global_basis.x * Vector3(1, 0, 1)).normalized()
	Som.toca("corta_bolo", 1.0)
	var w := j.create_tween().set_trans(Tween.TRANS_SINE)
	w.tween_property(faca, "global_position", q + v * 0.45 + Vector3(0, 0.02, 0), 0.08)
	w.tween_property(faca, "global_position", q - v * 0.45 + Vector3(0, -0.30, 0), 0.13)
	w.tween_property(faca, "global_position", Vector3(q.x, b.global_position.y + 0.03, q.z) + v * 0.25, 0.13)
	await espera(0.34)
func metades(d: Dictionary, k: int) -> Array: ## um retangulo vira dois: [de, ate, para que lado sai, comprimento]
	if d.tipo != "bolo_de_fuba": return super(d, k)
	var a := Grade.canto(d.ini)
	var b := Grade.canto(d.fim)
	if Bolo.deitado(k): return [[d.ini, 10 * b.x + k, -1.0, k - a.y], [10 * a.x + k, d.fim, 1.0, b.y - k]]
	var x := k / 10
	return [[d.ini, 10 * x + b.y, -1.0, x - a.x], [10 * x + a.y, d.fim, 1.0, b.x - x]]
func meio_corte(_d: Dictionary) -> int: return 20
func parte(d: Dictionary, k: int, guarda := true) -> Array:
	if guarda: migalhas((d.no as Bolo).marca(k) - Vector3(0, 0.6, 0), 9, farelo_de("bolo_de_fuba"))
	return super(d, k, guarda)
func poe_na(d: Dictionary, o: Dictionary, ja := false) -> void:
	await super(d, o, ja)
	if ja: return
	if d.tipo == "mao_de_papel": Som.toca_em("chocalho", j.lado(d.no.global_position), 0.5)
	elif completa(): _mao_chama()
var _chamou := false
func _mao_chama() -> void: ## toda a comida coube e ela ficou de fora: o papel se mexe, e e so isso
	var d := a_mao()
	if d.is_empty() or d.posta: return
	var ma: MaoDePapel = d.no
	await espera(0.45)
	if not is_instance_valid(ma) or a_mao().posta or m.segura: return
	Som.toca_em("papel", j.lado(ma.global_position), 0.6); Som.toca_em("chocalho", j.lado(ma.global_position), 0.35)
	var t := j.create_tween()
	t.tween_method(func(x: float) -> void: if is_instance_valid(ma): ma.estica(2, 1.0 - 0.20 * absf(sin(x * PI * 2.0)) * (1.0 - 0.5 * x)), 0.0, 1.0, 0.7)
	if not _chamou: _chamou = true; j.hud.lembra("MAO_ESPERA")
func toque(d: Dictionary) -> bool: ## um toque abre e fecha a lanterninha da fisalis; na mao de papel, chocalha
	if not d.tipo in ["fisalis", "mao_de_papel"]: return false
	var p0 := m.pos
	while m.segura:
		if m.pos.distance_to(p0) > 9.0 or m.gira != 0:
			if m.gira != 0: d.rot = (d.rot + m.gira + 4) % 4; Som.toca("pega", 0.9, 1.2)
			return false
		await quadro
	var n: Node3D = d.no
	if d.tipo == "mao_de_papel": Som.toca("chocalho", 0.9)
	else:
		var abre: bool = not n.get_meta("aberta", false)
		n.set_meta("aberta", abre)
		var x := n as MeshInstance3D
		x.mesh = Pecas.malha("fisalis_aberta" if abre else "fisalis"); x.material_override = Pecas.material("fisalis_aberta" if abre else "fisalis")
		Som.toca("fisalis", 0.9, 1.12 if abre else 0.95)
	j.quica(n, 0.08)
	j.lembra(n); n.set_meta("lembrada", true)
	await espera(0.12)
	return true
var _busca := 0
func _dica_encaixe(fal: Array, _falhou: bool) -> void: ## a dica guarda o lugar da mao de papel, mas nunca fala nela: quem segue as dicas termina com um vao do tamanho certo
	_busca += 1
	j.hud.mostra("ENCAIXA")
	var mao_: Array = fal.filter(func(d: Dictionary) -> bool: return opcional(d.tipo)).map(medidas)
	fal = fal.filter(func(d: Dictionary) -> bool: return not opcional(d.tipo))
	for d: Dictionary in fal:
		if d.tipo != "bolo_de_fuba" or d.fim - d.ini != Bolo.INTEIRO or faca == null: continue
		j.hud.mostra("CORTA_BOLO") # inteiro, ele nao cabe em lancheira nenhuma
		guia(faca, meio_de(faca), (d.no as Bolo).marca(2 if _deitada else 20))
		return
	var ps: Array = fal.map(medidas)
	for junto: Array in ([mao_, []] if not mao_.is_empty() else [[]]):
		var r := grade.resolve(ps + junto, 6000)
		if not r.is_empty(): _guia_peca(fal[0], r[fal[0].id]); return
	_procura(fal, ps, mao_, _busca)
## nao da para terminar daqui: um corte a mais resolve? Um palpite por quadro, para a mao nao sentir
func _procura(fal: Array, ps: Array, mao_: Array, vez: int) -> void:
	var bolos: Array = fal.filter(func(d: Dictionary) -> bool: return d.tipo == "bolo_de_fuba" and d.w * d.h > 1)
	bolos.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.w * a.h > b.w * b.h)
	for junto: Array in (([mao_, []] if not mao_.is_empty() else [[]]) if faca else []):
		for d: Dictionary in bolos:
			var b: Bolo = d.no
			var resto: Array = ps.filter(func(x: Dictionary) -> bool: return x.id != d.id)
			var ks: Array = _linhas(b, _deitada) + _linhas(b, not _deitada)
			for k: int in ks:
				await quadro
				if vez != _busca or m.segura or not is_instance_valid(b) or faca == null: return
				var duas: Array = metades(d, k).map(func(x: Array) -> Dictionary: var f := forma(d.tipo, x[0], x[1]); return {"id": -1 - int(x[0]), "w": f.x, "h": f.y, "alt": f.z, "fragil": false, "classe": Grade.SECO, "tipo": d.tipo})
				if grade.resolve(resto + duas + junto, 2500).is_empty(): continue
				j.hud.mostra("CORTA_MAIS")
				guia(faca, meio_de(faca), b.marca(k))
				if not k in _linhas(b, _deitada): j.guia["gira"] = 1
				return
	await quadro
	if vez != _busca or m.segura: return
	var obrigadas: Array = pecas.filter(func(d: Dictionary) -> bool: return not opcional(d.tipo)).map(medidas)
	if not historico.is_empty() and Grade.new(j.fase).resolve(obrigadas).is_empty(): # nem comecando de novo caberia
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
# ---------------------------------------------------------------- 4 a 8
func miolo() -> Dictionary: return {"no": "barbante", "dica": "BARBANTE", "y": 0.13, "som": "toque_mole", "tom": 1.0, "saem": [], "fora": Vector3(-10.5, 0, 3.6), "arco": 2.6}
func completar() -> void:
	_deixa_mao()
	await super()
func _deixa_mao(ja := false) -> void: ## ela ficou de fora: espera do outro lado da lancheira, onde da para ve-la ate a hora de sair
	var d := a_mao()
	if d.is_empty() or d.posta: return
	var n: Node3D = d.no
	j.fis.tira(n)
	if ja: n.position = MAO_FORA; n.rotation = Vector3(0, -0.25, 0)
	else:
		arco(n, MAO_FORA, 1.0, Vector3(0, -0.25, 0), 3.4)
		await espera(1.0)
		Som.toca_em("mao_de_papel", j.lado(MAO_FORA), 0.6)
	d.rot = 0; d.espera = MAO_FORA
	j.fis.poe(n, "mole", 0.4)
func cartela_de() -> Array: return ["ad_bandeirinha", "ad_fogueira", "ad_sanfona", "ad_sol", "ad_flor", "ad_estrela", "ad_coracao", "ad_abelha", "ad_gato", "ad_bicicleta", "bottom_a", "bottom_b", "bottom_c"]
func carimbos() -> Array: return ["ad_coracao", "ad_bandeirinha", "ad_fogueira", "ad_estrela"]
func fechar() -> void:
	await super()
	var d := a_mao()
	if not d.is_empty() and d.posta: Som.toca("chocalho", 0.45, 0.9); j.balanca(0.010) # la dentro, o segredo dela
	await espera(0.3)
# ---------------------------------------------------------------- 9. o dia passa
func tema_do_dia() -> String: return "tema_festa" ## o tema de sempre, que a sanfona toma para ela depois do sino
func ambiente(q: int) -> void:
	if q == 0: Som.laco("amb_passaros", 0.7); Som.laco("vento", 0.18)
	elif q == 1: Som.laco("amb_passaros", 0.3); Som.laco("vento", 0.0); Som.laco("fogueira", 0.45)
	else: Som.laco("sanfona", 0.30); Som.laco("fogueira", 0.0); Som.laco("noite", 0.18) # a festa da rua ainda vai longe
func ela_foi() -> void:
	super()
	var d := a_mao()
	if not d.is_empty() and not d.posta: (d.no as Node3D).visible = false; Som.toca("papel", 0.5) # foi na mao dela
	for n: Node3D in [j.casa.capa, j.casa.galocha]: n.visible = false # a camisa e o lenco foram com ela
func ela_volta() -> void:
	super()
	if not is_instance_valid(varal): _varal_na_mochila()
	for n: Node3D in [j.casa.capa, j.casa.galocha]: n.visible = true
func volta_bilhete() -> void: # nao veio grudado na mochila: virou bandeirinha
	bilhete.queue_free(); bilhete = null
func _varal_na_mochila() -> void: ## o cordao que ela trouxe da festa, dobrado e preso no bolso da frente
	varal = Varal.new(Salvo.le_imagem(nome_bilhete()))
	varal.name = "varal"
	j.mochila.add_child(varal)
	varal.position = Vector3(0.62, 4.06, 3.12)
	varal.enrola(Transform3D(Basis(Vector3.UP, 0.03), Vector3.ZERO))
	varal.set_meta("som", "papel"); varal.set_meta("lembra", "L_VARAL"); varal.set_meta("parado", true)
	j.brinq.push_front(varal)
# ---------------------------------------------------------------- 10. a volta
var mao_volta: MaoDePapel
var _foi_dentro := false
func do_pote() -> Dictionary: return {}
func suja_lancheira(calma: bool) -> void: # hoje a sujeira e uva e acucar melado
	for n: MeshInstance3D in [j.base, j.tampa_m]:
		var s := n.material_override as ShaderMaterial
		for k: Array in [["mancha_a", Vector3(0.52, 0.13, 0.36)], ["mancha_b", Vector3(0.96, 0.90, 0.76)], ["crosta_a", Vector3(0.93, 0.84, 0.62)], ["crosta_b", Vector3(0.36, 0.05, 0.20)], ["crosta_c", Vector3(0.20, 0.02, 0.10)]]: s.set_shader_parameter(k[0], k[1])
	await super(calma)
func restos(calma: bool) -> Array: ## tudo o que era comida ela comeu, ou deu para alguem
	var dentro := j.cx.global_transform.affine_inverse()
	var de := {}
	for d in pecas:
		if d.posta:
			if not de.has(d.tipo): de[d.tipo] = []
			var p: Vector3 = dentro * mundo(d)
			de[d.tipo].append({"p": Vector3(p.x, 0.22, p.z), "rot": d.rot, "r": Rect2(p.x - d.pw * CEL / 2, p.z - d.ph * CEL / 2, d.pw * CEL, d.ph * CEL)})
		(d.no as Node3D).queue_free()
	pecas.clear()
	_foi_dentro = de.has("mao_de_papel")
	var s: Array = []
	var ocupado: Array[Rect2] = []
	if _foi_dentro: # no mesmo lugar, fechada outra vez, agora com um no de barbante
		var o: Dictionary = de.mao_de_papel[0]
		mao_volta = MaoDePapel.new(true, 0.22)
		j.cx.add_child(mao_volta)
		mao_volta.name = "mao_volta"; mao_volta.position = o.p; mao_volta.rotation.y = -o.rot * PI / 2; mao_volta.set_meta("sem_corpo", true)
		if calma: await quadro
		mao_volta.amarra()
		if calma: await quadro
		mao_volta.escreve(false)
		ocupado.append(o.r)
		if calma: await quadro
	var pa: Dictionary = de.pamonha[0]
	var pn := poe("palha_da_pamonha", pa.p, -pa.rot * PI / 2 + 0.15, j.cx); s.append(pn); pn.set_meta("lembra", "L_SOBRA_PAMONHA"); ocupado.append(pa.r)
	var pi: Dictionary = de.pipoca[0]
	var sn := poe("saco_amassado", pi.p, 0.6, j.cx); s.append(sn); sn.set_meta("lembra", "L_SOBRA_PIPOCA"); ocupado.append(pi.r)
	for i: int in [0, 3]: # duas lanterninhas vazias; as outras ela soprou longe
		var f: Dictionary = de.fisalis[i]
		var fn := poe("casquinha_da_fisalis", f.p, i * 1.9, j.cx); s.append(fn); fn.set_meta("lembra", "L_SOBRA_FISALIS"); ocupado.append(f.r)
	if calma: await quadro
	for i in 9: # os que nunca estouram
		var g := Pecas.criar("pirua")
		var r: Rect2 = pi.r
		j.cx.add_child(g); g.set_meta("migalha", true)
		g.position = Vector3(randf_range(r.position.x + 0.1, r.end.x - 0.1), 0.23, randf_range(r.position.y + 0.1, r.end.y - 0.1)); g.rotation.y = randf() * TAU
	for o: Dictionary in de.bolo_de_fuba: # farelo e um pouco de acucar onde estava cada pedaco
		var r: Rect2 = o.r
		for i in clampi(int(r.get_area() * 4.0), 4, 14):
			var t := randf_range(0.09, 0.17) if i < 2 else randf_range(0.04, 0.08)
			var f := Pecas.migalha(t, farelo_de("bolo_de_fuba") if i % 4 else Color(0.96, 0.94, 0.90))
			j.cx.add_child(f); f.position = Vector3(randf_range(r.position.x, r.end.x), 0.22 + t * 0.30, randf_range(r.position.y, r.end.y)); f.rotation = Vector3(randf_range(-0.3, 0.3), randf() * TAU, 0.0)
	return s
func dedo(mt: Mascara, calma: bool) -> void: ## um cordao de bandeirinhas, com o dedo sujo de uva
	var l: Array = []
	var fio := func(x: float) -> float: return -0.95 + 0.50 * (1.0 - pow(x / 2.35, 2.0))
	for i in 60: l.append([Vector2(lerpf(-2.35, 2.35, i / 59.0), fio.call(lerpf(-2.35, 2.35, i / 59.0))), 0.07])
	for k in 4:
		var x := -1.65 + 1.10 * k
		var c := PackedVector2Array([Vector2(-0.36, 0.05), Vector2(-0.33, 1.05), Vector2(0.0, 0.72), Vector2(0.35, 1.06), Vector2(0.36, 0.05)])
		for i in c.size() - 1:
			for q in 12: l.append([Vector2(x, fio.call(x)) + c[i].lerp(c[i + 1], q / 12.0).rotated(0.10 * (k - 1.5)), 0.085])
		if k % 2 == 0: l.append([Vector2(x, fio.call(x) + 0.42), 0.17])
		else:
			for i in 9: l.append([Vector2(x - 0.24 + 0.06 * i, fio.call(x) + 0.42), 0.07])
	for i in l.size():
		if calma and i % 30 == 0: await quadro
		mt.pincel(Vector3((l[i][0] as Vector2).x, 0, 3.05 + (l[i][0] as Vector2).y), l[i][1], Vector4(1.0, -1, -1, -1), 1.0)
func achou() -> void: ## a mao de papel volta: amarrada, se teve lugar; amassada, se passou o dia na mao dela
	j.vai("abrir", 1.1)
	if not _foi_dentro: # ela pousa o que trazia na mao
		mao_volta = MaoDePapel.new(true, 1.0)
		mao_volta.name = "mao_volta"; mao_volta.position = MAO_FORA + Vector3(9.0, 3.0, 1.0); mao_volta.set_meta("sem_corpo", true)
		j.add_child(mao_volta)
		await quadro
		mao_volta.escreve(true)
		await espera(0.5)
		Som.toca("passos", 0.5)
		arco(mao_volta, Vector3(5.4, 0, 1.2), 0.8, Vector3(0, -0.3, 0), 1.0)
		await espera(0.82)
		Som.toca("mao_de_papel", 0.8)
	else: await espera(1.1)
	j.hud.mostra("OLHA_MAO")
	var ma := mao_volta
	guia(ma, meio_de(ma))
	await clica([ma], 0.25)
	j.hud.mostra("")
	Som.toca("mao_de_papel", 0.9)
	ma.reparent(j)
	var dist := 3.5 / (0.66 * 2.0 * tan(deg_to_rad(j.cam.fov) / 2.0))
	var casa := j.cam.global_transform * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(-0.15, -0.30, -dist))
	await j.cartoes.voa(ma, casa, 0.75)
	if ma.laco: # o no de barbante se desfaz com um puxao
		j.hud.mostra("DESAMARRA")
		guia(ma, ma.to_global(Vector3(0.12, 0.4, 0)))
		await clica([ma], 0.2)
		Som.toca("desamarra", 0.9)
		var la := ma.laco
		j.create_tween().tween_property(la, "position", Vector3(0.4, 0.3, 3.4), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		j.create_tween().tween_property(la, "rotation", Vector3(0, 0.9, 0.3), 0.45)
		j.create_tween().tween_callback(la.queue_free).set_delay(0.5)
		await espera(0.4)
	j.hud.mostra("ABRE_DEDOS")
	for i: int in [2, 3, 1, 0, 4]: await _abre_dedo(ma, i)
	j.hud.mostra("")
	Som.nota(4 if _foi_dentro else 2, 0.5)
	j.hud.fala("MAO_VOLTA" if _foi_dentro else "MAO_AMASSADA")
	var t := 0.0
	while t < 9.0:
		t += await quadro
		j.guia = {"no": ma, "de": ma.global_position}
		if t > 0.8 and m.apertou and not j.hud.ocupado(): break
	m.larga()
	j.guia = {}
	j.hud.fala("")
	if int(Salvo.dados.get("mao", 0)) != 1: Salvo.dados["mao"] = 1 if _foi_dentro else 2
	Som.toca("papel", 0.7)
	await j.cartoes.prende_mao(ma)
func _abre_dedo(ma: MaoDePapel, i: int) -> void: ## cada dedo se desdobra com a mao; solto antes da metade, ele volta
	var d: Array = MaoDePapel.DEDOS[i]
	var rumo := Vector3(sin(d[1]), 0, -cos(d[1]))
	var raiz := Vector3(d[0].x, 0.05, d[0].y)
	while ma.dobra[i] > 0.0:
		guia(ma, ma.ponta(i), ma.to_global(raiz + rumo * float(d[3]) * 0.85))
		await pega([ma], 0.25)
		Som.toca("unha", 0.4)
		var s0 := (ma.to_local(_no_papel(ma)) - raiz).dot(rumo)
		var k0 := ma.dobra[i]
		var tq := 0.0
		var quer := k0
		while m.segura:
			var dt: float = await quadro
			var s := (ma.to_local(_no_papel(ma)) - raiz).dot(rumo)
			quer = clampf(k0 - (s - s0) / (1.15 * float(d[3])), 0.0, 1.0)
			var k := lerpf(ma.dobra[i], quer, 1.0 - exp(-dt * 12.0))
			tq += absf(k - ma.dobra[i])
			if absf(k - ma.dobra[i]) > 0.002: ma.estica(i, k)
			if tq > 0.35: tq = 0.0; Som.toca("papel", 0.25, 1.15)
			if ma.dobra[i] < 0.10: break
		var ate := 0.0 if quer < 0.62 else 1.0 # vale ate onde a mao puxou
		var de := ma.dobra[i]
		var leva_ := 0.12 + 0.14 * absf(ate - de)
		j.create_tween().tween_method(func(x: float) -> void: ma.estica(i, x), de, ate, leva_)
		await espera(leva_ + 0.02)
		ma.estica(i, ate)
		if ate == 0.0: Som.toca("dobra", 0.6, 1.1)
func _no_papel(ma: Node3D) -> Vector3: ## para onde a mao aponta, no plano da folha
	var o := j.cam.project_ray_origin(m.pos)
	var d := j.cam.project_ray_normal(m.pos)
	var n := ma.global_basis.y.normalized()
	return o + d * ((ma.global_position - o).dot(n) / d.dot(n))
# ---------------------------------------------------------------- 12. a noite
const MONTE := Vector3(-4.2, 0.05, -4.4) ## o cordao ainda dobrado, no balcao, embaixo da janela
func guardar() -> void:
	_poe_noite() # com a camera na pia
	await super()
func _poe_noite() -> void:
	if not is_instance_valid(varal): return
	varal.reparent(j, false)
	varal.transform = Transform3D.IDENTITY
	varal.enrola(Transform3D(Basis(Vector3.RIGHT, -PI / 2), MONTE))
	varal.assenta()
	varal.set_meta("lembra", "L_VARAL")
func antes_da_luz() -> void: ## ela pendura o que a filha trouxe: de onde quiser ate onde quiser
	if not is_instance_valid(varal): return
	varal.acorda()
	j.hud.mostra("VARAL")
	var x0 := await _prende_ponta(0, Vector2(-9.0, 6.5), -8.6)
	j.hud.mostra("VARAL_ESTICA")
	var x1 := await _prende_ponta(1, Vector2(x0 + 3.0, minf(11.0, x0 + Varal.COMP - 0.5)), minf(10.6, x0 + 9.4)) # com a dica, o que esta escrito fica inteiro do lado de ca da luminaria
	j.hud.mostra("")
	Salvo.dados.varal = [snappedf(x0, 0.01), snappedf(x1, 0.01)]; Salvo.grava()
	await espera(0.8)
	for i in Varal.QUANTAS: # uma por uma, da ponta ate onde o barbante foi cortado
		Som.nota([0, 1, 2, 3, 4, 5, 7, 8, 9][i], 0.5); varal.sopra(i)
		await espera(0.13)
	j.hud.fala("VARAL_LIDO")
	var t := 0.0
	while t < 6.0:
		t += await quadro
		j.guia = {"no": varal, "de": varal.ponta(1) + Vector3(-0.8, -0.8, 0)}
		if t > 0.8 and m.apertou and not j.hud.ocupado(): break
	m.larga()
	j.guia = {}
	j.hud.fala("")
	await espera(0.4)
func _prende_ponta(k: int, faixa: Vector2, dica: float) -> float: ## leva uma ponta ate o varao; solta no ar, ela cai. Devolve onde ficou
	while true:
		guia(varal, varal.ponta(k), Vector3(dica, Varal.VARAO.x, Varal.VARAO.y))
		j.guia["ponta"] = k
		await pega([varal], 0.35)
		Som.toca("papel", 0.7)
		var perto_ := false
		var p := varal.ponta(k)
		var q := p
		while m.segura:
			var dt: float = await quadro
			q = m.plano_z(Varal.FRENTE)
			q.y = maxf(q.y, 0.1)
			perto_ = absf(q.y - Varal.VARAO.x) < 1.3
			if perto_: q = Vector3(clampf(q.x, faixa.x, faixa.y), Varal.VARAO.x, Varal.VARAO.y)
			if k == 1: # ele so vai ate onde o barbante deixa
				var o := varal.ponta(0)
				q = o + (q - o).limit_length(Varal.COMP - 0.25)
			p = p.lerp(q, 1.0 - exp(-dt * 14.0))
			varal.preso[k] = p
			j.guia = {}
		if perto_: # a ponta ainda vinha atras da mao: ela termina de chegar
			var de := p
			var s := 0.02 + 0.03 * de.distance_to(q)
			j.create_tween().tween_method(func(x: float) -> void: varal.preso[k] = de.lerp(q, x), 0.0, 1.0, s).set_trans(Tween.TRANS_SINE)
			await espera(s + 0.02)
			break
		varal.preso[k] = null
		Som.toca("papel", 0.4, 0.9)
		await espera(0.5)
	var x := clampf(varal.ponta(k).x, faixa.x, faixa.y)
	varal.preso[k] = Vector3(x, Varal.VARAO.x, Varal.VARAO.y)
	varal.laco(x)
	Som.toca("amarra", 0.9); m.treme(0.3, 0.04)
	j.hud.faiscas(varal.preso[k], 2)
	await espera(0.25)
	return x
# ---------------------------------------------------------------- retomar de uma etapa salva
func refaz() -> void:
	Bolo.limpa(true)
	prontas()
	var sa := SacoDePipoca.new(true)
	j.add_child(sa); sa.position = SACO
	_saco_pronto(sa)
	garrafa = _cor_da_uva(faz_garrafa(GARRAFA, true))
	var b := Bolo.new()
	j.add_child(b); b.position = BOLO
	_bolo_pronto(b)
	faca = mesa.get("faca")
func arruma(n: int) -> void:
	await super(n)
	if n >= 4 and n < 9: _deixa_mao(true)
	if n >= 10 and is_instance_valid(mao_volta): mao_volta.queue_free() # ja foi vista, e mora na geladeira
func sem_corpo() -> Array: return []
func aquece() -> Array[Callable]: return [func() -> Node3D: return Bolo.new(0, 23), func() -> Node3D: return Bolo.new(0, Bolo.INTEIRO, true), func() -> Node3D: return Molde.new(), func() -> Node3D: return MaoDePapel.new(true, 0.2),
	func() -> Node3D: var ma := MaoDePapel.new(); ma.gruda(); ma.amarra(); return ma, func() -> Node3D: return Varal.new(), func() -> Node3D: return Fogareiro.new(), func() -> Node3D: var pa := PanelaDePipoca.new(true); pa.todos(); return pa,
	func() -> Node3D: return TampaDePanela.new(), func() -> Node3D: return SacoDePipoca.new(true), func() -> Node3D: return _graos(), func() -> Node3D: return _po_de_acucar(), func() -> Node3D: return Vapor.new(Vector2(1, 1), 4),
	func() -> Node3D: return Liquido.superficie(UVA, 0.6), func() -> Node3D: return Liquido.fio(QUENTAO, 0.075, 0.25), Carga._com.bind("encaixe", "pamonha"), func() -> Node3D: return Papelaria.cartao(j.cartoes.resposta())]
