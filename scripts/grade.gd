class_name Grade extends RefCounted
## Logica pura do puzzle. Usada pelo jogo e pelo solucionador.
var comps: Array = []
var max_alt := 3
var plana := false ## dia em que nada se empilha: toda comida e alta demais para ter outra em cima
var equilibra := false ## dia da lata que balanca: so fica quieta com os dois lados pesando igual
var apoia := false ## dia em que nada fica pendurado: quem sobe precisa de comida da mesma altura embaixo dela inteira
var pecas := {} ## id -> {c, pos, w, h, alt, base, fragil}
func _init(fase: Dictionary) -> void:
	comps = fase.compartimentos
	max_alt = int(fase.altura_max)
	plana = not fase.get("empilha", true)
	apoia = fase.get("apoia", false)
	equilibra = fase.get("equilibra", false)
static func forma_banana(n: int) -> Vector3i: ## colunas, linhas, altura
	if n <= 1: return Vector3i(2, 2, 2)
	return Vector3i(n, 2 if n <= 5 else 3, 2)
static func forma_gomos(n: int) -> Vector3i: return Vector3i(n, 2, 2)
static func forma_paes(n: int) -> Vector3i: return Vector3i(n * 2, 2, 1) ## paes de queijo que assaram grudados
static func forma_barra(n: int) -> Vector3i: return Vector3i(n, 2, 1) ## a barrinha de aveia, cortada em qualquer casa
static func forma_rolo(n: int) -> Vector3i: return Vector3i(n, 2, 3) if n > 1 else Vector3i(2, 2, 2) ## a fatia sozinha tomba e mostra o caracol
static func forma_bolo(n: int) -> Vector3i: return Vector3i(n / 10, n % 10, 2) ## o pedaco do bolo, que se corta para os dois lados: n = dez vezes as colunas, mais as linhas
static func forma_tranca(n: int) -> Vector3i: return Vector3i(n, 2, 2) ## a tranca de queijo, cortada entre dois nos
static func canto(k: int) -> Vector2i: return Vector2i(k / 10, k % 10) ## um canto do pedaco, no mesmo codigo
static func quanto(tipo: String, n: int) -> int: return n / 10 * (n % 10) if tipo == "bolo_de_fuba" else n ## quanta comida ha num pedaco: os de uma mesma somam a inteira
## o molhado estraga o crocante que encosta nele
enum {SECO, MOLHADO, CROCANTE}
## duas pecas tem uma face em comum? De lado, com alturas que se cruzam, ou uma em cima da outra. So a quina nao conta
static func encosta(a: Dictionary, b: Dictionary) -> bool:
	if a.c != b.c: return false
	var faces := 0
	for v: Array in [[a.pos.x, a.pw, b.pos.x, b.pw], [a.pos.y, a.ph, b.pos.y, b.ph], [a.base, a.alt, b.base, b.alt]]:
		var longe: int = maxi(v[0], v[2]) - mini(v[0] + v[1], v[2] + v[3])
		if longe > 0: return false
		if longe == 0: faces += 1
	return faces == 1
static func murchas(ps: Array) -> Array: ## as crocantes que encostam em algo molhado
	return ps.filter(func(d: Dictionary) -> bool: return d.get("classe", 0) == CROCANTE and ps.any(func(o: Dictionary) -> bool: return o.get("classe", 0) == MOLHADO and encosta(d, o)))
static func quentes(ps: Array) -> Array: ## os meios ovos longe do gelo
	return ps.filter(func(d: Dictionary) -> bool: return d.tipo == "ovo" and not ps.any(func(o: Dictionary) -> bool: return o.tipo == "pinguim" and encosta(d, o)))
## o que cada comida pesa, na lata que balanca. A tranca pesa por no, e por isso o corte tambem e um jeito de acertar
const PESO := {"queijo_tranca": 2, "bolinho_de_arroz": 6, "melao": 2, "biju": 1}
const NIVEL := 3.0 ## ate aqui a lata fica quieta: um biju a tres casas do meio
static func peso(d: Dictionary) -> int: return int(PESO.get(d.tipo, 0)) * (maxi(d.pw, d.ph) if d.tipo == "queijo_tranca" else 1)
## para que lado a lata pende, e quanto: peso vezes a distancia do meio, em casas. Menos e para a esquerda
static func desnivel(ps: Array, espacos: Array) -> float:
	var t := 0.0
	for d: Dictionary in ps: t += peso(d) * _braco(d.c, d.pos.x + d.pw * 0.5, espacos)
	return t
