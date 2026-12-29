class_name Gostos extends RefCounted
## O jeito de que ela gosta. Cada lancheira vale tres estrelas: uma por mandar e duas por gostos escondidos, que so os
## desenhos na geladeira contam. Conta pura sobre as pecas postas: serve ao jogo, ao robo e ao solucionador.
## Uma peca e {tipo, c, pos, pw, ph, base, alt, rot, classe} e, nas que se dividem, tambem {ini, fim}. A linha 0 e a do fundo.
const DE := {"tres": ["mandou", "lua", "janelas"], "quatro": ["mandou", "casas", "predio"], "colunas": ["mandou", "trem", "rosto"],
	"2_tres": ["mandou", "crocou", "lagartas"], "2_quatro": ["mandou", "crocou", "metade"], "2_colunas": ["mandou", "crocou", "guarda_chuva"],
	"3_tres": ["mandou", "fresquinho", "caracois"], "3_quatro": ["mandou", "fresquinho", "ventiladores"], "3_colunas": ["mandou", "fresquinho", "picole"],
	"4_tres": ["mandou", "quentinho", "janelinha"], "4_quatro": ["mandou", "quentinho", "amarelinha"], "4_colunas": ["mandou", "quentinho", "bicicleta"],
	"5_tres": ["mandou", "abracada", "onibus"], "5_quatro": ["mandou", "abracada", "fila"], "5_colunas": ["mandou", "abracada", "abelha"],
	"6_tres": ["mandou", "lugar", "fogueira"], "6_quatro": ["mandou", "lugar", "sanfona"], "6_colunas": ["mandou", "lugar", "tunel"],
	"7_metades": ["mandou", "nivel", "veleiro"], "7_pistas": ["mandou", "nivel", "pipa"], "7_asas": ["mandou", "nivel", "catavento"]}
const FILAS := [[0, 2], [1, 3]] ## na de quatro espacos, os do fundo e os da frente
const PREDIO := {"estrela": 0, "banana": 1, "iogurte": 2, "polvilho": 3} ## a janela de cada um, como no desenho
static func da_fase(f: int) -> Array: return DE.keys().filter(func(k: String) -> bool: return k.get_slice("_", 0) == str(f) if f > 1 else not "_" in k)
## gostos atendidos agora -> as pecas que formam cada um, na ordem de brilhar. espacos = os compartimentos da lancheira; inteira = tudo ja esta dentro
static func conta(l: String, ps: Array, espacos: Array, inteira: bool) -> Dictionary:
	var r := {}
	var comps := espacos.size()
	for g: String in DE[l]:
		var q: Array = []
		match g:
			"lua": q = _lua(ps)
			"janelas": q = _janelas(ps, comps)
			"casas": if inteira: q = _casas(ps, comps)
			"predio": if inteira: q = ps.duplicate() if ps.all(func(d: Dictionary) -> bool: return d.c == PREDIO[d.tipo]) else []
			"trem": q = _trem(ps)
			"rosto": q = _rosto(ps)
			"crocou": if inteira and Grade.murchas(ps).is_empty(): q = ps.filter(func(d: Dictionary) -> bool: return d.get("classe", 0) == Grade.CROCANTE)
			"lagartas": q = _lagartas(ps)
			"metade": if inteira: q = _metade(ps)
			"guarda_chuva": q = _guarda_chuva(ps)
			"fresquinho": if inteira: q = _fresquinho(ps)
			"caracois": q = _caracois(ps)
			"ventiladores": if inteira: q = _ventiladores(ps, comps)
			"picole": q = _picole(ps)
			"quentinho": if inteira: q = _quentinho(ps)
			"janelinha": q = _janelinha(ps)
			"amarelinha": q = _amarelinha(ps)
			"bicicleta": q = _bicicleta(ps)
			"abracada": if inteira: q = _abracada(ps, espacos)
			"onibus": q = _onibus(ps)
			"fila": q = _fila_dupla(ps)
			"abelha": q = _abelha(ps)
			"lugar": if inteira: q = _lugar(ps)
			"fogueira": q = _fogueira(ps)
			"sanfona": q = _sanfona(ps)
			"tunel": q = _tunel(ps)
			"nivel": if inteira: q = _nivel(ps, espacos)
			"veleiro": q = _veleiro(ps)
			"pipa": q = _pipa(ps)
			"catavento": q = _catavento(ps)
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
	return _em_fila(l, 4)
