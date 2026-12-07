#!/usr/bin/env python3
"""V67 - assa os azulejos de PAR de glifos direto na arvore de graficos viva.

Motivacao (diagnostico V65/V66, docs/V55_ABLACAO_TOTAL.md adendo 6): o payload do
HUD nao e ciclo nosso -- varrer 4x o pool e preparar a fonte 16x por quadro nao
muda nada.  O que custa e a fila de objetos crescer: 153 registros sem HUD, ~186
com HUD, e 41 -> 44 quadros.  As etiquetas de texto sao o bloco maior da fila:
sao 53 registros de UM azulejo cada, porque a fonte nativa tem pitch de 8 px e o
objeto desenha 16 px.  Cortando pela metade ja economizariamos 26 registros, mas
da para cortar muito mais: um bloco CPS-2 com nx=N desenha N azulejos contiguos
de 16 px, entao se cada azulejo novo guardar DOIS glifos (esquerda + direita),
um unico registro faz o trabalho de 2N.  Cinco a sete registros substituem os 53.

Por que a metade direita hoje e fundo: medido nesta rodada (decode de 0x8041..
0x805A) cada glifo ocupa as colunas 0..7 e as colunas 8..15 sao pen 15 (fundo).
Com pitch de 8 px o glifo seguinte e desenhado POR CIMA dessa metade, entao o
visual atual e identico a um azulejo que carrega dois glifos.  E o buraco de 8 px
entre dois registros vizinhos ja e preenchido pelo fundo do vizinho da esquerda,
por isso os gaps (x 0x68, 0x138) continuam com a mesma aparencia.

Este arquivo NAO usa bake_tiles(): essa funcao partie do zip BASE, que nao tem o
xadrez largo da V58.  Aqui lemos os EPROMs da arvore (que ja tem o bake da V58),
decodificamos, escrevemos so os nossos 30 azulejos e re-embaralhamos, preservando
o que ja estava assado.

Uso:  python3 tools/v67_apply_gfx.py <arvore> [--dry]
      ex.: python3 tools/v67_apply_gfx.py qa_v20_tree/roms_v55gfx
"""
import os
import sys
import json
import zipfile
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gfx_bake as gb

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TREE = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, 'qa_v20_tree', 'roms_v55gfx')
DRY = '--dry' in sys.argv
MASTER = os.path.join(ROOT, 'prototypes', 'ssf2xjr1',
                      'training_candidate_avalaunch_v9_shadow_UNTESTED',
                      'ssf2x_training_avalaunch_v9_shadow.s')
PLAN_JSON = os.path.join(ROOT, 'tools', 'v67_labels_bake.json')

# runs livres medidos pelo censo (tools/gfx_bake.py census) - todos verificados
# uniformes antes de escrever
RUNS = [(114688, 114695), (114702, 114711), (114719, 114728), (114735, 114744), (114821, 114833), (114842, 114848), (114885, 114895), (114913, 114919)]
    # censo NA ARVORE DO KIT (EPROMs com o bake da V58):
    # 0x1C094 ja estava ocupada, por isso o guardiao recusou.


def read_tree_files():
    """EPROMs de graficos da arvore: arquivo solto tem prioridade sobre o zip."""
    have = {}
    zp = os.path.join(TREE, 'ssf2xjr1d.zip')
    if os.path.exists(zp):
        with zipfile.ZipFile(zp) as z:
            for n in z.namelist():
                have[os.path.basename(n)] = z.read(n)
    for n in os.listdir(TREE):
        p = os.path.join(TREE, n)
        if os.path.isfile(p) and n.startswith('sfx.'):
            have[n] = open(p, 'rb').read()
    return {n: have[n] for n in gb.NAMES if n in have}


