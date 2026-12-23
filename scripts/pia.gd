class_name Pia extends Node3D
## A pia: mangueira, jato, cuba que enche e escoa pelo ralo, e a agua da peca que esta sendo lavada.
const MEIO := Vector3(-36.0, 0.0, 0.0)
const CASA := Vector3(-31.1, 2.2, -2.3) ## bico em repouso: ao lado da peca, que sobe sem encostar nele
const FUNDO := -2.32
const JATO := 6.5 ## unidades cubicas por segundo
var ponta := CASA
var aberta := false
var bico: MeshInstance3D
var agua: MeshInstance3D
var bate: MeshInstance3D
var respingo: GPUParticles3D
var cuba: Piscina
var me: MeshInstance3D ## peca na pia
var ma: Mascara
var vaos: Array[Piscina] = []
var gotas: Gotas ## as da peca
var paredes: Gotas ## as da cuba
var sabao := 0.0
var registro: Node3D ## gira junto com a agua
var _lencois: Array = []
var _cabeca := 0.0
var _solta := 0.0
var _pousa := FUNDO
var _nasce := 0.0
var _gorgolejo := false
var _larga := Vector4.ZERO
func _ready() -> void:
	bico = Liquido.curvo(Liquido.mat("mangueira", {"raio": 0.20})); add_child(bico)
	agua = Liquido.fio(Color(0.90, 0.97, 1.0, 0.22), 0.15, 0.0); agua.visible = false; add_child(agua)
	bate = Liquido.poca(1.5); bate.visible = false; add_child(bate)
	respingo = Liquido.respingos(Color(0.92, 0.98, 1.0, 0.65), 34, 8.0, 0.045); add_child(respingo)
	var no := Node3D.new()
	add_child(no); no.position = MEIO
	var r := Relevo.de(Pecas.malha("cuba"), Vector2(6.3, 4.7), Vector2.ZERO, 1.0, -3.0)
	cuba = Piscina.na_cuba(no, r, Vector2.ZERO, Vector2(5.55, 3.95), FUNDO)
	paredes = Gotas.new(no, r)
	paredes.vaos = [cuba]; paredes.piso = -9.0
	add_child(paredes)
	_mangueira()
func abre() -> void: aberta = true; _cabeca = 0.0; _solta = 0.0; _gira(-1.6)
func fecha() -> void: aberta = false; _gorgolejo = false; _gira(0.0)
func cai() -> bool: return aberta and _cabeca >= 1.0 ## o jato ja chegou la embaixo
func fundura() -> float: return cuba.vol / cuba.area() ## agua parada na cuba
func _gira(a: float) -> void:
	if registro: create_tween().tween_property(registro, "rotation:y", a, 0.3).set_trans(Tween.TRANS_SINE)
## poe uma peca debaixo da agua. Os vaos sao medidos na propria malha.
func recebe(m: MeshInstance3D, mascara: Mascara, centros: Array, larga := Vector2(3.7, 2.9), redondo := false) -> void:
	solta()
	me = m; ma = mascara
	for c: Vector2 in centros:
		var p := Piscina.no_vao(m, ma.rel, c, ma, larga, redondo)
		if p: vaos.append(p)
	var frente := ma.rel.lado # +z do mundo, visto dos eixos da peca
	for p in vaos:
		var tem := false
		for o in vaos:
			if o != p and (o.centro.y - p.centro.y) * frente > 0.5 and absf(o.centro.x - p.centro.x) < o.meia.x + p.meia.x - 0.3: tem = true
		if tem: _lencois.append(null); continue
		# onde a peca acaba na frente deste vao
		var z := p.centro.y + p.meia.y * frente
		while absf(z - p.centro.y) < p.meia.y + 1.2 and ma.rel.alt(p.centro.x, z) > p.borda - 0.18 or absf(z - p.centro.y) < p.meia.y + 0.15: z += 0.03 * frente
		var l := MeshInstance3D.new()
		l.mesh = Liquido.grade(); l.material_override = Liquido.mat("lencol")
		l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		l.custom_aabb = AABB(Vector3(-60, -5, -20), Vector3(60, 14, 40))
		l.set_meta("sem_corpo", true); l.set_meta("aabb", AABB()); l.visible = false
		add_child(l)
		var w := p.meia.x * (0.55 if redondo else 0.93)
		_lencois.append({"no": l, "a": Vector3(p.centro.x - w, p.borda * frente, z), "b": Vector3(p.centro.x + w, p.borda * frente, z), "vazao": 0.0, "cabeca": 0.0, "cauda": 1.0})
	if m.has_meta("gotas") and is_instance_valid(m.get_meta("gotas")): gotas = m.get_meta("gotas")
	else: gotas = molhada(self, m, ma.rel)
	gotas.vaos = vaos; gotas.piso = FUNDO + 0.1
	gotas.ao_pingar = func(p: Vector3, _r: float) -> void: cuba.bate(Vector2(p.x - MEIO.x, p.z), 0.25)
