# MEMÓRIA DA SESSÃO V51 (05/12/2026) — fatos que NÃO posso reinventar

## Onde está o git (e o que ele já)
* Clone vivo: `/home/ubuntu/trainingssf2x` — origin `https://github.com/RafaelMassao/trainingssf2x.git`
  HEAD lido hoje: `25f1647 V49a: prova pixel a pixel da banda do painel (V47 vs V49a)...`
  (há um clone velho em `work/ssf2x_analysis/repo_trainingssf2x` na V44 — não usar).
* `docs/V48_TABELA_VELOCIDADE.md` **já tem tabela stock × hack** e conclui:
  * stock puro é **impossível aqui**: o dump da placa (Avalaunch/Phoenix) difere do set oficial
    do MAME (espera CRC `316de996`) em muito mais que os nossos 12 bytes; sem o arquivo oficial
    não dá para rodar "stock puro".
  * **piso usado = fase `00`** (motor parado): 40–41 quadros.
  * EXPERIMENTO-CHAVE: knob `SKIP_DRAW` (`0xff7f3d`), fase `0101` = HITBOX calculando sem
    desenhar → **MED 41, volta ao piso**. Conclusão documentada: *o quadro extra vem de o chip
    de vídeo ter de ler a lista de objetos maior (e o 68k ser segurado por isso), não do nosso
    código*. O knob NÃO cobre o caminho do painel (fase `1001` = 45) → por isso o painel precisa
    sair dos objetos (SC2), que é exatamente o plano V51.
  * Custo no host caiu de +6,3% (V44) para +1,2% (V47); azulejo não explica (V44 com 104.704
    azulejos mede 51, V47 com 70.144 mede 51).
* `docs/VALIDACAO.md` — gate de aceite de uma ROM (não entregar sem marcar todos):
  1. FLICK 0/140 no painel e no menu; 2. MED não pior que 41/44/46/53 (meta ≤ 40/43/45/50);
  3. STRESS 4000 quadros com golpe real → VIVO, `maxstuck < 30`, `fora = 0`; 4. REPRO de
  transições → `resets = 0`; 5. CAIXAS desenhando (`PLOW > 0`) e palco sem afundar (≥ ~118);
  6. comparação visual do painel contra referência nos MESMOS frames; 7. hook ainda `0x382794`,
  ROM3 `CBD630E9`, ROM4 `F7CD4133` inalteradas.
* Cintos documentados: `mame_v40_engine3.lua` (MED), `mame_v40_flick.lua`+`v43_flick.py` (FLICK),
  `mame_v40_dark.lua` (PALCO), `mame_v40_stress.lua` (STRESS), `mame_v40_repro.lua` (REPRO),
  `mame_v40_boxes.lua` (CAIXAS), `mame_v43_persist.lua` (PERSISTÊNCIA), `mame_v43_probe.lua`,
  `pens_v40.py` (pixels por caneta).
* **NOMES REAIS DO IOPORT** (já sabidos, eu errei de novo): IN0 = `P1 Up/Down/Left/Right`,
  `P1 Button 1..3`, `P2 Up/Down/Left/Right`, `P2 Button 1..3`; IN1 = `P1 Button 4..6`,
  `P2 Button 4/5`; IN2 = `1 Player Start`, `2 Players Start`, `Coin 1`, `Coin 2`, `P2 Button 6`,
  `Service 1`, `Service Mode`. **`'P1 Strong Punch'` NÃO EXISTE** → soco forte = `P1 Button 3`,
  chute forte = `P1 Button 6`.
* **`-nocoin_lockout` é obrigatório em sessão longa** (o driver mascara IN2 depois de ~9 fichas;
  não é comportamento da ROM). Adicionado em `tools/jogo.sh` e `tools/v51_shot3.sh`.

## Vídeo real destravado (o que travava duas sessões)
* Com `-video soft`/janela, o MAME abre o modal **"One or more ROMs/disk images for this system
  are incorrect ... Press any key to continue"** e **PAUSA a máquina**: o Lua roda, mas
  `register_frame_done` nunca é chamado (por isso `-video none` funcionava e print não).
* Não existe `-noverify`; `-skip_gameinfo` não cobre esse aviso. Solução: Xvfb + `xdotool
  search --class mame` + `xdotool key --window $W Return` a cada 2–3 s nos primeiros 30–40 s.
