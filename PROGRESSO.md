# Progresso

**Estado (29/12/2026):** sete fases jogáveis do começo ao fim, cada uma com 12 etapas, três lancheiras e nove estrelas: o primeiro dia de aula, um dia de chuva, um dia de calor, um dia de frio, um dia de passeio, um dia de festa e um dia de vento. Versão 0.8.0, Godot 4.8 estável.

## Como rodar
- Editor: abrir a pasta no Godot 4.8 e apertar F5. F1 a F12 pulam para cada etapa (só em debug). Os dias e as lancheiras vêm sozinhos, um depois do outro; para rever um deles, "Escolher o dia" no menu.
- Testes sem janela:
  - `godot --headless --path . -s testes/solucionador.gd` confere, nos sete dias, que a comida cabe nas três lancheiras e que as três estrelas de cada uma são possíveis (`testes/perfeitas.json`).
  - `godot --headless --path . --fixed-fps 240 -- --robo` joga a fase inteira. Repetir com 60 e 20: já houve defeito que só aparecia em 240.
- Navegador: `python3 testes/navegador.py [etapa] [segundos] [lancheira]` (precisa da versão web exportada em `saida/web`).

### Argumentos do robô (depois de `--`)
| Argumento | Efeito |
|---|---|
| `--robo` | joga com os mesmos gestos do jogador |
| `--fase=N` | qual dia jogar (sem ele, o do progresso salvo) |
| `--etapa=N` `--ate=N` | começa com N etapas já feitas e para quando N estiverem feitas |
| `--vel=2` | velocidade da mão |
| `--lancheira=tres\|quatro\|colunas\|metades\|pistas\|asas` `--cor=N` | lancheira e cor |
| `--lingua=en` | língua |
| `--op=reduzir,leve` | liga opções do menu |
| `--q=0..2` | trava a qualidade (0 leve, 1 média, 2 alta) |
| `--fotos=pasta` `--passo=2` `--so=ESFREGA` | captura a cada tantos segundos, ou só durante uma dica |
| `--perf` | tempo de quadro por etapa, quadros travados e memória da placa (usar sem `--fixed-fps`) |
| `--placa=vista` | quanto custa cada parte da imagem, com a cena parada |
| `--recarrega=5` `--troca` | troca língua e lancheira no meio do jogo, duas vezes; com `--troca`, troca também de dia |
| `--toca` | mexe em tudo o que está na tela durante o dia |
| `--devolve --etapa=2` | erra o encaixe de cada alimento em cada vão e confere que ele volta sem atravessar nada |
| `--desajeitado=7` | joga mal, com a semente dada: larga no meio do caminho e no lugar errado, agarra o que não deve, desfaz o corte. A fase tem de terminar assim mesmo |
| `--apressado=6` | puxa depressa e solta logo, com a semente dada, como quem tem pressa. `PRESSA falhou` diz que gesto não aceitou oito puxões seguidos |
| `--trombada` | bate a comida da mão em cheio nas outras, no mesmo ponto, e confere que nada some nem vira número inválido |
| `--casa` | com progresso de verdade, mede se as coisas da casa que se juntam de um dia para o outro batem umas nas outras |
| `--forca_cruzado` | põe um objeto dentro do outro, para provar que o fiscal de colisão enxerga |
| `--ordem=banana,iogurte,batata,coco` | ordem do preparo; com `pote,tampa,base`, a ordem da lavagem |
| `--perfeito` | arruma do jeito de que ela gosta e ganha as três estrelas. Com `--longe` (dia de calor, três espaços), deixa os ovos longe do gelo: só uma estrela |
| `--trava` | em vez do botão "Pronto", toca direto na trava |
| `--fiscal=1` | confere os cruzamentos em todos os quadros da física, e não um a cada 24: demora mais e pega o toque de um instante só |
| `--alto` | empilha alto demais (no primeiro dia, uma estrela em cima do potinho): a tampa bate, volta e deixa arrumar de novo |
| `--abertura` `--visita` `--menu` | vê o cartão do começo; abre a geladeira no meio da fase; vai direto à noite, folheia os dias e segue para a manhã seguinte |
| `--noites` | vira a noite 39 vezes e confere que dia e que lancheira vêm em cada manhã: as dezoito primeiras diferentes, e nenhuma estrela esquecida depois |
| `--peitoril --etapa=11` | nos dias 2 e 3: leva o barco, ou o vidro do feijão, por vários caminhos com o outro já no peitoril, e confere que um não entra no outro nem na laje |
| `--tigela` | confere, ponto por ponto da malha, que nada do que caiu na composteira fura a parede dela |
| `--teto --etapa=2` | com a tampa já fechada, mede quanto sobra entre cada comida e o forro dela. `--teto=varre` não depende da arrumação: põe cada comida em cada lugar do chão da lancheira, nos quatro giros, e mede todos |
| `--dedo` | no dia de frio: risca um coração no vidro embaçado, na abertura (com `--abertura`) ou enquanto ela está na escola |
| `--clique` | clique de verdade nas travas, na abertura (sem `--etapa`): um que começa e acaba entre dois quadros, e um demorado e parado |
| `--beira` | antes de cada gesto, pega o objeto pela beirada e o larga cinco vezes na borda da tela, depressa: nada pode parar onde a mão não alcança |
| `--lugares --etapa=1` | confere que cada coisa da bancada cabe de volta onde estava |
| `--atalho` | ensaboa tudo de uma vez, para chegar logo ao enxágue e à secagem |
| `--tela=1920x1080` | proporção da tela nos testes sem janela (o padrão é 1280x800) |
| `--diz` | conta no terminal cada dica e cada alvo que o robô vê |

