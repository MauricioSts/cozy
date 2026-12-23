class_name Gotas extends MultiMeshInstance3D
## Gotas de verdade. A tensao segura as pequenas; as grandes escorrem pela inclinacao, se juntam, deixam rastro,
## pingam da borda e o pano bebe. Elas sentem a peca andar e tombar.
const N := 170
const G := 26.0
enum {LIVRE, PRESA, CORRE, CAI}
var me: Node3D ## peca molhada
var rel: Relevo
var piso := 0.0 ## altura do mundo onde os pingos batem
var ao_pingar := Callable() ## (ponto no mundo, raio)
var vaos: Array[Piscina] = []
var _e := PackedByteArray()
var _p := PackedVector2Array() ## x e z nos eixos da peca
var _v := PackedVector2Array()
var _r := PackedFloat32Array()
var _y := PackedFloat32Array() ## altura mostrada: desce a parede aos poucos, nao salta
var _w := PackedFloat32Array() ## tremida depois de juntar
var _l := PackedFloat32Array() ## quanto andou desde o ultimo rastro
var _q := PackedVector3Array() ## no mundo, enquanto cai
var _u := PackedVector3Array()
var _t := Transform3D.IDENTITY
var _vel := Vector3.ZERO
var _i := 0
var _k := 0
var _som := 0.0
func _init(peca: Node3D, r: Relevo) -> void:
	me = peca; rel = r
	_e.resize(N); _p.resize(N); _v.resize(N); _r.resize(N); _y.resize(N); _w.resize(N); _l.resize(N); _q.resize(N); _u.resize(N)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var s := SphereMesh.new()
	s.radius = 1.0; s.height = 1.0; s.is_hemisphere = true; s.radial_segments = 14; s.rings = 5
	mm.mesh = s; mm.instance_count = N
	multimesh = mm
	material_override = Liquido.mat("gota")
	material_override.render_priority = 1
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-70, -6, -30), Vector3(140, 40, 60))
	set_meta("sem_corpo", true); set_meta("aabb", AABB())
	top_level = true
	for i in N: _apaga(i)
func _ready() -> void: _t = me.global_transform
func quantas() -> int:
	var c := 0
	for i in N: if _e[i] == PRESA or _e[i] == CORRE: c += 1
	return c
func _apaga(i: int) -> void:
	_e[i] = LIVRE
	multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.0001), Vector3(0, -50, 0)))
func nasce(p: Vector2, r: float, v := Vector2.ZERO) -> void:
	for t in N:
		_i = (_i + 1) % N
		if _e[_i] == LIVRE: break
		if t == N - 1: return
	_e[_i] = CORRE; _p[_i] = p; _v[_i] = v; _r[_i] = r; _w[_i] = 0.5; _l[_i] = 0.0
	_y[_i] = rel.alt(p.x, p.y)
func solta_pingo(mundo: Vector3, r: float) -> void: ## uma gota no ar
	nasce(rel.centro, r)
	if _e[_i] == CORRE: _e[_i] = CAI; _q[_i] = mundo; _u[_i] = Vector3.ZERO
## molha a peca toda; so onde ha superficie
func cobre(qtd: int, forte := 1.0) -> void:
	for i in qtd * 2:
		if qtd <= 0: return
		var p := rel.centro + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * (rel.meio - Vector2(0.95, 0.95))
		if rel.alt(p.x, p.y) <= rel.fora + 0.04: continue
		nasce(p, lerpf(0.035, 0.125, pow(randf(), 2.4)) * forte)
		qtd -= 1
## o jato empurra para fora
func empurra(p: Vector2, raio: float, f: float) -> void:
	for i in N:
		if _e[i] != PRESA and _e[i] != CORRE: continue
		var d := _p[i] - p
		var k := d.length()
		if k < raio: _v[i] += d / maxf(k, 0.02) * f * (1.0 - k / raio); _e[i] = CORRE
## o pano passa: devolve [[ponto local, volume bebido]]
func bebe(p: Vector2, raio: float, k: float) -> Array:
	var r: Array = []
	for i in N:
		if _e[i] != PRESA and _e[i] != CORRE or _p[i].distance_squared_to(p) > raio * raio: continue
		var a := _r[i]
		_r[i] = a - k
		r.append([_p[i], a])
		if _r[i] < 0.028: _apaga(i)
		else: _e[i] = CORRE
	return r
func some() -> void:
	for n in 14:
		for i in N:
			if _e[i] == LIVRE: continue
			_r[i] *= 0.82
			if _r[i] < 0.02: _apaga(i)
			elif _e[i] == PRESA: _e[i] = CORRE
		await get_tree().process_frame
	queue_free()
func _process(dt: float) -> void:
	if not is_instance_valid(me) or dt <= 0.0: return
	var t := me.global_transform
	var mexeu := not t.is_equal_approx(_t)
	var d := minf(dt, 0.033)
	var v := (t.origin - _t.origin) / dt
	var ac := ((v - _vel) / dt).limit_length(70.0) if mexeu or _vel != Vector3.ZERO else Vector3.ZERO
	_vel = v
	_t = t
	_som = maxf(0.0, _som - dt)
	_k += 1
	var vis := me.is_visible_in_tree()
	if visible != vis: visible = vis
	if not vis: return
	var g := t.basis.transposed() * (Vector3.DOWN * G - ac * 0.45) # gravidade e tranco nos eixos da peca
	for i in N:
		var e := _e[i]
		if e == LIVRE: continue
		if e == CAI: _cai(i, d); continue
		if e == PRESA and not mexeu and (i + _k) % 10 != 0: continue
		_anda(i, d, g, t, mexeu)
	for q in 10: _junta((_k * 10 + q) % N)
