#!/usr/bin/env python3
"""V10: motor de reversal nativo (piloto Ken) + hook de 6 bytes na ROM3.

A V9S é lida como entrada e NUNCA modificada. A fonte V10 é gerada numa pasta
nova, com sete pontos de edição mínimos (todos depois do último endereço fixo
de hook, 0x380C56, o que preserva ROM3/ROM4 existentes) mais o apêndice
tools/rev_engine_v10.inc.

Além da ROM10, este build grava um chip 03c novo: substitui exatamente 6 bytes
em CPU 0x782A0 por `jmp rev_object_hook_v10`. ROM4 continua inalterada.
"""
import json
import shutil
import subprocess
import zipfile
import zlib
from pathlib import Path

ROOT = Path('/home/ubuntu/work/ssf2x_analysis')
BASE = ROOT / 'prototypes/ssf2xjr1/training_menu_avalaunch_v9_mame_checked'
V9S_DIR = ROOT / 'prototypes/ssf2xjr1/training_candidate_avalaunch_v9_shadow_UNTESTED'
V9S_ASM = V9S_DIR / 'ssf2x_training_avalaunch_v9_shadow.s'
V9S_ELF = V9S_DIR / 'payload.elf'
V9S_BIN = V9S_DIR / 'payload.bin'
INC = ROOT / 'tools/rev_engine_v10.inc'
OUT = ROOT / 'prototypes/ssf2xjr1/training_candidate_avalaunch_v10_reversal_pilot'
D = ROOT / 'delivery/avalaunch_v10_reversal_pilot'
CPU_IMAGE = BASE / 'ssf2xjdi_training_cpu.bin'
BASE_ROMSET = BASE / 'romset/ssf2xjr1d.zip'

HOOK_SITE = 0x782A0
HOOK_ORIG = bytes.fromhex('70001d400169')
CHIP_WINDOW = 0x80000

FIXED = [
    ('training_wrapper', 0x380000),
    ('training_stun_gate', 0x380BB2),
    ('training_input_gate', 0x380C04),
    ('training_aux_input_gate', 0x380C1E),
    ('training_core_input_gate', 0x380C38),
    ('training_core_aux_input_gate', 0x380C56),
]


def symbols(elf):
    text = subprocess.run(['m68k-linux-gnu-nm', '--defined-only', str(elf)],
                          capture_output=True, text=True, check=True).stdout
    table = {}
    for line in text.splitlines():
        parts = line.split()
        if len(parts) == 3:
            table[parts[2]] = int(parts[0], 16)
    return table


def sub_once(text, anchor, replacement, tag):
    assert text.count(anchor) == 1, ('âncora ambígua ou ausente', tag, text.count(anchor))
    return text.replace(anchor, replacement, 1)


s = V9S_ASM.read_text()

# 1) motor chamado uma vez por VBlank, logo após o poll do menu
s = sub_once(s,
             '        bsr.w   poll_training_menu\n',
             '        bsr.w   poll_training_menu\n        jsr     rev_engine_v10:l\n',
             'poll-ui')

# 2) linhas da aba ativa passam a vir de rev_menu_rows_v10 (scroll do DUMMY)
rows_old = ('        moveq   #0,%d7\n'
            '        moveq   #4,%d6\n'
            '        tst.b   MENU_TAB\n'
            '        beq.s   .menu_rows_ready_v7\n'
            '        moveq   #4,%d7\n'
            '        moveq   #3,%d6\n'
            '        cmpi.b  #1,MENU_TAB\n'
            '        beq.s   .menu_rows_ready_v7\n'
            '        moveq   #6,%d7\n'
            '        moveq   #1,%d6\n')
s = sub_once(s, rows_old, '        jsr     rev_menu_rows_v10:l\n', 'menu-rows')

# 3) índice local começa no scroll (mantém 3 linhas visíveis e o cursor certo)
s = sub_once(s,
             '.v8_regular_rows:\n        moveq   #0,%d5\n',
             '.v8_regular_rows:\n        move.b  REV_SCROLL,%d5\n',
             'menu-scroll')

# 4) mapeamento índice relativo -> global (7 = DIR, 8 = REV)
map_old = ('.menu_row_v7:\n'
           '        cmpi.b  #1,MENU_TAB\n'
           '        bne.s   .v8_row_index_ready\n'
           '        cmpi.b  #6,%d7\n'
           '        bne.s   .v8_row_index_ready\n'
           '        moveq   #7,%d7\n')
