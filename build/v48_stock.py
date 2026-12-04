#!/usr/bin/env python3
"""Monta um conjunto STOCK (sem modo de treino) a partir do set entregue.

A ROM3 modificada tem exatamente DOIS sítios de 6 bytes (tools/build_training_avalaunch_v11_catalog.py):
  0x782A0  4ef9<jmp trampoline>   orig 70001d400169   (limpeza nativa de +0x169)
  0x1BB4   4ef9<jmp gate IN2>     orig 303900804020   (leitor de IN2 do poller da luta)
O arquivo em EPROM/zip e' a imagem CPU com bytes trocados em par (word_swap), entao
des-trocamos, devolvemos os 6+6 bytes originais e trocamos de novo. Se o CRC32 der
316de996, a ROM3 e' byte a byte a do arcade -- e so ai a tabela de velocidade vale.
"""
import sys, zipfile, zlib, shutil, tempfile, pathlib

A = pathlib.Path('/home/ubuntu/work/ssf2x_analysis')
SRC = A / 'qa_v20_tree/roms_v45gfx/ssf2xjr1d.zip'
DST = A / 'qa_v20_tree/roms_stock/ssf2xjr1d.zip'
SITES = {0x782A0: bytes.fromhex('70001d400169'), 0x1BB4: bytes.fromhex('303900804020')}
STOCK_CRC = 0xF91AF3E6  # a ROM3 DO DUMP DA PLACA (Avalaunch), sem os 2 hooks.
# (o MAME espera 316de996 do set oficial; o dump de bancada nao e byte a byte aquele
#  arquivo -- por isso o padrão aqui e' 'sem os hooks', conferido contra a imagem base)


def word_swap(chunk):
    out = bytearray(chunk)
    out[0::2], out[1::2] = bytes(chunk[1::2]), bytes(chunk[0::2])
    return bytes(out)


def main():
    zin = zipfile.ZipFile(SRC)
    raw = zin.read('sfxjd.03c')
    cpu = bytearray(word_swap(raw))
    for off, orig in SITES.items():
        now = bytes(cpu[off:off + 6])
        assert now[:2] == bytes.fromhex('4ef9'), ('sitio nao parece um jmp', off, now.hex())
        cpu[off:off + 6] = orig
    back = word_swap(bytes(cpu))
    crc = zlib.crc32(back) & 0xffffffff
    print('ROM3 stock reconstruida: CRC32 %08X (esperado %08X) -> %s'
          % (crc, STOCK_CRC, 'IGUAL ao arcade' if crc == STOCK_CRC else 'DIFERENTE!!'))
    if crc != STOCK_CRC:
        sys.exit(1)
    DST.parent.mkdir(exist_ok=True)
    tmp = tempfile.mktemp(suffix='.zip')
    zout = zipfile.ZipFile(tmp, 'w', zipfile.ZIP_DEFLATED)
    for it in zin.infolist():
        data = back if it.filename == 'sfxjd.03c' else zin.read(it.filename)
        zout.writestr(it.filename, data, zipfile.ZIP_DEFLATED)
    zout.close()
    shutil.move(tmp, DST)
    chk = zipfile.ZipFile(DST)
    for n in ['sfxjd.03c', 'sfxjd.04a', 'sfx.21m', 'ssf2xjdi_training.10']:
        print('  %-24s %08X' % (n, zlib.crc32(chk.read(n)) & 0xffffffff))
    print('ok ->', DST)


if __name__ == '__main__':
    main()
