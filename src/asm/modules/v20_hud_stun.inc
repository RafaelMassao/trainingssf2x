/* ===========================================================================
 * V20 - BARRAS DE STUN (medidor + contador) E AVISO DO GHOST FORA DO HUD
 * ---------------------------------------------------------------------------
 * Pedidos do usuario (25/11):
 *   1. "Gravando e Rodando deve rodar independente do HUD do boxer estar ativo
 *      ou desligado";
 *   2. "HUD some os textos (mas mantem os numeros) enquanto grava e roda o
 *      replay do ghost";
 *   3. duas barras como no script do POF: "uma barra que vai enchendo e outra
 *      que mantem como se fosse um link entre os golpes antes de zerar o
 *      contador de stun" + "deixar os numeros mais proximos dos nomes".
 *
 * Medidas desta rodada (reversal_impl/V20_NOTAS.md, sondas 13 e 14):
 *   - Registro de objeto do HUD: screen_x = obj_x - 64, screen_y = obj_y - 16.
 *   - NA pagina da fonte (emit_char faz ori #0x8000) 0xBF e o glifo '?', por
 *     isso a primeira barra saiu cheia de interrogacao.  A malha de
 *     diagnostico (V20_STRIP) mediu a folha da UI sem o bit de pagina e achou
 *     os solidos reais: 0xF25C opaco (17,17,17) e 0xF28C na caixa (ciano).
 *   - O teto antigo (slot 702) era escolha do codigo, nao limite do hardware:
 *     com o pulo das etiquetas removido, tetos ate 0x702000 desenham o HUD
 *     inteiro sem artefato (qa/v20/pool/cmp-tetos.png).
 *
 * Rotinas:
 *   gh_v20_bars_v20 ........ 4 barras (medidor e contador, um par por lutador).
 *   gh_v20_banner_only_v20 . so o aviso GRAVANDO/TOCANDO, quando HUD_ON = 0.
 *   gh_v20_banner_rts_v20 .. idem, quando nao ha Boxer em campo.
 *   gh_v20_stun_never_v20 .. guarda o stun que o jogo ia somar antes de zerar,
 *                            para a barra do boneco existir com STUN = NUNCA.
 *
 * Convencao de registradores (medida em emit_char, linhas 261..280 da V9S):
 * emit_char consome %d0 (x), %d1 (y), %d2 (glifo, poe 0x8000 sozinho), avanca
 * %a1/%a3 e usa %d3 e %a4 como scratch/atributo.  %d4..%d7 e %a0 estao livres.
 * ==========================================================================*/
/* O ghost termina com .asciz "TOCANDO " (9 bytes), entao o texto do modulo V18
 * deixa a contagem impar.  Sem .align o primeiro codigo da V20 cairia em endereco
 * impar e o 68000 daria address error na primeira instrucao. */
        .align 2

/* Sombras do boneco.  O gate de STUN=nunca zera +0x5C..+0x5F todo quadro, entao
 * a barra precisa de um lugar proprio.  GH_LIVE e uma word em 0xFF301A..0xFF301B
 * e GH_BUF comeca em 0xFF3020: os bytes 0xFF301C e 0xFF301D estao livres. */
        .equ GH20_P2M,      0x00ff301c   /* byte: medidor de stun do P2 capturado */
        .equ GH20_P2L,      0x00ff301d   /* byte: contador/"link" do P2 capturado */
/* Contadores de diagnostico (bytes livres depois das sombras): servem para a
 * sonda provar que o gate de STUN=NUNCA executa e quantas vezes ele viu um
 * incremento real.  Podem ficar no produto, custa 8 bytes. */
        .equ GH20_P2_PREV,  0x00ff301e   /* byte: ultimo estado do P2 visto pelo tick */
        .equ V20_P2_ST,     0x00ff8851   /* byte: estado do objeto do P2 (0x0E/0x14 = hit) */
        .equ GH20_DBG_HIT,  0x00ff301f   /* vezes que +0x5F estava diferente de 0 */

