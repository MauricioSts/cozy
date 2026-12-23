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
			if not _agrada(f, al, nl): ok = false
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
## a arrumacao perfeita cabe, vale as tres estrelas, e a que o jogo resolve sozinho nao entrega o segredo
func _agrada(f: Dictionary, al: Dictionary, nl: String) -> bool:
	var g := Grade.new(f)
	var ps: Array = []
	for x: Array in JSON.parse_string(FileAccess.get_file_as_string("res://testes/perfeitas.json"))[nl]:
		var ini := int(x[5]) if x.size() > 5 else 0
		var fim := int(x[6]) if x.size() > 5 else 0
		var s := Grade.forma_banana(fim - ini) if x[0] == "banana" else Vector3i(al[x[0]].celulas[0], al[x[0]].celulas[1], al[x[0]].altura)
		var r := int(x[4]) % 2 == 1
		var d := {"tipo": x[0], "c": int(x[1]), "pos": Vector2i(int(x[2]), int(x[3])), "pw": s.y if r else s.x, "ph": s.x if r else s.y, "alt": s.z, "rot": int(x[4]), "ini": ini, "fim": fim}
		d.base = g.poe(ps.size(), d.c, d.pos, d.pw, d.ph, d.alt, al[x[0]].fragil)
		if d.base < 0 or d.base + d.alt > g.max_alt: print("FALHA nao cabe: ", nl, " ", x); return false
		ps.append(d)
	var tem := {}
	for d: Dictionary in ps: tem[d.tipo] = tem.get(d.tipo, 0) + (d.fim - d.ini if d.tipo == "banana" else 1)
	for x: Array in f.alimentos:
		if al[x[0]].altura > 0 and tem.get(x[0], 0) != (9 if x[0] == "banana" else int(x[1])): print("FALHA falta ", x[0], " em ", nl); return false
	var n := g.comps.size()
	var acha := Gostos.conta(nl, ps, n, true).keys()
	var falta: Array = (Gostos.DE[nl] as Array).filter(func(k: String) -> bool: return k != "mandou" and not k in acha)
	# sem nenhuma peca nada vale; girar a banana 180 graus desfaz o rosto; tirar uma estrela desfaz a lua, as janelas e o rosto
	var vazio := Gostos.conta(nl, [], n, false).is_empty()
	var sem: Array = ps.filter(func(d: Dictionary) -> bool: return d.tipo != "estrela")
	var some: bool = not Gostos.conta(nl, sem, n, false).keys().any(func(k: String) -> bool: return k in ["lua", "janelas", "rosto"])
	var vira: Array = ps.map(func(d: Dictionary) -> Dictionary: var c := d.duplicate(); c.rot += 2 if d.tipo == "banana" else 0; return c)
	var emburra: bool = not Gostos.conta(nl, vira, n, true).has("rosto")
	var sozinho := {}
	for k: int in [5, 4, 3]: # o que o proprio jogo montaria com cada corte
		var g2 := Grade.new(f)
		var q: Array = [{"id": 0, "tipo": "iogurte"}] + range(5).map(func(i: int) -> Dictionary: return {"id": 10 + i, "tipo": "polvilho"}) + range(4).map(func(i: int) -> Dictionary: return {"id": 20 + i, "tipo": "estrela"})
		q += [{"id": 30, "tipo": "banana", "ini": 0, "fim": k}, {"id": 31, "tipo": "banana", "ini": k, "fim": 9}]
		for d: Dictionary in q:
			var s := Grade.forma_banana(d.fim - d.ini) if d.tipo == "banana" else Vector3i(al[d.tipo].celulas[0], al[d.tipo].celulas[1], al[d.tipo].altura)
			d.w = s.x; d.h = s.y; d.alt = s.z; d.fragil = al[d.tipo].fragil
		var r := g2.resolve(q)
		if r.is_empty(): continue
		for d: Dictionary in q: d.merge(r[d.id])
		sozinho[k] = Gostos.conta(nl, q, n, true).keys()
	print("gostos %s: perfeita atende %s | sozinho, por corte: %s" % [nl, acha, sozinho])
	if not falta.is_empty(): print("FALHA perfeita sem ", falta)
	if not (vazio and some and emburra): print("FALHA regra frouxa em ", nl, " ", [vazio, some, emburra])
	return falta.is_empty() and vazio and some and emburra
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
