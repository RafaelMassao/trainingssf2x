/*
 * SSF2X Japan 940223 (ssf2xjr1) — 68000 training v5: compact legible menu and live unpadded charge states.
 * ROM3/4 v3 entrypoints are fixed; update ROM10 only.
 * Expansion window: 0x380000 (ROM10, 512 KiB). Do not burn before board/socket fit is confirmed.
 * Coin hold >30f opens; Coin hold >=10f closes, following current FBNeo training-mode defaults.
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
        .equ    OBJ_FIRST,      0x00701368   /* 0x700000 + 621 * 8 */
        .equ    OBJ_END,        0x007015f0   /* 81 slots, stops before original terminator 702 */

        .globl  training_wrapper
training_wrapper:
        /* Preserve the original IRQ helper before applying the training options. */
        jsr     0x00010efc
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
        cmpi.w  #0x5453,SIGNATURE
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
        move.w  #0x5453,SIGNATURE
.state_ready:
        rts

poll_training_menu:
        /* The CPS-2 Coin 1 input is active-low bit 0x1000 of IN2 (0x804020). */
        move.w  0x00804020,%d0
        andi.w  #0x1000,%d0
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
        beq.s   .exit_guard_check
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
        moveq   #1,%d1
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
next_menu_tab:
        addq.b  #1,MENU_TAB
        cmpi.b  #3,MENU_TAB
        bcs.s   .next_tab_done
        clr.b   MENU_TAB
.next_tab_done:
        clr.b   MENU_SEL
        rts

cycle_selected_option:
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

build_option_value:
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

draw_boxer_hud:
        cmpi.b  #0x0a,0x00ff87df
        beq.s   .hud_p1
        cmpi.b  #0x0a,0x00ff8bdf
        beq.s   .hud_p2
        bra.w   clear_training_overlay
.hud_p1:
        movea.l #0x00ff8400,%a2
        bra.s   .hud_all_six
.hud_p2:
        movea.l #0x00ff8800,%a2
.hud_all_six:
        lea     OBJ_FIRST,%a1
        bsr.w   draw_hud_bar_v6
        move.l  #0x47205354,MENU_BUF
        move.l  #0x52414947,MENU_BUF+4
        move.l  #0x48540000,MENU_BUF+8
        move.w  #0x0060,%d0
        move.w  #0x0040,%d1
        lea     MENU_BUF,%a0
        bsr.w   draw_text
        move.w  #0x00e0,%d0
        lea     0x00ce(%a2),%a0
        bsr.w   draw_decimal_byte
        move.l  #0x47205550,MENU_BUF
        move.l  #0x50455200,MENU_BUF+4
        move.w  #0x0060,%d0
        move.w  #0x004c,%d1
        lea     MENU_BUF,%a0
        bsr.w   draw_text
        move.w  #0x00e0,%d0
        lea     0x00d6(%a2),%a0
        bsr.w   draw_decimal_byte
        move.l  #0x42204845,MENU_BUF
        move.l  #0x41444255,MENU_BUF+4
        move.l  #0x54540000,MENU_BUF+8
        move.w  #0x0060,%d0
        move.w  #0x0058,%d1
        lea     MENU_BUF,%a0
        bsr.w   draw_text
        move.w  #0x00e0,%d0
        lea     0x010e(%a2),%a0
        bsr.w   draw_decimal_byte
        move.l  #0x53545241,MENU_BUF
        move.l  #0x49474854,MENU_BUF+4
        move.l  #0x00000000,MENU_BUF+8
        move.w  #0x0110,%d0
        move.w  #0x0040,%d1
        lea     MENU_BUF,%a0
        bsr.w   draw_text
        move.w  #0x0190,%d0
        lea     0x012b(%a2),%a0
        bsr.w   draw_decimal_byte
        move.l  #0x55505045,MENU_BUF
        move.l  #0x52204441,MENU_BUF+4
        move.l  #0x53480000,MENU_BUF+8
        move.w  #0x0110,%d0
        move.w  #0x004c,%d1
        lea     MENU_BUF,%a0
        bsr.w   draw_text
        move.w  #0x0190,%d0
        lea     0x0124(%a2),%a0
        bsr.w   draw_decimal_byte
        move.l  #0x4352415a,MENU_BUF
        move.l  #0x59204255,MENU_BUF+4
        move.l  #0x4646414c,MENU_BUF+8
        move.l  #0x4f000000,MENU_BUF+12
        move.w  #0x0110,%d0
        move.w  #0x0058,%d1
        lea     MENU_BUF,%a0
        bsr.w   draw_text
        move.w  #0x0190,%d0
        lea     0x0122(%a2),%a0
        bsr.w   draw_decimal_byte
        bsr.w   clear_overlay_tail
        rts

        .rept 37
        nop
        .endr

/* Reads a NUL-terminated ASCII string from scratch RAM and emits one object per glyph. */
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
        move.w  #0x000d,6(%a1)
        /* The game swaps object banks during IRQ; keep the overlay in both. */
        movea.l %a1,%a3
        adda.l  #0x8000,%a3
        move.w  %d3,(%a3)
        move.w  %d1,2(%a3)
        move.w  %d2,4(%a3)
        move.w  #0x000d,6(%a3)
        addq.w  #8,%d0
        adda.l  #8,%a1
        rts
