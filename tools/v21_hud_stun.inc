/* <<<V45TILES BEGIN (gerado por tools/gfx_atlas.py - nao editar a mao)>>> */
.ifndef V45_YEXT
/* V45 - azulejos ASSADOS nas EPROMs graficas (grupo C: 21m/23m/25m/27m). */
/* gerado por tools/gfx_atlas.py -- NAO editar a mao.                    */
/* malha/tracos copiados 1:1 de 0xF270/0xF271/0xF273/0xF2A8: mesma cor,  */
/* zero escrita de paleta.  caneta 15 = vazado, caneta 0 = traco (09).   */

        .equ    V45_YEXT,    0x2000   /* bit13 do y: vale o bit16 do code */
        .equ    V45_PEN,     0x09     /* linha de paleta do painel (09) */

/* segmento 0 de B: 12 tiles (192 px), cod. 0x1c0b4 */
        .equ    V45_B0_CODE, 0xc0b4
        .equ    V45_B0_ATTR, 0x0b09
        .equ    V45_B0_L1,   0xc0b40b09
        .equ    V45_B0_XW,   0xe070
        .equ    V45_B0_XB,   0xe0700000   /* long0 sem o y */
        .equ    V45_B0_NT,   12
/* segmento 1 de B: 6 tiles (96 px), cod. 0x1c094 */
        .equ    V45_B1_CODE, 0xc094
        .equ    V45_B1_ATTR, 0x0509
        .equ    V45_B1_L1,   0xc0940509
        .equ    V45_B1_XW,   0xe130
        .equ    V45_B1_XB,   0xe1300000   /* long0 sem o y */
        .equ    V45_B1_NT,   6
        .equ    V45_BTOT,   18      /* tiles da faixa inteira */
        .equ    V45_BSEG,   2      /* registros por faixa */

/* segmento 0 de H: 15 tiles (240 px), cod. 0x1c0d1 */
        .equ    V45_H0_CODE, 0xc0d1
        .equ    V45_H0_ATTR, 0x0e09
        .equ    V45_H0_L1,   0xc0d10e09
        .equ    V45_H0_XW,   0xe070
        .equ    V45_H0_XB,   0xe0700000   /* long0 sem o y */
        .equ    V45_H0_NT,   15
/* segmento 1 de H: 3 tiles (48 px), cod. 0x1c0c2 */
        .equ    V45_H1_CODE, 0xc0c2
        .equ    V45_H1_ATTR, 0x0209
        .equ    V45_H1_L1,   0xc0c20209
        .equ    V45_H1_XW,   0xe160
        .equ    V45_H1_XB,   0xe1600000   /* long0 sem o y */
        .equ    V45_H1_NT,   3
        .equ    V45_HTOT,   18      /* tiles da faixa inteira */
        .equ    V45_HSEG,   2      /* registros por faixa */

        .equ    V45_VCOL,    0xc120   /* traco vertical, stride 0x10 x6 */
        .equ    V45_VCOLN,   6
        .equ    V45_HNT,     15      /* teto de tiles numa faixa H */
        .equ    V45_V1,      0xc121
        .equ    V45_BLANK,   0xc122
        .equ    V45_MX0,     0x0070   /* obj x do corpo (screen 48) */
        .equ    V45_MY0,     0x0040   /* obj y da 1a fileira (screen 48) */
        .equ    V45_HLTOP,   0x0030   /* obj y do hairline de cima */
        .equ    V45_MRECMAX, 14      /* (2*5 fileiras) + 2 molduras */

/* V47 - rotulos do painel: 1 registro por string (digrafos de 2 letras). */
        .equ    V47_L0_CODE, 0xc06b   /* G.STRAIGHT: 5 azulejos = 80 px */
        .equ    V47_L0_NT,   5
        .equ    V47_L0_XW,   0xe066   /* obj x do 1o caractere */
        .equ    V47_L0_YB,   0x2040   /* obj y | V45_YEXT */
        .equ    V47_L0_L0,   0xe0662040   /* w0|w1 prontos */
        .equ    V47_L0_L1,   0xc06b0400   /* code<<16 | nx=NT-1, linha 0 */
        .equ    V47_L1_CODE, 0xdf08   /* G.UPPER: 4 azulejos = 64 px */
        .equ    V47_L1_NT,   4
        .equ    V47_L1_XW,   0xe066   /* obj x do 1o caractere */
        .equ    V47_L1_YB,   0x204c   /* obj y | V45_YEXT */
        .equ    V47_L1_L0,   0xe066204c   /* w0|w1 prontos */
        .equ    V47_L1_L1,   0xdf080300   /* code<<16 | nx=NT-1, linha 0 */
        .equ    V47_L2_CODE, 0xc131   /* HEADBUTT: 4 azulejos = 64 px */
        .equ    V47_L2_NT,   4
        .equ    V47_L2_XW,   0xe066   /* obj x do 1o caractere */
        .equ    V47_L2_YB,   0x2058   /* obj y | V45_YEXT */
        .equ    V47_L2_L0,   0xe0662058   /* w0|w1 prontos */
        .equ    V47_L2_L1,   0xc1310300   /* code<<16 | nx=NT-1, linha 0 */
        .equ    V47_L3_CODE, 0xc171   /* STRAIGHT: 4 azulejos = 64 px */
        .equ    V47_L3_NT,   4
        .equ    V47_L3_XW,   0xe0ce   /* obj x do 1o caractere */
        .equ    V47_L3_YB,   0x2040   /* obj y | V45_YEXT */
        .equ    V47_L3_L0,   0xe0ce2040   /* w0|w1 prontos */
        .equ    V47_L3_L1,   0xc1710300   /* code<<16 | nx=NT-1, linha 0 */
        .equ    V47_L4_CODE, 0xc161   /* UPPER DASH: 5 azulejos = 80 px */
        .equ    V47_L4_NT,   5
        .equ    V47_L4_XW,   0xe0ce   /* obj x do 1o caractere */
        .equ    V47_L4_YB,   0x204c   /* obj y | V45_YEXT */
        .equ    V47_L4_L0,   0xe0ce204c   /* w0|w1 prontos */
        .equ    V47_L4_L1,   0xc1610400   /* code<<16 | nx=NT-1, linha 0 */
        .equ    V47_L5_CODE, 0xc141   /* SUPER: 3 azulejos = 48 px */
        .equ    V47_L5_NT,   3
        .equ    V47_L5_XW,   0xe0ce   /* obj x do 1o caractere */
        .equ    V47_L5_YB,   0x2058   /* obj y | V45_YEXT */
        .equ    V47_L5_L0,   0xe0ce2058   /* w0|w1 prontos */
        .equ    V47_L5_L1,   0xc1410200   /* code<<16 | nx=NT-1, linha 0 */

/* V47 - barras: V47_D<caneta> = cadeia de 6 azulejos de 2 bolinhas;
           V47_DH<caneta> = azulejo de 1 bolinha (rabo impar). */
        .equ    V47_D04,     0xc07a   /* cadeia de 6 pares */
        .equ    V47_DH04,    0xc123   /* bolinha na metade esquerda */
        .equ    V47_D06,     0xdef7   /* cadeia de 6 pares */
        .equ    V47_DH06,    0xc151   /* bolinha na metade esquerda */
        .equ    V47_D0A,     0xdf01   /* cadeia de 6 pares */
        .equ    V47_DH0A,    0xc152   /* bolinha na metade esquerda */
        .equ    V47_D0C,     0xc0a5   /* cadeia de 6 pares */
        .equ    V47_DH0C,    0xc153   /* bolinha na metade esquerda */
        .equ    V47_DCHAIN,  6
        .equ    V47_B0_CODE,  0xc07a   /* balde 0: caneta 4, linha 0x00 */
        .equ    V47_B0_HALF,  0xc123
        .equ    V47_B0_LINE,  0x00
        .equ    V47_B1_CODE,  0xdef7   /* balde 1: caneta 6, linha 0x0c */
        .equ    V47_B1_HALF,  0xc151
        .equ    V47_B1_LINE,  0x0c
        .equ    V47_B2_CODE,  0xdf01   /* balde 2: caneta 10, linha 0x0c */
        .equ    V47_B2_HALF,  0xc152
        .equ    V47_B2_LINE,  0x0c
        .equ    V47_B3_CODE,  0xdf01   /* balde 3: caneta 10, linha 0x0e */
        .equ    V47_B3_HALF,  0xc152
        .equ    V47_B3_LINE,  0x0e
        .equ    V47_B4_CODE,  0xdef7   /* balde 4: caneta 6, linha 0x0e */
        .equ    V47_B4_HALF,  0xc151
        .equ    V47_B4_LINE,  0x0e
        .equ    V47_B5_CODE,  0xc0a5   /* balde 5: caneta 12, linha 0x0c */
        .equ    V47_B5_HALF,  0xc153
        .equ    V47_B5_LINE,  0x0c

/* V51 - numeros de carga para a camada de scroll (SC2): 1 celula por valor. */
        .equ    V51_VALBASE, 0xc085   /* cadeia contigua: 2 4 6 8 10 12 */
        .equ    V51_VALN,    6
.endif
/* <<<V45TILES END>>> */

/* ===========================================================================
 * V21 - PAINEL CONDENSADO NO LADO DO P1 + DUAS BARRAS FINAS SO DO BONECO
 * ---------------------------------------------------------------------------
 * Motivo da reescrita (palavras do usuario depois de testar a V20):
 *   "essas duas tarjas pretas enormes que cobrem os personagem como vou jogar
 *    com isso na frente"; "essa que voce inventou com blocos isso nao existe";
 *   "esses blocos laranjas parece do Tetris"; "esses tiles provavelmente sao do
 *   lua e nao do jogo, use uma referencia do jogo, pode ser parecido com a
 *   barra de life mas deixe mais fino"; "que merda sao aqueles textos em preto";
 *   "preciso do HUD somente dos golpes especiais do personagem 1 e a barra de
 *   stun (os dois medidores) do personagem 2"; "tente condensar o painel HUD do
 *   boxer pra ocupar o lado do p1".
 *
 * O que a sonda mediu nesta rodada (reversal_impl/V20_NOTAS.md, bloco 18/19):
 *   - tile 0xF270 (O MESMO que forma a caixa do painel) nao e um quadrado: com
 *     qualquer paleta ele pinta uma BANDA de 16x8 px = metade da altura, com a
 *     translucencia do proprio painel.  O 0xF25C da V20 era quadrado cheio de
 *     16x16 -> dois deles por lado viraram a tarja que tapava os lutadores.
 *   - paletas medidas no tile 0xF270 por diferenca de pixel:
 *       0x0000 -> (255,34,68)   0x0007 -> (85,136,204)   0x0009/0x1109 -> a
 *       banda escura translucida que ja e a do painel.
 *   - as etiquetas pretas da V20 sairam pretas porque foram desenhadas com
 *     %a4 = 0x1109 (paleta da caixa).  Na V21 nao ha etiqueta nenhuma: o que ha
 *     e o numero "medidor/limite" na terceira linha, escrito por emit_char com
 *     a paleta que o chamador ja traz em %a4 (a mesma dos numeros do painel).
 *
 * A maquina de stun real do jogo (desmontada do chip, 0x007F0AC..0x007F25C):
 *   0x007F1B6  move.w $5c(a6),d0 / add.w $2(a0),d0 / move.w d0,$5c(a6)
 *              -> +0x5C acumula o golpe e e a "janela" (0x7F1AE soma o mesmo
 *                 valor na copia global; 0x77EDC faz subq #1 por quadro).
 *   0x007F1EE  add.w d0,$5e(a6)
 *              -> +0x5E e o MEDIDOR de stun.
 *   0x007F1F2  lea $7f1c6(pc),a0 / move.b $2b1(a6),d0 / move.w (a0,d0.w),d0
 *   0x007F200  move.w $5e(a6),d1 / cmp.w d0,d1 / bcs (continua)
 *              -> dizzy quando MEDIDOR >= tabela[+0x2B1].  A tabela lida do
 *                 proprio chip e  {30, 34, 35, 35, ...}  - exatamente o "34" da
 *                 referencia do POF: 34 e o limite do SEGUNDO dizzy (o jogo
 *                 avanca o indice de 2 em 2 em 0x007F20A e mascara com 0x1E).
 *   0x0077EDC  subq.w #1,$5c(a6) ... clr.w $5e(a6)
 *              -> quando a janela zera, o medidor zera junto.
 *   Medidas em luta real (sonda 33, Boxer vs Boxer, 66 socos): medidor pico 29,
 *   janela pico 116 quadros.
 *
 * Escala escolhida: 12 pastilhas com PASSO DE 8 px (tile de 16 px, entao cada
 * pastilha nova avanca 8 px e a borda direita da barra fica quantizada em 8 px).
 * Trilha = screen x 264..359, altura 8 px, sem nenhuma caixa opaca.
 *
 * Registradores (medido em emit_char): emit_char consome %d0 (x, avanca +8),
 * %d1 (y, preserva), %d2 (glifo, poe 0x8000 sozinho), %d3 e %a4 (arranho) e
 * avanca %a1.  %a1 e %a3 NAO sao salvos aqui: %a1 e o cursor da lista, que o
 * chamador precisa ver avancado para o clear_overlay_tail fechar no lugar.
 * ==========================================================================*/
        .align 2

