#!/usr/bin/env python3
# V18f (2a parte): menu aberto PAUSA o ghost em vez de matar a gravacao, e os
# gates dao bypass com o menu aberto (senao o manche nao navega).
import io, sys

def patch(path, pairs):
    s = io.open(path, encoding='utf-8').read()
    for old, new in pairs:
        if s.count(old) != 1:
            sys.exit("FALHOU (%dx) %s:\n%s" % (s.count(old), path, old[:120]))
        s = s.replace(old, new)
    io.open(path, 'w', encoding='utf-8').write(s)
    print("ok", path)

G = 'tools/ghost_v18.inc'
patch(G, [
 ("""        tst.b   MENU_OPEN
        beq.w   .gh_tick_coin
        clr.b   GH_STATE
        clr.b   GH_CTIMER
        clr.b   GH_COIN                        /* V18f: ver nota acima */
.gh_tick_coin:""",
  """        tst.b   MENU_OPEN
        beq.w   .gh_tick_coin
        /* V18f: com o menu aberto o ghost PAUSA em vez de morrer.  Antes o tick
         * zerava GH_STATE/GH_CTIMER: entrar no menu de madrugada jogava fora a
         * gravacao e, como a ficha e lida aqui, nenhuma ficha funcionava com o
         * menu aberto ("basta entrar no menu e da ruim").  Os gates dao bypass
         * enquanto o menu esta aberto, entao o manche volta para o P1 e a
         * navegacao funciona; ao fechar, a gravacao/tocada continua de onde parou. */
        bra.w   .gh_tick_out
.gh_tick_coin:"""),
 ("""gh_v18_gate_in0_v18:
        cmpi.b  #2,GH_STATE""",
  """gh_v18_gate_in0_v18:
        tst.b   MENU_OPEN                      /* V18f: menu aberto => bypass */
        bne.w   .gh_g0_out
        cmpi.b  #2,GH_STATE"""),
 ("""gh_v18_gate_in1_v18:
        cmpi.b  #2,GH_STATE""",
  """gh_v18_gate_in1_v18:
        tst.b   MENU_OPEN                      /* V18f: menu aberto => bypass */
        bne.w   .gh_g1_out
        cmpi.b  #2,GH_STATE"""),
 ("""gh_v18_gate_in2b_v18:
        tst.b   GH_STATE""",
  """gh_v18_gate_in2b_v18:
        tst.b   MENU_OPEN                      /* V18f: menu aberto => bypass */
        bne.w   .gh_g3_out
        tst.b   GH_STATE"""),
 ("""gh_v18_gate_in2_step_v18:
        movem.l %d0-%d2/%a0-%a1,-(%sp)
        tst.b   GH_STATE""",
  """gh_v18_gate_in2_step_v18:
        movem.l %d0-%d2/%a0-%a1,-(%sp)
        tst.b   MENU_OPEN                      /* V18f: pausa, nao descarta */
        bne.w   .gh_g2_tail
        tst.b   GH_STATE"""),
])
