#!/usr/bin/env python3
"""V19: tira o gate da ROM4 do build e barateia o stub vivo da ROM3.

Motivo (medido em reversal_impl/qa/v19/): o sítio 0x0E9962 pertence a um poller
secundário (UI) visitado muitas vezes por quadro; cada visita pagava um bsr no
passo do ghost (movem de 6 registradores + testes).  Custo: o motor do jogo
perdia ~1 tick em 5 -> relógio do round a 26 VBlanks/decremento em vez de 22,5
e pulo do P1 com 44 VBlanks em vez de 36, exatamente o slow down relatado.
"""
from pathlib import Path

ROOT = Path('/home/ubuntu/work/ssf2x_analysis')
B = ROOT / 'tools/build_training_avalaunch_v11_catalog.py'
INC = ROOT / 'tools/ghost_v18.inc'


def sub_once(text, old, new, tag):
    n = text.count(old)
    assert n == 1, (tag, 'occorrencias', n)
    return text.replace(old, new, 1)


b = B.read_text(encoding='utf-8')

# 1) ROM4 volta a ser o arquivo original do dump ------------------------------
old = """# V18: ROM4 ganha UM jmp de 6 bytes no handler de input (leitura do IN2), o unico
# gate que faltava para gravar/reproduzir o HK do P2. Endereco do alvo vem do
# link, como no hook da ROM3.
in2_addr = new['gh_v18_gate_in2_v18']
assert 0x380000 <= in2_addr < 0x400000, ('gate IN2 fora da ROM10', hex(in2_addr))
with zipfile.ZipFile(BASE_ROMSET) as src:
    lin4 = word_swap(src.read('sfxjd.04a'))
off4 = IN2_SITE - 0x80000
assert bytes(lin4[off4:off4 + 6]) == IN2_ORIG, ('sitio ROM4 inesperado', bytes(lin4[off4:off4 + 6]).hex())
image4 = bytearray(lin4)
image4[off4:off4 + 6] = bytes.fromhex('4ef9') + in2_addr.to_bytes(4, 'big')
chip4 = D / 'sfxjd.04a'
chip4.write_bytes(word_swap(bytes(image4[0:CHIP_WINDOW])))
"""
new = """# V19: a ROM4 VOLTA A SER O ARQUIVO ORIGINAL DO DUMP, bit a bit.
# O gate de 0x0E9962 pertence a um poller secundario (UI), visitado muitas vezes
# por quadro; cada visita pagava um bsr no passo do ghost (movem de 6 registradores
# + 3 testes) e isso custava ~19% do tempo de maquina do 68000.  O motor do jogo
# passou a processar menos tick por VBlank: fps do MAME continua 60, mas o relogio
# do round andava 26 VBlanks por decremento (antes 22,5) e o pulo do P1 durava 44
# (antes 36) durante o record/replay.  Bisect em tempo de execucao: restaurar este
# sítio devolve 23,1 VBlanks/decremento e pulo de 36-37; mexer nos gates IN0/IN1/
# IN2b ou nos valores injetados nao muda nada.  O chute do record entra pelo
# poller da LUTA (ROM3 0x1BB4), entao a ROM4 e dispensavel - e nao precisa mais
# ser gravada em EPROM.
with zipfile.ZipFile(BASE_ROMSET) as src:
    orig4 = src.read('sfxjd.04a')
off4 = IN2_SITE - 0x80000
assert word_swap(orig4)[off4:off4 + 6] == IN2_ORIG, 'sitio ROM4 inesperado'
chip4 = D / 'sfxjd.04a'
chip4.write_bytes(orig4)
"""
b = sub_once(b, old, new, 'rom4-patch')

# 2) romset: 04a nao e mais substituido ---------------------------------------
b = sub_once(b, """        elif item.filename == 'sfxjd.04a':
            data = chip4.read_bytes()
            replaced['sfxjd.04a'] = True
""", """        elif item.filename == 'sfxjd.04a':
            # V19: ROM4 original; nada a substituir.
            replaced['sfxjd.04a'] = 'pristine'
""", 'romset-04a')
b = sub_once(b, "    assert len(replaced) == 3, ('romset base sem os chips esperados', replaced)",
             "    assert len(replaced) == 3, ('romset base sem os chips esperados', replaced)\n"
             "    assert replaced['sfxjd.04a'] == 'pristine', replaced", 'romset-count')