static func _em_fila(l: Array, n: int) -> Array: ## n iguais, uma atras da outra, ao comprido ou de lado
	for e in 2:
		for d: Dictionary in l:
			var f := _fila([d], l, e, n)
			if f.size() == n: return f
	return []
static func _fila(f: Array, l: Array, e: int, n: int) -> Array:
	if f.size() == n: return f
	var u: Dictionary = f[-1]
	for d: Dictionary in l:
		if d.c == u.c and d.pos[e] - u.pos[e] in [2, 3] and absi(d.pos[1 - e] - u.pos[1 - e]) <= 1:
			var r := _fila(f + [d], l, e, n)
			if r.size() == n: return r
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
# ---------------------------------------------------------------- dia de chuva
## a mexerica em duas tiras, a grande e a pequena, uma atras da outra na mesma linha
static func _lagartas(ps: Array) -> Array:
	var l := ps.filter(func(d: Dictionary) -> bool: return d.tipo == "mexerica")
	if l.size() != 2 or l[0].c != l[1].c: return []
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.fim - a.ini > b.fim - b.ini)
	var a: Dictionary = l[0]
	var b: Dictionary = l[1]
	if a.fim - a.ini == b.fim - b.ini: return []
	var e := 0 if a.pw > a.ph else 1 # ao longo de que lado a grande caminha
	var o := 1 - e
	var ta: Array = [a.pw, a.ph]
	var tb: Array = [b.pw, b.ph]
	if a.pos[o] != b.pos[o] or tb[o] != 2: return []
	return l if maxi(a.pos[e], b.pos[e]) - mini(a.pos[e] + ta[e], b.pos[e] + tb[e]) in [0, 1] else []
## a fila do fundo igual a da frente: metade para cada uma
static func _metade(ps: Array) -> Array:
	var n: Array = [{}, {}]
	for d: Dictionary in ps:
		var m: Dictionary = n[0 if d.c in FILAS[0] else 1]
		m[d.tipo] = m.get(d.tipo, 0) + (d.fim - d.ini if d.get("fim", 0) > 0 else 1)
	if n[0] != n[1]: return []
	var r := ps.duplicate()
	r.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.pos.x + a.c * 10 < b.pos.x + b.c * 10)
	return r
## uma tira de gomos deitada e, logo abaixo, um palitinho em pe: a copa e o cabo
static func _guarda_chuva(ps: Array) -> Array:
	for s: Dictionary in ps:
		if s.tipo != "mexerica" or s.fim - s.ini < 3 or s.pw < s.ph: continue
		for p: Dictionary in ps:
			if p.tipo == "palitinho" and p.c == s.c and p.ph > p.pw and p.pos.y - s.pos.y - s.ph in [0, 1] and p.pos.x >= s.pos.x and p.pos.x + p.pw <= s.pos.x + s.pw: return [s, p]
	return []
# ---------------------------------------------------------------- dia de calor
static func _fatias(ps: Array) -> Array: return ps.filter(func(d: Dictionary) -> bool: return d.tipo == "rolinho" and d.fim - d.ini == 1) ## as que tombaram e mostram o caracol
## o frio so passa para quem encosta: as duas metades do ovo coladas no pinguim
static func _fresquinho(ps: Array) -> Array:
	var g := ps.filter(func(d: Dictionary) -> bool: return d.tipo == "pinguim")
	var o := ps.filter(func(d: Dictionary) -> bool: return d.tipo == "ovo")
	if g.is_empty() or o.is_empty() or Grade.quentes(ps).size() > 0: return []
	return g + o
static func _caracois(ps: Array) -> Array: return _em_fila(_fatias(ps), 3)
## um ventilador em cada quarto. O do pinguim nao precisa
static func _ventiladores(ps: Array, comps: int) -> Array:
	var r: Array = []
	for c in comps:
		if ps.any(func(d: Dictionary) -> bool: return d.c == c and d.tipo == "pinguim"): continue
		var l := _fatias(ps).filter(func(d: Dictionary) -> bool: return d.c == c)
		if l.is_empty(): return []
		r.append(l[0])
	return r