static func _braco(c: int, x: float, espacos: Array) -> float: return float(espacos[c].x) / 0.6 + x - int(espacos[c].colunas) * 0.5
const ABERTAS := ["milho", "kiwi", "colherzinha", "pera"] ## nada pousa em cima delas
## os pedacos de pao de queijo fora do vapor. So conta quem esta em cima do pote quente, e cada pao da tira precisa estar sobre ele
static func frias(ps: Array) -> Array:
	return ps.filter(func(d: Dictionary) -> bool: return d.tipo == "pao_de_queijo" and not ps.any(func(o: Dictionary) -> bool: return o.tipo == "creme_de_abobora" and _no_vapor(d, o)))
static func _no_vapor(d: Dictionary, o: Dictionary) -> bool:
	if d.c != o.c or d.base != o.base + o.alt: return false
	var deitada: bool = d.pw >= d.ph
	for k in maxi(d.pw, d.ph) / 2: # um pao por vez
		var p: Vector2i = d.pos + (Vector2i(k * 2, 0) if deitada else Vector2i(0, k * 2))
		if p.x >= o.pos.x + o.pw or o.pos.x >= p.x + 2 or p.y >= o.pos.y + o.ph or o.pos.y >= p.y + 2: return false
	return true
## as casas vazias encostadas na pera: por elas ela balanca no caminho. Parede tambem segura. [espaco, coluna, linha]
static func soltas(ps: Array, espacos: Array) -> Array[Vector3i]:
	var r: Array[Vector3i] = []
	for p: Dictionary in ps:
		if p.tipo != "pera": continue
		for q in _em_torno(p.pos, p.pw, p.ph, int(espacos[p.c].colunas), int(espacos[p.c].linhas)):
			if not ps.any(func(o: Dictionary) -> bool: return o.c == p.c and Rect2i(o.pos, Vector2i(o.pw, o.ph)).has_point(q)): r.append(Vector3i(p.c, q.x, q.y))
	return r
static func _em_torno(p: Vector2i, w: int, h: int, cols: int, lins: int) -> Array[Vector2i]: ## as casas com um lado em comum com a peca, dentro do espaco
	var r: Array[Vector2i] = []
	for x in w: r.append(p + Vector2i(x, -1)); r.append(p + Vector2i(x, h))
	for y in h: r.append(p + Vector2i(-1, y)); r.append(p + Vector2i(w, y))
	return r.filter(func(q: Vector2i) -> bool: return Rect2i(0, 0, cols, lins).has_point(q))
func _exposta() -> Vector3i: ## a primeira casa por onde uma pera ja posta ainda balanca; x = -1 se nao ha
	for id: Variant in pecas:
		var a: Dictionary = pecas[id]
		if a.tipo != "pera": continue
		for q in _em_torno(a.pos, a.w, a.h, int(comps[a.c].colunas), int(comps[a.c].linhas)):
			if not pecas.values().any(func(o: Dictionary) -> bool: return o.c == a.c and Rect2i(o.pos, Vector2i(o.w, o.h)).has_point(q)): return Vector3i(a.c, q.x, q.y)
	return Vector3i(-1, 0, 0)
func _esfriaria(d: Dictionary, c: int, p: Vector2i, w: int, h: int, base: int) -> bool: ## pao de queijo posto ali ficaria fora do vapor? O pote e a maior peca: quando chega a vez do pao, ele ja tem lugar
	if d.get("tipo", "") != "pao_de_queijo": return false
	var q := {"c": c, "pos": p, "pw": w, "ph": h, "base": base, "alt": d.alt}
	for id: Variant in pecas:
		var o: Dictionary = pecas[id]
		if o.tipo == "creme_de_abobora" and _no_vapor(q, {"c": o.c, "pos": o.pos, "pw": o.w, "ph": o.h, "base": o.base, "alt": o.alt}): return false
	return true
func _molharia(d: Dictionary, c: int, p: Vector2i, w: int, h: int, base: int) -> bool: ## posta ali, d encostaria em quem nao deve?
	var k: int = d.get("classe", 0)
	if k == SECO: return false
	var q := {"c": c, "pos": p, "pw": w, "ph": h, "base": base, "alt": d.alt}
	for id: Variant in pecas:
		var o: Dictionary = pecas[id]
		if o.c == c and o.classe == MOLHADO + CROCANTE - k and encosta(q, {"c": o.c, "pos": o.pos, "pw": o.w, "ph": o.h, "base": o.base, "alt": o.alt}): return true
	return false
