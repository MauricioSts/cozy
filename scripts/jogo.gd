class_name Jogo extends Node3D
## Monta a cozinha, conduz as 12 etapas e guarda o estado da fase.
const INCL := Vector3(0, 21.5, 9.5)
const EST := {"abrir": [Vector3(0, 0, 0.2), 23.0], "bancada": [Vector3(-8.9, 0, -0.2), 26.5], "preparo": [Vector3(-7.4, 0, -0.25), 25.0], "escolha": [Vector3(-10.3, 0, -1.2), 30.0], "balcao": [Vector3(-3.9, 0, -0.35), 27.0], "enfeite": [Vector3(-3.7, 0, 0.2), 25.6],
	"travessa": [Vector3(-8.7, 0, -3.7), 17.0], "mexerica": [Vector3(-13.0, 0, 1.5), 16.5], "moringa": [Vector3(-14.2, 0, -1.2), 21.5],
	"massa": [Vector3(-9.3, 0, 3.1), 18.5], "creme": [Vector3(-9.0, 0, -3.9), 15.0], "debulha": [Vector3(-8.3, 0, -0.4), 17.0], "kiwi": [Vector3(-13.0, 0, 1.3), 15.5], "cha": [Vector3(-15.0, 0, -1.2), 22.0],
	"ovo": [Vector3(-13.2, 0, 1.2), 15.5], "suco": [Vector3(-14.8, 0, -1.0), 21.0],
	"mel": [Vector3(-9.4, 0, 3.0), 18.5], "cenoura": [Vector3(-7.6, 0, -0.2), 16.5], "peneira": [Vector3(-14.9, 0, -1.0), 21.0],
	"bolo": [Vector3(-10.0, 0, -2.2), 27.0], "neve": [Vector3(-10.5, 0, 0.3), 20.5], "fogareiro": [Vector3(-14.6, 0, -2.3), 24.0], "quentao": [Vector3(-15.2, 0, -1.5), 20.5],
	"tranca": [Vector3(-7.2, 0, 0.35), 16.0], "arroz": [Vector3(-9.7, 0, -3.3), 18.5], "melao": [Vector3(-10.6, 0, 1.9), 19.5], "vitamina": [Vector3(-15.6, 0, 0.2), 17.0],
	"mochila": [Vector3(14.0, 0, -1.1), 30.0], "sobras": [Vector3(-2.2, 0, 0.3), 23.0], "pia": [Vector3(-36.6, 0, 0.2), 25.0], "escorre": [Vector3(-23.5, 0, -3.0), 26.0]}
