class_name Pecas extends RefCounted
## Carrega as pecas do Blender (GLB + texturas do bake) e guarda em cache.
static var _malhas := {}
static var _mats := {}
static func malha(nome: String) -> Mesh:
	if not _malhas.has(nome):
		var c: Node = (load("res://arte/%s.glb" % nome) as PackedScene).instantiate()
		var m: MeshInstance3D = c.find_children("*", "MeshInstance3D", true, false)[0] if not c is MeshInstance3D else c
		_malhas[nome] = m.mesh
		if c.has_meta("forma"): Fisica._cache[m.mesh] = c.get_meta("forma") # feitas na importacao (arte/ao_importar.gd)
		if c.has_meta("pegada"): Contato.imagens[m.mesh] = c.get_meta("pegada")
		c.free()
	return _malhas[nome]
static func esquece(nome: String) -> void: ## quem so aparece noutro dia
	if _malhas.has(nome): Fisica._cache.erase(_malhas[nome]); Contato.imagens.erase(_malhas[nome]); _malhas.erase(nome)
	_mats.erase(nome)
const COMIDA := {"fatia": Color(0.42, 0.20, 0.05), "fatia_furo": Color(0.42, 0.20, 0.05), "estrela": Color(0.42, 0.20, 0.05), "estrela_mordida": Color(0.42, 0.20, 0.05),
	"folha": Color(0.10, 0.22, 0.04), "planta": Color(0.08, 0.18, 0.03), "alface_meia": Color(0.20, 0.34, 0.06), "tomate_meia": Color(0.34, 0.06, 0.02),
	"queijo_meia": Color(0.36, 0.24, 0.05), "queijo_cubo": Color(0.30, 0.24, 0.10), "uva_meia": Color(0.20, 0.03, 0.09), "gomo": Color(0.44, 0.19, 0.02),
	"morango0": Color(0.30, 0.03, 0.02), "morango1": Color(0.30, 0.03, 0.02), "morango2": Color(0.30, 0.03, 0.02), "cabinho": Color(0.24, 0.16, 0.05), "laranja_meia": Color(0.40, 0.18, 0.02), "laranja_vazia": Color(0.34, 0.18, 0.05),
	"broto1": Color(0.22, 0.34, 0.06), "broto2": Color(0.22, 0.34, 0.06), "broto3": Color(0.18, 0.30, 0.05), "algodao": Color(0.20, 0.20, 0.19), "elastico": Color(0.20, 0.06, 0.04), "elasticos": Color(0.22, 0.10, 0.04),
	"pao_rasgo": Color(0.36, 0.27, 0.10), "massa": Color(0.34, 0.28, 0.14), "abobora0": Color(0.42, 0.18, 0.02), "abobora1": Color(0.42, 0.18, 0.02), "abobora2": Color(0.42, 0.18, 0.02), "grao_milho": Color(0.38, 0.26, 0.03), "sabugo": Color(0.26, 0.20, 0.08),
	"kiwi_meia": Color(0.16, 0.28, 0.03), "kiwi_casca": Color(0.14, 0.24, 0.03), "queijo_branco": Color(0.28, 0.26, 0.20), "queijo_mordido": Color(0.28, 0.26, 0.20), "saquinho": Color(0.24, 0.19, 0.09), "luvas": Color(0.05, 0.06, 0.07),
	"amora": Color(0.16, 0.02, 0.10), "pera_miolo": Color(0.26, 0.23, 0.10), "cenoura_mordida": Color(0.42, 0.17, 0.02), "palito_cenoura0": Color(0.42, 0.17, 0.02), "palito_cenoura1": Color(0.42, 0.17, 0.02),
	"maracuja_meia": Color(0.36, 0.24, 0.03), "maracuja_vazio": Color(0.30, 0.24, 0.08), "maracuja_polpa": Color(0.46, 0.24, 0.01), "maracuja_sementes": Color(0.22, 0.10, 0.01),
	"pipoca0": Color(0.34, 0.30, 0.20), "pipoca1": Color(0.34, 0.30, 0.20), "pipoca2": Color(0.34, 0.30, 0.20), "pamonha": Color(0.26, 0.26, 0.09), "palha_da_pamonha": Color(0.28, 0.28, 0.10),
	"fisalis": Color(0.42, 0.22, 0.05), "fisalis_aberta": Color(0.44, 0.20, 0.02), "casquinha_da_fisalis": Color(0.36, 0.20, 0.06), "laranja_rodela": Color(0.42, 0.18, 0.02),
	"saco_pipoca": Color(0.24, 0.16, 0.11), "saco_amassado": Color(0.20, 0.13, 0.09), "camisa_xadrez": Color(0.12, 0.04, 0.03), "lenco": Color(0.04, 0.07, 0.13),
	"melao_bola": Color(0.42, 0.18, 0.03), "melao_meia": Color(0.42, 0.18, 0.03), "melao_tampao": Color(0.42, 0.18, 0.03), "melao_mordido": Color(0.42, 0.18, 0.03), "abacate_meia": Color(0.26, 0.28, 0.05), "abacate_vazio": Color(0.18, 0.24, 0.04), "abacate_colherada": Color(0.28, 0.30, 0.06),
	"biju": Color(0.34, 0.20, 0.05), "biju_quebrado": Color(0.34, 0.20, 0.05), "bolinho_de_arroz": Color(0.30, 0.28, 0.22), "bolinho_sem_alga": Color(0.30, 0.28, 0.22), "arroz_punhado": Color(0.30, 0.28, 0.22), "arroz_monte": Color(0.30, 0.28, 0.22), "alga_resto": Color(0.02, 0.07, 0.02)}