func _toca(a: Dictionary, c: int, p: Vector2i, w: int, h: int) -> bool:
	return a.c == c and p.x < a.pos.x + a.w and a.pos.x < p.x + w and p.y < a.pos.y + a.h and a.pos.y < p.y + h
## altura da base se couber, -1 se nao couber
func cabe(id: Variant, c: int, p: Vector2i, w: int, h: int, alt: int) -> int:
	if p.x < 0 or p.y < 0 or p.x + w > int(comps[c].colunas) or p.y + h > int(comps[c].linhas): return -1
	var base := 0
	for k: Variant in pecas:
		if k == id: continue
		var a: Dictionary = pecas[k]
		if _toca(a, c, p, w, h):
			if plana or a.tipo in ABERTAS: return -1
			if a.fragil and not (pecas.has(id) and pecas[id].fragil) and not _novo_fragil: return -1
			base = maxi(base, a.base + a.alt)
	if base > 0 and base + alt > max_alt + 2: return -1
	if apoia and base > 0 and _apoio(id, c, p, w, h, base) < w * h: return -1
	return base
func _apoio(id: Variant, c: int, p: Vector2i, w: int, h: int, base: int) -> int: ## quantas casas embaixo dela estao exatamente nessa altura
	var n := 0
	for k: Variant in pecas:
		var a: Dictionary = pecas[k]
		if k != id and a.base + a.alt == base and _toca(a, c, p, w, h): n += Rect2i(a.pos, Vector2i(a.w, a.h)).intersection(Rect2i(p, Vector2i(w, h))).get_area()
	return n
var _novo_fragil := false
func poe(id: Variant, c: int, p: Vector2i, w: int, h: int, alt: int, fragil := false, classe := SECO, tipo := "") -> int:
	_novo_fragil = fragil
	var b := cabe(id, c, p, w, h, alt)
	if b >= 0: pecas[id] = {"c": c, "pos": p, "w": w, "h": h, "alt": alt, "base": b, "fragil": fragil, "classe": classe, "tipo": tipo}
	return b
func testa(id: Variant, c: int, p: Vector2i, w: int, h: int, alt: int, fragil: bool) -> int:
	_novo_fragil = fragil
	return cabe(id, c, p, w, h, alt)
func tira(id: Variant) -> void: pecas.erase(id)
func apoiadas(id: Variant) -> bool: ## alguem em cima dela?
	if not pecas.has(id): return false
	var a: Dictionary = pecas[id]
	for k: Variant in pecas:
		if k != id and pecas[k].base >= a.base + a.alt and _toca(pecas[k], a.c, a.pos, a.w, a.h): return true
	return false
func altos() -> Array: ## quem impede a tampa de fechar
	return pecas.keys().filter(func(k: Variant) -> bool: return pecas[k].base + pecas[k].alt > max_alt)

## completa o que falta. ps: [{id, w, h, alt, fragil, classe}] -> {id: {c, pos, pw, ph, base, rot}} ou {} se nao achar
## limite = encaixes testados: cerca de 1 ms a cada mil. Sem ele, um caso ruim congelaria a tela por segundos
## seco = so vale arrumacao que respeita a regra do dia: nada crocante encosta em nada molhado, todo pao de queijo fica no vapor e a pera viaja abracada
var _seco := false
func resolve(ps: Array, limite := 6000, seco := false) -> Dictionary:
	if plana:
		var a: Array = arrumacoes(ps, 1, limite, seco)
		return a[0] if not a.is_empty() else {}
	_seco = seco
	var l := ps.duplicate()
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _ordem(a) > _ordem(b))
	var r := {}
	var ok := _res(l, 0, r, [limite], 0)
	for id: Variant in r: tira(id)
	return r if ok else {}
## as grandes primeiro; as iguais ficam juntas
func _ordem(a: Dictionary) -> float: return a.w * a.h * a.alt * (0.5 if a.fragil else 1.0) + a.w * 0.01 + a.h * 0.0001
## sem saida: qual destas pecas ja postas, fora do lugar, abre caminho para as que faltam? null se nenhuma abre sozinha
func culpada(faltam: Array, postas: Array, seco := false) -> Variant:
	for x: Dictionary in postas:
		var g: Dictionary = pecas[x.id]
		tira(x.id)
		var abre := not resolve(faltam + [x], 1500, seco).is_empty()
		pecas[x.id] = g
		if abre: return x.id
	return null