const ESC := Vector3(-23.5, 0, -4.4) ## escorredor: encostado na parede, deixa a frente do balcao livre para a lancheira passar
const JANELA := Vector3(1.0, 9.0, -8.1)
const CORES := [Color(0.31, 0.65, 0.60), Color(0.91, 0.56, 0.50), Color(0.45, 0.62, 0.84), Color(0.94, 0.74, 0.33), Color(0.66, 0.55, 0.78)]
var fase: Dictionary
var lancheira: Dictionary
var alim: Dictionary
var mao := Mao.new()
var cam := Camera3D.new()
var sol := DirectionalLight3D.new()
var amb: WorldEnvironment
var ceu: ShaderMaterial
var hud: Hud
var cx := Node3D.new() ## a lancheira inteira
var base: MeshInstance3D
var tampa := Node3D.new()
var tampa_m: MeshInstance3D
var travas: Array[Node3D] = []
var adesivos := Node3D.new()
var mochila: Node3D ## a mochila, ou a bolsa de lona: respondem pelas mesmas perguntas
var casa: Casa
var brinq: Array[Node3D] = []
var cartoes: Cartoes
var etapas: Etapas
var fis: Fisica
var contato: Contato
var etapa := 0
var guia := {} ## gesto esperado agora: usado pela dica, pelo controle e pelo robo
var arg := {}
var _cam_t: Tween
var _tremor := 0.0
func _ready() -> void:
	for a in OS.get_cmdline_user_args(): arg[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1) if "=" in a else "1"
	if OS.has_feature("web"):
		var q: Variant = JavaScriptBridge.eval("location.search.slice(1)", true)
		if q is String:
			for a: String in q.split("&", false): arg[a.get_slice("=", 0)] = a.get_slice("=", 1) if "=" in a else "1"
	if arg.has("lingua"): TranslationServer.set_locale(arg.lingua)
	if arg.has("cor"): Salvo.dados.cor = int(arg.cor)
	for k: String in arg.get("op", "").split(",", false): Salvo.dados.op[k] = true ## --op=reduzir,leve liga opcoes so nesta execucao
	fase = JSON.parse_string(FileAccess.get_file_as_string("res://data/fases/fase_%02d.json" % clampi(int(arg.get("fase", Salvo.dados.fase)), 1, Salvo.FASES)))
	fase.id = int(fase.id)
	lancheira = JSON.parse_string(FileAccess.get_file_as_string("res://data/lancheiras.json"))[Salvo.caixa(fase.id, arg.get("lancheira", ""))]
	fase["compartimentos"] = lancheira.compartimentos
	alim = JSON.parse_string(FileAccess.get_file_as_string("res://data/alimentos.json"))
	Som.troca = fase.get("sons", {})
	add_child(mao); add_child(cam)
	mao.cam = cam
	cam.near = 0.5; cam.far = 90.0
	set_process(false)
	var carga := Carga.new()
	add_child(carga)
	await carga.traz(lancheira.peca, fase.id)
	fis = Fisica.new(self)
	add_child(fis)
	_luz(); await carga.passo(0.58)
	_cozinha(); await carga.passo(0.64)
	_lancheira(); _paredes(); await carga.passo(0.66)
	carga.malhas()
	contato = Contato.new(self)
	add_child(contato)
	hud = Hud.new(self)
	add_child(hud)
	etapas = (load("res://scripts/%s.gd" % fase.roteiro) as GDScript).new(self) # cada dia tem o seu roteiro
	add_child(etapas)
	hora(0.10)
	etapas.monta(int(arg.get("etapa", Salvo.dados.etapa if not arg.has("robo") else 0)))
	vai("preparo", 0.0); await carga.passo(0.70)
	await carga.mede(self)
	await carga.aquece(self)
	vai("abrir", 0.0)
	set_process(true)
	if arg.has("perf"): print("CARGA %.1f s, nivel %d, escala %.2f" % [Time.get_ticks_msec() / 1000.0, nivel, get_viewport().scaling_3d_scale])
	carga.sai()
	if arg.has("robo"):
		var r: Node = load("res://testes/robo.gd").new(self)
		add_child(r)
	if arg.has("luz"): ## --luz=sol,ambiente,exposicao[,tom,saturacao] para comparar no mesmo quadro
		var q := (arg.luz as String).split(",")
		_k_sol = float(q[0]); _k_amb = float(q[1]); _k_exp = float(q[2])
		hora(0.10)
		if q.size() > 3: amb.environment.tonemap_mode = int(q[3]) as Environment.ToneMapper
		if q.size() > 5: amb.environment.adjustment_saturation = float(q[4]); amb.environment.adjustment_contrast = float(q[5])
	if arg.has("sombra"): ## --sombra=desfoque,distancia,normal,angulo
		var q := (arg.sombra as String).split(",")
		sol.shadow_blur = float(q[0]); sol.directional_shadow_max_distance = float(q[1]); sol.shadow_normal_bias = float(q[2]); sol.light_angular_distance = float(q[3])
	etapas.comeca()
## O computador usa Forward+ (sombra que abre com a distancia, oclusao, translucidez). A web usa Compatibility, sem isso.
static func rico() -> bool: return RenderingServer.get_current_rendering_method() == "forward_plus"
func _luz() -> void:
	var e := Environment.new()
	var sk := Sky.new()
	var p := PanoramaSkyMaterial.new()
	p.panorama = load("res://arte/luz_sala.hdr")
	sk.sky_material = p
	sk.radiance_size = Sky.RADIANCE_SIZE_256
	e.sky = sk
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.55, 0.42, 0.30)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_AGX if rico() else Environment.TONE_MAPPER_LINEAR
	e.adjustment_enabled = true
	if rico():
		e.ssao_enabled = true; e.ssao_radius = 1.1; e.ssao_intensity = 2.6; e.ssao_power = 1.6; e.ssao_light_affect = 0.12; e.ssao_ao_channel_affect = 0.6
		e.ssil_enabled = true; e.ssil_radius = 3.5; e.ssil_intensity = 0.7
		e.glow_enabled = true; e.glow_intensity = 0.35; e.glow_bloom = 0.02; e.glow_hdr_threshold = 1.15; e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	amb = WorldEnvironment.new()
	amb.environment = e
	add_child(amb)
	sol.shadow_enabled = true
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sol.directional_shadow_max_distance = 40.0
	sol.shadow_bias = 0.03 if rico() else 0.07
	sol.shadow_opacity = 0.94 if rico() else 0.72
	sol.shadow_normal_bias = 0.7 if rico() else 1.6
	add_child(sol)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	get_window().size_changed.connect(escala)
	qualidade()
