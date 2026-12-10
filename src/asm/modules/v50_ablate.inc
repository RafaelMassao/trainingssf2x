/* ---------------------------------------------------------------------------
 * V50 - ABLACAO DE CUSTO DO HUD (sonda reversal_impl/mame_v50_abl.lua).
 *
 * A V49 provou que o painel NAO pode ser pulado: a fila de objetos he montada do
 * zero pelo jogo a cada quadro, entao o que nao he escrito naquela tela nao existe
 * (medida em reversal_impl/qa/v37/f49b.log: o bloco do painel so aparece vivo no
 * banco B nos quadros em que o guarda deixa desenhar -- tick=0 -- e volta a zero
 * nos 63 quadros seguintes; o flick probe marcou exatamente esses dois quadros de
 * existencia por ciclo de 64 como "piscando").  Sobra fazer a EMISSAO custar menos.
 * Para saber onde ele esta, estes seis despachantes leem uma maquina de 6 bits em
 * GH_V50_ABL e mandam pular um pedaco do corpo por vez:
 *
 *   bit0 training_prepare_font_v7   (bitmap de paleta nativa da fonte)
 *   bit1 gh_v28_painel              (grade/fundo do painel)
 *   bit2 fast_decimal_state_v7      (os 6 numeros das cargas)
 *   bit3 gh_v21_bars_v21            (as duas barras de stun)
 *   bit4 gh_v37_boxes_v37           (as caixas)
 *   bit5 gh_v18_banner_v18          (GRAVANDO/TOCANDO)
 *
 * O catalog (PATCH 50, knob GH_V50_ABLK=1) troca cada chamada do corpo pelo seu
 * despachante.  Todas as chamadas viram `jsr ...:l` (6 bytes), que he o mesmo
 * tamanho de `bsr.w ...`, entao nenhum endereco se desloca -- e o assert de hooks
 * fixos da ROM3 he quem confere isso na cara do build.
 * ------------------------------------------------------------------------- */
        .equ    GH_V50_ABL,     0x00ff7a20
        .equ    GH_V50_ABL2,    0x00ff7a24
        .equ    GH_V57_TICK,    0x00ff7a25  /* janela 0xFF7A20..3F, livre por sonda */

gh_v50_d_font:
        btst.b  #0,GH_V50_ABL
        bne.s   .v50_rt_font
        jsr     training_prepare_font_v7:l
.v50_rt_font:
        rts

gh_v50_d_pain:
        btst.b  #1,GH_V50_ABL
        bne.s   .v50_rt_pain
        jsr     gh_v28_painel:l
.v50_rt_pain:
        rts

gh_v50_d_num:
        btst.b  #2,GH_V50_ABL
        bne.s   .v50_rt_num
        jsr     fast_decimal_state_v7:l
.v50_rt_num:
        rts

gh_v50_d_bars:
        btst.b  #3,GH_V50_ABL
        bne.s   .v50_rt_bars
        jsr     gh_v21_bars_v21:l
.v50_rt_bars:
        rts

gh_v50_d_box:
        btst.b  #4,GH_V50_ABL
        bne.s   .v50_rt_box
        jsr     gh_v37_boxes_v37:l
.v50_rt_box:
        rts

gh_v50_d_bann:
        btst.b  #5,GH_V50_ABL
        bne.s   .v50_rt_bann
        jsr     gh_v18_banner_v18:l
.v50_rt_bann:
        rts

/* V54b - bit6: CACHE DA FONTE.  A ablacao pura do bit0 (nunca preparar a
 * fonte) quebra a medicao (MED=-1: sem os glifos o caminho do HUD sai com
 * %a1 invalido), entao aqui o corpo NAO e pulado -- ele passa a rodar uma vez
 * a cada 64 quadros.  training_prepare_font_v7 monta em RAM o bitmap de
 * paleta da fonte nativa; essa RAM nao e tocada pelo jogo (o jogo limpa so a
 * fila de objetos), entao o resultado pode ser reaproveitado.  Se o custo do
 * HUD estiver na preparacao da fonte, o MED da fase 1000 cai de 44 para ~41.
 * Nenhum registrador e tocado (btst/cmpi/addq/move.b em endereco absoluto),
 * entao o dispatcher continua transparente para quem chama. */
        .equ    GH_V50_FCACHE,  0x00ff7a22

