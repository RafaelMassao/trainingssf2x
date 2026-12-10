/* ==========================================================================
 * V87 - O HUD DO MODO TREINO POR COPIA, PARA QUALQUER PERSONAGEM
 *       (docs/V87_HUD_ZERO.md; molde = cache por pose das caixas, V86)
 *
 * Por que isto existe.  No chip V86 o HUD custa 3 quadros na fase 1000
 * (41 -> 44) e 3 na 1100 (42 -> 45).  Escrever registro na fila he GRACIS
 * (sonda GH_V83_PROBE: 80 registros a menos nao mexem no MED); o que custa
 * he a ARITMETICA antes da escrita.  A tentativa V85 copiava um bloco
 * resolvido mas manteve de pe o trabalho fixo fora do corpo do painel -- a
 * cauda `gh_v49_tail_v49` andando por cima de PREV=34 registros e a
 * varredura de estado dos seis decimais (`fast_decimal_state_v7` chamada
 * seis vezes) -- e por isso devolveu so um quadro (44 -> 43).
 *
 * Aqui o trabalho por quadro he:
 *   1. ler do ator/estado OITO valores (id do personagem, linha viva da
 *      fonte, cursor do jogo, seis fontes numericas, medidor|janela, limite
 *      RESOLVIDO, estado global) -- leitura direta, sem varredura;
 *   2. comparar com a sombra em GH_V87_SNAP (oito cmp.l);
 *   3. COPIAR os 92 registros do bloco para os dois bancos com `movem.l`.
 * Zero mulu, zero divu, zero varredura de tabela, zero clamp por azulejo,
 * zero cauda.  Reconstruir bloco so quando a chave mudou; uma reconstrucao
 * extra quando muda o PERSONAGEM (uma vez por luta).
 *
 * Como a cauda deixa de existir: o bloco tem TAMANHO FIXO (92 registros) e
 * comeca sempre em OBJ_FIRST, entao o intervalo [fim do painel, fim do
 * quadro anterior] e sempre o mesmo e ja esta coberto pelo proprio bloco.
 * A unica varredura de limpeza que sobra roda UMA vez quando a estrutura
 * mudou (personagem, linha da fonte, cursor) -- GH_V87_DIRTY -- e mais nada.
 *
 * Meta B (todos os personagens): `gh_v87_off` traz, por id de lutador, os
 * seis campos do ator que alimentam os seis numeros, e `gh_v87_lut` traz os
 * rotulos daqueles campos.  Boxer (id 10, flag 2 na linha de offsets) mantem
 * exatamente os azulejos digrafos assados da grafica, entao o painel dele nao
 * muda um pixel.  Os outros lutadores usam seis campos GENERICOS do ator,
 * verificados no projeto (id de especial armado, forca, flag do canal, super
 * meter, flag de dizzy, medidor de stun), com rotulos que dizem isso -- o
 * painel aparece inteiro, com valores certos daquele lutador, e nao quebra
 * quando o personagem muda (a chave inclui o id).
 *
 * JANELA DE RAM (censo V87, docs/V87_HUD_ZERO.md secao 3):
 *   0xFF7000..0xFF707F  GH_V87_LAB0  16 registros (rotulos 0 e 1)
 *                       -- o censo do V86 (reversal_impl/probe/ramscan_v86/
 *                          scan.csv, luta inteira com HUD+HITBOX) nao viu UMA
 *                          alteracao em 0xFF7000..0xFF77FF; o cache do V86
 *                          comeca em 0xFF7100, entao moramos abaixo dele.
 *   0xFF7800..0xFF78DF  GH_V87_R3    28 registros (numeros, barras, texto,
 *                       divisa, folga) -- 0xFF7800..0xFF7926 era declarado
 *                       limpo pelo censo do V85/V86 (rev engine comeca em
 *                       0xFF7927) e aqui usamos so ate 0xFF78DF.
 *   0xFF78E0..0xFF78FF  GH_V87_SNAP  oito longs da sombra
 *   0xFF7900..0xFF791F  GH_V87_DIAG  contadores de diagnostico
 *   0xFF7B00..0xFF7BFF  GH_V87_R2    32 registros (rotulos 2..5) -- limpo no
 *                       censo do V85 (mame_v49_ram.lua + tools/v85 mediram
 *                       0xFF7B00/40/80/C0 livres em 870 quadros de luta com
 *                       HUD+HITBOX); o dono historico, GH_V85_IMG, esta
 *                       desligado (knob default 0).
 * Nao encosta em: pilha privada 0xFF7D80..0xFF7EF0, knobs 0xFF7A20..0xFF7A3F,
 * GH_V40_SHA 0xFF7C00..0xFF7CFF, GH_V40_SLOT 0xFF7D00, GH_V40_CNT 0xFF7D08,
 * GH_V83_NOWRITE 0xFF7D10, flags 0xFF7F06/F37/F3C/F3D/F3E, GH_STATE
 * 0xFF8008, GH_V57_TICK 0xFF7A25, GH_V37_PREV 0xFF7F19.
 *
 * Registradores: todo ponto de entrada abre com `movem.l %d0-%d7/%a0-%a6` e
 * fecha com o mesmo `movem.l` (regra da V46 -- no caminho de desenho nunca se
 * reutiliza registrador vivo do chamador; os linhas .v46_hline/.v46_vline usam
 * %d6/%d7 como arranho).  A unica saida intencional he %a1, o cursor da fila,
 * que sai avancado dos 92 registros do painel -- exatamente o contrato do
 * caminho que substitimos (o chamador usa %a1 depois para as caixas/cauda).
 * ========================================================================*/

        .if GH_V87_HUD

/* --- janela de RAM e chaves ---------------------------------------------- */
        .equ    GH_V87_R3,      0x00ff7800  /* 28 registros = 224 B          */
        .equ    GH_V87_SNAP,    0x00ff78e0  /* 8 longs                        */
        .equ    GH_V87_DIAG,    0x00ff7900  /* contadores                     */
        .equ    GH_V87_R2,      0x00ff7b00  /* 32 registros = 256 B          */
        .equ    GH_V87_LAB0,    0x00ff7000  /* V89/V90: 16 registros = 128 B.
                                               V91: 30 registros (0xFF7000..
                                               0xFF70DF, dentro da janela
                                               censada limpa 0xFF7000..0xFF70FF;
                                               0xFF7100 ja e o cache das
                                               caixas, nao encostamos).        */
