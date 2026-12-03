#!/usr/bin/env python3
"""Aplica as edicoes da V18d no builder (gate vivo da ROM3 + IN1 auxiliar).

Cada edicao e uma substituicao unica, com assert de contagem: se alguma ancora
mudar de forma, o script para sem escrever nada.  Rodar depois: build.
"""
from pathlib import Path

P = Path('/home/ubuntu/work/ssf2x_analysis/tools/build_training_avalaunch_v11_catalog.py')
s = P.read_text()

CONST = (
    'CHIP_WINDOW = 0x80000\n'
    '# V18d: o poller que a LUTA usa esta na ROM3, nao na ROM4.  Em 0x1BB4 ele le o\n'
    '# IN2 em %d0 (6 bytes exatos), deriva %d3 = HK do P2 e escreve 0xFF808A em\n'
    '# 0x1C40; em 0x1C2E le o IN1 (LK/MK).  Sem hookar esses dois sitios o record\n'
    '# nunca injetava chute nenhum - foi exatamente o que a sonda mediu.\n'
    "IN2_LIVE_SITE = 0x1BB4\n"
    "IN2_LIVE_ORIG = bytes.fromhex('303900804020')\n"
    'IN2_LIVE_BACK = 0x1BBA\n'
    "IN1_AUX_OLD = ('.read_original_in1:\\n'\n"
    "               '        move.w  0x00804010,%d0\\n'\n"
    "               '        jmp     0x00001c2c\\n')\n"
    '# O original sao 10 bytes: movew (6) + jmp 4ef8 com alvo curto (4).\n'
    '# Devolvemos jmp (6 no nosso caso, alvo alto) + 2 nop = 10, mesmo tamanho,\n'
    '# e assim nenhum endereco da tabela FIXED se move.\n'
    "IN1_AUX_NEW = ('.read_original_in1:\\n'\n"
    "               '        jmp     gh_v18_aux_in1_live_v18\\n'\n"
    "               '        nop\\n'\n"
    "               '        nop\\n')\n")

PATCH15 = ("'hud-banner-end')\n"
           "# 15) V18d: o IN1 do poller vivo da ROM3 (atingido por training_aux_input_gate,\n"
           "#     que e o hook legitimo de 0x1C26) passa a chamar o gate do ghost.\n"
           "s = sub_once(s, IN1_AUX_OLD, IN1_AUX_NEW, 'aux-in1-ghost')\n")

SYMS = ("    assert new.get(name), ('símbolo V18 ausente', name)\n"
        "for name in ('gh_v18_gate_in2_step_v18', 'gh_v18_gate_in2_live_v18',\n"
        "             'gh_v18_aux_in1_live_v18'):\n"
        "    assert new.get(name), ('símbolo V18d ausente', name)\n")

ROM3PATCH = ('image[HOOK_SITE:HOOK_SITE + 6] = patched\n'
             '# V18d: segundo jmp na ROM3, no leitor de IN2 do poller da luta.\n'
             "in2_live_addr = new['gh_v18_gate_in2_live_v18']\n"
             "assert 0x380000 <= in2_live_addr < 0x400000, ('gate vivo fora da ROM10', hex(in2_live_addr))\n"
             'assert bytes(image[IN2_LIVE_SITE:IN2_LIVE_SITE + 6]) == IN2_LIVE_ORIG, (\n'
             "    'sitio ROM3 vivo inesperado', bytes(image[IN2_LIVE_SITE:IN2_LIVE_SITE + 6]).hex())\n"
             "image[IN2_LIVE_SITE:IN2_LIVE_SITE + 6] = bytes.fromhex('4ef9') + in2_live_addr.to_bytes(4, 'big')\n")

MANIFEST = ("    'rom3_patched_bytes': patched.hex(),\n"
            "    'rom3_live_in2_site': hex(IN2_LIVE_SITE),\n"
            "    'rom3_live_in2_original_bytes': IN2_LIVE_ORIG.hex(),\n"
            "    'rom3_live_in2_patched_bytes': (bytes.fromhex('4ef9') + in2_live_addr.to_bytes(4, 'big')).hex(),\n"
            "    'rom3_live_in2_return': hex(IN2_LIVE_BACK),\n"
            "    'rom3_live_in1_stub': hex(new['gh_v18_aux_in1_live_v18']),\n"
            "    'ghost_live_gate': hex(in2_live_addr),\n")

README = ('V18d - porque o chute do ghost so funcionou agora\n'
          '  A sonda de diagnostico mostrou que GH_SET0/1/2 eram calculados certos (SET2\n'
          '  valia 0000 com o HK gravado apertado) e mesmo assim o espelho dos chutes\n'
          '  (0xFF808A) ficava em 00.  Desmontando a ROM3 apareceu o motivo: o handler que\n'
          '  alimenta a luta comeca em 0x1BB4, le IN2 em %d0, deriva %d3 (tres lsrw e um\n'
          '  andi.w #4) e escreve 0xFF808A; em 0x1C2E le IN1 para LK/MK.  O hook feito\n'
          '  antes (ROM4, 0x0E9962) pertence a um poller secundario, de UI.  Por isso\n'
          '  direcao e socos entravam - eles passam por 0x1C12, que ja caia no nosso\n'
          '  codigo com gate - e os chutes nao.  Agora o ghost esta nos dois caminhos, e o\n'
          '  passo que decide SET0/1/2 roda uma unica vez por frame nos dois porque\n'
          '  GH_SEEN protege contra dupla avancada do buffer.\n'
          'V18b/V18c - dois bugs que o QA desta rodada encontrou (e que iriam para a EPROM)\n')

CHIPS = ('  * ROM3  -> sfxjd.03c             (CRC @CRC3@)  hook em 0x38276c\n'
         '    e MUDOU nesta versao: mais 6 bytes em 0x001BB4, a leitura de IN2 do poller\n'
         '    da luta.  Sem isso o ghost nao injeta nenhum chute no boneco.\n')

EDITS = [
    ('CHIP_WINDOW = 0x80000\n', CONST, 'constantes'),
    ("'hud-banner-end')\n", PATCH15, 'patch15'),
    ("    assert new.get(name), ('símbolo V18 ausente', name)\n", SYMS, 'symbols'),
    ('image[HOOK_SITE:HOOK_SITE + 6] = patched\n', ROM3PATCH, 'rom3patch'),
    ("    'rom3_patched_bytes': patched.hex(),\n", MANIFEST, 'manifesto'),
    ('V18b/V18c - dois bugs que o QA desta rodada encontrou (e que iriam para a EPROM)\n',
     README, 'readme-v18d'),
    ('  * ROM3  -> sfxjd.03c             (CRC @CRC3@)  hook em 0x38276c\n', CHIPS, 'chips'),
]

for old, new, tag in EDITS:
    assert s.count(old) == 1, (tag, s.count(old))
    assert old in new, tag
    s = s.replace(old, new, 1)

P.write_text(s)
print('builder V18d aplicado:', len(EDITS), 'edicoes')
