class_name Mochila extends Node3D
## Mochila de lona em pe, vista de cima, com boca de ziper. ziper: -1 aberta ... 1 fechada.
## A malha e fixa: a boca abre e fecha no shader (mochila.gdshader), sem refazer nada no processador.
const MX := 4.6
const ALT := 6.8
const PROF := 2.25
## onde cada coisa viaja, sem encostar uma na outra
const LUGAR := {"lancheira": [Vector3(0, 3.30, -1.05), Vector3(PI / 2, 0, 0)], "garrafa": [Vector3(2.75, 0.10, 1.42), Vector3.ZERO], "trouxa": [Vector3(-1.15, -0.30, 0.74), Vector3(PI / 2, 0, 0)]}
func lugar(qual: String) -> Array: return LUGAR[qual] ## onde ele fica dentro dela, e com que giro. A bolsa de lona responde pelas mesmas perguntas (bolsa.gd)
func topo() -> float: return ALT
func meia() -> float: return MX
var ziper := -1.0
var puxador: MeshInstance3D
var _mat: ShaderMaterial
var _dentes := MultiMeshInstance3D.new()
func _init() -> void:
	_mat = _lona({"corpo": 1, "tam": Vector3(MX, ALT, PROF)})
	var c := MeshInstance3D.new()
	c.mesh = _anel(); c.material_override = _mat
	var cx := AABB(Vector3(-MX, 0, -PROF - 0.2), Vector3(MX * 2, ALT, PROF * 2 + 0.4))
	c.custom_aabb = cx; c.set_meta("aabb", cx)
	add_child(c)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var b := BoxMesh.new()
	b.size = Vector3(0.062, 0.13, 0.22)
	mm.mesh = b
	mm.instance_count = 176
	_dentes.multimesh = mm
	var d := StandardMaterial3D.new()
	d.albedo_color = Color(0.93, 0.74, 0.36); d.metallic = 0.85; d.roughness = 0.30
	_dentes.material_override = d
	add_child(_dentes)
	puxador = Pecas.criar("puxador")
	puxador.rotation.y = PI * 0.5; puxador.scale = Vector3.ONE * 1.25
	add_child(puxador)
	# bolso da frente, com ziper proprio e a estrela costurada
	var vermelho := Color(0.86, 0.36, 0.28)
	var bo := MeshInstance3D.new()
	bo.mesh = _fofo(Vector3(6.1, 3.5, 1.5))
	bo.material_override = _lona({"cor": vermelho, "bolso": 0.98})
	bo.position = Vector3(0, 2.45, 2.25); bo.rotation.x = -0.05
	add_child(bo)
	var pz := Pecas.criar("puxador")
	pz.scale = Vector3.ONE * 0.62; pz.position = Vector3(2.0, 3.50, 2.92); pz.rotation = Vector3(0.95, 0.12, 0)
	add_child(pz)
	var e := Pecas.placa(load("res://arte/ad_estrela.png"), Vector2(1.7, 2.3))
	e.position = Vector3(-1.45, 2.42, 3.04); e.rotation = Vector3(PI * 0.44, 0.0, 0.10)
	add_child(e)
	# alca de mao e duas tiras de ombro, dobradas atras dela
	var al := MeshInstance3D.new()
	al.mesh = Pecas.fita([Vector3(-1.0, ALT - 0.55, -1.92), Vector3(-0.85, ALT + 0.25, -2.0), Vector3(0, ALT + 0.62, -2.15), Vector3(0.85, ALT + 0.25, -2.0), Vector3(1.0, ALT - 0.55, -1.92)], 0.50, 0.20, Vector3.BACK)
	al.material_override = _lona({"cor": vermelho})
	add_child(al)
	for l: float in [-1.0, 1.0]:
		var t := MeshInstance3D.new()
		t.mesh = Pecas.fita([Vector3(1.55 * l, ALT - 1.25, -2.38), Vector3(1.75 * l, ALT - 1.35, -2.95), Vector3(2.4 * l, 3.6, -3.55), Vector3(3.1 * l, 1.2, -3.5), Vector3(3.7 * l, 0.25, -2.75), Vector3(3.5 * l, 0.55, -2.3)], 1.05, 0.26)
		t.material_override = _lona({"cor": Color(0.94, 0.68, 0.24)})
		add_child(t)
	refaz()
static func _lona(p: Dictionary) -> ShaderMaterial:
	p.merge({"t_cor": load("res://arte/tecido_cor.webp"), "t_normal": load("res://arte/tecido_normal.webp")})
	return Liquido.mat("mochila", p)