/* Sombras do boneco.  O gate de STUN=nunca limpa +0x5C/+0x5E todo quadro, entao
 * a barra precisa de um lugar proprio.  GH_LIVE e uma word em 0xFF301A..0xFF301B
 * e GH_BUF comeca em 0xFF3020: os bytes 0xFF301C..0xFF301F estao livres. */
        .equ GH20_P2M,      0x00ff301c   /* byte: medidor de stun do P2 */
        .equ GH20_P2L,      0x00ff301d   /* byte: janela ("link") do P2 */
        .equ GH20_P2_PREV,  0x00ff301e   /* byte: ultimo estado do P2 visto */
        .equ V20_P2_ST,     0x00ff8851   /* byte: estado do objeto do P2 (0x0E/0x14 = hit) */
        .equ GH20_DBG_HIT,  0x00ff301f   /* arranho: golpes vistos pela sombra */

/* Campos nativos da vitima.  A base do objeto do P2 e 0xFF884E (o gate compara
 * %a6 com 0xffff884e), entao +0x5C = 0xFF88AA e +0x5E = 0xFF88AC, ambos words.
 * Os bytes baixos sao os unicos que o jogo usa ate o dizzy (limite 30..35,
 * janela medida em 116), entao ler o byte baixo basta e e o que a V20 ja fazia. */
        .equ V21_P2_METER,  0x00ff88ad   /* byte baixo de +0x5E (medidor) */
        .equ V21_P2_LINK,   0x00ff88ab   /* byte baixo de +0x5C (janela) */
        .equ V21_P2_STEP,   0x00ff8aff   /* +0x2B1: indice da tabela de limites */
        .equ V21_LIMITAB,   0x0007f1c6   /* a tabela do chip: 30, 34, 35, 35... */
        .equ V21_POOL_FULL, 128          /* escala da janela (pico medido 116) */
        .equ V21_HIT_POOL,  48           /* sombra: janela ganha por golpe */
        .equ V21_HIT_METER, 4            /* sombra: medidor ganha por golpe */

/* Geometria em coordenada de OBJETO (tela = obj - 64 no x, obj - 16 no y).
 * O painel condensado termina em screen 263 (numero da coluna B em obj 0x138),
 * entao a trilha comeca em obj 0x148 = screen 264. */
/* V25 = V22 + UM unico cambio cirurgico pedido pelo usuario: o azulejo do
 * recheio da barra.  A sonda 76/77 leu a tabela de objetos viva e mostrou que a
 * BARRA DE VIDA nativa e desenhada com o code 0xE7A4 (9 azulejos de 16 px em
 * pitch de 16, screen x 32..175, y 20, attr 0x000C) - um retangulo 100% solido.
 * O 0xF264 da V22 era o glifo listrado que parecia fileira de "1".  Nada mais
 * foi mexido: trilha, cores, painel, texto e geometria continuam da V22, com os
 * valores conferidos registro por registro no dump da sonda 78.
 * (attr: bits 0-4 = indice de caneta da paleta; bit 8 = nx de BLOCO, bit 12 = ny
 *  de BLOCO - nao e translucencia.  Ver V20_NOTAS bloco 25.) */
        .equ V21_TILE,      0xe7a4       /* recheio: o MESMO azulejo da barra de vida/HP (solido, com o degrade do proprio medidor do jogo) */
        .equ V21_TILE_OFF,  0xf270       /* trilha vazia: igual a V22 */
        .equ V21_ATTR_OFF,  0x0009       /* trilha: igual a V22 (lido na tabela viva: w3=0x0009) */
/* V30 - RAMPA DE COR ESTILO POF.  Pedido: "uma barra que comeca verde e depois
 * fica amarelo, laranja e quando ta prestes a estourar, faltando pouco para o
 * limite (34), ela fica vermelha e zera, igual no script lua do POF".
 *   Verdade do script (pof-ssf2xj/lua/pof-ssf2x-training2020.lua, diz_col,
 * linhas 501..545): SEIS baldes de valor*6/limite com as cores
 *   (0,255,93) (84,255,0) (174,255,0) (250,255,0) (255,84,0) (255,0,38).
 *   A cor e do MEDIDOR inteiro (nao e degradne por posicao) e a barra zera
 *   junto com o medidor quando a janela expira - que ja e o que o jogo faz.
 *   No nosso HUD a cor vem das BOLINHAS que o usuario mapeou (possibilidade 4,
 *   linhas F080..F0A0): 0xF08A..0xF08F sao exatamente seis azulejos consecutivos
 *   de CANETA UNICA (2,3,4,5,6,7), cada um com um quadrado de 8x6 px dentro da
 *   celula de 16x16.  Com o passo de 8 px que a barra ja usa, as bolinhas ficam
 *   encostadas e viram uma faixa continua de 6 px de altura - POF-like.
 *   Como cada caneta e uma cor da rampa, basta UMA linha de paleta e o tile do
 *   balde: tile = V30_TILE0 + balde, atributo = linha nossa.
 *   A sonda 95 fechou as duas duvidas que faltavam:
 *     - objeto(cor=c) usa a LINHA c da paleta (pintar a linha 0 deixou a barra
 *       do medidor preta e a linha 9 deixou o painel);
 *     - as linhas 0..63 ficaram com a nossa sentinela ate o fim do quadro, ou
 *       seja, ninguem reescreve a paleta depois da nossa passada no HUD.
 *   As linhas 0x16/0x17 sao as usadas pelas barras.  A mesma passada pinta as
 *   linhas 0x12..0x15 e 0x1E/0x1F com cores exclusivas SO PARA MEDIR no video se
 *   alguma delas pertence a algum grafico do jogo (colateral); depois de
 *   escolhida a linha mais limpa esse trecho sai. */
        .equ V30_TILE0,     0xf08a       /* bolinha do balde 0 (caneta 2) */
        .equ V30_RAMPC,     6            /* baldes da rampa, igual ao POF */
        .equ V30_PAL_M,     0x0000       /* linha da paleta do medidor (nossa) */
        .equ V30_PAL_L,     0x0007       /* linha da paleta do cronometro (nossa) */
        .equ V21_ATTR_M,    V30_PAL_M    /* medidor: linha nossa (era 0x0000) */
        .equ V21_ATTR_L,    V30_PAL_L    /* cronometro: linha nossa (era 0x0007) */
        .equ V21_X,         0x0148       /* screen 264 (igual a V22) */
        .equ V21_Y_M,       0x0040       /* screen 48  (barra do medidor; igual a V22) */
        .equ V21_Y_L,       0x004c       /* screen 60  (barra do cronometro; igual a V22) */
        .equ V21_Y_T,       0x0058       /* screen 72  (linha dos numeros; igual a V22) */
        .equ V21_SEG,       12           /* pastilhas por barra (passo de 8 px) */
        /* V27 (marcacao verde do usuario): todo o texto do painel vai 6 px para a
         * direita, comecando em screen ~38 em vez de 32.  As BARRAS ficam onde
         * estao (V21_X nao muda); apenas os numeros ganham a propria constante. */
        .equ V21_TXT_M,     0x014e       /* V21_X + 6: numero "medidor/limite" */
        .equ V21_TXT_WIN,   0x017e       /* numero da janela: 0x0178 + 6 */
/* ---------------------------------------------------------------------------
 * V33 - DIVISA = UMA LINHA FINA DE 1 PIXEL, PRETA, do jeito que ele pediu:
 *   "nao foi essa faixa preta enorme, foi so uma linha fina ... quero algo muito
 *    discreto de verdade" / "continua um vazado em preto e transparente e com
 *    uma linha solida como divisorias".
 * ERRO DA V32 EXPLICADO (medicao, nao chute): as pecas da linha F1E0/F1F0 que
 * ele marcou sao blocos de 16x16 SEM nenhum pixel transparente --
 *   0xF1E0 perfil de colunas = 16/16 em todas as 16 colunas; 0xF1F0 idem.
 * Tile de objeto na CPS-2 nao recorta: por mais fina que a "linha" pareca na
 * folha do navegador, o azulejo inteiro tem 16 px de largura, entao empilhar 3
 * deles deu 16 x 48 px de preto = o tarugo que ele viu.  A folha dele mostra a
 * linha com 1 px de largura real (medido no print: 5 px de navegador para cada
 * px de azulejo) -- essa linha mora em OUTRO azulejo, e foi ai que a V32 errou.
 * Varredura da folha de UI (0xF000..0x0FFF..0xF300) atras de azulejos cuja
 * pintura seja SOMENTE colunas cheias, sem pixel nenhum fora delas:
 *   0xF2A8 = EXATAMENTE 1 coluna cheia (coluna 0), caneta 0, 16 px de altura;
 *   0xF2AB / 0xF1A3 = 2 colunas (caneta 0 / caneta 10);  0xF2A7 = 3 colunas.
 * Ficou 0xF2A8, a mais discreta possivel: 1 px de traco.  Caneta 0 = a MESMA
 * caneta do quadriculado do painel (0xF270), na MESMA linha 09 (#111111 medida
 * no pc2.log da V30), entao a linha nao introduz cor nenhuma: e o preto do
 * padrao, so que solido onde o padrao e 50% vazado.  Zero escrita de paleta.
 * Posicao: screen x 254 (obj x 0x13E), y 40..87 em 3 tiles -- no meio do buraco
 * entre os numeros do 2o grupo (param em 244) e as barras (comecam em 264).
 * -------------------------------------------------------------------------*/
        .equ V33_DIV_X,     0x013e       /* screen x 254 (1 px de traco) */
        .equ V33_DIV_Y,     0x0038       /* screen y 40 (3 tiles de 16 px = 40..87) */
        .equ V33_DIV_TILE,  0xf2a8       /* hairline: 1 coluna cheia, caneta 0 */
        .equ V33_DIV_ATTR,  0x0009       /* 16x16, linha 09 = preto do painel */
/* V40c - WREC2: grava o registro [x,y,code,attr] em DOIS move.l com
 * auto-incremento em vez de quatro move.w, e sem jsr/rts.  Mesma ideia do
 * WREC de v37_boxes.inc, com os registradores deste arquivo: %d0=x, %d1=y,
 * %d2=code, %a4=attr, %a1=cursor, %d3=arranho (ja era destruido por
 * .gh_v21_solid, entao nenhum chamador depende dele).  Com GH_V40_MIR != 0
 * cai no caminho velho, que espelha os dois bancos.
 * Custo: ~64 ciclos por registro, contra ~124 (com jsr+rts, ~170). */
/* WREC2 usa o caminho rapido SEMPRE.  Com GH_V40_MIR != 0 o espelho do painel
 * fica so nos pontos que ainda chamam .gh_v21_solid (e um knob de experiencia,
 * nao de entrega - MIR=0 e o valor definitivo desde a V40a). */
        .ifndef GH_V40_PCUT
        .equ    GH_V40_PCUT,    0
        .endif
/* V40n - GH_V40_PCUT: teto EXPERIMENTAL, em registros, para os nossos
 * emissores do painel (WREC2 e .gh_v21_solid).  0 = comportamento normal
 * (teto em OBJ_END).  Serve para medir quanto cada fatia do painel custa:
 * com PCUT=N o cursor e barrado no registro N e o PREV cai junto.
 * O tamano da instrucao nao muda (imediato longo nos dois casos), entao
 * nenhum endereco de hook se move. */
