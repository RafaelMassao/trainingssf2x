#!/usr/bin/env python3
"""Varre os fontes 68k do projeto procurando instrucoes que cairam DENTRO de um
bloco de comentario aberto na linha anterior (o GAS nao aninha /* ... */, entao
essas linhas simplesmente nao montam - foi a causa da regressao V18c)."""
import re
import sys
from pathlib import Path

ROOT = Path('/home/ubuntu/work/ssf2x_analysis')
FILES = sorted((ROOT / 'tools').glob('*.inc')) + sorted((ROOT / 'prototypes').glob('**/*.s'))

MNEM = set('''move movea moveq movem clr tst not neg negx swap ext add adda addx sub suba subx cmp cmpi
addi subi andi ori eori and or lsl lsr asl asr rol ror btc bff bts btst bclr bset bchg lea pea link unlk
jmp jsr rts rte trap trapv nop reset stop idle movec moves moveusp dbra dbeq dbne dbcc dbsr dbhi dbls
dbge dbgt dbmi dbpl dbvs dbvc bra breq brne brcc brbc brmi brpl brge brgt brle brlt brhi brls brvs brvc
bcc bcs bmi bpl bge bgt ble blt bhi bls bvs bvc fsave frestore'''.split())


def code_part(line, state):
    """Devolve (texto_fora_de_comentario, estado_aberto_no_final)."""
    out, i, inc = [], 0, state
    while i < len(line):
        if inc:
            j = line.find('*/', i)
            if j < 0:
                i = len(line)
            else:
                i = j + 2
                inc = False
        else:
            j = line.find('/*', i)
            k = line.find(';', i)
            if k >= 0 and (j < 0 or k < j):
                j = -1
            if j < 0:
                out.append(line[i:])
                i = len(line)
            else:
                out.append(line[i:j])
                i = j + 2
                inc = True
    return ''.join(out), inc


bad = []
for f in FILES:
    inc = False
    for n, line in enumerate(f.read_text(errors='replace').split('\n'), 1):
        before = inc
        text, inc = code_part(line, inc)
        t = text.strip()
        if t and before:                      # comecou a linha dentro de um bloco aberto
            tok = re.split(r'[.\s]', t)[0].lower()
            if tok in MNEM or re.match(r'^(move|cmp|bra|beq|bne|jsr|bsr|clr|tst|add|sub|and|ori|lea|jmp|db)[a-z]*$', tok):
                bad.append(f'{f.relative_to(ROOT)}:{n}: {t[:78]}')
        if line.lstrip().startswith('.equ') and not inc and before:
            bad.append(f'{f.relative_to(ROOT)}:{n}: .equ engolido: {line.strip()[:78]}')

print(f'arquivos varridos: {len(FILES)}   instrucoes engolidas: {len(bad)}')
for x in bad:
    print('   ', x)
sys.exit(1 if bad else 0)
