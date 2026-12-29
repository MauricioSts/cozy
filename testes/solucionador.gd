extends SceneTree
## godot --headless --path . -s testes/solucionador.gd [-- --fase=3 --lancheira=tres]
## Confere cada dia em cada lancheira: tem solucao, a comida que se divide faz falta dividir onde deve, e a arrumacao perfeita vale as tres estrelas.
var al: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/alimentos.json"))
var perfeitas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://testes/perfeitas.json"))
func _init() -> void:
	var ok := true
	var usados := {}
	var so := {} # --fase e --lancheira: uma conta por processo, para rodar todas ao mesmo tempo
	for x in OS.get_cmdline_user_args(): so[x.trim_prefix("--").get_slice("=", 0)] = x.get_slice("=", 1)
	for a in DirAccess.get_files_at("res://data/fases"):
		if not a.ends_with(".json"): continue
		var f: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/fases/" + a))
		var fixas: Array = []
		var seg := "" # a comida deste dia que se divide
		for x: Array in f.alimentos:
			if usados.has(x[0]): print("FALHA alimento repetido: ", x[0]); ok = false
			usados[x[0]] = f.id
			if al[x[0]].get("comida", true) and al[x[0]].sobra == "": print("FALHA sem sobra: ", x[0]); ok = false
			if al[x[0]].has("segmentos"): seg = x[0]
			elif al[x[0]].altura > 0:
				for i in int(x[1]): fixas.append(peca(x[0]))
		var ls: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/lancheiras.json"))
		if so.get("fase", str(int(f.id))) != str(int(f.id)): continue
		for nl: String in f.lancheiras:
			if so.get("lancheira", nl) != nl: continue
			f["compartimentos"] = ls[nl].compartimentos
			if not _testa(f, fixas, seg, nl): ok = false
			if not _agrada(f, seg, Salvo_chave(nl, int(f.id))): ok = false
	print("SOLUCIONADOR ", "OK" if ok else "FALHOU")
	quit(0 if ok else 1)
static func Salvo_chave(l: String, f: int) -> String: return l if f == 1 else "%d_%s" % [f, l]
func forma(tipo: String, n := 0) -> Vector3i:
	if tipo == "banana": return Grade.forma_banana(n)
	if tipo == "mexerica": return Grade.forma_gomos(n)
	if tipo == "rolinho": return Grade.forma_rolo(n)
	if tipo == "pao_de_queijo": return Grade.forma_paes(n)
	if tipo == "barrinha": return Grade.forma_barra(n)
	if tipo == "bolo_de_fuba": return Grade.forma_bolo(n)
	if tipo == "queijo_tranca": return Grade.forma_tranca(n)
	return Vector3i(al[tipo].celulas[0], al[tipo].celulas[1], al[tipo].altura)
func peca(tipo: String, ini := 0, fim := 0) -> Dictionary:
	var s := forma(tipo, fim - ini)
	return {"tipo": tipo, "w": s.x, "h": s.y, "alt": s.z, "fragil": al[tipo].fragil, "classe": int(al[tipo].get("classe", 0)), "ini": ini, "fim": fim}
func _testa(f: Dictionary, fixas: Array, seg: String, nl: String) -> bool:
		var n := int(al[seg].segmentos)
		var inteira := conta(f, fixas + [peca(seg, 0, n)], 1)
		var cortes := 0
		var com := 0 # os que resolvem com tudo o que e opcional dentro tambem
		var sol := 0
		var extra: Array = f.get("opcional", []).map(func(x: Array) -> Dictionary: return peca(x[0]))
		var unicos := um_corte(seg, n)
		for c: Array in unicos:
			var s := conta(f, fixas + c, 2)
			sol += s
			if s > 0: cortes += 1
			if not extra.is_empty() and conta(f, fixas + c + extra, 1) > 0: com += 1
			if f.get("equilibra", false) and conta(f, fixas + c, 1, true) > 0: com += 1
		print("fase %d, lancheira %s | %s inteira: %d solucoes | %d dos %d cortes unicos resolvem%s | solucoes achadas: %d" % [f.id, nl, seg, inteira, cortes, unicos.size(), ", %d com a lata nivelada" % com if f.get("equilibra", false) else "" if extra.is_empty() else ", %d com o opcional" % com, sol])
		return (inteira == 0) == (nl in f.precisa_dividir) and cortes >= (1 if seg == "bolo_de_fuba" else 2) and sol >= 2 and (com > 0 or (extra.is_empty() and not f.get("equilibra", false)))
func um_corte(seg: String, n: int) -> Array: ## todas as formas de dividir a comida em duas
	if seg != "bolo_de_fuba": return range(1, n).map(func(k: int) -> Array: return [peca(seg, 0, k), peca(seg, k, n)])
	var t := Grade.canto(n)
	return range(1, t.x).map(func(x: int) -> Array: return [peca(seg, 0, x * 10 + t.y), peca(seg, x * 10, n)]) # quadrado: de comprido e de lado da no mesmo
