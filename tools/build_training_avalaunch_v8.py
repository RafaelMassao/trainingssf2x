#!/usr/bin/env python3
"""V8: native P2 joystick hold, not actor/position freezing. V7 immutable base."""
from pathlib import Path
import hashlib,json,shutil,subprocess,zipfile
ROOT=Path(__file__).resolve().parents[1]
BASE=ROOT/'prototypes/ssf2xjr1/training_menu_avalaunch_v7_validated'
OUT=ROOT/'prototypes/ssf2xjr1/training_candidate_avalaunch_v8'
for folder in ('chips','romset','screenshots/continuity','validation'):(OUT/folder).mkdir(parents=True,exist_ok=True)
def symbols(path):
    result={}
    for line in subprocess.check_output(['m68k-linux-gnu-nm','--defined-only',str(path)],text=True).splitlines():
        parts=line.split()
        if len(parts)==3:result[parts[2]]=int(parts[0],16)
    return result
old=symbols(BASE/'payload.elf')
s=(BASE/'ssf2x_training_avalaunch_v7.s').read_text().replace('0x5457','0x5458')
s=s.replace('        .equ    OBJ_FIRST,','''        .equ    DIR_MODE_V8,     0x00ff7f34 /*0 free,1..8 fixed absolute joystick directions*/
        .equ    DIR_CAPTURE_V8,  0x00ff7f35 /*P1 joystick selection sub-menu*/
        .equ    DIR_WORD_V8,     0x00ff7f36 /*cached active-low IN0 P2 direction mask*/
        .equ    OBJ_FIRST,''',1)
s=s.replace('        move.w  #0x5458,SIGNATURE\n','''        clr.b   DIR_MODE_V8
        clr.b   DIR_CAPTURE_V8
        move.w  #0xffff,DIR_WORD_V8
        move.w  #0x5458,SIGNATURE
''',1)
def stub(start,end,target):
    global s
    lo=s.index(start+':\n');hi=s.index(end+':\n',lo)
    original=s[lo:hi]
    size=old[end]-old[start]
    assert size>=4 and size%2==0
    s=s[:lo]+start+':\n        bra.w   '+target+f'\n        .rept {(size-4)//2}\n        nop\n        .endr\n\n'+s[hi:]
    return original
poll=stub('poll_training_menu','next_menu_tab','poll_training_menu_v8')
cycle=stub('cycle_selected_option','apply_training_options','cycle_selected_option_v8')
labels=stub('build_option_label','build_option_value','build_option_label_v8')
values=stub('build_option_value','draw_boxer_hud','build_option_value_v8')
stub('training_input_gate','training_aux_input_gate','training_input_gate_v8')
stub('training_core_input_gate','training_core_aux_input_gate','training_core_input_gate_v8')
# Original menu policy is retained; the DUMMY tab now has row2 for input hold.
poll=poll.replace('poll_training_menu:\n','poll_training_menu_v8:\n',1)
assert poll.count('andi.w  #0x1000,%d0')==1
poll=poll.replace('andi.w  #0x1000,%d0','andi.w  #0x0100,%d0',1)
poll=poll.replace('Coin 1 input is active-low bit 0x1000','P1 Start input is active-low bit 0x0100')
poll=poll.replace('        moveq   #1,%d1\n        cmpi.b  #1,MENU_TAB','        moveq   #2,%d1\n        cmpi.b  #1,MENU_TAB',1)
poll=poll.replace('        tst.b   MENU_OPEN\n        beq.s   .exit_guard_check','        tst.b   MENU_OPEN\n        bne.s   .v8_menu_still_open\n        clr.b   DIR_CAPTURE_V8\n        bra.s   .exit_guard_check\n.v8_menu_still_open:',1)
poll=poll.replace('''        tst.b   MENU_OPEN
        beq.w   .menu_input_done
        btst    #5,%d0''','''        tst.b   MENU_OPEN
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
        btst    #5,%d0''',1)
cycle=cycle.replace('cycle_selected_option:\n','cycle_selected_option_legacy_v8:\n',1)
labels=labels.replace('build_option_label:\n','build_option_label_legacy_v8:\n',1)
values=values.replace('build_option_value:\n','build_option_value_legacy_v8:\n',1)
# Renderer: DUMMY row ids4,5,7 preserve BOXER global option6.
s=s.replace('''        moveq   #4,%d7
        moveq   #2,%d6
        cmpi.b  #1,MENU_TAB''','''        moveq   #4,%d7
        moveq   #3,%d6
        cmpi.b  #1,MENU_TAB''',1)
