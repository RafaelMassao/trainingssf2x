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
        .equ    OBJ_FIRST,      0x00701368   /* 0x700000 + 621 * 8 */
        .equ    OBJ_END,        0x007015f0   /* 81 slots, stops before original terminator 702 */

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
        bsr.w   clear_training_overlay
        bra.w   restore_context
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
        bra.w   cycle_selected_option_v8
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
        clr.w   0x005c(%a6)
        clr.w   0x005e(%a6)
        clr.w   -22294(%a5)
        clr.w   -22292(%a5)
        rts
.stun_always_hit:
        tst.b   0x0049(%a6)         /* Guarded hits must not force dizzy. */
        bne.s   .stun_original
        move.b  #1,0x0123(%a6)
        jmp     0x0007f076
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
        move.w  0x00804010,%d0
        jmp     0x00001c2c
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
        jsr     rev_engine_v10:l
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
        cmp.b   FONT_MASK_BANK,%d4
        bne.s   .bitmap_refresh_v7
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
        jsr     draw_menu_shadow_v9s:l
        .rept 25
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
        move.w  #0x0040,%d1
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
        move.w  #0x0040,%d1
        lea     MENU_BUF,%a0
        bsr.w   draw_text
        move.b  FONT_WHITE_SLOT,FONT_DRAW_SLOT
        movea.w FONT_DRAW_WORD,%a4
        move.l  #0x424f5845,MENU_BUF
        move.l  #0x52000000,MENU_BUF+4
        cmpi.b  #2,MENU_TAB
        bne.s   .menu_boxer_white_v7
        move.b  FONT_GREEN_SLOT,FONT_DRAW_SLOT
        movea.w FONT_DRAW_WORD,%a4
.menu_boxer_white_v7:
        move.w  #0x0130,%d0
        move.w  #0x0040,%d1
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
        move.w  #0x40,%d1
        moveq   #62,%d2
        bsr.w   emit_char
        jsr     rev_menu_rows_v10:l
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
        jsr     rev_map_row_v10:l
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
        jsr     rev_menu_label_v10:l
        move.w  #0x80,%d0
        lea     MENU_BUF,%a0
        bsr.w   draw_text
        jsr     rev_menu_value_v10:l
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
        bsr.w   draw_text
        bsr.w   training_menu_background_v5
        bsr.w   clear_overlay_tail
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

        .equ FAST_HUD_LABEL_COUNT_V7,53
/* Same native glyphs, positions and underlay as v6/v7. All writes remain
 * confined to overlay621..701 in both banks. Static labels use a ROM object
 * template rather than repeating ASCII parsing and BSR/RTS for every glyph.
 * A2 remains the selected Boxer actor. A4 holds the borrowed font palette.
 */
draw_boxer_hud_fast_v7:
        cmpi.b  #0x0a,0x00ff87df
        beq.s   .fast_hud_p1_v7
        cmpi.b  #0x0a,0x00ff8bdf
        beq.s   .fast_hud_p2_v7
        bra.w   clear_training_overlay
.fast_hud_p1_v7:
        movea.l #0x00ff8400,%a2
        bra.s   .fast_hud_draw_v7
.fast_hud_p2_v7:
        movea.l #0x00ff8800,%a2
.fast_hud_draw_v7:
        bsr.w   training_prepare_font_v7
        lea     0x00709368,%a3
        lea     fast_hud_underlay_v7,%a0
        .rept   10
        move.l  (%a0)+,%d0
        move.l  (%a0)+,%d1
        move.l  %d0,(%a1)+
        move.l  %d1,(%a1)+
        move.l  %d0,(%a3)+
        move.l  %d1,(%a3)+
        .endr
        lea     fast_hud_labels_v7,%a0
        .rept   FAST_HUD_LABEL_COUNT_V7
        move.l  (%a0)+,%d0
        move.l  (%a0)+,%d1
        move.w  %a4,%d1
        move.l  %d0,(%a1)+
        move.l  %d1,(%a1)+
        move.l  %d0,(%a3)+
        move.l  %d1,(%a3)+
        .endr
        move.w  #0x00e0,%d0
        move.w  #0x0040,%d1
        lea     0x00ce(%a2),%a0
        bsr.w   fast_decimal_state_v7
        move.w  #0x00e0,%d0
        move.w  #0x004c,%d1
        lea     0x00d6(%a2),%a0
        bsr.w   fast_decimal_state_v7
        move.w  #0x00e0,%d0
        move.w  #0x0058,%d1
        lea     0x010e(%a2),%a0
        bsr.w   fast_decimal_state_v7
        move.w  #0x0190,%d0
        move.w  #0x0040,%d1
        lea     0x012b(%a2),%a0
        bsr.w   fast_decimal_state_v7
        move.w  #0x0190,%d0
        move.w  #0x004c,%d1
        lea     0x0124(%a2),%a0
        bsr.w   fast_decimal_state_v7
        move.w  #0x0190,%d0
        move.w  #0x0058,%d1
        lea     0x0122(%a2),%a0
        bsr.w   fast_decimal_state_v7
        bsr.w   clear_overlay_tail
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
        .word 0xe058,0x40,0xf270,0x1109
        .word 0xe078,0x40,0xf270,0x1109
        .word 0xe098,0x40,0xf270,0x1109
        .word 0xe0b8,0x40,0xf270,0x1109
        .word 0xe0d8,0x40,0xf270,0x1109
        .word 0xe108,0x40,0xf270,0x1109
        .word 0xe128,0x40,0xf270,0x1109
        .word 0xe148,0x40,0xf270,0x1109
        .word 0xe168,0x40,0xf270,0x1109
        .word 0xe188,0x40,0xf270,0x1109
