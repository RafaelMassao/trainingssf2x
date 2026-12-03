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