s=s.replace('''.menu_rows_ready_v7:
        moveq   #0,%d5''','''.menu_rows_ready_v7:
        tst.b   DIR_CAPTURE_V8
        beq.s   .v8_regular_rows
        moveq   #7,%d7
        moveq   #1,%d6
.v8_regular_rows:
        moveq   #0,%d5
        tst.b   DIR_CAPTURE_V8
        beq.s   .v8_regular_selection
        moveq   #2,%d5
.v8_regular_selection:''',1)
s=s.replace('''.menu_row_v7:
        move.b  FONT_WHITE_SLOT''','''.menu_row_v7:
        cmpi.b  #1,MENU_TAB
        bne.s   .v8_row_index_ready
        cmpi.b  #6,%d7
        bne.s   .v8_row_index_ready
        moveq   #7,%d7
.v8_row_index_ready:
        move.b  FONT_WHITE_SLOT''',1)
s=s.replace('''        move.w  #0x0070,%d0
        move.w  #0x0098,%d1
        lea     MENU_BUF,%a0''','''        tst.b   DIR_CAPTURE_V8
        beq.s   .v8_footer_ready
        lea     capture_footer_v8(%pc),%a0
        bsr.w   copy_menu_string_v8
.v8_footer_ready:
        move.w  #0x0070,%d0
        move.w  #0x0098,%d1
        lea     MENU_BUF,%a0''',1)
helpers=r'''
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
'''
helpers+=poll+'\n'+cycle+'\n'+labels+'\n'+values+'\n'
directions=[('LIVRE',0),('BAIXO ESQ',6),('BAIXO',4),('BAIXO DIR',5),('ESQUERDA',2),('DIREITA',1),('CIMA ESQ',10),('CIMA',8),('CIMA DIR',9)]
helpers+='        .align 2\ndirection_words_v8:\n        .word '+','.join(hex(0xffff^(bits<<8)) for _,bits in directions)+'\n'
reverse={bits:mode for mode,(_,bits) in enumerate(directions)}
helpers+='physical_to_mode_v8:\n        .byte '+','.join(str(reverse.get(bits,0)) for bits in range(16))+'\n        .align 2\ndirection_names_v8:\n'
for name,_ in directions:
    data=name.encode()+b'\0';data+=b'\0'*(16-len(data))
    helpers+='        .byte '+','.join(str(v) for v in data)+'\n'
for label,text in [('direction_label_v8','DIRECAO'),('capture_label_v8','SEGURE MANCHE'),('capture_footer_v8','B1 OK B2 VOLTA')]:
    helpers+=label+':\n        .asciz "'+text+'"\n'
helpers+='        .align 2\n        .asciz "SSF2X_AVALAUNCH_V8_P2_JOYSTICK_HOLD_ONLY"\n        .align 2\n'
s+=helpers
assembly=OUT/'ssf2x_training_avalaunch_v8.s';assembly.write_text(s)
subprocess.run(['m68k-linux-gnu-as','-m68000','-o',str(OUT/'payload.o'),str(assembly)],check=True)
subprocess.run(['m68k-linux-gnu-ld','-Ttext=0x380000','-e','training_wrapper','-o',str(OUT/'payload.elf'),str(OUT/'payload.o')],check=True)
new=symbols(OUT/'payload.elf')
for key,val in old.items():
    if not key.startswith('.') and (val<old['training_refill_p1'] or key in ('draw_training_menu_v5','draw_decimal_state_v5','draw_hud_bar_v6')):
        if key in new:assert new[key]==val,(key,hex(val),hex(new[key]))
subprocess.run(['m68k-linux-gnu-objcopy','-O','binary',str(OUT/'payload.elf'),str(OUT/'payload.bin')],check=True)
payload=(OUT/'payload.bin').read_bytes();previous=(BASE/'payload.bin').read_bytes()
for lo,hi in [('apply_training_options','draw_training_menu'),('draw_text','training_input_gate'),('training_aux_input_gate','training_core_input_gate'),('training_core_aux_input_gate','draw_training_menu_v5'),('draw_decimal_state_v5','draw_hud_bar_v6')]:
    a=old[lo]-0x380000;b=old[hi]-0x380000
    assert payload[a:b]==previous[a:b],('unchanged-gameplay',lo,hi)
for label,end,moved in [('cycle_selected_option','apply_training_options','cycle_selected_option_legacy_v8'),('build_option_label','build_option_value','build_option_label_legacy_v8'),('build_option_value','draw_boxer_hud','build_option_value_legacy_v8')]:
    a=old[label]-0x380000;n=old[end]-old[label];b=new[moved]-0x380000
    assert payload[b:b+n]==previous[a:a+n],('legacy-menu-policy',label)
