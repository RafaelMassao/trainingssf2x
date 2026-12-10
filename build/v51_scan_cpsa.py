#!/usr/bin/env python3
"""V51: acha no codigo do jogo as escritas nos registradores de video da CPS-A.

cps2.cpp deixa m_cps_a_regs em 0x804100..0x80413f (espelho em 0x800100..).  As
bases das tilemaps ficam em deslocamentos de PALAVRA: OBJ 0x00, SC1 0x04,
SC2 0x08, SC3 0x0c, OTHER 0x10, PALETTE 0x14, ROWSCROLL 0x40.  O registrador e
write-only, entao nao da para ler o valor pelo emulador: a unica saida he ler o
codigo do jogo.

Metodo: varre as duas ROMs de programa procurando deslocamentos imediatos que
terminam em ...40/44/48/4c/50/54/100/104/... e que aparecam junto de uma
instrucao de escrita.  Para cada Candidato desmonta 48 bytes ao redor e guarda a
janela se alguma instrugao menciona o registrador.

Uso: python3 tools/v51_scan_cpsa.py [max]
"""
import sys, zipfile, re
from capstone import Cs, CS_ARCH_M68K, CS_MODE_M68K_000

BASE = '/home/ubuntu/work/ssf2x_analysis/qa_v20_tree/roms/ssf2xjr1d.zip'
MAX = int(sys.argv[1]) if len(sys.argv) > 1 else 60

def word_swap(b):
    o = bytearray(len(b))
    for i in range(0, len(b) - 1, 2):
        o[i] = b[i + 1]; o[i + 1] = b[i]
    return bytes(o)

with zipfile.ZipFile(BASE) as z:
    roms = [('ROM3', z.read('sfxjd.03c'), 0x0),
            ('ROM4', word_swap(z.read('sfxjd.04a')), 0x200000)]

md = Cs(CS_ARCH_M68K, CS_MODE_M68K_000)
# menciona um endereco de registrador CPS-A (absoluto ou com displacamento curto)
REC = re.compile(r'\$(?:80|00)?4(?:0|4|8|c|10|14|18|1c|20|24|28|2c|30|34|38|3c|40)\b', re.I)
ABSCO = re.compile(r'0x8041[0-9a-f]{2}|0x8001[0-9a-f]{2}', re.I)

for nome, img, cbase in roms:
    print('=== %s (%d bytes, CPU 0x%06x) ===' % (nome, len(img), cbase))
    achados = 0
    # 1) absoluta longa: move.w/l #imm,$8041xx  -> os bytes 80 41 xx aparecem no
    #    deslocamento de 32 bits da instrucao
    for m in re.finditer(rb'\x80\x41[\x00-\xff]', img):
        off = m.start()
        if off < 6 or off > len(img) - 6:
            continue
        # alinhamento par do displacement
        if off % 2:
            off -= 1
        for ini in (off - 12, off - 10, off - 8, off - 6, off - 4, off - 2, off):
            if ini < 0:
                continue
            cnt = 0
            for ins in md.disasm(img[ini:ini + 24], cbase + ini):
                txt = ins.mnemonic + ' ' + ins.op_str
                if ABSCO.search(txt) or REC.search(txt):
                    print('0x%06x  %-10s %s' % (ins.address, ins.mnemonic, ins.op_str))
                    achados += 1
                    break
                cnt += 1
                if cnt > 6:
                    break
            if achados >= MAX:
                break
        if achados >= MAX:
            print('...corte em %d' % MAX); break
    print('%s: %d mencoes de registrador de video' % (nome, achados))
