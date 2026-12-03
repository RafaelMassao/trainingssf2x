#!/usr/bin/env python3
# Rodada V18j - parte 1 do texto do builder: trocar as mencoes de GH_DBNC=12
# pelo valor novo (3 frames) e reescrever as frases de cadencia.  NAO mexe em
# numeros de aceite (esses vem depois, com as sondas rodadas).
P = '/home/ubuntu/work/ssf2x_analysis/tools/build_training_avalaunch_v11_catalog.py'
s = open(P, encoding='utf-8').read()

subs = [
    # readme: CAUSA 1 (o numero historico continua verdade: bordas rapidas existiam)
    ("1. REBOTE DE DEDO. Um toque duplo humano manda BORDAS de menos de 12 frames",
     "1. REBOTE DE DEDO. Um toque duplo humano manda BORDAS separadas por 6..11 frames"),
    # readme: CORRECAO - anti-rebote
    ("* ANTI-REBOTE GH_DBNC=12 frames (contador GH_XDBNC em 0xFF7944): borda que\n      chega dentro da janela e DESCARTADA e o contador so anda com a ficha SOLTA -\n      3 cliques seguidos viram 1 toque;",
     "* ANTI-REBOTE GH_DBNC=3 frames (contador GH_XDBNC em 0xFF7944): so o trinico\n      do MESMO clique (menos de 50 ms) e descartado, e o contador so anda com a\n      ficha SOLTA; em V18i esse valor era 12 e engolia o duplo toque rapido do\n      dedo, sobrando um toque simples (o boneco tocava em vez de gravar);"),
    # readme: justificativa do GH_MINREC
    ("GH_MINREC foi de 20 para 45 por um motivo medido: com o anti-rebote de 12 frames\n  e a ficha segurada ~10 frames, NAO EXISTE gesto humano que produza um segundo\n  toque valido em menos de ~23 frames (medido na bancada, mame_pulse_probe3.lua).\n  Com 20, o abort era codigo morto; com 45 ele e alcancavel e real - abortar a 39\n  frames desfaz, confirmar a 45+ grava.",
     "GH_MINREC foi de 20 para 45 por um motivo medido: o segundo toque mais rapido\n  que a ROM aceita chega uns 8..11 frames depois do primeiro (PLIM-PLIM), e um\n  toque curto de verdade nao passa de ~25 frames de gravacao; com 20 o abort era\n  codigo morto, com 45 ele e alcancavel e real - abortar a ~37 frames desfaz,\n  confirmar a 45+ grava (S4 da bateria)."),
    # readme: regras de uso
    ("  * Rebate de dedo nao vale: bordas a menos de 12 frames sao ignoradas, entao 3\n    cliques rapidos viram 1 toque - nada de gravacao fantasma.",
     "  * PLIM-PLIM = GRAVAR (V18j). Dois toques RAPIDOS abrem a gravacao, assim como\n    no script do FightCade; dois toques mais espacados (ate ~1,25 s) tambem. 1\n    toque sozinho = TOCAR. So o trinico do mesmo clique (<3 frames) e ignorado."),
]
for old, new in subs:
    assert old in s, old[:60]
    s = s.replace(old, new, 1)

open(P, 'w', encoding='utf-8').write(s)
compile(s, P, 'exec')
print('parte 1 do texto V18j aplicada e com sintaxe OK')
