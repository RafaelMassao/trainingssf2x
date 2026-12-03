/*
 * SSF2X Japan 940223 (ssf2xjr1) — 68000 training wrapper candidate.
 * Expansion window: 0x380000 (ROM10, 512 KiB). Do not burn before board/socket fit is confirmed.
 * Coin hold >30f opens; Coin hold >=10f closes, following current FBNeo training-mode defaults.
 * D-pad selects, left/right or Button 1 cycles the selected value, Button 2 closes.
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
        .equ    MENU_SEL,       0x00ff7f08   /* 0..6 */
        .equ    COIN_HELD,      0x00ff7f09
        .equ    COIN_TICKS,     0x00ff7f0a
        .equ    INPUT_PREV,     0x00ff7f0b
        .equ    POS_PENDING,    0x00ff7f0c
        .equ    FIGHT_SEEN,     0x00ff7f0d
        .equ    SIGNATURE,      0x00ff7f0e   /* word 0x5452 */
        .equ    HUD_TICKS,      0x00ff7f10
        .equ    HUD_PAGE,       0x00ff7f11
        .equ    MENU_BUF,       0x00ff7f20
        .equ    OBJ_FIRST,      0x00701368   /* 0x700000 + 621 * 8 */
        .equ    OBJ_END,        0x00701450   /* OBJ_FIRST + 29 * 8 */

        .globl  training_wrapper
training_wrapper:
        /* Preserve the original IRQ helper before applying the training options. */
        jsr     0x00010efc
        move.w  %sr,-(%sp)
        movem.l %d0-%d7/%a0-%a6,-(%sp)

        bsr.w   init_training_state
        bsr.w   poll_training_menu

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
        cmpi.w  #0x5452,SIGNATURE
        beq.s   .state_ready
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
        clr.b   COIN_HELD
        clr.b   COIN_TICKS
        clr.b   INPUT_PREV
        clr.b   POS_PENDING
        clr.b   FIGHT_SEEN
        move.b  #120,HUD_TICKS
        clr.b   HUD_PAGE
        move.w  #0x5452,SIGNATURE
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
        /* IN0 is active-low: Right=1, Left=2, Down=4, Up=8, B1=0x10, B2=0x20. */
        move.w  0x00804000,%d0
        not.w   %d0
        andi.w  #0x003f,%d0
        move.w  %d0,%d2
        moveq   #0,%d1
        move.b  INPUT_PREV,%d1
        not.w   %d1
        and.w   %d1,%d2             /* only newly pressed controls */
        move.b  %d0,INPUT_PREV
        move.w  %d2,%d0
        tst.b   MENU_OPEN
        beq.s   .menu_input_done
        btst    #5,%d0              /* Button 2 closes the menu. */
        beq.s   .menu_nav
        clr.b   MENU_OPEN
        bra.s   .menu_input_done
.menu_nav:
        btst    #3,%d0              /* Up */
        beq.s   .check_down
        subq.b  #1,MENU_SEL
        cmpi.b  #0xff,MENU_SEL
        bne.s   .menu_input_done
        move.b  #6,MENU_SEL
        bra.s   .menu_input_done
.check_down:
        btst    #2,%d0              /* Down */
        beq.s   .check_cycle
        addq.b  #1,MENU_SEL
        cmpi.b  #7,MENU_SEL
        bcs.s   .menu_input_done
        clr.b   MENU_SEL
        bra.s   .menu_input_done
.check_cycle:
        andi.w  #0x0013,%d0         /* Right, Left or Button 1 */
        beq.s   .menu_input_done
        bsr.w   cycle_selected_option
.menu_input_done:
        rts

cycle_selected_option:
        moveq   #0,%d0
        move.b  MENU_SEL,%d0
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
        addq.b  #1,DIZZY_MODE
        cmpi.b  #3,DIZZY_MODE
        bcs.s   .cycle_done
        clr.b   DIZZY_MODE
.cycle_done:
        rts
.cycle_position:
        addq.b  #1,DUMMY_POS
        cmpi.b  #3,DUMMY_POS
        bcs.s   .position_pending
        clr.b   DUMMY_POS
.position_pending:
        move.b  #1,POS_PENDING
        rts

apply_training_options:
        /* FBNeo SSF2T uses 0x7FFF as trainingmaxhealth and 0x30 as full super. */
        tst.b   P1_HP_ON
        beq.s   .p1_meter
        move.w  #0x7fff,0x00ff8478  /* life */
        move.w  #0x7fff,0x00ff847a  /* life backup */
        move.w  #0x7fff,0x00ff860a  /* life HUD */
.p1_meter:
        tst.b   P1_METER_ON
        beq.s   .p2_hp
        move.b  #0x30,0x00ff8702
.p2_hp:
        tst.b   P2_HP_ON
        beq.s   .p2_meter
        move.w  #0x7fff,0x00ff8878
        move.w  #0x7fff,0x00ff887a
        move.w  #0x7fff,0x00ff8a0a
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
        move.w  #0x0040,0x00ff88aa
        move.w  #0x0040,0x00ff88ac
        rts