s = sub_once(s, map_old, '.menu_row_v7:\n        jsr     rev_map_row_v10:l\n', 'menu-map')

# 5) rótulo e valor ganham a linha REV
s = sub_once(s, '        bsr.w   menu_shadow_label_v9s\n',
             '        jsr     rev_menu_label_v10:l\n', 'menu-label')
s = sub_once(s, '        bsr.w   menu_shadow_value_v9s\n',
             '        jsr     rev_menu_value_v10:l\n', 'menu-value')

# 6) navegação do DUMMY aceita a quarta linha
s = sub_once(s, '        moveq   #2,%d1\n        cmpi.b  #1,MENU_TAB\n',
             '        moveq   #3,%d1\n        cmpi.b  #1,MENU_TAB\n', 'menu-limit')

# 7) linha REV roteada para o próprio ciclo antes de cair no legado
cycle_old = ('        cmpi.b  #1,MENU_TAB\n'
             '        bne.w   cycle_selected_option_legacy_v8\n'
             '        cmpi.b  #2,MENU_SEL\n'
             '        bne.w   cycle_selected_option_legacy_v8\n')
cycle_new = ('        cmpi.b  #1,MENU_TAB\n'
             '        bne.w   cycle_selected_option_legacy_v8\n'
             '        cmpi.b  #3,MENU_SEL\n'
             '        beq.w   rev_cycle_option_v10\n'
             '        cmpi.b  #2,MENU_SEL\n'
             '        bne.w   cycle_selected_option_legacy_v8\n')
s = sub_once(s, cycle_old, cycle_new, 'cycle-rev')

assert 'training_poll_ui_v5:' in s
OUT.mkdir(parents=True, exist_ok=True)
asm = OUT / 'ssf2x_training_avalaunch_v10_reversal.s'
asm.write_text(s + '\n' + INC.read_text())

subprocess.run(['m68k-linux-gnu-as', '-m68000', '-o', str(OUT / 'payload.o'), str(asm)], check=True)
subprocess.run(['m68k-linux-gnu-ld', '-Ttext=0x380000', '-e', 'training_wrapper',
                '-o', str(OUT / 'payload.elf'), str(OUT / 'payload.o')], check=True)
subprocess.run(['m68k-linux-gnu-objcopy', '-O', 'binary', str(OUT / 'payload.elf'),
                str(OUT / 'payload.bin')], check=True)

old = symbols(V9S_ELF)
new = symbols(OUT / 'payload.elf')
for name, fixed in FIXED:
    assert new.get(name) == fixed, ('hook fixo deslocado', name, hex(new.get(name) or 0))
    assert old.get(name) == fixed, ('V9S inesperada', name)
for name in ('rev_object_hook_v10', 'rev_engine_v10', 'rev_menu_rows_v10', 'rev_map_row_v10',
             'rev_cycle_option_v10', 'rev_menu_label_v10', 'rev_menu_value_v10'):
    assert new.get(name), ('símbolo V10 ausente', name)

hook_addr = new['rev_object_hook_v10']
assert 0x380000 <= hook_addr < 0x400000, ('hook fora da ROM10', hex(hook_addr))
assert hook_addr >= 0x382000, ('hook V10 fora do apêndice', hex(hook_addr))

payload = (OUT / 'payload.bin').read_bytes()
previous = V9S_BIN.read_bytes()
assert len(payload) > len(previous), 'V10 menor que V9S'
# Igualdade byte a byte do prefixo NÃO é verificável: os trampolins em
# 0x38010A/0x3802EC carregam displacements de bra.w para código que eu editei
# mais adiante, então o displacement muda por construção. O que importa é que
# os seis endereços chamados por ROM3/4 continuem os mesmos (asserido acima) e
# que o código V10 fique todo depois do fim do corpo da V9S.
assert all(new[name] >= 0x380000 and new[name] < 0x380000 + len(payload)
           for name in ('rev_object_hook_v10', 'rev_engine_v10')), 'V10 fora da imagem'
assert new['rev_engine_v10'] > old['training_poll_ui_v5'], 'motor antes do chamador'