## Nivel 2 = tudo; 1 = placa integrada; 0 = "Graficos leves". Escolhido na tela de abertura (Carga.mede): trocar suavizacao ou
## oclusao com o jogo andando recompila os sombreadores e para a tela. Depois disso so muda o tamanho do desenho, que nao custa nada.
const LIMITE := 12.5 ## ms de placa por quadro
const ESCALA := 0.62 ## o menor desenho aceito, em relacao a janela
var nivel := mini(2, int(Salvo.op("nivel")) + 1) ## tenta sempre um acima do que serviu da ultima vez
var cabe := 1e9 ## quantos pixels a placa desenha dentro do LIMITE
var _gpu := 0.0
var _lento := 0.0
func qualidade() -> void:
	if Salvo.op("leve"): nivel = 0
	elif arg.has("q"): nivel = int(arg.q)
	var k := nivel
	var e := amb.environment
	var vp := get_viewport()
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_ULTRA][k])
	sol.shadow_blur = 2.4 if rico() and k >= 2 else 1.7 # penumbra fixa: a que cresce com a distancia (light_angular_distance) sai granulada e custa 5 ms
	e.ssil_enabled = rico() and k >= 2
	e.glow_enabled = rico() and k >= 2
	if is_processing(): return
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_MEDIUM, true, 0.5, 2, 50, 300)
	RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_LOW, true, 0.5, 3, 50, 300)
	e.ssao_enabled = rico() and k >= 2 # abaixo disso quem escurece os cantos e a sombra de contato (Contato), que nao custa nada
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_4X, Viewport.MSAA_4X][k] if rico() else Viewport.MSAA_4X
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if rico() and k == 0 else Viewport.SCREEN_SPACE_AA_DISABLED
	RenderingServer.directional_shadow_atlas_set_size([2048, 2048, 4096][k], true)
func _pixels() -> float: return float(get_window().size.x * get_window().size.y)
func escala() -> void: ## a cena encolhe ate caber na placa; letras e botoes continuam inteiros
	var vp := get_viewport()
	var q := clampf(sqrt(cabe / maxf(1.0, _pixels())), ESCALA, 1.0)
	if q > 0.96: q = 1.0
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if rico() and q < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = q
func _vigia_gpu(dt: float) -> void:
	if arg.has("q") or arg.has("robo") and not arg.has("perf") or get_viewport().scaling_3d_scale <= ESCALA + 0.01: return
	# o navegador nao mede a placa: vale o tempo entre quadros
	_gpu = lerpf(_gpu, RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()) if rico() else dt * 1000.0, 0.05)
	_lento = _lento + dt if _gpu > (15.0 if rico() else 22.0) else maxf(0.0, _lento - dt)
	if _lento > 2.0:
		cabe = _pixels() * pow(get_viewport().scaling_3d_scale, 2.0) * 0.75
		_lento = 0.0; _gpu = 0.0
		escala()
