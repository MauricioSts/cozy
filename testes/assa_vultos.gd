extends SceneTree
## godot --headless --path . -s testes/assa_vultos.gd
## O vulto do que vai embrulhado no guardanapo: a altura de um pano esticado por cima de cada objeto. O shader do pano le daqui para passar por cima dele.
const QUAIS := ["colher", "meias", "elasticos", "luvas", "lupa", "barbante", "campainha"]
const C := 80 ## 4.0 por 2.2, em quadradinhos de 0.05
const L := 44
const LADO := 0.05
const QUEDA := 1.15 ## quanto o pano desce a cada passo para o lado: abaixo disso ele fica esticado no ar
func _init() -> void:
	for nome: String in QUAIS:
		var cena: Node = (load("res://arte/%s.glb" % nome) as PackedScene).instantiate()
		var f := PackedVector3Array()
		for x: MeshInstance3D in cena.find_children("*", "MeshInstance3D", true, false): f.append_array(x.mesh.get_faces())
		cena.free()
		var cx := AABB(f[0], Vector3.ZERO)
		for p in f: cx = cx.expand(p)
		var o := Vector2(cx.get_center().x - C * LADO * 0.5, cx.get_center().z - L * LADO * 0.5)
		var h := PackedFloat32Array(); h.resize(C * L)
		for i in range(0, f.size(), 3):
			var a := f[i]; var u := f[i + 1] - a; var v := f[i + 2] - a
			var k := clampi(ceili(maxf(maxf(u.length(), v.length()), (u - v).length()) / (LADO * 0.5)), 1, 60)
			for s in k + 1:
				for t in k + 1 - s:
					var p := a + u * s / k + v * t / k
					var q := int((p.z - o.y) / LADO) * C + int((p.x - o.x) / LADO)
					h[q] = maxf(h[q], p.y)
		var cheio := _disco(_disco(h, 1.0), -1.0) # esticado, ele quase nao desce nos buracos: o aro da lupa, o meio dos elasticos
		for i in h.size(): h[i] = maxf(h[i], cheio[i] * 0.80)
		for vez in 3: # duas varreduras, ida e volta: cada ponto desce no maximo QUEDA a partir do vizinho
			for z in L: for x in C: _estica(h, x, z, -1)
			for z in range(L - 1, -1, -1): for x in range(C - 1, -1, -1): _estica(h, x, z, 1)
		for vez in 3: # o pano nao faz quina
			var g := h.duplicate()
			for z in range(1, L - 1):
				for x in range(1, C - 1):
					var s := 0.0
					for b in range(-1, 2): for a in range(-1, 2): s += h[(z + b) * C + x + a]
					g[z * C + x] = maxf(s / 9.0, h[z * C + x] - 0.02)
			h = g
		var im := Image.create_from_data(C, L, false, Image.FORMAT_RF, h.to_byte_array())
		im.convert(Image.FORMAT_RH)
		var t := ImageTexture.create_from_image(im)
		var no_laco := 0.0 # a altura por onde a fita vai passar, um pouco a direita do meio
		for z in L: for x in range(C / 2, C / 2 + 9): no_laco = maxf(no_laco, h[z * C + x])
		t.set_meta("centro", cx.get_center()); t.set_meta("tam", cx.size); t.set_meta("alto", no_laco); t.set_meta("h", h) # as alturas tambem ficam a mao: o laco pousa nelas
		print(nome, " centro ", cx.get_center().snappedf(0.001), " tamanho ", cx.size.snappedf(0.001), " topo ", snappedf(Array(h).max(), 0.01), " no laco ", snappedf(no_laco, 0.01), " beira ", snappedf(maxf(Array(h.slice(0, C)).max(), h[C * L / 2]), 0.001), " ", error_string(ResourceSaver.save(t, "res://arte/vulto_%s.res" % nome, ResourceSaver.FLAG_COMPRESS)))
	quit()
func _disco(h: PackedFloat32Array, s: float) -> PackedFloat32Array: ## o maior (s = 1) ou o menor (s = -1) valor em volta de cada ponto
	const R := 15
	var g := h.duplicate()
	for z in L:
		for x in C:
			var m := h[z * C + x] * s
			if s < 0.0 and (x < R or z < R or x > C - 1 - R or z > L - 1 - R): m = 0.0 # fora do mapa nao ha nada
			for b in range(maxi(-R, -z), mini(R, L - 1 - z) + 1):
				var l := int(sqrt(R * R - b * b))
				for a in range(maxi(-l, -x), mini(l, C - 1 - x) + 1): m = maxf(m, h[(z + b) * C + x + a] * s)
			g[z * C + x] = m * s
	return g
func _estica(h: PackedFloat32Array, x: int, z: int, l: int) -> void:
	var i := z * C + x
	var m := h[i]
	for d: Vector2i in [Vector2i(l, 0), Vector2i(0, l), Vector2i(l, l), Vector2i(-l, l)]:
		var a := x + d.x
		var b := z + d.y
		if a >= 0 and a < C and b >= 0 and b < L: m = maxf(m, h[b * C + a] - QUEDA * LADO * (1.414 if d.x != 0 and d.y != 0 else 1.0))
	h[i] = m