gh_v50_d_fontc:
        btst.b  #0,GH_V50_ABL
        bne.s   .v50_rt_fontc
        btst.b  #6,GH_V50_ABL
        beq.s   .v50_fontc_now
        cmpi.b  #64,GH_V50_FCACHE
        bcc.s   .v50_fontc_now
        addq.b  #1,GH_V50_FCACHE
        rts
.v50_fontc_now:
        move.b  #0,GH_V50_FCACHE
        jsr     training_prepare_font_v7:l
.v50_rt_fontc:
        rts

/* ---------------------------------------------------------------------------
 * V56 - despachante do CORPO INTEIRO (bit7).  Chamado no lugar de
 * training_prepare_font_v7, que e a primeira instrugao util de
 * draw_boxer_hud_fast_v7: se o bit7 estiver ligado, devolve sem fazer nada e o
 * chamador cai no rts?  Nao -- por isso este bloco salta para gh_v56_body_out,
 * que e um rts puro: ao ser alcancado pelo bsr.w do chamador, ele descarta todo
 * o resto do corpo (fonte, underlay, etiquetas, numeros, barras, caixas,
 * banner) e devolve direto para quem chamou o HUD.  Assim a pergunta "os 3
 * quadros do HUD estao dentro do corpo?" passa a ter uma resposta em um so
 * encaixe, sem deslocar nenhum endereco do payload.
 * ------------------------------------------------------------------------- */
gh_v56_entry:
        btst.b  #7,GH_V50_ABL
        bne.w   gh_v56_body_out
        btst.b  #0,GH_V50_ABL
        bne.w   gh_v56_ret_ok   /* V62: .w porque o apendice cresce para baixo */
        btst.b  #0,GH_V50_ABL2            /*V59: cache da fonte por tick*/
        beq.s   gh_v59_font_now
        cmpi.b  #4,GH_V57_TICK
        bcs.s   gh_v59_font_cached
gh_v59_font_now:
        clr.b   GH_V57_TICK
        jsr     training_prepare_font_v7:l
        rts
gh_v59_font_cached:
        addq.b  #1,GH_V57_TICK
        tst.b   MENU_OPEN
        bne.w   gh_v59_font_now
        moveq   #0,%d0
        move.b  0x00ff8030,%d0
        lsl.l   #8,%d0
        andi.l  #0x0003ffff,%d0
        ori.l   #0x00900000,%d0
        cmp.l   FONT_PAL_BASE,%d0
        bne.w   gh_v59_font_now
        move.l  FONT_NATIVE_MASK,%d7      /*   refaz a mascara sem varrer*/
        tst.b   FONT_GREEN_ACTIVE
        beq.s   gh_v59_fw
        moveq   #0,%d0
        move.b  FONT_GREEN_SLOT,%d0
        bset    %d0,%d7
gh_v59_fw:
        tst.b   FONT_WHITE_ACTIVE
        beq.s   gh_v59_ret
        moveq   #0,%d0
        move.b  FONT_WHITE_SLOT,%d0
        bset    %d0,%d7
gh_v59_ret:
        rts
gh_v56_ret_ok:
        rts
gh_v56_body_out:
        addq.l  #4,%sp
        rts
/* V58 - cauda: bit5 ja e o banner; a cauda fica sempre ligada aqui, porque a
 * ablacao dela (bit6 antigo) nao mudou MED (43 = 43).
 */
/* V62 - instrumento de amplificado de custo.
 *
 * A ablasao de 1 componente por vez morreu na resolucao do oraculo: o mesmo
 * chip e deterministico (41/44/46/53 reproduzidos 3x), mas chips DIFERENTES
 * divergem +/-1 quadro so de layout.  Componente de <1 quadro nao aparece.
 *
 * A saida e amplificar: chamar a mesma rotina N vezes por quadro e medir a
 * INCLINACAO, nao o degrau.  Como o encaixe fica todo no apendice (depois do
 * codigo base e depois do apendice V11), o payload nao se desloca, o hook segue
 * em 0x382794 e o ROM3 segue CBD630E9.  Unico cuidado: o apendice cresce, entao
 * saltos curtos internos (bne.s/beq.s) podem estourar os 127 bytes -- ver
 * gh_v56_ret_ok acima, que virou .w.
 *
 * Resultado da 1a amplificacao (chip 5C691A13, training_prepare_font_v7 x16 por
 * quadro): 00=41, 10=44, 01=46 -- IGUAL ao controle (22A1D459: 41/44/46).
 * Ou seja: a preparacao de fonte NAO e o gargalo. 16 chamadas a mais por quadro
 * custam menos de meio quadro. As rotinas de cache da fonte (PATCH 55, V59) e a
 * propria ablasao do bit0 estavam olhando para o lugar errado, e o "sem ganho"
 * delas fazia sentido: nao havia ganho possivel, porque nao havia custo.
 */
