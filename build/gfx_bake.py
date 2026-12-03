#!/usr/bin/env python3
"""
gfx_bake.py -- escreve tiles NOVOS dentro dos arquivos das EPROMs graficas do ssf2xjr1d.

Por que funciona: o MAME (cps2.cpp) faz cps2_gfx_decode() = unshuffle() por banco de 2 MB
sobre a regiao "gfx", sem chave alguma. Logo:

    arquivo (EPROM) --unshuffle--> regiao --code*128--> tile 16x16 4bpp planar

Para gravar: aplicamos a PERMUTACAO INVERSA. Nenhum segredo de board envolvido, entao o
resultado e identico no hardware real (o CPS-B faz o mesmo embaralhamento por endereco).

Comandos:
  decode  <code> [out.png]                    imprime/gera o tile como esta na ROM
  patch   <spec.json> <saida.zip>             aplica tiles e grava um zip de teste
  verify  <zip> <code>                        re-decode a partir do zip gerado
  census                                        tiles vazios e blocos 2x2 livres

spec.json = {"tiles": {"0xf270": {"pattern": "checker4", "pen": 5}, ...}}
"""
import sys, os, json, zipfile, io
import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gfx_cps2 import load_region, unshuffle_region, BANK_BYTES, unshuffle_indices

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TILE_BYTES = 0x80
NTILES = 0x20000          # 16 MB / 128 -> codigo de objeto de 17 bits (y[13:14] extendem)

GROUPS = [
    (0x000000, ["sfx.13m", "sfx.15m", "sfx.17m", "sfx.19m"], 0x200000),
    (0x800000, ["sfx.14m", "sfx.16m", "sfx.18m", "sfx.20m"], 0x100000),
    (0xC00000, ["sfx.21m", "sfx.23m", "sfx.25m", "sfx.27m"], 0x100000),
]
NAMES = [n for _, fs, _ in GROUPS for n in fs]

# paleta definida abaixo em _pc


