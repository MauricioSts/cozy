class_name Provisorio extends RefCounted
## Formas simples, nas medidas certas, para as pecas que o Blender ainda nao fez. Some quando a ultima chegar.
const COR := {"termico": Color(0.95, 0.92, 0.85), "termico_tampa": Color(0.80, 0.18, 0.14), "pao": Color(0.92, 0.72, 0.38), "assadeira": Color(0.22, 0.23, 0.26), "massa_tigela": Color(0.86, 0.83, 0.76), "massa": Color(0.96, 0.91, 0.72),
	"amassador": Color(0.70, 0.72, 0.75), "abobora0": Color(0.95, 0.55, 0.12), "abobora1": Color(0.95, 0.55, 0.12), "abobora2": Color(0.95, 0.55, 0.12), "grao_milho": Color(1.0, 0.80, 0.20), "sabugo": Color(0.93, 0.86, 0.62), "copinho": Color(0.95, 0.90, 0.80),
	"kiwi": Color(0.45, 0.33, 0.18), "kiwi_meia": Color(0.52, 0.72, 0.22), "kiwi_casca": Color(0.55, 0.45, 0.25), "queijo_branco": Color(0.98, 0.97, 0.92), "queijo_mordido": Color(0.98, 0.97, 0.92), "colherzinha": Color(0.35, 0.62, 0.80), "saquinho": Color(0.80, 0.60, 0.40),
	"galinha": Color(0.97, 0.95, 0.90), "galinha_base": Color(0.80, 0.25, 0.20), "forno": Color(0.90, 0.88, 0.82), "forno_porta": Color(0.25, 0.26, 0.28), "forno_grade": Color(0.6, 0.6, 0.62), "gorro": Color(0.75, 0.25, 0.22), "cachecol": Color(0.90, 0.75, 0.40), "luvas": Color(0.40, 0.55, 0.70),
	"forno_x": Color.WHITE, "armario": Color(0.55, 0.70, 0.62), "dente": Color(1.0, 0.99, 0.95), "moeda": Color(0.85, 0.70, 0.35), "abobora_meia": Color(0.92, 0.50, 0.12), "pao_rasgo": Color(0.98, 0.93, 0.75)}
static func _c(t: Vector3, y := -1.0) -> Mesh: ## caixa sentada no chao
	var st := SurfaceTool.new()
	var b := BoxMesh.new()
	b.size = t
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.append_from(b, 0, Transform3D(Basis.IDENTITY, Vector3(0, t.y * 0.5 if y < 0.0 else y, 0)))
	return st.commit()
static func _r(raio: float, alt: float, em := 0.0, cima := -1.0) -> Mesh:
	var st := SurfaceTool.new()
	var b := CylinderMesh.new()
	b.bottom_radius = raio; b.top_radius = raio if cima < 0.0 else cima; b.height = alt; b.radial_segments = 32
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.append_from(b, 0, Transform3D(Basis.IDENTITY, Vector3(0, em + alt * 0.5, 0)))
	return st.commit()
static func _e(t: Vector3, meia := false, em := 0.0) -> Mesh:
	var st := SurfaceTool.new()
	var b := SphereMesh.new()
	b.radius = 1.0; b.height = 1.0 if meia else 2.0; b.is_hemisphere = meia; b.radial_segments = 32; b.rings = 14
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.append_from(b, 0, Transform3D(Basis.from_scale(t), Vector3(0, em, 0)))
	return st.commit()
static func _cs(l: Array) -> Mesh: ## varias caixas: [canto, canto]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Array in l:
		var b := BoxMesh.new()
		b.size = (q[1] as Vector3) - (q[0] as Vector3)
		st.append_from(b, 0, Transform3D(Basis.IDENTITY, ((q[1] as Vector3) + (q[0] as Vector3)) * 0.5))
	return st.commit()