static func molhada(pai: Node, m: MeshInstance3D, r: Relevo) -> Gotas:
	var g := Gotas.new(m, r)
	pai.add_child(g)
	m.set_meta("gotas", g)
	return g
func solta() -> void:
	for p in vaos: p.queue_free()
	for l: Variant in _lencois:
		if l != null: (l.no as Node).queue_free()
	if gotas and is_instance_valid(gotas): gotas.vaos = []; gotas.piso = 0.02; gotas.ao_pingar = Callable()
	vaos = []; _lencois = []; me = null; ma = null; gotas = null
func cheia() -> float: ## quanta agua ainda ha na peca, 0..1
	var v := 0.0
	var t := 0.0
	for p in vaos: v += p.vol; t += p.area() * (p.borda - p.fundo)
	return v / t if t > 0.0 else 0.0
func esvazia() -> void:
	for p in vaos: p.vol = 0.0
func local(p: Vector3) -> Vector2: ## ponto do mundo nos eixos da peca
	var l := me.to_local(p)
	return Vector2(l.x, l.z)
func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	if dt <= 0.0: return
	var na_cuba := 0.0
	var vao_: Piscina = null
	if aberta: # ---- jato
		_cabeca = minf(1.0, _cabeca + dt * 4.5)
		var alvo := cuba.sup if cuba.visible else FUNDO
		var vao: Piscina = null
		var p := Vector2.ZERO
		var tomba := me != null and absf((me.global_basis * Vector3.BACK).y) > 0.10 # tombada, ela sai de baixo do jato
		if me and not tomba:
			p = local(Vector3(ponta.x, me.global_position.y, ponta.z))
			var h := ma.rel.alt(p.x, p.y)
			if h > ma.rel.fora + 0.03: alvo = (me.global_transform * Vector3(p.x, h * ma.rel.lado, p.y)).y
			for v in vaos:
				if v.dentro(p): vao = v
			vao_ = vao
			if vao and vao.visible: alvo = maxf(alvo, me.global_position.y + vao.altura(p))
		_pousa = lerpf(_pousa, alvo, 1.0 - exp(-dt * 34.0))
		if _cabeca >= 1.0:
			if vao:
				vao.vol += JATO * dt; vao.bate(p, 1.0)
				_som_encher(0.7, lerpf(0.85, 1.25, clampf(vao.cheia(), 0.0, 1.0)))
			else:
				na_cuba += JATO * dt; cuba.bate(Vector2(ponta.x - MEIO.x, ponta.z), 1.0 if alvo < FUNDO + 0.6 else 0.35)
				_som_encher(0.0)
			_nasce += dt * 26.0
			while _nasce > 1.0:
				_nasce -= 1.0
				var a := randf() * TAU
				var d := Vector2(cos(a), sin(a))
				if gotas and not tomba and alvo > FUNDO + 0.5 and randf() < 0.7: gotas.nasce(p + d * randf_range(0.5, 1.5), randf_range(0.03, 0.085), d * randf_range(1.0, 4.0))
				else: paredes.nasce(Vector2(ponta.x - MEIO.x, ponta.z) + d * randf_range(1.5, 4.2), randf_range(0.03, 0.09), d * 2.0)
			if gotas and not tomba: gotas.empurra(p, 0.8, 34.0 * dt)
	else:
		_solta = minf(1.0, _solta + dt * 4.5)
		_som_encher(0.0)
	# ---- vaos: transbordam para o vizinho e depois para fora
	for i in vaos.size():
		var v := vaos[i]
		var sai := v.passo(dt)
		var outro := _vizinho(i)
		if outro and sai > 0.0: outro.vol += sai; outro.agita = minf(1.0, outro.agita + sai * 2.0); sai = 0.0
		na_cuba += sai
		if ma and v.cheia() > 0.86 and aberta: _leva_espuma(v, dt)
		if _lencois[i] != null: _lencol(_lencois[i], sai / dt, dt)
	Som.laco("agua_cuba", (0.55 if vao_ == null else 0.22) * smoothstep(0.03, 0.12, cuba.vol / cuba.area()) if aberta and _cabeca >= 1.0 else 0.0)
	# ---- cuba: enche, encosta na peca e desce pelo ralo
	var agora := fundura()
	cuba.vol = maxf(0.0, cuba.vol + na_cuba - (18.0 * agora if aberta else 44.0 * agora + 5.0) * dt) # fechada a torneira, o ralo vence logo: a proxima peca entra na cuba seca
	cuba.sup = FUNDO + cuba.vol / cuba.area()
	var suga := smoothstep(0.02, 0.10, agora) * (0.45 if aberta else 1.0)
	cuba.poe("suga", suga)
	sabao = clampf(sabao - dt * (0.05 if aberta else 0.22), 0.0, 1.0)
	cuba.poe("sabao", sabao * smoothstep(0.0, 0.08, agora))
	if not aberta and not _gorgolejo and agora < 0.09 and agora > 0.01: _gorgolejo = true; Som.toca("ralo", 0.8)
	if me and me.global_position.y < cuba.sup:
		var b := me.global_transform * me.mesh.get_aabb()
		var c := b.get_center() - MEIO
		_larga = Vector4(c.x, c.z, b.size.x * 0.5, b.size.z * 0.5)
		cuba.poe("furo", _larga); cuba.poe("canto", minf(_larga.z, _larga.w) * (1.0 if absf(_larga.z - _larga.w) < 0.1 else 0.30))
	else: cuba.poe("furo", Vector4.ZERO); cuba.poe("canto", 0.0)
	cuba.agita = lerpf(cuba.agita, 0.7 if na_cuba > 0.0 else 0.1, 1.0 - exp(-dt * 2.0))
	cuba.mostra(dt)
	_mangueira()
