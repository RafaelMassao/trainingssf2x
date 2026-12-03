#!/usr/bin/env python3
"""Atualiza os textos de entrega do builder para a V16f (FORCA no ALEAT + gatilho)."""
from pathlib import Path

P = Path('/home/ubuntu/work/ssf2x_analysis/tools/build_training_avalaunch_v11_catalog.py')
s = P.read_text()
before = s

# 1) CRCs antigos -> novos (ROM10 mudou; ROM3 mudou em relacao a V14b)
for old, new, n in (('397CB140', '58DDF1AA', 4), ('49D91772', '98F068E7', 2)):
    c = s.count(old)
    assert c == n, 'CRC %s esperado %d vezes, achou %d' % (old, n, c)
    s = s.replace(old, new)

# 2) versao e novidades do manifesto
old = "    'version': 'V14B_RANDOO_POOL_WITH_USAR_ROW_VISIBLE',\n    'novidades': ['lista do sorteio (REV2_POOL) com linha USAR SIM/NAO visivel (V14b)',"
assert s.count(old) == 1
new = ("    'version': 'V16F_FORCA_NO_ALEAT_E_ARMO_DENTRO_DA_CAIXA',\n"
       "    'novidades': ['linha FORCA dentro do ALEAT: ALEAT/FRACO/MEDIO/FORTE (REV2_FMODE 0xFF7ACF)',\n"
       "                  'armo do agarrao so de dentro da caixa (08 fora da caixa nao arma) - bugs 1 e 2',\n"
       "                  'armo por BORDA do contacto (REV2_ARMST trava) e janela de 6 visitas',\n"
       "                  'gate de input nao pressiona nada sem REV_ARM',\n"
       "                  'lista do sorteio (REV2_POOL) com linha USAR SIM/NAO visivel (V14b)',")
s = s.replace(old, new)

# 3) bloco do menu no manifesto
old = ("    'menu': {'aba': 'DUMMY', 'linhas': 6, 'visiveis': 3, 'indice_global_rev': 8,\n"
       "             'indice_global_golpe': 9, 'indice_global_forca': 10,")
assert s.count(old) == 1
new = ("    'menu': {'aba': 'DUMMY', 'linhas': '6 (7 quando REV=ALEAT)', 'visiveis': 3,\n"
       "             'indice_global_rev': 8, 'indice_global_golpe': 9,\n"
       "             'indice_global_forca': 10, 'indice_global_forca_aleat': 11,\n"
       "             'rev2_fmode': '0xFF7ACF (0 sorteia, 1 FRACO, 2 MEDIO, 3 FORTE)',\n"
       "             'clamp_cursor': 'MENU_SEL 6 -> 5 ao sair do ALEAT',")
s = s.replace(old, new)