func _res(l: Array, i: int, r: Dictionary, lim: Array, desde: int) -> bool:
	if _seco:
		var v := _exposta()
		if v.x >= 0: return _abraca(l, i, r, lim, v)
	if i == l.size(): return true
	var d: Dictionary = l[i]
	var vagas: Array[int] = [] ## altura * 100000 + lugar: primeiro no fundo, depois empilhando
	var lugares: Array = []
	for c in comps.size():
		for rot in 2:
			if rot == 1 and d.w == d.h: continue
			var w: int = d.w if rot == 0 else d.h
			var h: int = d.h if rot == 0 else d.w
			for y in int(comps[c].linhas) - h + 1:
				for x in int(comps[c].colunas) - w + 1:
					var b := testa(d.id, c, Vector2i(x, y), w, h, d.alt, d.fragil)
					var k := b * 100000 + lugares.size()
					if b >= 0 and b + d.alt <= max_alt and k >= desde and not (_seco and (_molharia(d, c, Vector2i(x, y), w, h, b) or _esfriaria(d, c, Vector2i(x, y), w, h, b))): vagas.append(k)
					lugares.append([c, x, y, w, h, rot])
	lim[0] -= lugares.size()
	vagas.sort()
	for k in vagas:
		if lim[0] < 0: return false
		var v: Array = lugares[k % 100000]
		var p := Vector2i(v[1], v[2])
		r[d.id] = {"c": v[0], "pos": p, "pw": v[3], "ph": v[4], "base": poe(d.id, v[0], p, v[3], v[4], d.alt, d.fragil, d.get("classe", SECO), d.get("tipo", "")), "rot": v[5]}
		var igual: bool = i + 1 < l.size() and l[i + 1].w == d.w and l[i + 1].h == d.h and l[i + 1].alt == d.alt and l[i + 1].fragil == d.fragil
		if _res(l, i + 1, r, lim, k if igual else 0): return true # pecas iguais em ordem: trocar uma pela outra nao e outra tentativa
		tira(d.id); r.erase(d.id)
	return false
## a pera ja esta no lugar e a casa v, encostada nela, esta vazia: a proxima peca e uma que a cubra. Se nenhuma cobre, a pera nao podia estar ali
func _abraca(l: Array, i: int, r: Dictionary, lim: Array, v: Vector3i) -> bool:
	var vistas := {} # pecas iguais: basta tentar uma
	for k in range(i, l.size()):
		var d: Dictionary = l[k]
		var tipo := [d.w, d.h, d.alt, d.fragil]
		if vistas.has(tipo): continue
		vistas[tipo] = true
		for rot in 1 if d.w == d.h else 2:
			var w: int = d.w if rot == 0 else d.h
			var h: int = d.h if rot == 0 else d.w
			for y in range(v.z - h + 1, v.z + 1):
				for x in range(v.y - w + 1, v.y + 1):
					lim[0] -= 1
					if lim[0] < 0: return false
					var p := Vector2i(x, y)
					if testa(d.id, v.x, p, w, h, d.alt, d.fragil) != 0: continue
					l[k] = l[i]; l[i] = d
					r[d.id] = {"c": v.x, "pos": p, "pw": w, "ph": h, "base": poe(d.id, v.x, p, w, h, d.alt, d.fragil, d.get("classe", SECO), d.get("tipo", "")), "rot": rot}
					if _res(l, i + 1, r, lim, 0): return true
					tira(d.id); r.erase(d.id)
					l[i] = l[k]; l[k] = d
	return false
