# V51 - TRANSCRICAO EXATA DO PAINEL HUD DO BOXER (fila de OBJETOS)

Build vigente = V47: `GH_V47_BAKED=1`, `GH_V40_PG=0`, `GH_V40_MIR=0`, `GH_V49_PG=0`,
`GH_V49_TAIL=1`. Leitura (sem modificar nada) de `tools/v21_hud_stun.inc`,
`tools/v37_boxes.inc`, `tools/ghost_v18.inc`, `tools/gfx_atlas.py`,
`tools/v45_atlas.json`, `tools/build_training_avalaunch_v11_catalog.py`,
`prototypes/.../ssf2x_training_avalaunch_v11_reversal.s` e `reversal_impl/V49_NOTAS_BANCADA.md`.
Azulejos conferidos pixel a pixel decodificando `qa_v20_tree/roms_v45gfx/ssf2xjr1d.zip`.
Ordem de emissao reproduzida por simulacao (`/tmp/panel_emit.py`) -> bate com `PREV=34` medido.

## 0. CONVENCOES (com UMA CORRACAO)

Registro = 4 palavras: `w0 = 0xE000|obj_x`, `w1 = obj_y` (bit13 = YEXT), `w2 = code16`,
`w3 = attr`. `nx = ((attr>>8)&15)+1`, `ny = ((attr>>12)&15)+1`, `pal = attr&31`,
flipX bit5, flipY bit6, bit7 = offset fixo. `code_real = code16 + ((w1 & 0x6000) << 3)`.
Bloco: `code + coluna + 0x10*linha` (coluna = +1 de codigo, linha = +0x10).

**CORRECAO: `screen_x = obj_x - 64`, `screen_y = obj_y - 16` (nao "-1").**
Prova no proprio codigo: `v21_hud_stun.inc:204` — *"Geometria em coordenada de OBJETO
(tela = obj - 64 no x, obj - 16 no y)"*; `V33_DIV_X 0x013e` = "screen 254", `V33_DIV_Y 0x0038`
= "screen y 40"; `V47_PX0 0x0058` = "obj x = screen 24"; `V47_PY 0x0058+YEXT` = "obj y = screen 72".
MAME 0.264: `cps2.cpp:886-887` `xoffs = 64 - XOFFS(0x40) = 0`, `yoffs = 16 - YOFFS(0x10) = 0`
e `cps1.h:41-47` visarea x 64..447 / y 16..239 -> a imagem 384x224 comeca em (64,16) cru.
O "-1" veio de `reversal_impl/V51_LAYOUT_HUD_OBJETOS.md:10`, que esta errado (e aquele
arquivo tem outros erros: ver secao 9).

SC2: celula (col,row) = screen x 16col..16col+15, y 16row..16row+15 (scroll 0);
`idx = (row&0x0f) + ((col&0x3f)<<4) + ((row&0x30)<<6)`; byte = 0x04000 + idx*4 (gfxram 0x900000);
`code_SC2 = code_sprite - 0x10000`; linha de paleta SC2 = (attr&0x1f) + 0x40.

## 1. (a) UNDERLAY / FUNDO QUADRICULADO — 16 registros, records 621..636, 66 tiles

Ordem real: `bsr.w gh_v28_painel` (`.s:1122`) escreve **6** registros; depois o loop
`.s:1124-1132` despeja a tabela `fast_hud_underlay_v7` (`.s:1221-1231`) = **10** registros.
Ambos gravam nos DOIS bancos (`%a1` e `%a3 = %a1+0x8000`; no loop, `%a3` vem de
`lea 0x00709398,%a3` = `.s:1123` = registro 627 do banco 1).

| # | rec | obj_x | obj_y | w0 | w1 | w2 code16 | code real | w3 attr | nx | ny | pal | screen x | screen y | origem |
|---|-----|-------|-------|------|------|-----------|-----------|---------|----|----|-----|----------|----------|--------|
|U0|621|0x0058|0x2058|0xE058|0x2058|0xC0B5|**0x1C0B5**|0x0A09|11|1|9|24..199|72..87|`'body'` i=1..11 (.inc:1086-1091)|
|U1|622|0x0108|0x2058|0xE108|0x2058|0xC094|**0x1C094**|0x0409|5|1|9|200..279|72..87|`'body'` i=12..16 (.inc:1092-1097)|
|U2|623|0x0158|0x0058|0xE158|0x0058|0xF270|0x0F270|0x0109|2|1|9|280..311|72..87|par nativo (.inc:1098-1107, 1a volta)|
|U3|624|0x0178|0x0058|0xE178|0x0058|0xF270|0x0F270|0x0109|2|1|9|312..343|72..87|idem, 2a volta|
|U4|625|0x0198|0x0058|0xE198|0x0058|0xF270|0x0F270|0x0109|2|1|9|344..375|72..87|idem, 3a volta (`moveq #2,%d7`)|
|U5|626|0x0198|0x0038|0xE198|0x0038|0xF270|0x0F270|0x1109|2|2|9|344..375|40..71|ultima coluna do topo (.inc:1120-1123)|
|U6|627|0x0058|0x0038|0xE058|0x0038|0xF270|0x0F270|0x1109|2|2|9|24..55|40..71|.s:1222|
|U7|628|0x0078|0x0038|0xE078|0x0038|0xF270|0x0F270|0x1109|2|2|9|56..87|40..71|.s:1223|
|U8|629|0x0098|0x0038|0xE098|0x0038|0xF270|0x0F270|0x1109|2|2|9|88..119|40..71|.s:1224|
|U9|630|0x00B8|0x0038|0xE0B8|0x0038|0xF270|0x0F270|0x1109|2|2|9|120..151|40..71|.s:1225|
|U10|631|0x00D8|0x0038|0xE0D8|0x0038|0xF270|0x0F270|0x1109|2|2|9|152..183|40..71|.s:1226|
|U11|632|0x00F8|0x0038|0xE0F8|0x0038|0xF270|0x0F270|0x1109|2|2|9|184..215|40..71|.s:1227|
|U12|633|0x0118|0x0038|0xE118|0x0038|0xF270|0x0F270|0x1109|2|2|9|216..247|40..71|.s:1228|
|U13|634|0x0138|0x0038|0xE138|0x0038|0xF270|0x0F270|0x1109|2|2|9|248..279|40..71|.s:1229|
|U14|635|0x0158|0x0038|0xE158|0x0038|0xF270|0x0F270|0x1109|2|2|9|280..311|40..71|.s:1230|
|U15|636|0x0178|0x0038|0xE178|0x0038|0xF270|0x0F270|0x1109|2|2|9|312..343|40..71|.s:1231|