/* V91 - KNOB DA CELULA DE ROTULO.  8 = exatamente a V90 entregue (6F04A141,
 * celula de 8 glifos, rotulos 0,1 no LAB0 e 2..5 no R2).  9 ou 10 = celula
 * larga com os nomes inteiros e layout simetrico (0,1,2 no LAB0 e 3,4,5 no
 * R2).  O teto geometrico he 10: rotulo A em 0x66 + 10*8 = 0xB6 contra numero
 * A em 0xBE, e rotulo B em 0xCE + 80 = 0x11E contra numero B em 0x124.        */
        .equ    GH_V91_LN,      8
        .equ    GH_V87_PGST,    0x00ff7908  /* byte: GH_STATE do quadro atras */
        .equ    GH_V87_DIRTY,   0x00ff7909  /* byte: varrer o rastro uma vez  */
        .equ    GH_V87_TIC,     0x00ff790a  /* word: reforcador periodico     */
        .equ    GH_V87_HALF,    0x00ff790d  /* byte: contador do throttle     */
        .equ    GH_V87_DIV,     2           /* rebuild das secoes rapidas a
                                               cada DIV quadros (2, 4 ou 8).
                                               Compilacao, como GH_V86_CACHE
                                               e GH_V49_PG: o default do
                                               fonte he 2 e a bancada mede os
                                               chips fixos.                    */
        .equ    GH_V87_BFULL,   0x00ff7910  /* long: reconstrucoes completas  */
        .equ    GH_V87_BNUM,    0x00ff7914  /* long: secao dos numeros        */
        .equ    GH_V87_BTST,    0x00ff7918  /* long: secao barras+texto       */
        .equ    GH_V87_BLAB,    0x00ff791c  /* long: secao de rotulos         */
        .equ    GH_V87_GST,     0x00ff3002  /* byte: estado do ghost (banner) */
        .if     GH_V91_LN == 10
        .equ    GH_V87_NREC,    104         /* 16 + 30 + 30 + 28 (V91)       */
        .elseif GH_V91_LN == 9
        .equ    GH_V87_NREC,    98          /* 16 + 27 + 27 + 28             */
        .else
        .equ    GH_V87_NREC,    92          /* 16 + 16 + 32 + 28 (V90)       */
        .endif

        .equ    GH_V87_KCHAR,   0           /* sombra: id do personagem      */
        .equ    GH_V87_KLINE,   4           /* sombra: linha viva da fonte   */
        .equ    GH_V87_KCUR,    8           /* sombra: cursor do jogo        */
        .equ    GH_V87_KSA,     12          /* sombra: fontes 0..2           */
        .equ    GH_V87_KSB,     16          /* sombra: fontes 3..5           */
        .equ    GH_V87_KSTUN,   20          /* sombra: medidor<<8 | janela   */
        .equ    GH_V87_KLIM,    24          /* sombra: limite RESOLVIDO      */
        .equ    GH_V87_KGLOB,   28          /* sombra: estado global         */

/* --- posicoes (x dos numeros = 0xbe / 0x124; rotulos = 0x66 / 0xce) ------- */
        .equ    GH_V87_LXA,     0x0066
        .equ    GH_V87_LXB,     0x00ce
        .equ    GH_V87_NXA,     0x00be
        .equ    GH_V87_NXB,     0x0124
        .if     GH_V91_LN != 8
        .equ    GH_V87_LN,      GH_V91_LN   /* V91: nomes inteiros            */
        .else
        .equ    GH_V87_LN,      8           /* V89/V90: oito glifos           */
        .endif

/* --- dados puros: painel (6) + underlay (10) ------------------------------ *
 * Mesmas expressoes de gh_v28_painel (GH_V47_BAKED=1) e da tabela
 * fast_hud_underlay_v7, entao os 16 registros saem byte a byte os de hoje. */
.macro  UD87 i
        dc.l    (((0xE000 + 0x0058 + \i*0x20) << 16) + 0x0038)
        dc.l    0xf2701109
.endm
        .align  2
gh_v87_stat:
        dc.l    (((0xE000 + V47_PX0) << 16) + V47_PY)
        dc.l    ((((V45_B0_CODE + 1) & 0xffff) << 16) + ((V47_P1W - 1) << 8) + V45_PEN)
        dc.l    (((0xE000 + V47_PX1) << 16) + V47_PY)
        dc.l    (((V45_B1_CODE & 0xffff) << 16) + ((V47_P2W - 1) << 8) + V45_PEN)
        dc.l    (((0xE000 + V47_PX2) << 16) + 0x0058)
        dc.l    0xf2700109
        dc.l    (((0xE000 + V47_PX2 + 0x20) << 16) + 0x0058)
        dc.l    0xf2700109
        dc.l    (((0xE000 + V47_PX2 + 0x40) << 16) + 0x0058)
        dc.l    0xf2700109
        dc.l    0xe1980038
        dc.l    0xf2701109
        UD87    0
        UD87    1
        UD87    2
        UD87    3
        UD87    4
        UD87    5
        UD87    6
        UD87    7
        UD87    8
        UD87    9

/* --- tabela dos seis numeros em dois glifos, sem divu -------------------- *
 * 0..9 -> "<branco><digito>", 10..99 -> "<dezena><unidade>",
 * 100..255 -> "- -" (mesmo contrato de fast_decimal_state_v7). */
        .align  2
gh_v87_dec:
        .set    gv87v, 0
        .rept   256
        .if     gv87v < 10
        .byte   0xff, gv87v
        .elseif gv87v < 100
        .byte   gv87v / 10, gv87v % 10
        .else
        .byte   45, 45
        .endif
        .set    gv87v, gv87v + 1
        .endr

/* --- seis campos do ator por personagem (passo 8) ------------------------ *
 * word 6 (bytes 12 e 13 da linha): bit 1 = usa os azulejos digrafos de
 * rotulo ja assados (Boxer).  V89: `dc.w 2` poe o bit 1 no BYTE 13
 * (big-endian; o byte 12 e o alto, sempre 0), por isso o teste le o 13. */
/* V90: com GH_V90_CHAR=1 as tres tabelas vm de tools/v90_hud_chars.inc
 * (gerado por tools/v90_hud_chars.py), com um rotulo de especial real por
 * personagem.  O bloco abaixo he o que a V89 entregou: com o knob desligado
 * ele continua montando o chip 04208527 byte a byte. */
        .if GH_V90_CHAR == 0
        .align  2