apply_dummy_position:
        tst.b   POS_PENDING
        beq.s   .position_done
        moveq   #0,%d0
        move.b  DUMMY_POS,%d0
        cmpi.b  #0,%d0
        beq.s   .position_mid
        cmpi.b  #1,%d0
        beq.s   .position_left
        move.w  #0x03a0,0x00ff8854  /* observed right-corner coordinate */
        bra.s   .position_clear
.position_mid:
        move.w  #0x0200,0x00ff8854
        bra.s   .position_clear
.position_left:
        move.w  #0x0060,0x00ff8854
.position_clear:
        clr.b   POS_PENDING
.position_done:
        rts

clear_training_overlay:
        lea     OBJ_FIRST,%a1
        bsr.w   clear_overlay_tail
        rts

/* Clear only the 29 reserved object records; do not write the list end marker. */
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
        lea     OBJ_FIRST,%a1
        move.l  #0x54524149,MENU_BUF  /* "TRAINING" */
        move.l  #0x4e494e47,MENU_BUF+4
        clr.w   MENU_BUF+8
        moveq   #0x70,%d0            /* CPS2 screen X offset is 64 pixels. */
        moveq   #0x50,%d1
        lea     MENU_BUF,%a0
        bsr.w   draw_text

        /* Three-row scrolling window keeps the entire menu within the 29 verified slots. */
        moveq   #0,%d7
        move.b  MENU_SEL,%d7
        cmpi.b  #1,%d7
        bls.s   .first_ready
        cmpi.b  #5,%d7
        bcs.s   .first_middle
        moveq   #4,%d7
        bra.s   .first_ready
.first_middle:
        subq.b  #1,%d7
.first_ready:
        moveq   #3,%d6
        moveq   #0x70,%d0
        moveq   #0x70,%d1
.menu_row:
        bsr.w   build_menu_option_text
        cmp.b   MENU_SEL,%d7
        bne.s   .no_cursor
        moveq   #88,%d2             /* X marks the selected option. */
        bsr.w   emit_char
        bra.s   .draw_option
.no_cursor:
        addq.w  #8,%d0              /* reserve cursor column without a space tile */
.draw_option:
        lea     MENU_BUF,%a0
        bsr.w   draw_text
        moveq   #0x70,%d0
        addi.w  #0x18,%d1
        addq.b  #1,%d7
        subq.w  #1,%d6
        bne.s   .menu_row
.menu_pad:
        bsr.w   clear_overlay_tail
        bra.w   restore_context

build_menu_option_text:
        cmpi.b  #0,%d7
        beq.w   .option_0
        cmpi.b  #1,%d7
        beq.w   .option_1
        cmpi.b  #2,%d7
        beq.w   .option_2
        cmpi.b  #3,%d7
        beq.w   .option_3
        cmpi.b  #4,%d7
        beq.w   .option_4
        cmpi.b  #5,%d7
        beq.w   .option_5
        bra.w   .option_6
.option_0:
        move.l  #0x3148204f,MENU_BUF
        tst.b   P1_HP_ON
        beq.s   .option_0_off
        move.l  #0x4e000000,MENU_BUF+4
        rts
.option_0_off:
        move.l  #0x4f464600,MENU_BUF+4
        rts
.option_1:
        move.l  #0x3153204f,MENU_BUF
        tst.b   P1_METER_ON
        beq.s   .option_1_off
        move.l  #0x4e000000,MENU_BUF+4
        rts
.option_1_off:
        move.l  #0x4f464600,MENU_BUF+4
        rts
.option_2:
        move.l  #0x3248204f,MENU_BUF
        tst.b   P2_HP_ON
        beq.s   .option_2_off
        move.l  #0x4e000000,MENU_BUF+4
        rts
.option_2_off:
        move.l  #0x4f464600,MENU_BUF+4
        rts
.option_3:
        move.l  #0x3253204f,MENU_BUF
        tst.b   P2_METER_ON
        beq.s   .option_3_off
        move.l  #0x4e000000,MENU_BUF+4
        rts
.option_3_off:
        move.l  #0x4f464600,MENU_BUF+4
        rts
.option_4:
        move.l  #0x44495a20,MENU_BUF  /* DIZ */
        tst.b   DIZZY_MODE
        beq.s   .option_4_normal
        cmpi.b  #1,DIZZY_MODE
        beq.s   .option_4_off
        move.l  #0x4f4e0000,MENU_BUF+4  /* ON */
        rts
.option_4_normal:
        move.l  #0x4e524d00,MENU_BUF+4 /* NRM */
        rts
.option_4_off:
        move.l  #0x4f464600,MENU_BUF+4   /* OFF */
        rts
