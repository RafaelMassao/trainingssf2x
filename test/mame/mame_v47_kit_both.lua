-- V40q: mede FLICKER de verdade.  Luta 2P Boxer vs Boxer, HUD ligado, HITBOX
-- desligada, P1 parado (conteudo do painel deve ser estatico).  Tira snapshot de
-- 140 quadros CONSECUTIVOS e o cinto python compara cada par dentro do retangulo
-- do painel (x 0..270, y 20..110) e fora dele.
local OUT = os.getenv('V38_OUT') or '/tmp/kit47/logs/'
local TAG = os.getenv('V38_TAG') or 'kit47'
local CHIP = os.getenv('V37_CHIP') or '/tmp/chip_q2.bin'
local CAM = os.getenv('V38_CAM') or (OUT .. TAG)
os.execute('mkdir -p ' .. CAM)
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v); if opcodes then opcodes:write_direct_u16(a, v) end
end
-- (sem injecao: prova o pacote entregue, ROM10 vem do proprio zip)
say(TAG .. ' chip ' .. CHIP .. '\n')
local ports = manager.machine.ioport.ports
local F0, F2 = ports[':IN0'].fields, ports[':IN2'].fields
local scr = manager.machine.screens[':screen']
local HUD_ON, HIT_ON = 0xff7f06, 0xff7f37
local NOST = tonumber(os.getenv('V38_NOST') or '0')
local STATE = 0xff8008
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
  if prog:read_u16(STATE) == 0x0a and n == 0 then
    n = 1
    prog:write_u8(HUD_ON, 1); prog:write_u8(HIT_ON, 1); prog:write_u8(0xff7f3e, NOST)
    say(TAG .. ' LUTA ' .. frame .. '\n')
  end
  if n == 0 then return end
  prog:write_u8(HIT_ON, 1)
  n = n + 1
  -- deixa assentar 900 quadros (round inteiro) e dispara a rajada
  if n >= 900 and n < 960 then
    scr:snapshot(string.format('%s/s%03d.png', CAM, shot))
    shot = shot + 1
  end
  if n == 960 then
    say(TAG .. ' FIM shots=' .. shot .. ' HUD=' .. prog:read_u8(HUD_ON) ..
        ' HIT=' .. prog:read_u8(HIT_ON) .. ' estado=' ..
        string.format('%04x', prog:read_u16(STATE)) ..
        ' PREV=' .. prog:read_u8(0xff7f19) ..
        ' PLOW=' .. prog:read_u16(0xff7fb8) .. '\n')
    LOG:close(); manager.machine:exit()
  end
end)
say(TAG .. ' inicio\n')
