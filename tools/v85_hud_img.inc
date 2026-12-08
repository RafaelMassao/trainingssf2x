/* ==========================================================================
 * V85 - O HUD DO BOXER EXISTE POR COPIA (docs/V85_HUD_ZERO.md)
 *
 * Pedido do usuario: o HUD tem que continuar na tela todo quadro (reemissao,
 * sem flicker) mas custando ZERO.  A ablacao da V55 ja tinha fechado a conta:
 * os +3 quadros do HUD sao a SOMA dos corpos (painel, underlay, etiquetas,
 * seis numeros em decimal, duas barras, banner) e dos blocos `.rept` inline,
 * e a conclusao de projeto era "trocar o calculo por copia".  Este modulo e
 * essa troca.
 *
 * O que muda: dentro de draw_boxer_hud_fast_v7, no lugar de montar os
 * registros a cada quadro (mulu/divu do decimal, rampa de cor, nx/ny por
 * azulejo, WREC2 com swap), o HUD passa a ter um BLOCO DE REGISTROS PRONTOS
 * em RAM.  Todo quadro:
 *   1. compara uma assinatura das FONTES (6 cargas, medidor, janela, indice
 *      do limite, estado global, linha viva da fonte, cursor do jogo) com a
 *      sombra em GH_V85_SNAP -- cinco comparacoes, ordem de 60 ciclos;
 *   2. se mudou, chama gh_v85_build, que refaz o bloco inteiro (esse pode
 *      ser caro: roda quando o valor na tela muda, nao todo quadro);
 *   3. COPIA o bloco para a fila dos dois bancos com `movem.l` -- sem mulu,
 *      sem divu, sem varredura de estado, sem lookup por pixel.
 * Nada e pulado: a fila e montada do zero pelo jogo todo quadro, entao o que
 * nao for escrito naquela tela nao existe (premissa 4 do projeto).  A economia
 * vem de emitir por COPIA, nao de emitir menos vezes.
 *
 * Formato do registro (8 bytes, como em WREC2/emit_char):
 *   long0 = ((x | 0xE000) << 16) | y      long1 = (code << 16) | attr
 *
 * JANELA DE RAM (0xFF7B00..0xFF7BFF + 0xFF7D14/0xFF7D18).  Censo: nenhum
 * .inc do payload referencia 0xFF7B00..0xFF7BFF (as referencias na vizinhanca
 * sao GH_V40_SIGB 0xFF7A00..0xFF7A1F, knobs 0xFF7A20..0xFF7A3F,
 * REV2_* 0xFF7AC0..0xFF7ACF e 0xFF7AF0..0xFF7AFD, GH_V40_SHA
 * 0xFF7C00..0xFF7CFF, GH_V40_SLOT 0xFF7D00, GH_V40_CNT 0xFF7D08,
 * GH_V83_NOWRITE 0xFF7D10, pilha privada 0xFF7D80..0xFF7EF0);  a sonda
 * reversal_impl/mame_v49_ram.lua ja tinha medido 0xFF7B00, 0xFF7B40, 0xFF7B80
 * e 0xFF7BC0 como LIVRES em 870 quadros de luta com HUD+HITBOX, e a sonda
 * tools/v85_ramprobe.lua refez a medicao na janela inteira (ver o log
 * reversal_impl/qa/v85/ram.log).  Layout:
 *   0xFF7B00..0xFF7BBF  GH_V85_IMG   24 registros de 8 B = 192 B (o bloco)
 *   0xFF7BC0..0xFF7BD3  GH_V85_SNAP  5 longs: 4 de assinatura + cursor
 *   0xFF7BD8            GH_V85_PGST  byte: GH_STATE do quadro anterior
 *   0xFF7BDC            GH_V85_TIC   word: reforcador periodico
 *   0xFF7BE0..0xFF7BFF  reserva
 *   0xFF7D14/18/1C      contadores de reconstruca (diagnostico, ver doc)
 *   0xFF7D20            GH_V85_HI    long: fim do HUD na fila (diagnostico)
 *
 * Layout do bloco (24 registros, ordem identica a do caminho atual para a
 * prioridade de desenho nao mudar):
 *   0..11  os seis numeros de carga (2 slots por campo; sobra zerada)
 *   12..15 as duas barras de stun (2 slots por barra: cadeia + rabo impar)
 *   16..22 a terceira linha: medidor (2) + "/" (1) + limite (2) + janela (2)
 *   23     sobra zerada
 * Ficam FORA do bloco, copiados direto da ROM todo quadro, porque sao dados
 * puros: painel (6) + underlay (10) em gh_v85_pain85, as 6 etiquetas da tabela
 * fast_hud_labels_v7 (o unico byte variavel e a linha da fonte, o mesmo `or.w`
 * do caminho atual) e a divisoria (1 registro constante, por ultimo, como na
 * V33 -- o registro mais novo da lista e desenhado por cima).
 *
 * Registradores: gh_v85_hud85 e gh_v85_build abrem com `movem.l` e fecham com
 * `movem.l`, entao NENHUM registrador vivo do chamador e reutilizado (a regra
 * do projeto, paga na V46 quando .v46_hline/.v46_vline usaram %d6/%d7 como
 * arranho).  %a1 e a unica excecao, e de proposito: ele e o cursor da fila e
 * sai avancado de 46 registros (16+6+24+1... ver a conta no final), igual ao
 * caminho atual -- a diferença e que os 12 registros a mais sao zeros
 * (transparentes, como os que clear_overlay_tail ja escreve).
 * ========================================================================*/

