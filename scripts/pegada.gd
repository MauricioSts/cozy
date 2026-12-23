@tool
class_name Pegada extends RefCounted
## O escurinho que uma peca deixa onde encosta, calculado da malha real vista de cima. Feito na importacao (arte/ao_importar.gd).
const G := 48
const MARGEM := 0.8 ## quanto o desenho passa da peca, para a sombra ter onde sumir
const ALC := 1.7 ## ate onde uma parede tira luz do balcao
static func da_malha(m: Mesh, g := G) -> Image:
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	for s in m.get_surface_count():
		var ar := m.surface_get_arrays(s)
		var b := v.size()
		v.append_array(ar[Mesh.ARRAY_VERTEX])
		for i: int in ar[Mesh.ARRAY_INDEX]: ix.append(b + i)
	return assa(v, ix, m.get_aabb(), g)
static func _seno2(t: float) -> float: return t * t / (1.0 + t * t)
static func assa(v: PackedVector3Array, ix: PackedInt32Array, cx: AABB, g := G) -> Image:
	var o := Vector3(cx.position.x - MARGEM, cx.position.y, cx.position.z - MARGEM)
	var ex := g / (cx.size.x + MARGEM * 2.0)
	var ez := g / (cx.size.z + MARGEM * 2.0)
	var alto := PackedFloat32Array(); alto.resize(g * g); alto.fill(0.0)
	var baixo := PackedFloat32Array(); baixo.resize(g * g); baixo.fill(9.0)
	for t in range(0, ix.size(), 3): # altura mais alta e mais baixa da peca em cada casa
		var a := v[ix[t]] - o
		var b := v[ix[t + 1]] - o
		var c := v[ix[t + 2]] - o
		var x0 := maxi(0, int(minf(a.x, minf(b.x, c.x)) * ex)); var x1 := mini(g - 1, int(maxf(a.x, maxf(b.x, c.x)) * ex))
		var y0 := maxi(0, int(minf(a.z, minf(b.z, c.z)) * ez)); var y1 := mini(g - 1, int(maxf(a.z, maxf(b.z, c.z)) * ez))
		var mi := minf(a.y, minf(b.y, c.y)); var ma := maxf(a.y, maxf(b.y, c.y))
		var pequeno := x1 - x0 <= 1 and y1 - y0 <= 1
		var de := (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z)
		if not pequeno and absf(de) < 1e-7: continue
		for y in range(y0, y1 + 1):
			for x in range(x0, x1 + 1):
				var i := y * g + x
				if pequeno: alto[i] = maxf(alto[i], ma); baixo[i] = minf(baixo[i], mi); continue
				var px := (x + 0.5) / ex
				var pz := (y + 0.5) / ez
				var p := ((b.z - c.z) * (px - c.x) + (c.x - b.x) * (pz - c.z)) / de
				var q := ((c.z - a.z) * (px - c.x) + (a.x - c.x) * (pz - c.z)) / de
				if p < -0.05 or q < -0.05 or p + q > 1.05: continue
				var h := a.y * p + b.y * q + c.y * (1.0 - p - q)
				alto[i] = maxf(alto[i], h); baixo[i] = minf(baixo[i], h)
	var d := PackedByteArray(); d.resize(g * g)
	const DIR := 14
	const PAS := 9
	var dx := PackedFloat32Array(); var dz := PackedFloat32Array()
	for k in DIR: dx.append(cos(TAU * k / DIR)); dz.append(sin(TAU * k / DIR))
	for y in g:
		for x in g:
			var i := y * g + x
			var s := 1.0
			if baixo[i] > 0.05: # ve quanto de ceu sobra em cada direcao
				s = 0.0
				for k in DIR:
					var m := 0.0
					for r in range(1, PAS + 1):
						var l := ALC * r * r / (PAS * PAS)
						var u := int(x + 0.5 + dx[k] * l * ex)
						var w := int(y + 0.5 + dz[k] * l * ez)
						if u < 0 or w < 0 or u >= g or w >= g: break
						var c := w * g + u
						if alto[c] <= 0.0: continue
						m = maxf(m, _seno2(alto[c] / (l + 0.02)) - _seno2(baixo[c] / (l + 0.02)))
					s += m
				s /= DIR
				if baixo[i] < 9.0: s = maxf(s, 1.0 - smoothstep(0.0, 1.3, baixo[i])) # teto baixo em cima
			var bx := minf(x + 0.5, g - x - 0.5) / ex
			var bz := minf(y + 0.5, g - y - 0.5) / ez
			d[i] = int(clampf(s, 0.0, 1.0) * smoothstep(0.0, MARGEM * 0.9, minf(bx, bz)) * 255.0)
	for passe: int in [1, g]: # tira o serrilhado das casas e os riscos das direcoes
		var f := d.duplicate()
		for y in range(1, g - 1):
			for x in range(1, g - 1): d[y * g + x] = (f[y * g + x - passe] + 2 * f[y * g + x] + f[y * g + x + passe]) / 4
	var im := Image.create_from_data(g, g, false, Image.FORMAT_L8, d)
	im.generate_mipmaps()
	return im