/* Campos nativos de stun da vitima (objeto P1 = 0xFF844E, P2 = 0xFF884E).
 * Sao os mesmos offsets que o script do POF le: p_s em +0x5F, p_c em +0x5D. */
        .equ V20_P1_METER,  0x00ff84ad
        .equ V20_P1_LINK,   0x00ff84ab
        .equ V20_P2_METER,  0x00ff88ad
        .equ V20_P2_LINK,   0x00ff88ab

/* Escala: unidades do campo nativo por segmento de 16 px (8 segmentos).
 * Calibrado na QA da V20 lendo as sombras ate o dizzy acontecer. */
        .equ V20_STEP_M,    3            /* medidor:  24 unidades = cheio (dizzy) */
        .equ V20_STEP_L,    11           /* contador: 88 unidades = cheio (pico medido 84) */

/* Geometria em coordenada de OBJETO (tela = x - 64, y - 16). */
        .equ V20_X1,        0x0070       /* P1: primeiro segmento em screen 48 */
        .equ V20_X2,        0x0110       /* P2: primeiro segmento em screen 208 */
        .equ V20_Y_METER,   0x0066       /* screen 86..101 */
        .equ V20_Y_LINK,    0x0078       /* screen 104..119 */
/* Medido na varredura DENTRO da geometria das barras (v20k-A-vivo.png): o tile
 * 0xF25C e um quadrado cheio e a paleta e que decide a apariencia —
 *   attr 0x000D (linha de paleta 13) -> 3 cores, (255,170,34)..(255,238,170),
 *     laranja claro com a quina mais clara (media 168, desvio 26);
 *   attr 0x1109 (mesma mesa da caixa) -> 256 px exatamente (17,17,17),
 *     desvio 0.0, ou seja, solido opaco.
 * Entao a barra inteira usa UM so tile e troca apenas o atributo: sem trilha
 * desenhada por outro codigo, sem buraco entre segmentos.  Os outros 15
 * candidatos da folha da UI deram arte do cenario (desvio 47..87) ou rampas. */
        .equ V20_TILE_ON,   0xf25c       /* quadrado cheio */
        .equ V20_TILE_OFF,  0xf25c       /* mesmo quadrado */
        .equ V20_ATTR_ON,   0x000d       /* paleta 13: laranja (preenchido) */
        .equ V20_ATTR_OFF,  0x1109       /* mesa da caixa: (17,17,17) solido */
        .equ V20_HIT_M,     3            /* sombra: unidades de medidor por golpe */
        .equ V20_HIT_L,     48           /* sombra: janela de 48 quadros por golpe */
        .equ V20_LAB_METER, 0x5354       /* 'S','T' */
        .equ V20_LAB_LINK,  0x434e       /* 'C','N' */

/* V20_STRIP = 1 -> as barras desenham os 8 candidatos de V20_TILES (um por
 * segmento) na paleta/posicao reais; a QA mede o RGB e o build volta a 0. */
        .equ V20_STRIP,   0
        .equ V20_STRIP_BASE, 0xf250   /* diagnostic: first code of the mesh */

/* ---------------------------------------------------------------------------
 * 1) STUN = NUNCA com barra viva.
 *    Substitui o corpo de .stun_never dentro de training_stun_gate, onde %a6 e o
 *    objeto do P2 e %a5 e a base 0xFF8000.  O corpo antigo tinha 18 bytes
 *    (4 clr.w + rts) e o patch poe jmp (6) + 6 nop (12): mesmo tamanho, entao
 *    nenhum dos seis enderecos fixos de hook se move.
 *    Cada quadro o jogo soma o golpe nos campos; aqui somo a mesma quantidade na
 *    sombra e so depois limpo, entao a barra do boneco enche e esvazia igual a
 *    do jogador.  %a6/%a5 preservados e %d0-%d2 guardados porque o codigo
 *    nativo pode esperar esses registradores inteiros no rts.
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
 * 2) Decaimento da sombra, chamado uma vez por VBlank por gh_v18_tick_v18.
 *    O campo vivo do P2 tem a queda nativa; a sombra nao, entao ela perde uma
 *    unidade a cada 8 quadros de VBlank (GH_SEQ & 7 == 0).  Fora da luta as duas
 *    voltam para zero, senao o proximo round comecaria com a barra cheia.
 * --------------------------------------------------------------------------*/