def build_tiles(dec_pen):
    """Recupera a tabela de etiquetas do mestre e monta os azulejos de par."""
    lines = open(MASTER).read().split('\n')
    K = lines.index('fast_hud_labels_v7:')
    rows = []
    for l in lines[K + 1:]:
        l = l.strip()
        if not l.startswith('.word'):
            break
        p = [int(x, 16) for x in l.replace('.word', '').split(',')]
        rows.append(tuple(p))
    by_y = {}
    for x, y, code, attr in rows:
        # V67: o campo code do objeto tem 16 bits e o bit 15 he FLAG de banco,
        # nao parte do indice. 0x8047 = azulejo 0x47 no banco 0x10000 -> regiao
        # 0x18047. Ler 0x8047 direto devolve OUTRO azulejo (foi o confete da
        # primeira foto). A regiao linear = 0x10000 | (code & 0xFFFF) quando o
        # bit 15 esta ligado -- mesma conta que fez o code 0x1C0C2 da V58 bater
        # com o code 16 bits 0xC0C2 escrito na tabela.
        # MEDIDO: a origem certa do glifo e o PROPRIO code (identidade).
        # Criterio objetivo (3 codes amostrados): reg=code devolve 8 cores, 31..37
        # pixels de tinta e NENHUMA tinta nas colunas 8..15; as variantes de banco
        # (0x10000+idx, 0x10000|code) dao 128/256 pixels sujos = confete. O code de
        # DESTINO obedece outra regra (0x1cXXX -> objeto gravado como word 0xC0XXX),
        # que e o caminho ja fotografado e aprovado do xadrez da V58.
        reg = 0x10000 + (code & 0x7FFF)   # V69: a FONTE mora aqui (2 cores,
        # caneta 0 = vazado, caneta 15 = corpo). Ler 0x8047 cru devolve arte de
        # personagem -- foi exatamente o 'pedaco de personagem no HUD' que o
        # Massao viu na foto, e o OR (0x10000|code) da 0x18047 = faixa de sprite.
        by_y.setdefault(y, []).append(((x & 0x1FF), reg))
    blocks = []
    for y in sorted(by_y):
        it = sorted(by_y[y])
        cur = [it[0]]
        for x, code in it[1:]:
            if x - cur[-1][0] > 16:
                blocks.append((y, cur))
                cur = [(x, code)]
            else:
                cur.append((x, code))
        blocks.append((y, cur))

    free = [[r0, r1, r0] for r0, r1 in RUNS]

    def alloc(n):
        for r in free:
            if r[2] + n - 1 <= r[1]:
                base = r[2]
                r[2] += n
                return base
        raise SystemExit('V67: sem espaco livre contiguo para %d azulejos' % n)

    tiles, plan = {}, []
    for y, items in blocks:
        xmin = min(x for x, _ in items)
        xmax = max(x for x, _ in items)
        width = xmax - xmin + 8           # +8: o ultimo glifo tambem pinta a metade
        nt = (width + 15) // 16
        base = alloc(nt)
        d = dict(items)
        # V68: fundo dos azulejos novos he pen 0 (TRANSPARENTE nos objetos da CPS-2),
        # nao pen 15. Com pen 15 o bloco sai como tarja branca opaca -- foi o que
        # as fotos v68c/d/e mostraram. As etiquetas nativas tambem sao transparentes:
        # e por isso o xadrez do painel aparece atras do texto.
        t = np.zeros((nt, 16, 16), dtype=np.uint8) + 15   # V68h: pen 15 = fundo nativo da fonte
        for j in range(nt):
            for off in (0, 8):
                gx = xmin + 16 * j + off
                if gx in d:
                    t[j, :, off:off + 8] = dec_pen[d[gx]][:, 0:8]
        for j in range(nt):
            tiles[base + j] = t[j]
        plan.append(dict(y=y, x=xmin, code=base, nx=nt, chars=len(items)))
    return tiles, plan


