#!/usr/bin/env python3
"""V7 ROM10-only. Native white/green font colours, temporary unused sprite palettes."""
from pathlib import Path
import hashlib,json,shutil,subprocess,zipfile
ROOT=Path(__file__).resolve().parents[1]
BASE=ROOT/'prototypes/ssf2xjr1/training_menu_avalaunch_v6_validated'
OUT=ROOT/'prototypes/ssf2xjr1/training_candidate_avalaunch_v7'
for folder in ('chips','romset','screenshots/continuity','validation'):(OUT/folder).mkdir(parents=True,exist_ok=True)
def symbols(path):
 result={}
 for line in subprocess.check_output(['m68k-linux-gnu-nm','--defined-only',str(path)],text=True).splitlines():
  bits=line.split()
  if len(bits)==3:result[bits[2]]=int(bits[0],16)
 return result
old=symbols(BASE/'payload.elf')
source=(BASE/'ssf2x_training_avalaunch_v6.s').read_text()
source=source.replace('jsr     0x00010efc','jsr     training_pre_irq_v7:l',1)
source=source.replace('cmpi.w  #0x5453,SIGNATURE','cmpi.w  #0x5457,SIGNATURE',1)
source=source.replace('move.w  #0x5453,SIGNATURE','jsr     init_font_state_v7:l\n        nop',1)
source=source.replace('        .equ    OBJ_FIRST,','''        .equ    FONT_WHITE_ACTIVE, 0x00ff7f16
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
        .equ    OBJ_FIRST,''',1)
def stub(text,start_label,end_label,target,size):
 lo=text.index(start_label+':\n');hi=text.index(end_label+':\n',lo)
 # Keep unrelated commentary outside the replaced block irrelevant to ROM bytes.
 return text[:lo]+start_label+':\n        bra.w   '+target+f'\n        .rept {(size-4)//2}\n        nop\n        .endr\n\n'+text[hi:]
lo=source.index('emit_char:\n');hi=source.index('training_stun_gate:\n',lo)
part=source[lo:hi].replace('move.w  #0x000d,6(%a1)','move.w  %a4,6(%a1)').replace('move.w  #0x000d,6(%a3)','move.w  %a4,6(%a3)')
source=source[:lo]+part+'        nop\n        nop\n'+source[hi:]
source=stub(source,'draw_training_menu_v5','draw_decimal_state_v5','draw_training_menu_v7',old['draw_decimal_state_v5']-old['draw_training_menu_v5'])
source=stub(source,'draw_boxer_hud','draw_text','draw_boxer_hud_fast_v7',old['draw_text']-old['draw_boxer_hud'])
source=source.replace('draw_hud_bar_v6:\n','draw_hud_bar_v6:\n        bsr.w   training_prepare_font_v7\n',1)
source=source.replace('#0x1116,6(%a1)','#0x1109,6(%a1)').replace('#0x1116,6(%a3)','#0x1109,6(%a3)')
helper=r'''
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
        cmpi.w  #0x5457,SIGNATURE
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
        move.w  #0x5457,SIGNATURE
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
        /* Two opaque native blocks cover384x224. Y bit13 extends tilecode
         * 29C0 to129C0. Palette9 is the unchanged dark-grey native table.
         * Records precede glyphs: CPS2 reverse traversal keeps glyphs on top.
         */
        movea.l %a1,%a3
        adda.l  #0x8000,%a3
        move.l  #0xe0402010,(%a1)+
        move.l  #0x29c0df09,(%a1)+
        move.l  #0xe0402010,(%a3)+
        move.l  #0x29c0df09,(%a3)+
        move.l  #0xe1402010,(%a1)+
        move.l  #0x29c0d709,(%a1)+
        move.l  #0xe1402010,(%a3)+
        move.l  #0x29c0d709,(%a3)+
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
        moveq   #0,%d7
        moveq   #4,%d6
        tst.b   MENU_TAB
        beq.s   .menu_rows_ready_v7
        moveq   #4,%d7
        moveq   #2,%d6
        cmpi.b  #1,MENU_TAB
        beq.s   .menu_rows_ready_v7
        moveq   #6,%d7
        moveq   #1,%d6
.menu_rows_ready_v7:
        moveq   #0,%d5
        move.w  #0x58,%d1
.menu_row_v7:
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
        bne.w   .menu_row_v7
        move.b  FONT_WHITE_SLOT,FONT_DRAW_SLOT
        movea.w FONT_DRAW_WORD,%a4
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
        .align 2
        .ascii "SSF2X_AVALAUNCH_V7_NATIVE_WHITE_GREEN_DARK_GREY"
        .byte 0
        .align 2
'''
helper+=(ROOT/'tools/v7_palette_reuse_helpers.s').read_text()
labels=[('G STRAIGHT',0x60,0x40),('G UPPER',0x60,0x4c),('B HEADBUTT',0x60,0x58),('STRAIGHT',0x110,0x40),('UPPER DASH',0x110,0x4c),('CRAZY BUFFALO',0x110,0x58)]
records=[]
for text,x,y in labels:
 for index,char in enumerate(text):
  if char!=' ':records.append((0xe000|x+index*8,y,0x8000|ord(char),0))