gh_v20_decay_v20:
        movem.l %d0-%d1,-(%sp)
        cmpi.w  #0x000a,0x00ff8008
        beq   .gh_v20_decay_run
        clr.b   GH20_P2M
        clr.b   GH20_P2L
        bra   .gh_v20_decay_out
.gh_v20_decay_run:
        /* golpe novo = estado de hit/knockdown aparecendo onde antes nao havia */
        /* CMP.B nao aceita absoluto no campo de endereco: ler antes em %d1 */
        moveq   #0,%d0
        move.b  V20_P2_ST,%d0
        moveq   #0,%d1
        move.b  GH20_P2_PREV,%d1
        cmp.b   %d1,%d0
        beq   .gh_v20_decay_step
        move.b  %d0,GH20_P2_PREV
        cmpi.b  #0x0e,%d0
        beq   .gh_v20_decay_hit
        cmpi.b  #0x14,%d0
        bne   .gh_v20_decay_step
.gh_v20_decay_hit:
        addq.b  #1,GH20_DBG_HIT           /* quantos golpes a sombra viu */
        move.b  GH20_P2M,%d1
        add.b   #V20_HIT_M,%d1
        bcc   .gh_v20_decay_hit_m
        moveq   #-1,%d1                   /* estourou: fica no maximo */
.gh_v20_decay_hit_m:
        move.b  %d1,GH20_P2M
        move.b  GH20_P2L,%d1
        add.b   #V20_HIT_L,%d1
        bcc   .gh_v20_decay_hit_l
        moveq   #-1,%d1
.gh_v20_decay_hit_l:
        move.b  %d1,GH20_P2L
        bra   .gh_v20_decay_out
.gh_v20_decay_step:
        move.w  GH_SEQ,%d0
        andi.w  #7,%d0
        bne   .gh_v20_decay_link
        tst.b   GH20_P2M
        beq   .gh_v20_decay_link
        subq.b  #1,GH20_P2M
.gh_v20_decay_link:
        tst.b   GH20_P2L
        beq   .gh_v20_decay_out
        subq.b  #1,GH20_P2L
        tst.b   GH20_P2L                  /* janela fechada: zera o medidor */
        bne   .gh_v20_decay_out
        clr.b   GH20_P2M
.gh_v20_decay_out:
        movem.l (%sp)+,%d0-%d1
        rts

/* ---------------------------------------------------------------------------
 * 3) As quatro barras.  jsr no fim de draw_boxer_hud_fast_v7, depois dos seis
 *    numeros: %a1 ja e o cursor da lista e %a4 ja traz a paleta da fonte.
 *    Nada do chamador e tocado, salvo o proprio cursor.
 * --------------------------------------------------------------------------*/
gh_v20_bars_v20:
        movem.l %d0-%d7/%a0/%a2-%a6,-(%sp)
