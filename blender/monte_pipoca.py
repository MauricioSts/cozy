"""Onde cada pipoca descansa, na panela e no saquinho: cada uma cai no lugar mais baixo que acha, encostada nas de baixo.
uso: python3 blender/monte_pipoca.py   (escreve data/monte_pipoca.json)"""
import json, math, os, random

R = 0.185  # meia pipoca: elas se encaixam um pouco umas nas outras


def monte(quantas, dentro, chao, teto, semente, tentativas=160):
    g = random.Random(semente)
    l = []
    while len(l) < quantas:
        melhor = None
        for _ in range(tentativas):
            x, z = dentro(g)
            y = chao + R * 0.8
            for a, b, c in l:
                d = (a - x) ** 2 + (c - z) ** 2
                if d < 4 * R * R:
                    y = max(y, b + math.sqrt(4 * R * R - d) * 0.90)
            if melhor is None or y < melhor[1]:
                melhor = (x, y, z)
        if melhor[1] > teto:
            break
        l.append(melhor)
    return l


def giro(g):  # um quaternio qualquer
    a, b, c = g.random(), g.random() * math.tau, g.random() * math.tau
    return math.sqrt(1 - a) * math.sin(b), math.sqrt(1 - a) * math.cos(b), math.sqrt(a) * math.sin(c), math.sqrt(a) * math.cos(c)


def disco(r):
    def f(g):
        a, d = g.random() * math.tau, r * math.sqrt(g.random())
        return d * math.cos(a), d * math.sin(a)
    return f


def quadro(m):
    return lambda g: (g.uniform(-m, m), g.uniform(-m, m))


sai = {}
g = random.Random(3)
for nome, l in {"panela": monte(112, disco(1.36 - R), 0.07, 1.42, 1), "saco": monte(46, quadro(0.80 - R), 0.03, 0.97, 2)}.items():
    sai[nome] = [[round(v, 3) for v in (*p, *giro(g))] for p in l]
    print(nome, len(l), "de", round(min(p[1] for p in l), 2), "ate", round(max(p[1] for p in l), 2))
with open(os.path.join(os.path.dirname(__file__), "..", "data", "monte_pipoca.json"), "w") as f:
    json.dump(sai, f, separators=(",", ":"))