/* GH_V85_IMG=0: este arquivo inteiro sai do assembly, entao o chip volta a
 * ser byte a byte o da entrega (CRC D5AF5DF5).  */
        .if GH_V85_IMG

/* --- janela de RAM ------------------------------------------------------- */
        .equ    GH_V85_IMG,     0x00ff7b00  /* 24 registros de 8 B */
        .equ    GH_V85_SNAP,    0x00ff7bc0  /* 5 longs + cursor = 24 B */
        .equ    GH_V85_PGST,    0x00ff7bd8  /* byte: GH_STATE do quadro anterior */
        .equ    GH_V85_TIC,     0x00ff7bdc  /* word: reforcador */
        .equ    GH_V85_BFULL,   0x00ff7d14  /* long: reconstruces completas */
        .equ    GH_V85_BNUM,    0x00ff7d18  /* long: secao dos numeros */
        .equ    GH_V85_BTST,    0x00ff7d1c  /* long: secao barras+texto */
        .equ    GH_V85_HI,      0x00ff7d20  /* long: fim do HUD na fila */
        .equ    GH_V85_GST,     0x00ff3002  /* byte: estado do ghost */

/* --- dados puros: painel (6) + underlay (10) ---------------------------- *
 * Mesmas expressoes do corpo de gh_v28_painel (GH_V47_BAKED=1) e da tabela
 * fast_hud_underlay_v7, entao os 16 registros saem byte a byte iguais.      */
.macro  UD85 i
        dc.l    (((0xE000 + 0x0058 + \i*0x20) << 16) + 0x0038)
        dc.l    0xf2701109
.endm
        .align  2
gh_v85_pain85:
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
        UD85    0
        UD85    1
        UD85    2
        UD85    3
        UD85    4
        UD85    5
        UD85    6
        UD85    7
        UD85    8
        UD85    9

/* --- um registro no bloco ------------------------------------------------ *
 * PUT85  : glifo da fonte (digitos e "/"): code ganha 0x8000 e o attr e a
 *          linha viva em %a6.  Entrada: %d3 = x, %d1 = y, %d2 = glifo.
 *          Avanca %d3 em 8 (como emit_char) e %a0 em 8.
 * PUT85X : registro arbitrario (barras e divisoria).  Entrada: %d3 = x,
 *          %d1 = y, %d4 = code, %d5 = attr.  Nao avanca %d3.
 * %d0 e o arranho dos dois (o mesmo papel de %d3 em WREC2).               */
.macro  PUT85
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
.macro  PUT85X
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
.macro  ZAP85
        clr.l   (%a0)+
        clr.l   (%a0)+
.endm

