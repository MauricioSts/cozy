class_name Gostos extends RefCounted
## O jeito de que ela gosta. Cada lancheira vale tres estrelas: uma por mandar e duas por gostos escondidos, que so os
## desenhos na geladeira contam. Conta pura sobre as pecas postas: serve ao jogo, ao robo e ao solucionador.
const DE := {"tres": ["mandou", "lua", "janelas"], "quatro": ["mandou", "casas", "predio"], "colunas": ["mandou", "trem", "rosto"]}
static func total() -> int: return DE.values().reduce(func(a: int, l: Array) -> int: return a + l.size(), 0)
