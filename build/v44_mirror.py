#!/usr/bin/env python3
# V44: faz o fundo/moldura do menu de treino escrever nos DOIS bancos de objetos,
# igual ao emit_char (o jogo troca o banco exibido durante a IRQ).  Edita apenas o
# corpo de gh_v34_menu_bg_v34; as barras (linhas 371/479) ficam intactas.
import pathlib
import re
import sys

F = pathlib.Path('/home/ubuntu/work/ssf2x_analysis/tools/v21_hud_stun.inc')
t = F.read_text()
assert 'GH_V44_MBCAL' not in t, 'ainda tem sonda no arquivo; use /tmp/v21_hud_v42.inc'
if 'WREC2M' in t:
    print('ja aplicado'); sys.exit(0)

MACRO = '''
/* V44 - WREC2M: mesmo corpo do WREC2, mas grava o registro no banco apontado por
 * %a1 E no banco apontado por %a3 (= %a1 + 0x8000).  Motivo medido: o jogo troca o
 * banco de objetos exibido na IRQ (comentario nativo em emit_char, linha 271 do
 * .s: "The game swaps object banks during IRQ; keep the overlay in both"), entao
 * qualquer coisa escrita num banco sò aparece em alguns quadros.  A sonda
 * reversal_impl/mame_v44_mprobe.lua mediu o fundo do menu presente no banco
 * espelhado em 0 de 240 quadros (menuEmB=0), enquanto o painel -- que ja espelha --
 * nunca flickou.  Custo: +2 move.l e +1 addq por registro (~26 ciclos), so com o
 * menu aberto.  %a3 precisa ser inicializado pelo chamador. */
.macro  WREC2M
        .if GH_V40_PCUT
        cmpa.l  #(OBJ_FIRST + 8 * GH_V40_PCUT),%a1
        .else
        cmpa.l  #OBJ_END,%a1
        .endif
        bcc.s   wg\\@
        move.l  %d0,%d3
        swap    %d3                      /* x para a metade alta              */
        ori.l   #0xe0000000,%d3          /* prioridade 7                      */
        move.w  %d1,%d3                  /* y na metade baixa                 */
        move.l  %d3,(%a1)
        move.l  %d3,(%a3)                /* V44: espelho no outro banco        */
        move.l  %d2,%d3
        swap    %d3
        move.w  %a4,%d3                  /* attr                              */
        move.l  %d3,4(%a1)
        move.l  %d3,4(%a3)
        addq.l  #8,%a1
        addq.l  #8,%a3
wg\\@:
.endm
'''

# 1) insere a macro logo depois do .endm do WREC2
m = re.search(r'\n\.macro  WREC2\n.*?\n\.endm\n', t, re.S)
assert m, 'macro WREC2 nao encontrada'
t = t[:m.end()] + MACRO + t[m.end():]

# 2) localiza o corpo de gh_v34_menu_bg_v34
ini = t.index('gh_v34_menu_bg_v34:')
fim = t.index('movem.l (%sp)+,%d0-%d7/%a0/%a2-%a4', ini)
corpo = t[ini:fim]
n = corpo.count('        WREC2\n')
assert n == 5, ('esperava 5 sites de WREC2 no fundo do menu', n)

# 3) inicializa %a3 logo apos o movem de entrada
cab = 'gh_v34_menu_bg_v34:\n        movem.l %d0-%d7/%a0/%a2-%a4,-(%sp)\n'
assert corpo.startswith(cab), cab
novo_cab = cab + ('        movea.l %a1,%a3\n'
                  '        addi.l  #0x8000,%a3   /* V44: cursor do banco espelhado  */\n')
corpo = novo_cab + corpo[len(cab):]
corpo = corpo.replace('        WREC2\n', '        WREC2M\n')
t = t[:ini] + corpo + t[fim:]
F.write_text(t)
print('WREC2M inserido; sites trocados =', n)
print('verificacao:', t.count('WREC2M'), 'ocorrencias de WREC2M no arquivo')
print('WREC2 restante (barras):', len(re.findall(r'^        WREC2$', t, re.M)))