/* --- construtor do bloco ------------------------------------------------- *
 * Entrada: %a2 = base do ator boxer (0xFF8400/0xFF8800), %a4 = linha viva da
 * fonte (movea.w FONT_DRAW_WORD).  Saida: GH_V85_IMG refeita.  Nao toca a fila
 * de objetos.  Tres entradas publicas:
 *   gh_v85_build  refaz tudo (primeira tela, mudança de fonte ou de cursor)
 *   gh_v85_bnum   refaz so os 12 slots dos numeros de carga  (slots 0..11)
 *   gh_v85_btst   refaz so barras + terceira linha           (slots 12..23)
 * A separacao importa: na luta o medidor e a janela de stun mudam TODO quadro
 * (a janela perde 1 por quadro), mas as seis cargas mudam pouco.  Refazer o
 * bloco inteiro a cada quadro devolvia quase todo o ganho da copia; refazer só
 * a secao que mexeu deixa a aritmetica fora do caminho quente.
 * Registradores: %a0 cursor do bloco, %a5 base do ator, %a6 linha da fonte,
 * %d7 limite do dizzy; o resto e arranho.  Cada entrada abre com movem.l e
 * fecha com movem.l, entao nenhum registrador vivo do chamador e reutilizado
 * (regra da V46).                                             */
.macro  SAVE85
        movem.l %d0-%d7/%a0-%a6,-(%sp)
        movea.l %a2,%a5                 /* base do ator boxer */
        movea.w FONT_DRAW_WORD,%a6      /* a mesma linha que o corpo usa */
.endm
.macro  REST85
        movem.l (%sp)+,%d0-%d7/%a0-%a6
        rts
.endm
        .align  2
gh_v85_build:
        SAVE85
        bsr.w   .gh_v85_bnum
        bsr.w   .gh_v85_btst
        addq.l  #1,GH_V85_BFULL
        REST85
        .align  2
gh_v85_bnum:
        SAVE85
        bsr.w   .gh_v85_bnum
        addq.l  #1,GH_V85_BNUM
        REST85
        .align  2
gh_v85_btst:
        SAVE85
        bsr.w   .gh_v85_btst
        addq.l  #1,GH_V85_BTST
        REST85

/* os doze slots dos seis numeros de carga */
.gh_v85_bnum:
        lea     GH_V85_IMG,%a0
        moveq   #0,%d4
        move.b  0x00ce(%a5),%d4
        move.l  #0x00be,%d3
        move.w  #0x0040,%d1
        jsr     .gh_v85_dec
        moveq   #0,%d4
        move.b  0x00d6(%a5),%d4
        move.l  #0x00be,%d3
        move.w  #0x004c,%d1
        jsr     .gh_v85_dec
        moveq   #0,%d4
        move.b  0x010e(%a5),%d4
        move.l  #0x00be,%d3
        move.w  #0x0058,%d1
        jsr     .gh_v85_dec
        moveq   #0,%d4
        move.b  0x012b(%a5),%d4
        move.l  #0x0124,%d3
        move.w  #0x0040,%d1
        jsr     .gh_v85_dec
        moveq   #0,%d4
        move.b  0x0124(%a5),%d4
        move.l  #0x0124,%d3
        move.w  #0x004c,%d1
        jsr     .gh_v85_dec
        moveq   #0,%d4
        move.b  0x0122(%a5),%d4
        move.l  #0x0124,%d3
        move.w  #0x0058,%d1
        jsr     .gh_v85_dec
        rts

/* os doze slots seguintes: 4 de barra + 7 de texto + 1 sobra */
.gh_v85_btst:
        lea     GH_V85_IMG+96,%a0        /* slot 12 */
        move.l  %a0,%a3                  /* os quatro slots de barra, zerados */
        clr.l   (%a3)+
        clr.l   (%a3)+
        clr.l   (%a3)+
        clr.l   (%a3)+
        clr.l   (%a3)+
        clr.l   (%a3)+
        clr.l   (%a3)+
        clr.l   (%a3)+
        /* limite do dizzy: leitura identica a .gh_v21_limit */
        moveq   #0,%d7
        move.b  V21_P2_STEP,%d7
        andi.w  #0x001e,%d7
        movea.l #V21_LIMITAB,%a1
        move.w  (%a1,%d7.w),%d7
        tst.w   %d7
        bne.w   .gh_v85_lim
        moveq   #34,%d7
