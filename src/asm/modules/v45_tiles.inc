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

