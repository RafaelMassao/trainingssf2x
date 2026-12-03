#!/usr/bin/env python3
"""V9S: add the already-used HUD checker behind the menu. BUILD ONLY: NO QA."""
from pathlib import Path
import hashlib, json, subprocess, zlib, zipfile
ROOT=Path(__file__).resolve().parents[1]
BASE=ROOT/'prototypes/ssf2xjr1/training_menu_avalaunch_v9_mame_checked'
OUT=ROOT/'prototypes/ssf2xjr1/training_candidate_avalaunch_v9_shadow_UNTESTED'
D=ROOT/'delivery/avalaunch_v9_shadow_UNTESTED'
def symbols(path):
    return {a[2]:int(a[0],16) for line in subprocess.check_output(['m68k-linux-gnu-nm','--defined-only',str(path)],text=True).splitlines() if len(a:=line.split())==3}
old=symbols(BASE/'payload.elf')
s=(BASE/'ssf2x_training_avalaunch_v9.s').read_text()
s=s.replace('68000 training v9 candidate: HUD-style menu overlay, no full-screen video takeover.','68000 training V9S UNTESTED: same HUD checker behind menu.',1)
lo=s.index('draw_training_menu_v7:\n');hi=s.index('        .align 2\n',lo)
menu=s[lo:hi]
start=menu.index('        /* V9: same font/sprite path')
end=menu.index('.v9_menu_text:\n',start)
menu=menu[:start]+'''        /* Same F270 32x32 checker/palette9/1109 as the working HUD.
         * 27 small records cover288x96. No native-layer takeover.
         */
        jsr     draw_menu_shadow_v9s:l
        .rept 25
        nop
        .endr
'''+menu[end:]
menu=menu.replace('bsr.w   build_option_label','bsr.w   menu_shadow_label_v9s',1)
menu=menu.replace('bsr.w   build_option_value','bsr.w   menu_shadow_value_v9s',1)
menu=menu.replace('move.w  #0x150,%d0','move.w  #0x140,%d0',1)
menu=menu.replace('move.w  #0x0098,%d1','move.w  #0x0090,%d1',1)
for a,b in [('0x4231204d','0x42312042'),('0x55444120','0x32000000'),('0x42322053','0x00000000'),('0x41490000','0x00000000')]:
    assert menu.count(a)==1
    menu=menu.replace(a,b,1)
s=s[:lo]+menu+s[hi:]
s+=r'''
/* V9S presentation only. Preserve all registers except the advanced OBJ pointer.
 * Small32x32 blocks are byte-for-byte the HUD's tile/palette/geometry format.
 */
draw_menu_shadow_v9s:
        movem.l %d0-%d7/%a0/%a2-%a4,-(%sp)
        move.w  #0x0040,%d1
        moveq   #2,%d6
.shadow_row_v9s:
        move.w  #0x0070,%d0
        moveq   #8,%d5
.shadow_column_v9s:
        cmpa.l  #OBJ_END,%a1
        bcc.s   .shadow_done_v9s
        move.w  %d0,%d3
        ori.w   #0xe000,%d3
        move.w  %d3,(%a1)
        move.w  %d1,2(%a1)
        move.w  #0xf270,4(%a1)
        move.w  #0x1109,6(%a1)
        movea.l %a1,%a3
        adda.l  #0x8000,%a3
        move.w  %d3,(%a3)
        move.w  %d1,2(%a3)
        move.w  #0xf270,4(%a3)
        move.w  #0x1109,6(%a3)
        adda.l  #8,%a1
        addi.w  #32,%d0
        dbra    %d5,.shadow_column_v9s
        addi.w  #32,%d1
        dbra    %d6,.shadow_row_v9s
.shadow_done_v9s:
        movem.l (%sp)+,%d0-%d7/%a0/%a2-%a4
        rts

/* Shorter display names leave room for the checker. Options/inputs unchanged. */
menu_shadow_label_v9s:
        cmpi.b  #7,%d7
        bne.s   .short_label_v9s
        tst.b   DIR_CAPTURE_V8
        bne.w   build_option_label
.short_label_v9s:
        move.w  %d7,%d0
        lsl.w   #3,%d0
        lea     menu_shadow_names_v9s(%pc),%a0
        adda.w  %d0,%a0
        bra.w   copy_menu_string_v8
menu_shadow_value_v9s:
        cmpi.b  #4,%d7
        bcc.w   build_option_value
        lea     P1_HP_ON,%a0
        adda.w  %d7,%a0
        tst.b   (%a0)
        beq.s   .value_no_v9s
        lea     menu_shadow_yes_v9s(%pc),%a0
        bra.w   copy_menu_string_v8
.value_no_v9s:
        lea     menu_shadow_no_v9s(%pc),%a0
        bra.w   copy_menu_string_v8
        .align 2
menu_shadow_yes_v9s:
        .asciz "SIM"
menu_shadow_no_v9s:
        .asciz "NAO"
        .align 2
menu_shadow_names_v9s:
'''
labels=['VIDA1','SUP1','VIDA2','SUP2','STUN','POS','HUD','DIR']
for text in labels:
    data=text.encode()+b'\0';data+=b'\0'*(8-len(data))
    s+='        .byte '+','.join(str(v) for v in data)+'\n'