def main():
    files = read_tree_files()
    print('V67: %d EPROMs de graficos lidos da arvore (%s)' % (len(files), os.path.basename(TREE)))
    reg = gb.region_from_files(files)
    dec = bytearray(gb.unshuffle_region(reg))
    pen_all = gb.decode_tiles(dec, 0, 0x20100)   # V68: runs livres ficam ate 0x1F8E7
    # volta aos EPROMs intactos antes de assar de novo (idempotencia da sonda)
    for n in ('sfx.21m', 'sfx.23m', 'sfx.25m', 'sfx.27m'):
        b = '/tmp/gfx_v67_bak/' + n
        if os.path.exists(b):
            open(os.path.join(TREE, n), 'wb').write(open(b, 'rb').read())
            print('V67: %s restaurado do backup antes de reassar' % n)
    files = read_tree_files()
    reg = gb.region_from_files(files)
    dec = bytearray(gb.unshuffle_region(reg))
    pen_all = gb.decode_tiles(dec, 0, 0x20100)   # V68: runs livres ficam ate 0x1F8E7
    for r0, r1 in RUNS:
        for c in range(r0, r1 + 1):
            if len(np.unique(pen_all[c])) != 1:
                raise SystemExit('V67: azulejo 0x%05X do run planejado NAO esta livre' % c)
    tiles, plan = build_tiles(pen_all)
    print('V67: %d azulejos assados, %d registros de texto (eram 53)' % (len(tiles), len(plan)))
    for p in plan:
        print('     y=0x%02X x=0x%03X nx=%2d code=0x%05X  (%d chars)'
              % (p['y'], p['x'], p['nx'], p['code'], p['chars']))

    for code, g in tiles.items():
        dec[code * 128:(code + 1) * 128] = gb.encode_tile(g)
    newfiles = gb.files_from_region(gb.shuffle_back(bytes(dec)))
    if DRY:
        print('V67: (--dry) nada escrito')
        return
    for n, data in newfiles.items():
        src = files.get(n)
        if src is not None and src != data:
            p = os.path.join(TREE, n)
            if not os.path.exists(p):
                print('V67: %s so existe dentro do zip da arvore; pulando' % n)
                continue
                # (a V58 ja colocou os quatro soltos, entao isto nao deve acontecer)
            os.makedirs('/tmp/gfx_v67_bak', exist_ok=True)
            open('/tmp/gfx_v67_bak/' + n, 'wb').write(src)
            open(p, 'wb').write(data)
            print('V67: %s regravado (backup em /tmp/gfx_v67_bak/)' % n)
    # MAME da ARVORE le os EPROMs de DENTRO de ssf2xjr1d.zip e ignora os arquivos
    # soltos do mesmo diretorio. Foi por isso que tres bakes seguidos deram fotos
    # pixel-identicas: so os soltos mudavam. Aqui regravamos as entradas do proprio
    # zip com os mesmos bytes, mantendo o nome e o ordem dos demais membros.
    zp = os.path.join(TREE, 'ssf2xjr1d.zip')
    if os.path.exists(zp):
        import zipfile as _zf
        with _zf.ZipFile(zp) as zin:
            membros = [(i, zin.read(i.filename)) for i in zin.infolist()]
        alterados = 0
        with _zf.ZipFile(zp + '.tmp', 'w', _zf.ZIP_DEFLATED) as zout:
            for info, dados in membros:
                nome = os.path.basename(info.filename)
                if nome in newfiles and newfiles[nome] != dados:
                    dados = newfiles[nome]
                    alterados += 1
                zi = _zf.ZipInfo(nome, date_time=info.date_time)
                zi.compress_type = _zf.ZIP_DEFLATED
                zi.external_attr = info.external_attr
                zout.writestr(zi, dados)
        os.replace(zp + '.tmp', zp)
        print('V67: zip regravado, %d EPROMs atualizados dentro de ssf2xjr1d.zip' % alterados)
    json.dump(plan, open(PLAN_JSON, 'w'), indent=1)
    print('V67: plano gravado em', PLAN_JSON)


if __name__ == '__main__':
    main()
