# V31 — pedidos do usuário (27/11 23:04, verbatim)

> "funcionou lindamente porem tenho algumas sugestões, primeiro mude os nomes que
> tem B Headbutt para apenas Headbutt, G Straight para G.Straight, G Upper para
> G.Upeer mude o crazy buffalo para Super e deixe os numeros mais proximos do
> segundo grupo."
>
> "segundo anexo tem algumas molduras ali que poderiam ser usadas para dividir a
> seção do HUD e do Stun na tela como uma divisa conforme anexo 3: Perceba que
> usei um modelo onde tem tipo uma divisão com borda para tentar dividir as duas
> seções"

Anexos (todos em /home/ubuntu/upload/):
1. `pasted_file_MN6MN0_image.png` — print REAL do jogo com o nosso HUD
   (M.Bison x Guile).  Rabiscos em vermelho do usuário: a palavra `SUPER`
   cobrindo `CRAZY BUFFA`, e uma BARRA VERTICAL VERMELHA grossa em
   screen x ~234..245, y ~108..163 = onde ele quer a DIVISA.
2. `pasted_file_C0j7Kx_image.png` — navegador de tiles nas linhas F1A0..F210,
   colunas 0..F (as MOLDURAS).  Aparece uma caixa com borda e uma divisão
   diagonal — é o "modelo com borda" que ele citou.
3. `pasted_file_neOkcO_image.png` — o mesmo print do 1 com um RETÂNGULO VERMELHO
   envolvendo todo o painel (screen x ~10..370, y ~44..107), mostrando as duas
   seções que ele quer separar (HUD do Boxer | Stun).

## Interpretação (o que está sendo feito)
- `B HEADBUTT` -> `HEADBUTT`; `G STRAIGHT` -> `G.STRAIGHT`; `G UPPER` ->
  `G.UPPER` (ele digitou "G.Upeer", óbvio typo); `CRAZY BUFFALO` -> `SUPER`.
  O 2º grupo vira `STRAIGHT / UPPER DASH / SUPER`.
- "deixe os numeros mais proximos do segundo grupo": as colunas de números de
  carga hoje ficam em obj x 0x00be (1º grupo) e 0x013e (2º grupo), que são
  COLUNAS FIXAS — com nomes curtos sobra um vão grande.  Trocar por posição
  encostada no fim do nome de cada linha.
- Divisa vertical entre a seção do HUD do Boxer e a seção do stun, feita com as
  molduras do atlas (linhas F1A0..F210).

## Fatos MEDIDOS nesta rodada (importante, senão se perde)
- Os rótulos vivem na tabela `fast_hud_labels_v7:` do arquivo
  `prototypes/ssf2xjr1/training_candidate_avalaunch_v9_shadow_UNTESTED/ssf2x_training_avalaunch_v9_shadow.s`
  (linhas 1165..1218, 53 registros).  Cada registro = 4 words:
  `0xeXXX(obj_x), 0xYY(obj_y), 0x8000|ascii, attr`.  A fonte é ASCII direto:
  0x8047='G', 0x805A='Z' (por isso "CRAZY" parece ter ':' — é o Z mesmo).
- O laço (linhas 1105..1114) é:
  `lea fast_hud_labels_v7,%a0 / .rept FAST_HUD_LABEL_COUNT_V7 /
   move.l (%a0)+,%d0 / move.l (%a0)+,%d1 / move.w %a4,%d1 /
   move.l %d0,(%a1)+ / move.l %d1,(%a1)+ / move.l %d0,(%a3)+ / move.l %d1,(%a3)+ / .endr`
  -> **o attr da tabela é IGNORADO** (`move.w %a4,%d1`), o texto sai com a
  paleta %a4 (FONT_DRAW_WORD, a linha branca do menu).  E cada registro é
  escrito nos DOIS bancos (A=%a1 e B=%a3=%a1+0x8000) de uma vez -> por isso a
  tabela de labels nunca flickou.
- `FAST_HUD_LABEL_COUNT_V7 = 53` e o patch 29 do
  `tools/build_training_avalaunch_v11_catalog.py` exige EXATAMENTE 53 linhas na
  tabela (e soma +6 px em x em cada uma).  Contagem hoje:
  G STRAIGHT=9, G UPPER=6, B HEADBUTT=9, STRAIGHT=8, UPPER DASH=9,
  CRAZY BUFFALO=12 -> 53 (espaço não gera registro, mas o x é index*8, então o
  espaço ocupa 8 px visuais).
- Novos rótulos: G.STRAIGHT=10, G.UPPER=7, HEADBUTT=8, STRAIGHT=8,
  UPPER DASH=9, SUPER=5 -> **47 registros** -> 6 sobrando.  DECISÃO: preencher
  os 6 com registros INOFENSIVOS fora da tela (obj x pequeno, y pequeno ->
  screen x negativo, clipado pelo hardware) para manter a tabela com 53
  registros e o payload com o MESMO tamanho.  É isso que preserva
  hook=0x382794 / ROM3=CBD630E9.  Mudar CONTEÚDO (glifos, x, y) é seguro;
  mudar TAMANHO não é.
