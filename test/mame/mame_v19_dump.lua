-- V19 DUMP: um pulo do P1, quadro a quadro, para identificar qual campo do
-- objeto marca "no ar" sem ruido de subpixel (e o HP, para detectar hitstop por
-- contato - que e o que pode explicar o pulo mais longo durante uma tocada).
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local _o = cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if _o then _o:write_direct_u16(a, v) end end
local raw = assert(io.open(ROOT .. 'delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10', 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local P1U = in0.fields['P1 Up']
local function wd(a) return p:read_u16(a) end
local function bt(a) return p:read_u8(a) end
local function putb(a, v) p:write_u8(a, v); p:write_direct_u8(a, v) end

local Q = {}
local function at(f, fn) Q[#Q + 1] = { f = f, fn = fn } end
local function tap(f) at(f, function() coin:set_value(1) end); at(f + 4, function() coin:clear_value() end) end
local function hold(k, f, on, d) at(f, function() k:set_value(on and 1 or 0) end); if d then at(f + d, function() k:set_value(0) end) end end

local OBJ1, OBJ2 = 0xff8454, 0xff8854
local frame, t0, D0, D1 = 0, nil, nil, nil

emu.register_frame_done(function()
  frame = frame + 1
  for j = #Q, 1, -1 do
    if frame >= Q[j].f then Q[j].fn(); table.remove(Q, j) end
  end
  if t0 == nil then
    if frame == 1100 or frame == 1120 then tap(frame) end
    if frame == 1160 then hold(s1, frame, true, 8) end
    if frame == 1240 then hold(s2, frame, true, 8); putb(0xff87df, 0x0a); putb(0xff8bdf, 0x0a) end
    if wd(0xff8008) == 0x0a and frame > 3200 then
      t0 = frame
      D0, D1 = frame + 320, frame + 320 + 78
      hold(P1U, frame + 300, true, 10)
      io.write(string.format('VDUMP LUTA f=%d janela=%d..%d\n', frame, D0, D1)); io.flush()
    end
    if frame > 60000 then manager.machine:exit() end
    return
  end
  if frame >= D0 and frame <= D1 then
    local t = {}
    for off = 0, 0x3e, 2 do t[#t + 1] = string.format('%02x:%04x', off, wd(OBJ1 + off)) end
    io.write(string.format('VDUMP f=%d hp1=%d hp2=%d gh=%d %s\n',
        frame - D0, bt(0xff8478), bt(0xff8878), bt(0xff3002), table.concat(t, ' ')))
    if frame % 10 == 0 then io.flush() end
  end
  if frame == D1 + 10 then io.write('VDUMP FIM\n'); io.flush(); manager.machine:exit() end
end)
