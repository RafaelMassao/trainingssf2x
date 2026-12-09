#!/bin/bash
# tools/v89_hud_check.sh - GATE DO PAINEL DO HUD (V89)
#
# O que ele prova: que os REGISTROS DA FILA DE OBJETOS que formam o painel do
# modo de treino sao os mesmos do caminho correto (V83/V86, azulejos digrafos
# assados).  Foto nao serve de oráculo: o painel e translucido e o fundo do
# palco entra na faixa medida (docs/V89_HUD_REGRESSAO.md secao 3).
#
# Uso:
#   bash tools/v89_hud_check.sh <chip> [sufixo]        # roda o chip e confere
#   bash tools/v89_hud_check.sh --dump <arquivo_qdump> <sufixo>   # so grava o golden
#   bash tools/v89_hud_check.sh --cmp <a.txt> <b.txt>   # compara dois dumps
#
# Saida: "VEREDITO: OK" ou a lista dos registros divergentes.
#
# O golden mora em reversal_impl/qa/v89/painel_golden.txt (dump do controle
# V86 255D11D3, HUD ligado, caixas desligadas, P1 Boxer).
set -u
A=/home/ubuntu/work/ssf2x_analysis
GOLD=$A/reversal_impl/qa/v89/painel_golden.txt
ROMP="roms_v55gfx;dependencia_HLE_SEM_SOM_NAO_GRAVAR"
mkdir -p "$A/reversal_impl/qa/v89"
cd "$A" || exit 2

# ---------------------------------------------------------------- comparador
cmp_dumps(){  # $1=candidato $2=golden
python3 - "$1" "$2" <<'PY'
import sys
def parse(p):
    bank=None; out={}
    for L in open(p):
        L=L.strip()
        if not L: continue
        if L.startswith('#'):
            bank=L.split()[-1]; out.setdefault(bank, []); continue
        f=L.split()
        if len(f)==5: out[bank].append(tuple(f))
    return out
def panel(recs):
    """registros da faixa do painel: y nas tres linhas de texto/underlay e
    code com bit de banco ou glifo da nossa fonte (>= 0x8000).  Devolve o
    multiset (x,y,code,attr)."""
    rows={0x038,0x040,0x048,0x04c,0x050,0x058,0x060}
    out=[]
    for (i,x,y,c,col) in recs:
        Y=int(y,16); C=int(c,16); A=int(col,16)
        if (Y & 0x0fff) not in rows: continue   # rotulos assados usam y|0x2000
        if C < 0x8000: continue                 # so azulejos da nossa fonte
        if (A & 0x00ff) not in (0x02, 0x09): continue  # pennote do painel
        out.append(('%04x' % (int(x,16) & 0x1fff), '%04x' % (Y & 0x0fff), c, '%04x' % (A & 0xf0ff)))
    return sorted(out)
def panel_all(d):
    """uniao dos dois bancos: a CPU escreve um e a VBLANK exibe o outro, entao
    um despejo pega o painel montado em um dos dois (conferido na bancada:
    /tmp/qdump_qCTL.txt tinha o painel em 708000 e /tmp/qdump_qCTL_b.txt em
    700000)."""
    rows={0x038,0x040,0x048,0x04c,0x050,0x058,0x060}
    letters=[]; di=[]
    for bank,recs in d.items():
        for (i,x,y,c,col) in recs:
            Y=int(y,16); C=int(c,16); A=int(col,16)
            if (Y & 0x0fff) not in rows: continue
            if (A & 0x00ff) not in (0x02, 0x09): continue
            xx=int(x,16) & 0x1ff
            if 0x8041 <= C <= 0x805a:
                letters.append(('%04x'%(xx), '%04x'%(Y & 0x0fff), c))
            elif 0xc000 <= C <= 0xcfff and 0x58 <= xx <= 0x1b0:
                di.append(('%04x'%(xx), '%04x'%(Y & 0x0fff), c))
    return sorted(set(letters)), sorted(set(di))
A=panel_all(parse(sys.argv[1]))
B=panel_all(parse(sys.argv[2]))
print('candidato: letrasASCII=%d  digrafosAssados=%d' % (len(A[0]), len(A[1])))
print('golden   : letrasASCII=%d  digrafosAssados=%d' % (len(B[0]), len(B[1])))
print('digrafos do candidato:', ' '.join(c for (_,_,c) in A[1]))
ruim = len(A[0]) >= 6 or len(A[1]) < len(B[1]) - 1
if ruim:
    print('VEREDITO: REPROVADO — painel nao esta no caminho assado (Boxer):')
    if len(A[0]) >= 6:
        print('  * %d registros de LETRA ASCII solta (0x8041..0x805a) nas linhas do painel'
              ' (assinatura do entrelacamento V87/V88)' % len(A[0]))
    if len(A[1]) < len(B[1]) - 1:
        print('  * só %d registros de digrafo assado, golden tem %d' % (len(A[1]), len(B[1])))
    sys.exit(1)
print('VEREDITO: OK')
PY
}

