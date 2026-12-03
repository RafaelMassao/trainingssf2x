#!/usr/bin/env python3
"""Fix life/refill and one-shot positioning in ROM10, retaining the v3 ROM3/4 entrypoints."""
from pathlib import Path
import subprocess
import hashlib
import shutil
import json
import zipfile

ROOT=Path(__file__).resolve().parents[1]
BASE=ROOT/'prototypes/ssf2xjr1/training_menu_avalaunch_v3_validated'
OUT=ROOT/'prototypes/ssf2xjr1/training_candidate_avalaunch_v4'
OUT.mkdir(exist_ok=True)
for d in ['chips','screenshots/continuity','romset']:(OUT/d).mkdir(parents=True,exist_ok=True)

def symbols(path):
    result={}
    for line in subprocess.check_output(['m68k-linux-gnu-nm','--defined-only',str(path)],text=True).splitlines():
        p=line.split()
        if len(p)==3:result[p[2]]=int(p[0],16)
    return result

old=symbols(BASE/'payload.elf')
source=(BASE/'ssf2x_training_avalaunch.s').read_text()
source=source.replace('68000 training wrapper candidate.','68000 training v4: safe refill and one-shot position.\n * ROM3/4 v3 entrypoints are fixed; update ROM10 only.')
for player in [1,2]:
    if player==1:
        block='''        tst.b   P1_HP_ON
        beq.s   .p1_meter
        move.w  #0x7fff,0x00ff8478  /* life */
        move.w  #0x7fff,0x00ff847a  /* life backup */
        move.w  #0x7fff,0x00ff860a  /* life HUD */
'''
    else:
        block='''        tst.b   P2_HP_ON
        beq.s   .p2_meter
        move.w  #0x7fff,0x00ff8878
        move.w  #0x7fff,0x00ff887a
        move.w  #0x7fff,0x00ff8a0a
'''
    assert block in source
    replacement=f'''        jsr     training_refill_p{player}
        .rept   14                 /* 4-byte BSR + 28-byte pad = original 32 bytes */
        nop
        .endr
'''
    replacement=replacement.replace('jsr     training_refill','bsr.w   training_refill')
    source=source.replace(block,replacement)
start=source.index('apply_dummy_position:\n')
end=source.index('clear_training_overlay:\n',start)
old_position=source[start:end]
span=old['clear_training_overlay']-old['apply_dummy_position']
assert span%2==0 and span>=6
source=source[:start]+f'''apply_dummy_position:
        bra.w   training_position_once
        .rept   {(span-4)//2}       /* retain all downstream ROM3/4 target addresses */
        nop
        .endr

'''+source[end:]
new_position=old_position.replace('apply_dummy_position:\n','''training_position_once:
        tst.b   MENU_OPEN           /* selection is committed only after menu closes */
        bne.w   .position_done
''')
new_position=new_position.replace('''        tst.b   MENU_OPEN          /* let native camera settle during preview */
        bne.s   .position_done
''','')
assert 'clr.b   POS_PENDING' in new_position
camera_sync='''        move.w  %d1,0x00ff8ed4      /* native horizontal camera origin, one shot */
        move.w  %d1,%d3
        subi.w  #0x00c0,%d3
        move.w  %d3,0x00ff8036      /* same-frame scroll companion */
'''
for marker in ['        addi.w  #0x00c0,%d1',
               '        addi.w  #0x0028,%d1',
               '        addi.w  #0x0158,%d1']:
    assert marker in new_position
    new_position=new_position.replace(marker,camera_sync+marker)
source+='''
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

'''+new_position+'''\n        .align 2
        .ascii "SSF2X_AVALAUNCH_V4_SAFE_REFILL_POS_ONCE"
        .byte 0
        .align 2
'''
(OUT/'ssf2x_training_avalaunch_v4.s').write_text(source)
subprocess.run(['m68k-linux-gnu-as','-m68000','-o',str(OUT/'payload.o'),str(OUT/'ssf2x_training_avalaunch_v4.s')],check=True)
subprocess.run(['m68k-linux-gnu-ld','-Ttext=0x380000','-e','training_wrapper','-o',str(OUT/'payload.elf'),str(OUT/'payload.o')],check=True)
subprocess.run(['m68k-linux-gnu-objcopy','-O','binary',str(OUT/'payload.elf'),str(OUT/'payload.bin')],check=True)
new=symbols(OUT/'payload.elf')
fixed=['training_wrapper','apply_training_options','apply_dummy_position','clear_training_overlay','training_stun_gate','training_input_gate','training_aux_input_gate','training_core_input_gate','training_core_aux_input_gate']
for name in fixed:assert old[name]==new[name],f'Fixed entrypoint moved: {name}'
payload=(OUT/'payload.bin').read_bytes()
assert len(payload)<0x80000
raw=bytearray(b'\xff'*0x80000)
raw[:len(payload)]=payload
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
with zipfile.ZipFile(BASE/'romset/ssf2xjr1d.zip') as original,zipfile.ZipFile(OUT/'romset/ssf2xjr1d.zip','w',zipfile.ZIP_DEFLATED) as archive:
    for name in original.namelist():archive.writestr(name,bytes(raw) if name=='ssf2xjdi_training.10' else original.read(name))
shutil.copy2(BASE/'mame_avalaunch_loader.lua',OUT/'mame_avalaunch_loader.lua')
manifest={
 'version':4,'changed_chips_from_v3':['ROM10'],'rom3_rom4_byte_identical_to_v3':True,
 'payload_bytes':len(payload),'fixed_entrypoints':{n:hex(new[n]) for n in fixed},
 'rom10_sha256':hashlib.sha256(raw).hexdigest(),
 'rom3_sha256':hashlib.sha256((OUT/'chips/sfxjdi.03c').read_bytes()).hexdigest(),
 'rom4_sha256':hashlib.sha256((OUT/'chips/sfxjdi.04a').read_bytes()).hexdigest(),
 'health_policy':'refill only when both actors idle/crouch, no hitfreeze/dizzy or active attacker projectile',
 'position_policy':'actors, native camera FF8ED4 and scroll FF8036 applied once after menu closes or at round start; no coordinate pin',
}
(OUT/'PATCH_MANIFEST_V4.json').write_text(json.dumps(manifest,indent=2)+'\n')
print('V4_BUILD_OK payload_bytes='+str(len(payload)))
print('ROM3_ROM4_UNCHANGED=1 ALL_FIXED_ENTRYPOINTS_UNCHANGED=1')
print('ROM10_SHA256='+manifest['rom10_sha256'])
