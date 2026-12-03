-- Por que os pulsos sinteticos de ficha param de aparecer em 0x804020 no meio de
-- uma luta longa?  This probe taps a coin every 240 frames for 7200 frames and
-- logs, no cada toque: o valor do CAMPO (coin:read), o espelho na RAM do jogo
-- (0x804020), o estado da luta (0xFF8008) e o GH_CTIMER da maquina.
-- Se o campo marca 1 e o espelho continua ffff, o jogo nao esta varrendo a porta.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local _o = cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if _o then _o:write_direct_u16(a, v) end end
local raw = assert(io.open(ROOT .. 'delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10', 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local function b(a) return p:read_u8(a) end
local function w(a) return p:read_u16(a) end
local function log(fmt, ...) io.write('PULSE ' .. string.format(fmt, ...) .. '\n'); io.flush() end
local rel, frame, t0 = {}, 0, nil
local function press(k, d) k:set_value(1); rel[#rel + 1] = { k = k, r = frame + d } end

emu.register_frame_done(function()
  frame = frame + 1
  for j = #rel, 1, -1 do
    if frame >= rel[j].r then rel[j].k:clear_value(); table.remove(rel, j) end
  end
  if t0 == nil then
    if frame == 1100 or frame == 1120 then press(coin, 6) end
    if frame == 1160 then press(s1, 6) end
    if frame == 1240 then press(s2, 6); p:write_u8(0xff87df, 0x0a); p:write_u8(0xff8bdf, 0x0a) end
    if w(0xff8008) == 0x0a and frame > 3200 then
      t0 = frame
      log('LUTA f=%d', frame)
    end
    if frame > 12000 then log('FAIL sem luta'); manager.machine:exit() end
    return
  end
  p:write_u16(0xff8478, 144); p:write_u16(0xff8878, 144)
  local rel0 = frame - t0
  local ph = rel0 % 240
  if ph == 0 then
    coin:set_value(1)                       -- segura por 8 frames, como um dedo
  elseif ph == 4 then
    log('t=%d porta=%04x espelho=%04x estado=%04x ghstate=%d ctimer=%d seq=%d',
        rel0, in2:read(), w(0x804020), w(0xff8008), b(0xff3002), b(0xff3011), w(0xff300c))
  elseif ph == 8 then
    coin:clear_value()
  end
  if rel0 >= 6720 and ph == 9 then log('FIM t=%d', rel0); manager.machine:exit() end
end)