# ---------------------------------------------------------------- dia em que nada se empilha
## Cada espaco vira um numero, uma casa por bit. A procura cobre sempre a primeira casa vazia: com uma peca ou com nada, enquanto ainda houver
## lugar para desperdicar. Acha em centenas de passos o que a outra procura, que vai peca por peca, leva milhoes.
var _oc: Array[int] = [] ## casas ocupadas de cada espaco
var _ch: Array[int] = [] ## o espaco cheio
var _em: Array = [] ## espaco -> tipo -> primeira casa -> [[mascara, giro]]
var _falta: Array[int] = [] ## quantas de cada tipo ainda nao entraram
var _resta := 0
var _tipos: Array = []
var _feito: Array = [] ## [tipo, espaco, casa, giro, mascara]
var _achadas: Array = []
var _passos := 0
var _quero := 1
var _frio: Array = [] ## com junto: [espaco, casas vizinhas do gelo]
var _fila: Array[int] = [] ## em que ordem os espacos sao preenchidos
var _ja: Array = [] ## no dia da lata: o que ja esta dentro, e quem ainda nao tem nada pode ser virado de lado
var _nivela := false
## ate quantas arrumacoes diferentes para as pecas que faltam. junto = so valem as que respeitam a regra do dia: o ovo encostado no gelo, ou a lata nivelada
func arrumacoes(ps: Array, quero := 1, limite := 6000, junto := false) -> Array:
	_nivela = junto and equilibra
	if _nivela:
		junto = false
		_ja = pecas.values().map(func(a: Dictionary) -> Dictionary: return {"tipo": a.tipo, "c": a.c, "pos": a.pos, "pw": a.w, "ph": a.h})
	_oc = []; _ch = []; _em = []; _falta = []; _tipos = []; _feito = []; _achadas = []; _resta = ps.size(); _passos = limite; _quero = quero; _frio = []
	var area := 0
	for d: Dictionary in ps:
		area += d.w * d.h
		var i := _tipos.find_custom(func(t: Dictionary) -> bool: return t.w == d.w and t.h == d.h and t.tipo == d.get("tipo", ""))
		if i < 0: _tipos.append({"w": d.w, "h": d.h, "tipo": d.get("tipo", ""), "ids": []}); i = _tipos.size() - 1
		_tipos[i].ids.append(d.id)
	var vez := func(t: Dictionary) -> float: return t.w * t.h + t.w * 0.01 + (200.0 if junto and t.tipo == "pinguim" else 100.0 if junto and t.tipo == "ovo" else 0.0)
	_tipos.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return vez.call(a) > vez.call(b))
	for t: Dictionary in _tipos: _falta.append((t.ids as Array).size())
	for c in comps.size():
		var cols := int(comps[c].colunas)
		var lins := int(comps[c].linhas)
		_ch.append((1 << (cols * lins)) - 1); _oc.append(0)
		for id: Variant in pecas:
			var a: Dictionary = pecas[id]
			if a.c == c: _oc[c] |= _casas(cols, a.pos.x, a.pos.y, a.w, a.h)
		area -= cols * lins - _conta(_oc[c])
		var por: Array = []
		for t: Dictionary in _tipos:
			var l := {}
			for giro in 1 if t.w == t.h else 2:
				var w: int = t.h if giro else t.w
				var h: int = t.w if giro else t.h
				for y in lins - h + 1:
					for x in cols - w + 1:
						var mk := _casas(cols, x, y, w, h)
						if mk & _oc[c]: continue
						if not l.has(y * cols + x): l[y * cols + x] = []
						l[y * cols + x].append([mk, giro])
			por.append(l)
		_em.append(por)
	for i in _tipos.size(): # uma peca sem nenhum lugar: nem adianta procurar
		if _em.all(func(p: Array) -> bool: return p[i].is_empty()): return []
	if area > 0: return []
	_fila.assign(range(comps.size()))
	if equilibra: _sorteia(-area, limite); return _achadas
	if not junto: _cobre(0, 0, -area, null); return _achadas
	var ovos: Array = []
	for id: Variant in pecas:
		var a: Dictionary = pecas[id]
		var mk := _casas(int(comps[a.c].colunas), a.pos.x, a.pos.y, a.w, a.h)
		if a.get("tipo", "") == "pinguim": _frio = [a.c, _em_volta(mk, a.c)]
		elif a.get("tipo", "") == "ovo": ovos.append([a.c, mk])
	if not _frio.is_empty() and ovos.any(func(z: Array) -> bool: return z[0] != _frio[0] or not z[1] & _frio[1]): return []
	for c in comps.size(): # o espaco do gelo e o primeiro a encher
		if _achadas.size() >= quero or (not _frio.is_empty() and _frio[0] != c) or ovos.any(func(z: Array) -> bool: return z[0] != c): continue
		_passos = limite / comps.size()
		_fila.sort_custom(func(a: int, b: int) -> bool: return (a if a != c else -1) < (b if b != c else -1))
		_cobre(0, 0, -area, ovos)
	return _achadas
static func _casas(cols: int, x: int, y: int, w: int, h: int) -> int:
	var r := 0
	for k in h: r |= ((1 << w) - 1) << (x + cols * (y + k))
	return r