# ---------------------------------------------------------------- region <-> files
def region_from_files(data_by_name):
    reg = bytearray(0x1000000)
    for base, files, size in GROUPS:
        for lane, name in enumerate(files):
            data = data_by_name[name]
            for w in range(size // 2):
                ro = base + (w * 4 + lane) * 2
                reg[ro] = data[w * 2]
                reg[ro + 1] = data[w * 2 + 1]
    return bytes(reg)


def files_from_region(reg):
    """Inverso de region_from_files: regiao (16 MB, embaralhada) -> arquivos."""
    out = {n: bytearray() for n in NAMES}
    for base, files, size in GROUPS:
        for lane, name in enumerate(files):
            buf = bytearray(size)
            for w in range(size // 2):
                ro = base + (w * 4 + lane) * 2
                buf[w * 2] = reg[ro]
                buf[w * 2 + 1] = reg[ro + 1]
            out[name] = bytes(buf)
    return out


# ---------------------------------------------------------------- permutacoes
_perm = {}


def perm(n):
    if n not in _perm:
        _perm[n] = unshuffle_indices(n)          # decoded[j] = scrambled[P[j]]
    return _perm[n]


def shuffle_back(decoded):
    """ decoded (regiao ja desfazida) -> embaralhada (bytes que vao para a EPROM). """
    out = bytearray(len(decoded))
    for base in range(0, len(decoded), BANK_BYTES):
        n = (min(base + BANK_BYTES, len(decoded)) - base) // 8
        P = perm(n)
        d = memoryview(decoded)[base:base + n * 8]
        for j in range(n):
            out[base + P[j] * 8: base + P[j] * 8 + 8] = d[j * 8:(j + 1) * 8]
    return bytes(out)


# ---------------------------------------------------------------- pixels <-> bytes
def decode_tiles(dec, c0, c1):
    """pen arrays (n,16,16) a partir da regiao decodificada (convencao CPS, bit0=LSB)."""
    a = np.frombuffer(dec, dtype=np.uint8)
    tw = a[c0 * 128:c1 * 128 + 128].reshape(-1, 16, 8)
    pen = np.zeros(tw.shape[:2] + (16,), dtype=np.uint8)
    for boff, coff in ((0, 0), (4, 8)):      # bytes 0-3 -> cols 0-7 ; bytes 4-7 -> cols 8-15
        for p, byte in enumerate((3, 2, 1, 0)):
            b = tw[:, :, boff + byte]        # plano0=byte3, plano1=2, plano2=1, plano3=0
            # MEDIDO em 03/12 (qa/v37/v45a vs ref44): a coluna pintada em x=0 saiu em
            # x=7 e a de x=15 saiu em x=8 -> o MAME le o bit ALTO do byte como x=0
            # (gfx_layout cps1_layout16x16 + readbit).  Com arange() ascendente o
            # array ficava invertido DENTRO DE CADA GRUPO DE 8 COLUNAS: invisivel no
            # xadrez (simetrico) e no roundtrip, mas nao na hora de PINTAR.
            pen[:, :, coff:coff + 8] |= ((((b[:, :, None] >> (7 - np.arange(8))) & 1).astype(np.uint8)) << p)
    return pen


def encode_tile(pen16):
    """pen[16][16] -> 128 bytes no formato da regiao decodificada."""
    p = np.asarray(pen16, dtype=np.uint8)
    buf = np.zeros((16, 8), dtype=np.uint8)
    for boff, coff in ((0, 0), (4, 8)):   # bytes 0-3 <-> cols 0-7 ; bytes 4-7 <-> cols 8-15
        for x in range(8):
            for pl in range(4):            # plano pl -> byte (3-pl) da metade
                col = ((p[:, coff + x] >> pl) & 1).astype(np.uint8)
                buf[:, boff + 3 - pl] |= col << (7 - x)
    return buf.reshape(-1).tobytes()


# ---------------------------------------------------------------- padroes utilitarios
def pattern(name, pen, w=16, h=16):
    g = np.zeros((16, 16), dtype=np.uint8)
    if name == "blank":
        pass
    elif name == "fill":
        g[:h, :w] = pen
    elif name == "checker1":
        g[:h, :w] = np.where((np.arange(16)[None, :] + np.arange(16)[:, None]) % 2 == 0, pen, 0)
    elif name == "checker4":
        g[:h, :w] = np.where(((np.arange(16)[None, :] // 4) + (np.arange(16)[:, None] // 4)) % 2 == 0, pen, 0)
    elif name == "hline":
        g[h // 2, :w] = pen
    elif name == "vline":
        g[:h, w // 2] = pen
    elif name == "x":
        for i in range(min(16, w, h)):
            g[i, i] = pen
            g[i, 15 - i] = pen
    elif name == "frame1":                       # contorno 1px com centro transparente
        g[0, :w] = pen
        g[h - 1, :w] = pen
        g[:h, 0] = pen
        g[:h, w - 1] = pen
    elif name == "frame2":                       # contorno 2px
        g[0:2, :w] = pen
        g[max(0, h - 2):h, :w] = pen
        g[:h, 0:2] = pen
        g[:h, max(0, w - 2):w] = pen
    else:
        raise SystemExit(f"padrao desconhecido: {name}")
    return g


# ---------------------------------------------------------------- CLI
def load_decoded():
    return unshuffle_region(load_region())


def cmd_decode(args):
    code = int(args[0], 16)
    dec = load_decoded()
    pen = decode_tiles(dec, code, code)[0]
    out = args[1] if len(args) > 1 else None
    print(f"tile 0x{code:05X} (offset 0x{code*128:07X}):")
    for row in pen:
        print("   " + "".join("0123456789abcdef"[int(v)] for v in row))
    if out:
        Image.fromarray(PAL[pen]).resize((256, 256), Image.NEAREST).save(out)
        print("salvo", out)
    nz = int((pen == 0).sum())
    print(f"transparentes={nz}/256")


def cmd_patch(args):
    spec = json.load(open(args[0]))
    zout = args[1]
    dec = bytearray(load_decoded())
    applied = []
    for k, v in spec["tiles"].items():
        code = int(k, 16) if isinstance(k, str) else k
        if v.get("pattern"):
            g = pattern(v["pattern"], v.get("pen", 15), v.get("w", 16), v.get("h", 16))
        else:
            g = np.array(v["pixels"], dtype=np.uint8)
        blob = encode_tile(g)
        dec[code * 128:(code + 1) * 128] = blob
        applied.append((code, v.get("pattern", "pixels")))
    scr = shuffle_back(bytes(dec))
    # so os bancos tocados precisam ser reescritos; para simplicidade, regravamos tudo
    files = files_from_region(scr)
    src = os.path.join(BASE, "qa_v20_tree", "roms", "ssf2xjr1d.zip")
    zin = zipfile.ZipFile(src)
    os.makedirs(os.path.dirname(zout), exist_ok=True)
    with zipfile.ZipFile(zout, "w", zipfile.ZIP_DEFLATED) as zo:
        for it in zin.infolist():
            data = files[it.filename] if it.filename in files else zin.read(it.filename)
            zo.writestr(it.filename, data)
    print(f"patch: {len(applied)} tiles gravados -> {zout}")
    for c, p in applied:
        print(f"   0x{c:05X}  {p}")
    for n in NAMES:
        import binascii
        print(f"   {n}: {len(files[n])} B crc={binascii.crc32(files[n]) & 0xffffffff:08x}")


def cmd_verify(args):
    z = zipfile.ZipFile(args[0])
    data = {n: z.read(n) for n in NAMES if n in z.namelist()}
    reg = region_from_files(data)
    dec = unshuffle_region(reg)
    code = int(args[1], 16)
    pen = decode_tiles(dec, code, code)[0]
    for row in pen:
        print("   " + "".join("0123456789abcdef"[int(v)] for v in row))


def bake_tiles(tiles, zout, verbose=True):
    """tiles = {code: ndarray(16,16) de canetas}.  Regrava a regiao, desfaz o
    embaralhamento e escreve um zip COMPLETO.  Marca igual/mudou por arquivo,
    entao da pra conferir na saida quais EPROMs vao trocar de CRC."""
    dec = bytearray(load_decoded())
    for code, g in sorted(tiles.items()):
        dec[code * 128:(code + 1) * 128] = encode_tile(np.asarray(g, dtype=np.uint8))
    scr = shuffle_back(bytes(dec))
    files = files_from_region(scr)
    src = os.path.join(BASE, "qa_v20_tree", "roms", "ssf2xjr1d.zip")
    zin = zipfile.ZipFile(src)
    d = os.path.dirname(zout)
    if d:
        os.makedirs(d, exist_ok=True)
    import binascii
    with zipfile.ZipFile(zout, "w", zipfile.ZIP_DEFLATED) as zo:
        for it in zin.infolist():
            new = files.get(it.filename)
            data = new if new is not None else zin.read(it.filename)
            zo.writestr(it.filename, data)
            if new is not None and verbose:
                same = (new == zin.read(it.filename))
                print("   %-12s crc=%08x %s" % (it.filename,
                      binascii.crc32(data) & 0xFFFFFFFF, "igual" if same else "MUDOU"))
    return zout


def cmd_selftest(args):
    """Guarda a invariante do assador: E(D(bytes)) == bytes, e um pixel pintado
    em x=k volta em x=k.  Sem isso a correcao da ordem de bits (03/12) poderia
    ser invertida de novo por um ajuste futuro e só aparecer como linha torta."""
    dec = load_decoded()
    a = np.frombuffer(dec, dtype=np.uint8)
    codes = list(range(0xF260, 0xF2C0)) + [0x1C0B4, 0x1C0D1, 0x1C120, 0x8041, 0x00001]
    bad = 0
    for c in codes:
        raw = a[c * 128:(c + 1) * 128].tobytes()
        pen = decode_tiles(dec, c, c)[0]
        if encode_tile(pen) != raw:
            bad += 1
        for k in range(16):
            g = np.full((16, 16), 15, dtype=np.uint8)
            g[:, k] = 0
            back = decode_tiles(np.frombuffer(encode_tile(g), dtype=np.uint8), 0, 0)[0]
            if not (back[:, k] == 0).all() or int((back == 0).sum()) != 16:
                print("pixel desloca: x=%d -> %s" % (k, [int(x) for x in np.nonzero((back == 0).any(0))[0]]))
                bad += 1
                break
    print("selftest: %d codigos, %s" % (len(codes), "OK" if not bad else "%d FALHAS" % bad))


def cmd_census(args):
    dec = load_decoded()
    a = np.frombuffer(dec, dtype=np.uint8).reshape(NTILES, 128)
    empty = (a == 0).all(axis=1)
    idx = np.nonzero(empty)[0]
    groups = {}
    for i in idx:
        off = int(i) * 128
        g = "A(13m/15m/17m/19m)" if off < 0x800000 else ("B(14m/16m/18m/20m)" if off < 0xC00000 else "C(21m/23m/25m/27m)")
        groups[g] = groups.get(g, 0) + 1
    print(f"tiles vazios: {len(idx)}  por grupo de EPROM: {groups}")
    eset = set(int(x) for x in idx)
    blocks = [c for c in eset if c % 16 <= 14 and (c + 1) in eset and (c + 16) in eset and (c + 17) in eset]
    print(f"blocos 2x2 (objeto 32x32) livres: {len(blocks)}")
    print("  " + " ".join(f"0x{b:05X}" for b in sorted(blocks)[:40]))
    runs, s, p = [], None, None
    for i in sorted(eset):
        if s is None:
            s = p = i
        elif i == p + 1:
            p = i
        else:
            runs.append((s, p)); s = p = i
    if s is not None:
        runs.append((s, p))
    runs.sort(key=lambda r: r[1] - r[0], reverse=True)
    print("maiores runs:")
    for s, e in runs[:8]:
        print(f"   0x{s:05X}..0x{e:05X} ({e-s+1} tiles)")


if __name__ == "__main__":
    cmd = sys.argv[1]
    rest = sys.argv[2:]
    {"decode": cmd_decode, "patch": cmd_patch, "verify": cmd_verify, "selftest": cmd_selftest,
     "census": cmd_census}[cmd](rest)
def _pc(v):
    return max(0, min(255, v))


PAL = np.array([(20, 20, 20)] + [(_pc(16 * p), _pc(48 + 13 * p), _pc(255 - 16 * p)) for p in range(1, 16)], dtype=np.uint8)
