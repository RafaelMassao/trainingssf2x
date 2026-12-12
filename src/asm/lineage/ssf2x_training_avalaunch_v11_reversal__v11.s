/*
 * SSF2X Japan 940223 (ssf2xjr1) — 68000 training V9S UNTESTED: same HUD checker behind menu.
 * ROM3/4 v3 entrypoints are fixed; update ROM10 only.
 * Expansion window: 0x380000 (ROM10, 512 KiB). Do not burn before board/socket fit is confirmed.
 * P1 Start hold >30 native ticks and release opens; hold >=10 and release closes.
 * D-pad selects. Up from first row focuses tabs, L/R chooses tab, Down enters rows.
 * B1 or L/R changes a value, B2 closes, B3 advances tabs.
 * Options: P1/P2 full health and meter, P2 dizzy control, P2 start position, Boxer charge HUD.
 * No Pof/Asunaro addons are included in this build.
 */

        .text
        .align  2

        /* FFB100 overlaps the engine actor pool; use reserved lower-WRAM scratch. */
        .equ    P1_HP_ON,       0x00ff7f00
        .equ    P1_METER_ON,    0x00ff7f01
        .equ    P2_HP_ON,       0x00ff7f02
        .equ    P2_METER_ON,    0x00ff7f03
        .equ    DIZZY_MODE,     0x00ff7f04   /* 0 normal, 1 off, 2 always */
        .equ    DUMMY_POS,      0x00ff7f05   /* 0 mid, 1 left, 2 right */
        .equ    HUD_ON,         0x00ff7f06
        .equ    MENU_OPEN,      0x00ff7f07
        .equ    MENU_SEL,       0x00ff7f08   /* local row: 0..3 treino, 0..1 dummy, 0 boxer */
        .equ    COIN_HELD,      0x00ff7f09
        .equ    COIN_TICKS,     0x00ff7f0a
        .equ    INPUT_PREV,     0x00ff7f0b
        .equ    POS_PENDING,    0x00ff7f0c
        .equ    FIGHT_SEEN,     0x00ff7f0d
        .equ    SIGNATURE,      0x00ff7f0e   /* word 0x5452 */
        .equ    HUD_TICKS,      0x00ff7f10
        .equ    HUD_PAGE,       0x00ff7f11
        .equ    MENU_TAB,       0x00ff7f12   /* 0 treino, 1 dummy, 2 boxer */
        .equ    MENU_FOCUS,     0x00ff7f13   /* 0 rows, 1 tab bar */
        .equ    EXIT_GUARD,     0x00ff7f14   /* wait for menu controls to release */
        .equ    MENU_BUF,       0x00ff7f20
        .equ    FONT_WHITE_ACTIVE, 0x00ff7f16
        .equ    FONT_WHITE_SLOT,   0x00ff7f17
        .equ    FONT_PAL_BASE,     0x00ff7f18
        .equ    FONT_GREEN_ACTIVE, 0x00ff7f1c
        .equ    FONT_GREEN_SLOT,   0x00ff7f1d
        .equ    FONT_DRAW_WORD,    0x00ff7f1e
        .equ    FONT_DRAW_SLOT,    0x00ff7f1f
        .equ    FONT_NATIVE_MASK,  0x00ff7f30
        .equ    FONT_MASK_VALID,   0x00ff7f38
        .equ    FONT_MASK_BANK,    0x00ff7f39
        .equ    FONT_WHITE_BACKUP, 0x00ff7f40
        .equ    FONT_GREEN_BACKUP, 0x00ff7f60
        .equ    DIR_MODE_V8,     0x00ff7f34 /*0 free,1..8 fixed absolute joystick directions*/
        .equ    DIR_CAPTURE_V8,  0x00ff7f35 /*P1 joystick selection sub-menu*/
        .equ    DIR_WORD_V8,     0x00ff7f36 /*cached active-low IN0 P2 direction mask*/
        .equ    HUD_WHITE_ATTR, 0x0008   /* V26: nao usado -- o texto segue FONT_DRAW_WORD, a linha branca do menu (sonda 83) */
        .equ    OBJ_FIRST,      0x00701368   /* 0x700000 + 621 * 8 */
        .equ    OBJ_END,        0x00701900   /* V20: 800 slots (era 702) */   /* 81 slots, stops before original terminator 702 */

/* V49 - knobs de custo zero (V49_NOTAS_BANCADA.md).  A sombra do guarda mora
 * em 0xFF7A00..0xFF7A1F, janela comprovadamente livre pela sonda
 * reversal_impl/mame_v49_ram.lua; o include (GH_V40_SIGB) aponta para a
 * mesma base -- antes ela ficava em 0xFF7F60 = FONT_GREEN_BACKUP.
 * O codigo do guarda pago pelo sled de NOPs da V47: 56 bytes = 28 NOPs. */
        .equ    GH_V49_SIGIN,     0x00ff7a14 /* cursor do jogo na entrada  */
        .equ    GH_V49_SIGOUT,    0x00ff7a18 /* cursor na saida do painel   */
        .equ    GH_V49_TAILPC,    0x00ff7a1c /* fim da fila do ultimo quadro*/
        .ifndef GH_V49_TAIL
        .equ    GH_V49_TAIL,      1
        .endif
        .ifndef GH_V49_PG
        .equ    GH_V49_PG,        0
        .endif
        .ifndef GH_V49_FONTC
        .equ    GH_V49_FONTC,     0
        .endif
        .if GH_V49_PG
        .equ    GH_V49_NOP,       298
        .else
        .equ    GH_V49_NOP,       326
        .endif

/* V85 - knobs do HUD por copia (docs/V85_HUD_ZERO.md). */
        .ifndef GH_V85_IMG
        .equ    GH_V85_IMG,       0
        .endif
        .if GH_V85_IMG
        .equ    GH_V85_SLED,      295  /* 326 NOPs menos o guarda */
        .else
        .equ    GH_V85_SLED,      GH_V49_NOP
        .endif

/* V87 - knobs da sonda de ablacao e do HUD por copia. */
        .ifndef GH_V87_ABL
        .equ    GH_V87_ABL,       0
        .endif
        .ifndef GH_V87_HUD
        .equ    GH_V87_HUD,       1
        .endif
        .ifndef GH_V87_CHAR
        .equ    GH_V87_CHAR,      0
        .endif
        .ifndef GH_V87_TAIL
        .equ    GH_V87_TAIL,      0
        .endif
        .ifndef GH_V90_CHAR
        .equ    GH_V90_CHAR,      1
        .endif

        .globl  training_wrapper
training_wrapper:
        /* Preserve the original IRQ helper before applying the training options. */
        jsr     training_pre_irq_v7:l
        move.w  %sr,-(%sp)
        movem.l %d0-%d7/%a0-%a6,-(%sp)

        bsr.w   init_training_state
        bsr.w   training_poll_ui_v5

        /* 0x000A is the verified in-fight global state for this set. */
        cmpi.w  #0x000a,0x00ff8008
        bne.w   .not_fighting
        tst.b   FIGHT_SEEN
        bne.s   .fight_ready
        move.b  #1,FIGHT_SEEN
        move.b  #1,POS_PENDING
.fight_ready:
        bsr.w   apply_training_options
        bsr.w   apply_dummy_position
        tst.b   MENU_OPEN
        bne.w   draw_training_menu
        tst.b   HUD_ON
        bne.s   .draw_hud
        jmp     gh_v20_banner_only_v20:l
        nop
.draw_hud:
        bsr.w   draw_boxer_hud
        bra.w   restore_context

.not_fighting:
        clr.b   FIGHT_SEEN
        bra.w   restore_context

restore_context:
        movem.l (%sp)+,%d0-%d7/%a0-%a6
        move.w  (%sp)+,%sr
        rts

init_training_state:
        cmpi.w  #0x5458,SIGNATURE
        beq.w   .state_ready
        /* Start in the requested training configuration; every item remains reversible in-menu. */
        move.b  #1,P1_HP_ON
        move.b  #1,P1_METER_ON
        move.b  #1,P2_HP_ON
        move.b  #1,P2_METER_ON
        move.b  #1,DIZZY_MODE
        clr.b   DUMMY_POS
        move.b  #1,HUD_ON
        clr.b   MENU_OPEN
        clr.b   MENU_SEL
        clr.b   MENU_TAB
        clr.b   MENU_FOCUS
        clr.b   EXIT_GUARD
        clr.b   COIN_HELD
        clr.b   COIN_TICKS
        clr.b   INPUT_PREV
        clr.b   POS_PENDING
        clr.b   FIGHT_SEEN
        move.b  #120,HUD_TICKS
        clr.b   HUD_PAGE
        jsr     init_font_state_v7:l
        nop
.state_ready:
        rts

poll_training_menu:
        bra.w   poll_training_menu_v8
        .rept 224
        nop
        .endr

next_menu_tab:
        addq.b  #1,MENU_TAB
        cmpi.b  #3,MENU_TAB
        bcs.s   .next_tab_done
        clr.b   MENU_TAB
.next_tab_done:
        clr.b   MENU_SEL
        rts

cycle_selected_option:
        bra.w   gh_v37_cycle_hook_v37
        .rept 118
        nop
        .endr

apply_training_options:
        /* Pof infinite-time policy; preserve original timer fraction. */
        cmpi.b  #0x98,0x00ff8dce
        bcc.s   .training_time_ready
        move.w  #0x9928,0x00ff8dce
.training_time_ready:
        /* FBNeo SSF2T uses 0x7FFF as trainingmaxhealth and 0x30 as full super. */
        bsr.w   training_refill_p1
        .rept   14                 /* 4-byte BSR + 28-byte pad = original 32 bytes */
        nop
        .endr
.p1_meter:
        tst.b   P1_METER_ON
        beq.s   .p2_hp
        move.b  #0x30,0x00ff8702
.p2_hp:
        bsr.w   training_refill_p2
        .rept   14                 /* 4-byte BSR + 28-byte pad = original 32 bytes */
        nop
        .endr
.p2_meter:
        tst.b   P2_METER_ON
        beq.s   .p2_dizzy
        move.b  #0x30,0x00ff8b02
.p2_dizzy:
        /* Current SSF2T script writes timeout and damage words at FF88AA/FF88AC. */
        cmpi.b  #1,DIZZY_MODE
        beq.s   .dizzy_off
        cmpi.b  #2,DIZZY_MODE
        beq.s   .dizzy_always
        rts
.dizzy_off:
        clr.w   0x00ff88aa
        clr.w   0x00ff88ac
        rts
.dizzy_always:
        /* Actual hit-time stun decision is handled by training_stun_gate. */
        rts

apply_dummy_position:
        bra.w   training_position_once
        .rept   54       /* retain all downstream ROM3/4 target addresses */
        nop
        .endr

clear_training_overlay:
        lea     OBJ_FIRST,%a1
        bsr.w   clear_overlay_tail
        rts

/* Clear only the 81 reserved object records; do not write the list end marker. */
clear_overlay_tail:
.tail_loop:
        cmpa.l  #OBJ_END,%a1
        bcc.s   .tail_done
        clr.l   (%a1)
        clr.l   4(%a1)
        movea.l %a1,%a3
        adda.l  #0x8000,%a3
        clr.l   (%a3)
        clr.l   4(%a3)
        adda.l  #8,%a1
        bra.s   .tail_loop
.tail_done:
        rts

draw_training_menu:
        bra.w   draw_training_menu_v5
        .rept   172
        nop
        .endr

build_option_label:
        bra.w   build_option_label_v8
        .rept 131
        nop
        .endr

build_option_value:
        bra.w   build_option_value_v8
        .rept 209
        nop
        .endr

draw_boxer_hud:
        bra.w   draw_boxer_hud_fast_v7
        .rept 242
        nop
        .endr

draw_text:
.text_loop:
        moveq   #0,%d2
        move.b  (%a0)+,%d2
        beq.s   .text_done
        cmpi.b  #32,%d2
        beq.s   .text_space
        cmpi.b  #48,%d2
        blo.s   .text_emit
        cmpi.b  #57,%d2
        bhi.s   .text_emit
        subi.b  #48,%d2
        andi.w  #0x00ff,%d2
.text_emit:
        bsr.w   emit_char
        bra.s   .text_loop
.text_space:
        addq.w  #8,%d0
        bra.s   .text_loop
.text_done:
        rts

draw_decimal_byte:
        bra.w   draw_decimal_state_v5
        .rept   24
        nop
        .endr

emit_char:
        cmpa.l  #OBJ_END,%a1
        bcc.s   .char_full
        move.w  %d0,%d3
        ori.w   #0xe000,%d3
        move.w  %d3,(%a1)
        move.w  %d1,2(%a1)
        ori.w   #0x8000,%d2
        move.w  %d2,4(%a1)
        move.w  %a4,6(%a1)
        /* The game swaps object banks during IRQ; keep the overlay in both. */
        movea.l %a1,%a3
        adda.l  #0x8000,%a3
        move.w  %d3,(%a3)
        move.w  %d1,2(%a3)
        move.w  %d2,4(%a3)
        move.w  %a4,6(%a3)
        addq.w  #8,%d0
        adda.l  #8,%a1
        rts
.char_full:
        addq.w  #8,%d0
        rts

        .globl  training_stun_gate
        nop
        nop
training_stun_gate:
        /* Active 7F06E stun routine: FP/A6 is the victim, verified by watchpoint. */
        cmpa.l  #0xffff884e,%a6
        bne.s   .stun_original
        cmpi.b  #1,DIZZY_MODE
        beq.s   .stun_never
        cmpi.b  #2,DIZZY_MODE
        beq.s   .stun_always_hit
.stun_original:
        /* Replay TST.W + BEQ.S from 7F06E. */
        tst.w   0x01f2(%a6)
        beq.s   .stun_original_start
        jmp     0x0007f074
.stun_original_start:
        jmp     0x0007f076
.stun_never:
        jmp     gh_v20_stun_never_v20:l
        nop
        nop
        nop
        nop
        nop
        nop
.stun_always_hit:
        jmp     gh_v35_always_v35:l
        .rept   6
        nop
        .endr
        .globl  training_input_gate
training_input_gate:
        bra.w   training_input_gate_v8
        .rept 11
        nop
        .endr

training_aux_input_gate:
        /* IN1 carries the remaining punch/kick buttons for both sides. */
        tst.b   EXIT_GUARD
        beq.s   .read_original_in1
        move.w  #0xffff,%d0
        jmp     0x00001c2c
.read_original_in1:
        jmp     gh_v18_aux_in1_live_v18
        nop
        nop
        .globl  training_core_input_gate
training_core_input_gate:
        bra.w   training_core_input_gate_v8
        .rept 13
        nop
        .endr

training_core_aux_input_gate:
        tst.b   EXIT_GUARD
        beq.s   .read_core_in1
        move.w  #0xffff,%d0
        jmp     0x000e998c
.read_core_in1:
        move.w  0x00804010,%d0
        jsr     gh_v18_gate_in1_v18:l
        jmp     0x000e998c

/* V4 helpers appended beyond all fixed v3 entrypoints. */
training_refill_p1:
        lea     0x00ff844e,%a2
        lea     0x00ff884e,%a3
        moveq   #0,%d2
        move.b  P1_HP_ON,%d2
        bra.w   training_refill_safe
training_refill_p2:
        lea     0x00ff884e,%a2
        lea     0x00ff844e,%a3
        moveq   #0,%d2
        move.b  P2_HP_ON,%d2
training_refill_safe:
        /* Never touch life/backup while either actor is in hitfreeze, hurt,
         * blockstun, throw, attack or jump. SSF2X Pof waits for a safe refill. */
        moveq   #0,%d0
        move.b  3(%a2),%d0
        andi.b  #0xfd,%d0           /* only standing=0 or crouching=2 */
        bne.w   .health_done
        move.b  3(%a3),%d0
        andi.b  #0xfd,%d0
        bne.w   .health_done
        tst.b   0x0047(%a2)
        bne.w   .health_done
        tst.b   0x0047(%a3)
        bne.w   .health_done
        tst.b   0x01d4(%a3)         /* Pof projectile_ready is true when byte is zero */
        bne.w   .health_done
        tst.w   0x01f0(%a2)         /* allow dizzy recovery to finish too */
        bne.w   .health_done
        tst.b   %d2
        beq.s   .health_normal
        move.w  #0x7fff,%d1
        cmp.w   0x002a(%a2),%d1
        bls.w   .health_done
        bra.s   .health_write
.health_normal:
        move.w  #0x0090,%d1
        cmp.w   0x002a(%a2),%d1
        bcc.w   .health_done        /* NORMAL doesn't refill genuine damage */
.health_write:
        move.w  %d1,0x002a(%a2)
        move.w  %d1,0x002c(%a2)
        move.w  %d1,0x01bc(%a2)
.health_done:
        rts

training_position_once:
        tst.b   MENU_OPEN           /* selection is committed only after menu closes */
        bne.w   .position_done
        tst.b   POS_PENDING
        beq.w   .position_done
        move.w  0x00ff8c54,%d1      /* native minimum camera-left coordinate */
        cmpi.b  #1,DUMMY_POS
        beq.s   .native_position_left
        move.w  0x00ff8c56,%d1      /* native maximum camera-left coordinate */
        cmpi.b  #2,DUMMY_POS
        beq.s   .native_position_right
        add.w   0x00ff8c54,%d1
        lsr.w   #1,%d1
        move.w  %d1,0x00ff8ed4      /* native horizontal camera origin, one shot */
        move.w  %d1,%d3
        subi.w  #0x00c0,%d3
        move.w  %d3,0x00ff8036      /* same-frame scroll companion */
        addi.w  #0x00c0,%d1        /* middle of the 384-pixel viewport */
        move.w  %d1,%d2
        subi.w  #0x0080,%d2
        bra.s   .native_position_write
.native_position_left:
        move.w  %d1,0x00ff8ed4      /* native horizontal camera origin, one shot */
        move.w  %d1,%d3
        subi.w  #0x00c0,%d3
        move.w  %d3,0x00ff8036      /* same-frame scroll companion */
        addi.w  #0x0028,%d1        /* character wall margin */
        move.w  %d1,%d2
        addi.w  #0x0080,%d2
        bra.s   .native_position_write
.native_position_right:
        move.w  %d1,0x00ff8ed4      /* native horizontal camera origin, one shot */
        move.w  %d1,%d3
        subi.w  #0x00c0,%d3
        move.w  %d3,0x00ff8036      /* same-frame scroll companion */
        addi.w  #0x0158,%d1        /* viewport width minus wall margin */
        move.w  %d1,%d2
        subi.w  #0x0080,%d2
.native_position_write:
        move.w  %d1,0x00ff8854
        move.w  %d2,0x00ff8454
        clr.b   POS_PENDING
.position_done:
        rts


        .align 2
        .ascii "SSF2X_AVALAUNCH_V4_SAFE_REFILL_POS_ONCE"
        .byte 0
        .align 2

/* V5 presentation helpers. No changes to v4 life, dizzy or position policy. */
draw_training_menu_v5:
        bra.w   draw_training_menu_v7
        .rept 169
        nop
        .endr

draw_decimal_state_v5:
        moveq   #0,%d4
        move.b  (%a0),%d4
        cmpi.w  #100,%d4
        bcc.s   .state_invalid
        divu.w  #10,%d4
        move.w  %d4,%d2
        beq.s   .state_units
        bsr.w   emit_char
.state_units:
        swap    %d4
        move.w  %d4,%d2
        bsr.w   emit_char
        rts
.state_invalid:
        moveq   #45,%d2
        bsr.w   emit_char
        moveq   #45,%d2
        bsr.w   emit_char
        rts

/* V5 native black-menu presentation; no palette/gameplay writes.
 * FF804E is the game's canonical CPS-B layer-control shadow.
 * Only records 0..620 are hidden; menu 621..701 and marker702 untouched.
 */
training_menu_background_v5:
        /* V9: never blank native tilemaps or native object records. */
        rts
        .rept 19
        nop
        .endr
.black_hide_native_objects:
        .rept 7
        nop
        .endr

training_poll_ui_v5:
        bsr.w   poll_training_menu
        jsr     rev_engine_v11:l
        clr.b   0x00ff7f15       /* obsolete full-screen-presentation flag */
        bra.s   .black_poll_done
        .rept 12
        nop
        .endr
.black_poll_done:
        rts

        .align 2
        .ascii "SSF2X_AVALAUNCH_V5_UI_HUD"
        .byte 0
        .align 2

/* Native 2x2 tile block: each tile has 128 pen0 pixels and 128 transparent15.
 * Palette22 pen0 is the game's existing dark blue. Never write a palette.
 * 10 records cover two160x32 panels; font records follow for native priority.
 */
draw_hud_bar_v6:
        bsr.w   training_prepare_font_v7
        move.w  #0x0058,%d0
        moveq   #1,%d6
.bar_column:
        moveq   #4,%d5
.bar_block:
        cmpa.l  #OBJ_END,%a1
        bcc.s   .bar_done
        move.w  %d0,%d3
        ori.w   #0xe000,%d3
        move.w  %d3,(%a1)
        move.w  #0x0040,2(%a1)
        move.w  #0xf270,4(%a1)
        move.w  #0x1109,6(%a1)
        movea.l %a1,%a3
        adda.l  #0x8000,%a3
        move.w  %d3,(%a3)
        move.w  #0x0040,2(%a3)
        move.w  #0xf270,4(%a3)
        move.w  #0x1109,6(%a3)
        adda.l  #8,%a1
        addi.w  #32,%d0
        dbra    %d5,.bar_block
        move.w  #0x0108,%d0
        dbra    %d6,.bar_column
.bar_done:
        rts
        .align 2
        .ascii "SSF2X_AVALAUNCH_V6_COMPACT_DITHER_HUD"
        .byte 0
        .align 2

/* V7 palettes are dynamically borrowed, NEVER declared globally reserved.
 * Native objects 0..620 in BOTH banks determine a 32-bit occupied mask.
 * Palette9 remains occupied because the HUD underlay references it.
 * Original palette RGB is restored before the next original IRQ helper.
 * If native code installed a different complete RGB table, keep its update.
 * Restore preserves any native brightness-nibble changes.
 * Only the currently selected native palette page (FF8030) is touched.
 */
training_pre_irq_v7:
        move.w  %sr,-(%sp)
        cmpi.w  #0x5458,SIGNATURE
        bne.w   .pre_irq_done_v7
        cmpi.w  #0x000a,0x00ff8008
        bne.s   .font_scope_end_v7
        tst.b   HUD_ON
        bne.s   .pre_irq_done_v7
        tst.b   MENU_OPEN
        bne.s   .pre_irq_done_v7
.font_scope_end_v7:
        movem.l %d0-%d7/%a0-%a6,-(%sp)
        bsr.w   restore_font_palettes_v7
        clr.b   FONT_MASK_VALID
        movem.l (%sp)+,%d0-%d7/%a0-%a6
.pre_irq_done_v7:
        move.w  (%sp)+,%sr
        jmp     0x00010efc

init_font_state_v7:
        clr.b   FONT_WHITE_ACTIVE
        clr.b   FONT_GREEN_ACTIVE
        move.b  #13,FONT_WHITE_SLOT
        move.b  #13,FONT_GREEN_SLOT
        clr.b   FONT_DRAW_WORD
        move.b  #13,FONT_DRAW_SLOT
        clr.l   FONT_NATIVE_MASK
        clr.b   FONT_MASK_VALID
        clr.b   DIR_MODE_V8
        clr.b   DIR_CAPTURE_V8
        move.w  #0xffff,DIR_WORD_V8
        move.w  #0x5458,SIGNATURE
        rts

restore_font_palettes_v7:
        tst.b   FONT_WHITE_ACTIVE
        beq.s   .restore_green_v7
        moveq   #0,%d0
        move.b  FONT_WHITE_SLOT,%d0
        lsl.l   #5,%d0
        movea.l FONT_PAL_BASE,%a0
        adda.l  %d0,%a0
        lea     FONT_WHITE_BACKUP,%a2
        lea     0x002e4c00,%a3
        bsr.w   restore_one_font_palette_v7
        clr.b   FONT_WHITE_ACTIVE
.restore_green_v7:
        tst.b   FONT_GREEN_ACTIVE
        beq.s   .restore_palettes_done_v7
        moveq   #0,%d0
        move.b  FONT_GREEN_SLOT,%d0
        lsl.l   #5,%d0
        movea.l FONT_PAL_BASE,%a0
        adda.l  %d0,%a0
        lea     FONT_GREEN_BACKUP,%a2
        lea     0x002e4c80,%a3
        bsr.w   restore_one_font_palette_v7
        clr.b   FONT_GREEN_ACTIVE
.restore_palettes_done_v7:
        rts

restore_one_font_palette_v7:
        movea.l %a0,%a1
        movea.l %a3,%a4
        moveq   #15,%d6
.palette_compare_v7:
        move.w  (%a1)+,%d1
        andi.w  #0x0fff,%d1
        move.w  (%a4)+,%d2
        andi.w  #0x0fff,%d2
        cmpi.w  #8,%d6           /* element7: training black glyph outline */
        bne.s   .compare_rgb_v7
        moveq   #0,%d2
.compare_rgb_v7:
        cmp.w   %d1,%d2
        bne.s   .palette_restore_done_v7 /* a native palette update wins */
        dbra    %d6,.palette_compare_v7
        moveq   #15,%d6
.palette_restore_v7:
        move.w  (%a0),%d1
        andi.w  #0xf000,%d1
        move.w  (%a2)+,%d2
        andi.w  #0x0fff,%d2
        or.w    %d2,%d1
        move.w  %d1,(%a0)+
        dbra    %d6,.palette_restore_v7
.palette_restore_done_v7:
        rts

training_prepare_font_v7:
        bra.w   training_prepare_font_fast_v7

/* 700000 is WRITE ONLY. Read BOTH physical banks through 708000 instead.
 * FF82C4 is the proven native bank-control shadow (CPU1988/19BA/C6740).
 * Temporarily select the other bank, read, then restore the native selection.
 * No object writes occur during the swap. IRQ masks/CPU context are retained.
 * Cache the conservative union until native bank shadow changes. This avoids
 * repeating a full scan for the multiple raster IRQs of a single game frame.
 * All attributes, including stale/empty records, count as occupied: safe
 * false positives are preferred to risking a native colour collision.
 */
native_palette_bitmap_v7:
        move.w  %sr,-(%sp)
        ori.w   #0x0700,%sr
        moveq   #0,%d4
        move.w  0x00ff82c4,%d4
        andi.w  #1,%d4
        tst.b   0x00ff82c8      /* native2AEE flips shadow before the hardware write */
        beq.s   .bitmap_actual_bank_v7
        eori.w  #1,%d4         /* same actual-bank relation used by nativeC6A18 */
.bitmap_actual_bank_v7:
        tst.b   0x00ff838c
        bne.s   .bitmap_refresh_v7
        tst.b   FONT_MASK_VALID
        beq.s   .bitmap_refresh_v7
        tst.b   FONT_MASK_VALID    /*V55: mesma forma, 10 bytes*/
        beq.s   .bitmap_refresh_v7 /*V55: cache nao morre mais no banco*/
        move.l  FONT_NATIVE_MASK,%d7
        move.w  (%sp)+,%sr
        rts
.bitmap_refresh_v7:
        moveq   #0,%d7
        bset    #9,%d7
        bsr.w   scan_readable_bank_attrs_v7
        move.w  %d4,%d0
        eori.w  #1,%d0
        move.w  %d0,0x008040e0
        bsr.w   scan_readable_bank_attrs_v7
        move.w  %d4,0x008040e0
        move.l  %d7,FONT_NATIVE_MASK
        move.b  %d4,FONT_MASK_BANK
        move.b  #1,FONT_MASK_VALID
        move.w  (%sp)+,%sr
        rts

scan_readable_bank_attrs_v7:
        lea     0x00708000,%a0
        moveq   #0,%d2
        tst.b   0x00ff838c      /* partial native build: do not trust its old limit */
        bne.s   .scan_bound_ready_v7
        move.w  0x00ff82be,%d2 /* native descending-list low-water mark, bank0 */
        cmp.w   0x00ff82c0,%d2
        bls.s   .scan_bound_candidate_v7
        move.w  0x00ff82c0,%d2 /* conservative minimum of BOTH native banks */
.scan_bound_candidate_v7:
        cmpi.w  #621,%d2
        bcs.s   .scan_bound_ready_v7
        moveq   #0,%d2         /* uninitialized/out-of-range limit: scan all */
.scan_bound_ready_v7:
        move.w  #621,%d6
        sub.w   %d2,%d6
        lsl.w   #3,%d2
        adda.w  %d2,%a0
        move.w  %d6,%d5
        andi.w  #15,%d5
        lsr.w   #4,%d6
        beq.s   .attr_scan_tail_v7
        subq.w  #1,%d6
.attr_scan_block_v7:
        .set    attr_offset_v7,6
        .rept   16
        move.w  attr_offset_v7(%a0),%d0
        bset    %d0,%d7
        .set    attr_offset_v7,attr_offset_v7+8
        .endr
        adda.w  #128,%a0
        dbra    %d6,.attr_scan_block_v7
.attr_scan_tail_v7:
        tst.w   %d5
        beq.s   .attr_scan_done_v7
        subq.w  #1,%d5
.attr_scan_tail_loop_v7:
        move.w  6(%a0),%d0
        bset    %d0,%d7
        adda.w  #8,%a0
        dbra    %d5,.attr_scan_tail_loop_v7
.attr_scan_done_v7:
        rts

find_unused_font_palette_v7:
        moveq   #26,%d0
        moveq   #31,%d6
.palette_find_v7:
        btst    %d0,%d7
        beq.s   .palette_found_v7
        addq.w  #1,%d0
        andi.w  #31,%d0
        dbra    %d6,.palette_find_v7
        moveq   #-1,%d0
.palette_found_v7:
        rts

borrow_font_palette_v7:
        moveq   #15,%d6
.palette_borrow_v7:
        move.w  (%a0),%d1
        move.w  %d1,(%a2)+
        andi.w  #0xf000,%d1
        move.w  (%a3)+,%d2
        andi.w  #0x0fff,%d2
        cmpi.w  #8,%d6
        bne.s   .borrow_rgb_v7
        moveq   #0,%d2
.borrow_rgb_v7:
        or.w    %d2,%d1
        move.w  %d1,(%a0)+
        dbra    %d6,.palette_borrow_v7
        rts

emit_char_v7:
        cmpa.l  #OBJ_END,%a1
        bcc.s   .char_full_v7
        move.w  %d0,%d3
        ori.w   #0xe000,%d3
        move.w  %d3,(%a1)
        move.w  %d1,2(%a1)
        ori.w   #0x8000,%d2
        move.w  %d2,4(%a1)
        move.w  %a4,6(%a1)
        movea.l %a1,%a3
        adda.l  #0x8000,%a3
        move.w  %a4,6(%a3)
        move.w  %d3,(%a3)
        move.w  %d1,2(%a3)
        move.w  %d2,4(%a3)
        addq.w  #8,%d0
        adda.l  #8,%a1
        rts
.char_full_v7:
        addq.w  #8,%d0
        rts

draw_training_menu_v7:
        bsr.w   training_prepare_font_v7
        /* Same F270 32x32 checker/palette9/1109 as the working HUD.
         * 27 small records cover288x96. No native-layer takeover.
         */
        jsr     gh_v34_menu_bg_v34:l
        .rept 23   /*V37: -4 B, paga o jsr das caixas*/
        nop
        .endr
.v9_menu_text:
        move.l  #0x54524549,MENU_BUF
        move.l  #0x4e4f0000,MENU_BUF+4
        tst.b   MENU_TAB
        bne.s   .menu_treino_white_v7
        move.b  FONT_GREEN_SLOT,FONT_DRAW_SLOT
        movea.w FONT_DRAW_WORD,%a4
.menu_treino_white_v7:
        move.w  #0x0078,%d0
        move.w  #0x0046,%d1
        lea     MENU_BUF,%a0
        bsr.w   draw_text
        move.b  FONT_WHITE_SLOT,FONT_DRAW_SLOT
        movea.w FONT_DRAW_WORD,%a4
        move.l  #0x44554d4d,MENU_BUF
        move.l  #0x59000000,MENU_BUF+4
        cmpi.b  #1,MENU_TAB
        bne.s   .menu_dummy_white_v7
        move.b  FONT_GREEN_SLOT,FONT_DRAW_SLOT
        movea.w FONT_DRAW_WORD,%a4
.menu_dummy_white_v7:
        move.w  #0x00d8,%d0
        move.w  #0x0046,%d1
        lea     MENU_BUF,%a0
        bsr.w   draw_text
        move.b  FONT_WHITE_SLOT,FONT_DRAW_SLOT
        movea.w FONT_DRAW_WORD,%a4
        move.l  #0x4d495343,MENU_BUF   /*V37: MISC*/
        move.l  #0x00000000,MENU_BUF+4
        cmpi.b  #2,MENU_TAB
        bne.s   .menu_boxer_white_v7
        move.b  FONT_GREEN_SLOT,FONT_DRAW_SLOT
        movea.w FONT_DRAW_WORD,%a4
.menu_boxer_white_v7:
        move.w  #0x0130,%d0
        move.w  #0x0046,%d1
        lea     MENU_BUF,%a0
        bsr.w   draw_text
        move.w  #0x70,%d0
        tst.b   MENU_TAB
        beq.s   .menu_tab_cursor_v7
        move.w  #0xd0,%d0
        cmpi.b  #1,MENU_TAB
        beq.s   .menu_tab_cursor_v7
        move.w  #0x128,%d0
.menu_tab_cursor_v7:
        move.b  FONT_GREEN_SLOT,FONT_DRAW_SLOT
        movea.w FONT_DRAW_WORD,%a4
        move.w  #0x46,%d1
        moveq   #62,%d2
        bsr.w   emit_char
        jsr     rev_menu_rows_v11:l
.menu_rows_ready_v7:
        tst.b   DIR_CAPTURE_V8
        beq.s   .v8_regular_rows
        moveq   #7,%d7
        moveq   #1,%d6
.v8_regular_rows:
        move.b  REV_SCROLL,%d5
        tst.b   DIR_CAPTURE_V8
        beq.s   .v8_regular_selection
        moveq   #2,%d5
.v8_regular_selection:
        move.w  #0x58,%d1
.menu_row_v7:
        jsr     rev_map_row_v11:l
.v8_row_index_ready:
        move.b  FONT_WHITE_SLOT,FONT_DRAW_SLOT
        movea.w FONT_DRAW_WORD,%a4
        tst.b   MENU_FOCUS
        bne.s   .menu_label_v7
        cmp.b   MENU_SEL,%d5
        bne.s   .menu_label_v7
        move.b  FONT_GREEN_SLOT,FONT_DRAW_SLOT
        movea.w FONT_DRAW_WORD,%a4
        move.w  #0x70,%d0
        moveq   #62,%d2
        bsr.w   emit_char
.menu_label_v7:
        jsr     gh_v37_label_hook_v37:l
        move.w  #0x80,%d0
        lea     MENU_BUF,%a0
        bsr.w   draw_text
        jsr     gh_v37_value_hook_v37:l
        move.w  #0x140,%d0
        lea     MENU_BUF,%a0
        bsr.w   draw_text
        addi.w  #0x0c,%d1
        addq.b  #1,%d5
        addq.b  #1,%d7
        subq.w  #1,%d6
        bne.w   .menu_row_v7
        move.b  FONT_WHITE_SLOT,FONT_DRAW_SLOT
        movea.w FONT_DRAW_WORD,%a4
        move.l  #0x42312042,MENU_BUF
        move.l  #0x32000000,MENU_BUF+4
        move.l  #0x00000000,MENU_BUF+8
        move.l  #0x00000000,MENU_BUF+12
        tst.b   DIR_CAPTURE_V8
        beq.s   .v8_footer_ready
        lea     capture_footer_v8(%pc),%a0
        bsr.w   copy_menu_string_v8
.v8_footer_ready:
        move.w  #0x0070,%d0
        move.w  #0x0090,%d1
        lea     MENU_BUF,%a0
        nop
        nop
        bsr.w   training_menu_background_v5
        bsr.w   gh_v37_menotail_v37   /*V36: anota o rastro e cai no original*/
        bra.w   restore_context
        .align 2
        .ascii "SSF2X_AVALAUNCH_V7_NATIVE_WHITE_GREEN_DARK_GREY"
        .byte 0
        .align 2
/* Keep a borrowed palette while its complete RGB signature and native bitmap
 * remain valid. Retire it on native claim, RGB replacement, page change,
 * HUD/menu disable or leaving the fight. Never restore over a new RGB table.
 */
training_prepare_font_fast_v7:
        move.l  %a2,-(%sp)
        bsr.w   native_palette_bitmap_v7
        moveq   #0,%d0
        move.w  0x00ff8030,%d0
        lsl.l   #8,%d0
        andi.l  #0x0003ffff,%d0
        ori.l   #0x00900000,%d0
        cmp.l   FONT_PAL_BASE,%d0
        beq.s   .fast_page_ready_v7
        move.l  %d0,-(%sp)
        bsr.w   restore_font_palettes_v7
        move.l  (%sp)+,FONT_PAL_BASE
.fast_page_ready_v7:
        tst.b   MENU_OPEN
        bne.s   .fast_keep_green_v7
        bsr.w   retire_green_palette_v7
.fast_keep_green_v7:
        tst.b   FONT_GREEN_ACTIVE
        beq.s   .fast_white_check_v7
        moveq   #0,%d0
        move.b  FONT_GREEN_SLOT,%d0
        bset    %d0,%d7
.fast_white_check_v7:
        tst.b   FONT_WHITE_ACTIVE
        beq.w   .fast_allocate_white_v7
        moveq   #0,%d0
        move.b  FONT_WHITE_SLOT,%d0
        move.l  FONT_NATIVE_MASK,%d1
        btst    %d0,%d1
        beq.s   .fast_white_rgb_v7
        bsr.w   retire_white_palette_v7
        bra.s   .fast_allocate_white_v7
.fast_white_rgb_v7:
        lsl.l   #5,%d0
        movea.l FONT_PAL_BASE,%a0
        adda.l  %d0,%a0
        lea     0x002e4c00,%a3
        bsr.w   font_rgb_signature_matches_v7
        tst.w   %d0
        bne.w   .fast_white_ready_v7
        moveq   #0,%d0
        move.b  FONT_WHITE_SLOT,%d0
        bset    %d0,%d7         /* a newly installed native table wins */
        clr.b   FONT_WHITE_ACTIVE
        clr.b   FONT_MASK_VALID
.fast_allocate_white_v7:
        move.b  #13,FONT_WHITE_SLOT
        bsr.w   find_unused_font_palette_v7
        tst.w   %d0
        bmi.w   .fast_font_done_v7
        move.b  %d0,FONT_WHITE_SLOT
        lsl.l   #5,%d0
        movea.l FONT_PAL_BASE,%a0
        adda.l  %d0,%a0
        lea     FONT_WHITE_BACKUP,%a2
        lea     0x002e4c00,%a3
        bsr.w   borrow_font_palette_v7
        move.b  #1,FONT_WHITE_ACTIVE
.fast_white_ready_v7:
        moveq   #0,%d0
        move.b  FONT_WHITE_SLOT,%d0
        bset    %d0,%d7
        tst.b   MENU_OPEN
        beq.w   .fast_font_done_v7
        tst.b   FONT_GREEN_ACTIVE
        beq.s   .fast_allocate_green_v7
        moveq   #0,%d0
        move.b  FONT_GREEN_SLOT,%d0
        move.l  FONT_NATIVE_MASK,%d1
        btst    %d0,%d1
        beq.s   .fast_green_rgb_v7
        bsr.w   retire_green_palette_v7
        bra.s   .fast_allocate_green_v7
.fast_green_rgb_v7:
        lsl.l   #5,%d0
        movea.l FONT_PAL_BASE,%a0
        adda.l  %d0,%a0
        lea     0x002e4c80,%a3
        bsr.w   font_rgb_signature_matches_v7
        tst.w   %d0
        bne.s   .fast_font_done_v7
        moveq   #0,%d0
        move.b  FONT_GREEN_SLOT,%d0
        bset    %d0,%d7
        clr.b   FONT_GREEN_ACTIVE
        clr.b   FONT_MASK_VALID
.fast_allocate_green_v7:
        move.b  FONT_WHITE_SLOT,FONT_GREEN_SLOT
        bsr.w   find_unused_font_palette_v7
        tst.w   %d0
        bmi.s   .fast_font_done_v7
        move.b  %d0,FONT_GREEN_SLOT
        lsl.l   #5,%d0
        movea.l FONT_PAL_BASE,%a0
        adda.l  %d0,%a0
        lea     FONT_GREEN_BACKUP,%a2
        lea     0x002e4c80,%a3
        bsr.w   borrow_font_palette_v7
        move.b  #1,FONT_GREEN_ACTIVE
.fast_font_done_v7:
        move.b  FONT_WHITE_SLOT,FONT_DRAW_SLOT
        movea.l (%sp)+,%a2
        movea.w FONT_DRAW_WORD,%a4
        lea     OBJ_FIRST,%a1
        rts

/* Source tables contain RGB12 words, high nibbles zero. Element7 is black. */
font_rgb_signature_matches_v7:
        .set    sig_offset_v7,0
        .rept   8
        move.l  sig_offset_v7(%a0),%d1
        andi.l  #0x0fff0fff,%d1
        move.l  sig_offset_v7(%a3),%d2
        .if     sig_offset_v7==12
        andi.l  #0xffff0000,%d2
        .endif
        cmp.l   %d1,%d2
        bne.w   .signature_differs_v7
        .set    sig_offset_v7,sig_offset_v7+4
        .endr
        moveq   #1,%d0
        rts
.signature_differs_v7:
        moveq   #0,%d0
        rts

retire_white_palette_v7:
        tst.b   FONT_WHITE_ACTIVE
        beq.s   .retire_white_done_v7
        moveq   #0,%d0
        move.b  FONT_WHITE_SLOT,%d0
        lsl.l   #5,%d0
        movea.l FONT_PAL_BASE,%a0
        adda.l  %d0,%a0
        lea     FONT_WHITE_BACKUP,%a2
        lea     0x002e4c00,%a3
        bsr.w   restore_one_font_palette_v7
        clr.b   FONT_WHITE_ACTIVE
.retire_white_done_v7:
        rts

retire_green_palette_v7:
        tst.b   FONT_GREEN_ACTIVE
        beq.s   .retire_green_done_v7
        moveq   #0,%d0
        move.b  FONT_GREEN_SLOT,%d0
        lsl.l   #5,%d0
        movea.l FONT_PAL_BASE,%a0
        adda.l  %d0,%a0
        lea     FONT_GREEN_BACKUP,%a2
        lea     0x002e4c80,%a3
        bsr.w   restore_one_font_palette_v7
        clr.b   FONT_GREEN_ACTIVE
.retire_green_done_v7:
        rts

        .equ FAST_HUD_LABEL_COUNT_V7,6   /*V47: uma volta por STRING*/
/* Same native glyphs, positions and underlay as v6/v7. All writes remain
 * confined to overlay621..701 in both banks. Static labels use a ROM object
 * template rather than repeating ASCII parsing and BSR/RTS for every glyph.
 * A2 remains the selected Boxer actor. A4 holds the borrowed font palette.
 */
draw_boxer_hud_fast_v7:
        .if GH_V90_CHAR
        cmpi.b  #16,0x00ff87df  /* V90: Ryu (id 0) he lutador valido.    */
        bcs.s   .fast_hud_p1_v7  /* id 16..255 = slot vazio / atracao:   */
        cmpi.b  #16,0x00ff8bdf  /* nao desenha, exatamente como o controle */
        bcs.s   .fast_hud_p2_v7
        .else
        .if GH_V87_CHAR
        tst.b   0x00ff87df  /* V87: qualquer lutador; tst.b absoluto tem */
        bne.s   .fast_hud_p1_v7  /* os mesmos 6 bytes de cmpi.b #0x0a,e  */
        tst.b   0x00ff8bdf  /* nao toca registrador vivo do chamador.   */
        bne.s   .fast_hud_p2_v7
        nop
        nop
        .else
        cmpi.b  #0x0a,0x00ff87df
        beq.s   .fast_hud_p1_v7
        cmpi.b  #0x0a,0x00ff8bdf
        beq.s   .fast_hud_p2_v7
        .endif
        .endif
        jmp     gh_v20_banner_rts_v20:l
.fast_hud_p1_v7:
        movea.l #0x00ff8400,%a2
        bra.s   .fast_hud_draw_v7
.fast_hud_p2_v7:
        movea.l #0x00ff8800,%a2
.fast_hud_draw_v7:
        .if GH_V49_FONTC
        .else
        .if (GH_V87_ABL & 1)
        bra.w   .gh_v87_k1
        .endif
        bsr.w   training_prepare_font_v7
        .if (GH_V87_ABL & 1)
.gh_v87_k1:
        .endif
        .endif
        .if GH_V49_PG
        bra.w   .gh_v49_gate              /* V49: o guarda mora no sled */
        .endif
        .if GH_V85_IMG
        bra.w   .gh_v85_gate              /* V85: HUD por copia */
        .endif
        .if GH_V87_HUD
        bra.w   .gh_v87_gate              /* V87: painel por bloco */
        .endif
.v49_panel_ini:
        .if GH_V49_FONTC
        bsr.w   training_prepare_font_v7  /* V49c: so quando se desenha */
        .endif
        .if (GH_V87_ABL & 2)
        bra.w   .gh_v87_k2
        .endif
        bsr.w   gh_v28_painel
        .if (GH_V87_ABL & 2)
.gh_v87_k2:
        .endif
        lea     0x00709398,%a3
        lea     fast_hud_underlay_v7,%a0
        .if (GH_V87_ABL & 4)
        bra.w   .gh_v87_k4
        .endif
        .rept   10
        move.l  (%a0)+,%d0
        move.l  (%a0)+,%d1
        move.l  %d0,(%a1)+
        move.l  %d1,(%a1)+
        move.l  %d0,(%a3)+
        move.l  %d1,(%a3)+
        .endr
        .if (GH_V87_ABL & 4)
.gh_v87_k4:
        .endif
        move.l  %a4,%d3              /*V47: linha viva p/ registro de dados*/
        lea     fast_hud_labels_v7,%a0
        .if (GH_V87_ABL & 8)
        bra.w   .gh_v87_k8
        .endif
        .rept   FAST_HUD_LABEL_COUNT_V7
        move.l  (%a0)+,%d0
        move.l  (%a0)+,%d1
        or.w    %d3,%d1              /*V47: so a LINHA; o nx do bloco fica*/
        move.l  %d0,(%a1)+
        move.l  %d1,(%a1)+
        move.l  %d0,(%a3)+
        move.l  %d1,(%a3)+
        .endr
        .if (GH_V87_ABL & 8)
.gh_v87_k8:
        .endif
        bra.w   .gh_v18_skip_labels  /*V47: pula a folga devolvida*/
        .if GH_V49_PG
/* O painel so he desenhado quando alguma entrada muda.  Cursor do jogo
 * diferente (gh_v40_sig compara GH_V40_SIGB+20 com %a1) tambem desenha,
 * porque ai a faixa do painel pode ter sido reescrita por outro sistema.
 * No pula-pula as caixas, a cauda e o aviso seguem rodando: eles tem
 * conteudo proprio; o que fica quieto he o painel, cujos registros ja
 * estao na camada e ninguem mais escreve acima do cursor do jogo. */
.gh_v49_gate:
        jsr     gh_v40_sig:l
        beq.w   .gh_v49_skip
        move.l  %a1,GH_V49_SIGIN
        jmp     .v49_panel_ini:l
.gh_v49_skip:
        movea.l GH_V49_SIGOUT,%a1
        jsr     gh_v37_boxes_v37:l
        .if GH_V49_TAIL
        bsr.w   gh_v49_tail_v49
        .else
        bsr.w   clear_overlay_tail
        .endif
        jsr     gh_v18_banner_v18:l
        rts
        .endif
        .if GH_V85_IMG
/* V85: painel + etiquetas + bloco copiado para os dois bancos;
 * as caixas, a cauda e o aviso do ghost continuam os mesmos. */
.gh_v85_gate:
        jsr     gh_v85_hud85:l
        jsr     gh_v37_boxes_v37:l
        .if GH_V49_TAIL
        bsr.w   gh_v49_tail_v49
        .else
        bsr.w   clear_overlay_tail
        .endif
        move.b  0x00ff3002,%d0              /* GH_STATE (ghost)   */
        bne.s   .gh_v85_bn                  /* gravando/tocando   */
        tst.b   GH_V85_PGST                 /* quadro passado     */
        beq.s   .gh_v85_end                 /* ja limpo: nao varre*/
.gh_v85_bn:
        jsr     gh_v18_banner_v18:l
.gh_v85_end:
        move.b  %d0,GH_V85_PGST
        rts
        .endif
        .if GH_V87_HUD
/* V87: o painel he um bloco resolvido; as caixas e o aviso do ghost * continuam os mesmos.  GH_V87_TAIL=1 mantem a cauda andando (para * medir quanto ela custa); =0 dispensa a cauda porque o bloco tem * tamanho fixo e cai sempre no mesmo lugar da fila. */
.gh_v87_gate:
        jsr     gh_v87_hud:l
        jsr     gh_v37_boxes_v37:l
        .if GH_V87_TAIL
        bsr.w   gh_v49_tail_v49
        .endif
        move.b  0x00ff3002,%d0              /* GH_STATE (ghost)    */
        bne.s   .gh_v87_bn                  /* gravando/tocando    */
        tst.b   GH_V87_PGST                 /* estado do quadro atras */
        beq.s   .gh_v87_end                 /* ja limpo: nao varre */
.gh_v87_bn:
        jsr     gh_v18_banner_v18:l
.gh_v87_end:
        move.b  %d0,GH_V87_PGST
        rts
.gh_v87_gate_end:
        .rept   GH_V85_SLED - ((.gh_v87_gate_end - .gh_v87_gate) / 2) - 2 - 0 * 2
        nop
        .endr
        .else
        .rept   GH_V85_SLED
        nop
        .endr
        .endif
.gh_v18_skip_labels:
        .if (GH_V87_ABL & 16)
        bra.w   .gh_v87_k16
        .endif
        move.w  #0x00be,%d0
        move.w  #0x0040,%d1
        lea     0x00ce(%a2),%a0
        bsr.w   fast_decimal_state_v7
        move.w  #0x00be,%d0
        move.w  #0x004c,%d1
        lea     0x00d6(%a2),%a0
        bsr.w   fast_decimal_state_v7
        move.w  #0x00be,%d0
        move.w  #0x0058,%d1
        lea     0x010e(%a2),%a0
        bsr.w   fast_decimal_state_v7
        move.w  #0x0124,%d0
        move.w  #0x0040,%d1
        lea     0x012b(%a2),%a0
        bsr.w   fast_decimal_state_v7
        move.w  #0x0124,%d0
        move.w  #0x004c,%d1
        lea     0x0124(%a2),%a0
        bsr.w   fast_decimal_state_v7
        move.w  #0x0124,%d0
        move.w  #0x0058,%d1
        lea     0x0122(%a2),%a0
        bsr.w   fast_decimal_state_v7
        .if (GH_V87_ABL & 16)
.gh_v87_k16:
        .endif
        .if (GH_V87_ABL & 32)
        bra.w   .gh_v87_k32
        .endif
        jsr     gh_v21_bars_v21
        .if (GH_V87_ABL & 32)
.gh_v87_k32:
        .endif
        .if GH_V49_PG
        move.l  %a1,GH_V49_SIGOUT         /* saida do painel, antes das caixas */
        .endif
        .if (GH_V87_ABL & 64)
        bra.w   .gh_v87_k64
        .endif
        jsr     gh_v37_boxes_v37
        .if (GH_V87_ABL & 64)
.gh_v87_k64:
        .endif
        .if (GH_V87_ABL & 128)
        bra.w   .gh_v87_k128
        .endif
        .if GH_V49_TAIL
        bsr.w   gh_v49_tail_v49
        .else
        bsr.w   clear_overlay_tail
        .endif
        .if (GH_V87_ABL & 128)
.gh_v87_k128:
        .endif
        .if (GH_V87_ABL & 256)
        bra.w   .gh_v87_k256
        .endif
        jsr     gh_v18_banner_v18:l
        .if (GH_V87_ABL & 256)
.gh_v87_k256:
        .endif
        rts

/* Shortcut only the mathematically identical single-digit case. The complete
 * original v5 decimal formatter handles10..99 and invalid100..255 unchanged.
 */
fast_decimal_state_v7:
        moveq   #0,%d4
        move.b  (%a0),%d4
        cmpi.w  #10,%d4
        bcc.w   draw_decimal_state_v5
        move.w  %d4,%d2
        bra.w   emit_char

        .align 2
fast_hud_underlay_v7:
        .word 0xe058,0x38,0xf270,0x1109
        .word 0xe078,0x38,0xf270,0x1109
        .word 0xe098,0x38,0xf270,0x1109
        .word 0xe0b8,0x38,0xf270,0x1109
        .word 0xe0d8,0x38,0xf270,0x1109
        .word 0xe0f8,0x38,0xf270,0x1109
        .word 0xe118,0x38,0xf270,0x1109
        .word 0xe138,0x38,0xf270,0x1109
        .word 0xe158,0x38,0xf270,0x1109
        .word 0xe178,0x38,0xf270,0x1109
fast_hud_labels_v7:
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x204c,0xdf08,0x0300
        .word 0xe066,0x2058,0xc131,0x0300
        .word 0xe0ce,0x2040,0xc171,0x0300
        .word 0xe0ce,0x204c,0xc161,0x0400
        .word 0xe0ce,0x2058,0xc141,0x0200
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400
        .word 0xe066,0x2040,0xc06b,0x0400

/* V8 input latch. Only the four directional bits in the high byte of IN0
 * are overridden. P1, P2 attacks, IN1 and coin/start stay native.
 * Never write actor X/Y/state/animation/hitfreeze from this feature.
 */
training_input_gate_v8:
        bsr.w   read_held_p2_input_v8
        jmp     0x00001c18
training_core_input_gate_v8:
        bsr.w   read_held_p2_input_v8
        jmp     0x000e9978
read_held_p2_input_v8:
        tst.b   EXIT_GUARD
        beq.s   .v8_read_physical_input
        move.w  #0xffff,%d0
        rts
.v8_read_physical_input:
        move.w  0x00804000,%d0
        jsr     rev_p2_input_v13:l
        jsr     gh_v18_gate_in0_v18:l
.v8_input_done:
        rts

cycle_selected_option_v8:
        cmpi.b  #1,MENU_TAB
        bne.w   cycle_selected_option_legacy_v8
        cmpi.b  #3,MENU_SEL
        beq.w   rev_cycle_option_v11
        cmpi.b  #4,MENU_SEL
        beq.w   rev_cycle_golpe_v11
        cmpi.b  #5,MENU_SEL
        beq.w   rev_cycle_forca_v11
        cmpi.b  #6,MENU_SEL
        beq.w   gh_v18_cycle_loop_v18:l
        cmpi.b  #7,MENU_SEL
        beq.w   rev_cycle_fmode_v15:l
        cmpi.b  #2,MENU_SEL
        bne.w   cycle_selected_option_legacy_v8
        btst    #4,%d0
        beq.s   .v8_cycle_direction
        move.b  #1,DIR_CAPTURE_V8
        rts
.v8_cycle_direction:
        btst    #1,%d0
        beq.s   .v8_direction_next
        subq.b  #1,DIR_MODE_V8
        cmpi.b  #0xff,DIR_MODE_V8
        bne.s   cache_direction_word_v8
        move.b  #8,DIR_MODE_V8
        bra.s   cache_direction_word_v8
.v8_direction_next:
        addq.b  #1,DIR_MODE_V8
        cmpi.b  #9,DIR_MODE_V8
        bcs.s   cache_direction_word_v8
        clr.b   DIR_MODE_V8
cache_direction_word_v8:
        moveq   #0,%d0
        move.b  DIR_MODE_V8,%d0
        add.w   %d0,%d0
        lea     direction_words_v8(%pc),%a0
        move.w  0(%a0,%d0.w),DIR_WORD_V8
        rts
read_capture_direction_v8:
        move.w  0x00804000,%d0
        not.w   %d0
        andi.w  #0x000f,%d0
        lea     physical_to_mode_v8(%pc),%a0
        move.b  0(%a0,%d0.w),%d0
        andi.w  #0x00ff,%d0
        rts

build_option_label_v8:
        cmpi.b  #7,%d7
        bne.w   build_option_label_legacy_v8
        lea     direction_label_v8(%pc),%a0
        tst.b   DIR_CAPTURE_V8
        beq.s   copy_menu_string_v8
        lea     capture_label_v8(%pc),%a0
copy_menu_string_v8:
        lea     MENU_BUF,%a3
.v8_copy_string:
        move.b  (%a0)+,(%a3)+
        bne.s   .v8_copy_string
        rts
build_option_value_v8:
        cmpi.b  #7,%d7
        bne.w   build_option_value_legacy_v8
        moveq   #0,%d0
        move.b  DIR_MODE_V8,%d0
        tst.b   DIR_CAPTURE_V8
        beq.s   .v8_selected_direction_value
        bsr.w   read_capture_direction_v8
.v8_selected_direction_value:
        cmpi.w  #8,%d0
        bls.s   .v8_direction_name_valid
        moveq   #0,%d0
.v8_direction_name_valid:
        lsl.w   #4,%d0
        lea     direction_names_v8(%pc),%a0
        adda.w  %d0,%a0
        bra.s   copy_menu_string_v8
        .align 2
poll_training_menu_v8:
        /* The CPS-2 P1 Start input is active-low bit 0x0100 of IN2 (0x804020). */
        move.w  0x00804020,%d0
        andi.w  #0x0100,%d0
        beq.s   .coin_down
        tst.b   COIN_HELD
        beq.s   .coin_done
        tst.b   MENU_OPEN
        beq.s   .coin_open_test
        /* Current Lua closes the GUI after coinleniency (default 10f) when already open. */
        cmpi.b  #10,COIN_TICKS
        bcs.s   .coin_reset
        clr.b   MENU_OPEN
        bra.s   .coin_reset
.coin_open_test:
        /* Default coinleniency=10; long-hold path is strictly greater than 3x that value. */
        cmpi.b  #31,COIN_TICKS
        bcs.s   .coin_reset
        move.b  #1,MENU_OPEN
.coin_reset:
        clr.b   COIN_HELD
        clr.b   COIN_TICKS
        bra.s   .coin_done
.coin_down:
        tst.b   COIN_HELD
        bne.s   .coin_increment
        move.b  #1,COIN_HELD
        clr.b   COIN_TICKS
.coin_increment:
        cmpi.b  #0xff,COIN_TICKS
        beq.s   .coin_done
        addq.b  #1,COIN_TICKS
.coin_done:
        tst.b   MENU_OPEN
        bne.s   .v8_menu_still_open
        clr.b   DIR_CAPTURE_V8
        bra.s   .exit_guard_check
.v8_menu_still_open:
        move.b  #1,EXIT_GUARD
        bra.s   .exit_guard_ready
.exit_guard_check:
        tst.b   EXIT_GUARD
        beq.s   .exit_guard_ready
        move.w  0x00804000,%d0
        not.w   %d0
        andi.w  #0x007f,%d0
        bne.s   .exit_guard_ready
        move.w  0x00804010,%d0
        not.w   %d0
        andi.w  #7,%d0
        bne.s   .exit_guard_ready
        clr.b   EXIT_GUARD
.exit_guard_ready:
        /* IN0 is active-low: Right=1, Left=2, Down=4, Up=8, B1=0x10, B2=0x20. */
        move.w  0x00804000,%d0
        not.w   %d0
        andi.w  #0x007f,%d0
        move.w  %d0,%d2
        moveq   #0,%d1
        move.b  INPUT_PREV,%d1
        not.w   %d1
        and.w   %d1,%d2             /* only newly pressed controls */
        move.b  %d0,INPUT_PREV
        move.w  %d2,%d0
        tst.b   MENU_OPEN
        beq.w   .menu_input_done
        tst.b   DIR_CAPTURE_V8
        beq.w   .v8_normal_menu_inputs
        btst    #5,%d0
        beq.s   .v8_capture_confirm_check
        clr.b   DIR_CAPTURE_V8
        bra.w   .menu_input_done
.v8_capture_confirm_check:
        btst    #4,%d0
        beq.w   .menu_input_done
        bsr.w   read_capture_direction_v8
        move.b  %d0,DIR_MODE_V8
        bsr.w   cache_direction_word_v8
        clr.b   DIR_CAPTURE_V8
        bra.w   .menu_input_done
.v8_normal_menu_inputs:
        btst    #5,%d0              /* B2 exits. */
        beq.s   .tabs_b3
        clr.b   MENU_OPEN
        bra.w   .menu_input_done
.tabs_b3:
        btst    #6,%d0              /* B3 is a next-tab shortcut. */
        beq.s   .tabs_focus
        bsr.w   next_menu_tab
        clr.b   MENU_FOCUS
        bra.w   .menu_input_done
.tabs_focus:
        tst.b   MENU_FOCUS
        beq.w   .row_navigation
        btst    #2,%d0              /* Down enters options. */
        bne.s   .enter_menu_rows
        btst    #4,%d0              /* B1 also enters options. */
        bne.s   .enter_menu_rows
        btst    #0,%d0
        beq.s   .tab_check_left
        bsr.w   next_menu_tab
        bra.w   .menu_input_done
.tab_check_left:
        btst    #1,%d0
        beq.w   .menu_input_done
        subq.b  #1,MENU_TAB
        cmpi.b  #0xff,MENU_TAB
        bne.s   .tab_left_done
        move.b  #2,MENU_TAB
.tab_left_done:
        clr.b   MENU_SEL
        bra.w   .menu_input_done
.enter_menu_rows:
        clr.b   MENU_FOCUS
        clr.b   MENU_SEL
        bra.w   .menu_input_done
.row_navigation:
        btst    #3,%d0
        beq.s   .row_check_down
        tst.b   MENU_SEL
        beq.s   .enter_tab_bar
        subq.b  #1,MENU_SEL
        bra.w   .menu_input_done
.enter_tab_bar:
        move.b  #1,MENU_FOCUS
        bra.w   .menu_input_done
.row_check_down:
        btst    #2,%d0
        beq.s   .row_change_value
        moveq   #3,%d1
        tst.b   MENU_TAB
        beq.s   .row_limit_ready
        moveq   #7,%d1        /*V18: aba DUMMY ganhou a linha LOOP*/
        cmpi.b  #1,MENU_TAB
        beq.s   .row_limit_ready
        moveq   #1,%d1      /*V37: aba MISC tem duas linhas*/
.row_limit_ready:
        addq.b  #1,MENU_SEL
        cmp.b   MENU_SEL,%d1
        bcc.s   .menu_input_done
        subq.b  #1,MENU_SEL    /*V17: trava na ULTIMA linha (desfaz o passo) em vez de voltar ao inicio*/
        bra.s   .menu_input_done
.row_change_value:
        andi.w  #0x0013,%d0
        beq.w   .menu_input_done
        bsr.w   cycle_selected_option
.menu_input_done:
        rts

cycle_selected_option_legacy_v8:
        move.w  %d0,%d4             /* remember Left/Right edge for 3-value options */
        moveq   #0,%d0
        move.b  MENU_SEL,%d0
        tst.b   MENU_TAB
        beq.s   .global_option_ready
        cmpi.b  #1,MENU_TAB
        bne.s   .boxer_global_option
        addq.b  #4,%d0
        bra.s   .global_option_ready
.boxer_global_option:
        moveq   #6,%d0
.global_option_ready:
        cmpi.b  #0,%d0
        beq.s   .toggle_p1_hp
        cmpi.b  #1,%d0
        beq.s   .toggle_p1_meter
        cmpi.b  #2,%d0
        beq.s   .toggle_p2_hp
        cmpi.b  #3,%d0
        beq.s   .toggle_p2_meter
        cmpi.b  #4,%d0
        beq.s   .cycle_dizzy
        cmpi.b  #5,%d0
        beq.s   .cycle_position
        eori.b  #1,HUD_ON
        rts
.toggle_p1_hp:
        eori.b  #1,P1_HP_ON
        rts
.toggle_p1_meter:
        eori.b  #1,P1_METER_ON
        rts
.toggle_p2_hp:
        eori.b  #1,P2_HP_ON
        rts
.toggle_p2_meter:
        eori.b  #1,P2_METER_ON
        rts
.cycle_dizzy:
        btst    #1,%d4
        beq.s   .dizzy_next
        subq.b  #1,DIZZY_MODE
        cmpi.b  #0xff,DIZZY_MODE
        bne.s   .cycle_done
        move.b  #2,DIZZY_MODE
        rts
.dizzy_next:
        addq.b  #1,DIZZY_MODE
        cmpi.b  #3,DIZZY_MODE
        bcs.s   .cycle_done
        clr.b   DIZZY_MODE
.cycle_done:
        rts
.cycle_position:
        btst    #1,%d4
        beq.s   .position_next
        subq.b  #1,DUMMY_POS
        cmpi.b  #0xff,DUMMY_POS
        bne.s   .position_pending
        move.b  #2,DUMMY_POS
        bra.s   .position_pending
.position_next:
        addq.b  #1,DUMMY_POS
        cmpi.b  #3,DUMMY_POS
        bcs.s   .position_pending
        clr.b   DUMMY_POS
.position_pending:
        move.b  #1,POS_PENDING
        rts


build_option_label_legacy_v8:
        cmpi.b  #0,%d7
        beq.w   .label_0
        cmpi.b  #1,%d7
        beq.w   .label_1
        cmpi.b  #2,%d7
        beq.w   .label_2
        cmpi.b  #3,%d7
        beq.w   .label_3
        cmpi.b  #4,%d7
        beq.w   .label_4
        cmpi.b  #5,%d7
        beq.w   .label_5
        bra.w   .label_6
.label_0:
        move.l  #0x56494441,MENU_BUF
        move.l  #0x20503100,MENU_BUF+4
        rts
.label_1:
        move.l  #0x53555045,MENU_BUF
        move.l  #0x52205031,MENU_BUF+4
        move.l  #0x00000000,MENU_BUF+8
        rts
.label_2:
        move.l  #0x56494441,MENU_BUF
        move.l  #0x20503200,MENU_BUF+4
        rts
.label_3:
        move.l  #0x53555045,MENU_BUF
        move.l  #0x52205032,MENU_BUF+4
        move.l  #0x00000000,MENU_BUF+8
        rts
.label_4:
        move.l  #0x5354554e,MENU_BUF
        move.l  #0x2044554d,MENU_BUF+4
        move.l  #0x4d590000,MENU_BUF+8
        rts
.label_5:
        move.l  #0x504f5349,MENU_BUF
        move.l  #0x43414f20,MENU_BUF+4
        move.l  #0x44554d4d,MENU_BUF+8
        move.l  #0x59000000,MENU_BUF+12
        rts
.label_6:
        move.l  #0x48554420,MENU_BUF
        move.l  #0x43415247,MENU_BUF+4
        move.l  #0x41530000,MENU_BUF+8
        rts


build_option_value_legacy_v8:
        cmpi.b  #0,%d7
        beq.w   .value_0
        cmpi.b  #1,%d7
        beq.w   .value_1
        cmpi.b  #2,%d7
        beq.w   .value_2
        cmpi.b  #3,%d7
        beq.w   .value_3
        cmpi.b  #4,%d7
        beq.w   .value_4
        cmpi.b  #5,%d7
        beq.w   .value_5
        bra.w   .value_6
.value_0:
        tst.b   P1_HP_ON
        beq.w   .value_normal
        move.l  #0x43484549,MENU_BUF
        move.l  #0x41000000,MENU_BUF+4
        rts
.value_1:
        tst.b   P1_METER_ON
        beq.w   .value_normal
        move.l  #0x43484549,MENU_BUF
        move.l  #0x4f000000,MENU_BUF+4
        rts
.value_2:
        tst.b   P2_HP_ON
        beq.w   .value_normal
        move.l  #0x43484549,MENU_BUF
        move.l  #0x41000000,MENU_BUF+4
        rts
.value_3:
        tst.b   P2_METER_ON
        beq.w   .value_normal
        move.l  #0x43484549,MENU_BUF
        move.l  #0x4f000000,MENU_BUF+4
        rts
.value_normal:
        move.l  #0x4e4f524d,MENU_BUF
        move.l  #0x414c0000,MENU_BUF+4
        rts
.value_4:
        tst.b   DIZZY_MODE
        beq.w   .value_normal
        cmpi.b  #1,DIZZY_MODE
        bne.s   .value_stun_always
        move.l  #0x4e554e43,MENU_BUF
        move.l  #0x41000000,MENU_BUF+4
        rts
.value_stun_always:
        move.l  #0x53454d50,MENU_BUF
        move.l  #0x52450000,MENU_BUF+4
        rts
.value_5:
        tst.b   DUMMY_POS
        beq.s   .value_position_mid
        cmpi.b  #1,DUMMY_POS
        bne.s   .value_position_right
        move.l  #0x45535155,MENU_BUF
        move.l  #0x45524441,MENU_BUF+4
        move.l  #0x00000000,MENU_BUF+8
        rts
.value_position_right:
        move.l  #0x44495245,MENU_BUF
        move.l  #0x49544100,MENU_BUF+4
        rts
.value_position_mid:
        move.l  #0x4d45494f,MENU_BUF
        move.l  #0x00000000,MENU_BUF+4
        rts
.value_6:
        tst.b   HUD_ON
        beq.s   .value_hud_off
        move.l  #0x4c494741,MENU_BUF
        move.l  #0x444f0000,MENU_BUF+4
        rts
.value_hud_off:
        move.l  #0x4445534c,MENU_BUF
        move.l  #0x49474144,MENU_BUF+4
        move.l  #0x4f000000,MENU_BUF+8
        rts


        .align 2
direction_words_v8:
        .word 0xffff,0xf9ff,0xfbff,0xfaff,0xfdff,0xfeff,0xf5ff,0xf7ff,0xf6ff
physical_to_mode_v8:
        .byte 0,5,4,0,2,3,1,0,7,8,6,0,0,0,0,0
        .align 2
direction_names_v8:
        .byte 76,73,86,82,69,0,0,0,0,0,0,0,0,0,0,0
        .byte 66,65,73,88,79,32,69,83,81,0,0,0,0,0,0,0
        .byte 66,65,73,88,79,0,0,0,0,0,0,0,0,0,0,0
        .byte 66,65,73,88,79,32,68,73,82,0,0,0,0,0,0,0
        .byte 69,83,81,85,69,82,68,65,0,0,0,0,0,0,0,0
        .byte 68,73,82,69,73,84,65,0,0,0,0,0,0,0,0,0
        .byte 67,73,77,65,32,69,83,81,0,0,0,0,0,0,0,0
        .byte 67,73,77,65,0,0,0,0,0,0,0,0,0,0,0,0
        .byte 67,73,77,65,32,68,73,82,0,0,0,0,0,0,0,0
direction_label_v8:
        .asciz "DIRECAO"
capture_label_v8:
        .asciz "SEGURE MANCHE"
capture_footer_v8:
        .asciz "B1 OK B2 VOLTA"
        .align 2
        .asciz "SSF2X_AVALAUNCH_V8_P2_JOYSTICK_HOLD_ONLY"
        .align 2

/* V9S presentation only. Preserve all registers except the advanced OBJ pointer.
 * Small32x32 blocks are byte-for-byte the HUD's tile/palette/geometry format.
 */
draw_menu_shadow_v9s:
        movem.l %d0-%d7/%a0/%a2-%a4,-(%sp)
        move.w  #0x0040,%d1
        moveq   #2,%d6
.shadow_row_v9s:
        move.w  #0x0070,%d0
        moveq   #8,%d5
.shadow_column_v9s:
        cmpa.l  #OBJ_END,%a1
        bcc.s   .shadow_done_v9s
        move.w  %d0,%d3
        ori.w   #0xe000,%d3
        move.w  %d3,(%a1)
        move.w  %d1,2(%a1)
        move.w  #0xf270,4(%a1)
        move.w  #0x1109,6(%a1)
        movea.l %a1,%a3
        adda.l  #0x8000,%a3
        move.w  %d3,(%a3)
        move.w  %d1,2(%a3)
        move.w  #0xf270,4(%a3)
        move.w  #0x1109,6(%a3)
        adda.l  #8,%a1
        addi.w  #32,%d0
        dbra    %d5,.shadow_column_v9s
        addi.w  #32,%d1
        dbra    %d6,.shadow_row_v9s
.shadow_done_v9s:
        movem.l (%sp)+,%d0-%d7/%a0/%a2-%a4
        rts

/* Shorter display names leave room for the checker. Options/inputs unchanged. */
menu_shadow_label_v9s:
        cmpi.b  #7,%d7
        bne.s   .short_label_v9s
        tst.b   DIR_CAPTURE_V8
        bne.w   build_option_label
.short_label_v9s:
        move.w  %d7,%d0
        lsl.w   #3,%d0
        lea     menu_shadow_names_v9s(%pc),%a0
        adda.w  %d0,%a0
        bra.w   copy_menu_string_v8
menu_shadow_value_v9s:
        cmpi.b  #4,%d7
        bcc.w   build_option_value
        lea     P1_HP_ON,%a0
        adda.w  %d7,%a0
        tst.b   (%a0)
        beq.s   .value_no_v9s
        lea     menu_shadow_yes_v9s(%pc),%a0
        bra.w   copy_menu_string_v8
.value_no_v9s:
        lea     menu_shadow_no_v9s(%pc),%a0
        bra.w   copy_menu_string_v8
        .align 2
menu_shadow_yes_v9s:
        .asciz "SIM"
menu_shadow_no_v9s:
        .asciz "NAO"
        .align 2
menu_shadow_names_v9s:
        .byte 86,73,68,65,49,0,0,0
        .byte 83,85,80,49,0,0,0,0
        .byte 86,73,68,65,50,0,0,0
        .byte 83,85,80,50,0,0,0,0
        .byte 83,84,85,78,0,0,0,0
        .byte 80,79,83,0,0,0,0,0
        .byte 72,85,68,0,0,0,0,0
        .byte 68,73,82,0,0,0,0,0
        .align 2
        .asciz "SSF2X_V9S_MENU_HUD_CHECKER_UNTESTED"
        .align 2

/* ============================================================================
 * V11 - executor de reversal com catalogo por personagem (apêndice sobre a base V9S intocada).
 *
 * Adiciona:
 *   1) rev_object_hook_v11 - trampoline chamado pelo nativo em CPU 0x782A0
 *      (ROM3), o único ponto por frame em que o jogo limpa +0x169;
 *   2) rev_engine_v11 - episódio, gatilho, janela, consumo e diagnósticos,
 *      chamado uma vez por VBlank pelo wrapper já existente;
 *   3) suporte de menu - aba DUMMY passa a ter 4 linhas com janela visível de
 *      3 (scroll) e a linha REV controla REV_MODE.
 *
 * Regras de segurança: nunca escreve no P1, nunca mexe em contadores de carga,
 * nunca derruba pedido nativo (a limpeza é replicada para todos os objetos) e
 * so pede especial no personagem que tiver catalogo (REV2_NCAND > 0).
 * ==========================================================================*/

        .equ OBJ_REV_P2,       0xffff884e   /* o jogo forma o ponteiro com a palavra alta FFFF */
        .equ REV_F_STATE,      0x03
        .equ REV_F_X,          0x06         /* word: coordenada X do objeto */
        .equ REV_F_SUB,        0x04
        .equ REV_F_HITFRZ,     0x47         /* contador de hit-freeze (Sako: 0xFF8895
                                               = 0xFF884E+0x47).  Diferencia o contato
                                               de verdade do "08" que a guarda baixa
                                               segura sozinha. */
        .equ REV_F_SPID,       0x86         /* id do especial realmente iniciado (canal A) */
        .equ REV_F_SPID2,      0x88         /* id do especial realmente iniciado (canal B, usado pelo Ken) */
        .equ REV_F_CHAR,       0x391
        .equ REV_F_FLAG,       0x169        /* limpa em 0x782A0, lida em 170 sítios */
        .equ REV_F_ID,         0x16a
        .equ REV_F_STR,        0x16b
        .equ REV_F_PREVIN,       0x394   /* input anterior do objeto (borda de pressao) */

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
        .equ REV2_ARMST,       0x00ff7963   /* V16: byte - ultimo +03 que ARMOU o pedido
                                               (so o objeto alvo escreve aqui; REV_D_STATE
                                               e poluido pelos outros objetos, pois o sitio
                                               roda ~2,5 vezes por frame) */
        .equ REV_MAGIC,        0x00ff795e   /* word 0x5256 */
        .equ OBJ_REV_P1,       0xffff844e   /* alvo alternativo (QA) */
        .equ REV2_BLOCK,       0x00ff7ac0   /* 32 bytes: 0xFF7AC0..0xFF7ADF (validado na sonda zero) */
        .equ REV2_TARGET,      0x00ff7ac0   /* 0 = dummy e o P2 (padrao), 1 = P1 (banco de QA) */
/* V17: REV2_FZLIVE mora no byte ALTO da palavra REV2_TARGET.  O alvo e lido
   sempre como byte (move.b REV2_TARGET) e a inicializacao zera os 32 bytes,
   entao este buraco nunca foi escrito por ninguem.  Contador de "congelamento
   de hit visto ha pouco": prova de contato real para o estado 08. */
        .equ REV2_FZLIVE,      0x00ff7ac1
        .equ REV2_OBJPTR,      0x00ff7ac2   /* long: objeto que o hook/motor observam */
        .equ REV2_GOLPE,       0x00ff7ac6   /* indice da candidata (linha GOLPE) */
        .equ REV2_FORCA,       0x00ff7ac7   /* codigo de forca 0/2/4 (linha FORCA) */
        .equ REV2_NCAND,       0x00ff7ac8   /* candidatas do personagem atual */
        .equ REV2_DEFPICK,     0x00ff7ac9   /* candidata padrao do FIXO */
        .equ REV2_IDNOW,       0x00ff7aca   /* id efetivamente pedido */
        .equ REV2_STRNOW,      0x00ff7acb   /* forca efetivamente pedida */
        .equ REV2_CHAR,        0x00ff7acc   /* personagem da lista em uso */
        .equ REV2_LASTCHAR,    0x00ff7acd   /* personagem que originou GOLPE/FORCA */
        .equ REV2_POOL,        0x00ff7ace   /* byte: bit i = candidata i na lista do ALEAT */
        .equ REV2_FMODE,       0x00ff7acf   /* byte (meta alta da palavra do pool, que
                                               nunca e escrita por word): forca
                                               permitida no ALEAT: 0 = sorteia,
                                               1 = so FRACO, 2 = so MEDIO, 3 = so FORTE */
        .equ REV2_TBLBASE,     0x00ff7ad0   /* long: base da lista do personagem */
        .equ REV2_NAMEBUF,     0x00ff7ad4   /* 12 bytes: nome de 8 + NUL */
        .equ REV_CAT_STEP,     12           /* tamanho de uma candidata */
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
        /* Canal B (injecao de input do P2). 0xFF7AFA..0xFF7AFF e fila livre:
           so REV_D_SKIP ocupa 7AF8/7AF9. */
        .equ REV2_INJW,        0x00ff7afa   /* word: bits de P2 forcados na leitura do IN0 */
        .equ REV2_INJCNT,      0x00ff7afc   /* byte: leituras do gate que aceitam o pedido */
        .equ REV2_KIND,        0x00ff7afd   /* byte: 0 = especial (canal nativo), 1 = agarrao */
        .equ REV2_FZ_LIVE,     5             /* V17: visitas do hook com +0x47 != 0 que
           valem como "acabou de ter contato".  O sitio roda ~2,5 vezes por frame,
           entao 5 visitas ~= 2 frames. */
        .equ REV_WIN_HOLD,     6             /* V15: visitas do hook em estado livre ate
           expirar (~2,5 frames).  Antes 16 (~6 frames):
           sobrava tempo para o adversario entrar na
           caixa e sair agarrão sem hit nenhum. */
        .equ REV2_THR_RANGE, 88            /* unidades de X: caixa LARGA.  Continua no
                                               canal do especial e na checagem de contato
                                               da borda do 08, que e onde 88 foi validado
                                               na bateria (kd fired=9, thr, leve, combo). */
        .equ REV2_THR_TIGHT, 78            /* V17d: alcance REAL do agarrão.  Medido em
                                               mame_v17_blk2.lua: armada com dx=62 a
                                               reversao AGARRA (P1 cai em 14 e os lados se
                                               trocam no trace); armada com dx=86/88 o jogo
                                               le frente+botao como SOCOC normal do dummy
                                               (P1 em 0E, nenhum 14).  A referencia (Sako)
                                               poe a caixa em 78..84, entao 78 e o teto em
                                               que ainda agarra: dentro agarrao, fora nada
                                               e pressionado (nada de soco no vazio e nada
                                               de "anda e agarra").  Vale para os caminhos
                                               que armam o agarrao e para a mascara. */
        .equ REV_WIN_GRAB,   250          /* pedido vivo durante queda/agarrao (~100 frames) */
        .equ INJ_FRAMES,       24           /* leituras com o pedido "pressionado" */
        .equ INJ_FRAMES_V15,   8            /* V15: teto real do pedido de agarrão */
        .equ P2_DIR_RIGHT,     0x0100
        .equ P2_DIR_LEFT,      0x0200
        .equ P2_BTN_LP,        0x1000
        .equ P2_BTN_MP,        0x2000
        .equ P2_BTN_HP,        0x4000

        .equ REV_KEN,          0x04
        .equ REV_WIN_DEFAULT,  50
        .equ REV_WIN_WAKE,     40           /* escritas depois de sair da queda (subida) */
        .equ REV_WIN_THR,      40           /* V17d: frames LIVRES depois de um toque em
                                               que o pedido de agarrão ainda pode nascer.
                                               Medido: o bloqueio empurra os dois, e sem
                                               limite o motor recarregava REV_WINDOW todo
                                               VBlank para sempre -- o boneco guardava
                                               rancor do hit e agarrava quem chegasse
                                               40..60 frames depois (lag[63,65] no trace
                                               da sonda).  20 frames e generoso o basta
                                               para o P1 colado voltar ao alcance. */

/* ---------------------------------------------------------------------------
 * 1) Trampoline. ROM3 0x782A0 tinha 6 bytes: 7000 1D40 0169
 *    (moveq #0,%d0 / moveb %d0,+0x169(%a6)); o builder troca por
 *    jmp rev_object_hook_v11. %a6 é o ponteiro do objeto em processamento.
 *    No fim reproduzimos %d0=0 e as flags que o sítio deixava (Z=1,C=0,V=0,N=0).
 * --------------------------------------------------------------------------*/
rev_object_hook_v11:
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
        move.l  %a6,%d2
        cmp.l   REV2_OBJPTR,%d2             /* alvo efetivo: P2 por padrao */
        bne.w   .rev_hook_out
        addq.w  #1,REV_D_P2OK               /* chamadas que casaram com o alvo */
        movea.l %a6,%a0
        move.b  REV_F_STATE(%a6),%d1
        move.b  %d1,REV_D_STATE             /* estado visto no sítio */
        tst.b   REV_MODE
        beq.w   .rev_hook_out
        tst.b   REV_ARM
        beq.w   .rev_hook_out
        tst.b   REV2_INJCNT                 /* pressao viva: borda em TODO frame
                                               (nao so no contato), senao o jogo
                                               refaz a copia +0x392->+0x394 no frame
                                               livre e o agarrao nao sai na subida.
                                               Amarrado ao contador: nao deixa o
                                               manche do P2 em autofire depois. */
        beq.w   .rev_hook_state
        move.w  #0,REV_F_PREVIN(%a0)
        bsr.w   rev_inject_mask_v13           /* reavalia ALCANCE e a mascara a cada
                                                 frame: a versa anterior congela-
                                                 va a mascara do ultimo frame de
                                                 contato e reproduzia frente+botao
                                                 as cegas por 24 frames - longe
                                                 demais isso e soco, nao agarrao */
.rev_hook_state:
        move.b  REV_F_STATE(%a0),%d1
/* V17 - amostra do congelamento de hit (+0x47): a prova de que houve toque.
   Medido na sonda mame_v17_blk.lua (motor parado, quatro fases de 300 frames):
   guarda baixa segurada sem ninguem batendo = estado 02 e zero de hit-freeze;
   guarda baixa + P1 colado batendo medio = estado 08 com 72 frames de
   hit-freeze nos dois objetos; guarda em pe batida = 36; dummy passivo
   apanhando = 37.  O 08 ate e o stun do bloqueio, mas quem da a certeza do
   toque e o congelamento, entao ele vira condicao.  Reabastece enquanto
   +0x47 != 0 e decai uma visita por visita em zero. */
        move.b  REV_F_HITFRZ(%a0),%d2
        beq.w   .rev_hook_fz_decay
        move.b  #REV2_FZ_LIVE,REV2_FZLIVE
        bra.w   .rev_hook_state_go
.rev_hook_fz_decay:
        tst.b   REV2_FZLIVE
        beq.w   .rev_hook_state_go
        subq.b  #1,REV2_FZLIVE
.rev_hook_state_go:
        cmpi.b  #0x0e,%d1                   /* dano de verdade: basta a borda */
        beq.w   .rev_hs_hurt
        cmpi.b  #0x08,%d1                   /* bloqueio: borda + congelamento + caixa */
        beq.w   .rev_hs_block
        cmpi.b  #0x14,%d1                   /* queda: arma na borda e so segura a janela */
        beq.w   .rev_hs_knock
        cmpi.b  #0x06,%d1                   /* pouso/levantada: so conta como */
        bne.w   .rev_hook_free              /* contato SE VEIO DE 14, porque 06 */
        cmpi.b  #0x14,REV_PREV_STATE        /* tambem e o boneco AGACHADO */
        bne.w   .rev_hook_free              /* DEFENDENDO, que nao e hit nenhum */
        bra.w   .rev_hook_write
.rev_hs_hurt:
        cmp.b   REV2_ARMST,%d1              /* borda do mesmo dano? arma. repeticao? */
        beq.w   .rev_hs_repeat
        bra.w   .rev_hook_write
.rev_hs_block:
/* V17: o pedido nascido de BLOQUEIO exige tres provas juntas: borda (o mesmo 08
   nao reabre o pedido), congelamento de hit vivo e adversario dentro da caixa
   de agarrar. */
        tst.b   REV2_FZLIVE
        beq.w   .rev_hs_block_guard
        cmp.b   REV2_ARMST,%d1              /* mesmo contacto do frame anterior? */
        beq.w   .rev_hs_repeat              /* repeticao do MESMO contacto: nao reabre */
        bsr.w   rev_in_thr_box_v16f
        bgt.w   .rev_hook_free
        bra.w   .rev_hook_write
.rev_hs_block_guard:
/* V17d - o bug do "levou hit NA DEFESA e depois nao saiu o agarrao".  Trace de
   mame_v17_blk2.lua com o menu travando a DIRECAO do dummy em BAIXO DIREITA e
   P1 colado batendo medio:
     t=277  congelamento 14 dentro do 08 -> bloqueio de verdade, armst=08, apply=32
     t=278  stun em 0E                    -> armst=0E; as 8 leituras de pressao
                                             gastam-se DURANTE o stun, quando o
                                             jogo ainda nao aceita o agarrão
     t=306  volta para 08 = POSTURA de guarda.  Com a direcao travada pelo menu o
            boneco NUNCA aparece em 02, entao a subida que a V17c esperava em
            .rev_hook_free nunca existe: esse frame caia em .rev_hook_free_cold e
            APAGAVA a memoria do contato (armst 0E -> 00, apply congelado em 33,
            fired=0, zero agarrao) -- exatamente o relato do usuario.
   Regra nova: sem congelamento o 08 e guarda segurada.  Se existe memoria de
   contato viva (08/0E/14), este e o primeiro frame controlavel depois do
   bloqueio, entao arma o agarrao aqui.  .rev_hook_write consome a memoria
   (REV2_ARMST vira 01), entao continua sendo UM agarrao por contato e nao
   autofire.  Sem memoria e so defesa sem hit: segue o caminho antigo de estado
   livre.  P1 fora da caixa nesse frame = a chance passou (na subida longe a
   V17c tambem descartava), entao descarta a memoria em vez de pendura-la. */
        move.b  REV2_ARMST,%d2
        cmpi.b  #0x08,%d2
        beq.w   .rev_hs_block_tail
        cmpi.b  #0x0e,%d2
        beq.w   .rev_hs_block_tail
        cmpi.b  #0x14,%d2
        beq.w   .rev_hs_block_tail
        bra.w   .rev_hook_free
.rev_hs_block_tail:
        tst.b   REV2_KIND
        beq.w   .rev_hook_free              /* especial: nao ha o que pressionar aqui */
        bsr.w   rev_in_thr_tight_v17d
        bgt.w   .rev_hook_pending
        bra.w   .rev_hook_write
.rev_hook_pending:
/* V17d: o bloqueio empurra os dois para tras.  Medido: toque em dx=53, stun de
   24 frames, e na subida dx=107 -- fora de qualquer alcance.  Apagar a memoria
   nesse frame (era o que a V17c fazia em .rev_hook_free_cold) matava o agarrão
   antes do P1 voltar.  Aqui a memoria de contato continua viva e so a janela
   anda: o agarrão arma no primeiro frame em que P1 reentrar na caixa, e a
   propria expiracao da janela apaga REV2_ARMST (logo nao fica nada pendurado
   para sempre). */
        bra.w   .rev_hook_win_dec
.rev_hs_knock:
/* V17b: a queda mantem o pedido VIVO, mas a maneira de escreve-lo muda de acordo
   com o canal, porque as duas mediacoes da V17 mostraram os dois extremos:
   reescrever tudo (V16f) dava agarrão de graca para quem so atravessava a tela,
   e escrever so na borda (V17) matava o pedido antes do consumidor ver.
     ESPECIAL (REV2_KIND=0): reescreve a cada visita.  O sítio roda ~2,5 vezes
       por frame e a limpeza nativa apaga +0x169 antes do consumidor do proprio
       objeto, entao uma escrita unica na borda nunca virava golpe.
     AGARRAO (REV2_KIND=1): so arma na CAUDA da queda (+04 = 06), o trecho em que
       o adversario solta / o boneco esta levantando.  Armar no comeco da queda
       era justamente o que deixava o agarrão disparar antes do soco encostar.
   Fora da caixa nenhum dos dois pressiona nada: rev_inject_mask_v13 devolve
   0xffff e o manche do P2 fica limpo. */
        tst.b   REV2_KIND
        beq.w   .rev_hook_write
        cmpi.b  #0x06,REV_F_SUB(%a0)
        bne.w   .rev_hs_knock_hold
        bra.w   .rev_hook_write
.rev_hs_knock_hold:
        move.b  #REV_WIN_HOLD,REV_WINDOW
        bra.w   .rev_hook_out
.rev_hs_repeat:
        tst.b   REV2_KIND                 /* V17c: especial reescreve a cada visita; */
        beq.w   .rev_hook_write           /* o agarrao espera a subida em .rev_hook_free.
                                             Pressionar frente+botao DURANTE o stun e
                                             desperdicio: o jogo so aceita o agarrão no
                                             primeiro frame controlavel, que e exatamente
                                             a visita seguinte em estado livre. */
        bra.w   .rev_hook_out
.rev_hook_free:
/* V17c - o agarrão de reversão NASCE aqui.  Estado livre (00/02/06) logo depois
   de um estado de contato (08 bloqueio, 0E dano, 14 queda/agarrao) e o primeiro
   frame em que o boneco pode agir -- enta e ai que a pressao frente+botao tem de
   estar na leitura do manche, e nao durante o stun.  Quem chega aqui sem contato
   por baixo (REV2_ARMST = 00/01/02/06) nao arma nada: e o caso do boneco
   abaixado segurando guarda, que nao e hit nenhum.  A arma fica marcada como
   consumida (REV2_ARMST vira 01 em .rev_hook_write), entao uma queda de 109
   frames nao gera dezenas de agarrões como gerava na V16f. */
        cmpi.b  #0x08,%d1                   /* 08/0A/0C/0E/14 nao sao "acabou de poder agir" */
        bcc.w   .rev_hook_free_cold
        move.b  REV2_ARMST,%d2
        cmpi.b  #0x08,%d2                   /* 08/0E/14 = contato recente */
        beq.w   .rev_hook_free_try
        cmpi.b  #0x0e,%d2
        beq.w   .rev_hook_free_try
        cmpi.b  #0x14,%d2
        bne.w   .rev_hook_free_cold
.rev_hook_free_try:
        tst.b   REV2_KIND
        beq.w   .rev_hook_write             /* especial: aproveita a subida tambem */
        bsr.w   rev_in_thr_tight_v17d       /* agarrao: so se o P1 esta na caixa */
        bgt.w   .rev_hook_pending
        bra.w   .rev_hook_write
.rev_hook_free_cold:
        clr.b   REV2_ARMST                  /* sem contacto -> o proximo hit e borda nova */
        tst.b   REV2_KIND
        beq.w   .rev_hook_out               /* especial: janela so conta no contato */
        subq.b  #1,REV_WINDOW               /* agarrao: alguns frames livre e fecha */
        bne.w   .rev_hook_out
        clr.b   REV_ARM
        clr.b   REV_EPISODE
        clr.b   REV2_INJCNT                 /* pressao morre junto */
        addq.w  #1,REV_D_EXPIRE
        bra.w   .rev_hook_out
.rev_hook_write:
/* V17c: REV2_ARMST so memoriza estado de CONTATO de verdade (08 bloqueio, 0E dano,
   14 queda).  Escrever durante 00/02/06 (a subida) ou durante 0A/0C (o proprio
   osso atacando) marca 01 = "ja consumido", senao a linha livre de cada frame
   viraria gatilho novo e o agarrão voltaria a sair sem contato. */
        move.b  #0x01,REV2_ARMST
        cmpi.b  #0x08,%d1
        beq.w   .rev_hook_write_mem
        cmpi.b  #0x0e,%d1
        beq.w   .rev_hook_write_mem
        cmpi.b  #0x14,%d1
        bne.w   .rev_hook_write_go
.rev_hook_write_mem:
        move.b  %d1,REV2_ARMST
.rev_hook_write_go:
        addq.w  #1,REV_D_APPLY
        tst.b   REV2_KIND
        beq.w   .rev_hook_channel
        move.w  #0,REV_F_PREVIN(%a0)         /* truque da referencia: toda leitura vira borda */
        bsr.w   rev_inject_req_v13           /* agarrao: mantem frente+botao no mesmo frame */
        bra.w   .rev_hook_window
.rev_hook_channel:
        move.b  #1,REV_F_FLAG(%a0)
        move.b  REV_ID,%d2
        move.b  %d2,REV_F_ID(%a0)
        move.b  REV_STR,%d2
        move.b  %d2,REV_F_STR(%a0)
.rev_hook_window:
        tst.b   REV2_KIND
        beq.w   .rev_hook_win_dec           /* especial: como antes */
        cmpi.b  #0x14,%d1
        beq.w   .rev_hook_win_grab
        cmpi.b  #0x06,%d1
        bne.w   .rev_hook_win_dec
.rev_hook_win_grab:
        move.b  #REV_WIN_HOLD,REV_WINDOW     /* contato longo (queda/agarrao): pedido
                                               continua vivo sem expirar */
        bra.w   .rev_hook_out
.rev_hook_win_dec:
        subq.b  #1,REV_WINDOW
        bne.w   .rev_hook_out
        clr.b   REV_ARM                     /* janela vencida sem executar */
        clr.b   REV2_ARMST                  /* V17d: sem limpar aqui, uma memoria de
                                               contato velha faria o PROXIMO bloqueio
                                               real parecer "repeticao" e nao armar */
        addq.w  #1,REV_D_EXPIRE
.rev_hook_out:
        movem.l (%sp)+,%a0-%a2/%d1-%d2
        moveq   #0,%d0
        jmp     0x000782a6:l

/* ---------------------------------------------------------------------------
 * 2) Motor de episódio. Uma passada por VBlank.
 * --------------------------------------------------------------------------*/
rev_engine_v11:
        movem.l %d0-%d2/%a0-%a1,-(%sp)
        jsr     gh_v18_tick_v18             /* V18: ghost do dummy */
        cmpi.w  #0x5256,REV_MAGIC
        beq.w   .rev_engine_scope
        bsr.w   rev_init_v11
.rev_engine_scope:
        move.b  REV2_TARGET,%d0
        beq.w   .rev_engine_target_p2
        move.l  #OBJ_REV_P1,REV2_OBJPTR
        bra.w   .rev_engine_target_ready
.rev_engine_target_p2:
        move.l  #OBJ_REV_P2,REV2_OBJPTR
.rev_engine_target_ready:
        movea.l REV2_OBJPTR,%a0
        move.b  REV_F_CHAR(%a0),%d0
        move.b  %d0,REV_CHAR
        move.b  %d0,REV2_CHAR
        bsr.w   rev_cat_pick_v11            /* tabela de especiais do personagem */
        tst.b   REV2_NCAND
        beq.w   .rev_engine_reset           /* sem catalogo: nao arma nada */
        move.b  REV2_CHAR,%d0
        cmp.b   REV2_LASTCHAR,%d0
        beq.w   .rev_engine_same_char
        move.b  %d0,REV2_LASTCHAR            /* adversario mudou: volta ao padrao */
        move.b  REV2_DEFPICK,REV2_GOLPE
        move.b  #2,REV2_FORCA
        moveq   #1,%d0                       /* pool volta a TER tudo habilitado: */
        moveq   #0,%d1                       /* (1<<NCAND)-1, porque a lista muda */
        move.b  REV2_NCAND,%d1               /* de personagem */
        lsl.w   %d1,%d0
        subq.w  #1,%d0
        move.b  %d0,REV2_POOL
        bsr.w   rev_pick_v11
.rev_engine_same_char:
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
        move.b  %d0,%d2
        bsr.w   rev_hurt3_v12               /* dano, bloqueio, queda ou pouso */
        beq.w   .rev_engine_start
        bra.w   .rev_engine_done
.rev_engine_start:
        move.b  %d1,%d2
        bsr.w   rev_hurt3_v12
        beq.w   .rev_engine_done            /* ja estava em contato: nao e novo golpe */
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
        bsr.w   rev_choose_v11
        move.b  #REV_WIN_DEFAULT,REV_WINDOW
        cmpi.b  #2,REV_TRIGGER              /* QUEDA espera a queda aparecer */
        beq.w   .rev_engine_done
        move.b  #1,REV_ARM
        bra.w   .rev_engine_done
.rev_engine_skipped:
        addq.w  #1,REV_D_SKIP
        bra.w   .rev_engine_done
.rev_engine_in_episode:
        tst.b   REV_ARM
        beq.w   .rev_engine_running         /* sem pedido vivo: nada a contar */
        cmpi.b  #0x0c,%d0                   /* especial */
        beq.w   .rev_engine_test_spid
        cmpi.b  #0x0a,%d0                   /* multipunch/multikick/electric/psycho */
        bne.w   .rev_engine_running
.rev_engine_test_spid:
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
        cmpi.b  #0x0c,%d0                   /* especial em andamento: so esperar */
        beq.w   .rev_engine_done
        move.b  %d0,%d2
        bsr.w   rev_hurt3_v12
        beq.w   .rev_engine_hurt
        /* Estado livre: o objeto acabou de sair do contato (levantada da queda,
           recuperacao do hitstun).  Mantem o pedido vivo por mais alguns frames
           para o golpe sair no primeiro frame controlavel. */
        tst.b   REV_ARM
        beq.w   .rev_engine_close
        tst.b   REV2_KIND
        beq.w   .rev_engine_wake_full        /* especial: recarrega como sempre (kd fired=9) */
        move.b  %d1,%d2                      /* %d1 = estado do VBlank ANTERIOR */
        bsr.w   rev_hurt3_v12
        beq.w   .rev_engine_wake_first       /* acabou de sair do contato agora */
        subq.b  #1,REV_WINDOW                /* V17d: livre sem toque novo, o pedido do
                                                agarrao encurta a cada frame.  Antes esta
                                                linha era uma recarga incondicional para
                                                REV_WIN_WAKE, entao REV_WINDOW nunca
                                                morria, REV2_ARMST continuava apontando
                                                para o ultimo bloqueio e o boneco agarrava
                                                quem entrasse no alcance 40..60 frames
                                                depois do hit (lag[63,65] medido). */
        bcs.w   .rev_engine_thr_expire       /* borrow (0 -> FF) = expirou */
        beq.w   .rev_engine_thr_expire
        bra.w   .rev_engine_done
.rev_engine_wake_first:
        move.b  #REV_WIN_THR,REV_WINDOW      /* 20 frames para o P1 voltar ao alcance */
        bra.w   .rev_engine_done
.rev_engine_wake_full:
        move.b  #REV_WIN_WAKE,REV_WINDOW
        bra.w   .rev_engine_done
.rev_engine_thr_expire:
        clr.b   REV_ARM
        clr.b   REV_EPISODE
        clr.b   REV2_ARMST
        clr.b   REV2_INJCNT
        addq.w  #1,REV_D_EXPIRE
        bra.w   .rev_engine_done
.rev_engine_hurt:
        tst.b   REV_ARM
        bne.w   .rev_engine_renew
        cmpi.b  #1,REV_TRIGGER              /* UMA nao rearma depois de resolvida */
        bne.w   .rev_engine_hurt_arm
        tst.b   REV_ONCE
        bne.w   .rev_engine_done
.rev_engine_hurt_arm:
        bsr.w   rev_choose_v11
.rev_engine_renew:
        tst.b   REV2_KIND
        beq.w   .rev_engine_renew_full
        move.b  %d0,%d2                      /* V17d: 08 pode ser stun do bloqueio OU a
                                                postura de guarda segurada.  A postura nao
                                                e toque nenhum (e justamente o bug que o
                                                usuario caçou na V17), entao so reabastece
                                                com dano, queda ou congelamento vivo. */
        cmpi.b  #0x0e,%d2
        beq.w   .rev_engine_renew_full
        cmpi.b  #0x14,%d2
        beq.w   .rev_engine_renew_full
        tst.b   REV2_FZLIVE
        beq.w   .rev_engine_renew_cold
.rev_engine_renew_full:
        move.b  #REV_WIN_DEFAULT,REV_WINDOW
        move.b  #1,REV_ARM
        bra.w   .rev_engine_done
.rev_engine_renew_cold:
        tst.b   REV_ARM
        bne.w   .rev_engine_renew_cold_dec
        bra.w   .rev_engine_done             /* nunca armado: nada a fechar aqui */
.rev_engine_renew_cold_dec:
        cmpi.b  #REV_WIN_THR,REV_WINDOW      /* V17d: com a DIRECAO travada o osso fica
                                               em 08 de postura para sempre e o 08 conta
                                               como contato: sem este teto a janela
                                               comecava em 50 e o agarrão saia com lag
                                               medido de 57 frames */
        bls.w   .rev_engine_renew_cold_step
        move.b  #REV_WIN_THR,REV_WINDOW
.rev_engine_renew_cold_step:
        subq.b  #1,REV_WINDOW
        bcs.w   .rev_engine_thr_expire
        beq.w   .rev_engine_thr_expire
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

rev_hurt3_v12:
        /* %d2 = estado do objeto.  Devolve Z=1 para estado de contato: 0E dano,
           08 bloqueio, 14 queda/being thrown, 06 pouso/levantada.  Clobbers %d2.
           Medido no MAME: 14/02 -> 14/04 -> 14/06 -> 06/00 -> 00 (queda), e o
           mesmo 14 quando o P1 agarra o dummy. */
        cmpi.b  #0x0e,%d2
        beq.w   .rev_h3_yes
        cmpi.b  #0x08,%d2
        beq.w   .rev_h3_yes
        cmpi.b  #0x14,%d2
        beq.w   .rev_h3_yes
        cmpi.b  #0x06,%d2
        bne.w   .rev_h3_no
        cmpi.b  #0x14,REV_PREV_STATE        /* idem: 06 vindo de 14 e levan- */
        bne.w   .rev_h3_no                  /* tada; 06 sozinho e guarda */
        bra.w   .rev_h3_yes
.rev_h3_no:
        moveq   #1,%d2
        bra.w   .rev_h3_out
.rev_h3_yes:
        moveq   #0,%d2
.rev_h3_out:
        tst.b   %d2
        rts

rev_init_v11:
        lea     REV_BLOCK,%a0
        moveq   #0,%d0
        moveq   #32-1,%d1                   /* contador SEMPRE moveq (ver FALHA_BOOT_V10.md) */
.rev_init_loop:
        move.b  %d0,(%a0)+
        dbra    %d1,.rev_init_loop
        lea     REV2_BLOCK,%a0
        moveq   #32-1,%d1
.rev_init2_loop:
        move.b  %d0,(%a0)+
        dbra    %d1,.rev_init2_loop
        move.w  #0x5256,REV_MAGIC
        move.w  #0x9e37,REV_SEED
        move.l  #OBJ_REV_P2,REV2_OBJPTR     /* alvo padrao: dummy e o P2 */
        move.b  #4,REV_ID                   /* ate o catalogo valer: Ken Shoryuken */
        move.b  #2,REV_STR
        move.b  #2,REV2_FORCA
        rts

rev_choose_v11:
        /* FIXO: usa GOLPE/FORCA do menu. ALEAT: sorteia candidata e forca. */
        cmpi.b  #2,REV_MODE
        beq.w   .rev_choose_rand
        bra.w   rev_pick_v11
.rev_choose_rand:
        /* ALEAT (V14): sorteia UNIFORME entre as candidatas marcadas no menu
           (REV2_POOL) e, dentro da candidata escolhida, sorteia uniforme entre as
           forcas que ela aceita.  A versao anterior guardava NCAND em %d1 e
           chamava rev_rng_v11, que usa %d1 para girar o LFSR: o modulo recebia o
           seed no lugar da contagem, o resto saia >= NCAND e o catalogo caia no
           padrao.  Por isso o sorteio so mudava a FORCA, nunca o golpe. */
        movem.l %d1-%d5/%a0-%a1,-(%sp)
        moveq   #0,%d5
        move.b  REV2_NCAND,%d5
        beq.w   .rev_choose_rand_done
        moveq   #1,%d4
        lsl.w   %d5,%d4
        subq.w  #1,%d4                      /* ma = (1<<n)-1 */
        moveq   #0,%d3
        move.b  REV2_POOL,%d3
        and.w   %d4,%d3
        bne.w   .rev_choose_rand_pop
        move.w  %d4,%d3                     /* pool zerado: usa todas (defensivo) */
.rev_choose_rand_pop:
        moveq   #0,%d4                      /* d4 = quantas habilitadas */
        moveq   #0,%d1
.rev_choose_rand_cnt:
        btst    %d1,%d3
        beq.w   .rev_choose_rand_cnt_next
        addq.w  #1,%d4
.rev_choose_rand_cnt_next:
        addq.w  #1,%d1
        cmpi.w  #8,%d1
        bcs.w   .rev_choose_rand_cnt
        move.w  %d4,%d5
        bsr.w   rev_rng_mod_v14             /* %d4 = k em [0,habilitadas); %d3
                                               e a mascara e PRECISA sobreviver:
                                               a versao anterior carregava o
                                               resto da divisao em %d3 e a
                                               caminhada lia o resto como se
                                               fosse a lista */
        move.w  %d4,%d0
        moveq   #0,%d1                      /* indice da candidata */
.rev_choose_rand_walk:
        btst    %d1,%d3
        beq.w   .rev_choose_rand_walk_next
        subq.w  #1,%d0
        bcc.w   .rev_choose_rand_walk_next
        bra.w   .rev_choose_rand_walk_found
.rev_choose_rand_walk_next:
        addq.w  #1,%d1
        cmpi.w  #8,%d1
        bcs.w   .rev_choose_rand_walk
        moveq   #0,%d1
.rev_choose_rand_walk_found:
        move.b  %d1,REV2_GOLPE
        /* forca: uniforme entre as posicoes 0/2/4 que a mascara aceitar */
        bsr.w   rev_entry_v11               /* %a1 = entrada; nao mexe em %d3..%d5 */
        beq.w   .rev_choose_rand_str_def
        moveq   #0,%d3
        move.b  2(%a1),%d3                  /* mascara de forcas validas */
        andi.w  #0x0015,%d3
        beq.w   .rev_choose_rand_str_def
        moveq   #0,%d4
        move.b  REV2_FMODE,%d4              /* V15: a linha FORCA do ALEAT limita a */
        beq.w   .rev_choose_str_rand        /* forca sorteada: 0 = sorteia entre as */
        lsl.w   #1,%d4                      /* que o golpe aceita; 1/2/3 = so */
        subq.w  #2,%d4                      /* FRACO / MEDIO / FORTE (bit 0/2/4) */
        moveq   #1,%d5
        lsl.w   %d4,%d5
        move.w  %d3,%d2                     /* V17F: o `and` anterior destruia %d3 e o
                                               caminho de "golpe nao aceita esta forca"
                                               ia contar os bits de %d3 = 0, ou seja
                                               modulo 0 -> laco sem fim em
                                               rev_rng_mod_v14 (O TRAVAMENTO do
                                               ALEAT com FORCA fixa e candidata que
                                               nao aceita a forca, como o AGARRAO com
                                               FRACO).  %d2 e scratch aqui. */
        and.w   %d5,%d2
        beq.w   .rev_choose_str_rand        /* o golpe nao aceita: sorteia normal */
        move.b  %d4,REV2_FORCA
        bra.w   .rev_choose_rand_done
.rev_choose_str_rand:
        moveq   #0,%d4
        moveq   #0,%d1
.rev_choose_str_cnt:
        btst    %d1,%d3
        beq.w   .rev_choose_str_cnt_next
        addq.w  #1,%d4
.rev_choose_str_cnt_next:
        addq.w  #1,%d1
        cmpi.w  #5,%d1
        bcs.w   .rev_choose_str_cnt
        move.w  %d4,%d5
        bsr.w   rev_rng_mod_v14
        move.w  %d4,%d0
        moveq   #0,%d1
.rev_choose_str_walk:
        btst    %d1,%d3
        beq.w   .rev_choose_str_walk_next
        subq.w  #1,%d0
        bcc.w   .rev_choose_str_walk_next
        move.b  %d1,REV2_FORCA
        bra.w   .rev_choose_rand_done
.rev_choose_str_walk_next:
        addq.w  #1,%d1
        cmpi.w  #5,%d1
        bcs.w   .rev_choose_str_walk
.rev_choose_rand_str_def:
        move.b  #2,REV2_FORCA               /* sem mascara: MEDIO */
.rev_choose_rand_done:
        movem.l (%sp)+,%d1-%d5/%a0-%a1
        bra.w   rev_pick_v11

rev_rng_mod_v14:
        /* Sorteio uniforme.  %d5 = modulo (1..8).  Devolve %d4 em [0,%d5).
           Rejeita a cauda que causaria vies (65536 % modulo, lido da tabela em
           %a0).  So usa %a0/%d0/%d1/%d2/%d4: %d3 e %a1 sobrevivem, porque os
           chamadores guardam ali a mascara da lista e a entrada do catalogo. */
        lea     rev_rnd_rem_v14(%pc),%a0
        moveq   #8,%d2
.rev_rng_mod_draw:
        bsr.w   rev_rng_v11
        move.w  %d0,%d4
        moveq   #0,%d1
        move.b  0(%a0,%d5.w),%d1            /* resto de 65536 / modulo */
        add.w   %d1,%d4                     /* estouro = cauda proibida */
        bcc.w   .rev_rng_mod_ok
        subq.w  #1,%d2
        bne.w   .rev_rng_mod_draw
        bsr.w   rev_rng_v11
        move.w  %d0,%d4
        bra.w   .rev_rng_mod_reduce
.rev_rng_mod_ok:
        sub.w   %d1,%d4
.rev_rng_mod_reduce:
        tst.w   %d5                          /* V17F: modulo 0 era laco sem fim. */
        beq.w   .rev_rng_mod_zero
        clr.l   %d0                          /* %d0 e scratch aqui (rev_rng_v11 devolve */
        move.w  %d4,%d0                      /*   o sorteio em %d0, ninguem usa depois) */
        divu.w  %d5,%d0                      /* quociente embaixo, RESTO em cima */
        swap.w  %d0
        andi.l  #0x0000ffff,%d0
        move.l  %d0,%d4                      /* %d4 = resto, 32 bits limpos */
        rts
.rev_rng_mod_zero:
        moveq   #0,%d4
        rts

rev_pick_v11:
        /* Resolve REV2_GOLPE/REV2_FORCA contra a mascara da candidata e escreve
           REV_ID/REV_STR (o que vai para +0x16A/+0x16B). */
        movem.l %d0-%d5/%a0-%a1,-(%sp)
        bsr.w   rev_entry_v11
        beq.w   .rev_pick_none
        move.b  0(%a1),%d0
        move.b  %d0,REV_ID
        move.b  %d0,REV2_IDNOW
        move.b  11(%a1),%d1                   /* tipo: 0 especial pelo canal, 1 agarrao */
        move.b  %d1,REV2_KIND
        clr.b   REV2_INJCNT
        move.b  2(%a1),%d1                   /* mascara de forcas validas */
        moveq   #0,%d0
        move.b  REV2_FORCA,%d0               /* forca PEDIDA no menu (0/2/4) */
        moveq   #1,%d2
        lsl.w   %d0,%d2
        and.w   %d2,%d1
        bne.w   .rev_pick_forca_ok
/* V17: a forca pedida nao existe nessa candidata.  A V16 reescrevia
   REV2_FORCA com o padrao do golpe, e era isso que fazia a linha FORCA do
   modo FIXO "pular" o FORTE sem nunca parar nele.  Agora o menu guarda a
   escolha do usuario e apenas REV_STR recebe a forca valida mais proxima:
   um degrau para baixo, um para cima, dois para baixo, dois para cima; se
   nao houver nada ao redor, o padrao da candidata. */
        lea     rev_pick_fb_ord_v17(%pc),%a0
        moveq   #0,%d2
.rev_pick_fb_loop:
        move.w  %d0,%d3
        add.b   0(%a0,%d2.w),%d3              /* pedida + offset */
        bmi.w   .rev_pick_fb_step             /* V17E: ficou negativa. Antes era bcs,
                                                 que o add.b nunca setava: com FORCA =
                                                 FRACO e a mascara sem o bit 0 (unica-
                                                 mente o AGARRAO, 0x14) o passo -2 caia
                                                 no lsl.w com contagem 0xFFFE, que e
                                                 INDEFINIDO no 68000 e entregava byte de
                                                 botao lixo na injecao: o travamento do
                                                 agarrao com forca fraca. */
        cmpi.w  #6,%d3
        bge.w   .rev_pick_fb_step             /* passou do FORTE (comparado com sinal) */
        moveq   #1,%d4
        lsl.w   %d3,%d4
        and.b   2(%a1),%d4
        bne.w   .rev_pick_fb_ok
.rev_pick_fb_step:
        addq.w  #1,%d2
        cmpi.w  #4,%d2
        bcs.w   .rev_pick_fb_loop
        move.b  1(%a1),%d3                    /* nenhuma ao redor: padrao */
.rev_pick_fb_ok:
        move.w  %d3,%d0
.rev_pick_forca_ok:
        move.b  %d0,REV_STR
        move.b  %d0,REV2_STRNOW
/* V17E: no AGARRAO a injecao so sabe pressionar MP ou HP. */
        tst.b   REV2_KIND
        beq.w   .rev_pick_none
        cmpi.b  #2,REV_STR
        bcs.w   .rev_pick_thr_str
        bra.w   .rev_pick_none
.rev_pick_thr_str:
        move.b  #2,REV_STR
        move.b  #2,REV2_STRNOW
        bra.w   .rev_pick_none
.rev_pick_none:
        movem.l (%sp)+,%d0-%d5/%a0-%a1
        rts

        .align 2
rev_pick_fb_ord_v17:
        .byte -2, 2, -4, 4

rev_entry_v11:
        /* %d0 = indice da candidata? NAO: le REV2_GOLPE. Devolve %a1 = entrada e
           Z=1 quando nao ha catalogo. Cuida de %d1/%a1 apenas. */
        moveq   #0,%d1
        move.b  REV2_GOLPE,%d1
        cmp.b   REV2_NCAND,%d1
        bcs.w   .rev_entry_ok
        moveq   #0,%d1
        move.b  REV2_DEFPICK,%d1
        cmp.b   REV2_NCAND,%d1
        bcs.w   .rev_entry_ok
        clr.b   REV2_GOLPE
        tst.b   REV2_NCAND
        rts
.rev_entry_ok:
        move.b  %d1,REV2_GOLPE
        move.l  REV2_TBLBASE,%a1
        mulu.w  #REV_CAT_STEP,%d1
        adda.w  %d1,%a1
        tst.b   REV2_NCAND
        rts

rev_cat_pick_v11:
        /* %d0 = id do personagem (0..15) -> REV2_NCAND/DEFPICK/TBLBASE. */
        movem.l %d0-%d2/%a0-%a1,-(%sp)
        move.b  %d0,REV2_CHAR
        moveq   #0,%d1
        move.b  %d0,%d1
        cmpi.w  #16,%d1
        bcc.w   .rev_cat_none
        lea     rev_cat_count_v11(%pc),%a0
        moveq   #0,%d2
        move.b  0(%a0,%d1.w),%d2
        beq.w   .rev_cat_none
        move.b  %d2,REV2_NCAND
        lea     rev_cat_defer_v11(%pc),%a0
        move.b  0(%a0,%d1.w),%d0
        move.b  %d0,REV2_DEFPICK
        lsl.w   #1,%d1                      /* tabela de palavras: desloc = 2*personagem */
        lea     rev_cat_index_v11(%pc),%a0
        move.w  0(%a0,%d1.w),%d1
        lea     rev_cat_entries_v11(%pc),%a1
        adda.w  %d1,%a1
        move.l  %a1,REV2_TBLBASE
        movem.l (%sp)+,%d0-%d2/%a0-%a1
        rts
.rev_cat_none:
        clr.b   REV2_NCAND
        movem.l (%sp)+,%d0-%d2/%a0-%a1
        rts

rev_rearm_v11:
        /* Personagem/golpe/forca mudaram: refaz o pedido e rearma. */
        bsr.w   rev_pick_v11
        clr.b   REV_ARM
        clr.b   REV_ONCE
        clr.b   REV_EPISODE
        clr.b   REV_KNOCK
        rts

/* ---------------------------------------------------------------------------
 * Menu da aba DUMMY (V11): STUN, POS, DIR, REV, GOLPE, FORCA com janela de
 * 3 linhas. %d5 do loop nativo e o indice RELATIVO (comeca em REV_SCROLL);
 * %d6 e o NUMERO de linhas; %d7 recebe o indice GLOBAL da opcao.
 * --------------------------------------------------------------------------*/
rev_menu_rows_v11:
        movem.l %d0-%d2/%a0-%a1,-(%sp)
        moveq   #0,%d7
        moveq   #4,%d6
        clr.b   REV_SCROLL
        move.b  MENU_TAB,%d0
        beq.w   .rev_rows_done
        cmpi.b  #1,%d0
        beq.w   .rev_rows_dummy
        moveq   #6,%d7                      /* V37 aba MISC: HUD + HITBOX      */
        moveq   #2,%d6
        bra.w   .rev_rows_done
.rev_rows_dummy:
        moveq   #3,%d6                      /* sempre 3 linhas visiveis */
        /* V18c: antes o texto do V18 abriu um bloqueio de comentario nesta linha e
           so fechava na de baixo.  O GAS nao aninha esses blocos, entao o
           cmpi.b 2,REV_MODE ficou LITERALMENTE DENTRO DO COMENTARIO e nao montou:
           sem o cmpi, o beq seguinte passou a ler o Z do moveq (sempre diferente de
           zero), o ramo de FIXO rodava ate no ALEAT e puxava MENU_SEL de 7 para 6 -
           a linha FORCA do sorteio ficou inalcanavel no menu.  Agora cada bloco abre
           e fecha na propria linha. */
        moveq   #5,%d2                      /* ALEAT: 8 linhas, teto de scroll 8-3=5 */
        cmpi.b  #2,REV_MODE
        beq.w   .rev_rows_win_calc
        moveq   #4,%d2                      /* FIXO/DESLIGA: 7 linhas, teto de scroll 4 */
        cmpi.b  #7,MENU_SEL                 /* e o cursor nao pode ficar na 8a */
        bne.w   .rev_rows_win_calc
        move.b  #6,MENU_SEL
.rev_rows_win_calc:
        moveq   #0,%d0
        move.b  MENU_SEL,%d0
        subq.w  #2,%d0                      /* cursor encostado na ultima linha */
        bcs.w   .rev_rows_win0
        cmp.w   %d2,%d0
        bcs.w   .rev_rows_win_ok
        move.w  %d2,%d0
        bra.w   .rev_rows_win_ok
.rev_rows_win0:
        moveq   #0,%d0
.rev_rows_win_ok:
        move.b  %d0,REV_SCROLL
        move.b  %d0,%d7
.rev_rows_done:
        movem.l (%sp)+,%d0-%d2/%a0-%a1
        rts

rev_map_row_v11:
        movem.l %d0-%d2/%a0-%a1,-(%sp)
        tst.b   DIR_CAPTURE_V8
        bne.w   .rev_map_done
        cmpi.b  #1,MENU_TAB
        bne.w   .rev_map_done
        move.b  %d5,%d0                     /* RELATIVO: o loop incrementa %d5 */
        andi.w  #0x00ff,%d0
        cmpi.w  #7,%d0                      /* V18: oitava linha */
        bls.w   .rev_map_ok
        moveq   #0,%d0
.rev_map_ok:
        lea     rev_dummy_row_ids_v11(%pc),%a0
        move.b  0(%a0,%d0.w),%d7
.rev_map_done:
        movem.l (%sp)+,%d0-%d2/%a0-%a1
        rts

/* ---------------------------------------------------------------------------
 * Ciclos da aba DUMMY com passo direcional (V17).  O despacho nativo chama
 * cycle_selected_option com %d0 = mascara de teclas do frame (bit0 = frente/
 * direita, bit1 = costas/esquerda, bit4 = B1).  As linhas antigas do menu ja
 * andam para tras com ESQUERDA; as linhas do reversal andavam sempre para
 * frente, e por isso o usuario nunca voltava no mesmo valor.
 * --------------------------------------------------------------------------*/
rev_step_v17:
        /* Devolve em %d1: +1 (proximo) ou -1 (anterior).  So altera %d1. */
        moveq   #1,%d1
        btst    #1,%d0                  /* costas/esquerda? */
        beq.w   .rev_step_v17_out
        btst    #0,%d0                  /* frente junto: avanca */
        bne.w   .rev_step_v17_out
        btst    #4,%d0                  /* B1 junto: avanca */
        bne.w   .rev_step_v17_out
        moveq   #-1,%d1
.rev_step_v17_out:
        rts

rev_index_step_v17:
        /* %d2 = indice atual, %d3 = quantidade, %d1 = passo.  Devolve %d2
           enrolando nas pontas.  So altera %d2. */
        add.w   %d1,%d2
        bpl.w   .rev_is_step_hi
        move.w  %d3,%d2                 /* negativo: ultimo da lista */
        subq.w  #1,%d2
        rts
.rev_is_step_hi:
        cmp.w   %d3,%d2
        bcs.w   .rev_is_step_out
        moveq   #0,%d2                  /* passou do ultimo: primeiro */
.rev_is_step_out:
        rts

rev_cycle_option_v11:
        /* Linha REV: DESLIGA -> FIXO -> ALEAT (tras volta um passo). */
        movem.l %d1-%d3,-(%sp)
        bsr.w   rev_step_v17
        moveq   #0,%d2
        move.b  REV_MODE,%d2
        moveq   #3,%d3
        bsr.w   rev_index_step_v17
        move.b  %d2,REV_MODE
        cmpi.b  #2,%d2                      /* entrou no ALEAT: comeco do zero, */
        bne.w   .rev_cycle_rev_keep         /* a FORCA do sorteio volta a ALEAT */
        clr.b   REV2_FMODE
.rev_cycle_rev_keep:
        movem.l (%sp)+,%d1-%d3
        bra.w   rev_rearm_v11

rev_cycle_golpe_v11:
        /* Linha GOLPE: anda na lista de candidatas do personagem do dummy.
           V17: frente/B1 avanca, tras volta - antes os dois avancavam, e por
           isso o nome nunca parava na candidata de antes. */
        movem.l %d1-%d3,-(%sp)
        bsr.w   rev_step_v17
        moveq   #0,%d2
        move.b  REV2_GOLPE,%d2
        moveq   #0,%d3
        move.b  REV2_NCAND,%d3
        beq.w   .rev_cycle_golpe_store      /* sem catalogo: nao anda */
        bsr.w   rev_index_step_v17
.rev_cycle_golpe_store:
        move.b  %d2,REV2_GOLPE
        movem.l (%sp)+,%d1-%d3
        movem.l %d1/%a0-%a1,-(%sp)            /* V17E: AGARRAO nao aceita FRACO */
        bsr.w   rev_entry_v11
        beq.w   .rev_cycle_golpe_go
        cmpi.b  #1,11(%a1)
        bne.w   .rev_cycle_golpe_go
        tst.b   REV2_FORCA
        bne.w   .rev_cycle_golpe_fm
        move.b  #2,REV2_FORCA
.rev_cycle_golpe_fm:                          /* V18f: idem para a linha do sorteio */
        cmpi.b  #1,REV2_FMODE
        bne.w   .rev_cycle_golpe_go
        move.b  #2,REV2_FMODE
.rev_cycle_golpe_go:
        movem.l (%sp)+,%d1/%a0-%a1
        bra.w   rev_rearm_v11

rev_cycle_fmode_v15:
        /* V15/V17: linha 7 do ALEAT (FORCA do sorteio), chamada com MENU_SEL=6.
           ALEAT -> FRACO -> MEDIO -> FORTE, e tras volta um passo.  So limita:
           se o golpe sorteado nao aceita a forca, o motor sorteia entre as dele. */
        movem.l %d1-%d3,-(%sp)
        bsr.w   rev_step_v17
        moveq   #0,%d2
        move.b  REV2_FMODE,%d2
        moveq   #4,%d3
        bsr.w   rev_index_step_v17
        move.b  %d2,REV2_FMODE
        /* V18f: o AGARRAO nao tem forca fraca (mascara 0x14), entao com o cursor
           em cima de um agarrao a linha FORCA do sorteio PULA o FRACO em vez de
           parar nele.  Pular (passo duplo) mantem a sequencia simetrica que o
           usuario cobra: frente ALEAT->MEDIO->FORTE->ALEAT e tras devolve exatamente
           os mesmos valores.  Clampar depois do passo quebrava isso (2,3,2,2). */
        cmpi.b  #1,%d2
        bne.w   .rev_cycle_fmode_done
        /* rev_entry_v11 mexe em %d1, e e %d1 que rev_index_step_v17 usa como
         * direcao do passo: sem preservar aqui o segundo passo ia para o lado
         * contrario e a linha FORCA nao andava para frente. */
        movem.l %d0-%d1/%a0-%a1,-(%sp)
        bsr.w   rev_entry_v11
        beq.w   .rev_cycle_fmode_rel
        cmpi.b  #1,11(%a1)
        bne.w   .rev_cycle_fmode_rel
        movem.l (%sp)+,%d0-%d1/%a0-%a1
        bsr.w   rev_index_step_v17             /* mais um passo na mesma direcao */
        move.b  %d2,REV2_FMODE
        bra.w   .rev_cycle_fmode_done
.rev_cycle_fmode_rel:
        movem.l (%sp)+,%d0-%d1/%a0-%a1
.rev_cycle_fmode_done:
        movem.l (%sp)+,%d1-%d3
        bra.w   rev_rearm_v11

rev_cycle_forca_v11:
        /* ALEAT: esta linha marca/desmarca a candidata no cursor da lista
           (SIM/NAO, direcao nao faz diferenca).  */
        cmpi.b  #2,REV_MODE
        bne.w   .rev_cycle_forca_old
        movem.l %d0-%d2/%a0-%a1,-(%sp)
        moveq   #0,%d0
        move.b  REV2_GOLPE,%d0              /* bit da candidata no cursor */
        moveq   #0,%d1
        move.b  REV2_POOL,%d1
        bchg    %d0,%d1
        move.b  %d1,REV2_POOL
        movem.l (%sp)+,%d0-%d2/%a0-%a1
        bra.w   rev_rearm_v11
.rev_cycle_forca_old:
        /* FIXO (V17): FRACO -> MEDIO -> FORTE sempre, as tres listadas para */
        /* qualquer golpe.  Antes a linha andava so pelas forcas que a */
        /* candidata aceitava, entao golpes sem FORTE nunca mostravam o FORTE */
        /* (pedido do usuario).  Se a forca pedida nao existir naquele golpe, */
        /* rev_pick_v11 usa a mais proxima sem mexer no que esta no menu. */
        /* V17E tentou pular o FRACO no AGARRAO aqui, mas o comentario abriu */
        /* `/*` em duas linhas seguidas e o GAS montou so `movem/cmpi`: as */
        /* duas instruces (bsr rev_entry_v11 e beq) viraram texto.  Por isso */
        /* o agarrão continuava listando FRACO no modo FIXO. */
        movem.l %d1-%d3/%a0-%a1,-(%sp)      /* V17E: no AGARRAO a linha FORCA */
        bsr.w   rev_entry_v11               /* so tem MEDIO e FORTE */
        beq.w   .rev_cycle_forca_3v         /* sem catalogo: deixa as tres */
        cmpi.b  #1,11(%a1)                  /* tipo 1 = agarrao */
        bne.w   .rev_cycle_forca_3v
        bsr.w   rev_step_v17                /* so mexe em %d1, preservado acima */
        moveq   #0,%d2
        move.b  REV2_FORCA,%d2
        cmpi.b  #2,%d2
        bne.w   .rev_cycle_forca_med
        move.b  #4,%d2
        bra.w   .rev_cycle_forca_store
.rev_cycle_forca_med:
        move.b  #2,%d2
.rev_cycle_forca_store:
        move.b  %d2,REV2_FORCA
        movem.l (%sp)+,%d1-%d3/%a0-%a1
        bra.w   rev_rearm_v11
.rev_cycle_forca_3v:
        movem.l (%sp)+,%d1-%d3/%a0-%a1
        movem.l %d1-%d3,-(%sp)
        bsr.w   rev_step_v17
        moveq   #0,%d2
        move.b  REV2_FORCA,%d2
        lsr.w   #1,%d2                      /* forca 0/2/4 -> indice 0/1/2 */
        moveq   #3,%d3
        bsr.w   rev_index_step_v17
        add.w   %d2,%d2                     /* indice -> forca */
        move.b  %d2,REV2_FORCA
        movem.l (%sp)+,%d1-%d3
        bra.w   rev_rearm_v11
rev_menu_label_v11:
        cmpi.b  #8,%d7
        beq.w   .rev_label_rev
        cmpi.b  #9,%d7
        beq.w   .rev_label_golpe
        cmpi.b  #10,%d7
        beq.w   .rev_label_forca
        cmpi.b  #11,%d7                     /* V15: 7a linha do ALEAT */
        beq.w   .rev_label_forca_normal
        cmpi.b  #12,%d7                     /* V18: linha LOOP */
        beq.w   .rev_label_loop_v18
        bra.w   menu_shadow_label_v9s
.rev_label_loop_v18:
        jsr     gh_v18_label_loop_v18
        bra.w   copy_menu_string_v8
.rev_label_rev:
        lea     rev_label_name_v11(%pc),%a0
        bra.w   copy_menu_string_v8
.rev_label_golpe:
        lea     rev_label_golpe_v11(%pc),%a0
        bra.w   copy_menu_string_v8
.rev_label_forca:
        cmpi.b  #2,REV_MODE                 /* ALEAT: a linha vira a LISTA */
        bne.w   .rev_label_forca_normal
        lea     rev_label_usar_v14(%pc),%a0
        bra.w   copy_menu_string_v8
.rev_label_forca_normal:
        lea     rev_label_forca_v11(%pc),%a0
        bra.w   copy_menu_string_v8

rev_menu_value_v11:
        cmpi.b  #8,%d7
        beq.w   .rev_value_mode
        cmpi.b  #9,%d7
        beq.w   .rev_value_golpe
        cmpi.b  #10,%d7
        beq.w   .rev_value_forca
        cmpi.b  #11,%d7
        beq.w   .rev_value_fmode
        cmpi.b  #12,%d7                     /* V18: SIM/NAO do LOOP */
        beq.w   .rev_value_loop_v18
        bra.w   menu_shadow_value_v9s
.rev_value_loop_v18:
        jsr     gh_v18_value_loop_v18
        bra.w   copy_menu_string_v8
.rev_value_mode:
        moveq   #0,%d0
        move.b  REV_MODE,%d0
        beq.w   .rev_value_off
        cmpi.b  #1,%d0
        beq.w   .rev_value_fixed
        lea     rev_value_rnd_v11(%pc),%a0
        bra.w   copy_menu_string_v8
.rev_value_fixed:
        lea     rev_value_fix_v11(%pc),%a0
        bra.w   copy_menu_string_v8
.rev_value_off:
        lea     rev_value_off_v11(%pc),%a0
        bra.w   copy_menu_string_v8
.rev_value_golpe:
        movem.l %d0-%d2/%a0-%a1,-(%sp)
        bsr.w   .rev_fill_name
        movem.l (%sp)+,%d0-%d2/%a0-%a1
        lea     REV2_NAMEBUF,%a0
        bra.w   copy_menu_string_v8
.rev_value_forca:
        cmpi.b  #2,REV_MODE
        bne.w   .rev_value_forca_normal
        /* V14b: %d1 e a coordenada Y da linha no laco de desenho do menu, e
           %d2/%a0/%a1 tambem sobrevivem ao bsr. Preservar tudo; movem nao
           altera flags, entao o Z do btst continua valido no beq de baixo. */
        movem.l %d0-%d2/%a0-%a1,-(%sp)
        moveq   #0,%d0                      /* SIM/NAO da candidata no cursor */
        move.b  REV2_GOLPE,%d0
        moveq   #0,%d1
        move.b  REV2_POOL,%d1
        btst    %d0,%d1
        movem.l (%sp)+,%d0-%d2/%a0-%a1
        lea     rev_value_sim_v14(%pc),%a0
        beq.w   .rev_value_forca_nao
        bra.w   copy_menu_string_v8
.rev_value_forca_nao:
        lea     rev_value_nao_v14(%pc),%a0
        bra.w   copy_menu_string_v8
.rev_value_forca_normal:
        moveq   #0,%d0
        move.b  REV2_FORCA,%d0
        lsr.w   #1,%d0
        mulu.w  #6,%d0
        lea     rev_value_forcas_v11(%pc),%a0
        adda.w  %d0,%a0
        bra.w   copy_menu_string_v8
.rev_value_fmode:
        /* V15: FORCA dentro do ALEAT.  ALEAT = sorteia entre as forcas que o golpe
           aceita; FRACO/MEDIO/FORTE = so essa forca. */
        movem.l %d1-%d2,-(%sp)              /* %d1 e o Y da linha no laco nativo */
        moveq   #0,%d0
        move.b  REV2_FMODE,%d0
        mulu.w  #6,%d0
        movem.l (%sp)+,%d1-%d2
        lea     rev_value_fmodes_v15(%pc),%a0
        adda.w  %d0,%a0
        bra.w   copy_menu_string_v8

.rev_fill_name:
        /* Preenche REV2_NAMEBUF com o nome da candidata atual (ou "--------"). */
        lea     REV2_NAMEBUF,%a0
        bsr.w   rev_entry_v11
        beq.w   .rev_fill_name_bad
        moveq   #7,%d0
.rev_fill_name_loop:
        move.b  3(%a1,%d0.w),(%a0,%d0.w)
        dbra    %d0,.rev_fill_name_loop
        clr.b   8(%a0)
        rts
.rev_fill_name_bad:
        moveq   #7,%d0
.rev_fill_name_dash:
        move.b  #0x2d,(%a0,%d0.w)
        dbra    %d0,.rev_fill_name_dash
        clr.b   8(%a0)
        rts

        .align 2
rev_dummy_row_ids_v11:
        .byte 4,5,7,8,9,10,12,11            /* STUN POS DIR REV GOLPE USAR LOOP FORCA-ALEAT
                                               V18: LOOP vem antes da FORCA do sorteio para
                                               ficar no mesmo indice relativo nos dois modos
                                               (id 11 so existe no modo ALEAT) */
rev_label_name_v11:
        .asciz "REV"
rev_label_golpe_v11:
        .asciz "GOLPE"
rev_label_forca_v11:
        .asciz "FORCA"
rev_value_off_v11:
        .asciz "DESLIGA"
rev_value_fix_v11:
        .asciz "FIXO"
rev_value_rnd_v11:
        .asciz "ALEAT"
rev_label_usar_v14:
        .asciz "USAR"
rev_value_sim_v14:
        .asciz "SIM"
rev_value_nao_v14:
        .asciz "NAO"
        .align 2
rev_value_fmodes_v15:                       /* linha FORCA do modo ALEAT */
        .asciz "ALEAT"
        .asciz "FRACO"
        .asciz "MEDIO"
        .asciz "FORTE"
        .align 2
rev_rnd_rem_v14:                            /* 65536 % n, para n = 0..8 */
        .byte 0,0,0,1,0,1,4,2,0
        .align 2
rev_value_forcas_v11:
        .asciz "FRACO"
        .asciz "MEDIO"
        .asciz "FORTE"


/* LFSR 16 bits proprio (0xb400); nao consome o gerador do jogo. */
rev_rng_v11:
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
 * 4) Canal B - injecao de input do P2 (V13).
 *    O arremesso normal nao tem id no canal de especial: a referencia o executa
 *    como borda de input (para perto + botao).  Aqui o engine marca o pedido e o
 *    gate de input do proprio hack (read_held_p2_input_v8) aplica na leitura do
 *    IN0, exatamente como se um humano estivesse no segundo manche.
 *    O mesmo caminho destrava depois o Boxer e especiais de carga.
 * --------------------------------------------------------------------------*/
rev_inject_req_v13:
        /* Pedido novo (frame de contato): reavalia mascara E renova a pressao. */
        bsr.w   rev_inject_mask_v13
        move.b  #INJ_FRAMES_V15,REV2_INJCNT
        rts

rev_inject_mask_v13:
        /* %a0 = objeto do dummy. Mantem DIRECAO PARA O OPONENTE + BOTAO da forca
           pedida pressionados ao mesmo tempo (nada de andar ate o alvo: com
           +0x394 zerado cada leitura e uma borda nova, entao o agarrao sai no
           primeiro frame controlavel).  Nao altera %d0; o hook ja salvou
           %a0-%a2/%d1-%d2. */
        movem.l %d1/%a1-%a2,-(%sp)
        movea.l #OBJ_REV_P1,%a1
        cmpa.l  REV2_OBJPTR,%a1
        bne.w   .rev_inj_other_ready
        movea.l #OBJ_REV_P2,%a1
.rev_inj_other_ready:
        move.w  REV_F_X(%a0),%d1
        sub.w   REV_F_X(%a1),%d1              /* dummy - oponente */
        move.w  #P2_DIR_LEFT,%d2
        bge.w   .rev_inj_dir_ready            /* dummy a direita: frente = esquerda */
        move.w  #P2_DIR_RIGHT,%d2
.rev_inj_dir_ready:
        bge.w   .rev_inj_dist                 /* CC ainda vale do sub.w acima */
        neg.w    %d1
.rev_inj_dist:
        cmpi.w  #REV2_THR_TIGHT,%d1
        ble.w   .rev_inj_aperta
        move.w  #0xffff,REV2_INJW             /* fora da caixa: nao pressiona nada.
                                                 Sem passo e sem soco no vazio - o
                                                 soco colocaria o adversario em
                                                 hitstun e o agarrao nao conectaria
                                                 (era isso que virava soco forte) */
        bra.w   .rev_inj_out
.rev_inj_aperta:
        moveq   #0,%d1
        move.b  REV_STR,%d1
        lsr.w   #1,%d1                        /* forca 0/2/4 -> indice 0/1/2 */
        cmpi.w  #2,%d1                        /* V17E: nunca indexar fora da tabela */
        bls.w   .rev_inj_idx_ok
        moveq   #1,%d1
.rev_inj_idx_ok:
        add.w   %d1,%d1
        lea     rev_inj_botoes_v13(%pc),%a2
        adda.w  %d1,%a2
        or.w    (%a2),%d2                     /* frente + botao juntos */
        not.w   %d2                           /* IN0 e ativo-baixo: apertar = nivel 0 */
        move.w  %d2,REV2_INJW
.rev_inj_out:
        movem.l (%sp)+,%d1/%a1-%a2
        rts

/* ---------------------------------------------------------------------------
 * 4b) Mede a distancia dummy <-> oponente SEM escrever nada.  Flags na saida:
 *     d1 - REV2_THR_RANGE, entao bgt = FORA da caixa de agarrar.  %a0 = dummy.
 *     Nao mexe em %d0 (o hook conta com ele) nem em %a0; salva %d1 e %a1.
 *     V16f: e o que decide se um "08" merece armar o pedido de agarrao.
 * --------------------------------------------------------------------------*/
rev_in_thr_box_v16f:
        movem.l %d1/%a1,-(%sp)
        movea.l #OBJ_REV_P1,%a1
        cmpa.l  REV2_OBJPTR,%a1
        bne.w   .rev_tb_opp
        movea.l #OBJ_REV_P2,%a1
.rev_tb_opp:
        move.w  REV_F_X(%a0),%d1
        sub.w   REV_F_X(%a1),%d1
        bge.w   .rev_tb_pos
        neg.w   %d1
.rev_tb_pos:
        cmpi.w  #REV2_THR_RANGE,%d1
        movem.l (%sp)+,%d1/%a1              /* movem nao altera flags: sobra o cmpi */
        rts
rev_in_thr_tight_v17d:
/* V17d: mesma conta do sítio da V16f, mas com REV2_THR_TIGHT.  Usado apenas
   pelos caminhos que pressionam frente+botao do AGARRAO: armar longe de mais
   faz o jogo ler o pedido como soco normal (medido com dx=86 e dx=88). */
        movem.l %d1/%a1,-(%sp)
        movea.l #OBJ_REV_P1,%a1
        cmpa.l  REV2_OBJPTR,%a1
        bne.w   .rev_tt_opp
        movea.l #OBJ_REV_P2,%a1
.rev_tt_opp:
        move.w  REV_F_X(%a0),%d1
        sub.w   REV_F_X(%a1),%d1
        bge.w   .rev_tt_pos
        neg.w   %d1
.rev_tt_pos:
        cmpi.w  #REV2_THR_TIGHT,%d1
        movem.l (%sp)+,%d1/%a1
        rts

rev_p2_input_v13:
        /* Chamado no lugar do bloco que segurava a direcao do P2.  %d0 = palavra
           fisica do IN0 (ativa-baixo).  Com injecao ativa devolve a palavra do
           engine; sem ela mantem o comportamento DIRECAO da V10.  So altera %d0. */
        tst.b   REV_ARM                       /* V15: sem episodio armado NADA e
                                                 pressionado, nem com o contador de
                                                 leitura vivo.  Barreira contra o
                                                 agarrao sem hit. */
        beq.w   .rev_p2i_dir
        tst.b   REV2_INJCNT
        bne.w   .rev_p2i_inject
.rev_p2i_dir:
        clr.b   REV2_INJCNT                   /* sem armo nao existe pedido: descarta */
        tst.b   DIR_MODE_V8
        beq.w   .rev_p2i_done
        cmpi.w  #0x000a,0x00ff8008
        bne.w   .rev_p2i_done
        ori.w   #0x0f00,%d0                    /* libera os bits de direcao do P2 */
        and.w   DIR_WORD_V8,%d0                /* e poe a direcao escolhida */
        rts
.rev_p2i_inject:
        subq.b  #1,REV2_INJCNT
        ori.w   #0xff00,%d0                    /* solta direcao e botao do P2 */
        and.w   REV2_INJW,%d0                  /* aperta frente + botao pedidos */
.rev_p2i_done:
        rts

        .align 2
rev_inj_botoes_v13:
        .word P2_BTN_LP, P2_BTN_MP, P2_BTN_HP

/* Gerado por tools/gen_rev_catalog_v11.py a partir de CATALOGO_REVERSAL.json.
 * NAO editar a mao. 16 personagens x ate 8 candidatas.
 * Candidata: id(byte) forca_padrao(byte) mascara_forca(byte) nome[8] tipo[1] = 12 bytes.
 * tipo: 0 = especial pelo canal nativo (+0x169/16A/16B),
 *       1 = agarrao normal, executado por injecao de input do P2 (canal B).
 * REV_CAT_STEP esta definido em rev_engine_v11.inc. */

        .align 2
rev_cat_count_v11:                   /* 0 = sem especial conhecido (nao arma) */
        .byte 6
        .byte 6
        .byte 8
        .byte 4
        .byte 7
        .byte 6
        .byte 6
        .byte 5
        .byte 6
        .byte 5
        .byte 8
        .byte 8
        .byte 6
        .byte 4
        .byte 5
        .byte 6
        .align 2
rev_cat_defer_v11:                   /* candidata padrao do modo FIXO (prefere nao-carga) */
        .byte 2
        .byte 0
        .byte 0
        .byte 1
        .byte 2
        .byte 2
        .byte 1
        .byte 1
        .byte 1
        .byte 1
        .byte 0
        .byte 2
        .byte 1
        .byte 0
        .byte 0
        .byte 0
        .align 2
rev_cat_index_v11:                   /* desloc em bytes ate a lista do personagem */
        .word 0
        .word 72
        .word 144
        .word 240
        .word 288
        .word 372
        .word 444
        .word 516
        .word 576
        .word 648
        .word 708
        .word 804
        .word 900
        .word 972
        .word 1020
        .word 1080
        .align 2
rev_cat_entries_v11:
        .byte   0, 2, 0x15, 72, 65, 68, 79, 85, 75, 69, 78, 0   /* ryu */
        .byte   2, 2, 0x15, 72, 85, 82, 82, 73, 67, 65, 78, 0   /* ryu */
        .byte   4, 2, 0x15, 83, 72, 79, 82, 89, 85, 75, 69, 0   /* ryu */
        .byte   6, 2, 0x15, 82, 69, 68, 32, 72, 65, 68, 79, 0   /* ryu */
        .byte   8, 0, 0x01, 83, 72, 73, 78, 75, 85, 32, 72, 0   /* ryu */
        .byte  -1, 2, 0x14, 65, 71, 65, 82, 82, 65, 79, 32, 1   /* throw */
        .byte   2, 2, 0x17, 72, 85, 78, 68, 82, 69, 68, 32, 0   /* ehonda */
        .byte   8, 0, 0x01, 79, 73, 67, 72, 73, 79, 32, 84, 0   /* ehonda */
        .byte   0, 2, 0x17, 70, 76, 89, 73, 78, 71, 32, 72, 0   /* ehonda */
        .byte   4, 2, 0x17, 66, 85, 84, 84, 32, 68, 82, 79, 0   /* ehonda */
        .byte   6, 0, 0x01, 68, 79, 85, 66, 76, 69, 32, 72, 0   /* ehonda */
        .byte  -1, 2, 0x14, 65, 71, 65, 82, 82, 65, 79, 32, 1   /* throw */
        .byte   2, 2, 0x07, 69, 76, 69, 67, 84, 82, 73, 67, 0   /* blanka */
        .byte   8, 0, 0x01, 71, 82, 79, 85, 78, 68, 32, 83, 0   /* blanka */
        .byte  10, 0, 0x01, 70, 79, 82, 87, 65, 82, 68, 32, 0   /* blanka */
        .byte  12, 0, 0x01, 66, 65, 67, 75, 87, 65, 82, 68, 0   /* blanka */
        .byte   0, 2, 0x07, 78, 79, 82, 77, 65, 76, 32, 82, 0   /* blanka */
        .byte   4, 2, 0x07, 86, 69, 82, 84, 73, 67, 65, 76, 0   /* blanka */
        .byte   6, 2, 0x07, 82, 65, 73, 78, 66, 79, 87, 32, 0   /* blanka */
        .byte  -1, 2, 0x14, 65, 71, 65, 82, 82, 65, 79, 32, 1   /* throw */
        .byte   0, 2, 0x07, 83, 79, 78, 73, 67, 32, 66, 79, 0   /* guile */
        .byte   2, 2, 0x07, 70, 76, 65, 83, 72, 32, 75, 73, 0   /* guile */
        .byte   4, 0, 0x01, 68, 79, 85, 66, 76, 69, 32, 83, 0   /* guile */
        .byte  -1, 2, 0x14, 65, 71, 65, 82, 82, 65, 79, 32, 1   /* throw */
        .byte   0, 2, 0x15, 72, 65, 68, 79, 85, 75, 69, 78, 0   /* ken */
        .byte   2, 2, 0x15, 72, 85, 82, 82, 73, 67, 65, 78, 0   /* ken */
        .byte   4, 2, 0x15, 83, 72, 79, 82, 89, 85, 75, 69, 0   /* ken */
        .byte   8, 0, 0x01, 67, 82, 65, 90, 89, 32, 75, 73, 0   /* ken */
        .byte  10, 0, 0x01, 67, 82, 65, 90, 89, 32, 75, 73, 0   /* ken */
        .byte  12, 0, 0x01, 67, 82, 65, 90, 89, 32, 75, 73, 0   /* ken */
        .byte  -1, 2, 0x14, 65, 71, 65, 82, 82, 65, 79, 32, 1   /* throw */
        .byte   0, 2, 0x07, 83, 80, 73, 78, 78, 73, 78, 71, 0   /* chunli */
        .byte   2, 2, 0x07, 72, 89, 65, 75, 85, 82, 69, 84, 0   /* chunli */
        .byte   6, 2, 0x15, 85, 80, 32, 75, 73, 67, 75, 83, 0   /* chunli */
        .byte   8, 0, 0x01, 83, 69, 78, 82, 69, 84, 83, 85, 0   /* chunli */
        .byte   4, 2, 0x15, 75, 73, 75, 79, 85, 75, 69, 78, 0   /* chunli */
        .byte  -1, 2, 0x14, 65, 71, 65, 82, 82, 65, 79, 32, 1   /* throw */
        .byte   0, 0, 0x01, 76, 65, 82, 73, 65, 84, 32, 80, 0   /* zangief */
        .byte   2, 2, 0x07, 83, 80, 73, 78, 78, 73, 78, 71, 0   /* zangief */
        .byte   4, 2, 0x07, 66, 69, 65, 82, 32, 71, 82, 65, 0   /* zangief */
        .byte   8, 0, 0x01, 70, 73, 78, 65, 76, 32, 65, 84, 0   /* zangief */
        .byte  10, 2, 0x07, 66, 65, 78, 73, 83, 72, 73, 78, 0   /* zangief */
        .byte  -1, 2, 0x14, 65, 71, 65, 82, 82, 65, 79, 32, 1   /* throw */
        .byte   0, 2, 0x15, 89, 79, 71, 65, 32, 70, 73, 82, 0   /* dhalsim */
        .byte   2, 2, 0x15, 89, 79, 71, 65, 32, 70, 76, 65, 0   /* dhalsim */
        .byte   4, 2, 0x55, 89, 79, 71, 65, 32, 84, 69, 76, 0   /* dhalsim */
        .byte   8, 2, 0x15, 89, 79, 71, 65, 32, 66, 76, 65, 0   /* dhalsim */
        .byte  -1, 2, 0x14, 65, 71, 65, 82, 82, 65, 79, 32, 1   /* throw */
        .byte   0, 2, 0x07, 80, 83, 89, 67, 72, 79, 32, 67, 0   /* dictator */
        .byte   2, 2, 0x07, 83, 67, 73, 83, 83, 79, 82, 32, 0   /* dictator */
        .byte   4, 2, 0x07, 72, 69, 65, 68, 32, 83, 84, 79, 0   /* dictator */
        .byte   6, 2, 0x15, 68, 69, 86, 73, 76, 83, 32, 82, 0   /* dictator */
        .byte   8, 0, 0x01, 75, 78, 69, 69, 32, 80, 82, 69, 0   /* dictator */
        .byte  -1, 2, 0x14, 65, 71, 65, 82, 82, 65, 79, 32, 1   /* throw */
        .byte   0, 2, 0x15, 84, 73, 71, 69, 82, 32, 83, 72, 0   /* sagat */
        .byte   2, 2, 0x15, 84, 73, 71, 69, 82, 32, 85, 80, 0   /* sagat */
        .byte   4, 2, 0x15, 84, 73, 71, 69, 82, 32, 83, 72, 0   /* sagat */
        .byte   6, 2, 0x15, 84, 73, 71, 69, 82, 32, 75, 78, 0   /* sagat */
        .byte  -1, 2, 0x14, 65, 71, 65, 82, 82, 65, 79, 32, 1   /* throw */
        .byte   4, 2, 0xff, 84, 65, 80, 32, 32, 32, 32, 32, 0   /* boxer */
        .byte   0, 2, 0x07, 83, 84, 82, 65, 73, 71, 72, 84, 0   /* boxer */
        .byte   2, 2, 0x07, 85, 80, 80, 69, 82, 32, 68, 65, 0   /* boxer */
        .byte   6, 2, 0x07, 66, 85, 70, 70, 65, 76, 79, 32, 0   /* boxer */
        .byte   8, 0, 0x01, 67, 82, 65, 90, 89, 32, 66, 85, 0   /* boxer */
        .byte  10, 2, 0x07, 71, 82, 79, 85, 78, 68, 32, 83, 0   /* boxer */
        .byte  12, 2, 0x07, 71, 82, 79, 85, 78, 68, 32, 85, 0   /* boxer */
        .byte  -1, 2, 0x14, 65, 71, 65, 82, 82, 65, 79, 32, 1   /* throw */
        .byte   4, 0, 0x01, 66, 65, 67, 75, 32, 70, 76, 73, 0   /* claw */
        .byte   8, 0, 0x01, 66, 65, 67, 75, 32, 70, 76, 73, 0   /* claw */
        .byte   0, 2, 0x15, 67, 82, 89, 83, 84, 65, 76, 32, 0   /* claw */
        .byte   2, 2, 0x15, 87, 65, 76, 76, 32, 68, 73, 86, 0   /* claw */
        .byte   6, 2, 0x15, 87, 65, 76, 76, 32, 68, 73, 86, 0   /* claw */
        .byte  10, 0, 0x01, 82, 79, 76, 76, 73, 78, 71, 32, 0   /* claw */
        .byte  12, 2, 0x15, 70, 76, 73, 80, 32, 75, 73, 67, 0   /* claw */
        .byte  -1, 2, 0x14, 65, 71, 65, 82, 82, 65, 79, 32, 1   /* throw */
        .byte   0, 2, 0x15, 67, 65, 78, 78, 79, 78, 32, 83, 0   /* cammy */
        .byte   2, 2, 0x15, 83, 80, 73, 82, 65, 76, 32, 65, 0   /* cammy */
        .byte   4, 2, 0x15, 83, 80, 73, 78, 32, 75, 78, 85, 0   /* cammy */
        .byte   6, 0, 0x01, 83, 80, 73, 78, 32, 68, 82, 73, 0   /* cammy */
        .byte   8, 2, 0x15, 72, 79, 79, 76, 73, 71, 65, 78, 0   /* cammy */
        .byte  -1, 2, 0x14, 65, 71, 65, 82, 82, 65, 79, 32, 1   /* throw */
        .byte   0, 2, 0x15, 84, 79, 77, 65, 72, 65, 87, 75, 0   /* thawk */
        .byte   4, 2, 0x15, 77, 69, 88, 73, 67, 65, 78, 32, 0   /* thawk */
        .byte   6, 0, 0x01, 68, 79, 85, 66, 76, 69, 32, 84, 0   /* thawk */
        .byte  -1, 2, 0x14, 65, 71, 65, 82, 82, 65, 79, 32, 1   /* throw */
        .byte   0, 2, 0x15, 82, 69, 75, 75, 65, 32, 32, 32, 0   /* feilong */
        .byte   2, 2, 0x15, 70, 76, 65, 77, 69, 32, 75, 73, 0   /* feilong */
        .byte   4, 0, 0x01, 82, 69, 75, 75, 65, 32, 83, 73, 0   /* feilong */
        .byte   6, 2, 0x15, 67, 72, 73, 67, 75, 69, 78, 32, 0   /* feilong */
        .byte  -1, 2, 0x14, 65, 71, 65, 82, 82, 65, 79, 32, 1   /* throw */
        .byte   0, 2, 0x15, 83, 79, 66, 65, 84, 32, 75, 73, 0   /* deejay */
        .byte   2, 2, 0x15, 77, 65, 67, 72, 73, 78, 69, 32, 0   /* deejay */
        .byte   4, 2, 0x15, 65, 73, 82, 32, 83, 76, 65, 83, 0   /* deejay */
        .byte   6, 2, 0x15, 74, 65, 67, 75, 32, 75, 78, 73, 0   /* deejay */
        .byte   8, 0, 0x01, 83, 79, 66, 65, 84, 32, 67, 65, 0   /* deejay */
        .byte  -1, 2, 0x14, 65, 71, 65, 82, 82, 65, 79, 32, 1   /* throw */


/* ===========================================================================
 * V18 - GHOST DO DUMMY (grava e reproduz o manche do P2)
 * ---------------------------------------------------------------------------
 * Medido nesta ROM (parecer em reversal_impl/V18_VIABILIDADE_GHOST.md):
 *
 *  - O handler nativo de input le as tres portas uma vez por frame, nesta ordem:
 *      0x0E9962  move.w 0x00804020,%d3   IN2 (HK do P2 = bit14, fichas, start)
 *      0x0E9972  move.w 0x00804000,%d0   IN0 (direcao + 3 socos dos dois lados)
 *      0x0E9986  move.w 0x00804010,%d0   IN1 (LK/MK dos dois lados)
 *    e escreve os espelhos ja em polaridade "apertado = 1":
 *      0xFF808B (%a5@139) = direcao + socos do P2  (bit0 direita, 1 esquerda,
 *                                                     2 baixo, 3 cima, 4 LP, 5 MP, 6 HP)
 *      0xFF808A (%a5@138) = chutes do P2           (bit0 LK, 1 MK, 2 HK)
 *
 *  GRAVAR: no gate do IN2 (a primeira leitura de manche do frame) os espelhos
 *  ainda guardam o frame anterior, entao copiamos 2 bytes para o buffer.
 *  GH_SEQ/GH_SEEN garantem no maximo um entry por frame.
 *
 *  TOCAR: o mesmo gate le o entry e pre-calcula as palavras que os tres gates
 *  vao forcar. Os gates substituem SOMENTE os bits do P2 (o byte baixo do IN0,
 *  que e o P1, fica intacto; ficha/start no IN2 tambem). E o mesmo caminho que
 *  ja move o boneco no agarrao de reversao (rev_p2_input_v13).
 *
 *  CROSS-UP: a direcao vai para o buffer em coordenada RELATIVA (bit0 frente,
 *  bit1 costas). Na reproducao o espelho e reconvertido para a tela conforme o
 *  lado em que o boneco esta naquele frame, entao o record toca espelhado
 *  sozinho se o P1 pular por tras.
 *
 *  GATILHO: 2 fichas = comeca a gravar. 1 ficha = para de gravar e toca; se ja
 *  esta tocando, 1 ficha = para. Ficha continua somando credito (autorizado).
 *  So age dentro da luta (global 0x000A) e para se o menu abrir.
 *
 *  LOOP: linha nova no menu (id 12). LOOP=NAO para no fim do record; LOOP=SIM
 *  volta ao frame 0 sem restaurar posicao/vida/meter, que e o comportamento
 *  pedido ("reinicia os movimentos de onde ele esta").
 *
 *  AVISO: "GRAVANDO"/"TOCANDO" desenhado pelo proprio HUD, no lugar das etiquetas
 *  (os 81 objetos reservados nao comportam as 53 etiquetas + o aviso).
 *
 *  RAM: cabecalho 0xFF3000..0xFF301F, buffer 0xFF3020..0xFF794F
 *       = 18736 B = 9368 frames = 157 s a 59,6374 Hz.
 * ==========================================================================*/

        .equ GH_MAGIC,      0x00ff3000   /* word 0x4748 */
        .equ GH_STATE,      0x00ff3002   /* 0 parado, 1 gravando, 2 tocando */
        .equ GH_FLAGS,      0x00ff3003   /* bit0 = LOOP */
        .equ GH_ERR,        0x00ff3004   /* bit0 canario, bit1 estourou o buffer */
        .equ GH_BANNER,     0x00ff3005   /* 1 = o aviso ocupou os registros neste frame */
        .equ GH_LEN,        0x00ff3006   /* word: frames gravados */
        .equ GH_POS,        0x00ff3008   /* word: frame do buffer em reproducao */
        .equ GH_CAP,        0x00ff300A   /* word: 9368 */
        .equ GH_SEQ,        0x00ff300C   /* word: ticks de VBlank */
        .equ GH_SEEN,       0x00ff300E   /* word: ultimo seq processado pelo gate */
        .equ GH_COIN,       0x00ff3010   /* byte: ficha apertada no frame anterior */
        .equ GH_CTIMER,     0x00ff3011   /* byte: janela da segunda ficha */
        .equ GH_FRESH,      0x00ff3012   /* byte: primeiro frame do play nao avanca */
        .equ GH_FACE,       0x00ff3013   /* byte: 1 = boneco olhando para a esquerda */
        .equ GH_SET0,       0x00ff3014   /* word: bits forcados no IN0 (ativa-baixo) */
        .equ GH_SET1,       0x00ff3016   /* word: bits forcados no IN1 */
        .equ GH_SET2,       0x00ff3018   /* word: bits forcados no IN2 */
        .equ GH_SCRATCH,    0x00ff3019   /* byte: valor para o formatador decimal */
        .equ GH_LIVE,       0x00ff301A   /* word: empresta %d0 ao gate vivo */
        .equ GH_BUF,        0x00ff3020
        .equ GH_BUFEND,     0x00ff7950
        .equ GH_FRAMES,     9368
/* V18i - o buffer foi dividido em duas metades e uma gravacao nova passa a ser
 * escrita na metade em que a gravacao ANTERIOR nao esta.  Assim o primeiro
 * frame de gravacao nao apaga mais nada: se a gravacao nao vingou (menos de
 * GH_MINREC frames - rebote da ficha, dedo tremido, uma ficha a mais do que o
 * usuario queria), a maquina desfaz e a sequencia antiga volta a tocar.
 * As variaveis novas moram no sobra do fim do buffer (0xFF7940..0xFF7947),
 * longe do canario (0xFF794E) e de qualquer registro (maximo 0xFF7927). */
       .equ GH_HALF,       4664           /* frame inicial da metade 1 */
       .equ GH_CAPREC,     4660           /* frames por metade (~78 s) */
/* V20: bloco proprio do aviso, no topo da janela do overlay (slots 621..800).
 * Os registros do banner escritos no meio da passagem do HUD eram destruidos ~1
 * vez a cada 7 quadros por outro escritor da faixa; no bloco reservado (desenhado
 * depois de clear_overlay_tail) nada mais encosta.  20 registros = 160 bytes. */
       .equ GH_BN_BLOCK,   0x00701830
       .equ GH_BN_BANK2,   0x00709830
       .equ GH_MINREC,     45             /* gravacao menor que isso e descartada */
/* V18j - o usuario comparou com o lua do FightCade: la o par RAPIDO (PLIM-PLIM,
 * 60-180 ms) e o que grava, e o toque ESPACADO e o que toca.  Com GH_DBNC=12
 * acontecia o contrario: o segundo flanco do PLIM-PLIM caia dentro da janela de
 * rebote, era jogado fora, e a ROM tratava o par como um toque simples (tocava).
 * S60 Hz: 12 frames = 200 ms, maior que o intervalo de um duplo toque rapido de
 * verdade.  GH_DBNC agora vale 3 frames (50 ms), que ainda engole o tremor de
 * contato de um unico clique (medido nas sondas: re-bordas a 8 frames vinham de
 * PULSO de teste, nao de dedo) e deixa passar o PLIM-PLIM mais apressado.
 * GH_MINREC=45 continua: gravar e parar a ficha em menos de 0,75 s desfaz e
 * devolve o record anterior.  Com DBNC=3 o terceiro toque de um PLIM-PLIM-PLIM
 * cai nessa faixa, entao "parei sem querer" volta a ser o record velho tocando,
 * que e o comportamento pedido. */
       .equ GH_DBNC,       3              /* frames ignorando re-borda da ficha */
        .equ GH_XBASE,      0x00ff7940     /* word: metade em uso (0 ou GH_HALF) */
        .equ GH_XPLEN,      0x00ff7942     /* word: duracao da gravacao anterior */
        .equ GH_XDBNC,      0x00ff7944     /* byte: janela anti-rebote da ficha */
/* V30 - cache da rampa das barras de stun.  Moram na folga entre o fim do
 * arquivo de registros (maximo 0xFF7927, nota da V18i) e as variaveis da V18i
 * em 0xFF7940, entao nenhum frame gravado encosta aqui.  Cada balde ocupa uma
 * palavra empacotada (caneta-2 << 8) | linha, ou $FFFF quando o scan nao achou
 * cor nenhuma. */
        .equ GH_V30_CACHE,  0x00ff7928     /* 6 palavras: (caneta<<8)|linha    */
        .equ GH_V30_OK,     0x00ff7934     /* byte: 1 = cache valida           */
        .equ GH_V30_CNT,    0x00ff7935     /* byte: reciclagem do scan         */
        .equ GH_V30_LCOL,   0x00ff7936     /* word: cor escolhida no balde anterior */
        .equ GH_V30_BPEN,   0x00ff7938     /* byte: caneta - 2 do melhor achado */
        .equ GH_V30_BLIN,   0x00ff7939     /* byte: linha do melhor achado      */

        .equ GH_MIRRORA,    0x00ff808a   /* %a5@138: chutes do P2 */
        .equ GH_MIRRORB,    0x00ff808b   /* %a5@139: direcao + socos do P2 */
        .equ GH_PORT_IN2,   0x00804020
        .equ GH_PORT_IN1,   0x00804010   /* IN1: LK/MK dos dois lados */
        .equ GH_PORT_IN0,   0x00804000   /* IN0: byte baixo = P1, byte alto = P2 */
        .equ GH_COINMASK,   0x3000       /* IN2: Coin1 0x1000 | Coin2 0x2000, ativa-baixo */
/* V18h: janela do segundo toque ampliada de 45 para 60 frames (~1 s).  Com a
 * ficha agora tambem significando "toca de novo" na expiracao, 45 frames era
 * apertado para mao humana e o toque duplo virava dois toques simples. */
/* V18i: 60 -> 75 frames (~1,25 s).  O usuario relatou que, no meio do treino,
 * o segundo toque do par chegava depois da janela: a maquina entao comecava a
 * tocar (toque simples) e o toque seguinte virava parada, nunca gravacao.
 * Junto com o anti-rebote, o par de fichas fica perdoado de ser lento.  V18j nao
 * mexe aqui: a janela larga continua certa, porque o que estava errado era o
 * piso (rebote), nao o teto.  Par rapido grava, par lento tambem grava, toque
 * sozinho toca. */
        .equ GH_WIN_COIN,   75
        .equ GH_P2X,        0x00ff8854   /* objeto P2, +6 */
        .equ GH_P1X,        0x00ff8454   /* objeto P1, +6 */

/* ---------------------------------------------------------------------------
 * 1) Tick uma vez por VBlank (chamado no inicio de rev_engine_v11).
 * --------------------------------------------------------------------------*/
gh_v18_tick_v18:
        movem.l %d0-%d2/%a0-%a1,-(%sp)
        cmpi.w  #0x4748,GH_MAGIC
        beq.w   .gh_tick_ready
        bsr.w   gh_v18_init_v18
.gh_tick_ready:
        addq.w  #1,GH_SEQ
        jsr     gh_v20_decay_v20            /* V20: sombra do stun do boneco escorre */
        cmpi.w  #0x000a,0x00ff8008
        beq.w   .gh_tick_fight
        clr.b   GH_STATE
        clr.b   GH_CTIMER
        /* V18f: fora da luta (pose de vitoria, intervalo de round) a maquina da
         * ficha nao roda; sem re-sincronizar o nivel, GH_COIN ficava preso em 1
         * e NENHUMA ficha virava borda quando a luta voltasse - era o ghost
         * "morto" que o usuario via depois de gravar uma vez. */
        move.b  #0,GH_COIN
        bra.w   .gh_tick_out
.gh_tick_fight:
        tst.b   MENU_OPEN
        beq.w   .gh_tick_coin
        /* V18f: com o menu aberto o ghost PAUSA em vez de morrer.  Antes o tick
         * zerava GH_STATE/GH_CTIMER: entrar no menu de madrugada jogava fora a
         * gravacao e, como a ficha e lida aqui, nenhuma ficha funcionava com o
         * menu aberto ("basta entrar no menu e da ruim").  Os gates dao bypass
         * enquanto o menu esta aberto, entao o manche volta para o P1 e a
         * navegacao funciona; ao fechar, a gravacao/tocada continua de onde parou. */
        bra.w   .gh_tick_out
.gh_tick_coin:
        bsr.w   gh_v18_coin_v18
        tst.b   GH_STATE
        beq.w   .gh_tick_out
        clr.b   REV_ARM
        clr.b   REV_EPISODE
        clr.b   REV_WINDOW
        clr.b   REV2_INJCNT
.gh_tick_out:
        movem.l (%sp)+,%d0-%d2/%a0-%a1
        rts

gh_v18_init_v18:
        move.w  #0x4748,GH_MAGIC
        clr.b   GH_STATE
        move.b  #1,GH_FLAGS
        clr.b   GH_ERR
        clr.b   GH_BANNER
        clr.w   GH_LEN
        clr.w   GH_POS
        move.w  #GH_CAPREC,GH_CAP
        clr.w   GH_SEQ
        clr.w   GH_SEEN
        clr.b   GH_COIN
        clr.b   GH_CTIMER
        move.b  #1,GH_FRESH
        move.w  #0x4748,GH_BUFEND-2
        clr.b   GH_SCRATCH
        clr.w   GH_XBASE                     /* V18i */
        clr.w   GH_XPLEN
        clr.b   GH_XDBNC
        /* V20: sombra de stun do boneco (0xFF301C/0xFF301D).  Os enderecos vao
         * escritos aqui porque os .equ GH20_* nascem depois, no apendice V20. */
        clr.b   0x00ff301c
        clr.b   0x00ff301d
        rts

gh_v18_coin_v18:
/*  Maquina da ficha.  IN2 e linha ativa-baixo, entao FICHA APERTADA = bit 0:
 *  o valor mascarado vale GH_COINMASK (todos soltos) quando nao tem nada
 *  apertado.  GH_COIN lembra o ultimo nivel, entao so a BORDA (soltada ->
 *  apertada) conta como toque.
 *
 *  parado + 1a ficha            -> arma a janela (GH_CTIMER frames)
 *  janela aberta + 2a ficha      -> GRAVANDO (buffer zerado, canario conferido)
 *  janela estourou sem 2a ficha  -> V18h: TOCANDO, se houver record integro
 *  GRAVANDO + ficha              -> TOCANDO (POS = 0, primeiro frame nao avanca)
 *  TOCANDO + ficha               -> PARADO (e cancela a janela pendente)
 *  V18i: GRAVANDO + ficha com menos de GH_MINREC frames gravados -> DESFAZ
 *  (volta a gravacao anterior, na outra metade do buffer) em vez de tocar um
 *  fiapo de registro; e uma borda de ficha dentro de GH_DBNC frames da anterior
 *  e descartada como rebote/dois-toques-de-um-toque-so.
 *  ficha solta                  -> janela continua contando para tras, assim o
 *                                  segundo toque pode ser um apertar novo com o
 *                                  botao ficar solto no meio (2 toques de verdade)
 *
 *  V18h - pedido do usuario: "apos a gravacao, se eu apertar ficha ele para e
 *  nao grava novamente e nem toca o replay anterior".  Em PARADO o toque simples
 *  nao fazia absolutamente nada (so a dupla ficha agia), entao depois de parar
 *  uma tocada o boneco ficava mudo.  Agora: 1 ficha = tocar o record anterior
 *  (uma vez, ou em loop se LOOP=SIM no menu) e 2 fichas = gravar por cima,
 *  quantas vezes quiser.  O toque duplo nao entra em conflito com o simples
 *  porque o replay so comeca quando a janela expira, e a segunda ficha chega
 *  antes disso.
 */
        move.w  GH_PORT_IN2,%d0
        andi.w  #GH_COINMASK,%d0
        cmpi.w  #GH_COINMASK,%d0
        beq.w   .gh_coin_released
/* ---- pelo menos uma ficha apertada neste frame ---- */
        tst.b   GH_COIN
        bne.w   .gh_coin_out                   /* vinha apertada: nao e borda */
        tst.b   GH_XDBNC
        bne.w   .gh_coin_out                   /* V18i: re-borda, mesmo toque */
        move.b  #1,GH_COIN
        move.b  #GH_DBNC,GH_XDBNC              /* V18i: trava os proximos frames */
        tst.b   GH_STATE
        bne.w   .gh_coin_second
        tst.b   GH_CTIMER
        bne.w   .gh_coin_start
        move.b  #GH_WIN_COIN,GH_CTIMER         /* primeira ficha: arma a janela */
        bra.w   .gh_coin_out
.gh_coin_start:
/* 2a ficha dentro da janela: comecar a gravar.  V18i - a gravacao nova e
 * escrita na outra metade do buffer, entao a sequencia anterior continua
 * inteira la ate esta ser confirmada (GH_XPLEN guarda a duracao dela). */
        clr.b   GH_CTIMER
        move.w  GH_LEN,GH_XPLEN
        tst.w   GH_LEN
        beq.w   .gh_cs_go                      /* sem gravacao anterior: nada a */
        tst.w   GH_XBASE
        beq.s   .gh_cs_hi
        clr.w   GH_XBASE
        bra.s   .gh_cs_go
.gh_cs_hi:
        move.w  #GH_HALF,GH_XBASE
.gh_cs_go:
        bsr.w   gh_v18_canary_v18
        tst.b   GH_ERR
        beq.w   .gh_coin_fresh
        /* V18f: GH_ERR so era limpo em gh_v18_init_v18, que roda quando o MAGIC
         * se perde - ou seja, um erro (canario/buffer) matava o ghost ate
         * desligar a placa: gravava uma vez e depois nao gravava nem tocava.
         * Agora qualquer erro vira re-inicio: o record antigo e perdido (que e
         * a sobrescrita que o usuario quer) e a gravacao comeca. */
        move.b  GH_FLAGS,%d1
        bsr.w   gh_v18_init_v18
        move.b  %d1,GH_FLAGS
        move.b  #1,GH_COIN                     /* a ficha continua apertada */
        move.b  #1,GH_STATE
        bra.w   .gh_coin_out
.gh_coin_fresh:
        clr.b   GH_ERR
        clr.w   GH_LEN
        clr.w   GH_POS
        move.b  #1,GH_FRESH
        move.b  #1,GH_STATE
        bra.w   .gh_coin_out
.gh_coin_second:
        cmpi.b  #1,GH_STATE
        bne.w   .gh_coin_stop                  /* TOCANDO: ficha = parar */
/* GRAVANDO + ficha.  V18i: menos de GH_MINREC frames nao e uma sequencia de
 * treino (e rebote, ou uma ficha a mais), entao DESFAZ a gravacao e devolve a
 * anterior, que segue intacta na outra metade.  Sem anterior (GH_XPLEN = 0),
 * toca o que tem. */
        move.w  GH_LEN,%d0
        cmpi.w  #GH_MINREC,%d0
        bcs.w   .gh_coin_undo
        clr.w   GH_XPLEN
        move.b  #2,GH_STATE
        clr.w   GH_POS
        move.b  #1,GH_FRESH
        bra.w   .gh_coin_out
.gh_coin_undo:
        move.w  GH_XPLEN,%d0
        beq.w   .gh_coin_undo_none
        tst.w   GH_XBASE
        beq.s   .gh_cu_hi
        clr.w   GH_XBASE
        bra.s   .gh_cu_go
.gh_cu_hi:
        move.w  #GH_HALF,GH_XBASE
.gh_cu_go:
        move.w  %d0,GH_LEN
        clr.w   GH_XPLEN
        clr.w   GH_POS
        move.b  #1,GH_FRESH
        move.b  #2,GH_STATE                    /* toca a gravacao de antes */
        bra.w   .gh_coin_out
.gh_coin_undo_none:
        clr.w   GH_XPLEN
        move.b  #2,GH_STATE
        clr.w   GH_POS
        move.b  #1,GH_FRESH
        bra.w   .gh_coin_out
.gh_coin_stop:
        clr.b   GH_STATE
        clr.b   GH_ERR                         /* V18f */
        clr.b   GH_CTIMER                      /* V18h: cancelar replay pendente */
        bra.w   .gh_coin_out
/* ---- nenhuma ficha apertada ---- */
.gh_coin_released:
        move.b  #0,GH_COIN
        tst.b   GH_XDBNC                       /* V18i: anti-rebote anda */
        beq.s   .gh_db_done
        subq.b  #1,GH_XDBNC
.gh_db_done:
        tst.b   GH_CTIMER
        beq.w   .gh_coin_out
        subq.b  #1,GH_CTIMER
        bne.w   .gh_coin_out
/* V18h: a janela do segundo toque estourou sem segundo toque.  Em PARADO, com
 * record e canario ok, isso e o pedido "toca de novo".  Sem record (GH_LEN = 0)
 * ou com erro, nao faz nada - o toque simples continua inocuo ate existir
 * alguma gravacao, e o toque duplo continua sendo gravacao por cima. */
        tst.b   GH_STATE
        bne.w   .gh_coin_out
        tst.b   GH_ERR
        bne.w   .gh_coin_out
        tst.w   GH_LEN
        beq.w   .gh_coin_out
        clr.w   GH_POS
        move.b  #1,GH_FRESH
        move.b  #2,GH_STATE
.gh_coin_out:
        rts
gh_v18_canary_v18:
        bclr    #0,GH_ERR
        cmpi.w  #0x4748,GH_BUFEND-2
        beq.w   .gh_canary_ok
        bset    #0,GH_ERR
.gh_canary_ok:
        rts

/* ---------------------------------------------------------------------------
 * 2) Gate do IN2. Substitui as 6 bytes originais de 0x0E9962 (jmp da ROM4).
 *    Devolve %d3 pronto para cair em 0x0E9968 (not.w %d3 / lsr.w #8 / lsr.w #4
 *    / andi.w #4), ou seja, o HK do P2 ja com o ghost aplicado.
 * --------------------------------------------------------------------------*/
gh_v18_gate_in2_v18:
        /* V19: sem chamador (o gate da ROM4 foi removido do build).  Mantido por
         * referencia historica; nao custa nada porque nao e visitado. */
        move.w  GH_PORT_IN2,%d3                /* a instrucao original, reproduzida */
        bsr.w   gh_v18_gate_in2_step_v18       /* V18d: o passo e compartilhado */
        bsr.w   gh_v18_gate_in2b_v18
        rts
/* V18d: passo do ghost isolado da leitura de porta. */
/* Decide GH_SET0/1/2 uma vez por frame (GH_SEEN) e nao depende de %d3. */
        .globl  gh_v18_gate_in2_step_v18
gh_v18_gate_in2_step_v18:
        movem.l %d0-%d2/%a0-%a1,-(%sp)
        tst.b   MENU_OPEN                      /* V18f: pausa, nao descarta */
        bne.w   .gh_g2_tail
        tst.b   GH_STATE
        beq.w   .gh_g2_tail
        move.w  GH_SEQ,%d0
        cmp.w   GH_SEEN,%d0
        bne.w   .gh_g2_work
        bra.w   .gh_g2_tail                    /* handler rodou de novo no mesmo frame */
.gh_g2_work:
        move.w  %d0,GH_SEEN
        bsr.w   gh_v18_facing_v18
        cmpi.b  #1,GH_STATE
        bne.w   .gh_g2_play
/* ---------- GRAVANDO ---------- */
/* V18e: o usuario joga com o P1 e o boneco (P2) obedece.  A amostra vem das
 * portas cruas (ativa-baixo, invertidas aqui), porque os espelhos 0xFF8087/
 * 0xFF8086 ja saem do poller congelados pelos gates deste mesmo frame.     */
/* Byte0: direcao + socos do P1, em coordenada relativa ao boneco.          */
        movea.l #GH_BUF,%a0
        move.w  GH_LEN,%d1
        add.w   GH_XBASE,%d1                   /* V18i: metade em uso */
        add.w   %d1,%d1
        lea     0(%a0,%d1.w),%a1
        move.w  GH_PORT_IN0,%d0
        not.w   %d0
        andi.w  #0x007f,%d0                    /* bits 0..6 = P1 */
        bsr.w   gh_v18_mirror_dir_v18          /* tela -> relativo do boneco */
        /* V18f: sem o eori.b #0x03.  Ele forçava os dois bits de direcao no
         * idle (0x00 virava 0x03), e na tocada 0x03 => SET0=0xFC00, ou seja
         * direita E esquerda "apertadas": o boneco andava sozinho no começo da
         * gravacao.  Tambem invertia o sentido: agora o que o P1 aperta vira o
         * mesmo movimento de tela para o P2, entao direita no meu manche faz o
         * boneco ir para tras dele, como o usuario pediu. */
        move.b  %d0,0(%a1)
/* Byte1: chutes do P1 (bit0 LK, bit1 MK, bit2 HK), sem espelhamento.       */
        move.w  GH_PORT_IN1,%d0
        not.w   %d0
        andi.w  #0x0007,%d0
        move.b  %d0,1(%a1)
        addq.w  #1,GH_LEN
        move.w  GH_LEN,%d0
        cmp.w   GH_CAP,%d0
        bcs.w   .gh_g2_reallive
        /* V18f: encher o buffer nao e erro.  Antes lacava GH_ERR (que bloqueava
         * toda gravacao futura) e zerava GH_LEN (a tocada viria 1 frame).
        * Agora so para de gravar e toca o buffer inteiro. */
        clr.w   GH_XPLEN                       /* V18i: estourou a metade = confirma */
        move.b  #2,GH_STATE
        move.b  #1,GH_FRESH
        bra.w   .gh_g2_tail
/* Ainda gravando: devolve a amostra de agora ao boneco, pelo mesmo caminho */
/* da reproducao, assim o P2 faz o golpe enquanto o P1 esta parado.         */
.gh_g2_reallive:
        moveq   #0,%d1
        move.w  GH_LEN,%d1
        subq.w  #1,%d1
        move.w  %d1,GH_POS
        bra.w   .gh_g2_load
/* ---------- TOCANDO ---------- */
.gh_g2_play:
        tst.b   GH_FRESH
        beq.w   .gh_g2_step
        clr.b   GH_FRESH
        bra.w   .gh_g2_load
.gh_g2_step:
        move.w  GH_POS,%d0
        addq.w  #1,%d0
        move.w  %d0,GH_POS
        cmp.w   GH_LEN,%d0
        bcs.w   .gh_g2_load
        btst    #0,GH_FLAGS
        beq.w   .gh_g2_end
        clr.w   GH_POS
        bra.w   .gh_g2_load
.gh_g2_end:
        clr.b   GH_STATE
        bra.w   .gh_g2_tail
.gh_g2_load:
        movea.l #GH_BUF,%a0
        move.w  GH_POS,%d1
        add.w   GH_XBASE,%d1                   /* V18i: metade em uso */
        add.w   %d1,%d1
        lea     0(%a0,%d1.w),%a1
        moveq   #0,%d0
        move.b  0(%a1),%d0
        bsr.w   gh_v18_mirror_dir_v18          /* relativo -> tela, no lado de agora */
        lsl.w   #8,%d0
        not.w   %d0
        andi.w  #0xff00,%d0
        move.w  %d0,GH_SET0
        moveq   #0,%d0
        move.b  1(%a1),%d0                     /* bit0 LK, bit1 MK, bit2 HK */
        move.w  %d0,%d1
        andi.w  #0x0003,%d1
        lsl.w   #4,%d1
        not.w   %d1
        andi.w  #0x0030,%d1
        move.w  %d1,GH_SET1
        btst    #2,%d0
        bne.w   .gh_g2_hk
        move.w  #0x4000,%d1                    /* HK solto = nivel 1 no bit14 */
        bra.w   .gh_g2_hk2
.gh_g2_hk:
        moveq   #0,%d1                         /* apertado = nivel 0 */
.gh_g2_hk2:
        move.w  %d1,GH_SET2
.gh_g2_tail:
        movem.l (%sp)+,%d0-%d2/%a0-%a1
        rts
/* V18d: o poller que a LUTA usa mora na ROM3, nao na ROM4. */
/* Em 0x1BB4 ele le o IN2 em %d0 e deriva %d3 (bit14 = HK do P2), escrevendo */
/* 0xFF808A em 0x1C40; em 0x1C2E le o IN1 que alimenta os mesmos bits. */
/* Sem estes dois stubs nenhum chute do record chegava ao boneco. */
/* Cada stub reproduz os 6 bytes originais e volta com jmp, sem mexer na pilha. */
        .globl  gh_v18_gate_in2_live_v18
gh_v18_gate_in2_live_v18:
        move.w  GH_PORT_IN2,%d0                    /* os 6 bytes de 0x1BB4 */
        /* V19: o teste de estado e de frame ANDA para fora do passo.  Sem ghost
         * nao escreve GH_LIVE nem chama nada; com o passo ja feito neste frame
         * (GH_SEEN == GH_SEQ) so injeta.  Isso devolve os ciclos que o movem do
         * passo cobrava a cada visita do poller. */
        tst.b   GH_STATE
        beq.w   .gh_g4_out
        move.w  GH_SEQ,%d1
        cmp.w   GH_SEEN,%d1
        beq.w   .gh_g4_inject
        move.w  %d0,GH_LIVE                        /* %d0 e scratch dentro do passo */
        bsr.w   gh_v18_gate_in2_step_v18
        move.w  GH_LIVE,%d0
.gh_g4_inject:
        andi.w  #0xbfff,%d0                        /* so o bit 14 (HK do P2) */
        or.w    GH_SET2,%d0
.gh_g4_out:
        jmp     0x00001bba

        .globl  gh_v18_aux_in1_live_v18
gh_v18_aux_in1_live_v18:
        move.w  GH_PORT_IN1,%d0                    /* os 6 bytes de 0x1C2E */
        bsr.w   gh_v18_gate_in1_v18
        jmp     0x00001c2c

/* ---------------------------------------------------------------------------
 * 3) Gates do IN0/IN1/IN2. GH_STATE=1 congela o P1 e manda o comando
 *    gravado para o P2; GH_STATE=2 injeta o buffer no P2.
 * --------------------------------------------------------------------------*/
gh_v18_gate_in0_v18:
        tst.b   MENU_OPEN                      /* V18f: menu aberto => bypass */
        bne.w   .gh_g0_out
        cmpi.b  #2,GH_STATE
        beq.w   .gh_g0_play
        cmpi.b  #1,GH_STATE
        bne.w   .gh_g0_out
/* GRAVANDO: meio do P2 liberado para o SET0 e P1 todo solto (congelado). */
        andi.w  #0x00ff,%d0
        ori.w   #0x00ff,%d0
        or.w    GH_SET0,%d0
        rts
.gh_g0_play:
        andi.w  #0x00ff,%d0                    /* preserva o P1 inteiro */
        or.w    GH_SET0,%d0
.gh_g0_out:
        rts

gh_v18_gate_in1_v18:
        tst.b   MENU_OPEN                      /* V18f: menu aberto => bypass */
        bne.w   .gh_g1_out
        cmpi.b  #2,GH_STATE
        beq.w   .gh_g1_play
        cmpi.b  #1,GH_STATE
        bne.w   .gh_g1_out
/* GRAVANDO: bits 0..2 (LK/MK/HK do P1) soltos e bits 4/5 do P2 no comando. */
        andi.w  #0xffcf,%d0
        ori.w   #0x0007,%d0
        or.w    GH_SET1,%d0
        rts
.gh_g1_play:
        andi.w  #0xffcf,%d0                    /* so os bits 4/5 (LK/MK do P2) */
        or.w    GH_SET1,%d0
.gh_g1_out:
        rts

gh_v18_gate_in2b_v18:
        tst.b   MENU_OPEN                      /* V18f: menu aberto => bypass */
        bne.w   .gh_g3_out
        tst.b   GH_STATE                       /* V18e: vale gravando e tocando */
        beq.w   .gh_g3_out
        andi.w  #0xbfff,%d3                    /* so o bit 14 (HK do P2) */
        or.w    GH_SET2,%d3
.gh_g3_out:
        rts

/* ---------------------------------------------------------------------------
 * 4) Auxiliares.
 * --------------------------------------------------------------------------*/
gh_v18_facing_v18:
        move.w  GH_P2X,%d0
        cmp.w   GH_P1X,%d0
        blt.w   .gh_face_right
        move.b  #1,GH_FACE
        rts
.gh_face_right:
        clr.b   GH_FACE
        rts

gh_v18_mirror_dir_v18:
        /* %d0 = byte de direcao+socos. Troca frente/tras conforme o lado do
           boneco; a operacao e identica para gravar e para tocar. Nao usa %d2. */
        tst.b   GH_FACE
        beq.w   .gh_md_out
        move.w  %d0,%d1
        andi.w  #0x0003,%d1
        beq.w   .gh_md_out
        cmpi.w  #0x0003,%d1
        beq.w   .gh_md_out
        eori.b  #0x03,%d0
.gh_md_out:
        rts

/* ---------------------------------------------------------------------------
 * 5) Linha LOOP do menu (id global 12) e aviso do HUD.
 * --------------------------------------------------------------------------*/
gh_v18_cycle_loop_v18:
        /* V18b: linha booleana com o mesmo contrato das outras - ESQUERDA sozinha
         * devolve NAO, FRENTE (ou B1 junto) poe SIM.  O bchg puro toggleava em
         * qualquer toque, entao passar correndo pela linha ligava/desligava o
         * loop "por acaso" e o QA nao tinha como medir 1,1,0,0.  %d0 e a mascara
         * de teclas do frame (bit0 frente, bit1 costas, bit4 B1), igual a
         * rev_step_v17.  %d0 intacto, %d1/%d2 preservados. */
        movem.l %d1-%d2,-(%sp)
        btst    #1,%d0
        beq.w   .gh_cycle_loop_sim
        btst    #0,%d0
        bne.w   .gh_cycle_loop_sim
        btst    #4,%d0
        bne.w   .gh_cycle_loop_sim
        bclr    #0,GH_FLAGS
        bra.w   .gh_cycle_loop_out
.gh_cycle_loop_sim:
        bset    #0,GH_FLAGS
.gh_cycle_loop_out:
        movem.l (%sp)+,%d1-%d2
        rts

gh_v18_label_loop_v18:
        lea     gh_v18_txt_loop(%pc),%a0
        rts

gh_v18_value_loop_v18:
        lea     gh_v18_txt_nao(%pc),%a0
        btst    #0,GH_FLAGS
        beq.w   .gh_v18_loop_out
        lea     gh_v18_txt_sim(%pc),%a0
.gh_v18_loop_out:
        rts

gh_v18_banner_v18:
        /* Chamado por draw_boxer_hud_fast_v7 logo antes das etiquetas.
           GH_BANNER=1 pede ao HUD para pular as 53 etiquetas: os 81 registros
           reservados nao comportam as etiquetas e o aviso juntos.
           Na entrada: %a1 = cursor do overlay, %a4 = paleta, %d0/%d1 = x/y. */
        moveq   #0,%d7
        move.b  GH_STATE,%d7
        beq.w   .gh_bn_off
        /* 0x30 = screen 32: faixa livre acima da caixa do HUD (o checker comeca
         * em 48 e as barras em 86, medido em v20q-D), entao o aviso nunca pisa
         * linha de carga nenhuma.  Uma tarja solida de 10 tiles atras do texto
         * foi testada (CRC 64D523B8) e REPROVADA: a medicao quadro a quadro
         * (v20burst, 21 quadros seguidos gravando com HUD ligado) mostrou o
         * texto corretamente em 20 quadros e invisivel em 1 -- os 10 registros
         * extras empurram as letras para o fim da fila de objetos, que e o
         * primeiro trecho cortado quando o quadro esta cheio.  Os contadores de
         * diagnostico (0xFF301E/0xFF301F) provam que o banner escreve os mesmos
         * 25 registros em todo quadro, entao a perda e de lista, nao de codigo.
         * Sem a tarja o texto e sempre o mais antigo e fica legivel. */
        movea.l #GH_BN_BLOCK,%a1      /* bloco reservado (V20) */
        movea.l #GH_BN_BANK2,%a3
        move.w  #0x0096,%d0              /* V27: +6 px, junto com o texto deslocado do painel */
        move.w  #0x0030,%d1
        cmpi.b  #1,%d7
        bne.w   .gh_bn_play
        lea     gh_v18_txt_rec(%pc),%a0
        bsr.w   gh_v18_str_v18
        bra.w   .gh_bn_secs
.gh_bn_play:
        lea     gh_v18_txt_play(%pc),%a0
        bsr.w   gh_v18_str_v18
.gh_bn_secs:
        move.w  GH_LEN,%d3
        moveq   #0,%d2
        move.w  #60,%d4                 /* SUBQ aceita no maximo 8: subdivisao por
                                           subtracao com o divisor em registrador */
.gh_bn_div:
        cmp.w   %d4,%d3
        bcs.w   .gh_bn_got
        sub.w   %d4,%d3
        addq.w  #1,%d2
        bra.w   .gh_bn_div
.gh_bn_got:
        cmpi.w  #99,%d2
        bcs.w   .gh_bn_clamp
        moveq   #99,%d2
.gh_bn_clamp:
        bsr.w   gh_v18_dec_v18
        lea     gh_v18_txt_s(%pc),%a0
        bsr.w   gh_v18_str_v18
        btst    #0,GH_FLAGS
        beq.w   .gh_bn_out
        lea     gh_v18_txt_loop_on(%pc),%a0
        bsr.w   gh_v18_str_v18
.gh_bn_out:
        rts
.gh_bn_off:
        movea.l #GH_BN_BLOCK,%a1      /* sem ghost: limpa o aviso reservado */
        jsr     clear_overlay_tail
        clr.b   GH_BANNER
        rts

gh_v18_str_v18:
        movem.l %a0/%a2-%a6,-(%sp)
        move.b  #1,GH_BANNER
        jsr     draw_text
        movem.l (%sp)+,%a0/%a2-%a6
        rts

gh_v18_dec_v18:
        move.b  %d2,GH_SCRATCH
        lea     GH_SCRATCH,%a0
        movem.l %a0/%a2-%a6,-(%sp)
        move.b  #1,GH_BANNER
        jsr     draw_decimal_byte
        movem.l (%sp)+,%a0/%a2-%a6
        rts

        .align 2
gh_v18_txt_loop:
        .asciz "LOOP"
gh_v18_txt_sim:
        .asciz "SIM "
gh_v18_txt_nao:
        .asciz "NAO "
gh_v18_txt_rec:
        .asciz "GRAVANDO"
/* Rotina de quadrado de tarja (16 px, tile 0xF25C + attr 0x1109).  Fica aqui de
 * reserva: a V20 mediu que cada registro extra na fila de objetos custa legibili-
 * dade no aviso, entao ela NAO e chamada pelo banner -- serve para fundo de rotulo
 * em regioes do HUD que nao brigam com o limite da lista.  Come %d0 em 16 px e
 * %a1 em um registro; escreve nos dois bancos porque o jogo troca a pagina no IRQ. */
.gh_bn_tile:
        cmpa.l  #OBJ_END,%a1
        bcc.s   .gh_bn_tile_skip
        move.w  %d0,%d2
        ori.w   #0xe000,%d2
        move.w  %d2,(%a1)
        move.w  %d1,2(%a1)
        move.w  #0xf25c,4(%a1)
        move.w  #0x1109,6(%a1)
        movea.l %a1,%a3
        adda.l  #0x8000,%a3
        move.w  %d2,(%a3)
        move.w  %d1,2(%a3)
        move.w  #0xf25c,4(%a3)
        move.w  #0x1109,6(%a3)
        addi.w  #16,%d0
        adda.l  #8,%a1
        rts
.gh_bn_tile_skip:
        addi.w  #16,%d0
        rts

gh_v18_txt_play:
        .asciz "TOCANDO "
gh_v18_txt_s:
        .asciz "S"
gh_v18_txt_loop_on:
        .asciz " LOOP"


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
/* =====================================================================
   V37-LITE - VISUALIZADOR DE CAIXAS (empurrao + golpe)
   =====================================================================
   Re-escrito depois do rollback do sandbox em 29/11, com todo o conhecimento
   ja pago em reversal_impl/V37_ESPEC_E_CONHEIMENTO.md.  Cada regra abaixo
   existe porque um sintoma real foi medido; nada aqui e hipotese.

   O QUE FAZ
     Com HITBOX=LIGA desenha o contorno das caixas dos dois lutadores, de
     QUALQUER personagem, lendo as tabelas proprias do personagem em RAM
     (hbox = ponteiro no bloco do lutador).  Nao existe tabela fixa por
     personagem: o que vale para o Boxer vale para Guile, Dhalsim, etc.
     Versao enxuta (pedido 29/11): duas caixas por lutador -
       empurrao  - sempre existe
       golpe     - so existe quando ha hitbox ativa no frame
     Atingivel (azul) ficou fora desta rodada: sao 3 entradas a mais por
     lutador e a fila nao comporta painel + tudo.

   MODELO DE INTEGRACAO (o ponto importante)
     A rotina e chamada na cauda do HUD, ANTES do clear_overlay_tail (patch
     'v20-numeros-e-barras' do gerador).  Nesse ponto %a1 e o cursor da fila,
     ou seja, o primeiro registro livre depois do painel; o clear que vem
     logo depois zera a sobra ate OBJ_END.  Dai:
       - as caixas usam o SOBRAC da fila, sem estado nenhum;
       - nao precisa de marca d'agua, nem de saber onde o painel acaba, nem
         de apagar a sobra do quadro anterior (o clear faz isso);
       - desligada, nao escreve nada e nao mexe em %a1: identico a V35.
     Depois do clear, %a1 vale OBJ_END por construcao (a rotina caminha com
     %a1 ate o teto), por isso a chamada tem de entrar ANTES dele.
     Se um dia o painel crescer demais, o estouro e descartado em silencio
     pelo guarda de OBJ_END (a linha deixa de aparecer e nada mais).

   REGRAS DURAS (cada uma custou uma partida quebrada ou uma tela errada)
     1. OBJ_END (0x00701900) e o registro 800 = FIM DA TABELA DE OBJETOS DO
        JOGO.  Nunca escrever em ou acima dele e nunca mexer nesse teto: o
        limpa-overlay passaria a apagar RAM viva e mataria a luta.
     2. Nao usar 0xFF7F30..33 (FONT_NATIVE_MASK e LONG: o HUD regrava os 4
        bytes todo quadro).  Nao usar 0xFF7F3B como vizinho de variavel
        escrita em word (e a sentinela de inicializacao da ROM).
        0xFF7F19 (byte, par, dentro de MENU_BUF mas abaixo do texto do menu)
        guarda o rastro do quadro anterior - ver GH_V37_PREV: agora e
        FUNCIONAL, e o que permite ao caminho sem painel limpar so o que
        estava cheio em vez das 179 filas inteiras (correcao de slowdown).
        A area 0xFF7F40..5F NAO presta: e FONT_WHITE_BACKUP.
     3. .v37_lutador empilha 16 bytes e devolve 16.  Devolver a mais come a
        pilha a cada lutador e corrompe a luta (medido: "PONTEIRO FORA
        262/262").
     4. Os parametros da caixa ficam em (%a5).  Ler de (%a1) le o cursor da
        fila: retangulos degenerados e tinta espalhada.
     5. Cada clamp precisa do SEU tst/cmp.  Reaproveitar o flag do anterior
        zera a borda esquerda de todas as caixas (sintoma: linha correndo de
        x=0 ate o fim da tela - foi a "grade vermelha").
     6. Coluna vertical usa a coordenada CORRENTE em obj_y, nunca a final
        (sintoma: tracinhos pendurados embaixo do boneco).
     7. O byte 0 do bloco do lutador vale 00 em luta sadia: nao e flag de
        "objeto ativo" neste jogo e nao serve de portao.
     8. Num array de WORDS, campo de 1 byte fica no byte BAIXO: offset do id
        = 3(%a0) e shift = 5(%a0).  Ler o byte alto da 0 em todo frame e nao
        aparece caixa nenhuma.
     9. A tabela e lida POR REFERENCIA A hbox: o item [0] da entrada e o
        DESLOCAMENTO ONDE MORA O OFFSET da tabela (hbox+8 empurrao, hbox+6
        golpe); le-se a word ali e so depois se soma a hbox.  Pular essa
        indirection da retangulo em endereco de ROM (lixo).
    10. ATTR (word3): bits 0-4 = base de caneta, bit 5/6 = flip x/y, bit 7 =
        offset fix, bits 8-11 = nx de BLOCO, bits 12-15 = ny de BLOCO
        (cps2_render_sprites, conferido no codigo do MAME).  nx=4 = 64 px de
        azulejo por registro: foi ISSO que encheu a tela de vermelho na
        primeira tentativa.  Aqui o bloco e sempre 1x1 (16 px) e o traco sai
        tile por tile, passo 16, como no painel V34.
    11. %d4 e o contador de registros e ninguem mais o usa.  Na versao
        anterior o mesmo %d4 servia de cy/B e de limite de linha: a contagem
        saia furada.  Caixas usam %d0-%d3 e %d6; linhas usam %d6 como limite.
    12. 68000 nao aceita ori/andi/eor com immediato em (An), nem shift em
        registrador de endereco.  Toda operacao de bit em endereco passa por
        um registrador de dados (%d7 aqui).
   ===================================================================== */

        .equ    GH_V102_UNRL,   1           /* 1 = copia desenrolada x4         */
        .equ    GH_V37_HUDON,   0x00ff7f06  /* 0xff7f06: painel boxer ligado    */
        .equ    GH_V37_HIT_ON,  0x00ff7f37  /* 0 = desligado                 */
        .equ    GH_V37_SENT,    0x00ff7f3b  /* sentinela 0xA5 "ja iniciei"   */
/* V36 - rastro do QUADRO ANTERIOR: quantos registros da fila de overlay
   estavam ocupados quando este quadro acabou.  E o que permite ao caminho
   "sem painel do Boxer" limpar só o que estava cheio em vez das 179
   registros inteiras (o custo que virou slowdown).  Fica em 0xFF7F19:
   0xFF7F18 e o ultimo byte do bloco de opcoes e 0xFF7F1C..1F pertence ao
   menu de direcao, entao 19/1A/1B estao livres (conferido no mapa) e 19 e
   par.  A area 0xFF7F40..5F NAO presta: e FONT_WHITE_BACKUP. */
        .equ    GH_V37_PREV,    0x00ff7f19  /* byte: registros usados no ultimo quadro */
        .equ    GH_V37_PL1,     0x00ff844e
        .equ    GH_V37_PL2,     0x00ff884e
        .equ    GH_V37_ESQ,     0x00ff8ed4  /* screen_left  (word)           */
        .equ    GH_V37_TOP,     0x00ff8ed6  /* screen_top   (word)           */
        .equ    GH_V37_TH,      0xf273      /* traco: pinta a LINHA 15       */
        .equ    GH_V37_TV,      0xf2a8      /* traco: pinta a COLUNA 0       */
/* V46 - ARESTAS ASSADAS (0 = volta exatamente ao desenho da V37/V44).
   O azulejo ORIGINAL de traco (0xF273 / 0xF2A8) nao pode ser agrupado: nx/ny nao
   replica azulejo, ele CONSUME os codigos vizinhos, e os vizinhos do jogo sao
   outros desenhos -- foi a licao da V34 e a causa de GH_V40_BLK ter morrido em 1.
   No bolso assado (tools/gfx_atlas.py -> 21m/23m/25m/27m) os 15 codigos a partir de
   0x1C0D1 SAO tracos horizontais e os 6 codigos 0x1C120+0x10*k SAO tracos verticais,
   entao UMA borda de ate 240 px (horizontal) ou 96 px (vertical) custa UM registro.
   Medido com mame_v45_mrec.lua no quadro cheio (HUD+HITBOX, 2 lutadores):
   +128 registros por quadro para as caixas; alvo = ~1/4 disso.
   Custo pior caso de um retangulo: 2 bordas H (2+2) + 2 bordas V (3+3) = 14. */
        .if     GH_V40_MIR == 0           /* o caminho assado escreve num banco
                                             so, igual ao WREC da entrega; com
                                             MIR != 0 volta ao desenho velho */
        .equ    GH_V46_BAKED,   1
        .else
        .equ    GH_V46_BAKED,   0
        .endif
        .equ    GH_V46_COST,    14
/* V37c - TETO REAL das caixas (registro 774 = 0x00701830).  Medido com
   mame_v37_fila.lua no caso Boxer/Boxer com o painel LIGADO (v37c1): saimos do
   gancho com PREV=164, ou seja, escrevemos ate o registro 785, mas o ultimo
   azulejo de traco que CONTINUA na fila no fim do quadro e o 773 - os 11
   seguintes foram reescritos por outro desenhista do proprio jogo depois de
   nos.  Por isso a lateral do boneco distante parava no meio (V com 1 azulejo
   de 6): nao e o rabinho de 16 px, e corte por fora.  Com o painel DESLIGADO
   nada disso acontece (v37c2/v37c3: 0 cantos abertos), porque ali comecamos no
   registro 621 e terminamos antes dessa zona.
   Entao as caixas param no registro 773: o que nao couber INTEIRO nao e
   desenhado (guarda atomico de .v37_rect), entao nunca aparece meio retangulo.
   OBJ_END continua intocado: o limpa-sobra do jogo e o trim usam o teto de
   sempre; so o NOSSO limite de escrita encolheu. */
        .equ    GH_V37_LIMIT,   0x00701830  /* 1o registro FORBIDDEN = 774     */
/* V37b: quanto o traco recua POR DENTRO da borda que a tabela da.  0 = a
   caixa e INCLUSIVA (a tabela diz rx e o pixel cx+rx pertence a caixa), que e
   o que a sonda de precisao (mame_v37_prec.lua) tem de confirmar: ela varre a
   distancia em passos de 1 px e procura em que penetracao M o jogo comeca a
   registrar o acerto.  1 = exclusiva (acerto so a partir de M >= 1). */
        .equ    GH_V37_INSET,   0
/* =====================================================================
   V38 - SEIS CORES DE CAIXA (FightCade/POF): vermelho=golpe, azul=vulnero,
   verde=empurrao, branco=agarravel no chao, quase-preto=agarravel no ar,
   amarelo=alcance do agarrao.

   A cor de um azulejo de traco e a CANETA 0 da linha de paleta apontada pelo
   atributo.  A V37 fixava a linha na tabela (attr 0 = vermelho do jogo,
   attr 21 = branco do jogo) e por isso so tinha duas cores "de graca".  Na V38
   a linha e ESCOLHIDA EM TEMPO DE EXECUCAO e REPINTELADA por nos: a cor sai
   exata, nao depende do palco e nao cobre grafico do jogo.

   Como a linha e escolhida, o endereco da paleta e sempre base + linha*32
   (16 canetas de 2 bytes).  Nao importa se a maquina le 7, 8 ou 9 bits do
   atributo: para linhas 0..31 os tres interpretam igual.
   Formato da caneta (provado na V23, valores que sairam brancos/amarelos/
   cianos na placa): 0x0BGR em nibbles -> vermelho 0x000F, verde 0x00F0,
   azul 0x0F00, amarelo 0x00FF, branco 0x0FFF, "preto" 0x0222.
   Pintamos SO as canetas 0 e 1 (e o que os azulejos de traco usam) e
   guardamos o valor original: assim da para DEVOLVER a linha quando o
   HITBOX e desligado ou quando a linha passa a ser usada pelo jogo.

   Varredura: os objetos do JOGO moram nos registros 421..620 e 774..799 dos
   dois bancos (o nosso overlay fica em 621..773, entao nunca se olha).  Um
   banco por quadro (alternado) = ~226 leituras; a maquina de decisao roda no
   quadro em que o banco B fecha, ou seja, nenhuma linha e usada por duas
   partes sem que a gente veja em no maximo 2 quadros.
   ===================================================================== */
        .equ    GH_V38_PAL,     0x00900000  /* base da paleta (16 canetas x 32) */
        .equ    GH_V38_MASK,    0x00ff7f80  /* long: linhas usadas pelo jogo    */
        .equ    GH_V38_LINES,   0x00ff7f84  /* 6 bytes: linha de cada slot      */
        .equ    GH_V38_BANK,    0x00ff7f8a  /* byte: banco varrido no quadro    */
        .equ    GH_V38_EST,     0x00ff7f8b  /* byte: HITBOX estava ligado?      */
        .equ    GH_V95_PALCNT,  0x00ff7a3c  /* V95: conta quadros entre repintas */
        .equ    GH_V96_ST1,     0x00ff77f0  /* V96: long destino do ultimo write P1   */
        .equ    GH_V96_ST1N,    0x00ff77f4  /*      n daquele write                   */
        .equ    GH_V96_ST1V,    0x00ff77f5  /*      0xA5 = o destino ainda vale       */
        .equ    GH_V96_SKIPS,   0x00ff77f6  /*      word: blocos pulados na fase      */
        .equ    GH_V96_ST2,     0x00ff77f8  /*      idem, bloco do P2                 */
        .equ    GH_V96_ST2N,    0x00ff77fc
        .equ    GH_V96_ST2V,    0x00ff77fd
        .equ    GH_V96_COLL,    0x00ff77fe  /*      word: espelho de GH_V40_COLL      */
/* "esta linha e nossa" mora em UM BYTE POR SLOT, nao em bit de RAM: no 68000 a
   numeracao de bit de um operando de MEMORIA comeca no bit mais significativo e
   a de um registrador de dados comeca no menos significativo, entao BSET/BCLR
   em byte de RAM nao e interpretavel do mesmo jeito que os testes das mascaras
   (que ficam em registradores, onde a convengao e una).  As mascaras de linha
   nunca sao gravadas como bits: o GH_V38_MASK e so debug. */
        .equ    GH_V38_TAK,     0x00ff7f8c  /* 6 bytes: 0xFF = linha s e nossa  */
/* DBG e os contadores de diagnostico nao podem morar em 0xFF7F6D: isso cai
   dentro do GH_V38_TAK (seis bytes a partir de 0x6C) e o gravar o DBG apagava
   a marca do slot 1 - a linha AZUL ficava sem snapshot e nunca era devolvida. */
        .equ    GH_V38_DBG,     0x00ff7f92  /* byte: slots sem linha (0 = ok)   */
        .equ    GH_V38_C1,      0x00ff7f93  /* entradas que passaram no filtro  */
        .equ    GH_V38_C2,      0x00ff7f94  /* retangulos pedidos               */
        .equ    GH_V38_C3,      0x00ff7f95  /* retangulos aceitos pelo guarda   */
        .equ    GH_V38_SNAP,    0x00ff7f98  /* 6 x 2 words: canetas 0/1 originais*/
/* ONDE MORA (medido 30/11, sonda mame_v38_ramfree.lua = v51).  A V38 nasceu em
   0xFF7F60.. e isso QUEBRAVA O JOGO: com o menu de treino aberto (mesmo sem
   tocar em HITBOX) o jogo escreve em 0xFF7F40..7F -- 0x40..5F sao o
   FONT_WHITE_BACKUP do painel e 0x60..7F passam a ser usados quando o menu
   abre.  Como as caixas salvam ali o snapshot da paleta e o teto da fila, o
   caminho da sentinela corrompia os dados do menu e a luta resetava no
   fechamento (lut 000A -> 0000, sentinela A5 -> 00).  A sonda chumbou de 0x5A
   0xFF7F40..DF depois que a luta nasceu e vistoriou 11 fases (pe, golpes,
   especial, menu aberto, HUD-off, HIT-on, apos fechar, luta com HUD 0, ghost
   gravando, ghost reproduzindo, fim): 0x40..5F ruins ja no pe, 0x60..7F ruins
   so a partir de "menu-misc", e 0xFF7F80..DF com ZERO violacoes em todas.
   ENTAO O ESTADO INTEIRO DA V38 MORA EM 0xFF7F80..DB:
     80 MASK(long) 84 LINES(6) 8A BANK 8B EST 8C TAK(6) 92 DBG 93..95 C1..C3
     98 SNAP(24)   B0 LIM(long) B4 SAVE(long) B8 PLOW(word) BC YSAV(2x16)
   Nada acima de 0xDC: 0xE0..FF nao foram varridos. */
/* POOL DAS CAIXAS (V38) = registros 774..1023, o rabo da tabela.
   Primeiro foram para o pool BAIXO (0..351), "porque cabia".  Medido em v38l
   (mame_v38_all.lua BAIXOLST + diff de pixels ligado/desligado): la os
   retangulos SAO ESCRITOS e fechados, mas nascem ATRAS dos sprites - a maquina
   desenha a tabela em ordem de indice e os objetos do jogo moram em 423..620,
   entao indice baixo = por baixo do boneco.  Resultado: do vulnero de 68
   azulejos NENHUM pixel azul aparecia; do empurrao apareciam 87 dos 149 px (o
   pedaco fora do corpo) e do agarravel 137.  Caixa atras do personagem nao
   serve para nada (e o usuario usa a caixa justamente para ver o que encosta).
   MAPA (varredura 0..1023 dos dois bancos, 120 s de luta com projeteis, super,
   agarrao e HUD ligado): o banco A fica INTEIRO zerado na hora da cauda (o
   jogo monta em A e entrega em B - por isso DUMPA sai vazio e DUMPB cheio) e o
   banco B usa no maximo o registro 733 (maior indice visto = 733, que e o fim
   do painel; os sprites do jogo param em 620).  734..1023 = 290 registros
   livres SEMPRE.  Escolhemos 774..1023 (250) para deixar folga ate o teto
   historico do painel (GH_V37_LIMIT = registro 774): as caixas nunca tocam no
   painel e ficam POR CIMA de tudo. */
        .equ    GH_V38_LOW,     0x00701900  /* registro 800, banco A           */
        .equ    GH_V38_LOWB,    0x00709900  /* registro 800, banco B           */
        .equ    GH_V38_LOWM,    0x00702000  /* teto = fim do banco A           */
        .equ    GH_V38_LOWN,    224         /* registros no pool das caixas    */
        .equ    GH_V38_LIM,     0x00ff7fb0  /* long: teto corrente dos azulejos*/
        .equ    GH_V38_SAVE,    0x00ff7fb4  /* long: %a1 do jogo salvo         */
        .equ    GH_V38_PLOW,    0x00ff7fb8  /* word: rastro do pool baixo      */
/* V40o - SONDA DA FILA (0xff7fe0..0xff7fef: ninguem usa, conferido por grep).
   A tese do reset que o Massao ve (tela preta -> tela de boot da placa, com
   HITBOX ligada e HUD desligada, depois de bater um pouco no dummy) e que em
   quadro pesado o cursor da fila do PROPRIO jogo passa de GH_V38_LOW=0x701900,
   que e onde o nosso pool de caixas comeca: ai nossos tracos escrevem em cima
   dos objetos do jogo e sobra registro orfao.  COLL conta os quadros em que
   isso acontece; CMAX guarda o maior cursor visto na luta. */
        .equ    GH_V40_COLL,    0x00ff7fe0  /* long: quadros com cursor >= pool*/
        .equ    GH_V40_CMAX,    0x00ff7fe4  /* long: maior cursor da fila visto*/
        .equ    GH_V40_QPROBE,  1           /* 1 = medir sempre (2 instrucoes) */
/* V40o - MIGALHA DE PAO.  Um byte que marca em que ponto do nosso caminho o
   quadro estava.  Se o 68000 cair DENTRO do nosso codigo, o ultimo valor fica
   na RAM (o reset da placa nao zera a work RAM) e o Lua le depois.  Se o valor
   for 9 (saida completa), a queda nao foi dentro de nos: foi o jogo reagindo
   ao que escrevemos. */
        .equ    GH_V40_BREAD,   0x00ff7fe8
/* V40p - PILHA PRIVADA.  O hook roda dentro da montagem da fila, no ponto mais
   funda da pilha do jogo (durante golpe/super/agarrao a pilha do jogo ja esta
   cheia de camadas).  Nos empilhamos 64 bytes do movem + jsr da paleta (mais 64
   do movem dela) + os blocos de 16 bytes por lutador: somando, algo como 300 a
   400 bytes POR CIMA do que o jogo ja usou.  Se a pilha do jogo encostar na
   area de variaveis, o estrago e aleatorio e aparece "depois de bater um pouco
   no dummy, chega uma hora" - exatamente o sintoma 3.  Solucao: rodar o modulo
   inteiro numa pilha nossa, na RAM 0xFF7C00..0xFF7EF0 que nenhum codigo usa
   (conferido por grep: as flags vao de 0xFF7F06 a 0xFF7FF4 e a pilha nao
   encosta nelas).  O %sp do jogo fica guardado e e restaurado antes do RTS. */
        .equ    GH_V40_SVSP,    0x00ff7fec  /* long: %sp do jogo, salvo         */
        .equ    GH_V40_SMIN,    0x00ff7ff0  /* long: menor %sp visto na entrada */
        .equ    GH_V40_SUSE,    0x00ff7ff4  /* long: bytes usados da nossa pilha*/
        .equ    GH_V40_SSTK,    0x00ff7ef0  /* topo da pilha privada            */
        .equ    GH_V40_SBOT,    0x00ff7d80  /* fundo da pilha privada (368 B)   */
        .equ    GH_V40_PSTK,    1           /* 1 = usar pilha privada           */
        .equ    GH_V40_QGUARD,  0           /* 1 = nao desenhar se colidir     */
/* V40 - chave do ESPELHO.  A sonda v81 mediu o cursor do JOGO (salvo em
   GH_V38_SAVE) em 0x7016F0 com bit15 = 0 em 51/51 quadros: o jogo so escreve
   na janela 0x700000 (cps2.cpp:1280, m_objram[bank^0]) e nunca na 0x708000
   (cps2.cpp:1281, m_objram[bank^1]).  A cps2_objram_latch copia para exibicao
   no VBlank o banco do registro 0x8040e0 (cps2.cpp:1071/1291), entao o banco
   B so importa se o JOGO virar a chave.  MIR=2 e o comportamento da V39
   (escreve nos dois, 8 palavras por azulejo); 0 = so banco A; 1 = so banco B.
   %a1 continua sendo o cursor LOGICO em todo caso (PLOW e o guarda do teto
   continuam medindo por ele), entao trocar o MIR nao desloca nada. */
/* V40 - padrao 0 = so o banco A.  A sonda v81 mediu o cursor de escrita do JOGO
   em 0x7016F0 (janela 0x700000) com bit15=0 em 51/51 quadros e a v82 confirmou
   visual idêntico (R=120 G=512 B=630 A=1728 em 24/24 snapshots) escrevendo num
   banco so.  2 = comportamento da V39 (dois bancos, ~5 quadros a mais de pulo). */
        .ifndef GH_V40_MIR
        .equ    GH_V40_MIR,     0
        .endif
/* V40 - GH_V40_ODD: 1 = desenhar as caixas so nos quadros PARES do contador de
   VBlank (0xFF801C, incrementado no cps2_objram_latch, cps2.cpp:1761/1291).
   Motivo: o pool 0x701900..0x701FFF fica DEPOIS de OBJ_END, entao o
   clear_overlay_tail do jogo nunca o alcanga e o que foi escrito ali continua
   valido no quadro seguinte.  Se a hipotese estiver certa, as caixas ficam na
   tela em todos os quadros custando metade.  0 = desenhar todo quadro (V39).

   V40m - NAO LIGAR.  Medido com o cinto e suspensao no lugar, com HUD ligado e
   HITBOX DESLIGADO (fase 10), o chip com ODD=1 congelou a partida
   (tick_parou_ha=579) e o mesmo chip com ODD=0 ficou vivo.  Além disso o
   contador do rastro do painel (PREV) sai 144 com ODD=1 contra 113 com ODD=0:
   pular o redesenho desalinha a contabilidade da fila, e a fila desalinhada e
   justamente o que escreve na tabela de vetores.  A hipotese de que o pool
   0x701900+ continua valendo entre quadros ate parece verdade no print, mas a
   contagem de registros que a envolve nao e idempotente.  So voltar a
   experimentar isso com a fila inteira recontada a cada quadro pulado. */
        .equ    GH_V40_ODD,     0
        .equ    GH_V40_TICK,    0x00ff801c  /* long: VBlanks desde o reset      */
/* V40 - PROF=1 conta, em RAM livre, quantas vezes a rotina das caixas foi
   chamada por quadro e quantos azulejos foram escritos.  Serve para saber se o
   caminho do painel (patch 19) desenha as caixas DUAS vezes por quadro, o que
   explicaria 11 (+15) ser maior que 10 (+4) + 01 (+6).  0 = sem contadores. */
        .equ    GH_V40_PROF,    0
        .equ    GH_V40_CALLS,   0x00ff7fac  /* long: entradas em gh_v37_boxes   */
        .equ    GH_V40_TILES,   0x00ff7fa8  /* long: azulejos escritos          */
/* V40c - GH_V40_BLK: quantos AZULEJOS DE LINHA cabem num UNICO registro.
   A CPS-2 tem SPRITE BLOCADO: se o byte alto do attr != 0, o registro vale
   nx = ((attr>>8)&0xF)+1 colunas por ny = ((attr>>12)&0xF)+1 linhas de blocos
   de 16 px, e os azulejos sao code+nxs (com o nibble baixo voltando dentro do
   grupo de 16) e +0x10*nys  -- cps2.cpp:905-975.  O painel ja usa (0x0109 =
   nx2 ny1, 0x1109 = nx2 ny2), entao o mecanismo esta provado AQUI.  Cada
   registro a menos e ~176 ciclos de 68000 economizados.  BLK=4 = uma borda de
   64 px num registro so.  A condicao e que code+1..code+3 (H) e code+0x10..
   (V) sejam A MESMA linha: so a medicao na tela confirma (canetas verde/azul
   do mame_v40_delta tem que continuar com os MESMOS valores de BLK=1). */
        .ifndef GH_V40_BLK
        .equ    GH_V40_BLK,     1
        .endif
/* V40k - GH_V40_LEAN: 1 = laco MAGRO nas linhas das caixas.  Cada azulejo
   pagava ~106 ciclos: dentro do laco ia reconstruindo o par (code,attr) - que e
   CONSTANTE na linha inteira - refazendo o long de coordenada e conferindo o
   teto lido da RAM.  O par constante vai para %d5 uma vez ((code<<16)|attr; o
   word de BAIXO continua sendo o attr, entao o rabo, que ainda usa WREC, funciona
   sem mudanca nenhuma), a coordenada vai para %d7 e soma 16 por passo, e o teto
   passa a ser imediato.  O numero de azulejos inteiros sai de (R-x+1)>>4, que e
   exatamente a condicao do laco velho (x+15 <= R), e o dbra substitui o
   teste+salto por azulejo.  ~58 ciclos por azulejo. So com GH_V40_MIR==0, porque
   com espelho o caminho e .v37_put, que grava nos dois bancos. */
/* V40n - GH_V40_TSWEEP: 1 = o painel volta a ser VARRIDO INTEIRO (179
   registros) antes de desenhar, como era na V39, em vez de limpar apenas ate o
   rastro do quadro anterior (PREV).  Motivo medido: com HUD desligado no meio
   da luta, a variante de rastro deixou 700-860 pixels diferentes da V39 no
   retangulo do painel em QUADRO IGUAL, e mudava 99-694 pixels entre quadros
   consecutivos (a V39, 0-140): sobra de azulejo velho = 'sombra do menu
   piscando' e 'HUD piscando' relatados pelo usuario.  O laco novo usa
   move.l com auto-incremento e um so DBRA, sem cmpa por registro, sem
   espelho de banco (MIR=0) e sem leitura do rastro: ~50 ciclos por registro
   contra ~72 do laco de rastro e contra ~124 da V39 com dois bancos. */
        .ifndef GH_V40_TSWEEP_UNUSED
        .equ    GH_V40_TSWEEP,  1
        .endif
        .ifndef GH_V40_LEAN
        .equ    GH_V40_LEAN,    0
        .endif
/* V40d - ATTRIBUICAO DE CUSTO em tempo de execucao (sem recompilar): dois
   bytes que a sonda pode piar.  NAO sao knob de entrega - ficam 0 sempre,
   porque o modulo os zera na 1a passada (a RAM sobe 0xFF no boot).
   GH_V40_SKIP_PAL: 1 = pula .v38_pal (a varredura de paleta que so roda com
   HITBOX ligada).  GH_V40_SKIP_DRAW: 1 = pula GEOMETRIA + ESCRITA das caixas
   e sai pela mesma saida do ODD (.v37_saida_keep), que nao redesenha nada e
   devolve o cursor do jogo.  Comparando as fases 01 / 011 / 0101 com 00 e
   11 / 111 / 1101 com 10 descobrimos ONDE esta o tempo que falta. */
        .equ    GH_V40_SKIP_PAL,  0x00ff7f3c
        .equ    GH_V40_SKIP_DRAW, 0x00ff7f3d
        .equ    GH_V40_NOST,    0x00ff7f3e  /* V40f: 1 = desliga o CARIMBO      */
/* GH_V40_SHA: sombra do carimbo - 16 slots de 16 bytes em 0xFF8100..0xFF81FF e
   o byte de slot em 0xFF8200.  Os blocos foram varridos por 1500 quadros de luta
   com a sonda mame_v40_freeram.lua: nem o jogo nem nossos modulos os tocam, e
   gravam/degravam (RAM de verdade).  Formato de cada slot:
     +4 W   +6 H   +8 attr   +10 nrec   +12 start do retangulo no pool */
/* V40q - A SOMBRA SAI DO RAM DO JOGO.  Ela morava em 0xFF8100..0xFF81FF com o
   slot em 0xFF8200 e os contadores em 0xFF8210: area que o jogo usa (o nosso
   proprio aviso da V40f ja dizia que 0xFF8220 nao era livre: o jogo zerava a
   a area).  Escrever ai por cima do buffer de paleta/estado do jogo explica o
   area).  Escrever por cima do buffer de paleta/estado do jogo explica o
   escurecimento progressivo da tela, que continua depois de desligar tudo, e a
   queda aleatoria batendo no dummy.  Agora: sombra em 0xFF7C00..0xFF7CFF, slot
   0xFF7D00, contadores 0xFF7D08, pilha privada 0xFF7D80..0xFF7EF0.  Tudo na
   pagina 0xFF7xxx, que e RAM mapeada e onde nenhum codigo do jogo encosta. */
       .equ    GH_V40_SHA,     0x00ff7c00
       .equ    GH_V40_SLOT,    0x00ff7d00
       .equ    GH_V40_CNT,     0x00ff7d08  /* V40f: w+0 hit w+2 full w+4 miss  */
/* V83 - SONDA DE ATRIBUICAO.  O SKIP_DRAW antigo pulava GEOMETRIA e ESCRITA
   juntas (por isso a fase 11 caia de 51 para 44 e nao sabiamos qual das duas
   come os +7).  GH_V83_NOWRITE (0xFF7D10, janela livre em docs/ARQUITETURA.md:86)
   faz WREC avancar o cursor e contar o registro SEM gravar os dois longs:
   geometria, passadas, paleta, sombra e cauda seguem rodando identicos.  A
   diferenca de MED entre knob 0 e 1 e o preco exclusivo da escrita.
   GH_V83_PROBE=0 compila exatamente o macro da entrega (chip identico). */
        .ifndef GH_V83_PROBE
        .equ    GH_V83_PROBE,   0
        .endif
        .equ    GH_V83_NOWRITE, 0x00ff7d10
        .equ    GH_V38_YSAV,    0x00ff7fbc  /* 2x16 B: trava da caixa amarela   */
        .equ    GH_V38_YTMR,    0            /* +0 byte: quadros que restam     */
        .equ    GH_V38_YHVAL,   4            /* +4..+A hval,vval,hrad,vrad      */
/* =====================================================================
   V86 - CACHE DE GEOMETRIA POR POSE, POR LUTADOR.

   Medido (docs/V81..V85): o preco da escrita de um registro e zero e o
   numero de azulejos tambem; o que come quadro e a ARITMETICA antes da
   escrita -- as 5 passadas por lutador, a indirecao nas tabelas de
   hit/hurt da ROM do personagem, o clamp e a montagem de nx/ny.
   Entao: se a POSE do lutador nao mudou desde o quadro anterior, ninguem
   recalcula nada -- copiamos os registros ja resolvidos do quadro anterior
   para a fila, num laco de poucas instrucoes por registro, e seguimos
   EMITINDO TUDO todo quadro (regra da V40m: o que nao e escrito naquela
   tela nao existe; foi isso que deu flicker).

   Chave = o que a geometria le, nada alem disso (marcar POR ENTRADA
   piorou: GH_V46_STAMP mediu 53 contra 51).  Sete longs:
     K0 anim (0x1a)  K1 hbox (0x34)  K2..K4 RAM do agarrao (0x64,0x68,0x6c)
     K5 (amarela_viva<<16)|(flip<<8)|modo   K6 porteiros (0x143,0x181,0x1a1,0x1bf)
   Os parametros das caixas (vx,vy,rx,ry,"longe") e os ids do frame dependem
   SO de K0/K1 (dado da ROM do personagem apontado pelo script de animacao),
   entao estao cobertos; a pagina de paleta de cada slot e FIXA desde a
   V38.1 (GH_V38_FIXO) e o cache e refeito quando ela muda.

   POSICAO: posx/base_y NAO entram na chave -- viram um DELTA.  Enquanto o
   clamp nao mexe em nada (toda caixa inteira na tela) um retangulo
   transladado tem o MESMO w/h, o MESMO numero de registros e os mesmos
   x/y transladados, entao o cache vale para qualquer posicao desde que
   (a) no quadro gravado nenhum retangulo foi clampado ou rejeitado e
   (b) com o deslocamento de agora a caixa continua dentro da tela.  E o
   que faz o cache valer no pulo e no andar, nao so no parado.  O
   empacotamento (dx<<16)|dy e exato: obj_y mora no word de baixo e nunca
   transborda (0..0x21FF), entao carry nenhum contamina o x.  Fora dessas
   condicoes cai no caminho cheio, que refaz e re-assina o bloco.
   ===================================================================== */
        .ifndef GH_V86_CACHE
        .equ    GH_V86_CACHE,   1           /* KNOB DE COMPILACAO: 0 = chip igual a V83 */
        .endif
/* A dica da rodada: knob de EXECUCAO em RAM nao presta porque o jogo limpa a
   pagina na abertura do round (e o oraculo teria de reafirmar a cada 15 quadros,
   brigando com isso).  Cache entao e DECISAO DE COMPILACAO, igual a GH_V49_PG e
   GH_V40_BLK: `bash tools/v86_build.sh 1 saida` liga, default 0 no fonte =>
   `bash tools/v49_build.sh 0 out 1 1 0` continua reproduzindo D5AF5DF5 e o
   oraculo mede DOIS CHIPS FIXOS, sem poke e sem corrida de flag. */
/* JANELA DO CACHE: 0xFF7100..0xFF775F.  Censo V86 (reversal_impl/
   mame_v86_ramscan.lua, chip entregue, HUD+HITBOX ligados, luta real) na
   janela 0xFF7000..0xFF7800; a sonda historica (mame_ram_free_scan.lua,
   0xFF7800..0xFF7FFF) ja tinha declarado limpo ate 0xFF7F7F.  Os nossos
   modulos comecam em 0xFF7927 (rev_engine), entao nada colide aqui. */
        .equ    GH_V86_RAM,     0x00ff7100  /* bloco do P1 (o do P2 vem depois)    */
        .equ    GH_V86_NREC,    104          /* registros por bloco (pior caso 98)  */
/* Layout do cabecalho.  Com GH_V88_KEY=0 e o da V86 (28 B de chave), que
   reproduz o chip entregue; com 1 e o da chave crua (32 B de chave, campos de
   1 byte, saida antecipada) -- docs/V88_CAIXAS_ZERO.md. */
        .ifndef GH_V93_FORCE
        .equ    GH_V93_FORCE,   0           /* V93: conferencia nunca refaz     */
        .endif
        .ifndef GH_V93_OFF
        .equ    GH_V93_OFF,     0           /* V93: registros fora da tela       */
        .endif
        .ifndef GH_V96_ZD2
        .equ    GH_V96_ZD2,     0           /* V96: pula a copia com prova        */
        .endif
        .ifndef GH_V95_PALDIV
        .equ    GH_V95_PALDIV,  2           /* V95: repinta a paleta 1 em N      */
        .endif
        .ifndef GH_V94_SLIM
        .equ    GH_V94_SLIM,    0           /* V94: copia so da coordenada       */
        .endif
        .ifndef GH_V94_ZD
        .equ    GH_V94_ZD,      0           /* V94: delta zero pula a copia      */
        .endif
        .ifndef GH_V93_HALFSH
        .equ    GH_V93_HALFSH,  0           /* V93: 0=tudo 1=metade 6=zero       */
        .endif
        .ifndef GH_V100_SK234
        .equ    GH_V100_SK234, 0
        .endif
        .ifndef GH_V100_P
        .equ    GH_V100_P, 0
        .endif
        .ifndef GH_V100_PROBE
        .equ    GH_V100_PROBE, 0
        .equ    GH_V100_PS,     1           /* GH_V100_PSFIX KNOB: 1 = carimbo por passada */
        .equ    GH_V100_RAM,    0x00ff7100  /* base v2 == base historica; P2 = +GH_V86_BLK */
        .equ    GH_V100_STAMP,  8           /* v2: 10 longs unicos K0..K4,FL,PU,MO,AM,K6   */
        .equ    GH_V100_CNTS1,  48          /* 5 bytes: registros por passada              */
        .equ    GH_V100_BBOX1,  52
        .equ    GH_V100_CNT1,   60
        .equ    GH_V100_FLAG1,  62
        .equ    GH_V100_HDR,    64          /* registros comecam aqui (cap 102)            */
        .equ    GH_V100_NREC,   102
        .equ    GH_V100_KB15,   0x00ff7bc0  /* 4 longs: mascaras de K5 (FL,PU,MO,AM)       */
        .equ    GH_V100_ABLRAM, 0x00ff7bdc  /* sonda: mascara de passadas a ablar */
        .equ    GH_V100_ABL,      0           /* sonda build: ablar passadas        */
        .equ    GH_V100_ZCP,      0           /* sonda: copia so K registros no exato */
        .equ    GH_V100_DEADRAM, 0x00ff7be0  /* sonda: 1=fora corpo 2=fora cauda 3=fora um */
        .equ    GH_V100_DEADK,    0           /* sonda build: joystick DEAD ativo   */
        .equ    GH_V100_NOUM,    0           /* sonda build: pula os dois jsr um   */
        .equ    GH_V102_FP1,    0x00ff7dc0  /* V102: P1 {animptr,posx,posy,flip,  */
        .equ    GH_V102_FP2,    0x00ff7de8  /* V102: P2 idem (FP1 usa +24)       */
        .equ    GH_V102_PEND,   0x00ff7be4  /* V102: fim do pool no ultimo draw   */
        .equ    GH_V102_OK,     0x00ff7bea
.equ    GH_V102_PALCNT, 0x00ff7be8  /* V102: heartbeat da paleta (byte)   */
        .equ    GH_V102_FAST,   1           /* sonda build: quadro rapido         */
        .equ    GH_V100_NOTAIL,  0           /* sonda build: pula saida_draw       */
        .equ    GH_V100_SCR,    0x00ff7800  /* 768B: segmentos a preservar no parcial      */
        .equ    GH_V100_OFFS,   0x00ff7b00  /* 6 longs de prefixo + variaveis do emit      */
        .equ    GH_V100_DX,     0x00ff7b18
        .equ    GH_V100_DY,     0x00ff7b1c
        .equ    GH_V100_DLT,    0x00ff7b20
        .equ    GH_V100_EMASK,  0x00ff7b24
        .equ    GH_V100_SCRP,   0x00ff7b28
        .equ    GH_V100_MSAV,   0x00ff7b2c
        .equ    GH_V100_PFX,    0x00ff7b30
        .equ    GH_V100_MARK,   0x00ff7b34  /* word 0x7fff = rebuild cheio (sem uniao)     */
        .equ    GH_V100_PART1,  0x00ff7b40  /* sondas: parciais/cheios por lutador         */
        .equ    GH_V100_PART2,  0x00ff7b44
        .equ    GH_V100_FULL1,  0x00ff7b48
        .equ    GH_V100_FULL2,  0x00ff7b4c
        .equ    GH_V100_FLD,    0x00ff7b50  /* sonda: vetor de campos que divergiram */
        .equ    GH_V100_HIS,    0x00ff7b60  /* 12 longs: diffs por campo + m31/outros */
        .equ    GH_V100_MD,    0x00ff77f0
        .equ    GH_V100_MFR,   0x00ff77f2
        .equ    GH_V100_PP,    0x00ff77f4
        .equ    GH_V100_SNAP,  0x00ff77fa
        .endif
        .ifndef GH_V99_SKIP
        .equ    GH_V99_SKIP,    0
        .endif
        .ifndef GH_V99_INLINE
        .equ    GH_V99_INLINE, 0
        .endif
        .ifndef GH_V98_UNRL
        .equ    GH_V98_UNRL,   0
        .endif
        .ifndef GH_V97_FMISS
        .equ    GH_V97_FMISS,   0
        .endif
        .ifndef GH_V88_KEY
        .equ    GH_V88_KEY,     0
        .endif
        .ifndef GH_V92_MEMO
        .equ    GH_V92_MEMO,    0           /* V92: memo {ptr -> ids} na chave     */
        .endif
        .ifndef GH_V92_HIT
        .equ    GH_V92_HIT,     0           /* V92: sonda, faz a chave e NAO refaz */
        .endif
        .ifndef GH_V92_RAW
        .equ    GH_V92_RAW,     0           /* V92: chave sem correntes de shift   */
        .endif
        .equ    GH_V92_MEMO_BASE, 0x00ff7960  /* 8 entradas x 16 B (vao livre)     */
        .equ    GH_V92_MARK,  0x0000A923    /* sentinela de entrada valida        */
        .equ    GH_V86_X0,      0           /* long: posx de tela gravado          */
        .equ    GH_V86_Y0,      4           /* long: base_y gravado                */
        .equ    GH_V86_KEY,     8           /* a chave comeca no mesmo lugar        */
        .if     GH_V88_KEY
        .equ    GH_V86_RNG,     44          /* 4 longs: dxlo spanx dylo spany      */
        .equ    GH_V86_CNT,     60          /* word: registros gravados (0 = vazio)*/
        .equ    GH_V86_FLAG,    62          /* word: 0xA500 = pode deslocar        */
        .equ    GH_V86_YPTR,    64          /* long: endereco da trava do lutador  */
        .equ    GH_V86_HDR,     68
        .else
        .equ    GH_V86_BBOX,    36
        .equ    GH_V86_CNT,     44
        .equ    GH_V86_FLAG,    46
        .equ    GH_V86_HDR,     48
        .endif
        .equ    GH_V86_BLK,     GH_V86_HDR+GH_V86_NREC*8   /* 880 (V86) / 884 (V88) */
/* apoio (0xFF7D28..0xFF7D7F, censo V86 limpo): */
        .equ    GH_V86_KBUF,    0x00ff7d28  /* 9 longs: posx, base_y, K0..K6       */
/* O KBUF repete a ordem dos primeiros 9 longs do bloco (posx, base_y, K0..K6):
   guardar e copiar 9 longs retos, e a comparacao da chave sao 7 voltas do
   MESMO offset (+8) nos dois lados. */
        .equ    GH_V86_BB,      0x00ff7d4c  /* 4 words do bbox + sujo + ativo      */
        .equ    GH_V86_DIRTY,   16
        .equ    GH_V86_ACT,     17
        .equ    GH_V86_STAT,    0x00ff7d60  /* 6 longs: hit exato, hit desloca,
                                               miss, maior nrec, overflow, quadros */
        .equ    GH_V86_CURBLK,    0x00ff7d78  /* long: base do bloco em andamento;
                                               %a2 vira o cursor do espelho       */
/* Flag efetiva: o cache so faz sentido no caminho das arestas assadas, que
   escreve num banco so (o mesmo contrato do WREC da entrega).  Com MIR != 0
   volta o desenho velho dos dois bancos e o cache fica de fora. */
        .if     GH_V86_CACHE != 0 && GH_V40_MIR == 0 && GH_V46_BAKED != 0
        .equ    GH_V86_OK,      1
        .else
        .equ    GH_V86_OK,      0
        .endif
/* =====================================================================
   V88 - INSTRUMENTOS DE ATRIBUICAO (default 0 => chip identico ao da V86/V87).

   GH_V88_SPIN: N iteracoes de um `dbra` (~6 ciclos cada) na entrada do modulo,
   DEPOIS dos tres gates e ANTES do teste de SKIP_DRAW.  Serve para converter
   "quadro do MED" em ciclos: com o desenho ablado (fase 0101 = 41) o numero de
   iteracoes que leva o MED a 42 e o orcamento que sobra naquele ponto do
   quadro.  Nao e para dentro do kit.

   GH_V88_DIAG: mascara de ablacoes dentro do caminho quente do cache.
     1 = roda o laco de copia SEM escrever (%a1 e %a0 avancam igual; o pool
         guarda os registros do quadro anterior, entao `rec` nao cai e as
         caixas continuam visiveis, so ficam uma quadro atras na posicao)
     2 = pula a construcao da chave e a comparacao: assume ACERTO com delta 0
     4 = mantem chave e comparacao, mas copia sem somar o delta
   Com 0 o texto montado e byte a byte o do chip combinado.
   ===================================================================== */
        .ifndef GH_V88_SPIN
        .equ    GH_V88_SPIN,    0
        .endif
        .ifndef GH_V88_DIAG
        .equ    GH_V88_DIAG,    0
        .endif
/* =====================================================================
   V88 - CHAVE CRUA DAS CAIXAS (GH_V88_KEY).

   Atribuicao medida (docs/V88_CAIXAS_ZERO.md): com o cache de pose ligado, o
   +1 que sobra na fase 0100 NAO esta na copia nem na escrita -- esta na
   CONSTRUCAO DA CHAVE.  A chave da V86 le cinco BYTES do frame de animacao
   (ROM) e empacota cada campo com `lsl.l #8` antes de guardar nove longs no
   KBUF e comparar sete.  A chave crua faz o contrario: compara campo por campo
   direto contra o bloco, com saida antecipada, e le o frame de animacao em
   DOIS LONGS (8..B e C..F) em vez de cinco bytes + sete instrucoes de
   empacotamento.  Nada e empacotado, nada e guardado em espelho: o que sobra
   no KBUF sao os tres campos que o resto do modulo ja consumia (posx, base_y,
   campo 0x64/0x68 e o bit da amarela).

   Layout novo do cabecalho (so com o knob ligado; com 0 fica o da V86 e o chip
   reproduz o da entrega): chave em 8..39 (32 B), bbox 40..47, nrec 48,
   assinatura 50, HDR 52 => BLK 884, dois blocos 0xFF7100..0xFF77EB (dentro da
   janela censurada limpa, abaixo do 0xFF7800 que e do HUD da V87).
     +0  long   0x34(%a6)  tabelas de caixa do personagem
     +4  long   0x64(%a6)  alcance horizontal do agarrao (viva/morta)
     +8  long   0x68(%a6)  alcance vertical do agarrao
     +12 long   0x6c(%a6)  raio do agarravel
     +16 long   anim+8     ids vulnero x2 + golpe + byte vizinho
     +20 long   anim+0C    id do golpe + empurrao + dois vizinhos
     +24 byte   0x03       modo
     +25 byte   0x12       flip_x
     +26 byte   0x143      porteiro do agarravel
     +27 byte   0x181      no ar
     +28 byte   0x1a1      porteiro
     +29 byte   0x1bf      porteiro
     +30 byte   amarela viva (0/1)
   Vizinhos de anim+8/+0C que a geometria nao le entram na chave: isso pode
   custar acerto (medido pelo contador de misses), mas nunca caixa errada.
   ===================================================================== */
/* Linhas proibidas para as caixas: usadas pelo NOSSO painel/HUD (0 medidor,
   7 cronometro, 8 texto, 9 preto do painel, 12/13/14 bolinhas, 21 branco) e
   as que os personagens deste jogo ocupam (6,10,11,13,16,25,26,27,28,30 -
   medido em 4 pares de lutadores).  A ordem e preferencia: o vermelho (o que
   o usuario mais usa) pega a primeira livre. */
        .equ    GH_V38_NSL,     6           /* slots de cor                     */



        .equ    GH_V38_OB1A,    0x00700d28  /* banco A, registro 421            */
        .equ    GH_V38_OB1B,    0x00708d28  /* banco B, registro 421            */
        .equ    GH_V38_N1,      200         /* registros 421..620               */
        .equ    GH_V38_OB2A,    0x00701830  /* banco A, registro 774            */
        .equ    GH_V38_OB2B,    0x00709830  /* banco B, registro 774            */
        .equ    GH_V38_N2,      26          /* registros 774..799               */
        .equ    GH_V38_CAD,     1           /* varre a cada N quadros           */
/* Cores por slot (na ordem dos slots).  A caneta CPS-2 e 0xI-R-G-B: o nibble
   15-12 e INTENSIDADE (F = maxima; com 0 a caneta sai apagada) e os tres
   nibbles seguintes sao VERMELHO (11-8), VERDE (7-4) e AZUL (3-0) -- MAME
   cps1_v.cpp:2632 `r = (palette >> 8) & 0xf; g = >> 4; b = & 0xf`.
   V38.2: aqui estava a inversao VERMELHO/AZUL que a rodada inteira perseguiu.
   Com 0xI-R-G-B, o valor que escreviamos para "vermelho" (0xf00f) tem R=0 e
   B=F, ou seja, e AZUL; e o "azul" (0xff00) e VERMELHO.  Verde, branco e
   quase-preto sao simetricos, por isso apareciam certos. */
        .equ    GH_V38_C_REDD,  0x0000ff00  /* 0 golpe: vermelho (R no nibble 8) */
        .equ    GH_V38_C_BLUED, 0x0000f00f  /* 1 vulnero: azul   (B no nibble 0) */
        .equ    GH_V38_C_GREND, 0x0000f0f0  /* 2 empurrao: verde                */
        .equ    GH_V38_C_WHITD, 0x0000ffff  /* 3 agarravel no chao: branco      */
        .equ    GH_V38_C_DARKD, 0x0000f222  /* 4 agarravel no ar: quase preto   */
        .equ    GH_V38_C_YELWD, 0x0000fff0  /* 5 alcance do agarrao: amarelo    */

        .align  2
gh_v37_boxes_v37:
        .if GH_V40_PROF
        addq.l  #1,GH_V40_CALLS             /* perfil: entradas por quadro      */
        .endif
/* Entrada: %a1 = primeiro registro livre da fila, cauda ainda nao limpa.
   Saida: %a1 avancado pelo nosso ultimo traco (o clear cuida do resto).
   %a1 nao esta no movem de proposito: ele e o nosso cursor. */
        movem.l %d0-%d7/%a0/%a2-%a6,-(%sp)
/* V40o - sonda da fila do JOGO.  Roda em TODO quadro, com HITBOX ligada ou
   nao, porque a pergunta e quanto a fila do jogo cresce sozinha.  Se %a1 (o
   primeiro registro livre) ja passou de GH_V38_LOW, o nosso pool esta em cima
   do que o jogo escreveu: ai sobra registro ortao e o 68000 pode cair. */
        .if GH_V40_QPROBE
        move.l  %a1,%d0
        sub.l   #GH_V38_LOW,%d0
        bcs.s   .v40o_below
        addq.l  #1,GH_V40_COLL
.v40o_below:
        cmp.l   GH_V40_CMAX,%a1
        bls.s   .v40o_med
        move.l  %a1,GH_V40_CMAX
.v40o_med:
        .endif
/* V40p: medimos a pilha do jogo SEMPRE na entrada (antes de trocar) e depois
   passamos a usar a nossa.  SMIN e o menor %sp que o jogo teve quando nos
   chamou: se ele for perto do fundo da area de variaveis, a tese acima esta
   confirmada com numero. */
        .if GH_V40_PSTK
        move.l  %sp,GH_V40_SVSP
        cmp.l   GH_V40_SMIN,%sp
        bge.s   .v40p_min
        move.l  %sp,GH_V40_SMIN
.v40p_min:
        move.l  #GH_V40_SSTK,%sp
        .endif
        move.b  #1,GH_V40_BREAD             /* entramos na cauda da fila         */
        cmpi.b  #0xa5,GH_V37_SENT           /* GH_V96_ZD2_SENT: seed mais longo   */
        .if     GH_V96_ZD2
        beq.w   .v37_vivo
        .else
        .if     GH_V100_PROBE
        beq.w   .v37_vivo
        .else
        beq.s   .v37_vivo
        .endif
        .endif
        move.b  #0xa5,GH_V37_SENT           /* 1a passada desde o reset       */
        clr.b   GH_V37_HIT_ON               /* a RAM sobe 0xFF: comeca OFF     */
        .if GH_V40_PSTK
        move.l  #-1,GH_V40_SMIN             /* menor %sp: comeca em 0xFFFFFFFF  */
        .endif
        clr.b   GH_V40_SKIP_PAL             /* V40d: knobs de leitura ficam 0   */
        clr.b   GH_V40_SKIP_DRAW            /* idem                             */
        .if GH_V83_PROBE
        clr.b   GH_V83_NOWRITE              /* V83: a RAM sobe 0xFF: tem de zerar */
        .endif
        clr.w   GH_V38_PLOW                 /* idem: sem rastro no pool baixo   */
        .if     GH_V96_ZD2
        clr.l   GH_V96_ST1                  /* V96: nenhum destino vale ainda      */
        clr.l   GH_V96_ST2
        move.b  #0,GH_V96_ST1V
        move.b  #0,GH_V96_ST2V
        clr.w   GH_V96_SKIPS
        move.w  GH_V40_COLL,GH_V96_COLL
        .endif

        .if     GH_V100_PROBE
        clr.b   GH_V100_MD
        clr.w   GH_V100_MFR
        clr.l   GH_V100_PP
        clr.w   GH_V100_PP+4
        .endif
        .if     GH_V95_PALDIV
        move.b  #1,GH_V95_PALCNT            /* V95: 1o quadro chama na hora     */
        .endif

        move.b  #1,GH_V40_NOST            /* V40f: carimbo DESLIGADO: nunca   */
                                           /* acerta com o dummy animado e so    */
                                           /* gasta testes; knob liga p/ medir   */
       clr.b   GH_V40_SLOT                 /* idem                             */
       clr.l   GH_V40_CNT
       clr.l   GH_V40_CNT+4
       movea.l #GH_V40_SHA,%a0             /* V40f: nenhuma sombra vale ainda  */
       moveq   #15,%d7
.v40f_zero:
        clr.w   10(%a0)                     /* nrec=0 -> forca o caminho cheio  */
        adda.l  #16,%a0
        dbra    %d7,.v40f_zero
        move.l  #GH_V37_LIMIT,GH_V38_LIM    /* teto padrao ate a cauda decidir  */
        move.b  #179,GH_V37_PREV            /* 1o quadro: limpa a fila toda,   */
                                            /* igual ao comportamento antigo   */
        bra.w   .v37_saida_fim             /* NAO anota o rastro aqui: na 1a */
                                            /* passada o rastro tem de ficar  */
                                            /* no teto, senao o trim do quadro */
                                            /* seguinte deixaria lixo do boot  */
                                            /* desenhado (a RAM sobe 0xFF).    */
.v37_vivo:
        .if     GH_V102_FAST
/* V102 v4 - QUADRO RAPIDO SEM DESENHO.  Chaves iguais + blocos assinados +
   pool vivo (GH_V102_OK zerado por saida_off) => a fila do jogo e o espelho
   0x709900 continuam com as caixas do ultimo quadro rebuild: pula paleta,
   setup, conferencia, copia E desenho, saindo por saida_keep (PREV intocado).
   Ordem dos testes: posy primeiro (pulo muda posy todo quadro => miss em ~70
   ciclos), depois a chave de geometria do frame (long +8 e word +0C da tabela
   de animacao; respiracao troca de ponteiro sem trocar ids => hit).          */
        tst.b   GH_V37_HUDON                /* painel ligado: nunca congele */
        bne.w   .v102_normal
        tst.b   GH_V102_OK
        beq.w   .v102_normal
        movea.l #GH_V37_PL1,%a6
        move.w  0x000a(%a6),%d0
        cmp.w   GH_V102_FP1+12,%d0
        bne.w   .v102_normal
        move.l  0x001a(%a6),%a0
        move.l  0x0008(%a0),%d0
        cmp.l   GH_V102_FP1,%d0
        bne.w   .v102_normal
        move.w  0x000c(%a0),%d0
        cmp.w   GH_V102_FP1+4,%d0
        bne.w   .v102_normal
        move.w  0x0006(%a6),%d0
        cmp.w   GH_V102_FP1+8,%d0
        bne.w   .v102_normal
        move.b  0x0012(%a6),%d0
        cmp.b   GH_V102_FP1+16,%d0
        bne.w   .v102_normal
        move.b  0x0003(%a6),%d0
        cmp.b   GH_V102_FP1+20,%d0
        bne.w   .v102_normal
        movea.l #GH_V37_PL2,%a6
        move.w  0x000a(%a6),%d0
        cmp.w   GH_V102_FP2+12,%d0
        bne.w   .v102_normal
        move.l  0x001a(%a6),%a0
        move.l  0x0008(%a0),%d0
        cmp.l   GH_V102_FP2,%d0
        bne.w   .v102_normal
        move.w  0x000c(%a0),%d0
        cmp.w   GH_V102_FP2+4,%d0
        bne.w   .v102_normal
        move.w  0x0006(%a6),%d0
        cmp.w   GH_V102_FP2+8,%d0
        bne.w   .v102_normal
        move.b  0x0012(%a6),%d0
        cmp.b   GH_V102_FP2+16,%d0
        bne.w   .v102_normal
        move.b  0x0003(%a6),%d0
        cmp.b   GH_V102_FP2+20,%d0
        bne.w   .v102_normal
        move.l  GH_V40_COLL,%d0
        cmp.l   GH_V102_FP1+24,%d0
        bne.w   .v102_normal
        addq.l  #1,GH_V100_HIS+68           /* sonda: quadros rapidos             */

        move.b  #6,GH_V40_BREAD             /* "desenho do quadro" concluido      */
        bra.w   .v37_saida_keep
        .endif
.v102_normal:
.v40_pal_on:
        move.b  #2,GH_V40_BREAD             /* indo para a rotina de paleta      */
        .if     GH_V95_PALDIV
/* V95 - paleta periodica.  Os tres gates abaixo sao os MESMOS testados logo
   abaixo (.v40_pal_off): se qualquer um deles cair, a rotina precisa rodar
   AGORA porque e ela que devolve as canetas ao jogo.  Com os tres ligados e a
   paleta ja pintada (EST=1), o que .v38_pal faz e repintar o mesmo valor --
   entao podemos esperar N quadros sem mudar um pixel da tela. */
        tst.b   GH_V37_HIT_ON
        beq.s   .v95_palvai
        tst.b   MENU_OPEN
        bne.s   .v95_palvai
        cmpi.w  #0x000a,0x00ff8008
        bne.s   .v95_palvai
        tst.b   GH_V38_EST
        beq.s   .v95_palvai
        subq.b  #1,GH_V95_PALCNT
        bne.s   .v95_palomit
        move.b  #GH_V95_PALDIV,GH_V95_PALCNT
.v95_palvai:
        jsr     .v38_pal
.v95_palomit:
        .else
        jsr     .v38_pal
        .endif
        move.b  #3,GH_V40_BREAD             /* paleta devolveu OK                */
.v40_pal_off:
        tst.b   GH_V37_HIT_ON
        beq.w   .v37_saida_off              /* V40: apaga o rastro uma vez      */
        tst.b   MENU_OPEN
        bne.w   .v37_saida_off              /* menu aberto: nao polui a vista   */
        cmpi.w  #0x000a,0x00ff8008
        bne.w   .v37_saida_off              /* fora da luta: nao ha lutadores   */
        move.b  #4,GH_V40_BREAD             /* passou nos tres gates: vai desenhar*/
        .if     GH_V88_SPIN
/* V88 - calibragem de orcamento: queima GH_V88_SPIN*6 ciclos aqui, com o
   desenho ligado OU ablado (o knob roda antes do teste de SKIP_DRAW), para o
   oraculo dizer em quantos ciclos o MED vira 42. */
        move.l  #GH_V88_SPIN,%d3
.v88_spin:
        dbra    %d3,.v88_spin
        .endif
        tst.b   GH_V40_SKIP_DRAW            /* V40d: so paleta, sem desenhar    */
        bne.w   .v37_saida                   /* a1 AINDA e o cursor do jogo aqui */
        .if     GH_V100_DEADK
        tst.b   GH_V100_DEADRAM             /* sonda: corpo inteiro fora        */
        bne.w   .v37_saida
        .endif
                                            /* (o swap para o pool baixo vem     */
                                            /* depois), entao .v37_saida e a      */
                                            /* saida limpa; keep nao devolve a1 */
        .if GH_V40_ODD
/* V40k - ODD com cinto e suspensao.  Pular o redesenho so e seguro se o cursor
   salvo do ultimo quadro desenhado estiver DENTRO do pool: na primeira vez (ou
   depois de outro sistema mexer em GH_V38_SAVE) a .v37_saida_keep devolveria
   %a1=0 e o resto do HUD escreveria na tabela de vetores - o congelamento que a
   V40j deu no inicio da luta.  Comparacao em memoria, sem tocar registrador. */
        btst    #0,GH_V40_TICK              /* quadro impar?                    */
        beq.s   .v40k_odd_draw              /* par: desenha                     */
        cmpi.l  #0x00701368,GH_V38_SAVE      /* cursor salvo valido?             */
        bcs.s   .v40k_odd_draw
        cmpi.l  #0x00702000,GH_V38_SAVE
        bcc.s   .v40k_odd_draw
        bra.w   .v37_saida_keep
.v40k_odd_draw:
        .endif
/* V38 - as caixas nao competem mais com o painel: vao para o pool BAIXO da
   fila (ver GH_V38_LOW).  %a1 e o cursor do JOGO/painel deste quadro;guardamos
   e devolvemos na saida para o GH_V37_PREV continuar medindo so o painel.
   O espelho e o mesmo bloco de registros no outro banco (bit 0x8000). */
        move.l  %a1,GH_V38_SAVE
/* V40o - GUARDA DE COLISAO.  Com a fila do jogo ja dentro do nosso pool nao
   desenhamos NADA neste quadro e caimos na saida de HITBOX desligada, que
   apaga o rastro do quadro anterior (para nao deixar caixa ultima congelada
   na tela) e devolve %a1 intacto ao jogo.  Custo normal: duas instrucoes.
   Em quadro pesado o pior efeito e uma caixa a menos por um quadro, e nunca
   um reset. */
        .if GH_V40_QGUARD
        cmpa.l  #GH_V38_LOW,%a1
        bcc.w   .v37_saida_off
        .endif
        movea.l #GH_V38_LOW,%a1
        movea.l #GH_V38_LOWB,%a2
        move.l  #GH_V38_LOWM,GH_V38_LIM
        .if     GH_V96_ZD2
/* V96 - se o cursor do jogo entrou no nosso pool em algum quadro desde o ultimo
   teste, o conteudo de la nao e mais nosso: os dois blocos perdem a validade e
   o proximo quadro escreve tudo de novo.  `GH_V40_COLL` so cresce, entao basta
   comparar a palavra de baixo com o espelho. */
        move.w  GH_V40_COLL,%d0
        cmp.w   GH_V96_COLL,%d0
        beq.s   .v96_col_ok
        move.w  %d0,GH_V96_COLL
        move.b  #0,GH_V96_ST1V
        move.b  #0,GH_V96_ST2V
.v96_col_ok:
        .endif
        moveq   #0,%d4                      /* contador de registros           */
        clr.b   GH_V38_C1
        clr.b   GH_V38_C2
        clr.b   GH_V38_C3
/* V37c - ORDEM DE PRIORIDADE.  Com o painel do Boxer ligado sobram ~38
   registros (o painel come 113 dos 179) e as caixas dos dois lutadores nao
   cabem sempre.  Entao desenhamos por PASSADAS, cada uma com um tipo de caixa,
   na ordem do que o usuario precisa ver: 0 GOLPE (vermelho, o corte),
   1 VULNERO (azul, as tres), 2 EMPURRAO (verde), 3 AGARRAVEL (branco no chao,
   quase preto no ar), 4 ALCANCE DO AGARRAO (amarelo, so existe no quadro em que
   o jogo testa o agarrao).  O que nao couber sai inteiro, nunca pela metade
   (guarda atomico).  %a3 = numero da passada e NAO e tocado por .v37_lutador,
   .v37_rect, .v37_hline, .v37_vline nem .v37_put (so gh_v37_trim o usa, e ele
   salva/restaura no proprio movem); %a3 esta no movem da entrada.  %d0..%d7 SAO
   destruidos por .v37_rect, entao o contador das passadas mora no proprio %a3,
   que e o unico registrador que o desenho jura nao tocar. */
        movea.l #0,%a3                      /* passada corrente                 */
        clr.b   GH_V40_SLOT                 /* V40f: slot recomeca no quadro     */
        .if     GH_V86_OK
/* V86 - ordem POR LUTADOR (os sete retangulos do P1 e depois os do P2) em vez
   da intercalacao por passada.  Motivo: o cache guarda um stream continuo de
   registros por lutador, entao o que cada lutador desenha tem de sair junto na
   fila.  Isso nao sacrifica nada: com as arestas assadas um retangulo inteiro
   custa no maximo GH_V46_COST = 14 registros, 14 retangulos = 196, e o pool das
   caixas tem 224 (GH_V38_LOWN) -- ou seja, CABEM SEMPRE e a ordem das passadas
   deixou de decidir o que e cortado (decidia na epoca do azulejo por 16 px, em
   que as caixas custavam +128 registros).  O unico efeito visivel e a ordem de
   sobreposicao entre os tracos dos dois lutadores quando duas linhas se
   cruzam: o P1 passa a ficar por cima.  Medido na fase 01 (rec) e no print.
   Registradores: %a2 (base do cache) e %a6 (lutador) sao recarregados a cada
   chamada porque .v37_lutador nao e obrigada a preserva-los. */
        .if     GH_V100_PS
        .if     GH_V100_DEADK
        cmpi.b  #3,GH_V100_DEADRAM          /* sonda: sem um, com resto         */
        beq.w   .v100_umskip
        .endif
        .if     GH_V100_NOUM
        bra.w   .v100_noumfim
        .endif
        movea.l #GH_V100_RAM,%a2
        movea.l #GH_V37_PL1,%a6
        jsr     .v100_um
        movea.l #GH_V100_RAM+GH_V86_BLK,%a2
        movea.l #GH_V37_PL2,%a6
        jsr     .v100_um
.v100_noumfim:
        .if     GH_V102_FAST
        tst.b   GH_V37_HUDON              /* com painel o snapshot nao vale */
        bne.w   .v102_gwfim
        movea.l #GH_V37_PL1,%a6
        move.l  0x001a(%a6),%a0
        move.l  0x0008(%a0),GH_V102_FP1
        move.w  0x000c(%a0),GH_V102_FP1+4
        move.w  0x0006(%a6),GH_V102_FP1+8
        move.w  0x000a(%a6),GH_V102_FP1+12
        move.b  0x0012(%a6),GH_V102_FP1+16
        move.b  0x0003(%a6),GH_V102_FP1+20
        movea.l #GH_V37_PL2,%a6
        move.l  0x001a(%a6),%a0
        move.l  0x0008(%a0),GH_V102_FP2
        move.w  0x000c(%a0),GH_V102_FP2+4
        move.w  0x0006(%a6),GH_V102_FP2+8
        move.w  0x000a(%a6),GH_V102_FP2+12
        move.b  0x0012(%a6),GH_V102_FP2+16
        move.b  0x0003(%a6),GH_V102_FP2+20
        move.l  GH_V40_COLL,GH_V102_FP1+24
        move.l  GH_V40_COLL,GH_V102_FP2+24
        move.b  #1,GH_V102_OK
.v102_gwfim:
        move.b  #1,GH_V102_OK
        move.b  #64,GH_V102_PALCNT
        .endif
        .if     GH_V100_DEADK
        cmpi.b  #2,GH_V100_DEADRAM          /* sonda: cauda fora (DEAD=2)       */
        beq.w   .v37_saida
        .endif
        .if     GH_V100_NOTAIL
        bra.w   .v37_saida
        .endif
        bra.w   .v37_saida_draw
        .else
        movea.l #GH_V86_RAM,%a2
        movea.l #GH_V37_PL1,%a6
        jsr     .v86_um
        movea.l #GH_V86_RAM+GH_V86_BLK,%a2
        movea.l #GH_V37_PL2,%a6
        jsr     .v86_um
        .endif
        bra.w   .v37_saida_draw
        .else
.v37_passo:
        movea.l #GH_V37_PL1,%a6
        jsr     .v37_lutador
        movea.l #GH_V37_PL2,%a6
        jsr     .v37_lutador
/* Nao existe CMPI com registrador de endereco no 68000, e %d0..%d7 sao
   destruidos por .v37_rect: o contador passa por %d7 a cada volta e volta para
   %a3, que e o unico registrador que o desenho preserva. */
        move.l  %a3,%d7
        addq.l  #1,%d7
        movea.l %d7,%a3
        cmpi.l  #5,%d7
        bcs.s   .v37_passo
        .endif
.v37_saida_draw:
/* Rastro do pool baixo (para o trim do proximo quadro) e devolve o cursor. */
        move.b  #6,GH_V40_BREAD             /* desenho dos dois lutadores acabou  */
        .if GH_V40_PSTK
        move.l  %sp,%d0                     /* quanta pilha privada usamos        */
        sub.l   #GH_V40_SBOT,%d0
        move.l  %d0,GH_V40_SUSE
        .endif
        move.l  %a1,%d0
        sub.l   #GH_V38_LOW,%d0
        lsr.l   #3,%d0
        cmpi.l  #GH_V38_LOWN,%d0
        bls.s   .v37_plow_ok
        move.l  #GH_V38_LOWN,%d0
.v37_plow_ok:
/* V40 - SOBRA, NAO VARREDURA: limpa apenas os registros que o quadro ANTERIOR
   usou e este nao usou (old > new).  Em regime permanente old == new e o laco
   nem roda, entao o trabalho de apagar desaparece do orcamento do quadro. */
        move.w  GH_V38_PLOW,%d1             /* rastro do quadro anterior        */
        move.w  %d0,GH_V38_PLOW             /* novo rastro                      */
        cmp.w   %d0,%d1
        bls.s   .v37_plow_nada
        sub.w   %d0,%d1                     /* quantos registros sobraram       */
        subq.w  #1,%d1
        move.l  %d0,%d2
        lsl.l   #3,%d2                      /* x 8 bytes por registro           */
        movea.l #GH_V38_LOW,%a0
        adda.l  %d2,%a0
.v37_tail_lp:
        clr.l   (%a0)
        clr.l   4(%a0)
        adda.l  #8,%a0
        dbra    %d1,.v37_tail_lp
.v37_plow_nada:
        move.l  GH_V38_SAVE,%a1
        bra.w   .v37_saida                  /* nao passa pelo apaga-tudo        */
/* V40 - quadro sem desenho (HITBOX desligada, menu aberto ou fora da luta):
   o rastro do ultimo quadro sai UMA vez; depois GH_V38_PLOW vale zero e este
   bloco custa duas instrucoes.  Com MIR=0 existe um banco so, nao ha espelho. */
.v37_saida_off:
        move.b  #5,GH_V40_BREAD             /* quadro sem desenho (off/menu/fora)*/
        .if     GH_V102_FAST
        clr.b   GH_V102_OK                  /* pool varrido: proximo quadro cheio */
        .endif
        .if     GH_V96_ZD2
        move.b  #0,GH_V96_ST1V              /* V96: o rastro foi apagado: os     */
        move.b  #0,GH_V96_ST2V              /*      destinos gravados nao valem  */
        .endif
        move.w  GH_V38_PLOW,%d1
        beq.s   .v37_saida
        clr.w   GH_V38_PLOW
        movea.l #GH_V38_LOW,%a0
.v37_off_lp:
        clr.l   (%a0)
        clr.l   4(%a0)
        adda.l  #8,%a0
        dbra    %d1,.v37_off_lp
.v37_saida:
/* V36: guarda ONDE a fila parou neste quadro.  Vale para os dois caminhos
   (painel do Boxer e so-banner) porque a rotina e chamada na cauda, depois de
   qualquer desenho: %a1 e o primeiro registro livre, ou seja, exatamente o
   fim do que foi escrito.  179 = teto da area; acima disso nao ha o que
   limpar (e o guarda de OBJ_END ja descartou as escritas). */
        move.l  %a1,%d0
        sub.l   #OBJ_FIRST,%d0
        lsr.l   #3,%d0                      /* 8 bytes por registro            */
        cmpi.l  #179,%d0
        bls.s   .v37_prev_ok
        move.l  #179,%d0
.v37_prev_ok:
        move.b  %d0,GH_V37_PREV
.v37_saida_keep:
        .if GH_V40_ODD
/* Saida do quadro que nao redesenhou (GH_V40_ODD): devolve o cursor do jogo e
   deixa o rastro baixo e o pool em paz -- o conteudo de 0x701900 em diante
   continua valendo porque o jogo nao limpa aquela regiao da fila. */
        move.l  GH_V38_SAVE,%a1
        .endif
.v37_saida_fim:
        move.b  #9,GH_V40_BREAD             /* devolvemos o quadro inteiro ao jogo*/
        .if GH_V40_PSTK
        move.l  GH_V40_SVSP,%sp             /* pilha do jogo de volta antes RTS   */
        .endif
        movem.l (%sp)+,%d0-%d7/%a0/%a2-%a6
        rts


/* ---------------------------------------------------------------------
   Um lutador.  Entrada %a6 = base do bloco.  Quadro na pilha (16 bytes):
     0=offset da entrada  2=flip  4=base_y  6=posx  8=hbox(long) 12=anim(long)
   Devolve EXATAMENTE 16 bytes.  %d4 (contador) nao e tocado aqui.
   ------------------------------------------------------------------- */
.v37_lutador:
        move.l  0x001a(%a6),-(%sp)         /* roteiro do frame de animacao    */
        move.l  0x0034(%a6),-(%sp)         /* tabelas de caixa do personagem  */
        cmpi.l  #0x00100000,(%sp)
        bcs.w   .v37_l_pop2
        cmpi.l  #0x00400000,(%sp)
        bcc.w   .v37_l_pop2
        cmpi.l  #0x00100000,4(%sp)
        bcs.w   .v37_l_pop2
        cmpi.l  #0x00400000,4(%sp)
        bcc.w   .v37_l_pop2
        move.w  0x0006(%a6),%d0
        sub.w   GH_V37_ESQ,%d0             /* x ja em coordenada de tela      */
        move.w  %d0,-(%sp)
        move.w  0x000a(%a6),%d0
        neg.w   %d0
        addi.w  #239,%d0                   /* 224 + 15: origem do y do jogo   */
        add.w   GH_V37_TOP,%d0
        move.w  %d0,-(%sp)                 /* base_y                          */
        moveq   #0,%d0
        move.b  0x0012(%a6),%d0            /* flip_x (1 = virado para a esq)  */
        move.w  %d0,-(%sp)
        move.w  #0,-(%sp)                  /* offset da entrada na tabela     */
.v37_e_loop:
        movea.l #GH_V37_TBL,%a0
        adda.w  (%sp),%a0
/* %a3 = passada corrente (0..4).  A tabela tem 7 entradas de 16 bytes e cada
   uma carrega o NUMERO da passada em +8: a passada desenha tudo o que e do seu
   tipo (a passada 1 desenha os tres vulneros, por exemplo) e pula o resto.
   MOVE nao mexe nas flags do 68000 (so MOVEQ/EXT/CLR/TST/CMP), entao nenhum
   teste aqui depende de bandeira de move.  ATENCAO: o numero da passada e a
   WORD em +8 (o byte em +11 e o slot de cor), entao o comparador tem de ser
   CMP.W - com CMP.L o valor lido seria (passada<<16)|slot e nenhuma passada
   acima de zero casava com %a3 (medido: zero tracos na fila, PREV sem o
   acressimo das caixas). */
        move.l  %a3,%d7
        cmp.w   8(%a0),%d7
        bne.w   .v37_e_next
        .if GH_V100_ABL
        neg.l   %d7
        addi.l  #7,%d7                     /* btst em memoria testa BYTE: bit 7-p*/
        btst.l  %d7,GH_V100_ABLRAM+3       /* sonda: passada ablada nao desenha */
        beq.s   .v37_e_ok1
        addq.l  #1,GH_V100_HIS+64          /* sonda: ablacoes aceitas            */
        bra.w   .v37_e_next
.v37_e_ok1:
        .endif
.v37_e_entrada:
        addq.b  #1,GH_V38_C1
        moveq   #0,%d6
        move.b  11(%a0),%d6                /* slot de cor desta entrada        */
        moveq   #0,%d1
        move.b  7(%a0),%d1                 /* tipo: 0 ROM, 1 agarravel, 2 alcance */
        tst.b   7(%a0)                     /* MOVE nao setea flags: o teste e   */
                                           /* obrigatorio antes do bne          */
        bne.w   .v37_e_ram
/* ---- tipo 0: caixa apontada pela tabela na ROM do personagem ---- */
        move.l  12(%sp),%a5                /* anim                            */
        moveq   #0,%d5
        move.b  3(%a0),%d5                 /* desloc do id no frame (byte baixo) */
        move.b  (%a5,%d5.w),%d5            /* id das caixas neste frame        */
        tst.b   %d5
        beq.w   .v37_e_next                /* id 0 = sem caixa neste frame     */
        movea.l 8(%sp),%a5                 /* hbox                            */
        move.w  (%a0),%d1                  /* onde mora o offset da tabela     */
        move.w  (%a5,%d1.w),%d1            /* offset da tabela, relativo a hbox */
        ext.l   %d1
        adda.l  %d1,%a5
        moveq   #0,%d1
        move.b  5(%a0),%d1                 /* shift do espaco (2 ou 4)         */
        lsl.l   %d1,%d5                    /* indice = id << shift             */
        adda.l  %d5,%a5                    /* %a5 = PARAMETROS da caixa        */
        bsr.w   .v38_linha                 /* %a4 = linha de paleta do slot    */
        bmi.w   .v37_e_next                /* sem linha livre: nao desenha     */
        moveq   #0,%d0
        move.b  (%a5),%d0                  /* vx                              */
        ext.w   %d0
        tst.w   14(%a0)                    /* entrada de golpe?               */
        beq.s   .v37_vx_ok
        moveq   #0,%d5
        move.b  5(%a5),%d5                 /* byte "longe"                    */
        cmpi.b  #0x80,%d5
        bcs.s   .v37_vx_ok
        neg.w   %d5
        move.w  %d5,%d0                    /* vx = -longe (Dhalsim)           */
.v37_vx_ok:
        moveq   #0,%d1
        move.b  1(%a5),%d1                 /* vy                              */
        ext.w   %d1
        moveq   #0,%d2
        move.b  2(%a5),%d2                 /* rx                              */
        moveq   #0,%d3
        move.b  3(%a5),%d3                 /* ry                              */
        tst.w   2(%sp)                     /* flip                            */
        beq.s   .v37_cx_ok
        neg.w   %d0
.v37_cx_ok:
        add.w   6(%sp),%d0                 /* %d0 = cx                        */
        move.w  4(%sp),%d6
        sub.w   %d1,%d6                    /* %d6 = cy                        */
        move.w  %d0,%d1
        sub.w   %d2,%d1                    /* %d1 = L                         */
        add.w   %d2,%d0                    /* %d0 = R                         */
        move.w  %d6,%d2
        sub.w   %d3,%d2                    /* %d2 = T                         */
        add.w   %d3,%d6                    /* %d6 = B                         */
        bra.w   .v37_e_desenha
/* ---- tipo 1: AGARRAVEL.  Os parametros nao estao na ROM: o jogo escreve o
   raio no bloco RAM do lutador (+0x6C hrad, +0x6E vrad).  A caixa e ANCADA NO
   PE: L=x-hrad R=x+hrad T=pe-vrad B=pe, sem offset de animacao.  As guardas e a
   troca de cor no ar sao as do viewer do FightCade (Sako.lua 1288..1311). ---- */
.v37_e_ram:
        cmpi.b  #1,%d1
        bne.w   .v37_e_thr
        move.l  12(%sp),%a5
        tst.b   8(%a5)                     /* sem vulnero algum, o boneco nao e */
        bne.s   .v37_e_t0                  /* agarravel: e a guarda do script   */
        tst.b   9(%a5)
        bne.s   .v37_e_t0
        tst.b   0x0a(%a5)
        beq.w   .v37_e_next
.v37_e_t0:
        moveq   #0,%d2
        move.b  3(%a6),%d2                 /* modo do personagem              */
        cmpi.b  #0x0e,%d2
        beq.w   .v37_e_next
        cmpi.b  #0x14,%d2
        beq.w   .v37_e_next
        tst.b   0x143(%a6)
        bne.w   .v37_e_next
        tst.b   0x1a1(%a6)
        bne.w   .v37_e_next
        tst.b   0x1bf(%a6)
        bne.w   .v37_e_next
        tst.b   0x181(%a6)                 /* no ar -> slot+1 = linha escura    */
        beq.s   .v37_e_t1
        addq.l  #1,%d6
.v37_e_t1:
        bsr.w   .v38_linha
        bmi.w   .v37_e_next
        moveq   #0,%d2
        move.w  0x6c(%a6),%d2              /* hrad                            */
        tst.w   %d2
        beq.w   .v37_e_next
        moveq   #0,%d3
        move.w  0x6e(%a6),%d3              /* vrad                            */
        tst.w   %d3
        beq.w   .v37_e_next
        move.w  6(%sp),%d0                 /* posx de tela                    */
        move.w  %d0,%d1
        sub.w   %d2,%d1                    /* L = x - hrad                    */
        add.w   %d2,%d0                    /* R = x + hrad                    */
        move.w  4(%sp),%d6                 /* pe = base_y -> B                */
        move.w  %d6,%d2
        sub.w   %d3,%d2                    /* T = pe - vrad                   */
        bra.w   .v37_e_desenha
/* ---- tipo 2: ALCANCE DO AGARRAO.  Quatro words no bloco do lutador:
   +0x64 hval (com sinal), +0x66 vval (com sinal), +0x68 hrad, +0x6A vrad.
   O jogo so preenche no quadro em que TESTA o agarrao; fora disso os quatro
   sao zero e a caixa amarela nao aparece - igual ao FightCade.  Geometria
   identica a dos golpes (hval vira para tras quando o boneco esta de costas).
   NAO zeramos os campos depois de ler: quem limpa e o proprio jogo. ---- */
.v37_e_thr:
/* V38.3 - A CAIXA AMARELA FICA VIVA ENQUANTO O AGARRAO ESTA ATIVO.
   O jogo so preenche +0x64..+0x6A no quadro em que TESTA o agarrão (igual ao
   POF: ele le e zeroa), entao sem isto a caixa dava um pisca de 1 quadro.
   Guardamos as quatro words por LUTADOR (recorde de 16 bytes em GH_V38_YSAV;
   P1 em +0, P2 em +16, porque os blocos distam 0x400) e mantemos o retangulo
   por mais GH_V38_YTMR=30 quadros, reposicionando a cada quadro com o posx/pe
   vivos - assim a caixa acompanha o boneco durante o agarrão e nao fica
   colada no lugar antigo.  Campo vivo = recarrega a trava; campo zero e
   trava zerada = nao desenha nada. */
        move.l  %a6,%d7
        sub.l   #GH_V37_PL1,%d7
        lsr.l   #8,%d7                       /* LICAO 68000: shift imediato e  */
        lsr.l   #2,%d7                       /* 1..8, entao 10 vira 8+2         */
        lsl.l   #4,%d7                       /* recorde de 16 bytes             */
        movea.l #GH_V38_YSAV,%a5
        adda.l  %d7,%a5
        move.w  0x64(%a6),%d0
        move.w  0x66(%a6),%d1
        move.w  0x68(%a6),%d2
        move.w  0x6a(%a6),%d3
        tst.w   %d0
        bne.s   .v37_e_thcar
        tst.w   %d1
        bne.s   .v37_e_thcar
        tst.w   %d2
        bne.s   .v37_e_thcar
        tst.w   %d3
        bne.s   .v37_e_thcar
        tst.b   GH_V38_YTMR(%a5)             /* nada vivo: a trava ainda vale?   */
        beq.w   .v37_e_next
        subq.b  #1,GH_V38_YTMR(%a5)
        move.w  GH_V38_YHVAL(%a5),%d0
        move.w  GH_V38_YHVAL+2(%a5),%d1
        move.w  GH_V38_YHVAL+4(%a5),%d2
        move.w  GH_V38_YHVAL+6(%a5),%d3
        bra.s   .v37_e_th0
.v37_e_thcar:
        move.w  %d0,GH_V38_YHVAL(%a5)
        move.w  %d1,GH_V38_YHVAL+2(%a5)
        move.w  %d2,GH_V38_YHVAL+4(%a5)
        move.w  %d3,GH_V38_YHVAL+6(%a5)
        move.b  #30,GH_V38_YTMR(%a5)
.v37_e_th0:
        bsr.w   .v38_linha
        bmi.w   .v37_e_next
        tst.w   2(%sp)
        beq.s   .v37_th_cx
        neg.w   %d0
.v37_th_cx:
        add.w   6(%sp),%d0                 /* cx = posx + hval (espelhado)     */
        move.w  4(%sp),%d6
        sub.w   %d1,%d6                    /* cy = pe - vval                   */
        move.w  %d0,%d1
        sub.w   %d2,%d1                    /* L                                */
        add.w   %d2,%d0                    /* R                                */
        move.w  %d6,%d2
        sub.w   %d3,%d2                    /* T                                */
        add.w   %d3,%d6                    /* B                                */
/* ---- desenha: a ordem das empilhagens e L,R,T,B porque .v37_rect le
   4=B 6=T 8=R 10=L depois do jsr empurrar 4. ---- */
.v37_e_desenha:
/* Ordem das empilhagens: o jsr empurra 4, entao para .v37_rect ler
   4=B 6=T 8=R 10=L a ordem de empilhagem TEM de ser L,R,T,B (o ultimo byte
   empilhado fica em 4(%sp) do callee).  Empilhar B,T,R,L invertia tudo e o
   retangulo saia de cabeca para baixo: 1 traco por borda (rec=4). */
        addq.b  #1,GH_V38_C2
        move.w  %d1,-(%sp)                 /* L                               */
        move.w  %d0,-(%sp)                 /* R                               */
        move.w  %d2,-(%sp)                 /* T                               */
        move.w  %d6,-(%sp)                 /* B                               */
        jsr     .v37_rect
        adda.l  #8,%sp
.v37_e_next:
        move.w  (%sp),%d0
        addi.w  #16,%d0
        move.w  %d0,(%sp)
        cmpi.w  #112,%d0                   /* 7 entradas de 16 bytes          */
        bcs.w   .v37_e_loop
        adda.l  #16,%sp                    /* entry+flip+basey+posx (8) +     */
                                           /* hbox+anim (8) = 16, exatos      */
        rts
.v37_l_pop2:
        adda.l  #8,%sp                     /* so descartar anim + hbox        */
        rts


/* Lacos do carimbo: gravam SO o longword de coordenada em (%a1), pulam os 4
   bytes de code/attr (estao la do quadro anterior e nao mudaram), somam o passo
   de 16 px no campo certo e repetem ate %a2 zerar.  %a2 = n-1 (n = nt-1 ou
   nv-1 azulejos inteiros).  %d5/%d6 guardam nt/nv, entao o passo e imediato. */

/* V83 - PWRITE: escreve um long e, se a sonda GH_V83_NOWRITE estiver ligada,
   desfaz o avanco do cursor.  Serve para ablacionar S6 a ESCRITA das arestas
   assadas (.v46_hline/.v46_vline), que sao o caminho real do build de entrega:
   o WREC nao e usado por elas, por isso a primeira tentativa da sonda nao mudou
   rec nem MED.  Com GH_V83_PROBE=0 o macro e um move.l puro, identico a entrega. */
.macro  PWRITE v
        .if GH_V83_PROBE
        move.l  \v,(%a1)+
        .if GH_V86_OK
        move.l  \v,(%a2)+
        .endif
        tst.b   GH_V83_NOWRITE
        beq.s   pw83fim\@
        subq.l  #4,%a1
pw83fim\@:
        .else
        move.l  \v,(%a1)+
        .if GH_V86_OK
/* V86 - ESPELHO.  Copiar os registros de volta LENDO o pool nao vale: a V81 ja
   tinha provado que a leitura da fila devolve ZERO enquanto o banco esta
   inativo, e o dump desta rodada fechou o diagnostico -- no chip novo o bloco tinha
   `nrec=40` e `ass=a500` mas os 40 registros gravados eram TODOS ZERO, porque
   .v86_store lia 0x701900 depois de escrever (por isso `rec` caia 233 -> 154).
   Entao quem desenha entrega o long tambem para (%a2)+, que mora apontando
   para o bloco deste lutador.  Custo: um store por long, e SO nos quadros que
   recalculam (em quadro de acerto .v37_rect nem roda).  %a2 e o registrador
   morto deste build (GH_V40_MIR=0 => o espelho GH_V38_LOWB nunca e escrito);
   a base do bloco fica guardada em GH_V86_CURBLK porque %a2 vira o cursor. */
        move.l  \v,(%a2)+
        .endif
        .endif
.endm

.macro  SRUNX
.v40f_lx\@:
        move.l  %d7,(%a1)
        adda.l  #8,%a1
        addi.l  #0x100000,%d7               /* +16 no x (campo alto)            */
        dbra    %d4,.v40f_lx\@
.endm

.macro  SRUNY
.v40f_ly\@:
        move.l  %d7,(%a1)
        adda.l  #8,%a1
        addi.l  #16,%d7                    /* +16 no y (campo baixo)           */
        dbra    %d4,.v40f_ly\@
.endm

/* Retangulo.  Args na pilha do CHAMADOR: 4=B 6=T 8=R 10=L (jsr empurra 4).
   Os quatro valores clampados voltam para a pilha, e cada linha re-le de la:
   assim nenhum registrador de borda e destruido pelo laco anterior. */
.v37_rect:
/* V40f - CARIMBO.  Slot = ordem desta chamada de rect no quadro (ate 14: 5
   passadas x 2 lutadores; cada passada so desenha as entradas do seu tipo).
   %a0 = ponteiro da sombra e %a5 = inicio deste retangulo no pool; os dois
   valem ate a saida em QUALQUER caminho, inclusive os rejeitados. */
        movea.l #GH_V40_SHA,%a0
        moveq   #0,%d7
        move.b  GH_V40_SLOT,%d7
        addq.b  #1,GH_V40_SLOT
        lsl.l   #4,%d7
        adda.l  %d7,%a0
        move.l  %a1,%a5                    /* onde este retangulo comeca        */
        move.w  10(%sp),%d0                /* L                               */
        move.w  8(%sp),%d1                 /* R                               */
        move.w  6(%sp),%d2                 /* T                               */
        move.w  4(%sp),%d3                 /* B                               */
        .if     GH_V37_INSET
        addi.w  #GH_V37_INSET,%d0          /* caixa exclusiva: o traco entra  */
        subi.w  #GH_V37_INSET,%d1          /* GH_V37_INSET px POR DENTRO da   */
        addi.w  #GH_V37_INSET,%d2          /* borda que a tabela da           */
        subi.w  #GH_V37_INSET,%d3
        .endif
        .if     GH_V86_OK
/* V86 - coletor do bbox NAO CLAMPADO deste lutador (roda so quando o caminho
   cheio esta desenhando, marca GH_V86_BB+GH_V86_ACT = 1).  Quatro comparacoes
   e no maximo quatro stores, sem registrador nenhum de scratch: %d0..%d3 sao
   justamente L,R,T,B e o restante do retangulo continua igual.
   Porque o bbox sozinho ja prova a ausencia de clamp E de rejeicao:
     clamp   L<0 -> minL<0 | R>383 -> maxR>383 | T<0 -> minT<0 | B>223 -> maxB>223
     rejeicao R<0 => L<=R<0 cai em minL; B<0 => T<=B<0 cai em minT;
              L>383 => R>=L>383 cai em maxR; T>223 => B>=T>223 cai em maxB.
   Entao bloco marcado como "pode deslocar" so existe quando o quadro gravado
   nao encostou em nenhuma borda, e a translacao e exata. */
        tst.b   GH_V86_BB+GH_V86_ACT
        beq.s   .v86_bb_fim
        cmp.w   GH_V86_BB+0,%d0
        blt.s   .v86_bb_l
        bra.s   .v86_bb_r
.v86_bb_l:
        move.w  %d0,GH_V86_BB+0
.v86_bb_r:
        cmp.w   GH_V86_BB+2,%d1
        bgt.s   .v86_bb_r1
        bra.s   .v86_bb_t
.v86_bb_r1:
        move.w  %d1,GH_V86_BB+2
.v86_bb_t:
        cmp.w   GH_V86_BB+4,%d2
        blt.s   .v86_bb_t1
        bra.s   .v86_bb_b
.v86_bb_t1:
        move.w  %d2,GH_V86_BB+4
.v86_bb_b:
        cmp.w   GH_V86_BB+6,%d3
        bgt.s   .v86_bb_b1
        bra.s   .v86_bb_fim
.v86_bb_b1:
        move.w  %d3,GH_V86_BB+6
.v86_bb_fim:
        .endif
        tst.w   %d1
        bmi.w   .v37_rect_out              /* R < 0: caixa a esquerda da tela */
        tst.w   %d3
        bmi.w   .v37_rect_out              /* B < 0                           */
        cmpi.w  #383,%d0
        bgt.w   .v37_rect_out              /* L > 383                         */
        cmpi.w  #223,%d2
        bgt.w   .v37_rect_out              /* T > 223                         */
        tst.w   %d0                        /* SEM este tst, L vira 0 sempre   */
        bge.s   .v37_rc1
        moveq   #0,%d0
.v37_rc1:
        cmpi.w  #383,%d1
        ble.s   .v37_rc2
        move.w  #383,%d1
.v37_rc2:
        tst.w   %d2
        bge.s   .v37_rc3
        moveq   #0,%d2
.v37_rc3:
        cmpi.w  #223,%d3
        ble.s   .v37_rc4
        move.w  #223,%d3
.v37_rc4:
        move.w  %d0,10(%sp)
        move.w  %d1,8(%sp)
        move.w  %d2,6(%sp)
        move.w  %d3,4(%sp)
        .if     GH_V40_MIR == 0 && GH_V46_BAKED == 0
/* Se a FORMA nao mudou (mesmos W, H e attr), o mesmo azulejo cai no MESMO
   offset do pool todo quadro, porque o cursor do pool recomeca no mesmo ponto.
   Entao reescrevemos so o longword da coordenada nesses offsets (~36 ciclos)
   em vez de refazer a geometria e gravar os dois longwords (~160).  Exigencias:
   knob GH_V40_NOST livre, nrec > 0 na sombra, W/H/attr iguais e %a1 batendo com
   o start gravado - se algum retangulo anterior mudou de contagem, os offsets
   deslocaram e o carimbo e invalido (cai no caminho cheio, que reescreve tudo e
   revalida a sombra na saida).  O teto do pool nao e checado aqui: os mesmos
   offsets do quadro anterior ja cabiam.  %d5 = nt, %d6 = nv e %a2 = contador. */
        tst.b   GH_V40_NOST
        bne.w   .v40f_full
        cmpi.w  #0xa5a5,14(%a0)              /* V40f: marcador: sombra intacta  */
        bne.w   .v40f_full
        cmpi.w  #0,10(%a0)                 /* nrec do ultimo quadro            */
        beq.w   .v40f_full
        move.w  %d1,%d5
        sub.w   %d0,%d5                    /* W = R-L                          */
        ext.l   %d5
        cmp.w   4(%a0),%d5
        bne.w   .v40f_full
        move.w  %d3,%d6
        sub.w   %d2,%d6                    /* H = B-T                          */
        ext.l   %d6
        cmp.w   6(%a0),%d6
        bne.w   .v40f_full
        move.w  %a4,%d7
        cmp.w   8(%a0),%d7                 /* mesma linha de paleta            */
        bne.w   .v40f_full
        cmpa.l  12(%a0),%a1                /* pool comecando no mesmo lugar    */
        bne.w   .v40f_full
        addq.w  #1,GH_V40_CNT              /* V40f: carimbo ACERTOU            */
        addi.l  #16,%d5
        lsr.l   #4,%d5                     /* nt = (W+16)>>4, por borda H      */
        addi.l  #16,%d6
        lsr.l   #4,%d6                     /* nv = (H+16)>>4, por borda V      */
/* ---- borda de CIMA: x = L+64 passo 16 (nt-1 inteiros), y = T+1 ---- */
        moveq   #0,%d7
        move.w  %d0,%d7
        addi.w  #64,%d7
        ori.w   #0xe000,%d7                /* prioridade 7, como no WREC       */
        swap    %d7
        move.w  %d2,%d7
        addq.w  #1,%d7
        move.l  %d5,%d4                    /* %d4 = contador (ninguem o le)    */
        subq.l  #2,%d4                     /* dbra roda nt-1 vezes             */
        bmi.w   .v40f_top1
        SRUNX
.v40f_top1:
        moveq   #0,%d7
        move.w  %d1,%d7
        addi.w  #49,%d7                    /* rabo alinhado na direita: R-15+64 */
        ori.w   #0xe000,%d7
        swap    %d7
        move.w  %d2,%d7
        addq.w  #1,%d7
        move.l  %d7,(%a1)
        adda.l  #8,%a1
/* ---- borda de BAIXO: mesmos x, y = B+1 ---- */
        moveq   #0,%d7
        move.w  %d0,%d7
        addi.w  #64,%d7
        ori.w   #0xe000,%d7
        swap    %d7
        move.w  %d3,%d7
        addq.w  #1,%d7
        move.l  %d5,%d4
        subq.l  #2,%d4
        bmi.w   .v40f_bot1
        SRUNX
.v40f_bot1:
        moveq   #0,%d7
        move.w  %d1,%d7
        addi.w  #49,%d7
        ori.w   #0xe000,%d7
        swap    %d7
        move.w  %d3,%d7
        addq.w  #1,%d7
        move.l  %d7,(%a1)
        adda.l  #8,%a1
/* ---- lateral ESQUERDA: x = L+64, obj_y = T+16 passo 16, rabo em B+1 ---- */
        moveq   #0,%d7
        move.w  %d0,%d7
        addi.w  #64,%d7
        ori.w   #0xe000,%d7
        swap    %d7
        move.w  %d2,%d7
        addi.w  #16,%d7
        move.l  %d6,%d4
        subq.l  #2,%d4
        bmi.w   .v40f_lef1
        SRUNY
.v40f_lef1:
        moveq   #0,%d7
        move.w  %d0,%d7
        addi.w  #64,%d7
        ori.w   #0xe000,%d7
        swap    %d7
        move.w  %d3,%d7
        addq.w  #1,%d7
        move.l  %d7,(%a1)
        adda.l  #8,%a1
/* ---- lateral DIREITA: x = R+64, mesmos y ---- */
        moveq   #0,%d7
        move.w  %d1,%d7
        addi.w  #64,%d7
        ori.w   #0xe000,%d7
        swap    %d7
        move.w  %d2,%d7
        addi.w  #16,%d7
        move.l  %d6,%d4
        subq.l  #2,%d4
        bmi.w   .v40f_rig1
        SRUNY
.v40f_rig1:
        moveq   #0,%d7
        move.w  %d1,%d7
        addi.w  #64,%d7
        ori.w   #0xe000,%d7
        swap    %d7
        move.w  %d3,%d7
        addq.w  #1,%d7
        move.l  %d7,(%a1)
        adda.l  #8,%a1
        bra.w   .v37_rect_out              /* carimbo feito: so atualiza sombra */
.v40f_full:
        addq.w  #1,GH_V40_CNT+2            /* V40f: caminho cheio           */
        .endif
/* V37b: NUNCA desenha meio retangulo.  Medido na fila (mame_v37_fila.lua +
   fila_v37.py): com o painel do Boxer ligado (HUD=1) o traco parava no meio da
   LATERAL - v37c1 soco1 tinha V[13] onde eram 24, e o retangulo do boneco
   distante ficava aberto de um lado.  Isso e o "nao fecha um retangulo
   perfeito" que o usuario viu, e e OUTRA causa alem do rabo de 16 px.
   entao: cada azulejo cobre 16 px e cada lado custa EXATAMENTE ceil(px/16) =
   (px+15)>>4 azulejos - conferido contra os lacos novos (largura 43 -> 3 =
   ceil(43/16); largura 16 -> 1; largura 15 -> 1 pelo rabo).  Comparamos esse
   custo com o ESPACO que resta na fila,
   (GH_V37_LIMIT - %a1)/8.  Se nao cabe INTEIRO, nao desenha nada dele:
   a fila nunca estoura e todo contorno que aparece esta fechado.
   %d5/%d6/%d7 sao arranho aqui; %d5 e o numero do azulejo e e recarregado
   logo abaixo, e %d7 NAO pode ser usado depois (vai para dentro de .v37_put). */
        move.l  GH_V38_LIM,%d7              /* teto CORRENTE (pool baixo V38)  */
        sub.l   %a1,%d7
        bcs.w   .v37_rect_out             /* %a1 ja passou do teto: nada      */
        lsr.l   #3,%d7                    /* registros livres ate o teto       */
        .if     GH_V46_BAKED
/* Com as faixas assadas o retangulo inteiro cabe em GH_V46_COST registros, seja
   qual for o tamanho (bordas de ate 240 px / 96 px por registro).  A formula
   velha contava UM azulejo por 16 px, que e o custo real do caminho antigo. */
        moveq   #GH_V46_COST,%d6
        .else
        move.w  %d1,%d6
        sub.w   %d0,%d6
        addi.w  #16,%d6                   /* (R-L+1)+15                        */
        lsr.w   #4,%d6                    /* ceil(largura/16)                  */
        add.w   %d6,%d6                   /* duas linhas                       */
        move.w  %d6,%d5
        move.w  %d3,%d6
        sub.w   %d2,%d6
        addi.w  #16,%d6                   /* (B-T+1)+15                        */
        lsr.w   #4,%d6                    /* ceil(altura/16)                   */
        add.w   %d6,%d6                   /* duas colunas                      */
        add.w   %d5,%d6                   /* custo total do retangulo          */
        .endif
        cmp.w   %d7,%d6
        bgt.w   .v37_rect_out
        addq.b  #1,GH_V38_C3
        move.l  #GH_V37_TH,%d5             /* ---- borda de cima ----          */
        move.w  10(%sp),%d0
        move.w  8(%sp),%d6
        move.w  6(%sp),%d2
        .if     GH_V46_BAKED
        jsr     .v46_hline
        .else
        jsr     .v37_hline
        .endif
        move.l  #GH_V37_TH,%d5             /* V40e: o laco deixou o ATTR em %d5 */
        move.w  10(%sp),%d0                /* ---- borda de baixo ----         */
        move.w  8(%sp),%d6
        move.w  4(%sp),%d2
        .if     GH_V46_BAKED
        jsr     .v46_hline
        .else
        jsr     .v37_hline
        .endif
        move.l  #GH_V37_TV,%d5             /* ---- lateral esquerda ----       */
        move.w  10(%sp),%d0
        move.w  6(%sp),%d2
        move.w  4(%sp),%d6
        .if     GH_V46_BAKED
        jsr     .v46_vline
        .else
        jsr     .v37_vline
        .endif
        move.l  #GH_V37_TV,%d5             /* V40e: idem, senao a lateral usa   */
                                           /* o attr como azulejo = XADREZ      */
        move.w  8(%sp),%d0                 /* ---- lateral direita ----        */
        move.w  6(%sp),%d2
        move.w  4(%sp),%d6
        .if     GH_V46_BAKED
        jsr     .v46_vline
        .else
        jsr     .v37_vline
        .endif
.v37_rect_out:
/* V40f - atualiza a sombra desta chamada.  Vale para os DOIS caminhos (cheio e
   carimbado) e para o retangulo rejeitado: nrec = 0 desliga o carimbo do slot
   ate algo ser desenhado ali de novo.  Le L,R,T,B da pilha porque os lacos
   destroem %d0..%d3. */
        move.l  %a1,%d7
        sub.l   %a5,%d7
        lsr.l   #3,%d7                     /* registros escritos neste rect     */
        move.w  %d7,10(%a0)                /* nrec                             */
        move.w  #0xa5a5,14(%a0)             /* V40f: vale a partir de agora     */
        move.w  8(%sp),%d7
        sub.w   10(%sp),%d7
        move.w  %d7,4(%a0)                 /* W                                */
        move.w  4(%sp),%d7
        sub.w   6(%sp),%d7
        move.w  %d7,6(%a0)                 /* H                                */
        move.w  %a4,%d7
        move.w  %d7,8(%a0)                 /* attr                             */
        move.l  %a5,12(%a0)                /* start no pool                    */
        rts

/* Horizontal: %d0 = x inicial, %d6 = x final, %d2 = y de TELA, %d5 = tile.
   O azulejo 0xF273 pinta a linha 15 -> obj_y = Y + 1, e pinta 16 COLUNAS:
   [X, X+15].  V37b (pedido do usuario: "as linhas nao fecham um retangulo
   perfeito, tem umas linhas passando"): o laco antigo ia ate x <= R, mas o
   azulejo de x = R pinta R..R+15, ou seja, ate 15 px FORA da caixa do lado
   direito - era exatamente o rabinho que aparecia.  Agora:
     - azulejo enquanto couber inteiro (x <= R-15);
     - o rabo (< 16 px) e desenhado por UM azulejo alinhado na DIREITA
       (x = R-15), entao o limite da frente da caixa fica exato e a sobra, se
       houver, vaza para TRAZ (dentro do boneco), nunca para o alcance;
     - caixa mais estreita que 16 px: um azulejo so, tambem alinhado na
       direita.  Nao existe azulejo de linha mais curto que 16 px nesta
       folha (varrido na V33/V34), entao o escolha e entre vazar atras ou
       ficar sem a borda; vazamos atras, que e o lado que nao enganha.
   Nenhum pixel desenhado passa de R agora.
   AVISO DE REGISTRADOR: .v37_put USA %d7 como registrador temporario
   (move.w %d0,%d7 / ori.w #0xe000,%d7), entao NENHUM laco que chama .v37_put
   pode guardar nada em %d7 - a primeira versao deste conserto guardou o teto
   do laco ali e o limite virou 0xE147: o laco rodava ate estourar a fila e as
   bordas saiam pela metade (medido: borda 129/264 em vez de 264/264).  O laco
   novo testa ANTES de desenhar ("x+15 <= R?"), entao nao precisa de segundo
   registrador nenhum - e o caso "mais estreito que 16 px" cai sozinho no
   rabo, desenhando um azulejo alinhado na direita.  */
/* V40c - WREC: grava UM registro de objeto (8 bytes) com o minimo de ciclos.
   Antes cada azulejo pagava jsr+rts (28) + cmpa.l contra o teto (24) + quatro
   move.w separados (52) = ~196 ciclos.  O registro e [x,y,code,attr] contíguo
   -> DOIS move.l com auto-incremento + montagem em registrador = ~72 ciclos.
   O teto nao e checado aqui porque .v37_rect ja mede o custo do retangulo
   INTEIRO antes de desenhar (guarda atomica da V37b) e porque o teto do pool
   baixo (GH_V38_LOWM - GH_V38_LOW = 224 registros) nunca deixa o contador de
   byte estourar.  Só mexe em %d7: %d2 continua livre para o laco vertical.
   Com GH_V40_MIR != 0 cai no caminho velho (.v37_put), que espelha os bancos. */
.macro  WREC
        .if GH_V40_MIR
        jsr     .v37_put
        .elseif GH_V83_PROBE
/* V83: corpo separado para nao deslocar nada do chip de entrega.  Os ramos sao
   .w porque o bloco da sonda empurra o rotulo de saida para longe do .s. */
        cmpa.l  GH_V38_LIM,%a1
        bcc.w   wkp\@
        move.l  %d0,%d7
        swap    %d7
        ori.l   #0xe0000000,%d7
        move.w  %d1,%d7
        tst.b   GH_V83_NOWRITE           /* V83: ablacao so da ESCRITA          */
        bne.w   wk83\@
        move.l  %d7,(%a1)+
        move.w  %d3,(%a1)+               /* code                               */
        move.w  %d5,(%a1)+               /* attr                               */
        addq.b  #1,%d4
        bra.w   wkp\@
wk83\@:
        addq.l  #8,%a1                   /* o pool avanca igual, so nao gravou  */
        addq.b  #1,%d4
wkp\@:
        .else
        cmpa.l  GH_V38_LIM,%a1           /* V40e: GUARDA DE TETO DE VOLTA      */
        bcc.s   wk\@                     /* (a V40c sem ela passou azulejo     */
        move.l  %d0,%d7                  /* pra fora do pool e deu sombra no    */
        swap    %d7                      /* menu - visto a olho pelo usuario)   */
        ori.l   #0xe0000000,%d7
        move.w  %d1,%d7
        move.l  %d7,(%a1)+
        move.l  %d3,%d7
        swap    %d7
        move.w  %d5,%d7
        move.l  %d7,(%a1)+
        addq.b  #1,%d4
wk\@:
        .endif
.endm


.v37_hline:
        addi.w  #64,%d0                    /* obj_x = screen_x + 64           */
        addi.w  #64,%d6
        move.w  %d5,%d3
        move.w  %a4,%d5                    /* V40c: put le o attr em %d5      */
        move.w  %d2,%d1
        addq.w  #1,%d1                     /* obj_y fixo no laco              */
        .if GH_V40_BLK > 1
        ori.w   #((GH_V40_BLK - 1) * 256),%d5   /* nx = BLK                      */
.v37_hl_blk:
        move.w  %d0,%d2                    /* x + 16*BLK - 1 <= R ?           */
        addi.w  #(16 * GH_V40_BLK - 1),%d2
        cmp.w   %d6,%d2
        bgt.s   .v37_hl_blk_fim
        WREC
        addi.w  #(16 * GH_V40_BLK),%d0
        bra.s   .v37_hl_blk
.v37_hl_blk_fim:
        move.w  %a4,%d5                    /* volta ao attr sem bloco         */
        .endif
.v37_hl_lp:
        .if GH_V40_LEAN && GH_V40_MIR == 0
        moveq   #0,%d7
        move.w  %d3,%d7
        swap    %d7                        /* code no alto                    */
        move.l  %d5,%d2
        andi.l  #0x0000ffff,%d2
        or.l    %d2,%d7
        move.l  %d7,%d5                    /* %d5 = (code<<16)|attr, pra sempre
                                              nesta linha; word baixo = attr   */
        moveq   #0,%d2
        move.w  %d6,%d2
        move.l  %d2,%d6                    /* R sem lixo na metade alta       */
        moveq   #0,%d2
        move.w  %d0,%d2
        move.l  %d2,%d0                    /* x idem                          */
        moveq   #0,%d7
        move.w  %d0,%d7
        ori.w   #0xe000,%d7
        swap    %d7
        move.w  %d1,%d7                    /* %d7 = long (x|0xe000, obj_y)    */
        move.l  %d6,%d2
        sub.l   %d0,%d2                    /* d = R - x                       */
        bcs.w   .v37_hl_rabo               /* R < x: so o rabo, se couber     */
        addq.l  #1,%d2
        lsr.l   #4,%d2                     /* n = (d+1)/16 = azulejos inteiros */
        beq.w   .v37_hl_rabo
        move.l  %d2,%d4
        subq.l  #1,%d4                     /* dbra faz n-1 voltas             */
.v40k_hl_lp:
        cmpa.l  #GH_V38_LOWM,%a1           /* teto imediato: nao le RAM       */
        bcs.s   .v40k_hl_w
        bra.s   .v40k_hl_p
.v40k_hl_w:
        move.l  %d7,(%a1)+
        move.l  %d5,(%a1)+
        addi.l  #0x00100000,%d7            /* +16 px no campo x              */
.v40k_hl_p:
        dbra    %d4,.v40k_hl_lp
        move.l  %d7,%d0                    /* x do proximo azulejo            */
        swap    %d0
        andi.w  #0x1fff,%d0                /* fora as flags de prioridade     */
        bra.w   .v37_hl_rabo
        .else
        move.w  %d0,%d2                    /* %d2 virou arranho: o y ja esta  */
        addi.w  #15,%d2                    /* em %d1 (obj_y)                  */
        cmp.w   %d6,%d2                    /* x + 15 <= R ? azulejo cabe      */
        bgt.s   .v37_hl_rabo
        WREC
        addi.w  #16,%d0
        bra.s   .v37_hl_lp
        .endif
.v37_hl_rabo:
        cmp.w   %d6,%d0                    /* x <= R ? ainda falta borda      */
        bgt.s   .v37_hl_fim
        move.w  %d6,%d0                    /* rabo alinhado na direita        */
        subi.w  #15,%d0
        WREC
.v37_hl_fim:
        rts

/* Vertical: %d0 = x de TELA, %d2 = y CORRENTE de tela, %d6 = y final, %d5.
   O azulejo 0xF2A8 pinta a coluna 0 em 16 linhas ([Y, Y+15]) -> obj_y = Y+16.
   Mesmo conserto do horizontal: o ultimo azulejo comecava em y <= B e pintava
   ate y+15, o traco pendurado embaixo do boneco.  Agora anda enquanto couber
   inteiro (y <= B-15) e fecha com um azulejo alinhado em BAIXO (y = B-15);
   caixa mais baixa que 16 px ganha um azulejo so, alinhado embaixo (a sobra
   vaza para CIMA, por dentro do boneco, nunca para baixo do pe). */
.v37_vline:
        addi.w  #64,%d0
        move.w  %d5,%d3
        move.w  %a4,%d5                    /* V40c: put le o attr em %d5      */
        .if GH_V40_BLK > 1
        ori.w   #((GH_V40_BLK - 1) * 4096),%d5   /* ny = BLK                    */
.v37_vl_blk:
        move.w  %d2,%d1                    /* y + 16*BLK - 1 <= B ?           */
        addi.w  #(16 * GH_V40_BLK - 1),%d1
        cmp.w   %d6,%d1
        bgt.s   .v37_vl_blk_fim
        move.w  %d2,%d1
        addi.w  #16,%d1                    /* obj_y = y + 16                  */
        WREC
        addi.w  #(16 * GH_V40_BLK),%d2
        bra.s   .v37_vl_blk
.v37_vl_blk_fim:
        move.w  %a4,%d5                    /* volta ao attr sem bloco         */
        .endif
.v37_vl_lp:
        .if GH_V40_LEAN && GH_V40_MIR == 0
        moveq   #0,%d7
        move.w  %d3,%d7
        swap    %d7
        move.l  %d5,%d1
        andi.l  #0x0000ffff,%d1
        or.l    %d1,%d7
        move.l  %d7,%d5                    /* (code<<16)|attr                 */
        moveq   #0,%d1
        move.w  %d0,%d1
        move.l  %d1,%d0                    /* x obj limpo                     */
        moveq   #0,%d1
        move.w  %d6,%d1
        move.l  %d1,%d6                    /* B limpo                         */
        moveq   #0,%d1
        move.w  %d2,%d1
        move.l  %d1,%d4                    /* y de tela, limpo e guardado     */
        moveq   #0,%d7
        move.w  %d0,%d7
        ori.w   #0xe000,%d7
        swap    %d7
        move.w  %d4,%d7
        addi.w  #16,%d7                    /* obj_y = y + 16                  */
        move.l  %d6,%d1
        sub.l   %d4,%d1                    /* d = B - y                       */
        bcs.w   .v37_vl_rabo
        addq.l  #1,%d1
        lsr.l   #4,%d1                     /* n                               */
        beq.w   .v37_vl_rabo
        move.l  %d1,%d4                    /* %d4 vira o contador do dbra     */
        move.l  %d6,%d2                    /* y final do laco: reusa B? nao:  */
        subq.l  #1,%d4
.v40k_vl_lp:
        cmpa.l  #GH_V38_LOWM,%a1
        bcs.s   .v40k_vl_w
        bra.s   .v40k_vl_p
.v40k_vl_w:
        move.l  %d7,(%a1)+
        move.l  %d5,(%a1)+
        addi.l  #16,%d7                    /* +16 px no campo y               */
.v40k_vl_p:
        dbra    %d4,.v40k_vl_lp
        move.l  %d7,%d2                    /* y de tela = obj_y - 16          */
        andi.l  #0x0000ffff,%d2
        subi.w  #16,%d2
        bra.w   .v37_vl_rabo
        .else
        move.w  %d2,%d1
        addi.w  #15,%d1                    /* y + 15                         */
        cmp.w   %d6,%d1                    /* <= B ? azulejo cabe inteiro     */
        bgt.s   .v37_vl_rabo
        move.w  %d2,%d1
        addi.w  #16,%d1                    /* obj_y = y + 16                  */
        WREC
        addi.w  #16,%d2
        bra.s   .v37_vl_lp
        .endif
.v37_vl_rabo:
        cmp.w   %d6,%d2                    /* y <= B ? ainda falta borda      */
        bgt.s   .v37_vl_fim
        move.w  %d6,%d1                    /* rabo alinhado embaixo: obj_y=B+1 */
        addq.w  #1,%d1
        WREC
.v37_vl_fim:
        rts

/* Um azulejo nos dois bancos.  Entrada: %d0 obj_x, %d1 obj_y, %d3 azulejo,
   %d5 attr (V40c: era %a4 - assim o laco pode ORAR os bits de bloco sem
   tocar no attr da caixa), %a1/%a2 cursores, %d4 contador.  Estourou OBJ_END:
   marca o corte e descarta - jamais escreve fora da area. */
.v37_put:
        cmpa.l  GH_V38_LIM,%a1              /* teto CORRENTE (pool baixo, V38)  */
        bcc.s   .v37_put_cut
        move.w  %d0,%d7
        ori.w   #0xe000,%d7                /* prioridade 7, a mesma do painel */
        .if GH_V40_MIR == 2
        move.w  %d7,(%a1)
        move.w  %d1,2(%a1)
        move.w  %d3,4(%a1)
        move.w  %d5,6(%a1)
        move.w  %d7,(%a2)
        move.w  %d1,2(%a2)
        move.w  %d3,4(%a2)
        move.w  %d5,6(%a2)
        .endif
        .if GH_V40_PROF
        addq.l  #1,GH_V40_TILES             /* perfil: azulejos de verdade      */
        .endif
        .if GH_V40_MIR == 0
        move.w  %d7,(%a1)
        move.w  %d1,2(%a1)
        move.w  %d3,4(%a1)
        move.w  %d5,6(%a1)
        .endif
        .if GH_V40_MIR == 1
        move.w  %d7,(%a2)
        move.w  %d1,2(%a2)
        move.w  %d3,4(%a2)
        move.w  %d5,6(%a2)
        .endif
        adda.l  #8,%a1
        adda.l  #8,%a2
        cmpi.b  #255,%d4
        bcc.s   .v37_put_out
        addq.b  #1,%d4
.v37_put_out:
        rts
.v37_put_cut:
        rts

        .align  2
/* As sete entradas desta rodada, 16 bytes cada:
     [0]  deslocamento ONDE MORA o offset da tabela, relativo a hbox  (tipo 0)
     [2]  deslocamento do id de caixa no frame de animacao            (tipo 0)
     [4]  shift do espaco (2 => *4, 4 => *16)                         (tipo 0)
     [6]  tipo: 0 = tabela na ROM, 1 = agarravel (RAM +0x6C),
          2 = alcance do agarrao (RAM +0x64)
     [8]  passada (0 golpe, 1 vulneros, 2 empurrao, 3 agarravel, 4 alcance)
     [10] slot de cor (0..5); o tipo 1 usa slot+1 quando o boneco esta no ar
     [12] reserva
     [14] 1 se e caixa de golpe (usa o byte "longe" em +5 dos parametros)
   V37b - ORDEM INVERTIDA (golpe primeiro).  Medido na fila com o HUD do Boxer
   LIGADO: em quadro cheio de sprite a sobra da fila e pequena (v37c1 soco1:
   sobraram ~53 registros e os dois retangulos completos custam 100), entao a
   questao nao e "se cabe", e "o que cabe".  Como o guardado agora e atomico
   (ou o retangulo inteiro, ou nada), a ordem define o sacrificio: o usuario
   usa a caixa para ver se um golpe corta o outro, logo o CONTORNO DO GOLPE e
   o essencial e o EMPURRAO e o que pode faltar num quadro lotado.  Antes
   vinha primeiro o empurrao e o que sumia no corte era justamente a hitbox.
   Nota: o "meio retangulo" que aparece no log velho (H completo, V cortado)
   era o efeito de nao existir guarda - o traco parava no meio da lateral. */
GH_V37_TBL:
        .word   0x0006, 0x000C, 0x0004, 0x0000, 0x0000, 0x0000, 0x0000, 0x0001 /* golpe    */
        .word   0x0000, 0x0008, 0x0002, 0x0000, 0x0001, 0x0001, 0x0000, 0x0000 /* vulnero1 */
        .word   0x0002, 0x0009, 0x0002, 0x0000, 0x0001, 0x0001, 0x0000, 0x0000 /* vulnero2 */
        .word   0x0004, 0x000A, 0x0002, 0x0000, 0x0001, 0x0001, 0x0000, 0x0000 /* vulnero3 */
        .word   0x0008, 0x000D, 0x0002, 0x0000, 0x0002, 0x0002, 0x0000, 0x0000 /* empurrao */
        .word   0x0000, 0x0000, 0x0000, 0x0001, 0x0003, 0x0003, 0x0000, 0x0000 /* agarravel*/
        .word   0x0000, 0x0000, 0x0000, 0x0002, 0x0004, 0x0005, 0x0000, 0x0000 /* alcance  */
        .align  2

/* =====================================================================
   V38.2 - A FALSA PERMUTA DE PAGINA (registrado para ninguem cair de novo).

   A escada de calibracao mediu attr1 -> "pagina 16", attr5 -> 20, attr9 -> 24,
   attr13 -> 28, attr16 -> 1, com 0/4/8/12/17/21/25/29 identicos: isso PARECE
   troca dos bits 0 e 4 do indice de cor, mas e artefato do CLASSIFICADOR: a
   caneta CPS-2 e 0xIRGB (R em 8-11) e o classificador lia 0xIBGR.  Trocar R e
   B num indice de 5 bits (2 nibbles de 2 bits) e exatamente trocar os bits 0 e
   4.  Confirmado no fonte do MAME: cps1_v.cpp:2760 `col = colour & 0x1f`
   (identidade attr -> pagina) e cps1_v.cpp:2632 (ordem R,G,B).  Ou seja, NAO
   existe permuta de pagina: o que existia era VERMELHO e AZUL trocados na
   tabela GH_V38_COL.  A GH_V38_SWAP tentada nesta rodada foi desfeita.       */

/* =====================================================================
   V38 - LINHAS DE PALETA DAS CAIXAS

   .v38_linha: devolve em %a4 o atributo (numero da linha) do slot %d6, ou
   flags com N=1 quando aquele slot ainda nao tem linha.  Usa %d7 e %a4 e nao
   toca em mais nada - por isso pode ser chamada no meio do calculo de uma
   caixa.  RTS nao mexe nas flags, entao o bmi do chamador vale.

   .v38_pal: chamada uma vez por quadro, antes de qualquer desenho.
     - HITBOX desligado: devolve as canetas guardadas (uma vez) e sai;
     - ligado: varre os registros do JOGO num banco (alternando A/B), junta as
       linhas em uso e, no quadro do banco B, decide as seis linhas.
   Decisao por slot: a linha anterior continua valendo se o jogo nao a usa e se
   nenhum outro slot a tomou (sticky, entao a cor nao fica saltando); senao
   devolvemos a antiga (so se ainda estiver com a NOSSA cor - se o jogo
   reescreveu a paleta do palco, o dono ja e dele de novo) e pegamos a primeira
   da lista de preferencia que estiver livre.  Cada linha e repintada todo
   quadro: o custo sao 12 movw e assim a gente sobrevive a troca de round.
   ===================================================================== */
.v38_linha:
        movea.l #GH_V38_LINES,%a4
        adda.l  %d6,%a4
        moveq   #0,%d7
        move.b  (%a4),%d7                  /* pagina do slot                    */
        ext.l   %d7
        bmi.s   .v38_linha_x
        movea.w %d7,%a4                    /* V38.2: attr = pagina (identidade)   */
.v38_linha_x:
        rts

        .align  2
.v38_pal:
        movem.l %d0-%d7/%a0-%a5,-(%sp)
/* "Ativo" e exatamente a condicao de desenhar: HITBOX ligado, menu fechado e
   luta em andamento.  Fora disso as linhas voltam para o jogo - senao
   ficariamos pintando uma linha que o modo attract ou a tela de victoria
   passaram a usar, e o grafico do jogo sairia com a nossa cor. */
        tst.b   GH_V37_HIT_ON
        beq.w   .v38_off
        tst.b   MENU_OPEN
        bne.w   .v38_off
        cmpi.w  #0x000a,0x00ff8008
        bne.w   .v38_off
        bra.w   .v38_on
.v38_off:
        tst.b   GH_V38_EST
        beq.w   .v38_ret                   /* ja estava desligado: nada a fazer */
        move.b  #0,GH_V38_YSAV             /* desligou: joga fora a trava do     */
        move.b  #0,GH_V38_YSAV+16          /* amarelo, senao ela volta acesa      */
        moveq   #0,%d0
.v38_rlp:
        movea.l #GH_V38_LINES,%a0
        adda.l  %d0,%a0
        moveq   #0,%d1
        move.b  (%a0),%d1
        ext.l   %d1
        bmi.s   .v38_rnext
        bsr.w   .v38_back
.v38_rnext:
        addq.l  #1,%d0
        cmpi.l  #GH_V38_NSL,%d0
        bcs.s   .v38_rlp
        move.l  #0,GH_V38_TAK                /* 4 bytes                         */
        clr.b   GH_V38_TAK+4
        clr.b   GH_V38_TAK+5
        move.b  #0,GH_V38_EST
        move.l  #0,GH_V38_MASK
        move.b  #0,GH_V38_BANK
        .if GH_V86_OK
/* V86c - o cache geometrico leva dentro o attr dos registros, e o attr e o
   NUMERO DA PAGINA de paleta que estas linhas ocupam.  Aqui as paginas voltam
   para o jogo, entao o stream gravado deixa de valer: sem isto, voltar de menu
   ou de KO reaproveitaria caixas apontando para pagina que agora e do jogo
   (cor errada, ou traco invisivel).  Custa duas instrucoes por TRANSICAO e
   nunca por quadro (o bloco so roda quando EST passa de 1 para 0). */
        clr.w   GH_V86_RAM+GH_V86_FLAG
        clr.w   GH_V86_RAM+GH_V86_BLK+GH_V86_FLAG
        .if     GH_V100_PS
        clr.w   GH_V100_RAM+GH_V100_FLAG1
        clr.w   GH_V100_RAM+GH_V86_BLK+GH_V100_FLAG1
        .endif
        .endif
        bra.w   .v38_ret
.v38_on:
/* V38.1 - PAGINAS FIXAS, SEM VARREDURA.

   Medido em v38p/v38q/v38r (mapa pixel a pixel dos PNG + PAL/SNAP/POOLLST):
   o retangulo sai fechado e no lugar certo e a paleta em RAM esta certa, mas
   as cores dos dois primeiros slots aparecem TROCADAS na tela em qualquer
   combinacao de pagina (2/3, 4/5, 15/17).  A unica explicacao consistente com
   os dados e o alocador dinamico: ele decide as linhas so a cada dois quadros
   (varre um banco por vez) e pode trocar uma pagina de dono de um quadro para
   o outro; a maquina monta a paleta no comeco do quadro e desenha os objetos
   no fim, entao o quadro exibido casa azulejos deste quadro com paleta do
   quadro anterior - e os dois slots que mais trocam (golpe e vulnero, porque
   o golpe aparece/some a cada frames ativos) ficam com as cores invertidas.

   Solucao: cada slot tem UMA pagina sua, para sempre.  Nada de varrer os
   registros do jogo (era o unico laço longo do modulo: ~1.000 ciclos/quadro),
   nada de decidir, nada de trocar dono.  Consequencias:
     - as cores nao podem mais inverter (pagina nunca muda de slot);
     - o custo por quadro cai para ~60 ciclos nas seis linhas;
     - o unico risco e o jogo pasar a usar uma dessas paginas em outro cenario
       e perder a cor: as paginas abaixo (15,17,18,19,20,22) nunca apareceram
       na lista "usadas pelo jogo" em 120 s de luta com super, agarrao,
       projeteis e HUD ligado, e o painel proprio usa 0,7,8,9,12,13,14,21.
   Quando HITBOX desliga, .v38_back devolve as canetas guardadas em SNAP,
   entao o jogo volta a ter as cores originais dessas paginas. */
        move.b  #1,GH_V38_EST
        move.l  #0,GH_V38_MASK
        movea.l #GH_V38_LINES,%a0
        movea.l #GH_V38_FIXO,%a1
        movea.l #GH_V38_TAK,%a4
        movea.l #GH_V38_SNAP,%a3
        movea.l #GH_V38_COL,%a5
        moveq   #0,%d0
.v38_flp:
/* LICAO 68000: move.b/move.w em registrador de dados NAO limpa os bits altos.
   Sem o moveq abaixo, %d1 chegava aqui valendo (pagina anterior << 5) e o byte
   novo só trocava os 8 bits baixos: o lsl #5 virava um deslocamento de ~0x2200,
   ou seja, paleta fora da area (ler = 0, escrever = nada) - as cinco ultimas
   linhas nao eram pintadas e as caixas sumiam da tela.  O codigo antigo ja usa
   o par moveq+move.b justamente por isso. */
        moveq   #0,%d1
        move.b  (%a1),%d1                  /* pagina do slot                    */
        move.b  %d1,(%a0)                  /* LINES[slot] = pagina (fixo)       */
        lsl.l   #5,%d1                     /* *32 bytes                         */
        movea.l #GH_V38_PAL,%a2
        adda.l  %d1,%a2                    /* ADDA: movea.l substituiria a base */
        tst.b   (%a4)
        bne.s   .v38_fpp                   /* primeiro uso: guarda o original   */
        move.w  (%a2),%d7
        move.w  %d7,(%a3)
        move.w  2(%a2),%d7
        move.w  %d7,2(%a3)
        move.b  #0xff,(%a4)
.v38_fpp:
        move.w  (%a5),%d7                  /* canetas 0 e 1 = cor do slot       */
        move.w  %d7,(%a2)
        move.w  %d7,2(%a2)
        adda.l  #1,%a0
        adda.l  #1,%a1
        adda.l  #1,%a4
        adda.l  #4,%a3
        adda.l  #2,%a5
        addq.l  #1,%d0
        cmpi.l  #GH_V38_NSL,%d0
        bcs.s   .v38_flp
        bra.w   .v38_ret

        .align  2
/* Pagina de paleta de cada slot (ordem de GH_V38_COL): vermelha, azul, verde,
   branca, quase-preta, amarela. */
GH_V38_FIXO:
        .byte   15, 17, 18, 19, 20, 22
        .align  2
        .align  2

/* Devolve a linha %d1 do slot %d0: so escreve se a caneta 0 ainda for NOSSA
   (se o jogo reescreveu a paleta do palco, o valor dele e que vale). */
.v38_back:
        move.l  %d1,%d3
        lsl.l   #5,%d3
        movea.l #GH_V38_PAL,%a2
        adda.l  %d3,%a2   /* ADDA: movea.l substituiria a base! */
        movea.l #GH_V38_COL,%a5
        move.l  %d0,%d3
        lsl.l   #1,%d3
        adda.l  %d3,%a5
        move.w  (%a5),%d7
        cmp.w   (%a2),%d7
        bne.s   .v38_b_x
        movea.l #GH_V38_SNAP,%a3
        move.l  %d0,%d3
        lsl.l   #2,%d3
        adda.l  %d3,%a3
        move.w  (%a3),%d7
        move.w  %d7,(%a2)
        move.w  2(%a3),%d7
        move.w  %d7,2(%a2)
.v38_b_x:
        movea.l #GH_V38_TAK,%a4
        move.l  %d0,%d3
        adda.l  %d3,%a4
        clr.b   (%a4)
        rts

.v38_ret:
        movem.l (%sp)+,%d0-%d7/%a0-%a5
        rts
        .align  1
/* Preferencia de linha (0 = fim da lista).  Exclui as linhas do nosso painel
   (0,7,8,9,12,13,14,21), as que os personagens costumam ocupar e - V38 - as
   paginas 2 e 3, que a maquina entrega invertidas para os nossos tracos. */
GH_V38_PREF:
/* V38: as paginas 2 e 3 NAO PODEM ENTRAR na lista.  Medido em v38p (mapa
   pixel a pixel de um retangulo fechado): azulejo com attr=3 exib a cor da
   pagina 2 e azulejo com attr=2 exib a cor da pagina 3 - as duas primeiras
   paginas utilizaveis da CPS-2 vao trocadas para o nosso grafico, enquanto
   4, 5, 15 e 17 batem certo.  Entao a preferencia comeca em 4. */
        .byte   15, 17, 18, 19, 20, 22, 23, 24, 27, 29, 31, 4, 5, 0
        .align  2
GH_V38_COL:
        .word   GH_V38_C_REDD, GH_V38_C_BLUED, GH_V38_C_GREND
        .word   GH_V38_C_WHITD, GH_V38_C_DARKD, GH_V38_C_YELWD
        .align  2

/* =====================================================================
   MENU - a aba BOXER virou MISC e ganhou a linha HITBOX (id global 7).
   Os ganchos substituem AS PROPRIAS CHAMADAS ja patchadas (menu-label /
   menu-value) e a queda de cycle_selected_option_v8 para o legacy: quando
   nao e o caso deles, seguem reto para a rotina original, sem truque de
   cabeca nem de flags.  Tudo tamanho-neutro (jsr abs.l e jmp abs.l).
   ===================================================================== */
        .align  2
gh_v37_label_hook_v37:
        cmpi.b  #2,MENU_TAB
        bne.s   .v37_l_back
        cmpi.b  #7,%d7
        bne.s   .v37_l_back
        lea     .v37_str_hitbox(%pc),%a0
        bra.w   copy_menu_string_v8
.v37_l_back:
        jmp     rev_menu_label_v11

        .align  2
gh_v37_value_hook_v37:
        cmpi.b  #2,MENU_TAB
        bne.s   .v37_v_back
        cmpi.b  #7,%d7
        bne.s   .v37_v_back
        tst.b   GH_V37_HIT_ON
        beq.s   .v37_v_off
        lea     .v37_str_on(%pc),%a0
        bra.w   copy_menu_string_v8
.v37_v_off:
        lea     .v37_str_off(%pc),%a0
        bra.w   copy_menu_string_v8
.v37_v_back:
        jmp     rev_menu_value_v11

/* cycle: no legacy, a aba 2 cai sempre no id 6 (HUD).  Aqui, aba 2 e linha
   diferente de 0 inverte o HITBOX.  NADA de registrador e tocado: o original
   usa %d0 como as teclas do manche (borda esquerda/direita), entao o gancho
   so lee memoria e salta para cycle_selected_option_v8 (que cuida da aba
   DUMMY e cai no legacy nos outros casos, exatamente como hoje). */
        .align  2
gh_v37_cycle_hook_v37:
        cmpi.b  #2,MENU_TAB
        bne.s   .v37_c_back
        tst.b   MENU_SEL
        beq.s   .v37_c_back                /* linha 0 continua sendo o HUD   */
        eori.b  #1,GH_V37_HIT_ON
        rts
.v37_c_back:
        bra.w   cycle_selected_option_v8

        .align  1
.v37_str_hitbox:
        .asciz  "HITBOX"
        .align  1
.v37_str_on:
        .asciz  "LIGADO"                 /*V37: mesmo vocabulario da linha HUD*/
        .align  1
.v37_str_off:
        .asciz  "DESLIGADO"
        .align  1
        .equ    GH_V37_DONE, 1


/* ---------------------------------------------------------------------
   V36 - LIMPEZA BARATA DA FILA (substitui clear_training_overlay no caminho
   que nao desenha o painel do Boxer).
   Antes: "lea OBJ_FIRST,%a1 / bsr clear_overlay_tail" andava pelas 179
   registros e gravava 8 zeros em CADA banco, todo quadro, mesmo quando nada
   tinha sido desenhado no quadro anterior.  Medido na V36 como o principal
   custo extra durante o replay do ghost: 179 registros x 2 bancos = 2864
   longs ~ 10 mil ciclos de 68000 por quadro, e o quadro de 60 Hz da CPS-2
   nao tem 10 mil ciclos sobrando -> a engine comecava a perder VBlank.
   Agora: limpa apenas [OBJ_FIRST, fim do quadro anterior).  Em regime
   permanente (mesma quantidade de desenho) o custo e o proporcional ao que
   se desenhou de qualquer jeito; quando nada e desenhado, a area ja esta
   limpa e o laco nem roda.  Os outros dois caminhos (painel do Boxer e menu)
   continuam com clear_overlay_tail integral e por isso nao dependem deste
   rastro para nada: quem escreve alem do rastro e só o painel, e ele proprio
   limpa a sobra.
   Entrada: nenhuma.  Saida: %a1 = OBJ_FIRST (primeiro registro livre), %d0/%a0
   %a2/%a3 destruidos - por isso o movem.  Nao toca em %a1 do chamador alem
   disso, nem em paleta, nem em flags.
   ------------------------------------------------------------------- */
gh_v37_trim_v37:
        movem.l %d0-%d2/%a0/%a2/%a3,-(%sp)
/* V40 - a varredura do pool baixo (GH_V38_PLOW) saiu daqui.  Ela zerava os
   registros no comeco do quadro e o desenho regrava exatamente os mesmos
   registros logo em seguida: 136 leituras+zeramentos por quadro deitados fora.
   A limpeza agora e delta no fim do desenho (.v37_plow_ok) e total na transicao
   (.v37_saida_off).  GH_V38_PLOW nao e mais zerado aqui: zerar aqui quebraria a
   comparacao old/new do proximo quadro e deixaria azulejos velhos na tela. */
.v37_trim_hi:
        .if GH_V40_TSWEEP
        moveq   #0,%d0
        movea.l #OBJ_FIRST,%a1
        move.w  #178,%d1                      /* 179 registros */
.v37_trim_full:
        move.l  %d0,(%a1)+
        move.l  %d0,(%a1)+
        dbra    %d1,.v37_trim_full
        bra.s   .v37_trim_nada
        .endif
        moveq   #0,%d0
        move.b  GH_V37_PREV,%d0             /* registros usados no ultimo quadro */
        beq.s   .v37_trim_nada
        movea.l #OBJ_FIRST,%a1
        movea.l %a1,%a0                     /* fim = OBJ_FIRST + 8*%d0         */
        mulu.w  #8,%d0
        adda.w  %d0,%a0
        movea.l #OBJ_FIRST,%a1
        movea.l %a1,%a2
        adda.l  #0x8000,%a2             /* V40: so com GH_V40_MIR           */
.v37_trim_lp:
        cmpa.l  %a0,%a1
        bcc.s   .v37_trim_nada
        clr.l   (%a1)
        clr.l   4(%a1)
        .if GH_V40_MIR
        clr.l   (%a2)
        clr.l   4(%a2)
        .endif
        adda.l  #8,%a1
        .if GH_V40_MIR
        adda.l  #8,%a2
        .endif
        bra.s   .v37_trim_lp
.v37_trim_nada:
        movea.l #OBJ_FIRST,%a1              /* comeca do comeco: nada pendente */
        movem.l (%sp)+,%d0-%d2/%a0/%a2/%a3   /* PAR do push acima: 6 registradores */
        rts


/* ---------------------------------------------------------------------
   V36 - idem, mas para o caminho do MENU: o menu desenha do comeco da fila e
   usa clear_overlay_tail para apagar a sobra.  Aqui so anotamos onde parou e
   entregamos para a rotina original, que anda com %a1 ate o teto.  Tamanho
   identico no chamador (bsr.w em ambos os casos), por isso nao desloca
   nenhum endereco travado.
   ------------------------------------------------------------------- */
gh_v37_menotail_v37:
        move.l  %a1,%d0
        sub.l   #OBJ_FIRST,%d0
        lsr.l   #3,%d0
        cmpi.l  #179,%d0
        bls.s   .v37_menu_prev_ok
        move.l  #179,%d0
.v37_menu_prev_ok:
        move.b  %d0,GH_V37_PREV
        clr.l   GH_V49_TAILPC           /* V49: o menu mexe na fila inteira e fecha
                                             com a varredura completa; o rastro do
                                             painel do Boxer deixa de valer e o
                                             primeiro quadro depois dele varre o
                                             pool todo, como varria antes. */
        jmp     clear_overlay_tail

/* =====================================================================
   V46 -- ARESTAS ASSADAS (chamadas por .v37_rect quando GH_V46_BAKED = 1).

   Registro de objeto CPS-2 = [x, y, code, attr] e o bloco consome
   code + nxs + 0x10*nys (MAME cps2.cpp:909), com nx = ((attr>>8)&15)+1 e
   ny = ((attr>>12)&15)+1.  No bolso assado do grupo C os 15 codigos a partir
   de 0x1C0D1 SAO tracos horizontais consecutivos e os 6 codigos
   0x1C120 + 0x10*k SAO tracos verticais, entao

       borda horizontal de ate 240 px  ->  1 registro
       borda vertical   de ate  96 px  ->  1 registro

   contra 1 registro a cada 16 px no caminho velho (medido com
   reversal_impl/mame_v45_mrec.lua: as caixas custavam +128 registros/quadro).
   Codigos >= 0x10000 precisam do bit 16, que so existe no bit 13 do Y -> todo
   registro assado usa V45_YEXT (0x2000 no campo y).

   Registradores: %d0 x, %d2 y, %d3 long1 base, %d5 resto, %d6 R/B, %d7 campo
   nx/ny, %d1 scratch, %a1 cursor do pool, %a4 linha de paleta, %d4 contador de
   registros do quadro -- exatamente o contrato do WREC com GH_V40_MIR = 0.
   =====================================================================*/
        .align  2
.v46_hline:
/* Entrada: %d0 = L, %d6 = R, %d2 = y (tela), %a4 = attr.  Mesma regra de
   precisao da V37b: NENHUM pixel passa de R.  Os azulejos inteiros avancam de
   L; o que sobra (< 16 px) e UM azulejo alinhado na DIREITA, entao a sobra
   vaza para tras, por dentro do boneco, nunca para o alcance do golpe. */
        andi.l  #0xffff,%d0
        andi.l  #0xffff,%d6
        andi.l  #0xffff,%d2
       move.l  %d6,%d5
       sub.l   %d0,%d5
       blt     .v46_h_fim               /* R < L: nao ha o que desenhar (rotulo longe) */
       addq.l  #1,%d5                   /* w = R - L + 1 */
        addi.l  #64,%d0                  /* obj_x = screen_x + 64 */
       addq.l  #1,%d2                   /* obj_y: o traco pinta a linha 15 */
       ori.l   #V45_YEXT,%d2            /* bit16 do code mora no bit13 do y */
       move.l  #(V45_H0_CODE << 16),%d3
       move.l  %a4,%d7                  /* AND/OR/EOR nao aceitam %aN direto */
       or.l    %d7,%d3                  /* long1 = (code<<16)|linha, sem nx */
.v46_h_lp:
        cmpi.l  #16,%d5
        bcs.s   .v46_h_rabo              /* falta menos de um azulejo */
        move.l  %d5,%d7
        lsr.l   #4,%d7                   /* nt = w / 16 azulejos inteiros */
        cmpi.l  #V45_HNT,%d7
        bcs.s   .v46_h_go
        moveq   #V45_HNT,%d7             /* teto da faixa: 15 azulejos */
.v46_h_go:
        cmpa.l  GH_V38_LIM,%a1           /* guarda de teto: nunca escreve fora */
        bcc.s   .v46_h_fim
       move.l  %d0,%d1
       swap    %d1                      /* 68000 nao faz shift immediato > 8 */
       ori.l   #0xe0000000,%d1          /* prioridade 7, como no WREC */
       add.l   %d2,%d1
       PWRITE %d1
        subq.l  #1,%d7
        lsl.l   #8,%d7                   /* campo nx = (nt-1) << 8 */
        move.l  %d3,%d1
        or.l    %d7,%d1
        PWRITE %d1
        addq.b  #1,%d4
        lsr.l   #8,%d7                   /* volta para nt-1 */
        addq.l  #1,%d7
        lsl.l   #4,%d7                   /* px cobertos = nt * 16 */
        sub.l   %d7,%d5
        add.l   %d7,%d0
        bra.s   .v46_h_lp
.v46_h_rabo:
        tst.l   %d5
        beq.s   .v46_h_fim               /* fechou exato: nao ha sobra */
        cmpa.l  GH_V38_LIM,%a1
        bcc.s   .v46_h_fim
       move.l  %d6,%d1                  /* obj_x = R + 64 - 15 */
       addi.l  #64-15,%d1
       swap    %d1
       ori.l   #0xe0000000,%d1
        add.l   %d2,%d1
        PWRITE %d1
        PWRITE %d3               /* nx = ny = 0: um azulejo so */
        addq.b  #1,%d4
.v46_h_fim:
        rts

.v46_vline:
/* Entrada: %d0 = x, %d2 = y corrente, %d6 = B (tela), %a4 = attr.  O azulejo
   pinta a COLUNA 0 nas 16 linhas -> obj_y = y + 16, e nada passa de B: o
   ultimo e alinhado embaixo (obj_y = B + 1) e a sobra vaza para cima. */
        andi.l  #0xffff,%d0
        andi.l  #0xffff,%d2
        andi.l  #0xffff,%d6
       move.l  %d6,%d5
       sub.l   %d2,%d5
       blt     .v46_v_fim               /* idem: B acima de y, nada a desenhar */
       addq.l  #1,%d5                   /* h = B - y + 1 */
        addi.l  #64,%d0
        ori.l   #V45_YEXT,%d2
       move.l  #(V45_VCOL << 16),%d3
       move.l  %a4,%d7                  /* idem: OR nao aceita %aN direto */
       or.l    %d7,%d3                  /* long1 sem o campo ny */
.v46_v_lp:
        cmpi.l  #16,%d5
        bcs.s   .v46_v_rabo
        move.l  %d5,%d7
        lsr.l   #4,%d7                   /* nt */
        cmpi.l  #V45_VCOLN,%d7
        bcs.s   .v46_v_go
        moveq   #V45_VCOLN,%d7           /* teto da cadeia stride-16: 6 */
.v46_v_go:
        cmpa.l  GH_V38_LIM,%a1
        bcc.s   .v46_v_fim
       move.l  %d0,%d1
       swap    %d1
       ori.l   #0xe0000000,%d1
       add.l   %d2,%d1
       addi.l  #16,%d1                  /* obj_y = y + 16 */
        PWRITE %d1
       subq.l  #1,%d7
       lsl.l   #8,%d7                   /* campo ny = (nt-1) << 12, em dois passos */
       lsl.l   #4,%d7
       move.l  %d3,%d1
       or.l    %d7,%d1
       PWRITE %d1
       addq.b  #1,%d4
       lsr.l   #8,%d7
       lsr.l   #4,%d7
       addq.l  #1,%d7
       lsl.l   #4,%d7
        sub.l   %d7,%d5
        add.l   %d7,%d2
        bra.s   .v46_v_lp
.v46_v_rabo:
        tst.l   %d5
        beq.s   .v46_v_fim
        cmpa.l  GH_V38_LIM,%a1
        bcc.s   .v46_v_fim
       move.l  %d0,%d1
       swap    %d1
       ori.l   #0xe0000000,%d1
       add.l   %d6,%d1
       addq.l  #1,%d1                   /* obj_y = B + 1 */
        ori.l   #V45_YEXT,%d1
        PWRITE %d1
        PWRITE %d3
        addq.b  #1,%d4
.v46_v_fim:
        rts


        .if     GH_V86_OK
/* =====================================================================
   V86 - CAMINHO RAPIDO DAS CAIXAS (cache de pose por lutador).

   Contrato de registrador (linha 536 deste arquivo): %a1 = cursor do pool,
   %d4 = contador de registros e %a3 = passada estao VIVOS o quadro inteiro;
   %a6 = bloco do lutador e %a2 = bloco de cache sao recarregados por .v86_um
   antes de cada chamada.  As rotinas abaixo so usam %d0..%d3/%d5/%d6 e
   %a0/%a4/%a5, que estao livres FORA do laco de desenho, e nunca tocam em
   %a1/%d4/%a3/%a6/%a2 a nao ser onde esta dito.  .v46_hline/.v46_vline usam
   %d6/%d7 como scratch: por isso o cache roda antes/depois delas, nunca
   dentro.
   ===================================================================== */

        .align  2
.v86_um:
/* Um lutador: tenta o cache; se falhar refaz as cinco passadas e grava.
   Entrada: %a1 = cursor do pool, %a2 = bloco de cache, %a6 = bloco do lutador.
   Saida: %a1/%d4 avancados dos tracos deste lutador nos DOIS caminhos. */
        jsr     .v86_try
        tst.l   %d0
        bne.w   .v86_um_fim
        move.l  #0x7fff8000,GH_V86_BB        /* minL=+inf, maxR=-inf             */
        move.l  #0x7fff8000,GH_V86_BB+4      /* minT=+inf, maxB=-inf             */
        move.b  #1,GH_V86_BB+GH_V86_ACT      /* liga o coletor de bbox           */
        move.l  %a2,GH_V86_CURBLK            /* .v86_store precisa da base        */
        lea     GH_V86_HDR(%a2),%a2          /* %a2 = cursor do espelho (PWRITE)  */
        movea.l #0,%a3                       /* passada corrente                 */
.v86_um_p:
        .if     GH_V100_SK234
        move.l  %a3,%d0
        cmpi.l  #2,%d0
        bcc.w   .v100_sk_next                /* PROBE: so refaz as passadas 0 e 1   */
        .endif
        .if     GH_V100_PROBE
        move.l  %a2,GH_V100_SNAP
        .endif
        .if     GH_V100_P
        move.l  %a3,%d2
        cmpi.l  #1,%d2
        beq.w   .v100_p1
        cmpi.l  #2,%d2
        beq.w   .v100_pskip
        cmpi.l  #3,%d2
        beq.w   .v100_pskip
        .endif
        jsr     .v37_lutador                 /* usa %a6 e %a3, avanca %a1 e %d4   */
        .if     GH_V100_P
.v100_pskip:
        .endif
        .if     GH_V100_PROBE
        move.l  %a2,%d1
        sub.l   GH_V100_SNAP,%d1
        lsr.l   #3,%d1                       /* registros = bytes / 8             */
        movea.l #GH_V100_PP,%a4
        cmp.b   (%a4,%a3.w),%d1              /* flags = d1 - mem                  */
        bcs.s   .v100_pp_next                /* d1 < mem: mantem o maximo         */
        beq.s   .v100_pp_next                /* d1 = mem: idem                    */
.v100_pp_upd:
        move.b  %d1,(%a4,%a3.w)
.v100_pp_next:
        .endif
        .if     GH_V100_SK234
.v100_sk_next:
        .endif
        move.l  %a3,%d0
        addq.l  #1,%d0
        movea.l %d0,%a3
        cmpi.l  #5,%d0
        bcs.w   .v86_um_p

        clr.b   GH_V86_BB+GH_V86_ACT         /* desliga o coletor                */
        .if     GH_V97_FMISS == 2
        jmp     .v86_um_fim
        .else
        jmp     .v86_store
        .endif
.v86_um_fim:
        rts
        .if     GH_V100_P
        .align  2
.v100_p1:
        movea.l GH_V86_CURBLK,%a4            /* base real do bloco                  */
        move.w  GH_V86_CNT(%a4),%d1          /* registros do frame anterior         */
        lsl.l   #1,%d1                       /* longs = 2 x registros               */
        lsl.l   #2,%d1                       /* bytes = 4 x longs = 8 x rec         */
        adda.l  %d1,%a2
        bra.w   .v100_pskip
        .endif


        .align  2
.v86_try:
/* Devolve %d0 != 0 se os registros do quadro anterior foram copiados para a
   fila (chave identica e translacao legitima); %d0 = 0 se tem de refazer.
   Nao mexe em %a1 quando devolve zero. */
        .if     GH_V97_FMISS
/* V97 - SONDA: nunca tenta o cache.  Reconstruir todo quadro e o caminho
   ORIGINAL (caixa sempre fresca); o que sai daqui e a chave e os cmp.l. */
        bra.w   .v86_t_miss
        .endif
        moveq   #0,%d0
        move.w  GH_V86_FLAG(%a2),%d1         /* assinatura do bloco (0xA5xx)      */
        andi.w  #0xff00,%d1
        cmpi.w  #0xa500,%d1
        .if     GH_V100_PROBE
        bne.w   .v100_flagbad
        .else
        bne.w   .v86_t_no                    /* nunca gravado / invalido          */
        .endif
        .if     GH_V88_DIAG & 2
/* V88 - ablacao 2: pula .v86_key e os sete cmp.l, assume acerto com delta zero
   (desenha os registros gravados na posicao de quando foram gravados). */
        moveq   #0,%d6
        bra.w   .v86_t_vivo
        .endif
        .if     GH_V88_KEY
/* V88 - chave crua v2: devolve %d0=1 com %d6 = delta empacotado ja pronto para a
   copia (e a trava da amarela ja descontada).  Nao existe laco de comparacao,
   nao existe espelho no KBUF e nao existe leitura de ROM no caminho rapido. */
        jsr     .v88_ck
        tst.l   %d0
        beq.w   .v86_t_miss
        bra.w   .v86_t_vivo
        .else
        .if     GH_V99_INLINE
/* V99 - chave fusa da: le, compara, descarta.  Sem KBUF no caminho do acerto.
   Packing identico ao ramo RAW de .v86_key (o build liga GH_V92_RAW=1 junto).
   Livres aqui: %d0..%d3, %d5..%d7, %a0, %a4, %a5.  Vivos proibidos: %d4, %a1,
   %a2, %a3, %a6.  Ao sair: %d2=dx, %d3=dy assinados; %d6=delta ja no zero-delta. */
        move.l  0x001a(%a6),%a5              /* roteiro do frame de animacao       */
        move.l  %a5,%d0
        sub.l   #0x00100000,%d0
        cmp.l   #0x00300000,%d0
        bcc.w   .v86_t_miss                  /* anim fora da ROM: refaz sempre     */
        move.l  8(%a5),%d0                   /* K0 = 8,9,A,C (packing RAW)         */
        move.b  0x0c(%a5),%d0
        cmp.l   GH_V86_KEY(%a2),%d0
        bne.w   .v86_t_miss
        .if     GH_V99_SKIP & 2
        .else
        move.l  0x0034(%a6),%d1              /* K1 = tabelas do personagem         */
        move.l  %d1,%d0
        sub.l   #0x00100000,%d0
        cmp.l   #0x00300000,%d0
        bcc.w   .v86_t_miss                  /* hbox fora da ROM                   */
        cmp.l   GH_V86_KEY+4(%a2),%d1
        bne.w   .v86_t_miss
        move.l  0x0064(%a6),%d3              /* K2 = hval/vval do agarrao          */
        cmp.l   GH_V86_KEY+8(%a2),%d3
        bne.w   .v86_t_miss
        move.l  0x0068(%a6),%d5              /* K3 = hrad/vrad do agarrao          */
        cmp.l   GH_V86_KEY+12(%a2),%d5
        bne.w   .v86_t_miss
        move.l  0x006c(%a6),%d0              /* K4 = hrad/vrad do agarravel        */
        cmp.l   GH_V86_KEY+16(%a2),%d0
        bne.w   .v86_t_miss
        .endif
        moveq   #0,%d0
        move.b  0x0003(%a6),%d0              /* K5: modo                           */
        moveq   #0,%d1
        move.b  0x0012(%a6),%d1              /*      flip_x                        */
        lsl.l   #8,%d1
        or.l    %d1,%d0
        .if     GH_V99_SKIP & 4
        ori.l   #0x00010000,%d0              /* amarela fixa: so atribui custo */
        .else
        move.l  %d3,%d1
        or.l    %d5,%d1
        bne.w   .v99_am1                     /* campo vivo: amarela desenhada      */
        move.l  %a6,%d1
        sub.l   #GH_V37_PL1,%d1
        lsr.l   #8,%d1
        lsr.l   #2,%d1
        lsl.l   #4,%d1
        movea.l #GH_V38_YSAV,%a0
        adda.l  %d1,%a0
        tst.b   GH_V38_YTMR(%a0)
        beq.w   .v99_am0
.v99_am1:
        moveq   #1,%d1
        bra.w   .v99_ams
.v99_am0:
        moveq   #0,%d1
.v99_ams:
        lsl.l   #8,%d1
        lsl.l   #8,%d1
        or.l    %d1,%d0
        move.l  0x000a(%a5),%d1              /* empurrao: RAW (ror + mascara)      */
        ror.l   #8,%d1
        andi.l  #0xff000000,%d1
        or.l    %d1,%d0
        .endif
        cmp.l   GH_V86_KEY+20(%a2),%d0
        bne.w   .v86_t_miss
        .if     GH_V99_SKIP & 1
        .else
        move.b  0x0143(%a6),%d0              /* K6: quatro porteiros, byte a byte  */
        cmp.b   GH_V86_KEY+24(%a2),%d0
        bne.w   .v86_t_miss
        move.b  0x0181(%a6),%d0
        cmp.b   GH_V86_KEY+25(%a2),%d0
        bne.w   .v86_t_miss
        move.b  0x01a1(%a6),%d0
        cmp.b   GH_V86_KEY+26(%a2),%d0
        bne.w   .v86_t_miss
        move.b  0x01bf(%a6),%d0
        cmp.b   GH_V86_KEY+27(%a2),%d0
        bne.w   .v86_t_miss
        .endif
        move.w  0x0006(%a6),%d0              /* posx de tela agora                 */
        sub.w   GH_V37_ESQ,%d0
        ext.l   %d0
        move.l  %d0,%d2
        move.w  0x000a(%a6),%d0              /* base_y agora                       */
        neg.w   %d0
        addi.w  #239,%d0
        add.w   GH_V37_TOP,%d0
        ext.l   %d0
        move.l  %d0,%d3
        sub.l   GH_V86_X0(%a2),%d2           /* dx                                 */
        sub.l   GH_V86_Y0(%a2),%d3           /* dy                                 */
        .if     GH_V99_SKIP & 8
        moveq   #0,%d6
        bra.w   .v86_t_vivo                  /* SONDA: translado por inteiro fora  */
        .endif
        bra.w   .v99_dxdy
        .else
        jsr     .v86_key                     /* monta KBUF (posx, base_y, K0..K6) */
        .if     GH_V98_UNRL
/* V98 - CONFERENCIA DESTACADA: mesmos sete long, sem indexador nem dbra.
   So compare: %a5 nao e usado depois da conferencia no caminho do acerto. */
        move.l  GH_V86_KBUF+8,%d1
        cmp.l   GH_V86_KEY(%a2),%d1
        bne.w   .v86_t_miss
        move.l  GH_V86_KBUF+12,%d1
        cmp.l   GH_V86_KEY+4(%a2),%d1
        bne.w   .v86_t_miss
        move.l  GH_V86_KBUF+16,%d1
        cmp.l   GH_V86_KEY+8(%a2),%d1
        bne.w   .v86_t_miss
        move.l  GH_V86_KBUF+20,%d1
        cmp.l   GH_V86_KEY+12(%a2),%d1
        bne.w   .v86_t_miss
        move.l  GH_V86_KBUF+24,%d1
        cmp.l   GH_V86_KEY+16(%a2),%d1
        bne.w   .v86_t_miss
        move.l  GH_V86_KBUF+28,%d1
        cmp.l   GH_V86_KEY+20(%a2),%d1
        bne.w   .v86_t_miss
        move.l  GH_V86_KBUF+32,%d1
        cmp.l   GH_V86_KEY+24(%a2),%d1
        bne.w   .v86_t_miss
        .else
        movea.l #GH_V86_KBUF+8,%a5
        lea     GH_V86_KEY(%a2),%a4
        moveq   #6,%d5
.v86_t_k:
        move.l  (%a4)+,%d1
        cmp.l   (%a5)+,%d1
        .if     GH_V93_FORCE
        bne.w   .v93_for
        .else
        .if     GH_V100_PROBE
        bne.w   .v100_kmis
        .else
        bne.w   .v86_t_miss
        .endif
        .endif
        dbra    %d5,.v86_t_k
        .endif
        .endif
        .if     GH_V100_PROBE
        bra.w   .v100_after                  /* bypass: o loop exausto CAI aqui   */
        .align  2
.v100_flagbad:
        ori.b   #0x80,GH_V100_MD
        bra.w   .v86_t_no
.v100_kmis:
        moveq   #6,%d1
        sub.b   %d5,%d1
        bset    %d1,GH_V100_MD
        bra.w   .v86_t_miss
.v100_after:
        .endif
        .if     GH_V93_FORCE
/* V93 - SONDA: nunca refaz pelo caminho da conferencia.  Reusa o bloco gravado
   deslocado pela diferenca de posicao, exatamente como o acerto com delta faz,
   e sai por .v86_t_vivo.  Um .v86_k_ruim (pose fora da faixa) continua caindo no
   rebuild de verdade, entao KBUF sempre esta inteiro quando .v93_for roda. */
.v93_for:
        move.l  GH_V86_KBUF,%d2              /* posx de tela agora                */
        sub.l   GH_V86_X0(%a2),%d2           /* dx                                */
        move.l  GH_V86_KBUF+4,%d3            /* base_y agora                      */
        sub.l   GH_V86_Y0(%a2),%d3           /* dy                                */
        move.l  %d2,%d6                      /* dx: 16 voltas para o word de cima  */
        lsl.l   #8,%d6
        lsl.l   #8,%d6
        and.l   #0x0000ffff,%d3
        or.l    %d3,%d6
        bra.w   .v86_t_vivo
        .endif
        .endif
        .if     GH_V88_DIAG & 32
/* V88 - ablacao 32: chave feita; pula a conta do delta e as quatro confericoes
   de bbox (copia na posicao gravada).  Isola o custo da VALIDACAO do
   translade, que e o que sobra depois da chave. */
        moveq   #0,%d6
        bra.w   .v86_t_vivo
        .endif
        .if     GH_V88_KEY == 0
/* Chave igual: o que muda e a posicao.  dx/dy assinados; o delta empacotado
   (dx<<16)|(dy&0xFFFF) e exato porque obj_y mora no word de baixo e nunca
   transborda, entao o carry jamais contamina o x. */
        .if     GH_V99_INLINE
.v99_dxdy:
        .else
        move.l  GH_V86_KBUF,%d2              /* posx de tela agora                */
        move.l  GH_V86_KBUF+4,%d3            /* base_y agora                      */
        sub.l   GH_V86_X0(%a2),%d2           /* dx                                */
        sub.l   GH_V86_Y0(%a2),%d3           /* dy                                */
        .endif
        move.l  %d2,%d1
        or.l    %d3,%d1
        bne.w   .v86_t_move
        moveq   #0,%d6                       /* mesma posicao: copia pura, sem clamp
                                                nenhum a conferir -- mesma entrada,
                                                mesma saida                       */
        bra.w   .v86_t_vivo
        .if     GH_V99_SKIP & 16
.v99_pack:
        move.l  %d2,%d6
        lsl.l   #8,%d6
        lsl.l   #8,%d6
        and.l   #0x0000ffff,%d3
        or.l    %d3,%d6
        bra.w   .v86_t_vivo
        .endif
.v86_t_move:
        .if     GH_V99_SKIP & 16
        bra.w   .v99_pack
        .endif
        tst.b   GH_V86_FLAG+1(%a2)           /* byte baixo: 0 = pode deslocar     */
        bne.w   .v86_t_miss                  /* gravado com clamp: so posicao idem*/
        move.w  GH_V86_BBOX+0(%a2),%d1       /* minL + dx >= 0                     */
        ext.l   %d1
        add.l   %d2,%d1
        bmi.w   .v86_t_miss
        move.w  GH_V86_BBOX+2(%a2),%d1       /* maxR + dx <= 383                   */
        ext.l   %d1
        add.l   %d2,%d1
        cmpi.l  #383,%d1
        bgt.w   .v86_t_miss
        move.w  GH_V86_BBOX+4(%a2),%d1       /* minT + dy >= 0                     */
        ext.l   %d1
        add.l   %d3,%d1
        bmi.w   .v86_t_miss
        move.w  GH_V86_BBOX+6(%a2),%d1       /* maxB + dy <= 223                   */
        ext.l   %d1
        add.l   %d3,%d1
        cmpi.l  #223,%d1
        bgt.w   .v86_t_miss
        move.l  %d2,%d6                      /* dx: 16 voltas para o word de cima  */
        lsl.l   #8,%d6
        lsl.l   #8,%d6
        and.l   #0x0000ffff,%d3
        or.l    %d3,%d6
        .endif
.v86_t_vivo:
        .if     GH_V88_KEY == 0
        .if     GH_V88_DIAG & 4
/* V88 - ablacao 4: so o `add.l` do delta sai (copia pura na posicao gravada). */
        moveq   #0,%d6
        .endif
/* Caixa amarela presa por trava: o caminho cheio descontaria GH_V38_YTMR a
   cada quadro em que o campo do jogo esta zerado.  Pulando o calculo tambem
   temos de descontar, senao a amarela ficava eterna (a fila e reemitida, mas
   o timer e estado).  Campo vivo = o proprio jogo recarrega a trava, entao
   aqui nao se faz nada. */
        .if     GH_V99_INLINE
/* No acerto fuso, KBUF nao foi montado: os campos vivos do bloco Valem, porque
   bateram agora mesmo com a chave gravada. */
        move.l  GH_V86_KEY+8(%a2),%d1
        or.l    GH_V86_KEY+12(%a2),%d1
        bne.w   .v86_t_tick0
        move.l  GH_V86_KEY+20(%a2),%d1
        and.l   #0x00ff0000,%d1
        beq.w   .v86_t_tick0
        .else
        move.l  GH_V86_KBUF+16,%d1           /* K2 = campo 0x64 (hval,vval)         */
        or.l    GH_V86_KBUF+20,%d1           /* K3 = campo 0x68 (hrad,vrad)         */
        bne.w   .v86_t_tick0
        move.l  GH_V86_KBUF+28,%d1           /* K5: bit 16 = amarela desenhada      */
        and.l   #0x00ff0000,%d1
        beq.w   .v86_t_tick0
        .endif
        move.l  %a6,%d1
        sub.l   #GH_V37_PL1,%d1              /* LICAO 68000: shift imediato 1..8    */
        lsr.l   #8,%d1
        lsr.l   #2,%d1                       /* 0x400 -> 1                          */
        lsl.l   #4,%d1                       /* recorde de 16 bytes                 */
        movea.l #GH_V38_YSAV,%a0
        adda.l  %d1,%a0
        subq.b  #1,GH_V38_YTMR(%a0)
        .endif
.v86_t_tick0:
        moveq   #0,%d5
        move.w  GH_V86_CNT(%a2),%d5          /* n registros gravados                */
        .if     GH_V93_HALFSH
/* V93 - SONDA DE INCLINACAO: emite apenas 2^-GH_V93_HALFSH dos registros do
   bloco (com 6, zero).  Menos traco na tela, mesmo caminho de copia: %d3 e %d5
   vao juntos, entao o contador do quadro e o cursor fecham certos.  Com o
   harness corrigido (cfg/nvram zerados) DIAG=2, DIAG=56, GH_V92_HIT, RAW e
   HALFSH=1/2 deram todos 42 => o quadro nao esta na chave nem no rebuild. */
        lsr.l   #GH_V93_HALFSH,%d5
        .endif
        move.l  %d5,%d3
        tst.l   %d6
        bne.w   .v86_t_stat1
        addq.l  #1,GH_V86_STAT+0
        bra.w   .v86_t_stat2
.v86_t_stat1:
        addq.l  #1,GH_V86_STAT+4
.v86_t_stat2:
        lea     GH_V86_HDR(%a2),%a0          /* primeiros 8 bytes do HDR = registros*/
        tst.l   %d5
        beq.w   .v86_t_done
        .if     GH_V94_ZD
/* V94 - translacao nula: os registros do quadro anterior ainda valem (o pool
   baixo nao e varrido, so a sobra).  %a1 precisa avancar igual, senao o cursor
   devolvido ao jogo sai errado e a fila pisa o overlay. */
        tst.l   %d6
        bne.s   .v94_zsegue
        move.l  %d5,%d2
        lsl.l   #3,%d2
        adda.l  %d2,%a1
        bra.w   .v94_zfim
.v94_zsegue:
        .endif
        .if     GH_V96_ZD2
/* V96 - SALTO PROVO.  %d3 = n, %a1 = destino deste bloco, %a2 = base do bloco
   (P1 = GH_V86_RAM).  Os tres requisitos do salto:
     delta zero, mesmo destino do ultimo write, mesmo n do ultimo write, valido.
   Nao tocar em %d0 (cursor no fim), %d1 (scratch do laco), %d3, %d4 (azulejos),
   %d5 (=n-1 depois), %d6 (delta), %a0 (fonte), %a2 (base), %a6 (lutador). */
        tst.l   %d6
        bne.w   .v96_escreve
        cmpa.l  #GH_V86_RAM,%a2
        bne.w   .v96_p2
        cmp.l   GH_V96_ST1,%a1
        bne.w   .v96_escreve
        cmp.b   GH_V96_ST1N,%d3
        bne.w   .v96_escreve
        cmpi.b  #0xa5,GH_V96_ST1V
        bne.w   .v96_escreve
        bra.s   .v96_pula
.v96_p2:
        cmp.l   GH_V96_ST2,%a1
        bne.w   .v96_escreve
        cmp.b   GH_V96_ST2N,%d3
        bne.w   .v96_escreve
        cmpi.b  #0xa5,GH_V96_ST2V
        bne.w   .v96_escreve
.v96_pula:
        addq.w  #1,GH_V96_SKIPS
        move.l  %d3,%d2                     /* n*8: %a1 precisa avancar igual ao   */
        lsl.l   #3,%d2                      /* laco, senao o cursor devolvido ao   */
        adda.l  %d2,%a1                     /* jogo sai curto e a fila pisa o pool */
        bra.w   .v94_zfim
.v96_escreve:
        cmpa.l  #GH_V86_RAM,%a2
        bne.s   .v96_w2
        move.l  %a1,GH_V96_ST1
        move.b  %d3,GH_V96_ST1N
        move.b  #0xa5,GH_V96_ST1V
        bra.s   .v96_laco
.v96_w2:
        move.l  %a1,GH_V96_ST2
        move.b  %d3,GH_V96_ST2N
        move.b  #0xa5,GH_V96_ST2V
.v96_laco:
        .endif
        subq.l  #1,%d5
.v86_t_cp:
        .if     GH_V94_SLIM
/* V94 - COPIA MAGRA: so o long de coordenada e escrito (o par code/attr ja esta
   no pool desde o ultimo rebuild e o bloco em cache nao muda de azulejo).
   %d5 = n-1.  Grupos de 4 com deslocamento imediato + resto de 1:
     n=4 -> 0 grupos + 4 singles | n=5 -> 1 grupo + 1 single | n=8 -> 1 + 4.
   Registradores vivos que NAO podemos tocar: %d3 (=n, usado no add.w de baixo),
   %d4 (contador de azulejos do quadro), %d6 (delta), %a2 (base do bloco). */
        move.l  %d5,%d2                    /* %d2 = n-1                          */
        lsr.l   #2,%d2                     /* %d2 = (n-1)>>2 = grupos de 4       */
        beq.s   .v94_sing
        move.l  %d2,%d0                    /* %d0 = voltas do laco de 4          */
        subq.l  #1,%d0
.v94_slp:
        move.l  0(%a0),%d1
        add.l   %d6,%d1
        move.l  %d1,0(%a1)
        move.l  8(%a0),%d1
        add.l   %d6,%d1
        move.l  %d1,8(%a1)
        move.l  16(%a0),%d1
        add.l   %d6,%d1
        move.l  %d1,16(%a1)
        move.l  24(%a0),%d1
        add.l   %d6,%d1
        move.l  %d1,24(%a1)
        adda.w  #32,%a0
        adda.w  #32,%a1
        dbra    %d0,.v94_slp
.v94_sing:
        move.l  %d5,%d0                    /* resto = ((n-1) & 3) + 1 registros  */
        and.l   #3,%d0
        addq.l  #1,%d0
        subq.l  #1,%d0                     /* dbra faz n-1 voltas                */
        bmi.s   .v94_sfim
.v94_srlp:
        move.l  (%a0),%d1
        add.l   %d6,%d1
        move.l  %d1,(%a1)
        adda.w  #8,%a0
        adda.w  #8,%a1
        subq.l  #1,%d0
        bne.s   .v94_srlp
.v94_sfim:
        .else
        .if     GH_V88_DIAG & 1
        adda.l  #8,%a0                      /* V88 - ablacao 1: roda o laco sem */
        adda.l  #8,%a1                      /* escrever nada: o pool fica com os */
        dbra    %d5,.v86_t_cp                /* registros do quadro anterior.     */
        .else
        move.l  (%a0)+,%d1                   /* long de coordenada                  */
        add.l   %d6,%d1                    /* translada (dx<<16 | dy)              */
        .if     GH_V93_OFF
/* V93 - SONDA DA LISTA: o registro entra no pool com o mesmo codigo e o mesmo
   atributo, mas empurrado para fora da area visivel (x=384, y=224).  Se a fase
   0100 voltar a 41, o quadro e o que o JOGO faz com os objetos; se continuar
   42, o preco esta no nosso caminho quente.  Medido: OFF=1 -> 42, entao nao sao
   os pixels, e a emissao em si. */
        move.l  #0x00e00180,(%a1)+
        .else
        move.l  %d1,(%a1)+
        .endif
        move.l  (%a0)+,(%a1)+                /* long code/attr: nao muda nunca       */
        dbra    %d5,.v86_t_cp
        .endif
        .endif
.v94_zfim:
        add.w   %d3,%d4                      /* contador de registros do quadro      */
.v86_t_done:
        moveq   #1,%d0
        rts
.v86_t_miss:
        addq.l  #1,GH_V86_STAT+8
        .if     GH_V100_PROBE
        addq.w  #1,GH_V100_MFR
        .endif
        .if     GH_V92_HIT
/* V92 - sonda: a chave foi montada e comparada de verdade (o contador de miss
   acima tambem), mas em vez de refazer as cinco passadas nos vamos pelo caminho
   do acerto com delta zero.  Isola o preco dos REBUILDS do preco da CHAVE. */
        moveq   #0,%d6
        bra.w   .v86_t_vivo
        .endif
        moveq   #0,%d0
.v86_t_no:
        rts

        .align  2
        .if     GH_V88_KEY
.v88_ck:
/* =====================================================================
   V88 - CHAVE CRUA v2 (GH_V88_KEY=1): PONTEIRO PRIMEIRO.

   Atribuicao medida nesta sessao (docs/V88_CAIXAS_ZERO.md, sondas
   GH_V88_DIAG 1/2/4/8/16/32/56 e orcamento calibrado com GH_V88_SPIN): com o
   cache da V86 ligado o +1 que sobra na fase 0100 esta na CONSTRUCAO DA CHAVE,
   e dentro dela pesam tres coisas -- a leitura do frame de animacao em ROM, os
   quatro bytes porteiros e a conta+conferencia do translado.  Cada uma sozinha
   nao compra nada; as tres juntas compram (DIAG=56 -> 41).  Esta chave ataca as
   tres:

     1. PONTEIRO ANTES DOS IDS.  O frame de animacao mora em ROM e ROM nao muda
        nunca: se o ponteiro 0x1a do lutador e o mesmo do quadro gravado, os ids
        sao iguais por construcao e NENHUMA leitura de ROM acontece.  Quando o
        ponteiro mudou, leem-se os dois longs do frame (8..B e C..F); se os ids
        casarem, o ponteiro novo e adotado no bloco e o proximo quadro cai no
        caminho rapido.  Mantem a taxa de acerto da chave-ponteiro da V86c sem
        pagar ROM em ~3/4 dos quadros.
     2. CAMPO POR CAMPO, 1 BYTE ONDE BASTA 1 BYTE, com saida antecipada: nada de
        empacotar com `lsl.l #8` e nada de espelho de nove longs no KBUF.
     3. TRANSLADO EM DUAS CONTAS.  No lugar de quatro conferencias assinadas de
        borda, o assar guarda dxlo/spanx/dylo/spany e o quadro quente faz
        `sub.l` + `cmp.l` + `bhi` por eixo: delta negativo vira gigante sem
        sinal e cai fora junto.
     4. A TRAVA DA AMARELA DESCONTA AQUI, UMA VEZ.  A V86 recalculava o endereco
        da trava duas vezes por quadro; aqui o endereco vem pronto no bloco
        (GH_V86_YPTR) e so e tocado quando a amarela do bloco esta viva e o
        campo do jogo morreu.

   Devolve %d0=1 com %d6 = (dx<<16 | dy) pronto para a copia, ou %d0=0 (quem
   conta o miss e o rotulo .v86_t_miss de .v86_try, como na V86).  Scratch:
   %d0..%d3, %d5, %d6, %a0, %a4, %a5.  Nao toca %a1, %a3, %d4 nem %a2.
   ===================================================================== */
        move.w  0x0006(%a6),%d2
        sub.w   GH_V37_ESQ,%d2
        ext.l   %d2
        sub.l   GH_V86_X0(%a2),%d2           /* dx agora                           */
        move.w  0x000a(%a6),%d3
        neg.w   %d3
        addi.w  #239,%d3
        add.w   GH_V37_TOP,%d3
        ext.l   %d3
        sub.l   GH_V86_Y0(%a2),%d3           /* dy agora                           */
        move.l  0x001a(%a6),%d1
        cmp.l   GH_V86_KEY+16(%a2),%d1
        beq.s   .v88_ck_ram                  /* mesmo frame de ROM: ids iguais     */
        .if     GH_V88_DIAG & 8
        bra.w   .v88_ck_no
        .endif
        move.l  %d1,%d5
        sub.l   #0x00100000,%d5
        cmp.l   #0x00300000,%d5
        bcc.w   .v88_ck_no                   /* pose fora da ROM: refaz sempre     */
        movea.l %d1,%a4
        move.l  8(%a4),%d5
        cmp.l   GH_V86_KEY+20(%a2),%d5
        bne.w   .v88_ck_no
        move.l  0x000c(%a4),%d5
        cmp.l   GH_V86_KEY+24(%a2),%d5
        bne.w   .v88_ck_no
        move.l  %d1,GH_V86_KEY+16(%a2)       /* adota o ponteiro novo              */
.v88_ck_ram:
        move.l  0x0034(%a6),%d1
        cmp.l   GH_V86_KEY+0(%a2),%d1
        bne.w   .v88_ck_no
        move.l  0x0064(%a6),%d1
        cmp.l   GH_V86_KEY+4(%a2),%d1
        bne.w   .v88_ck_no
        move.l  0x0068(%a6),%d5
        cmp.l   GH_V86_KEY+8(%a2),%d5
        bne.w   .v88_ck_no
        or.l    %d5,%d1                      /* %d1 vivo => campo do agarrao vivo  */
        move.l  0x006c(%a6),%d6
        cmp.l   GH_V86_KEY+12(%a2),%d6
        bne.w   .v88_ck_no
        move.b  0x0003(%a6),%d6
        cmp.b   GH_V86_KEY+28(%a2),%d6
        bne.w   .v88_ck_no
        move.b  0x0012(%a6),%d6
        cmp.b   GH_V86_KEY+29(%a2),%d6
        bne.w   .v88_ck_no
        .if     GH_V88_DIAG & 16
/* V88 - ablacao 16: pula os quatro bytes porteiros. */
        bra.w   .v88_ck_port
        .endif
        move.b  0x0143(%a6),%d6
        cmp.b   GH_V86_KEY+30(%a2),%d6
        bne.w   .v88_ck_no
        move.b  0x0181(%a6),%d6
        cmp.b   GH_V86_KEY+31(%a2),%d6
        bne.w   .v88_ck_no
        move.b  0x01a1(%a6),%d6
        cmp.b   GH_V86_KEY+32(%a2),%d6
        bne.w   .v88_ck_no
        move.b  0x01bf(%a6),%d6
        cmp.b   GH_V86_KEY+33(%a2),%d6
        bne.w   .v88_ck_no
.v88_ck_port:
/* amarela viva (0/1): mesma regra da V86 -- campo vivo OU trava viva. */
        moveq   #1,%d5
        tst.l   %d1
        bne.s   .v88_ck_ams
        movea.l GH_V86_YPTR(%a2),%a0
        tst.b   GH_V38_YTMR(%a0)
        bne.s   .v88_ck_ams
        moveq   #0,%d5
.v88_ck_ams:
        cmp.b   GH_V86_KEY+34(%a2),%d5
        bne.w   .v88_ck_no
/* translado em duas contas sem sinal */
        move.l  %d2,%d5
        or.l    %d3,%d5
        beq.w   .v88_ck_igual
        tst.b   GH_V86_FLAG+1(%a2)           /* gravado com clamp: so posicao idem */
        bne.w   .v88_ck_no
        move.l  %d2,%d5
        sub.l   GH_V86_RNG+0(%a2),%d5
        cmp.l   GH_V86_RNG+4(%a2),%d5
        bhi.w   .v88_ck_no
        move.l  %d3,%d5
        sub.l   GH_V86_RNG+8(%a2),%d5
        cmp.l   GH_V86_RNG+12(%a2),%d5
        bhi.w   .v88_ck_no
        move.l  %d2,%d6
        lsl.l   #8,%d6
        lsl.l   #8,%d6                       /* LICAO 68000: shift imediato 1..8   */
        and.l   #0x0000ffff,%d3
        or.l    %d3,%d6
        bra.s   .v88_ck_tick
.v88_ck_igual:
        moveq   #0,%d6
.v88_ck_tick:
/* Se o bloco gravou a amarela e o campo do jogo morreu, o caminho cheio teria
   descontado a trava neste quadro.  Descontar aqui, uma vez so, para a amarela
   nao virar eterna no cache. */
        tst.l   %d1
        bne.s   .v88_ck_fim
        tst.b   GH_V86_KEY+34(%a2)
        beq.s   .v88_ck_fim
        movea.l GH_V86_YPTR(%a2),%a0
        subq.b  #1,GH_V38_YTMR(%a0)
.v88_ck_fim:
        moveq   #1,%d0
        rts
.v88_ck_no:
        moveq   #0,%d0
        rts

        .align  2
.v88_fill:
/* V88 - assa a chave crua no bloco no caminho cheio (~0,7% dos quadros).  %a2 =
   base do bloco; %d5 (nrec) e %a1/%a3 NAO sao tocados.  %a6 e recarregado a
   partir de GH_V86_CURBLK porque .v37_lutador nao promete preserva-lo.  Pose
   fora da ROM grava 0xFFFFFFFF no ponteiro: nenhum frame de dentro da ROM vale
   isso, entao o bloco nunca casa (a V86 forçava o mesmo pelo teste de faixa). */
        move.l  GH_V86_CURBLK,%d0
        cmpi.l  #GH_V86_RAM,%d0
        bne.s   .v88_f_p2
        movea.l #GH_V37_PL1,%a6
        move.l  #GH_V38_YSAV,GH_V86_YPTR(%a2)
        bra.s   .v88_f_lut
.v88_f_p2:
        movea.l #GH_V37_PL2,%a6
        move.l  #GH_V38_YSAV+16,GH_V86_YPTR(%a2)
.v88_f_lut:
        move.w  0x0006(%a6),%d0
        sub.w   GH_V37_ESQ,%d0
        ext.l   %d0
        move.l  %d0,GH_V86_X0(%a2)
        move.w  0x000a(%a6),%d0
        neg.w   %d0
        addi.w  #239,%d0
        add.w   GH_V37_TOP,%d0
        ext.l   %d0
        move.l  %d0,GH_V86_Y0(%a2)
        move.l  0x0034(%a6),GH_V86_KEY+0(%a2)
        move.l  0x0064(%a6),%d0
        move.l  %d0,GH_V86_KEY+4(%a2)
        move.l  0x0068(%a6),%d1
        move.l  %d1,GH_V86_KEY+8(%a2)
        move.l  0x006c(%a6),GH_V86_KEY+12(%a2)
        move.b  0x0003(%a6),GH_V86_KEY+28(%a2)
        move.b  0x0012(%a6),GH_V86_KEY+29(%a2)
        move.b  0x0143(%a6),GH_V86_KEY+30(%a2)
        move.b  0x0181(%a6),GH_V86_KEY+31(%a2)
        move.b  0x01a1(%a6),GH_V86_KEY+32(%a2)
        move.b  0x01bf(%a6),GH_V86_KEY+33(%a2)
        move.l  0x001a(%a6),%d2
        move.l  %d2,GH_V86_KEY+16(%a2)
        movea.l %d2,%a4
        sub.l   #0x00100000,%a4
        cmp.l   #0x00300000,%a4
        bcs.s   .v88_f_anim
        move.l  #0xffffffff,GH_V86_KEY+16(%a2)
        bra.s   .v88_f_am
.v88_f_anim:
        move.l  8(%a4),GH_V86_KEY+20(%a2)
        move.l  0x000c(%a4),GH_V86_KEY+24(%a2)
.v88_f_am:
        move.l  GH_V86_KEY+4(%a2),%d0
        or.l    GH_V86_KEY+8(%a2),%d0
        bne.s   .v88_f_am1
        movea.l GH_V86_YPTR(%a2),%a5
        tst.b   GH_V38_YTMR(%a5)
        beq.s   .v88_f_am0
.v88_f_am1:
        move.b  #1,GH_V86_KEY+34(%a2)
        bra.s   .v88_f_rng
.v88_f_am0:
        clr.b   GH_V86_KEY+34(%a2)
.v88_f_rng:
/* dxlo = -minL e spanx = 383 - (maxR - minL); dylo = -minT e
   spany = 223 - (maxB - minT).  Boxe encostado na borda foi rejeitado la em
   .v37_rect, entao os dois spans sao >= 0 quando a assinatura diz "pode
   deslocar"; se algum for negativo, nenhuma delta passa e o bloco refaz. */
        move.w  GH_V86_BB+0,%d0
        ext.l   %d0
        move.l  %d0,%d1
        neg.l   %d1
        move.l  %d1,GH_V86_RNG+0(%a2)
        move.w  GH_V86_BB+2,%d1
        ext.l   %d1
        sub.l   %d1,%d0
        addi.l  #383,%d0
        move.l  %d0,GH_V86_RNG+4(%a2)
        move.w  GH_V86_BB+4,%d0
        ext.l   %d0
        move.l  %d0,%d1
        neg.l   %d1
        move.l  %d1,GH_V86_RNG+8(%a2)
        move.w  GH_V86_BB+6,%d1
        ext.l   %d1
        sub.l   %d1,%d0
        addi.l  #223,%d0
        move.l  %d0,GH_V86_RNG+12(%a2)
        rts
        .endif

        .align  2
        .if     GH_V88_KEY == 0
.v86_key:
/* Monta GH_V86_KBUF (9 longs): posx de tela, base_y e a chave K0..K6.  So le
   %a6, GH_V37_ESQ/TOP e a trava da amarela.  Scratch: %d0..%d2 e %a0.  A
   formula de posicao e IDENTICA a de .v37_lutador (linhas 786..793), senao o
   deslocamento sai errado. */
        move.w  0x0006(%a6),%d0
        sub.w   GH_V37_ESQ,%d0
        ext.l   %d0
        move.l  %d0,GH_V86_KBUF+0
        move.w  0x000a(%a6),%d0
        neg.w   %d0
        addi.w  #239,%d0
        add.w   GH_V37_TOP,%d0
        ext.l   %d0
        move.l  %d0,GH_V86_KBUF+4
        move.l  0x001a(%a6),%a5              /* roteiro do frame de animacao      */
        move.l  0x0034(%a6),GH_V86_KBUF+12   /* K1 tabelas de caixa do personagem  */
        moveq   #0,%d7                       /* 0 = pose utilizavel, 1 = fora      */
        move.l  %a5,%d1
        sub.l   #0x00100000,%d1
        cmp.l   #0x00300000,%d1
        bcc.w   .v86_k_ruim                  /* anim fora da ROM: .v37_lutador sai */
        move.l  GH_V86_KBUF+12,%d1
        sub.l   #0x00100000,%d1
        cmp.l   #0x00300000,%d1
        bcc.w   .v86_k_ruim                  /* hbox fora da ROM: idem             */
/* V86c - K0 sao os CINCO bytes do frame de animacao que .v37_lutador consulta
   (tabela GH_V37_TBL: vulneros em +8/+9/+A, golpe em +0C, empurrao em +0D, e o
   agarravel e gateado por +8/+9/+A), nao o ponteiro do frame.  Duas frames de
   animacao diferentes com os mesmos ids dao as MESMAS caixas, entao o cache
   passa a valer entre frames de animacao: a chave muda quando a GEOMETRIA pode
   mudar, nao quando o roteiro avanca.  Empurrao (+0D) vai nos bits 24..31 de
   K5.  ~100 ciclos de leitura contra ~2000 de recomeco. */
        .if     GH_V92_MEMO
/* V92 - a ROM e so um espelho do ponteiro do frame: ponteiro igual => ids
   iguais.  Acerto do memo custa 2 cmp.l e devolve K0 e o empurrao prontos.
   MORTO POR MEDIDA (docs/V92_CAIXAS_ZERO.md 5.2): o ponteiro muda todo quadro
   durante o pulo, entao o memo erra e nao sobra nada. */
        move.l  %a5,%d1
        lsr.l   #1,%d1
        andi.l  #0x00000007,%d1
        lsl.l   #4,%d1
        lea     GH_V92_MEMO_BASE,%a4
        adda.l  %d1,%a4
        cmp.l   (%a4),%a5
        bne.s   .v92_m_miss
        cmp.l   #GH_V92_MARK,12(%a4)
        bne.s   .v92_m_miss
        move.l  4(%a4),%d0
        move.l  8(%a4),%d3                /* empurrao ja nos bits 24..31   */
        moveq   #1,%d6                    /* acerto: nao ler o 0x0D        */
        bra.w   .v86_k_k0
.v92_m_miss:
        moveq   #0,%d6
        moveq   #0,%d3
        .endif
        .if     GH_V92_RAW
/* V92 - K0 = 8,9,A,C SEM correntes de shift.  `move.b` em registrador de dados
   escreve so o byte baixo, entao dois acessos dao exatamente o valor que a V86
   montava com cinco leituras, sete shifts e tres ors. */
        move.l  8(%a5),%d0
        move.b  0x0c(%a5),%d0
        .else
        move.b  8(%a5),%d0
        move.b  9(%a5),%d1
        lsl.l   #8,%d1
        or.l    %d1,%d0
        move.b  0x0a(%a5),%d1
        lsl.l   #8,%d1
        lsl.l   #8,%d1
        or.l    %d1,%d0
        move.b  0x0c(%a5),%d1
        lsl.l   #8,%d1
        lsl.l   #8,%d1
        lsl.l   #8,%d1
        or.l    %d1,%d0
        .endif
        .if     GH_V92_MEMO
        move.l  %a5,(%a4)
        move.l  %d0,4(%a4)
        move.l  #GH_V92_MARK,12(%a4)
        .endif
        bra.w   .v86_k_k0
.v86_k_ruim:
        moveq   #1,%d7                       /* marca K5 com amarela=0xFF adiante   */
.v86_k_k0:
        move.l  %d0,GH_V86_KBUF+8            /* K0 ids do frame de animacao        */
        move.l  0x0064(%a6),GH_V86_KBUF+16   /* K2 hval/vval (alcance do agarrao)   */
        move.l  0x0068(%a6),GH_V86_KBUF+20   /* K3 hrad/vrad (alcance do agarrao)   */
        move.l  0x006c(%a6),GH_V86_KBUF+24   /* K4 hrad/vrad do agarravel           */
        moveq   #0,%d0
        move.b  0x0003(%a6),%d0              /* modo do personagem                  */
        moveq   #0,%d1
        move.b  0x0012(%a6),%d1              /* flip_x                              */
        lsl.l   #8,%d1
        or.l    %d1,%d0
        move.l  GH_V86_KBUF+16,%d1
        or.l    GH_V86_KBUF+20,%d1
        bne.w   .v86_k_am1                   /* campo vivo: amarela desenhada       */
        move.l  %a6,%d2
        sub.l   #GH_V37_PL1,%d2
        lsr.l   #8,%d2
        lsr.l   #2,%d2
        lsl.l   #4,%d2
        movea.l #GH_V38_YSAV,%a0
        adda.l  %d2,%a0
        tst.b   GH_V38_YTMR(%a0)
        beq.w   .v86_k_am0
.v86_k_am1:
        moveq   #1,%d2
        bra.w   .v86_k_ams
.v86_k_am0:
        moveq   #0,%d2
.v86_k_ams:
        lsl.l   #8,%d2
        lsl.l   #8,%d2
        or.l    %d2,%d0
        tst.l   %d7
        bne.w   .v86_k_ruimk                  /* pose fora: nao derefere, marca K5   */
        .if     GH_V92_MEMO
        tst.l   %d6
        bne.s   .v92_p_hit                    /* V92: empurrao ja memoizado          */
        .endif
        .if     GH_V92_RAW
/* V92 - long em 0x0A (alinhado): 0A 0B 0C 0D.  ror.l #8 poe 0D nos bits 24..31
   e a mascara limpa o resto.  Mesmo valor de `move.b 0x0d` + tres `lsl.l #8`. */
        move.l  0x000a(%a5),%d1
        ror.l   #8,%d1
        andi.l  #0xff000000,%d1
        .else
        move.b  0x000d(%a5),%d1              /* id do empurrao                      */
        lsl.l   #8,%d1
        lsl.l   #8,%d1
        lsl.l   #8,%d1
        .endif
        or.l    %d1,%d0
        .if     GH_V92_MEMO
        move.l  %d1,8(%a4)
        .endif
        bra.w   .v86_k_k5
        .if     GH_V92_MEMO
.v92_p_hit:
        or.l    %d3,%d0
        bra.w   .v86_k_k5
        .endif
.v86_k_ruimk:
        ori.l   #0x00ff0000,%d0              /* amarela=0xFF: chave que NUNCA casa
                                                com bloco gravado (so vale 0 ou 1)
                                                => pose fora da ROM refaz sempre  */
.v86_k_k5:
        move.l  %d0,GH_V86_KBUF+28           /* K5 modo|flip<<8|amarela<<16|emp<<24 */
        moveq   #0,%d0
        .if     GH_V92_RAW
/* V92 - os quatro porteiros vao direto para os quatro bytes do long +32: mesma
   informacao, mesma consistencia bloco/KBUF, nenhuma corrente de shift.  A
   ordem dos bytes dentro do long inverte (o 0x143 vira o byte mais alto), o
   que nao importa: a chave so precisa bater com ela mesma. */
        move.b  0x0143(%a6),GH_V86_KBUF+32
        move.b  0x0181(%a6),GH_V86_KBUF+33
        move.b  0x01a1(%a6),GH_V86_KBUF+34
        move.b  0x01bf(%a6),GH_V86_KBUF+35
        .else
        move.b  0x0143(%a6),%d0
        moveq   #0,%d1
        move.b  0x0181(%a6),%d1              /* no ar: muda o slot de cor           */
        lsl.l   #8,%d1
        or.l    %d1,%d0
        moveq   #0,%d1
        move.b  0x01a1(%a6),%d1
        lsl.l   #8,%d1
        lsl.l   #8,%d1
        or.l    %d1,%d0
        moveq   #0,%d1
        move.b  0x01bf(%a6),%d1
        lsl.l   #8,%d1
        lsl.l   #8,%d1
        lsl.l   #8,%d1
        or.l    %d1,%d0
        move.l  %d0,GH_V86_KBUF+32           /* K6 porteiros do agarravel           */
        .endif
        .if     GH_V100_PS
/* V100 - espelho das mascaras de K5 (4 longs: FL,PU,MO,AM).  O bloco v2 guarda
   os campos UNICOS e a conferencia deriva a mascara de passadas por OR de
   dependencias, entao nao ha duplicata de long nem no bloco nem no espelho. */
        move.l  GH_V86_KBUF+28,%d0
        andi.l  #0x0000ff00,%d0
        move.l  %d0,GH_V100_KB15+0
        move.l  GH_V86_KBUF+28,%d0
        andi.l  #0xff000000,%d0
        move.l  %d0,GH_V100_KB15+4
        move.l  GH_V86_KBUF+28,%d0
        andi.l  #0x000000ff,%d0
        move.l  %d0,GH_V100_KB15+8
        move.l  GH_V86_KBUF+28,%d0
        andi.l  #0x00ff0000,%d0
        move.l  %d0,GH_V100_KB15+12
        .endif
        rts
        .endif

        .align  2
.v86_store:
/* O caminho cheio acabou de desenhar e os registros JA estao no bloco, porque
   PWRITE espelha cada long em (%a2)+.  Aqui so fecha a contabilidade: nrec,
   chave, posicao, bbox e assinatura.  %a2 chegou como cursor do espelho. */
        move.l  GH_V86_CURBLK,%a4            /* base do bloco deste lutador       */
        move.l  %a2,%d5
        sub.l   %a4,%d5
        sub.l   #GH_V86_HDR,%d5
        lsr.l   #3,%d5                       /* = registros espelhados            */
        movea.l %a4,%a2                      /* devolve %a2 = base do bloco       */
        cmpi.l  #GH_V86_NREC,%d5
        bls.w   .v86_st_go
        addq.l  #1,GH_V86_STAT+16            /* estourou a capacidade do bloco    */
.v86_st_off:
        clr.w   GH_V86_FLAG(%a2)             /* assinatura zero => "refazer"      */
        rts
.v86_st_go:
        tst.l   %d5
        beq.w   .v86_st_off                  /* nada desenhado: nada a guardar    */
        move.w  %d5,GH_V86_CNT(%a2)
        cmpi.l  #64,%d5
        bls.w   .v86_st_n0
        addq.l  #1,GH_V86_STAT+12            /* streams acima de 64 registros     */
.v86_st_n0:
        .if     GH_V88_KEY
/* V88 - com a chave crua nao existe espelho de nove longs: a chave vai direto
   do lutador para o bloco.  %d5 (nrec) e %a1/%a3 nao sao tocados. */
        bsr.w   .v88_fill
        .else
        jsr     .v86_key                     /* monta KBUF com o estado de agora  */
        moveq   #8,%d6                       /* 9 longs: posx, base_y, K0..K6     */
        movea.l #GH_V86_KBUF,%a4
        lea     GH_V86_X0(%a2),%a5
.v86_st_key:
        move.l  (%a4)+,(%a5)+
        dbra    %d6,.v86_st_key
        .endif
        .if     GH_V88_KEY == 0
        move.l  GH_V86_BB+0,GH_V86_BBOX+0(%a2)
        move.l  GH_V86_BB+4,GH_V86_BBOX+4(%a2)
        .endif
/* Direito de deslocar = nenhum retangulo encostou na borda (o bbox entrega:
   L<0 vira minL<0, R>383 vira maxR>383, T<0 vira minT<0, B>223 vira maxB>223,
   e toda rejeicao arrasta um destes porque L<=R e T<=B) E o guarda atomica de
   .v37_rect nao cortou retangulo nenhum (C2 == C3). */
        move.w  GH_V86_BB+0,%d1
        ext.l   %d1
        bmi.w   .v86_st_nosh
        move.w  GH_V86_BB+2,%d1
        ext.l   %d1
        cmpi.l  #383,%d1
        bgt.w   .v86_st_nosh
        move.w  GH_V86_BB+4,%d1
        ext.l   %d1
        bmi.w   .v86_st_nosh
        move.w  GH_V86_BB+6,%d1
        ext.l   %d1
        cmpi.l  #223,%d1
        bgt.w   .v86_st_nosh
        move.b  GH_V38_C2,%d1
        cmp.b   GH_V38_C3,%d1
        bne.w   .v86_st_nosh
        move.w  #0xa500,GH_V86_FLAG(%a2)      /* vale deslocar tambem              */
        bra.w   .v86_st_fim
.v86_st_nosh:
        move.w  #0xa501,GH_V86_FLAG(%a2)      /* so vale com posicao identica      */
.v86_st_fim:
        addq.l  #1,GH_V86_STAT+20            /* stores concluidos                 */
        rts
        .endif

        .if     GH_V100_PS
/* =====================================================================
   V100-PS (GH_V100_PSFIX) — cache com carimbo POR PASSADA.
   Evidencia da sonda (docs/V94_ESTADO_SESSAO.md): os misses do pulo mudam
   apenas K0 (frame de anim) e K5 (modo/flip/amarela/empurrao); registros por
   passada = [golpe 0, vulneros 24, empurrao 8, agarravel 8, alcance 0].  O
   SK234 (rebuild so das passadas 0/1) fechou 0100=41 => o quadro restante do
   0100 e o burst dos rebuilds de 40 registros.  Aqui o bloco guarda 5
   carimbos (15 longs, GH_V100_KB15) e, no miss, refaz apenas as passadas cujo
   carimbo divergiu; as demais saem do proprio bloco transladadas por %d6
   (kernel de copia — provadamente barato).  Todas divergem => rebuild cheio
   (comportamento V91).  Acerto = mesmos 15 cmp.l; translado identico a
   .v86_t_move.  Contagem por passada mora no 4o long de cada grupo (byte
   baixo), entao o emit nao precisa recompor offsets.
   ===================================================================== */
        .align  2
.v100_try:
/* %d0=1 => fila preenchida por copia.  %d0=0 => refazer; mascara dos grupos
   divergentes (bit i = passada i) fica em GH_V100_EMASK.  Proibidos: %d4,
   %a1, %a2 (base do bloco), %a3, %a6. */
        moveq   #0,%d0
        move.w  GH_V100_FLAG1(%a2),%d1
        andi.w  #0xff00,%d1
        cmpi.w  #0xa500,%d1
        beq.w   .v100_tr_ok
        .if     GH_V100_PROBE
        addq.l  #1,GH_V100_HIS+48            /* sonda: FLAG invalido               */
        .endif
        move.l  #0x1f,GH_V100_EMASK          /* nunca gravado/invalido: cheio      */
        move.w  #0x7fff,GH_V100_MARK
        jsr     .v86_key                     /* KB15 tem de valer para o store     */
        bra.w   .v100_t_no
.v100_tr_ok:
        jsr     .v86_key                     /* KBUF + mascaras KB15               */
        moveq   #0,%d5                       /* mascara de passadas a refazer      */
        moveq   #0,%d1                       /* mascara de CAMPOS divergentes      */
        move.l  GH_V100_STAMP+0(%a2),%d0
        cmp.l   GH_V86_KBUF+8,%d0            /* K0: g0,g1,g2                        */
        beq.s   .v100_c1
        ori.l   #7,%d5
        addq.l  #1,GH_V100_HIS+0
.v100_c1:
        move.l  GH_V100_STAMP+4(%a2),%d0
        cmp.l   GH_V86_KBUF+12,%d0           /* K1: g0,g1,g2                        */
        beq.s   .v100_c2
        ori.l   #7,%d5
        addq.l  #1,GH_V100_HIS+4
.v100_c2:
        move.l  GH_V100_STAMP+8(%a2),%d0
        cmp.l   GH_V86_KBUF+16,%d0           /* K2: g4                              */
        beq.s   .v100_c3
        ori.l   #16,%d5
        addq.l  #1,GH_V100_HIS+8
.v100_c3:
        move.l  GH_V100_STAMP+12(%a2),%d0
        cmp.l   GH_V86_KBUF+20,%d0           /* K3: g4                              */
        beq.s   .v100_c4
        ori.l   #16,%d5
        addq.l  #1,GH_V100_HIS+12
.v100_c4:
        move.l  GH_V100_STAMP+16(%a2),%d0
        cmp.l   GH_V86_KBUF+24,%d0           /* K4: g3                              */
        beq.s   .v100_c5
        ori.l   #8,%d5
        addq.l  #1,GH_V100_HIS+16
.v100_c5:
        move.l  GH_V100_STAMP+20(%a2),%d0
        cmp.l   GH_V100_KB15+0,%d0           /* FLIP: g0,g1                         */
        beq.s   .v100_c6
        ori.l   #3,%d5
        addq.l  #1,GH_V100_HIS+20
.v100_c6:
        move.l  GH_V100_STAMP+24(%a2),%d0
        cmp.l   GH_V100_KB15+4,%d0           /* EMPURRAO: g0,g2                     */
        beq.s   .v100_c7
        ori.l   #5,%d5
        addq.l  #1,GH_V100_HIS+24
.v100_c7:
        move.l  GH_V100_STAMP+28(%a2),%d0
        cmp.l   GH_V100_KB15+8,%d0           /* MODO: g0,g3                         */
        beq.s   .v100_c8
        ori.l   #9,%d5
        addq.l  #1,GH_V100_HIS+28
.v100_c8:
        move.l  GH_V100_STAMP+32(%a2),%d0
        cmp.l   GH_V100_KB15+12,%d0          /* AMARELA: g0,g4                      */
        beq.s   .v100_c9
        ori.l   #17,%d5
        addq.l  #1,GH_V100_HIS+32
.v100_c9:
        move.l  GH_V100_STAMP+36(%a2),%d0
        cmp.l   GH_V86_KBUF+32,%d0           /* K6: g3                              */
        beq.s   .v100_g5
        ori.l   #8,%d5
        addq.l  #1,GH_V100_HIS+36
.v100_g5:
        move.l  %d1,GH_V100_FLD
        tst.l   %d5
        beq.s   .v100_g6
        cmpi.l  #0x1f,%d5
        bne.s   .v100_g7
        addq.l  #1,GH_V100_HIS+40
        bra.s   .v100_g6
.v100_g7:
        addq.l  #1,GH_V100_HIS+44
.v100_g6:
        tst.l   %d5
        bne.w   .v100_t_bad
/* tudo igual: translado legitimo? (mesmas guardas de .v86_t_move) */
        move.l  GH_V86_KBUF+0,%d2
        move.l  GH_V86_KBUF+4,%d3
        sub.l   GH_V86_X0(%a2),%d2           /* dx                                 */
        sub.l   GH_V86_Y0(%a2),%d3           /* dy                                 */
        tst.b   GH_V100_FLAG1+1(%a2)         /* clamp => so posicao identica       */
        bne.w   .v100_bad1f
        move.w  GH_V100_BBOX1+0(%a2),%d1
        ext.l   %d1
        add.l   %d2,%d1
        bmi.w   .v100_bad1f
        move.w  GH_V100_BBOX1+2(%a2),%d1
        ext.l   %d1
        add.l   %d2,%d1
        cmpi.l  #383,%d1
        bgt.w   .v100_bad1f
        move.w  GH_V100_BBOX1+4(%a2),%d1
        ext.l   %d1
        add.l   %d3,%d1
        bmi.w   .v100_bad1f
        move.w  GH_V100_BBOX1+6(%a2),%d1
        ext.l   %d1
        add.l   %d3,%d1
        cmpi.l  #223,%d1
        bgt.w   .v100_bad1f
        move.l  %d2,%d6                      /* delta empacotado (dx<<16 | dy)     */
        lsl.l   #8,%d6
        lsl.l   #8,%d6
        and.l   #0x0000ffff,%d3
        or.l    %d3,%d6
        bra.w   .v100_t_vivo
.v100_bad1f:
        .if     GH_V100_PROBE
        addq.l  #1,GH_V100_HIS+52            /* sonda: clamp/bbox rejeitou         */
        .endif
        moveq   #0x1f,%d5
.v100_t_bad:
        addq.l  #1,GH_V86_STAT+8             /* miss (comparacao de carimbos)      */
        move.l  %d5,GH_V100_EMASK
        moveq   #0,%d0
        rts
.v100_t_no:
        moveq   #0,%d0
        rts
/* ---- copia integral (mesma de .v86_t_vivo, enderecos v2) ---- */
        .align  2
.v100_t_vivo:
/* Amarela presa por trava: desconta o timer tambem no caminho de copia
   (identico a .v86_t_vivo default, que le KBUF). */
        move.l  GH_V86_KBUF+16,%d1           /* K2 = campo 0x64                    */
        or.l    GH_V86_KBUF+20,%d1           /* K3 = campo 0x68                    */
        bne.w   .v100_tick0
        move.l  GH_V86_KBUF+28,%d1           /* K5: bit 16 = amarela desenhada     */
        and.l   #0x00ff0000,%d1
        beq.w   .v100_tick0
        move.l  %a6,%d1
        sub.l   #GH_V37_PL1,%d1
        lsr.l   #8,%d1
        lsr.l   #2,%d1
        lsl.l   #4,%d1
        movea.l #GH_V38_YSAV,%a0
        adda.l  %d1,%a0
        subq.b  #1,GH_V38_YTMR(%a0)
.v100_tick0:
        moveq   #0,%d5
        move.w  GH_V100_CNT1(%a2),%d5        /* n registros gravados               */
        move.l  %d5,%d3
        tst.l   %d6
        bne.w   .v100_st1
        addq.l  #1,GH_V86_STAT+0
        bra.w   .v100_st2
.v100_st1:
        addq.l  #1,GH_V86_STAT+4
.v100_st2:
        lea     GH_V100_HDR(%a2),%a0
        tst.l   %d5
        beq.w   .v100_t_done
        .if GH_V100_ZCP
        cmpi.l  #GH_V100_ZCP,%d5
        bls.s   .v100_zcp0
        moveq   #GH_V100_ZCP,%d5
.v100_zcp0:
        .endif
        subq.l  #1,%d5
        .if     GH_V102_UNRL
        move.l  %a0,%a3                      /* V102D: copia desenrolada x4        */
        move.l  %d5,%d1
        lsr.l   #2,%d1
        beq.s   .v100_cp1
        move.l  %d1,%d2
        subq.l  #1,%d2
.v100_cp4:
        move.l  0(%a0),%d1
        add.l   %d6,%d1
        move.l  %d1,(%a1)
        move.l  4(%a0),(%a1)+
        move.l  8(%a0),%d1
        add.l   %d6,%d1
        move.l  %d1,(%a1)
        move.l  12(%a0),(%a1)+
        move.l  16(%a0),%d1
        add.l   %d6,%d1
        move.l  %d1,(%a1)
        move.l  20(%a0),(%a1)+
        move.l  24(%a0),%d1
        add.l   %d6,%d1
        move.l  %d1,(%a1)
        move.l  28(%a0),(%a1)+
        lea     32(%a0),%a0
        dbra    %d2,.v100_cp4
.v100_cp1:
        and.l   #3,%d5
        beq.s   .v100_cpfim
        subq.l  #1,%d5
.v100_cp0:
        move.l  (%a0)+,%d1
        add.l   %d6,%d1
        move.l  %d1,(%a1)+
        move.l  (%a0)+,(%a1)+
        dbra    %d5,.v100_cp0
.v100_cpfim:
        .else
.v100_cp:
        move.l  (%a0)+,%d1
        add.l   %d6,%d1
        move.l  %d1,(%a1)
        move.l  4(%a0),(%a1)+
        dbra    %d5,.v100_cp
        .endif
        .if GH_V100_ZCP
        move.w  %d3,%d1
        subq.w  #GH_V100_ZCP,%d1
        bls.s   .v100_zcpfim
        lsl.w   #3,%d1
        adda.w  %d1,%a0
        adda.w  %d1,%a1
.v100_zcpfim:
        .endif
        add.w   %d3,%d4
.v100_t_done:
        moveq   #1,%d0
        rts
/* ---- um lutador ---- */
        .align  2
.v100_um:
/* Entrada/saida iguais a .v86_um: %a1 cursor da fila, %a2 base do bloco, %a6
   lutador.  No miss refaz so as passadas marcadas; o resto copia do bloco. */
        jsr     .v100_try
        tst.l   %d0
        bne.w   .v100_um_fim
        move.l  #0x7fff8000,GH_V86_BB        /* minL=+inf, maxR=-inf               */
        move.l  #0x7fff8000,GH_V86_BB+4      /* minT=+inf, maxB=-inf               */
        move.b  #1,GH_V86_BB+GH_V86_ACT      /* liga o coletor de bbox             */
        move.l  %a2,GH_V86_CURBLK
        move.l  GH_V100_EMASK,%d5
        cmpi.l  #0x1f,%d5
        beq.w   .v100_full
/* ---- parcial: o translado das partes mantidas tem de ser legitimo ---- */
        tst.b   GH_V100_FLAG1+1(%a2)
        bne.w   .v100_full
        move.w  GH_V100_CNT1(%a2),%d1
        beq.w   .v100_full
        move.l  GH_V86_KBUF+0,%d2            /* dx agora - X0 gravado              */
        move.l  GH_V86_KBUF+4,%d3
        sub.l   GH_V86_X0(%a2),%d2
        sub.l   GH_V86_Y0(%a2),%d3
        move.w  GH_V100_BBOX1+0(%a2),%d1
        ext.l   %d1
        add.l   %d2,%d1
        bmi.w   .v100_full
        move.w  GH_V100_BBOX1+2(%a2),%d1
        ext.l   %d1
        add.l   %d2,%d1
        cmpi.l  #383,%d1
        bgt.w   .v100_full
        move.w  GH_V100_BBOX1+4(%a2),%d1
        ext.l   %d1
        add.l   %d3,%d1
        bmi.w   .v100_full
        move.w  GH_V100_BBOX1+6(%a2),%d1
        ext.l   %d1
        add.l   %d3,%d1
        cmpi.l  #223,%d1
        bgt.w   .v100_full
        move.l  %d2,GH_V100_DX
        move.l  %d3,GH_V100_DY               /* dy assinado ANTES da mascara       */
        move.l  %d2,%d6
        lsl.l   #8,%d6
        lsl.l   #8,%d6
        and.l   #0x0000ffff,%d3
        or.l    %d3,%d6
        move.l  %d6,GH_V100_DLT
        move.w  #0,GH_V100_MARK              /* store faz uniao do bbox            */
        cmpa.l  #GH_V100_RAM,%a2
        bne.s   .v100_pa2
        addq.l  #1,GH_V100_PART1
        bra.s   .v100_pa0
.v100_pa2:
        addq.l  #1,GH_V100_PART2
.v100_pa0:
/* prefixos old: OFFS[i] = registros das passadas 0..i-1 (longs) */
        movea.l #GH_V100_OFFS,%a4
        movea.l GH_V86_CURBLK,%a5
        moveq   #0,%d7
        movea.l #0,%a3
.v100_p1:
        move.l  %a3,%d0
        lsl.l   #2,%d0
        move.l  %d7,(%a4,%d0.w)
        move.l  %a3,%d1
        move.b  GH_V100_CNTS1(%a5,%d1.w),%d2
        andi.l  #0xff,%d2
        add.l   %d2,%d7
        addq.l  #1,%a3
        cmpa.l  #5,%a3
        bcs.s   .v100_p1
        move.l  %a3,%d0
        lsl.l   #2,%d0
        move.l  %d7,(%a4,%d0.w)              /* OFFS[5] = total velho              */
/* copia para o scratch as passadas a manter (na ordem) */
        movea.l #GH_V100_SCR,%a5
        movea.l #0,%a3
.v100_p2:
        move.l  %a3,%d0
        lsl.l   #2,%d0
        move.l  (%a4,%d0.w),%d2
        addq.l  #4,%d0
        move.l  (%a4,%d0.w),%d1
        sub.l   %d2,%d1                      /* n_i velho                          */
        beq.s   .v100_p2n
        move.l  %a3,%d0
        btst    %d0,%d5
        bne.s   .v100_p2n
        movea.l GH_V86_CURBLK,%a0
        lea     GH_V100_HDR(%a0),%a0
        move.l  %d2,%d0
        lsl.l   #3,%d0
        adda.l  %d0,%a0
        subq.l  #1,%d1
.v100_p3:
        move.l  (%a0)+,(%a5)+
        move.l  (%a0)+,(%a5)+
        dbra    %d1,.v100_p3
.v100_p2n:
        addq.l  #1,%a3
        cmpa.l  #5,%a3
        bcs.s   .v100_p2
/* emite na ordem 0..4: refaz via .v37_lutador ou copia do scratch transladando.
   .v37_lutador destroi %d0..%d7 e %a0/%a4/%a5 => tudo que atravessa o jsr
   mora em GH_V100_OFFS. */
        lea     GH_V100_HDR(%a2),%a2         /* %a2 = cursor do espelho (PWRITE)   */
        movea.l #GH_V100_SCR,%a5
        move.l  %a5,GH_V100_SCRP
        move.l  #0,GH_V100_PFX
        movea.l #0,%a3
.v100_e1:
        movea.l GH_V100_SCRP,%a5
        movea.l GH_V86_CURBLK,%a0
        move.l  %a3,%d1
        move.b  GH_V100_CNTS1(%a0,%d1.w),%d2
        andi.l  #0xff,%d2                    /* n velho da passada                */
        move.l  %d2,%d3
        move.l  GH_V100_EMASK,%d5
        move.l  %a3,%d0
        btst    %d0,%d5
        bne.s   .v100_ere
        tst.l   %d2
        beq.s   .v100_ew                     /* nada a copiar nesta passada       */
        add.l   %d3,GH_V100_PFX
        move.l  GH_V100_DLT,%d6
        subq.l  #1,%d2
.v100_e2:
        move.l  (%a5)+,%d0
        add.l   %d6,%d0
        move.l  %d0,(%a1)+
        move.l  %d0,(%a2)+
        move.l  (%a5)+,(%a1)+
        move.l  (%a5)+,(%a2)+
        dbra    %d2,.v100_e2
        bra.s   .v100_ew
.v100_ere:
        move.l  %a2,GH_V100_MSAV
        jsr     .v37_lutador                 /* usa %a6 e %a3, avanca %a1 e %d4    */
        move.l  %a2,%d3
        sub.l   GH_V100_MSAV,%d3
        lsr.l   #3,%d3                       /* n novo desta passada              */
        add.l   %d3,GH_V100_PFX
        movea.l GH_V86_CURBLK,%a0
        move.l  %a3,%d1
.v100_ew:
        move.l  %a5,GH_V100_SCRP
        move.b  %d3,GH_V100_CNTS1(%a0,%d1.w)   /* contagem nova (byte baixo)   */
        addq.l  #1,%a3
        cmpa.l  #5,%a3
        bcs.w   .v100_e1
        move.l  GH_V100_PFX,%d0
        add.w   %d0,%d4                      /* copia nao roda .v46_*: soma a mao  */
        bra.w   .v100_um_fecho
/* ---- rebuild cheio (comportamento V91) ---- */
        .align  2
.v100_full:
        cmpa.l  #GH_V100_RAM,%a2
        bne.s   .v100_fu2
        addq.l  #1,GH_V100_FULL1
        bra.s   .v100_fu0
.v100_fu2:
        addq.l  #1,GH_V100_FULL2
.v100_fu0:
        move.l  #0x1f,GH_V100_EMASK
        move.w  #0x7fff,GH_V100_MARK
        lea     GH_V100_HDR(%a2),%a2
        movea.l #0,%a3
.v100_fp:
        move.l  %a2,GH_V100_OFFS+56          /* snapshot do cursor                 */
        jsr     .v37_lutador
        move.l  %a2,%d0
        sub.l   GH_V100_OFFS+56,%d0
        lsr.l   #3,%d0                       /* registros desta passada           */
        movea.l GH_V86_CURBLK,%a0
        move.l  %a3,%d1
        move.b  %d0,GH_V100_CNTS1(%a0,%d1.w)
        addq.l  #1,%a3
        cmpa.l  #5,%a3
        bcs.s   .v100_fp
.v100_um_fecho:
        clr.b   GH_V86_BB+GH_V86_ACT         /* desliga o coletor                  */
        jmp     .v100_store
.v100_um_fim:
        rts
/* ---- fecha o bloco v2 ---- */
        .align  2
.v100_store:
/* O emit ja escreveu registros (fila+espelho) e as contagens por passada.
   Aqui: nrec, carimbos vivos -> bloco, X0/Y0, bbox (no parcial, uniao com o
   velho transladado, porque as partes mantidas nao passaram pelo coletor) e a
   assinatura. */
        movea.l GH_V86_CURBLK,%a4
        move.l  %a2,%d5
        sub.l   %a4,%d5
        sub.l   #GH_V100_HDR,%d5
        lsr.l   #3,%d5
        movea.l %a4,%a2                      /* %a2 := base do bloco               */
        cmpi.l  #GH_V100_NREC,%d5
        bls.w   .v100_sgo
        addq.l  #1,GH_V86_STAT+16            /* estourou a capacidade              */
.v100_soff:
        clr.w   GH_V100_FLAG1(%a2)
        rts
.v100_sgo:
        tst.l   %d5
        beq.w   .v100_soff
        move.w  %d5,GH_V100_CNT1(%a2)
        cmpi.l  #64,%d5
        bls.s   .v100_sn0
        addq.l  #1,GH_V86_STAT+12
.v100_sn0:
        tst.w   GH_V100_MARK
        bne.w   .v100_sbb                    /* cheio: nada mantido, bbox fresco   */
        move.l  GH_V100_DX,%d0
        move.l  GH_V100_DY,%d1
        move.w  GH_V100_BBOX1+0(%a2),%d2     /* minL = min(oldL+dx, BB)            */
        ext.l   %d2
        add.l   %d0,%d2
        move.w  GH_V86_BB+0,%d3
        ext.l   %d3
        cmp.l   %d3,%d2
        bls.s   .v100_u0
        move.l  %d3,%d2
.v100_u0:
        move.w  GH_V100_BBOX1+2(%a2),%d3     /* maxR = max(oldR+dx, BB)            */
        ext.l   %d3
        add.l   %d0,%d3
        move.w  GH_V86_BB+2,%d6
        ext.l   %d6
        cmp.l   %d6,%d3
        bge.s   .v100_u1
        move.l  %d6,%d3
.v100_u1:
        move.w  GH_V100_BBOX1+4(%a2),%d6     /* minT = min(oldT+dy, BB)            */
        ext.l   %d6
        add.l   %d1,%d6
        move.w  GH_V86_BB+4,%d7
        ext.l   %d7
        cmp.l   %d7,%d6
        bls.s   .v100_u2
        move.l  %d7,%d6
.v100_u2:
.v100_u2:
        move.w  GH_V100_BBOX1+6(%a2),%d7     /* maxB = max(oldB+dy, BB)            */
        ext.l   %d7
        add.l   %d1,%d7
        move.w  GH_V86_BB+6,%d0              /* dx nao serve mais: %d0 livre       */
        ext.l   %d0
        cmp.l   %d0,%d7
        bge.s   .v100_u3
        move.l  %d0,%d7
.v100_u3:
        move.w  %d2,GH_V86_BB+0
        move.w  %d3,GH_V86_BB+2
        move.w  %d6,GH_V86_BB+4
        move.w  %d7,GH_V86_BB+6
.v100_sbb:
/* carimbos vivos -> bloco (passo 12 -> 16; o byte +12 de cada grupo ja contem
   a contagem gravada pelo emit e nao e tocada aqui) */
        move.l  GH_V86_KBUF+8,GH_V100_STAMP+0(%a2)
        move.l  GH_V86_KBUF+12,GH_V100_STAMP+4(%a2)
        move.l  GH_V86_KBUF+16,GH_V100_STAMP+8(%a2)
        move.l  GH_V86_KBUF+20,GH_V100_STAMP+12(%a2)
        move.l  GH_V86_KBUF+24,GH_V100_STAMP+16(%a2)
        move.l  GH_V100_KB15+0,GH_V100_STAMP+20(%a2)
        move.l  GH_V100_KB15+4,GH_V100_STAMP+24(%a2)
        move.l  GH_V100_KB15+8,GH_V100_STAMP+28(%a2)
        move.l  GH_V100_KB15+12,GH_V100_STAMP+32(%a2)
        move.l  GH_V86_KBUF+32,GH_V100_STAMP+36(%a2)
        move.l  GH_V86_KBUF+0,GH_V86_X0(%a2)
        move.l  GH_V86_KBUF+4,GH_V86_Y0(%a2)
/* BUG (heranca v1->v2): a copia BB -> BBOX do bloco sumiu quando o
   layout virou STAMP; o try le GH_V100_BBOX1 e nunca ninguem gravou ali.
   Gravamos agora, com o BB FINAL (depois da uniao do parcial). */
        move.l  GH_V86_BB+0,GH_V100_BBOX1+0(%a2)
        move.l  GH_V86_BB+4,GH_V100_BBOX1+4(%a2)
/* assinatura: mesmo teste da V86 (bbox dentro da tela e C2==C3) */
        move.w  GH_V86_BB+0,%d1
        ext.l   %d1
        bmi.w   .v100_snosh
        move.w  GH_V86_BB+2,%d1
        ext.l   %d1
        cmpi.l  #383,%d1
        bgt.w   .v100_snosh
        move.w  GH_V86_BB+4,%d1
        ext.l   %d1
        bmi.w   .v100_snosh
        move.w  GH_V86_BB+6,%d1
        ext.l   %d1
        cmpi.l  #223,%d1
        bgt.w   .v100_snosh
        move.b  GH_V38_C2,%d1
        cmp.b   GH_V38_C3,%d1
        bne.w   .v100_snosh
        addq.l  #1,GH_V100_HIS+56            /* sonda: stores a500                 */
        move.w  #0xa500,GH_V100_FLAG1(%a2)
        bra.w   .v100_sfim
.v100_snosh:
        addq.l  #1,GH_V100_HIS+60            /* sonda: stores a501                 */
        move.w  #0xa501,GH_V100_FLAG1(%a2)
.v100_sfim:
        addq.l  #1,GH_V86_STAT+20            /* stores concluidos                  */
        rts
        .endif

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

/* ---------------------------------------------------------------------------
 * PATCH 51 (V51): MARCADOR DE FIM DE FILA  (tools/v51_mark.inc)
 *
 * Lido no fonte do MAME (cps2.cpp, find_last_sprite): o desenho comeca em
 * m_cps2_last_sprite_offset e desce ate 0, e esse offset he a posicao do
 * PRIMEIRO registro com y >= 0x8000 OU colour >= 0xff00.  Sem marcador, o
 * emulador varre e desenha as 1024 linhas inteiras do pool.
 *
 * Medido nesta sessao (sonda MARK em reversal_impl/mame_v48_engine4.lua;
 * tabela em reversal_impl/V51_NOTAS_SC2.md): mk = -1 em TODAS as fases;
 * hi = 620 sem nada, 653 com HUD, 879 com caixas.  Prova da tese: o marcador
 * FIXO da primeira versao (654 com HUD ligado) ja cortou o quadro duplo de 55
 * para 53 -- 180 registros a menos na varredura valem 2 quadros.  O custo he o
 * COMPRIMENTO DA VARREDURA, nao o numero de registros que escrevemos.
 *
 * Como funciona: gh_v51_banner_v51 toma o lugar de gh_v18_banner_v18 no FIM da
 * cadeia de desenho (fonte -> painel -> numeros -> barras -> caixas -> cauda
 * V49 -> clear_overlay_tail -> banner).  Caminhamos a fila DE CIMA PARA BAIXO
 * ate o primeiro registro vivo e gravamos o marcador 8 registros acima dele.
 * Nada existe acima do marcador, entao NENHUM sprite -- nosso ou do jogo -- e
 * escondido: vale para luta, menu, intro, KO e super freeze sem guardado por
 * maquina de rastro.  (A primeira tentativa, guardada por GH_V49_TAILPC != 0,
 * nao gravava nada com HUD desligado e a fase 01 subiu de 45 para 46.)
 *
 * Banco da varredura: B (0x708000..0x709FFF).  0x700000..0x701FFF he
 * ESCRITA-ONLY no MAME -- leitura devolve zero --, entao uma varredura pelo
 * banco A nunca achava registro vivo e nunca gravava marcador (mk = -1 em
 * todas as fases, MED 41/45/46/53).  O banco B he o que o latch copia
 * (cps2_objbase lido = 0x7080) e, portanto, o que he desenhado; o banco A e
 * escrito de quebra, pelo espelho em -0x8000.
 *
 * Dois cuidados:
 *  1) o NOSSO marcador do quadro anterior he tratado como VAZIO na varredura;
 *     senao ele acha a si mesmo e sobe um degrau por quadro ate o teto.  Quando
 *     o marcador muda de lugar, o registro velho he limpo (y e colour) nos dois
 *     bancos para nao deixar rastro vivo acima do novo.
 *  2) a varredura comeca 32 registros ACIMA do marcador anterior (para pegar
 *     crescimento subito do jogo) e roda no maximo 64 passos; a primeira vez
 *     (sem marcador gravado) varre o pool inteiro com contador de 32 bits --
 *     sao ~20 mil ciclos UMA vez, nada comparado aos 10 mil por quadro que a
 *     V36 media na limpa-sobra.  Se nada for achado, nada e marcado.
 *
 * Enderecamento: 68000 puro -- cmpi nao aceita registrador de endereco e o
 * deslocamento e de 16 bits com sinal (0x8002(%a0) so a partir do 68020), por
 * isso o outro banco e alcancado com suba.l #0x8000 (imediato de 32 bits).
 * Switch de fuga GH_V51_MKB (!=0 desliga) para A/B em tempo real pela sonda.
 * ------------------------------------------------------------------------- */
/* Onde moram as variaveis.  Cuidado medido: 0xFF7A00..0xFF7A1F NAO he livre --
 * e o estado do sled da V49 (GH_V40_SIGB: assinatura em 0..f, tick em 10,
 * cursor em 14), e por isso a leitura de GH_V51_MKA devolvia 0x701900 (valor
 * do sled), a varredura caia no banco A (escrita-only, tudo zero) e o marcador
 * nunca era gravado.  Os buracos aqui sao a janela da ablacao (0xFF7A20..3F,
 * livre por sonda): 0x20 he a maquina de bits da V50 e nao mexemos nela. */
        .equ    GH_V51_MKB,     0x00ff7a34  /* !=0 desliga o marcador          */
        .equ    GH_V51_MKA,     0x00ff7a38  /* long: endereco do marcador (B)  */
        .equ    GH_V51_TETO,    0x00709ff8  /* ultimo registro do banco B      */
        .equ    GH_V51_LIM,     0x00709f80  /* teto para pousar o marcador     */
        .equ    GH_V51_PISO,    0x00708000  /* abaixo disso nao he fila        */
        .equ    GH_V51_D0,      0x00ff7a24  /* long: entradas do involucro     */
        .equ    GH_V51_D1,      0x00ff7a28  /* long: onde a varredura comecou  */
        .equ    GH_V51_D2,      0x00ff7a2c  /* long: registro vivo encontrado  */
        .equ    GH_V51_D3,      0x00ff7a30  /* long: marcador gravado (0=nada) */

gh_v51_banner_v51:
        jsr     gh_v18_banner_v18:l
        movem.l %d0-%d3/%a0-%a2,-(%sp)
        addq.l  #1,GH_V51_D0                  /* V51DBG: involucro executado    */
        tst.b   GH_V51_MKB
        bne.w   .v51_mk_fim
        moveq   #0,%d0                    /* comparador de registro vazio      */
        move.l  GH_V51_MKA,%d3            /* marcador do quadro anterior       */
        beq.w   .v51_mk_cold
        cmpi.l  #0x00708000,%d3             /* rastro fora do banco B: descarta  */
        bcs.w   .v51_mk_cold
        cmpi.l  #GH_V51_TETO,%d3
        bls.w   .v51_mk_quente2
.v51_mk_quente2:
        move.l  %d3,%d1
        addi.l  #256,%d1                  /* comeca 32 registros acima dele    */
        cmpi.l  #GH_V51_TETO,%d1
        bls.w   .v51_mk_quente
        move.l  #GH_V51_TETO,%d1
.v51_mk_quente:
        move.l  #64,%d2                   /* janela quente: 64 passos          */
        bra.w   .v51_mk_ini
.v51_mk_cold:
        move.l  #GH_V51_TETO,%d1          /* primeira vez: pool inteiro       */
        move.l  #1024,%d2

.v51_mk_ini:
        move.l  %d1,GH_V51_D1                 /* V51DBG: inicio da varredura    */
        movea.l %d1,%a2
.v51_mk_lp:
        cmpa.l  %d3,%a2                   /* he o marcador velho? trata vazio */
        beq.w   .v51_mk_down
        cmp.l   (%a2),%d0                 /* x e code                         */
        bne.w   .v51_mk_achou
        cmp.l   4(%a2),%d0                /* y e colour                       */
        bne.w   .v51_mk_achou
.v51_mk_down:
        suba.l  #8,%a2
        subq.l  #1,%d2
        bne.w   .v51_mk_lp
        bra.w   .v51_mk_fim               /* nada vivo: nao marca nada        */

.v51_mk_achou:
        move.l  %a2,GH_V51_D2                 /* V51DBG: achou registro vivo    */
        move.l  %a2,%d1
        addi.l  #64,%d1                   /* 8 registros de folga acima       */
        cmpi.l  #GH_V51_LIM,%d1
        bls.w   .v51_mk_pousa
        move.l  #GH_V51_LIM,%d1           /* nao cabe a folga: encosta no teto */
.v51_mk_pousa:
        cmpi.l  #GH_V51_PISO,%d1
        bcs.w   .v51_mk_fim               /* absurdo: nada a fazer            */
        movea.l %d1,%a0
        cmpa.l  %d3,%a0                   /* mesmo lugar: nao ha o que limpar  */
        beq.w   .v51_mk_escreve
        tst.l   %d3                       /* nunca marcou: nao ha o que limpar */
        beq.w   .v51_mk_escreve
        movea.l %d3,%a1
        clr.l   2(%a1)                    /* y e colour do marcador velho (B) */
        suba.l  #0x8000,%a1
        clr.l   2(%a1)                    /* idem banco A                     */
.v51_mk_escreve:
/* V51b: o oraculo he o MED, nao a Lua.  A sonda le m_objram[bank^1] pela
 * janela 0x708000 e o jogo escreve a fila pela MESMA janela -- mas o latch da
 * VBLANK copia cps2_objbase(), que pode ser o outro array.  A variante abaixo
 * grava o marcador SO pela janela 0x700000 (cps2_objram_w<0>, m_objram[bank^0],
 * escrita-only: nem a Lua nem o payload conseguem ler de volta).  Se o MED
 * cair, era esse o array desenhado. */
        move.l  %a0,%d1
        suba.l  #0x8000,%a0
        move.w  #0x8000,2(%a0)            /* marcador pela janela 0x700000     */
        move.l  %d1,GH_V51_MKA
        move.l  %d1,GH_V51_D3                 /* V51DBG: marcador gravado       */
.v51_mk_fim:
        movem.l (%sp)+,%d0-%d3/%a0-%a2
        rts

/* -------------------------------------------------------------------------
 * PATCH 52 -- LIGAR A CAMADA 16x16 (SC2) DE DENTRO DO PAYLOAD.
 *
 * Por que o spike da Lua nao acendeu nada (V51_NOTAS_SC2.md, secao 5):
 * no MAME 0.264 o set ssf2xjr1d nao tem entrada na cps1_config_table, cai no
 * default {"cps2", CPS_B_21_DEF} e as mascaras de camada sao
 *     layer_enable_mask = {0x02, 0x04, 0x08, 0x30, 0x30}
 * ou seja, para m_bg_tilemap[1] (16x16) desenhar precisa
 *     (layercontrol & 0x04)  &&  (videocontrol & 4)
 * (cps1_v.cpp:2359).  Os dois registradores ficam em CPS-A: 0x804166 he o
 * layer control e 0x804122 he o video control.  O jogo regrava esses valores
 * dentro do proprio quadro, entao escrever neles do hook frame_done da Lua
 * nao vale nada -- o render ja aconteceu e o jogo poe o valor dele de volta
 * antes do proximo render.  Aqui e diferente: este codigo roda no ponto da
 * cadeia de desenho que a V49/V51 ja usam (depois do video init do jogo e
 * antes da VBLANK), entao a nossa escrita he a ultima e he a que o MAME ve.
 *
 * Leitura do config (cps1_v.cpp, master e 0.264 conferidos):
 *   cps1_base:  base = reg * 256 alinhado em m_scroll_size (0x4000)
 *               SC1 = reg 0x9000 -> CPU 0x900000
 *               SC2 = reg 0x9040 -> CPU 0x904000   (16x16, 64x64 celulas)
 *               SC3 = reg 0x9080 -> CPU 0x908000   (32x32, 64x64 celulas)
 *   get_tile1_info:  code = palavra & 0x3fff -> gfxrom_bank_mapper(SCROLL2)
 *                    paleta = (attr & 0x1f) + 0x40  (linhas 64..95 = so SC2)
 *                    flip   = (attr & 0x60) >> 5
 *                    grupo  = (attr & 0x180) >> 7   (prioridade por grupo)
 *   mapper_cps2_table: scroll1|2|3 aceitam code 0x00000..0x1ffff (phys
 *                    0x20000..0x3ffff); fora disso tileinfo cai em
 *                    m_empty_tile -> invisivel.  Sprites sao lineares.
 *   tilemap1_scan:  idx = (row & 0x0f) + ((col & 0x3f) << 4) + ((row & 0x30) << 6)
 *   cps1_gfxram_w:  so suja a camada se (off>>7)&0x3c0 == (reg & 0x3c0);
 *                    para SC2: 0x9040 & 0x3c0 = 0x040 e a pagina de 0x904000
 *                    he exatamente 0x040 -> escrita do CPU suja o tilemap.
 *   A camada 16x16 he desenhada ATRAS dos objetos (grupos 0/1 atras, 2/3 na
 *   frente, dependendo do registrador de prioridade 0x400004), entao o painel
 *   pintado aqui nao cobre os lutadores: ele vira fundo do stage.
 *
 * Custo medido em ciclo: 4 leituras + 4 escritas de palavra = ~40 ciclos de
 * 68000 por quadro, i.e. 1/50 de um sprite registro.  NAO escreve tilemap
 * nenhum aqui -- a pintada he feita uma vez so (pela Lua no teste, pelo
 * payload na versao final) e provadamente permanece (sonda persist: VIVO por
 * 4+ quadros, o jogo nao toca em 0x904000 porque a camada esta desligada).
 *
 * Knob: GH_V52_SC2=1 no ambiente do builder liga; 0 (padrao) nao insere nada.
 * ------------------------------------------------------------------------- */
        .equ    GH_V52_LAYERCTL, 0x00804166  /* CPS-A layer control  */
        .equ    GH_V52_VIDCTL,   0x00804122  /* CPS-A video control  */
        .text
        .even
/* Involucro: mesma posição do jsr original do banner, então nenhuma outra
 * etiqueta se desloca; no fim caímos no banner verdadeiro com jmp (sem jsr
 * extra, sem movem, sem pilha). */
gh_v52_banner_v52:
        move.w  GH_V52_LAYERCTL.l,%d0         /* CPS-A layer control                   */
        ori.w   #0x0004,%d0         /* bit 2 = mascara SC2 em CPS_B_21_DEF   */
        move.w  %d0,GH_V52_LAYERCTL.l
        move.w  GH_V52_VIDCTL.l,%d0         /* CPS-A video control                   */
        ori.w   #0x0004,%d0         /* BIT(videocontrol,2) habilita tilemap1 */
        move.w  %d0,GH_V52_VIDCTL.l
        jmp     gh_v18_banner_v18:l

/* -------------------------------------------------------------------------
 * PATCH 53 (V53b) -- o payload faz a parte que so ele faz: registradores
 * CPS-A.  A camada 16x16 ja esta provadamente viva: com chip_v52 (LC|=4,
 * VC|=4) a Lua pintou o mosaico em 0x904000 e a arte apareceu na tela
 * (/tmp/v53c_mos.png e /tmp/v53e_mos2.png, duas corridas).  O que faltava era
 * POSICAO: program:write_u16 em 0x804110/0x804112 (SCROLL2 X/Y) e em
 * 0x804122/0x80410a NAO passa pelo handler do MAME -- leitura devolve 0 --
 * entao a janela da camada era o scroll do proprio jogo e nenhuma sonda de
 * celulas isoladas aparecia (v53d/v53g/v53i/v53j = tela limpa; so o mosaico
 * de 4096 celulas acertava a janela).
 *
 * Aqui, rodando em 68000 no mesmo ponto da cadeia de desenho que a V49 usa
 * (depois do video init do jogo, antes da VBLANK), as escritas sao verdadeiras:
 *   LC(0x804166) |= 0x0004, VC(0x804122) |= 0x0004  -> habilita m_bg_tilemap[1]
 *   SCROLL2 X(0x804110) = 0, Y(0x804112) = 0        -> janela em (0,0)
 * Custo: 3 leituras + 5 escritas de palavra (~50 ciclos/quadro), nada de
 * tilemap; a pintura das celulas fica com quem pode escrever gfxram (Lua no
 * teste, payload na versao final) e a paleta (linhas 64..95) tambem.
 *
 * Knob: GH_V53_SC2=1.  Exclusivo com PATCH 51 e PATCH 52 (mesmo jsr).
 * ------------------------------------------------------------------------- */
        .equ    GH_V53_LAYERCTL, 0x00804166
        .equ    GH_V53_VIDCTL,   0x00804122
        .equ    GH_V53_SC2X,     0x00804110
        .equ    GH_V53_SC2Y,     0x00804112
        .text
        .even
/* Involucro do banner: cai no banner verdadeiro com jmp (sem jsr extra). */
gh_v53_banner_v53:
        move.l  %d0,%sp@-              /* o banner verdadeiro pode depender de d0 */
        move.w  GH_V53_LAYERCTL.l,%d0
        ori.w   #0x0004,%d0         /* mascara SC2 em CPS_B_21_DEF           */
        move.w  %d0,GH_V53_LAYERCTL.l
        move.w  GH_V53_VIDCTL.l,%d0
        ori.w   #0x0004,%d0         /* BIT(videocontrol,2) habilita tilemap1  */
        move.w  %d0,GH_V53_VIDCTL.l
        moveq   #0,%d0
        move.w  %d0,GH_V53_SC2X.l
        move.w  %d0,GH_V53_SC2Y.l
        move.l  %sp@+,%d0
        jmp     gh_v18_banner_v18:l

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
        .equ    GH_V91_LN,      9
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

/* ========================================================================
 * GERADO POR tools/v90_hud_chars.py -- NAO editar a mao.
 * Painel do HUD por personagem (V90/V91).
 *   gh_v87_off  17 x 16 B : 6 words = fontes da chave; word6 bit1 =
 *                          digrafos assados (Boxer); word7 = 0
 *   gh_v87_lut  17 x 64 B : 6 rotulos; a variante segue GH_V91_LN
 *                          (8 = V90 entregue, 9/10 = nomes inteiros V91)
 *   gh_v90_fam  17 x  8 B : familia do especial por slot, 0xfe = numero
 *                          direto no ator, 0xff = slot vazio
 *   gh_v90_lab  17 x  8 B : 1 = numero he a forca da familia armada
 * 17a linha = reserva (id fora da tabela cai nela, linha 0 de fato).
 * ======================================================================*/

        .if GH_V90_CHAR          /* V90: tabelas por personagem           */

        .align  2
gh_v87_off:
        dc.w    0x16a, 0x16b, 0x169, 0x20a, 0x123, 0x05f, 0, 0             /*  0 RYU      */
        dc.w    0x16a, 0x16b, 0x169, 0x20a, 0x123, 0x05f, 0, 0             /*  1 EHONDA   */
        dc.w    0x16a, 0x16b, 0x169, 0x20a, 0x123, 0x05f, 0, 0             /*  2 BLANKA   */
        dc.w    0x16a, 0x16b, 0x169, 0x20a, 0x123, 0x05f, 0, 0             /*  3 GUILE    */
        dc.w    0x16a, 0x16b, 0x169, 0x20a, 0x123, 0x05f, 0, 0             /*  4 KEN      */
        dc.w    0x16a, 0x16b, 0x169, 0x20a, 0x123, 0x05f, 0, 0             /*  5 CHUNLI   */
        dc.w    0x16a, 0x16b, 0x169, 0x20a, 0x123, 0x05f, 0, 0             /*  6 ZANGIEF  */
        dc.w    0x16a, 0x16b, 0x169, 0x20a, 0x123, 0x05f, 0, 0             /*  7 DHALSIM  */
        dc.w    0x16a, 0x16b, 0x169, 0x20a, 0x123, 0x05f, 0, 0             /*  8 DICTATOR */
        dc.w    0x16a, 0x16b, 0x169, 0x20a, 0x123, 0x05f, 0, 0             /*  9 SAGAT    */
        dc.w    0x0ce, 0x0d6, 0x10e, 0x12b, 0x124, 0x122, 2, 0             /* 10 BOXER    */
        dc.w    0x16a, 0x16b, 0x169, 0x20a, 0x123, 0x05f, 0, 0             /* 11 CLAW     */
        dc.w    0x16a, 0x16b, 0x169, 0x20a, 0x123, 0x05f, 0, 0             /* 12 CAMMY    */
        dc.w    0x16a, 0x16b, 0x169, 0x20a, 0x123, 0x05f, 0, 0             /* 13 THAWK    */
        dc.w    0x16a, 0x16b, 0x169, 0x20a, 0x123, 0x05f, 0, 0             /* 14 FEILONG  */
        dc.w    0x16a, 0x16b, 0x169, 0x20a, 0x123, 0x05f, 0, 0             /* 15 DEEJAY   */
        dc.w    0x16a, 0x16b, 0x169, 0x20a, 0x123, 0x05f, 0, 0             /* 16 RESERVA  */

        .if     GH_V91_LN == 8   /* 8 glifos por rotulo (V90 entregue) */
        .align  2
gh_v87_lut:
        .ascii  "HADOKEN SHORYU  TATSUMAKREDHADOUSHINKHADSUPER   "
        .byte   0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0   /*  0 RYU      */
        .ascii  "FLYHEADBBUTTDROPDBLHEADBHANDS   OICHTHROSUPER   "
        .byte   0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0   /*  1 EHONDA   */
        .ascii  "ROLLING VERTROLLELECTRICRAINBOWRSHAVEROLSUPER   "
        .byte   0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0   /*  2 BLANKA   */
        .ascii  "SONICBOOFLASHKICDBLSOMER                SUPER   "
        .byte   0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0   /*  3 GUILE    */
        .ascii  "HADOKEN SHORYU  TATSUMAKCRAZYKCK        SUPER   "
        .byte   0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0   /*  4 KEN      */
        .ascii  "SPINNINGHYAKURETKIKOUKENUPKICKS SENRETSUSUPER   "
        .byte   0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0   /*  5 CHUNLI   */
        .ascii  "SPINPILEBEARGRABLARIAT  FINALATMBANISHFLSUPER   "
        .byte   0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0   /*  6 ZANGIEF  */
        .ascii  "YOGAFIREYOGAFLAMYGATELEPYOGABLST        SUPER   "
        .byte   0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0   /*  7 DHALSIM  */
        .ascii  "PSYCHOCRSCISSORKHEADSTMPDEVILREVKNEEPRESSUPER   "
        .byte   0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0   /*  8 DICTATOR */
        .ascii  "TIGERSHTTIGERUPPTIGERLOWTIGERKNE        SUPER   "
        .byte   0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0   /*  9 SAGAT    */
        .ascii  "G.STRAIGG.UPPER HEADBUTTSTRAIGHTUPPERDASSUPER   "
        .byte   0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0   /* 10 BOXER    */
        .ascii  "CRYSTFLSWALLDIVKBACKFLIPFLIPKICKIZUNAROLSUPER   "
        .byte   0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0   /* 11 CLAW     */
        .ascii  "CANNONSPSPIRALARSPINKNUKSPINDRIVHOOLIGANSUPER   "
        .byte   0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0   /* 12 CAMMY    */
        .ascii  "TOMAHOAKMEXTYPHODBLTYPHO                SUPER   "
        .byte   0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0   /* 13 THAWK    */
        .ascii  "REKKA   FLAMEKICREKKASINCHICKWNG        SUPER   "
        .byte   0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0   /* 14 FEILONG  */
        .ascii  "SOBATKICMACHGUNNAIRSLASHJACKKNIFSOBATCARSUPER   "
        .byte   0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0   /* 15 DEEJAY   */
        .ascii  "HADOKEN SHORYU  TATSUMAKREDHADOUSHINKHADSUPER   "
        .byte   0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0   /* 16 RESERVA  */


        .elseif GH_V91_LN == 9   /* 9 glifos por rotulo (V91 economica) */
        .align  2
gh_v87_lut:
        .ascii  "HADOKEN  SHORYUKENTATSUMAKIREDHADOU SHINKHADOSUPER    "
        .byte   0,0,0,0,0,0,0,0,0,0   /*  0 RYU      */
        .ascii  "FLYHEADBTBUTTDROP DBLHEADBT100HANDS OICHTHROWSUPER    "
        .byte   0,0,0,0,0,0,0,0,0,0   /*  1 EHONDA   */
        .ascii  "ROLLING  VERTROLL ELECTRIC RAINBOW  SHAVEALL SUPER    "
        .byte   0,0,0,0,0,0,0,0,0,0   /*  2 BLANKA   */
        .ascii  "SONICBOOMFLASHKICKDBL SOMER                  SUPER    "
        .byte   0,0,0,0,0,0,0,0,0,0   /*  3 GUILE    */
        .ascii  "HADOKEN  SHORYUKENHURRICANECRAZYKICK         SUPER    "
        .byte   0,0,0,0,0,0,0,0,0,0   /*  4 KEN      */
        .ascii  "BIRDKICK HYAKURETSKIKOUKEN UPKICKS  SENRETSU SUPER    "
        .byte   0,0,0,0,0,0,0,0,0,0   /*  5 CHUNLI   */
        .ascii  "SPINPILEDBEARGRAB LARIAT   FINALATOMBANISHFL SUPER    "
        .byte   0,0,0,0,0,0,0,0,0,0   /*  6 ZANGIEF  */
        .ascii  "YOGAFIRE YOGAFLAMEYOGATELEPYOGABLAST         SUPER    "
        .byte   0,0,0,0,0,0,0,0,0,0   /*  7 DHALSIM  */
        .ascii  "PSYCRUSH SCISSOR  HEADSTOMPDEVILREVSKNEEPRESSSUPER    "
        .byte   0,0,0,0,0,0,0,0,0,0   /*  8 DICTATOR */
        .ascii  "TIGERSHOTTIGERUPP TIGERLOWKTIGERKNEE         SUPER    "
        .byte   0,0,0,0,0,0,0,0,0,0   /*  9 SAGAT    */
        .ascii  "G.STRAIG G.UPPER  HEADBUTT STRAIGHT UPPERDAS SUPER    "
        .byte   0,0,0,0,0,0,0,0,0,0   /* 10 BOXER    */
        .ascii  "CRYSTAL  WALLDIVE BACKFLIP FLIPKICK IZUNAROLLSUPER    "
        .byte   0,0,0,0,0,0,0,0,0,0   /* 11 CLAW     */
        .ascii  "CANNONSPKSPIRALARRSPINKNUCKSPINDRIVEHOOLIGAN SUPER    "
        .byte   0,0,0,0,0,0,0,0,0,0   /* 12 CAMMY    */
        .ascii  "TOMAHAWK TYPHOON  DBLTYPHO                   SUPER    "
        .byte   0,0,0,0,0,0,0,0,0,0   /* 13 THAWK    */
        .ascii  "REKKA    FLAMEKICKREKKASINKCHICKWING         SUPER    "
        .byte   0,0,0,0,0,0,0,0,0,0   /* 14 FEILONG  */
        .ascii  "SOBATKICKMACHGUN  AIRSLASH JACKKNIFESOBATCAR SUPER    "
        .byte   0,0,0,0,0,0,0,0,0,0   /* 15 DEEJAY   */
        .ascii  "HADOKEN  SHORYUKENTATSUMAKIREDHADOU SHINKHADOSUPER    "
        .byte   0,0,0,0,0,0,0,0,0,0   /* 16 RESERVA  */


        .else                    /* 10 glifos por rotulo (V91 cheia, teto geometrico) */
        .align  2
gh_v87_lut:
        .ascii  "HADOKEN   SHORYUKEN TATSUMAKI RED HADOU SHINKU HADSUPER     "
        .byte   0,0,0,0   /*  0 RYU      */
        .ascii  "FLY HEADBTBUTT DROP DBL HEADB 100 HANDS OICHO THR SUPER     "
        .byte   0,0,0,0   /*  1 EHONDA   */
        .ascii  "ROLLING   VERT ROLL ELECTRIC  RAINBOW   SHAVE ROLLSUPER     "
        .byte   0,0,0,0   /*  2 BLANKA   */
        .ascii  "SONIC BOOMFLASH KICKSOMERSAULT                    SUPER     "
        .byte   0,0,0,0   /*  3 GUILE    */
        .ascii  "HADOKEN   SHORYUKEN HURRICANE CRAZY KICK          SUPER     "
        .byte   0,0,0,0   /*  4 KEN      */
        .ascii  "SPIN BIRD HYAKURETSUKIKOUKEN  UP KICKS  SENRETSU  SUPER     "
        .byte   0,0,0,0   /*  5 CHUNLI   */
        .ascii  "SPIN PILE BEAR GRAB LARIAT    FINALATOM BANISH FL SUPER     "
        .byte   0,0,0,0   /*  6 ZANGIEF  */
        .ascii  "YOGA FIRE YOGA FLAMEYOGA TELEPYOGA BLAST          SUPER     "
        .byte   0,0,0,0   /*  7 DHALSIM  */
        .ascii  "PSYCRUSHERSCISSOR   HEAD STOMPDEVILS REVKNEE PRESSSUPER     "
        .byte   0,0,0,0   /*  8 DICTATOR */
        .ascii  "TIGER SHOTTIGERUPPERTIGER LOW TIGER KNEE          SUPER     "
        .byte   0,0,0,0   /*  9 SAGAT    */
        .ascii  "G.STRAIG  G.UPPER   HEADBUTT  STRAIGHT  UPPERDAS  SUPER     "
        .byte   0,0,0,0   /* 10 BOXER    */
        .ascii  "CRYSTAL   WALLDIVEK BACKFLIP  FLIP KICK IZUNA ROLLSUPER     "
        .byte   0,0,0,0   /* 11 CLAW     */
        .ascii  "CANNON SPKSPIRALARW SPIN KNUCKSPIN DRIVEHOOLIGAN  SUPER     "
        .byte   0,0,0,0   /* 12 CAMMY    */
        .ascii  "TOMAHAWK  MEXTYPHOONDBLTYPHOON                    SUPER     "
        .byte   0,0,0,0   /* 13 THAWK    */
        .ascii  "REKKA     FLAME KICKREKKA SINKCHICK WING          SUPER     "
        .byte   0,0,0,0   /* 14 FEILONG  */
        .ascii  "SOBAT KICKMACHINEGUNAIRSLASHERJACK KNIFESOBAT CAR SUPER     "
        .byte   0,0,0,0   /* 15 DEEJAY   */
        .ascii  "HADOKEN   SHORYUKEN TATSUMAKI RED HADOU SHINKU HADSUPER     "
        .byte   0,0,0,0   /* 16 RESERVA  */
        .endif

        .align  2
gh_v90_fam:
        .byte   0x00, 0x04, 0x02, 0x06, 0x08, 0xfe, 0, 0                         /*  0 RYU      */
        .byte   0x00, 0x04, 0x06, 0x02, 0x08, 0xfe, 0, 0                         /*  1 EHONDA   */
        .byte   0x00, 0x04, 0x02, 0x06, 0x08, 0xfe, 0, 0                         /*  2 BLANKA   */
        .byte   0x00, 0x02, 0x04, 0xff, 0xff, 0xfe, 0, 0                         /*  3 GUILE    */
        .byte   0x00, 0x04, 0x02, 0x08, 0xff, 0xfe, 0, 0                         /*  4 KEN      */
        .byte   0x00, 0x02, 0x04, 0x06, 0x08, 0xfe, 0, 0                         /*  5 CHUNLI   */
        .byte   0x02, 0x04, 0x00, 0x08, 0x0a, 0xfe, 0, 0                         /*  6 ZANGIEF  */
        .byte   0x00, 0x02, 0x04, 0x08, 0xff, 0xfe, 0, 0                         /*  7 DHALSIM  */
        .byte   0x00, 0x02, 0x04, 0x06, 0x08, 0xfe, 0, 0                         /*  8 DICTATOR */
        .byte   0x00, 0x02, 0x04, 0x06, 0xff, 0xfe, 0, 0                         /*  9 SAGAT    */
        .byte   0xfe, 0xfe, 0xfe, 0xfe, 0xfe, 0xfe, 0, 0                         /* 10 BOXER    */
        .byte   0x00, 0x02, 0x04, 0x0c, 0x0a, 0xfe, 0, 0                         /* 11 CLAW     */
        .byte   0x00, 0x02, 0x04, 0x06, 0x08, 0xfe, 0, 0                         /* 12 CAMMY    */
        .byte   0x00, 0x04, 0x06, 0xff, 0xff, 0xfe, 0, 0                         /* 13 THAWK    */
        .byte   0x00, 0x02, 0x04, 0x06, 0xff, 0xfe, 0, 0                         /* 14 FEILONG  */
        .byte   0x00, 0x02, 0x04, 0x06, 0x08, 0xfe, 0, 0                         /* 15 DEEJAY   */
        .byte   0x00, 0x04, 0x02, 0x06, 0x08, 0xfe, 0, 0                         /* 16 RESERVA  */

        .align  2
gh_v90_lab:
        .byte   1, 1, 1, 1, 1, 0, 0, 0                         /*  0 RYU      */
        .byte   1, 1, 1, 1, 1, 0, 0, 0                         /*  1 EHONDA   */
        .byte   1, 1, 1, 1, 1, 0, 0, 0                         /*  2 BLANKA   */
        .byte   1, 1, 1, 0, 0, 0, 0, 0                         /*  3 GUILE    */
        .byte   1, 1, 1, 1, 0, 0, 0, 0                         /*  4 KEN      */
        .byte   1, 1, 1, 1, 1, 0, 0, 0                         /*  5 CHUNLI   */
        .byte   1, 1, 1, 1, 1, 0, 0, 0                         /*  6 ZANGIEF  */
        .byte   1, 1, 1, 1, 0, 0, 0, 0                         /*  7 DHALSIM  */
        .byte   1, 1, 1, 1, 1, 0, 0, 0                         /*  8 DICTATOR */
        .byte   1, 1, 1, 1, 0, 0, 0, 0                         /*  9 SAGAT    */
        .byte   0, 0, 0, 0, 0, 0, 0, 0                         /* 10 BOXER    */
        .byte   1, 1, 1, 1, 1, 0, 0, 0                         /* 11 CLAW     */
        .byte   1, 1, 1, 1, 1, 0, 0, 0                         /* 12 CAMMY    */
        .byte   1, 1, 1, 0, 0, 0, 0, 0                         /* 13 THAWK    */
        .byte   1, 1, 1, 1, 0, 0, 0, 0                         /* 14 FEILONG  */
        .byte   1, 1, 1, 1, 1, 0, 0, 0                         /* 15 DEEJAY   */
        .byte   1, 1, 1, 1, 1, 0, 0, 0                         /* 16 RESERVA  */

        .endif  /* GH_V90_CHAR */