## quatro morangos num bloco so e, logo abaixo, um pedaco do rolinho em pe: o picole e o palito
static func _picole(ps: Array) -> Array:
	var ms := ps.filter(func(d: Dictionary) -> bool: return d.tipo == "morango")
	for a: Dictionary in ms:
		var b := ms.filter(func(d: Dictionary) -> bool: return d.c == a.c and d.pos.x - a.pos.x in [0, 2] and d.pos.y - a.pos.y in [0, 2])
		if b.size() < 4: continue
		for p: Dictionary in ps:
			if p.tipo == "rolinho" and p.c == a.c and p.ph > p.pw and p.pos.y - a.pos.y - 4 in [0, 1] and p.pos.x >= a.pos.x and p.pos.x + p.pw <= a.pos.x + 4: return b + [p]
	return []
# ---------------------------------------------------------------- dia de frio
## o calor sobe: todos os paes de queijo em cima do pote
static func _quentinho(ps: Array) -> Array:
	var l := ps.filter(func(d: Dictionary) -> bool: return d.tipo in ["pao_de_queijo", "creme_de_abobora"])
	return l if l.size() > 1 and Grade.frias(ps).is_empty() else []
## cinco dentes e uma janelinha: uma fila de tres paes e, na outra, um de cada lado e nada no meio
static func _janelinha(ps: Array) -> Array:
	var de := {} # onde esta cada pao -> a tira de que ele faz parte
	for d: Dictionary in ps:
		if d.tipo != "pao_de_queijo": continue
		for k in maxi(d.pw, d.ph) / 2: de[Vector3i(d.pos.x + (k * 2 if d.pw >= d.ph else 0), d.pos.y + (0 if d.pw >= d.ph else k * 2), d.c * 10 + d.base)] = d
	if de.size() != 5: return []
	for p: Vector3i in de: # p = o primeiro da fila de tres
		if not (de.has(p + Vector3i(2, 0, 0)) and de.has(p + Vector3i(4, 0, 0))): continue
		for y: int in [-2, 2]:
			if de.has(p + Vector3i(0, y, 0)) and de.has(p + Vector3i(4, y, 0)):
				var r: Array = []
				for q: Vector3i in [p, p + Vector3i(2, 0, 0), p + Vector3i(4, 0, 0), p + Vector3i(4, y, 0), p + Vector3i(0, y, 0)]:
					if not de[q] in r: r.append(de[q])
				return r
	return []
## os quadrados de queijo na calcada: um, dois lado a lado, um
static func _amarelinha(ps: Array) -> Array:
	var l := _de(ps, "queijo_branco")
	for a: Dictionary in l:
		var par := l.filter(func(d: Dictionary) -> bool: return d.c == a.c and d.pos.x == a.pos.x + 2 and absi(d.pos.y - a.pos.y) == 1)
		var fim := l.filter(func(d: Dictionary) -> bool: return d.c == a.c and d.pos == a.pos + Vector2i(4, 0))
		if par.size() == 2 and fim.size() == 1: return [a] + par + fim
	return []
## roda, cestinha, roda: o milho em linha entre as duas metades do kiwi
static func _bicicleta(ps: Array) -> Array:
	var ks := ps.filter(func(d: Dictionary) -> bool: return d.tipo == "kiwi")
	for m: Dictionary in ps:
		if m.tipo != "milho": continue
		for e in 2:
			var o := 1 - e
			var tm: Array = [m.pw, m.ph]
			var perto := func(k: Dictionary) -> bool: return k.c == m.c and absf(k.pos[o] + 1.5 - m.pos[o] - tm[o] / 2.0) <= 1.0
			var antes := ks.filter(func(k: Dictionary) -> bool: return perto.call(k) and m.pos[e] - k.pos[e] - 3 in [0, 1])
			var depois := ks.filter(func(k: Dictionary) -> bool: return perto.call(k) and k.pos[e] - m.pos[e] - tm[e] in [0, 1])
			if not antes.is_empty() and not depois.is_empty(): return [antes[0], m, depois[0]]
	return []
# ---------------------------------------------------------------- dia de passeio
## a pera sem nenhum vao em volta: brilha com ela quem a segura
static func _abracada(ps: Array, espacos: Array) -> Array:
	var l := ps.filter(func(d: Dictionary) -> bool: return d.tipo == "pera")
	if l.is_empty() or not Grade.soltas(ps, espacos).is_empty(): return []
	return l + ps.filter(func(d: Dictionary) -> bool: return d.base == 0 and Grade.encosta(l[0], d))
