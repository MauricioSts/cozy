class_name Hud extends CanvasLayer
## Interface de papel: etiqueta de dica, etiqueta "Pronto", cursor do controle, opcoes.
var j: Jogo
var dica := PanelContainer.new()
var _txt := Label.new()
var pronto := Button.new()
var desfaz := Button.new()
var clicou := false
var gela := Button.new() ## olhar os cartoes na geladeira
var quer_geladeira := false
var _fala := PanelContainer.new()
var _fala_x := Label.new()
var _fala_t: Tween
var _menu := PanelContainer.new()
var _leg := Label.new()
var _leg_t: Tween
var _lem := PanelContainer.new()
var _lem_x := Label.new()
var _lem_t: Tween
var _cur := Sprite2D.new()
var _escuro := ColorRect.new()
var _fonte: FontVariation
var _chave := ""
func _init(jogo: Jogo) -> void: j = jogo
func _papel(c: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(10)
	s.shadow_color = Color(0.2, 0.1, 0.03, 0.35); s.shadow_size = 7; s.shadow_offset = Vector2(2, 4)
	s.content_margin_left = 18; s.content_margin_right = 18; s.content_margin_top = 7; s.content_margin_bottom = 7
	return s
func _ready() -> void:
	_fonte = FontVariation.new()
	_fonte.base_font = load("res://fontes/Baloo2.ttf")
	_fonte.variation_opentype = {"wght": 600}
	var th := Theme.new()
	th.default_font = _fonte
	var k := 1.35 if Salvo.op("texto") > 1.0 else 1.0
	th.default_font_size = int(21 * k)
	var ink := Color(0.29, 0.17, 0.09)
	th.set_color("font_color", "Label", ink)
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		th.set_color(c, "Button", ink); th.set_color(c, "CheckButton", ink)
	th.set_stylebox("normal", "Button", _papel(Color(1, 0.965, 0.89)))
	th.set_stylebox("hover", "Button", _papel(Color(1, 0.99, 0.95)))
	th.set_stylebox("pressed", "Button", _papel(Color(0.98, 0.90, 0.72)))
	var raiz := Control.new()
	raiz.theme = th
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_escuro.color = Color(0.10, 0.07, 0.10, 0.0)
	_escuro.set_anchors_preset(Control.PRESET_FULL_RECT); _escuro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_escuro)
	add_child(raiz)
	dica.add_theme_stylebox_override("panel", _papel(Color(1, 0.90, 0.55)))
	dica.add_child(_txt)
	dica.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dica.rotation = -0.012
	dica.position = Vector2(22, 20)
	dica.modulate.a = 0
	raiz.add_child(dica)
	pronto.text = tr("PRONTO"); pronto.visible = false
	pronto.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 26)
	pronto.grow_horizontal = Control.GROW_DIRECTION_BEGIN; pronto.grow_vertical = Control.GROW_DIRECTION_BEGIN
	pronto.add_theme_font_size_override("font_size", int(26 * k))
	pronto.add_theme_stylebox_override("normal", _papel(Color(0.86, 0.36, 0.28))); pronto.add_theme_stylebox_override("hover", _papel(Color(0.92, 0.42, 0.33)))
	for c: String in ["font_color", "font_hover_color", "font_pressed_color"]: pronto.add_theme_color_override(c, Color(1, 0.97, 0.9))
	pronto.pressed.connect(func() -> void: clicou = true)
	raiz.add_child(pronto)
	desfaz.text = tr("DESFAZ_CORTE"); desfaz.visible = false
	desfaz.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 26)
	desfaz.grow_vertical = Control.GROW_DIRECTION_BEGIN
	desfaz.pressed.connect(func() -> void: j.mao.desfaz = true; j.etapas.pediu_desfazer = true)
	raiz.add_child(desfaz)
	var op := Button.new()
	op.text = "···"; op.tooltip_text = tr("OPCOES")
	op.size_flags_horizontal = Control.SIZE_SHRINK_END; op.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	op.pressed.connect(func() -> void: _menu.visible = not _menu.visible)
	gela.icon = load("res://arte/icone_geladeira.png"); gela.expand_icon = true; gela.custom_minimum_size = Vector2(62, 62) * k
	gela.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gela.tooltip_text = tr("VER_GELADEIRA"); gela.visible = false
	for c: String in ["normal", "hover", "pressed"]:
		var s := (th.get_stylebox(c, "Button") as StyleBoxFlat).duplicate() as StyleBoxFlat
		s.set_content_margin_all(5)
		gela.add_theme_stylebox_override(c, s)
	gela.pressed.connect(func() -> void: quer_geladeira = true)
	var canto := VBoxContainer.new() # opcoes e, logo abaixo, a geladeira
	canto.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 18)
	canto.grow_horizontal = Control.GROW_DIRECTION_BEGIN; canto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canto.add_theme_constant_override("separation", 14)
	canto.add_child(op); canto.add_child(gela)
	gela.size_flags_horizontal = Control.SIZE_SHRINK_END
	raiz.add_child(canto)
	var pe := VBoxContainer.new() # legenda de som em cima, lembranca embaixo
	pe.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 22)
	pe.grow_horizontal = Control.GROW_DIRECTION_BOTH; pe.grow_vertical = Control.GROW_DIRECTION_BEGIN
	pe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(pe)
	_leg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _leg.modulate.a = 0.0
	_leg.add_theme_color_override("font_outline_color", Color(1, 0.97, 0.9)); _leg.add_theme_constant_override("outline_size", 8)
	pe.add_child(_leg)
	var fl := FontVariation.new() # levemente inclinada: e um pensamento, nao uma instrucao
	fl.base_font = _fonte.base_font; fl.variation_opentype = {"wght": 500}; fl.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.14, 1), Vector2.ZERO)
	_lem_x.add_theme_font_override("font", fl)
	_lem.add_theme_stylebox_override("panel", _papel(Color(1, 0.975, 0.91)))
	_lem.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; _lem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lem.visible = false; _lem.modulate.a = 0.0
	_lem.add_child(_lem_x)
	pe.add_child(_lem)
	_fala.add_theme_stylebox_override("panel", _papel(Color(1, 0.985, 0.945))) # o que ela ditou para o cartao: maior que um pensamento, entre aspas
	_fala.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 30)
	_fala.grow_horizontal = Control.GROW_DIRECTION_BOTH; _fala.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_fala.mouse_filter = Control.MOUSE_FILTER_IGNORE; _fala.modulate.a = 0.0; _fala.rotation = 0.006
	_fala_x.add_theme_font_size_override("font_size", int(29 * k)); _fala_x.add_theme_color_override("font_color", Color(0.20, 0.30, 0.46))
	_fala_x.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _fala_x.add_theme_constant_override("line_spacing", -6)
	_fala.add_child(_fala_x)
	raiz.add_child(_fala)
	Som.legenda.connect(func(n: String) -> void:
		if not Salvo.op("legendas"): return
		var chave := "SOM_" + n.to_upper()
		var x := tr(chave)
		if x == chave: return # som pequeno demais para virar legenda
		_leg.text = "[ %s ]" % x
		_leg.modulate.a = 1.0
		if _leg_t: _leg_t.kill() # uma legenda por vez: a nova nao apaga com o tempo da antiga
		_leg_t = create_tween()
		_leg_t.tween_property(_leg, "modulate:a", 0.0, 0.8).set_delay(1.4))
	_monta_menu(raiz)
	_cur.texture = load("res://arte/cursor.png")
	_cur.visible = false; _cur.offset = Vector2(14, 14)
	raiz.add_child(_cur)
	for b in raiz.find_children("*", "Button", true, false): (b as Button).focus_mode = Control.FOCUS_NONE