static func malha(nome: String) -> Mesh:
	match nome:
		"forno": return _cs([[Vector3(-8.5, -3.2, -0.4), Vector3(8.5, 0, 0)], [Vector3(-8.5, -14.6, -0.4), Vector3(-6.3, -3.2, 0)], [Vector3(6.3, -14.6, -0.4), Vector3(8.5, -3.2, 0)], [Vector3(-6.3, -14.6, -0.4), Vector3(6.3, -12.8, 0)],
			[Vector3(-6.5, -13.0, -9.2), Vector3(6.5, -3.4, -9.0)], [Vector3(-6.5, -13.0, -9.0), Vector3(-6.3, -3.4, -0.2)], [Vector3(6.3, -13.0, -9.0), Vector3(6.5, -3.4, -0.2)], [Vector3(-6.3, -13.0, -9.0), Vector3(6.3, -12.8, -0.2)], [Vector3(-6.3, -3.6, -9.0), Vector3(6.3, -3.4, -0.2)],
			[Vector3(-5.4, -2.1, 0), Vector3(-4.2, -0.9, 0.4)], [Vector3(-1.8, -2.1, 0), Vector3(-0.6, -0.9, 0.4)], [Vector3(1.8, -2.1, 0), Vector3(3.0, -0.9, 0.4)], [Vector3(5.0, -2.1, 0), Vector3(6.2, -0.9, 0.4)]])
		"forno_porta": return _cs([[Vector3(-7.2, 0, 0), Vector3(7.2, 1.95, 0.55)], [Vector3(-7.2, 7.45, 0), Vector3(7.2, 9.7, 0.55)], [Vector3(-7.2, 1.95, 0), Vector3(-5.45, 7.45, 0.55)], [Vector3(5.45, 1.95, 0), Vector3(7.2, 7.45, 0.55)], [Vector3(-5.6, 8.5, 0.75), Vector3(5.6, 8.95, 1.15)]])
		"forno_grade":
			var g: Array = []
			for i in 15: g.append([Vector3(-6.2 + i * 0.88, -0.05, -4.0), Vector3(-6.12 + i * 0.88, 0.03, 4.0)])
			for z: float in [-4.0, 0.0, 3.92]: g.append([Vector3(-6.25, -0.10, z), Vector3(6.25, -0.02, z + 0.10)])
			return _cs(g)
		"armario": return _cs([[Vector3(-5.1, -14.6, -0.4), Vector3(5.1, 0, -0.1)], [Vector3(-4.8, -14.0, -0.1), Vector3(4.8, -0.4, 0.2)], [Vector3(-4.2, -4.6, 0.2), Vector3(-3.9, -2.0, 0.6)]])
		"termico": return _cs([[Vector3(-1.72, 0, -1.12), Vector3(1.72, 0.10, 1.12)], [Vector3(-1.72, 0.10, -1.12), Vector3(-1.52, 0.60, 1.12)], [Vector3(1.52, 0.10, -1.12), Vector3(1.72, 0.60, 1.12)], [Vector3(-1.52, 0.10, -1.12), Vector3(1.52, 0.60, -0.92)], [Vector3(-1.52, 0.10, 0.92), Vector3(1.52, 0.60, 1.12)]])
		"termico_tampa": return _c(Vector3(3.46, 0.16, 2.26))
		"pao": return _e(Vector3(0.62, 0.52, 0.60), true)
		"pao_rasgo": return _e(Vector3(0.06, 0.24, 0.30), false, 0.24)
		"assadeira": return _c(Vector3(6.7, 0.10, 2.1))
		"massa_tigela": return _r(0.95, 0.85, 0.0, 1.30)
		"massa": return _e(Vector3(1.05, 0.55, 1.05), true, 0.45)
		"amassador": return _r(0.16, 4.2)
		"abobora0", "abobora1", "abobora2": return _c(Vector3(0.50, 0.42, 0.50))
		"grao_milho": return _e(Vector3(0.095, 0.11, 0.080))
		"sabugo":
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			st.append_from(_r(0.52, 4.0, -2.0), 0, Transform3D(Basis(Vector3.BACK, PI / 2), Vector3.ZERO))
			return st.commit()
		"copinho": return _cs([[Vector3(-0.82, 0, -0.52), Vector3(0.82, 0.05, 0.52)], [Vector3(-0.82, 0.05, -0.52), Vector3(-0.76, 0.74, 0.52)], [Vector3(0.76, 0.05, -0.52), Vector3(0.82, 0.74, 0.52)], [Vector3(-0.76, 0.05, -0.52), Vector3(0.76, 0.74, -0.46)], [Vector3(-0.76, 0.05, 0.46), Vector3(0.76, 0.74, 0.52)]])
		"kiwi": return _e(Vector3(0.86, 0.95, 0.86), false, 0.90)
		"kiwi_meia": return _r(0.62, 0.78, 0.0, 0.85)
		"kiwi_casca": return _r(0.62, 0.50, 0.0, 0.85)
		"queijo_branco": return _c(Vector3(1.08, 0.78, 1.08))
		"queijo_mordido": return _c(Vector3(0.80, 0.78, 1.08))
		"colherzinha": return _c(Vector3(2.86, 0.20, 0.50))
		"saquinho": return _c(Vector3(0.70, 0.86, 0.16))
		"galinha": return _e(Vector3(0.72, 0.80, 0.80), false, 1.10)
		"galinha_base": return _r(0.82, 0.42)
		"gorro": return _e(Vector3(1.1, 1.3, 0.9), false, -1.2)
		"cachecol": return _c(Vector3(0.9, 4.2, 0.4), -2.1)
		"luvas": return _c(Vector3(1.8, 0.35, 1.2))
		"dente": return _e(Vector3(0.20, 0.24, 0.16), false, 0.16)
		"moeda": return _r(0.42, 0.07)
		"abobora_meia": return _e(Vector3(1.9, 1.9, 1.9), true)
	return _c(Vector3.ONE)
