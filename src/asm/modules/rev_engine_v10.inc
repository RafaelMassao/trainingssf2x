/* ============================================================================
 * V10 - executor de reversal (apêndice sobre a base V9S intocada).
 *
 * Adiciona:
 *   1) rev_object_hook_v10 - trampoline chamado pelo nativo em CPU 0x782A0
 *      (ROM3), o único ponto por frame em que o jogo limpa +0x169;
 *   2) rev_engine_v10 - episódio, gatilho, janela, consumo e diagnósticos,
 *      chamado uma vez por VBlank pelo wrapper já existente;
 *   3) suporte de menu - aba DUMMY passa a ter 4 linhas com janela visível de
 *      3 (scroll) e a linha REV controla REV_MODE.
 *
 * Regras de segurança: nunca escreve no P1, nunca mexe em contadores de carga,
 * nunca derruba pedido nativo (a limpeza é replicada para todos os objetos) e
 * só pede especial no Ken enquanto o piloto não for validado por personagem.
 * ==========================================================================*/

        .equ OBJ_REV_P2,       0xffff884e   /* o jogo forma o ponteiro com a palavra alta FFFF */
        .equ REV_F_STATE,      0x03
        .equ REV_F_X,          0x06         /* word: coordenada X do objeto */
        .equ REV_F_SUB,        0x04
        .equ REV_F_SPID,       0x86         /* id do especial realmente iniciado (canal A) */
        .equ REV_F_SPID2,      0x88         /* id do especial realmente iniciado (canal B, usado pelo Ken) */
        .equ REV_F_CHAR,       0x391
        .equ REV_F_FLAG,       0x169        /* limpa em 0x782A0, lida em 170 sítios */
        .equ REV_F_ID,         0x16a
        .equ REV_F_STR,        0x16b

        .equ REV_BLOCK,        0x00ff7950   /* 32 bytes: 0xFF7950..0xFF796F (janela sem referencia no dump) */
        .equ REV_MODE,         0x00ff7950   /* 0 OFF, 1 FIXO, 2 ALEAT */
        .equ REV_TRIGGER,      0x00ff7951   /* 0 SEMPRE, 1 UMA, 2 QUEDA, 3 EMPE */
        .equ REV_ARM,          0x00ff7952   /* hook pode escrever neste frame */
        .equ REV_EPISODE,      0x00ff7953
        .equ REV_KNOCK,        0x00ff7954
        .equ REV_WINDOW,       0x00ff7955   /* frames de armo restantes */
        .equ REV_ID,           0x00ff7956
        .equ REV_STR,          0x00ff7957
        .equ REV_CHAR,         0x00ff7958
        .equ REV_ONCE,         0x00ff7959
        .equ REV_SEED,         0x00ff795a   /* word */
        .equ REV_SCROLL,       0x00ff795c
        .equ REV_PREV_STATE,   0x00ff795d
        .equ REV_MAGIC,        0x00ff795e   /* word 0x5256 */
        .equ REV_D_HOOK,       0x00ff7af0   /* chamadas brutas do sitio */
        .equ REV_D_APPLY,      0x00ff7af2   /* escritas de especial aplicadas */
        .equ REV_D_FIRED,      0x00ff7af4   /* reversal de verdade executado */
        .equ REV_D_EXPIRE,     0x00ff7af6   /* janelas vencidas sem executar */
        .equ REV_D_EPIS,       0x00ff7960   /* word: episodios de dano iniciados (motor) */
        .equ REV_D_STATE,      0x00ff7962   /* byte: +03 visto no sitio */
        .equ REV_D_NATIVE,     0x00ff7964   /* long: ultimo %a6 */
        .equ REV_D_SKIP,       0x00ff7af8   /* word: episodios ignorados (UMA ja resolvida) */
        .equ REV_D_PTR2,       0x00ff7968   /* long: %a6 quando a palavra baixa era 884E */
        .equ REV_D_MATCH,      0x00ff796c   /* word: chamadas com baixa 884E */
        .equ REV_D_P2OK,       0x00ff796e   /* word: chamadas em que cmpa.l casou com OBJ_REV_P2 */

        .equ REV_KEN,          0x04
        .equ REV_WIN_DEFAULT,  50

/* ---------------------------------------------------------------------------
 * 1) Trampoline. ROM3 0x782A0 tinha 6 bytes: 7000 1D40 0169
 *    (moveq #0,%d0 / moveb %d0,+0x169(%a6)); o builder troca por
 *    jmp rev_object_hook_v10. %a6 é o ponteiro do objeto em processamento.
 *    No fim reproduzimos %d0=0 e as flags que o sítio deixava (Z=1,C=0,V=0,N=0).
 * --------------------------------------------------------------------------*/
