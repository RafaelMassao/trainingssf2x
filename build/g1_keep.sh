#!/bin/bash
# Bissect por KEEP: mantem no probe V102 v5 somente os campos listados (offsets FP).
# Uso: V102_KEEP="12 8 44 0 4" bash tools/g1_keep.sh g1h
set -u
A=/home/ubuntu/work/ssf2x_analysis
BK=$A/tools/v37_boxes.inc
G1=/tmp/inc_g1.inc
cd "$A" || exit 2
KEEP=${V102_KEEP:-}
[ -n "$KEEP" ] || { echo "defina V102_KEEP"; exit 2; }

build_keep(){
  local name="$1"
  cp "$G1" "$BK" || exit 9
  python3 - "$BK" $KEEP <<'PY'
import sys,re
p=sys.argv[1]; keep=set(int(x) for x in sys.argv[2:])
lines=open(p).read().split('\n')
pat=re.compile(r'GH_V102_FP[12](?:\+(\d+))?(?=,|\s)')
i=0; rm=[]
while i<len(lines):
    m=pat.search(lines[i])
    if m and lines[i].lstrip().startswith('cmp'):
        off=int(m.group(1) or 0)
        if off not in keep:
            j=i
            # recua SOMENTE sobre linhas que escrevem em %d0 (o alimento do cmp)
            while j>0 and re.match(r'move\.[wlb]\s+\S+,%d0\s*$', lines[j-1].lstrip()):
                j-=1
            k=i
            if i+1<len(lines) and 'bne' in lines[i+1]:
                k=i+1
            del lines[j:k+1]
            rm.append(off); continue
    i+=1
open(p,'w').write('\n'.join(lines))
sys.stderr.write('removidos: %s\n'%sorted(set(rm)))
PY
  bash tools/v100_build.sh "/tmp/chip_v102_${name}.bin" 0 0 2 0 0 0 1 0 0 0 0 0 1 >/tmp/build_${name}.log 2>&1 || { echo "BUILD FALHOU $name"; tail -15 /tmp/build_${name}.log; cp "$G1" "$BK"; return 8; }
  cp "$G1" "$BK"
  grep -m1 "V100 FAST" /tmp/build_${name}.log
  grep -m1 "GATE" /tmp/build_${name}.log
}

for name in "$@"; do
  echo "=== $name KEEP=[$KEEP] ==="
  build_keep "$name" || continue
  V100_PS=1 V93_RODADAS=1 V93_FASES="0100" V93_STATS=1 bash tools/v93_med.sh "/tmp/chip_v102_${name}.bin" "$name" >/dev/null 2>&1
  grep -oE "fast=[0-9]+|MED=[0-9]+" /tmp/v93_med.log | tail -3
done
echo KEEP-FIM