O robô falha se um objeto entrar em outro (`SOBREPOE`), se uma peça alternar entre duas posições a cada quadro (`PISCA`: nenhuma foto mostra, porque cada uma pega só uma das duas), se um gesto não funcionar (`insistindo`) ou se a etapa travar. As travas são conferidas à parte, vértice por vértice, contra a malha desenhada do balcão, da cuba e do escorredor.

### Refazer a arte (Blender 5.x)
1. `blender -b -t 8 -P blender/fase01.py -- [peças]` e `blender/fase02.py` modelam, assam e exportam; `blender/fase03.py`, o dia de calor; `blender/fase04.py` e `blender/forno.py`, o dia de frio; `blender/fase05.py`, o dia de passeio; `blender/fase06.py`, o dia de festa; `blender/fase07.py`, `blender/lata.py` e `blender/comida7.py`, o dia de vento. Sem nomes, refazem tudo. `blender/previa.py` monta uma foto rápida com as peças prontas. `blender/monte_pipoca.py` empilha as pipocas do saquinho e grava onde cada uma ficou em `data/monte_pipoca.json`.
2. `blender -b -P blender/superficies.py -- [madeira azulejo parede tecido]` para o que se repete.
3. `blender -b -t 8 -P blender/paisagem.py` para a vista da janela.
4. `python3 blender/cartoes.py [nomes]` e `python3 blender/desenhos.py [nomes]` para os cartões dela e os adesivos (precisam só de numpy e pycairo).
5. Importar no Godot, rodar `python3 blender/ajusta_import.py` e importar de novo. Sem isso, o Godot troca as texturas para um formato que cria blocos.

6. Se mudar a colher, as meias, os elásticos, as luvas, a lupa, o rolo de barbante ou a campainha: `godot --headless --path . -s testes/assa_vultos.gd`. Ele refaz o relevo que o guardanapo veste (`arte/vulto_*.res`).

`blender/madeira.py`, `blender/pos_bake.py` e `audio/gera_audio.py` são antigos. Os dois primeiros se recusam a rodar, porque estragariam as texturas novas.

### Refazer o som
`python3 audio/gera_audio2.py [nomes]` e, para conferir volume e picos, `python3 audio/mede_audio.py`.

