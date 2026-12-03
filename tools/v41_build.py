#!/usr/bin/env python3
"""V41 = ROM10 da V39 + nossa rotina de limpeza curta (tools/v41_trim.s).

A ROM10 do kit e gravada com os bytes de cada palavra trocados (interleave
fisico das EPROMs), entao tudo aqui trabalha na "visao da CPU": swap -> mexe
-> swap de volta.

Costura feita por endereco ABSOLUTO, nao por busca de padrao: a rotida mora
em 0x0050BA e o byte seguinte (0x00514A) e a rotina do menu, que nao pode
sair do lugar.  O espaco da rotina e 144 bytes; o que sobra vira NOP.
"""
import subprocess, sys, zlib, hashlib, os

BASE = '/home/ubuntu/work/ssf2x_analysis'
V39 = os.path.join(BASE, 'delivery/v40q_volta_a_v39/ssf2xjdi_training.10')
SRC = os.path.join(BASE, 'tools/v41_trim.s')
OUT = sys.argv[1] if len(sys.argv) > 1 else '/tmp/chip_v41.bin'
ENTRY, END = 0x0050BA, 0x00514A          # [ENTRY, END) e o nosso territorio
SPACE = END - ENTRY

def view(d, swap=True):
    b = bytearray(d)
    if swap:
        b[0::2], b[1::2] = d[1::2], d[0::2]
    return bytes(b)

# 1) montar a nossa rotina ---------------------------------------------------
subprocess.run(['m68k-linux-gnu-as', '-m68000', '-o', '/tmp/v41/trim.o', SRC], check=True)
subprocess.run(['m68k-linux-gnu-objcopy', '-O', 'binary', '-j', '.text',
                '/tmp/v41/trim.o', '/tmp/v41/trim.bin'], check=True)
code = open('/tmp/v41/trim.bin', 'rb').read()
if len(code) % 2:
    sys.exit('ERRO: rotina com tamanho impar')
if len(code) > SPACE:
    sys.exit('ERRO: rotina ocupa %d bytes, o espaco e %d' % (len(code), SPACE))
block = code + b'\x4e\x71' * ((SPACE - len(code)) // 2)

# 2) aplicar na V39 ----------------------------------------------------------
raw = open(V39, 'rb').read()
cpu = view(raw)
if cpu[ENTRY:ENTRY + 4] != bytes.fromhex('48e7e0b0'):
    sys.exit('ERRO: prologo inesperado em 0x%04X (%s)' % (ENTRY, cpu[ENTRY:ENTRY+4].hex()))
if cpu[END:END + 4] != bytes.fromhex('20090480'):
    sys.exit('ERRO: rotina do menu mudou de lugar em 0x%04X' % END)
novo = bytearray(cpu)
novo[ENTRY:ENTRY + SPACE] = block
said = view(bytes(novo))                       # volta para o interleave do arquivo
open(OUT, 'wb').write(said)

# 3) relatorio ---------------------------------------------------------------
d = open(OUT, 'rb').read()
print('rotina: %d bytes de codigo + %d de NOP = %d no total' %
      (len(code), SPACE - len(code), SPACE))
print('Saida  :', OUT)
print('CRC32  :', format(zlib.crc32(d) & 0xffffffff, '08X'))
print('MD5    :', hashlib.md5(d).hexdigest())
print('tam    :', len(d))
print('diff vs V39 (bytes):', sum(1 for x, y in zip(raw, d) if x != y))
print('diff vs outra IA   :', sum(1 for x, y in zip(open('/home/ubuntu/upload/ssf2xjdi_training.10','rb').read(), d) if x != y))
# 4) desmontar a area aplicada, para o registro ficar no caderno -------------
open('/tmp/v41/check.bin', 'wb').write(bytes(novo[ENTRY:END]))
open('/tmp/v41/check.s', 'w').write('.section .text\n.incbin "/tmp/v41/check.bin"\n')
subprocess.run(['m68k-linux-gnu-as', '-o', '/tmp/v41/check.o', '/tmp/v41/check.s'], check=True)
subprocess.run('m68k-linux-gnu-objdump -d --adjust-vma=0x%X /tmp/v41/check.o | sed -n "5,120p"' % ENTRY,
               shell=True)
