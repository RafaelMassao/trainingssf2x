-- QA do MENU da V10: rotulos da aba DUMMY, scroll, linha REV e ciclo da opcao REV.
-- So carrega o chip da entrega e age como um humano no controle.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local OUT  = os.getenv('V10_OUT') or (ROOT .. 'reversal_impl/qa/v10/menu/')
if not OUT:match('^/') then OUT = ROOT .. OUT end

local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local o = cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if o then o:write_direct_u16(a, v) end end
local CHIP = ROOT .. 'delivery/avalaunch_v10_reversal_pilot/ssf2xjdi_training.10'
local raw = assert(io.open(CHIP, 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
assert(p:read_direct_u16(0x782a0) == 0x4ef9, 'ROM3 sem hook')

local function b(a) return p:read_u8(a) end
local function w(a) return p:read_u16(a) end
local function put(a, v) p:write_u8(a, v) end
local MENU_OPEN, MENU_SEL, MENU_TAB, MENU_FOCUS = 0xff7f07, 0xff7f08, 0xff7f12, 0xff7f13
local DIR_CAPTURE, REV_SCROLL = 0xff7f35, 0xff795c
local REV_MODE, REV_TRIGGER, REV_ID, REV_STR = 0xff7950, 0xff7951, 0xff7956, 0xff7957
local D_HOOK, D_APPLY, D_FIRED = 0xff7af0, 0xff7af2, 0xff7af4
local P2, ST2, HP1, CHAR2 = 0xff884e, 0xff8851, 0xff847a, 0xff884e + 0x391
local X1, X2 = 0xff8454, 0xff8854

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local d1, p1r, p1d, p1u = in0.fields['P1 Button 1'], in0.fields['P1 Right'],
                          in0.fields['P1 Down'], in0.fields['P1 Up']
local b1, b3 = in0.fields['P1 Button 1'], in0.fields['P1 Button 3']
local start = in2.fields['1 Player Start']

local frame, releases = 0, {}
local function pulse(k, n) k:set_value(1); releases[#releases + 1] = { k = k, at = frame + (n or 4) } end
local function hold(k, v) if v then k:set_value(1) else k:clear_value() end end
local function snap(t)
  pcall(function() manager.machine.screens[':screen']:snapshot(OUT .. 'menu-' .. t .. '.png') end)
end
local function line(t)
  print(string.format('V10M %-14s f=%d open=%d tab=%d sel=%d focus=%d scroll=%d cap=%02X | mode=%d trig=%d id=%d str=%d | hook=%d fired=%d p2st=%02X',
    t, frame, b(MENU_OPEN), b(MENU_TAB), b(MENU_SEL), b(MENU_FOCUS), b(REV_SCROLL), b(DIR_CAPTURE),
    b(REV_MODE), b(REV_TRIGGER), b(REV_ID), b(REV_STR), w(D_HOOK), w(D_FIRED), b(ST2)))
end

local WAIT = 45
local seq = {
  { k = 'start_hold', hold = true },
  { k = 'wait', n = 50 },
  { k = 'start_hold', hold = false },
  { k = 'wait', n = 60 },
  { k = 'shot', t = '01-treino', tag = 'TREINO' },
  { k = 'press', f = b3, n = 4 }, { k = 'wait', n = WAIT },
  { k = 'shot', t = '02-dummy-sel0', tag = 'DUMMY_SEL0' },
  { k = 'press', f = p1d, n = 4 }, { k = 'wait', n = WAIT },
  { k = 'shot', t = '03-dummy-sel1', tag = 'DUMMY_SEL1' },
  { k = 'press', f = p1d, n = 4 }, { k = 'wait', n = WAIT },
  { k = 'shot', t = '04-dummy-sel2', tag = 'DUMMY_SEL2' },
  { k = 'press', f = p1d, n = 4 }, { k = 'wait', n = WAIT },
  { k = 'shot', t = '05-dummy-sel3', tag = 'DUMMY_SEL3' },
  { k = 'press', f = b1, n = 4 },  { k = 'wait', n = WAIT },
  { k = 'shot', t = '06-rev-1', tag = 'REV_1' },
  { k = 'press', f = b1, n = 4 },  { k = 'wait', n = WAIT },
  { k = 'shot', t = '07-rev-2', tag = 'REV_2' },
  { k = 'press', f = b1, n = 4 },  { k = 'wait', n = WAIT },
  { k = 'shot', t = '08-rev-3', tag = 'REV_3' },
  { k = 'press', f = p1u, n = 4 }, { k = 'wait', n = WAIT },
  { k = 'press', f = p1u, n = 4 }, { k = 'wait', n = WAIT },
  { k = 'press', f = p1u, n = 4 }, { k = 'wait', n = WAIT },
  { k = 'shot', t = '09-stun-sel0', tag = 'STUN_SEL0' },
  { k = 'press', f = b1, n = 4 },  { k = 'wait', n = WAIT },
  { k = 'shot', t = '10-stun-ciclo', tag = 'STUN_1' },
  { k = 'press', f = b1, n = 4 },  { k = 'wait', n = WAIT },
  { k = 'shot', t = '10b-stun-restaura', tag = 'STUN_2' },
  { k = 'press', f = b3, n = 4 },  { k = 'wait', n = WAIT },
  { k = 'shot', t = '11-boxer', tag = 'BOXER' },
  { k = 'press', f = b3, n = 4 },  { k = 'wait', n = WAIT },
  { k = 'shot', t = '12-treino-depois', tag = 'TREINO2' },
  { k = 'start_hold', hold = true }, { k = 'wait', n = 40 },
  { k = 'start_hold', hold = false }, { k = 'wait', n = 60 },
  { k = 'shot', t = '13-fechado', tag = 'FECHADO' },
  { k = 'engine', mode = 1 },
}
local i, until_frame = 1, nil
local started, done, eng_end, engine_mode = false, false, nil, nil
local function attack()
  local dx = math.abs(w(X2) - w(X1))
  if dx > 32 then hold(p1r, true) else hold(p1r, false) end
  if frame % 16 == 0 then pulse(d1, 3) end
end
local function advance()
  local s = seq[i]
  i = i + 1
  if s.k == 'wait' then until_frame = frame + s.n
  elseif s.k == 'press' then pulse(s.f, s.n or 4); until_frame = frame + WAIT
  elseif s.k == 'start_hold' then hold(start, s.hold); until_frame = frame + (s.n or 20)
  elseif s.k == 'shot' then snap(s.t); line(s.tag); until_frame = frame + WAIT
  elseif s.k == 'engine' then
    put(REV_MODE, s.mode); put(REV_ID, 4); put(REV_STR, 2)
    engine_mode = s.mode; eng_end = frame + 420; line('ENGINE_ON')
    until_frame = frame + 100000
  end
  return true
end

emu.register_frame_done(function()
  frame = frame + 1
  for j = #releases, 1, -1 do
    if frame >= releases[j].at then releases[j].k:clear_value(); table.remove(releases, j) end
  end
  if not started then
    if frame == 1100 or frame == 1120 then pulse(coin, 6) end
    if frame == 1160 then pulse(s1, 6) end
    if frame == 1300 or frame == 1340 then pulse(s2, 6) end
    if w(0xff8008) == 0x0a then
      started = true
      print(string.format('V10M_FIGHT f=%d p2char=%02X', frame, b(CHAR2)))
      until_frame = frame + 60
      advance()
    end
  elseif engine_mode == nil then
    if until_frame and frame >= until_frame then
      if i <= #seq then advance() else done = true end
    end
  else
    if eng_end then
      attack()
      if frame >= eng_end then
        hold(p1r, false)
        print(string.format('V10M_ENGINE_RESULT hook=%d apply=%d fired=%d expire=%d epis=%d p2st=%02X hp1=%04X spid86=%d spid88=%d',
          w(D_HOOK), w(D_APPLY), w(D_FIRED), w(0xff7af6), w(0xff7960), b(ST2), w(HP1), b(0xff884e + 0x86), b(0xff884e + 0x88)))
        snap('14-reversal'); line('FIM')
        print('V10M_FINISH'); manager.machine:exit()
      end
    end
  end
  if frame > 9000 then print('V10M_TIMEOUT'); line('TIMEOUT'); print('V10M_FINISH'); manager.machine:exit() end
end)
