class_name Jogo extends Node3D
## Monta a cozinha, conduz as 12 etapas e guarda o estado da fase.
const INCL := Vector3(0, 21.5, 9.5)
const EST := {"abrir": [Vector3(0, 0, 0.2), 23.0], "preparo": [Vector3(-7.3, 0, 0.3), 22.5], "balcao": [Vector3(-3.2, 0, 0.3), 25.5], "enfeite": [Vector3(-3.7, 0, 0.2), 25.6],
	"mochila": [Vector3(14.6, 0, 0.4), 26.0], "sobras": [Vector3(-2.2, 0, 0.3), 23.0], "pia": [Vector3(-36.6, 0, 0.2), 25.0], "escorre": [Vector3(-23.5, 0, 0.2), 25.0]}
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
var mochila: Mochila
var brinq: Array[Node3D] = []
var desenho_parede: MeshInstance3D
var etapas: Etapas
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
	fase = JSON.parse_string(FileAccess.get_file_as_string("res://data/fases/fase_01.json"))
	lancheira = JSON.parse_string(FileAccess.get_file_as_string("res://data/lancheiras.json"))[arg.get("lancheira", Salvo.dados.get("lancheira", "tres"))]
	fase["compartimentos"] = lancheira.compartimentos
	alim = JSON.parse_string(FileAccess.get_file_as_string("res://data/alimentos.json"))
	add_child(mao); add_child(cam)
	mao.cam = cam
	cam.near = 0.5; cam.far = 90.0
	_luz(); _cozinha(); _lancheira()
	hud = Hud.new(self)
	add_child(hud)
	etapas = Etapas.new(self)
	add_child(etapas)
	vai("abrir", 0.0)
	hora(0.10)
	if arg.has("robo"):
		var r: Node = load("res://testes/robo.gd").new(self)
		add_child(r)
	if arg.has("luz"):
		var q := (arg.luz as String).split(",")
		if q.size() > 3: amb.environment.tonemap_mode = int(q[3]) as Environment.ToneMapper
		if q.size() > 4: amb.environment.adjustment_saturation = float(q[4])
		amb.environment.ambient_light_energy = float(q[0]); sol.light_energy = float(q[1]); amb.environment.tonemap_exposure = float(q[2])
	etapas.comeca(int(arg.get("etapa", Salvo.dados.etapa if not arg.has("robo") else 0)))
func _luz() -> void:
	var e := Environment.new()
	var sk := Sky.new()
	var p := PanoramaSkyMaterial.new()
	p.panorama = load("res://arte/luz_sala.hdr")
	sk.sky_material = p
	sk.radiance_size = Sky.RADIANCE_SIZE_128
	e.sky = sk
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.55, 0.42, 0.30)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.ambient_light_energy = 0.36
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	e.tonemap_exposure = 0.68
	e.adjustment_enabled = true
	e.adjustment_saturation = 0.97
	e.adjustment_contrast = 1.02
	amb = WorldEnvironment.new()
	amb.environment = e
	add_child(amb)
	sol.light_energy = 1.5
	sol.light_color = Color(1.0, 0.92, 0.84)
	sol.shadow_enabled = true
	sol.shadow_opacity = 0.80
	sol.shadow_blur = 2.2
	sol.light_angular_distance = 1.5
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sol.directional_shadow_max_distance = 46.0
	sol.shadow_bias = 0.04
	sol.shadow_normal_bias = 1.4
	sol.rotation = Vector3(-0.98, -0.62, 0)
	add_child(sol)
## 0 = manha, 0.55 = meio da tarde, 0.8 = por do sol, 1 = noite
func hora(h: float) -> void:
	ceu.set_shader_parameter("hora", h)
	sol.rotation = Vector3(lerpf(-0.95, -0.62, clampf(h, 0, 1)), lerpf(-0.62, 0.85, h), 0)
	var c := Color(1.0, 0.92, 0.84).lerp(Color(1.0, 0.95, 0.91), clampf(h / 0.4, 0, 1)).lerp(Color(1.0, 0.78, 0.62), smoothstep(0.5, 0.82, h)).lerp(Color(0.45, 0.52, 0.85), smoothstep(0.84, 1.0, h))
	sol.light_color = c
	sol.light_energy = 0.80 - 0.55 * smoothstep(0.82, 1.0, h)
	amb.environment.ambient_light_energy = 0.36 - 0.18 * smoothstep(0.7, 1.0, h)
