class_name Casa extends Node3D
## A cozinha: balcao, parede, janela, geladeira, prateleiras e as coisas da familia.
const LUM := Vector3(3.6, 14.6, -1.4) ## teto da luminaria
const CABIDE := [Vector3(17.35, 11.78, -7.45), Vector3(19.0, 11.78, -7.45), Vector3(20.65, 11.78, -7.45)] ## os tres ganchos ao lado da porta
const PORTA := 14.3 ## batente com a altura dela riscada
var j: Jogo
var lampada := OmniLight3D.new()
var janela_luz := DirectionalLight3D.new() ## luz do ceu entrando pela janela: recorta as coisas por tras
var cordao := Node3D.new()
var capa: MeshInstance3D
var galocha: MeshInstance3D
var caneca: MeshInstance3D
var ventilador: Ventilador ## so no dia de calor
var mensageiro: Node3D ## o mensageiro dos ventos, no varao, depois do dia de vento
var _ph: MeshInstance3D
var _pm: MeshInstance3D
var _bulbo: StandardMaterial3D
var _cort: Array[ShaderMaterial] = []
func _init(jogo: Jogo) -> void: j = jogo
func _ready() -> void:
	_balcao(); _paredes(); _janela(); _geladeira(); _prateleiras(); _entrada(); _bancada(); _lampada()
static func plano(nome: String, tam: Vector2, extra := {}) -> ShaderMaterial:
	var s := Liquido.mat("plano", {"cor": load("res://arte/%s.webp" % nome), "relevo": load("res://arte/%s_normal.webp" % nome), "orm": load("res://arte/%s_orm.webp" % nome), "tam": tam})
	for k: String in extra: s.set_shader_parameter(k, extra[k])
	return s
func _bloco(a: Vector3, b: Vector3, m: Material) -> MeshInstance3D:
	var x := MeshInstance3D.new()
	var c := BoxMesh.new()
	c.size = b - a
	x.mesh = c; x.material_override = m; x.position = (a + b) * 0.5
	add_child(x)
	return x
func _poe(nome: String, p: Vector3, giro := 0.0, esc := 1.0) -> MeshInstance3D:
	var m := Pecas.criar(nome)
	m.position = p; m.rotation.y = giro; m.scale = Vector3.ONE * esc
	add_child(m)
	return m
## objeto pesado no balcao: nada passa por dentro dele
func _solido(m: Node3D, caixa: AABB, som := "metal", redondo := true) -> void:
	m.set_meta("aabb", caixa)
	var b: Shape3D
	if redondo: b = CylinderShape3D.new(); b.radius = caixa.size.x * 0.5; b.height = caixa.size.y
	else: b = BoxShape3D.new(); b.size = caixa.size
	j.fis.poe(m, som, 8.0, false, [[b, Transform3D(Basis.IDENTITY, caixa.get_center())]])
func _brinca(m: Node3D, som: String, lembra := "", parado := false) -> void:
	j.brinq.append(m)
	m.set_meta("som", som)
	if lembra != "": m.set_meta("lembra", lembra)
	if parado: m.set_meta("parado", true)
func _balcao() -> void:
	var mad := plano("madeira", Vector2(36.0, 14.5), {"brilho": 0.12, "varia": 0.16, "fundo": 1.0, "tinta": Color(0.84, 0.70, 0.58)})
	for r: Array in [[-29.9, 34.0, -8.0, 10.0], [-58.0, -42.1, -8.0, 10.0], [-42.1, -29.9, -8.0, -4.4], [-42.1, -29.9, 4.4, 10.0]]:
		_bloco(Vector3(r[0], -0.8, r[2]), Vector3(r[1], 0.0, r[3]), mad)
	_poe("cuba", Vector3(-36.0, 0, 0))
	var e := _poe("escorredor", Jogo.ESC)
	e.name = "escorredor"
