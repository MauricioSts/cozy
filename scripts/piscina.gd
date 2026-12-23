class_name Piscina extends MeshInstance3D
## Agua num vao da peca. Sobe com o jato, fica na horizontal quando a peca inclina, balanca, transborda e escoa.
var rel: Relevo
var centro: Vector2 ## do vao, nos eixos da peca
var meia: Vector2
var fundo := 0.0
var borda := 0.0
var redonda := false
var vol := 0.0
var sup := 0.0
var incl := Vector2.ZERO
var agita := 0.0
var _s: ShaderMaterial
var _bal := Vector2.ZERO
var _bv := Vector2.ZERO
var _pos := Vector3.ZERO
var _vel := Vector3.ZERO
var _forca := 0.0
static var _placa: PlaneMesh
## mede o vao no relevo a partir do meio: fundo, paredes e a borda mais baixa. Devolve null se a peca for rasa.
static func no_vao(me: Node3D, r: Relevo, c: Vector2, ma: Mascara, larga := Vector2(3.7, 2.9), redondo := false) -> Piscina:
	var f := r.alt(c.x, c.y)
	var lados: Array[float] = []
	var cr := 99.0
	for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var lim := larga.x if d.x != 0.0 else larga.y
		var alto := r.crista(c, c + d * (lim + 0.5))
		var x := 0.0
		while x < lim and r.alt(c.x + d.x * x, c.y + d.y * x) < lerpf(f, alto, 0.55): x += 0.04
		cr = minf(cr, r.crista(c + d * maxf(0.0, x - 0.1), c + d * (x + 0.40)))
		lados.append(x)
	if cr - f < 0.12: return null
	var p := Piscina.new()
	p.rel = r; p.fundo = f; p.borda = cr - 0.02; p.redonda = redondo
	p.centro = c + Vector2(lados[1] - lados[0], lados[3] - lados[2]) * 0.5
	p.meia = Vector2(lados[0] + lados[1], lados[2] + lados[3]) * 0.5
	p._monta(me, ma)
	return p
static func na_cuba(pai: Node3D, r: Relevo, c: Vector2, m: Vector2, f: float) -> Piscina:
	var p := Piscina.new()
	p.rel = r; p.centro = c; p.meia = m; p.fundo = f; p.borda = f + 1.2
	p._monta(pai, null)
	p._s.set_shader_parameter("cuba", 1.0)
	return p
func _monta(pai: Node3D, ma: Mascara) -> void:
	if _placa == null:
		_placa = PlaneMesh.new()
		_placa.size = Vector2(2, 2); _placa.subdivide_width = 26; _placa.subdivide_depth = 26
	mesh = Liquido.disco() if redonda else _placa
	_s = Liquido.mat("piscina", {"escala": meia + Vector2(0.06, 0.06), "fundo": fundo, "centro": centro, "lado": rel.lado})
	if ma:
		_s.set_shader_parameter("mascara", ma.tex)
		_s.set_shader_parameter("mapa", Vector4(ma.centro.x, ma.centro.y, ma.meio.x, ma.meio.y))
	material_override = _s
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	set_meta("sem_corpo", true)
	var cx := AABB(Vector3(-meia.x, fundo, -meia.y), Vector3(meia.x * 2, borda - fundo + 0.1, meia.y * 2))
	custom_aabb = cx.grow(1.0); set_meta("aabb", cx)
	pai.add_child(self)
	position = Vector3(centro.x, 0, centro.y)
	if rel.lado < 0.0: rotation.x = PI
	visible = false
	_pos = global_position
func area() -> float: return meia.x * meia.y * (PI if redonda else 4.0)
func cheia() -> float: return vol / (area() * (borda - fundo)) ## 0..1
func dentro(p: Vector2) -> bool: ## ponto nos eixos da peca
	var d := p - centro
	return d.length() < meia.x if redonda else absf(d.x) < meia.x and absf(d.y) < meia.y
func altura(p: Vector2) -> float: ## superficie da agua naquele ponto
	var d := p - centro
	return sup + incl.x * d.x + incl.y * d.y * rel.lado
## o jato bate aqui
func bate(p: Vector2, f: float) -> void:
	_forca = maxf(_forca, f)
	_s.set_shader_parameter("bate", (p - centro) * Vector2(1.0, rel.lado))
## avanca a agua; devolve o volume que passou da borda agora
func passo(dt: float) -> float:
	var up := global_basis.orthonormalized().transposed() * Vector3.UP
	var k := maxf(up.y, 0.12)
	var v := (global_position - _pos) / maxf(dt, 0.0001)
	_pos = global_position
	var ac := (v - _vel).limit_length(30.0)
	_vel = v
	_bv += -Vector2(ac.x, ac.z * 1.0) * 0.022 - (_bal * 70.0 + _bv * 3.0) * minf(dt, 0.033)
	_bal = (_bal + _bv * minf(dt, 0.033)).limit_length(0.16)
	incl = Vector2(-up.x / k, -up.z / k).limit_length(6.0) + _bal
	agita = lerpf(agita, clampf(_bv.length() * 0.5 + _forca * 0.35, 0.0, 1.0), 1.0 - exp(-dt * 4.0))
	var q := 0.886 if redonda else 1.0
	var w := meia.x * 2.0 * q
	var l := meia.y * 2.0 * q
	var alt := borda - fundo
	var tg := absf(incl.y)
	var cap := w * (l * alt - l * l * tg * 0.5) if tg * l <= alt else w * alt * alt / (2.0 * tg)
	if up.y <= 0.0: cap = 0.0
	var sai := 0.0
	if vol > cap: sai = minf(vol - cap, (vol - cap) * (1.0 - exp(-dt * 6.0)) + dt * 0.4)
	vol -= sai
	var c := minf(vol, cap + w * l * 0.04) / w
	var yl := sqrt(2.0 * tg * c) if 2.0 * c <= l * l * tg else c / l + l * tg * 0.5 # altura no lado mais baixo
	sup = fundo + yl - tg * l * 0.5
	mostra(dt)
	return sai
func mostra(dt: float) -> void:
	_forca = maxf(0.0, _forca - dt * 3.0)
	visible = vol > area() * 0.006
	if not visible: return
	_s.set_shader_parameter("sup", sup); _s.set_shader_parameter("incl", incl)
	_s.set_shader_parameter("forca", _forca); _s.set_shader_parameter("agita", agita)
func poe(k: String, v: Variant) -> void: _s.set_shader_parameter(k, v)