rev_object_hook_v10:
        movem.l %a0-%a2/%d1-%d2,-(%sp)
        addq.w  #1,REV_D_HOOK               /* chamadas brutas do sitio 0x782A0 */
        move.l  %a6,REV_D_NATIVE            /* ponteiro completo do objeto em %a6 */
        move.w  %a6,%d1
        cmpi.w  #0x884e,%d1                 /* mesma palavra baixa do bloco do P2 */
        bne.w   .rev_hook_word_ok
        addq.w  #1,REV_D_MATCH
        move.l  %a6,REV_D_PTR2
.rev_hook_word_ok:
        moveq   #0,%d0
        move.b  %d0,REV_F_FLAG(%a6)         /* réplica exata da limpeza nativa */
        movea.l %a6,%a0
        cmpa.l  #OBJ_REV_P2,%a0
        bne.w   .rev_hook_out
        addq.w  #1,REV_D_P2OK               /* vezes em que %a6 era exatamente o P2 */
        move.b  REV_F_STATE(%a6),%d1
        move.b  %d1,REV_D_STATE             /* estado visto no sítio */
        tst.b   REV_MODE
        beq.w   .rev_hook_out
        tst.b   REV_ARM
        beq.w   .rev_hook_out
        move.b  REV_F_STATE(%a0),%d1
        cmpi.b  #0x0e,%d1                   /* hurt */
        beq.w   .rev_hook_write
        cmpi.b  #0x08,%d1                   /* blockstun */
        bne.w   .rev_hook_out
.rev_hook_write:
        addq.w  #1,REV_D_APPLY
        move.b  #1,REV_F_FLAG(%a0)
        move.b  REV_ID,%d2
        move.b  %d2,REV_F_ID(%a0)
        move.b  REV_STR,%d2
        move.b  %d2,REV_F_STR(%a0)
        subq.b  #1,REV_WINDOW
        bne.w   .rev_hook_out
        clr.b   REV_ARM                     /* janela vencida sem executar */
        addq.w  #1,REV_D_EXPIRE
.rev_hook_out:
        movem.l (%sp)+,%a0-%a2/%d1-%d2
        moveq   #0,%d0
        jmp     0x000782a6:l

/* ---------------------------------------------------------------------------
 * 2) Motor de episódio. Uma passada por VBlank.
 * --------------------------------------------------------------------------*/
rev_engine_v10:
        movem.l %d0-%d2/%a0-%a1,-(%sp)
        cmpi.w  #0x5256,REV_MAGIC
        beq.w   .rev_engine_scope
        bsr.w   rev_init_v10
.rev_engine_scope:
        movea.l #OBJ_REV_P2,%a0
        move.b  REV_F_CHAR(%a0),%d0
        move.b  %d0,REV_CHAR
        cmpi.b  #REV_KEN,%d0
        beq.w   .rev_engine_live
        bra.w   .rev_engine_reset
.rev_engine_live:
        cmpi.w  #0x000a,0x00ff8008
        beq.w   .rev_engine_menu_check
        bra.w   .rev_engine_reset
.rev_engine_menu_check:
        tst.b   MENU_OPEN
        bne.w   .rev_engine_reset           /* abrir o menu cancela o armo */
        move.b  REV_F_STATE(%a0),%d0        /* estado atual do P2 */
        cmpi.b  #0x06,%d0                   /* pouso: episódio virou queda */
        bne.w   .rev_engine_no_landing
        move.b  #1,REV_KNOCK
        cmpi.b  #3,REV_TRIGGER
        bne.w   .rev_engine_no_landing
        tst.b   REV_ARM
        beq.w   .rev_engine_no_landing
        clr.b   REV_ARM                     /* EMPE desiste de contato com queda */
        addq.w  #1,REV_D_SKIP
.rev_engine_no_landing:
        move.b  REV_PREV_STATE,%d1
        move.b  %d0,REV_PREV_STATE
        tst.b   REV_EPISODE
        bne.w   .rev_engine_in_episode
        cmpi.b  #0x0e,%d0
        beq.w   .rev_engine_start
        cmpi.b  #0x08,%d0
        beq.w   .rev_engine_start
        bra.w   .rev_engine_done
.rev_engine_start:
        cmpi.b  #0x0e,%d1
        beq.w   .rev_engine_done            /* já era hurt: não é novo contato */
        cmpi.b  #0x08,%d1
        beq.w   .rev_engine_done
        addq.w  #1,REV_D_EPIS
        move.b  #1,REV_EPISODE
        clr.b   REV_KNOCK
        clr.b   REV_ARM
        tst.b   REV_MODE
        beq.w   .rev_engine_done
        cmpi.b  #1,REV_TRIGGER
        bne.w   .rev_engine_choose
        tst.b   REV_ONCE                    /* UMA já resolvida aguarda rearmar */
        bne.w   .rev_engine_skipped