func _paredes() -> void:
	var o := Jogo.JANELA
	var w := 8.2
	var h := 5.0
	var az := plano("azulejo", Vector2(7.0, 7.0), {"varia": 0.06})
	var pa := plano("parede", Vector2(10.0, 10.0), {"varia": 0.05, "tinta": Color(0.97, 0.93, 0.86)})
	const T := 4.62 ## o azulejo vai ate aqui
	var ax := o.x - w
	var bx := o.x + w
	_bloco(Vector3(-58, 0, -8.4), Vector3(ax, T, -8.0), az); _bloco(Vector3(bx, 0, -8.4), Vector3(34, T, -8.0), az)
	_bloco(Vector3(ax, 0, -8.4), Vector3(bx, o.y - h, -8.0), az)
	_bloco(Vector3(-58, T, -8.4), Vector3(ax, 24, -8.08), pa); _bloco(Vector3(bx, T, -8.4), Vector3(34, 24, -8.08), pa)
	_bloco(Vector3(ax, o.y + h, -8.4), Vector3(bx, 24, -8.08), pa)
	# friso do azulejo e rodape do balcao
	var cer := Pecas.fosco(Color(0.93, 0.90, 0.82), 0.25)
	var rod := plano("madeira", Vector2(36.0, 14.5), {"tinta": Color(0.80, 0.72, 0.66)})
	for x: Array in [[-58.0, ax - 0.6], [bx + 0.6, 34.0]]: _bloco(Vector3(x[0], T - 0.06, -8.1), Vector3(x[1], T + 0.20, -7.80), cer)
	for x: Array in [[-58.0, -18.15], [-9.05, 34.0]]: _bloco(Vector3(x[0], 0, -8.0), Vector3(x[1], 0.34, -7.78), rod)
func _janela() -> void:
	var o := Jogo.JANELA
	var v := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(18.86, 18.86 * 8.0 / 14.0)
	v.mesh = q
	j.ceu = ShaderMaterial.new()
	j.ceu.shader = load("res://shaders/ceu.gdshader")
	j.ceu.set_shader_parameter("paisagem", load("res://arte/paisagem.png"))
	j.ceu.set_shader_parameter("luzes", load("res://arte/paisagem_luz.webp"))
	v.material_override = j.ceu
	v.position = o + Vector3(0, 0.2, -2.0)
	add_child(v)
	_brinca(v, "", "L_JANELA#", true)
	_poe("janela", Vector3(o.x, o.y, -8.0))
	# varao e cortinas
	var va := _bloco(Vector3(-9.4, 14.72, -6.98), Vector3(11.4, 14.90, -6.80), Pecas.fosco(Color(0.62, 0.42, 0.26), 0.4))
	va.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for l: float in [-1.0, 1.0]:
		var c := MeshInstance3D.new()
		c.mesh = _tecido()
		var s := Liquido.mat("cortina", {"trama": load("res://arte/tecido_normal.webp")})
		c.material_override = s
		_cort.append(s)
		c.position = Vector3(o.x + l * 7.7, 14.8, -6.9)
		c.custom_aabb = AABB(Vector3(-2.4, -9.2, -1.2), Vector3(4.8, 9.4, 2.4))
		add_child(c)
static func _tecido() -> Mesh:
	var p := PlaneMesh.new()
	p.size = Vector2(3.6, 8.9); p.orientation = PlaneMesh.FACE_Z
	p.subdivide_width = 110; p.subdivide_depth = 16
	p.center_offset = Vector3(0, -4.45, 0)
	return p
func _geladeira() -> void:
	_poe("geladeira", Vector3(-13.6, 0, -7.6)).name = "geladeira"
	var cal := Pecas.placa(load("res://arte/calendario.webp"), Vector2(2.25, 2.92), false)
	cal.rotation.x = PI / 2; cal.position = Vector3(-15.85, 6.75, -6.74)
	add_child(cal)
	_brinca(cal, "papel", "L_CALENDARIO")
	var i := Pecas.placa(load("res://arte/bottom_a.png"), Vector2(0.5, 0.5))
	i.rotation.x = PI / 2; i.position = Vector3(-15.85, 8.02, -6.66)
	add_child(i)
	j.cartoes = Cartoes.new(j)
	add_child(j.cartoes)
