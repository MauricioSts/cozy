# Créditos de áudio

Todo o som do jogo sai de `python3 audio/gera_audio2.py` (numpy + ffmpeg, sem rede, semente fixa). Quase tudo é síntese própria; alguns sons levam por baixo uma gravação CC0, guardada em `audio/fontes_cc0/` já recortada. Para medir o resultado: `python3 audio/mede_audio.py`.

As gravações são CC0 do Freesound, obtidas pelos recortes do ESC-50 (github.com/karolpiczak/ESC-50). Cada gravação listada é CC0; a coletânea ESC-50 como um todo é CC BY-NC. **Antes do lançamento comercial, baixe os originais CC0 direto do Freesound pelos links abaixo.**

## Gravações em uso

| Recorte | Arquivo em `fontes_cc0/` | Uso no jogo | Original |
|---|---|---|---|
| 5-232802-A | interruptor_*.flac | interruptor (baixo, sob a síntese) | Mouse.wav (http://www.freesound.org/people/mariiao2/sounds/232802/) by mariiao2 [CC0] |
| 2-119139-A | interruptor_*.flac | interruptor | Mouse Clicking.wav (http://www.freesound.org/people/esperri/sounds/119139/) by esperri [CC0] |
| 4-204612-A | interruptor_*.flac | interruptor | Mouse Click.wav (http://www.freesound.org/people/pikachu09/sounds/204612/) by pikachu09 [CC0] |
| 1-103999-A | madeira_*.flac | madeira, tábua | Wood_Knocks_2.aif (http://www.freesound.org/people/RutgerMuller/sounds/103999/) by RutgerMuller [CC0] |
| 2-133889-A | madeira_*.flac | madeira, tábua | Large wood door Knocking (http://www.freesound.org/people/aroth4/sounds/133889/) by aroth4 [CC0] |
| 4-197871-A | gota_*.flac | gota (baixo, sob a bolha sintética) | drops in a glass.WAV (http://www.freesound.org/people/Millavsb/sounds/197871/) by Millavsb [CC0] |
| 3-156907-A | gota_*.flac | gota | Water drop (http://www.freesound.org/people/Elfman-Rox/sounds/156907/) by Elfman-Rox [CC0] |
| 4-188293-A | gota_*.flac | gota | Water Drop (http://www.freesound.org/people/willstepp/sounds/188293/) by willstepp [CC0] |
| 4-181563-A | polvilho_*.flac | polvilho | Fire Crackling 01.wav (http://www.freesound.org/people/kingsrow/sounds/181563/) by kingsrow [CC0] |
| 3-145774-A | polvilho_*.flac | polvilho | crackling_fire_021012.wav (http://www.freesound.org/people/sagetyrtle/sounds/145774/) by sagetyrtle [CC0] |
| 4-154405-A | esfrega.ogg | esponja esfregando | Brushing Teeth_1-2.aif (http://www.freesound.org/people/lucaslara/sounds/154405/) by lucaslara [CC0] |
| 5-205589-A | torneira.ogg | torneira | WATER_INTO_GLASS_CLOSE_01.wav (http://www.freesound.org/people/justingregoire/sounds/205589/) by justingregoire [CC0] |
| 1-51436-A | coco.ogg | água de coco, lancheira enchendo (`encher`) e, bem lento e grave, iogurte | pouring_water_6.wav (http://www.freesound.org/people/vibe_crc/sounds/51436/) by vibe_crc [CC0] |
| 1-51433-A | enxague.ogg | enxágue, água na cuba (`agua_cuba`), água virada (`despeja`) | pouring_water_4.wav (http://www.freesound.org/people/vibe_crc/sounds/51433/) by vibe_crc [CC0] |
| 4-187769-A | amb_passaros.ogg | passarinhos (fundo; os cantos em destaque são síntese) | binaural-birds-06-05-2013.flac (http://www.freesound.org/people/dwareing/sounds/187769/) by dwareing [CC0] |
| 2-125966-A | amb_mar.ogg | mar ao longe e noite | Waves in sea.wav (http://www.freesound.org/people/Ryding/sounds/125966/) by Ryding [CC0] |
| — | cardboard_cut.wav | casca da banana | cardboard_cut.wav (Adafruit Sound Samples) [CC0] |

## Não usadas mais

- 1-118559-A: Drink Pouring.wav (http://www.freesound.org/people/antwash/sounds/118559/) by antwash [CC0]
- 4-182839-A: Filling Teapot, by LanDub [CC0] (era o iogurte)

## Síntese própria

Todo o resto é síntese feita em `audio/gera_audio2.py`, sem gravação de terceiros:

- travas e lancheira: `unha`, `rangido`, `clec`, `clac`, `tampa_bate`, `dobradica`, `assenta`, `solta_pia`, `nao_cabe` e o laço `arrasto` (lancheira arrastada no balcão);
- mãos, comida, papel, tecido e zíper;
- adesivos: `descola`, `gira_papel`, `cola`, `broche` e `alisa`;
- toques de objeto: `toque_mole`, `toque_plastico`, `toque_madeira`, `toque_metal`;
- limpeza: `espuma`, `esguicho`, `bolha`, `respingo`, `rangido_limpo`, `crosta`, `ralo`, `registro` e os laços `pano_seco` e `pano_umido` (o jogo mistura os dois conforme o pano encharca);
- a casa e a escola: `passos`, `porta`, `mochila_chao`, `sino`, `lapis`, `amb_geladeira` e os grilos de `noite`;
- dia de vento: a comida na lata, o preparo, a lata, a bolsa, a rua, o mensageiro dos ventos (`tubo_0` a `tubo_4`), os laços `manivela`, `bate_vitamina` e `ventania` e o tema `tema_vento`;
- notas, frases (`musica_0` a `musica_7`) e temas (`tema_dia`, `tema_desenho`, `tema_fim`): instrumentos sintetizados, e a melodia é composição própria do projeto.

`audio/gera_audio.py` é o gerador antigo. Fica só como registro de como as gravações foram recortadas.