## a barrinha deitada e, embaixo dela, duas amoras afastadas: o onibus e as rodas deste lado
static func _onibus(ps: Array) -> Array:
	for b: Dictionary in _de(ps, "barrinha"):
		if b.pw < 4: continue
		var rodas := _de(ps, "amora").filter(func(a: Dictionary) -> bool: return a.c == b.c and a.pos.y - b.pos.y - b.ph in [0, 1] and _cruza(a.pos.x, a.pw, b.pos.x, b.pw))
		rodas.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.pos.x < y.pos.x)
		if rodas.size() == 2 and rodas[1].pos.x - rodas[0].pos.x > 2 and rodas[0].pos.x >= b.pos.x and rodas[1].pos.x + 2 <= b.pos.x + b.pw: return [b] + rodas
	return []
## a professora na frente, em pe, e quatro amoras atras dela, de duas em duas. A fila pode ir para qualquer lado
static func _fila_dupla(ps: Array) -> Array:
	var am := _de(ps, "amora")
	for t: Dictionary in _de(ps, "cenoura"):
		if t.ph < 4: continue
		for lado: int in [1, -1]:
			var r: Array = [t]
			var de: int = t.pos.x + (t.pw if lado > 0 else 0) # a beira de quem vai na frente
			for par in 2:
				var l := am.filter(func(a: Dictionary) -> bool: return a.c == t.c and (a.pos.x - de if lado > 0 else de - a.pos.x - a.pw) in [0, 1] and a.pos.y >= t.pos.y and a.pos.y + a.ph <= t.pos.y + t.ph)
				if l.size() != 2 or l[0].pos.x != l[1].pos.x: break
				l.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.pos.y < y.pos.y)
				r += l
				de = l[0].pos.x + (l[0].pw if lado > 0 else 0)
			if r.size() == 5: return r
	return []
## quatro listras, uma clara e uma escura: palito de cenoura e pedaco de barrinha, do mesmo comprimento, um depois do outro
static func _abelha(ps: Array) -> Array:
	var l := (_de(ps, "cenoura") + _de(ps, "barrinha")).filter(func(d: Dictionary) -> bool: return maxi(d.pw, d.ph) == 4)
	for e in 2: # ao longo de que lado as listras se seguem
		var o := 1 - e
		for a: Dictionary in l:
			var r: Array = [a]
			while r.size() < 4:
				var u: Dictionary = r[-1]
				if [u.pw, u.ph][o] != 4: break
				var v := l.filter(func(d: Dictionary) -> bool: return d.c == u.c and d.tipo != u.tipo and [d.pw, d.ph][o] == 4 and d.pos[o] == u.pos[o] and d.pos[e] == u.pos[e] + [u.pw, u.ph][e])
				if v.is_empty(): break
				r.append(v[0])
			if r.size() == 4: return r
	return []
# ---------------------------------------------------------------- dia de festa
## a mao fechada dela tem lugar, com toda a comida ja dentro: brilha com ela quem chegou para o lado
static func _lugar(ps: Array) -> Array:
	var l := ps.filter(func(d: Dictionary) -> bool: return d.tipo == "mao_de_papel")
	return l + ps.filter(func(d: Dictionary) -> bool: return Grade.encosta(l[0], d)) if not l.is_empty() else []
## a tora de bolo deitada e, subindo dela, duas fisalis lado a lado e mais uma na ponta: a lenha e o fogo
static func _fogueira(ps: Array) -> Array:
	var f := _de(ps, "fisalis")
	for t: Dictionary in _de(ps, "bolo_de_fuba"):
		if t.pw < 4 or t.pw <= t.ph: continue
		var em := func(x: int, y: int) -> Array: return f.filter(func(d: Dictionary) -> bool: return d.c == t.c and d.pos == Vector2i(x, y))
		for x in range(t.pos.x, t.pos.x + t.pw - 3):
			var a: Array = em.call(x, t.pos.y - 2) + em.call(x + 2, t.pos.y - 2)
			if a.size() < 2: continue
			for dx in 3:
				var ponta: Array = em.call(x + dx, t.pos.y - 4)
				if not ponta.is_empty(): return [t] + a + ponta
	return []
