class_name Carga extends CanvasLayer
## Tela de abertura. Traz texturas, malhas e sombreadores, mede a placa e desenha cada coisa uma vez atras de si:
## quando ela some, nada mais e lido do disco nem compilado no meio de um gesto.
const FUNDO := Color("#c98f5c")
const VAOS := [[Rect2(16, 16, 92, 138), Color("#f6d46a")], [Rect2(120, 16, 104, 64), Color("#efc88a")], [Rect2(120, 90, 104, 64), Color("#ee8b36")]]
const SEM_USO: Array[String] = ["porta_giz", "torneira"] ## pecas prontas que esta fase nao mostra
const SO := { ## o que so aparece num dia: os outros nem carregam
	1: ["capa", "chaleira", "galocha", "batata", "coco", "colher", "cortador", "estrela", "estrela_mordida", "fatia", "fatia_furo", "jarra", "polvilho0", "polvilho1", "polvilho2", "pote", "pote_tampa", "prato", "saco_polvilho"],
	2: ["capa", "chaleira", "galocha", "alface_meia", "casquinha", "gomo", "maca0", "maca1", "maca2", "meias", "moringa", "palito", "pao_forma", "pao_meia", "pires", "queijo_cubo", "queijo_meia", "sementes", "tomate_meia", "travessa", "uva_meia"],
	3: ["cabinho", "chapeu", "chinelo", "colher", "elastico", "elasticos", "espremedor", "helice", "laranja_meia", "laranja_vazia", "morango0", "morango1", "morango2", "ovo_meia", "pinguim", "travessa", "ventilador"],
	4: ["abobora0", "abobora1", "abobora2", "amassador", "armario", "assadeira", "cachecol", "chaleira", "colherzinha", "copinho", "dente", "forno", "forno_grade", "forno_porta", "galinha", "galinha_base", "gorro", "grao_milho", "kiwi", "kiwi_casca", "kiwi_meia",
		"luvas", "massa", "massa_tigela", "pao", "pao_rasgo", "pires", "queijo_branco", "queijo_mordido", "sabugo", "saquinho", "saquinho_fio", "termico", "termico_tampa"],
	5: ["amora", "aveia", "bone", "cenoura", "cenoura_meio", "cenoura_mordida", "cenoura_ponta", "cenoura_topo", "chaleira", "colher", "cracha", "descascador", "forma_barra", "jarrinha", "lupa", "maracuja_meia", "maracuja_polpa", "maracuja_sementes", "maracuja_vazio",
		"palito_cenoura0", "palito_cenoura1", "pegador", "peneira", "pera", "pera_miolo", "prato"],
	6: ["barbante", "bolo", "botao_fogareiro", "camisa_xadrez", "canela", "casquinha_da_fisalis", "chaleira", "concha", "copinho_milho", "fisalis", "fisalis_aberta", "fogareiro", "forma_bolo", "laranja_rodela", "lenco", "palha_da_pamonha", "pamonha",
		"panela_pipoca", "panela_tampa", "panelinha", "peneira", "pipoca0", "pipoca1", "pipoca2", "pires", "pirua", "saco_amassado", "saco_pipoca"],
	7: ["abacate_colherada", "abacate_meia", "abacate_vazio", "alga_resto", "alga_tira", "arroz_monte", "arroz_punhado", "arroz_tigela", "batedor_corpo", "batedor_pa", "batedor_roda", "biju", "biju_quebrado", "boleador", "bolinho_de_arroz", "bolinho_sem_alga",
		"cadeado_arco", "cadeado_corpo", "cadeado_roda", "campainha", "campainha_alavanca", "capacete", "caramanhola", "caramanhola_tampa", "caroco", "chaleira", "colher", "corta_vento", "jarra", "melao_bola", "melao_meia", "melao_mordido", "melao_tampao",
		"papel_de_biju", "riscado_antigo", "riscado_novo", "tampa_lata", "trava_lata"]}
