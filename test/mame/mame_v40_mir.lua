-- Sonda V40-I (v82): custo (duração do pulo) + PRESENÇA das caixas quadro a quadro.
-- Uso: V37_CHIP=/tmp/chip_mirN.bin V38_TAG=v82mirN.  Mede 3 pulos com HUD+HITBOX
-- ligados e grava 24 snapshots seguidos; o analizador conta os pixels das nossas
-- canetas puras (vermelho 255,0,0 / verde 0,255,0 / azul 0,0,255).  Se um banco só
-- bastar, a contagem fica estavel; se o banco alternar, aparece 0,N,0,N (flicker).
local TAG = os.getenv('V38_TAG') or 'v82'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local CAM = os.getenv('V38_CAM') or (OUT .. TAG)
local CHIP = os.getenv('V37_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
local cpu = manager.machine.devices[':maincpu']
local scr = manager.machine.screens[':screen']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end
end
local fh = io.open(CHIP, 'rb'); local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
local function b(a) return prog:read_u8(a) end
local function w(a) return prog:read_u16(a) end
local ports = manager.machine.ioport.ports
local in2, in0 = ports[':IN2'], ports[':IN0']
local UP = in0.fields['P1 Up']
local HUD_ON, HIT_ON = 0xff7f06, 0xff7f37
local PY = 0xff8458
local JUMPS = { 150, 330, 510 }
local SHOT0, SHOTN = 620, 24
local frame, tfight, rel, n = 0, nil, {}, 0
local air, y0, shots = nil, 0, 0
local jumps = {}
emu.register_frame_done(function()
  frame = frame + 1
  for i = #rel, 1, -1 do if frame >= rel[i].at then rel[i].k:clear_value(); table.remove(rel, i) end end
  if frame == 1100 then in2.fields['Coin 1']:set_value(1) end
  if frame == 1104 then in2.fields['Coin 1']:clear_value() end
  if frame == 1120 then in2.fields['Coin 1']:set_value(1) end
  if frame == 1124 then in2.fields['Coin 1']:clear_value() end
  if frame == 1160 then in2.fields['1 Player Start']:set_value(1) end
  if frame == 1168 then in2.fields['1 Player Start']:clear_value() end
  if frame == 1240 then in2.fields['2 Players Start']:set_value(1) end
  if frame == 1248 then in2.fields['2 Players Start']:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10) end
  if w(0xff8008) == 0x0a and not tfight then
    tfight = frame; say(TAG .. ' LUTA ' .. tfight .. '\n')
  end
  if not tfight then return end
  n = n + 1
  if n == 60 then
    prog:write_u8(HUD_ON, 1); prog:write_u8(HIT_ON, 1)
    say(TAG .. ' POKE hud=1 hit=1\n')
  end
  for _, jf in ipairs(JUMPS) do
    if n == jf then
      UP:set_value(1); y0 = w(PY); air = 0
      rel[#rel + 1] = { k = UP, at = frame + 5 }
    end
  end
  if air then
    air = air + 1
    if air > 6 and w(PY) == y0 then jumps[#jumps + 1] = air; air = nil
    elseif air > 150 then jumps[#jumps + 1] = -air; air = nil end
  end
  if n >= SHOT0 and n < SHOT0 + SHOTN then
    shots = shots + 1
    scr:snapshot(string.format('%s/s%02d.png', CAM, shots))
  end
  if n == SHOT0 + SHOTN + 20 then
    say(string.format('%s RES pulo=[%s] PREV=%d PLOW=%d snapshots=%d\n',
        TAG, table.concat(jumps, ','), b(0xff7f19), w(0xff7fb8), shots))
    LOG:close(); manager.machine:exit()
  end
  if frame > 30000 then say(TAG .. ' TIMEOUT pulo=[' .. table.concat(jumps, ',') .. ']\n'); LOG:close(); manager.machine:exit() end
end)
say(TAG .. ' inicio\n')
