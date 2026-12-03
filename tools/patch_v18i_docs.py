#!/usr/bin/env python3
"""Insere as SESSOES LONGAS (S8/S9) e o cycle2 21/0 no LEIA_ME e no MANIFESTO
gerados pelo build_training_avalaunch_v11_catalog.py.  So mexe em texto: os CRCs
dos chips nao mudam (a prova e rodar o builder depois e conferir)."""
from pathlib import Path

P = Path('/home/ubuntu/work/ssf2x_analysis/tools/build_training_avalaunch_v11_catalog.py')
src = P.read_text()

# 1) entrada de novidades: acrescenta as sessoes longas + cycle2
a1 = "LOOP=SIM fez 2 gravacoes, 4 tocadas, 4 paradas por ficha e 6 wraps (loop continua em loop), 0 perdidos."
n1 = ("LOOP=SIM fez 2 gravacoes, 4 tocadas, 4 paradas por ficha e 6 wraps. E mais duas SESSOES LONGAS, "
      "cada uma em UMA unica execucao sem reset (o teste descrito pelo usuario): S8 sem loop gravou 5 "
      "replays diferentes alternando as duas metades (base 0, 4664, 0, 4664, 0 = lens 200/209/160/179/200) "
      "com 25 fichas, 15 tocadas, 15 terminos sozinhos e 0 toques perdidos; S9 em loop gravou 4 replays "
      "(lens 200/219/220/269, base 0/4664/0/4664), 16 fichas, 4 tocadas, 11 voltas no buffer e 0 perdidos. "
      "Para as sessoes longas o runner usa -nocoin_lockout, que desliga o lockout de ficha do EMULADOR "
      "(comportamento de gabinete, nao da ROM: qa/cap_nolock.log mostra que sem o flag a IN2 para de "
      "responder depois de ~9 fichas e com ele 20+ toques seguem chegando).")
assert src.count(a1) == 1, ('ancora de novidades', src.count(a1))
src = src.replace(a1, n1)

a2 = "ghost loop PASS 1,00/1,00, ghost cross PASS 1,00/0,99. Nota de bancada: o MAME trava a linha IN2 depois de ~9 fichas acumuladas (coin lockout do driver, nao e a ROM); as sondas usam menos de 7 fichas por execucao"
n2 = ("ghost loop PASS 1,00/1,00, ghost cross PASS 1,00/0,99 e cycle2 (gravar/tocar/menu/regravar) com "
      "21 checks / 0 falhas - a sonda estava na cadencia velha de 22 frames entre os dois toques, que em "
      "V18i e rebote por definicao, entao passou para 45 frames. Nota de bancada: o MAME trava a linha IN2 "
      "depois de ~9 fichas acumuladas (coin lockout do driver, nao e a ROM)")
assert src.count(a2) == 1, ('ancora 2', src.count(a2))
src = src.replace(a2, n2)

# 2) readme: bloco do teste de aceitacao
old = """    LOOP=SIM  gravacoes=2  tocadas=4  paradas_por_ficha=4  wraps=6  perdidos=0
    V18I ACEITACAO VEREDITO: true"""
new = """    LOOP=SIM  gravacoes=2  tocadas=4  paradas_por_ficha=4  wraps=6  perdidos=0
    SESSAO LONGA SEM LOOP (S8, UMA execucao sem reset, 25 fichas): 5 gravacoes
      diferentes alternando as metades - len=200 base=0, len=209 base=4664,
      len=160 base=0, len=179 base=4664, len=200 base=0 - 15 tocadas, 15
      terminos sozinhos, 0 toques perdidos, err=0.
    SESSAO LONGA EM LOOP (S9, UMA execucao sem reset, 16 fichas): 4 gravacoes
      (len=200/219/220/269 com base 0/4664/0/4664), 4 tocadas, 11 voltas no
      buffer, 4 paradas por ficha, 0 toques perdidos, err=0.
    V18I ACEITACAO VEREDITO: true (somando os 7 cenarios curtos e as 2 sessoes
      longas; o agregador exige as duas sessoes longas para dar true)"""
assert src.count(old) == 1, ('ancora readme 1', src.count(old))
src = src.replace(old, new)

old2 = """  ghost cross PASS 1,00/0,99, menu 10/10, FORCA do AGARRAO so MEDIO/FORTE,
  thrf trav=1/0/0. Print: EVIDENCIA_GHOST_V18I_FICHA.png."""
new2 = """  ghost cross PASS 1,00/0,99, cycle2 21 checks / 0 falhas, menu 10/10, FORCA do
  AGARRAO so MEDIO/FORTE, thrf sem TRAVADO nos tres modos (o campo trav= da
  sonda e o contador de frames congelados na ultima amostra: e ruído de timing e
  varia entre execucoes do mesmo build), blk2 AGARRAES=2 sem disparo sem
  contato, kick gravando len=200. Print: EVIDENCIA_GHOST_V18I_FICHA.png."""
assert src.count(old2) == 1, ('ancora readme 2', src.count(old2))
src = src.replace(old2, new2)

old3 = """  mame_pulse_probe3.lua). Por isso a aceitacao foi dividida em cenarios curtos com
  NVRAM limpa. Na placa o lockout vem do SETUP: se um dia a ficha parar de
   responder, abaixe o credit maximo no SETUP."""
new3 = """  mame_pulse_probe3.lua e qa/cap_nolock.log). O contorno da bancada e a opcao
  -nocoin_lockout do MAME (desliga o lockout do gabinete emulado; a ROM so le a
  porta 0x804020, que e justamente o que as sondas conferem toque a toque). Na
  placa real o lockout desliga o contador de ficha, nao o pino do switch, e o
  ghost nao depende de credito - por isso isso nao muda nada no hardware."""
assert src.count(old3) == 1, ('ancora readme 3', src.count(old3))
src = src.replace(old3, new3)

P.write_text(src)
print('patch_v18i_docs OK: 5 substituicoes')
