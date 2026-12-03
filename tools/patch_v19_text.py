#!/usr/bin/env python3
"""V19: texto do LEIA_ME/novidades no builder (titulo, secao, bullets dos chips)."""
from pathlib import Path

B = Path('/home/ubuntu/work/ssf2x_analysis/tools/build_training_avalaunch_v11_catalog.py')
b = B.read_text(encoding='utf-8')


def sub_once(text, old, new, tag):
    n = text.count(old)
    assert n == 1, (tag, 'occorrencias', n)
    return text.replace(old, new, 1)


# titulo do LEIA_ME
b = sub_once(b,
             'readme = """V18j - FICHA do ghost: PLIM-PLIM GRAVA, 1 toque TOCA, regrava sem apagar, so trinico (<3 frames) e ignorado',
             'readme = """V19 - SEM SLOW DOWN: o ghost nao custa mais tempo de maquina (ROM4 volta ao original)\n'
             '\n'
             'V18j - FICHA do ghost: PLIM-PLIM GRAVA, 1 toque TOCA, regrava sem apagar, so trinico (<3 frames) e ignorado',
             'titulo')

# bullets dos chips
b = sub_once(b, "  * ROM10 -> ssf2xjdi_training.10  (payload V18, CRC @CRC10@)",
             "  * ROM10 -> ssf2xjdi_training.10  (payload V19, CRC @CRC10@)", 'bullet-rom10')
b = sub_once(b, """    boneco continua executando os chutes gravados.  (Antes, na V18, este chip
    tinha 6 bytes alterados em
    0x0E9962, o gate do poller de UI) e esta IGUAL na V18d: se voce ja
    gravou a ROM4 da V18b/V18c, nao precisa regravar.  Se gravou a ROM4
    original do dump, ai sim precisa desta.""",
             """    boneco continua executando os chutes gravados.  Na V18 ate a V18j este
    chip tinha 6 bytes alterados em 0x0E9962 (gate do poller de UI).  Para o
    slow down sumir na placa, grave o arquivo original que esta no kit
    (chips/sfxjd.04a, CRC @CRC4@, identico ao do seu dump).""", 'bullet-rom4')

# secao V19 antes da secao V18j
b = sub_once(b, "V18j - A CADENCIA DA FICHA (seu pedido, verbatim)",
             """V19 - O SLOW DOWN DO RECORD/REPLAY (seu pedido, verbatim)
  "toda vez que gravamos ou rodamos o ghost ha uma queda brusca de frames... o
  jogo tem que fluir como se nao tivesse alteracao nenhuma"  e  "usei um script
  lua no meu mame para medir o fps e por ele nao cai, mas... grave um replay com
  soco fraco por uns 5 s, encerre, fique pulando com o P1 sem rodar o replay:
  ele toca o chao em velocidade X; ative o replay e veja o slow down, agora ele
  atinge o chao X mais lento".
  Voce estava certo nos dois: o fps de VBlank NAO cai (medido 7,49 -> 7,42
  quadros de maquina por segundo de host, ~1%) e mesmo assim o JOGO roda mais
  devagar, porque o motor do 68000 deixa de processar um tick de vez em quando.
  Duas metricas independentes, no mesmo chip, sem contato nenhum entre os
  lutadores (vida 127 -> 127 em todas as fases):
    * relogio do round (0xFF8DCE, o mesmo enderego do script do Pof):
        sem ghost        22,58 VBlanks por decremento  (velocidade cheia)
        gravando         26,92   tocando  25,93        (-19% de motor)
        parou de tocar   22,29   tocou de novo  25,63  (reversivel)
    * tempo de voo do pulo do P1, contado em VBlanks:
        sem ghost 36-37, gravando/tocando 44, parou 36-39, religou 44
        (pico identico em todos os casos: o voo durou mais quadros, nao subiu
        mais devagar - exatamente o "atinge o chao mais lento" que voce viu)
  Causa: o gate de 6 bytes que haviamos posto na ROM4 em 0x0E9962.  Ele nao
  esta no poller da luta; esta num poller secundario de UI, visitado muitas
  vezes dentro do mesmo quadro, e cada visita chamava o passo do ghost com
  movem de 6 registradores + tres testes.  Isso sozinho comeu ~19% do tempo de
  maquina do 68000, que no Street Fighter II ja roda no talo: o jogo passou a
  estourar o deadline do quadro e o motor perdia tick (fps 60 na tela, jogo
  lento - o comportamento classico de placa CPS2 sem folego).
  Bisect feito em tempo de execucao, sem rebuild (poke de ROM e de payload,
  reversal_impl/qa/v19/gate.log e hk.log):
    gates IN0/IN1/IN2b inertes ................. 27,27 (nada)
    stub vivo da ROM3 restaurado ............... 27,27 (nada)
    valores injetados forcados em "tudo solto" . 27,27 (nada - era codigo, nao dado)
    SITIO DA ROM4 RESTAURADO ................... 23,08 e pulo 36-37  << O CULPADO
  Consequencias do conserto:
    * a ROM4 sai do conjunto modificado: volta a ser o arquivo original do seu
      dump e nao precisa mais ser gravada em EPROM (so ROM3 + ROM10);
    * o chute forte do record continua chegando ao boneco, porque quem escreve
      o espelho dos chutes (0xFF808A) e o poller da LUTA em ROM3 0x1BB4;
    * o stub da ROM3 agora testa GH_STATE e GH_SEEN ANTES de chamar o passo,
      entao uma visita repetida no mesmo quadro custa ~8 instrucoes em vez de
      um movem + chamada (era o caminho que sobrou, agora barato tambem).
  Medido no chip novo (reversal_impl/qa/v19/): gravando 22,4 e tocando 22,6
  VBlanks por decremento do relogio, pulo 36-38 com a tocada em loop, ou seja,
  dentro do ruido da referencia sem ghost (22,6 / 36-37).  Aceitacao da V18j,
  ghost rec/loop/cross, cycle2, menu, FORCA, defesa, blk2, kick e nobox
  revalidados no mesmo chip, sem regressao.

V18j - A CADENCIA DA FICHA (seu pedido, verbatim)""", 'secao-v19')

B.write_text(b, encoding='utf-8')
print('texto V19 aplicado')