func _prateleiras() -> void:
	_poe("prateleira", Vector3(-23.6, 8.8, -8.05))
	for x: Array in [["mantimento0", -27.0, 0.0], ["mantimento1", -25.1, 0.3], ["mantimento2", -23.2, -0.2]]: _poe(x[0], Vector3(x[1], 8.8, -7.2), x[2])
	caneca = _poe("caneca", Vector3(-20.7, 8.8, -7.2), 0.5)
	_poe("pano_prato", Vector3(-30.9, 7.4, -7.95))
	# relogio entre a janela e a porta: anda enquanto ela esta na escola
	_brinca(_poe("relogio", Vector3(12.05, 11.6, -7.72)), "toque_metal", "L_RELOGIO#", true)
	_ph = _poe("ponteiro_h", Vector3(12.05, 11.6, -7.66)); _pm = _poe("ponteiro_m", Vector3(12.05, 11.6, -7.61))
func _entrada() -> void: ## porta de casa: altura riscada, capa e galocha dela
	var br := plano("madeira", Vector2(20.0, 9.0), {"tinta": Color(1.0, 0.96, 0.90)})
	br.set_shader_parameter("cor", load("res://arte/parede.webp"))
	_bloco(Vector3(PORTA - 0.65, 0, -8.05), Vector3(PORTA + 0.65, 24, -7.15), br)
	var riscos := Node3D.new()
	riscos.position = Vector3(PORTA - 0.2, 4.6, -7.14)
	add_child(riscos)
	for i in int(j.fase.idade) - 1: # um risco por aniversario, desde os dois anos
		var r := Pecas.caixa(Vector3(0.55, 0.05, 0.02), Color(0.35, 0.42, 0.62))
		r.position.y = i * 0.75
		r.set_meta("aabb", AABB(Vector3(-0.5, -0.4, -0.05), Vector3(1.2, 0.8, 0.1)))
		riscos.add_child(r)
	_brinca(riscos, "lapis", "L_REGUA", true)
	_poe("ganchos", Vector3(19.0, 11.8, -8.05))
	var sol := int(j.fase.id) == 3
	var frio := int(j.fase.id) == 4
	var passeio := int(j.fase.id) == 5
	var festa := int(j.fase.id) == 6
	if int(j.fase.id) == 7: # vai de bicicleta: o capacete, o corta-vento e, entre os dois, o cadeado (etapas_vento.gd)
		capa = _poe("capacete", CABIDE[0]); galocha = _poe("corta_vento", CABIDE[2])
		_brinca(capa, "toque_plastico", "L_CAPA"); _brinca(galocha, "pano", "L_GALOCHA")
		_poe("prateleira", Vector3(19.0, 4.9, -8.05))
		return
	capa = _poe("camisa_xadrez" if festa else "bone" if passeio else "gorro" if frio else "chapeu" if sol else "capa", Vector3(18.1, 11.78, -7.45))
	_brinca(capa, "pano", "L_CAPA")
	_poe("prateleira", Vector3(19.0, 4.9, -8.05))
	galocha = _poe("lenco" if festa else "cracha" if passeio else "cachecol", Vector3(19.95, 11.78, -7.45)) if frio or passeio or festa else _poe("chinelo", Vector3(18.0, 4.9, -7.3)) if sol else _poe("galocha", Vector3(18.0, 4.9, -7.2), 0.15)
	_brinca(galocha, "pano" if festa else "toque_plastico", "L_GALOCHA")