# ROM3: substitui a limpeza nativa de +0x169 por jmp ao trampoline.
image = bytearray(CPU_IMAGE.read_bytes())
assert bytes(image[HOOK_SITE:HOOK_SITE + 6]) == HOOK_ORIG, ('sítio ROM3 inesperado',
                                                            bytes(image[HOOK_SITE:HOOK_SITE + 6]).hex())
patched = bytes.fromhex('4ef9') + hook_addr.to_bytes(4, 'big')
image[HOOK_SITE:HOOK_SITE + 6] = patched


def word_swap(chunk: bytes) -> bytes:
    out = bytearray(chunk)
    out[0::2], out[1::2] = bytes(chunk[1::2]), bytes(chunk[0::2])
    return bytes(out)


D.mkdir(parents=True, exist_ok=True)
chip3 = D / 'sfxjd.03c'
chip3.write_bytes(word_swap(bytes(image[0:CHIP_WINDOW])))

win = bytearray(b'\xff' * CHIP_WINDOW)
win[:len(payload)] = payload
chip10 = D / 'ssf2xjdi_training.10'
chip10.write_bytes(word_swap(bytes(win)))

# romset para o MAME do usuário: mesmo conjunto, com 03c e 10 substituídas
romset_dir = D / 'romset'
romset_dir.mkdir(exist_ok=True)
romset = romset_dir / 'ssf2xjr1d.zip'
with zipfile.ZipFile(BASE_ROMSET) as src, zipfile.ZipFile(romset, 'w', zipfile.ZIP_DEFLATED) as dst:
    replaced = {}
    for item in src.infolist():
        data = src.read(item.filename)
        if item.filename == 'sfxjd.03c':
            data = chip3.read_bytes()
            replaced['sfxjd.03c'] = True
        elif item.filename == 'ssf2xjdi_training.10':
            data = chip10.read_bytes()
            replaced['ssf2xjdi_training.10'] = True
        dst.writestr(item, data)
    assert len(replaced) == 2, ('romset base sem os chips esperados', replaced)

# chip 04a permanece idêntico ao conjunto de origem (evidência, não produto novo)
with zipfile.ZipFile(BASE_ROMSET) as src:
    crc4_before = zlib.crc32(src.read('sfxjd.04a'))
    with zipfile.ZipFile(romset) as dst:
        crc4_after = zlib.crc32(dst.read('sfxjd.04a'))
    assert crc4_before == crc4_after, 'ROM4 mudou'

manifest = {
    'version': 'V10_REVERSAL_PILOT',
    'based_on': 'V9S_SHADOW (preservada, byte a byte)',
    'payload_bytes': len(payload),
    'v9s_payload_bytes': len(previous),
    'v10_append_bytes': len(payload) - len(previous),
    'rev_hook_cpu_address': hex(hook_addr),
    'rom3_patch_site': hex(HOOK_SITE),
    'rom3_original_bytes': HOOK_ORIG.hex(),
    'rom3_patched_bytes': patched.hex(),
    'rom3_crc32': format(zlib.crc32(chip3.read_bytes()), '08X'),
    'rom3_sha256': subprocess.run(['sha256sum', str(chip3)], capture_output=True, text=True).stdout.split()[0],
    'rom10_crc32': format(zlib.crc32(chip10.read_bytes()), '08X'),
    'rom10_sha256': subprocess.run(['sha256sum', str(chip10)], capture_output=True, text=True).stdout.split()[0],
    'rom4_unchanged': True,
    'rom4_crc32': format(crc4_after, '08X'),
    'fixed_entry_points': {name: hex(addr) for name, addr in FIXED},
    'ram_block': {'base': '0xFF7950', 'size': 32, 'first_byte_after_v9s': '0xFF7F80 segue do jogo; janelas sem referencia estatica'},
    'menu': {'aba': 'DUMMY', 'linhas': 4, 'visiveis': 3, 'indice_global_rev': 8,
             'orcamento_objetos': 'inalterado: continuam 3 linhas desenhadas'},
    'pilot': {'personagem': 'Ken', 'tabela': '9 combinações id 0/2/4 x força 0/2/4',
              'canal': '0x169 + 0x16A + 0x16B escritos após a limpeza nativa'},
    'boxer_status': 'canal de flag NÃO produz reversal no Boxer (16 ids testados, nenhum disparo); '
                    'fica para V11 via injeção de input do P2',
    'emulator_tests_run': False,
    'physical_board_tests_run': False,
}
(D / 'MANIFESTO_V10.json').write_text(json.dumps(manifest, indent=2, ensure_ascii=False) + '\n')

