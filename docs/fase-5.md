# Fase 5: Dia de passeio (8 anos)

Para a fase 5 a única pista escrita era o gesto do mel, na tabela de `docs/toques.md`. O resto é proposta, feita no mesmo molde das fases 2, 3 e 4 e para ser revista jogando: gestos novos, uma regra nova que ninguém explica, três estrelas por lancheira e um objeto que volta e fica na casa.

## O ritual não muda

As doze etapas são as mesmas. Muda o que se prepara, o que se arruma, o tempo lá fora e o que volta na lancheira.

## Comidas (nenhuma repete as fases 1 a 4)

A escola vai de ônibus a um sítio de abelhas sem ferrão. O lanche é de viagem: come-se com a mão, e nada pode chegar amassado.

| Comida | Peças | Espaço na lancheira | Gesto |
|---|---|---|---|
| Barrinha de aveia com mel | uma placa comprida | n × 2, altura 1, com n de 1 a 10 | **Mel**: o pegador de madeira sai do vidro carregado, inclina em cima da aveia, e o fio segue a mão com atraso, enrola ao cair e se corta em gota. Depois a palma prensa a aveia na forma. É a comida que se divide: a faca corta em qualquer lugar, então dá para fazer o pedaço do tamanho do vão |
| Pera | 1 | 4 × 2, altura 3 | madura e já lavada: não pede preparo, só cuidado |
| Amoras | 6 | 2 × 2, altura 2 | prontas, na bancada |
| Cenoura | 4 palitos | 4 × 1, altura 1 | **Descascar**: o descascador tira fitas que enrolam no ar. Depois a faca abre a cenoura em palitos |
| Vidro de mel, vazio | 1 | 3 × 3, altura 3 | não é comida. O mel acabou, o vidro foi raspado, e ela quer levar: vai que acha alguma coisa |
| Suco de maracujá | garrafinha | vai na mochila | **Peneirar**: cada metade vira de boca para baixo em cima da peneira e a mão aperta. As costas da colher esfregam a polpa em círculos, o suco pinga na jarrinha, e dela vai para a garrafinha. As sementes ficam |

## Regra: a pera só viaja abraçada

Na fase 2 a mão aprendeu a afastar. Na 3, a encostar de lado. Na 4, a pôr em cima. Aqui ela aprende a não deixar vão. O ônibus balança o caminho todo, e a pera está madura: se houver uma casa vazia encostada nela, ela balança também. Parede segura, comida segura, vazio não.

Com a pera bem presa, ela se ajeita no lugar. Com tudo já dentro e algum vão em volta dela, ela tomba para o lado vazio e bate: toc, toc, toc. Fechada a tampa, ainda se escuta. Dá para mandar assim mesmo: ela volta inteira e machucada, com manchas marrons, e a estrela não vem.

Neste dia nada fica pendurado: quem sobe precisa de comida da mesma altura embaixo dela inteira. Em cima da pera nada pousa.

Prova feita com um solucionador antes de construir:

- as três lancheiras têm solução; a barrinha inteira não cabe em nenhuma, e um corte só já basta;
- a regra e o desenho cabem juntos nas três;
- jogando ao acaso, entre sete e vinte de cada cem arrumações completas abraçam a pera sem querer, e o desenho sai em menos de uma em cada cem.

## Estrelas

| Lancheira | 1 | 2 | 3 (só o desenho conta) |
|---|---|---|---|
| Colunas | mandou | a pera sem nenhum vão em volta | **a abelha**: quatro listras, cenoura e barrinha se alternando, do mesmo comprimento |
| Quatro espaços | mandou | a pera sem nenhum vão em volta | **a fila do passeio**: um palito em pé, que é a professora, e quatro amoras atrás dela, de duas em duas |
| Três espaços | mandou | a pera sem nenhum vão em volta | **o ônibus**: a barrinha deitada e duas amoras embaixo, afastadas. São as rodas deste lado |

## Qual lancheira vem

A primeira é a de colunas, com a abelha: é o assunto do dia. Depois a de quatro espaços e a de três. A regra de `amanha()` e `vem()`, no `scripts/salvo.gd`, continua a mesma.

## História

Setembro, manhã clara e com vento. O ônibus da escola sai cedo. No gancho há um boné e um crachá.

O vidro de mel está no fim, e o último mel vai para a barrinha dela. O vidro raspado vai junto, vazio, e ocupa um lugar na lancheira como qualquer peça. Na trouxa vai uma lupa.

De tarde o mesmo vidro volta, no mesmo lugar da lancheira, cheio. O bilhete da manhã virou o rótulo dele, com o desenho do jogador e, por cima, a letra dela: MEL DA MAMÃE. Embaixo há umas letrinhas miúdas demais para ler. De noite, com a cozinha quieta, a lupa mostra o que está escrito: **não é para guardar para mim**. A mão que joga obedece, e o primeiro mel do vidro novo cai na caneca da mãe. Em quatro dias de histórias o melhor de tudo foi sempre para a menina. Hoje é a primeira vez que alguém separa alguma coisa para quem prepara a lancheira.

Nos dias seguintes o vidro mora na cozinha, com o rótulo virado para a frente.

A mancha para lavar é de amora e de mel, e no fundo da tampa há uma abelha desenhada com o dedo.

Aos oito anos ela já repara nos outros.

## Onde fica cada coisa

`data/fases/fase_05.json` descreve a fase; `scripts/etapas_passeio.gd` estende `Etapas` e troca só o que é deste dia; `Grade.soltas()` diz que casas em volta da pera estão vazias, e é a mesma conta que serve à estrela, ao toc-toc, à dica e ao que volta na lancheira; `Gostos` conta as estrelas. `--fase=5` abre direto neste dia.

## O que este dia melhorou nos outros

- **Trouxa.** Desde a fase 1 as dobras do guardanapo atravessavam o que estava embrulhado. Agora o pano sobe por cima da colher, das meias, dos elásticos, das luvas ou da lupa, e a fita e o laço pousam no volume. O relevo de cada objeto é calculado uma vez só, por `testes/assa_vultos.gd`.
- **Mochila.** A garrafinha furava a lona da frente ao entrar. A lona agora cede em volta dela, com o zíper junto.
