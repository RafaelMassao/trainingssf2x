# V51 - LAYOUT DO HUD EM OBJETOS (transcrito do assembly vigente) + MAPA PARA A SC2

Fonte: `tools/v21_hud_stun.inc` + `tools/v37_boxes.inc` +
`tools/build_training_avalaunch_v11_catalog.py`.  Transcrito em 05/12/2026 para a
migracao do painel para a camada de scroll SC2 (celula 16x16, gfxram CPU
`0x904000 + idx*4`, `idx = row + col*16` na area visivel).

Convencao de objeto: registro = 4 palavras `[x, y, code, colour]`;
`nx=(colour>>8)&15+1`, `ny=(colour>>12)&15+1`, `pal=colour&31`, flipX bit5, flipY bit6;
code real = `code16 + ((y & 0x6000) << 3)`; **screen_x = obj_x - 64**, **screen_y = obj_y - 1**.
Grid SC2: `col = screen_x >> 4`, `row = screen_y >> 4` (tile ocupa y = 16*row .. 16*row+15).

Total hoje: **33 registros** = 128 palavras por banco: 26 underlay (110 azulejos)
+ 6 labels + 2 hairlines (22 azulejos) + 47 sublinhados (4 azulejos) + 1 divisor
+ 6 colofonia (12 azulejos) + 18 contadores (16 numeros, 42 azulejos) + 6 barras
(34 azulejos).  Fila comeca no registro 621 (`OBJ_FIRST=0x00701368`), avanca
128 palavras, termina em `0x00701900`; caixas em r179+ (pool LOWN=224 /
LOWM=0x702000), `PREV=34`, `PLOW=80`.

## 1. Underlay (fundo quadriculado)
Tabela em `.fast_hud_draw_v7`: r0 26 azulejos do `body` (GH_V45_B0_CODE=0xc0b4,
linha 0x09, xw 0xe040 => screen x0), r1 12 do `body` segmento 1 (0xc094, xw 0xe160
=> screen x224), r2 12 do `hl` (0xc0d1, xw 0xe050 => screen x16), r3 12 do `body`
(xw 0xe050), r4 12 do `body` (xw 0xe050, yh 0x4a00 => screen y74), r5 12 do `body`
(0xc094, xw 0xe050, yh 0x4800 => screen y64).
Regras: `B1_NT = B0_NT-1 = 11`; `YB_k = 0x1120 + k*0x10`; `XW_k = 0xE040 + k*0x10`;
`Y0=2736 (screen 2737)`, `X0=0xE040` (screen 0).
Screen: faixa 0..383 x 17..102, mas a coluna 14 (x224..) do segmento 1 fica FORA
do arremate (nao aparece) e o hairline de y17 so cobre x16..223.
**SC2**: cols 0..13 rows 1..5 (y16..95, 1px acima do atual) com `body` 0xc0b4.. +
0xc094..; linha superior = `hl` 0xc0d1.. cols 1..12 (y=16, ink na linha 15 do
azulejo => y31: 14px abaixo -> usar tile novo com ink na linha 0 OU uma fileira
acima, row 0).  Abaixo: `hl` row 6 (x0..223, y96..111).

## 2. Duas linhas do corpo (hairlines internos, y = 41+16k)
`.gh_v23_underlay`: `moveq #0,d1` (y=41 => screen 40) `moveq #6,d0` (x=6 =>
screen 0) `moveq #13,d2` (nx=14 => 224 px), cadeia `hl` 0xc0d1..; y = 41 e 57.
SC2: fileiras 2 e 3, cols 0..13 (y=47 e 63, ink na linha 15) - o corpo atual ja
contem a malha, entao isso pode ser DESCONTADO (duplicava) ou virar as linhas de
separacao das 5 labels (rows 2..4 com ink na linha 5/6).

