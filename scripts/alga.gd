class_name Alga extends MeshInstance3D
## A tira de alga em que o bolinho de arroz se senta. A ponta que sobra na frente sobe com a mao e se deita no arroz. A malha e fixa: quem dobra e o sombreador.
const LARG := 0.84
const ATRAS := 0.74 ## quanto ela vai para tras do meio do bolinho
const BEIRA := 0.80 ## onde o arroz acaba: dali em diante ela esta solta
const SOLTA := 0.90 ## o comprimento da ponta
static var _malha: ArrayMesh
var _s: ShaderMaterial
var dobra := 0.0: ## 0 = estendida no balcao, 1 = deitada no arroz
	set(v): dobra = v; _s.set_shader_parameter("dobra", v)
func _init() -> void:
	if _malha == null: _malha = _faz()
	mesh = _malha
	_s = Liquido.mat("alga", {"t_cor": load("res://arte/alga_tira_cor.webp"), "t_normal": load("res://arte/alga_tira_normal.webp"), "t_orm": load("res://arte/alga_tira_orm.webp")})
	material_override = _s
	custom_aabb = AABB(Vector3(-LARG * 0.5, 0, -ATRAS), Vector3(LARG, 1.2, ATRAS + BEIRA + SOLTA))
	set_meta("aabb", AABB(Vector3(-LARG * 0.5, 0, -ATRAS), Vector3(LARG, 0.05, ATRAS + BEIRA + SOLTA)))
	set_meta("sem_corpo", true)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
## a mesma conta do sombreador: onde fica, em z e y, o ponto que esta a s da beira do arroz
static func curva(d: float, s: float) -> Vector2:
	const N := 12
	var p := Vector2.ZERO
	for i in N:
		var x := s * (i + 0.5) / N
		p += Vector2.from_angle(d * (1.60 * smoothstep(0.0, 0.20, x) + 0.95 * smoothstep(0.62, 0.90, x))) * (s / N)
	return p
func ponta(d := dobra) -> Vector3: ## no mundo, onde a mao pega
	var q := curva(d, SOLTA * 0.86)
	return global_transform * Vector3(0, q.y + 0.03, BEIRA + q.x)
static func _faz() -> ArrayMesh:
	const A := 34
	const B := 6
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var n := PackedVector3Array()
	var t := PackedFloat32Array()
	var ix := PackedInt32Array()
	for a in A + 1:
		var z := lerpf(-ATRAS, BEIRA, a / 8.0) if a <= 8 else BEIRA + SOLTA * (a - 8.0) / (A - 8.0)
		var borda := 0.012 * sin(z * 9.0) + 0.006 * sin(z * 23.0) # folha rasgada a mao: a beirada nao e reta
		for b in B + 1:
			var x := (b / float(B) - 0.5) * LARG * (1.0 + borda)
			v.append(Vector3(x, 0.022 + 0.008 * sin(z * 5.0 + x * 7.0), z)); n.append(Vector3.UP); t.append_array([1.0, 0.0, 0.0, 1.0])
			u.append(Vector2(0.1913 + 0.40889 * x, 0.5 + 0.40889 * (z - (BEIRA + SOLTA - ATRAS) * 0.5) * 0.96)) # a face de cima da peca assada e plana na textura
	for a in A:
		for b in B:
			var q := a * (B + 1) + b
			ix.append_array([q, q + 1, q + B + 1, q + 1, q + B + 2, q + B + 1])
	var m := []
	m.resize(Mesh.ARRAY_MAX)
	m[Mesh.ARRAY_VERTEX] = v; m[Mesh.ARRAY_NORMAL] = n; m[Mesh.ARRAY_TANGENT] = t; m[Mesh.ARRAY_TEX_UV] = u; m[Mesh.ARRAY_INDEX] = ix
	var r := ArrayMesh.new()
	r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m)
	return r