const ATE_OS_NOVE: Array[String] = ["garrafa", "garrafa_tampa", "puxador", "tampa", "trava"] ## no dia da lata, estas ficaram para tras
const DO_FEIJAO: Array[String] = ["algodao", "broto1", "broto2", "broto3", "vidro_geleia"] ## depois do dia de calor, o feijao mora na janela
const DO_MEL: Array[String] = ["vidro_mel", "vidro_mel_tampa"] ## depois do dia de passeio, o mel dela mora no balcao
const DO_VENTO: Array[String] = ["mensageiro_badalo", "mensageiro_disco", "mensageiro_tubo0", "mensageiro_tubo1", "mensageiro_tubo2", "mensageiro_tubo3", "mensageiro_tubo4"] ## depois do dia de vento, o mensageiro toca na janela
static var _guarda := {} ## arquivo -> recurso: quem esta aqui continua na memoria ao recomecar a cena
static var _pecas: Array[String] = []
var alvo := 0.0 ## quanto da lancheira ja encheu, 0 a 1
var _q := 0.0
var _t := 0.0
var _tela := Control.new()
var _cx := StyleBoxFlat.new()
func _ready() -> void:
	layer = 60
	_tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tela.draw.connect(_desenha)
	add_child(_tela)
	var l := Label.new()
	l.text = tr("CARGA")
	var f := FontVariation.new()
	f.base_font = load("res://fontes/Baloo2.ttf"); f.variation_opentype = {"wght": 600}
	l.add_theme_font_override("font", f); l.add_theme_font_size_override("font_size", 26)
	l.add_theme_color_override("font_color", Color(0.29, 0.17, 0.09))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.set_anchors_preset(Control.PRESET_HCENTER_WIDE)
	l.offset_top = 112; l.offset_bottom = 160
	_tela.add_child(l)
func _process(dt: float) -> void:
	_t += dt
	_q = lerpf(_q, alvo, 1.0 - exp(-dt * 7.0))
	_tela.queue_redraw()
func _caixa(r: Rect2, c: Color, em_cima: float, embaixo: float) -> void:
	_cx.bg_color = c
	_cx.corner_radius_top_left = int(em_cima); _cx.corner_radius_top_right = int(em_cima)
	_cx.corner_radius_bottom_left = int(embaixo); _cx.corner_radius_bottom_right = int(embaixo)
	_tela.draw_style_box(_cx, r)
## a mesma lancheira da pagina do navegador, enchendo
func _desenha() -> void:
	_tela.draw_rect(Rect2(Vector2.ZERO, _tela.size), FUNDO)
	var o := (_tela.size * 0.5 - Vector2(120, 105)).round()
	_caixa(Rect2(o + Vector2(6, 34), Vector2(228, 160)), Color(0.29, 0.17, 0.09, 0.16), 34, 34)
	_caixa(Rect2(o + Vector2(0, 14), Vector2(240, 170)), Color("#3b8278"), 34, 34)
	_caixa(Rect2(o, Vector2(240, 170)), Color("#4fa79b"), 34, 34)
	for x: float in [44.0, 156.0]: _caixa(Rect2(o + Vector2(x, 162), Vector2(40, 20)), Color("#e4664f"), 5, 8)
	for i in 3:
		var r: Rect2 = VAOS[i][0]
		_caixa(Rect2(o + r.position, r.size), Color("#f4ebd8"), 12, 12)
		var k := clampf(_q * 3.0 - i, 0.0, 1.0)
		if k < 0.05: continue
		var h := minf(r.size.y, r.size.y * k + sin(_t * 5.0 + i) * 1.5 * (1.0 - k))
		_caixa(Rect2(o + r.position + Vector2(0, r.size.y - h), Vector2(r.size.x, h)), VAOS[i][1], maxf(3.0, 12.0 - (r.size.y - h)), minf(12.0, h * 0.5))
func passo(q: float) -> void:
	alvo = q
	await get_tree().process_frame