gh_v87_off:
        .rept   10                          /* ids 0..9: ryu..sagat        */
        dc.w    0x16a, 0x16b, 0x169, 0x20a, 0x123, 0x5f, 0, 0
        .endr
        dc.w    0x0ce, 0x0d6, 0x10e, 0x12b, 0x124, 0x122, 2, 0  /* 10 boxer */
        .rept   6                           /* ids 11..16                  */
        dc.w    0x16a, 0x16b, 0x169, 0x20a, 0x123, 0x5f, 0, 0
        .endr

/* --- rotulos por personagem (passo 64: 6 x 8 caracteres + folga) --------- */
        .align  2
gh_v87_lut:
        .rept   10
        .ascii  "GOLPE   FORCA   FLAG    SUPER   DIZZY   STUN    "
        .byte   0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        .endr
        .ascii  "G.STRAIG G.UPPER HEADBUTTSTRAIGHTUPPER D SUPER   "   /* boxer */
        .byte   0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        .rept   6
        .ascii  "GOLPE   FORCA   FLAG    SUPER   DIZZY   STUN    "
        .byte   0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        .endr
        .endif  /* GH_V90_CHAR == 0 */

/* destinos dos seis rotulos: dois no bloco de baixo, quatro no de cima */
        .align  2
gh_v87_ldst:
        .if     GH_V91_LN == 10
/* V91: celula de 10 registros (80 B).  Rotulos 0,1,2 no bloco de baixo
 * (0xFF7000..0xFF70DF, dentro da janela censada limpa) e 3,4,5 no de cima
 * (0xFF7B00..0xFF7B8F).  30 + 30 = 60 registros de rotulo, sem folga: cada
 * registro vira um glifo, entao 10 glifos pagam 10 registros.               */
        dc.l    GH_V87_LAB0
        dc.l    GH_V87_LAB0 + 10 * 8
        dc.l    GH_V87_LAB0 + 20 * 8
        dc.l    GH_V87_R2
        dc.l    GH_V87_R2 + 10 * 8
        dc.l    GH_V87_R2 + 20 * 8
        .elseif GH_V91_LN == 9
        dc.l    GH_V87_LAB0
        dc.l    GH_V87_LAB0 + 9 * 8
        dc.l    GH_V87_LAB0 + 18 * 8
        dc.l    GH_V87_R2
        dc.l    GH_V87_R2 + 9 * 8
        dc.l    GH_V87_R2 + 18 * 8
        .else
        dc.l    GH_V87_LAB0
        dc.l    GH_V87_LAB0 + 8 * 8
        dc.l    GH_V87_R2
        dc.l    GH_V87_R2 + 8 * 8
        dc.l    GH_V87_R2 + 16 * 8
        dc.l    GH_V87_R2 + 24 * 8
        .endif

/* x,y dos seis rotulos e dos seis numeros */
        .align  2
gh_v87_lxy:
        dc.w    0x0066, 0x0040
        dc.w    0x0066, 0x004c
        dc.w    0x0066, 0x0058
        dc.w    0x00ce, 0x0040
        dc.w    0x00ce, 0x004c
        dc.w    0x00ce, 0x0058
        .align  2
gh_v87_nxy:
        dc.w    0x00be, 0x0040
        dc.w    0x00be, 0x004c
        dc.w    0x00be, 0x0058
        dc.w    0x0124, 0x0040
        dc.w    0x0124, 0x004c
        dc.w    0x0124, 0x0058

/* ==========================================================================
 * MICRO-EMISSORES: escrevem no BLOCO (%a0), nunca na fila.
 *   PUT87  um glifo da fonte.  Entrada %d3 = x, %d1 = y, %d2 = glifo,
 *          %a6 = linha da fonte.  Avanca %d3 em 8 (pitch) e %a0 em 8.
 *   PUT87X um registro arbitrario (%d4 = code, %d5 = attr).  Nao avanca %d3.
 *   ZAP87  registro zerado (transparente).
 * %d0 he o arranho dos tres (mesmo papel de %d3 em WREC2).
 * ========================================================================*/
.macro  PUT87
        move.l  %d3,%d0
        swap    %d0
        ori.l   #0xe0000000,%d0
        move.w  %d1,%d0
        move.l  %d0,(%a0)+
        ori.w   #0x8000,%d2
        move.l  %d2,%d0
        swap    %d0
        move.w  %a6,%d0
        move.l  %d0,(%a0)+
        addq.w  #8,%d3
.endm
.macro  PUT87X
        move.l  %d3,%d0
        swap    %d0
        ori.l   #0xe0000000,%d0
        move.w  %d1,%d0
        move.l  %d0,(%a0)+
        move.l  %d4,%d0
        swap    %d0
        move.w  %d5,%d0
        move.l  %d0,(%a0)+
.endm
.macro  ZAP87
        clr.l   (%a0)+
        clr.l   (%a0)+
.endm

/* ==========================================================================
 * gh_v87_blab - refaz os 48 registros de rotulo (16 em LAB0, 32 em R2).
 * Roda na primeira tela, quando muda a linha da fonte e quando muda o
 * PERSONAGEM.  Le o id em 0x3df(%a2), que he o mesmo deslocamento para P1
 * (0xFF8400+0x3DF = 0xFF87DF) e para P2 (0xFF8800+0x3DF = 0xFF8BDF).
 * ========================================================================*/
        .align  2
gh_v87_blab:
        movem.l %d0-%d7/%a0-%a6,-(%sp)   /* %a1 = cursor do chamador: VIVIO  */
        movea.w FONT_DRAW_WORD,%a6        /* linha viva, como no corpo atual */
        moveq   #0,%d7
        move.b  0x03df(%a2),%d7
        cmpi.w  #17,%d7                   /* id fora da tabela: linha 0      */
        bcs.s   .gh_v87_bid
        moveq   #0,%d7
.gh_v87_bid:
        lea     gh_v87_off,%a5
        move.l  %d7,%d0
        lsl.l   #4,%d0                    /* passo 16 (8 words)               */
        adda.l  %d0,%a5
        move.l  %d7,%d0
        lsl.l   #6,%d0                    /* passo 64                        */
        lea     gh_v87_lut,%a1
        adda.l  %d0,%a1
        btst    #1,13(%a5)                /* Boxer: digrafos assados. V89: a
                                             flag e a WORD 6 (`dc.w 2`), entao
                                             o bit esta no BYTE 13.  Com 12 o
                                             Boxer caia no caminho generico de
                                             um glifo por caractere e o painel
                                             saia entrelacado/truncado
                                             (docs/V89_HUD_REGRESSAO.md).    */
        bne.w   .gh_v87_baked
        lea     gh_v87_ldst,%a4
        lea     gh_v87_lxy,%a3
        moveq   #5,%d6                    /* seis rotulos                    */