## 0 = manha, 0.55 = meio da tarde, 0.8 = por do sol, 1 = noite
var agora := 0.0 ## 0 = manha, 0.76 = ela chegou, 1 = noite
## quanto chove agora, 0 a 1: so depende do dia e da hora, para valer igual ao retomar um dia salvo
func chuva(h := agora) -> float: return 1.0 - smoothstep(0.30, 0.44, h) if fase.janela == "chuva_que_passa" else 0.0
func arco_iris(h := agora) -> float: return smoothstep(0.46, 0.56, h) * (1.0 - smoothstep(0.72, 0.84, h)) if fase.janela == "chuva_que_passa" else 0.0
func neblina(h := agora) -> float: return 1.0 - smoothstep(0.16, 0.50, h) + 0.45 * smoothstep(0.80, 0.98, h) if fase.janela == "dia_de_frio" else 0.0
func hora(h: float) -> void:
	agora = h
	var ch := chuva(h)
	ceu.set_shader_parameter("hora", h)
	ceu.set_shader_parameter("chuva", ch); ceu.set_shader_parameter("arco", arco_iris(h))
	ceu.set_shader_parameter("calor", 1.0 if fase.janela == "dia_de_calor" else 0.0); ceu.set_shader_parameter("treme", 0.0 if Salvo.op("reduzir") else 1.0)
	var ne := neblina(h)
	ceu.set_shader_parameter("neblina", ne); ceu.set_shader_parameter("festa", 1.0 if fase.janela == "dia_de_festa" else 0.0); ceu.set_shader_parameter("vento", 1.0 if fase.janela == "dia_de_vento" else 0.0)
	casa.hora(h); Som.chove = ch
	sol.rotation = Vector3(lerpf(-0.95, -0.62, clampf(h, 0, 1)), lerpf(-0.62, 0.85, h), 0)
	var c := Color(1.0, 0.90, 0.76).lerp(Color(1.0, 0.95, 0.88), clampf(h / 0.4, 0, 1)).lerp(Color(1.0, 0.77, 0.57), smoothstep(0.5, 0.82, h)).lerp(Color(0.42, 0.52, 0.90), smoothstep(0.84, 1.0, h))
	c = c.lerp(Color(0.80, 0.88, 1.0), ch * 0.8) # nublado: a luz e fria e vem de todo lado
	c = c.lerp(Color(0.84, 0.90, 1.0), ne * 0.55) # e o sol da manha de frio atravessa a nevoa
	sol.light_color = c
	sol.light_energy = (2.07 - 1.98 * smoothstep(0.82, 1.0, h)) * _k_sol * (1.0 if rico() else 0.44) * (1.0 - 0.80 * ch) * (1.0 - 0.38 * ne)
	var e := amb.environment
	# com a luz ambiente vindo do ceu, quem manda e a energia do fundo (ambient_light_energy nao tem efeito)
	e.background_energy_multiplier = (0.71 - 0.07 * smoothstep(0.62, 0.8, h) - 0.53 * smoothstep(0.82, 1.0, h)) * _k_amb * (1.0 if rico() else 1.24 + 0.5 * smoothstep(0.84, 1.0, h)) * (1.0 - (0.34 if rico() else 0.16) * ch)
	# o Compatibility (web) nao comprime os claros: menos sol e menos exposicao para chegar na mesma imagem
	var tarde := smoothstep(0.5, 0.78, h) # a luz da tarde ja e quente: menos saturacao, para a madeira nao virar laranja
	e.adjustment_saturation = 1.25 - 0.17 * tarde if rico() else 0.92 - 0.06 * tarde
	e.adjustment_contrast = 1.13 if rico() else 1.02
	e.tonemap_exposure = (1.14 if rico() else 0.62) * _k_exp
var _k_sol := 1.0
var _k_amb := 1.0
var _k_exp := 1.0
func _cozinha() -> void:
	casa = Casa.new(self)
	add_child(casa)
	mochila = (load("res://scripts/%s.gd" % peca("mochila")) as GDScript).new()
	mochila.position = Vector3(16.4, 0, -0.4)
	add_child(mochila)
	mochila.set_meta("som", "mochila"); mochila.set_meta("lembra", "L_MOCHILA"); brinq.append(mochila)
	fis.poe(mochila, "mole", 6.0, false, [[_cx(9.0, 6.3, 4.5), Transform3D(Basis.IDENTITY, Vector3(0, 3.15, 0))]])
## neste dia, esta coisa e outra? Aos dez anos a lancheira e de lata, a mochila virou bolsa e a garrafinha e de bicicleta
func peca(n: String) -> String: return (fase.get("troca", {}) as Dictionary).get(n, n)
func _lancheira() -> void:
	add_child(cx)
	base = Pecas.lavavel(lancheira.peca, Vector2(4.0, 3.1))
	(base.material_override as ShaderMaterial).set_shader_parameter("aro", Vector4(3.62, 2.82, 0.75, -0.03))
	cx.add_child(base)
	tampa.position = Vector3(0, 1.17, -2.9)
	cx.add_child(tampa)
	tampa_m = Pecas.lavavel(peca("tampa"), Vector2(4.0, 3.1), Vector2(0, 2.9))
	tampa.add_child(tampa_m)
	(tampa_m.material_override as ShaderMaterial).set_shader_parameter("so_dentro", 1.0)
	adesivos.position = Vector3(0, 0.50, 2.9)
	tampa.add_child(adesivos)
	for x: float in [-2.0, 2.0]:
		var t := Trava.new()
		t.position = Vector3(x, 0.42, 2.96)
		t.add_child(Pecas.criar(peca("trava")))
		cx.add_child(t)
		travas.append(t)
	pinta(int(Salvo.dados.cor))
	for a: Array in Salvo.dados.adesivos: poe_adesivo(a[0], Vector2(a[1], a[2]), a[3])
