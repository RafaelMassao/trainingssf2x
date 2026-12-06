#!/usr/bin/env python3
"""V51: quais escreves aos registradores CPS-B (0x804140..0x80417f e espelho
0x800140..0x80017f) e CPS-A (0x8041/0x800100..0x80013f) existem no programa.

Importante porque em CPS-2:
  * layer_control = offset 0x26  => 0x804166 / 0x800166  (ORDEM das camadas:
    l0=(v>>6)&3, l1=(v>>8)&3, l2=(v>>10)&3, l3=(v>>12)&3; 0=sprites,
    1=SC1 8x8, 2=SC2 16x16, 3=SC3 32x32 -- cps1_render_layer);
  * prioridade por camada em 0x28/0x2a/0x2c/0x2e (m_pri_ctrl = output 0x04 da
    janela 0x400000, latch no vblank => prioridade de linha vem da RAM de
    prioridade em OTHER, gfxram 0x20000);
  * palette_control = 0x30;  em reset m_cps_b_regs = 0 (cps1_v.cpp:2561).
Sem saber o valor de layer_control nao sei se a SC2 e desenhada: se o jogo
nunca escreve no registrador, o padrao 0 significa 'so sprites' e eu teria de
gravar o valor eu mesmo (o port aceita escrita e a RAM em 0x400000 e lida).
"""
import re
import sys
import zipfile

from capstone import Cs, CS_ARCH_M68K, CS_MODE_M68K_000

BASE = "/home/ubuntu/work/ssf2x_analysis"
CHIPS = [("sfxjd.03c", 0x000000), ("sfxjd.04a", 0x080000), ("sfxjd.05", 0x100000),
         ("sfxjd.06a", 0x180000), ("sfxjd.07", 0x200000), ("sfxjd.08", 0x280000),
         ("sfxd.09", 0x300000)]   # 04a fica em 0x80000 (NAO 0x800000!)
ZIP = sys.argv[1] if len(sys.argv) > 1 else BASE + "/qa_v20_tree/roms/ssf2xjr1d.zip"
INCL10 = len(sys.argv) > 2

NAMES = {0x00: "OBJ base", 0x02: "SC1 base", 0x04: "SC2 base", 0x06: "SC3 base",
         0x08: "OTHER base", 0x0a: "PALETTE base", 0x0c: "scroll1 x/y",
         0x10: "scroll2 x/y", 0x14: "scroll3 x/y", 0x18: "stars1 x",
         0x1c: "stars1 y", 0x20: "stars2 x", 0x22: "VIDEOCONTROL",
         0x26: "LAYER CONTROL (ordem)", 0x28: "priority 0", 0x2a: "priority 1",
         0x2c: "priority 2", 0x2e: "priority 3", 0x30: "palette control",
         0x32: "layer enable?", 0x34: "unk", 0x36: "unk", 0x38: "unk",
         0x3a: "unk", 0x3c: "unk", 0x3e: "unk", 0x40: "spr columns?",
         0x42: "unk", 0x44: "unk", 0x46: "unk", 0x48: "unk", 0x4a: "unk",
         0x4c: "unk", 0x4e: "raster/unk", 0x50: "raster lo", 0x52: "raster hi",
         0x54: "unk", 0x56: "unk", 0x58: "unk", 0x5a: "unk", 0x5c: "unk",
         0x5e: "unk"}


def wordswap(b):
    out = bytearray(len(b))
    out[0::2] = b[1::2]      # CPU byte 2k = arquivo byte 2k+1
    out[1::2] = b[0::2]      # CPU byte 2k+1 = arquivo byte 2k
    return bytes(out)


def loadrom():
    z = zipfile.ZipFile(ZIP)
    rom = bytearray(0x400000)
    for name, off in CHIPS:
        rom[off:off + 0x80000] = wordswap(z.read(name))
    if INCL10 and "ssf2xjdi_training.10" in z.namelist():
        rom[0x380000:0x380000 + 0x80000] = wordswap(z.read("ssf2xjdi_training.10"))
    return bytes(rom)


rom = loadrom()
md = Cs(CS_ARCH_M68K, CS_MODE_M68K_000)

# 1) candidatos: qualquer palavra 0x00804140..0x008041ff / 0x00800140..0x008001ff
#    no fluxo de bytes (endereco absoluto de 32 bits ou desvio 24 bits).
cands = set()
for i in range(0, len(rom) - 3, 2):
    if rom[i] == 0x00 and rom[i + 1] == 0x80 and rom[i + 2] in (0x01, 0x41):
        cands.add(i)
print("candidatos de endereco: %d" % len(cands))

# 2) para cada candidato, desmontar algumas instrucoes antes e depois e
#    guardar as que tenham o endereco como destino de escrita.
found = {}
for off in sorted(cands):
    # o endereco absoluta esta no FIM da instrucao; tenta 8 alinhamentos e
    # aceita a instrucao cujo intervalo cubra o candidato.
    for back in range(2, 18, 2):
        lo = max(0, off - back)
        for ins in md.disasm(rom[lo:lo + 24], lo):
            if ins.address + ins.size <= off:
                continue          # instrucoes anteriores ao alvo
            if ins.address > off:
                break             # passou do alvo: alinhamento errado
            t = ins.op_str
            m = re.search(r"(?:0x|\$)(80(?:01|41)[0-9a-f]{2})", t)
            if not m:
                continue
            a = int(m.group(1), 16)
            key = (ins.address, a)
            if key in found:
                continue
            wr = "," in t and t.rsplit(",", 1)[-1].find(m.group(0)) >= 0
            if not wr:
                continue
            found[key] = (ins.address, "0x%06x" % a, NAMES.get(a & 0x3f, "?"),
                          ins.mnemonic, t)

for k in sorted(found):
    pc, a, nm, mnem, ops = found[k]
    print("%06x  %-9s  %-24s  %s %s" % (pc, a, nm, mnem, ops))
print("escritas: %d" % len(found))

# 3) o valor imeditato escrito em LAYER CONTROL merece destaque
print("\n-- Resumo por registrador --")
byreg = {}
for pc, a, nm, mnem, ops in found.values():
    byreg.setdefault((a, nm), []).append((pc, mnem, ops))
for (a, nm) in sorted(byreg):
    if a.endswith("66") or "LAYER" in nm or "prior" in nm or "palette c" in nm \
            or a.endswith("22"):
        print("  %s (%s): %d local(is)" % (a, nm, len(byreg[(a, nm)])))
        for pc, mnem, ops in byreg[(a, nm)][:6]:
            print("      %06x  %s %s" % (pc, mnem, ops))