const VIDRO := {"garrafa": 2.35, "caramanhola": 2.35, "vidro_geleia": 1.62, "vidro_mel": 0.86} ## o que deixa ver o que tem dentro -> a altura dele
static func material(nome: String) -> StandardMaterial3D:
	if not _mats.has(nome):
		var s := StandardMaterial3D.new()
		s.albedo_texture = load("res://arte/%s_cor.webp" % nome)
		s.normal_enabled = true
		s.normal_texture = load("res://arte/%s_normal.webp" % nome)
		var o: Texture2D = load("res://arte/%s_orm.webp" % nome)
		s.roughness_texture = o
		s.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		s.metallic_texture = o
		s.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		s.metallic = 1.0
		s.ao_enabled = true
		s.ao_texture = o
		s.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		s.ao_light_affect = 0.2
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if nome.begins_with("polvilho"): # casquinha seca: opaca, dourada e com o craquelado marcado
			s.albedo_color = Color(0.96, 0.82, 0.62) if Jogo.rico() else Color(1.0, 0.91, 0.78)
			s.normal_scale = 1.6; s.ao_light_affect = 0.65
		if nome in ["queijo_branco", "queijo_mordido"]: # marfim, e nao branco: dentro da lancheira clara ele precisa aparecer
			s.albedo_color = Color(1.0, 0.935, 0.76) if Jogo.rico() else Color(1.0, 0.955, 0.83)
			s.normal_scale = 1.8
		if nome in ["trava", "garrafa_tampa"] and Jogo.rico(): s.albedo_color = Color(0.94, 0.60, 0.55) # o tom do computador (AgX) puxa o vermelho para coral
		if COMIDA.has(nome): # a luz entra um pouco na comida: borda macia e contraluz quente
			s.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
			s.backlight_enabled = true; s.backlight = COMIDA[nome]
			s.rim_enabled = true; s.rim = 0.14; s.rim_tint = 0.8
		_mats[nome] = s
	return _mats[nome]
