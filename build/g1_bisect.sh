#!/bin/bash
# Bissect de campos do probe V102 v5: remove grupos de comparacao e mede fast.
set -u
A=/home/ubuntu/work/ssf2x_analysis
BK=$A/tools/v37_boxes.inc
G1=/tmp/inc_g1.inc
cd "$A" || exit 2

strip_fields(){ # $1=out chip, $2=lista offsets FP (decimais, espacos)
  local out="$1"; shift
  cp "$G1" "$BK" || exit 9
  python3 - "$BK" "$@" <<'PY'
import sys,re
p=sys.argv[1]; offs=[int(x) for x in sys.argv[2:]]
lines=open(p).read().split('\n')
out=[];i=0;rm=0
pat=re.compile(r'GH_V102_FP[12]\+(\d+)')
while i<len(lines):
    m=pat.search(lines[i])
    hit=m and int(m.group(1)) in offs and lines[i].lstrip().startswith('cmp')
    if hit and i+1<len(lines) and 'bne.w' in lines[i+1] and '.v102_normal' in lines[i+1]:
        # recua uma linha para pegar o move que alimenta o cmp
        j=i-1
        s=lines[j].lstrip()
        if s.startswith('move.') or s.startswith('tst'):
            del lines[j:i+2]; rm+=2; continue
        else:
            # campo COLL: o move vem 1 linha antes do cmp? nao, estrutura: move.l GH_V40_COLL,%d0 / cmp / bne
            del lines[i:i+2]; rm+=1; continue
    out.append(lines[i]); i+=1
open(p,'w').write('\n'.join(out))
sys.stderr.write('removidos %d pares\n'%rm)
PY
  bash tools/v100_build.sh "$out" 0 0 2 0 0 0 1 0 0 0 0 0 1 >/tmp/build_bis.log 2>&1 || { echo "BUILD FALHOU $out"; tail -20 /tmp/build_bis.log; cp "$G1" "$BK"; return 8; }
  cp "$G1" "$BK"
  grep -m1 "V100 FAST" /tmp/build_bis.log
}

for spec in "g1e:24 28 32 36" "g1f:16 20 40" "g1g:44"; do
  name="${spec%%:*}"; fields="${spec#*:}"
  chip="/tmp/chip_v102_${name}.bin"
  echo "=== $name campos=[$fields] ==="
  strip_fields "$chip" $fields || continue
  md5sum "$chip"
  V100_PS=1 V93_RODADAS=1 V93_FASES="0100" V93_STATS=1 bash tools/v93_med.sh "$chip" "$name" >"/tmp/med_${name}.log" 2>&1
  echo "--- med $name ---"
  grep -E "V100PS|MED=|TERMINEI" "/tmp/med_${name}.log" | tail -8
done
echo BISECT-FIM