# 4) cabecalho do LEIA_ME + secao nova
old = """readme = \"\"\"V14b - LISTA de reversal sorteada: voce marca quais golpes entram no sorteio
     (cada um com a mesma probabilidade), igual a tela de referencia.  Nesta
     revisao o SIM/NAO da linha USAR aparece na tela (antes nao aparecia).

Chips para regravar (os dois, como na V10/V11):
  * ROM3  -> sfxjd.03c  (hook de 6 bytes em CPU 0x782A0 -> jmp do trampoline)
  * ROM10 -> ssf2xjdi_training.10  (payload V14b, CRC 58DDF1AA)
ROM4 e as demais continuam as mesmas que voce ja gravou.  O ROM3 desta versao e
o MESMO da V13d/V14 (CRC 98F068E7): se voce gravou o da V13d, basta regravar a ROM10.
Se estiver com um ROM3 mais antigo, grave os dois.
"""
assert s.count(old) == 1, 'cabecalho do LEIA_ME nao bate'
new = """readme = \"\"\"V16f - FORCA dentro do ALEAT + gatilho do agarrão so de dentro da caixa.

     No modo ALEAT a aba DUMMY ganhou a 7a linha, FORCA, com ALEAT / FRACO /
     MEDIO / FORTE.  Ela restringe o sorteio: um golpe que nao aceita a forca
     pedida sai com a forca sorteada normal.  Em FIXO/DESLIGA a linha some e o
     cursor e recolhido sozinho (6 linhas), entao nada fica escondido.

     Os dois bugs de gatilho que voce relatou foram medidos no MAME e fechados:
       1) pular nas costas batendo sem encostar -> o pedido nao nasce mais.
       2) boneco de guarda baixa agachada (abaixado-direita ou abaixado-esquerda)
          agarrrando antes de sair o seu soco -> era o estado 08 da POSTURA de
          guarda, que armava o agarrão a qualquer toque no botao.  Medido: o
          boneco passa 2373 frames em 08 sem nenhum hit e sem nenhum hit-freeze.

Chips para regravar:
  * ROM10 -> ssf2xjdi_training.10  (payload V16f, CRC 58DDF1AA)  <-- sempre
  * ROM3  -> sfxjd.03c  (CRC 98F068E7)  <-- so se voce ainda esta no ROM3 da
    V13/V14b (49D91772).  O hook desta geracao mudou de endereco interno
    (0x382760 -> 0x38276c), entao quem gravou o ROM3 da V14b precisa regravar.
ROM4 e as demais continuam as mesmas que voce ja gravou.
"""
s = s.replace(old, new)

# 5) secao "O que mudou sobre a V14b" nova, antes da antiga "O que mudou sobre a V14"
old = "O que mudou sobre a V14\n"
assert s.count(old) == 1
new = """O que mudou sobre a V14b (V15 + V16)
  * FORCA NO ALEAT (pedido seu: "faz muita diferenca isso no treino").  O valor
    fica em REV2_FMODE (0xFF7ACF), que e o byte alto da palavra da lista - area
    que o motor nunca escreve por palavra, entao a lista continua intacta.
    O sorteio testa o bit da forca na mascara do golpe escolhido: se aquele
    golpe aceita a forca pedida, a forca sai FIXA (sem gastar RNG); se nao,
    sorteia entre as que o golpe aceita.  Entrar no ALEAT e trocar de adversario
    limpam o valor de volta para ALEAT.
    Medido (Ken, chip 58DDF1AA): FRACO -> 6 sorteios, forca 0 nos 6;
    FORTE -> 4 sorteios, forca 4 nos 4; MEDIO -> forca 2 em todos. Zero sorteio
    fora do pedido (ffora=0) e as candidatas seguem variando (g0/g1/g2/g4/g6).
  * ARMO POR BORDA: cada contacto (0e dano, 08 bloqueio, 14 queda/ser agarrado)
    arma UMA vez.  Antes o ultimo frame do stun reabria a janela inteira, e o
    boneco agarrava o botao que o jogador ainda ia apertar.  A trava e o byte
    REV2_ARMST (0xFF7963, buraco livre do bloco velho), limpo quando o boneco
    volta a ficar livre.  A queda (14) continua rearmando todo frame, porque o
    agarrão de subida precisa estar vivo ate o boneco levantar.
  * CAIXA DE AGARRAR NO GATILHO (fechou o bug 2): o 08 so arma se o oponente
    esta a no maximo REV2_THR_RANGE (88) de distancia - exatamente a caixa em
    que um agarrão poderia conectar.  Fora dela o pedido nem seria aceito,
    entao nao se perde nada; o que se elimina e o agarrão que nascia da guarda
    baixa segurada com o adversario longe (armed falsos em dx=128 e dx=192).
  * GATE DE INPUT: sem REV_ARM o manche do P2 nao recebe pressao nenhuma e o
    contador de pressao e zerado; so a DIRECAO travada continua valendo.
  * JANELA mais curta: REV_WIN_HOLD 16 -> 6 visitas (~2,5 frames) e pressao do
    agarrão 24 -> 8 visitas.  Continuar perto nao arma nada.

O que mudou sobre a V14
"""
s = s.replace(old, new)

assert s != before
P.write_text(s)
print('BUILDER TEXTO V16F OK', len(s), 'bytes')