.gh_v87_bl:
        move.l  (%a4)+,%a0                /* destino: 8 registros            */
        move.w  (%a3)+,%d3                /* x                               */
        move.w  (%a3)+,%d1                /* y                               */
        moveq   #GH_V87_LN-1,%d5          /* oito caracteres                 */
.gh_v87_bc:
        move.b  (%a1),%d2
        beq.s   .gh_v87_bs
        addq.l  #1,%a1
        cmpi.b  #32,%d2
        beq.s   .gh_v87_bs
        cmpi.b  #48,%d2
        blo.s   .gh_v87_bg
        cmpi.b  #57,%d2
        bhi.s   .gh_v87_bg
        subi.b  #48,%d2                   /* digito = azulejo 0..9           */
        bra.s   .gh_v87_bg
.gh_v87_bs:
        addq.w  #8,%d3                    /* espaco/fim: avanca sem emitir   */
        ZAP87
        .if GH_V90_CHAR
        dbra    %d5,.gh_v87_bc            /* V90: oito voltas exatas.  A V89
                                             tinha `subq.w #1,%d5 / bne.s`
                                             com %d5 = GH_V87_LN-1 = 7, ou
                                             seja SETE voltas: o oitavo
                                             caractere do rotulo nunca era
                                             lido, %a1 (cursor do texto) e
                                             %a0 (slot do bloco) atrasavam um
                                             por rotulo e o x, que so he
                                             recarregado no comeco da linha,
                                             saia escalonada (+8 px por
                                             rotulo).  E a causa real do
                                             "SUPE / R / DIZ / ZY" dos ids
                                             nao-Boxer (docs/V89_HUD_REGRESSAO
                                             .md secao 6.4 dizia que era
                                             caminho nativo residual: nao era,
                                             eram estes registros na fila, com
                                             attr = linha da fonte 0x001a/
                                             0x001b, que o filtro de caneta do
                                             gate da V89 nao deixava ver).    */
        .else
        subq.w  #1,%d5
        bne.s   .gh_v87_bc                /* V89: sete voltas (comportamento
                                             congelado para o knob desligado)  */
        .endif
        bra.s   .gh_v87_bnext
.gh_v87_bg:
        andi.w  #0x00ff,%d2
        PUT87
        .if GH_V90_CHAR
        dbra    %d5,.gh_v87_bc            /* V90: idem                        */
        .else
        subq.w  #1,%d5
        bne.s   .gh_v87_bc
        .endif
.gh_v87_bnext:
        dbra    %d6,.gh_v87_bl
        addq.l  #1,GH_V87_BLAB
        movem.l (%sp)+,%d0-%d7/%a0-%a6
        rts
.gh_v87_baked:
        /* os seis registros de sempre (oumm = linha da fonte) e o resto
         * da area de rotulo zerado. */
        move.l  %a6,%d3
        lea     fast_hud_labels_v7,%a1
        lea     GH_V87_LAB0,%a0
        moveq   #5,%d6
.gh_v87_bk:
        move.l  (%a1)+,%d0
        move.l  (%a1)+,%d1
        or.w    %d3,%d1
        move.l  %d0,(%a0)+
        move.l  %d1,(%a0)+
        dbra    %d6,.gh_v87_bk
        moveq   #0,%d0
        .if     GH_V91_LN == 10
        moveq   #23,%d6                   /* V91: faltam 24 dos 30 de LAB0     */
        .elseif GH_V91_LN == 9
        moveq   #20,%d6                   /* V91: faltam 21 dos 27 de LAB0     */
        .else
        moveq   #9,%d6                    /* faltam 10 registros em LAB0       */
        .endif
.gh_v87_bzk:
        move.l  %d0,(%a0)+
        move.l  %d0,(%a0)+
        dbra    %d6,.gh_v87_bzk
        lea     GH_V87_R2,%a0             /* e os de R2                        */
        .if     GH_V91_LN == 10
        moveq   #14,%d6                   /* V91: 30 registros = 15 voltas     */
        .elseif GH_V91_LN == 9
        moveq   #12,%d6                   /* V91: 26 dos 27; falta 1 abaixo   */
        .else
        moveq   #15,%d6                   /* V90: 32 registros = 16 voltas     */
        .endif
.gh_v87_bz:
        move.l  %d0,(%a0)+
        move.l  %d0,(%a0)+
        move.l  %d0,(%a0)+
        move.l  %d0,(%a0)+
        dbra    %d6,.gh_v87_bz
        .if     GH_V91_LN == 9
        move.l  %d0,(%a0)+                /* 27 e impar: o ultimo registro     */
        move.l  %d0,(%a0)+
        .endif
        addq.l  #1,GH_V87_BLAB
        movem.l (%sp)+,%d0-%d7/%a0-%a6
        rts

/* ==========================================================================
 * gh_v87_bnum - os 12 registros dos seis numeros.  Quatro leituras de byte
 * por campo no maximo (offset da tabela + byte do ator) e a tabela
 * gh_v87_dec no lugar do divu de fast_decimal_state_v7.
 * ========================================================================*/
        .align  2
gh_v87_bnum:
        movem.l %d0-%d7/%a0-%a6,-(%sp)   /* idem: %a1 he o cursor da fila    */
        movea.w FONT_DRAW_WORD,%a6
        moveq   #0,%d7
        move.b  0x03df(%a2),%d7
        cmpi.w  #17,%d7
        bcs.s   .gh_v87_nbid
        moveq   #0,%d7
.gh_v87_nbid:
        .if GH_V90_CHAR