## a arrumacao perfeita cabe, vale as tres estrelas, e a que o jogo resolve sozinho nao entrega o segredo
func _agrada(f: Dictionary, seg: String, nl: String) -> bool:
	var g := Grade.new(f)
	var ps: Array = []
	for x: Array in perfeitas[nl]:
		var d := peca(x[0], int(x[5]) if x.size() > 5 else 0, int(x[6]) if x.size() > 5 else 0)
		var r := int(x[4]) % 2 == 1
		d.merge({"c": int(x[1]), "pos": Vector2i(int(x[2]), int(x[3])), "pw": d.h if r else d.w, "ph": d.w if r else d.h, "rot": int(x[4])})
		d.base = g.poe(ps.size(), d.c, d.pos, d.pw, d.ph, d.alt, d.fragil, d.classe, d.tipo)
		if d.base < 0 or d.base + d.alt > g.max_alt: print("FALHA nao cabe: ", nl, " ", x); return false
		ps.append(d)
	var tem := {}
	for d: Dictionary in ps: tem[d.tipo] = tem.get(d.tipo, 0) + (Grade.quanto(seg, d.fim - d.ini) if d.tipo == seg else 1)
	for x: Array in f.alimentos + f.get("opcional", []):
		if al[x[0]].altura > 0 and tem.get(x[0], 0) != (Grade.quanto(seg, int(al[seg].segmentos)) if x[0] == seg else int(x[1])): print("FALHA falta ", x[0], " em ", nl); return false
	var n := g.comps
	var acha := Gostos.conta(nl, ps, n, true).keys()
	var falta: Array = (Gostos.DE[nl] as Array).filter(func(k: String) -> bool: return k != "mandou" and not k in acha)
	var frouxa := _frouxa(int(f.id), nl, ps, n)
	var sozinho := {}
	var m := int(al[seg].segmentos)
	var unicos := um_corte(seg, m)
	for k: int in [(m + 1) / 2, m / 2 - 1, m / 2 - 2] if seg != "bolo_de_fuba" else [3, 2, 1]: # o que o proprio jogo montaria com cada corte
		var g2 := Grade.new(f)
		var q: Array = unicos[k - 1].duplicate()
		for x: Array in f.alimentos + f.get("opcional", []):
			if x[0] != seg and al[x[0]].altura > 0:
				for i in int(x[1]): q.append(peca(x[0]))
		for i in q.size(): q[i].id = i
		var r := g2.resolve(q, 60000 if int(f.id) < 4 else 6000, true) # do quarto dia em diante, o mesmo limite do jogo
		if r.is_empty(): continue
		for d: Dictionary in q: d.merge(r[d.id])
		sozinho[k] = Gostos.conta(nl, q, n, true).keys()
	print("gostos %s: perfeita atende %s | sozinho, por corte: %s" % [nl, acha, sozinho])
	if not falta.is_empty(): print("FALHA perfeita sem ", falta)
	if frouxa != "": print("FALHA regra frouxa em ", nl, ": ", frouxa)
	return falta.is_empty() and frouxa == ""
