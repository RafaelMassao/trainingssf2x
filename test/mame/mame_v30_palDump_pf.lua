-- Sonda "PF" (V30) - dump das 32 linhas de paleta de OBJETO durante uma luta viva.
-- Objetivo: descobrir que (linha, caneta) o proprio jogo ja pintar com as cores da
-- rampa do POF (verde -> lima -> amarelo -> âmbar -> laranja -> vermelho), porque
-- escrevemos na paleta ANTES do jogo regravar (medido: nossa escrita nao aparece).
-- Tambem registra o conteudo duas vezes (t=150 e t=300) para ver estabilidade.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v30/'
local TAG = 'pf'
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end
end
local fh = io.open(CHIP, 'rb')
local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, (raw:byte(i + 1) * 256 + raw:byte(i))) end
say('PF chip recarregado\n')

local frame, tf = 0, nil
local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local in0 = ports[':IN0']
local function pk(n, d)
  local f = in0.fields[n]
  if f then if d then f:set_value(1) else f:clear_value() end end
end

local function dump(rotulo)
  say('PF DUMP ' .. rotulo .. '\n')
  for l = 0, 31 do
    local w = {}
    for p = 0, 15 do
      w[#w + 1] = string.format('%04X', prog:read_u16(0x900000 + l * 32 + p * 2))
    end
    say(string.format('%02X ' .. table.concat(w, ' ') .. '\n', l))
  end
  -- algumas linhas de layer (32..80) para referencia
  say('PF FIMDUMP ' .. rotulo .. '\n')
end

emu.register_frame_done(function()
  frame = frame + 1
  if frame == 1100 then coin:set_value(1) end
  if frame == 1104 then coin:clear_value() end
  if frame == 1120 then coin:set_value(1) end
  if frame == 1124 then coin:clear_value() end
  if frame == 1160 then s1:set_value(1) end
  if frame == 1168 then s1:clear_value() end
  if frame == 1240 then s2:set_value(1) end
  if frame == 1248 then s2:clear_value() end
  if frame == 1250 then
    prog:write_u8(0xff87df, 0x0a); prog:write_u8(0xff8bdf, 0x0a)
  end
  if prog:read_u16(0xff8008) == 0x0a and not tf then
    tf = frame
    prog:write_u8(0xff7f04, 0)
    prog:write_u8(0xff7f06, 1)
    say('PF LUTA ' .. tf .. '\n')
  end
  if not tf then return end
  local t = frame - tf
  -- socar o boneco para a cena ficar normal de luta
  if t % 40 == 5 then pk('P1 Button 1', true) end
  if t % 40 == 9 then pk('P1 Button 1', false) end
  if t == 150 then dump('T150') end
  if t == 300 then dump('T300') end
  if t == 300 then manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-t300.png') end
  if t == 320 then say('PF FIM\n'); LOG:close(); manager.machine:exit() end
  if frame > 20000 then say('PF TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say('PF inicio\n')