s+='        .align 2\n        .asciz "SSF2X_V9S_MENU_HUD_CHECKER_UNTESTED"\n        .align 2\n'
OUT.mkdir(parents=True,exist_ok=True);D.mkdir(parents=True,exist_ok=True)
asm=OUT/'ssf2x_training_avalaunch_v9_shadow.s';asm.write_text(s)
subprocess.run(['m68k-linux-gnu-as','-m68000','-o',str(OUT/'payload.o'),str(asm)],check=True)
subprocess.run(['m68k-linux-gnu-ld','-Ttext=0x380000','-e','training_wrapper','-o',str(OUT/'payload.elf'),str(OUT/'payload.o')],check=True)
new=symbols(OUT/'payload.elf')
for name,address in old.items():
    if name not in ('__bss_start','_edata','_end'):
        assert new.get(name)==address,('fixed-address',name)
subprocess.run(['m68k-linux-gnu-objcopy','-O','binary',str(OUT/'payload.elf'),str(OUT/'payload.bin')],check=True)
payload=(OUT/'payload.bin').read_bytes();previous=(BASE/'payload.bin').read_bytes()
a=old['draw_training_menu_v7']-0x380000;b=old['training_prepare_font_fast_v7']-0x380000
assert payload[:a]==previous[:a] and payload[b:len(previous)]==previous[b:]
# Build-time capacity calculation, not execution/emulator validation.
header=sum(map(len,['TREINO','DUMMY','BOXER']))+2
bg=9*3
capacity={'treino':header+sum(map(len,labels[:4]))+4*3+4+bg,
          'dummy':header+len('STUN')+len('POS')+len('DIR')+6+8+8+4+bg,
          'capture':header+len('SEGUREMANCHE')+8+len('B1OKB2VOLTA')+bg}
assert max(capacity.values())<=81
cpu=bytearray(b'\xff'*0x80000);cpu[:len(payload)]=payload
raw=bytearray(cpu);raw[0::2],raw[1::2]=bytes(cpu[1::2]),bytes(cpu[0::2])
chip=D/'ssf2xjdi_training.10';chip.write_bytes(raw)
manifest={'version':'V9S_SHADOW_UNTESTED','emulator_tests_run':False,'physical_board_tests_run':False,
          'user_requested_no_tests':True,'payload_bytes':len(payload),'rom10_bytes':len(raw),
          'rom10_sha256':hashlib.sha256(raw).hexdigest(),'rom10_crc32':f'{zlib.crc32(raw)&0xffffffff:08X}',
          'menu_checker':{'tile':'F270','attributes':'1109','palette':9,'block_size':[32,32],'records':bg,'rectangle_pixels':[48,48,288,96]},
          'menu_record_budget':capacity,'menu_labels':labels,'life_and_super_value_labels':['NAO','SIM'],
          'hud_controls_options_gameplay_unchanged':True,'rom3_rom4_unchanged':True,'native_layers_disabled':False,'native_objects_erased':False}
(D/'MANIFESTO_V9S_NAO_TESTADA.json').write_text(json.dumps(manifest,indent=2,ensure_ascii=False)+'\n')
readme=f'''V9S — SOMBRA DO HUD NO MENU — NÃO TESTADA

Atualize SOMENTE a ROM10 com ssf2xjdi_training.10. As ROMs3/4 não mudaram.
512KiB no mesmo formato físico de gravação anterior. CRC32 {manifest['rom10_crc32']}.
SHA256 {manifest['rom10_sha256']}

Mesma sombra cinza quadriculada do HUD: tilesF270, atributos1109, palette9.
27blocos pequenos cobrem a região do menu, sem apagar o cenário. Fonte e
HUD anteriores preservados. Para caber no limite de81sprites, abreviados
somente rótulos: VIDA1/SUP1/VIDA2/SUP2, STUN/POS/DIR; vida/super SIM/NAO.
Guias, Start, opções e funções de treino continuam iguais. Rodapé B1 B2.

NÃO foi executado MAME, QA ou teste na placa nesta versão, a seu pedido.
Somente montagem e verificações estruturais de geração do arquivo.
A v9 anterior foi preservada. Reversões continuam adiadas.
'''
(D/'LEIA_ME_V9S_NAO_TESTADA.txt').write_text(readme)
with zipfile.ZipFile(D/'SSF2X_V9S_SOMBRA_HUD_NAO_TESTADA.zip','w',zipfile.ZIP_DEFLATED)as z:
    for path in [chip,D/'MANIFESTO_V9S_NAO_TESTADA.json',D/'LEIA_ME_V9S_NAO_TESTADA.txt']:
        z.write(path,path.name)
    z.write(asm,'fonte/'+asm.name)
    z.write(Path(__file__),'fonte/'+Path(__file__).name)
print('BUILD_ONLY_NO_EMULATOR_TESTS')
print('ROM10='+str(chip))
print('ZIP='+str(D/'SSF2X_V9S_SOMBRA_HUD_NAO_TESTADA.zip'))
print('CRC32='+manifest['rom10_crc32']+' PAYLOAD='+str(len(payload))+' BUDGET='+str(capacity))