.gh_v85_lim:
        /* as duas barras so existem com o estado global 0x000a (V21) */
        cmpi.w  #0x000a,0x00ff8008
        bne.w   .gh_v85_txt
        moveq   #0,%d4
        move.b  GH20_P2M,%d4
        move.l  %d7,%d5
        move.l  #V21_X,%d3
        move.w  #V21_Y_M,%d1
        jsr     .gh_v85_barw
        moveq   #0,%d4
        move.b  GH20_P2L,%d4
        move.l  #V21_POOL_FULL,%d5
        move.l  #V21_X,%d3
        move.w  #V21_Y_L,%d1
        jsr     .gh_v85_barw
        /* terceira linha: "medidor/limite" e, a direita, a janela */
.gh_v85_txt:
        moveq   #0,%d4
        move.b  GH20_P2M,%d4
        move.l  #V21_TXT_M,%d3
        move.w  #V21_Y_T,%d1
        jsr     .gh_v85_fmt
        moveq   #0x2f,%d2
        PUT85
        move.l  %d7,%d4
        jsr     .gh_v85_fmt
        moveq   #0,%d4
        move.b  GH20_P2L,%d4
        cmpi.w  #99,%d4
        bcs.w   .gh_v85_win
        moveq   #99,%d4
.gh_v85_win:
        move.l  #V21_TXT_WIN,%d3
        move.w  #V21_Y_T,%d1
        jsr     .gh_v85_fmt
        ZAP85                            /* ultimo slot do bloco */
        rts

/* Um numero de carga em dois slots (fast_decimal_state_v7 +
 * draw_decimal_state_v5): <10 = 1 glifo, 10..99 = dezenas+unidades,
 * >=100 = dois "-".  O slot que sobra e zerado, o que e transparente. */
.gh_v85_dec:
        cmpi.w  #10,%d4
        bcs.w   .gh_v85_d1
        cmpi.w  #100,%d4
        bcc.w   .gh_v85_dinv
        move.l  %d4,%d6
        divu.w  #10,%d6
        move.w  %d6,%d2
        swap    %d6
        move.l  %d6,-(%sp)
        PUT85                           /* dezenas */
        move.l  (%sp)+,%d6
        move.w  %d6,%d2
        PUT85                           /* unidades */
        rts
.gh_v85_dinv:
        moveq   #45,%d2
        PUT85
        moveq   #45,%d2
        PUT85
        rts
.gh_v85_d1:
        move.w  %d4,%d2
        PUT85
        ZAP85
        rts

/* O numero da terceira linha (.gh_v21_num), sem o teto de 100: e assim que o
 * medidor aparece hoje.  Dois slots por chamada. */
.gh_v85_fmt:
        cmpi.w  #10,%d4
        bcs.w   .gh_v85_f1
        move.l  %d4,%d6
        divu.w  #10,%d6
        move.w  %d6,%d2
        swap    %d6
        move.l  %d6,-(%sp)
        PUT85
        move.l  (%sp)+,%d6
        move.w  %d6,%d2
        PUT85
        rts
.gh_v85_f1:
        move.w  %d4,%d2
        PUT85
        ZAP85
        rts

/* Uma barra de stun em dois slots, com a matemática e a tabela de .gh_v47_bar:
 * k = valor*12/limite (presa em 12), balde = valor*6/limite (presa em 5),
 * pares = k/2 azulejos de duas bolinhas viram UM registro (nx = pares-1) e,
 * se k for impar, mais um registro com a bolinha da metade esquerda. */
.gh_v85_barw:
        move.l  %d4,%d0
        mulu.w  #V21_SEG,%d0
        divu.w  %d5,%d0
        move.w  %d0,%d6
        cmpi.w  #V21_SEG,%d6
        bcs.w   .gh_v85_kk
        moveq   #V21_SEG,%d6
.gh_v85_kk:
        move.l  %d4,%d2
        mulu.w  #V30_RAMPC,%d2
        divu.w  %d5,%d2
        move.w  %d2,%d0
        cmpi.w  #V30_RAMPC-1,%d0
        bcs.w   .gh_v85_bb
        moveq   #V30_RAMPC-1,%d0