## Decisões que mudam o brief
1. Fase 1 antes da fase 2, a pedido.
2. **A banana perde a casca inteira**, em três tiras, e a casca vai para a composteira. Substitui a decisão antiga, de deixar casca na ponta. O que volta na lancheira é o último pedacinho de banana, já escurecido.
3. **A bancada começa posta:** todos os alimentos e utensílios já estão no balcão, e nada surge no meio da fase.
4. Pontinho da faca é descoberta: a banana inteira pode ser levada até a lancheira, e só então a dica sugere cortar.
5. Regra de convivência (molhado longe do crocante) é da fase 2: na primeira, a mecânica nova é só descascar e cortar.
6. Água de coco e talheres vão na mochila, fora da grade.
7. Escala: 1 unidade = 3 cm, e não metro. Evita erro de sombra em objetos pequenos.
8. Três lancheiras por fase (`data/lancheiras.json`), e **ninguém precisa escolher**: cada dia começa com a que melhor apresenta o gesto dele, e as outras vêm quando o dia volta. Dezoito dias seguidos trazem dezoito lancheiras diferentes; depois, vêm primeiro as que ainda têm estrela a ganhar. A noite mostra as estrelas do dia, "Até amanhã" e, se faltou estrela, "Este dia de novo". Os dias não têm tranca: "Escolher o dia", no menu, abre qualquer um. A ordem está em `data/fases/` e em `scripts/salvo.gd`; o solucionador testa todas.
9. Quem prepara a lancheira é a mãe. A menina não aparece: ela é conhecida pelos cartões de giz de cera que prende na geladeira, pelas frases que surgem ao tocar nas coisas da casa (`L_*` em `i18n/textos.csv`) e pelo bilhete da mãe, que volta grudado na mochila.
10. **Três estrelas por lancheira, sem dizer a regra.** Uma vem por mandar a lancheira completa. As outras duas são gostos escondidos: o desenho do dia, na geladeira, mostra o que ela imagina (uma lua entre estrelas, um trem, um prédio) e o jogador descobre como montar aquilo com a comida. Quando acerta, as peças certas brilham uma vez. Na volta, ela cola as estrelas no cartão e conta do que gostou. Com as nove, aparece o último cartão. As regras estão em `gostos.gd`, e nenhum texto do jogo as entrega.
11. **Ordem livre** onde a ordem não importa: o que preparar primeiro, onde pôr cada comida, quando dar a lancheira por pronta (botão "Pronto", ou um toque na trava) e qual peça lavar primeiro. A geladeira pode ser vista a qualquer momento durante essas escolhas. O jogo guarda a arrumação do jogador, e não uma pronta.
12. **Travas por clique.** Fechar é clicar nas duas travas: a tampa desce sozinha e três riscos marcam cada clique. Baixar a tampa com a mão e puxar a trava para abrir continuam valendo.
13. **Água só depois do sabão.** A cuba fica seca enquanto a esponja passa. Depois do enxágue a peça sobe, despeja a água no ar e vai para o escorredor sem afundar de novo.
14. **A regra da fase 2 não é dita.** Maçã seca que encosta em mexerica ou palitinho murcha na hora e volta a estalar longe deles. Nada impede de mandar assim: ela volta sem ser comida, e a estrela não vem.
15. **O que a mão fez de manhã volta de tarde.** No dia de chuva, o bilhete desenhado pelo jogador volta dobrado em barco de papel e fica na janela da cozinha também nos outros dias. No de calor, vira a plaquinha do feijão que ela plantou na escola, com o nome dele escrito por cima.
16. **A regra da fase 3 também não é explicada.** O desenho dela só diz que "o ovo fica do lado do pinguim". O ovo cozido precisa encostar no pinguim de gelo, de lado: estala e se embaça de frio. Longe dele, sua, volta sem ser comido, e a estrela não vem. Na fase 2 a mão aprende a afastar; nesta, a aproximar.
17. **O que a casa ganha, fica.** O barco e o feijão moram no peitoril, no lugar em que a mão os deixou, um sem entrar no outro, e o feijão cresce nos dias seguintes. A moeda da fada fica colada com fita na porta da geladeira.
18. **A regra da fase 4 é pôr em cima.** O pote de abóbora viaja fumegando, e o pão de queijo que vai em cima da tampa dele continua macio. O que fica longe esfria, volta inteiro porque ela está com um dente mole, e a estrela não vem. Como nas outras, nenhum texto explica.
19. **O tempo trabalha enquanto a mão faz outra coisa.** Os pães assam sozinhos, a galinha do relógio dá a volta e avisa. Nada queima e nada se perde por demora.
20. **A regra da fase 5 é não deixar vão.** O ônibus balança, e a pera está madura: com uma casa vazia encostada nela, ela tomba e bate, toc, toc, toc. O jogo deixa mandar assim, mas ela volta inteira e machucada, e a estrela não vem. Na 2 a mão aprendeu a afastar; na 3, a encostar; na 4, a pôr em cima; na 5, a preencher.
21. **Uma comida do tamanho que a mão quiser.** A barrinha de mel é uma placa só, e a faca corta em qualquer lugar. Inteira ela não cabe em lancheira nenhuma.
22. **Pela primeira vez o presente é para quem prepara a lancheira.** O vidro de mel vai vazio, ocupa lugar como uma peça e volta cheio, com o bilhete da manhã transformado em rótulo. De noite a lupa lê as letrinhas de baixo, e o primeiro mel cai na caneca da mãe. O vidro fica na cozinha nos dias seguintes.
23. **A regra da fase 6 é guardar lugar.** Ela deixou na bancada uma mão de papel, fechada, e pede um lugar para ela sem dizer por quê. A lancheira pode ir sem a mão, e o jogo não insiste: nenhuma dica fala dela. Com a mão, sobra menos espaço e o bolo precisa de outro corte. Na 2 a mão aprendeu a afastar; na 3, a encostar; na 4, a pôr em cima; na 5, a preencher; na 6, a deixar um lugar para o que não é comida.
24. **O segredo é dela.** Dá para pegar, virar e chacoalhar a mão de papel, e alguma coisa faz barulho lá dentro. O jogo nunca conta o que era, nem depois. O que volta escrito na palma é outra coisa: o endereço da amiga que se muda.
25. **Nada se perde por não adivinhar.** Sem lugar na lancheira, a mão vai assim mesmo, na mão da menina, e o suor borra o número da casa. A história chega ao mesmo ponto com um pedaço a menos. A estrela não vem.
26. **Cortar para os dois lados.** O bolo é quadrado, a faca gira, e cada pedaço pode ser cortado de novo. "Desfazer corte" cola de volta o último.
27. **Metade de um varal.** As bandeirinhas ficam penduradas onde a mão as prendeu, também nos outros dias. As três últimas dizem ATÉ, e a metade que diz LOGO está com a Bia. O cartão das nove estrelas é a primeira carta dela.