## tudo o que a fase usa, em varios fios quando ha fios. Ao recomecar a cena so falta o que ainda nao veio
static func _nome(f: String) -> String: ## a peca a que o arquivo pertence
	var n := f.get_file().get_basename()
	for s: String in ["_cor", "_normal", "_orm", "_tinta"]: n = n.trim_suffix(s)
	return n
func traz(peca: String, fase: int) -> void:
	var l: Array[String] = []
	var fora: Array[String] = SEM_USO.duplicate()
	for f: int in SO: # um dia pode pedir emprestada uma peca de outro
		if f != fase: fora.append_array((SO[f] as Array).filter(func(n: String) -> bool: return not n in SO[fase]))
	if fase != 3 and int(Salvo.dados.feijao) <= 0: fora.append_array(DO_FEIJAO)
	if fase != 5 and not Salvo.dados.get("mel", false): fora.append_array(DO_MEL)
	if fase != 7 and (Salvo.dados.mensageiro as Array).is_empty(): fora.append_array(DO_VENTO)
	if fase == 7: fora.append_array(ATE_OS_NOVE)
	for f: String in _guarda.keys(): # mudou o dia: o que era so do outro sai da memoria
		if _nome(f) in fora: _guarda.erase(f)
	for n in fora: Pecas.esquece(n)
	_pecas = _pecas.filter(func(n: String) -> bool: return not n.begins_with("base") and not n in fora)
	for f in ResourceLoader.list_directory("res://arte"):
		var n := _nome(f)
		if n in fora or n.begins_with("base") and n != peca and not (fase == 7 and n == "base"): continue # no dia da lata, a de plastico tambem vem: guarda os lapis
		if f.get_extension() == "glb" and not n in _pecas: _pecas.append(n)
		if f.get_extension() in ["glb", "webp", "png", "hdr"]: l.append("res://arte/" + f)
	for f in ResourceLoader.list_directory("res://shaders"):
		if f.get_extension() == "gdshader": l.append("res://shaders/" + f)
	l = l.filter(func(f: String) -> bool: return not _guarda.has(f))
	var n := l.size()
	if OS.has_feature("threads"):
		for f in l: ResourceLoader.load_threaded_request(f)
		while not l.is_empty():
			await passo(0.55 * (1.0 - float(l.size()) / n))
			l = l.filter(_falta)
	else: # navegador sem fios: um pouco por quadro, para a tela nao congelar
		var t := Time.get_ticks_msec()
		for i in n:
			_guarda[l[i]] = load(l[i])
			if Time.get_ticks_msec() - t > 14:
				await passo(0.55 * i / n)
				t = Time.get_ticks_msec()
	alvo = 0.55
func _falta(f: String) -> bool:
	if ResourceLoader.load_threaded_get_status(f) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: return true
	_guarda[f] = ResourceLoader.load_threaded_get(f)
	return false
func malhas() -> void:
	for n in _pecas: Pecas.malha(n)
## escolhe o nivel e o tamanho do desenho que a placa sustenta. So aqui: trocar a suavizacao no meio do jogo recompila tudo
func mede(j: Jogo) -> void:
	if not Jogo.rico() or j.arg.has("q") or j.arg.has("fotos"): return
	while true:
		var ms := await _ms()
		j.cabe = j._pixels() * Jogo.LIMITE / ms
		var q := sqrt(Jogo.LIMITE / ms)
		if j.arg.has("perf"): print("MEDE nivel %d: %.1f ms" % [j.nivel, ms])
		if j.nivel == 0 or q >= [0.0, 0.70, 0.86][j.nivel]: # um desenho um pouco menor com luz boa vale mais que um inteiro sem ela
			if not Salvo.op("leve"): Salvo.muda("nivel", j.nivel)
			if q >= 0.96: return
			j.escala()
			ms = await _ms() # nem todo custo encolhe junto: confere
			if ms > Jogo.LIMITE: j.cabe *= Jogo.LIMITE / ms; j.escala()
			return
		j.nivel -= 1
		j.qualidade()