func _bancada() -> void:
	var pl := _poe("planta", Vector3(6.2, 4.0, -7.1), 0.4, 0.92)
	_brinca(pl, "folha", "L_PLANTA")
	if Salvo.dados.get("barco", false) and int(j.fase.id) != 2: # o barco do dia de chuva, onde a mao deixou
		var bc := Barco.new(Salvo.le_imagem("bilhete_02"))
		add_child(bc)
		bc.position = Vector3(float(Salvo.dados.get("barco_x", -2.5)), 4.0, -7.08); bc.rotation.y = 0.12
		_brinca(bc, "papel", "L_BARCO")
	if int(Salvo.dados.feijao) > 0 and int(j.fase.id) != 3: # o feijao que veio no dia de calor, um pouco maior a cada dia
		var vd := Vidro.new(0.0, Feijao.new(int(Salvo.dados.feijao), Salvo.le_imagem("bilhete_03")))
		add_child(vd)
		vd.position = Vector3(float(Salvo.dados.get("feijao_x", -4.6)), 4.0, -7.28); vd.rotation.y = 0.12
		_brinca(vd, "folha", "L_FEIJAO")
	if Salvo.dados.get("fada", false) and int(j.fase.id) != 4: # a moeda da fada, colada na geladeira com fita: ela nao quis gastar
		var mo := Node3D.new()
		add_child(mo)
		mo.position = Vector3(-12.1, 5.06, Cartoes.Z + 0.03); mo.rotation = Vector3(PI / 2, 0, 0.12) # embaixo do cartao grande: o canto da direita e da mao de papel
		mo.add_child(Pecas.criar("moeda"))
		var ft := Papelaria.folha(Vector2(1.15, 0.34), null, {"cor": Color(0.97, 0.93, 0.78), "pontas": Vector4(0.02, 0.0, 0.03, 0.01), "brilho": 0.5}, 0.01)
		ft.position = Vector3(0.02, 0.09, -0.30); ft.rotation.y = -0.16 # segura pela beirada de cima, e deixa ver o rosto da moeda
		mo.add_child(ft)
		_brinca(mo, "moeda", "L_MOEDA_FADA")
	if Salvo.dados.get("mel", false) and int(j.fase.id) != 5: # o mel que ela trouxe para a mae, com o rotulo para a frente
		var vm := VidroMel.new(0.86, true)
		add_child(vm)
		vm.rotula(Salvo.le_imagem("bilhete_05"))
		vm.position = Vector3(5.0, 0, -6.7); vm.rotation.y = -0.10
		_brinca(vm, "toque_plastico", "L_MEL_MAMAE"); _solido(vm, AABB(Vector3(-0.85, 0, -0.85), Vector3(1.7, 1.1, 1.7)), "plastico")
	var ponta: Array = Salvo.dados.varal
	if ponta.size() == 2 and int(j.fase.id) != 6: # as bandeirinhas da festa, penduradas como a mao deixou
		var vl := Varal.new(Salvo.le_imagem("bilhete_06"))
		add_child(vl)
		vl.pendura(ponta[0], ponta[1])
		_brinca(vl, "papel", "L_VARAL_CASA", true)
	var onde: Array = Salvo.dados.mensageiro
	if onde.size() == 1 and int(j.fase.id) != 7: # o mensageiro dos ventos, onde a mao o pendurou
		mensageiro = (load("res://scripts/mensageiro.gd") as GDScript).new(Salvo.le_imagem("bilhete_07"))
		add_child(mensageiro)
		mensageiro.position = Vector3(float(onde[0]), Varal.VARAO.x, Varal.VARAO.y)
		_brinca(mensageiro, "", "L_MENSAGEIRO", true)
	var p2 := _poe("planta", Vector3(7.3, 0, -5.9), 1.0, 0.95)
	_brinca(p2, "folha", "L_PLANTA2"); _solido(p2, AABB(Vector3(-1.12, 0, -1.12), Vector3(2.24, 1.6, 2.24)), "madeira")
	var rd := _poe("radio", Vector3(-17.45, 0, -6.35), 0.06) # entre o escorredor e a banana, fora do caminho da lancheira molhada
	_brinca(rd, "interruptor"); _solido(rd, AABB(Vector3(-1.6, 0, 0), Vector3(3.2, 2.0, 1.2)), "plastico", false)
	Som.vento = 1.0 if int(j.fase.id) == 3 else 0.0
	if int(j.fase.id) == 3: # com este calor ninguem ferve agua
		ventilador = Ventilador.new()
		add_child(ventilador)
		ventilador.position = Vector3(11.0, 0, -5.9); ventilador.rotation.y = -0.42
		_brinca(ventilador, "interruptor", "L_VENTILADOR"); _solido(ventilador, AABB(Vector3(-1.55, 0, -1.2), Vector3(3.1, 4.3, 2.4)))
	elif int(j.fase.id) != 4: # no dia de frio ela trabalha: esta na bancada
		var ch := _poe("chaleira", Vector3(11.5, 0, -6.2), 0.5)
		_brinca(ch, "toque_metal", "L_CHALEIRA"); _solido(ch, AABB(Vector3(-1.5, 0, -1.5), Vector3(3.0, 2.4, 3.0)))
	var fr := _poe("fruteira", Vector3(2.1, 0, -5.85), 0.4) # com o mel ao lado, os dois precisam de folga: antes se encostavam
	_brinca(fr, "toque_madeira", "L_FRUTEIRA"); _solido(fr, AABB(Vector3(-1.9, 0, -1.9), Vector3(3.8, 1.5, 3.8)), "madeira")
	var ut := _poe("utensilios", Vector3(-31.4, 0, -6.3), 0.4)
	_brinca(ut, "toque_madeira")
	_brinca(_poe("pratos", Vector3(-45.6, 0, -5.4)), "toque_metal")
	_solido_parado()