28. **No dia sete as coisas dela mudam.** A lancheira de plástico dá lugar a uma lata esmaltada com três divisões novas, a mochila a uma bolsa de lona com aba e cadeado, a garrafinha a uma caramanhola. O que troca de peça está em `troca`, e o que troca de som em `sons`, no arquivo da fase.
29. **A regra da fase 7 é equilibrar.** O fundo da lata é amassado, e ela pende para o lado mais pesado. Vale o peso vezes a distância do meio. Dá para mandar torta: a bolsa sai pendendo e os bijus voltam quebrados. Na 2 a mão aprendeu a afastar; na 3, a encostar; na 4, a pôr em cima; na 5, a preencher; na 6, a guardar lugar; na 7, a equilibrar.
30. **A senha já estava na geladeira.** O cadeado abre com o número da casa da Bia, que veio na mão de papel do dia seis e está desenhado no cartão do dia sete.
31. **Vale onde a mão aponta.** Puxar, virar, torcer, abrir e carregar são julgados pelo ponto aonde a mão foi, e não por onde o objeto, que vem atrás com peso, chegou a tempo. Quem puxa e solta depressa não perde o gesto: ele termina sozinho (`acompanha()` em `etapas.gd`, `ainda()` em `mao.gd`).

O desenho da fase 2, com o que é do plano e o que é proposta, está em [docs/fase-2.md](docs/fase-2.md). Os das fases 3 a 7, que são todos proposta, em [docs/fase-3.md](docs/fase-3.md), [docs/fase-4.md](docs/fase-4.md), [docs/fase-5.md](docs/fase-5.md), [docs/fase-6.md](docs/fase-6.md) e [docs/fase-7.md](docs/fase-7.md).