Area coberta: **screen x 24..375, y 40..87** (352 x 48). Tiles: 11+5+2+2+2+4 + 10*4 = 26+40 = 66.
Constantes: `V47_PX0 0x0058`, `V47_PY 0x2058`, `V47_P1W 11`, `V47_P2W 5`, `V47_PX1 0x0108`,
`V47_PX2 0x0158` (`.inc:1064-1069`); `V45_B0_CODE 0xC0B4` (+1 no uso), `V45_B1_CODE 0xC094`,
`V45_PEN 0x09`, `V45_YEXT 0x2000`.

**De onde vem o codigo:** de `'body'` do atlas — `v45_atlas.json["body"] =
[[0x1C0B4,12],[0x1C094,6]]` (18 codigos contiguos = 288 px). **NAO** vem de `'hl'`
(`'hl' = [[0x1C0D1,15],[0x1C0C2,3]]` = hairline, sò o MENU usa) e **nao** de 0x1C0D4
(que e hairline, medido). Os dois azulejos com borda gravada (0x1C0B4 = coluna 0 solida,
0x1C099 = coluna 15 solida) sao **pulados** de proposito: o painel comeca em `B0_CODE+1`
= 0x1C0B5 e a segunda faixa para em 0x1C098.

**Como a fase alterna:** `gfx_atlas.py:192` grava `A(0xF270) if i%2==0 else B(0xF271)`,
mas a medicao no ROM entregue mostra `0xF270 == 0xF271` **pixel a pixel**: tabuleiro de 2 px,
caneta 0 (preto) onde `(linha+coluna)` e IMPAR, caneta 15 = vazado. Entao a alternancia nao
tem efeito visivel e todos os 66 azulejos do underlay sao o MESMO desenho. Regra global
util para o SC2: **no painel, pixel preto iff `(screen_x + screen_y)` for IMPAR**
(como 16 e par, qualquer celula 16-alinhada costura sem emenda).
Paleta: linha 09, e a linha 09 inteira e `#111111` (dump `qa/v37/v51dmp_d0.bin`) —
por isso xadrez e divisoria tem a mesma cor, sem escrita de paleta.

## 2. (b) ETIQUETAS — 6 registros, records 637..642, 25 tiles

Loop `.s:1133-1143` (`.rept FAST_HUD_LABEL_COUNT_V7` = 6; o resto da tabela e enchimento
morto, `.s:1239+` repete a linha 0). Attr gravado = `((n-1)<<8) | linha_fonte` porque o corpo
faz `or.w %d3,%d1` com `%d3 = %a4` = `FONT_DRAW_WORD` (linha branca viva; **medido 26 = 0x1A**
no menu — sondas 84/85, `V20_NOTAS.md:852`; o fallback do alocador e 13, `.s:983`, e
`find_unused_font_palette_v7` comeca a procurar em 26, `.s:756`).

| # | rec | texto | obj_x | obj_y | w0 | w1 | w2 code16 | code real | w3 tabela | w3 gravado | nx | ny | pal | screen x | tile y | tinta y |
|---|-----|-------|-------|-------|------|------|-----------|-----------|-----------|------------|----|----|-----|----------|--------|---------|
|L0|637|`G.STRAIGHT`|0x0066|0x2040|0xE066|0x2040|0xC06B|0x1C06B|0x0400|0x041A|5|1|26|38..117|48..63|48..54|
|L1|638|`G.UPPER`|0x0066|0x204C|0xE066|0x204C|0xDF08|0x1DF08|0x0300|0x031A|4|1|26|38..101|60..75|60..66|
|L2|639|`HEADBUTT`|0x0066|0x2058|0xE066|0x2058|0xC131|0x1C131|0x0300|0x031A|4|1|26|38..101|72..87|72..78|
|L3|640|`STRAIGHT`|0x00CE|0x2040|0xE0CE|0x2040|0xC171|0x1C171|0x0300|0x031A|4|1|26|142..205|48..63|48..54|
|L4|641|`UPPER DASH`|0x00CE|0x204C|0xE0CE|0x204C|0xC161|0x1C161|0x0400|0x041A|5|1|26|142..221|60..75|60..66|
|L5|642|`SUPER`|0x00CE|0x2058|0xE0CE|0x2058|0xC141|0x1C141|0x0200|0x021A|3|1|26|142..189|72..87|72..78|

