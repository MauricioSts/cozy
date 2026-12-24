# Fase 2: Dia de chuva (5 anos)

O plano escrito da fase 2 tem poucas linhas: gestos novos são camadas, palitinho e gomos; a regra nova é o molhado longe do crocante; três lancheiras; três estrelas por lancheira, sem dizer a regra. O resto deste documento é proposta, para ser revista jogando.

## O ritual não muda

As doze etapas são as mesmas da fase 1. Muda o que se prepara, o que se arruma, o tempo lá fora e o que volta na lancheira.

## Comidas (nenhuma repete a fase 1)

| Comida | Peças | Espaço na lancheira | Classe | Gesto |
|---|---|---|---|---|
| Sanduíche | 2 metades | 3 × 4, altura 2 | seco | **Camadas**: pão, recheio na ordem que quiser, pão; a faca serra no meio |
| Palitinho | 2 | 6 × 2, altura 2 | molhado | **Palitinho**: a ponta encosta, a casca cede, *ploc*; quatro pedaços em cada um, na ordem que quiser |
| Mexerica | 8 gomos | tira de n × 2, altura 2 | molhado | **Gomos**: a casca sai inteira, a bola abre em tira, e um toque entre dois gomos separa |
| Maçã seca | 6 montinhos | 2 × 2, altura 1, frágil | crocante | já vem pronta sobre a bancada |
| Água da moringa | garrafinha | vai na mochila | | o mesmo derramar e a mesma rosca da fase 1 |

Uva sempre cortada ao comprido e palito de ponta redonda: é o cuidado de sempre com criança pequena.

## Regra: molhado longe do crocante

Maçã seca que encosta em mexerica ou em palitinho (de lado, com alturas que se cruzam, ou uma sobre a outra) murcha na hora. Separou, volta a estalar. A parede da lancheira e o pão protegem. Dá para mandar assim mesmo: a maçã molhada volta sem ser comida, e a estrela não vem.

Prova feita com um solucionador antes de construir (1.500 arrumações sorteadas por lancheira, seis maçãs):

- sem pensar na regra, praticamente toda arrumação sorteada molha pelo menos uma maçã, quase quatro em média;
- respeitando a regra, as três lancheiras têm solução com quase qualquer divisão da mexerica;
- na de quatro espaços a tira inteira de oito gomos não cabe: é ali que a mão aprende a separar.

## Estrelas

| Lancheira | 1 | 2 | 3 (só o desenho conta) |
|---|---|---|---|
| Três espaços | mandou | nenhuma maçã molhada | **as lagartas**: a mexerica em duas tiras de tamanhos diferentes, uma atrás da outra |
| Quatro espaços | mandou | nenhuma maçã molhada | **metade para a Bia**: a fila de trás igual à da frente |
| Colunas | mandou | nenhuma maçã molhada | **o guarda-chuva**: uma tira de gomos deitada e um palitinho em pé logo abaixo dela |

## História

Chove desde cedo; a luminária está acesa e a janela, molhada. Ela sai de capa e galocha amarelas: os ganchos ficam vazios. No recreio a chuva passa, e à tarde aparece um arco-íris. A capa e a galocha voltam pingando.

O bilhete da manhã volta dobrado em **barco de papel**, com o desenho do jogador no casco: ele navegou nas poças do pátio. À noite a mão põe o barco no peitoril, onde quiser, e nos outros dias ele continua lá.

Na trouxa vai um par de **meias secas**. Voltam a casquinha do pão, os palitos, as sementes da mexerica e, se alguma maçã se molhou, ela também. A mancha para lavar é de suco de mexerica, e no fundo da tampa há um guarda-chuva desenhado com o dedo.

A cartela de adesivos é a do dia: guarda-chuva, nuvem, gota, sapo e barco entre os de sempre. Quatro deles também carimbam o bilhete.

Os cartões da fase 1 ficam empilhados num ímã só, e a porta da geladeira recebe os deste dia: três pedidos, três respostas e o cartão de todas as estrelas.

## Onde fica cada coisa

`data/fases/fase_02.json` descreve a fase; `scripts/etapas_chuva.gd` estende `Etapas` e troca só o que é deste dia; `Grade` sabe quem molha e quem é crocante; `Gostos` conta as estrelas; `Carga` traz só a arte da fase aberta. `--fase=2` abre direto neste dia. O dia também se escolhe no jogo, sem tranca.