## Como o jogo está montado
| Assunto | Onde |
|---|---|
| Etapas e gestos | `scripts/etapas.gd`; o que é só de um dia, em `scripts/etapas_chuva.gd`, `scripts/etapas_calor.gd`, `scripts/etapas_frio.gd`, `scripts/etapas_passeio.gd`, `scripts/etapas_festa.gd` e `scripts/etapas_vento.gd` |
| O que cada dia tem: comidas, horário, janela, conquista, ordem das lancheiras | `data/fases/fase_01.json` a `fase_07.json` |
| Que dia e que lancheira vêm amanhã; o que fica guardado | `salvo.gd` |
| Noite, menu e álbum de dias | `hud.gd` |
| Comida do dia de chuva: recheio, sanduíche, palitinho, mexerica | `recheio.gd`, `sanduiche.gd`, `palitinho.gd`, `mexerica.gd` |
| Comida do dia de calor: ovo, manga, panqueca, vidro de geleia, feijão | `ovo.gd`, `manga.gd`, `rolinho.gd`, `vidro.gd`, `feijao.gd` |
| Comida do dia de frio: pães de queijo, pote de creme, milho, kiwi | `paes.gd`, `termico.gd`, `milho.gd`, `kiwi.gd` (sombreadores em `pao.gdshader`, `creme.gdshader`, `massa.gdshaderinc`, `kiwi.gdshader`) |
| Forno e vapor | `forno.gd`, `vapor.gd` |
| Vidro embaçado e envelope da fada | `embacado.gd`, `embacado.gdshader`, `envelope.gd` |
| Comida do dia de passeio: barrinha, cenoura | `barrinha.gd`, `cenoura.gd` (sombreadores em `aveia.gdshader` e `cenoura.gdshader`) |
| Mel: o pegador, o fio que segue a mão com atraso, o vidro que se cava e se fecha | `pegador.gd`, `fio_mel.gd`, `vidro_mel.gd` |
| Comida do dia de festa: bolo que se corta para os dois lados, açúcar que cai pelo molde, pipoca, saquinho | `bolo.gd`, `molde.gd`, `pipocas.gd`, `saco_de_pipoca.gd` (sombreadores em `bolo.gdshader`, `molde.gdshader`, `bandeirinhas.gdshaderinc`) |
| Fogareiro, panela que chacoalha e tampa de vidro | `fogareiro.gd`, `panela_de_pipoca.gd`, `tampa_de_panela.gd` |
| Mão de papel, que dobra dedo por dedo, e o endereço na palma | `mao_de_papel.gd`, `letra.gd`, `mao_papel.gdshader` |
| Varal de bandeirinhas, que faz a barriga que a mão deixar | `varal.gd`, `varal.gdshader` |
| Comida do dia de vento: queijo trança, alga que dobra | `tranca.gd`, `alga.gd` (sombreadores em `tranca.gdshader` e `alga.gdshader`) |
| Lata que pende: o peso de cada comida e até onde ela fica quieta | `Grade.desnivel()` e `Grade.NIVEL` em `grade.gd`; o balanço, em `etapas_vento.gd` |
| Bolsa de lona com aba, cadeado de números | `bolsa.gd`, `cadeado.gd`, `bolsa.gdshader` |
| Mensageiro dos ventos: cinco pêndulos e o bilhete por vela | `mensageiro.gd`, `vela.gdshader` |
| Riscos por dentro da tampa da lata | `risco.gdshader` |
| Rótulo do vidro e lupa que lê a letra miúda | `rotulo.gd`, `letra.gd`, `lente.gd`, `lente.gdshader` |
| Vento: ventilador e cortina | `ventilador.gd`, `cortina.gdshader` |
| Quem molha, quem é crocante, quem precisa de gelo, quem precisa do vapor e quem não pode ter vão em volta; onde cada peça cabe e o que pode ficar em cima do quê | `grade.gd` |
| Barco de papel | `barco.gd`, `barco.gdshader` |
| Chuva, neblina e arco-íris na janela | `ceu.gdshader`, `hora()` em `jogo.gd` |
| Física: massa, atrito, empilhar, não atravessar (Jolt, 120 passos por segundo) | `scripts/fisica.gd` |
| Travas que caem, quicam e se apoiam no que houver embaixo | `scripts/trava.gd` |
| Água que enche, transborda, tomba e escoa | `pia.gd`, `piscina.gd`, `agua.gd`, `piscina.gdshader` |
| Gotas que escorrem, juntam e caem | `gotas.gd` |
| Sujeira, espuma e molhado de cada peça | `mascara.gd`, `relevo.gd`, `lancheira.gdshader` |
| Pano que veste a peça e fica molhado; guardanapo que veste o que embrulha | `pano_dobra.gd`, `pano.gdshader` (relevos em `arte/vulto_*.res`) |
| Mochila: zíper, lona que cede em volta da garrafa | `mochila.gd`, `mochila.gdshader` |
| Líquido que se derrama | `liquido.gd` |
| Sombra de contato de cada objeto | `contato.gd`, `pegada.gd` |
| Papel, giz e adesivo | `papelaria.gd` |
| Cartões dela, geladeira e estrelas coladas | `cartoes.gd` (desenhos em `blender/cartoes.py`) |
| O que ela gosta em cada lancheira | `gostos.gd` |
| Brilho do acerto e riscos do clique | `faiscas.gd`, `riscos.gd` |
| Cozinha, janela e hora do dia | `casa.gd`, `ceu.gdshader` |
| Tela de carga, que prepara os sombreadores antes do jogo | `carga.gd` |
| Casca de colisão e pegada, calculadas na importação | `arte/ao_importar.gd` |

**Qualidade:** três níveis (leve, média, alta). O jogo mede a placa na tela de carga e desce de nível se precisar. "Modo leve" no menu força o primeiro. Trocar de nível com o jogo aberto recompila tudo e trava, por isso só acontece na carga.