.macro  WREC2
        .if GH_V40_PCUT
        cmpa.l  #(OBJ_FIRST + 8 * GH_V40_PCUT),%a1
        .else
        cmpa.l  #OBJ_END,%a1
        .endif
        bcc.s   wf\@
        move.l  %d0,%d3
        swap    %d3                      /* x para a metade alta              */
        ori.l   #0xe0000000,%d3          /* prioridade 7                      */
        move.w  %d1,%d3                  /* y na metade baixa                 */
        move.l  %d3,(%a1)+
        move.l  %d2,%d3
        swap    %d3
        move.w  %a4,%d3                  /* attr                              */
        move.l  %d3,(%a1)+
wf\@:
.endm

/* V44 - WREC2M: mesmo corpo do WREC2, mas grava o registro no banco apontado por
 * %a1 E no banco apontado por %a3 (= %a1 + 0x8000).  Motivo medido: o jogo troca o
 * banco de objetos exibido na IRQ (comentario nativo em emit_char, linha 271 do
 * .s: "The game swaps object banks during IRQ; keep the overlay in both"), entao
 * qualquer coisa escrita num banco sò aparece em alguns quadros.  A sonda
 * reversal_impl/mame_v44_mprobe.lua mediu o fundo do menu presente no banco
 * espelhado em 0 de 240 quadros (menuEmB=0), enquanto o painel -- que ja espelha --
 * nunca flickou.  Custo: +2 move.l e +1 addq por registro (~26 ciclos), so com o
 * menu aberto.  %a3 precisa ser inicializado pelo chamador. */
.macro  WREC2M
        .if GH_V40_PCUT
        cmpa.l  #(OBJ_FIRST + 8 * GH_V40_PCUT),%a1
        .else
        cmpa.l  #OBJ_END,%a1
        .endif
        bcc.s   wg\@
        move.l  %d0,%d3
        swap    %d3                      /* x para a metade alta              */
        ori.l   #0xe0000000,%d3          /* prioridade 7                      */
        move.w  %d1,%d3                  /* y na metade baixa                 */
        move.l  %d3,(%a1)
        move.l  %d3,(%a3)                /* V44: espelho no outro banco        */
        move.l  %d2,%d3
        swap    %d3
        move.w  %a4,%d3                  /* attr                              */
        move.l  %d3,4(%a1)
        move.l  %d3,4(%a3)
        addq.l  #8,%a1
        addq.l  #8,%a3
wg\@:
.endm


/* ---------------------------------------------------------------------------
 * V47 - PAINEL ASSADO (GH_V47_BAKED).  Mesma linha das V45/V46: em vez de um
 * registro por azulejo, um registro por FAIXA de azulejos contiguos (nx).  O
 * custo em ciclo de CPU de uma passada do painel cai porque o numero de
 * registros cai junto, e o tetos do pool (OBJ_END / GH_V38_LIM) deixam folga
 * para as caixas.  Prova de que o desenho e IDENTICO ao caminho atual, pixel a
 * pixel, em tools/v47_proof.py (rABn: 6 cadeias, 0 px; barras: canetas
 * {4,6,10,12} x k=0..12, 0 px).  Nada aqui grava paleta.
 *
 * Ganhos medidos/alvo (PREV = registros do painel por quadro):
 *   etiquetas .s        53 ->  6   (digrafos: 2 letras por azulejo)
 *   barras            24 ->  2-4   (cadeia de %d pares + rabo impar)
 *   divisoria          3 ->   1    (VCOL com ny=2)
 *   gh_v28_painel     12 ->   6    (BODY limpo + pares nativos 0xF270/71)
 * -------------------------------------------------------------------------*/
        .equ    GH_V47_BAKED,   1       /* 0 = motor velho da V46 (controle) */
        .equ    GH_V28_RECS,    6       /* registros de gh_v28_painel (12 no motor velho) */

/* Balde -> (codigo da cadeia de pares, linha de paleta, azulejo do rabo).
 * Vem do mesmo par (caneta,linha) medido em GH_V30_TAB; os codigos nascem do
 * atlas (tools/gfx_atlas.py, bloco splicado acima). */
GH_V47_TAB:
        .word   V47_B0_CODE, V47_B0_LINE, V47_B0_HALF
        .word   V47_B1_CODE, V47_B1_LINE, V47_B1_HALF
        .word   V47_B2_CODE, V47_B2_LINE, V47_B2_HALF
        .word   V47_B3_CODE, V47_B3_LINE, V47_B3_HALF
        .word   V47_B4_CODE, V47_B4_LINE, V47_B4_HALF
        .word   V47_B5_CODE, V47_B5_LINE, V47_B5_HALF
        .align  2

/* Uma barra ASSADA: %d4 = valor, %d5 = limite (>0), %d7 = x da trilha (V21_X),
 * %d1 = y.  k = valor*12/limite pastilhas;  pares = k/2 azulejos de duas
 * bolinhas viram UM registro (nx = pares-1) e, se k for impar, mais um registro
 * com a bolinha da metade esquerda.  A trilha vazia nao e desenhada: o fundo do
 * painel ja e o mesmo xadrez 0xF270 na mesma linha de paleta (09), entao aquelas
 * 12 pastilhas eram repaint de background.  A posicao sai identica porque a
 * bolinha nativa mora nas colunas 4..11 do azulejo e a assada nas 0..7 e
 * 8..15: basta comecar a faixa em x = V21_X+4.  Prova: tools/v47_proof.py.
 * WREC2 usa %d3 como arranho (medido no macro), entao a linha de paleta mora em
 * %a0 durante toda a rotina. */
.gh_v47_bar:
        move.l  %d4,%d0
        mulu.w  #V21_SEG,%d0
        divu.w  %d5,%d0
        move.w  %d0,%d6                 /* k = valor*12/limite          */
        cmpi.w  #V21_SEG,%d6
        bcs.s   .gh_v47_k_ok
        moveq   #V21_SEG,%d6            /* valor >= limite: barra cheia */
.gh_v47_k_ok:
        move.l  %d4,%d0
        mulu.w  #V30_RAMPC,%d0
        divu.w  %d5,%d0
        move.w  %d0,%d4                 /* balde = valor*6/limite       */
        cmpi.w  #V30_RAMPC-1,%d4
        bcs.s   .gh_v47_b_ok
        moveq   #V30_RAMPC-1,%d4
.gh_v47_b_ok:
        tst.w   %d6
        beq.w   .gh_v47_b_ret           /* nada aceso: so o xadrez do fundo */
        ori.w   #V45_YEXT,%d1           /* bolso >= 0x10000: bit16 via y  */
        moveq   #0,%d0
        move.w  %d4,%d0                 /* balde                        */
        add.l   %d0,%d0
        move.l  %d0,%d2
        add.l   %d0,%d0                 /* *4                           */
        add.l   %d2,%d0                 /* *6 = stride da tabela        */
        lea     GH_V47_TAB,%a2
        adda.l  %d0,%a2
        movea.l %a2,%a0                 /* %a0 survive ao WREC2         */
        move.w  (%a0),%d5               /* codigo da cadeia de pares    */
        move.w  4(%a0),%d4              /* azulejo do rabo impar        */
        move.l  %d7,%a2                 /* x = V21_X + 4 (coluna 0 da   */
        addq.l  #4,%a2                  /*V47: addi.n nao aceita %aN     */
        move.w  %d6,%d0
        lsr.w   #1,%d0                  /* pares                        */
        beq.s   .gh_v47_b_tail
        move.l  %d0,%d2
        subq.l  #1,%d2
        lsl.l   #8,%d2                  /* nx = pares-1                 */
        move.w  2(%a0),%d3              /* linha (d3 so e arranho DENTRO */
        andi.l  #0xff,%d3               /*  do WREC2; aqui ainda e meu)  */
        or.l    %d3,%d2
        movea.l %d2,%a4                 /* attr = nx<<8 | linha         */
        move.l  %a2,%d0                 /* x                            */
        move.l  %d5,%d2                 /* code                         */
        WREC2
        move.l  %d6,%d2
        lsr.l   #1,%d2
        lsl.l   #4,%d2                  /* pares*16                     */
        add.l   %d2,%a2
.gh_v47_b_tail:
        btst    #0,%d6                  /* k impar -> uma bolinha so    */
        beq.s   .gh_v47_b_ret
        move.w  2(%a0),%a4              /* attr = linha (nx=0, ny=0)    */
        move.l  %a2,%d0
        move.l  %d4,%d2
        WREC2
.gh_v47_b_ret:
        rts

/* ---------------------------------------------------------------------------
 * 1) STUN = NUNCA com barra viva.  Substitui o corpo de .stun_never dentro de
 *    training_stun_gate (0x380BB2), onde %a6 e a vitima e %a5 a base global.
 *    O corpo nativo tem 18 bytes; jmp (6) + 6 nop (12) mantem o tamanho, entao
 *    nenhum dos enderecos fixos de hook se move.
 * --------------------------------------------------------------------------*/
gh_v20_stun_never_v20:
        movem.l %d0-%d2,-(%sp)
        clr.w   0x005c(%a6)
        clr.w   0x005e(%a6)
        clr.w   -22294(%a5)
        clr.w   -22292(%a5)
        movem.l (%sp)+,%d0-%d2
        rts

/* ---------------------------------------------------------------------------
 * 2) Uma passada por VBlank (chamada por gh_v18_tick_v18, ghost_v18.inc:129).
 *    Modo normal: a sombra e apenas copia do campo vivo, para a barra ler um
 *    lugar so.  Modo STUN=NUNCA: o campo vivo esta zerado por definicao, entao
 *    a sombra refaz a maquina do jogo - cada golpe soma +4 no medidor e +48 na
 *    janela, a janela perde 1 por quadro e, quando ela acaba, o medidor zera
 *    (mesma regra da instrucao em 0x0077EE8).
 * --------------------------------------------------------------------------*/
gh_v20_decay_v20:
        movem.l %d0-%d1,-(%sp)
        /* V25: o jsr gh_v23_pal da V24 foi REMOVIDO aqui.  A pedido do usuario a
         * rotina de paleta por quadro nao roda mais: nenhuma linha de paleta e
         * regravada, o HUD esta de volta exatamente como na V22 (linha 0x0008 do
         * proprio jogo para o texto e as linhas/attrs nativos das barras).  A
         * rotina gh_v23_pal continua no arquivo, mas nao e mais chamada. */
        cmpi.w  #0x000a,0x00ff8008
        beq.w   .gh_v20_decay_in
        clr.b   GH20_P2M
        clr.b   GH20_P2L
        bra.w   .gh_v20_decay_out
.gh_v20_decay_in:
        cmpi.b  #1,DIZZY_MODE
        bne.w   .gh_v20_decay_live
        /* ---- STUN = NUNCA: sombra ---- */
        moveq   #0,%d0
        move.b  V20_P2_ST,%d0
        moveq   #0,%d1
        move.b  GH20_P2_PREV,%d1
        cmp.b   %d1,%d0
        beq.w   .gh_v20_decay_step
        move.b  %d0,GH20_P2_PREV
        cmpi.b  #0x0e,%d0
        beq.w   .gh_v20_decay_hit
        cmpi.b  #0x14,%d0
        bne.w   .gh_v20_decay_step
.gh_v20_decay_hit:
        addq.b  #1,GH20_DBG_HIT
        move.b  GH20_P2M,%d1
        add.b   #V21_HIT_METER,%d1
        bcc.w   .gh_v20_decay_hit_m
        move.b  #0xff,%d1
.gh_v20_decay_hit_m:
        move.b  %d1,GH20_P2M
        move.b  GH20_P2L,%d1
        add.b   #V21_HIT_POOL,%d1
        bcc.w   .gh_v20_decay_hit_l
        move.b  #0xff,%d1
.gh_v20_decay_hit_l:
        move.b  %d1,GH20_P2L
        bra.w   .gh_v20_decay_out
.gh_v20_decay_step:
        tst.b   GH20_P2L
        beq.w   .gh_v20_decay_drop
        subq.b  #1,GH20_P2L
        bra.w   .gh_v20_decay_out
.gh_v20_decay_drop:
        clr.b   GH20_P2M
        bra.w   .gh_v20_decay_out
        /* ---- modo normal: copia o campo vivo ---- */
.gh_v20_decay_live:
        moveq   #0,%d0
        move.b  V21_P2_METER,%d0
        move.b  %d0,GH20_P2M
        moveq   #0,%d0
        move.b  V21_P2_LINK,%d0
        move.b  %d0,GH20_P2L
        move.b  V20_P2_ST,GH20_P2_PREV
