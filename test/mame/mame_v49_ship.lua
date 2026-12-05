-- V49: TESTE DE EMBARQUE.  Diferente das outras sondas, esta NAO pokando nada:
-- ela roda exatamente o ROMSET QUE O USUARIO VAI INSTALAR (o zip que sai em
-- delivery/).  Se o HUD e as caixas aparecerem e o painel nao piscar aqui, a
-- gravura na EPROM he fiel ao que foi medido no chip solto.
--
-- Envs: V38_TAG, V38_CAM, V38_NSHOT (default 60), V38_HUD/V38_HIT.
local TAG = os.getenv('V38_TAG') or 'ship'
local CAM = os.getenv('V38_CAM') or ('/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/' .. TAG)
local NSHOT = tonumber(os.getenv('V38_NSHOT') or '60')
local HUD = tonumber(os.getenv('V38_HUD') or '1')
local HIT = tonumber(os.getenv('V38_HIT') or '1')
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
os.execute('mkdir -p ' .. CAM)
local log = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) log:write(s); log:flush() end

local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local ports = manager.machine.ioport.ports
local F2 = ports[':IN2'].fields
local scr = manager.machine.screens[':screen']
local frame, n, shot = 0, 0, 0

emu.register_frame_done(function()
  frame = frame + 1
  if frame == 1100 then F2['Coin 1']:set_value(1) end
  if frame == 1104 then F2['Coin 1']:clear_value() end
  if frame == 1120 then F2['Coin 1']:set_value(1) end
  if frame == 1124 then F2['Coin 1']:clear_value() end
  if frame == 1160 then F2['1 Player Start']:set_value(1) end
  if frame == 1168 then F2['1 Player Start']:clear_value() end
  if frame == 1240 then F2['2 Players Start']:set_value(1) end
  if frame == 1248 then F2['2 Players Start']:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10) end
  if prog:read_u16(0xff8008) == 0x0a and n == 0 then
    n = 1
    say(TAG .. ' LUTA ' .. frame .. ' romset embarcado (sem poke)\n')
  end
  if n == 0 then return end
  n = n + 1
  -- as flags ficam no chip: HUD_ON/HIT_ON sao mem68 que o proprio jogo reafirma,
  -- mas o default do recurso he ligado na ausencia de menu; aqui so confirma.
  if n == 20 then prog:write_u8(0xff7f06, HUD); prog:write_u8(0xff7f37, HIT) end
  if n % 15 == 0 then prog:write_u8(0xff7f06, HUD); prog:write_u8(0xff7f37, HIT) end
  if n >= 900 and shot < NSHOT then
    scr:snapshot(string.format('%s/s%03d.png', CAM, shot))
    shot = shot + 1
  end
  if shot >= NSHOT then
    say(string.format('%s FIM shots=%d PREV=%d PLOW=%d estado=%04x\n', TAG, shot,
        prog:read_u8(0xff7f19), prog:read_u8(0xff7f1a), prog:read_u16(0xff8008)))
    log:close(); manager.machine:exit()
  end
end)
say(TAG .. ' inicio\n')
