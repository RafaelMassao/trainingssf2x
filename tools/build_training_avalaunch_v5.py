#!/usr/bin/env python3
"""ROM10-only v5 UI/HUD update; preserve all v4 engine hooks and gameplay helpers."""
from pathlib import Path
import hashlib
import json
import shutil
import subprocess
import zipfile

ROOT = Path(__file__).resolve().parents[1]
BASE = ROOT/'prototypes/ssf2xjr1/training_menu_avalaunch_v4_validated'
OUT = ROOT/'prototypes/ssf2xjr1/training_candidate_avalaunch_v5'
for d in ['chips','romset','screenshots/continuity']:
    (OUT/d).mkdir(parents=True,exist_ok=True)
def symbols(path):
    result={}
    for line in subprocess.check_output(['m68k-linux-gnu-nm','--defined-only',str(path)],text=True).splitlines():
        parts=line.split()
        if len(parts)==3:result[parts[2]]=int(parts[0],16)
    return result
old=symbols(BASE/'payload.elf')
source=(BASE/'ssf2x_training_avalaunch_v4.s').read_text()
source=source.replace('68000 training v4: safe refill and one-shot position.',
                      '68000 training v5: compact legible menu and live unpadded charge states.')
start=source.index('draw_training_menu:\n')
end=source.index('build_option_label:\n',start)
menu=source[start:end].replace('draw_training_menu:\n','draw_training_menu_v5:\n')
menu=menu.replace('        move.w  #0x70,%d1\n','        move.w  #0x58,%d1\n')
menu=menu.replace('        addi.w  #0x18,%d1\n','        addi.w  #0x0c,%d1\n')
menu=menu.replace('        move.w  #0x00d0,%d1\n','        move.w  #0x0098,%d1\n')
# Shorter hint frees two object records for the native black background.
old_hint='''        move.l  #0x42312041,MENU_BUF
        move.l  #0x4c544552,MENU_BUF+4
        move.l  #0x41204232,MENU_BUF+8
        move.l  #0x20534149,MENU_BUF+12
        move.l  #0x00000000,MENU_BUF+16
'''
new_hint='''        move.l  #0x4231204d,MENU_BUF
        move.l  #0x55444120,MENU_BUF+4
        move.l  #0x42322053,MENU_BUF+8
        move.l  #0x41490000,MENU_BUF+12
'''
assert old_hint in menu
menu=menu.replace(old_hint,new_hint)
menu=menu.replace('        bsr.w   clear_overlay_tail\n','        bsr.w   training_menu_background_v5\n        bsr.w   clear_overlay_tail\n')
span=old['build_option_label']-old['draw_training_menu']
source=source[:start]+f'''draw_training_menu:
        bra.w   draw_training_menu_v5
        .rept   {(span-4)//2}
        nop
        .endr

'''+source[end:]
start=source.index('draw_decimal_byte:\n')
end=source.index('emit_char:\n',start)
span=old['emit_char']-old['draw_decimal_byte']
source=source[:start]+f'''draw_decimal_byte:
        bra.w   draw_decimal_state_v5
        .rept   {(span-4)//2}
        nop
        .endr

'''+source[end:]
source+='''
/* V5 presentation helpers. No changes to v4 life, dizzy or position policy. */
'''+menu+'''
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

training_menu_background_v5:
        /* Replaced by the proven native background implementation before release. */
        rts

        .align 2
        .ascii "SSF2X_AVALAUNCH_V5_UI_HUD"
        .byte 0
        .align 2
'''
# Optional verified additions (background etc.) are kept outside the preserved base.
custom=ROOT/'tools/avalaunch_v5_verified_helpers.s'
if custom.exists():
    placeholder='''training_menu_background_v5:
        /* Replaced by the proven native background implementation before release. */
        rts
'''
    assert placeholder in source
    source=source.replace(placeholder,custom.read_text())
    assert '        bsr.w   poll_training_menu\n' in source
    source=source.replace('        bsr.w   poll_training_menu\n','        bsr.w   training_poll_ui_v5\n',1)
