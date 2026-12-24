# Fase 3: Dia de calor (6 anos)

Para a fase 3 não havia plano escrito. Tudo aqui é proposta, feita no mesmo molde da fase 2 e para ser revista jogando: gestos novos, uma regra nova que ninguém explica, três estrelas por lancheira e um objeto que volta e fica na casa.

## O ritual não muda

As doze etapas são as mesmas. Muda o que se prepara, o que se arruma, o tempo lá fora e o que volta na lancheira.

## Comidas (nenhuma repete as fases 1 e 2)

| Comida | Peças | Espaço na lancheira | Gesto |
|---|---|---|---|
| Ovo cozido | 2 metades | 2 × 3, altura 2 | **Casca que racha**: bate no balcão, rola sob a palma até a casca virar um mosaico, e ela sai toda em placas; um corte mostra a gema |
| Manga | 1 ouriço | 3 × 4, altura 3 | **Avesso**: a faca risca para um lado e para o outro, a mão empurra por baixo e os cubos se abrem |
| Rolinho de panqueca com geleia de goiaba | 8 pedaços | tira de n × 2, altura 3; a fatia sozinha tomba e ocupa 2 × 2, altura 2 | **Enrolar**: a colher espalha a geleia, a mão enrola, a faca fatia. É a comida que se divide |
| Morango | 6 | 2 × 2, altura 2 | já vem pronto sobre a bancada |
| Suco de laranja | garrafinha | vai na mochila | **Espremer**: aperta e gira, a laranja se esvazia; depois, o mesmo derramar e a mesma rosca |
| Pinguim de gelo | 1 | 3 × 4, altura 2 | não é comida: é um gelo reutilizável, sai duro do congelador |

Neste dia nada cabe em cima de nada: toda peça tem altura 2 ou 3 e a tampa fecha em 3. O quebra-cabeça é só no chão da lancheira.

## Regra: o ovo perto do frio

Na fase 2 a mão aprendeu a afastar. Aqui ela aprende a aproximar. O ovo cozido precisa de frio, e o frio só passa para quem encosta no pinguim, de lado. Encostou, vem um estalinho de gelo e o ovo se embaça. Com tudo já dentro, o ovo que ficou longe começa a suar. Dá para mandar assim mesmo: ele volta sem ser comido, e a estrela não vem.

Prova feita com um solucionador antes de construir (todas as divisões possíveis da comida entre os espaços):

- as três lancheiras têm solução com quase qualquer corte do rolinho, e na de quatro espaços ele inteiro não cabe;
- sem pensar na regra, só uma em cada seis divisões deixa os dois meios ovos no espaço do pinguim na de três espaços, e uma em cada vinte e cinco na de quatro;
- fatiar custa lugar: cada fatia tombada ocupa o dobro. Com seis fatias, a lancheira fica cheia até a última casa.

## Estrelas

| Lancheira | 1 | 2 | 3 (só o desenho conta) |
|---|---|---|---|
| Três espaços | mandou | os dois meios ovos encostados no pinguim | **os caracóis**: três fatias tombadas em fila |
| Quatro espaços | mandou | os dois meios ovos encostados no pinguim | **os ventiladores**: uma fatia em cada quarto, menos no do pinguim, que não precisa |
| Colunas | mandou | os dois meios ovos encostados no pinguim | **o picolé**: quatro morangos em bloco e um pedaço do rolinho em pé logo abaixo, de palito |

## Qual lancheira vem

Ninguém escolhe. Neste dia a primeira a vir é a de quatro espaços, em que o rolinho inteiro não cabe: é ela que ensina a fatiar. Quando o dia volta, vem a de colunas, e depois a de três espaços. A regra vale para os três dias e está em `amanha()` e `vem()`, no `scripts/salvo.gd`.

## História

É o dia mais quente do ano, em outubro. A janela está aberta, a cortina se mexe com o ventilador, a cigarra não para. No gancho não há capa nem galocha: há chapéu de palha e chinelo, e os dois saem com ela.

Na trouxa vai um par de **elásticos de cabelo**. O pinguim volta mole, e de cachecol: ela pôs nele um dos elásticos. O outro ficou com a Bia.

O vidro da geleia esvazia de manhã e fica o dia todo na bancada, lavado. À tarde vem dentro da lancheira um chumaço de algodão com um **feijão brotando**, que viajou do lado do pinguim para não passar calor. Espetado nele, o bilhete da manhã virou placa: por cima do desenho do jogador está a primeira palavra que ela escreve sozinha, o nome do feijão. Ele se chama João, com o J virado para o lado errado (em inglês, Jack). A mão põe o feijão no vidro e, à noite, o vidro no peitoril, ao lado do barco do dia de chuva, se ele já mora lá. Nos dias seguintes o feijão cresce.

A mancha para lavar é de calda de manga, e no fundo da tampa há um caracol desenhado com o dedo. À noite, vaga-lumes.

Ela tem seis anos e está aprendendo a escrever: os desenhos deste dia têm mais detalhe do que os dos anos anteriores.

## Onde fica cada coisa

`data/fases/fase_03.json` descreve a fase; `scripts/etapas_calor.gd` estende `Etapas` e troca só o que é deste dia; `Grade` sabe quem está perto do gelo e, nos dias em que nada se empilha, procura arrumação por um caminho próprio, muito mais rápido; `Gostos` conta as estrelas. `--fase=3` abre direto neste dia.