func _cozinha() -> void:
	var mad := StandardMaterial3D.new()
	mad.albedo_texture = load("res://arte/madeira.webp")
	mad.albedo_color = Color(0.90, 0.87, 0.84)
	mad.roughness = 0.5
	mad.uv1_triplanar = true
	mad.uv1_world_triplanar = true
	mad.uv1_scale = Vector3(1.0 / 36.0, 1.0, 1.0 / 14.5)
	mad.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	for r: Array in [[-29.9, 34.0, -8.0, 10.0], [-58.0, -42.1, -8.0, 10.0], [-42.1, -29.9, -8.0, -4.4], [-42.1, -29.9, 4.4, 10.0]]:
		var t := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(r[1] - r[0], 0.8, r[3] - r[2])
		t.mesh = b
		t.material_override = mad
		t.position = Vector3((r[0] + r[1]) / 2, -0.4, (r[2] + r[3]) / 2)
		add_child(t)
	var az := StandardMaterial3D.new()
	az.albedo_texture = load("res://arte/azulejo.webp")
	az.roughness = 0.22
	az.uv1_triplanar = true; az.uv1_world_triplanar = true
	az.uv1_scale = Vector3.ONE / 7.0
	var j := JANELA
	var jw := 8.2
	var jh := 5.0
	for r: Array in [[-58.0, j.x - jw, 0.0, 22.0], [j.x + jw, 34.0, 0.0, 22.0], [j.x - jw, j.x + jw, 0.0, j.y - jh], [j.x - jw, j.x + jw, j.y + jh, 22.0]]:
		var w := Pecas.caixa(Vector3(r[1] - r[0], r[3] - r[2], 0.4), Color.WHITE)
		w.material_override = az
		w.position = Vector3((r[0] + r[1]) / 2, (r[2] + r[3]) / 2, -8.2)
		add_child(w)
	# janela
	var v := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(jw * 2.3, jw * 2.3 * 8.0 / 14.0)
	v.mesh = q
	ceu = ShaderMaterial.new()
	ceu.shader = load("res://shaders/ceu.gdshader")
	ceu.set_shader_parameter("paisagem", load("res://arte/paisagem.png"))
	v.material_override = ceu
	v.position = j + Vector3(0, 0.2, -2.0)
	add_child(v)
	var br := Color(0.95, 0.92, 0.85)
	for f: Array in [[Vector3(jw * 2 + 0.9, 0.5, 0.7), Vector3(0, jh, 0)], [Vector3(jw * 2 + 1.6, 0.45, 1.5), Vector3(0, -jh, 0.4)], [Vector3(0.5, jh * 2, 0.7), Vector3(-jw, 0, 0)], [Vector3(0.5, jh * 2, 0.7), Vector3(jw, 0, 0)], [Vector3(0.28, jh * 2, 0.4), Vector3.ZERO], [Vector3(jw * 2, 0.22, 0.35), Vector3(0, 1.6, 0)]]:
		var m := Pecas.caixa(f[0], br, 0.5)
		m.position = j + f[1]
		add_child(m)
	# cortinas
	for l: float in [-1.0, 1.0]:
		var c := MeshInstance3D.new()
		c.mesh = _cortina()
		var cs := ShaderMaterial.new()
		cs.shader = load("res://shaders/tecido.gdshader")
		cs.set_shader_parameter("cor", Color(0.97, 0.90, 0.78)); cs.set_shader_parameter("trama", 80.0); cs.set_shader_parameter("dentro", Color(0.90, 0.83, 0.71))
		c.material_override = cs
		c.position = j + Vector3(l * (jw - 0.6), jh + 0.4, 0.7)
		c.rotation.y = 0.0 if l > 0 else PI
		add_child(c)
	var pl := Pecas.criar("planta")
	pl.position = Vector3(5.6, j.y - jh + 0.25, -7.3)
	add_child(pl)
	var pl2 := Pecas.criar("planta")
	pl2.position = Vector3(6.4, 0, -5.4); pl2.scale = Vector3.ONE * 0.95; pl2.rotation.y = 1.0
	add_child(pl2)
	brinq.append(pl2)
	pl2.set_meta("som", "folha")
	var rd := Pecas.criar("radio")
	rd.position = Vector3(-15.9, 0, -5.9); rd.rotation.y = 0.25
	add_child(rd)
	brinq.append(rd)
	rd.set_meta("som", "interruptor")
	# lateral da geladeira com imas e calendario
	var g := Pecas.caixa(Vector3(9.0, 15.0, 1.6), Color(0.93, 0.93, 0.90), 0.3)
	g.position = Vector3(-13.6, 7.5, -7.6)
	add_child(g)
	g.name = "geladeira"
	var cal := Pecas.caixa(Vector3(2.5, 3.0, 0.08), Color(0.99, 0.97, 0.92))
	cal.position = Vector3(-15.8, 9.6, -6.75)
	add_child(cal)
	var fx := Pecas.caixa(Vector3(2.5, 0.65, 0.1), Color(0.86, 0.33, 0.27))
	fx.position = Vector3(-15.8, 10.8, -6.72)
	add_child(fx)
	for i in 28:
		var d := Pecas.caixa(Vector3(0.22, 0.18, 0.03), Color(0.86, 0.33, 0.27) if i == 4 else Color(0.78, 0.74, 0.66))
		d.position = Vector3(-15.8 + (i % 7 - 3) * 0.32, 10.1 - (i / 7) * 0.48, -6.70)
		add_child(d)
	desenho_parede = Pecas.placa(load("res://arte/desenho_menina.png"), Vector2(4.0, 3.04), false)
	desenho_parede.rotation.x = PI / 2
	desenho_parede.position = Vector3(-12.2, 9.4, -6.74)
	desenho_parede.visible = false
	add_child(desenho_parede)
	for x: Array in [["ad_caju", Vector3(-15.2, 7.0, -6.7), 1.1], ["ad_peixe", Vector3(-11.0, 6.2, -6.7), 1.2]]:
		var i := Pecas.placa(load("res://arte/%s.png" % x[0]), Vector2(x[2], x[2]))
		i.rotation.x = PI / 2; i.position = x[1]
		add_child(i)
	# batente com a altura riscada
	var bt := Pecas.caixa(Vector3(1.3, 22, 0.9), Color(0.93, 0.88, 0.78))
	bt.position = Vector3(12.6, 11, -7.6)
	add_child(bt)
	for i in 3:
		var r := Pecas.caixa(Vector3(0.5, 0.05, 0.02), Color(0.35, 0.42, 0.62))
		r.position = Vector3(12.4, 4.6 + i * 0.75, -7.13)
		add_child(r)
	var pia := Pecas.criar("cuba")
	pia.position = Vector3(-36.0, 0, 0)
	add_child(pia)
	var esc := Pecas.criar("escorredor")
	esc.position = Vector3(-23.5, 0, 0.6)
	esc.name = "escorredor"
	add_child(esc)
	mochila = Mochila.new()
	mochila.position = Vector3(16.4, 0, -0.4)
	add_child(mochila)
