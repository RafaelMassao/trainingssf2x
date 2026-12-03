#!/usr/bin/env python3
"""Confere uma ROM do hack contra as checksums registradas em data/CRC32.txt.

Uso:
    python3 scripts/verify_checksums.py <arquivo.10|03c|04a> [<outro> ...]

Saída: CRC32 + md5 + tamanho do arquivo e o verdict contra o manifest publicado.
Este repositório não distribui binários; o manifest existe justamente para você provar
que a EPROM que você gravou é a mesma que foi validada em bancada.
"""
import hashlib
import pathlib
import re
import sys
import zlib

HERE = pathlib.Path(__file__).resolve().parent
MANIFEST = HERE.parent / "data" / "CRC32.txt"


def carregar_manifest():
    tabela = {}
    if not MANIFEST.exists():
        return tabela
    for linha in MANIFEST.read_text(encoding="utf-8").splitlines():
        m = re.match(r"^([0-9A-F]{8})\s+md5=([0-9a-f]{32})\s+(\d+)\s+(.+)$", linha.strip())
        if m:
            crc, md5, tam, local = m.groups()
            tabela[(pathlib.Path(local).name, crc.lower())] = (md5, int(tam), local)
    return tabela


def main(argv):
    if not argv:
        print(__doc__)
        return 2
    tabela = carregar_manifest()
    falhou = False
    for arg in argv:
        p = pathlib.Path(arg)
        if not p.exists():
            print(f"ARQUIVO NAO ENCONTRADO: {p}")
            falhou = True
            continue
        dados = p.read_bytes()
        crc = format(zlib.crc32(dados) & 0xFFFFFFFF, "08X")
        md5 = hashlib.md5(dados).hexdigest()
        chave = (p.name, crc.lower())
        if chave in tabela:
            md5b, tamb, local = tabela[chave]
            status = "OK  " if md5 == md5b and len(dados) == tamb else "CRC OK / MD5 DIFERE"
            print(f"{status}  {p.name}  crc32={crc}  md5={md5}  {len(dados)} B  == {local}")
        else:
            print(f"DESCONHECIDA       {p.name}  crc32={crc}  md5={md5}  {len(dados)} B")
            print("                   (nao esta no manifest publicado; confira se e outra versao)")
            falhou = True
    if not tabela:
        print("aviso: manifest data/CRC32.txt ausente")
    return 1 if falhou else 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