static func _conta(m: int) -> int:
	var n := 0
	while m: m &= m - 1; n += 1
	return n
func _em_volta(m: int, c: int) -> int: ## as casas que tem um lado em comum com m
	var cols := int(comps[c].colunas)
	var borda := 0
	for y in int(comps[c].linhas): borda |= 1 << (y * cols)
	return ((m << cols) | (m >> cols) | ((m << 1) & ~borda) | ((m & ~borda) >> 1)) & _ch[c] & ~m
func _cobre(n: int, casa: int, folga: int, ovos: Variant) -> bool: ## n = espaco da vez, na fila. Devolve se ja chega. ovos = null quando tanto faz
	_passos -= 1
	if _passos < 0: return true
	if _resta == 0: return _anota_achada()
	while _oc[_fila[n]] == _ch[_fila[n]]:
		if n == 0 and ovos != null and _faltam_frios(): return false
		n += 1; casa = 0
		if n == _fila.size(): return false
	var c := _fila[n]
	var o := _oc[c]
	while (o >> casa) & 1: casa += 1
	for i in _tipos.size():
		if _falta[i] == 0: continue
		for l: Array in _em[c][i].get(casa, []):
			var mk: int = l[0]
			if o & mk: continue
			var frio := _frio
			var eovo: bool = ovos != null and _tipos[i].tipo == "ovo"
			if ovos != null and _tipos[i].tipo == "pinguim":
				var v := _em_volta(mk, c)
				if (ovos as Array).any(func(z: Array) -> bool: return z[0] != c or not z[1] & v): continue
				_frio = [c, v]
			elif eovo and not _frio.is_empty() and (_frio[0] != c or not _frio[1] & mk): continue
			if eovo: ovos.append([c, mk])
			_falta[i] -= 1; _resta -= 1; _oc[c] = o | mk; _feito.append([i, c, casa, l[1]])
			var chega := _cobre(n, casa, folga, ovos)
			_falta[i] += 1; _resta += 1; _oc[c] = o; _feito.pop_back(); _frio = frio
			if eovo: ovos.pop_back()
			if chega: return true
	if folga == 0: return false
	_oc[c] = o | (1 << casa) # esta casa fica vazia
	var fim := _cobre(n, casa, folga - 1, ovos)
	_oc[c] = o
	return fim
func _faltam_frios() -> bool: ## o espaco do gelo encheu sem o gelo, ou sem os ovos
	for i in _tipos.size():
		if _falta[i] > 0 and _tipos[i].tipo in ["pinguim", "ovo"]: return true
	return false
func _anota_achada() -> bool:
	var r := {}
	var usou := {}
	for f: Array in _feito:
		var t: Dictionary = _tipos[f[0]]
		var k: int = usou.get(f[0], 0)
		usou[f[0]] = k + 1
		var cols := int(comps[f[1]].colunas)
		r[t.ids[k]] = {"c": f[1], "pos": Vector2i(f[2] % cols, f[2] / cols), "pw": t.h if f[3] else t.w, "ph": t.w if f[3] else t.h, "base": 0, "rot": f[3], "tipo": t.tipo}
	if _nivela and not _acerta(r): return false
	if equilibra:
		var cara := r.values().map(func(d: Dictionary) -> String: return "%s%d%s%d" % [d.tipo, d.c, d.pos, d.rot])
		cara.sort()
		if _vistas.has(cara): return false # duas procuras podem chegar na mesma
		_vistas[cara] = true
	_achadas.append(r)
	return _achadas.size() >= _quero
## Na lata as pecas sao grandes e os espacos, estreitos: quem comeca mal so descobre no fim. Varias procuras curtas, cada uma noutra ordem, acham o que uma comprida nao acha.
## A sorte sai da propria mesa: a mesma mesa tem sempre a mesma resposta
var _ordens: Array = []
var _vistas := {}
const CURTA := 1000
func _sorteia(folga: int, limite: int) -> void:
	var sorte := RandomNumberGenerator.new()
	sorte.seed = hash([_oc, _tipos.map(func(t: Dictionary) -> Array: return [t.tipo, t.w, (t.ids as Array).size()])])
	var mistura := func(l: Array) -> Array:
		for i in range(l.size() - 1, 0, -1):
			var k := sorte.randi_range(0, i)
			var x: Variant = l[i]
			l[i] = l[k]; l[k] = x
		return l
	_vistas = {}
	var naturais := _fila.duplicate()
	while limite > 0 and _achadas.size() < _quero:
		_ordens = []
		for k in 11: # -1 e deixar a casa vazia: quase sempre a ultima ideia
			var l: Array = mistura.call(range(_tipos.size()))
			if sorte.randf() < 0.3: l.insert(sorte.randi_range(0, l.size()), -1)
			else: l.append(-1)
			_ordens.append(l)
		_fila.assign(mistura.call(naturais.duplicate()))
		_passos = mini(CURTA, limite)
		var tinha := _passos
		_tenta(0, 0, folga)
		limite -= tinha - maxi(_passos, 0)
		if _passos >= 0 and _achadas.size() < _quero: return # olhou tudo: nao ha mais nenhuma
