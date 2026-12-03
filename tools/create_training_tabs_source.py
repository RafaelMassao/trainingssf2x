#!/usr/bin/env python3
"""Generate the tabs wrapper from the preserved, validated v2 assembly.
Strings are built with immediate MOVE.L instructions: CPS2 encrypted ROM data
must not be read as a plain string table. This script never edits original ROMs.
"""
from pathlib import Path
ROOT = Path('/home/ubuntu/work/ssf2x_analysis')
BASE = ROOT/'prototypes/ssf2xjr1/training_menu_v2_validated/ssf2x_training_wrapper.s'
OUT = ROOT/'prototypes/ssf2xjr1/experimental/ssf2x_training_tabs.s'
s = BASE.read_text()
s = s.replace('.equ    OBJ_END,        0x00701450', '.equ    OBJ_END,        0x007015f0')
s = s.replace('/* OBJ_FIRST + 29 * 8 */', '/* 81 slots, stops before original terminator 702 */')
s = s.replace('.equ    MENU_BUF,', '.equ    MENU_TAB,       0x00ff7f12   /* 0 treino, 1 dummy, 2 boxer */\n        .equ    MENU_FOCUS,     0x00ff7f13   /* 0 rows, 1 tab bar */\n        .equ    MENU_BUF,')
s = s.replace('.equ    MENU_BUF,', '.equ    EXIT_GUARD,     0x00ff7f14   /* wait for menu controls to release */\n        .equ    MENU_BUF,')
s = s.replace('/* 0..6 */', '/* local row: 0..3 treino, 0..1 dummy, 0 boxer */')
s = s.replace('#0x5452', '#0x5453')
s = s.replace('        clr.b   MENU_SEL\n        clr.b   COIN_HELD', '        clr.b   MENU_SEL\n        clr.b   MENU_TAB\n        clr.b   MENU_FOCUS\n        clr.b   EXIT_GUARD\n        clr.b   COIN_HELD', 1)
s = s.replace('        andi.w  #0x003f,%d0', '        andi.w  #0x007f,%d0')
s = s.replace('.coin_done:\n', '''.coin_done:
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
''')
a = s.index('        btst    #5,%d0              /* Button 2 closes the menu. */')
b = s.index('\ncycle_selected_option:', a)
s = s[:a] + '''        btst    #5,%d0              /* B2 exits. */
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
        beq.s   .menu_input_done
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
''' + s[b:]
# Map local page selection to the existing option dispatcher.
s = s.replace('cycle_selected_option:\n        moveq   #0,%d0\n        move.b  MENU_SEL,%d0', '''cycle_selected_option:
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
.global_option_ready:''')
s = s.replace('.cycle_dizzy:\n        addq.b  #1,DIZZY_MODE', '''.cycle_dizzy:
        btst    #1,%d4
        beq.s   .dizzy_next
        subq.b  #1,DIZZY_MODE
        cmpi.b  #0xff,DIZZY_MODE
        bne.s   .cycle_done
        move.b  #2,DIZZY_MODE
        rts
.dizzy_next:
        addq.b  #1,DIZZY_MODE''')
s = s.replace('.cycle_position:\n        addq.b  #1,DUMMY_POS', '''.cycle_position:
        btst    #1,%d4
        beq.s   .position_next
        subq.b  #1,DUMMY_POS
        cmpi.b  #0xff,DUMMY_POS
        bne.s   .position_pending
        move.b  #2,DUMMY_POS
        bra.s   .position_pending
.position_next:
        addq.b  #1,DUMMY_POS''')

def make_string(text: str) -> str:
    b = text.encode('ascii') + b'\0'
    b += b'\0' * (-len(b) % 4)
    assert len(b) <= 32
    return '\n'.join(f'        move.l  #0x{int.from_bytes(b[i:i+4], "big"):08x},MENU_BUF'+(f'+{i}' if i else '') for i in range(0,len(b),4))+'\n'

def draw_literal(text: str, x: int, y: int) -> str:
    return make_string(text)+f'        move.w  #0x{x:04x},%d0\n        move.w  #0x{y:04x},%d1\n        lea     MENU_BUF,%a0\n        bsr.w   draw_text\n'

