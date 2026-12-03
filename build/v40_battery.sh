#!/bin/bash
# Bateria V40n: (1) captura quadros consecutivos com HUD+HITBOX em luta movida
# (s6 vs chip da outra IA) para medir FLICKER pixel a pixel; (2) mede BLK=2 e
# BLK=4, que e o unico caminho honesto para derrubar o custo (menos registros
# por quadro em vez de pular quadro).
set -u
cd /home/ubuntu/work/ssf2x_analysis
Q=qa_v20_tree
L=reversal_impl/qa/v37
mkdir -p $L

echo "### builds BLK"
bash tools/v40_build.sh 0 /tmp/chip_b2.bin 2 0 0 0 >/tmp/b_b2.log 2>&1
bash tools/v40_build.sh 0 /tmp/chip_b4.bin 4 0 0 0 >/tmp/b_b4.log 2>&1
python3 - <<'PY'
import zlib,os
for f in ['/tmp/chip_b2.bin','/tmp/chip_b4.bin']:
    if os.path.exists(f):
        d=open(f,'rb').read()
        print(f, len(d), format(zlib.crc32(d)&0xffffffff,'08X'), 'mtime', int(os.path.getmtime(f)))
    else:
        print(f, 'AUSENTE')
PY

run_stamp () { # $1=chip $2=tag
  cd /home/ubuntu/work/ssf2x_analysis/$Q
  export V37_CHIP=$1 V38_TAG=$2 V38_CAM=$L/fl_$2 V38_STEP=1 V38_END=92 V38_HUD=1
  mkdir -p $L/fl_$2
  timeout 500 /usr/games/mame ssf2xjr1d -rompath "roms;dependencia_HLE_SEM_SOM_NAO_GRAVAR" \
    -cfg_directory st$2 -nvram_directory nvramst$2 \
    -autoboot_script ../reversal_impl/mame_v40_stamp.lua -autoboot_delay 0 \
    -nothrottle -video none -sound none -skip_gameinfo -seconds_to_run 480 </dev/null \
    > $L/st-$2.log 2>&1
  echo "STAMP $2 pronto"
}

run_med () { # $1=chip $2=tag
  cd /home/ubuntu/work/ssf2x_analysis/$Q
  export V37_CHIP=$1 V38_TAG=$2 V38_FASES="00,10,01,11,00,10,01,11" V38_NF=600 V38_CHAR=10
  timeout 700 /usr/games/mame ssf2xjr1d -rompath "roms;dependencia_HLE_SEM_SOM_NAO_GRAVAR" \
    -cfg_directory md$2 -nvram_directory nvrammd$2 \
    -autoboot_script ../reversal_impl/mame_v40_engine3.lua -autoboot_delay 0 \
    -nothrottle -video none -sound none -skip_gameinfo -seconds_to_run 690 </dev/null \
    > $L/md-$2.log 2>&1
  echo "MED $2 pronto"
}

run_stamp /tmp/chip_s6.bin s6 &
run_stamp /tmp/chip_x.bin  ix &
wait
run_med /tmp/chip_b2.bin b2 &
run_med /tmp/chip_b4.bin b4 &
run_med /tmp/chip_s6.bin s6r &
wait
echo "### BATERIA FEITA"