func _tenta(n: int, casa: int, folga: int) -> bool: ## como _cobre, com a ordem sorteada
	_passos -= 1
	if _passos < 0: return true
	if _resta == 0: return _anota_achada()
	while _oc[_fila[n]] == _ch[_fila[n]]:
		n += 1; casa = 0
		if n == _fila.size(): return false
	var c := _fila[n]
	var o := _oc[c]
	while (o >> casa) & 1: casa += 1
	var acaso := casa * 5 + n * 3 + _passos
	for i: int in _ordens[acaso % _ordens.size()]:
		if i < 0:
			if folga == 0: continue
			_oc[c] = o | (1 << casa) # esta casa fica vazia
			var fim := _tenta(n, casa, folga - 1)
			_oc[c] = o
			if fim: return true
			continue
		if _falta[i] == 0: continue
		var jeitos: Array = _em[c][i].get(casa, [])
		for g in jeitos.size():
			var l: Array = jeitos[(g + acaso) % jeitos.size()]
			var mk: int = l[0]
			if o & mk: continue
			_falta[i] -= 1; _resta -= 1; _oc[c] = o | mk; _feito.append([i, c, casa, l[1]])
			var chega := _tenta(n, casa, folga)
			_falta[i] += 1; _resta += 1; _oc[c] = o; _feito.pop_back()
			if chega: return true
	return false
## A mesma arrumacao no espelho cabe do mesmo jeito e pesa para o outro lado. Vira de lado, um por um, os espacos que ainda estavam vazios, e troca os iguais entre si:
## quase toda arrumacao tem assim uma irma nivelada. Falso se nenhuma serve
func _acerta(r: Dictionary) -> bool:
	var fixo := desnivel(_ja, comps)
	var livres: Array = range(comps.size()).filter(func(c: int) -> bool: return not _ja.any(func(d: Dictionary) -> bool: return d.c == c))
	var pesa: Array[float] = [] # de cada espaco: quanta comida, e quanto ela pende dentro dele
	var pende: Array[float] = []
	for c in comps.size(): pesa.append(0.0); pende.append(0.0)
	for d: Dictionary in r.values():
		pesa[d.c] += peso(d)
		pende[d.c] += peso(d) * (d.pos.x + d.pw * 0.5 - int(comps[d.c].colunas) * 0.5)
	for c in comps.size():
		if not c in livres: fixo += pesa[c] * float(comps[c].x) / 0.6 + pende[c]
	var trocas: Array = [[]]
	for a: int in livres:
		for b: int in livres:
			if b > a and comps[a].colunas == comps[b].colunas and comps[a].linhas == comps[b].linhas and comps[a].x != comps[b].x: trocas.append([a, b])
	var melhor := [INF]
	for tr: Array in trocas:
		for vira in 1 << livres.size():
			var t := fixo
			for i in livres.size():
				var c: int = livres[i]
				var de: int = c if not c in tr else tr[0] if c == tr[1] else tr[1]
				t += pesa[de] * float(comps[c].x) / 0.6 + pende[de] * (-1.0 if vira >> i & 1 else 1.0)
			if absf(t) < absf(melhor[0]) - 0.01: melhor = [t, tr, vira]
	if absf(melhor[0]) > NIVEL: return false
	for d: Dictionary in r.values():
		if d.c in melhor[1]: d.c = melhor[1][0] if d.c == melhor[1][1] else melhor[1][1]
		var i := livres.find(d.c)
		if i >= 0 and melhor[2] >> i & 1: d.pos = Vector2i(int(comps[d.c].colunas) - d.pos.x - d.pw, d.pos.y)
	return true