## um gosto que continua valendo depois de estragado nao e gosto: devolve qual passou
func _frouxa(f: int, nl: String, ps: Array, n: Array) -> String:
	if not Gostos.conta(nl, [], n, false).is_empty(): return "vale sem nada"
	var vale := func(q: Array, gs: Array) -> Array: return Gostos.conta(nl, q, n, true).keys().filter(func(k: String) -> bool: return k in gs)
	var sem := func(tipo: String) -> Array: return ps.filter(func(d: Dictionary) -> bool: return d.tipo != tipo)
	var copia := func(muda: Callable) -> Array: return ps.map(func(d: Dictionary) -> Dictionary: var c := d.duplicate(); muda.call(c); return c)
	var r: Array = []
	if f == 1:
		r += vale.call(sem.call("estrela"), ["lua", "janelas", "rosto"])
		r += vale.call(copia.call(func(d: Dictionary) -> void: d.rot += 2 if d.tipo == "banana" else 0), ["rosto"]) # de ponta-cabeca nao sorri
	elif f == 2:
		r += vale.call(sem.call("mexerica"), ["lagartas", "guarda_chuva"]) # sem ela as duas filas continuam iguais: "metade" nao entra aqui
		r += vale.call(sem.call("palitinho"), ["guarda_chuva"])
		var molhada := ps.filter(func(d: Dictionary) -> bool: return d.tipo != "maca") # uma maca em cima de um palitinho
		var p: Dictionary = molhada.filter(func(d: Dictionary) -> bool: return d.tipo == "palitinho")[0]
		molhada.append(peca("maca")); molhada[-1].merge({"c": p.c, "pos": p.pos, "pw": 2, "ph": 2, "base": 2, "rot": 0})
		r += vale.call(molhada, ["crocou"])
		r += vale.call(copia.call(func(d: Dictionary) -> void: if d.tipo == "mexerica": d.pos.y += 1 if d.ini == 0 else -1), ["guarda_chuva"])
		r += vale.call(copia.call(func(d: Dictionary) -> void: if d.tipo == "mexerica" and d.ini > 0: d.pos.x += 2), ["lagartas"])
		r += vale.call(copia.call(func(d: Dictionary) -> void: if d.tipo == "mexerica" and d.ini == 0: d.c = 1), ["metade"])
	elif f == 4:
		r += vale.call(sem.call("creme_de_abobora"), ["quentinho"])
		r += vale.call(sem.call("pao_de_queijo"), ["quentinho", "janelinha"])
		r += vale.call(sem.call("milho"), ["bicicleta"])
		var chao: Array = copia.call(func(d: Dictionary) -> void: if d.tipo == "pao_de_queijo" and d.ini == 0: d.base = 0; d.c = 0) # so uma tira fora do pote
		r += vale.call(chao, ["quentinho", "janelinha"])
		r += vale.call(copia.call(func(d: Dictionary) -> void: if d.tipo == "pao_de_queijo" and d.fim == 5: d.pos.x -= 2), ["janelinha"]) # a janelinha fechou
		r += vale.call(copia.call(func(d: Dictionary) -> void: if d.tipo == "queijo_branco" and d.pos.x == 0: d.pos.y = 0), ["amarelinha"])
		r += vale.call(copia.call(func(d: Dictionary) -> void: if d.tipo == "kiwi" and d.pos.y > 0: d.c = 1), ["bicicleta"])
	elif f == 5:
		r += vale.call(sem.call("pera"), ["abracada"])
		for d: Dictionary in Gostos.conta(nl, ps, n, true).get("abracada", []): # cada uma das que seguram faz falta
			if d.tipo != "pera": r += vale.call(ps.filter(func(x: Dictionary) -> bool: return x != d), ["abracada"])
		r += vale.call(sem.call("cenoura"), ["fila", "abelha"])
		r += vale.call(sem.call("barrinha"), ["onibus", "abelha"])
		r += vale.call(sem.call("amora"), ["onibus", "fila"])
		var tres_rodas := ps.duplicate() # o onibus so tem duas rodas deste lado
		tres_rodas.append(peca("amora")); tres_rodas[-1].merge({"c": 1, "pos": Vector2i(2, 2), "pw": 2, "ph": 2, "base": 0, "rot": 0})
		r += vale.call(tres_rodas, ["onibus"])
		r += vale.call(copia.call(func(d: Dictionary) -> void: if d.tipo == "amora" and d.pos.x == 3: d.pos.x = 2), ["fila"]) # o segundo par em cima do primeiro
		r += vale.call(copia.call(func(d: Dictionary) -> void: if d.tipo == "cenoura" and d.ph == 4: d.pos.x += 9), ["fila"]) # a professora longe
		r += vale.call(copia.call(func(d: Dictionary) -> void: if d.tipo == "barrinha" and d.ini == 4: d.pos.y += 1), ["abelha"]) # uma listra solta
	elif f == 6:
		r += vale.call(sem.call("mao_de_papel"), ["lugar", "tunel"])
		r += vale.call(sem.call("fisalis"), ["fogueira", "sanfona", "tunel"])
		r += vale.call(sem.call("bolo_de_fuba"), ["fogueira", "sanfona"])
		r += vale.call(sem.call("pamonha"), ["sanfona"])
		if not Gostos.conta(nl, sem.call("mao_de_papel"), n, false).get("lugar", []).is_empty(): r.append("lugar sem estar tudo dentro")
		r += vale.call(copia.call(func(d: Dictionary) -> void: if d.tipo == "fisalis" and d.c == 0 and d.pos.y == 2: d.c = 1), ["fogueira"]) # o fogo sem ponta
		r += vale.call(copia.call(func(d: Dictionary) -> void: if d.tipo == "bolo_de_fuba" and d.pw == 5: d.pw = 2; d.ph = 5), ["fogueira"]) # a tora em pe
		var um_fole := [0]
		r += vale.call(copia.call(func(d: Dictionary) -> void: if d.tipo == "bolo_de_fuba" and d.pw == 1: um_fole[0] += 1; d.c = 3 if um_fole[0] == 1 else d.c), ["sanfona"]) # falta uma dobra do fole
		r += vale.call(copia.call(func(d: Dictionary) -> void: if d.tipo == "fisalis" and d.pos.y == 5 and d.pos.x == 2: d.pos.y = 6), ["tunel"]) # um par desencontrado
	elif f == 7:
		r += vale.call(sem.call("bolinho_de_arroz"), ["veleiro", "pipa"])
		r += vale.call(sem.call("biju"), ["veleiro", "pipa", "catavento"])
		r += vale.call(sem.call("queijo_tranca"), ["veleiro"])
		r += vale.call(sem.call("melao"), ["catavento"])
		if not Gostos.conta(nl, ps, n, false).get("nivel", []).is_empty(): r.append("nivel sem estar tudo dentro")
		r += vale.call(copia.call(func(d: Dictionary) -> void: if d.tipo == "bolinho_de_arroz": d.rot += 2), ["veleiro", "pipa"]) # a vela de ponta-cabeca, a pipa virada para dentro
		r += vale.call(copia.call(func(d: Dictionary) -> void: if d.tipo == "biju": d.pos.y = 0), ["veleiro"]) # sem mar
		r += vale.call(copia.call(func(d: Dictionary) -> void: if d.tipo == "biju": d.pos.x += 3), ["catavento"])
		r += vale.call(copia.call(func(d: Dictionary) -> void: if d.tipo == "biju": d.pos.y += 1), ["pipa", "catavento"]) # a rabiola solta
		r += vale.call(copia.call(func(d: Dictionary) -> void: if d.tipo == "bolinho_de_arroz" and d.pos == ps.filter(func(x: Dictionary) -> bool: return x.tipo == "bolinho_de_arroz")[0].pos: d.c = 0 if d.c > 0 else n.size() - 1; d.pos.x = 0 if d.c == 0 else int(n[d.c].colunas) - 3), ["nivel"] if n[0].x != 0.0 else []) # um bolinho mudou de lado
	else:
		r += vale.call(sem.call("pinguim"), ["fresquinho", "ventiladores"]) # sem ele, o quarto dele tambem precisa de ventilador
		r += vale.call(sem.call("rolinho"), ["caracois", "ventiladores", "picole"])
		r += vale.call(sem.call("morango"), ["picole"])
		r += vale.call(copia.call(func(d: Dictionary) -> void: if d.tipo == "ovo" and d.pos.y > 0: d.c = 0; d.pos = Vector2i(3, 6)), ["fresquinho"]) # um dos meios ovos longe
		r += vale.call(copia.call(func(d: Dictionary) -> void: if d.tipo == "rolinho" and d.fim == 7: d.pos.y += 2; d.c = 1), ["caracois"])
		r += vale.call(copia.call(func(d: Dictionary) -> void: if d.tipo == "rolinho" and d.fim == 8: d.c = 0), ["ventiladores"])
		r += vale.call(copia.call(func(d: Dictionary) -> void: if d.tipo == "rolinho" and d.ini == 0: d.pos.y = 0), ["picole"])
	return ", ".join(r)
