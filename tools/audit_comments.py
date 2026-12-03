#!/usr/bin/env python3
"""Audita os fontes 68k: procura instrucao escrita dentro de comentario /* */
aberto na linha anterior (GAS engole a linha inteira nesse caso)."""
import sys

MN = set("""move moveq movem clr neg not tst cmp cmpi btst add addq adda sub subq
suba mulu divu and andi or ori xor eor bchg bset bclr lea pea link unlk jmp jsr rts
bra bsr beq bne bcs bcc bhi blo bge blt bpl bmi dbra swap nop stop align
equ byte word long ifndef ifdef endif include dcb ds lcl""".split())


def scan(path):
    out = []
    open_comment = False
    with open(path, encoding='utf-8') as fh:
        for n, line in enumerate(fh, 1):
            was_open = open_comment
            i = 0
            while True:
                if open_comment:
                    j = line.find('*/', i)
                    if j < 0:
                        break
                    open_comment = False
                    i = j + 2
                else:
                    k = line.find('/*', i)
                    if k < 0:
                        break
                    i = k + 2
                    open_comment = True
            if not was_open:
                continue
            pre = line.split('*/')[0]
            tok = pre.strip().split()
            if not tok:
                continue
            head = tok[0].lower().strip(':')
            if head in MN and ':' not in tok[0]:
                out.append((n, line.rstrip()))
    return out


bad = 0
for f in sys.argv[1:]:
    hits = scan(f)
    if hits:
        print('### ' + f)
        for n, l in hits:
            print('   linha %d: %s' % (n, l.strip()[:100]))
            bad += 1
print('TOTAL instruçoes engolidas: %d' % bad)
sys.exit(1 if bad else 0)