.gh_v20_decay_out:
        movem.l (%sp)+,%d0-%d1
        rts

/* ---------------------------------------------------------------------------
 * 3) As duas barras do boneco.  jsr no fim de draw_boxer_hud_fast_v7, depois
 *    dos seis numeros: %a1 ja e o cursor e %a4 ja traz a paleta dos digitos.
 *    Nada do P1 e desenhado (pedido explicito) e nada aqui cobre os lutadores:
 *    sao 8 px de altura na faixa do proprio HUD.
 * --------------------------------------------------------------------------*/
/* V40j - knob do guarda do painel e sombra da assinatura.  Vem antes do
 * primeiro uso: GAS nao aceita simbolico nao resolvido dentro de .if. */
        .ifndef GH_V40_PG
        .equ    GH_V40_PG,      0
        .endif
        .equ    GH_V40_SIGB,    0x00ff7a00  /* V49: 0..f assinatura, 10 tick, 14 cursor de ENTRADA,
                                             * 18 cursor de SAIDA do painel, 1c rastro da cauda.  A
                                             * janela he a 0xFF7A00..0xFF7A1F, medida LIVRE pela
                                             * sonda reversal_impl/mame_v49_ram.lua (870 quadros de
                                             * luta com HUD+HITBOX).  Antes ficava em 0xFF7F60 --
                                             * que he FONT_GREEN_BACKUP (32 bytes) no fonte mestre:
                                             * a sombra da V40j pisava no backup da fonte verde, o
                                             * que sozinho ja bastava para o guarda nao funcionar. */

gh_v21_bars_v21:
        movem.l %d0-%d7/%a0/%a2/%a4-%a6,-(%sp)
        /* O laco das barras troca %a4 (paleta da trilha / do cheio).  A pilha
         * guarda a paleta que o chamador trouxe - a mesma dos numeros do painel
         * - para os textos da terceira linha nao sairem preto sobre preto, que
         * foi exatamente o defeito que o usuario marcou em vermelho no print. */
        move.w  %a4,-(%sp)
        cmpi.w  #0x000a,0x00ff8008
        bne.w   .gh_v21_out_pop
        .if GH_V40_PG
        jsr     gh_v40_sig
        bne.s   .gh_v40_bars_go
        movea.l GH_V40_SIGB+20,%a1
        bra.w   .gh_v21_out_pop
.gh_v40_bars_go:
        .endif
        /* V30: nenhuma escrita de paleta aqui.  O jogo reescreve as 32 linhas de
         * objeto depois deste hook, entao a cor nao chegava na tela; quem escolhe
         * as cores e gh_v30_scan, chamado no VBlank (ver fim deste arquivo). */
        /* medidor: valor na sombra, limite na tabela do chip */
        moveq   #0,%d4
        move.b  GH20_P2M,%d4
        jsr     .gh_v21_limit
        move.l  #V21_ATTR_M,%d6
        move.l  #V21_X,%d7
        move.w  #V21_Y_M,%d1
        .if GH_V47_BAKED
        jsr     .gh_v47_bar             /* V47: faixa de bolinhas assadas */
        .else
        jsr     .gh_v21_bar
        .endif
        /* janela: escala fixa de 128 quadros */
        moveq   #0,%d4
        move.b  GH20_P2L,%d4
        move.l  #V21_POOL_FULL,%d5
        move.l  #V21_ATTR_L,%d6
        move.l  #V21_X,%d7
        move.w  #V21_Y_L,%d1
        .if GH_V47_BAKED
        jsr     .gh_v47_bar
        .else
        jsr     .gh_v21_bar
        .endif
        /* terceira linha: "medidor/limite" e, mais a direita, a janela */
        move.w  (%sp),%a4               /* PEEK: a saida .gh_v21_out_pop e quem devolve os 2 bytes.
                                             * Na V21 isto estava como (%sp)+ e a saida ainda fazia
                                             * addq.l #2,%sp: dois pops para um push, o rts voltava 2
                                             * bytes adiantado e o jogo travava/resetava na placa. */
        moveq   #0,%d4
        move.b  GH20_P2M,%d4
        move.w  #V21_TXT_M,%d0
        move.w  #V21_Y_T,%d1
        jsr     .gh_v21_num
        moveq   #0x2f,%d2               /* '/' com a paleta da fonte */
        jsr     emit_char
        jsr     .gh_v21_limit
        moveq   #0,%d4
        move.w  %d5,%d4
        jsr     .gh_v21_num
        moveq   #0,%d4
        move.b  GH20_P2L,%d4
        cmpi.w  #99,%d4
        bcs.w   .gh_v21_win
        moveq   #99,%d4
.gh_v21_win:
        move.w  #V21_TXT_WIN,%d0
        move.w  #V21_Y_T,%d1
        jsr     .gh_v21_num
        /* V33 - DIVISA HUD|STUN = hairline de 1 px (0xF2A8) em preto do painel
         * (linha 09, caneta 0 = a mesma do quadriculado).  Tres registros de
         * 16 px de altura empilhados = 48 px de traco continuo, y 40..87.
         * Vai para a fila por ultimo de proposito: na CPS-2 o registro mais novo
         * da lista e desenhado por cima (medido na V31: os 672 px da divisa
         * apareceram inteiros sobre o quadriculado), entao se saidisse em
         * gh_v28_painel (antes do underlay) o xadrez do topo a cobriria.  Usado
         * %d5 como contador porque .gh_v21_solid rouba %d3 como scratch. */
        .if GH_V47_BAKED
        /* V47: a MESMA traco vertical 0xF2A8 virou cadeia de stride 0x10 no
         * bolso (V45_VCOL), entao ny=2 no atributo empilha 3 azulejos = os 48 px
         * da divisoria em UM registro (eram 3). */
        movea.w #(0x2000 + (V33_DIV_ATTR & 0xff)),%a4   /* | e comentario */
        move.l  #V33_DIV_X,%d0
        move.w  #(V33_DIV_Y + V45_YEXT),%d1
        move.l  #V45_VCOL,%d2
        WREC2
        .else
        movea.w #V33_DIV_ATTR,%a4       /* linha 09 = preto, sem gravar paleta */
        move.l  #V33_DIV_X,%d0
        move.w  #V33_DIV_Y,%d1
        move.l  #V33_DIV_TILE,%d2
        moveq   #2,%d5
.gh_v33_divisa:
        WREC2
        addi.w  #16,%d1
        dbra    %d5,.gh_v33_divisa
        .endif
        .if GH_V40_PG
        move.l  %a1,GH_V40_SIGB+20
        .endif
.gh_v21_out_pop:
        addq.l  #2,%sp                  /* desempatilha a paleta guardada */
.gh_v21_out:
        movem.l (%sp)+,%d0-%d7/%a0/%a2/%a4-%a6
        rts

/* Limite atual do dizzy, lido da tabela do proprio jogo (mesma leitura da
 * instrucao em 0x007F1F8).  Devolve em %d5; nunca devolve zero. */
.gh_v21_limit:
        moveq   #0,%d5
        move.b  V21_P2_STEP,%d5
        andi.w  #0x001e,%d5
        movea.l #V21_LIMITAB,%a0
        move.w  (%a0,%d5.w),%d5
        tst.w   %d5
        bne.w   .gh_v21_limit_ok
        moveq   #34,%d5
.gh_v21_limit_ok:
        rts

/* Uma barra: 12 pastilhas com passo de 8 px.
 * Entrada: %d4 = valor, %d5 = limite (>0), %d6 = paleta do cheio, %d7 = x da
 * primeira pastilha, %d1 = y.  Saida: nada (os registradores do chamador sao
 * preservados pelo movem da entrada).  %a4 e trocado por pastilha. */
.gh_v21_bar:
        /* V30 - balde da rampa do POF: cor = valor*6/limite, presa em 5.  O par
         * (bolinha, linha de paleta) vem da cache montada no VBlank lendo a paleta
         * viva do jogo: tile = V30_TILE0 + caneta, atributo = linha.  O tile vai no
         * ALTO de %d6 e a linha no baixo: %d0..%d7 todos tem funcao neste laco,
         * entao nada novo e registrado alem de %a2/%d2, que o movem da entrada ja
         * protege.  Sem cache pronta (primeiros quadros), cai no desenho da V29. */
        move.l  %d4,%d0
        mulu.w  #V30_RAMPC,%d0
        divu.w  %d5,%d0
        moveq   #0,%d3
        move.w  %d0,%d3                  /* quociente: o alto de %d0 era o resto */
        cmpi.w  #V30_RAMPC-1,%d3
        bcs.s   .gh_v30_b_ok
        moveq   #V30_RAMPC-1,%d3
/* V30 - balde da rampa do POF: cor = valor*6/limite, presa em 5.  O par
         * (bolinha, linha) vem da cache que gh_v30_scan monta no VBlank lendo a
         * paleta viva do jogo: tile = V30_TILE0 + (caneta-2), atributo = linha.
         * O tile vai no ALTO de %d6 e a linha no baixo.  Par fora da faixa
         * (cache ainda nao preenchida) cai no desenho da V29.  %a2 e %d0/%d2 sao
         * livre aqui: o movem da entrada do caller protege todo mundo. */
.gh_v30_b_ok:
        lea     GH_V30_TAB(%pc),%a2      /* pares medidos na paleta final do jogo */
        move.l  %d3,%d0
        add.l   %d0,%d0                  /* balde * 2 (uma palavra por balde)   */
        moveq   #0,%d2
        move.w  0(%a2,%d0.w),%d2         /* (caneta-2)<<8 | linha               */
        move.l  %d2,%d3                  /* separa a caneta...                  */
        lsr.l   #8,%d3
        cmpi.l  #V30_RAMPC-1,%d3         /* ...valida: >5 = cache sem uso       */
        bhi.s   .gh_v30_b_legacy
        move.l  %d2,%d6                  /* a linha do jogo vai no baixo        */
        andi.l  #0xff,%d6
        cmpi.l  #V30_LINES,%d6
        bcc.s   .gh_v30_b_legacy
        addi.l  #V30_TILE0,%d3           /* bolinha dessa caneta                */
        lsl.l   #8,%d3
        lsl.l   #8,%d3                   /* 68000 nao faz shift de 16 imediato  */
        or.l    %d3,%d6                  /* d6 = (tile<<16) | linha             */
        bra.s   .gh_v30_b_pack
.gh_v30_b_legacy:
        move.l  %d0,%d3
        lsr.l   #1,%d3                   /* volta a ter o balde em %d3          */
        andi.l  #0x0000ffff,%d6          /* linha do chamador (0x00 e 0x07)     */
        addi.w  #V30_TILE0,%d3
.gh_v30_b_pack:
        lsl.l   #8,%d3                   /* 68000 nao faz shift de 16 por imediato: */
        lsl.l   #8,%d3                   /* duas passadas de 8 dao o mesmo resultado  */
        or.l    %d3,%d6
        cmp.w   %d5,%d4
        bcc.w   .gh_v21_b_full          /* valor >= limite: barra cheia */
        tst.w   %d4
        beq.w   .gh_v21_b_zero
        mulu.w  #V21_SEG,%d4            /* valor * 12 (cabe na word) */
        divu.w  %d5,%d4                 /* quociente no byte baixo */
        move.w  %d4,%d5
        bra.w   .gh_v21_b_seg
.gh_v21_b_full:
        move.l  #V21_SEG,%d5
        bra.w   .gh_v21_b_seg
.gh_v21_b_zero:
        moveq   #0,%d5
.gh_v21_b_seg:
        moveq   #0,%d4                  /* i */
.gh_v21_b_loop:
        move.l  %d4,%d0
        lsl.l   #3,%d0                  /* passo de 8 px */
        add.l   %d7,%d0
        cmp.w   %d5,%d4
        bcs.w   .gh_v21_b_on
        move.w  #V21_TILE_OFF,%d2       /* trilha vazia: banda com dithering */
        movea.w #V21_ATTR_OFF,%a4
        bra.w   .gh_v21_b_put
.gh_v21_b_on:
        move.l  %d6,%d2                 /* V30: bolinha do balde (alto de %d6) */
        swap    %d2
        movea.w %d6,%a4                 /*      + a linha de paleta nossa */
.gh_v21_b_put:
        WREC2
        addq.w  #1,%d4
        cmpi.w  #V21_SEG,%d4
        bcs.w   .gh_v21_b_loop
        rts