## ate onde da para empurrar algo para tras naquele trecho do balcao
static func fundo(x0: float, x1: float) -> float:
	if x1 > -18.2 and x0 < -9.0: return -6.75 # geladeira
	if x1 > Casa.PORTA - 0.7 and x0 < Casa.PORTA + 0.7: return -7.1 # batente
	return -7.95
## partes fixas para a fisica: balcao, parede e o miolo da lancheira
func _paredes() -> void:
	for r: Array in [[-29.9, 34.0, -8.0, 10.0], [-58.0, -42.1, -8.0, 10.0], [-42.1, -29.9, -8.0, -4.4], [-42.1, -29.9, 4.4, 10.0]]:
		fis.bloco(Vector3((r[0] + r[1]) / 2, -1.0, (r[2] + r[3]) / 2), Vector3(r[1] - r[0], 2.0, r[3] - r[2]))
	fis.bloco(Vector3(-12, 10, -8.5), Vector3(94, 24, 1.0))
	corpos()
func corpos() -> void: ## a lancheira vazia volta a ser solida
	var f: Array = [[_cx(7.6, 0.2, 5.6), Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 0))]]
	for r: Array in [[7.6, 0.2, 0.0, -2.68], [7.6, 0.2, 0.0, 2.68], [0.2, 5.6, -3.68, 0.0], [0.2, 5.6, 3.68, 0.0]]:
		f.append([_cx(r[0], 1.15, r[1]), Transform3D(Basis.IDENTITY, Vector3(r[2], 0.575, r[3]))])
	var som := "plastico" if peca("tampa") == "tampa" else "metal"
	fis.poe(base, som, 4.0, false, f)
	fis.poe(tampa_m, som, 4.0, false, [[_cx(7.6, 0.5, 5.6), Transform3D(Basis.IDENTITY, Vector3(0, 0.2, 2.9))]])
	tampa_m.set_meta("ignora_topo", true)
static func _cx(x: float, y: float, z: float) -> BoxShape3D:
	var b := BoxShape3D.new()
	b.size = Vector3(x, y, z)
	return b
func pinta(i: int) -> void:
	for m: MeshInstance3D in [base, tampa_m]: (m.material_override as ShaderMaterial).set_shader_parameter("pintura", CORES[i])
func poe_adesivo(nome: String, p: Vector2, r: float) -> MeshInstance3D:
	var t := 1.35 if nome.begins_with("ad") else 1.05
	var a := Pecas.placa(load("res://arte/%s.png" % nome), Vector2(t, t))
	a.set_meta("nome", nome)
	a.position = Vector3(p.x, 0.012 + 0.004 * adesivos.get_child_count() + (0.05 if nome.begins_with("bo") else 0.0), p.y)
	a.rotation.y = r
	a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if nome.begins_with("bo") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	adesivos.add_child(a)
	return a
var vista := "" ## para onde a camera olha agora
func vai(e: String, s := 1.1) -> void: vista = e; olha(EST[e][0] + INCL, EST[e][0], EST[e][1], s)
func camera_anda() -> bool: return _cam_t != null and _cam_t.is_running()
var olhar: Array = [] ## de onde, para onde e com que abertura a camera olha agora: quem a leva para outro lugar sabe devolver
func olha(de: Vector3, para: Vector3, fov: float, s := 1.1) -> void:
	olhar = [de, para, fov]
	var b := Transform3D(Basis.IDENTITY, de).looking_at(para, Vector3.UP).basis
	if _cam_t: _cam_t.kill()
	# telas mais altas que 16:10 abrem o campo para nao cortar os lados
	var vp := get_viewport().get_visible_rect().size
	fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(fov) / 2.0) * maxf(1.0, 1.6 / (vp.x / vp.y))))
	if s <= 0.0 or Salvo.op("reduzir"):
		cam.position = de; cam.basis = b; cam.fov = fov
		return
	_cam_t = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_cam_t.tween_property(cam, "position", de, s)
	_cam_t.tween_property(cam, "quaternion", b.get_rotation_quaternion(), s)
	_cam_t.tween_property(cam, "fov", fov, s)