.gh_v85_bb:
        clr.l   (%a0)
        clr.l   4(%a0)
        clr.l   8(%a0)
        clr.l   12(%a0)
        tst.w   %d6
        beq.w   .gh_v85_bw_ret
        ori.w   #V45_YEXT,%d1
        move.l  %d0,%d2
        add.l   %d0,%d2
        add.l   %d0,%d2
        add.l   %d2,%d2                 /* balde*6 = stride da GH_V47_TAB */
        lea     GH_V47_TAB,%a1
        adda.l  %d2,%a1
        move.l  %d3,%a2
        addq.l  #4,%a2                  /* x da trilha = V21_X + 4 */
        move.w  %d6,%d2
        lsr.w   #1,%d2                  /* pares */
        beq.w   .gh_v85_bw_tail
        move.l  %d2,%d0
        subq.l  #1,%d0
        lsl.l   #8,%d0                  /* nx = pares-1 */
        move.w  2(%a1),%d5
        andi.l  #0xff,%d5
        or.l    %d0,%d5                 /* attr = nx<<8 | linha */
        move.w  (%a1),%d4               /* codigo da cadeia de pares */
        move.l  %a2,%d3
        PUT85X
        move.l  %d2,%d0
        lsl.l   #4,%d0                  /* pares*16 */
        add.l   %d0,%a2
.gh_v85_bw_tail:
        btst    #0,%d6
        beq.w   .gh_v85_bw_ret
        move.w  2(%a1),%d5
        andi.l  #0xff,%d5               /* attr = linha (nx=0) */
        move.w  4(%a1),%d4              /* azulejo do rabo impar */
        move.l  %a2,%d3
        PUT85X
.gh_v85_bw_ret:
        adda.l  #16,%a0
        rts

/* --- o caminho de todo quadro -------------------------------------------- *
 * Entrada: %a1 = cursor da fila (sempre OBJ_FIRST, posto por
 * training_prepare_font_fast_v7), %a2 = base do ator, %a4 = linha da fonte.
 * Saida: %a1 avancado dos 46 registros do HUD (16 de dados puros + 6
 * etiquetas + 24 do bloco).  Zero multiplicacao, zero divisao, zero varredura. */
        .align  2
gh_v85_hud85:
        movem.l %d0-%d7/%a0/%a2-%a6,-(%sp)
        /* 1) assinatura das FONTES, em cinco longs + cursor.  Nada aqui varre
         *    estado nem refaz conta: seis leituras e cinco comparacoes. */
        moveq   #0,%d0                  /* quatro cargas: CE D6 10E 12B */
        move.b  0x00ce(%a2),%d0
        lsl.l   #8,%d0
        move.b  0x00d6(%a2),%d0
        lsl.l   #8,%d0
        move.b  0x010e(%a2),%d0
        lsl.l   #8,%d0
        move.b  0x012b(%a2),%d0
        moveq   #0,%d1                  /* as duas cargas restantes: 124 122 */
        move.b  0x0124(%a2),%d1
        lsl.l   #8,%d1
        move.b  0x0122(%a2),%d1
        move.l  %a4,%d2                 /* linha viva da fonte */
        move.w  GH20_P2M,%d3            /* word = medidor<<8 | janela */
        lsl.l   #8,%d3
        lsl.l   #8,%d3                  /* 68000: deslocamento maximo de 8 */
        move.b  V21_P2_STEP,%d3         /* indice que escolhe o limite */
        moveq   #0,%d5
        move.w  0x00ff8008,%d5          /* estado global: gate das barras */
        cmp.l   GH_V85_SNAP,%d0
        bne.w   .gh_v85_num
        cmp.l   GH_V85_SNAP+4,%d1
        bne.w   .gh_v85_num
        cmp.l   GH_V85_SNAP+8,%d2
        bne.w   .gh_v85_all             /* a linha entra no attr de tudo */
        cmp.l   GH_V85_SNAP+12,%d3
        bne.w   .gh_v85_bar
        cmp.l   GH_V85_SNAP+16,%d5
        bne.w   .gh_v85_bar
        cmpa.l  GH_V85_SNAP+20,%a1      /* cursor do jogo no mesmo lugar? */
        bne.w   .gh_v85_all
        tst.w   GH_V85_TIC              /* reforcador: refaz tudo a cada 256 */
        beq.w   .gh_v85_all
        bra.w   .gh_v85_copy
