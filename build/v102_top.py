#!/usr/bin/env python3
# V102 v6 (g2): probe volta para o topo (.v37_vivo, como o v4/f8 que deu 41)
# mas carrega DENTR0 dele os portoes de seguranca que o v5 ganhou ao ir para
# depois dos gates:
#   - HUD painel ligado  -> nunca congelar (causa do flicker real: a fila do
#     painel e reescrita pelo PS-cache todo quadro; congelar deixava o painel
#     de 1-2 quadros atras => delta_painel 17.9 vs 4.0 do ps9)
#   - HITBOX off / menu aberto / fora de luta -> idem (caixa nao pode ficar
#     congelada na tela quando o jogo manda apagar)
#   - cursor do jogo dentro do pool ESTE quadro -> idem (QGUARD antecipado)
#   - campos completos v5.1 (posy,posx,COLL,L8,w0C,flip,modo,ytmr,4 longs)
#     => colisoes PASSADAS pegas pelo counter COLL no snapshot.
# Requires BK == estado g1b (v5.1 compacto, pos-gates).
import re, sys
A='/home/ubuntu/work/ssf2x_analysis/tools/v37_boxes.inc'
src=open(A).read()

NEW = r""".v37_vivo:
        .if     GH_V102_FAST
/* V102 v6 - QUADRO RAPIDO NO TOPO, COM OS PORTOES DENTRO.  Congela so quando
   nada na tela pode ter mudado: HITBOX ligada, painel do boxer desligado,
   menu fechado, luta rolando, cursor do jogo fora do pool ESTE quadro e o
   contador de colisoes igual ao do ultimo desenho (colisoes passadas zeram o
   snapshot via gravador).  Acerto => pula paleta, setup, chave, conferencia,
   copia e desenho inteiros; o rastro na tela e o mesmo bloco de registros. */
        tst.b   GH_V37_HUDON                /* painel boxer ligado: nunca congele */
        bne.w   .v102_normal
        tst.b   GH_V37_HIT_ON
        beq.w   .v102_normal                /* sem caixas: nada a congelar      */
        tst.b   MENU_OPEN
        bne.w   .v102_normal                /* menu: caixas tem de sumir        */
        cmpi.w  #0x000a,0x00ff8008
        bne.w   .v102_normal                /* fora da luta: nao ha lutadores   */
        cmpa.l  #GH_V38_LOW,%a1
        bcc.w   .v102_normal                /* fila do jogo invadiu o pool hoje */
        tst.b   GH_V102_OK
        beq.w   .v102_normal
        movea.l #GH_V37_PL1,%a6
        move.w  0x000a(%a6),%d0
        cmp.w   GH_V102_FP1+12,%d0
        bne.w   .v102_normal
        move.w  0x0006(%a6),%d0
        cmp.w   GH_V102_FP1+8,%d0
        bne.w   .v102_normal
        move.l  GH_V40_COLL,%d0
        cmp.l   GH_V102_FP1+36,%d0
        bne.w   .v102_normal
        move.l  0x001a(%a6),%a0
        move.l  0x0008(%a0),%d0
        cmp.l   GH_V102_FP1+0,%d0
        bne.w   .v102_normal
        move.w  0x000c(%a0),%d0
        cmp.w   GH_V102_FP1+4,%d0
        bne.w   .v102_normal
        move.b  0x0012(%a6),%d0
        cmp.b   GH_V102_FP1+16,%d0
        bne.w   .v102_normal
        move.b  0x0003(%a6),%d0
        cmp.b   GH_V102_FP1+17,%d0
        bne.w   .v102_normal
        move.b  GH_V38_YSAV+GH_V38_YTMR,%d0
        cmp.b   GH_V102_FP1+18,%d0
        bne.w   .v102_normal
        move.l  0x0034(%a6),%d0
        cmp.l   GH_V102_FP1+20,%d0
        bne.w   .v102_normal
        move.l  0x0064(%a6),%d0
        cmp.l   GH_V102_FP1+24,%d0
        bne.w   .v102_normal
        move.l  0x0068(%a6),%d0
        cmp.l   GH_V102_FP1+28,%d0
        bne.w   .v102_normal
        move.l  0x006c(%a6),%d0
        cmp.l   GH_V102_FP1+32,%d0
        bne.w   .v102_normal
        movea.l #GH_V37_PL2,%a6
        move.w  0x000a(%a6),%d0
        cmp.w   GH_V102_FP2+12,%d0
        bne.w   .v102_normal
        move.w  0x0006(%a6),%d0
        cmp.w   GH_V102_FP2+8,%d0
        bne.w   .v102_normal
        move.l  0x001a(%a6),%a0
        move.l  0x0008(%a0),%d0
        cmp.l   GH_V102_FP2+0,%d0
        bne.w   .v102_normal
        move.w  0x000c(%a0),%d0
        cmp.w   GH_V102_FP2+4,%d0
        bne.w   .v102_normal
        move.b  0x0012(%a6),%d0
        cmp.b   GH_V102_FP2+16,%d0
        bne.w   .v102_normal
        move.b  0x0003(%a6),%d0
        cmp.b   GH_V102_FP2+17,%d0
        bne.w   .v102_normal
        move.b  GH_V38_YSAV+16+GH_V38_YTMR,%d0
        cmp.b   GH_V102_FP2+18,%d0
        bne.w   .v102_normal
        move.l  0x0034(%a6),%d0
        cmp.l   GH_V102_FP2+20,%d0
        bne.w   .v102_normal
        move.l  0x0064(%a6),%d0
        cmp.l   GH_V102_FP2+24,%d0
        bne.w   .v102_normal
        move.l  0x0068(%a6),%d0
        cmp.l   GH_V102_FP2+28,%d0
        bne.w   .v102_normal
        move.l  0x006c(%a6),%d0
        cmp.l   GH_V102_FP2+32,%d0
        bne.w   .v102_normal
        addq.l  #1,GH_V100_HIS+68           /* sonda: quadros rapidos             */
        bra.w   .v37_saida_keep
        .endif
.v102_normal:
"""