gh_v62_amp_note:
        rts
gh_v56_tail:
        jmp     clear_overlay_tail
       rts

/* ===========================================================================
 * V65 - A VARREDURA E O PAYLOAD.
 *
 * clear_overlay_tail (linha 194 do corpo mestre) faz:
 *      .tail_loop: cmpa.l #OBJ_END,%a1 / bcc / clr.l (%a1) / clr.l 4(%a1)
 *                  movea.l %a1,%a3 / adda.l #0x8000,%a3 / clr.l (%a3) /
 *                  clr.l 4(%a3) / adda.l #8,%a1 / bra.s
 * Sao 11 instrucoes por registro, ~90 ciclos, e OBJ_END - cursor = 81
 * registros.  Uma chamada = ~7.300 ciclos.  Ela e chamada pelo corpo do HUD,
 * pelo banner ocioso (.gh_bn_off) e pelo caminho das caixas -- 2 a 3 vezes por
 * quadro = 15.000 a 22.000 ciclos.  Um quadro de 60 Hz no CPS-2 e ~200.000
 * ciclos de 68000; o jogo ja gasta quase todo esse orcamento, entao 7% de
 * sobra estoura o quadro e a animacao de 41 quadros passa a levar 44.
 *
 * Isso e a UNICA coisa que fecha o mapa de ablacao:
 *   - desligar qualquer DESENHO nao muda o tamanho da varredura (ela varre um
 *     range FIXO ate OBJ_END), entao underlay 0, etiquetas 0, painel 0,
 *     numeros 0, fonte 0 (provado por amplificado x16);
 *   - desligar o CORPO devolve 41 exato, porque o corpo e quem chama.
 *
 * gh_v65_amp : prova por inclinacao. Chama a varredura 4 vezes, repondo %a1 a
 *              cada volta (sem isso a 2a chamada seria de graca: o laco anda
 *              %a1 ate OBJ_END).  Se a varredura e o gargalo, o custo cresce
 *              com o numero de chamadas.
 * gh_v65_win : conserto. Varre no maximo GH_V65_JAN registros a partir do
 *              cursor, em vez de varrer ate o teto.  O que fica acima da janela
 *              e dominio de outros donos (banner e caixas varrem os seus proprios
 *              blocos), entao a invariante de "nada sobra na fila" continua
 *              valida para o que o corpo escreve.
 * ------------------------------------------------------------------------- */
        .equ    GH_V65_JAN,     40      /* janela da varredura do corpo, em registros */
gh_v65_amp:
        move.l  %a1,-(%sp)
        bsr.w   clear_overlay_tail
        move.l  (%sp),%a1
        bsr.w   clear_overlay_tail
        move.l  (%sp),%a1
        bsr.w   clear_overlay_tail
        move.l  (%sp),%a1
        addq.l  #4,%sp
        jmp     clear_overlay_tail
gh_v65_win:
        movea.l %a1,%a0
        adda.l  #(GH_V65_JAN*8),%a0
        cmpa.l  #OBJ_END,%a0
        bcs.s   gh_v65_win_go
        movea.l #OBJ_END,%a0
gh_v65_win_go:
        cmpa.l  %a0,%a1
        bcc.s   gh_v65_win_done
        clr.l   (%a1)
        clr.l   4(%a1)
        movea.l %a1,%a3
        adda.l  #0x8000,%a3
        clr.l   (%a3)
        clr.l   4(%a3)
        adda.l  #8,%a1
        bra.s   gh_v65_win_go
gh_v65_win_done:
        rts