Digrafos por azulejo (`gfx_atlas.py:209-223`; espaco = metade vazia):
`G.STRAIGHT` = "G." "ST" "RA" "IG" "HT" | `G.UPPER` = "G." "UP" "PE" "R" |
`HEADBUTT` = "HE" "AD" "BU" "TT" | `STRAIGHT` = "ST" "RA" "IG" "HT" |
`UPPER DASH` = "UP" "PE" "R " "DA" "SH" | `SUPER` = "SU" "PE" "R".
Tinta medida: **so as linhas 0..6** do azulejo de 16x16; letra A nas colunas 0..7,
letra B nas 8..15; canetas gravadas {3,5,7,9,11,13,14} = posicoes efetivas
{12,10,14,9,13,11,7} da linha 26 (a CPS-2 inverte os 4 bits do 4bpp:
`pen_efetivo = bitreverse4(pen_gravada)`) -> contorno 7 + corpo 8..14, como em `.s:554`.
Passo real das 3 linhas de texto: **12 px** (y obj 0x40 / 0x4C / 0x58), nao 16.

## 3. (c) NUMEROS DE CARGA — 6 campos, records 643..651 (1 registro por digito)

Bloco `.s:1172-1195`: `move.w #x,%d0 / move.w #y,%d1 / lea off(%a2),%a0 /
bsr.w fast_decimal_state_v7`. `%a2` = 0x00FF8400 (Boxer = P1) ou 0x00FF8800 (Boxer = P2),
escolhido em `.s:1105-1109` pelo char-code 0x0A em 0xFF87DF / 0xFF8BDF.

| # | campo RAM | obj_x | obj_y | screen x | screen y | registros |
|---|-----------|-------|-------|----------|----------|-----------|
|N1|%a2+0xCE|0x00BE|0x0040|126|48|1 (0..9) / 2 (10..99) / 2 (>=100, dois '-')|
|N2|%a2+0xD6|0x00BE|0x004C|126|60|idem|
|N3|%a2+0x10E|0x00BE|0x0058|126|72|idem|
|N4|%a2+0x12B|0x0124|0x0040|228|48|idem|
|N5|%a2+0x124|0x0124|0x004C|228|60|idem|
|N6|%a2+0x122|0x0124|0x0058|228|72|idem|

Regras exatas (`fast_decimal_state_v7` `.s:1212`, `draw_decimal_state_v5` `.s:479`,
`emit_char` `.s:285-304`): byte lido; `<10` -> 1 `emit_char`; `>=100` -> 2 glifos `'-'`
(0x2D); senao `divu #10` e **suprime zero a esquerda**. `emit_char` grava
`w0 = x|0xE000`, `w1 = y`, `w2 = 0x8000|caractere`, `w3 = %a4` (linha da fonte = 0x1A ->
nx=ny=1, **pal 26**) e faz `addq.w #8,%d0` -> **passo de 8 px por caractere** (o tile e de
16 px, tinta so nas colunas 0..7). Grava nos DOIS bancos (`.s:296-301`).
Valores: 2/4/6/8 = 1 registro; 10/12 = 2 registros em x 0x0124 e 0x012C (screen 228 e 236)
-> "12" termina em screen 243. Codigo real = 0x08000|d (sem YEXT).

## 4. (d) BARRAS DE STUN DO P2 — 2 barras, 0..2 registros cada

Rotina `gh_v21_bars_v21` (`.inc:564`), chamada em `.s:1196` DEPOIS dos numeros, com
`%a1` = cursor e `%a4` = linha da fonte. Guardas: so roda se `word[0x00FF8008] == 0x000A`
(`.inc:571`) e, com `GH_V40_PG=1`, se a assinatura mudar (na entrega PG=0 => sempre).
Com `GH_V47_BAKED=1` o desenho e `.gh_v47_bar` (`.inc:398`); `.gh_v21_bar` (`.inc:687`)
e o caminho legado de controle.

Valores (por quadro, em `gh_v20_decay_v20` `.inc:481`): medidor = byte `GH20_P2M`
(0xFF301C), janela = byte `GH20_P2L` (0xFF301D); no modo NORMAL vem dos campos vivos do P2
(`V21_P2_METER 0xFF88AD`, `V21_P2_LINK 0xFF88AB`); no STUN=NUNCA (+4 medidor / +48 janela
por golpe, `V21_HIT_METER`/`V21_HIT_POOL`, estado da vitima `V20_P2_ST 0xFF8851`).
Limite = `.gh_v21_limit` (`.inc:671`): `idx = byte[V21_P2_STEP=0xFF8AFF] & 0x1E`,
`limite = word[0x007F1C6 + idx]`, se zero -> 34 (tabela do chip: 30, 34, 35, 35...).
Escala da janela = `V21_POOL_FULL = 128`.

