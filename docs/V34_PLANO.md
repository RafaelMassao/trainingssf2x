# V34 — menu do treino (START): sem rodapé, fundo menor, texto mais baixo, moldura 1 px

## Pedido (verbatim, 28/11)
"muito bom gostei tanto que queria implementar algumas mudanças no menu do treino (aquele
que seguramos start): primeiro pode tirar parte do B1 e B2 (onde marquei com um retangulo
vermelho) e diminuir um pouco o tamanho do back ground preto e transparente ficou sobrando
demais em baixo; Abaixe também um pouco mais o texto esta muito encostado na parte de cima
o legal era ter uma sobrea extra muito parecido como fizemos no HUD pro texto ter uma área
de respiro; Por último colocar como se fosse uma moldura igual esse da última alteração com
1px ou talvez 2px em volta de todo o menu conform ao quadro vermelho que marquei, porém na
cor preto mesmo" + "lembrando que não precisa ficar precisamente nas marcações que fiz são
todas marcações aproximadas".

## Estado anterior (V33 entregue)
- ROM10 **43089ED0** (payload 18514 B), ROM3 CBD630E9, ROM4 F7CD4133.
- Divisa do HUD = tile **0xF2A8** (1 coluna cheia, caneta 0) na linha **0x09** (#111111),
  obj x 0x013E (screen 254), 3 tiles y 0x38/0x48/0x58 → 48/48 px em 41/41 fotos, 2 bancos.
  Builder `version='V33_DIVISA_LINHA_1PX_F2A8'`. Notas: `reversal_impl/V33_NOTAS.md`,
  diário `V20_NOTAS.md` Bloco 34. Alternativas medidas: 2 px = 0xF1A3/0xF2AB, 3 px = 0xF2A7.

## Calibração do print dele (966×746, MAME Phoenix Edition)
- marcador vermelho = (237,28,36); viewport do jogo começa em x_img≈1, y_img≈32;
  escala x = 2,5104 px_img/px_game, y = 3,1875.
- retângulo 1 (contorno, caixa do menu): x_img 120..844, y_img 173..399 → **game x 47..336, y 44..115**.
- retângulo 2 (bloco preenchido = o que tirar): y_img 409..492 → **game y 118..144** = exatamente
  o rodapé "B1 OK B2 VOLTA" (obj y 0x0090 → screen 128) e a sobra do fundo (caixa vai até 143).

## Geometria atual do menu (fonte V9S, já aplicada)
- `draw_menu_shadow_v9s:` (linha 1699 do .s): obj y 0x40 +32, 3 fileiras (`moveq #2,%d6`),
  obj x 0x70 +32, 9 colunas (`moveq #8,%d5`), tile **0xF270**, attr **0x1109** (nx=1,ny=1 →
  bloco 32×32), espelho no outro banco em +0x8000, `cmpa.l #OBJ_END,%a1` guarda.
  → caixa screen x 48..335, y 48..143 (96 px) ← "sobrando embaixo".
- `draw_training_menu_v7:` chama a sombra na linha 784 (`jsr draw_menu_shadow_v9s:l`, 1 só
  ocorrência) seguida de `.rept 25 / nop / .endr` (padding de 50 bytes).
- cabeçalho: TRAINING obj(0x0078,0x0040), /DUMMY (0x00d8,0x0040), BOXER (0x0130,0x0040)
  → screen y 24?? **no**: screen y = obj_y-16 → 48, encostado no topo da caixa ← "muito
  encostado na parte de cima". Cursor da aba = `move.w #0x40,%d1 / moveq #62,%d2 / emit_char`.
- linhas: `move.w #0x58,%d1` (screen 72), passo `addi.w #0x0c,%d1`; contagem por aba:
  TREINO 4, DUMMY 3, BOXER 1; captura de direcional (`DIR_CAPTURE_V8`) → 1 linha.
- rodapé (o B1/B2): bloco das linhas 893..907, com `move.w #0x0070,%d0 / move.w #0x0090,%d1 /
  lea MENU_BUF,%a0 / bsr.w draw_text` → "B1 OK B2 VOLTA" em screen 128.

## Peças novas medidas no atlas (`v6_gfx_analysis/cps2_tiles.npy`)
- **0xF273** = exatamente **1 linha cheia** (linha 15 do tile), todas as 16 colunas, caneta 0
  → hairline HORIZONTAL (vizinha do 0xF270 do xadrez, mesma família).
- **0xF2A8** = exatamente **1 coluna cheia** (coluna 0), caneta 0 → hairline VERTICAL (já usado
  na divisa da V33).
- 2 px: 0xF1A3/0xF2AB (colunas), 0xF2A1 (colunas 14-15); 3 px: 0xF2A7.
- caneta 0 na linha 09 = #111111 = o preto do painel → moldura preta, sem gravar paleta.

## Plano V34 (patches de tamanho neutro no .s + apêndice novo)
1. Redirecionar `jsr draw_menu_shadow_v9s:l` → `jsr gh_v34_menu_bg_v34:l` (6 bytes = 6 bytes).
2. No apêndice (`tools/v21_hud_stun.inc`), rotina nova `gh_v34_menu_bg_v34`:
   - nº de fileiras por aba: TREINO 5, DUMMY 4, BOXER/captura 3 (cada fileira 32×16, attr
     0x0109 nx=1 ny=0) → caixa screen 48..127 / 48..111 / 48..95 (antes 48..143).
   - sombra: 9 colunas × N fileiras de 0xF270 linha 09, nos dois bancos (via `.gh_v21_solid`).
   - moldura 1 px preta, 1 px POR FORA da caixa: topo screen y 47 (0xF273, obj y 0x30,
     attr nx=15 → 256 px + nx=1 → 32 px, cobrindo x 48..335), rodapé screen y 48+16*N
     (obj y = 16*N+49), laterais screen x 47 (obj 0x6F) e x 336 (obj 0x190) com 0xF2A8,
     attr ny=N-1 → 16*N px de altura. Total 6 registros.
   - preserva tudo menos %a1 (cursor), como a sombra original: `movem.l %d0-%d7/%a0/%a2-%a4`.
3. Baixar o texto do cabeçalho e do cursor em 6 px: obj y 0x0040 → 0x0046 (3×) e #0x40 → #0x46.
4. Matar o rodapé: `bsr.w draw_text` do bloco 0x0090 → `nop`+`nop` (4 bytes).
5. Rebuild → ROM10 novo (CRC novo), ROM3/ROM4 inalterados; QA abrindo o menu (segurar START)
   com sonda: medir caixa, moldura (px #111111 nas 4 bordas), ausência do rodapé, texto em 54.
   Depois FECHAR o menu e confirmar HUD/divisa/barras intactos (fotos v33-*) + soak p82 bad=0
   + check_avalaunch_v8_pixels.py PASS.

## Regras que não podem regredir
- nada de bytes antes de 0x382794; código novo só no apêndice (ROM10).
- nenhuma escrita de paleta; cores emprestadas (linha 09 = #111111).
- base fixa do patch 24 (0x007093C8) intocada (flicker); espelhar nos 2 bancos (+0x8000).
- ficha: 2 toques rápidos = gravar, 1 = tocar; menu por START; sem slowdown no record/replay.
