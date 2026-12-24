class_name Manga extends Node3D
## Meia manga, com a casca para baixo. A faca risca a polpa em xadrez; empurrada por baixo, ela vira do avesso e os cubos se abrem: manga ourico.
const AX := 0.72
const AZ := 1.0
const N := 2.4 ## contorno entre a elipse e o retangulo: a manga e cheinha
const FUNDO := 0.62 ## tigela: altura da polpa no meio
const MORRO := 0.36 ## virada: altura da casca no meio
const PX := 0.36 ## entre um risco e outro
const PZ := 0.50
const NADA := Vector2(2, -2)
var riscos := [PackedVector2Array([NADA, NADA, NADA]), PackedVector2Array([NADA, NADA, NADA])] ## de onde ate onde a faca ja andou: [ao comprido, de lado a lado]
var virada := 0.0
var _cubos: Array[MeshInstance3D] = []
var _casca := MeshInstance3D.new()
var _mc: ShaderMaterial
var _mp: ShaderMaterial
## so = quais cubos existem (nas sobras, ela ja comeu quase todos)
func _init(so: Array = [], pronta := false) -> void:
	var f := Vector4(FUNDO, MORRO, N, 0.0)
	_mp = Liquido.mat("manga", {"meio": Vector2(AX, AZ), "passo": Vector2(PX, PZ), "forma": f})
	_mc = Liquido.mat("manga", {"meio": Vector2(AX, AZ), "passo": Vector2(PX, PZ), "forma": Vector4(f.x, f.y, f.z, 1.0)})
	_casca.mesh = _pele(); _casca.material_override = _mc
	add_child(_casca)
	for i in 16:
		var c := MeshInstance3D.new()
		c.mesh = _cubo(i % 4, i / 4); c.material_override = _mp
		c.set_meta("c", _meio(i % 4, i / 4))
		c.visible = so.is_empty() or i in so
		add_child(c); _cubos.append(c)
	if pronta:
		for k in 2: riscos[k].fill(Vector2(-1, 2))
	_pinta()
	vira(1.0 if pronta else 0.0)
	set_meta("barra", "bola")
# ---- a forma
static func _q(x: float, z: float) -> float: return pow(pow(absf(x / AX), N) + pow(absf(z / AZ), N), 1.0 / N)
static func _bx(z: float) -> float: return AX * pow(maxf(0.0, 1.0 - pow(absf(z / AZ), N)), 1.0 / N) ## ate onde a polpa vai, na altura z
static func _bz(x: float) -> float: return AZ * pow(maxf(0.0, 1.0 - pow(absf(x / AX), N)), 1.0 / N)
static func _tigela(q: float) -> float: return FUNDO * (1.0 - sqrt(maxf(0.0, 1.0 - q * q)))
static func _altura(x: float, z: float, k: float) -> float:
	var q := minf(1.0, _q(x, z))
	return lerpf(_tigela(q), MORRO * (1.0 - q * q), k)
static func _normal(x: float, z: float, k: float) -> Vector3:
	const E := 0.02
	return Vector3(_altura(x - E, z, k) - _altura(x + E, z, k), 2.0 * E, _altura(x, z - E, k) - _altura(x, z + E, k)).normalized()
static func _lado(i: int, s: float, passo: float) -> float: return (i - 2 + s) * passo ## do risco i ao seguinte
## ponto da face cortada: s e t correm de 0 a 1 dentro da casa (i, k). As casas de fora acompanham o contorno
static func _ponto(i: int, k: int, s: float, t: float) -> Vector2:
	var fx := i == 0 or i == 3
	var fz := k == 0 or k == 3
	var sx := -1.0 if i < 2 else 1.0
	var sz := -1.0 if k < 2 else 1.0
	var u := (1.0 - s) if i < 2 else s # 0 = lado do meio
	var v := (1.0 - t) if k < 2 else t
	if fx and fz:
		var x := lerpf(PX, _bx(PZ), u)
		return Vector2(x * sx, lerpf(PZ, _bz(x), v) * sz)
	if fx: var z := _lado(k, t, PZ); return Vector2(lerpf(PX, _bx(z), u) * sx, z)
	if fz: var x := _lado(i, s, PX); return Vector2(x, lerpf(PZ, _bz(x), v) * sz)
	return Vector2(_lado(i, s, PX), _lado(k, t, PZ))