func _monta_menu(r: Control) -> void:
	_menu.add_theme_stylebox_override("panel", _papel(Color(1, 0.965, 0.89)))
	_menu.visible = false
	_menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_menu.grow_horizontal = Control.GROW_DIRECTION_BOTH; _menu.grow_vertical = Control.GROW_DIRECTION_BOTH
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 430
	_menu.add_child(v)
	for k: String in ["efeitos", "musica", "ambiente"]:
		var h := HBoxContainer.new()
		var l := Label.new()
		l.text = tr(k.to_upper()); l.custom_minimum_size.x = 140
		var s := HSlider.new()
		s.max_value = 1.0; s.step = 0.05; s.value = Salvo.op(k); s.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.size_flags_vertical = Control.SIZE_SHRINK_CENTER; s.custom_minimum_size.y = 34
		s.value_changed.connect(func(x: float) -> void: Salvo.muda(k, x))
		h.add_child(l); h.add_child(s); v.add_child(h)
	for k: String in ["asmr", "clicar", "reduzir", "leve", "legendas"]:
		var c := CheckButton.new()
		c.text = tr(k.to_upper()); c.button_pressed = Salvo.op(k)
		c.toggled.connect(func(x: bool) -> void: Salvo.muda(k, x); j.qualidade())
		v.add_child(c)
	var t := CheckButton.new()
	t.text = tr("TEXTO"); t.button_pressed = Salvo.op("texto") > 1.0
	t.toggled.connect(func(x: bool) -> void: Salvo.muda("texto", 1.35 if x else 1.0); recarrega())
	v.add_child(t)
	for x: Array in [["LINGUA", func() -> void: Salvo.muda("lingua", "en" if TranslationServer.get_locale().begins_with("pt") else "pt_BR"); TranslationServer.set_locale(Salvo.op("lingua")); recarrega()], ["DIAS", func() -> void: _menu.visible = false; escolhe_dia()], ["RECOMECA", func() -> void: Salvo.zera_fase(); recarrega()], ["VOLTAR", func() -> void: _menu.visible = false]]:
		var b := Button.new()
		b.text = tr(x[0]); b.pressed.connect(x[1])
		v.add_child(b)
	r.add_child(_menu)
