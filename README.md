# Lancheira (nome provisório)

Jogo cozy 3D: você prepara, com as próprias mãos, a lancheira de uma menina, do primeiro dia de aula à formatura, e conhece quem ela é pelo que volta dentro dela.

![Capturas da fase 1](docs/capturas-fase1.jpg)

**Estado:** fase 1 jogável nas 12 etapas, com três lancheiras. Detalhes em [PROGRESSO.md](PROGRESSO.md).

## Rodar
1. Instale o [Godot 4.8](https://godotengine.org/download).
2. Importe esta pasta no Godot e aperte F5.

## Testar
```
godot --headless --path . -s testes/solucionador.gd
godot --headless --path . --fixed-fps 240 -- --robo
```

## Exportar
```
godot --headless --path . --export-release Web saida/web/index.html
godot --headless --path . --export-release Windows saida/windows/Lancheira.exe
```

## Pastas
| Pasta | O que tem |
|---|---|
| `scripts/`, `shaders/` | o jogo |
| `data/` | fases, alimentos e lancheiras |
| `arte/`, `blender/` | modelos prontos e os scripts que os geram |
| `audio/` | sons e o script que os gera |
| `testes/` | solucionador, robô e teste no navegador |
| `docs/` | fichas de toque, pesquisa, créditos e guias |

Áudio e fonte de terceiros: ver [docs/creditos-audio.md](docs/creditos-audio.md) e `fontes/OFL.txt`.