assert len(payload)<0x80000
raw=bytearray(b'\xff'*0x80000);raw[:len(payload)]=payload;raw[0::2],raw[1::2]=bytes(raw[1::2]),bytes(raw[0::2])
(OUT/'chips/ssf2xjdi_training.10').write_bytes(raw)
for name in ('sfxjdi.03c','sfxjdi.04a'):shutil.copy2(BASE/'chips'/name,OUT/'chips'/name)
image=bytearray((BASE/'ssf2xjdi_training_cpu.bin').read_bytes());image[0x380000:]=b'\xff'*0x80000;image[0x380000:0x380000+len(payload)]=payload
(OUT/'ssf2xjdi_training_cpu.bin').write_bytes(image)
with zipfile.ZipFile(BASE/'romset/ssf2xjr1d.zip')as src,zipfile.ZipFile(OUT/'romset/ssf2xjr1d.zip','w',zipfile.ZIP_DEFLATED)as dst:
    for name in src.namelist():dst.writestr(name,bytes(raw) if name=='ssf2xjdi_training.10' else src.read(name))
shutil.copy2(BASE/'mame_avalaunch_loader.lua',OUT/'mame_avalaunch_loader.lua')
monitor=(BASE/'mame_v7_palette_monitor.lua').read_text()
(OUT/'mame_v8_palette_monitor.lua').write_text(monitor)
for oldname,newname in [('mame_v7_ui_validate.lua','mame_v8_ui_validate.lua'),('mame_v7_super_hud_validate.lua','mame_v8_super_hud_validate.lua'),('mame_v7_position_stun_validate.lua','mame_v8_position_stun_validate.lua')]:
    text=(BASE/oldname).read_text().replace('V7_ROOT','V8_ROOT').replace('mame_v7_palette_monitor.lua','mame_v8_palette_monitor.lua').replace('training_candidate_avalaunch_v7','training_candidate_avalaunch_v8').replace('0x5457','0x5458').replace('V7','V8').replace('v7-','v8-')
    text=text.replace('pulse(c1,36)','pulse(s1,36)')
    (OUT/newname).write_text(text)
# Maximum DUMMY rows: header/cursors18, labels30? DIRECAO7 gives28,
# values22, footer11, background2 =81 records. No list marker overwrite.
capacity=18+sum(len(x.replace(' ','')) for x in ['STUN DUMMY','POSICAO DUMMY','DIRECAO'])+6+8+8+11+2
assert capacity<=81
manifest=json.loads((BASE/'PATCH_MANIFEST_V7.json').read_text())
manifest.update({'version':8,'payload_bytes':len(payload),'rom10_sha256':hashlib.sha256(raw).hexdigest(),
 'base_v7_rom10_sha256':hashlib.sha256((BASE/'chips/ssf2xjdi_training.10').read_bytes()).hexdigest(),
 'signature':'0x5458','rom3_rom4_gfx_audio_unchanged':True,'gameplay_helpers_byte_identical_to_v7_except_directional_input_gates':True,
 'input_hold':{'player':2,'absolute_directions':True,'relative_facing_auto_swap':False,'actor_position_state_frozen':False,'p1_and_p2_attack_buttons_preserved':True,'menu_exit_guard_overrides_hold':True,'states':[{'mode':i,'name':name,'positive_bits':bits}for i,(name,bits)in enumerate(directions)],'mode_address':'FF7F34','capture_address':'FF7F35','cached_word_address':'FF7F36','main_input_mask':'0F00','menu':'DUMMY row2 DIRECAO, left/right cycle, B1 selects using P1 joystick, B2 cancels capture','neutral_capture':'LIVRE/manual input','worst_case_dummy_menu_objects':capacity},
 'new_feature_scratch_max':'0xff7f37'})
manifest['menu_entry']={'input':'P1 Start','port':'IN2','physical_address':'804020','active_low_mask':'0100','open_on_release_after_native_ticks':31,'coin_opens_menu':False}
(OUT/'PATCH_MANIFEST_V8.json').write_text(json.dumps(manifest,indent=2,ensure_ascii=False)+'\n')
print('V8_BUILD_OK bytes='+str(len(payload)))
print('ROM10_SHA256='+manifest['rom10_sha256'])
print('ONLY_P2_DIRECTION_BITS_CHANGED=1 CORE_GAMEPLAY_V7_IDENTICAL=1 FIXED_LEGACY_TARGETS=1 MENU_MAX_OBJECTS='+str(capacity))