Formula de `.gh_v47_bar` (com `valor=%d4`, `limite=%d5`, `y=%d1`, `x = V21_X`):
```
k     = valor*12/limite ; if k >= 12: k = 12          # V21_SEG = 12 pastilhas
balde = valor*6/limite  ; if balde > 5: balde = 5     # V30_RAMPC = 6
if k == 0: return                                     # trilha vazia NAO e desenhada
y |= V45_YEXT (0x2000)
pares = k >> 1
if pares:  x = V21_X + 4 = 0x014C
           registro: code = TAB[balde].code16, attr = ((pares-1)<<8) | TAB[balde].linha
           x += pares*16
if k & 1:  registro: code = TAB[balde].half, attr = TAB[balde].linha  (nx=ny=1)
```
Geometria: `V21_X = 0x0148` (screen 264), x da faixa **0x014C = screen 268** (os +4 px
compensam a bolinha nativa, que mora nas colunas 4..11; a assada mora em 0..7 e 8..15);
medidor `V21_Y_M = 0x0040` (screen 48), janela `V21_Y_L = 0x004C` (screen 60).
Barra cheia: **screen x 268..363** (12 x 8 px = 96 px) num UNICO registro com nx=6
(attr = 0x0500|linha); tile y 48..63 / 60..75 mas **a tinta sao as linhas 5..10 ->
y visivel 53..58 (medidor) e 65..70 (janela)**, altura 6 px, passo 8 px por pastilha.

`GH_V47_TAB` (`.inc:379-385`; palavras por balde = code16, linha, half):

| balde | code16 | code real | half | half real | linha | caneta gravada | caneta efetiva | cor (dump d0) | intencao POF |
|-------|--------|-----------|------|-----------|-------|----------------|----------------|---------------|--------------|
|0|0xC07A|0x1C07A|0xC123|0x1C123|**0x00**|4|2|#770000|verde #00AA00  |
|1|0xDEF7|0x1DEF7|0xC151|0x1C151|**0x0C**|6|6|#AAAA00|oliva #AAAA00 |
|2|0xDF01|0x1DF01|0xC152|0x1C152|**0x0C**|10|5|#FFFF00|amarelo       |
|3|0xDF01|0x1DF01|0xC152|0x1C152|**0x0E**|10|5|#FFBB00|ambar         |
|4|0xDEF7|0x1DEF7|0xC151|0x1C151|**0x0E**|6|6|#FF8800|laranja       |
|5|0xC0A5|0x1C0A5|0xC153|0x1C153|**0x0C**|12|3|#FF0000|vermelho      |

Mascara identica nas 4 cadeias (medida no ROM; 2 pastilhas por azulejo):
```
r05 ..####....####..
r06 .######..######.
r07 ################
r08 ################
r09 .######..######.
r10 ..####....####..
```
O azulejo de rabo (`half`) tem sò a metade esquerda (cols 0..7). Cada cadeia tem
`V47_DCHAIN = 6` azulejos contiguos = 12 pastilhas.
**Achado:** o balde 0 foi assado com caneta gravada 4 (efetiva 2) => sai `#770000`, nao o
verde `#00AA00` da tabela legada; os outros 5 batem. `V47_B0_CODE=0xC07A` esta coerente com
o atlas (cadeia da caneta 4) -> a discrepancia e de escolha de caneta, nao de endereco.

Caminho legado (`GH_V47_BAKED=0`, `.inc:687-769`): 12 registros por barra, x = V21_X + 8*i
(screen 264 + 8i), y idem; acesas = tile `V30_TILE0(0xF08A) + (caneta-2)` com attr = linha da
`GH_V30_TAB` (`.inc:1173-1179` = 0x0200, 0x040C, 0x030C, 0x030E, 0x040E, 0x010C, onde a
palavra e `(caneta-2)<<8 | linha`); apagadas = `V21_TILE_OFF 0xF270` / `V21_ATTR_OFF 0x0009`.
Trilha inteira = screen x 264..359.

## 5. (e) OUTROS ELEMENTOS DO PAINEL

### 5.1 Numeros da terceira linha (dentro de `gh_v21_bars_v21`, `.inc:607-631`)
Ordem: medidor, `'/'`, limite, janela. `%a4` = linha da fonte (peek da pilha, `.inc:608`).
`x` inicial = `V21_TXT_M = 0x014E` (screen 270); `emit_char` avanca 8 px; `'/'` com
`moveq #0x2f` -> code 0x802F; janela clampada a 99 e comecando em `V21_TXT_WIN = 0x017E`
(screen 318); `y = V21_Y_T = 0x0058` (screen 72, tinta 72..78).

| item | x | screen x (quadro ocioso 0/34) | code | rec |
|------|---|-------------------------------|------|-----|
|medidor '0'|0x014E|270|0x8000|652|
|'/'|0x0156|278|0x802F|653|
|limite '3'|0x015E|286|0x8003|654|
|limite '4'|0x0166|294|0x8004|655|
|janela '0'|0x017E|318|0x8000|656|

Com medidor de 2 digitos, `'/'` vai a 278+8 e o limite a 294/302.

### 5.2 Divisoria preta fina (hairline vertical) — 1 registro, o ULTIMO do painel (rec 657)
```
obj_x 0x013E   obj_y 0x0038|0x2000 = 0x2038   w0 0xE13E  w1 0x2038
code16 0xC120  (code real 0x1C120, 'vcol')    attr 0x2009 -> nx=1 ny=3 pal=9 flip=0
screen: x 254..269 (tinta = SO a coluna 254), y 40..87
```
(`.inc:640-648`; legado `.inc:649-658`: 3 registros de `V33_DIV_TILE 0xF2A8`, attr `V33_DIV_ATTR
0x0009`, y 0x38/0x48/0x58 = mesmo retangulo). ny=3 empilha 0x1C120, 0x1C130, 0x1C140 (stride
0x10). Tinta do azulejo: **coluna 0 cheia**, resto vazado (caneta 15). Vai por ultimo porque
na CPS-2 o registro mais novo e desenhado por cima (comentario `.inc:632-639`).

