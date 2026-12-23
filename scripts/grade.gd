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
func poe(id: Variant, c: int, p: Vector2i, w: int, h: int, alt: int, fragil := false) -> int:
	_novo_fragil = fragil
	var b := cabe(id, c, p, w, h, alt)
	if b >= 0: pecas[id] = {"c": c, "pos": p, "w": w, "h": h, "alt": alt, "base": b, "fragil": fragil}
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

## completa o que falta. ps: [{id, w, h, alt, fragil}] -> {id: {c, pos, pw, ph, base, rot}} ou {} se nao achar
func resolve(ps: Array, limite := 6000) -> Dictionary:
	var l := ps.duplicate()
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.w * a.h * a.alt * (0.5 if a.fragil else 1.0) > b.w * b.h * b.alt * (0.5 if b.fragil else 1.0))
	var r := {}
	var ok := _res(l, 0, r, [limite])
	for id: Variant in r: tira(id)
	return r if ok else {}
func _res(l: Array, i: int, r: Dictionary, lim: Array) -> bool:
	if i == l.size(): return true
	var d: Dictionary = l[i]
	for alvo in range(0, max_alt): ## primeiro no fundo, depois empilhando
		for c in comps.size():
			for rot in 2:
				if rot == 1 and d.w == d.h: continue
				var w: int = d.w if rot == 0 else d.h
				var h: int = d.h if rot == 0 else d.w
				for y in int(comps[c].linhas) - h + 1:
					for x in int(comps[c].colunas) - w + 1:
						if testa(d.id, c, Vector2i(x, y), w, h, d.alt, d.fragil) != alvo or alvo + d.alt > max_alt: continue
						lim[0] -= 1
						if lim[0] < 0: return false
						poe(d.id, c, Vector2i(x, y), w, h, d.alt, d.fragil)
						r[d.id] = {"c": c, "pos": Vector2i(x, y), "pw": w, "ph": h, "base": alvo, "rot": rot}
						if _res(l, i + 1, r, lim): return true
						tira(d.id); r.erase(d.id)
	return false