ui = '''draw_training_menu:
        lea     OBJ_FIRST,%a1
'''
ui += draw_literal('TREINO',0x78,0x40)
ui += draw_literal('DUMMY',0xd8,0x40)
ui += draw_literal('BOXER',0x130,0x40)
ui += '''        move.w  #0x70,%d0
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
        move.w  #0x70,%d1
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
        addi.w  #0x18,%d1
        addq.b  #1,%d5
        addq.b  #1,%d7
        subq.w  #1,%d6
        bne.w   .tabbed_row
'''
ui += draw_literal('B1 ALTERA B2 SAI',0x70,0xd0)
ui += '''        bsr.w   clear_overlay_tail
        bra.w   restore_context

build_option_label:
'''
labels = ['VIDA P1','SUPER P1','VIDA P2','SUPER P2','STUN DUMMY','POSICAO DUMMY','HUD CARGAS']
for i in range(6): ui += f'        cmpi.b  #{i},%d7\n        beq.w   .label_{i}\n'
ui += '        bra.w   .label_6\n'
for i,text in enumerate(labels): ui += f'.label_{i}:\n'+make_string(text)+'        rts\n'
ui += '\nbuild_option_value:\n'
for i in range(6): ui += f'        cmpi.b  #{i},%d7\n        beq.w   .value_{i}\n'
ui += '        bra.w   .value_6\n'
for i,flag in enumerate(['P1_HP_ON','P1_METER_ON','P2_HP_ON','P2_METER_ON']):
    ui += f'.value_{i}:\n        tst.b   {flag}\n        beq.w   .value_normal\n'
    ui += make_string('CHEIA' if i%2==0 else 'CHEIO')+'        rts\n'
ui += '.value_normal:\n'+make_string('NORMAL')+'        rts\n'
ui += '.value_4:\n        tst.b   DIZZY_MODE\n        beq.w   .value_normal\n        cmpi.b  #1,DIZZY_MODE\n        bne.s   .value_stun_always\n'
ui += make_string('NUNCA')+'        rts\n.value_stun_always:\n'+make_string('SEMPRE')+'        rts\n'
ui += '.value_5:\n        tst.b   DUMMY_POS\n        beq.s   .value_position_mid\n        cmpi.b  #1,DUMMY_POS\n        bne.s   .value_position_right\n'
ui += make_string('ESQUERDA')+'        rts\n.value_position_right:\n'+make_string('DIREITA')+'        rts\n.value_position_mid:\n'+make_string('MEIO')+'        rts\n'
ui += '.value_6:\n        tst.b   HUD_ON\n        beq.s   .value_hud_off\n'
ui += make_string('LIGADO')+'        rts\n.value_hud_off:\n'+make_string('DESLIGADO')+'        rts\n\n'
a=s.index('draw_training_menu:')
b=s.index('draw_boxer_hud:',a)
s=s[:a]+ui+s[b:]
hud = '''draw_boxer_hud:
        cmpi.b  #0x0a,0x00ff87df
        beq.s   .hud_p1
        cmpi.b  #0x0a,0x00ff8bdf
        beq.s   .hud_p2
        bra.w   clear_training_overlay
.hud_p1:
        movea.l #0x00ff8400,%a2
'''+make_string('BOXER P1')+'''        bra.s   .hud_all_six
.hud_p2:
        movea.l #0x00ff8800,%a2
'''+make_string('BOXER P2')+'''.hud_all_six:
        lea     OBJ_FIRST,%a1
        move.w  #0x60,%d0
        move.w  #0x40,%d1
        lea     MENU_BUF,%a0
        bsr.w   draw_text
'''
fields = [('G STRAIGHT',0xce,0x60,0xe0,0x50),
          ('G UPPER',0xd6,0x60,0xe0,0x60),
          ('B HEADBUTT',0x10e,0x60,0xe0,0x70),
          ('STRAIGHT',0x12b,0x110,0x190,0x50),
          ('UPPER DASH',0x124,0x110,0x190,0x60),
          ('CRAZY BUFFALO',0x122,0x110,0x190,0x70)]
assert sum(len(t.replace(' ',''))+3 for t,*_ in fields)+7 <= 81
for text,offset,x,vx,y in fields:
    hud += draw_literal(text,x,y)
    hud += f'        move.w  #0x{vx:04x},%d0\n        lea     0x{offset:04x}(%a2),%a0\n        bsr.w   draw_decimal_byte\n'