### 5.3 Nao e painel (para nao arrastar para o SC2 do painel)
- **Caixas de hitbox** `gh_v37_boxes_v37` (`v37_boxes.inc:521`): pool baixo
  `GH_V38_LOW 0x00701900` (rec 800) .. `GH_V38_LOWM 0x00702000` (rec 1024),
  `GH_V38_LOWN 224`, espelho `GH_V38_LOWB 0x00709900`; tiles `'hl' 0xF273/0x1C0D1` e
  `'vcol' 0xF2A8/0x1C120`; teto no pool principal `GH_V37_LIMIT 0x00701830` (rec 774).
- **Fundo/moldura do MENU** `gh_v34_menu_bg_v34` (`.inc:1386`, macros `V45PAIR`):
  `'body'` 0x1C0B4/0x1C094 + `'hl'` 0x1C0D1/0x1C0C2, `V45_MX0 0x0070` (screen 48),
  `V45_MY0 0x0040` (screen 48? nao: 0x40-16 = 24), `V45_HLTOP 0x0030`, `V34_BG_ATTR 0x0109`,
  `V34_FR_ATTR 0x0009`, `V34_FR_XL 0x006F`, `V34_FR_XR 0x0190`, `V34_FR_SEG 17`,
  `V45_MRECMAX 14` -> `2N+4` registros sò com o menu aberto.
- **Aviso GRAVANDO/TOCANDO** `gh_v18_banner_v18` (`tools/ghost_v18.inc`): bloco reservado
  `GH_BN_BLOCK 0x00701830` (rec 774) / `GH_BN_BANK2 0x00709830`, `GH_LEN 0xFF3006`.

## 6. (f) REGISTROS USADOS — contagem e faixa

Pool do overlay: `OBJ_FIRST 0x00701368` = **record 621** ate `OBJ_END 0x00701900` =
record 800 => **179 registros** (`.s:53-54`); espelho banco B = +0x8000
(`0x00709368`, e o loop usa `0x00709398` porque o painel ja consumiu 6).
Cursor do jogo medido: CMAX = 0x701368 = 621, COLL = 0 em 500 quadros (V49_NOTAS_BANCADA:32)
=> o gap 622..799 e reserva pura.

Quadro OCIOSO (cargas 0, medidor 0, janela 0) = **34 registros / 104 tiles** = exatamente
`PREV = 34` (`GH_V37_PREV` byte em **0x00FF7F19**, gravado em `v37_boxes.inc:739`):

| parte | registros | records | tiles | rotina / arquivo:linha |
|-------|-----------|---------|-------|------------------------|
|underlay (faixas + pares + topo)|6|621..626|26|`gh_v28_painel` `.inc:1070`|
|underlay (tabela)|10|627..636|40|`.fast_hud_draw_v7` `.s:1124-1132` + `.s:1221`|
|etiquetas|6|637..642|25|`.s:1133-1143` + `.s:1232`|
|numeros de carga|6 (1 por campo)|643..648|6|`fast_decimal_state_v7` `.s:1212`|
|barras|0 (k=0)|—|0|`.gh_v47_bar` `.inc:398`|
|numeros 3a linha|5|649..653|5|`.gh_v21_num` `.inc:773` + `emit_char` `.s:285`|
|divisoria|1|654|3|`WREC2` `.inc:640-648`|
|limpa-cauda|0|ate 799|—|`gh_v49_tail_v49` `.inc:1502` / `clear_overlay_tail` `.s:218`|

(Na tabela da secao 1..5 numerei com cargas 4/4/4/12/12/12, medidor 0/34 => 37 registros,
records ate 657; a faixa absoluta e sempre 621 para cima, e a ordem e a das secoes.)

Variacoes: cada carga 10..99 soma +1 registro (max +6, todas 2 digitos); cada barra com
k>0 soma +1, e +1 se k impar (max +4); medidor/limite/janela com 2 digitos somam ate +3.
**Pior caso realista ~47 registros** (6+10+6+12+4+8+1); em luta o normal e 34..40.
Bancos: `emit_char` e os loops `.s` gravam nos 2 bancos; `WREC2` (barras, divisoria, trilha
legada) grava **so no banco de `%a1`** (`GH_V40_MIR=0`) — nao ha flicker medido porque
`GH_V49_PG=0` reemite o painel todo quadro.

## 7. (g) INDICE DE SIMBOLOS (nome, valor, arquivo:linha)