- A divisa será desenhada por uma rotina NOVA no apêndice
  (`tools/v21_hud_stun.inc`, estilo `gh_v28_painel`, escrevendo nos dois bancos
  com attr próprio) — o apêndice pode crescer à vontade, pois o corpo V9S não
  muda e o hook continua em 0x382794.
- Geometria atual: painel quadriculado = colunas em pitch 32 px de obj 0x058
  (screen 24) até 0x198; 1º grupo de rótulos em obj x 0x066 (screen 38);
  números do 1º grupo em obj x 0x00be (screen 126); 2º grupo em obj x 0x0116
  (screen 214); números do 2º grupo em obj x 0x013e (screen 254); textos das
  barras (medidor/limite e janela) em obj x 0x014e/0x017e (screen 270/318),
  y obj 0x0058; BARRAS DE BOLINHAS em screen x 264..360, y 53..58 (medidor) e
  65..70 (janela).  CONFLITO: "UPPER DASH" (10 chars) vai de screen 214 a 294,
  ou seja ENXERGA dentro das barras.  Por isso o 2º grupo tem de recuar para a
  esquerda quando os nomes encurtarem.
- Tiles de moldura medidos no atlas `v6_gfx_analysis/cps2_tiles.npy` (pen15 =
  transparente):
  * 0xF1A3 = colunas 0-1 sólidas (pen 0) nas 16 linhas -> FIO VERTICAL FINO
  * 0xF1A7 = colunas 14-15 (pen 2/0) -> fio vertical no lado direito
  * 0xF1A0 = colunas 8..15 com dither de 2 linhas (pen 0/2)
  * 0xF1A4 = colunas 4..15 dither idem
  * 0xF1A6 = colunas 0..13 sólidas (pens 0/1/3)
  * 0xF1AA = colunas 0..7 sólidas (pens 1/0)
  * 0xF1E2 = 16x16 cheio, canto superior esquerdo em dither (pens 7/8)
  * 0xF1E3 = cheio com diagonal (pens 6/7)
  * 0xF1F0 = cheio, metade de baixo em dither (pens 1/0)
  * 0xF200 = losango/X com borda (pens 0/4)
  * 0xF270 = xadrez 1 px (o azulejo do painel, pens 0/1)
  * 0xF130 = canto com diagonal
- Paleta: palavra 0x0RGB (bits 11..8 = R, 7..4 = G, 3..0 = B) — a V30 errou ao
  decodificar com R e B trocados.  Linha 09 = #111111 em todas as canetas (é o
  xadrez escuro do painel).  Linha 0C = #999999/#FF0000/#AA0000/#FFFF00/
  #AAAA00/#000088 nas canetas 2..7.  Linha 0E = #FFFFCC/#FFFF99/#FFFF66/
  #FFBB00/#FF8800/#EE5500 nas canetas 2..7 (a rampa quente).

## RESULTADO FINAL (implementado e validado nesta rodada)
- Patch 32 do builder reescreve as 53 linhas de `fast_hud_labels_v7` em coordenadas
  FINAIS (depois dos patches 23/29, que continuam com seus asserts 34 e 53 valendo
  para a tabela velha): G.STRAIGHT(10) G.UPPER(7) HEADBUTT(8) | STRAIGHT(8)
  UPPER DASH(9) SUPER(5) = 47 + 6 espacos (glifo 0x8020, 16x16 todo transparente).
- Ponto = glifo nativo 0x802E (4x2 px, canetas 7 e 9 -- as mesmas das letras).
- Numeros do 2o grupo: `move.w #0x013e` -> `#0x0124` (3x) = screen 254 -> 228.
- Divisa = tile 0xF1A6 (colunas 0..13, canetas 10/13/11/10) em 3 registros, obj x 0x138
  (screen 248..262), y 0x38/0x48/0x58 (screen 40..88), linha de paleta 0x0C
  (#F6CF/#F8DF/#FCFF). Emitida no FIM da fila, dentro de `gh_v21_bars_v21`, porque na
  CPS-2 o registro mais novo e desenhado por cima (antes do underlay o xadrez do topo
  cobriria a divisa). Base fixa do patch 24 (0x007093C8) NAO foi tocada.
- Bancos reais da HUD: 0x709308 e 0x70B308 (distancia 0x2000, nao 0x8000) -- a
  varredura achou as 6 copias do tile da divisa, 3 em cada banco.
- Medicao pixel a pixel (43 fotos): 672/720 px da banda em TODOS os quadros, com
  efeito e com hit -> sem flicker. Labels decodificados da RAM em todo quadro.
- QA: soak p82 bad=0 / 0 resets (medidor 18, janela 103); V8_RENDERED_PIXEL_PROOF_PASS.
- Build: payload 18514 B (+34 no apendice), hook 0x382794 inalterado,
  ROM10 E4BD95FC, ROM3 CBD630E9, ROM4 F7CD4133.
