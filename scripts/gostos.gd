class_name Gostos extends RefCounted
## O jeito de que ela gosta. Cada lancheira vale tres estrelas: uma por mandar e duas por gostos escondidos, que so os
## desenhos na geladeira contam. Conta pura sobre as pecas postas: serve ao jogo, ao robo e ao solucionador.
## Uma peca e {tipo, c, pos, pw, ph, base, alt, rot} e, na banana, tambem {ini, fim}. A linha 0 e a do fundo.
const DE := {"tres": ["mandou", "lua", "janelas"], "quatro": ["mandou", "casas", "predio"], "colunas": ["mandou", "trem", "rosto"]}
const PREDIO := {"estrela": 0, "banana": 1, "iogurte": 2, "polvilho": 3} ## a janela de cada um, como no desenho
static func total() -> int: return DE.values().reduce(func(a: int, l: Array) -> int: return a + l.size(), 0)
## gostos atendidos agora -> as pecas que formam cada um, na ordem de brilhar. inteira = tudo ja esta dentro
static func conta(l: String, ps: Array, comps: int, inteira: bool) -> Dictionary:
	var r := {}
	for g: String in DE[l]:
		var q: Array = []
		match g:
			"lua": q = _lua(ps)
			"janelas": q = _janelas(ps, comps)
			"casas": if inteira: q = _casas(ps, comps)
			"predio": if inteira: q = ps.duplicate() if ps.all(func(d: Dictionary) -> bool: return d.c == PREDIO[d.tipo]) else []
			"trem": q = _trem(ps)
			"rosto": q = _rosto(ps)
		if not q.is_empty(): r[g] = q
	return r
static func _de(ps: Array, tipo: String) -> Array: return ps.filter(func(d: Dictionary) -> bool: return d.tipo == tipo and _a_vista(d, ps))
static func _cruza(a: int, la: int, b: int, lb: int) -> bool: return a < b + lb and b < a + la
static func _a_vista(d: Dictionary, ps: Array) -> bool: ## nada por cima dela
	return not ps.any(func(o: Dictionary) -> bool: return o.c == d.c and o.base >= d.base + d.alt and _cruza(o.pos.x, o.pw, d.pos.x, d.pw) and _cruza(o.pos.y, o.ph, d.pos.y, d.ph))
## estrela, banana, estrela, em linha, deitadas ou em pe
static func _lua(ps: Array) -> Array:
	var es := _de(ps, "estrela")
	for b: Dictionary in _de(ps, "banana"):
		if b.fim - b.ini < 2: continue
		for e in 2: # ao longo de x e ao longo de y
			var o := 1 - e
			var tb: Array = [b.pw, b.ph]
			var antes: Variant = null
			var depois: Variant = null
			for s: Dictionary in es:
				var ts: Array = [s.pw, s.ph]
				if s.c != b.c or not _cruza(s.pos[o], ts[o], b.pos[o], tb[o]): continue
				if b.pos[e] - s.pos[e] - ts[e] in [0, 1]: antes = s
				if s.pos[e] - b.pos[e] - tb[e] in [0, 1]: depois = s
			if antes != null and depois != null: return [antes, b, depois]
	return []
## uma estrela em cada espaco
static func _janelas(ps: Array, comps: int) -> Array:
	var es := _de(ps, "estrela")
	var r: Array = []
	for c in comps:
		var l := es.filter(func(d: Dictionary) -> bool: return d.c == c)
		if l.is_empty(): return []
		r.append(l[0])
	return r
## cada espaco com um alimento so
static func _casas(ps: Array, comps: int) -> Array:
	var mora := {}
	for d: Dictionary in ps:
		if mora.get(d.c, d.tipo) != d.tipo: return []
		mora[d.c] = d.tipo
	if mora.size() < comps: return []
	var r := ps.duplicate()
	r.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.c < b.c)
	return r
## quatro biscoitos em fila, um atras do outro
static func _trem(ps: Array) -> Array:
	var l := ps.filter(func(d: Dictionary) -> bool: return d.tipo == "polvilho")
	for e in 2:
		for d: Dictionary in l:
			var f := _fila([d], l, e)
			if f.size() == 4: return f
	return []
static func _fila(f: Array, l: Array, e: int) -> Array:
	if f.size() == 4: return f
	var u: Dictionary = f[-1]
	for d: Dictionary in l:
		if d.c == u.c and d.pos[e] - u.pos[e] in [2, 3] and absi(d.pos[1 - e] - u.pos[1 - e]) <= 1:
			var r := _fila(f + [d], l, e)
			if r.size() == 4: return r
	return []
## duas estrelas lado a lado e, logo abaixo, a banana com as pontas para cima
static func _rosto(ps: Array) -> Array:
	var es := _de(ps, "estrela")
	for b: Dictionary in _de(ps, "banana"):
		if b.fim - b.ini < 3 or posmod(b.rot, 4) != 0: continue
		var olhos := es.filter(func(s: Dictionary) -> bool: return s.c == b.c and b.pos.y - s.pos.y - s.ph in [0, 1] and _cruza(s.pos.x, s.pw, b.pos.x - 1, b.pw + 2))
		for a: Dictionary in olhos:
			for s: Dictionary in olhos:
				if s.pos.x >= a.pos.x + a.pw and absi(s.pos.y - a.pos.y) <= 1: return [a, s, b]
	return []