/* Um numero 0..99 sem zero a esquerda.  Entrada: %d4 = valor (word, byte alto
 * zero), %d0 = x, %d1 = y.  Saida: %d0 avancado por emit_char.  Usa %d5-%d7. */
.gh_v21_num:
        cmpi.w  #10,%d4
        bcs.w   .gh_v21_num1
        move.l  %d4,%d5
        divu.w  #10,%d5                 /* baixo = dezenas, alto = unidades */
        move.w  %d5,%d6
        swap    %d5
        move.w  %d5,%d7
        move.w  %d6,%d2
        jsr     emit_char
        move.w  %d7,%d2
        jsr     emit_char
        rts
.gh_v21_num1:
        move.w  %d4,%d2
        jsr     emit_char
        rts

/* V40 - GH_V40_MIR e a chave UNICA dos espelhos de object RAM (0 = so a janela
   0x700000, 2 = dois bancos como na V39).  As sondas v82 (escrevendo so no banco
   A) e v86 (escrevendo so no banco B) mostraram as caixas visiveis em 24/24 e
   100/100 quadros: o jogo vira o bit 0 de 0x8040e0 a cada quadro, entao as duas
   janelas apontam para os dois bancos alternadamente e o espelho e trabalho
   para o banco que nao vai aparecer.  v37_boxes.inc vem DEPOIS deste arquivo no
   build (build_training_avalaunch_v11_catalog.py:713), entao o valor tem de
   nascer aqui; os dois lados usam .ifndef para nao brigarem. */
        .ifndef GH_V40_MIR
        .equ    GH_V40_MIR,     0
        .endif

/* V40j - GUARDA DO PAINEL (GH_V40_PG).  Medido na V40g: com HUD+HITBOX ligados
   o pulo do P1 dura 51-54 quadros contra 41 do jogo puro, e o custo nao e a
   geometria das caixas (+1), e a REEMISSAO: as pastilhas do painel e as duas
   barras saem do mesmo punhado de bytes toda hora, e cada registro gravado sao
   4 move.w (~64 ciclos) mais o laço que os calcula.  Os registros ficam na
   tela por conta propria -- o jogo nao reescreve 621..799 -- entao regravar
   identidade e trabalho deitado fora.  A rotina compara uma assinatura das
   ENTRADAS com uma sombra em RAM livre; igual, ninguem desenha e %a1 e devolvido
   exatamente onde estava no fim do ultimo quadro desenhado (por isso o trim, o
   PREV e as caixas continuam alinhados).  Um redesenho forçado a cada 8 quadros
   cobre o caso de outro sistema ter ocupado a fila.  Se o painel estiver sendo
   montado a partir do bloco do P2, a assinatura nao vale: desenha sempre. */
gh_v40_sig:
        movem.l %d0-%d3/%d7,-(%sp)
/* V49 - CURSOR IGUAL.  A assinatura diz que NINGUEM PEDIU desenho novo; isto diz
 * que a fila do jogo tambem esta no mesmo lugar.  Sem este teste o pula-
 * -desenho e cego: se outro sistema (explosao, round novo, menu) empurrar o
 * cursor, os nossos registros deixam de estar onde o guarda jura que estao e a
 * cauda nao e mais reancorada.  Cursor diferente => desenha. */
        cmpa.l  GH_V40_SIGB+20,%a1
        bne.w   .gh_v40_sig_dif
        cmpi.b  #0x0a,0x00ff87df
        beq.s   .gh_v40_sig_p1
        moveq   #1,%d7
        tst.l   %d7
        bra.w   .gh_v40_sig_out
.gh_v40_sig_p1:
        moveq   #0,%d0
        move.b  0x00ff84ce,%d0
        lsl.l   #8,%d0
        move.b  0x00ff84d6,%d0
        lsl.l   #8,%d0
        move.b  0x00ff850e,%d0
        lsl.l   #8,%d0
        move.b  0x00ff8522,%d0
        moveq   #0,%d1
        move.b  0x00ff8524,%d1
        lsl.l   #8,%d1
        move.b  0x00ff852b,%d1
        lsl.l   #8,%d1
        move.b  GH20_P2M,%d1
        lsl.l   #8,%d1
        move.b  GH20_P2L,%d1
        moveq   #0,%d2
        move.b  V21_P2_STEP,%d2
        lsl.l   #8,%d2
        move.b  GH_STATE,%d2
        lsl.l   #8,%d2
        move.b  0x00ff7f06,%d2
        lsl.l   #8,%d2
        move.b  0x00ff7f07,%d2
        moveq   #0,%d3
        move.w  0x00ff8008,%d3
        cmp.l   GH_V40_SIGB,%d0
        bne.s   .gh_v40_sig_dif
        cmp.l   GH_V40_SIGB+4,%d1
        bne.s   .gh_v40_sig_dif
        cmp.l   GH_V40_SIGB+8,%d2
        bne.s   .gh_v40_sig_dif
        cmp.l   GH_V40_SIGB+12,%d3
        bne.s   .gh_v40_sig_dif
        move.w  GH_V40_SIGB+16,%d7
        addq.w  #1,%d7
        andi.w  #63,%d7                 /* V40q: redesenho forcado a cada 64 (era 8) -> sem FLASH */
        move.w  %d7,GH_V40_SIGB+16
        bne.s   .gh_v40_sig_igual
.gh_v40_sig_dif:
        clr.w   GH_V40_SIGB+16
        move.l  %d0,GH_V40_SIGB
        move.l  %d1,GH_V40_SIGB+4
        move.l  %d2,GH_V40_SIGB+8
        move.l  %d3,GH_V40_SIGB+12
        moveq   #1,%d7
        tst.l   %d7
        bra.s   .gh_v40_sig_out
/* V40k - Cinto e suspensao.  A sombra pode dizer "nada mudou" e mesmo assim o
 * cursor salvo nao valer nada (area reescrita, primeiro quadro, round novo).
 * Pular com %a1=0 mandaria o HUD seguinte escrever na TABELA DE VETORES em
 * 0x000000 e o jogo congela no inicio da luta - foi o sintoma da V40j.
 * Cursor fora do pool => desenha sempre. */
.gh_v40_sig_igual:
        cmpi.l  #0x00701368,GH_V40_SIGB+20   /* cursor tem de estar no pool   */
        bcs.s   .gh_v40_sig_dif
        cmpi.l  #0x00702000,GH_V40_SIGB+20   /* e abaixo do teto              */
        bcc.s   .gh_v40_sig_dif
        moveq   #0,%d7
        tst.l   %d7
.gh_v40_sig_out:
        movem.l (%sp)+,%d0-%d3/%d7
        rts


/* Pastilha da barra: mesmo corpo do emit_char (linhas 261..280 da V9S), sem o
 * ori #0x8000 (aqui o codigo e da folha da UI, nao da fonte) e sem avancar %d0
 * (quem calcula o x e o laco).  Escreve nos dois bancos, como o nativo. */

.gh_v21_solid:
        .if GH_V40_PCUT
        cmpa.l  #(OBJ_FIRST + 8 * GH_V40_PCUT),%a1
        .else
        cmpa.l  #OBJ_END,%a1
        .endif
        bcc.w   .gh_v21_solid_full
        move.w  %d0,%d3
        ori.w   #0xe000,%d3
        move.w  %d3,(%a1)
        move.w  %d1,2(%a1)
        move.w  %d2,4(%a1)
        move.w  %a4,6(%a1)
/* V42 - REGRA DO PAINEL: o que e nosso vai SEMPRE nos dois bancos.  A CPS-2
   apresenta os bancos alternadamente; um registro gravado so no banco A so e
   visto em metade dos quadros.  E isso que piscava na faixa de baixo (y72..87),
   exatamente as 12 pastilhas que a V28 acrescentou por pedido do Massao.  O
   texto/numeros nunca piscaram porque saem por emit_char, que ja escreve nos
   dois bancos.  As CAIXAS continuam com MIR a escolha: elas sao reemitidas
   todo quadro no rastro novo, entao o banco fica coberto de qualquer jeito. */
        movea.l %a1,%a0
        adda.l  #0x8000,%a0
        move.w  %d3,(%a0)
        move.w  %d1,2(%a0)
        move.w  %d2,4(%a0)
        move.w  %a4,6(%a0)
        adda.l  #8,%a1
.gh_v21_solid_full:
        rts

/* ---------------------------------------------------------------------------
 * 4) So o aviso do ghost, para os caminhos sem HUD do Boxer.  Inalterado da
 *    V20 (e o que segurava o "GRAVANDO/TOCANDO" 16/16 quadros).
 * --------------------------------------------------------------------------*/
gh_v20_banner_body_v20:
        jsr     gh_v37_trim_v37             /*V36: era clear_training_overlay  */
                                            /* (179 registros x 2 bancos, todo  */
                                            /* quadro, mesmo com a fila ja     */
                                            /* limpa).  O trim usa o rastro do  */
                                            /* quadro anterior: em regime      */
                                            /* permanente limpa so o que foi   */
                                            /* desenhado de verdade.           */
        tst.b   GH_STATE
        beq.s   .gh_v20_bb_boxes           /*V37: sem ghost, caixas ainda valem*/
        jsr     training_prepare_font_v7
        lea     0x00709368,%a3
        jsr     gh_v18_banner_v18
        jsr     clear_overlay_tail
/* V37 - as caixas nao podem depender do painel do Boxer: draw_boxer_hud_fast_v7
   comeca com "cmpi.b #0x0a,0x00ff87df / cmpi.b #0x0a,0x00ff8bdf" e, se nenhum
   dos dois e o Boxer, cai direto aqui (medido 29/11: com Ryu/Guile rec=0,
   ini=0 e nenhum pixel).  Entao este caminho tambem desenha.  Aqui o overlay
   inteiro ja foi zerado (clear_training_overlay caminhou %a1 ate OBJ_END), por
   isso REancoramos %a1 em OBJ_FIRST: a fila comeca livre, e o que sobrar
   depois do ultimo traco ja esta limpo.  Nao ha risco de desenhar duas vezes:
   com o painel do Boxer ligado a chamada e a do patch 19, dentro de
   draw_boxer_hud_fast_v7, que nunca passa por aqui. */
.gh_v20_bb_boxes:
        lea     OBJ_FIRST,%a1
        jsr     gh_v37_boxes_v37
.gh_v20_bb_done:
        rts

gh_v20_banner_only_v20:
        jsr     gh_v20_banner_body_v20
        bra.w   restore_context

gh_v20_banner_rts_v20:
        jsr     gh_v20_banner_body_v20
        rts

/* ---------------------------------------------------------------------------
 * 4) V23/V24 - LINHAS DE PALETA ESCRITAS POR NOS, PARA O HUD.
 *    V23 usou 0x080/0x081/0x082 e o texto saiu AZUL: eram linhas do jogo (ceu),
 *    reescritas depois da nossa passada.  A sonda 69 pintou um sentinela em
 *    todas as 8192 palavras e mediu 506 linhas intocadas em 200 quadros com hits;
 *    a sonda 70 confirmou que 0x1A0..0x1A3 estao zeradas na ROM e que, pintadas
 *    de magenta, NAO aparecem em lugar nenhum do video.  Sao essas que usamos.
*    A sonda 64 despejou as 512 linhas da CPS-B lidas em 0x900000 no meio da
 *    luta: ZERO linhas tem as 16 canetas claras, e a linha 8 (a que a V22 usou
 *    para o texto) e o set de letra do jogo: caneta 7 = (255,255,255) mas
 *    caneta 15 = (170,0,0) e caneta 0 = (204,136,85).  O glifo da fonte usa
 *    contorno + miolo, entao o texto saia com "tom de vermelho" - nao era o
 *    palco.  Escolhemos tres linhas que a sonda achou TODAS PRETAS (ou seja,
 *    nenhum grafico da luta as usa) e regravamos cada quadro, depois do jogo
 *    montar a paleta:
 *      0x080 -> 16 canetas brancas  (texto e numeros: branco puro, sem miolo)
 *      0x081 -> 16 canetas amarelas (recheio do medidor de stun)
 *      0x082 -> 16 canetas ciano    (recheio do cronometro da janela)
 *    Sao 24 move.l direto no espaco da paleta: nenhum registrador e tocado,
 *    entao a rotina e inocua para quem chama.
 * --------------------------------------------------------------------------*/
        .equ    GH_PAL_BASE,   0x00900000
        .equ    GH_PAL_TXT,    0x01a0
        .equ    GH_PAL_MED,    0x01a1
        .equ    GH_PAL_JAN,    0x01a2
        .equ    GH_PAL_BLK,    0x01a3
        .equ    GH_RGB_W,      0x0fff0fff   /* 2 canetas (255,255,255) */
        .equ    GH_RGB_Y,      0x00ff00ff   /* 2 canetas (255,255,0)   */
        .equ    GH_RGB_C,      0x0ff00ff0   /* 2 canetas (0,255,255)   */
        .equ    GH_RGB_K,      0x00000000   /* 2 canetas (0,0,0)       */