**Dois renderizadores:** computador em Forward+ e web em Compatibility. As cores saem diferentes, e vários sombreadores têm um ajuste para cada um (`OUTPUT_IS_SRGB`). Qualquer mudança de cor precisa ser vista nos dois.

## Medidas da versão 0.8.0, no dia de vento (vídeo integrado Intel UHD 620, 1280 × 800, nível leve)
Esta máquina é mais fraca que a das medidas de baixo, e os números não se comparam direto com os delas.
- Da etapa 1 à 10, média de 16,7 ms por quadro (60 quadros por segundo). Na pia a média é de 22 a 26 ms, e ao secar, de 25 ms: ali quem segura é a placa. No dia seis, na mesma máquina, a pia mede igual.
- Memória de placa: 1,1 GB, dos quais 0,93 GB são texturas. Carga: perto de 10 s, e bem mais na primeira vez, quando os sombreadores são compilados (até um minuto e meio nesta máquina).
- **Tranco na primeira vez, em todos os dias:** o que já estava na cena mas só entrava no quadro quando a câmera virava (a janela, a geladeira, a mão de papel) era compilado ali, e o jogo parava de 0,4 a 1,5 s. `aquece()`, em `carga.gd`, agora passa a câmera por todas as vistas atrás da tela de carga. Quem criar uma vista fora de `Jogo.EST` que mostre outra parte da cozinha precisa pô-la na lista de lá. Para medir, é preciso começar com o cache de sombreadores vazio: com ele cheio, nada aparece.
- **Peça nova precisa de `ao_importar.gd`:** os modelos novos tinham entrado sem ele, e a casca de colisão era calculada na hora, 0,18 s cada uma. No `.glb.import`, `import_script/path="res://arte/ao_importar.gd"`; nos `.webp.import`, `lossy_quality=0.97` e `detect_3d/compress_to=0`.
- As 63 partidas da bateria (sete dias, três lancheiras, jogando do jeito comum, perfeito e desajeitado) terminam sem objeto atravessando outro e sem peça piscando. Outras sete, largando cada objeto na beira da tela, também. Uma parou, no fim da trança: com pouca tira sobrando, a ponta não chegava à distância que o cruzamento pedia. Agora a distância encolhe com a tira.
- Bolinha de melão que caía em cima de outra a empurrava para dentro do balcão. Agora ela procura um lugar livre, como as outras comidas.
- Tampa da garrafa largada de longe: atravessava a jarra, e a dica era medida com ela ainda no ar, num lugar onde não ficava. Com pressa, o dia um parava ali. Corrigido para todos os dias.
- Não foi testado: o dia de vento na versão web, e os sons novos por um ouvido de gente.

## Medidas da versão 0.7.0, no dia de festa (vídeo integrado AMD, 1280 × 800, nível médio)
- Média de 16,3 ms por quadro (60 quadros por segundo) nas doze etapas. De 14 mil quadros, nenhum passou de 25 ms. O pior foi de 22,8 ms, ao pendurar o varal.
- Memória de placa: 1,15 GB, dos quais 0,95 GB são texturas. Carga: de 5,3 a 5,6 s.
- As 54 partidas da bateria (seis dias, três lancheiras, jogando do jeito comum, perfeito e desajeitado) terminam sem objeto atravessando outro e sem peça piscando. Outras 18, largando cada objeto na beira da tela, também. As doze etapas do dia de festa podem ser fechadas e retomadas, e os progressos da 0.6.0 continuam de onde estavam.
- Fruta que piscava: ao tombar por cima do espremedor (dia 3) ou da peneira (dia 5), a meia laranja e o meio maracujá alternavam a cada quadro entre virados e em pé. Passando de um quarto de volta, `rotation.x` sozinho não basta: mexer na posição faz o motor reler o mesmo giro de outro jeito. `tomba()`, de `etapas.gd`, monta o giro inteiro. Largado depressa, o maracujá também pousava de cabeça para baixo dentro do balcão. A laranja piscava desde a 0.4.0 e o maracujá desde a 0.6.0; nenhuma foto mostrava.
- Esponja: largada depressa na beira da tela, ficava quase toda para fora. Agora volta para o lugar dela, e a dica vai junto.
- O robô desajeitado levava a mão para fora da tela, coisa que a de quem joga não faz, e uma partida travou por isso. A mão dele agora para na beira.
- Mesa cheia: ao desfazer um corte sem lugar na bancada, o bolo inteiro caía em cima do saquinho de pipoca. Agora quem está no lugar dele sai antes, e a comida solta onde não cabe volta para onde estava. Achado por dois robôs desajeitados em sete.
- Um corpo escondido que voltava a se mexer ficava sem colisão e caía pelo balcão. Corrigido em `modo()`, de `fisica.gd`, para todos os dias.
- Saquinho de pipoca: a quina do papel entrava 0,04 unidade na curva da tampa em alguns cantos, e só `--teto=varre` viu.