static func _meio(i: int, k: int) -> Vector2:
	var c := Vector2.ZERO
	for a in 5:
		for b in 5: c += _ponto(i, k, (a + 0.5) / 5.0, (b + 0.5) / 5.0)
	return c / 25.0
static var _cs := {}
static func _cubo(i: int, k: int) -> Mesh: ## coluna de polpa, da face cortada ate a casca. A origem fica onde ela se prende na casca
	if _cs.has(i + k * 4): return _cs[i + k * 4]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const S := [0.0, 0.05, 0.14, 0.32, 0.5, 0.68, 0.86, 0.95, 1.0]
	var c := _meio(i, k)
	var o := Vector3(c.x, _altura(c.x, c.y, 0.0), c.y)
	var g := S.size() - 1
	var ate := func(s: float, t: float) -> float: # distancia ate o risco mais perto; do lado de fora nao ha risco
		var a := 9.0
		if i > 0: a = minf(a, s * PX)
		if i < 3: a = minf(a, (1.0 - s) * PX)
		if k > 0: a = minf(a, t * PZ)
		if k < 3: a = minf(a, (1.0 - t) * PZ)
		return a
	st.set_smooth_group(0)
	for a in g + 1:
		for b in g + 1:
			var p := _ponto(i, k, S[a], S[b])
			st.set_color(Color(1, 0, 0)); st.set_uv(p); st.set_uv2(Vector2(FUNDO - _altura(p.x, p.y, 0.0), ate.call(S[a], S[b])))
			st.add_vertex(Vector3(p.x, FUNDO + 0.03 * (1.0 - minf(1.0, _q(p.x, p.y))), p.y) - o)
	for a in g:
		for b in g:
			var q := a * (g + 1) + b
			for z: int in [q, q + g + 1, q + 1, q + 1, q + g + 1, q + g + 2]: st.add_index(z)
	var n := (g + 1) * (g + 1)
	const DE := 6
	for l in 4: # quatro paredes
		st.set_smooth_group(1 + l)
		for a in g + 1:
			var s: float = [S[a], 1.0, S[g - a], 0.0][l]
			var t: float = [0.0, S[a], 1.0, S[g - a]][l]
			var p := _ponto(i, k, s, t)
			var cima := FUNDO + 0.03 * (1.0 - minf(1.0, _q(p.x, p.y)))
			var baixo := _altura(p.x, p.y, 0.0)
			for h in DE + 1:
				var y := lerpf(cima, baixo, pow(float(h) / DE, 1.4))
				st.set_color(Color(1.0 if h == 0 else 0.0, 0, 0)); st.set_uv(Vector2(p.x + (0.0 if l % 2 == 0 else (cima - y) * 0.6), p.y + (0.0 if l % 2 == 1 else (cima - y) * 0.6))); st.set_uv2(Vector2(y - baixo, 0.0 if h == 0 else 0.5))
				st.add_vertex(Vector3(p.x, y, p.y) - o)
		for a in g:
			for h in DE:
				var q := n + a * (DE + 1) + h
				for z: int in [q, q + DE + 1, q + 1, q + 1, q + DE + 1, q + DE + 2]: st.add_index(z)
		n += (g + 1) * (DE + 1)
	st.generate_normals()
	_cs[i + k * 4] = st.commit()
	return _cs[i + k * 4]
static var _pe: Mesh
static func _pele() -> Mesh: ## a casca, em aneis; o sombreador a vira do avesso
	if _pe: return _pe
	const A := 14
	const V := 56
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for l in 2:
		for i in A + 1:
			for v in V + 1:
				var f := TAU * v / V
				var d := Vector2(cos(f), sin(f))
				var r := sin(PI / 2 * i / A) * 0.999 / maxf(0.0001, _q(d.x, d.y))
				var p := d * r
				st.set_uv(p); st.set_uv2(Vector2(0.0, 1.0)); st.set_color(Color(0, 0, l)); st.set_normal(Vector3.UP if l == 0 else Vector3.DOWN)
				st.add_vertex(Vector3(p.x, 0, p.y))
	for l in 2:
		for i in A:
			for v in V:
				var q := l * (A + 1) * (V + 1) + i * (V + 1) + v
				for z: int in ([q, q + V + 1, q + 1, q + 1, q + V + 1, q + V + 2] if l == 0 else [q, q + 1, q + V + 1, q + 1, q + V + 2, q + V + 1]): st.add_index(z)
	_pe = st.commit()
	return _pe