gh_v23_pal:
        move.l  #GH_RGB_W, GH_PAL_BASE+GH_PAL_TXT*32+0
        move.l  #GH_RGB_W, GH_PAL_BASE+GH_PAL_TXT*32+4
        move.l  #GH_RGB_W, GH_PAL_BASE+GH_PAL_TXT*32+8
        move.l  #GH_RGB_W, GH_PAL_BASE+GH_PAL_TXT*32+12
        move.l  #GH_RGB_W, GH_PAL_BASE+GH_PAL_TXT*32+16
        move.l  #GH_RGB_W, GH_PAL_BASE+GH_PAL_TXT*32+20
        move.l  #GH_RGB_W, GH_PAL_BASE+GH_PAL_TXT*32+24
        move.l  #GH_RGB_W, GH_PAL_BASE+GH_PAL_TXT*32+28
        move.l  #GH_RGB_Y, GH_PAL_BASE+GH_PAL_MED*32+0
        move.l  #GH_RGB_Y, GH_PAL_BASE+GH_PAL_MED*32+4
        move.l  #GH_RGB_Y, GH_PAL_BASE+GH_PAL_MED*32+8
        move.l  #GH_RGB_Y, GH_PAL_BASE+GH_PAL_MED*32+12
        move.l  #GH_RGB_Y, GH_PAL_BASE+GH_PAL_MED*32+16
        move.l  #GH_RGB_Y, GH_PAL_BASE+GH_PAL_MED*32+20
        move.l  #GH_RGB_Y, GH_PAL_BASE+GH_PAL_MED*32+24
        move.l  #GH_RGB_Y, GH_PAL_BASE+GH_PAL_MED*32+28
        move.l  #GH_RGB_C, GH_PAL_BASE+GH_PAL_JAN*32+0
        move.l  #GH_RGB_C, GH_PAL_BASE+GH_PAL_JAN*32+4
        move.l  #GH_RGB_C, GH_PAL_BASE+GH_PAL_JAN*32+8
        move.l  #GH_RGB_C, GH_PAL_BASE+GH_PAL_JAN*32+12
        move.l  #GH_RGB_C, GH_PAL_BASE+GH_PAL_JAN*32+16
        move.l  #GH_RGB_C, GH_PAL_BASE+GH_PAL_JAN*32+20
        move.l  #GH_RGB_C, GH_PAL_BASE+GH_PAL_JAN*32+24
        move.l  #GH_RGB_C, GH_PAL_BASE+GH_PAL_JAN*32+28
        move.l  #GH_RGB_K, GH_PAL_BASE+GH_PAL_BLK*32+0
        move.l  #GH_RGB_K, GH_PAL_BASE+GH_PAL_BLK*32+4
        move.l  #GH_RGB_K, GH_PAL_BASE+GH_PAL_BLK*32+8
        move.l  #GH_RGB_K, GH_PAL_BASE+GH_PAL_BLK*32+12
        move.l  #GH_RGB_K, GH_PAL_BASE+GH_PAL_BLK*32+16
        move.l  #GH_RGB_K, GH_PAL_BASE+GH_PAL_BLK*32+20
        move.l  #GH_RGB_K, GH_PAL_BASE+GH_PAL_BLK*32+24
        move.l  #GH_RGB_K, GH_PAL_BASE+GH_PAL_BLK*32+28
        rts

/* V43 - BLOCO ESTATICO: TENTADO E REVERTIDA (medicao, nao opiniao).
   A ideia era parar de regravar os 75 registros fixos do painel (12 de
   gh_v28_painel + 10 do underlay + 53 etiquetas = records 621..695) a cada
   quadro, com sentinela em RAM nossa (0xFF7D10/14: 7C00..CFF e a sombra do
   carimbo, 7D00 o slot, 7D08 o CNT, pilha privada a partir de 7D80; e NAO
   usar 0xFF7F40..5F, que e FONT_WHITE_BACKUP).  Medido com
   mame_v43_persist.lua: no fim do quadro a area da fila esta ZERADA -- o
   jogo limpa a fila toda quadro a quadro, entao conteudo NAO persiste e
   "nao escrever hoje" = "sumir da tela" (o painel sumiu na foto, sobrando
   so numeros e barras).  A alavanca real que sobra e MENOS REGISTROS por
   quadro (blocos nx=2/ny=2), nao pular escritas.  Ver nota 43 da builder.
*/
/* ------------------------------------------------------------------ *
 * V28 - gh_v28_painel: completa o enquadramento do painel.            *
 * A tabela fast_hud_underlay_v7 so da para cobrir 10 colunas de 32 px *
 * no topo (screen 24..344, y 40..71).  Aqui entram as 11 pastilhas da *
 * faixa de baixo (screen 24..376, y 72..87) e a ultima coluna do topo *
 * (344..376).  São 12 registros a mais por quadro, escritos ANTES das *
 * etiquetas para que o texto nunca seja o trecho cortado quando o      *
 * quadro enche (foi exatamente assim que a tarja do banner foi perdida *
 * na V18: 10 registros depois do texto = letras cortadas).             *
 * Chamado em .fast_hud_draw_v7 no lugar dos 2 NOPs da V26 (4 bytes),   *
 * entao o endereco do hook (0x382794, apendice V11) nao se move e a    *
 * ROM3 continua byte a byte a da V22.                                  *
 * Regras: %a1 e o cursor do overlay (banco A) e deve sair avancado; o  *
 * espelho legivel fica em %a1+0x8000 (banco B, como em clear_overlay_  *
 * tail).  %a4 (paleta) e %d3-%d7 nao sao tocados.                       *
 * ------------------------------------------------------------------ */
/* V47 - contantes da faixa do fundo (derivadas do atlas, nada a mao): */
        .equ    V47_PX0,   0x0058              /* obj x = screen 24        */
        .equ    V47_PY,    0x0058 + V45_YEXT   /* obj y = screen 72 (| e' comentario no GAS) */
        .equ    V47_P1W,   V45_B0_NT - 1       /* 11 azulejos LIMPPOS do   */
        .equ    V47_P2W,   V45_B1_NT - 1       /* corpo (as pontas tem a   */
        .equ    V47_PX1,   V47_PX0 + V47_P1W*16/* borda escada do menu)    */
        .equ    V47_PX2,   V47_PX1 + V47_P2W*16
gh_v28_painel:
        movem.l %a0/%a2-%a3/%a5-%a6/%d0-%d1/%d7,-(%sp)
        .if GH_V40_PG
        jsr     gh_v40_sig
        bne.s   .gh_v40_pain_go
        adda.l  #(GH_V28_RECS*8),%a1
        bra.w   .gh_v40_pain_out
.gh_v40_pain_go:
        .endif
        movea.l %a1,%a3
        adda.l  #0x8000,%a3             /* espelho do banco B */
        .if GH_V47_BAKED
        /* Cinco registros cobrem os mesmos 352 px que antes custavam 11:
         * 11 + 5 azulejos limpos da cadeia do corpo e tres pares nativos
         * 0xF270/0xF271 (o xadrez do proprio jogo, 32 px por registro).  A
         * ultima coluna do topo (screen 344..375, y 40..71) fica igual. */
        move.l  #(((0xE000 + V47_PX0) << 16) + V47_PY),%d0
        move.l  #((((V45_B0_CODE + 1) & 0xffff) << 16) + ((V47_P1W - 1) << 8) + V45_PEN),%d1
        move.l  %d0,(%a1)+
        move.l  %d1,(%a1)+
        move.l  %d0,(%a3)+
        move.l  %d1,(%a3)+
        move.l  #(((0xE000 + V47_PX1) << 16) + V47_PY),%d0
        move.l  #(((V45_B1_CODE & 0xffff) << 16) + ((V47_P2W - 1) << 8) + V45_PEN),%d1
        move.l  %d0,(%a1)+
        move.l  %d1,(%a1)+
        move.l  %d0,(%a3)+
        move.l  %d1,(%a3)+
        move.l  #(0xf2700109),%d1
        move.l  #(((0xE000 + V47_PX2) << 16) + 0x0058),%d0
        moveq   #2,%d7
.gh_v47_pnat:
        move.l  %d0,(%a1)+
        move.l  %d1,(%a1)+
        move.l  %d0,(%a3)+
        move.l  %d1,(%a3)+
        addi.l  #0x00200000,%d0         /* x (metade alta do longo) +32 px */
        dbra    %d7,.gh_v47_pnat
        .else
        move.l  #0xe0580058,%d0          /* w0 = obj x 0x58 (screen 24) | w1 = 0x58 */
        move.l  #0xf2700109,%d1          /* w2 = 0xF270 | w3 = nx2 ny1, caneta 9 */
        moveq   #10,%d7                 /* 11 colunas */
.gh_v28_low:
        move.l  %d0,(%a1)+
        move.l  %d1,(%a1)+
        move.l  %d0,(%a3)+
        move.l  %d1,(%a3)+
        addi.l  #0x00200000,%d0         /* x (metade alta do longo) +32 px */
        dbra    %d7,.gh_v28_low
        .endif
        move.l  #0xe1980038,(%a1)+       /* topo: ultima coluna 344..376, y 40..71 */
        move.l  #0xf2701109,(%a1)+       /* nx2 ny2 */
        move.l  #0xe1980038,(%a3)+
        move.l  #0xf2701109,(%a3)+
.gh_v40_pain_out:                       /* V49: o rótulo que faltava na V40j */
        movem.l (%sp)+,%a0/%a2-%a3/%a5-%a6/%d0-%d1/%d7
        rts
/* ---------------------------------------------------------------------------
 * V30 - RAMPA ADAPTATIVA (descoberta dura desta rodada: ver
 * reversal_impl/V30_NOTAS_PESQUISA.md, secao 6).
 *
 * O jogo regrava TODAS as 32 linhas de paleta de objeto depois do nosso hook do
 * HUD.  Provas medidas: (a) uma "impressao digital" de 16 cores na linha 0x16 nao
 * apareceu em lugar nenhum da tela; (b) o mesmo tile com atributo do jogo (linha
 * 0x00 / 0x07) apareceu com as cores do jogo (#00aa00, #0000aa); (c) dump de
 * 0x900000 em dois quadros distantes deu conteudo identico.  Escrever nas linhas
 * 0x12..0x15, que o jogo usa como dado/scratch, ainda congelava a intro.
 *
 * Consequencia: a rampa nao pode ter cor propria.  Ela EMPRESTA as cores do
 * proprio jogo.  `gh_v30_scan` roda no VBlank (1x a cada 60 quadros), le a
 * paleta viva e escolhe para cada um dos seis baldes do POF o par
 * (linha, caneta) mais proximo do alvo, medido em soma de diferenca por nibble
 * (layout 0x0BGR, nibble*17 = 0..255).  As bolinhas 0xF08A..0xF08F usam cada uma
 * UMA so caneta (2..7), entao o achado vira tile = V30_TILE0 + (caneta-2) e
 * atributo = linha, empacotado em (caneta-2)<<8 | linha na cache GH_V30_CACHE.
 * Descarta preto e o par cuja cor e identica a do balde anterior (senao dois
 * baldes ficariam iguais).  Zero escrita de paleta: nenhum risco de congelar a
 * intro e a ROM3 continua byte a byte a da V22 (hook em 0x382794).
 * --------------------------------------------------------------------------*/
        /* Pares (caneta-2)<<8 | linha usados pelas barras.  Medidos na paleta FINAL do
 * quadro (dump 0x900000 em t=150 e t=300, conteudo identico = estavel dentro do
 * round).  Nao escrevemos paleta nenhuma: apenas emprestamos uma (linha,caneta)
 * que o proprio jogo ja pintou, entao nao ha como corromper grafico algum.
 *   balde0  F08C linha 00 caneta 4 = #00AA00  verde
 *   balde1  F08E linha 0C caneta 6 = #AAAA00  oliva
 *   balde2  F08D linha 0C caneta 5 = #FFFF00  amarelo
 *   balde3  F08D linha 0E caneta 5 = #FFBB00  ambar
 *   balde4  F08E linha 0E caneta 6 = #FF8800  laranja
 *   balde5  F08B linha 0C caneta 3 = #FF0000  vermelho (vai estourar)
 * CONVENCAO MEDIDA NO PIXEL (o atlas sozinho enganou): a palavra alta e o indice
 * da bolinha (tile - 0xF08A) e a caneta dela e esse indice + 2, igual ao rotulo
 * do atlas: F08A=c2, F08B=c3, F08C=c4, F08D=c5, F08E=c6, F08F=c7.
 * Prova: F08B na linha 06 renderizou #888877 (palavra F887 = posicao 3) e na 0B
 * renderizou #77EECC (F7EC = posicao 3); F08C na linha 00 renderizou #00AA00
 * (F0A0 = posicao 4); F08D na linha 00 renderizou #0000AA (F00A = posicao 5).
 * O QUE TROCA TUDO: a palavra de cor e 0x0RGB - bits 11..8 = VERMELHO, 7..4 =
 * verde, 3..0 = azul.  Lendo com R e B invertidos a tabela inteira parece errada
 * (foi assim que a rodada anterior viu 'azul' no lugar de vermelho).
 * A palavra empacotada e (tile - 0xF08A) << 8 | linha; o desempacotador da barra
 * nao mudou desde a versao do scan.
 * que o scan usava, entao o decifrador da barra nao mudou.
 * As bolinhas 0xF08A..0xF08F sao de caneta unica (medido no atlas: quadrado de
 * 8x6 px em x4..11, y5..10), entao (caneta,linha) fixa o tile e o atributo.   */