## a pamonha em pe, duas ou mais fatias finas de bolo e duas fisalis: as teclas, o fole e os botoes. Vale para os dois lados
static func _sanfona(ps: Array) -> Array:
	for p: Dictionary in _de(ps, "pamonha"):
		if p.ph < 4: continue
		for lado: int in [1, -1]:
			var r: Array = [p]
			var x: int = p.pos.x + (p.pw if lado > 0 else 0) # a beira do que ja se formou
			var na_beira := func(tipo: String, em: int) -> Array: return _de(ps, tipo).filter(func(d: Dictionary) -> bool: return d.c == p.c and (d.pos.x if lado > 0 else d.pos.x + d.pw) == em)
			while true:
				var l: Array = na_beira.call("bolo_de_fuba", x).filter(func(d: Dictionary) -> bool: return d.pos.y == p.pos.y and d.pw == 1 and d.ph == p.ph)
				if l.is_empty(): break
				r.append(l[0]); x += lado
			var b: Array = na_beira.call("fisalis", x).filter(func(d: Dictionary) -> bool: return d.pos.y in [p.pos.y, p.pos.y + 2])
			if r.size() > 2 and b.size() == 2: return r + b
	return []
## a quadrilha: um par, a mao dela no meio e outro par
static func _tunel(ps: Array) -> Array:
	for m: Dictionary in _de(ps, "mao_de_papel"):
		var par := func(y: int) -> Array: return _de(ps, "fisalis").filter(func(d: Dictionary) -> bool: return d.c == m.c and d.pos.y == y and d.pos.x >= m.pos.x and d.pos.x + d.pw <= m.pos.x + m.pw)
		var a: Array = par.call(m.pos.y - 2)
		var b: Array = par.call(m.pos.y + m.ph)
		if a.size() == 2 and b.size() == 2: return a + [m] + b
	return []
# ---------------------------------------------------------------- dia de vento
## a lata sem pender para nenhum lado: brilha do meio para fora, um lado de cada vez
static func _nivel(ps: Array, espacos: Array) -> Array:
	if absf(Grade.desnivel(ps, espacos)) > Grade.NIVEL: return []
	var longe := func(d: Dictionary) -> float: return absf(float(espacos[d.c].x) / 0.6 + d.pos.x + d.pw * 0.5 - int(espacos[d.c].colunas) * 0.5)
	var r := ps.duplicate()
	r.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return longe.call(a) < longe.call(b))
	return r
## o bolinho de arroz de ponta para cima e a vela, a tranca deitada embaixo dela e o casco, e o biju deitado embaixo do casco e o mar
static func _veleiro(ps: Array) -> Array:
	for v: Dictionary in _de(ps, "bolinho_de_arroz"):
		if posmod(v.rot, 4) != 0: continue
		for t: Dictionary in _de(ps, "queijo_tranca"):
			if t.c != v.c or t.pw < 4 or t.pw <= t.ph or not t.pos.y - v.pos.y - v.ph in [0, 1] or v.pos.x < t.pos.x or v.pos.x + v.pw > t.pos.x + t.pw: continue
			for b: Dictionary in _de(ps, "biju"):
				if b.c == t.c and b.pw > b.ph and b.pos.y - t.pos.y - t.ph in [0, 1] and _cruza(b.pos.x, b.pw, t.pos.x, t.pw): return [v, t, b]
	return []
## dois bolinhos de arroz de costas um para o outro, cada um com a ponta para fora, e um biju saindo de uma das pontas: a pipa e a rabiola
static func _pipa(ps: Array) -> Array:
	var l := _de(ps, "bolinho_de_arroz")
	for a: Dictionary in l:
		if posmod(a.rot, 4) != 3: continue
		for b: Dictionary in l:
			if b.c != a.c or posmod(b.rot, 4) != 1 or b.pos != a.pos + Vector2i(3, 0): continue
			for r: Dictionary in _de(ps, "biju"):
				if r.c == a.c and r.pw > r.ph and r.pos.y == a.pos.y + 1 and (r.pos.x - b.pos.x - 3 in [0, 1] or a.pos.x - r.pos.x - 3 in [0, 1]): return [a, b, r]
	return []
## uma bolinha de melao e quatro bijus correndo em volta dela, cada um atras do outro. Vale girar para os dois lados
static func _catavento(ps: Array) -> Array:
	var l := _de(ps, "biju")
	for m: Dictionary in _de(ps, "melao"):
		for lado: Array in [[[-1, -1, 3], [2, -1, 1], [0, 2, 3], [-1, 0, 1]], [[0, -1, 3], [2, 0, 1], [-1, 2, 3], [-1, -1, 1]]]:
			var r: Array = [m]
			for p: Array in lado:
				var q := l.filter(func(b: Dictionary) -> bool: return b.c == m.c and b.pos == m.pos + Vector2i(p[0], p[1]) and b.pw == p[2])
				if q.is_empty(): break
				r.append(q[0])
			if r.size() == 5: return r
	return []
