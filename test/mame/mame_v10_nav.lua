-- Sonda de navegação do menu V10: cada pressionar de Baixo loga borda de input e estados.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local OUT  = os.getenv('V10_OUT') or (ROOT .. 'reversal_impl/qa/v10/nav/')
if not OUT:match('^/') then OUT = ROOT .. OUT end
local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local o = cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if o then o:write_direct_u16(a, v) end end
local CHIP = ROOT .. 'delivery/avalaunch_v10_reversal_pilot/ssf2xjdi_training.10'
local raw = assert(io.open(CHIP, 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end

local function b(a) return p:read_u8(a) end
local function w(a) return p:read_u16(a) end
local MENU_OPEN, MENU_SEL, INPUT_PREV, MENU_TAB, MENU_FOCUS, EXIT_GUARD =
  0xff7f07, 0xff7f08, 0xff7f0b, 0xff7f12, 0xff7f13, 0xff7f14
local DIR_CAPTURE, REV_SCROLL = 0xff7f35, 0xff795c

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1 = in2.fields['Coin 1'], in2.fields['1 Player Start']
local d1, p1d, b3 = in0.fields['P1 Button 1'], in0.fields['P1 Down'], in0.fields['P1 Button 3']
local start = in2.fields['1 Player Start']

local frame, releases = 0, {}
local function pulse(k, n) k:set_value(1); releases[#releases + 1] = { k = k, at = frame + (n or 4) } end
local function hold(k, v) if v then k:set_value(1) else k:clear_value() end end
local function mask() return (~w(0x804000)) & 0x7f end

local phase, end_at = 'boot', nil
local pressed, round = false, 0
local function line(t)
  print(string.format('V10N %s f=%d mask=%02X prev=%02X open=%d tab=%d focus=%d sel=%d scroll=%d cap=%02X guard=%d',
    t, frame, mask(), b(INPUT_PREV), b(MENU_OPEN), b(MENU_TAB), b(MENU_FOCUS), b(MENU_SEL),
    b(REV_SCROLL), b(DIR_CAPTURE), b(EXIT_GUARD)))
end

emu.register_frame_done(function()
  frame = frame + 1
  for i = #releases, 1, -1 do
    if frame >= releases[i].at then releases[i].k:clear_value(); table.remove(releases, i) end
  end
  if phase == 'boot' then
    if frame == 1100 or frame == 1120 then pulse(coin, 6) end
    if frame == 1160 then pulse(s1, 6) end
    if w(0xff8008) == 0x0a then
      print('V10N_FIGHT f=' .. frame)
      phase, end_at = 'open', frame + 60
    end
  elseif phase == 'open' then
    if frame == end_at then hold(start, true); phase, end_at = 'release', frame + 40 end
  elseif phase == 'release' then
    if frame == end_at then hold(start, false); phase, end_at = 'wait', frame + 60; line('MENU_ABERTO') end
  elseif phase == 'wait' then
    if frame == end_at then pulse(b3, 4); phase, end_at = 'dummy', frame + 60; line('ANTES_TAB') end
  elseif phase == 'dummy' then
    if frame == end_at then
      line('DUMMY'); phase, end_at = 'sweep', frame + 14; round = 0
      pressed = false
    end
  elseif phase == 'sweep' then
    if not pressed then pulse(p1d, 4); pressed = true; line('ANTES_PULSE') end
    if frame % 4 == 0 then line('varredura') end
    if frame >= end_at then
      pressed = false
      round = round + 1
      if round >= 8 then phase = 'done'; line('FIM') end
      end_at = frame + 30
    end
  end
  if phase == 'done' then print('V10N_FINISH'); manager.machine:exit() end
  if frame > 7000 then phase = 'done' end
end)