/* --------------------------------------------------------------------------
 * V90b - painel por PERSONAGEM, so para os ids SEM digrafo assado.
 *
 * POR QUE O BOXER SAI DAQUI.  A etapa 1 (chip 6B4B4C0B) tinha um ramo
 * proprio para o Boxer (.gh_v90_nk) que era "igual" ao corpo da V89 mas nao
 * era: faltava o `moveq #0,%d0` que a V89 faz antes de `move.w (%a5)+,%d0`.
 * PUT87 devolve %d0 = 0xe0XX_YYYY (o registro de posicao) e o `move.w`
 * preserva a palavra alta; o `andi.w #0xff` limpa SO os bits 8-15.  O
 * indice entregue a .gh_v90_n2 chegava a ~2^24, o `lsl #1` dobrava o lixo
 * e o par de bytes era lido FORA da tabela gh_v87_dec (512 B).  Medido na
 * bancada com o proprio 6B4B4C0B, Boxer id 10, P1, chave gravada em
 * GH_V87_SNAP = 00020200/00020202 (as seis cargas lidas certas, 2/2/0/2/2/2):
 * os pares sairam (ff,ff) no campo 2, (57,51)="WQ" no 3, (00,00)="00" no 4
 * e (ff,ff) no 6 -- nenhum desses pares existe na tabela.  Campos 1 e 5
 * escaparam porque %d0 ainda estava limpo pelo `lsl.l #3` do prefixo.  Da
 * o "1 no lugar de 2", o "00" e o lixo colado em SUPER que a foto mostra.
 * Aqui o Boxer nao tem ramo: ele salta para .gh_v87_nstart, o corpo da V89
 * congelado, instrucao por instrucao -- que e a garantia do golden.
 *
 * OS OUTROS IDS usam a tabela gerada (tools/v90_hud_chars.py):
 *   gh_v87_off[id]  as seis fontes da CHAVE; word 6 bit 1 = digrafos assados
 *   gh_v90_fam[id]  0x00..0x7f = familia do especial daquele slot
 *                   0xfe = numero direto (medidor de super, +0x20A)
 *                   0xff = slot vazio (dois registros zerados)
 * Regra do numero, sem digito solto: todo campo emite DOIS registros, como
 * no corpo V89.  Familia armada no canal -> forca (+0x16B); canal desligado
 * ou familia diferente -> traco '-'; slot vazio -> nada.  Roda so na
 * RECONSTRUCAO da chave, nunca no caminho de todo quadro.
 * ------------------------------------------------------------------------*/
        move.l  %d7,%d0
        lsl.l   #4,%d0
        lea     gh_v87_off,%a5
        adda.l  %d0,%a5
        btst    #1,13(%a5)                /* word 6 no BYTE 13 (big-endian): */
        bne.w   .gh_v87_nstart            /* digrafos assados = Boxer = V89   */
        move.l  %d7,%d0
        lsl.l   #3,%d0
        lea     gh_v90_fam,%a1
        adda.l  %d0,%a1
        lea     GH_V87_R3,%a0             /* registros 0..11 do bloco         */
        lea     gh_v87_nxy,%a3            /* x,y dos seis campos              */
        moveq   #0,%d6
        move.b  0x0169(%a2),%d6           /* flag do canal de reversao        */
        beq.s   .gh_v90_noarm
        moveq   #0,%d6
        move.b  0x016a(%a2),%d6           /* familia armada no canal          */
        bra.s   .gh_v90_arm
.gh_v90_noarm:
        moveq   #-1,%d6                   /* 0x..ff: nenhuma familia 00..7f */
.gh_v90_arm:
        moveq   #0,%d7                    /* V90b: move.b nao limpa a palavra */
        move.b  0x016b(%a2),%d7           /* forca armada (0/2/4)             */
        moveq   #5,%d4
.gh_v90_gn:
        move.b  (%a1)+,%d5                /* quem rege este slot              */
        move.w  (%a3)+,%d3
        move.w  (%a3)+,%d1
        cmpi.b  #0xff,%d5
        beq.s   .gh_v90_vazio
        cmpi.b  #0xfe,%d5
        beq.s   .gh_v90_super
        cmp.b   %d6,%d5
        bne.s   .gh_v90_traco
        move.l  %d7,%d0                   /* forca do especial armado         */
        bsr.w   .gh_v90_n2
        bra.s   .gh_v90_next
.gh_v90_super:
        moveq   #0,%d0                    /* V90b: long limpo antes do byte    */
        move.b  0x020a(%a2),%d0           /* medidor de super do ator          */
        bsr.w   .gh_v90_n2
        bra.s   .gh_v90_next
.gh_v90_traco:
        moveq   #0x2d,%d2                 /* '-': especial nao armado         */
        PUT87
        ZAP87                             /* V90b: DOIS registros por campo.   */
        bra.s   .gh_v90_next              /* A etapa 1 emitia um, e do traco   */
                                          /* pra frente o bloco inteiro        */
                                          /* deslocava um slot (x=0xc6/0x12c). */
.gh_v90_vazio:
        ZAP87
        ZAP87
.gh_v90_next:
        dbra    %d4,.gh_v90_gn
.gh_v90_fim:
        addq.l  #1,GH_V87_BNUM
        movem.l (%sp)+,%d0-%d7/%a0-%a6
        rts
/* um numero em dois glifos pela tabela gh_v87_dec (sem divu, digito unico na
 * coluna da dezena -- mesma regra do nativo, causa 3 da V89) */
.gh_v90_n2:
        lsl.l   #1,%d0
        lea     gh_v87_dec,%a4
        adda.l  %d0,%a4
        moveq   #0,%d2
        move.b  (%a4),%d2
        cmpi.w  #0xff,%d2
        beq.s   .gh_v90_n2b
        andi.w  #0x00ff,%d2
        PUT87                             /* dezena                            */
        moveq   #0,%d2
        move.b  1(%a4),%d2
        PUT87                             /* unidade                           */
        rts
.gh_v90_n2b:
        moveq   #0,%d2
        move.b  1(%a4),%d2
        PUT87
        ZAP87
        rts
        .endif  /* GH_V90_CHAR */
/* ==========================================================================
 * .gh_v87_nstart - o corpo da V89, CONGELADO.  Com GH_V90_CHAR=0 ele he o
 * unico caminho (chip 04208527, byte a byte); com GH_V90_CHAR=1 he o caminho
 * de quem tem digrafos assados (Boxer, id 10), alcancado pelo ramo acima.
 * ========================================================================*/
.gh_v87_nstart:
        lea     gh_v87_off,%a5            /* V89: seis campos diretos por    */
        move.l  %d7,%d0                   /* personagem, sem regra de familia */
        lsl.l   #4,%d0
        adda.l  %d0,%a5
        lea     GH_V87_R3,%a0             /* registros 0..11                 */
        lea     gh_v87_nxy,%a3
        moveq   #5,%d6                    /* seis campos                     */