## 3. Quatro etiquetas (labels) - pitch de 14 px!
Tabela 20 palavras em `.fast_hud_draw_v7`: para k=0..3, `pal = (k+1)*2 + 9`
(=11,13,15,17? NAO: d2=11, soma 2 => 11,13,15,17 - mas o texto usa pal 15 em
todos; na pratica a etiqueta usa a LINHA 15), `xw = 0xe065 + k*0x10`,
`yh = 0x1724 + k*0x10`, code = `V47_L2/3/4/5` = HEADBUTT(0xc06b) / STRAIGHT
(0xc171) / G.UPPER(0xc161) / SUPER(0xc141) com nx=4,1,1,1? (NT por string:
HEADBUTT 5, STRAIGHT 4, G.UPPER 4, SUPER 3).
Screen: x=37 (0x65-64=1? xw 0x65 => screen 37) y = 22,36,50,64 (+78? nao: sao 4
aqui) -> 22/36/50/64; pitch 14 px.
As strings (tabela `gh_v17_labels`, 7 entradas, GH_V18_LABC = linha 15):
 0 "CQ.B" x60 y10  (nao pintada: d3=5)
 1 "B.HEADBUTT" x44 y26 (idem)
 2 "HEADBUTT" x36 y52
 3 "G.STRAIGHT" x36 y66
 4 "G.UPPER" x36 y80
 5 "STRAIGHT" x36 y94
 6 "C.Q.B" x36 y108
 (rotulos reais hoje: y22/36/50/64/78, x37, linha 15, 1 registro de 1-5 azulejos)
**SC2**: fileiras 1..5, col 2 (x32..47, ink nas linhas 6..12 do azulejo =>
y=22..28/38../54../70../86.. - drift de +2/+4/+6/+8 px vs os 14 px atuais; ACEITAR
pitch de 16 px, que e o que a camada permite).

## 4. Quatro sublinhados (12 x 3 px em x16, y=32+14k)
Instrucoes fixas em `.fast_hud_draw_v7`: code `V47_L0+1 = 0xc06c`, attr
`0x0040 | 0x0c00 | linha 15`, xw `0xe050` (screen x16), yh `0x2020 + k*0x10`
(= y 32,48,64,80 => screen 33,49,65,81? com -1 => 31+11k? o relatorio conclui
y = 32+11k? NAO: `YB_k = 0x2020 + k*0x10` => obj y 32,48,64,80 => screen
31,47,63,79; o relatorio da 26+6k+16? -> usar: **cada sublinhado fica 6 px abaixo
da sua label**).  So 4 azulejos: 0xc06c..0xc06f (independente do tamanho do
rotulo; L0 e "HEADBUTT" com NT=5).
**SC2**: UM tile novo (ink linhas 6..8, cols 0..11) em col 1, rows 1..5 (x=16
EXATO, y=22+16r => 22/38/54/70/86 - label e sublinhado na MESMA fileira => ficam
colados).

## 5. Divisor diagonal em x160 y88
code `0xc099` (`GH_V45_B0_CODE+5`), attr pal 9 + nx1 + flipX + flipY, xw 0xe0a0
(screen 160), yh 0x1398 (screen 88).  SC2: col 10, row 5/6 com tile novo
(ink diagonal nas linhas 8..10 => y=168 EXATO se row 10; ou row 5/6 ~ y88).

## 6. Colofonia / rotulos do lado direito (x256..383 y112..143)
6 registros (3 linhas x 2 metades): code `0x4040`? NAO: `d6=0x4040` e code16;
relatorio: 12 azulejos por linha em cadeia (segments de `hl`/`body`), linha 9,
screen x240 e x272, y = 113 e 129 (+2?).  SC2: cols 15..23 rows 7..8.

## 7. Contadores (16 = 4 cargas + 12 stun)
Rotina `fast_decimal_state_v7`: entrada `d5` = valor decimal (0 = vazio),
`d6` = code da MOLDURA, `d4.w` = x, `d4.b` alto = y (obj y = d4 + 0x1100?),
`d7` = linha de paleta; 1 registro por digito, pitch de 16 px; digitos = 8
palavras `[code,attr]` = `0x802f|ch` (branco, linha 15) e `0x8030|ch` (dourado,
linha 13) - `0x802f` = glifo vazio (moldura de 16x16 com a borda), `0x8030` =
glifo '0'.  So 6 registros ficam ativos: 6 cargas (esquerda x176? NAO: x160? o
relatorio diz screen x176) + 6 stun (x320), y 17..95 (pitch 14) e 110/126.
Tabela `gh_v18_load_y`: `0x1116 + 8*k` (k=0..5) => y = 22,38,54,70,86,102? (o
relatorio: 26+6k+16k).  Cargas: 2,4,6,8,10,12 por `lbu (a0,d3.w)` com d3 =
0,2,4,6,8,10 -> 0 vira espaco.
**SC2**: col 11 (x176 EXATO) rows 1..5 para as cargas com os tiles V51_VAL
(0xc085..0xc08a, ink nas linhas 0..7 => y=16..31 etc.) e col 20 (x320 EXATO)
para os 6 stun (rows 7,8 = y112,128).  Numeros 0..34 precisam de 35 tiles de
digrafo OU 10 tiles de digito + pitch de 16 px.