GH_V30_TAB:
        .word   0x0200                /* 0: F08C linha 00 caneta 4 = #00AA00 verde   */
        .word   0x040c                /* 1: F08E linha 0C caneta 6 = #AAAA00 oliva    */
        .word   0x030c                /* 2: F08D linha 0C caneta 5 = #FFFF00 amarelo */
        .word   0x030e                /* 3: F08D linha 0E caneta 5 = #FFBB00 ambar    */
        .word   0x040e                /* 4: F08E linha 0E caneta 6 = #FF8800 laranja  */
        .word   0x010c                /* 5: F08B linha 0C caneta 3 = #FF0000 vermelho */
        .align  2
/* ---------------------------------------------------------------------------
 * V30 - scan adaptativo (MONTADO, NAO CHAMADO).  A sonda 100 mostrou que no
 * comeco do VBlank a paleta de objeto em 0x900000 ainda nao e a que fecha o
 * quadro: as escolhas do scan nao batiam com as cores medidas no frame_done
 * (ex.: linha 0x19 caneta 4 em vez da linha 0x00 caneta 4).  Para usar isto a
 * leitura teria de acontecer depois da gravacao do jogo, o que exige um segundo
 * hook (fora do escopo da rodada).  As barras usam a tabela estatica acima.
 * -------------------------------------------------------------------------*/
.equ    V30_LW,        32              /* bytes por linha de paleta     */
        .equ    V30_PENS,      6               /* canetas 2..7 (as das bolinhas)*/
        .equ    V30_LINES,     32              /* linhas de paleta de objeto    */
gh_v30_scan:
        movem.l %d0-%d7/%a0-%a2,-(%sp)
        movea.l #GH_V30_CACHE,%a2
        lea     .gh_v30_alvo(%pc),%a1          /* 6 x (R,G,B) em nibbles        */
        move.w  #0xfff,GH_V30_LCOL             /* "cor anterior": impossivel    */
        moveq   #0,%d7                         /* balde k                       */
.gh_v30_s_k:
        moveq   #60,%d6                        /* melhor distancia (>45)        */
        move.b  #0xf,GH_V30_BLIN               /* $ff = nao achamos nada        */
        moveq   #0,%d1                         /* caneta - 2                    */
.gh_v30_s_p:
        move.l  %d1,%d0
        add.l   %d0,%d0                        /* caneta * 2                    */
        addi.l  #4,%d0
        movea.l #GH_PAL_BASE,%a0               /* a0 = linha 0 da caneta        */
        adda.l  %d0,%a0
        moveq   #0,%d2                         /* linha 0..31                   */
.gh_v30_s_l:
        tst.w   (%a0)
        beq.w   .gh_v30_s_step                 /* preto nao serve de cor        */
        move.w  (%a0),%d5
        cmp.w   GH_V30_LCOL,%d5
        beq.w   .gh_v30_s_step                 /* repetiria o balde anterior    */
        moveq   #0,%d4                         /* distancia acumulada           */
        move.b  (%a0),%d5                      /* nibble R                      */
        andi.b  #0xf,%d5
        sub.b   0(%a1),%d5
        bpl.s   .gh_v30_s_rd
        neg.b   %d5
.gh_v30_s_rd:
        add.b   %d5,%d4
        move.b  (%a0),%d5                      /* nibble G                      */
        lsr.b   #4,%d5
        andi.b  #0xf,%d5
        sub.b   1(%a1),%d5
        bpl.s   .gh_v30_s_gd
        neg.b   %d5
.gh_v30_s_gd:
        add.b   %d5,%d4
        move.b  1(%a0),%d5                     /* nibble B (byte alto, baixo)   */
        andi.b  #0xf,%d5
        sub.b   2(%a1),%d5
        bpl.s   .gh_v30_s_bd
        neg.b   %d5
.gh_v30_s_bd:
        add.b   %d5,%d4
        cmp.w   %d6,%d4
        bcs.w   .gh_v30_s_take
.gh_v30_s_step:
        adda.l  #V30_LW,%a0
        addq.w  #1,%d2
        cmpi.w  #V30_LINES,%d2
        bcs.w   .gh_v30_s_l
        addq.w  #1,%d1
        cmpi.w  #V30_PENS,%d1
        bcs.w   .gh_v30_s_p
        bra.w   .gh_v30_s_end
.gh_v30_s_take:
        move.w  %d4,%d6
        move.b  %d1,GH_V30_BPEN
        move.b  %d2,GH_V30_BLIN
        move.w  (%a0),GH_V30_LCOL
        bra.w   .gh_v30_s_step
.gh_v30_s_end:
        move.w  #0xfff,0(%a2)                  /* default: sem achado           */
        cmpi.b  #0xf,GH_V30_BLIN
        beq.w   .gh_v30_s_next
        moveq   #0,%d0
        move.b  GH_V30_BPEN,%d0
        lsl.l   #8,%d0
        move.b  GH_V30_BLIN,%d0
        move.w  %d0,0(%a2)                     /* (caneta-2)<<8 | linha         */
.gh_v30_s_next:
        adda.l  #2,%a2
        adda.l  #3,%a1
        addq.w  #1,%d7
        cmpi.w  #V30_RAMPC,%d7
        bcs.w   .gh_v30_s_k
        move.b  #1,GH_V30_OK
        movem.l (%sp)+,%d0-%d7/%a0-%a2
        rts
/* Alvos da rampa, do script de treino real (FightCade/POF, funcao diz_col):
 * verde (0,255,93) -> lima (84,255,0) -> lima-amarelo (174,255,0) -> amarelo
 * (250,255,0) -> laranja (255,84,0) -> vermelho (255,0,38).  Aqui em nibbles,
 * na ordem R,G,B, porque a palavra da paleta e 0x0BGR com nibble*17.         */
.gh_v30_alvo:
        .byte   0,15,5
        .byte   5,15,0
        .byte   10,15,0
        .byte   15,15,0
        .byte   15,5,0
        .byte   15,0,2
        .align 2

/* ---------------------------------------------------------------------------
 * V34 - FUNDO + MOLDURA do menu de treino (segurar START).  Pedido 28/11:
 *   "pode tirar parte do B1 e B2 ... e diminuir um pouco o tamanho do back ground
 *    preto e transparente ficou sobrando demais em baixo" | "abaixe tambem um
 *    pouco mais o texto esta muito encostado na parte de cima" | "colocar como se
 *    fosse uma moldura igual esse da ultima alteracao com 1px ... na cor preto".
 * Substitui draw_menu_shadow_v9s: o `jsr` de 6 bytes do chamador foi redirecionado
 * aqui no patch 33 do builder e o corpo antigo ficou morto, entao NENHUM byte muda
 * de tamanho antes do hook (0x382794 segue intocado).
 *
 * >>> O QUE A PRIMEIRA TENTATIVA DA V34 ERROU (medido, e a licao stays):
 * Na CPS-2 o campo nx/ny do atributo NAO replica o mesmo azulejo: um bloco
 * (nx+1)x(ny+1) consome azulejos CONSECUTIVOS da folha (code, code+1, ...).  Foi
 * o que a sonda 102 mostrou no video: o traco de cima com attr 0x0F09 (nx=15)
 * pintou 16 px bons (0xF273) e depois o lixo dos vizinhos - 0xF274 tem um
 * taruguinho de 2x4 px nas colunas 14-15, 0xF275 tem 2x4 px nas colunas 0-1,
 * 0xF276/0xF277 sao outra coisa - e ficou aquilo "cheio de parte preta" que ele
 * reprovou.  Mesma causa nas laterais com ny=4: 0xF2A9, 0xF2AA (16x2 px!),
 * 0xF2AB (2 colunas) e 0xF2AC, ou seja, tracgos quebrados e bolinhas pretas.
 * A varredura da folha inteira (131072 azulejos) mostrou: existe UM unico azulejo
 * que e exatamente 1 linha cheia de caneta 0 (0xF273) e ele NAO tem nenhum par
 * consecutivo identico -- entao nao ha bloco possivel para hairline.  O par
 * 0xF270/0xF271 (que o xadrez usa com nx=1) so funciona porque os dois azulejos
 * sao de fato a mesma malha deslocada de 16 px, o que e uma coincidencia do
 * proprio desenho, nao uma regra da hardware.
 * >>> REGRA NOVA, gravada: todo traco fino sai tile por tile, attr 0x0009
 * (16x16 sem bloco), um registro por segmento de 16 px -- foi assim que a divisa
 * da V33 ficou 48/48 px em 41/41 fotos e e assim que a moldura fica agora.
 *
 * Caixa do fundo (o quadriculado aprovado), em fileiras de 32x16 = 9 colunas por
 * N fileiras, com o par 0xF270/0xF271 (malha continua de 32 px, medido):
 *   TREINO (4 linhas visiveis)  -> N=5: screen y 48..127   (antes ia ate 143)
 *   DUMMY  (3 linhas)           -> N=4: screen y 48..111
 *   BOXER  (1 linha) / captura  -> N=3: screen y 48..95
 *   (rodape "B1 OK B2 VOLTA" foi apagado no patch 33: o `bsr.w draw_text` do
 *    bloco virou dois nop, entao nao sobra nada embaixo das linhas.)
 * Moldura de 1 px PRETA, 1 px por FORA da caixa, tile a tile:
 *   topo    screen y 47 : 18 registros de 0xF273 em obj y 0x30, x de 0x70 em 16
 *   rodape  screen y 48+16N : 18 registros de 0xF273 em obj y 49+16N
 *   esquerda screen x 47 : N registros de 0xF2A8 em obj x 0x6F, y de 0x40 em 16
 *   direita  screen x 336: N registros de 0xF2A8 em obj x 0x190
 * Caneta 0 da linha de paleta 09 = #111111 (a mesma do xadrez e da divisa) ->
 * nenhuma cor nova e nenhuma escrita de paleta.
 * Custo de registros por quadro: fundo 9N + moldura 36 + 2N = 11N + 36
 *   TREINO 91, DUMMY 80, BOXER/captura 69 -- contra 27 da V33.  A faixa do
 *   overlay comeca no record 621 e o teto (OBJ_END, patch V20) e 800, sobrando
 *   ~180 registros: com o texto do menu (~56) o pior caso fica em ~147.  A
 *   sonda 104 confere o terminador e a ausencia de lixo registro a registro.
 * -------------------------------------------------------------------------*/
        .equ V34_BG_X0,   0x0070       /* obj x da 1a coluna = screen x 48 */
        .equ V34_BG_Y0,   0x0040       /* obj y da 1a fila   = screen y 48 */
        .equ V34_BG_ATTR, 0x0109       /* par 0xF270/0xF271 -> 32x16 de xadrez */
        .equ V34_FR_ATTR, 0x0009       /* 16x16 SEM bloco: e a regra do traco fino */
        .equ V34_FR_TOP,  0x0030       /* 0xF273 pinta a linha 15 => screen y 47 */
        .equ V34_FR_XL,   0x006f       /* screen x 47 (1 px antes da caixa) */
        .equ V34_FR_XR,   0x0190       /* screen x 336 (1 px depois da caixa) */
        .equ V34_FR_W1,   0x0070       /* obj x do 1o traco horizontal = screen 48 */
        .equ V34_FR_SEG,  17           /* 18 segmentos de 16 px = 288 px (48..335) */