## no varao, o x livre mais perto de onde a mao quer: longe da luminaria e das bandeirinhas da festa
func livre_no_varao(x: float) -> float:
	const MEIA := 1.5
	var cheios: Array[Vector2] = [Vector2(LUM.x - 2.2, LUM.x + 2.2)]
	var v: Array = Salvo.dados.varal
	if v.size() == 2 and int(j.fase.id) != 6: cheios.append(Vector2(minf(v[0], v[1]) - 0.3, maxf(v[0], v[1]) + 0.3))
	var melhor := clampf(x, -9.4, 11.4); var perto := INF
	var tenta: Array[float] = [melhor]
	for c in cheios: tenta.append(c.x - MEIA); tenta.append(c.y + MEIA)
	for t in tenta:
		if t < -9.4 or t > 11.4 or cheios.any(func(c: Vector2) -> bool: return t > c.x - MEIA + 0.001 and t < c.y + MEIA - 0.001): continue
		if absf(t - x) < perto: perto = absf(t - x); melhor = t
	return melhor
func _process(_dt: float) -> void:
	var v := vento()
	if v > 0.0:
		for c in _cort: c.set_shader_parameter("brisa", 1.0 + 1.5 * v)
	if is_instance_valid(mensageiro): mensageiro.vento = maxf(v, 0.10) # nos outros dias basta a brisa de sempre: um toque de vez em quando
## quanto vento entra na cozinha agora, 0 a 1: do ventilador, ou da janela no dia em que ele nao para
func vento() -> float:
	if ventilador: return ventilador.vento()
	if j.fase.janela != "dia_de_vento": return 0.0
	if Salvo.op("reduzir"): return 0.0
	var t := Time.get_ticks_msec() * 0.001
	return clampf(0.55 + 0.30 * sin(t * 0.63) + 0.25 * sin(t * 1.71 + 1.0) * sin(t * 0.29), 0.10, 1.0) * (1.0 - 0.6 * smoothstep(0.80, 0.98, j.agora)) # rajadas; de noite ele cansa
func _solido_parado() -> void:
	j.fis.bloco(Vector3(-13.6, 7.5, -8.0), Vector3(9.0, 15.0, 2.4)); j.fis.bloco(Vector3(PORTA, 10, -7.6), Vector3(1.3, 20, 0.9))