static func criar(nome: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = nome
	m.mesh = malha(nome)
	if VIDRO.has(nome):
		m.material_override = Liquido.mat("vidro", {"t_normal": load("res://arte/%s_normal.webp" % nome), "altura": VIDRO[nome], "limpo": 0.0 if nome in ["garrafa", "caramanhola"] else 1.0})
		m.material_override.render_priority = 2
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif nome.begins_with("maca"): # cada montinho murcha por sua conta
		m.material_override = Liquido.mat("maca", {"t_cor": load("res://arte/%s_cor.webp" % nome), "t_normal": load("res://arte/%s_normal.webp" % nome), "t_orm": load("res://arte/%s_orm.webp" % nome), "murcha": 0.0})
	elif nome == "ovo_meia": # cada metade se gela ou sua por sua conta
		m.material_override = Liquido.mat("ovo", {"t_cor": load("res://arte/%s_cor.webp" % nome), "t_normal": load("res://arte/%s_normal.webp" % nome), "t_orm": load("res://arte/%s_orm.webp" % nome), "frio": 0.0, "suor": 0.0})
	elif nome == "pera": # cada uma se machuca por sua conta
		m.material_override = Liquido.mat("pera", {"t_cor": load("res://arte/pera_cor.webp"), "t_normal": load("res://arte/pera_normal.webp"), "t_orm": load("res://arte/pera_orm.webp"), "machuca": 0.0})
	else: m.material_override = material(nome)
	if nome == "alface_meia": m.set_meta("aabb", AABB(Vector3(-0.90, 0, -1.14), Vector3(1.76, 0.12, 2.28))) # o babado e mole: passa por cima dos vizinhos
	return m
## plastico com cor, sujeira, espuma e agua
static func lavavel(nome: String, meio: Vector2, centro := Vector2.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = nome
	m.mesh = malha(nome)
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/lancheira.gdshader")
	for x: String in ["cor", "normal", "orm"]: s.set_shader_parameter("t_" + x, load("res://arte/%s_%s.webp" % [nome if ResourceLoader.exists("res://arte/%s_cor.webp" % nome) else "pote", x]))
	if ResourceLoader.exists("res://arte/%s_tinta.webp" % nome): s.set_shader_parameter("t_tinta", load("res://arte/%s_tinta.webp" % nome))
	else: s.set_shader_parameter("t_tinta", ImageTexture.create_from_image(Image.create_empty(4, 4, false, Image.FORMAT_RGB8)))
	s.set_shader_parameter("meio", meio)
	s.set_shader_parameter("centro", centro)
	m.material_override = s
	return m
static func placa(tex: Texture2D, tam: Vector2, alfa := true) -> MeshInstance3D: ## adesivo recortado ou folha de papel
	if not alfa: return Papelaria.folha(tam, tex)
	var m := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = tam
	m.mesh = q
	m.material_override = Liquido.mat("adesivo", {"t": tex})
	return m
static func caixa(tam: Vector3, cor: Color, rug := 0.7) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	m.mesh = b
	m.material_override = fosco(cor, rug)
	return m
static func fosco(cor: Color, rug := 0.7) -> StandardMaterial3D:
	var s := StandardMaterial3D.new()
	s.albedo_color = cor
	s.roughness = rug
	return s
static var _farelo: Array[Mesh] = []
static func migalha(t: float, cor: Color) -> MeshInstance3D: ## farelo irregular, nunca um cubo
	if _farelo.is_empty():
		var r := FastNoiseLite.new()
		r.frequency = 0.9
		for k in 3:
			var e := SphereMesh.new()
			e.radius = 0.5; e.height = 1.0; e.radial_segments = 9; e.rings = 5
			var ar := e.get_mesh_arrays()
			var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
			r.seed = k * 17 + 5
			for i in v.size(): v[i] *= Vector3(1.2, 0.72, 0.9) * (0.92 + 0.75 * r.get_noise_3dv(v[i] * 2.4))
			ar[Mesh.ARRAY_VERTEX] = v
			var st := SurfaceTool.new()
			st.create_from_arrays(ar)
			st.generate_normals()
			_farelo.append(st.commit())
	var m := MeshInstance3D.new()
	m.mesh = _farelo[randi() % 3]
	m.scale = Vector3.ONE * t
	m.set_meta("migalha", true)
	var s := StandardMaterial3D.new()
	s.albedo_color = cor.darkened(randf() * 0.14); s.roughness = 0.95
	m.material_override = s
	return m
## fecha uma grade (a + 1) x (b + 1) de pontos ja postos no SurfaceTool
static func tece(st: SurfaceTool, a: int, b: int) -> Mesh:
	for i in a:
		for j in b:
			var q := i * (b + 1) + j
			for x: int in [q, q + 1, q + b + 1, q + 1, q + b + 2, q + b + 1]: st.add_index(x)
	st.generate_normals(); st.generate_tangents()
	return st.commit()
## tira macia ao longo de uma curva: alcas e lacos. lado = para onde vai a largura
static func fita(pts: Array, larg: float, esp: float, lado := Vector3.RIGHT, n := 34) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const V := 18
	var c := Curve3D.new()
	c.up_vector_enabled = false
	for i in pts.size():
		var d: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]) * 0.17
		c.add_point(pts[i], -d, d)
	var l := c.get_baked_length()
	for i in n + 1:
		var o := l * i / n
		var p := c.sample_baked(o, true)
		var dir := (c.sample_baked(minf(o + 0.05, l), true) - c.sample_baked(maxf(o - 0.05, 0.0), true)).normalized()
		var x := (lado - dir * dir.dot(lado)).normalized()
		var y := x.cross(dir)
		for k in V + 1:
			var a := TAU * k / V
			var u := signf(cos(a)) * pow(absf(cos(a)), 0.55) * larg * 0.5
			st.set_uv(Vector2(u, o)); st.set_uv2(Vector2(u / larg + 0.5, larg))
			st.add_vertex(p + x * u + y * signf(sin(a)) * pow(absf(sin(a)), 0.75) * esp * 0.5)
	return tece(st, n, V)
static func limites(n: Node3D) -> AABB:
	if n.has_meta("aabb") and not n is MeshInstance3D: return n.get_meta("aabb") # monte de graos, de cascas: nao tem malha propria, e a mao precisa saber onde ele esta
	var r := AABB()
	var tem := false
	var l: Array = n.find_children("*", "MeshInstance3D", true, false)
	if n is MeshInstance3D: l.append(n)
	for m: MeshInstance3D in l:
		if not m.is_visible_in_tree() or m.mesh == null: continue
		var t := Transform3D.IDENTITY
		var p: Node3D = m
		while p != n: t = p.transform * t; p = p.get_parent()
		var a := t * (m.get_meta("aabb") as AABB if m.has_meta("aabb") else m.mesh.get_aabb())
		r = r.merge(a) if tem else a
		tem = true
	return r
