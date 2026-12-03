-- Sonda curta: nomes dos campos de IO + replica de input nos objetos em luta 1P.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local o = cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if o then o:write_direct_u16(a, v) end end
local raw = assert(io.open(ROOT .. 'delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10', 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
local function b(a) return p:read_u8(a) end
local function w(a) return p:read_u16(a) end

for _, name in ipairs({ ':IN0', ':IN1', ':IN2', ':IN3' }) do
  local port = manager.machine.ioport.ports[name]
  if port then
    local out = {}
    for k, f in pairs(port.fields) do out[#out + 1] = tostring(type(f) == 'table' and (f.name or k) or k) end
    io.write('SP_CAMPOS ' .. name .. ': ' .. table.concat(out, ',') .. '\n')
  else
    io.write('SP_CAMPOS ' .. name .. ': (ausente)\n')
  end
end

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1 = in2.fields['Coin 1'], in2.fields['1 Player Start']
local right, punch = in0.fields['P1 Right'], in0.fields['P1 Button 1']
local frame, releases = 0, {}
local function pulse(k, n) if not k then return end; k:set_value(1); releases[#releases + 1] = { k = k, at = frame + (n or 3) } end
local function hold(k, v) if not k then return end; if v then k:set_value(1) else k:clear_value() end end
local fighting, t0 = false, nil
emu.register_frame_done(function()
  frame = frame + 1
  for j = #releases, 1, -1 do
    if frame >= releases[j].at then releases[j].k:clear_value(); table.remove(releases, j) end
  end
  if frame == 1100 or frame == 1120 then pulse(coin, 6) end
  if frame == 1160 then pulse(s1, 6) end
  if not fighting then
    if w(0xff8008) == 0x0a and frame > 1400 then
      fighting = true; t0 = frame
      io.write(string.format('SP LUTA f=%d c1=%02X c2=%02X\n', frame, b(0xff87df), b(0xff8bdf)))
      p:write_u8(0xff7950, 1)
    end
    return
  end
  hold(right, true)
  if frame % 14 == 0 then pulse(punch, 3) end
  if frame % 120 == 0 then
    io.write(string.format('SP f=%d g=%04X p1raw=%02X p2raw=%02X rep1=%02X rep2=%02X c1=%02X c2=%02X st1=%02X st2=%02X hp1=%04X hp2=%04X mode=%d arm=%d win=%d epis=%d apply=%d fired=%d\n',
      frame, w(0xff8008), p:read_u16(0x804000) % 256, p:read_u16(0x804010) % 256,
      b(0xff86d2), b(0xff8ad2), b(0xff87df), b(0xff8bdf), b(0xff8451), b(0xff8851),
      w(0xff8478), w(0xff8878), b(0xff7950), b(0xff7952), b(0xff7955), w(0xff7960), w(0xff7af2), w(0xff7af4)))
  end
  if frame > t0 + 2600 then io.write('SP FIM\n'); manager.machine:exit() end
end)
