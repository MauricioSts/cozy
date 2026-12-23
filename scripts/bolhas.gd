class_name Bolhas extends MultiMeshInstance3D
## Espuma de verdade: bolhas nascem onde a esponja passa, assentam, estouram sozinhas ou na agua. Algumas sobem.
const N := 220
var _p: Array = []
var _i := 0
var _som := 0.0
func _init() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var e := SphereMesh.new()
	e.radius = 1.0; e.height = 2.0; e.radial_segments = 14; e.rings = 7
	mm.mesh = e; mm.instance_count = N
	multimesh = mm
	material_override = Liquido.mat("bolha")
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-60, -5, -20), Vector3(120, 30, 40))
	for i in N:
		_p.append(null)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.0001), Vector3.ZERO))
func nasce(p: Vector3, r: float, sobe := false) -> void:
	_p[_i] = {"p": p, "r": r, "t": 0.0, "v": randf_range(3.5, 9.0), "s": sobe, "f": randf() * TAU}
	_i = (_i + 1) % N
func estoura(p: Vector3, raio: float) -> void:
	for i in N:
		if _p[i] != null and not _p[i].s and Vector2(_p[i].p.x - p.x, _p[i].p.z - p.z).length() < raio: _p[i].v = minf(_p[i].v, _p[i].t + randf_range(0.0, 0.16))
func todas() -> void:
	for x: Variant in _p:
		if x != null: x.v = minf(x.v, x.t + randf_range(0.0, 0.5))
func _process(dt: float) -> void:
	_som = maxf(0.0, _som - dt)
	for i in N:
		var b: Variant = _p[i]
		if b == null: continue
		b.t += dt
		if b.t >= b.v:
			_p[i] = null
			multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.0001), Vector3.ZERO))
			if _som <= 0.0 and b.r > 0.13: _som = 0.09; Som.toca("bolha", 0.35, clampf(0.24 / b.r, 0.7, 1.6))
			continue
		var r: float = b.r * minf(1.0, sqrt(b.t * 5.0)) * (1.0 + 0.25 * smoothstep(b.v - 0.07, b.v, b.t))
		var p: Vector3 = b.p
		if b.s: p += Vector3(sin(b.t * 1.7 + b.f) * 0.5, b.t * 1.5, cos(b.t * 1.3 + b.f) * 0.4)
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(r, r * (1.0 if b.s else 0.82), r)), p + Vector3.UP * r * 0.55))
		multimesh.set_instance_custom_data(i, Color(0.10 if b.s else 0.42, 0, 0, 0))
