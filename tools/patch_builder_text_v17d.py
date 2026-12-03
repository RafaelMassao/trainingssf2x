#!/usr/bin/env python3
"""Atualiza os textos de entrega do builder para a V17d (bug do hit na defesa)."""
import pathlib
import sys

CRC_OLD = '8BC84FC7'
CRC_NEW = sys.argv[1] if len(sys.argv) > 1 else '08E4D277'
QA_TAIL = ("grab 11, thr 7 agarrões;  e armed=0 / fired=0 / agarrao=0 em pbtn\n"
           "      (guarda baixa segurada por 1799 frames de estado 08), pfar, pnone,\n"
           "      pstand, idle, guard, jump e cross -- nenhum agarrão sem contato.\n"
           "      xatk: 30 amostras com contato real e zero agarrão indevido.")
P = pathlib.Path('/home/ubuntu/work/ssf2x_analysis/tools/build_training_avalaunch_v11_catalog.py')
s = P.read_text()

# 1) CRC novo em todo texto (LEIA_ME + MANIFESTO)
n = s.count(CRC_OLD)
assert n >= 5, 'CRC V17c achado %d vezes' % n
s = s.replace(CRC_OLD, CRC_NEW)

# 2) versao do manifesto + novidades da V17d na frente da lista
old = "    'version': 'V17C_AGARRAO_SO_COM_CONTATO_E_MENU_SEM_VOLTA',\n    'novidades': ["
assert s.count(old) == 1
new = ("    'version': 'V17D_AGARRAO_DEPOIS_DO_HIT_NA_DEFESA',\n"
       "    'novidades': ['agarrão de reversão agora NASCE do hit na defesa: o frame 08 de guarda "
       "segurada (sem hit-freeze) que vem logo depois de um contato real (REV2_ARMST em 08/0E/14) e o "
       "primeiro frame controlavel, entao a escrita acontece ali -- uma vez so',\n"
       "                  'pedido de agarrão com prazo: ate 40 frames de estado livre/postura depois do "
       "toque; antes o motor recarregava REV_WINDOW todo VBlank e UM bloqueio ficava com rancor o round "
       "inteiro (lag medido 57..77 frames)',\n"
       "                  'alcance do agarrão unificado em 78 (medido: dx=62 agarra, dx=86/88 o jogo le "
       "frente+botao como soco normal e o dummy batia no P1); a mascara de injecao, que usava 88, passou "
       "a usar o mesmo teto -- fora dele nada e pressionado',\n"
       "                  'guarda segurada SEM hit continua sem armar nada (pbtn st08=1799 armed=0 "
       "agarrao=0; cross st08=2376 armed=0)',\n")
s = s.replace(old, new)

# 3) cabecalho do LEIA_ME: abre a secao V17d e mantem os quatro itens da V17c
old = 'readme = """V17c - quatro pedidos seus, todos medidos no MAME antes de entregar.\n'
assert s.count(old) == 1
new = '''readme = """V17d - o ultimo bug que voce apontou, fechado com trace quadro a quadro:
  "ele toma um hit na defesa pro lado que ele defende e apos isso nao sai agarrão".
  Causa, medida em reversal_impl/qa/v17/blk2 (dummy com a DIRECAO travada no menu
  em BAIXO DIREITA, P1 colado batendo medio sem segurar direcao junto):
    * o golpe encosta na defesa: 08 com hit-freeze -> pedido armado (apply+1);
    * o boneco passa ~24 frames em 0E (stun) e as 8 leituras de pressao gastam-se
      TODAS ai, exatamente onde o jogo ainda nao aceita o agarrão;
    * na subida ele volta para 08 = POSTURA de guarda.  Com a direcao travada pelo
      menu o boneco NUNCA aparece em 02, entao a "subida para estado livre" que a
      V17c esperava não existe;
    * esse frame caia no tratamento de estado livre frio, que APAGAVA a memoria do
      contato (REV2_ARMST 0E -> 00): apply congelado, fired=0, zero agarrão.
  Correcao: 08 sem congelamento COM memoria de contato viva (08/0E/14) e o primeiro
  frame controlavel depois do bloqueio -- o agarrão arma ali, uma vez so (a escrita
  consome a memoria, que vira 01).  Medido na sonda: 2 toques na defesa -> 2
  agarrões no P1 (lag 54/54 frames, contando o stun e o empurrao) e zero agarrão
  sem contato (sem_contato=0 em todas as fases de run_v17_def.sh).
  No mesmo trace fecharam dois furos que estao na mesma familia:
    * O motor recarregava REV_WINDOW a cada VBlank enquanto o boneco estava livre
      ou de guarda, entao a memoria de UM bloqueio durava o round inteiro e o
      dummy agarrava quem entrasse no alcance 40..60 frames depois (lag medido
      57..77).  Agora o pedido de agarrão tem prazo: 40 frames depois do toque,
      expirando junto com REV2_ARMST e com a memoria.  Guarda segurada sem hit
      nao arma nada, como na V17c.
    * Armar o pedido com dx entre 86 e 88 fazia o jogo ler frente+botao como SOCOC
      normal -- o dummy socava o P1 em vez de agarrar.  O alcance do agarrão
      passou a 78 (medido: 62 agarra, 86 soca; a referencia do Pof poe a caixa em
      78..84) e o teto novo vale tambem para a mascara de injecao, que antes usava
      88.  Fora de 78 nada e pressionado: sem soco no vazio e sem "anda e agarra".
A V17c segue inteira; os quatro pedidos dela continuam valendo abaixo.
'''
s = s.replace(old, new)

# 4) chips: payload passa a ser o da V17d
old = '(payload V17c, CRC ' + CRC_NEW + ')'
assert s.count(old) == 1
s = s.replace(old, '(payload V17d, CRC ' + CRC_NEW + ')')

# 5) numeros da bateria: troca o bloco MEDIDO da V17c pelo da V17d
old = ("      bateria de 16 cenarios -> kd fired 9, leve 19, combo 13, pool 10, rnd 4,\n"
       "      frc 3, thr 8 agarrões;  e armed=0 / fired=0 / agarrao=0 em pbtn, pfar,\n"
       "      pnone, pstand, idle, guard, jump, cross (nenhum agarrão sem contato).\n"
       "      xatk caiu de 113 armed falsos (V16f) para 58 amostras com contato real\n"
       "      (fz 319 frames, 16 de dano no P2) e zero agarrao.\n")
if old not in s:
    print('AVISO: bloco MEDIDO nao casou; procure o texto exato')
    sys.exit(2)
new = ("      bateria de 20 cenarios com o chip final " + CRC_NEW + " -> kd fired 9 (especial\n"
       "      intacto), thr 7 agarrões, " + QA_TAIL + "\n"
       "      sonda do bloqueio (run_v17_blk2.sh) -> 2 toques na defesa, 2 agarrões, lag\n"
       "      54/54, apply 8, nenhum agarrão sem contato; run_v17_def.sh -> sem_contato=0\n"
       "      nas 4 fases (guarda dir, guarda esq, motor parado, pulo nas costas).\n")
s = s.replace(old, new)

P.write_text(s)
print('TEXTOS V17D OK  CRC=' + CRC_NEW)
