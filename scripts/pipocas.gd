class_name Pipocas extends Node3D
## Um monte de pipoca. Cada flor ja sabe onde vai descansar (data/monte_pipoca.json, calculado em blender/monte_pipoca.py) e chega la voando.
static var _tudo: Dictionary
var quantas := 0
var n := 0 ## as que ja tem lugar, contando as que ainda estao no ar
var teto := Callable() ## (x, z) -> altura em que elas batem na tampa, ou nada
var bateu := Callable() ## (forca) uma delas bateu la
var _lugar: Array[Transform3D] = []
var _mm: Array[MultiMesh] = []
var _voo: Array = [] ## [qual, de onde, tempo, duracao, salto, giro no ar, ja bateu?]
func _init(qual: String, cheia := false) -> void:
	if _tudo.is_empty(): _tudo = JSON.parse_string(FileAccess.get_file_as_string("res://data/monte_pipoca.json"))
	for l: Array in _tudo[qual]: _lugar.append(Transform3D(Basis(Quaternion(l[3], l[4], l[5], l[6]).normalized()), Vector3(l[0], l[1], l[2])))
	quantas = _lugar.size()
	for i in 3: # tres formas de flor
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.mesh = Pecas.malha("pipoca%d" % i)
		m.instance_count = (quantas + 2 - i) / 3
		for k in m.instance_count: m.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3.ZERO))
		var o := MultiMeshInstance3D.new()
		o.multimesh = m; o.material_override = Pecas.material("pipoca%d" % i)
		o.custom_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 6, 8))
		add_child(o); _mm.append(m)
	if cheia:
		for k in quantas: _poe(k, _lugar[k])
		n = quantas
func _poe(k: int, t: Transform3D) -> void: _mm[k % 3].set_instance_transform(k / 3, t)
func cheio() -> bool: return n >= quantas
func voa(de: Vector3, salto := 1.0, dur := 0.42) -> bool: ## mais uma sai de "de" (em relacao a este monte) para o proximo lugar vago
	if n >= quantas: return false
	_voo.append([n, de, 0.0, dur, salto, Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9)), false])
	n += 1
	return true
func tira() -> Vector3: ## a de cima vai embora; devolve onde ela estava
	if n <= 0: return Vector3.ZERO
	n -= 1
	_poe(n, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3.ZERO))
	return _lugar[n].origin
func no_ar() -> int: return _voo.size()
func anda(dt: float) -> void:
	for v: Array in _voo:
		v[2] = minf(1.0, v[2] + dt / float(v[3]))
		var x: float = v[2]
		var fim: Transform3D = _lugar[v[0]]
		var o := (v[1] as Vector3).lerp(fim.origin, x) + Vector3(0, float(v[4]) * 4.0 * x * (1.0 - x), 0)
		if teto.is_valid():
			var t: float = teto.call(o.x, o.z)
			if o.y > t:
				o.y = t - (o.y - t) * 0.35 # bate na tampa e volta
				if not v[6]: v[6] = true; if bateu.is_valid(): bateu.call(float(v[4]))
		var b := fim.basis * Basis.from_euler((v[5] as Vector3) * (1.0 - x)) # o giro acaba quando ela pousa
		_poe(v[0], Transform3D(b.scaled(Vector3.ONE * lerpf(0.35, 1.0, minf(1.0, x * 7.0))), o))
	_voo = _voo.filter(func(v: Array) -> bool: return v[2] < 1.0)
func sacode(d: Vector3) -> void: ## o monte inteiro escorrega um pouco atras da panela
	position = position.lerp(d.limit_length(0.10), 0.35)
