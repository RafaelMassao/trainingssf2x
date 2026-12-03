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