.char_full:
        addq.w  #8,%d0
        rts

        .globl  training_stun_gate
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
        /* Replace the original IN0 read. The menu itself reads IN0 directly. */
        tst.b   EXIT_GUARD
        beq.s   .read_original_in0
        move.w  #0xffff,%d0
        jmp     0x00001c18
.read_original_in0:
        move.w  0x00804000,%d0
        jmp     0x00001c18
        .globl  training_aux_input_gate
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
        tst.b   EXIT_GUARD
        beq.s   .read_core_in0
        move.w  #0xffff,%d0
        jmp     0x000e9978
.read_core_in0:
        move.w  0x00804000,%d0
        jmp     0x000e9978
        .globl  training_core_aux_input_gate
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
        lea     OBJ_FIRST,%a1
        move.l  #0x54524549,MENU_BUF
        move.l  #0x4e4f0000,MENU_BUF+4
        move.w  #0x0078,%d0
        move.w  #0x0040,%d1
        lea     MENU_BUF,%a0
        bsr.w   draw_text
        move.l  #0x44554d4d,MENU_BUF
        move.l  #0x59000000,MENU_BUF+4
        move.w  #0x00d8,%d0
        move.w  #0x0040,%d1
        lea     MENU_BUF,%a0
        bsr.w   draw_text
        move.l  #0x424f5845,MENU_BUF
        move.l  #0x52000000,MENU_BUF+4
        move.w  #0x0130,%d0
        move.w  #0x0040,%d1
        lea     MENU_BUF,%a0
        bsr.w   draw_text
        move.w  #0x70,%d0
        tst.b   MENU_TAB
        beq.s   .tab_cursor_ready
        move.w  #0xd0,%d0
        cmpi.b  #1,MENU_TAB
        beq.s   .tab_cursor_ready
        move.w  #0x128,%d0
.tab_cursor_ready:
        move.w  #0x40,%d1
        moveq   #88,%d2
        bsr.w   emit_char
        moveq   #0,%d7              /* first global option */
        moveq   #4,%d6              /* row count */
        tst.b   MENU_TAB
        beq.s   .page_rows_ready
        moveq   #4,%d7
        moveq   #2,%d6
        cmpi.b  #1,MENU_TAB
        beq.s   .page_rows_ready
        moveq   #6,%d7
        moveq   #1,%d6
.page_rows_ready:
        moveq   #0,%d5              /* local selected row */
        move.w  #0x58,%d1
.tabbed_row:
        tst.b   MENU_FOCUS
        bne.s   .tabbed_label
        cmp.b   MENU_SEL,%d5
        bne.s   .tabbed_label
        move.w  #0x70,%d0
        moveq   #88,%d2
        bsr.w   emit_char
.tabbed_label:
        bsr.w   build_option_label
        move.w  #0x80,%d0
        lea     MENU_BUF,%a0
        bsr.w   draw_text
        bsr.w   build_option_value
        move.w  #0x150,%d0
        lea     MENU_BUF,%a0
        bsr.w   draw_text
        addi.w  #0x0c,%d1
        addq.b  #1,%d5
        addq.b  #1,%d7
        subq.w  #1,%d6
        bne.w   .tabbed_row
        move.l  #0x4231204d,MENU_BUF
        move.l  #0x55444120,MENU_BUF+4
        move.l  #0x42322053,MENU_BUF+8
        move.l  #0x41490000,MENU_BUF+12
        move.w  #0x0070,%d0
        move.w  #0x0098,%d1
        lea     MENU_BUF,%a0
        bsr.w   draw_text
        bsr.w   training_menu_background_v5
        bsr.w   clear_overlay_tail
        bra.w   restore_context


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
        move.w  0x00ff804e,%d3
        andi.w  #0xffc1,%d3         /* disable native tilemaps/starfields, retain order */
        move.w  %d3,0x00804166
        move.b  #1,0x00ff7f15       /* presentation active, lower-WRAM scratch */
        lea     0x00700000,%a0
        lea     0x00708000,%a3
        move.w  #620,%d3
.black_hide_native_objects:
        clr.l   (%a0)+
        clr.l   (%a0)+
        clr.l   (%a3)+
        clr.l   (%a3)+
        dbra    %d3,.black_hide_native_objects
        rts

training_poll_ui_v5:
        bsr.w   poll_training_menu
        tst.b   MENU_OPEN
        bne.s   .black_poll_done
        tst.b   0x00ff7f15
        beq.s   .black_poll_done
        move.w  0x00ff804e,0x00804166 /* restore current game shadow, not a stage constant */
        clr.b   0x00ff7f15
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
        move.w  #0x1116,6(%a1)
        movea.l %a1,%a3
        adda.l  #0x8000,%a3
        move.w  %d3,(%a3)
        move.w  #0x0040,2(%a3)
        move.w  #0xf270,4(%a3)
        move.w  #0x1116,6(%a3)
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