* Runner precisa de `cd qa_v20_tree` (o `-rompath` é relativo; sem isso dá "Required files are
  missing"). `stdbuf` quebra o MAME ("failed to allocate a 1152921504606846976 byte stdio
  buffer") → não usar.
* Prova de que vídeo não perturba a métrica: mesma config (roms_v51gfx, HUD+HIT, NF=900) deu
  **MED=55 com a janela aberta**, idêntico ao MED=55 sem vídeo.
* `-autoboot_script` com caminho RELATIVO não carregou (o log do Lua nem foi criado); usar
  caminho absoluto ✓.

## Hook do slot 10 — mapa completo (caca de `4E F9 00 38` com WORD_SWAP)
| ROM | offset CPU | destino | em quais conjuntos |
|---|---|---|---|
| sfxjd.03c | 0x1C12 | 0x380C04 | todos (placa) |
| sfxjd.03c | 0x1C26 | 0x380C1E | todos (placa) |
| sfxjd.03c | 0x7F06E | 0x380BB2 | todos (placa) |
| sfxjd.04a | 0x69972 | 0x380C38 | todos (placa) |
| sfxjd.04a | 0x69986 | 0x380C56 | todos (placa) |
| sfxjd.03c | 0x1BB4 | 0x383FD2 | só nossos builds |
| sfxjd.03c | 0x782A0 | 0x382794 | só nossos builds (hook principal) |
Consequência: `qa_v20_tree/roms_stock/ssf2xjr1d.zip` (03c `f91af3e6`, .10 `59faa84e`) **não é
stock**: sem o hook principal o payload ainda é alcançado pelos 5 hooks da placa e desenha HUD
(rec 153→186→233→244, igual ao hack). Diferença real hack × esse conjunto: 1 quadro.

## Medição de hoje (3 corridas por config, MESMO estágio garantido por fingerprint)
* fingerprint do estágio = objetos do cenário na fase 00: **`rec=153 til=39168`**.
* V49a (`roms_v45gfx`) e V51gfx (`roms_v51gfx`, mesmo programa, atlas 103 tiles):
  **41 / 44 / 45 / 55** nas 3 corridas cada (±0).
* A corrida antiga que dava 40/43/45/51 tinha `rec=161 til=41216` = OUTRO estágio → descartada.
* roms_stock (hook principal ausente): 40 / 44 / 47 / 54.
* `dl-1425.bin` local = 24576 B CRC `6ebed2ee` (errada para o set `ssf2xj`, que exige
  `d6cf5ef5`) → para linha stock verdadeira falta esse arquivo de 24 KB (existe no kit Windows
  se ele rodou CPS-2 com som: `audio_original/qsound_hle.zip`).

## Prints reais observados com os próprios olhos (05/12)
* `reversal_impl/qa/v37/v51shot3/probe30.png` (copiado para
  `delivery/v51_prints/print_real_HUD_HITBOX.png`): Boxer × Boxer, HUD com
  `G.STRAIGHT 2 / G.UPPER 2 / HEADBUTT 0` + coluna `STRAIGHT 2 / UPPER DASH 2 / SUPER 21` +
  `0/50`, e caixas dos dois lutadores (azul hurtbox, verde colide, branca agarrão no chão).
  DEFEITOS VISUAIS VISTOS: o painel invade o cronômetro "99" e termina curto na direita, com
  faixa escura antes do nome do P2. → realinhar na reescrita SC2.
* `shot1..3.png` = ROUND 1/BATTLE 01 sem HUD (janela antes da fase medir); `shot4..6` = preto
  (MAME já tinha saído).
* Recorte: `tools/v51_crop.py` acha bbox 1024×597 (o jogo escala 1024 wide ⇒ 597 de altura).

## Arquivos desta sessão
`tools/v51_shot3.sh` (runner de prints, com Enter no modal), `tools/jogo.sh` (modo de rodar o
jogo com controle remoto por `/tmp/ssf2x.key`), `reversal_impl/mame_v51_play.lua` (chip + boot
+ HUD/HIT + injetor de teclas + `/tmp/ssf2x.state`), `reversal_impl/mame_v51_flags.lua` (sonda
de uma-flag-por-fase, ainda não chegou na luta — precisa pokear o chip como a engine4 faz),
`tools/v51_med.sh` (medir em série, tags com `#sufixo`), `tools/v51_crop.py`,
`reversal_impl/TABELA_QUADROS_V51.md`, `delivery/v51_prints/`.
