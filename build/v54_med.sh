#!/bin/bash
# tools/v51_med.sh - TABELA DE QUADROS (V49a vs atlas V51 vs "hook principal
# desligado") com a MESMA sonda calibrada (mame_v48_engine4.lua: duracao do
# pulo do P1 em quadros emulados), MESMO estagio, MESMO personagem (boxer=10),
# 600 quadros por fase, fases 00=nada 10=HUD 01=HITBOX 11=os dois.
#
# Cuidados aprendidos (nao voltar atras neles):
#  * SEM -noreadconfig: com ele o boot nunca chegava na luta.
#  * cd na qa_v20_tree: -rompath e relativo.
#  * chip de verdade em /tmp: sem pokear o payload em 0x380000 a sonda fica muda.
#  * roms_stock NAO e stock puro: o dump da placa ja tem 5 hooks proprios para o
#    slot 10 (ver V49_NOTAS_BANCADA.md secao 12).
#
# Uso: bash tools/v51_med.sh [tag ...]     tag = stock|v49a|v51gfx[#sufixo]
#      ex.: bash tools/v51_med.sh v49a#2 v49a#3 v51gfx#2 v51gfx#3 stock#2 stock#3
set -u
A=/home/ubuntu/work/ssf2x_analysis; Q=$A/qa_v20_tree; L=$A/reversal_impl/qa/v51med
mkdir -p "$L"
DEP=dependencia_HLE_SEM_SOM_NAO_GRAVAR
CHIP="${V51_CHIP:-/tmp/chip_v49a.bin}"
NF="${V51_NF:-600}"

med(){ local tag=$1 romp=$2
  # V93: cada execucao precisa de cfg/nvram ZERADOS.  Medido em
  # 2026-12-10: o MESMO chip byte a byte (063E2518) dava 40/41/42/42 com
  # tag herdada e 41/41/42/42 com tag nova -- o estado da placa (nvram +
  # cfg) desloca a fase 0000 em 1 MED e o rec em +8.  Sem zerar, a
  # comparacao candidato x controle nao vale nada.
  rm -rf "$Q/cfg$tag" "$Q/nvram$tag"
  mkdir -p "$Q/cfg$tag" "$Q/nvram$tag"
  ( cd "$Q" && env V37_CHIP="$CHIP" V38_TAG="$tag" V38_FASES="${V54_FASES:-00,10,01,11}" \
    V38_NF="$NF" V38_CHAR="${V51_CHAR:-10}" \
    timeout 1500 /usr/games/mame ssf2xjr1d -rompath "$romp;$DEP" \
    -cfg_directory "cfg$tag" -nvram_directory "nvram$tag" \
    -autoboot_script "$A/reversal_impl/mame_v48_engine4.lua" -autoboot_delay 0 \
    -nothrottle -video none -sound none -skip_gameinfo -seconds_to_run 1500 \
    </dev/null > "$L/$tag.mame.log" 2>&1 )
  echo "FEITO $tag $(date +%T) fases=$(grep -c 'RES ' $A/reversal_impl/qa/v37/$tag.log 2>/dev/null) $(grep -h 'RES ' $A/reversal_impl/qa/v37/$tag.log 2>/dev/null | sed 's/.*RES //' | tr '\n' ' ')"
}

RUN="${*:-stock v51gfx v49a}"
for t in $RUN; do
  base="${t%%#*}"; suf=""
  case "$t" in *\#*) suf="-${t#*#}" ;; esac
  tag="$base$suf"; tag="${tag//-/_}"
  case "$base" in
    stock)  med "$tag" roms_stock ;;
    v51gfx) med "$tag" roms_v51gfx ;;
    v49a)   med "$tag" roms_v45gfx ;;
    v55)    med "$tag" roms_v55gfx ;;
    v72)    med "$tag" roms_v72gfx ;;
    v73)    med "$tag" roms_v73gfx ;;
    *) echo "tag desconhecida: $t" ;;
  esac
done
echo V51MED_PRONTO
