class_name FioMel extends MeshInstance3D
## O fio de mel. Cada pedacinho cai reto do lugar em que se soltou do pegador: quando a mao anda, o fio vem atras, em curva, e so depois
## chega embaixo. La ele nao se deita logo: gira em cima de si mesmo e deixa voltinhas.
const PTS := 24
const V0 := 0.85 ## com que pressa ele se solta
const G := 15.0 ## o mel segura a propria queda
var ponta := Vector3.ZERO ## de onde ele sai agora
var chao := 0.0 ## a altura em que pousa
var abre := false ## esta saindo?
var grosso := 0.062 ## raio la em cima
var pousa := Vector3.ZERO ## onde esta caindo agora
var chega := 0.0 ## quanto mel esta caindo ali
var vazao := 0.0
var _h: Array = [] ## de onde ele saiu a cada instante: [instante, lugar, quanto]
var _t := 0.0
var _gota := 0.0
var _p := PackedVector4Array()
func _init() -> void:
	mesh = Liquido.tubo()
	material_override = Liquido.mat("mel_fio")
	set_meta("sem_corpo", true)
	_p.resize(PTS)
	visible = false
static func queda(a: float) -> float: return V0 * a + 0.5 * G * a * a
static func demora(alto: float) -> float: return (sqrt(V0 * V0 + 2.0 * G * maxf(alto, 0.0)) - V0) / G
func anda(dt: float) -> void:
	_t += dt
	if abre: vazao = minf(1.0, vazao + dt * 5.0); _gota = 0.30
	elif vazao > 0.0: vazao = maxf(0.0, vazao - dt * 3.4 * (0.25 + vazao)) - 0.0002
	var q := maxf(0.0, vazao)
	if not abre and q <= 0.0 and _gota > 0.0: # solto, o fio afina, arrebenta, e uma gota ainda se junta na ponta e cai
		_gota -= dt
		if _gota < 0.10 and _gota > 0.03: q = 0.75
	_h.push_front([_t, ponta, q])
	while _h.size() > 2 and _t - float(_h[-2][0]) > 1.4: _h.pop_back()
	var tudo := demora(ponta.y - chao)
	var caixa := AABB(ponta, Vector3.ZERO)
	var ha := false
	var vel := 0.0
	if _h.size() > 3: vel = Vector2(_h[0][1].x - _h[3][1].x, _h[0][1].z - _h[3][1].z).length() / maxf(0.001, float(_h[0][0]) - float(_h[3][0]))
	var volta := 0.075 * (1.0 - smoothstep(1.0, 7.0, vel))
	var k := 0
	for i in PTS:
		var a := tudo * i / (PTS - 1)
		while k < _h.size() - 2 and _t - float(_h[k + 1][0]) < a: k += 1
		var x: Array = _h[k]
		var y: Array = _h[mini(k + 1, _h.size() - 1)]
		var f := clampf((_t - a - float(x[0])) / minf(-0.0001, float(y[0]) - float(x[0])), 0.0, 1.0)
		var p: Vector3 = (x[1] as Vector3).lerp(y[1], f)
		var v := lerpf(x[2], y[2], f)
		p.y = maxf(chao, p.y - queda(a))
		var fundo := smoothstep(0.62, 1.0, float(i) / (PTS - 1))
		p += Vector3(cos(_t * 15.0), 0, sin(_t * 15.0)) * volta * fundo
		var r := grosso * sqrt(v) * pow(V0 / (V0 + G * a), 0.36) * (1.0 + 0.9 * smoothstep(0.93, 1.0, float(i) / (PTS - 1)))
		if i == 0: r *= 1.35
		_p[i] = Vector4(p.x, p.y, p.z, r)
		if v > 0.01: ha = true
		caixa = caixa.expand(p)
		if i == PTS - 1: pousa = p; chega = v
	visible = ha
	(material_override as ShaderMaterial).set_shader_parameter("p", _p)
	custom_aabb = caixa.grow(0.3); set_meta("aabb", custom_aabb)