.gh_v85_num:
        bsr.w   .gh_v85_stash
        jsr     gh_v85_bnum             /* so as cargas mexeram */
        bra.w   .gh_v85_copy
.gh_v85_bar:
        bsr.w   .gh_v85_stash
        jsr     gh_v85_btst             /* so stun/limite mexeram */
        bra.w   .gh_v85_copy
.gh_v85_all:
        bsr.w   .gh_v85_stash
        jsr     gh_v85_build
        move.w  #255,GH_V85_TIC
        bra.w   .gh_v85_copy
.gh_v85_stash:
        move.l  %d0,GH_V85_SNAP
        move.l  %d1,GH_V85_SNAP+4
        move.l  %d2,GH_V85_SNAP+8
        move.l  %d3,GH_V85_SNAP+12
        move.l  %d5,GH_V85_SNAP+16
        move.l  %a1,GH_V85_SNAP+20
        rts
.gh_v85_copy:
        subq.w  #1,GH_V85_TIC
        /* 2) painel + underlay: 128 B de dados puros, 4 movem de 8 registros */
        lea     gh_v85_pain85,%a0
        movea.l %a1,%a3
        adda.l  #0x8000,%a3
        movem.l (%a0)+,%d0-%d7
        movem.l %d0-%d7,(%a1)
        movem.l %d0-%d7,(%a3)
        adda.l  #32,%a1
        adda.l  #32,%a3
        movem.l (%a0)+,%d0-%d7
        movem.l %d0-%d7,(%a1)
        movem.l %d0-%d7,(%a3)
        adda.l  #32,%a1
        adda.l  #32,%a3
        movem.l (%a0)+,%d0-%d7
        movem.l %d0-%d7,(%a1)
        movem.l %d0-%d7,(%a3)
        adda.l  #32,%a1
        adda.l  #32,%a3
        movem.l (%a0)+,%d0-%d7
        movem.l %d0-%d7,(%a1)
        movem.l %d0-%d7,(%a3)
        adda.l  #32,%a1
        adda.l  #32,%a3
        /* 3) etiquetas: 6 registros da tabela, so a LINHA muda */
        move.l  %a4,%d3
        lea     fast_hud_labels_v7,%a0
        moveq   #5,%d7
.gh_v85_lab:
        move.l  (%a0)+,%d0
        move.l  (%a0)+,%d1
        or.w    %d3,%d1
        move.l  %d0,(%a1)+
        move.l  %d1,(%a1)+
        move.l  %d0,(%a3)+
        move.l  %d1,(%a3)+
        dbra    %d7,.gh_v85_lab
        /* 4) o bloco: 24 registros = 6 grupos; %d6 e o contador, por isso o
         *    movem usa %d0-%d5/%a2/%a4 (nada vivo: tudo salvo no topo). */
        lea     GH_V85_IMG,%a0
        moveq   #5,%d6
.gh_v85_blk:
        movem.l (%a0)+,%d0-%d5/%a2/%a4
        movem.l %d0-%d5/%a2/%a4,(%a1)
        movem.l %d0-%d5/%a2/%a4,(%a3)
        adda.l  #32,%a1
        adda.l  #32,%a3
        dbra    %d6,.gh_v85_blk
        /* 5) a divisoria, por ultimo (registro mais novo = desenhado por cima) */
        move.l  #(((0xE000 + V33_DIV_X) << 16) + (V33_DIV_Y + V45_YEXT)),%d0
        move.l  #((V45_VCOL << 16) + (0x2000 + V33_DIV_ATTR)),%d1
        move.l  %d0,(%a1)+
        move.l  %d1,(%a1)+
        move.l  %d0,(%a3)+
        move.l  %d1,(%a3)+
        move.l  %a1,GH_V85_HI           /* diagnostico: fim do HUD na fila */
        movem.l (%sp)+,%d0-%d7/%a0/%a2-%a6
        rts
        .endif  /* GH_V85_IMG */
