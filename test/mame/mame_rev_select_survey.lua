-- Levantamento: nº de toques em P2-Direita -> personagem do P2 na luta.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local CHIP = ROOT .. 'delivery/avalaunch_v9_shadow_UNTESTED/ssf2xjdi_training.10'
local PRESSES = tonumber(os.getenv('REV_PRESSES') or '0')
local cpu = manager.machine.devices[':maincpu']
local p, o = cpu.spaces['program'], cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if o then o:write_direct_u16(a, v) end end
local raw = assert(io.open(CHIP, 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local c1, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local d1, d2, p2r = in0.fields['P1 Button 1'], in0.fields['P2 Button 1'], in0.fields['P2 Right']
local frame, releases = 0, {}
local function pulse(k, n) k:set_value(1); releases[#releases + 1] = { k = k, at = frame + (n or 3) } end
local sent, fight = 0, nil
emu.register_frame_done(function()
  frame = frame + 1
  for i = #releases, 1, -1 do if frame >= releases[i].at then releases[i].k:clear_value(); table.remove(releases, i) end end
  if frame == 1100 or frame == 1120 then pulse(c1, 6) end
  if frame == 1160 then pulse(s1, 6) end
  if frame == 1280 or frame == 1340 then pulse(s2, 6) end
  if frame >= 1400 and sent < PRESSES and frame % 10 == 0 then pulse(p2r, 4); sent = sent + 1 end
  if frame == 1400 + PRESSES * 10 + 60 then pulse(d2, 4) end
  if frame == 1400 + PRESSES * 10 + 120 then pulse(d1, 4) end
  if not fight and p:read_u16(0xff8008) == 0x0a then
    fight = frame
    print(string.format('SURVEY presses=%d p2char=%02X p1char=%02X frame=%d', PRESSES, p:read_u8(0xff8bdf), p:read_u8(0xff87df), frame))
    manager.machine:exit()
  end
  if frame > 4000 then print('SURVEY_TIMEOUT presses=' .. PRESSES); manager.machine:exit() end
end)
