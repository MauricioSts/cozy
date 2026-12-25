class_name Molde extends MeshInstance3D
## O papel recortado que deita em cima do bolo: o acucar so passa pelas bandeirinhas. Ao sair, solta de um lado e se enrola para o outro.
const LADO := 4.2
var solta := 0.0: set = _solta ## 0 = deitado, 1 = inteiro no ar
var _s: ShaderMaterial
static var _malha: Mesh
func _init() -> void:
	if _malha == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		const A := 40
		for i in A + 1:
			for k in A + 1: st.set_uv(Vector2(float(i) / A, float(k) / A)); st.add_vertex(Vector3((float(i) / A - 0.5) * LADO, 0, (float(k) / A - 0.5) * LADO))
		_malha = Pecas.tece(st, A, A)
	mesh = _malha
	_s = Liquido.mat("molde", {"acucar": Bolo.neve()})
	material_override = _s
	custom_aabb = AABB(Vector3(-2.6, -0.6, -2.6), Vector3(5.2, 4.2, 5.2))
	set_meta("aabb", AABB(Vector3(-LADO / 2, 0, -LADO / 2), Vector3(LADO, 0.06, LADO)))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
func _solta(k: float) -> void:
	solta = k
	_s.set_shader_parameter("solta", k)
func formas() -> Array: return [[Jogo._cx(LADO, 0.05, LADO), Transform3D(Basis.IDENTITY, Vector3(0, 0.03, 0))]]
