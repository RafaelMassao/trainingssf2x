#!/bin/bash
# tools/v82_ab.sh - teste pareado do guarda do painel (GH_V49_PG) na MESMA arvore,
# mesma ordem de fases, duas repeticoes para separar ruido de estado.
# Arvore usada: qa_v20_tree/roms_v55gfx (gate de CRC impresso no cabecalho).
A=/home/ubuntu/work/ssf2x_analysis
cd "$A" || exit 2
T=qa_v20_tree/roms_v55gfx
crc() { python3 -c "import zlib,sys;print('%08X'%(zlib.crc32(open(sys.argv[1],'rb').read())&0xffffffff))" "$1"; }
echo "GATE arvore: $(for f in sfx.21m sfx.23m sfx.25m sfx.27m ssf2xjr1d.zip; do printf '%s ' $(crc $T/$f); done)"
echo "GATE chips : v49a(PG=1)=$(crc /tmp/chip_v49a.bin) blk1(PG=0)=$(crc /tmp/chip_blk1.bin)"
echo "esperado   : B2146802 0C755DA1 2E40BD33 F51C5F19 645F880B / 881EF4A0 D5AF5DF5"
for rep in 1 2; do
  for chip in v49a blk1; do
    out=$(V51_CHIP=/tmp/chip_$chip.bin V54_FASES="0000,0100,1100" timeout 900 bash tools/v54_med.sh "v55#ab${rep}_$chip" 2>&1 | grep -oE 'FEITO .*' | tail -1)
    echo "rep$rep $chip: $out"
  done
done
echo V82AB_FIM