.rev_engine_choose:
        bsr.w   rev_choose_v10
        move.b  #REV_WIN_DEFAULT,REV_WINDOW
        cmpi.b  #2,REV_TRIGGER              /* QUEDA espera a queda aparecer */
        beq.w   .rev_engine_done
        move.b  #1,REV_ARM
        bra.w   .rev_engine_done
.rev_engine_skipped:
        addq.w  #1,REV_D_SKIP
        bra.w   .rev_engine_done
.rev_engine_in_episode:
        cmpi.b  #0x0c,%d0                   /* especial começou? */
        bne.w   .rev_engine_running
        move.b  REV_F_SPID(%a0),%d2
        cmp.b   REV_ID,%d2
        beq.w   .rev_engine_fired
        move.b  REV_F_SPID2(%a0),%d2        /* Ken escreve o id em +0x88 */
        cmp.b   REV_ID,%d2
        bne.w   .rev_engine_running
.rev_engine_fired:
        addq.w  #1,REV_D_FIRED
        move.b  %d0,REV_D_STATE
        clr.b   REV_ARM
        clr.b   REV_EPISODE
        clr.b   REV_WINDOW
        cmpi.b  #1,REV_TRIGGER
        bne.w   .rev_engine_done
        move.b  #1,REV_ONCE
        bra.w   .rev_engine_done
.rev_engine_running:
        cmpi.b  #0x0e,%d0
        beq.w   .rev_engine_trigger_check
        cmpi.b  #0x08,%d0
        beq.w   .rev_engine_trigger_check
        cmpi.b  #0x14,%d0                   /* arremesso: sem reversal aqui */
        beq.w   .rev_engine_throw
        cmpi.b  #0x0c,%d0
        beq.w   .rev_engine_done
        tst.b   REV_ARM
        beq.w   .rev_engine_close
        clr.b   REV_ARM
        addq.w  #1,REV_D_EXPIRE             /* terminou sem executar */
        bra.w   .rev_engine_close
.rev_engine_throw:
        tst.b   REV_ARM
        beq.w   .rev_engine_done
        clr.b   REV_ARM
        addq.w  #1,REV_D_SKIP
        bra.w   .rev_engine_done
.rev_engine_trigger_check:
        cmpi.b  #2,REV_TRIGGER
        bne.w   .rev_engine_done
        tst.b   REV_KNOCK                   /* QUEDA arma na queda, tarde mas útil */
        beq.w   .rev_engine_done
        tst.b   REV_ARM
        bne.w   .rev_engine_done
        move.b  #1,REV_ARM
        move.b  #REV_WIN_DEFAULT,REV_WINDOW
        bra.w   .rev_engine_done
.rev_engine_close:
        clr.b   REV_EPISODE
        bra.w   .rev_engine_done
.rev_engine_reset:
        clr.b   REV_ARM
        clr.b   REV_EPISODE
        clr.b   REV_KNOCK
        clr.b   REV_WINDOW
        clr.b   REV_PREV_STATE
.rev_engine_done:
        movem.l (%sp)+,%d0-%d2/%a0-%a1
        rts

rev_init_v10:
        lea     REV_BLOCK,%a0
        moveq   #0,%d0
        moveq   #32-1,%d1                   /* move.b deixaria o word alto de D1 lixo -> dbra varria RAM do jogo */
.rev_init_loop:
        move.b  %d0,(%a0)+
        dbra    %d1,.rev_init_loop
        move.w  #0x5256,REV_MAGIC
        move.w  #0x9e37,REV_SEED
        move.b  #4,REV_ID                   /* Ken: Shoryuken */
        move.b  #2,REV_STR                  /* força média */
        rts

rev_choose_v10:
        /* FIXO conserva REV_ID/REV_STR; ALEAT sorteia na tabela do personagem. */
        cmpi.b  #2,REV_MODE
        bne.w   .rev_choose_done
        bsr.w   rev_rng_v10
        andi.w  #0x00ff,%d0
.rev_choose_mod:
        cmpi.w  #9,%d0
        bcs.w   .rev_choose_index
        subq.w  #8,%d0
        subq.w  #1,%d0
        bra.w   .rev_choose_mod
.rev_choose_index:
        lsl.w   #1,%d0
        lea     rev_ken_table_v10(%pc),%a1
        adda.w  %d0,%a1
        move.b  0(%a1),REV_ID
        move.b  1(%a1),REV_STR
.rev_choose_done:
        rts

rev_rng_v10:
        /* LFSR 16 bits (0xb400) próprio; não consome o gerador do jogo. */
        move.w  REV_SEED,%d0
        beq.w   .rev_rng_reseed
        move.w  %d0,%d1
        lsr.w   #1,%d1
        bcc.w   .rev_rng_no_eor
        eori.w  #0xb400,%d1
.rev_rng_no_eor:
        move.w  %d1,REV_SEED
        move.w  %d1,%d0
        rts