lines=src.split('\n')

# 0) .equ do knob do painel
if 'GH_V37_HUDON' not in src:
    for i,l in enumerate(lines):
        if re.match(r'\s+\.equ\s+GH_V37_HIT_ON,', l):
            lines.insert(i, '        .equ    GH_V37_HUDON,   0x00ff7f06  /* 0xff7f06: painel boxer ligado    */')
            break
    else:
        raise SystemExit('nao achei GH_V37_HIT_ON')

# 1) acha bloco antigo: da linha ".v37_vivo:" ate o ".endif" que fecha o .if GH_V102_FAST antigo
try:
    p0=next(i for i,l in enumerate(lines) if l.strip()=='.v37_vivo:')
except StopIteration:
    raise SystemExit('nao achei .v37_vivo')
try:
    p1=next(i for i,l in enumerate(lines) if i>p0 and l.strip()=='moveq   #0,%d4' or l.strip().startswith('moveq   #0,%d4'))
except StopIteration:
    raise SystemExit('nao achei moveq #0,%d4')
# p0+1 ate p1-1 contem: .v40_pal_on ... probe ... .endif/.v102_normal/.endif? nao:
# o label .v102_normal fica antes do moveq. Substituir [p0+1 .. idx(label)-1] = gates+probe antigo
# e manter o label. Mais simples: reconstruir tudo.
seg=lines[p0:p1]
txt='\n'.join(seg)
# guardar do moveq em diante
tail=lines[p1:]
# dentro do segmento antigo, o trecho entre .v37_vivo: e .v40_pal_on: contem o probe novo?
# Estrutura g1b: ".v37_vivo:", ".v40_pal_on:", ... gates ... ".if GH_V102_FAST ... probe ... .endif", ".v102_normal:", moveq? nao, moveq vem depois do label.
# Entao: segmentos = ["", ".v37_vivo:", ".v40_pal_on:", ...gates..., ".if", probe, ".endif", ".v102_normal:"]
# Novo = NEW + (gates sem o probe)
# Extrair gates: das linhas ".v40_pal_on:" ate antes de ".if     GH_V102_FAST"
try:
    gi=next(i for i,l in enumerate(seg) if l.strip()=='.v40_pal_on:')
    gp=next(i for i,l in enumerate(seg) if '.if' in l and 'GH_V102_FAST' in l)
    gl=next(i for i,l in enumerate(seg) if l.strip()=='.v102_normal:')
except StopIteration:
    raise SystemExit('estrutura g1b inesperada: gi/gp/gl')
gates=seg[gi:gp]
if seg[gl-1].strip()!='.endif':
    raise SystemExit('.endif antes do label nao encontrado')
newseg=NEW.rstrip('\n').split('\n')
out=lines[:p0]+newseg+gates+tail
open(A,'w').write('\n'.join(out))
print('v6 aplicado: probe no topo com portoes; gates preservados depois do label')