assert 10+len(records)+12<=81
helper+=f'\n        .equ FAST_HUD_LABEL_COUNT_V7,{len(records)}\n'
helper+=(ROOT/'tools/v7_fast_hud_helpers.s').read_text()
helper+='\n        .align 2\nfast_hud_underlay_v7:\n'
for x in (0x58,0x108):
 for index in range(5):helper+='        .word '+','.join(hex(v) for v in (0xe000|x+index*32,0x40,0xf270,0x1109))+'\n'
helper+='fast_hud_labels_v7:\n'
for values in records:helper+='        .word '+','.join(hex(v) for v in values)+'\n'
source+=helper
assembly=OUT/'ssf2x_training_avalaunch_v7.s'
assembly.write_text(source)
subprocess.run(['m68k-linux-gnu-as','-m68000','-o',str(OUT/'payload.o'),str(assembly)],check=True)
subprocess.run(['m68k-linux-gnu-ld','-Ttext=0x380000','-e','training_wrapper','-o',str(OUT/'payload.elf'),str(OUT/'payload.o')],check=True)
new=symbols(OUT/'payload.elf')
for key,value in old.items():
 if key.startswith('training_') or key in ('draw_text','draw_boxer_hud','draw_decimal_byte','emit_char','apply_training_options','apply_dummy_position','clear_training_overlay','draw_training_menu','draw_training_menu_v5','draw_decimal_state_v5','draw_hud_bar_v6'):
  assert new[key]==value,(key,hex(value),hex(new[key]))
subprocess.run(['m68k-linux-gnu-objcopy','-O','binary',str(OUT/'payload.elf'),str(OUT/'payload.bin')],check=True)
payload=(OUT/'payload.bin').read_bytes();previous=(BASE/'payload.bin').read_bytes()
for lo,hi in (('apply_training_options','draw_boxer_hud'),('draw_text','emit_char'),('training_stun_gate','draw_training_menu_v5'),('draw_decimal_state_v5','draw_hud_bar_v6')):
 a=old[lo]-0x380000;b=old[hi]-0x380000
 assert payload[a:b]==previous[a:b],(lo,hi)
assert len(payload)<0x80000
raw=bytearray(b'\xff'*0x80000);raw[:len(payload)]=payload
raw[0::2],raw[1::2]=bytes(raw[1::2]),bytes(raw[0::2])
(OUT/'chips/ssf2xjdi_training.10').write_bytes(raw)
for name in ('sfxjdi.03c','sfxjdi.04a'):shutil.copy2(BASE/'chips'/name,OUT/'chips'/name)
image=bytearray((BASE/'ssf2xjdi_training_cpu.bin').read_bytes())
for addr in (0x2e4c00,0x2e4c80):assert image[addr:addr+2]==bytes.fromhex('0111')
image[0x380000:]=b'\xff'*0x80000;image[0x380000:0x380000+len(payload)]=payload
(OUT/'ssf2xjdi_training_cpu.bin').write_bytes(image)
with zipfile.ZipFile(BASE/'romset/ssf2xjr1d.zip')as src,zipfile.ZipFile(OUT/'romset/ssf2xjr1d.zip','w',zipfile.ZIP_DEFLATED)as dst:
 for name in src.namelist():dst.writestr(name,bytes(raw)if name=='ssf2xjdi_training.10'else src.read(name))
for name in ('mame_avalaunch_loader.lua','mame_v5_ui_validate.lua','mame_avalaunch_tabs_validate.lua','mame_v4_position_stun_validate.lua'):shutil.copy2(BASE/name,OUT/name)
manifest={'version':7,'payload_bytes':len(payload),'rom10_sha256':hashlib.sha256(raw).hexdigest(),'rom3_rom4_gfx_audio_unchanged':True,'fixed_entrypoints_preserved':True,'gameplay_helpers_byte_identical_to_v6':True,'hud_layout_and_state_formatter_byte_identical_to_v6':True,'hud_row_step_pixels':12,'background':{'palette':9,'attribute':'0x1109','tile':'0xf270','type':'native static 50% dark-grey checker, not fractional alpha'},'text':{'font':'unchanged native sprite glyphs','white_rgb_source':'0x2e4c00','green_rgb_source':'0x2e4c80','outline_rgb':'0x000','palette_ownership':'temporary dynamic allocation, scan native records0..620 BOTH banks, exclude used groups and underlay9','restore':'before next originalIRQ, keep divergent complete native RGB update and current native brightness','page':'current native FF8030 shadow','all_32_groups_busy_fallback':'original D, no recolouring'},'scratch_used_max':'0xff7f7f'}
manifest['hud_layout_and_state_formatter_byte_identical_to_v6']=False
manifest['hud_rendering']='fast native ROM object template, identical glyphs/coordinates; original decimal formatter retained for10..255, identical single-digit shortcut'
manifest['menu_background']={'type':'opaque native sprite backplate over original black layer-disable','rgb':[17,17,17],'records':2,'screen_size':[384,224],'tile_base':'0x129c0','y_extension':'0x2000','graphics_modified':False}
(OUT/'PATCH_MANIFEST_V7.json').write_text(json.dumps(manifest,indent=2)+'\n')
print('V7_BUILD_OK bytes='+str(len(payload)))
print('ROM10_SHA256='+manifest['rom10_sha256'])
print('GAMEPLAY_HELPERS_V6_BYTE_IDENTICAL=1 FIXED_ENTRYPOINTS=1')