fast_hud_labels_v7:
        .word 0xe060,0x40,0x8047,0x0
        .word 0xe070,0x40,0x8053,0x0
        .word 0xe078,0x40,0x8054,0x0
        .word 0xe080,0x40,0x8052,0x0
        .word 0xe088,0x40,0x8041,0x0
        .word 0xe090,0x40,0x8049,0x0
        .word 0xe098,0x40,0x8047,0x0
        .word 0xe0a0,0x40,0x8048,0x0
        .word 0xe0a8,0x40,0x8054,0x0
        .word 0xe060,0x4c,0x8047,0x0
        .word 0xe070,0x4c,0x8055,0x0
        .word 0xe078,0x4c,0x8050,0x0
        .word 0xe080,0x4c,0x8050,0x0
        .word 0xe088,0x4c,0x8045,0x0
        .word 0xe090,0x4c,0x8052,0x0
        .word 0xe060,0x58,0x8042,0x0
        .word 0xe070,0x58,0x8048,0x0
        .word 0xe078,0x58,0x8045,0x0
        .word 0xe080,0x58,0x8041,0x0
        .word 0xe088,0x58,0x8044,0x0
        .word 0xe090,0x58,0x8042,0x0
        .word 0xe098,0x58,0x8055,0x0
        .word 0xe0a0,0x58,0x8054,0x0
        .word 0xe0a8,0x58,0x8054,0x0
        .word 0xe110,0x40,0x8053,0x0
        .word 0xe118,0x40,0x8054,0x0
        .word 0xe120,0x40,0x8052,0x0
        .word 0xe128,0x40,0x8041,0x0
        .word 0xe130,0x40,0x8049,0x0
        .word 0xe138,0x40,0x8047,0x0
        .word 0xe140,0x40,0x8048,0x0
        .word 0xe148,0x40,0x8054,0x0
        .word 0xe110,0x4c,0x8055,0x0
        .word 0xe118,0x4c,0x8050,0x0
        .word 0xe120,0x4c,0x8050,0x0
        .word 0xe128,0x4c,0x8045,0x0
        .word 0xe130,0x4c,0x8052,0x0
        .word 0xe140,0x4c,0x8044,0x0
        .word 0xe148,0x4c,0x8041,0x0
        .word 0xe150,0x4c,0x8053,0x0
        .word 0xe158,0x4c,0x8048,0x0
        .word 0xe110,0x58,0x8043,0x0
        .word 0xe118,0x58,0x8052,0x0
        .word 0xe120,0x58,0x8041,0x0
        .word 0xe128,0x58,0x805a,0x0
        .word 0xe130,0x58,0x8059,0x0
        .word 0xe140,0x58,0x8042,0x0
        .word 0xe148,0x58,0x8055,0x0
        .word 0xe150,0x58,0x8046,0x0
        .word 0xe158,0x58,0x8046,0x0
        .word 0xe160,0x58,0x8041,0x0
        .word 0xe168,0x58,0x804c,0x0
        .word 0xe170,0x58,0x804f,0x0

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
        tst.b   DIR_MODE_V8
        beq.s   .v8_input_done
        cmpi.w  #0x000a,0x00ff8008
        bne.s   .v8_input_done
        ori.w   #0x0f00,%d0       /*release only physical P2 directional bits*/
        and.w   DIR_WORD_V8,%d0   /*then hold the selected P2 joystick position*/
.v8_input_done:
        rts

cycle_selected_option_v8:
        cmpi.b  #1,MENU_TAB
        bne.w   cycle_selected_option_legacy_v8
        cmpi.b  #3,MENU_SEL
        beq.w   rev_cycle_option_v10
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
        moveq   #3,%d1
        cmpi.b  #1,MENU_TAB
        beq.s   .row_limit_ready
        moveq   #0,%d1
.row_limit_ready:
        addq.b  #1,MENU_SEL
        cmp.b   MENU_SEL,%d1
        bcc.s   .menu_input_done
        clr.b   MENU_SEL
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
