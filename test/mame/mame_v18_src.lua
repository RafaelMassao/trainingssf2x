-- V18SRC: mede a origem real da gravacao (P1) e o congelamento.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']; local _o = cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if _o then _o:write_direct_u16(a, v) end end
local _raw = assert(io.open(ROOT .. 'delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10', 'rb')):read('*a')
for _i = 1, #_raw, 2 do poke16(0x380000 + _i - 1, _raw:byte(_i + 1) * 256 + _raw:byte(_i)) end
local ports = manager.machine.ioport.ports
local in0, in1, in2 = ports[':IN0'], ports[':IN1'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local PR, PD = in0.fields['P1 Right'], in0.fields['P1 Down']
local PMP = in0.fields['P1 Button 2']
local PLK, PHK = in1.fields['P1 Button 4'], in1.fields['P1 Button 6']
local function b(a) return p:read_u8(a) end
local function w(a) return p:read_u16(a) end
local GH = { STATE=0xff3002, LEN=0xff3006, FACE=0xff3013, BUF=0xff3020 }
local frame, releases = 0, {}
local function pulse(k, n) if not k then return end; k:set_value(1); releases[#releases+1] = {k=k, at=frame+(n or 6)} end
local function hold(k, v) if k then if v then k:set_value(1) else k:clear_value() end end end
local phase, t0 = 'boot', nil
emu.register_frame_done(function()
  frame = frame + 1
  for j = #releases, 1, -1 do if frame >= releases[j].at then releases[j].k:clear_value(); table.remove(releases, j) end end
  if phase == 'boot' then
    if frame == 1100 or frame == 1120 then pulse(coin, 6) end
    if frame == 1160 then pulse(s1, 6) end
    if frame == 1240 then pulse(s2, 6); p:write_u8(0xff87df, 0x0a); p:write_u8(0xff8bdf, 0x0a) end
    if w(0xff8008) == 0x0a and frame > 3200 and w(0xff844e+6) ~= 0 and w(0xff884e+6) ~= 0 then phase, t0 = 'fight', frame
      io.write(string.format('SRC LUTA f=%d\n', frame)); io.flush() end
    if frame > 6000 then io.write('SRC FAIL_NOFIGHT\n'); io.flush(); manager.machine:exit() end
    return
  end
  local rel = frame - t0
  if rel == 10 or rel == 30 then pulse(coin, 6) end          -- comeca a gravar
  hold(PR, rel >= 100 and rel < 200)
  hold(PD, rel >= 250 and rel < 330)
  hold(PMP, rel >= 360 and rel < 400)
  hold(PLK, rel >= 430 and rel < 470)
  hold(PHK, rel >= 500 and rel < 540)
  if rel == 580 then pulse(coin, 6) end
  local st = b(GH.STATE)
  if (rel % 20 == 0) or (st == 1 and rel % 20 == 5) or st == 2 then
    local L = b(GH.LEN) * 256 + b(GH.LEN + 1)
    local i = GH.BUF + 2 * (L > 0 and L - 1 or 0)
    io.write(string.format('SRC f=%d rel=%d st=%d face=%d len=%d raw=%04X/%04X dr=%04X/%04X m1=%02X/%02X m2=%02X/%02X rec=%02X/%02X x1=%d x2=%d\n',
      frame, rel, st, b(GH.FACE), L,
      p:read_u16(0x804000), p:read_u16(0x804010),
      p:read_direct_u16(0x804000), p:read_direct_u16(0x804010),
      b(0xff8087), b(0xff8086), b(0xff808b), b(0xff808a),
      b(i), b(i+1), w(0xff844e+6), w(0xff884e+6)))
    io.flush()
  end
  if rel > 700 then io.write('SRC DONE\n'); io.flush(); manager.machine:exit() end
end)
