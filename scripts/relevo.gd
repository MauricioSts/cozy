class_name Relevo extends RefCounted
## Altura de qualquer malha vista de cima. Esponja, pano, gotas e agua andam por ela sem atravessar nada,
## e uma lancheira nova funciona sem medir nada a mao.
const RX := 76
const RY := 58
static var _cache := {}
static var _obra := {} ## contas em andamento, fora do fio principal
var g := PackedFloat32Array()
var meio: Vector2 ## meia largura coberta, ja com a folga em volta
var centro: Vector2
var lado := 1.0 ## -1 = a peca esta de cabeca para baixo (tampa na pia)
var fora := 0.0 ## altura de quem ja saiu da peca
## comeca a conta sem travar o quadro; de() espera se ainda nao terminou
static func prepara(m: Mesh, me: Vector2, ce: Vector2, la := 1.0, fo := 0.0) -> void:
	var k := [m, la]
	if _cache.has(k): return
	var r := Relevo.new()
	r.meio = me + Vector2(0.8, 0.8); r.centro = ce; r.lado = la; r.fora = fo
	var partes: Array = []
	for s in m.get_surface_count():
		var ar := m.surface_get_arrays(s)
		partes.append([ar[Mesh.ARRAY_VERTEX], ar[Mesh.ARRAY_INDEX]])
	_cache[k] = r
	_obra[k] = WorkerThreadPool.add_task(r._varre.bind(partes))
static func de(m: Mesh, me: Vector2, ce: Vector2, la := 1.0, fo := 0.0) -> Relevo:
	prepara(m, me, ce, la, fo)
	var k := [m, la]
	if _obra.has(k): WorkerThreadPool.wait_for_task_completion(_obra[k]); _obra.erase(k)
	return _cache[k]
func _varre(partes: Array) -> void:
	var h := PackedFloat32Array()
	h.resize(RX * RY); h.fill(fora)
	var esc := Vector2(RX, RY) / (meio * 2.0)
	var o := (meio - centro) * esc
	for q: Array in partes:
		var v: PackedVector3Array = q[0]
		var ix: PackedInt32Array = q[1]
		for t in range(0, ix.size(), 3):
			var a := v[ix[t]]
			var b := v[ix[t + 1]]
			var c := v[ix[t + 2]]
			var ax := a.x * esc.x + o.x
			var ay := a.z * esc.y + o.y
			var bx := b.x * esc.x + o.x
			var by := b.z * esc.y + o.y
			var cx := c.x * esc.x + o.x
			var cy := c.z * esc.y + o.y
			var x0 := maxi(0, int(minf(ax, minf(bx, cx))))
			var x1 := mini(RX - 1, int(maxf(ax, maxf(bx, cx))))
			var y0 := maxi(0, int(minf(ay, minf(by, cy))))
			var y1 := mini(RY - 1, int(maxf(ay, maxf(by, cy))))
			if x1 - x0 <= 1 and y1 - y0 <= 1: # triangulo pequeno: vale para a celula toda
				var hy := maxf(a.y * lado, maxf(b.y * lado, c.y * lado))
				for y in range(y0, y1 + 1):
					for x in range(x0, x1 + 1):
						if h[y * RX + x] < hy: h[y * RX + x] = hy
				continue
			var de_ := (by - cy) * (ax - cx) + (cx - bx) * (ay - cy)
			if absf(de_) < 1e-6: continue
			for y in range(y0, y1 + 1):
				for x in range(x0, x1 + 1):
					var u := ((by - cy) * (x + 0.5 - cx) + (cx - bx) * (y + 0.5 - cy)) / de_
					var w := ((cy - ay) * (x + 0.5 - cx) + (ax - cx) * (y + 0.5 - cy)) / de_
					if u < -0.02 or w < -0.02 or u + w > 1.02: continue
					var hy := (a.y * u + b.y * w + c.y * (1.0 - u - w)) * lado
					if h[y * RX + x] < hy: h[y * RX + x] = hy
	g = h
func alt(x: float, z: float) -> float:
	var u := ((x - centro.x) / meio.x * 0.5 + 0.5) * RX - 0.5
	var w := ((z - centro.y) / meio.y * 0.5 + 0.5) * RY - 0.5
	if u < 0.0 or w < 0.0 or u >= RX - 1 or w >= RY - 1: return fora
	var i := int(w) * RX + int(u)
	var fu := u - int(u)
	return lerpf(lerpf(g[i], g[i + 1], fu), lerpf(g[i + RX], g[i + RX + 1], fu), w - int(w))
func inclina(x: float, z: float) -> Vector2: ## quanto sobe em x e em z
	const E := 0.10
	return Vector2(alt(x + E, z) - alt(x - E, z), alt(x, z + E) - alt(x, z - E)) / (2.0 * E)
## altura mais alta num segmento: serve para achar a borda por onde a agua transborda
func crista(a: Vector2, b: Vector2) -> float:
	var r := -9.0
	for i in 13:
		var p := a.lerp(b, i / 12.0)
		r = maxf(r, alt(p.x, p.y))
	return r