## 8. Duas barras de stun do P2 (linhas 177..203)
`gh_v21_bars_v21`: 6 registros; xw 0xe0b0 (screen 176), y 180 (bar1, linha 8) e
196 (bar2, linha 9); passo de 8 px; 12 pastilhas bar1 / ate 13 bar2;
`d3 = (link+1)/2` segmentos, resto -> meio azulejo `V47_DH<caneta>`;
`d2 = (timer+1)/2` com teto em DCHAIN-1 = 5 (bar2 pode ter 6 segmentos ->
transborda 2 pastilhas para o proximo registro); caneta por bucket
(`GH_V30_TAB` = [6,12,12,10,10,4]) -> cadeia `V47_B<i>_CODE`, linha
`V47_B<i>_LINE`; `GH_V30_LINKMAX=34`, `GH_V30_TIMERMAX=34`.
Valores lidos de 0xff7f28 (link) e 0xff7f2a (timer).
**SC2 EXATA**: rows 11 (y176..191) e 12 (y192..207) - ink dos tiles vcol
(0x1c120..0x1c170 / 0xc120..) na LINHA 4 do azulejo => y180 e 196 EXATOS; cols
11..14 = x176,192,208,224 (4 segmentos por barra, cada tile = 2 pastilhas de 8 px
=> 8 pastilhas por barra - hoje sao 12/13; para manter a contagem usar os tiles
de bolinha com ink em x4..11 => 2 pastilhas por celula, 4 celulas = 8 pastilhas;
se precisarmos de 12 pastilhas usar cols 11..16).  A celula da barra e UMA
palavra: code + attr(linha) => reescrever = 1 `move.w` por celula que mudou.

## 9. Paletas usadas
linha 13 = carga/colofonia (16 copies de 16 linhas, `GH_V33_BPAL=13`),
linha 15 = texto/hud/contador (`GH_V17_PAL=15`, `GH_V18_PAL=15`,
`GH_V23_PALLINE=15`), linha 8 = barra 1, linha 9 = barra 2 + sublinhado,
linha 11 = `GH_V45_PEN` (malha do body; NAO e a linha da etiqueta).
`cps1_build_palette`: `br = 0x0f + (bright<<1)`, caneta 0 = cor 0.
**SC2**: linhas 64..95 (attr&0x1f = 0..31 -> +0x40).  Copiar as linhas de objeto
13/15/8/9 para 4 linhas SC2 (ex.: 20,21,22,23 -> abs 84..87) no init.  Cuidado:
regiao estavel medida = palavras 0x53f..0x3a95 => linhas SC2 >= 83 sao seguras
(0x530 = linha 83); linhas 84..87 estaveis no estagio medido.  O reg. 0x804104
escreve 0x9040 e a base SC2; a base 0x9000 da paleta e reescrita no mesmo bloco.

## 10. Avisos
1. Pitch: hoje e 14 px; a SC2 obriga 16 px => painel ~10 px mais alto.  Manter
   label+valor+sublinhado na MESMA fileira com o mesmo offset dentro do azulejo.
2. Grupo/prioridade SC2 = `(attr>>7)&3`: se o jogo nao desenha a camada 2 na
   ordem de camadas (registrador CPS-B layer_control, offset 0x26 => 0x804166 /
   espelho 0x800166), nada aparece.  Em CPS-2 a ordem vem de `m_cps_b_regs`
   (reset = 0) e a prioridade de linha vem da RAM de prioridade (OTHER =
   gfxram 0x20000) + `m_pri_ctrl` (RAM de saida em CPU 0x400004, legivel!).
   Medir: caca de escrita em 0x804166/0x800166 no programa (tools/v51_cpsb.py).
3. Ink dos `hl` na linha 15: nao da para usar como linha de 1 px em y arbitrario
   (barra de stun usa ink na linha 4 - tiles diferentes).
4. `V47_B0_CODE = 0xc07a` aponta para a cadeia de caneta 4, mas o balde 0 usa
   caneta 6 -> o azulejo correto e `0xc07b`.  Corrigir na tabela SC2.