const QUINA := 3.6 ## do meio da lancheira ate a quina em que ela se apoia quando pende para um lado
func balanca(q := 0.03) -> void:
	if Salvo.op("reduzir"): return
	var pe := func(r: float) -> void: cx.rotation.x = r; cx.position.y = absf(sin(r)) * 3.03 + absf(sin(cx.rotation.z)) * QUINA # balanca sobre a quina: girando no meio, ela entraria no balcao
	var t := create_tween()
	t.tween_method(pe, 0.0, q, 0.05)
	t.tween_method(pe, q, -q * 0.4, 0.09)
	t.tween_method(pe, -q * 0.4, 0.0, 0.14)
func quica(n: Node3D, k := 0.16) -> void:
	if n.has_meta("quica"): n.scale = n.get_meta("quica")
	else: n.set_meta("quica", n.scale)
	var e: Vector3 = n.get_meta("quica")
	var t := create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(n, "scale", e * Vector3(1 + k * 0.6, 1 - k, 1 + k * 0.6), 0.06)
	t.tween_property(n, "scale", e * Vector3(1 - k * 0.3, 1 + k * 0.45, 1 - k * 0.3), 0.09)
	t.tween_property(n, "scale", e, 0.14)
## a mao esta em cima deste objeto? devolve distancia ou -1
func sobre(n: Node3D, folga := 0.12) -> float:
	if not n.is_visible_in_tree(): return -1.0
	var o := cam.project_ray_origin(mao.pos)
	var d := cam.project_ray_normal(mao.pos)
	if n.has_method("sobre"): return n.call("sobre", o, d, folga) # finos e vazados: a caixa deles taparia a janela inteira
	var l := Pecas.limites(n).grow(folga)
	var inv := n.global_transform.affine_inverse()
	var p: Variant = l.intersects_ray(inv * o, inv.basis * d)
	return o.distance_to(n.global_transform * (p as Vector3)) if p != null else -1.0
func escolhe(l: Array, folga := 0.12) -> Node3D:
	var m := 1e9
	var r: Node3D = null
	for n: Node3D in l:
		var d := sobre(n, folga)
		if d >= 0.0 and d < m: m = d; r = n
	return r
func na_tela(p: Vector3) -> Vector2: return cam.unproject_position(p)
## de que lado da tela o som vem: -1 esquerda, 1 direita
func lado(p: Vector3) -> float: return clampf(na_tela(p).x / get_viewport().get_visible_rect().size.x * 2.0 - 1.0, -1.0, 1.0)
func brinca() -> void:
	brinq = brinq.filter(func(n: Variant) -> bool: return is_instance_valid(n))
	var b := escolhe(brinq)
	if b:
		if b.get_meta("som") != "": Som.toca(b.get_meta("som"), 1.0)
		if not b.has_meta("parado"): quica(b, 0.06)
		lembra(b)
		if b is Ventilador: b.alterna()
		if b.name.begins_with("radio"): Som.radio = not Som.radio; if not Som.radio: Som._mus.stop()
	else: Som.toca("madeira", 0.35, 1.2)
## cada coisa da casa guarda uma frase curta sobre ela. As que terminam em # mudam com a hora do dia
func lembra(n: Node3D) -> void:
	if not n.has_meta("lembra"): return
	var k: String = n.get_meta("lembra")
	if k.ends_with("#"): k = k.trim_suffix("#") + ("1" if agora < 0.20 else "2" if agora < 0.75 else "3" if agora < 0.90 else "4")
	var hoje := "%s_%d" % [k, fase.id] # a mesma coisa pode ter outra historia noutro dia
	hud.lembra(hoje if tr(hoje) != hoje else k)
func _process(dt: float) -> void:
	_vigia_gpu(dt)
	mao.atualiza(dt)
	if guia.has("segue") and is_instance_valid(guia.no): guia["de"] = etapas.meio_de(guia.no)
	if guia.has("marca") and is_instance_valid(guia.no): guia["de"] = guia.no.call("marca", guia.marca) # um ponto da peca, onde quer que ela esteja
	var im: Array[Vector2] = []
	if guia.has("de"): im.append(na_tela(guia.de))
	if guia.has("para"): im.append(na_tela(guia.para))
	mao.imas = im
	if mao.parada > 40.0 and guia.has("no") and is_instance_valid(guia.no):
		mao.parada = 32.0
		quica(guia.no, 0.10)
	etapas.quadro.emit(dt)
	mao.fim_quadro()
