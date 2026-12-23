# Progresso

**Estado (23/12/2026):** fase 1 jogável do começo ao fim, nas 12 etapas, com três lancheiras. Godot 4.8 estável.

## Como rodar
- Editor: abrir a pasta no Godot 4.8 e apertar F5. F1 a F12 pulam para cada etapa (só em debug).
- Testes: `godot --headless --path . -s testes/solucionador.gd` e `godot --headless --path . --fixed-fps 30 -- --robo`
- Navegador: `python3 testes/navegador.py`
- Refazer a arte: `python3 blender/fase01.py [peca]`, depois `python3 blender/pos_bake.py`, `blender/desenhos.py`, `blender/madeira.py` (módulo bpy 5.3). Som: `python3 audio/gera_audio.py`

## Decisões que mudam o brief
1. Fase 1 antes da fase 2, a pedido.
2. A ponta da banana fica com casca, como apoio para a mão pequena. É ela que volta. Se a banana fosse toda descascada em casa, não haveria casca para voltar.
3. Pontinho da faca é descoberta: a banana inteira pode ser levada até a lancheira, e só então a dica sugere cortar.
4. Regra de convivência (molhado e crocante) fica para a fase 2: aqui a mecânica nova é só descascar e cortar.
5. Água de coco e talheres vão na mochila, fora da grade.
6. Escala: 1 unidade = 3 cm, e não metro. Evita erro de sombra em objetos pequenos.
7. Novo: três lancheiras por fase (data/lancheiras.json), escolhidas ao fim da fase. O solucionador testa todas.

## Retorno do teste de 23/12
- Travava ao fim da primeira tira da banana em monitor de taxa alta (240 Hz): limite de movimento por quadro. Corrigido também no zíper e no guardanapo. Testar sempre com `--fixed-fps 240`.
- Pote de iogurte e coco atravessavam o recipiente: agora sobem, inclinam no ar e descem até a boca, com câmera lateral. Conferido em captura.
- Sons de iogurte, coco e casca refeitos. Há três opções de cada em `docs/escolha-os-sons.html`, esperando escolha.

## Falta na fase 1
- Ouvir e ajustar todos os sons; trocar os provisórios por gravações.
- Testar com controle, em Steam Deck, em vídeo integrado, Firefox, Safari e celular.
- Loja e moedas (marco 2). Palheta de cores pinta base e tampa juntas.
- Água escorrendo pela lancheira; migalha varrida com a mão; canção completa.
- Retorno de adesivo já colado não guarda o giro exato.
- Personagem e final: só na fase 12.

## Próximo
Fase 2, reaproveitando etapas.gd: os gestos novos são camadas, palitinho e gomos.
