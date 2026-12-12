#!/usr/bin/env python3
# V102 v6.1 (g3): probe do topo ENXUTO.
# - remove do probe os 4 longs crus (20,24,28,32) e o ytmr (18): sao os testes
#   que divergem nos quadros de respiracao e engordam o caminho de MISS
#   (quadros de pulo). A protecao real contra fila-invadida fica no COLL (36),
#   nos gates HUD/MENU/LUTA e nas assinaturas FLAG1 (como no f4/f8 que deu 41).
# - gravador roda so com HUD desligado (com painel ligado o congelamento esta
#   barrado no probe, entao o snapshot nunca seria usado).
import re
A='/home/ubuntu/work/ssf2x_analysis/tools/v37_boxes.inc'
lines=open(A).read().split('\n')

# 1) probe: apaga pares cmp/bne (+move) dos offsets 18,20,24,28,32 nos FP1/FP2
kill={18,20,24,28,32}
i=0; n=0
while i<len(lines):
    m=re.search(r'GH_V102_FP[12]\+(\d+)',lines[i])
    if m and lines[i].lstrip().startswith('cmp') and int(m.group(1)) in kill:
        j=i
        while j>0 and re.match(r'move\.[wlb]\s+\S+,%d0\s*$',lines[j-1].strip()):
            j-=1
        k=i+1 if (i+1<len(lines) and 'bne' in lines[i+1]) else i
        del lines[j:k+1]; n+=1; continue
    i+=1
print('pares cmp removidos:',n)

# 2) assinaturas FLAG1 logo apos o "beq.w .v102_normal" do OK (antes do movea PL1)
for i,l in enumerate(lines):
    if 'tst.b   GH_V102_OK' in l or re.match(r'\s+tst\.b\s+GH_V102_OK\s*$',l):
        ins=['        movea.l #GH_V100_RAM,%a2',
             '        cmpi.w  #0xa500,GH_V100_FLAG1(%a2)',
             '        bne.w   .v102_normal',
             '        cmpi.w  #0xa500,GH_V100_FLAG1+GH_V86_BLK(%a2)',
             '        bne.w   .v102_normal']
        lines[i+2:i+2]=ins
        break
else:
    raise SystemExit('nao achei tst OK')

# 3) gravador: store dos campos mortos + roda so com HUD off
kill2={18,20,24,28,32}
i=0; n=0
while i<len(lines):
    m=re.search(r'GH_V102_FP[12]\+(\d+)',lines[i])
    if m and lines[i].lstrip().startswith('move') and int(m.group(1)) in kill2:
        del lines[i]; n+=1; continue
    i+=1
print('stores removidos:',n)

for i,l in enumerate(lines):
    if re.match(r'\s+move\.l\s+GH_V40_COLL,%d2\s*$',l):
        # inserir guarda HUD logo apos o captura do COLL? nao: antes, para nao
        # carregar nada. Reorganiza: testa HUD e salta o bloco inteiro.
        lines.insert(i,'        tst.b   GH_V37_HUDON              /* painel ligado: snapshot nao serve  */')
        break
else:
    raise SystemExit('nao achei %d2')
# achar o fim do gravador (move.b #1,GH_V102_OK) e por bne la
tgt=None
for i,l in enumerate(lines):
    if re.match(r'\s+move\.b\s+#1,GH_V102_OK\s*$',l):
        tgt=i
if tgt is None: raise SystemExit('nao achei OK=1')
# o bne tem de pular o bloco: como o tst esta no inicio, o branch precisa ir
# para DEPOIS do move.b OK -> reorganizar: move.b OK antes? mais simples:
# trocar o padrao para bne logo apos o tst para um label no fim.
lines[tgt]= '        move.b  #1,GH_V102_OK\n.v102_gwfim:'
# agora o tst precisa de um bne.w .v102_gwfim na linha seguinte
for i,l in enumerate(lines):
    if 'painel ligado: snapshot nao serve' in l:
        lines.insert(i+1,'        bne.w   .v102_gwfim')
        break
open(A,'w').write('\n'.join(lines))
print('v6.1 aplicado')