## Medidas da versão 0.6.0, no dia de passeio (vídeo integrado AMD, 1280 × 800, nível médio)
- Média de 16,6 ms por quadro (60 quadros por segundo) nas doze etapas. De 18,2 mil quadros, só um passou de 25 ms: 48 ms na volta da escola, quando o rótulo do vidro era desenhado inteiro num quadro só. Agora ele é desenhado em partes. Medida de novo três vezes, a etapa não tem nenhum quadro acima de 25 ms, e o pior foi de 19 ms.
- Memória de placa: 1,1 GB, dos quais 0,92 GB são texturas. Carga: de 4,6 a 4,9 s.
- Peças que voltam para a bancada: duas escolhiam o mesmo lugar ao mesmo tempo, e o último trecho do caminho era conferido a passos largos demais. Agora quem está voltando tem o lugar marcado, e a chegada é conferida de perto. `--devolve` não acha cruzamento em nenhum dos cinco dias.
- Etapa que podia parar: com a faca já guardada, a dica ainda sugeria cortar, e o jogo ficava esperando. Acontecia também no dia de calor, desde a 0.4.0. Achado por um robô desajeitado.
- Rótulo do vidro: a frase que só a lupa devia mostrar dava para ler a olho nu na volta da escola. No papel ficou só o risco da mão, pequeno, e a letra legível aparece na lente (`de_perto` em `rotulo.gd`).

## Medidas da versão 0.5.0, no dia de frio (vídeo integrado AMD, 1280 × 800, nível médio)
- Média de 16,7 ms por quadro (60 quadros por segundo) nas doze etapas. De 17,9 mil quadros, um passou de 25 ms (32,6 ms, enquanto o dia passa na janela).
- Dois engasgos achados e tirados. O kiwi, ao abrir, parava o jogo por 140 ms: a casca de colisão dele era calculada na hora; agora a de todas as peças sai pronta da importação. E a primeira dica de encaixe custava até 68 ms, procurando lugar para os cinco pães grudados, que não cabem em lancheira nenhuma.
- Memória de placa: 1,2 GB, dos quais 1,0 GB são texturas.
- Tampa: ao fechar, ela entrava de 0,06 a 0,11 unidade nos pães postos em cima do pote. Agora eles cedem sob ela, e `--teto` não acha cruzamento nas doze lancheiras.
- Envelope: a moeda e o dente atravessavam a folha da frente. Agora escorregam pela aba e somem atrás do papel.

## Medidas da versão 0.4.0, no dia de calor (vídeo integrado AMD, 1280 × 800, nível médio)
- Média de 16,6 ms por quadro (60 quadros por segundo) nas doze etapas. Nas medidas finais, nenhum quadro passou de 25 ms; o pior foi de 24,5 ms, ao guardar.
- Três engasgos achados e tirados: a casca do ovo sair em placas (50 ms), o corte do ovo (74 ms) e a volta da escola (75 ms). O que pesava foi para a tela de carga ou dividido em vários quadros.
- Memória de placa: 1,1 GB, dos quais 0,9 GB são texturas.
- Peitoril: 65 caminhos com o barco e o vidro do feijão, a 20, 60 e 144 quadros por segundo, nenhum cruzamento. Antes da correção, o barco entrava no vidro em 25 dos 30 caminhos dele.
- Composteira: as placas da casca do ovo furavam a parede em quatro de cada sete partidas; depois da correção, em nenhuma de 18. Os restos também não caem mais um dentro do outro: cada um pousa por cima do que já está lá.

## Medidas da versão 0.3.0 (vídeo integrado AMD, 1280 × 800, nível médio)
- Dia de chuva, nas quatro etapas mais pesadas (preparar, encaixar, volta e guardar): média de 16,5 ms por quadro. De 8,4 mil quadros, um passou de 25 ms (30,3 ms, na volta).
- A peça na mão freia antes do contato e só gira onde há espaço (`_freia` em `fisica.gd`, `vira_na_mao` em `etapas.gd`). Medido só na etapa de encaixar, com um robô desajeitado, o fiscal olhando 60 vezes por segundo e partidas cortadas aos 48 segundos: os cruzamentos de um instante caíram de uns dois por partida para um em 14 partidas (sete em cada dia). O tempo de encaixar tudo não mudou.