func _som_encher(v: float, tom := 1.0) -> void:
	if Som._lacos.has("encher"): Som.laco("encher", v, -1.0, tom)
func _vizinho(i: int) -> Piscina: ## em pe: o vao mais vazio ao lado. Tombada: o da frente
	var v := vaos[i]
	var frente := v.rel.lado
	var m: Piscina = null
	for o in vaos:
		if o == v: continue
		var dx := absf(o.centro.x - v.centro.x) - o.meia.x - v.meia.x
		var dz := absf(o.centro.y - v.centro.y) - o.meia.y - v.meia.y
		if maxf(dx, dz) > 0.6: continue
		if absf(v.incl.y) > 0.3:
			if dz > -0.3 and (o.centro.y - v.centro.y) * frente > 0.5: return o
		elif o.cheia() < 0.97 and (m == null or o.vol < m.vol): m = o
	return m
func _leva_espuma(v: Piscina, dt: float) -> void: ## transbordando, a espuma vai junto
	var k := v.centro + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * v.meia
	ma.pincel(Vector3(k.x, 0, k.y), 0.8, Vector4(-1, 0.0, 0.95, -1), minf(1.0, dt * 10.0))
func _lencol(l: Dictionary, q: float, dt: float) -> void:
	l.vazao = lerpf(l.vazao, clampf(q / 9.0, 0.0, 1.0), 1.0 - exp(-dt * (14.0 if q > 0.0 else 7.0)))
	var no: MeshInstance3D = l.no
	var cai: float = dt * 4.2
	if l.vazao > 0.035:
		if l.cauda > 0.0: l.cabeca = 0.0; l.cauda = 0.0
		l.cabeca = minf(1.0, l.cabeca + cai)
	elif l.cauda < 1.0: l.cabeca = minf(1.0, l.cabeca + cai); l.cauda = minf(1.0, l.cauda + cai)
	no.visible = l.cauda < 1.0 and l.cabeca > 0.0
	if not no.visible: return
	var s := no.material_override as ShaderMaterial
	var a := me.global_transform * (l.a as Vector3)
	var b := me.global_transform * (l.b as Vector3)
	var tomba := clampf(absf((me.global_basis * Vector3.BACK).y), 0.0, 1.0)
	var v0 := Vector3(0, 0, 0.35 + 3.2 * tomba * sqrt(l.vazao))
	s.set_shader_parameter("a", a); s.set_shader_parameter("b", b); s.set_shader_parameter("v0", v0)
	s.set_shader_parameter("chao", cuba.sup); s.set_shader_parameter("vazao", l.vazao)
	s.set_shader_parameter("cabeca", l.cabeca); s.set_shader_parameter("cauda", l.cauda)
	if l.cabeca >= 1.0:
		var t := sqrt(2.0 * maxf(0.05, a.y - cuba.sup) / 44.0)
		var onde := Vector2((a.x + b.x) * 0.5 - MEIO.x, a.z + v0.z * t)
		cuba.bate(onde, clampf(l.vazao * 1.6, 0.2, 1.0))
		if randf() < l.vazao * dt * 60.0: paredes.nasce(onde + Vector2(randf_range(-1.6, 1.6), randf_range(-0.4, 1.2)), randf_range(0.03, 0.08), Vector2(randf_range(-2, 2), 2))
func _mangueira() -> void:
	var a := MEIO + Vector3(0, 0, -5.8)
	Liquido.leva_curva(bico, a, a + Vector3(0, 6.5, 0), ponta + Vector3(0, 5.0, 0), ponta)
	var ve := (aberta or _solta < 1.0) and _cabeca > 0.0
	agua.visible = ve
	var s := agua.material_override as ShaderMaterial
	s.set_shader_parameter("cabeca", _cabeca); s.set_shader_parameter("cauda", 0.0 if aberta else _solta)
	var cai := aberta and _cabeca >= 1.0
	bate.visible = cai; respingo.emitting = cai
	if not ve: return
	var f := Vector3(ponta.x, _pousa, ponta.z)
	Liquido.leva_curva(agua, ponta, ponta + Vector3(0, -0.6, 0), f + Vector3(0, 0.6, 0), f)
	bate.position = f + Vector3(0, 0.05, 0); respingo.position = f + Vector3(0, 0.08, 0)