func _ms() -> float: # o quadro mais leve: outros programas tambem usam a placa e so sabem somar
	var l: Array[float] = []
	for i in 26:
		await get_tree().process_frame
		if i > 9: l.append(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
	l.sort()
	return maxf(0.5, l[l.size() / 4])
## cada malha com o seu material passa uma vez diante da camera, pequena, atras desta tela
func aquece(j: Jogo) -> void:
	var e := Node3D.new()
	j.add_child(e)
	e.global_transform = j.cam.global_transform * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.04), Vector3(0, 0, -9.0))
	var l: Array[Callable] = []
	for n in _pecas:
		if not n.begins_with("base") and not n.begins_with("tampa"): l.append(Pecas.criar.bind(n))
	l.append_array(j.etapas.aquece())
	l.append(func() -> Node3D: return Agua.new())
	l.append(func() -> Node3D: return Bolhas.new())
	l.append(func() -> Node3D: return Liquido.fio(Color(1, 1, 1, 0.5), 0.1, 0.0))
	l.append(func() -> Node3D: return Liquido.fio(Color(1, 1, 1), 0.1, 1.0))
	l.append(func() -> Node3D: return Liquido.superficie(Color.WHITE, 1.0))
	l.append(func() -> Node3D: return Liquido.poca(1.0))
	l.append(func() -> Node3D: return Liquido.respingos(Color(1, 1, 1, 0.6)))
	l.append(func() -> Node3D: return Liquido.respingos(Color(1, 1, 1)))
	l.append(func() -> Node3D: return Pecas.placa(load("res://arte/ad_coracao.png"), Vector2.ONE))
	l.append(func() -> Node3D: return Papelaria.giz(Color.WHITE))
	l.append(func() -> Node3D: return Papelaria.bloco(Color.WHITE))
	l.append(func() -> Node3D: return Papelaria.tinta(Color.WHITE))
	l.append(func() -> Node3D: return Pecas.migalha(0.5, Color.WHITE))
	l.append(_com.bind("lencol", ""))
	l.append(func() -> Node3D: # com a fita de cetim, que tem material proprio
		var g := PanoDobra.new()
		j.etapas._laco(g)
		return g)
	l.append(func() -> Node3D: return Pia.new())
	for i in l.size():
		var o: Node3D = l[i].call()
		o.set_process(false)
		o.position = Vector3((i % 10 - 4.5) * 7.0, (i / 10 - 3.0) * 7.0, 0)
		e.add_child(o)
		o.set_process(false)
		for x: Node in [o] + o.find_children("*", "GeometryInstance3D", true, false):
			if x is Node3D: x.visible = true
			if x is GPUParticles3D: x.emitting = true
		if i % 5 == 4: await passo(lerpf(0.70, 1.0, float(i) / l.size()))
	j.etapas.relevos()
	alvo = 1.0
	for i in 3: await get_tree().process_frame
	for v: String in Jogo.EST: # e a cozinha inteira: o que so entra no quadro quando a camera vira parava o jogo ali, por mais de um segundo, na primeira vez
		j.vai(v, 0.0)
		await get_tree().process_frame
	for v: Array in [Cartoes.VISTA, [Vector3(-3.2, 12.2, 25.5), Vector3(-3.2, 6.6, -8), 45.0], [Vector3(2.3, 9.6, 12.6), Vector3(2.3, 8.4, -8), 43.0], [Vector3(0.0, 9.4, 14.0), Vector3(-1.0, 7.9, -8), 47.0]]: # a geladeira, a janela de longe, de dia e de noite
		j.olha(v[0], v[1], v[2], 0.0)
		await get_tree().process_frame
	e.queue_free()
static func _com(sombreador: String, peca: String) -> Node3D:
	var m := MeshInstance3D.new()
	m.mesh = Pecas.malha(peca) if peca != "" else Liquido.grade()
	m.material_override = Liquido.mat(sombreador)
	return m
func sai() -> void:
	var t := create_tween()
	t.tween_property(_tela, "modulate:a", 0.0, 0.55).set_trans(Tween.TRANS_SINE)
	t.tween_callback(queue_free)
