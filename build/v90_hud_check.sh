#!/bin/bash
# tools/v90_hud_check.sh - GATE ESTRUTURAL DO PAINEL POR PERSONAGEM (V90)
#
# Roda o chip com um personagem forcado (V51_CHAR), despeja a fila de objetos e
# confere GLIFO A GLIFO contra o golden gerado das mesmas tabelas que entraram
# no chip (tools/v90_hud_chars.inc <- tools/v90_hud_chars.py).
#
# Uso:
#   bash tools/v90_hud_check.sh <chip> <id> [sufixo]
#   bash tools/v90_hud_check.sh --cmp <dump> <id>      # so compara
#
# Saida: "VEREDITO: OK" ou a lista de celulas divergentes.
# Evidencia: reversal_impl/qa/v90/painel_id<id>.txt e foto_id<id>.png.
set -u
A=/home/ubuntu/work/ssf2x_analysis
ROMP="roms_v55gfx;dependencia_HLE_SEM_SOM_NAO_GRAVAR"
mkdir -p "$A/reversal_impl/qa/v90"
cd "$A" || exit 2

if [ "${1:-}" = "--cmp" ]; then
  python3 tools/v90_hud_expect.py "$3" --dump "$2"; exit $?
fi

CHIP="${1:?uso: v90_hud_check.sh <chip> <id> | --cmp dump id}"
ID="${2:?falta o id do personagem}"
SUF="${3:-id$ID}"
DUMP=/tmp/v90_panel_$SUF.txt

bash tools/jogo.sh parar >/dev/null 2>&1; sleep 2
for p in $(pgrep -f "Xvfb :83"); do kill -9 "$p" 2>/dev/null; done
rm -f /tmp/.X83-lock /tmp/.X11-unix/X83 /tmp/ssf2x_fight.flag /tmp/ssf2x.key \
      /tmp/qdump_p${SUF}_*.txt "$DUMP"
cd "$A/qa_v20_tree" || exit 1
V51_CHAR="$ID" V51_ROMPATH="$ROMP" V51_CHIP="$CHIP" V51_SPEED=300 nohup bash \
  "$A/tools/jogo.sh" start 400 1 0 > "/tmp/v90_hudcheck_$SUF.log" 2>&1 &
cd "$A" || exit 1
for i in $(seq 1 90); do [ -f /tmp/ssf2x_fight.flag ] && break; sleep 2; done
if [ ! -f /tmp/ssf2x_fight.flag ]; then echo "FALHA: nao entrou em luta ($SUF)"; exit 2; fi
echo "luta ok ($SUF) id=$ID"
for k in 1 2 3; do
  printf 'qdump p%s_%d\n' "$SUF" "$k" > /tmp/ssf2x.key
  sleep 3
done
cat /tmp/qdump_p${SUF}_1.txt /tmp/qdump_p${SUF}_2.txt /tmp/qdump_p${SUF}_3.txt > "$DUMP" 2>/dev/null
[ -s "$DUMP" ] || { echo "FALHA: sem qdump"; exit 3; }
bash tools/jogo.sh foto >/dev/null 2>&1
FOTO=$(ls -t "$A/reversal_impl/qa/v37/jogo/foto_"*.png 2>/dev/null | head -1)
[ -n "$FOTO" ] && cp "$FOTO" "/tmp/v90_foto_$SUF.png" && echo "foto=/tmp/v90_foto_$SUF.png"
grep -E "id1=|estado=" /tmp/ssf2x.state | tail -1 > "/tmp/v90_estado_$SUF.txt" 2>/dev/null
bash tools/jogo.sh parar >/dev/null 2>&1
cp "$DUMP" "$A/reversal_impl/qa/v90/painel_$SUF.txt" 2>/dev/null
[ -f "/tmp/v90_foto_$SUF.png" ] && cp "/tmp/v90_foto_$SUF.png" "$A/reversal_impl/qa/v90/foto_$SUF.png"
echo "dump=$DUMP"
python3 tools/v90_hud_expect.py "$ID" --dump "$DUMP"