`tools/v21_hud_stun.inc`
```
8   V45_YEXT        0x2000          9   V45_PEN       0x09
12  V45_B0_CODE     0xC0B4  13 _ATTR 0x0B09  14 _L1 0xC0B40B09  15 _XW 0xE070  17 _NT 12
19  V45_B1_CODE     0xC094  20 _ATTR 0x0509  21 _L1 0xC0940509  22 _XW 0xE130  24 _NT 6
25  V45_BTOT 18     26 V45_BSEG 2
29  V45_H0_CODE 0xC0D1  30 _ATTR 0x0E09  31 _L1 0xC0D10E09  32 _XW 0xE070  34 _NT 15
36  V45_H1_CODE 0xC0C2  37 _ATTR 0x0209  38 _L1 0xC0C20209  39 _XW 0xE160  41 _NT 3
42  V45_HTOT 18     43 V45_HSEG 2     45 V45_VCOL 0xC120   46 V45_VCOLN 6   47 V45_HNT 15
48  V45_V1 0xC121   49 V45_BLANK 0xC122  50 V45_MX0 0x0070  51 V45_MY0 0x0040
52  V45_HLTOP 0x0030  53 V45_MRECMAX 14
56..61   V47_L0  CODE 0xC06B NT 5 XW 0xE066 YB 0x2040 L0 0xE0662040 L1 0xC06B0400
62..67   V47_L1  CODE 0xDF08 NT 4 XW 0xE066 YB 0x204C L1 0xDF080300
68..73   V47_L2  CODE 0xC131 NT 4 XW 0xE066 YB 0x2058 L1 0xC1310300
74..79   V47_L3  CODE 0xC171 NT 4 XW 0xE0CE YB 0x2040 L1 0xC1710300
80..85   V47_L4  CODE 0xC161 NT 5 XW 0xE0CE YB 0x204C L1 0xC1610400
86..91   V47_L5  CODE 0xC141 NT 3 XW 0xE0CE YB 0x2058 L1 0xC1410200
95  V47_D04 0xC07A  96 V47_DH04 0xC123  97 V47_D06 0xDEF7  98 V47_DH06 0xC151
99  V47_D0A 0xDF01 100 V47_DH0A 0xC152 101 V47_D0C 0xC0A5 102 V47_DH0C 0xC153
103 V47_DCHAIN 6
104-106 V47_B0_CODE 0xC07A / _HALF 0xC123 / _LINE 0x00
107-109 V47_B1_CODE 0xDEF7 / _HALF 0xC151 / _LINE 0x0C
110-112 V47_B2_CODE 0xDF01 / _HALF 0xC152 / _LINE 0x0C
113-115 V47_B3_CODE 0xDF01 / _HALF 0xC152 / _LINE 0x0E
116-118 V47_B4_CODE 0xDEF7 / _HALF 0xC151 / _LINE 0x0E
119-121 V47_B5_CODE 0xC0A5 / _HALF 0xC153 / _LINE 0x0C
186 GH20_P2M 0xFF301C   187 GH20_P2L 0xFF301D   188 GH20_P2_PREV 0xFF301E
189 V20_P2_ST 0xFF8851  190 GH20_DBG_HIT 0xFF301F
196 V21_P2_METER 0xFF88AD  197 V21_P2_LINK 0xFF88AB  198 V21_P2_STEP 0xFF8AFF
199 V21_LIMITAB 0x007F1C6   200 V21_POOL_FULL 128   201 V21_HIT_POOL 48  202 V21_HIT_METER 4
216 V21_TILE 0xE7A4  217 V21_TILE_OFF 0xF270  218 V21_ATTR_OFF 0x0009
243 V30_TILE0 0xF08A  244 V30_RAMPC 6  245 V30_PAL_M 0  246 V30_PAL_L 7
247 V21_ATTR_M = V30_PAL_M   248 V21_ATTR_L = V30_PAL_L
249 V21_X 0x0148  250 V21_Y_M 0x0040  251 V21_Y_L 0x004C  252 V21_Y_T 0x0058  253 V21_SEG 12
257 V21_TXT_M 0x014E  258 V21_TXT_WIN 0x017E
283 V33_DIV_X 0x013E  284 V33_DIV_Y 0x0038  285 V33_DIV_TILE 0xF2A8  286 V33_DIV_ATTR 0x0009
306 .macro WREC2 (escreve 1 banco)   334 .macro WREC2M (2 bancos)
373 GH_V47_BAKED 1   374 GH_V28_RECS 6   379 GH_V47_TAB   398 .gh_v47_bar
481 gh_v20_decay_v20  553 GH_V40_PG 0  555 GH_V40_SIGB 0xFF7A00  564 gh_v21_bars_v21
671 .gh_v21_limit  687 .gh_v21_bar  773 .gh_v21_num  800 GH_V40_MIR 0  815 gh_v40_sig
899 .gh_v21_solid  991 GH_PAL_BASE 0x900000  992 GH_PAL_TXT 0x01A0  993 _MED 0x01A1
994 _JAN 0x01A2  995 _BLK 0x01A3  1064-1069 V47_PX0/PY/P1W/P2W/PX1/PX2  1070 gh_v28_painel
1173 GH_V30_TAB (0x0200,0x040C,0x030C,0x030E,0x040E,0x010C)  1189 V30_LW 32
1190 V30_PENS 6  1191 V30_LINES 32  1335-1343 V34_*  1386 gh_v34_menu_bg_v34  1502 gh_v49_tail_v49
```
`prototypes/.../ssf2x_training_avalaunch_v11_reversal.s`
```
20 DIZZY_MODE 0xFF7F04    38 FONT_WHITE_SLOT 0xFF7F17    42 FONT_DRAW_WORD 0xFF7F1E
52 HUD_WHITE_ATTR 0x0008 (morto)   53 OBJ_FIRST 0x00701368 (rec 621)
54 OBJ_END 0x00701900 (rec 800)     218 clear_overlay_tail   285 emit_char
479 draw_decimal_state_v5   598/983 move.b #13,FONT_WHITE_SLOT (fallback)
755 find_unused_font_palette_v7 (comeca em #26, .s:756)
1099 draw_boxer_hud_fast_v7   1105-1109 %a2 = 0xFF8400 / 0xFF8800
1110 .fast_hud_draw_v7  1122 bsr gh_v28_painel  1123 lea 0x00709398,%a3
1124-1132 loop underlay  1133-1143 loop etiquetas  1144 bra .gh_v18_skip_labels
1172-1195 6x fast_decimal_state_v7  1196 jsr gh_v21_bars_v21  1200 jsr gh_v37_boxes_v37
1201-1205 cauda  1206 jsr gh_v18_banner_v18  1212 fast_decimal_state_v7
1221-1231 fast_hud_underlay_v7   1232-1238 fast_hud_labels_v7 (6 usadas; resto e enchimento)
```
`tools/v37_boxes.inc`: 205 GH_V37_HIT_ON 0xFF7F37, 206 SENT 0xFF7F3B, 214 **PREV 0x00FF7F19**,
215 PL1 0xFF844E, 216 PL2 0xFF884E, 217 ESQ 0xFF8ED4, 218 TOP 0xFF8ED6, 219 TH 0xF273,
220 TV 0xF2A8, 234 GH_V46_BAKED 1, 238 GH_V46_COST 14, 252 **GH_V37_LIMIT 0x00701830**,
258 GH_V37_INSET 0, 338 **GH_V38_LOW 0x00701900**, 339 LOWB 0x00709900, 340 **LOWM 0x00702000**,
341 **LOWN 224**, 342 LIM 0xFF7FB0, 343 SAVE 0xFF7FB4, 344 PLOW 0xFF7FB8, 501 OB2A 0x00701830,
503 N2 200, 521 gh_v37_boxes_v37, 1946 gh_v37_menotail_v37.
`tools/ghost_v18.inc`: 49 GH_LEN 0xFF3006, 79 GH_BN_BLOCK 0x00701830, 80 GH_BN_BANK2 0x00709830.
`tools/v45_atlas.json`: body [[0x1C0B4,12],[0x1C094,6]], hl [[0x1C0D1,15],[0x1C0C2,3]],
vcol [0x1C120,0x1C130,0x1C140,0x1C150,0x1C160,0x1C170], blank 0x1C122, v1 0x1C121,
lab [[0x1C06B,5,102,64],[0x1DF08,4,102,76],[0x1C131,4,102,88],[0x1C171,4,206,64],
    [0x1C161,5,206,76],[0x1C141,3,206,88]],