## Medidas da versão 0.2.0 (vídeo integrado AMD, 1280 × 800, nível médio)
- Média de 16,4 ms por quadro (60 quadros por segundo) nas 12 etapas, igual à da 0.1.0 medida no mesmo dia. De 13,3 mil quadros, um passou de 25 ms (25,8 ms, na etapa 9).
- O `--perf` desliga o fiscal de colisões do robô. Ligado, ele atrasava cerca de 7% dos quadros e parecia travamento do jogo.

## Medidas da versão 0.1.0 (vídeo integrado AMD, 1920 × 1080, sem cache de sombreador)
- Média de 16,7 ms por quadro nas 12 etapas (60 quadros por segundo), no nível médio. Para chegar lá, o jogo desenha o 3D entre 84% e 100% da resolução e ajusta sozinho; o texto fica sempre em resolução cheia.
- Pior quadro medido na fase: 34 ms, uma vez, na etapa 12.
- Carga: 5,5 s na primeira vez.
- Memória de placa: cerca de 1 GB no nível médio e 0,5 GB no modo web, quase tudo textura sem compressão.

## Esperando você
- Sons: `docs/escolha-os-sons.html` compara o iogurte, o coco e a casca que estão no jogo (gravados do próprio jogo) com as três opções antigas de cada, e traz trechos da lavagem para conferir. Falta uma pessoa ouvir e escolher.
- Enxugar e adesivos: os sons novos foram medidos (volume, picos, espectro), mas nenhuma pessoa os ouviu ainda.
- Dia de calor inteiro: não havia plano escrito para ele. Comidas, gestos, a regra do gelo, o feijão chamado João e os cartões são propostas; [docs/fase-3.md](docs/fase-3.md) conta o porquê de cada uma.
- Dia de frio inteiro: também é todo proposta. Comidas, forno, a regra do vapor, o dente no envelope, a moeda da fada e os cartões; [docs/fase-4.md](docs/fase-4.md) conta o porquê de cada um.
- Dia de passeio inteiro: só o gesto do mel estava anotado. O sítio das abelhas, a barrinha, a pera que não pode balançar, o vidro que volta cheio, a letra miúda e os cartões são propostas; [docs/fase-5.md](docs/fase-5.md) conta o porquê de cada um.
- Dia de festa inteiro: não havia pista nenhuma. A festa junina, a mão de papel e a regra de guardar lugar, a Bia que se muda, o varal cortado ao meio e os cartões são propostas; [docs/fase-6.md](docs/fase-6.md) conta o porquê de cada um.
- Dia de vento inteiro: não havia pista nenhuma. A bicicleta, a lata herdada que pende, o cadeado com o número da Bia, o mensageiro dos ventos, os riscos na tampa e os cartões são propostas; [docs/fase-7.md](docs/fase-7.md) conta o porquê de cada um.
- História: os cartões da geladeira, o que ela conta ao ganhar cada estrela (chaves `G_` em `i18n/textos.csv`) e as frases ditas ao tocar nas coisas da casa (chaves `L_`) são propostas. Revise, troque ou corte.

## Falta nas sete fases
- Ouvir e ajustar todos os sons com gente de verdade; trocar os provisórios por gravações (`docs/lista-de-gravacao.md`). Os dos dias de chuva, de calor, de frio, de passeio, de festa e de vento, com a música da sanfona, foram feitos por código e só medidos.
- Testar o jogo num Windows de verdade: até aqui, só pelo Wine. A versão web precisa ser exportada de novo.
- Memória de textura na web: medir em celular e, se pesar, reduzir as peças grandes.
- Testar com controle, em Steam Deck, Firefox, Safari e celular.
- Loja e moedas (marco 2). A palheta de cores pinta base e tampa juntas.
- Migalha varrida com a mão; canção completa.
- Adesivo já colado, ao voltar, não guarda o giro exato.
- Personagem e final: só na fase 12.

## Próximo
Fase 8. O caminho está aberto: um arquivo em `data/fases/`, uma classe que estende `Etapas` com o que é daquele dia, os cartões em `blender/cartoes.py` e as peças num novo arquivo ao lado de `blender/fase07.py`.