.if V20_STRIP
        /* DIAGNOSTICO: cada barra vira uma fileira de 8 candidatos, com a
         * GEOMETRIA e o caminho de escrita definitivos (mesmo .gh_v20_solid,
         * mesmo x/y reais).  Assim a QA mede o pixel do tile que sera usado,
         * nao de um bloco solto no meio do cenario.  As duas barras do P1
         * usam a tabela A (a do P2 usa a B): linha de cima com a paleta da
         * fonte (0x000D) e a de baixo com a da caixa (0x1109). */
        movea.l #V20_TILES_A,%a2
        movea.w #0x000d,%a4
        move.w  #0,%d5
        move.w  #V20_X1,%d4
        move.w  #V20_Y_METER,%d1
        moveq   #0,%d6
        movea.l #V20_LAB_METER,%a0
        jsr     .gh_v20_bar
        movea.w #0x1109,%a4
        move.w  #V20_X1,%d4
        move.w  #V20_Y_LINK,%d1
        moveq   #0,%d6
        movea.l #V20_LAB_LINK,%a0
        jsr     .gh_v20_bar
        movea.l #V20_TILES_B,%a2
        movea.w #0x000d,%a4
        move.w  #V20_X2,%d4
        move.w  #V20_Y_METER,%d1
        moveq   #0,%d6
        movea.l #V20_LAB_METER,%a0
        jsr     .gh_v20_bar
        movea.w #0x1109,%a4
        move.w  #V20_X2,%d4
        move.w  #V20_Y_LINK,%d1
        moveq   #0,%d6
        movea.l #V20_LAB_LINK,%a0
        jsr     .gh_v20_bar
        movem.l (%sp)+,%d0-%d7/%a0/%a2-%a6
        rts
.endif
        moveq   #0,%d5
        move.b  V20_P1_METER,%d5
        move.w  #V20_STEP_M,%d6
        move.w  #V20_X1,%d4
        move.w  #V20_Y_METER,%d1
        movea.l #V20_LAB_METER,%a0
        jsr     .gh_v20_bar
        moveq   #0,%d5
        move.b  V20_P1_LINK,%d5
        move.w  #V20_STEP_L,%d6
        move.w  #V20_X1,%d4
        move.w  #V20_Y_LINK,%d1
        movea.l #V20_LAB_LINK,%a0
        jsr     .gh_v20_bar
        /* O boneco usa a sombra quando STUN = NUNCA; senao o campo vivo. */
        moveq   #0,%d5
        move.b  V20_P2_METER,%d5
        cmpi.b  #1,DIZZY_MODE
        bne.s   .gh_v20_bars_p2m
        moveq   #0,%d5
        move.b  GH20_P2M,%d5
.gh_v20_bars_p2m:
        move.w  #V20_STEP_M,%d6
        move.w  #V20_X2,%d4
        move.w  #V20_Y_METER,%d1
        movea.l #V20_LAB_METER,%a0
        jsr     .gh_v20_bar
        moveq   #0,%d5
        move.b  V20_P2_LINK,%d5
        cmpi.b  #1,DIZZY_MODE
        bne.s   .gh_v20_bars_p2l
        moveq   #0,%d5
        move.b  GH20_P2L,%d5
.gh_v20_bars_p2l:
        move.w  #V20_STEP_L,%d6
        move.w  #V20_X2,%d4
        move.w  #V20_Y_LINK,%d1
        movea.l #V20_LAB_LINK,%a0
        jsr     .gh_v20_bar
        movem.l (%sp)+,%d0-%d7/%a0/%a2-%a6
        rts

/* Uma barra = rotulo de dois glifos + 8 segmentos de 16 px.
 * Entrada: %d4 = x do primeiro segmento, %d1 = y, %d5 = valor em unidades do
 * campo nativo, %d6 = unidades por segmento, %a0 = rotulo ('S'<<8 | 'T').
 * %d0/%d1/%d2/%d3 sao scratch do emit_char; %a1/%a3 avancam sozinhos. */
.gh_v20_bar:
        move.w  %d4,%d0
        subi.w  #16,%d0                 /* SUBQ nao aceita imediato maior que 8 */
        move.l  %a0,%d2
        lsr.w   #8,%d2
        jsr     emit_char
        move.w  %d4,%d0
        subq.w  #8,%d0
        move.l  %a0,%d2
        andi.w  #0x00ff,%d2
        jsr     emit_char
        moveq   #0,%d7
        /* Quantos dos 8 segmentos cabem no valor.  O laço antigo tinha
         * `cmpi.w #8,%d7 / bcs` e caia fora na PRIMEIRA volta (bcs = ainda
         * abaixo de 8), por isso so um quadrado acendia. */
