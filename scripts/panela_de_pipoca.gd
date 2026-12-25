class_name PanelaDePipoca extends Node3D
## A panela do milho: os graos rolam no fundo, e cada um, quando quer, vira flor. Pela tampa de vidro da para ver.
const GRAOS := 64
const RAIO := 1.27 ## ate onde um grao rola
const BOCA := 1.28
const MUDOS := 5 ## os que nunca estouram
var flores: Pipocas
var tampa: Node3D ## so quando esta em cima dela
var oleo: MeshInstance3D
var _g: MultiMesh
var _p := PackedVector2Array()
var _v := PackedVector2Array()
var _r := PackedFloat32Array()
var _vivos: Array[int] = []
var _ant := Vector3.INF
var _vel := Vector2.ZERO
var rola := 0.0 ## quanto os graos estao correndo, para o som
func _init(cheia := false) -> void:
	add_child(Pecas.criar("panela_pipoca"))
	flores = Pipocas.new("panela", cheia)
	flores.teto = _teto; flores.bateu = _na_tampa
	add_child(flores)
	oleo = Liquido.superficie(Color(0.90, 0.58, 0.10, 0.15), 0.0) # uma pelicula: o esmalte do fundo aparece por baixo
	oleo.position.y = 0.085; oleo.scale = Vector3(1.24, 0.25, 1.24); oleo.set_meta("sem_corpo", true)
	add_child(oleo)
	_g = MultiMesh.new()
	_g.transform_format = MultiMesh.TRANSFORM_3D
	_g.mesh = Pecas.malha("pirua")
	_g.instance_count = GRAOS
	var o := MultiMeshInstance3D.new()
	o.multimesh = _g; o.material_override = Pecas.material("pirua"); o.custom_aabb = AABB(Vector3(-2, -0.5, -2), Vector3(4, 3, 4))
	add_child(o)
	_p.resize(GRAOS); _v.resize(GRAOS); _r.resize(GRAOS)
	for i in GRAOS: _esconde(i)
func _esconde(i: int) -> void: _g.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3.ZERO))
func _teto(x: float, z: float) -> float: ## por dentro do vidro; sem tampa, o ceu
	if tampa == null: return 99.0
	return BOCA + sqrt(maxf(0.0, 1.0 - (x * x + z * z) / 1.96)) * TampaDePanela.FLECHA - 0.12
func _na_tampa(forca: float) -> void:
	if tampa and tampa.has_method("salta"): tampa.call("salta", forca * 0.03)
func cai(i: int, l: Vector3) -> void: ## o grao i chegou ao fundo
	_p[i] = Vector2(l.x, l.z).limit_length(RAIO); _v[i] = Vector2.from_angle(randf() * TAU) * randf_range(0.5, 2.6); _r[i] = randf() * TAU
	if not i in _vivos: _vivos.append(i)
	_desenha(i)
func todos() -> void:
	for i in GRAOS: cai(i, Vector3(sqrt(randf()) * RAIO, 0, 0).rotated(Vector3.UP, randf() * TAU))
func _desenha(i: int) -> void: _g.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _r[i]) * Basis(Vector3.RIGHT, _r[i] * 1.7), Vector3(_p[i].x, 0.105 + 0.02 * (i % 3), _p[i].y)))
func estoura(forca := 1.0) -> bool: ## um grao vira flor. Os ultimos nao viram
	if _vivos.size() <= MUDOS and flores.cheio(): return false
	var de := Vector3(randf_range(-0.8, 0.8), 0.12, randf_range(-0.8, 0.8))
	if _vivos.size() > MUDOS and (flores.quantas - flores.n) <= (_vivos.size() - MUDOS) * 2: # cada grao desenhado vale por quase dois
		var i: int = _vivos.pop_at(randi() % (_vivos.size() - MUDOS))
		de = Vector3(_p[i].x, 0.12, _p[i].y)
		_esconde(i)
	return flores.voa(de, randf_range(0.75, 1.7) * forca, randf_range(0.34, 0.52))
func anda(dt: float) -> void:
	var q := global_position
	if _ant == Vector3.INF: _ant = q
	var v := Vector2(q.x - _ant.x, q.z - _ant.z) / maxf(dt, 0.0001)
	_ant = q
	var a := (v - _vel).limit_length(9.0) # so a mudanca de velocidade empurra os graos
	_vel = v
	var soma := 0.0
	for i in _vivos:
		_v[i] = (_v[i] - a * (0.55 + 0.012 * (i % 40))) * exp(-dt * 3.2)
		var p := _p[i] + _v[i] * dt
		if p.length() > RAIO:
			p = p.limit_length(RAIO)
			_v[i] = _v[i].bounce(p.normalized()) * 0.55
		_r[i] += _v[i].length() * dt * 6.0
		_p[i] = p
		soma += _v[i].length()
		_desenha(i)
	rola = soma / maxf(1.0, _vivos.size()) if _vivos.size() > MUDOS else 0.0
	flores.sacode(Vector3(-a.x, 0, -a.y) * 0.03)
	flores.anda(dt)
func formas() -> Array:
	var c := CylinderShape3D.new()
	c.radius = 1.46; c.height = 1.26
	return [[c, Transform3D(Basis.IDENTITY, Vector3(0, 0.64, 0))]]
