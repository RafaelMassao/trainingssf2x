#!/usr/bin/env python3
"""
gfx_cps2.py -- le e escreve TILES diretamente nas EPROMs graficas do ssf2xjr1d.

Fundamento (retirado do driver do MAME 0.264, src/mame/capcom/cps1_v.cpp):
  * registro de objeto = 4 palavras; a palavra 3 e o CODIGO DO TILE, indice de 16 bits
    no espaco de graficos, cada tile = 16x16 pixels, 4 bpp planar = 128 bytes;
    entao offset_na_regiao = code * 0x80;
  * dentro de um bloco nx*ny o MAME desenha code+1 para +16px em X e code+0x10 para
    +16px em Y: a area de arte e uma grade de 16 colunas (isso bate com o viewer que o
    Massao usou: "linha F1E0, colunas 0..3" = tiles 0xF1E0..0xF1E3);
  * layout dos bits (cps1_layout16x16):
        planepos = {24, 16, 8, 0}   (plano 0 = pen bit menos significativo)
        xoffsets = 0..7, depois 32..39
        yoffsets = 0, 64, 128, ... 960   (64 bits = 8 bytes por linha de 16 pixels)
        unit     = 4*16*16 bits = 1024 bits = 128 bytes
  * a regiao "gfx" tem 16 MB e e montada por interleave de 64 bits (ROM_LOAD64_WORD):
        0x000000-0x7FFFFF  sfx.13m sfx.15m sfx.17m sfx.19m   (2 MB cada)
        0x800000-0xBFFFFF  sfx.14m sfx.16m sfx.18m sfx.20m   (1 MB cada)
        0xC00000-0xFFFFFF  sfx.21m sfx.23m sfx.25m sfx.27m   (1 MB cada)
    palavra de 16 bits W da regiao -> lane = W % 4 (qual arquivo), idx = W / 4.

Nao ha cifra: o CPS-B embaralha apenas o espaco de programa (o que nao nos toca aqui,
as ROMs de grafico deste set estao cruas, com o interleave acima).

Uso:
  python3 tools/gfx_cps2.py sheet <code_ini> <code_fim> <saida.png> [convs]
  python3 tools/gfx_cps2.py tile  <code> <saida.png> [conv]
  python3 tools/gfx_cps2.py census [code_ini] [code_fim]
"""
import sys, os, glob
from PIL import Image

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# (offset na regiao, arquivo, tamanho) -- exatamente como no ROM_START( sfxjr1d )
GROUPS = [
    (0x000000, ["sfx.13m", "sfx.15m", "sfx.17m", "sfx.19m"], 0x200000),
    (0x800000, ["sfx.14m", "sfx.16m", "sfx.18m", "sfx.20m"], 0x100000),
    (0xC00000, ["sfx.21m", "sfx.23m", "sfx.25m", "sfx.27m"], 0x100000),
]
REGION = 0x1000000

PLANES = (24, 16, 8, 0)
XOFF = list(range(0, 8)) + list(range(32, 40))
YOFF = [64 * y for y in range(16)]


# ---------------------------------------------------------------------------
# CPS-2: as EPROMs graficas sao armazenadas embaralhadas. O MAME desfaz isso em
# cps2_state::cps2_gfx_decode() aplicando unshuffle() a cada banco de 2 MB, sobre
# um vetor de uint64 (blocos de 8 bytes). Nao ha chave: e uma permutacao fixa de
# indices, entao podemos calcular o INVERSO e gravar tiles novos nas EPROMs.
# ---------------------------------------------------------------------------
BANK_BYTES = 0x200000          # 2 MB por banco da regiao gfx
_perm_cache = {}