dots [[0x1C07A,0x1C123,4],[0x1DEF7,0x1C151,6],[0x1DF01,0x1C152,10],[0x1C0A5,0x1C153,12]],
bucket [[4,0],[6,12],[10,12],[10,14],[6,14],[12,12]], dotchain 6.
NAO ha chave `val` no json e os codigos 0x1C085.. estao VAZIOS no ROM (medido): os tiles de
numero da V51 (indice = (valor>>1)-1) ainda nao foram assados.

## 8. DADOS PRONTOS PARA PYTHON

```python
OBJ = 64; SCRN_Y_OFF = 16          # screen = obj - (64, 16)
FONT_LINE = 0x1A                   # linha branca viva (medida); fallback 0x0D
PANEL = dict(x0=24, x1=375, y0=40, y1=87)   # xadrez completo
UNDERLAY = [  # (rec, obj_x, obj_y, code_real, nx, ny, pal, sx0, sx1, sy0, sy1)
 (621,0x0058,0x0058,0x1C0B5,11,1,9, 24,199,72,87),
 (622,0x0108,0x0058,0x1C094, 5,1,9,200,279,72,87),
 (623,0x0158,0x0058,0x0F270, 2,1,9,280,311,72,87),
 (624,0x0178,0x0058,0x0F270, 2,1,9,312,343,72,87),
 (625,0x0198,0x0058,0x0F270, 2,1,9,344,375,72,87),
 (626,0x0198,0x0038,0x0F270, 2,2,9,344,375,40,71),
] + [(627+k,0x0058+32*k,0x0038,0x0F270,2,2,9,24+32*k,55+32*k,40,71) for k in range(10)]
LABELS = [  # (rec, texto, code_real, nx, obj_x, obj_y, sx0, sx1, sy0, sy1, ink_y0, ink_y1)
 (637,"G.STRAIGHT",0x1C06B,5,0x0066,0x0040, 38,117,48,63,48,54),
 (638,"G.UPPER",   0x1DF08,4,0x0066,0x004C, 38,101,60,75,60,66),
 (639,"HEADBUTT",  0x1C131,4,0x0066,0x0058, 38,101,72,87,72,78),
 (640,"STRAIGHT",  0x1C171,4,0x00CE,0x0040,142,205,48,63,48,54),
 (641,"UPPER DASH",0x1C161,5,0x00CE,0x004C,142,221,60,75,60,66),
 (642,"SUPER",     0x1C141,3,0x00CE,0x0058,142,189,72,87,72,78),
]
CHARGE = [  # (obj_x, obj_y, sx, sy, off_RAM_base0, off_RAM_base1)
 (0x00BE,0x0040,126,48,0xCE,0xD6),(0x00BE,0x0058,126,72,0x10E,None),
 (0x0124,0x0040,228,48,0x12B,0x124),(0x0124,0x0058,228,72,0x122,None),
]
DIGIT = dict(pitch=8, code=lambda d: 0x8000|d, dash=0x802D, slash=0x802F,
             pal=FONT_LINE, cols=8, tile=16)
BAR = dict(x=0x014C, sx=268, y_meter=0x0040, y_window=0x004C, sx_meter=48, sx_window=60,
           pills=12, pill_pitch=8, ink_rows=(5,10), max_px=96,
           k=lambda v,l: min(12, v*12//l), bucket=lambda v,l: min(5, v*6//l))
BAR_TAB = [  # balde: (code_cadeia, code_rabo, linha)
 (0x1C07A,0x1C123,0x00),(0x1DEF7,0x1C151,0x0C),(0x1DF01,0x1C152,0x0C),
 (0x1DF01,0x1C152,0x0E),(0x1DEF7,0x1C151,0x0E),(0x1C0A5,0x1C153,0x0C)]
LINE3 = dict(x_meter=0x014E, x_window=0x017E, y=0x0058, sx_meter=270, sx_window=318, sy=72,
             pitch=8, pal=FONT_LINE)
DIVISA = dict(rec=None, obj_x=0x013E, obj_y=0x0038, code=0x1C120, nx=1, ny=3, pal=9,
              sx0=254, sx1=269, ink_col=254, sy0=40, sy1=87)
RECORDS = dict(first=621, end=800, slots=179, mirror=0x8000, prev_byte=0x00FF7F19,
               boxes_low=0x00701900, boxes_lowm=0x00702000, boxes_n=224,
               boxes_limit=0x00701830, idle_recs=34, idle_tiles=104)
TILE_MESH = "preto iff (r+c) impar; caneta0/15; 0x1C0B5 == 0x0F270 == 0x0F271"
TILE_VCOL = "coluna 0 solida, linhas 0..15, caneta 0 (linha 09 = #111111)"
TILE_DOT  = ["..####....####..",".######..######.","################",
             "################",".######..######.","..####....####.."]  # linhas 5..10
TILE_HAIR = "linha 15 solida (0x1C0D1.. / 0xF273) - NAO usado no painel"
```

