#!/usr/bin/env python3
"""Atualiza os textos de entrega do builder para a V17c (4 pedidos do usuario)."""
from pathlib import Path

P = Path('/home/ubuntu/work/ssf2x_analysis/tools/build_training_avalaunch_v11_catalog.py')
s = P.read_text()
before = s

# 1) CRC da ROM10 (ROM3 continua 98F068E7 = mesma da V16f, entao nao precisa regrava-la)
n = s.count('58DDF1AA')
assert n >= 4, 'CRC V16f achado %d vezes' % n
s = s.replace('58DDF1AA', '8BC84FC7')

# 2) versao + novidades no manifesto
old = "    'version': 'V16F_FORCA_NO_ALEAT_E_ARMO_DENTRO_DA_CAIXA',\n    'novidades': ['linha FORCA dentro do ALEAT: ALEAT/FRACO/MEDIO/FORTE (REV2_FMODE 0xFF7ACF)',"
assert s.count(old) == 1
new = ("    'version': 'V17C_AGARRAO_SO_COM_CONTATO_E_MENU_SEM_VOLTA',\n"
       "    'novidades': ['agarrão de reversão só nasce depois de contato de verdade: a guarda baixa "
       "segurada (estado 08 sem hit-freeze) nao arma mais nada',\n"
       "                  'queda nao rearma a cada frame: o agarrão arma na cauda da queda (+04=06) e no "
       "primeiro frame livre, uma vez so',\n"
       "                  'especial continua reescrito a cada visita do hook (sem isso o pedido morria "
       "antes do consumidor: kd fired 0 -> 9)',\n"
       "                  'cursor do menu TRAVADO na ultima linha: nao da mais volta para a primeira',\n"
       "                  'TRAS/esquerda volta para o MESMO valor na GOLPE, na FORCA e na FORCA do ALEAT',\n"
       "                  'FORCA no modo FIXO lista FRACO/MEDIO/FORTE para todo golpe; se aquele golpe nao "
       "tem a forca pedida, sai a mais proxima sem mexer no menu',\n"
       "                  'linha FORCA dentro do ALEAT: ALEAT/FRACO/MEDIO/FORTE (REV2_FMODE 0xFF7ACF)',")
s = s.replace(old, new)

# 3) menu no manifesto
old = "             'clamp_cursor': 'MENU_SEL 6 -> 5 ao sair do ALEAT',"
assert s.count(old) == 1
new = ("             'clamp_cursor': 'MENU_SEL 6 -> 5 ao sair do ALEAT; teto 5 (FIXO) / 6 (ALEAT) sem dar volta',\n"
       "             'passo_direcional': 'rev_step_v17 le bit0 (frente) e bit1 (tras) da mascara de teclas; "
       "tras = indice anterior',\n"
       "             'forca_fixo': 'rev_cycle_forca_v11 anda 0 -> 2 -> 4 sempre; rev_pick_v11 escolhe a forca "
       "valida mais proxima sem reescrever REV2_FORCA',")
s = s.replace(old, new)