.gh_v87_nl:
        moveq   #0,%d4
        move.w  (%a5)+,%d4                /* offset do campo deste personagem*/
        move.b  (%a2,%d4.w),%d4           /* valor 0..255                    */
        andi.w  #0x00ff,%d4               /* V89: `move.b` NAO limpa o byte
                                             alto; sem isto o offset (0x10e,
                                             0x124, 0x122...) fica como 0x01XX
                                             e o indice da tabela de digitos
                                             sai da tabela (glifo 'i'/'j' no
                                             lugar do numero).               */
        move.w  (%a3)+,%d3                /* x                               */
        move.w  (%a3)+,%d1                /* y                               */
        lsl.l   #1,%d4                    /* x2 na tabela de digitos         */
        lea     gh_v87_dec,%a1
        adda.l  %d4,%a1
        moveq   #0,%d2
        move.b  (%a1),%d2
        cmpi.w  #0xff,%d2
        beq.s   .gh_v87_nblank
        andi.w  #0x00ff,%d2
        PUT87                             /* dezena                          */
        moveq   #0,%d2
        move.b  1(%a1),%d2
        PUT87                             /* unidade                         */
        dbra    %d6,.gh_v87_nl
        addq.l  #1,GH_V87_BNUM
        movem.l (%sp)+,%d0-%d7/%a0-%a6
        rts
.gh_v87_nblank:
        moveq   #0,%d2
        move.b  1(%a1),%d2
        PUT87                             /* V89: como no nativo, o digito de
                                             um algarismo he a COLUNA DA
                                             DEZENA (esquerda); o slot sobra-
                                             te vira registro zerado.        */
        ZAP87
        dbra    %d6,.gh_v87_nl
        addq.l  #1,GH_V87_BNUM
        movem.l (%sp)+,%d0-%d7/%a0-%a6
        rts

/* ==========================================================================
 * gh_v87_btst - barras de stun do P2 (4 registros), terceira linha (7),
 * divisa (1) e folga zerada (4): registros 12..27 do bloco.
 * A matematica he a de .gh_v47_bar / .gh_v21_num, mas so roda quando o
 * stun, o limite ou o estado global mudam -- nao todo quadro.
 * ========================================================================*/
        .align  2
gh_v87_btst:
        movem.l %d0-%d7/%a0-%a6,-(%sp)
        movea.w FONT_DRAW_WORD,%a6
        move.l  %a1,-(%sp)                /* %a1 vivo: guardado, nao usado   */
        lea     GH_V87_R3+12*8,%a0        /* registro 12                     */
        movea.l %a0,%a3
        moveq   #0,%d0
        moveq   #15,%d1
.gh_v87_bz0:
        move.l  %d0,(%a3)+
        move.l  %d0,(%a3)+
        dbra    %d1,.gh_v87_bz0           /* 32 longs = 16 registros         */
        moveq   #0,%d7
        move.b  V21_P2_STEP,%d7
        andi.w  #0x001e,%d7
        movea.l #V21_LIMITAB,%a1
        move.w  (%a1,%d7.w),%d7
        tst.w   %d7
        bne.s   .gh_v87_lim
        moveq   #34,%d7
.gh_v87_lim:
        cmpi.w  #0x000a,0x00ff8008        /* as barras so existem na luta    */
        bne.w   .gh_v87_txt
        moveq   #0,%d4
        move.b  GH20_P2M,%d4
        move.l  %d7,%d5
        move.l  #V21_X,%d3
        move.w  #V21_Y_M,%d1
        jsr     .gh_v87_barw
        moveq   #0,%d4
        move.b  GH20_P2L,%d4
        move.l  #V21_POOL_FULL,%d5
        move.l  #V21_X,%d3
        move.w  #V21_Y_L,%d1
        jsr     .gh_v87_barw
.gh_v87_txt:
        moveq   #0,%d4
        move.b  GH20_P2M,%d4
        move.l  #V21_TXT_M,%d3
        move.w  #V21_Y_T,%d1
        jsr     .gh_v87_fmt
        moveq   #0x2f,%d2                 /* barra "/"                       */
        PUT87
        move.l  %d7,%d4
        jsr     .gh_v87_fmt
        moveq   #0,%d4
        move.b  GH20_P2L,%d4
        cmpi.w  #99,%d4
        bcs.s   .gh_v87_win
        moveq   #99,%d4
.gh_v87_win:
        move.l  #V21_TXT_WIN,%d3
        move.w  #V21_Y_T,%d1
        jsr     .gh_v87_fmt
        move.l  #(((0xE000 + V33_DIV_X) << 16) + (V33_DIV_Y + V45_YEXT)),%d0
        move.l  #((V45_VCOL << 16) + (0x2000 + V33_DIV_ATTR)),%d1
        move.l  %d0,(%a0)+                /* divisa por ultimo               */
        move.l  %d1,(%a0)+
        moveq   #0,%d0
        move.l  %d0,(%a0)+                /* folga zerada (4 registros)      */
        move.l  %d0,(%a0)+
        move.l  %d0,(%a0)+
        move.l  %d0,(%a0)+
        move.l  %d0,(%a0)+
        move.l  %d0,(%a0)+
        move.l  %d0,(%a0)+
        move.l  %d0,(%a0)+
        addq.l  #1,GH_V87_BTST
        move.l  (%sp)+,%a1
        movem.l (%sp)+,%d0-%d7/%a0-%a6
        rts

/* um numero em dois glifos, pela tabela gh_v87_dec (sem divu) */
.gh_v87_fmt:
        lsl.l   #1,%d4
        lea     gh_v87_dec,%a1
        adda.l  %d4,%a1
        moveq   #0,%d2
        move.b  (%a1),%d2
        cmpi.w  #0xff,%d2
        beq.s   .gh_v87_fblank
        andi.w  #0x00ff,%d2
        PUT87
        moveq   #0,%d2
        move.b  1(%a1),%d2
        PUT87
        rts
.gh_v87_fblank:
        moveq   #0,%d2
        move.b  1(%a1),%d2
        PUT87                             /* V89: mesma regra da linha acima */
        ZAP87
        rts

/* uma barra de stun em dois registros (par + rabo impar), como .gh_v47_bar */
.gh_v87_barw:
        move.l  %d4,%d0
        mulu.w  #V21_SEG,%d0
        divu.w  %d5,%d0
        move.w  %d0,%d6
        cmpi.w  #V21_SEG,%d6
        bcs.s   .gh_v87_kk
        moveq   #V21_SEG,%d6
.gh_v87_kk:
        move.l  %d4,%d2
        mulu.w  #V30_RAMPC,%d2
        divu.w  %d5,%d2
        move.w  %d2,%d0
        cmpi.w  #V30_RAMPC-1,%d0
        bcs.s   .gh_v87_bb
        moveq   #V30_RAMPC-1,%d0
