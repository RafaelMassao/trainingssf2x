#!/bin/bash
# V88 - gates de validacao do chip candidato (sequencial: um MAME por vez).
cd /home/ubuntu/work/ssf2x_analysis || exit 2
exec > /tmp/v88/val.log 2>&1
export LC_ALL=C
CH=/tmp/v88/key1.bin
echo "=== CHIP $CH ==="
python3 -c "import zlib,sys;print('CRC %08X'%(zlib.crc32(open(sys.argv[1],'rb').read())&0xffffffff))" $CH
echo; echo "######## FLICK ########"
bash tools/v83_flick_real.sh $CH 2>&1 | tail -25
echo; echo "######## BATERIA ########"
bash tools/qa_v47_battery.sh all $CH roms_v55gfx 88 2>&1 | tail -12
echo "--- pgrep mame: $(pgrep -c -f 'mame ssf2xjr1d')"
for k in st rp gh mf mc dk rec fk; do
  echo "--- $k88.log"; tail -6 reversal_impl/qa/v37/${k}88.log 2>/dev/null
done
echo; echo "######## FOTOS ########"
bash tools/v53_shot.sh $CH "roms_v55gfx;dependencia_HLE_SEM_SOM_NAO_GRAVAR" v88 "soco,forte,p2soco,p2chute,p2socofrente" 0 1 2>&1 | tail -4
bash tools/v53_shot.sh $CH "roms_v55gfx;dependencia_HLE_SEM_SOM_NAO_GRAVAR" v88j "soco,forte,p2soco,p2chute,p2socofrente" 1 1 2>&1 | tail -4
ls -l /home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/shots/ 2>/dev/null | tail -8
echo "FIM"
