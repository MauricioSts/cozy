class_name Contato extends MultiMeshInstance3D
## Sombra de contato de tudo o que esta sobre o balcao. Custa um desenho so, vale em qualquer placa e no navegador
## (que nao tem oclusao ambiente) e segue a silhueta da peca, nunca um quadrado.
const N := 72
const BARRA := 1 ## camada do que e comprido e feito de varias pecas: uma sombra so para o conjunto
const BOLA := 2 ## e do que e redondo por baixo: escuro onde encosta, macio na beirada. No no, o meta "barra" vale "bola"
static var imagens := {} ## malha -> desenho feito na importacao
static var _camada := {} ## malha -> posicao em _tex
static var _tex: Texture2DArray
var j: Jogo
var soltos: Array[Node3D] = [] ## o que nao tem corpo mas tambem pesa no balcao
var _v := {} ## no -> {malha, camada, meia, meio, ant, sup}
func _init(jogo: Jogo) -> void:
	j = jogo
	if _camada.size() != imagens.size() or not _camada.has_all(imagens.keys()): _junta() # outra lancheira ou outro dia, outras pegadas
	var q := PlaneMesh.new()
	q.size = Vector2(2, 2)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = q; multimesh.instance_count = N; multimesh.visible_instance_count = 0
	material_override = Liquido.mat("contato", {"pegadas": _tex})
	material_override.render_priority = -20
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-70, -6, -30), Vector3(140, 40, 60))
	set_meta("sem_corpo", true)
	process_priority = 20
static func _junta() -> void:
	var l: Array[Image] = [_redonda(), _barra(), _bola()]
	_camada.clear()
	for m: Mesh in imagens: _camada[m] = l.size(); l.append(imagens[m])
	_tex = Texture2DArray.new()
	_tex.create_from_images(l)
static func _redonda() -> Image: ## para o que nao veio do Blender
	var c := CylinderMesh.new()
	c.top_radius = 1.0; c.bottom_radius = 1.0; c.height = 1.0; c.radial_segments = 24; c.rings = 1
	return Pegada.da_malha(c)
static func _bola() -> Image:
	var c := SphereMesh.new()
	c.radial_segments = 24; c.rings = 12; c.radius = 1.0; c.height = 2.0
	return Pegada.da_malha(c)
static func _barra() -> Image: ## retangulo de cantos bem redondos
	var v := PackedVector3Array([Vector3(0, 1, 0), Vector3.ZERO])
	var ix := PackedInt32Array()
	const L := 48
	for i in L: # a beirada, em cima e na mesa
		var a := TAU * i / L
		var p := Vector3(signf(cos(a)) * pow(absf(cos(a)), 0.45), 1.0, signf(sin(a)) * pow(absf(sin(a)), 0.45))
		v.append(p); v.append(p * Vector3(1, 0, 1))
	for i in L:
		var a := 2 + i * 2
		var b := 2 + (i + 1) % L * 2
		ix.append_array([0, a, b, 1, a + 1, b + 1]) # tampa e fundo: vista de cima, a parede reta nao tem area e nao seria desenhada
	return Pegada.assa(v, ix, AABB(Vector3(-1, 0, -1), Vector3(2, 1, 2)))
func _ve(n: Node3D) -> Dictionary:
	if n.has_meta("barra"): return {"no": n, "camada": BOLA if n.get_meta("barra") is String else BARRA, "caixa": Pecas.limites(n), "ant": Transform3D(), "sup": 0.0, "barra": true}
	var l: Array = n.find_children("*", "MeshInstance3D", true, false)
	if n is MeshInstance3D: l.push_front(n)
	for m: MeshInstance3D in l:
		if m.mesh and _camada.has(m.mesh):
			var a := m.mesh.get_aabb()
			return {"no": m, "camada": _camada[m.mesh], "caixa": a, "ant": Transform3D(), "sup": 0.0}
	return {"no": n, "camada": 0, "caixa": Pecas.limites(n), "ant": Transform3D(), "sup": 0.0}
func _process(_dt: float) -> void:
	var i := 0
	var forca := 0.45 if j.amb.environment.ssao_enabled else 0.62 # com oclusao ambiente os dois somam
	var e := get_world_3d().direct_space_state
	soltos = soltos.filter(func(n: Variant) -> bool: return is_instance_valid(n))
	for n: Variant in j.fis.c.keys() + soltos:
		if i >= N: break
		if not is_instance_valid(n) or not (n as Node3D).is_visible_in_tree() or (n as Node3D).has_meta("sem_contato"): continue
		if not _v.has(n): _v[n] = _ve(n)
		var d: Dictionary = _v[n]
		if not is_instance_valid(d.no) or d.has("barra") != (n as Node).has_meta("barra"): _v.erase(n); continue
		if d.has("barra") and j.fis.c.has(n): d.caixa = j.fis.c[n].lim # muda de tamanho: ganha camada, perde gomo
		var t: Transform3D = (d.no as Node3D).global_transform
		var cx: AABB = d.caixa
		var em_pe := absf(t.basis.y.normalized().y) > 0.93
		var w := t * cx
		if not d.ant.is_equal_approx(t):
			d.ant = t
			var y0 := w.position.y
			var k := w.get_center()
			var q := PhysicsRayQueryParameters3D.create(Vector3(k.x, y0 + 0.15, k.z), Vector3(k.x, y0 - 9.0, k.z), 1, [(j.fis.c[n].corpo as RigidBody3D).get_rid()] if j.fis.c.has(n) else [])
			var r := e.intersect_ray(q)
			d.sup = y0 if r.is_empty() or y0 - r.position.y < 0.08 else r.position.y + 0.03
		var h: float = maxf(0.0, w.position.y - d.sup)
		var f: float = forca * exp(-h * 1.5)
		if f < 0.02: continue
		var b: Transform3D
		var c := w.get_center()
		if em_pe and d.camada > 0:
			var m := t * cx.get_center()
			b = Transform3D(Basis(t.basis.x * (cx.size.x * 0.5 + Pegada.MARGEM), Vector3.UP, t.basis.z * (cx.size.z * 0.5 + Pegada.MARGEM)), Vector3(m.x, d.sup + 0.012, m.z))
			b.basis.x.y = 0.0; b.basis.z.y = 0.0
		else: b = Transform3D(Basis.IDENTITY.scaled(Vector3(w.size.x * 0.5 * 1.8, 1.0, w.size.z * 0.5 * 1.8)), Vector3(c.x, d.sup + 0.012, c.z))
		multimesh.set_instance_transform(i, b)
		multimesh.set_instance_custom_data(i, Color(d.camada if em_pe else 0, f, minf(4.0, h * 1.6), 0))
		i += 1
	multimesh.visible_instance_count = i
	if _v.size() > 90: _v.clear()
