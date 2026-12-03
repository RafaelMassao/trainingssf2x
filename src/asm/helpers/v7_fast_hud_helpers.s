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