# ---- virar
func vira(k: float) -> void: ## 0 = como foi cortada, 1 = do avesso
	virada = k
	var b := 0.0 # no meio do caminho a pele fica quase plana; o que esta mais baixo encosta na travessa
	for v: Vector2 in [Vector2.ZERO, Vector2(AX, 0), Vector2(0, AZ)]: b = minf(b, _altura(v.x, v.y, k)) if v != Vector2.ZERO else _altura(0, 0, k)
	for c in _cubos:
		var p: Vector2 = c.get_meta("c")
		var n0 := _normal(p.x, p.y, 0.0)
		var n1 := _normal(p.x, p.y, k)
		var q := Quaternion(n0, n1) if n0.dot(n1) < 0.99999 else Quaternion.IDENTITY
		c.basis = Basis(q).scaled_local(Vector3.ONE * (1.0 - 0.03 * minf(1.0, k * 3.0)))
		c.position = Vector3(p.x, _altura(p.x, p.y, k) - b, p.y)
	_casca.position.y = -b
	_mc.set_shader_parameter("vira", k)
	_mp.set_shader_parameter("solto", smoothstep(0.0, 0.25, k))
	var a := AABB(Vector3(-AX, 0, -AZ), Vector3(AX * 2.0, FUNDO + 0.03, AZ * 2.0))
	if k > 0.01: a = AABB(Vector3(-0.88, 0, -1.16), Vector3(1.76, lerpf(FUNDO, MORRO + FUNDO, k), 2.32))
	_casca.custom_aabb = a; _casca.set_meta("aabb", a)
func _pinta() -> void: _mp.set_shader_parameter("riscos_x", riscos[0]); _mp.set_shader_parameter("riscos_z", riscos[1])
func feito(eixo: int, i: int) -> bool: return riscos[eixo][i].y > 1.5
static func linha(eixo: int, i: int, t: float) -> Vector3: ## ponto do risco i, com t de 0 (frente ou esquerda) a 1
	var d := (i - 1) * (PX if eixo == 0 else PZ)
	var m := (_bz(d) if eixo == 0 else _bx(d)) * 0.97
	return Vector3(d, FUNDO + 0.03, lerpf(m, -m, t)) if eixo == 0 else Vector3(lerpf(-m, m, t), FUNDO + 0.03, d)
func eixo() -> int: return 0 if range(3).any(func(i: int) -> bool: return not feito(0, i)) else 1 ## primeiro ao comprido, depois de lado a lado
func riscada() -> bool: return range(3).all(func(i: int) -> bool: return feito(0, i) and feito(1, i))
static func onde(e: int, i: int, q: Vector3) -> float: ## em que ponto do risco i a mao esta, de 0 a 1
	var a := linha(e, i, 0.0)
	var b := linha(e, i, 1.0)
	return clampf(inverse_lerp(a.z, b.z, q.z) if e == 0 else inverse_lerp(a.x, b.x, q.x), 0.0, 1.0)
func risca(eixo: int, i: int, t: float) -> bool: ## a faca passou por t neste risco. Devolve se ele acabou agora
	if feito(eixo, i): return false
	var r: Vector2 = riscos[eixo][i]
	r = Vector2(minf(r.x, t), maxf(r.y, t))
	var fim := r.y - r.x > 0.84
	riscos[eixo][i] = Vector2(-1, 2) if fim else r
	_pinta()
	return fim
func falta(eixo: int, i: int, t: float) -> float: ## para que ponta a faca ainda tem de ir, a partir de t
	var r: Vector2 = riscos[eixo][i]
	if r.y < r.x: return 0.0 if t < 0.5 else 1.0
	return 0.0 if r.x > 1.0 - r.y else 1.0
func formas() -> Array:
	return [[Jogo._cx(1.66, 0.62 if virada < 0.5 else 0.95, 2.2), Transform3D(Basis.IDENTITY, Vector3(0, 0.31 if virada < 0.5 else 0.475, 0))]]