func conta(f: Dictionary, ps: Array, maximo: int, regra := false) -> int:
	ps.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.w * a.h * a.alt * (0.5 if a.classe == Grade.CROCANTE else 1.0) > b.w * b.h * b.alt * (0.5 if b.classe == Grade.CROCANTE else 1.0))
	var g := Grade.new(f)
	if g.plana:
		for i in ps.size(): ps[i].id = i
		return g.arrumacoes(ps, maximo, 400000, regra).size()
	return _busca(g, ps, 0, maximo, [0], 0)
func _busca(g: Grade, ps: Array, i: int, maximo: int, nos: Array, desde: int) -> int: # desde: pecas iguais entram em ordem, porque trocar uma pela outra nao e outra arrumacao
	if i == ps.size(): return 1
	nos[0] += 1
	if nos[0] > 60000: return 0
	var t := 0
	var d: Dictionary = ps[i]
	var igual: bool = i + 1 < ps.size() and ps[i + 1].tipo == d.tipo and ps[i + 1].w == d.w and ps[i + 1].h == d.h
	for c in g.comps.size():
		for r in 2:
			if r == 1 and d.w == d.h: continue
			var w: int = d.w if r == 0 else d.h
			var h: int = d.h if r == 0 else d.w
			for y in int(g.comps[c].linhas):
				for x in int(g.comps[c].colunas):
					var b := g.poe(i, c, Vector2i(x, y), w, h, d.alt, d.fragil, d.classe, d.tipo)
					if b < 0: continue
					var k := b * 100000 + c * 10000 + r * 1000 + y * 20 + x
					if k >= desde and b + d.alt <= g.max_alt and not g._molharia(d, c, Vector2i(x, y), w, h, b): t += _busca(g, ps, i + 1, maximo - t, nos, k if igual else 0)
					g.tira(i)
					if t >= maximo: return t
	return t