## um pensamento sobre ela, no papel claro embaixo. Nunca e instrucao: as instrucoes ficam no papel amarelo
func lembra(chave: String) -> void:
	var x := tr(chave)
	if x == chave: return
	if _lem_t: _lem_t.kill()
	_lem_x.text = x
	_lem.visible = true
	_lem_t = create_tween()
	_lem_t.tween_property(_lem, "modulate:a", 1.0, 0.25)
	_lem_t.tween_property(_lem, "modulate:a", 0.0, 0.6).set_delay(2.4 + x.length() * 0.05)
	_lem_t.tween_callback(_lem.hide)
## fala da filha. Fica ate a proxima; vazia, some
func fala(chave: String) -> void:
	if _fala_t: _fala_t.kill()
	_fala_t = create_tween()
	if chave == "": _fala_t.tween_property(_fala, "modulate:a", 0.0, 0.25); return
	if _fala.modulate.a > 0.02: _fala_t.tween_property(_fala, "modulate:a", 0.0, 0.12)
	_fala_t.tween_callback(func() -> void:
		var x := "“%s”" % tr(chave)
		if _fonte.get_string_size(x, HORIZONTAL_ALIGNMENT_LEFT, -1, _fala_x.get_theme_font_size("font_size")).x > 620.0: # em duas linhas: na frase, ou no espaco mais perto do meio
			var c := x.find(". ") + 1
			if c <= 0 or absi(c - x.length() / 2) > x.length() * 0.28:
				var a := x.rfind(" ", x.length() / 2)
				var b := x.find(" ", x.length() / 2)
				c = a if b < 0 or x.length() / 2 - a < b - x.length() / 2 else b
			x = x.left(c) + "\n" + x.substr(c + 1)
		_fala_x.text = x
		_fala.reset_size())
	_fala_t.tween_property(_fala, "modulate:a", 1.0, 0.25)
func recarrega() -> void: j.get_tree().reload_current_scene()
func chama(b: Button) -> void: ## o botao que resolve da uns pulinhos
	if Salvo.op("reduzir"): return
	b.pivot_offset = b.size * 0.5
	var t := create_tween().set_loops(3).set_trans(Tween.TRANS_SINE)
	t.tween_property(b, "scale", Vector2.ONE * 1.12, 0.22)
	t.tween_property(b, "scale", Vector2.ONE, 0.30)
func riscos(p: Vector3) -> void: dica.get_parent().add_child(Riscos.new(j.na_tela(p))) ## tres tracos marcam o clique
func faiscas(p: Vector3, quantas := 3) -> void: dica.get_parent().add_child(Faiscas.new(j.na_tela(p), quantas))
var _itens: Array = []
func mostra(chave: String, itens: Array = []) -> void: ## itens = nomes que entram no lugar do %s
	if chave == _chave and itens == _itens: return
	_chave = chave; _itens = itens
	var t := create_tween()
	t.tween_property(dica, "modulate:a", 0.0, 0.15)
	if chave == "": return
	t.tween_callback(func() -> void: _txt.text = tr(chave) if itens.is_empty() else tr(chave) % ", ".join(itens.map(func(x: String) -> String: return tr(x))); dica.reset_size())
	t.tween_property(dica, "modulate:a", 1.0, 0.25)
