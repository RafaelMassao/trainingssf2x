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