func _lampada() -> void:
	_poe("luminaria", LUM)
	var c := MeshInstance3D.new()
	var y := CylinderMesh.new()
	y.top_radius = 0.05; y.bottom_radius = 0.05; y.height = 9.0; y.radial_segments = 8
	c.mesh = y; c.position = LUM + Vector3(0, 4.4, 0); c.material_override = Pecas.fosco(Color(0.25, 0.20, 0.17), 0.6)
	add_child(c)
	var b := MeshInstance3D.new()
	var e := SphereMesh.new()
	e.radius = 0.42; e.height = 0.84
	b.mesh = e; b.position = LUM + Vector3(0, -1.55, 0)
	_bulbo = StandardMaterial3D.new()
	_bulbo.albedo_color = Color(1.0, 0.95, 0.85); _bulbo.emission_enabled = true; _bulbo.emission = Color(1.0, 0.80, 0.50); _bulbo.emission_energy_multiplier = 0.0
	b.material_override = _bulbo; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(b)
	lampada.light_color = Color(1.0, 0.76, 0.46); lampada.light_energy = 0.0; lampada.omni_range = 36.0; lampada.omni_attenuation = 1.1
	lampada.position = LUM + Vector3(0, -2.3, 0); lampada.visible = false; lampada.light_size = 0.4
	add_child(lampada)
	# cordinha de puxar
	cordao.position = LUM + Vector3(1.0, -3.6, 0.4)
	add_child(cordao)
	var f := MeshInstance3D.new()
	var z := CylinderMesh.new()
	z.top_radius = 0.035; z.bottom_radius = 0.035; z.height = 2.6; z.radial_segments = 6
	f.mesh = z; f.position.y = 1.5; f.material_override = Pecas.fosco(Color(0.95, 0.90, 0.78))
	cordao.add_child(f)
	var o := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.34; s.height = 0.68
	o.mesh = s; o.name = "bola"; o.material_override = Pecas.fosco(Color(0.87, 0.33, 0.26), 0.35)
	cordao.add_child(o)
	janela_luz.shadow_enabled = false; janela_luz.light_specular = 0.6
	janela_luz.rotation = Vector3(-0.62, PI - 0.25, 0)
	add_child(janela_luz)
## acende ou apaga a luminaria
func acende(v: float, s: float) -> void:
	lampada.visible = true
	lampada.shadow_enabled = Jogo.rico() and j.nivel >= 2
	var t := j.create_tween().set_parallel()
	t.tween_property(lampada, "light_energy", v * 7.0, s)
	t.tween_property(_bulbo, "emission_energy_multiplier", v * 6.0, s)
## o relogio, a luz da janela e a cortina seguem a hora do dia (0 = manha, 0.76 = ela chegou, 1 = noite)
func hora(h: float) -> void:
	var ch := j.chuva(h)
	if h < 0.6 and (ch > 0.0 or lampada.visible): # dia escuro: a luz fica acesa ate a chuva passar
		lampada.visible = ch > 0.02
		lampada.shadow_enabled = false # o sol ja faz a sombra: duas pesariam na placa sem se notar
		lampada.light_energy = (7.5 if Jogo.rico() else 3.6) * ch
		_bulbo.emission_energy_multiplier = 5.0 * ch
	var r := lerpf(6.6, 17.5, (h - 0.10) / 0.66) if h < 0.76 else lerpf(17.5, 20.2, (h - 0.76) / 0.21)
	_ph.rotation.z = -TAU * r / 12.0; _pm.rotation.z = -TAU * r
	var fora := Color(0.80, 0.90, 1.0).lerp(Color(1.0, 0.72, 0.48), smoothstep(0.5, 0.80, h)).lerp(Color(0.30, 0.38, 0.72), smoothstep(0.84, 1.0, h))
	janela_luz.light_color = fora
	janela_luz.light_energy = 0.42 + 0.22 * smoothstep(0.84, 1.0, h) + 0.16 * ch ## a noite sobra o luar
	for c in _cort: c.set_shader_parameter("luz", Color(1.0, 0.90, 0.72).lerp(Color(0.62, 0.68, 0.76), ch).lerp(Color(1.0, 0.62, 0.36), smoothstep(0.5, 0.80, h)).lerp(Color(0.10, 0.12, 0.24), smoothstep(0.84, 1.0, h)))
