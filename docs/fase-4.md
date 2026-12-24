# Fase 4: Dia de frio (7 anos)

Para a fase 4 não havia plano escrito. Tudo aqui é proposta, feita no mesmo molde das fases 2 e 3 e para ser revista jogando: gestos novos, uma regra nova que ninguém explica, três estrelas por lancheira e um objeto que volta e fica na casa.

## O ritual não muda

As doze etapas são as mesmas. Muda o que se prepara, o que se arruma, o tempo lá fora e o que volta na lancheira.

## Comidas (nenhuma repete as fases 1, 2 e 3)

Ela está com um dente mole: hoje tudo é macio e quentinho.

| Comida | Peças | Espaço na lancheira | Gesto |
|---|---|---|---|
| Pão de queijo | 5 pães que assam grudados | tira de 2n × 2, altura 1 | **Forno**: a mão puxa a massa, rola cada bolinha na assadeira e leva ao forno embaixo do balcão. Eles crescem, douram e se encostam. Na hora de arrumar, um toque entre dois pães os separa, com fio de queijo. É a comida que se divide |
| Creme de abóbora | pote térmico de tampa vermelha | 6 × 4, altura 2 | **Amassar**: o amassador sobe e desce até não sobrar pedaço; depois a tampa fecha com um estalo |
| Milho | copinho | 3 × 2, altura 2 | **Debulhar**: a faca corre pela espiga, as fileiras caem na tábua, e o monte vai para o copinho |
| Kiwi | 2 metades | 3 × 3, altura 2 | **Torcer**: a ponta da faca dá a volta em zigue-zague, a mão torce, e ele se abre em duas flores |
| Queijo branco | 4 cubos | 2 × 2, altura 2 | já vem cortado sobre a bancada |
| Colherzinha | 1 | 5 × 1, altura 1 | não é comida: é para o creme e para o kiwi |
| Chá de maçã com canela | garrafinha | vai na mochila | **Mergulhar**: a chaleira enche a garrafinha de água quente, e o saquinho entra e sai até a cor descer |

Os pães assam enquanto a mão faz o resto. O relógio de cozinha fica na bancada: tocar nele leva ao forno, a qualquer hora, e ele toca quando os pães ficam prontos. Nada queima: quem demora encontra os pães dourados do mesmo jeito.

## Regra: o calor sobe

Na fase 2 a mão aprendeu a afastar. Na 3, a encostar de lado. Aqui ela aprende a pôr em cima. O pote sai do fogão e a tampa solta um vaporzinho. Pão de queijo em cima dela continua macio: vem uma nuvenzinha e ele se afofa. Com tudo já dentro, o pão que ficou longe do vapor esfria e endurece. Dá para mandar assim mesmo: com o dente mole ela não consegue morder, ele volta inteiro, e a estrela não vem.

Em cima do milho, do kiwi e da colher nada pousa. Em cima do pote e do queijo, sim. No pote cabem seis pães, e eles são cinco: sobra um buraco. Eles passam um pouco da altura da lancheira, e a tampa, ao descer, aperta os de cima: são macios e cedem.

Prova feita com um solucionador antes de construir:

- as três lancheiras têm solução; a tira de cinco pães inteira não cabe em nenhuma, e um corte só já basta;
- o chão das lancheiras tem 88 casas e as peças pedem 89: alguma coisa precisa subir, e a tampa larga do pote é o convite;
- jogando ao acaso, menos de uma em cada dez arrumações completas põe todos os pães no quente.

## Estrelas

| Lancheira | 1 | 2 | 3 (só o desenho conta) |
|---|---|---|---|
| Três espaços | mandou | todos os pães em cima do pote | **a janelinha**: três pães numa fila e, na outra, um de cada lado e nada no meio. É o sorriso dela |
| Quatro espaços | mandou | todos os pães em cima do pote | **a amarelinha**: os quatro queijos em um, dois, um |
| Colunas | mandou | todos os pães em cima do pote | **a bicicleta**: kiwi, milho e kiwi em linha. Duas rodas e nenhuma rodinha |

## Qual lancheira vem

A primeira é a de três espaços, com o sorriso: é o assunto do dia. Depois a de colunas e a de quatro. A regra de `amanha()` e `vem()`, no `scripts/salvo.gd`, continua a mesma.

## História

Junho. Amanheceu com neblina e o vidro da janela está embaçado: dá para desenhar nele com o dedo. No gancho há gorro e cachecol, e os dois saem com ela. Na trouxa vai um par de luvas.

O sol da manhã limpa o vidro. De noite ele embaça de novo e mostra o que ela desenhou ali quando voltou da escola: um sorriso com um dente a menos.

Dentro da lancheira vem o bilhete da manhã, dobrado: virou envelope, com o desenho do jogador do lado de fora. Dentro está o dente. Ela escreveu para quem é: FADA (em inglês, FAIRY). À noite o envelope vai para a porta da geladeira, preso por um ímã, e quem passa de noite é a mão que joga: tira o dente e põe uma moeda no lugar. Nos dias seguintes a moeda continua na geladeira, colada com fita. Ela não quis gastar. Reparou que a moeda da fada tem cheiro de pão de queijo.

A mancha para lavar é de creme de abóbora, e no fundo da tampa há um sorriso com janelinha desenhado com o dedo.

Aos sete anos ela já escreve frases inteiras, do jeito que se fala.

## Onde fica cada coisa

`data/fases/fase_04.json` descreve a fase; `scripts/etapas_frio.gd` estende `Etapas` e troca só o que é deste dia; `Grade` sabe quem está em cima do pote quente e em quem nada pode pousar; `Gostos` conta as estrelas. `--fase=4` abre direto neste dia.
