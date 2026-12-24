class_name Ovo extends Node3D
## Ovo cozido, deitado com a ponta para o fundo. Bate e trinca, rola sob a palma ate a casca virar mosaico, e ela sai em tres placas.
## Por dentro ja sao duas metades encostadas: a faca so as separa.
const RAIO := 0.61
const MEIO := 0.87
const SETORES := 12
var racha := PackedFloat32Array()
var gira := 0.0 ## quanto ja rolou, em volta do proprio comprimento
var placas: Array[MeshInstance3D] = []
var _corpo := Node3D.new() ## tudo o que rola junto
var _casca := MeshInstance3D.new()
var _m: ShaderMaterial
var metades: Array[MeshInstance3D] = []
var inteiro: MeshInstance3D ## o ovo descascado, liso; some quando a faca passa e aparecem as metades
func _init() -> void:
	racha.resize(SETORES)
	add_child(_corpo)
	_corpo.position.y = RAIO
	_casca.mesh = _ovo()
	_m = Liquido.mat("casca_ovo", {"meio": Vector2(RAIO, MEIO), "racha": racha})
	_casca.material_override = _m
	_corpo.add_child(_casca)
	set_meta("barra", "bola")
static func _r(a: float) -> float: return RAIO * sin(a) * (1.0 + 0.13 * cos(a)) / 1.008 ## a = 0 na ponta grossa, PI na fina
static var _e: Mesh
static func _ovo() -> Mesh:
	if _e: return _e
	const A := 36
	const V := 48
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for i in A + 1:
		var a := PI * i / A
		var r := _r(a)
		var dr := _r(a + 0.01) - _r(a - 0.01)
		var dz := MEIO * (cos(a - 0.01) - cos(a + 0.01))
		var n := Vector2(dz, dr).normalized() # (para fora, ao longo)
		for k in V + 1:
			var f := TAU * k / V
			st.set_uv(Vector2(float(k) / V, float(i) / A))
			st.set_normal(Vector3(sin(f) * absf(n.x), cos(f) * absf(n.x), n.y) if i > 0 and i < A else Vector3(0, 0, 1.0 if i == 0 else -1.0))
			st.add_vertex(Vector3(r * sin(f), r * cos(f), MEIO * cos(a)))
	for i in A:
		for k in V:
			var q := i * (V + 1) + k
			for z: int in [q, q + V + 1, q + 1, q + 1, q + V + 1, q + V + 2]: st.add_index(z)
	_e = st.commit()
	return _e
func bate(forca := 1.0) -> void: ## trinca onde encostou, embaixo
	_m.set_shader_parameter("batida", Vector4(sin(PI + gira), cos(PI + gira), 0.0, forca))
	for i in SETORES: # e o golpe corre um pouco para os lados
		var d := absf(angle_difference(TAU * i / SETORES, PI + gira))
		racha[i] = maxf(racha[i], 0.55 * forca * (1.0 - smoothstep(0.2, 1.0, d)))
	_m.set_shader_parameter("racha", racha)
## rola d para o lado, com a palma apertando em cima e o balcao embaixo. Devolve quanto trincou de novo
func rola(d: float, aperta := 1.0) -> float:
	gira -= d / RAIO
	_corpo.rotation.z = gira
	if aperta <= 0.0: return 0.0
	var antes := trincado()
	for i in SETORES:
		var f := TAU * i / SETORES
		var c := maxf(1.0 - absf(angle_difference(f, PI + gira)) / 0.75, 1.0 - absf(angle_difference(f, gira)) / 0.75)
		if c > 0.0: racha[i] = minf(1.0, racha[i] + absf(d) * 0.72 * aperta * c)
	_m.set_shader_parameter("racha", racha)
	return trincado() - antes
func trincado() -> float:
	var s := 0.0
	for x in racha: s += x
	return s / SETORES
func acaba_de_trincar() -> void:
	racha.fill(1.0); _m.set_shader_parameter("racha", racha)
# ---- as placas
func em_placas() -> void: ## troca a casca pelas tres placas e acende o que ha por dentro
	_casca.queue_free()
	for i in 3:
		var p := MeshInstance3D.new()
		p.mesh = _ovo(); p.name = "casca%d" % i
		p.material_override = _m.duplicate()
		(p.material_override as ShaderMaterial).set_shader_parameter("grupo", i)
		p.custom_aabb = _ovo().get_aabb()
		var c := rumo(i) * RAIO
		p.set_meta("aabb", AABB(c, Vector3.ZERO).grow(0.42).intersection(_ovo().get_aabb()))
		_corpo.add_child(p)
		placas.append(p)
	for i in 2:
		var x := meia()
		x.transform = _junta(i)
		_corpo.add_child(x); metades.append(x); x.visible = false
	inteiro = MeshInstance3D.new()
	inteiro.mesh = _ovo(); inteiro.scale = Vector3.ONE * (FACE + 0.002) / RAIO
	inteiro.material_override = _clara()
	_corpo.add_child(inteiro)
static var _liso: StandardMaterial3D ## fica guardado: solto junto com o ovo, o sombreador dele era desmontado no meio do gesto, e a tela engasgava
static func _clara() -> StandardMaterial3D:
	if _liso: return _liso
	_liso = Pecas.fosco(Color(0.945, 0.905, 0.845), 0.30)
	_liso.metallic_specular = 0.45; _liso.backlight_enabled = true; _liso.backlight = Color(0.24, 0.21, 0.16); _liso.rim_enabled = true; _liso.rim = 0.10; _liso.rim_tint = 0.6
	return _liso
static func corpo_da_placa(k: float, i: int) -> Shape3D: ## a placa i solta, k vezes o tamanho dela: comprida e curva, um cilindro deixaria as pontas furarem a tigela
	var l := PackedVector3Array()
	for a in 7:
		var x := PI * (0.05 + 0.15 * a)
		for f in 5:
			var g := atan2(rumo(i).x, rumo(i).y) + (f - 2) * 0.5 * (PI / 3 + 0.14)
			l.append(Vector3(_r(x) * sin(g), _r(x) * cos(g), MEIO * cos(x)) * k)
	var c := ConvexPolygonShape3D.new()
	c.points = l
	return c
func parte() -> void: ## a faca chegou embaixo
	inteiro.visible = false
	for x in metades: x.visible = true
static func rumo(i: int) -> Vector3: ## para que lado, no ovo, a placa i olha
	var f := TAU * ((i + 0.5) / 3.0 - 0.5)
	return Vector3(sin(f), cos(f), 0)
func vira_para(i: int) -> float: return atan2(rumo(i).x, rumo(i).y) + 0.35 ## o giro que deixa a placa i de frente para quem descasca
static func _junta(i: int) -> Transform3D: ## as duas metades de pe, face com face. A metade nasce deitada, com a gema para cima
	return Transform3D(Basis(Vector3.BACK, PI / 2 * (1 if i == 0 else -1)), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0, -FACE, 0))
const FACE := 0.565 ## altura da face da metade: raio do ovo sem casca
static func meia() -> MeshInstance3D: ## clara, gema, e o que o calor faz com elas
	var o := Pecas.criar("ovo_meia")
	return o
static func de_meia(j_: Node) -> Node3D: ## uma metade solta, para guardar
	var n := meia()
	if j_: j_.add_child(n)
	return n
func formas() -> Array:
	var c := CapsuleShape3D.new()
	c.radius = 0.57; c.height = MEIO * 2.0 - 0.04
	return [[c, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.59, 0))]]