.gh_v87_bb:
        tst.w   %d6
        beq.w   .gh_v87_bw_ret
        ori.w   #V45_YEXT,%d1
        move.l  %d0,%d2
        add.l   %d0,%d2
        add.l   %d0,%d2
        add.l   %d2,%d2                   /* balde*6 = passo da GH_V47_TAB   */
        lea     GH_V47_TAB,%a1
        adda.l  %d2,%a1
        move.l  %d3,%a2
        addq.l  #4,%a2                    /* x da trilha = V21_X + 4          */
        move.w  %d6,%d2
        lsr.w   #1,%d2                    /* pares de azulejos               */
        beq.s   .gh_v87_bw_tail
        move.l  %d2,%d0
        subq.l  #1,%d0
        lsl.l   #8,%d0                    /* attr: nx = pares-1              */
        move.w  2(%a1),%d5
        andi.l  #0xff,%d5
        or.l    %d0,%d5
        move.w  (%a1),%d4
        move.l  %a2,%d3
        PUT87X
        move.l  %d2,%d0
        lsl.l   #4,%d0
        add.l   %d0,%a2
.gh_v87_bw_tail:
        btst    #0,%d6
        beq.s   .gh_v87_bw_ret
        move.w  2(%a1),%d5
        andi.l  #0xff,%d5
        move.w  4(%a1),%d4
        move.l  %a2,%d3
        PUT87X
.gh_v87_bw_ret:
        adda.l  #16,%a0
        rts

/* ==========================================================================
 * gh_v87_hud - o caminho de todo quadro.
 * Entrada: %a1 = cursor da fila (OBJ_FIRST), %a2 = base do ator, %a4 = linha
 * viva da fonte.  Saida: %a1 avancado dos 92 registros.
 * Custo no estado estacionario: oito leituras + oito comparacoes + 23 grupos
 * de movem.  Nenhuma multiplicacao, divisao ou varredura.
 * ========================================================================*/
        .align  2
gh_v87_hud:
        movem.l %d0-%d7/%a0-%a6,-(%sp)
        moveq   #0,%d0
        move.b  0x03df(%a2),%d0           /* id do personagem               */
        move.l  %a4,%d1                   /* linha viva da fonte            */
        move.l  %a1,%d2                   /* cursor (so copiado adiante)    */
        moveq   #0,%d2                    /* throttle: %d2 = 0 -> reconstrói  */
        move.b  GH_V87_HALF,%d2
        addq.b  #1,%d2
        cmpi.b  #GH_V87_DIV,%d2
        bcs.s   .gh_v87_thr
        moveq   #0,%d2
.gh_v87_thr:
        move.b  %d2,GH_V87_HALF
        movea.l #gh_v87_off,%a5
        move.l  %d0,%d6
        lsl.l   #4,%d6                    /* passo 16                         */
        adda.l  %d6,%a5
        move.l  %a5,%a4                   /* as seis leituras viram dois longs*/
        moveq   #0,%d3
        moveq   #2,%d6
.gh_v87_k1:
        moveq   #0,%d5
        move.w  (%a4)+,%d5                /* offset do campo                   */
        move.b  (%a2,%d5.w),%d5           /* valor no ator                     */
        andi.w  #0x00ff,%d5               /* V89: idem move.b (ver .gh_v87_nl) */
        lsl.l   #8,%d3
        or.l    %d5,%d3
        dbra    %d6,.gh_v87_k1
        moveq   #0,%d4
        moveq   #2,%d6
.gh_v87_k2:
        moveq   #0,%d5
        move.w  (%a4)+,%d5
        move.b  (%a2,%d5.w),%d5
        andi.w  #0x00ff,%d5               /* V89: idem move.b (ver .gh_v87_nl) */
        lsl.l   #8,%d4
        or.l    %d5,%d4
        dbra    %d6,.gh_v87_k2
        moveq   #0,%d5
        move.w  GH20_P2M,%d5              /* medidor<<8 | janela            */
        move.b  V21_P2_STEP,%d6
        andi.w  #0x001e,%d6
        movea.l #V21_LIMITAB,%a0
        move.w  (%a0,%d6.w),%d6           /* limite RESOLVIDO, nao o indice */
        moveq   #0,%d7
        move.w  0x00ff8008,%d7            /* estado global                  */
        cmp.l   GH_V87_SNAP+GH_V87_KCHAR,%d0
        bne.w   .gh_v87_all
        cmp.l   GH_V87_SNAP+GH_V87_KLINE,%d1
        bne.w   .gh_v87_all
        cmp.l   GH_V87_SNAP+GH_V87_KSA,%d3
        bne.w   .gh_v87_num
        cmp.l   GH_V87_SNAP+GH_V87_KSB,%d4
        bne.w   .gh_v87_num
        cmp.l   GH_V87_SNAP+GH_V87_KSTUN,%d5
        bne.w   .gh_v87_bar
        cmp.l   GH_V87_SNAP+GH_V87_KLIM,%d6
        bne.w   .gh_v87_bar
        cmp.l   GH_V87_SNAP+GH_V87_KGLOB,%d7
        bne.w   .gh_v87_bar
        tst.w   GH_V87_TIC                /* reforcador: 1 a cada 256        */
        beq.w   .gh_v87_all
        bra.w   .gh_v87_copia
.gh_v87_all:
        bsr.w   .gh_v87_stash
        move.b  #1,GH_V87_DIRTY           /* mudou personagem ou linha da
                                             fonte: varre o rastro uma vez.
                                             O cursor NAO esta na chave: o
                                             bloco he sempre copiado onde %a1
                                             aponta, entao movimento do cursor
                                             nao pede reconstrucao (a V87c
                                             mediau 44 na fase 1100 por causa
                                             disso) */
        jsr     gh_v87_blab
        jsr     gh_v87_bnum
        jsr     gh_v87_btst
        addq.l  #1,GH_V87_BFULL
        move.w  #255,GH_V87_TIC
        bra.w   .gh_v87_copia
.gh_v87_num:
        /* Throttle: com o P2 atacando as seis fontes mudam em quase todo
         * quadro.  Reconstruir a secao a cada DOIS quadros corta o custo da
         * fase com hitbox sem tirar o painel da tela em quadro nenhum -- o
         * bloco inteiro continua copiado todo quadro (nada de flicker); so
         * atrasa um quadro a troca de digito/barra.  A sombra so he gravada
         * quando reconstruimos de verdade: no quadro pulado a chave continua
         * diferente e o rebuild acontece no quadro seguinte. */
        tst.b   %d2
        bne.s   .gh_v87_copia
        bsr.w   .gh_v87_stash
        jsr     gh_v87_bnum
        move.w  #255,GH_V87_TIC
        bra.w   .gh_v87_copia