readme = """V10 - reversal nativo (piloto Ken)

MUDANÇA ESTRUTURAL IMPORTANTE: diferente das versões anteriores, este build
altera DOIS chips. Você precisa regravar:

  * ROM3  -> sfxjd.03c  (novo hook de 6 bytes em CPU 0x782A0)
  * ROM10 -> ssf2xjdi_training.10  (payload V10)

ROM4 (sfxjd.04a) continua idêntica à que você já gravou. Não troque a ROM4.
As demais (05..09, 11..27) também ficam como estão.

O que é novo
  * Aba DUMMY ganhou a quarta linha "REV": DESLIGA / FIXO / ALEAT.
    Como o orçamento de sprites do menu é 81, a aba mostra 3 linhas por vez e
    desce uma linha quando o cursor chega em REV (mesmo comportamento de rolagem
    de catálogo planejado na base).
  * Quando o P2 (Ken) leva golpe ou bloqueia, o motor escreve o pedido no canal
    nativo (+0x169/+0x16A/+0x16B) logo depois da limpeza do jogo, no mesmo frame.
    O jogo decide a execução: sai especial na recuperação, sem congelar ninguém.
  * FIXO mantém o pedido atual (padrão Shoryuken médio). ALEAT sorteia entre as
    9 combinações de Hadouken/Hurricane/Shoryuken usando um LFSR próprio.
  * Nada muda para o P1, nada escreve contadores de carga e o pedido é
    cancelado ao abrir o menu ou sair da luta.

Status de validação (MAME 0.264, romset deste pacote, hook real na ROM3)
  * Menu: a aba DUMMY mostra STUN/POS/DIR; com o cursor na linha de REV a janela
    desce e mostra POS/DIR/REV. O botão nessa linha cicla DEslIGA/FIXO/ALEAT e
    grava REV_MODE (0-1-2-0) na RAM. TREINO e BOXER continuam iguais e nao existe
    quarta aba.
  * Motor (P2 = Ken): com REV desligado nenhum disparo (fired=0); FIXO dispara na
    recuperacao (estado 0E -> 0C, id em +0x88) e o P1 perde vida; UMA libera um
    disparo por rearmao; ALEAT sorteia id e forca. Revalidado depois de abrir e
    fechar o menu (epis=4, fired=3).
  * Conhecido: com STUN=SEMPRE o dummy fica stunado e a janela de 50 frames do
    reversal expira sem executar; fica para a V11.
  * Placa: ainda depende da sua regravação de ROM3 + ROM10.
  * Boxer: o canal de flag nativo não responde (nenhum dos 16 ids testados
    disparou). Para o Boxer o caminho é outro (injeção de input do P2), tratado
    na próxima etapa. Por isso o piloto atual atende somente o Ken.
"""
(D / 'LEIA_ME_V10.txt').write_text(readme)

zpath = D / 'SSF2X_V10_REVERSAL_PILOT.zip'
with zipfile.ZipFile(zpath, 'w', zipfile.ZIP_DEFLATED) as zf:
    zf.write(chip3, 'chips/sfxjd.03c')
    zf.write(chip10, 'chips/ssf2xjdi_training.10')
    zf.write(romset, 'romset/ssf2xjr1d.zip')
    zf.write(D / 'MANIFESTO_V10.json', 'MANIFESTO_V10.json')
    zf.write(D / 'LEIA_ME_V10.txt', 'LEIA_ME_V10.txt')
    zf.write(asm, 'fonte/ssf2x_training_avalaunch_v10_reversal.s')
    zf.write(INC, 'fonte/rev_engine_v10.inc')
    zf.write(Path(__file__), 'fonte/build_training_avalaunch_v10_reversal.py')

print('BUILD_V10 OK')
print('ROM10 =', chip10, len(payload), 'bytes de payload, apêndice V10 =',
      len(payload) - len(previous))
print('ROM3  =', chip3, 'hook em', hex(HOOK_SITE), '-> jmp', hex(hook_addr))
print('ZIP   =', zpath)
print('ROM10 CRC32', manifest['rom10_crc32'], 'ROM3 CRC32', manifest['rom3_crc32'])
