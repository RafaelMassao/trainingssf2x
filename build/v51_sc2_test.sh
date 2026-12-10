#!/bin/bash
# tools/v51_sc2_test.sh -- prova o painel na camada SC2 com o JOGO RODANDO DE
# VERDADE (janela + x11grab), sem tocar em ROM nenhuma: o spike mora em
# reversal_impl/mame_v51_play.lua (comandos sc2probe / sc2 / sc2off).
#
# Regra que quebrou a primeira versao: NAO esperar por linha de log (o arquivo
# e compartilhado com a corrida anterior e da falso-positivo).  Aqui se espera o
# FLAG novo /tmp/ssf2x_ready.flag, que o Lua grava 30 quadros depois de ver
# estado=0x0a de verdade.
#
# Fotos: 0 antes, 1 logo apos pintar, 2 +15 s (o jogo reescreve a camada?),
# 3 depois de andar com P1 (a camada rola com a camera?), 4 apos sc2off.
set -u
A=/home/ubuntu/work/ssf2x_analysis
D=$A/reversal_impl/qa/v37/sc2
X=${DISPLAY_SHOT:-:83}
mkdir -p "$D"; rm -f "$D"/*.png "$D"/crop/*.png
cd "$A" || exit 1
bash tools/jogo.sh parar >/dev/null 2>&1
sleep 1
pgrep -f "mame ssf2xjr1d" >/dev/null && { echo "ainda tem mame vivo"; exit 3; }
( V51_SPEED=${SPD:-300} bash tools/jogo.sh start ${SEG:-180} 0 0 >/tmp/jogo_spike.log 2>&1 & )
: > /tmp/sc2test.log
for i in $(seq 1 150); do
  [ -f /tmp/ssf2x_ready.flag ] && { echo "LUTA pronta em ${i}s" >> /tmp/sc2test.log; break; }
  sleep 1
done
[ -f /tmp/ssf2x_ready.flag ] || echo "AVISO: sem luta; segue" >> /tmp/sc2test.log
cat /tmp/ssf2x.state >> /tmp/sc2test.log 2>/dev/null
shot(){ ffmpeg -loglevel error -f x11grab -video_size 1024x768 -i $X -frames:v 1 -y "$D/$1.png"; }
shot 0_antes
printf 'regs\nsc2probe\n' > /tmp/ssf2x.key; sleep 4
printf '%s\n' "${CMD:-sweep}" > /tmp/ssf2x.key; sleep 3
printf 'sc2probe\n'        > /tmp/ssf2x.key; sleep 3
shot 1_depois
sleep 15; shot 2_persiste
printf 'frente 120\n' > /tmp/ssf2x.key; sleep 6
shot 3_andou
printf 'sc2off\n' > /tmp/ssf2x.key; sleep 3
shot 4_limpo
bash tools/jogo.sh parar >/dev/null 2>&1
echo "== LINHAS DO LUA ==" >> /tmp/sc2test.log
grep -a "V51_PLAY" /tmp/mamejogo.log >> /tmp/sc2test.log 2>&1
echo "== ERROS LUA = $(grep -ac 'LUA ERROR' /tmp/mamejogo.log 2>/dev/null) ==" >> /tmp/sc2test.log
python3 tools/v51_crop.py "$D" >/dev/null 2>&1
echo "fotos em $D/crop"; cat /tmp/sc2test.log