## corpo parametrico: cada vertice guarda o ponto do anel (superelipse) e a altura; a forma sai no shader
static func _anel() -> Mesh:
	const LADO := 46
	const PONTA := 9
	const NV := 34
	var an: Array[Vector2] = []
	var sup := func(x: float) -> float: return pow(maxf(0.0, 1.0 - pow(absf(x), 5.0)), 0.5)
	for s: float in [1.0, -1.0]:
		for i in LADO + 1: # os dois lados compridos, de ponta a ponta
			var x := -0.94 + 1.88 * i / LADO
			an.append(Vector2(-x * s, sup.call(x) * s))
		var z0: float = sup.call(0.94)
		for i in range(1, PONTA): # a ponta redonda
			var z := lerpf(z0, -z0, float(i) / PONTA)
			an.append(Vector2(-pow(1.0 - z * z, 0.2) * s, z * s))
	var n := an.size()
	var arco := PackedFloat32Array([0.0])
	for i in n: arco.append(arco[i] + ((an[(i + 1) % n] - an[i]) * Vector2(MX, PROF)).length())
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var u2 := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in n + 1:
		var a := an[i % n]
		var t := ((an[(i + 1) % n] - an[(i + n - 1) % n]) * Vector2(MX, PROF)).normalized() / Vector2(MX, PROF)
		for k in NV + 1:
			var h := float(k) / NV
			v.append(Vector3(a.x, a.y, h)); uv.append(Vector2(arco[i], h * 8.5)); u2.append(t)
	for i in n:
		for k in NV:
			var q := i * (NV + 1) + k
			idx.append_array([q, q + NV + 1, q + 1, q + 1, q + NV + 1, q + NV + 2])
	var m := []
	m.resize(Mesh.ARRAY_MAX)
	var nm := PackedVector3Array(); nm.resize(v.size()); nm.fill(Vector3.UP)
	var tg := PackedFloat32Array()
	for i in v.size(): tg.append_array([1.0, 0.0, 0.0, 1.0])
	m[Mesh.ARRAY_VERTEX] = v; m[Mesh.ARRAY_NORMAL] = nm; m[Mesh.ARRAY_TANGENT] = tg; m[Mesh.ARRAY_TEX_UV] = uv; m[Mesh.ARRAY_TEX_UV2] = u2; m[Mesh.ARRAY_INDEX] = idx
	var r := ArrayMesh.new()
	r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m)
	return r
static func _fofo(t: Vector3) -> Mesh: ## almofada de cantos redondos
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const A := 56
	const B := 26
	var f := func(x: float, e: float) -> float: return signf(x) * pow(absf(x), e)
	var sobe := 0.0 # a trama segue o contorno da almofada, nao a altura
	var ant := Vector2(0, -0.5 * t.y)
	for i in B + 1:
		var u := PI * i / B - PI / 2
		var q := Vector2(f.call(cos(u), 0.42) * t.z, f.call(sin(u), 0.55) * t.y) * 0.5
		sobe += q.distance_to(ant); ant = q
		for j in A + 1:
			var v := TAU * j / A
			var p := Vector3(f.call(cos(u), 0.42) * f.call(cos(v), 0.42) * t.x, f.call(sin(u), 0.55) * t.y, f.call(cos(u), 0.42) * f.call(sin(v), 0.42) * t.z) * 0.5
			st.set_uv(Vector2(p.x, sobe)); st.set_uv2(Vector2.ZERO)
			st.add_vertex(p)
	return Pecas.tece(st, B, A)
func abertura(x: float) -> float: ## meia largura da boca em x. O mesmo calculo esta no shader
	var c := sqrt(maxf(0.0, 1.0 - pow(x / MX, 2.0)))
	var s := lerpf(-MX - 1.8, MX, (ziper + 1.0) * 0.5)
	return 0.07 + 2.05 * c * smoothstep(0.0, 2.2, x - s)
static func _labio(x: float) -> float: return ALT - 0.70 * pow(absf(x) / MX, 4.0)
var _quem: Node3D ## o que esta passando pela boca
var _raio := 0.0
var _y := Vector2.ZERO
var _onde := Vector3.INF
func passa(n: Node3D) -> void: ## a lona da frente cede em volta dele, e continua cedendo enquanto ele estiver la dentro; null = saiu
	_quem = n; _onde = Vector3.INF
	if n:
		var b := Pecas.limites(n)
		_raio = b.size.x * 0.5; _y = Vector2(b.position.y, b.end.y)
		_acompanha()
	else:
		_raio = 0.0
		_mat.set_shader_parameter("passa", Vector3.ZERO); refaz()
func _process(_dt: float) -> void: if _quem: _acompanha()
func _acompanha() -> void:
	if not is_instance_valid(_quem): _quem = null; passa(null); return
	var p := to_local(_quem.global_position)
	if p.is_equal_approx(_onde): return
	_onde = p
	_mat.set_shader_parameter("passa", Vector3(p.x, p.z, _raio)); _mat.set_shader_parameter("passa_y", _y + Vector2.ONE * p.y)
	refaz()
func _cede(x: float, z: float) -> float: ## na beira da boca
	if _raio <= 0.0: return z
	var y := _labio(x)
	var d := (x - _onde.x) / (_raio * 1.25)
	var alvo := _onde.z + (_raio + 0.10) * sqrt(maxf(0.0, 1.0 - d * d))
	var h := clampf(0.5 + (alvo - z) / 0.6, 0.0, 1.0) * smoothstep(1.7, 0.9, absf(d))
	return z + (lerpf(z, alvo, h) + 0.3 * h * (1.0 - h) - z) * smoothstep(_y.x + _onde.y - 0.9, _y.x + _onde.y, y) * smoothstep(_y.y + _onde.y + 0.9, _y.y + _onde.y, y)
func refaz() -> void:
	_mat.set_shader_parameter("ziper", ziper)
	for k in 176:
		var l := 1.0 if k % 2 == 0 else -1.0
		var x := lerpf(-MX * 0.955, MX * 0.955, float(k) / 175.0)
		var a := abertura(x)
		var a2 := abertura(x + 0.05)
		if l > 0.0: a = _cede(x * 0.985, a); a2 = _cede((x + 0.05) * 0.985, a2)
		var g := atan2(-l * (a2 - a), 0.05)
		_dentes.multimesh.set_instance_transform(k, Transform3D(Basis(Vector3.UP, g) * Basis(Vector3.BACK, atan2(_labio(x + 0.05) - _labio(x), 0.05)), Vector3(x * 0.985, _labio(x) + 0.02, l * a)))
	var px := lerpf(-MX, MX, (ziper + 1.0) * 0.5) * 0.95
	puxador.position = Vector3(px, _labio(px) + 0.05, 0)