hud += '        bsr.w   clear_overlay_tail\n        rts\n\n'
a=s.index('draw_boxer_hud:')
b=s.index('/* Reads a NUL-terminated ASCII string',a)
s=s[:a]+hud+s[b:]
s=s.replace('apply_training_options:\n', '''apply_training_options:
        /* Pof infinite-time policy; preserve original timer fraction. */
        cmpi.b  #0x98,0x00ff8dce
        bcc.s   .training_time_ready
        move.w  #0x9928,0x00ff8dce
.training_time_ready:
''')
s=s.replace('        move.w  #0x03a0,0x00ff8854  /* observed right-corner coordinate */', '        move.w  #0x0320,0x00ff8454  /* P1 adjacent to the right corner */\n        move.w  #0x03a0,0x00ff8854')
s=s.replace('        move.w  #0x0200,0x00ff8854', '        move.w  #0x0180,0x00ff8454\n        move.w  #0x0200,0x00ff8854')
s=s.replace('        move.w  #0x0060,0x00ff8854', '        move.w  #0x00e0,0x00ff8454\n        move.w  #0x0060,0x00ff8854')
s=s.replace('.dizzy_always:\n        move.w  #0x0040,0x00ff88aa\n        move.w  #0x0040,0x00ff88ac\n        rts', '.dizzy_always:\n        /* Actual hit-time stun decision is handled by training_stun_gate. */\n        rts')
s += '''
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
        tst.b   MENU_OPEN
        beq.s   .read_original_in0
        move.w  #0xffff,%d0
        jmp     0x00001c18
.read_original_in0:
        move.w  0x00804000,%d0
        jmp     0x00001c18
        .globl  training_aux_input_gate
training_aux_input_gate:
        /* IN1 carries the remaining punch/kick buttons for both sides. */
        tst.b   MENU_OPEN
        beq.s   .read_original_in1
        move.w  #0xffff,%d0
        jmp     0x00001c2c
.read_original_in1:
        move.w  0x00804010,%d0
        jmp     0x00001c2c
        .globl  training_core_input_gate
training_core_input_gate:
        tst.b   MENU_OPEN
        beq.s   .read_core_in0
        move.w  #0xffff,%d0
        jmp     0x000e9978
.read_core_in0:
        move.w  0x00804000,%d0
        jmp     0x000e9978
        .globl  training_core_aux_input_gate
training_core_aux_input_gate:
        tst.b   MENU_OPEN
        beq.s   .read_core_in1
        move.w  #0xffff,%d0
        jmp     0x000e998c
.read_core_in1:
        move.w  0x00804010,%d0
        jmp     0x000e998c
'''
s=s.replace('        tst.b   MENU_OPEN\n        beq.s   .read_', '        tst.b   EXIT_GUARD\n        beq.s   .read_')
position = '''apply_dummy_position:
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
        addi.w  #0x00c0,%d1        /* middle of the 384-pixel viewport */
        move.w  %d1,%d2
        subi.w  #0x0080,%d2
        bra.s   .native_position_write
.native_position_left:
        addi.w  #0x0028,%d1        /* character wall margin */
        move.w  %d1,%d2
        addi.w  #0x0080,%d2
        bra.s   .native_position_write
.native_position_right:
        addi.w  #0x0158,%d1        /* viewport width minus wall margin */
        move.w  %d1,%d2
        subi.w  #0x0080,%d2
.native_position_write:
        move.w  %d1,0x00ff8854
        move.w  %d2,0x00ff8454
        tst.b   MENU_OPEN          /* let native camera settle during preview */
        bne.s   .position_done
        clr.b   POS_PENDING
.position_done:
        rts

'''
a=s.index('apply_dummy_position:')
b=s.index('clear_training_overlay:',a)
s=s[:a]+position+s[b:]
s=s.replace('Clear only the 29 reserved object records','Clear only the 81 reserved object records')
s=s.replace('D-pad selects, left/right or Button 1 cycles the selected value, Button 2 closes.','D-pad selects. Up from first row focuses tabs, L/R chooses tab, Down enters rows.\n * B1 or L/R changes a value, B2 closes, B3 advances tabs.')
s=s.replace('beq.s   .state_ready', 'beq.w   .state_ready')
s=s.replace('beq.s   .menu_input_done', 'beq.w   .menu_input_done')
OUT.write_text(s)
print(f'{OUT}: {len(s)} source bytes; sprite budget 81 before record 702')