.gh_v20_bar_count:
        cmpi.w  #8,%d7
        bcs.s   .gh_v20_bar_take
        bra.s   .gh_v20_bar_counted
.gh_v20_bar_take:
        sub.w   %d6,%d5
        bcs.s   .gh_v20_bar_counted       /* sobrou menos que um segmento */
        addq.w  #1,%d7
        bra.s   .gh_v20_bar_count
.gh_v20_bar_counted:
        moveq   #0,%d6
.gh_v20_bar_seg:
        move.w  %d4,%d0
        move.w  %d6,%d5
        lsl.w   #4,%d5
        add.w   %d5,%d0
.if V20_STRIP
        /* DIAGNOSTICO: poe os 8 candidatos de solido, um por segmento, na
         * mesma paleta/posicao das barras.  A QA mede o RGB de cada um e o
         * build volta com V20_STRIP = 0 usando os dois vencedores. */
        move.w  %d6,%d3
        add.w   %d3,%d3
        move.w  (%a2,%d3.w),%d2
        jsr     .gh_v20_solid
.else
        move.w  #V20_TILE_OFF,%d2
        movea.w #V20_ATTR_OFF,%a4
        cmp.w   %d7,%d6
        bcs.s   .gh_v20_bar_on
        jsr     .gh_v20_solid
        bra.s   .gh_v20_bar_next
.gh_v20_bar_on:
        move.w  #V20_TILE_ON,%d2
        movea.w #V20_ATTR_ON,%a4
        jsr     .gh_v20_solid
.endif
.gh_v20_bar_next:
        addq.w  #1,%d6
        cmpi.w  #8,%d6
        bcs.s   .gh_v20_bar_seg
        rts
/* Uma barra precisa do tile SOLIDO, e emit_char faz `ori.w #0x8000,%d2` (pagina
 * da FONTE, onde 0xBF e o glifo '?'): por isso a primeira versao da barra saiu
 * desenhando interrogacao.  Aqui e o mesmo corpo do emit_char da V9S, sem o ori
 * e avancando %d0 em 16 px (largura do solido). */
.gh_v20_solid:
        cmpa.l  #OBJ_END,%a1
        bcc.s   .gh_v20_solid_full
        move.w  %d0,%d3
        ori.w   #0xe000,%d3
        move.w  %d3,(%a1)
        move.w  %d1,2(%a1)
        move.w  %d2,4(%a1)
        move.w  %a4,6(%a1)
        movea.l %a1,%a3
        adda.l  #0x8000,%a3
        move.w  %d3,(%a3)
        move.w  %d1,2(%a3)
        move.w  %d2,4(%a3)
        move.w  %a4,6(%a3)
        addi.w  #16,%d0
        adda.l  #8,%a1
        rts
.gh_v20_solid_full:
        addi.w  #16,%d0
        rts
/* --------------------------------------------------------------------------
 * DIAGNOSTICO V20_STRIP: malha 8 linhas x 16 colunas com os tiles 0xF200..
 * 0xF23F (a folha da UI, onde fica o checker 0xF270 que forma a caixa), cada
 * codigo desenhado duas vezes: linhas 0..3 na paleta da fonte (attr 0x000D) e
 * linhas 4..7 na paleta da caixa (attr 0x1109).  Uma foto basta para escolher
 * o solido claro e o escuro medindo media/desvio de cada bloco de 16x16.
 * %a4 e scratch aqui (gh_v20_bars guardou %a2-%a6 no movem da entrada).
 * --------------------------------------------------------------------------*/