.option_5:
        move.l  #0x504f5320,MENU_BUF  /* POS */
        tst.b   DUMMY_POS
        beq.s   .option_5_mid
        cmpi.b  #1,DUMMY_POS
        beq.s   .option_5_left
        move.l  #0x52474854,MENU_BUF+4 /* RGHT */
        clr.w   MENU_BUF+8
        rts
.option_5_mid:
        move.l  #0x4d494400,MENU_BUF+4   /* MID */
        rts
.option_5_left:
        move.l  #0x4c454654,MENU_BUF+4  /* LEFT */
        clr.w   MENU_BUF+8
        rts
.option_6:
        move.l  #0x48554420,MENU_BUF  /* HUD */
        tst.b   HUD_ON
        beq.s   .option_6_off
        move.l  #0x4f4e0000,MENU_BUF+4
        rts
.option_6_off:
        move.l  #0x4f464600,MENU_BUF+4
        rts

draw_boxer_hud:
        /* P1 Boxer: page 0 GS/GU/Straight/Upper Dash; page 1 BH/CB/Super. */
        cmpi.b  #0x0a,0x00ff87df
        beq.s   .hud_p1
        cmpi.b  #0x0a,0x00ff8bdf
        beq.s   .hud_p2
        bra.w   clear_training_overlay
.hud_p1:
        movea.l #0x00ff8400,%a2
        bra.s   .hud_draw
.hud_p2:
        movea.l #0x00ff8800,%a2
.hud_draw:
        tst.b   HUD_TICKS
        beq.s   .hud_rotate
        subq.b  #1,HUD_TICKS
        bra.s   .hud_page_ready
.hud_rotate:
        move.b  #120,HUD_TICKS
        eori.b  #1,HUD_PAGE
.hud_page_ready:
        lea     OBJ_FIRST,%a1
        moveq   #0x50,%d0
        moveq   #0x50,%d1
        moveq   #66,%d2               /* B */
        bsr.w   emit_char
        moveq   #0,%d2
        move.b  HUD_PAGE,%d2
        bsr.w   emit_char
        addq.w  #8,%d0              /* inter-field gap; no sprite */
        tst.b   HUD_PAGE
        bne.s   .hud_page1

        moveq   #71,%d2               /* G */
        bsr.w   emit_char
        moveq   #83,%d2               /* S */
        bsr.w   emit_char
        lea     0x00ce(%a2),%a0
        bsr.w   draw_decimal_byte
        addq.w  #8,%d0              /* inter-field gap; no sprite */
        moveq   #71,%d2               /* G */
        bsr.w   emit_char
        moveq   #85,%d2               /* U */
        bsr.w   emit_char
        lea     0x00d6(%a2),%a0
        bsr.w   draw_decimal_byte
        addq.w  #8,%d0              /* inter-field gap; no sprite */
        moveq   #83,%d2               /* S */
        bsr.w   emit_char
        moveq   #84,%d2               /* T */
        bsr.w   emit_char
        lea     0x012b(%a2),%a0
        bsr.w   draw_decimal_byte
        addq.w  #8,%d0              /* inter-field gap; no sprite */
        moveq   #85,%d2               /* U */
        bsr.w   emit_char
        moveq   #68,%d2               /* D */
        bsr.w   emit_char
        lea     0x0124(%a2),%a0
        bsr.w   draw_decimal_byte
        bra.s   .hud_pad

.hud_page1:
        moveq   #66,%d2               /* B */
        bsr.w   emit_char
        moveq   #72,%d2               /* H */
        bsr.w   emit_char
        lea     0x010e(%a2),%a0
        bsr.w   draw_decimal_byte
        addq.w  #8,%d0              /* inter-field gap; no sprite */
        moveq   #67,%d2               /* C */
        bsr.w   emit_char
        moveq   #66,%d2               /* B */
        bsr.w   emit_char
        lea     0x0122(%a2),%a0
        bsr.w   draw_decimal_byte
        addq.w  #8,%d0              /* inter-field gap; no sprite */
        moveq   #83,%d2               /* S */
        bsr.w   emit_char
        moveq   #80,%d2               /* P */
        bsr.w   emit_char
        lea     0x0302(%a2),%a0
        bsr.w   draw_decimal_byte
.hud_pad:
        bsr.w   clear_overlay_tail
        rts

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
        /* DIVU result: quotient in low word, remainder in high word. */
        moveq   #0,%d2
        move.b  (%a0),%d2
        moveq   #0,%d3
        move.w  %d2,%d3
        divu.w  #100,%d3
        move.w  %d3,%d5
        swap    %d3
        move.w  %d3,%d6
        moveq   #0,%d3
        move.w  %d6,%d3
        divu.w  #10,%d3
        move.w  %d3,%d4
        swap    %d3
        move.w  %d3,%d6
        move.w  %d5,%d2
        bsr.w   emit_char
        move.w  %d4,%d2
        bsr.w   emit_char
        move.w  %d6,%d2
        bsr.w   emit_char
        rts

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