.rev_rng_reseed:
        move.w  0x00ff8dce,%d0
        beq.w   .rev_rng_static
        or.w    #0x0001,%d0
        move.w  %d0,REV_SEED
        rts
.rev_rng_static:
        move.w  #0x9e37,REV_SEED
        moveq   #0,%d0
        rts

/* ---------------------------------------------------------------------------
 * 3) Menu: linhas da aba DUMMY, janela de 3 linhas e linha REV (índice 8).
 * --------------------------------------------------------------------------*/
rev_menu_rows_v10:
        movem.l %d0-%d2/%a0-%a1,-(%sp)
        moveq   #0,%d7
        moveq   #4,%d6
        clr.b   REV_SCROLL
        move.b  MENU_TAB,%d0
        beq.w   .rev_rows_done
        cmpi.b  #1,%d0
        beq.w   .rev_rows_dummy
        moveq   #6,%d7
        moveq   #1,%d6
        bra.w   .rev_rows_done
.rev_rows_dummy:
        moveq   #3,%d6
        moveq   #0,%d7
        move.b  MENU_SEL,%d0
        cmpi.b  #3,%d0
        bne.w   .rev_rows_done
        moveq   #1,%d7                      /* empurra a janela uma linha */
        move.b  #1,REV_SCROLL               /* %d6 e o NUMERO de linhas: 3 continuam visiveis */
.rev_rows_done:
        movem.l (%sp)+,%d0-%d2/%a0-%a1
        rts

rev_map_row_v10:
        /* Indice RELATIVO (%d5) da aba DUMMY -> indice GLOBAL da opcao em %d7.
           Nao usar %d7 como fonte: o loop incrementa %d7 depois do mapeamento,
           o que fazia todas as linhas cairam em table[0] = STUN. */
        movem.l %d0-%d2/%a0-%a1,-(%sp)
        tst.b   DIR_CAPTURE_V8
        bne.w   .rev_map_done
        cmpi.b  #1,MENU_TAB
        bne.w   .rev_map_done
        move.b  %d5,%d0                   /* %d5 e o indice RELATIVO que o loop nativo incrementa */
        andi.w  #0x00ff,%d0
        cmpi.w  #3,%d0
        bls.w   .rev_map_ok
        moveq   #0,%d0
.rev_map_ok:
        lea     rev_dummy_row_ids_v10(%pc),%a0
        move.b  0(%a0,%d0.w),%d7
.rev_map_done:
        movem.l (%sp)+,%d0-%d2/%a0-%a1
        rts

rev_cycle_option_v10:
        move.b  REV_MODE,%d0
        addq.b  #1,%d0
        cmpi.b  #3,%d0
        bcs.w   .rev_cycle_store
        moveq   #0,%d0
.rev_cycle_store:
        move.b  %d0,REV_MODE
        clr.b   REV_ARM
        clr.b   REV_ONCE
        clr.b   REV_EPISODE
        clr.b   REV_KNOCK
        rts

rev_menu_label_v10:
        cmpi.b  #8,%d7
        beq.w   .rev_label_here
        bra.w   menu_shadow_label_v9s
.rev_label_here:
        lea     rev_label_name_v10(%pc),%a0
        bra.w   copy_menu_string_v8

rev_menu_value_v10:
        cmpi.b  #8,%d7
        beq.w   .rev_value_here
        bra.w   menu_shadow_value_v9s
.rev_value_here:
        moveq   #0,%d0
        move.b  REV_MODE,%d0
        beq.w   .rev_value_off
        cmpi.b  #1,%d0
        beq.w   .rev_value_fixed
        lea     rev_value_rnd_v10(%pc),%a0
        bra.w   copy_menu_string_v8
.rev_value_fixed:
        lea     rev_value_fix_v10(%pc),%a0
        bra.w   copy_menu_string_v8
.rev_value_off:
        lea     rev_value_off_v10(%pc),%a0
        bra.w   copy_menu_string_v8

rev_rearm_v10:
        /* Called when the dummy character or the style changes. */
        clr.b   REV_ARM
        clr.b   REV_ONCE
        clr.b   REV_EPISODE
        clr.b   REV_KNOCK
        rts

        .align 2
rev_ken_table_v10:
        .byte 0,0, 0,2, 0,4
        .byte 2,0, 2,2, 2,4
        .byte 4,0, 4,2, 4,4
rev_dummy_row_ids_v10:
        .byte 4,5,7,8
rev_label_name_v10:
        .asciz "REV"
rev_value_off_v10:
        .asciz "DESLIGA"
rev_value_fix_v10:
        .asciz "FIXO"
rev_value_rnd_v10:
        .asciz "ALEAT"
        .align 2
        .asciz "SSF2X_V10_REVERSAL_PILOT_KEN"
        .align 2