/* V45 - fundo + moldura do menu com AZULEJOS ASSADOS NA ROM GRAFICA.
 * ---------------------------------------------------------------------------
 * Mesma etiqueta, mesma contratatura (entra com %a1 no cursor do overlay e sai
 * com %a1/%a3 avancados), mas o desenho nao calcula nada por azulejo: cada
 * registro e um par de longs prontos, derivados de tools/v45_tiles.inc.
 *
 * Por que isso e quase de graca (medido em 03/12):
 *   - a CPS-2 NAO tem zoom de objeto, mas o campo nx/ny do atribulo faz um
 *     registro valer (nx+1)x(ny+1) AZULEJOES consecutivos da folha.  Os tiles
 *     consecutivos originais eram lixo (foi a licao da V34), entao ASSAMOS os
 *     nossos no bolso livre do grupo C (0x1C0xx, 4 EPROMs de 1 MB) -- provado
 *     em emulacao: 44 codigos gravados, 60 fotos do jogo original comparem em
 *     0 pixels de diferenca, ou seja, nenhum azulejo nosso e usado pelo jogo.
 *   - caneta 15 = vazado e caneta 0 = o preto do painel (linha 09): os tiles
 *     sao copiados 1:1 de 0xF270/0xF271 (malha), 0xF273 (traco na fileira 15)
 *     e 0xF2A8 (traco na coluna 0).  Cor nao custa ciclo: e so o atribulo.
 *   - as bordas verticais vao EMBUTIDAS nos tiles das pontas da faixa, entao
 *     a moldura lateral sai junto com o fundo, no mesmo registro.
 *
 * Custo por quadro, aba TREINO (N=5):  2N+4 = 14 registros  (era 11N+36 = 91).
 * DUMMY/MISC (N=4): 12 (era 80).  Captura de manche (N=3): 10 (era 69).
 * Ciclos: ~52 por registro com as faixas em par (eram ~102 no WREC2M), ou
 * seja ~780 contra ~9.300 -- e metade dos acessos ao RAM de objetos, que e o
 * que halta o 68000 na varredura de video.
 * -------------------------------------------------------------------------*/

/* Um par de registros (duas faixas do mesmo y) nos dois bancos. %d0/%d1 =
 * long0 com y; %d2/%d3 = long1 (code<<16|attr); %a1/%a3 avancam sozinhos. */
.macro  V45PAIR
        move.w  %d6,%d0
        move.w  %d6,%d1
        move.l  %d0,(%a1)+
        move.l  %d0,(%a3)+
        move.l  %d2,(%a1)+
        move.l  %d2,(%a3)+
        move.l  %d1,(%a1)+
        move.l  %d1,(%a3)+
        move.l  %d3,(%a1)+
        move.l  %d3,(%a3)+
.endm

gh_v34_menu_bg_v34:
        movem.l %d0-%d7/%a0/%a2-%a4,-(%sp)
        moveq   #5,%d7                  /* N: aba TREINO, 4 linhas visiveis */
        tst.b   MENU_TAB
        beq.s   .gh_v45_rows
        moveq   #4,%d7                  /* DUMMY */
        cmpi.b  #1,MENU_TAB
        beq.s   .gh_v45_rows
        moveq   #4,%d7                  /* MISC */
.gh_v45_rows:
        tst.b   DIR_CAPTURE_V8
        beq.s   .gh_v45_go
        moveq   #3,%d7                  /* captura de manche: 1 linha */
.gh_v45_go:
        movea.l %a1,%a3
        adda.l  #0x8000,%a3             /* espelho do banco B (regra da V44) */
        cmpa.l  #(OBJ_END - 8 * V45_MRECMAX),%a1
        bhi.w   .gh_v45_out             /* sem teto atingido: nada e escrito */
        /* ---- 1) corpo: N fileiras de (12+6) tiles, bordas ja dentro ---- */
        move.l  #V45_B0_XB,%d0
        move.l  #V45_B1_XB,%d1
        move.l  #V45_B0_L1,%d2
        move.l  #V45_B1_L1,%d3
        move.l  #(V45_MY0 + V45_YEXT),%d6   /* | e comentario no GAS: soma os bits */
        move.l  %d7,%d4
        subq.w  #1,%d4
.gh_v45_row:
        V45PAIR
        addi.w  #16,%d6
        dbra    %d4,.gh_v45_row
        /* ---- 2) moldura de cima: 15+3 tiles, traco na fileira 15 ---- */
        move.l  #V45_H0_XB,%d0
        move.l  #V45_H1_XB,%d1
        move.l  #V45_H0_L1,%d2
        move.l  #V45_H1_L1,%d3
        move.l  #(V45_HLTOP + V45_YEXT),%d6
        V45PAIR
        /* ---- 3) moldura de baixo: obj y = 49 + 16N ---- */
        move.l  %d7,%d6
        lsl.w   #4,%d6
        addi.w  #0x31,%d6
        ori.w   #V45_YEXT,%d6
        V45PAIR
.gh_v45_out:
        movem.l (%sp)+,%d0-%d7/%a0/%a2-%a4
        rts

/* =====================================================================
   V35 -- SEMPRE (menu do treino, stun = 2): nao forcece dizzy no meio de um
   combo.  Medido nas sondas qa/v35/p105.log e p106.log: o unico campo da
   vitima que distingue "golpe fresco" de "golpe dentro da sequencia" e o byte
   de estado +0x03 (0 = em pe, inclusive andando; 2 = agachado; 0x0E = reacao
   de golpe no solo por ~24-27 quadros; outros valores = ar / queda / dizzy).
   Os candidatos +0x1F2, +0x143 e +0x14B mediram SEMPRE zero, entao nao servem.
   O gate pergunta "a vitima esta neutra?" com a mesma mascara que o proprio
   jogo usa em training_refill_safe: andi.b #0xfd aceita 0 e 2.  Se a vitima
   nao estiver neutra, caimos na contabilidade NATURAL do jogo (identica ao
   NORMAL): +0x5C e +0x5E somam como sempre somaram e nenhum dizzy e aplicado
   no meio da sequencia.  NORMAL (0) e NUNCA (1) nao foram tocados.
   %d0 e scratch: a rotina original ja o reescreve em 0x007F09E.
   ===================================================================== */
/* =====================================================================
   V35 -- SEMPRE (menu do treino, stun = 2): "primeiro toque stuna, depois o
   padrao NORMAL do jogo".  Regra medida nas sondas qa/v35 (p105..p108):
     +0x03 da vitima = 0 em pe (e andando), 2 agachado, 0x0E apanhando em pe
     (reacao de 23-50 quadros; o mesmo 0x0E cobre chute forte, golpe no pulo
     e o periodo de dizzy) e 0x14 apanhando em queda (V20_NOTAS.md:518).
     +0x1F2, +0x143 e +0x14B mediram SEMPRE zero -> nao servem de indicador.
   POKE MEDIDO (P108 fase P2): escrever +0x123=1 com o boneco EM PE nao faz
   nada (flag fica pendurada, s04 nao anda, dizzy nao vem) -> por isso o stun
   tem de ser armado no instante do golpe, como o jogo faz, e nao "depois".
   Entao: se a vitima esta apanhando (0x0E/0x14) nao forcecamos nada e
   caimos na contabilidade natural (+0x5C/+0x5E somam igual ao NORMAL e o
   dizzy so vem quando o medidor estoura, medido na fase P4: 28 -> proximo
   golpe -> dizzy).  Fora disso (em pe, agachado, atacando, no pulo,
   levantando) o golpe toca e stuna, que e a ideia do SEMPRE.
   NORMAL (0) e NUNCA (1) nao foram tocados.  %d0 e scratch: a rotina
   original ja o reescreve em 0x007F09E.
   ===================================================================== */
gh_v35_always_v35:
        tst.b   0x0049(%a6)         /* golpe defendido: deixa com o jogo */
        bne.s   .v35_natural
        move.b  0x0003(%a6),%d0     /* estado da vitima */
        cmpi.b  #0x0e,%d0           /* 0x0E = apanhando em pe/no chao (medido) */
        beq.s   .v35_natural
        cmpi.b  #0x14,%d0           /* 0x14 = apanhando em queda (V20_NOTAS:518) */
        beq.s   .v35_natural
        move.b  #1,0x0123(%a6)      /* primeiro toque: stunar na hora */
        jmp     0x0007f076
.v35_natural:
        tst.w   0x01f2(%a6)         /* replica 0x007F06E/0x007F072 (caminho NORMAL) */
        beq.s   .v35_natural_go
        jmp     0x0007f074          /* rts nativo: nao acumula nada */
.v35_natural_go:
        jmp     0x0007f076

/* ---------------------------------------------------------------------------
 * V49 - CAUDA COM DELTA (GH_V49_TAIL).  Fica no apendice de proposito: o corpo
 * mestre tem hooks de endereco travado na ROM3, entao codigo novo nao pode
 * empurrar nada; aqui nada se desloca.
 *
 * O que a versao antiga fazia: clear_overlay_tail andava de %a1 ate OBJ_END
 * gravando 8 zeros em cada banco, todo quadro.  Com o painel em ~34 registros
 * sao ~145 registros x 2 longs x 2 bancos ~= 1160 longs (~5 mil ciclos de
 * 68000) para apagar todo dia exatamente a mesma coisa -- e esse he o grosso dos
 * +4 quadros de pulo que o HUD custava (medicao em V49_NOTAS_BANCADA.md).
 *
 * Invariante: depois de rodar, tudo em [GH_V49_TAILPC,OBJ_END) esta zerado nos
 * dois bancos.  Vale porque (a) o jogo escreve sempre ABAIXO do cursor que
 * entrega para nos (CMAX = registro 621 = OBJ_FIRST, medido), entao nada alem do
 * nosso fim he escrito por outra mao; (b) quando outra mao mexe na fila inteira
 * (menu), gh_v37_menotail_v37 zera GH_V49_TAILPC e o proximo quadro varre tudo,
 * como a V47 ja fazia.
 * Entrada: %a1 = cursor de saida do desenho.  Saida: %a1 no fim da fila desenhada
 * (ate o teto), %d1/%a0 preservados.
 * ------------------------------------------------------------------------- */
gh_v49_tail_v49:
        move.l  %d1,-(%sp)
        move.l  %a0,-(%sp)
        move.l  GH_V49_TAILPC,%d1       /* onde a fila parou no ultimo quadro */
        beq.s   .v49_tail_first
        cmpi.l  #OBJ_END,%d1            /* rastro so vale ate o teto da cauda */
        bcs.s   .v49_tail_go
.v49_tail_first:
        move.l  #OBJ_END,%d1            /* sem rastro valido: varre o pool todo */
.v49_tail_go:
        cmpa.l  %d1,%a1                 /* fila cresceu? acima ja estava limpo */
        bcc.s   .v49_tail_save
.v49_tail_lp:
        cmpa.l  %d1,%a1                 /* teto = fim do quadro anterior */
        bcc.s   .v49_tail_save
        clr.l   (%a1)
        clr.l   4(%a1)
        movea.l %a1,%a0
        adda.l  #0x8000,%a0
        clr.l   (%a0)
        clr.l   4(%a0)
        adda.l  #8,%a1
        bra.s   .v49_tail_lp
.v49_tail_save:
        cmpa.l  #OBJ_END,%a1            /* nunca guarda rastro acima do teto */
        bcs.s   .v49_tail_ok
        movea.l #OBJ_END,%a1
.v49_tail_ok:
        move.l  %a1,GH_V49_TAILPC
        move.l  (%sp)+,%a0
        move.l  (%sp)+,%d1
        rts