var _dias: PanelContainer
var _noite: PanelContainer
func _folha(titulo_: String) -> VBoxContainer: ## um papel claro no pe da tela, com um titulo; devolve onde por o resto
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _papel(Color(1, 0.965, 0.89)))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	var t := Label.new()
	t.text = titulo_; t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	return v
func _abre_folha(v: VBoxContainer) -> PanelContainer:
	var p := v.get_parent() as PanelContainer
	dica.get_parent().add_child(p)
	if _lem_t: _lem_t.kill()
	_lem.hide()
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 34)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH; p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	return p
func _botao(chave: String, ao_tocar: Callable) -> Button:
	var b := Button.new()
	b.text = tr(chave); b.focus_mode = Control.FOCUS_NONE; b.pressed.connect(ao_tocar)
	return b
## o fim do dia: as estrelas de hoje e ate amanha. O dia seguinte e a lancheira dele vem sozinhos; quem quiser outro acha em "Escolher o dia"
func boa_noite() -> void:
	var f := int(j.fase.id)
	var a := Salvo.amanha(f)
	var v := _folha(tr("LEMBRANCA") % tr("DIA_%d" % a) if Salvo.ja_viveu(a) else tr("OUTRA"))
	var n := Salvo.estrelas(j.cartoes.qual()).size()
	v.add_child(_estrelas(n))
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	var vai := [0, ""] # dia e lancheira; sem lancheira, a que vier
	if n < 3: h.add_child(_botao("DE_NOVO", func() -> void: vai[1] = Salvo.caixa(f, j.arg.get("lancheira", "")); vai[0] = f))
	h.add_child(_botao("ATE_AMANHA", func() -> void: vai[0] = a))
	_noite = _abre_folha(v)
	while vai[0] == 0: await get_tree().process_frame
	Salvo.amanhece(vai[0], vai[1])
	recarrega()
## todos os dias e as lancheiras de cada um, com as estrelas que ja ganharam: para quem quer voltar a um deles
func escolhe_dia() -> void:
	if _dias: return
	var ls: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/lancheiras.json"))
	var v := _folha(tr("DIAS"))
	var abas := HBoxContainer.new()
	abas.alignment = BoxContainer.ALIGNMENT_CENTER; abas.add_theme_constant_override("separation", 14)
	v.add_child(abas)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	var r := [0, ""] # dia, lancheira
	var abre := func(f: int) -> void:
		r[0] = f
		for b: Button in abas.get_children(): b.modulate.a = 1.0 if b.get_meta("dia") == f else 0.55
		for x in h.get_children(): h.remove_child(x); x.queue_free()
		for n: String in Salvo.lancheiras(f): h.add_child(_opcao(ls[n], Salvo.estrelas(Salvo.chave(n, f)).size(), func() -> void: r[1] = n))
	for f in range(1, Salvo.FASES + 1):
		var b := _botao("DIA_%d" % f, func() -> void: abre.call(f))
		b.set_meta("dia", f)
		abas.add_child(b)
	abre.call(int(j.fase.id))
	var sai := [false]
	v.add_child(_botao("VOLTAR", func() -> void: sai[0] = true))
	if _noite: _noite.hide()
	_dias = _abre_folha(v)
	while r[1] == "" and not sai[0]: await get_tree().process_frame
	if r[1] != "" and int(Salvo.dados.etapa) in range(1, 12): # ha um dia pela metade: trocar joga fora
		for x: Control in [abas, h]: x.visible = false
		(v.get_child(0) as Label).text = tr("TROCA_DIA")
		var ok := [false]
		var b := _botao("TROCAR", func() -> void: ok[0] = true)
		v.add_child(b); v.move_child(b, 1)
		while not ok[0] and not sai[0]: await get_tree().process_frame
	_dias.queue_free(); _dias = null
	if sai[0]:
		if _noite: _noite.show()
		return
	Salvo.amanhece(r[0], r[1])
	recarrega()
func _opcao(l: Dictionary, ganhas: int, ao_tocar: Callable) -> Control: ## a lancheira e, embaixo, as estrelas que ela ja ganhou com esta
	var b := Button.new()
	b.custom_minimum_size = Vector2(196, 168); b.focus_mode = Control.FOCUS_NONE
	b.text = tr(l.nome); b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP; b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.icon = _mini(l.compartimentos)
	b.pressed.connect(ao_tocar)
	var co := VBoxContainer.new()
	co.add_theme_constant_override("separation", 4)
	co.add_child(b)
	co.add_child(_estrelas(ganhas))
	return co
