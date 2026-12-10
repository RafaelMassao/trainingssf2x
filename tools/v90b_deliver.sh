#!/bin/bash
# tools/v90b_deliver.sh — monta delivery/v90_rom10_hud_todos/ (ROM10 + LEIA-ME
# + CHECKSUM_MD5 + fotos por personagem + dumps de evidência).  Reproduzivel:
# o chip e sempre regenerado pelo fonte antes de copiar.
set -u
A=/home/ubuntu/work/ssf2x_analysis
D=$A/delivery/v90_rom10_hud_todos
E=$D/evidencia
cd "$A" || exit 2
mkdir -p "$E"
rm -f "$D"/*.10 "$D"/*.png "$D"/CHECKSUM_MD5.txt
rm -rf "$E"; mkdir -p "$E"

# 1) chip a partir do fonte (nada editado a mao)
bash tools/v88_build.sh v90 /tmp/chip_v90b.bin | tail -2
cp /tmp/chip_v90b.bin "$D/ssf2xjdi_training.10"

crc(){ python3 -c "import zlib,sys;print('%08X'%(zlib.crc32(open(sys.argv[1],'rb').read())&0xffffffff))" "$1"; }

# 2) fotos por personagem (zoom do painel, lidas glifo a glifo)
cp /tmp/v90b_v90b_boxer_zoom.png   "$D/PAINEL_BOXER_id10_V90.png"
cp /tmp/v90b_v90b_ryu_zoom.png     "$D/PAINEL_RYU_id0_V90.png"
cp /tmp/v90b_v90b_id3_zoom.png     "$D/PAINEL_GUILE_id3_V90.png"
cp /tmp/v90b_v90b_id4_zoom.png     "$D/PAINEL_KEN_id4_V90.png"
cp /tmp/v90b_v90b_zangief_zoom.png "$D/PAINEL_ZANGIEF_id6_V90.png"
cp /tmp/v90b_v90b_cammy_zoom.png   "$D/PAINEL_CAMMY_id12_V90.png"
# moldura inteira: rodada real com caixas + painel, e os gates foto a foto
cp /tmp/v90b_real.real_B_derruba.png   "$D/FOTO_V90_RODADA_REAL_CAIXAS_KO.png"
cp /tmp/v90b_real.real_E_round2.png    "$D/FOTO_V90_RODADA_REAL_DEPOIS_KO.png"
cp /tmp/v89_foto_v90b.png              "$D/FOTO_V90_GATE_HUDCHECK.png"
cp /tmp/v89_foto_v89c.png              "$D/FOTO_CONTROLE_V89_GATE_HUDCHECK.png"
cp /tmp/v90b_v90b_boxer.png            "$D/FOTO_V90_BOXER_MOLDURA.png"

# 3) dumps de evidencia
cp /tmp/v89_panel_v90b.txt  "$E/dump_painel_V90_gate.txt"
cp /tmp/v89_panel_v89c.txt  "$E/dump_painel_V89_controle_gate.txt"
cp /tmp/v90_panel_id10.txt  "$E/dump_painel_V90_ETAPA1_QUEBRADO_id10.txt"
cp /tmp/qdump_v90diag.txt   "$E/dump_qdump_V90_ETAPA1_QUEBRADO.txt"
for t in boxer ryu id3 id4 zangief cammy; do
  cp /tmp/v90b_v90b_$t.dump.txt "$E/qdump_$t.txt"
  cp /tmp/v90b_v90b_$t.r3.txt   "$E/ram_gh_v87_r3_$t.txt"
  cp /tmp/v90b_v90b_$t.snap.txt "$E/ram_chave_$t.txt"
  cp /tmp/v90b_v90b_$t.ator.txt "$E/ram_ator_$t.txt"
done
cp /tmp/v90b_real.real.dump.txt "$E/qdump_rodada_real.txt"
python3 tools/v89_hud_print.py /tmp/v89_panel_v90b.txt > "$E/painel_V90_em_glifos.txt" 2>/dev/null
python3 tools/v89_hud_print.py /tmp/v90_panel_id10.txt  > "$E/painel_V90_ETAPA1_quebrado_em_glifos.txt" 2>/dev/null
python3 tools/v89_hud_print.py /tmp/v90b_real.real.dump.txt > "$E/painel_rodada_real_em_glifos.txt" 2>/dev/null
python3 tools/v90b_med_table.py > "$E/MED_emparelhada_por_personagem.txt" 2>/dev/null
tail -30 /tmp/v90b_portas.log > "$E/gate_estrutural_e_flick.txt" 2>/dev/null
grep -hE "VIVO|maxstuck|resets|GHOST|MENU=1|FIM|PLOW|estado=" \
  reversal_impl/qa/v37/{st,rp,gh,mf,fk,p,mc,dk,med}90.log \
  reversal_impl/qa/v37/mrec-rec90.log > "$E/bateria90_lida.txt" 2>/dev/null

# 4) CHECKSUM_MD5.txt no mesmo formato da V89 (md5 + crc32 + size)
( cd "$D" && find . -type f ! -name CHECKSUM_MD5.txt | sed 's|^\./||' | sort ) | while read -r f; do
  printf '%s  %s  crc32=%s  size=%s\n' "$(md5sum "$D/$f" | cut -d' ' -f1)" "$f" \
    "$(crc "$D/$f")" "$(stat -c%s "$D/$f")"
done > "$D/CHECKSUM_MD5.txt"
echo "ROM10 CRC = $(crc "$D/ssf2xjdi_training.10")  tamanho = $(stat -c%s "$D/ssf2xjdi_training.10")"
echo "ARQUIVOS = $(find "$D" -type f | wc -l)"