# 3) prova de que a ROM4 esta intacta ----------------------------------------
b = sub_once(b, """# ROM4: exatamente 6 bytes diferentes do conjunto de origem
with zipfile.ZipFile(BASE_ROMSET) as src:
    base4 = word_swap(src.read('sfxjd.04a'))
new4 = word_swap(chip4.read_bytes())
diff4 = [i for i in range(0, len(base4), 2) if base4[i:i + 2] != new4[i:i + 2]]
assert len(diff4) == 3, ('ROM4 mudou alem do gate IN2 (3 palavras = 6 bytes)', len(diff4))
assert [off4 + k for k in range(0, 6, 2)] == diff4, ('ROM4 mudou no lugar errado', diff4)""",
             """# ROM4 (V19): byte a byte igual ao conjunto de origem - o build prova.
with zipfile.ZipFile(BASE_ROMSET) as src:
    base4 = word_swap(src.read('sfxjd.04a'))
new4 = word_swap(chip4.read_bytes())
diff4 = [i for i in range(0, len(base4), 2) if base4[i:i + 2] != new4[i:i + 2]]
assert not diff4, ('ROM4 nao voltou ao original', len(diff4))""", 'diff4')

# 4) manifesto ---------------------------------------------------------------
b = sub_once(b, "    'version': 'V18J_FICHA_PLIM_PLIM',", "    'version': 'V19_SEM_SLOW_DOWN',", 'version')
b = sub_once(b, "    'rom4_patched_bytes': (bytes.fromhex('4ef9') + in2_addr.to_bytes(4, 'big')).hex(),\n"
                "    'rom4_diff_words': [hex(off4 + k) for k in range(0, 6, 2)],",
             "    'rom4_patched_bytes': 'nenhuma (V19: chip intacto)',\n"
             "    'rom4_diff_words': [],\n"
             "    'rom4_state': 'pristine dump file',", 'manifest-rom4')

# 5) novidades: entrada V19 + corrigir a frase da ROM4 -----------------------
b = sub_once(b, "                  'ROM4 agora faz parte do conjunto: 0x0E9962 (leitura do IN2/chutes do P2) passa a jmpar para o payload - era o unico gate que faltava',",
             "                  'V19 (slow down do record/replay): o gate da ROM4 em 0x0E9962 foi REMOVIDO e a ROM4 voltou a ser o arquivo original do dump. Ele pertencia a um poller secundario (UI) visitado muitas vezes por quadro e cada visita chamava o passo do ghost com movem de 6 registradores: o motor perdia ~1 tick em 5 (relogio do round a 26 VBlanks/decremento em vez de 22,5; pulo do P1 com 44 em vez de 36). Sem ele: 23,1 e 36-37, velocidade cheia, e o chute forte do record continua chegando pelo poller da LUTA (ROM3 0x1BB4). O stub da ROM3 tambem passou a testar GH_STATE e GH_SEEN antes de chamar o passo. ROM4 nao precisa mais ser gravada.',\n"
             "                  'ROM4 nao faz mais parte do conjunto modificado (V19): o gate de 0x0E9962 foi removido porque era o preco do slow down',", 'novidades')

# 6) LEIA_ME ----------------------------------------------------------------
b = sub_once(b, "Chips para regravar (AGORA SAO TRES):", "Chips para regravar (AGORA SAO DUAS: ROM3 e ROM10):", 'chips-titulo')

b = sub_once(b, """  * ROM4  -> sfxjd.04a             (CRC @CRC4@)  mudou na V18 (6 bytes em""",
             """  * ROM4  -> sfxjd.04a             (CRC @CRC4@)  VOLTOU AO ORIGINAL na V19.
    Use o arquivo do seu proprio dump; a gente nao mexe mais nesse chip.
    Medido: sem o gate da ROM4 o jogo volta a rodar em velocidade cheia
    (23,1 VBlanks por decremento do relogio e pulo de 36-37 quadros) e o
    boneco continua executando os chutes gravados.  (Antes, na V18, este chip
    tinha 6 bytes alterados em""", 'readme-rom4')