.gh_v87_bar:
        tst.b   %d2                       /* mesmo throttle das barras      */
        bne.s   .gh_v87_copia
        bsr.w   .gh_v87_stash
        jsr     gh_v87_btst
        move.w  #255,GH_V87_TIC
        bra.w   .gh_v87_copia
.gh_v87_stash:
        move.l  %d0,GH_V87_SNAP+GH_V87_KCHAR
        move.l  %d1,GH_V87_SNAP+GH_V87_KLINE
        move.l  %d2,GH_V87_SNAP+GH_V87_KCUR
        move.l  %d3,GH_V87_SNAP+GH_V87_KSA
        move.l  %d4,GH_V87_SNAP+GH_V87_KSB
        move.l  %d5,GH_V87_SNAP+GH_V87_KSTUN
        move.l  %d6,GH_V87_SNAP+GH_V87_KLIM
        move.l  %d7,GH_V87_SNAP+GH_V87_KGLOB
        rts
.gh_v87_copia:
        subq.w  #1,GH_V87_TIC
        movea.l %a1,%a3
        adda.l  #0x8000,%a3               /* espelho no outro banco         */
        lea     gh_v87_stat,%a0           /* 16 registros: painel+underlay  */
        moveq   #3,%d7
.gh_v87_c1:
        movem.l (%a0)+,%d0-%d5/%a4/%a5
        movem.l %d0-%d5/%a4/%a5,(%a1)
        movem.l %d0-%d5/%a4/%a5,(%a3)
        lea     32(%a1),%a1
        lea     32(%a3),%a3
        dbra    %d7,.gh_v87_c1
        lea     GH_V87_LAB0,%a0           /* 16 (V90) / 27 (LN9) / 30 (LN10) */
        .if     GH_V91_LN == 10
        moveq   #6,%d7                    /* 7 grupos de 4 = 28, +2 abaixo   */
        .elseif GH_V91_LN == 9
        moveq   #5,%d7                    /* 6 grupos de 4 = 24, +3 abaixo   */
        .else
        moveq   #3,%d7                    /* V89: 4 grupos = 16              */
        .endif
.gh_v87_c2:
        movem.l (%a0)+,%d0-%d5/%a4/%a5
        movem.l %d0-%d5/%a4/%a5,(%a1)
        movem.l %d0-%d5/%a4/%a5,(%a3)
        lea     32(%a1),%a1
        lea     32(%a3),%a3
        dbra    %d7,.gh_v87_c2
        .if     GH_V91_LN == 10           /* sobram 2 registros = 30         */
        movem.l (%a0)+,%d0-%d3
        movem.l %d0-%d3,(%a1)
        movem.l %d0-%d3,(%a3)
        lea     16(%a1),%a1
        lea     16(%a3),%a3
        .elseif GH_V91_LN == 9            /* sobram 3 registros = 27         */
        movem.l (%a0)+,%d0-%d5
        movem.l %d0-%d5,(%a1)
        movem.l %d0-%d5,(%a3)
        lea     24(%a1),%a1
        lea     24(%a3),%a3
        .endif
        lea     GH_V87_R2,%a0             /* 32 (V90) / 27 (LN9) / 30 (LN10) */
        .if     GH_V91_LN == 10
        moveq   #6,%d7                    /* 7 grupos de 4 = 28, +2 abaixo   */
        .elseif GH_V91_LN == 9
        moveq   #5,%d7                    /* 6 grupos de 4 = 24, +3 abaixo   */
        .else
        moveq   #7,%d7                    /* V89: 8 grupos = 32              */
        .endif
.gh_v87_c3:
        movem.l (%a0)+,%d0-%d5/%a4/%a5
        movem.l %d0-%d5/%a4/%a5,(%a1)
        movem.l %d0-%d5/%a4/%a5,(%a3)
        lea     32(%a1),%a1
        lea     32(%a3),%a3
        dbra    %d7,.gh_v87_c3
        .if     GH_V91_LN == 10           /* sobram 2 registros = 30         */
        movem.l (%a0)+,%d0-%d3
        movem.l %d0-%d3,(%a1)
        movem.l %d0-%d3,(%a3)
        lea     16(%a1),%a1
        lea     16(%a3),%a3
        .elseif GH_V91_LN == 9            /* sobram 3 registros = 27         */
        movem.l (%a0)+,%d0-%d5
        movem.l %d0-%d5,(%a1)
        movem.l %d0-%d5,(%a3)
        lea     24(%a1),%a1
        lea     24(%a3),%a3
        .endif
        lea     GH_V87_R3,%a0             /* 28 registros: restos do bloco  */
        moveq   #6,%d7
.gh_v87_c4:
        movem.l (%a0)+,%d0-%d5/%a4/%a5
        movem.l %d0-%d5/%a4/%a5,(%a1)
        movem.l %d0-%d5/%a4/%a5,(%a3)
        lea     32(%a1),%a1
        lea     32(%a3),%a3
        dbra    %d7,.gh_v87_c4
        tst.b   GH_V87_DIRTY
        beq.s   .gh_v87_fim
        /* Uma vez por luta (mudou personagem/linha/cursor): zera o rastro
         * que sobrou entre o fim do bloco e o teto da cauda, nos dois
         * bancos.  He a unica varredura do caminho, e nao roda em regime. */
        clr.b   GH_V87_DIRTY
        moveq   #0,%d0
        movea.l %a1,%a0
        movea.l %a0,%a6
        adda.l  #0x8000,%a6
.gh_v87_cl:
        move.l  %d0,(%a0)
        move.l  %d0,4(%a0)
        move.l  %d0,(%a6)
        move.l  %d0,4(%a6)
        lea     8(%a0),%a0
        lea     8(%a6),%a6
        cmpa.l  #GH_V37_LIMIT,%a0         /* teto do painel: pool das caixas
                                             comeca em 0x701900, intocavel    */
        bcs.s   .gh_v87_cl
.gh_v87_fim:
        move.b  #GH_V87_NREC,GH_V37_PREV   /* contrato do rastro: o trim do
                                             jogo limpa GH_V37_PREV registros
                                             quando o painel nao desenha (o
                                             controle anuncia 34, o bloco de
                                             agora tem 92) */
        movem.l (%sp)+,%d0-%d7/%a0-%a6
        rts

        .endif  /* GH_V87_HUD */