func _cortina() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 41:
		for k in 9:
			var x := float(i) / 40.0
			var y := float(k) / 8.0
			st.set_uv(Vector2(x, y)); st.set_color(Color.WHITE * (0.86 + 0.14 * sin(x * 38.0)))
			st.add_vertex(Vector3((x - 0.35) * 3.0 * (1.0 + 0.2 * y), -y * 7.6, 0.22 * sin(x * 38.0) * (0.6 + 0.4 * y)))
	for i in 40:
		for k in 8:
			var q := i * 9 + k
			for x: int in [q, q + 1, q + 9, q + 1, q + 10, q + 9]: st.add_index(x)
	st.generate_normals()
	return st.commit()
func _lancheira() -> void:
	add_child(cx)
	base = Pecas.lavavel(lancheira.peca, Vector2(4.0, 3.1))
	cx.add_child(base)
	tampa.position = Vector3(0, 1.17, -2.9)
	cx.add_child(tampa)
	tampa_m = Pecas.lavavel("tampa", Vector2(4.0, 3.1), Vector2(0, 2.9))
	tampa.add_child(tampa_m)
	(tampa_m.material_override as ShaderMaterial).set_shader_parameter("so_dentro", 1.0)
	adesivos.position = Vector3(0, 0.50, 2.9)
	tampa.add_child(adesivos)
	for x: float in [-2.0, 2.0]:
		var t := Node3D.new()
		t.position = Vector3(x, 0.42, 2.96)
		t.add_child(Pecas.criar("trava"))
		cx.add_child(t)
		travas.append(t)
	pinta(int(Salvo.dados.cor))
	for a: Array in Salvo.dados.adesivos: poe_adesivo(a[0], Vector2(a[1], a[2]), a[3])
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
func vai(e: String, s := 1.1) -> void: olha(EST[e][0] + INCL, EST[e][0], EST[e][1], s)
func olha(de: Vector3, para: Vector3, fov: float, s := 1.1) -> void:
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
func balanca(q := 0.03) -> void:
	if Salvo.op("reduzir"): return
	var t := create_tween()
	t.tween_property(cx, "rotation:x", q, 0.05)
	t.tween_property(cx, "rotation:x", -q * 0.4, 0.09)
	t.tween_property(cx, "rotation:x", 0.0, 0.14)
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
	var l := Pecas.limites(n).grow(folga)
	var inv := n.global_transform.affine_inverse()
	var o := cam.project_ray_origin(mao.pos)
	var d := cam.project_ray_normal(mao.pos)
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
func brinca() -> void:
	var b := escolhe(brinq)
	if b:
		Som.toca(b.get_meta("som"), 1.0)
		quica(b, 0.06)
		if b.name.begins_with("radio"): Som.radio = not Som.radio; if not Som.radio: Som._mus.stop()
	else: Som.toca("madeira", 0.35, 1.2)
func _process(dt: float) -> void:
	mao.atualiza(dt)
	if guia.has("segue") and is_instance_valid(guia.no): guia["de"] = etapas.meio_de(guia.no)
	var im: Array[Vector2] = []
	if guia.has("de"): im.append(na_tela(guia.de))
	if guia.has("para"): im.append(na_tela(guia.para))
	mao.imas = im
	if mao.parada > 40.0 and guia.has("no") and is_instance_valid(guia.no):
		mao.parada = 32.0
		quica(guia.no, 0.10)
	etapas.quadro.emit(dt)
	mao.fim_quadro()