## 9. ERROS DO `reversal_impl/V51_LAYOUT_HUD_OBJETOS.md` (corrigir antes de usar)

1. `screen_y = obj_y - 1` -> errado, e -16 (`.inc:204`).
2. Underlay "r0 26 azulejos, xw 0xe040 => screen x0": errado; e 11 tiles em obj 0x58
   (screen 24) + 5 em 0x108 + 3 pares + 1 bloco 2x2, tudo code real 0x1C0B5 / 0x1C094 / 0xF270.
3. Etiquetas "pitch 14 px", "linha 15", "x 0xe065": errado; y sao 0x40/0x4C/0x58 (passo 12),
   x 0x66/0xCE e a linha e a da fonte (26).
4. "Quatro sublinhados", "divisor diagonal 0xC099", "colofonia 6 registros em x256..383":
   **nao existem** no build V47 (a unica coisa depois das etiquetas e o bloco de numeros,
   as barras, os numeros da 3a linha e a divisoria).
5. Barras "xw 0xe0b0 (screen 176), y 180/196, 12/13 pastilhas, GH_V30_TAB = [6,12,12,10,10,4]":
   errado; x = 0x014C (screen 268), y 0x40/0x4C, k = v*12/lim, e a tabela de baldes e a
   `GH_V47_TAB` acima.
6. `tools/v51_prev.py:33` / `v51_sim.py:37`: `BODY = 0x1C0D4` e hairline, nao malha
   (use 0x1C0B5 ou 0x1C094); `LAB = 0x1C0CB` esta vazio no ROM (use 0x1C06B);
   `VC = 0x1C120` esta certo.

## 10. GRADE SC2 DERIVADA (celulas tocadas)

Painel screen x 24..375 / y 40..87 => **cols 1..23, rows 2..5** (scroll SC2 = 0).
- col 1 so pinta x24..31 (cols locais 8..15); col 23 so x368..375 (locais 0..7);
  row 2 so y40..47 (locais 8..15); row 5 so y80..87 (locais 0..7); o resto e celula cheia.
- row 3 (y48..63): etiquetas da linha 1 (x38..221 -> cols 2..13), cargas da linha 1
  (x126 col 7 / x228 col 14), barra MEDIDOR tinta y53..58 (x268..363 -> cols 16..22),
  divisoria (x254 -> col 15, coluna local 14).
- row 4 (y64..79): sobra da linha 2 de etiquetas/cargas (tinta y64..66), barra JANELA
  (tinta y65..70, cols 16..22), linha 3 de etiquetas/cargas (y72..78) e os numeros da
  3a linha (x270..309 e x318..325).
- **Problema de pitch**: as 3 linhas de texto estao em y 48/60/72 (passo 12) e a fileira do
  meio atravessa a fronteira row3/row4 -> ou se aceitam 3 linhas realinhadas em 48/64/80,
  ou se assam azulejos divididos (ink nas linhas 12..15 da row 3 e 0..2 da row 4).
- Linhas de paleta a copiar no init (obj -> SC2 = +0x40): 0x09 -> 0x49 (xadrez/divisoria,
  toda #111111), 0x00 -> 0x40, 0x0C -> 0x4C, 0x0E -> 0x4E (baldes), 0x1A -> 0x5A (fonte).