def unshuffle_indices(n):
    """Retorna a permutacao P de um vetor de n elementos, aplicada pelo unshuffle
    do MAME: P[j] = indice original do elemento que termina na posicao j."""
    arr = list(range(n))

    def rec(lo, length):
        if length == 2:
            return
        half = length // 2
        rec(lo, half)
        rec(lo + half, half)
        for i in range(half // 2):
            arr[lo + half // 2 + i], arr[lo + half + i] = arr[lo + half + i], arr[lo + half // 2 + i]

    rec(0, n)
    return arr


def unshuffle_region(reg):
    """Aplica o unshuffle do MAME (regiao embaralhada -> regiao decodificada)."""
    out = bytearray(len(reg))
    for base in range(0, len(reg), BANK_BYTES):
        n = (min(base + BANK_BYTES, len(reg)) - base) // 8
        if n < 2 or (base + n * 8) not in _perm_cache:
            _perm_cache[base + n * 8] = unshuffle_indices(n)
        P = _perm_cache[base + n * 8]
        blk = reg[base:base + n * 8]
        w = memoryview(blk).cast("B")
        for j, src in enumerate(P):
            o = j * 8
            s = src * 8
            out[base + o: base + o + 8] = w[s:s + 8]
    return bytes(out)


def load_region(root=BASE):
    """Monta a regiao gfx de 16 MB a partir dos arquivos das EPROMs."""
    reg = bytearray(REGION)
    for base, files, size in GROUPS:
        for lane, name in enumerate(files):
            path = os.path.join(root, name)
            if not os.path.exists(path):
                raise SystemExit(f"faltando {path}")
            data = open(path, "rb").read()
            if len(data) != size:
                raise SystemExit(f"{name}: {len(data)} != {size}")
            # palavra W da regiao -> lane W%4, indice W//4 no arquivo
            for w in range(size // 2):          # w = indice da palavra DENTRO do grupo
                ro = base + (w * 4 + lane) * 2  # offset do byte alto da palavra
                reg[ro] = data[w * 2]
                reg[ro + 1] = data[w * 2 + 1]
    return bytes(reg)


def unpack_tile(reg, code, conv="le"):
    """16x16 -> lista[lista] de pens 0..15. conv: 'le' bit = 1<<(pos&7), 'be' = 1<<(7-(pos&7))."""
    start = code * 0x80
    if start + 0x80 > len(reg):
        return None
    out = []
    for y in range(16):
        row = []
        for x in range(16):
            pen = 0
            for plane, poff in enumerate(PLANES):
                pos = start * 8 + poff + XOFF[x] + YOFF[y]
                byte = reg[pos >> 3]
                bit = (byte >> (pos & 7)) & 1 if conv == "le" else (byte >> (7 - (pos & 7))) & 1
                pen |= bit << plane
            row.append(pen)
        out.append(row)
    return out


def pack_tile(pixels, code, reg, conv="le"):
    """Escreve pixels[16][16] (pens) no tile `code` da regiao (bytearray)."""
    start = code * 0x80
    buf = bytearray(reg[start:start + 0x80])
    for y in range(16):
        for x in range(16):
            pen = pixels[y][x]
            for plane, poff in enumerate(PLANES):
                pos = poff + XOFF[x] + YOFF[y]
                v = (pen >> plane) & 1
                i = pos >> 3
                b = pos & 7
                mask = 1 << b if conv == "le" else 1 << (7 - b)
                if v:
                    buf[i] |= mask
                else:
                    buf[i] &= ~mask
    reg[start:start + 0x80] = buf


def tile_image(px, pal=None):
    im = Image.new("RGB", (16, 16))
    d = im.load()
    for y in range(16):
        for x in range(16):
            p = px[y][x]
            d[x, y] = (0, 0, 0) if p == 0 else (pal[p] if pal else (255, 255, 255))
    return im


PALETTE = [(0, 0, 0)] + [(16 * i, 64, 255 - 16 * i) for i in range(1, 16)]


def sheet(reg, c0, c1, path, conv="le", scale=2, cols=32):
    n = c1 - c0 + 1
    rows = (n + cols - 1) // cols
    S = 16 * scale
    im = Image.new("RGB", (cols * S + cols, rows * S + rows), (40, 40, 40))
    for k in range(n):
        px = unpack_tile(reg, c0 + k, conv)
        t = tile_image(px, PALETTE).resize((S, S), Image.NEAREST)
        im.paste(t, ((k % cols) * (S + 1), (k // cols) * (S + 1)))
    im.save(path)
    print(f"sheet {path}: tiles 0x{c0:04X}..0x{c1:04X} ({n}) conv={conv}")


def census(reg, c0=0xC000, c1=0xFFFF):
    """Conta tiles completamente vazios (todos os pens 0 => invisiveis) e acha runs livres."""
    runs, cur = [], None
    empty = 0
    for c in range(c0, c1 + 1):
        blob = reg[c * 0x80:(c + 1) * 0x80]
        if any(blob):
            if cur:
                runs.append(cur)
                cur = None
        else:
            empty += 1
            if cur:
                cur[1] = c
            else:
                cur = [c, c]
    if cur:
        runs.append(cur)
    runs.sort(key=lambda r: r[1] - r[0], reverse=True)
    print(f"census 0x{c0:04X}..0x{c1:04X}: {empty} tiles vazios de {c1-c0+1}")
    print("maiores runs contiguos (indice de tile):")
    for a, b in runs[:12]:
        print(f"  0x{a:04X}..0x{b:04X}  ({b-a+1} tiles = {(b-a+1)*128} bytes)")
    return runs


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else "help"
    root = sys.argv[-1] if sys.argv[-1].startswith("/") and cmd == "sheet" else BASE
    reg = load_region(root)
    print(f"regiao gfx montada: {len(reg)} bytes (sha1={__import__('hashlib').sha1(reg).hexdigest()[:12]})")
    if cmd == "sheet":
        c0, c1, out = int(sys.argv[2], 16), int(sys.argv[3], 16), sys.argv[4]
        convs = sys.argv[5].split(",") if len(sys.argv) > 5 else ["le"]
        for cv in convs:
            sheet(reg, c0, c1, out if len(convs) == 1 else out.replace(".png", f"_{cv}.png"), cv)
    elif cmd == "tile":
        c = int(sys.argv[2], 16)
        out = sys.argv[3] if len(sys.argv) > 3 else f"/tmp/tile_{c:04X}.png"
        cv = sys.argv[4] if len(sys.argv) > 4 else "le"
        px = unpack_tile(reg, c, cv)
        tile_image(px, PALETTE).resize((256, 256), Image.NEAREST).save(out if out.endswith(".png") else out + ".png")
        for row in px:
            print("".join(" .:-=+*#%@"[p] for p in row))
    elif cmd == "census":
        c0 = int(sys.argv[2], 16) if len(sys.argv) > 2 else 0xC000
        c1 = int(sys.argv[3], 16) if len(sys.argv) > 3 else 0xFFFF
        census(reg, c0, c1)
    else:
        print(__doc__)