func _estrelas(ganhas: int) -> HBoxContainer:
	var es := HBoxContainer.new()
	es.alignment = BoxContainer.ALIGNMENT_CENTER; es.add_theme_constant_override("separation", 2)
	for i in 3:
		var e := TextureRect.new()
		e.texture = load("res://arte/%s.png" % ("ad_estrela" if i < ganhas else "estrela_lapis"))
		e.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; e.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		e.custom_minimum_size = Vector2(46, 46)
		es.add_child(e)
	return es
func _mini(comps: Array) -> ImageTexture: ## desenho das divisorias
	var im := Image.create_empty(152, 112, false, Image.FORMAT_RGBA8)
	im.fill_rect(Rect2i(0, 0, 152, 112), Color(0.40, 0.70, 0.64))
	for c: Dictionary in comps:
		var w: float = c.colunas * 0.6 * 20.0
		var a: float = c.linhas * 0.6 * 20.0
		im.fill_rect(Rect2i(int(76 + c.x * 20 - w / 2), int(56 + c.z * 20 - a / 2), int(w), int(a)), Color(0.99, 0.95, 0.86))
	return ImageTexture.create_from_image(im)
var _tit: Label
func titulo(v: bool) -> void: ## o nome do jogo, sobre a cozinha, na abertura
	if v and _tit == null:
		_tit = Label.new()
		_tit.text = tr("TITULO")
		var f := FontVariation.new()
		f.base_font = _fonte.base_font; f.variation_opentype = {"wght": 800}; f.spacing_glyph = 2
		_tit.add_theme_font_override("font", f)
		_tit.add_theme_font_size_override("font_size", 118)
		_tit.add_theme_color_override("font_color", Color(1.0, 0.975, 0.91))
		_tit.add_theme_color_override("font_outline_color", Color(0.36, 0.20, 0.11)); _tit.add_theme_constant_override("outline_size", 26)
		_tit.add_theme_color_override("font_shadow_color", Color(0.20, 0.09, 0.03, 0.40)); _tit.add_theme_constant_override("shadow_offset_y", 9); _tit.add_theme_constant_override("shadow_outline_size", 26)
		_tit.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _tit.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_tit.set_anchors_preset(Control.PRESET_TOP_WIDE); _tit.offset_top = 10; _tit.offset_bottom = 176; _tit.offset_right = -96 # um pouco a esquerda: o fio da luminaria nao encosta no nome
		dica.get_parent().add_child(_tit)
		_tit.modulate.a = 0.0
	if _tit == null: return
	var t := create_tween()
	t.tween_property(_tit, "modulate:a", 1.0 if v else 0.0, 0.8 if v else 0.45)
	if not v: t.tween_callback(func() -> void: _tit.queue_free(); _tit = null)
func escurece(a: float, s: float) -> void: create_tween().tween_property(_escuro, "color:a", a, s)
func ocupado() -> bool: ## o toque em um botao nao pode pegar o que esta atras dele
	if _menu.visible or _dias: return true
	if j.mao.controle or j.mao.robo: return false
	return get_viewport().gui_get_hovered_control() is BaseButton
func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"): _menu.visible = not _menu.visible
	if e is InputEventJoypadButton and e.pressed:
		if e.button_index == JOY_BUTTON_START: _menu.visible = not _menu.visible
		if e.button_index == JOY_BUTTON_Y and pronto.visible: clicou = true
		if e.button_index == JOY_BUTTON_BACK and gela.visible: quer_geladeira = true
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_G and gela.visible: quer_geladeira = true
	if OS.is_debug_build() and e is InputEventKey and e.pressed and e.keycode >= KEY_F1 and e.keycode <= KEY_F12:
		Salvo.dados.etapa = e.keycode - KEY_F1
		recarrega()
func _process(_dt: float) -> void:
	_cur.visible = j.mao.controle or j.mao.robo
	_cur.position = j.mao.pos
	_cur.scale = Vector2.ONE * (0.86 if j.mao.segura else 1.0)
	if not pronto.visible: clicou = false
	if not gela.visible: quer_geladeira = false
