#!/usr/bin/env python3
"""V51: procura no codigo do jogo as escritas nos registradores de video da CPS-A.

Mapa correto de ssf2xjr1d (cps2.cpp, ROM_START): ROM_LOAD16_WORD_SWAP de
 sfxjd.03c@0x000000 04a@0x080000 05@0x100000 06a@0x180000 07@0x200000 08@0x280000
 sfxd.09@0x300000, cada uma 0x80000.  Nosso chip ROM10 entra em 0x380000.
WORD_SWAP = trocar os dois bytes de cada palavra em relacao ao arquivo.

Registradores (offset de palavra a partir de 0x804100, espelho em 0x800100):
 0 OBJ, 1 SC1, 2 SC2, 3 SC3, 4 OTHER, 5 PALETTE, 0x20 ROWSCROLL.
O registrador e write-only: so da para saber a base lendo o codigo do jogo.

Uso: python3 tools/v51_regs.py [zip]
"""
import sys, zipfile, re
from capstone import Cs, CS_ARCH_M68K, CS_MODE_M68K_000

Z = sys.argv[1] if len(sys.argv) > 1 else '/home/ubuntu/work/ssf2x_analysis/qa_v20_tree/roms/ssf2xjr1d.zip'
CHIPS = [('sfxjd.03c', 0x000000), ('sfxjd.04a', 0x080000), ('sfxjd.05', 0x100000),
         ('sfxjd.06a', 0x180000), ('sfxjd.07', 0x200000), ('sfxjd.08', 0x280000),
         ('sfxd.09', 0x300000)]

def word_swap(b):
    o = bytearray(len(b))
    for i in range(0, len(b) - 1, 2):
        o[i] = b[i + 1]; o[i + 1] = b[i]
    return bytes(o)

img = bytearray(0x380000)
with zipfile.ZipFile(Z) as z:
    names = z.namelist()
    for n, off in CHIPS:
        real = n if n in names else ('sfxjd.09' if n == 'sfxd.09' and 'sfxjd.09' in names else n)
        try:
            data = z.read(n)
        except KeyError:
            data = z.read(real)
        img[off:off + len(data)] = word_swap(data)
img = bytes(img)
print('imagem CPU %d bytes' % len(img))

md = Cs(CS_ARCH_M68K, CS_MODE_M68K_000)
NOME = {0x00: 'OBJ', 0x04: 'SC1', 0x08: 'SC2', 0x0c: 'SC3', 0x10: 'OTHER',
        0x14: 'PALETTE', 0x40: 'ROWSCROLL?'}
tot = 0
for alvo in (0x804100, 0x804104, 0x804108, 0x80410c, 0x804110, 0x804114,
             0x800100, 0x800104, 0x800108, 0x80010c, 0x800110, 0x800114):
    pat = bytes([(alvo >> 16) & 0xff, (alvo >> 8) & 0xff, alvo & 0xff])
    hits = [m.start() for m in re.finditer(re.escape(pat), img)]
    if not hits:
        continue
    print('== padrao %s (%s) : %d ocorrencias' % (pat.hex(), NOME.get(alvo & 0xff, '?'), len(hits)))
    for h in hits[:10]:
        ini = (h - 12) & ~1
        for ins in md.disasm(img[ini:ini + 16], ini):
            t = ins.mnemonic + ' ' + ins.op_str
            if '41' in t or '01' in t:
                print('   0x%06x  %s' % (ins.address, t))
                tot += 1
            break
print('total=%d' % tot)