# ------------------------------------------------------------------- modos
if [ "${1:-}" = "--cmp" ]; then
  cmp_dumps "$2" "$3"; exit $?
fi
if [ "${1:-}" = "--dump" ]; then
  cp "$2" "$GOLD"; echo "golden gravado em $GOLD ($(wc -l <"$GOLD") linhas)"; exit 0
fi

CHIP="${1:?uso: v89_hud_check.sh <chip> [sufixo] | --cmp a b | --dump f}"
SUF="${2:-chk}"
DUMP=/tmp/v89_panel_$SUF.txt

bash tools/jogo.sh parar >/dev/null 2>&1; sleep 2
for p in $(pgrep -f "Xvfb :83"); do kill -9 "$p" 2>/dev/null; done
rm -f /tmp/.X83-lock /tmp/.X11-unix/X83 /tmp/ssf2x_fight.flag /tmp/ssf2x.key "$DUMP"
cd "$A/qa_v20_tree" || exit 1
V51_ROMPATH="$ROMP" V51_CHIP="$CHIP" V51_SPEED=300 nohup bash \
  "$A/tools/jogo.sh" start 400 1 0 > "/tmp/v89_hudcheck_$SUF.log" 2>&1 &
cd "$A" || exit 1
for i in $(seq 1 90); do [ -f /tmp/ssf2x_fight.flag ] && break; sleep 2; done
if [ ! -f /tmp/ssf2x_fight.flag ]; then echo "FALHA: nao entrou em luta ($SUF)"; exit 2; fi
echo "luta ok ($SUF)"
# tres despejos: um unico frame pode ser pego no meio da reemissao (o painel e
# desenhado so quando a chave muda, entao ha quadros sem rotulo na fila).  A
# uniao dos tres e estavel.
for k in 1 2 3; do
  printf 'qdump p%s_%d\n' "$SUF" "$k" > /tmp/ssf2x.key
  sleep 3
done
cat /tmp/qdump_p${SUF}_1.txt /tmp/qdump_p${SUF}_2.txt /tmp/qdump_p${SUF}_3.txt > "$DUMP" 2>/dev/null
[ -s "$DUMP" ] || { echo "FALHA: sem qdump"; exit 3; }
bash tools/jogo.sh foto >/dev/null 2>&1
FOTO=$(ls -t "$A/reversal_impl/qa/v37/jogo/foto_"*.png 2>/dev/null | head -1)
[ -n "$FOTO" ] && cp "$FOTO" "/tmp/v89_foto_$SUF.png" && echo "foto=/tmp/v89_foto_$SUF.png"
bash tools/jogo.sh parar >/dev/null 2>&1
echo "dump=$DUMP"
[ -f "$GOLD" ] || { echo "sem golden em $GOLD (gere com --dump a partir do controle)"; exit 4; }
cmp_dumps "$DUMP" "$GOLD"