/* --------------------------------------------------------------------------
 * DIAGNOSTICO V20_STRIP: malha 8 linhas x 16 colunas cobrindo 64 codigos da
 * folha da UI (V20_STRIP_BASE..+0x3F), cada um desenhado duas vezes: linhas
 * 0..3 com a paleta da fonte (attr 0x000D) e linhas 4..7 com a paleta da caixa
 * (attr 0x1109).  Uma foto basta: a analise mede media e desvio de cada bloco
 * de 16x16 e escolhe o solido claro (preenchimento) e o escuro (trilha).
 * O checker conhecido 0xF270 fica no meio da faixa, entao serve de controle.
 * %a4 e scratch (gh_v20_bars salvou %a2-%a6 na entrada); %a1 e o cursor e
 * avanca sozinho, entao a malha consome exatamente 128 registros.
 * --------------------------------------------------------------------------*/
.gh_v20_strip:
        moveq   #0,%d7
.gh_v20_st_row:
        move.w  %d7,%d5
        andi.w  #3,%d5
        lsl.w   #4,%d5                 /* 0,16,32,48 = grupo de codigos */
        move.w  %d5,%d1
        addi.w  #0x0040,%d1            /* obj y -> screen 48 + 16*(linha&3) */
        movea.w #0x000d,%a4
        cmpi.w  #4,%d7
        bcs.s   .gh_v20_st_col0
        movea.w #0x1109,%a4
.gh_v20_st_col0:
        moveq   #0,%d6
.gh_v20_st_col:
        move.w  %d6,%d0
        lsl.w   #4,%d0
        addi.w  #0x0040,%d0            /* obj x -> screen 0 + 16*coluna */
        move.w  %d5,%d2
        add.w   %d6,%d2
        ori.w   #V20_STRIP_BASE,%d2    /* codigo do tile */
        jsr     .gh_v20_solid
        addq.w  #1,%d6
        cmpi.w  #16,%d6
        bcs.s   .gh_v20_st_col
        addq.w  #1,%d7
        cmpi.w  #8,%d7
        bcs.s   .gh_v20_st_row
        rts

/* ---------------------------------------------------------------------------
 * 4) So o aviso do ghost (sem etiquetas, sem numeros, sem barras).
 *    training_prepare_font_v7 devolve %a4 = paleta da fonte e %a1 = OBJ_FIRST
 *    (linhas 1020..1023 da V9S), entao o cursor comeca no inicio da faixa e
 *    cada emit_char cuida dos dois bancos; clear_overlay_tail fecha a lista.
 * --------------------------------------------------------------------------*/
gh_v20_banner_body_v20:
        jsr     clear_training_overlay
        tst.b   GH_STATE
        beq.s   .gh_v20_bb_done
        jsr     training_prepare_font_v7
        lea     0x00709368,%a3
        jsr     gh_v18_banner_v18
        jsr     clear_overlay_tail
.gh_v20_bb_done:
        rts

/* Chamado pelo wrapper no caminho HUD_ON = 0.  O wrapper empilhou %sr e o movem
 * de %d0-%d7/%a0-%a6, entao a saida tem de ser por restore_context e o entrada
 * foi um jmp (jmp nao empilha endereco de retorno). */
gh_v20_banner_only_v20:
        jsr     gh_v20_banner_body_v20
        bra.w   restore_context

/* Chamado por draw_boxer_hud_fast_v7 no lugar do antigo
 * bra.w clear_training_overlay quando nenhum lutador e Boxer: rts devolve para
 * o bsr.w draw_boxer_hud do proprio wrapper. */
gh_v20_banner_rts_v20:
        jsr     gh_v20_banner_body_v20
        rts

/* Candidatos a solido (todos com 256/256 pixels de um unico pen no npy de
 * tiles, codigo < 0x10000 entao enderecavel pelo registro de objeto). */
        .align 2
V20_TILES_A:
        .word 0xf250, 0xf251, 0xf254, 0xf25c, 0xf25d, 0xf260, 0xf261, 0xf268
V20_TILES_B:
        .word 0xf26c, 0xf26d, 0xf279, 0xf28b, 0xf28c, 0xf28d, 0xf28e, 0xf28f
