# Lancheira (nome provisório)

Jogo cozy 3D: você prepara, com as próprias mãos, a lancheira de uma menina, do primeiro dia de aula à formatura, e conhece quem ela é pelo que volta dentro dela.

![Capturas da fase 1](docs/capturas-fase1.jpg)

![Capturas do dia de chuva](docs/capturas-fase2.jpg)

![Capturas do dia de calor](docs/capturas-fase3.jpg)

![Capturas do dia de frio](docs/capturas-fase4.jpg)

![Capturas do dia de passeio](docs/capturas-fase5.jpg)

![Capturas do dia de festa](docs/capturas-fase6.jpg)

![Capturas do dia de vento](docs/capturas-fase7.jpg)

**Estado:** sete dias jogáveis, o primeiro dia de aula, um dia de chuva, um dia de calor, um dia de frio, um dia de passeio, um dia de festa e um dia de vento, cada um com 12 etapas, três lancheiras e nove estrelas para descobrir. Física, água que enche e escoa e uma casa para mexer. Detalhes em [PROGRESSO.md](PROGRESSO.md).

## Baixar e jogar
[**Lancheira.zip**](https://github.com/MauricioSts/cozy/releases/latest/download/Lancheira.zip): um arquivo só, com o jogo para Windows e para Linux. Descompacte e abra o do seu sistema. O `LEIA-ME.txt` dentro dele explica o resto.

## Rodar pelo código
1. Instale o [Godot 4.8](https://godotengine.org/download).
2. Importe esta pasta no Godot e aperte F5. A primeira abertura demora um pouco, enquanto o Godot importa as texturas.

## Testar
```
godot --headless --path . -s testes/solucionador.gd
godot --headless --path . --fixed-fps 240 -- --robo
```

O robô joga a fase inteira e acusa objeto atravessando outro, gesto que não funciona e etapa travada. Para medir o tempo de quadro, rode com janela: `godot --path . -- --robo --perf`. Os outros argumentos estão em [PROGRESSO.md](PROGRESSO.md).

## Exportar
```
godot --headless --path . --export-release Web saida/web/index.html
godot --headless --path . --export-release Windows saida/windows/Lancheira.exe
```

## Pastas
| Pasta | O que tem |
|---|---|
| `scripts/`, `shaders/` | o jogo (mapa dos arquivos em [PROGRESSO.md](PROGRESSO.md)) |
| `data/` | fases, alimentos e lancheiras |
| `arte/`, `blender/` | modelos e texturas prontos, e os scripts que os geram |
| `audio/` | sons, gravações CC0 de origem e os scripts que geram e medem |
| `i18n/` | textos em português e inglês |
| `testes/` | solucionador, robô e teste no navegador |
| `docs/` | fichas de toque, pesquisa, créditos e guias |

Áudio e fonte de terceiros: ver [docs/creditos-audio.md](docs/creditos-audio.md) e `fontes/OFL.txt`.