func _anda(i: int, d: float, g: Vector3, t: Transform3D, _mexeu: bool) -> void:
	var p := _p[i]
	var r := _r[i]
	var h := rel.alt(p.x, p.y)
	var s := rel.inclina(p.x, p.y).limit_length(9.0)
	var la := rel.lado
	var a := Vector2((g.x + g.y * la * s.x) / (1.0 + s.x * s.x), (g.z + g.y * la * s.y) / (1.0 + s.y * s.y))
	var pega := G * 0.0022 / (r * r) # quanto a tensao aguenta
	var v := _v[i]
	if _e[i] == PRESA and a.length() > pega: _e[i] = CORRE
	if _e[i] == CORRE:
		v = (v + a * d) * exp(-d * (2.2 + 0.52 / r))
		if v.length() < 0.07 and a.length() < pega: v = Vector2.ZERO; _e[i] = PRESA
		if absf(_y[i] - h) < 0.14: # enquanto desce a parede, nao avanca
			var z := v * d
			p += z
			_l[i] += z.length()
			if _l[i] > 0.26 and r > 0.085 and v.length() > 0.5: # deixa contas pelo caminho
				_l[i] = randf_range(-0.12, 0.05)
				var f := r * randf_range(0.28, 0.42)
				nasce(p - v.normalized() * r * 1.5, f)
				r = pow(maxf(r * r * r - f * f * f, 0.00002), 0.3333)
	h = rel.alt(p.x, p.y)
	_y[i] = move_toward(_y[i], h, d * (3.2 + v.length() * 2.5))
	_p[i] = p; _v[i] = v; _r[i] = r
	for vao in vaos: # caiu na agua
		if vao.visible and vao.dentro(p) and _y[i] < vao.altura(p): vao.vol += r * r * r * 2.0; vao.agita = minf(1.0, vao.agita + 0.05); _apaga(i); return
	var nl := Vector3(-s.x, la, -s.y).normalized()
	var nn := (t.basis * nl).normalized()
	var o := t * Vector3(p.x, la * _y[i], p.y)
	if (h <= rel.fora + 0.03 and _y[i] <= rel.fora + 0.5) or (nn.y < -0.25 and r > 0.075): # passou da borda, ou pendurada e pesada
		_e[i] = CAI; _q[i] = o; _u[i] = t.basis * Vector3(v.x, 0, v.y) * 0.6
		return
	_w[i] = maxf(0.0, _w[i] - d * 2.6)
	var tr := 1.0 + 0.24 * _w[i] * sin(_w[i] * 26.0)
	var vm := t.basis * Vector3(v.x, la * (s.x * v.x + s.y * v.y), v.y)
	var x := vm if vm.length() > 0.12 else t.basis.x
	x = x - nn * x.dot(nn)
	x = x.normalized() if x.length() > 0.001 else nn.cross(Vector3.FORWARD).normalized()
	var es := minf(vm.length() * 0.11, 0.9)
	var alto := minf(r * 0.62, 0.052 + r * 0.16)
	multimesh.set_instance_transform(i, Transform3D(Basis(x * r * (1.0 + es) * tr, nn * alto / tr, x.cross(nn) * r * tr / sqrt(1.0 + es)), o))
	multimesh.set_instance_custom_data(i, Color(es, 0, 0, 0))
func _cai(i: int, d: float) -> void:
	_u[i].y -= 44.0 * d
	_q[i] += _u[i] * d
	if _q[i].y <= piso:
		if ao_pingar.is_valid(): ao_pingar.call(_q[i], _r[i])
		if _som <= 0.0 and _r[i] > 0.06: _som = 0.16; Som.toca("gota", clampf(_r[i] * 3.0, 0.12, 0.4), clampf(0.12 / _r[i], 0.8, 1.6))
		_apaga(i); return
	var r := _r[i] * 0.8
	var e := 1.0 + minf(absf(_u[i].y) * 0.05, 0.8)
	multimesh.set_instance_transform(i, Transform3D(Basis(Vector3(r, 0, 0), Vector3(0, r * e * 1.6, 0), Vector3(0, 0, r)), _q[i]))
func _junta(i: int) -> void:
	if _e[i] != PRESA and _e[i] != CORRE: return
	var p := _p[i]
	var r := _r[i]
	for o in N:
		if o == i or (_e[o] != PRESA and _e[o] != CORRE): continue
		var s := r + _r[o]
		var q := _p[o].distance_squared_to(p)
		if q > s * s * 1.9 or absf(_y[o] - _y[i]) > 0.15: continue
		if q > s * s * 0.72: # perto: uma puxa a outra
			var m := o if _r[o] < r else i
			var para := (_p[i] if m == o else _p[o]) - _p[m]
			_v[m] += para.normalized() * 1.1; _e[m] = CORRE
			continue
		var a := r * r * r
		var b := _r[o] * _r[o] * _r[o]
		_p[i] = (p * a + _p[o] * b) / (a + b); _v[i] = (_v[i] * a + _v[o] * b) / (a + b)
		_r[i] = minf(pow(a + b, 0.3333), 0.23); _w[i] = 1.0; _e[i] = CORRE
		_apaga(o)
		return