(OUT/'ssf2x_training_avalaunch_v5.s').write_text(source)
subprocess.run(['m68k-linux-gnu-as','-m68000','-o',str(OUT/'payload.o'),str(OUT/'ssf2x_training_avalaunch_v5.s')],check=True)
subprocess.run(['m68k-linux-gnu-ld','-Ttext=0x380000','-e','training_wrapper','-o',str(OUT/'payload.elf'),str(OUT/'payload.o')],check=True)
subprocess.run(['m68k-linux-gnu-objcopy','-O','binary',str(OUT/'payload.elf'),str(OUT/'payload.bin')],check=True)
new=symbols(OUT/'payload.elf')
fixed=['training_wrapper','apply_training_options','apply_dummy_position','clear_training_overlay',
       'training_stun_gate','training_input_gate','training_aux_input_gate',
       'training_core_input_gate','training_core_aux_input_gate',
       'draw_training_menu','build_option_label','build_option_value','draw_boxer_hud',
       'draw_text','draw_decimal_byte','emit_char','training_refill_p1','training_refill_p2',
       'training_refill_safe','training_position_once']
for name in fixed:assert old[name]==new[name],f'Fixed symbol moved: {name}'
payload=(OUT/'payload.bin').read_bytes()
assert len(payload)<0x80000
raw=bytearray(b'\xff'*0x80000);raw[:len(payload)]=payload
raw[0::2],raw[1::2]=bytes(raw[1::2]),bytes(raw[0::2])
(OUT/'chips/ssf2xjdi_training.10').write_bytes(raw)
for name in ['sfxjdi.03c','sfxjdi.04a']:
    shutil.copy2(BASE/'chips'/name,OUT/'chips'/name)
    assert (OUT/'chips'/name).read_bytes()==(BASE/'chips'/name).read_bytes()
image=bytearray((BASE/'ssf2xjdi_training_cpu.bin').read_bytes())
image[0x380000:]=b'\xff'*0x80000
image[0x380000:0x380000+len(payload)]=payload
assert image[:0x380000]==(BASE/'ssf2xjdi_training_cpu.bin').read_bytes()[:0x380000]
(OUT/'ssf2xjdi_training_cpu.bin').write_bytes(image)
with zipfile.ZipFile(BASE/'romset/ssf2xjr1d.zip') as src,zipfile.ZipFile(OUT/'romset/ssf2xjr1d.zip','w',zipfile.ZIP_DEFLATED) as dst:
    for name in src.namelist():dst.writestr(name,bytes(raw) if name=='ssf2xjdi_training.10' else src.read(name))
for name in ['mame_avalaunch_loader.lua','mame_avalaunch_input_validate.lua','mame_avalaunch_tabs_validate.lua','mame_v4_position_stun_validate.lua']:
    shutil.copy2(BASE/name,OUT/name)
manifest={'version':5,'payload_bytes':len(payload),'rom10_sha256':hashlib.sha256(raw).hexdigest(),
          'rom3_rom4_unchanged_from_v4':True,'fixed_symbols':{n:hex(new[n]) for n in fixed},
          'menu_line_step_pixels':12,'hud_number_format':'unpadded decimal, maximum two digits',
          'black_background_helper_supplied':custom.exists(),'v4_gameplay_helpers_byte_identical':True}
# Verify the complete health/position/stun/input helpers themselves, not merely their entrypoints.
for begin,end in [('training_refill_p1',None),('training_stun_gate','training_refill_p1')]:
    a=old[begin]-0x380000;b=(old[end]-0x380000) if end else len((BASE/'payload.bin').read_bytes())
    assert payload[a:b]==(BASE/'payload.bin').read_bytes()[a:b],begin
(OUT/'PATCH_MANIFEST_V5.json').write_text(json.dumps(manifest,indent=2)+'\n')
print('V5_BUILD_OK payload_bytes='+str(len(payload)))
print('ROM3_ROM4_AND_V4_GAMEPLAY_HELPERS_UNCHANGED=1')
print('ROM10_SHA256='+manifest['rom10_sha256'])
