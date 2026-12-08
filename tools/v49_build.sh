#!/bin/bash
# tools/v49_build.sh <MIR> <saida> [BLK] [TAIL] [PG9] [ODD] [LEAN] [FONTC]
# Build de variante da V49 com RESTAURACAO GARANTIDA: a tentativa da V49 com
# GH_V40_PG=1 quebrou no link e deixou a entrega com a ROM10 errada, porque o
# tools/v40_build.sh usa `set -e` e sai antes do restore.  Aqui o restore roda
# em trap EXIT/ERR, entao falha de assembly nao contamina delivery/.
set -u
A=/home/ubuntu/work/ssf2x_analysis
# Os knobs GH_V49_* moram no PATCH 49 do catalog (o corpo mestre he o
# v9_shadow + os patches do proprio catalog), entao e la que se mexe.
SRC=$A/tools/build_training_avalaunch_v11_catalog.py
DEL=$A/delivery/avalaunch_v11_reversal_pilot
BK=$A/tools/v37_boxes.inc
HUD=$A/tools/v21_hud_stun.inc
MIR=$1; OUT=$2; BLK=${3:-}; TL=${4:-}; PG9=${5:-}; OD=${6:-}; LN=${7:-}; FNT=${8:-}

cp "$BK" /tmp/v49_boxes.keep.inc
cp "$HUD" /tmp/v49_hud.keep.inc
cp "$SRC" /tmp/v49_master.keep.s
rm -rf /tmp/delivery_v49_backup; cp -a "$DEL" /tmp/delivery_v49_backup

restaura(){
  cp /tmp/v49_boxes.keep.inc "$BK"
  cp /tmp/v49_hud.keep.inc "$HUD"
  cp /tmp/v49_master.keep.s "$SRC"
  rm -rf "$DEL"; cp -a /tmp/delivery_v49_backup/. "$DEL"
}
trap restaura EXIT

knob(){ # arquivo simbolo valor
  local f=$1 k=$2 v=$3
  # sem ancora de inicio de linha: no catalog o .equ mora dentro de uma string Python
  sed -Ei "s/(\.equ[[:space:]]+$k,[[:space:]]+)[0-9]+/\1$v/" "$f"
  grep -Eq "\.equ[[:space:]]+$k,[[:space:]]+$v([[:space:]]|[^0-9]|$)" "$f" \
    || { echo "ERRO: sed nao aplicou $k=$v em $f"; exit 9; }
  grep -n "$k," "$f" | head -2
}

cd "$A" || exit 2
knob tools/v37_boxes.inc GH_V40_MIR "$MIR"
knob tools/v21_hud_stun.inc GH_V40_MIR "$MIR"
[ -n "$BLK" ] && knob tools/v37_boxes.inc GH_V40_BLK "$BLK"
[ -n "$OD" ]  && knob tools/v37_boxes.inc GH_V40_ODD "$OD"
[ -n "$LN" ]  && knob tools/v37_boxes.inc GH_V40_LEAN "$LN"
[ -n "$TL" ]  && knob "$SRC" GH_V49_TAIL "$TL"
[ -n "$PG9" ] && knob "$SRC" GH_V49_PG "$PG9"
[ -n "$FNT" ] && knob "$SRC" GH_V49_FONTC "$FNT"

set -e -o pipefail
python3 tools/build_training_avalaunch_v11_catalog.py | tail -5 || {
  echo "ERRO: build falhou; $OUT NAO foi gerado"; exit 8; }
cp "$DEL/ssf2xjdi_training.10" "$OUT"
echo -n "chip $(basename "$OUT") CRC32="
crc32 "$OUT" 2>/dev/null || python3 -c "import zlib,sys;print('%08X'%(zlib.crc32(open(sys.argv[1],'rb').read())&0xffffffff))" "$OUT"
