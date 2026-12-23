extends SceneTree
## godot --headless --path . -s testes/solucionador.gd
func _init() -> void:
	var ok := true
	var al: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/alimentos.json"))
	var usados := {}
	for a in DirAccess.get_files_at("res://data/fases"):
		if not a.ends_with(".json"): continue
		var f: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/fases/" + a))
		for x: Array in f.alimentos:
			if usados.has(x[0]): print("FALHA alimento repetido: ", x[0]); ok = false
			usados[x[0]] = f.id
			if al[x[0]].sobra == "": print("FALHA sem sobra: ", x[0]); ok = false
		var fixas: Array = []
		for x: Array in f.alimentos:
			if x[0] == "banana" or al[x[0]].altura == 0: continue
			for i in int(x[1]): fixas.append([Vector3i(al[x[0]].celulas[0], al[x[0]].celulas[1], al[x[0]].altura), al[x[0]].fragil, x[0]])
		var ls: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/lancheiras.json"))
		for nl: String in f.lancheiras:
			f["compartimentos"] = ls[nl].compartimentos
			if not _testa(f, fixas, nl): ok = false
	print("SOLUCIONADOR ", "OK" if ok else "FALHOU")
	quit(0 if ok else 1)
func _testa(f: Dictionary, fixas: Array, nl: String) -> bool:
		var inteira := conta(f, fixas + [[Grade.forma_banana(9), false, "banana"]], 1)
		var cortes := 0
		var sol := 0
		for k in range(1, 9):
			var s := conta(f, fixas + [[Grade.forma_banana(k), false, "banana"], [Grade.forma_banana(9 - k), false, "banana"]], 2)
			sol += s
			if s > 0: cortes += 1
		print("fase %d, lancheira %s | banana inteira: %d solucoes | %d dos 8 cortes unicos resolvem | solucoes achadas: %d" % [f.id, nl, inteira, cortes, sol])
		return inteira == 0 and cortes >= 2 and sol >= 2
func conta(f: Dictionary, ps: Array, maximo: int) -> int:
	ps.sort_custom(func(a: Array, b: Array) -> bool: return a[0].x * a[0].y * a[0].z > b[0].x * b[0].y * b[0].z)
	var g := Grade.new(f)
	return _busca(g, ps, 0, maximo, [0])
func _busca(g: Grade, ps: Array, i: int, maximo: int, nos: Array) -> int:
	if i == ps.size(): return 1
	nos[0] += 1
	if nos[0] > 60000: return 0
	var t := 0
	var s: Vector3i = ps[i][0]
	for c in g.comps.size():
		for r in 2:
			if r == 1 and s.x == s.y: continue
			var w := s.x if r == 0 else s.y
			var h := s.y if r == 0 else s.x
			for y in int(g.comps[c].linhas):
				for x in int(g.comps[c].colunas):
					var b := g.poe(i, c, Vector2i(x, y), w, h, s.z, ps[i][1])
					if b < 0: continue
					if b + s.z <= g.max_alt: t += _busca(g, ps, i + 1, maximo - t, nos)
					g.tira(i)
					if t >= maximo: return t
	return t
