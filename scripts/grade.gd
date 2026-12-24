class_name Grade extends RefCounted
## Logica pura do puzzle. Usada pelo jogo e pelo solucionador.
var comps: Array = []
var max_alt := 3
var pecas := {} ## id -> {c, pos, w, h, alt, base, fragil}
func _init(fase: Dictionary) -> void:
	comps = fase.compartimentos
	max_alt = int(fase.altura_max)
static func forma_banana(n: int) -> Vector3i: ## colunas, linhas, altura
	if n <= 1: return Vector3i(2, 2, 2)
	return Vector3i(n, 2 if n <= 5 else 3, 2)
static func forma_gomos(n: int) -> Vector3i: return Vector3i(n, 2, 2)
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
			if a.fragil and not (pecas.has(id) and pecas[id].fragil) and not _novo_fragil: return -1
			base = maxi(base, a.base + a.alt)
	if base > 0 and base + alt > max_alt + 2: return -1
	return base
var _novo_fragil := false
func poe(id: Variant, c: int, p: Vector2i, w: int, h: int, alt: int, fragil := false, classe := SECO) -> int:
	_novo_fragil = fragil
	var b := cabe(id, c, p, w, h, alt)
	if b >= 0: pecas[id] = {"c": c, "pos": p, "w": w, "h": h, "alt": alt, "base": b, "fragil": fragil, "classe": classe}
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
## seco = so vale arrumacao em que nada crocante encosta em nada molhado
var _seco := false
func resolve(ps: Array, limite := 6000, seco := false) -> Dictionary:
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
					if b >= 0 and b + d.alt <= max_alt and k >= desde and not (_seco and _molharia(d, c, Vector2i(x, y), w, h, b)): vagas.append(k)
					lugares.append([c, x, y, w, h, rot])
	lim[0] -= lugares.size()
	vagas.sort()
	for k in vagas:
		if lim[0] < 0: return false
		var v: Array = lugares[k % 100000]
		var p := Vector2i(v[1], v[2])
		r[d.id] = {"c": v[0], "pos": p, "pw": v[3], "ph": v[4], "base": poe(d.id, v[0], p, v[3], v[4], d.alt, d.fragil, d.get("classe", SECO)), "rot": v[5]}
		var igual: bool = i + 1 < l.size() and l[i + 1].w == d.w and l[i + 1].h == d.h and l[i + 1].alt == d.alt and l[i + 1].fragil == d.fragil
		if _res(l, i + 1, r, lim, k if igual else 0): return true # pecas iguais em ordem: trocar uma pela outra nao e outra tentativa
		tira(d.id); r.erase(d.id)
	return false
