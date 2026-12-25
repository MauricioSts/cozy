class_name Fogareiro extends Node3D
## Fogareiro eletrico de duas bocas, com a serpentina que fica vermelha, um botao e uma luzinha para cada uma.
const BOCAS := [Vector3(-1.62, 0.555, -0.10), Vector3(1.62, 0.555, -0.10)]
const BOTAO := Vector3(1.62, 0.30, 1.65) ## o da direita; o da esquerda e o espelho
var botao: Array[MeshInstance3D] = []
var calor := [0.0, 0.0] ## quanto cada serpentina ja esquentou
var ligada := [false, false]
var _brasa: Array[StandardMaterial3D] = []
var _luz: Array[OmniLight3D] = []
var _piloto: Array[StandardMaterial3D] = []
static var _espiral: Mesh
func _init() -> void:
	var c := Pecas.criar("fogareiro")
	c.set_meta("som", "toque_metal")
	add_child(c)
	if _espiral == null:
		var pts := PackedVector3Array()
		for i in 111:
			var a := TAU * 3.5 * i / 110.0
			var r := lerpf(0.26, 1.16, i / 110.0)
			pts.append(Vector3(cos(a) * r, 0.0, sin(a) * r))
		_espiral = Etapas.tubo(pts, 0.062)
	for i in 2:
		var l := -1.0 if i == 0 else 1.0
		var b := Pecas.criar("botao_fogareiro")
		b.name = "botao%d" % i; b.position = Vector3(l * BOTAO.x, BOTAO.y, BOTAO.z); b.set_meta("som", "interruptor")
		add_child(b); botao.append(b)
		var m := MeshInstance3D.new()
		m.mesh = _espiral; m.position = BOCAS[i] + Vector3(0, 0.02, 0); m.set_meta("sem_corpo", true)
		var s := StandardMaterial3D.new()
		s.albedo_color = Color(0.13, 0.12, 0.12); s.roughness = 0.55; s.metallic = 0.4
		s.emission_enabled = true; s.emission = Color(1.0, 0.20, 0.04); s.emission_energy_multiplier = 0.0
		m.material_override = s
		add_child(m); _brasa.append(s)
		var o := OmniLight3D.new()
		o.light_color = Color(1.0, 0.36, 0.10); o.light_energy = 0.0; o.omni_range = 2.8; o.omni_attenuation = 1.4; o.visible = false
		o.position = BOCAS[i] + Vector3(0, 0.18, 0)
		add_child(o); _luz.append(o)
		var p := MeshInstance3D.new()
		var e := SphereMesh.new()
		e.radius = 0.075; e.height = 0.10; e.radial_segments = 16; e.rings = 6
		p.mesh = e; p.position = Vector3(l * (BOTAO.x - 0.62), BOTAO.y, BOTAO.z + 0.01); p.set_meta("sem_corpo", true)
		var q := StandardMaterial3D.new()
		q.albedo_color = Color(0.45, 0.10, 0.07); q.roughness = 0.2; q.emission_enabled = true; q.emission = Color(1.0, 0.30, 0.12); q.emission_energy_multiplier = 0.0
		p.material_override = q
		add_child(p); _piloto.append(q)
func liga(i: int, v := true) -> void: ## o clique do botao; o calor vem depois
	if ligada[i] == v: return
	ligada[i] = v
	Som.toca("interruptor", 0.8, 1.15 if v else 0.95)
	create_tween().tween_property(botao[i], "rotation:z", -2.1 if v else 0.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_piloto[i].emission_energy_multiplier = 3.0 if v else 0.0
func _process(dt: float) -> void:
	for i in 2:
		var alvo := 1.0 if ligada[i] else 0.0
		if is_equal_approx(calor[i], alvo): continue
		calor[i] = move_toward(calor[i], alvo, dt / (1.3 if ligada[i] else 3.0))
		var k := smoothstep(0.1, 1.0, calor[i] as float)
		_brasa[i].emission_energy_multiplier = 3.4 * k
		_luz[i].visible = k > 0.01; _luz[i].light_energy = (1.5 if Jogo.rico() else 0.8) * k
func formas() -> Array: return [[Jogo._cx(6.4, 0.55, 3.3), Transform3D(Basis.IDENTITY, Vector3(0, 0.275, 0))]]