# 4) cabecalho do LEIA_ME: a string continua (tem changelog depois), entao o corte
#    para na frase dos chips e NAO consome as aspas triplas.
old_start = s.index('readme = """V16f - ')
END = 'ROM4 e as demais continuam as mesmas que voce ja gravou.'
old_end = s.index(END, old_start) + len(END)
new = '''readme = """V17c - quatro pedidos seus, todos medidos no MAME antes de entregar.

  1) BUG DA DEFESA (o agarrão saia antes de o soco encostar).  A causa era dupla:
       * o estado 08 da POSTURA de guarda baixa segurada armava o pedido, e
       * durante a queda (14) o hook reabria o pedido a CADA frame e injetava
         frente+botao enquanto o adversario estivesse na caixa - entao ele so
         precisava chegar perto e o agarrão saia na hora, sem hit nenhum.
     Medido no motor parado (sonda mame_v17_blk.lua): guarda segurada sem ninguem
     batendo = estado 02 e zero frames de hit-freeze (+0x47); guarda + soco que
     encosta = estado 08 com hit-freeze vivo.  Entao agora o 08 so arma com
     hit-freeze vivo, borda nova e adversario na caixa; a queda arma UMA vez, na
     cauda (+04 = 06) e no primeiro frame livre.
  2) MENU SEM VOLTA.  Segurar para baixo na ultima linha deixa o cursor travado
     la (FIXO teto = FORCA, ALEAT teto = FORCA do sorteio); nao volta mais para a
     primeira linha.
  3) FRENTE/TRAS NAS LISTAS.  Tras (esquerda) agora DEVOLVE o valor anterior, em
     GOLPE, em FORCA e na FORCA do ALEAT - antes os dois lados avancavam, por isso
     nunca parava no mesmo golpe.
  4) FORCA COM AS TRES OPCOES NO MODO FIXO.  FRACO -> MEDIO -> FORTE para qualquer
     golpe.  Se aquele golpe nao tem a forca pedida, o golpe sai com a forca
     valida mais proxima e o menu CONTINUA mostrando o que voce escolheu (antes a
     linha pulava o FORTE porque a forca do menu era sobrescrita).

Chips para regravar:
  * ROM10 -> ssf2xjdi_training.10  (payload V17c, CRC 8BC84FC7)  <-- unica
  * ROM3  -> sfxjd.03c  (CRC 98F068E7)  <-- igual ao da V16f: se voce gravou o
    ROM3 da V16f, NAO precisa regravar; o hook continua em 0x38276c.
ROM4 e as demais continuam as mesmas que voce ja gravou.'''
s = s[:old_start] + new + s[old_end:]

# 5) secao nova de mudancas
old = "O que mudou sobre a V14b (V15 + V16)\n"
assert s.count(old) == 1
new = """O que mudou sobre a V16f (V17)
  * CRITERIO NOVO DE CONTATO.  hit-freeze (+0x47, o mesmo byte que o script do
    Pof usa em 0xFF8895) virou condicao: um contador REV2_FZLIVE (0xFF7AC1, byte
    alto da palavra do alvo, buraco nunca escrito e zerado na inicializacao)
    guarda ~2 frames de "acabou de ter toque".  Sem ele o 08 nao arma; com ele,
    arma uma unica vez (borda em REV2_ARMST) e so dentro da caixa de 88.
  * QUEDA DEIXOU DE SER AUTOFIRE.  14 mantem a janela viva, mas o agarrão e arma
    na cauda da queda (+04 = 06) e no primeiro frame livre depois dela - uma vez.
    Estado livre com REV2_ARMST ja consumido (01) nao rearma.
  * ESPECIAL PRECISA DE REESCRITA.  O sítio do hook roda ~2,5 vezes por frame e a
    limpeza nativa apaga +0x169 antes do consumidor do proprio objeto: escrevendo
    so na borda, o pedido nunca virava golpe (kd caiu de fired 9 para 0).  Por
    isso o canal do especial voltou a reescrever a cada visita, e o do agarrão
    nao: ele continua preso a contato + caixa + uma arma por episodio.
  * MENU: trava no teto (patch 9 no handler nativo, em vez do wrap que zerava
    MENU_SEL) e passo direcional (rev_step_v17 + rev_index_step_v17) nos ciclos
    da GOLPE / FORCA / FORCA-do-ALEAT / REV.
  * MEDIDO (MAME 0.264, Ken, chip 8BC84FC7, ROM3 98F068E7):
      bateria de 16 cenarios -> kd fired 9, leve 19, combo 13, pool 10, rnd 4,
      frc 3, thr 8 agarrões;  e armed=0 / fired=0 / agarrao=0 em pbtn, pfar,
      pnone, pstand, idle, guard, jump, cross (nenhum agarrão sem contato).
      xatk caiu de 113 armed falsos (V16f) para 58 amostras com contato real
      (fz 319 frames, 16 de dano no P2) e zero agarrao.
      QA de menu (reversal_impl/qa/v17/menu) -> 8/8 checks OK, incluindo
      "FORCA_FIXO: 0 -> 2 -> 4 -> 0" nas 7 candidatas e tras devolvendo o mesmo
      valor em todas.

O que mudou sobre a V14b (V15 + V16)
"""
s = s.replace(old, new)

assert s != before
P.write_text(s)
print('BUILDER TEXTO V17 OK', len(s), 'bytes')