b = sub_once(b, "PORQUE A ROM4 ENTROU NO JOGO\n"
                "  O unico byte de input que ainda nao passava por codigo nosso era o IN2\n"
                "  (0x804020 -> chutes do P2).  A ROM4 ja saltava para o payload nos outros dois\n"
                "  (0x0E9972 -> 0x380C38 e 0x0E9986 -> 0x380C56); agora 0x0E9962 tambem salta.\n"
                "  Sao 6 bytes e nada mais mudou no chip - o build prova: exatamente 3 palavras\n"
                "  diferentes naquele endereco.",
             """POR QUE A ROM4 SAIU DO JOGO (V19)
  Em V18 o gate de 0x0E9962 parecia necessario para o chute forte do record,
  porque o espelho dos chutes (0xFF808A) so mudou depois dele.  A desmontagem
  mostrou o motivo real: o poller que alimenta a LUTA comeca em 0x1BB4, na ROM3,
  e e ele que escreve 0xFF808A; o sItio da ROM4 pertence a um poller secundario
  de UI, chamado muitas vezes dentro do mesmo quadro.  Pagar um bsr no passo do
  ghost (movem de 6 registradores + testes) a cada visita dessa comeu ~19% do
  tempo de maquina do 68000: o motor passou a processar menos tick por VBlank.
  O sintoma e exatamente o que voce descreveu - fps do MAME intacto, mas o pulo
  demorando mais quadros para chegar ao chao.  Bisect por poke em tempo de
  execucao (reversal_impl/qa/v19/gate.log e hk.log): matar os gates IN0/IN1/IN2b
  = nada; restaurar o stub da ROM3 = nada; restaurar o sitio da ROM4 = velocidade
  cheia.  Por isso a ROM4 voltou a ser o arquivo original do dump.  Sobra o
  caminho da LUTA, que agora testa GH_STATE e GH_SEEN antes de chamar o passo.""", 'readme-rom4-why')

b = sub_once(b, "Placa: depende da regravacao de ROM3 + ROM4 + ROM10.",
             "Placa (V19): depende so de ROM3 + ROM10; a ROM4 e o arquivo original do dump.", 'readme-placa')

B.write_text(b, encoding='utf-8')
print('builder patched V19')

# 7) ghost_v18.inc: stub vivo da ROM3 barato --------------------------------
inc = INC.read_text(encoding='utf-8')
old = """gh_v18_gate_in2_live_v18:
        move.w  GH_PORT_IN2,%d0                    /* os 6 bytes de 0x1BB4 */
        move.w  %d0,GH_LIVE                        /* %d0 e scratch dentro do passo */
        bsr.w   gh_v18_gate_in2_step_v18
        move.w  GH_LIVE,%d0
        tst.b   GH_STATE                       /* V18e: gravando tambem injeta */
        beq.w   .gh_g4_out
        andi.w  #0xbfff,%d0                        /* so o bit 14 (HK do P2) */
        or.w    GH_SET2,%d0
.gh_g4_out:
        jmp     0x00001bba
"""
new = """gh_v18_gate_in2_live_v18:
        move.w  GH_PORT_IN2,%d0                    /* os 6 bytes de 0x1BB4 */
        /* V19: o teste de estado e de frame ANDA para fora do passo.  Sem ghost
         * nao escreve GH_LIVE nem chama nada; com o passo ja feito neste frame
         * (GH_SEEN == GH_SEQ) so injeta.  Isso devolve os ciclos que o movem do
         * passo cobrava a cada visita do poller. */
        tst.b   GH_STATE
        beq.w   .gh_g4_out
        move.w  GH_SEQ,%d1
        cmp.w   GH_SEEN,%d1
        beq.w   .gh_g4_inject
        move.w  %d0,GH_LIVE                        /* %d0 e scratch dentro do passo */
        bsr.w   gh_v18_gate_in2_step_v18
        move.w  GH_LIVE,%d0
.gh_g4_inject:
        andi.w  #0xbfff,%d0                        /* so o bit 14 (HK do P2) */
        or.w    GH_SET2,%d0
.gh_g4_out:
        jmp     0x00001bba
"""
assert inc.count(old) == 1, ('stub vivo', inc.count(old))
inc = inc.replace(old, new, 1)

# O gate chamado pela ROM4 fica no payload mas nao e mais referenciado.
old2 = """gh_v18_gate_in2_v18:
        move.w  GH_PORT_IN2,%d3                /* a instrucao original, reproduzida */
        bsr.w   gh_v18_gate_in2_step_v18       /* V18d: o passo e compartilhado */
        bsr.w   gh_v18_gate_in2b_v18
        rts
"""
new2 = """gh_v18_gate_in2_v18:
        /* V19: sem chamador (o gate da ROM4 foi removido do build).  Mantido por
         * referencia historica; nao custa nada porque nao e visitado. */
        move.w  GH_PORT_IN2,%d3                /* a instrucao original, reproduzida */
        bsr.w   gh_v18_gate_in2_step_v18       /* V18d: o passo e compartilhado */
        bsr.w   gh_v18_gate_in2b_v18
        rts
"""
assert inc.count(old2) == 1, ('gate rom4', inc.count(old2))
inc = inc.replace(old2, new2, 1)
INC.write_text(inc, encoding='utf-8')
print('ghost_v18.inc patched V19')
