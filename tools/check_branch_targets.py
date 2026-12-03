#!/usr/bin/env python3
"""Confere se os displacement de branch do payload apontam para onde o fonte quis.

O objdump do m68k usa PC+2 para renderizar alvos de bcc/bsr com displacement de
16 bits, o que mascara displacement contados com o tamanho errado. Aqui fazemos
a conta real do 68000 (PC = endereco_da_instrucao + tamanho) com capstone e
comparamos com o alvo que o objdump atribuiu ao simbolo.
"""
import re
import subprocess
import sys

from capstone import Cs, CS_MODE_M68K_000, CS_ARCH_M68K

LINE = re.compile(r'^\s+([0-9a-f]+):\t((?:[0-9a-f]{4} )+)\t(\S+)\s*(.*)$')
TARGET = re.compile(r'([0-9a-f]{4,8})\s*<([^>]+)>')


def rows(elf):
    out = subprocess.run(['m68k-linux-gnu-objdump', '-d', elf],
                         capture_output=True, text=True, check=True).stdout
    for line in out.splitlines():
        m = LINE.match(line)
        if not m:
            continue
        addr = int(m.group(1), 16)
        data = bytes.fromhex(m.group(2).replace(' ', ''))
        yield addr, data, m.group(3), m.group(4)


def main(elf):
    md = Cs(CS_ARCH_M68K, CS_MODE_M68K_000)
    bad = []
    checked = 0
    for addr, data, mnemonic, rest in rows(elf):
        if not data:
            continue
        want = TARGET.search(rest)
        if not want:
            continue
        target_wanted = int(want.group(1), 16)
        for insn in md.disasm(data, addr):
            if not (insn.mnemonic.startswith('b')):
                break
            if len(insn.operands) != 1 or insn.operands[0].type != 2:  # imediato
                break
            real = insn.operands[0].imm
            if real & 1:
                bad.append((addr, insn.mnemonic, hex(real), 'alvo_imo'))
                break
            if real != target_wanted:
                bad.append((addr, insn.mnemonic, hex(real), hex(target_wanted),
                            'delta=%+d' % (real - target_wanted)))
            break
        checked += 1
    print('%s: %d instrucoes com alvo simbolico, %d divergentes' % (elf, checked, len(bad)))
    for b in bad[:25]:
        print('  ', ' '.join(str(x) for x in b))
    return 1 if bad else 0


if __name__ == '__main__':
    sys.exit(max(main(a) for a in sys.argv[1:]))
