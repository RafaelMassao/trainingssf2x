-- QA do MENU da V11: aba DUMMY com 6 linhas (STUN/POS/DIR/REV/GOLPE/FORCA),
-- rolagem, ciclos REV/GOLPE/FORCA e leitura do catalogo por personagem.
-- So carrega o chip da entrega e age como um humano no controle.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local OUT  = os.getenv('V11_OUT') or (ROOT .. 'reversal_impl/qa/v11/menu/')
if not OUT:match('^/') then OUT = ROOT .. OUT end

local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local o = cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if o then o:write_direct_u16(a, v) end end
local CHIP = ROOT .. 'delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local raw = assert(io.open(CHIP, 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
assert(p:read_direct_u16(0x782a0) == 0x4ef9, 'ROM3 sem hook')

local function b(a) return p:read_u8(a) end
local function w(a) return p:read_u16(a) end
local function put(a, v) p:write_u8(a, v) end
local function name()
  local s = ''
  for i = 0, 7 do s = s .. string.char(b(0xff7ad4 + i)) end
  return s:gsub('%s+$', ''):gsub('%-', '')
end
local MENU_OPEN, MENU_SEL, MENU_TAB, MENU_FOCUS = 0xff7f07, 0xff7f08, 0xff7f12, 0xff7f13
local DIR_CAPTURE, REV_SCROLL = 0xff7f35, 0xff795c
local REV_MODE, REV_TRIGGER, REV_ID, REV_STR = 0xff7950, 0xff7951, 0xff7956, 0xff7957
local R2_TARGET, R2_GOLPE, R2_FORCA, R2_NCAND = 0xff7ac0, 0xff7ac6, 0xff7ac7, 0xff7ac8
local R2_DEFPICK, R2_IDNOW, R2_STRNOW, R2_CHAR, R2_LASTCHAR = 0xff7ac9, 0xff7aca, 0xff7acb, 0xff7acc, 0xff7acd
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
  print(string.format(
    'V11M %-14s f=%d g=%04X open=%d tab=%d sel=%d scroll=%d | mode=%d id=%d str=%d | golpe=%d forca=%d ncand=%d defer=%d char=%02X idnow=%d strnow=%d nome=%s | hook=%d p2ok=%d apply=%d fired=%d epis=%d objptr=%06X p2st=%02X hp1=%04X hp2=%04X',
    t, frame, w(0xff8008), b(MENU_OPEN), b(MENU_TAB), b(MENU_SEL), b(REV_SCROLL),
    b(REV_MODE), b(REV_ID), b(REV_STR),
    b(R2_GOLPE), b(R2_FORCA), b(R2_NCAND), b(R2_DEFPICK), b(R2_CHAR), b(R2_IDNOW), b(R2_STRNOW), name(),
    w(D_HOOK), w(0xff796e), w(D_APPLY), w(D_FIRED), w(0xff7960),
    (p:read_u32(0xff7ac2) % 0x1000000), b(ST2), w(0xff8478), w(0xff8878)))
end
local WAIT = 45
local seq = {
  { k = 'start_hold', hold = true },
  { k = 'wait', n = 50 },
  { k = 'start_hold', hold = false },
  { k = 'wait', n = 60 },
  { k = 'shot', t = '01-treino', tag = 'TREINO' },
  { k = 'press', f = b3, n = 4 }, { k = 'wait', n = WAIT },
  { k = 'shot', t = '02-sel0', tag = 'SEL0' },
  { k = 'press', f = p1d, n = 4 }, { k = 'wait', n = WAIT },
  { k = 'shot', t = '03-sel1', tag = 'SEL1' },
  { k = 'press', f = p1d, n = 4 }, { k = 'wait', n = WAIT },
  { k = 'shot', t = '04-sel2', tag = 'SEL2' },
  { k = 'press', f = p1d, n = 4 }, { k = 'wait', n = WAIT },
  { k = 'shot', t = '05-sel3-rev', tag = 'SEL3_REV' },
  { k = 'press', f = p1d, n = 4 }, { k = 'wait', n = WAIT },
  { k = 'shot', t = '06-sel4-golpe', tag = 'SEL4_GOLPE' },
  { k = 'press', f = p1d, n = 4 }, { k = 'wait', n = WAIT },
  { k = 'shot', t = '07-sel5-forca', tag = 'SEL5_FORCA' },
  { k = 'press', f = b1, n = 4 },  { k = 'wait', n = WAIT },
  { k = 'shot', t = '08-forca-1', tag = 'FORCA_1' },
  { k = 'press', f = b1, n = 4 },  { k = 'wait', n = WAIT },
  { k = 'shot', t = '09-forca-2', tag = 'FORCA_2' },
  { k = 'press', f = p1u, n = 4 }, { k = 'wait', n = WAIT },
  { k = 'press', f = b1, n = 4 },  { k = 'wait', n = WAIT },
  { k = 'shot', t = '10-golpe-1', tag = 'GOLPE_1' },
  { k = 'press', f = b1, n = 4 },  { k = 'wait', n = WAIT },
  { k = 'shot', t = '11-golpe-2', tag = 'GOLPE_2' },
  { k = 'press', f = b1, n = 4 },  { k = 'wait', n = WAIT },
  { k = 'shot', t = '12-golpe-3', tag = 'GOLPE_3' },
  { k = 'press', f = p1u, n = 4 }, { k = 'wait', n = WAIT },
  { k = 'press', f = b1, n = 4 },  { k = 'wait', n = WAIT },
  { k = 'shot', t = '13-rev-1', tag = 'REV_1' },
  { k = 'press', f = b1, n = 4 },  { k = 'wait', n = WAIT },
  { k = 'shot', t = '14-rev-2', tag = 'REV_2' },
  { k = 'press', f = b1, n = 4 },  { k = 'wait', n = WAIT },
  { k = 'shot', t = '15-rev-0', tag = 'REV_0' },
  { k = 'press', f = p1u, n = 4 }, { k = 'wait', n = WAIT },
  { k = 'press', f = p1u, n = 4 }, { k = 'wait', n = WAIT },
  { k = 'press', f = p1u, n = 4 }, { k = 'wait', n = WAIT },
  { k = 'shot', t = '16-stun', tag = 'SEL0_AGAIN' },
  { k = 'press', f = b3, n = 4 },  { k = 'wait', n = WAIT },
  { k = 'shot', t = '17-boxer', tag = 'BOXER' },
  { k = 'press', f = b3, n = 4 },  { k = 'wait', n = WAIT },
  { k = 'shot', t = '18-treino-depois', tag = 'TREINO2' },
  { k = 'start_hold', hold = true }, { k = 'wait', n = 40 },
  { k = 'start_hold', hold = false }, { k = 'wait', n = 60 },
  { k = 'shot', t = '19-fechado', tag = 'FECHADO' },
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
    put(REV_MODE, s.mode)
    engine_mode = s.mode; eng_end = frame + 900; line('ENGINE_ON')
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
      print(string.format('V11M_FIGHT f=%d p2char=%02X', frame, b(CHAR2)))
      until_frame = frame + 90
      advance()
    end
  elseif engine_mode == nil then
    if until_frame and frame >= until_frame then
      if i <= #seq then advance() else done = true end
    end
  else
    if eng_end then
      attack()
      if (frame - 6553) % 150 == 0 then line('ENG_TICK') end
      if frame >= eng_end then
        hold(p1r, false)
        print(string.format('V11M_ENGINE_RESULT hook=%d apply=%d fired=%d expire=%d epis=%d p2st=%02X hp1=%04X spid86=%d spid88=%d idnow=%d strnow=%d char=%02X golpe=%d forca=%d',
          w(D_HOOK), w(D_APPLY), w(D_FIRED), w(0xff7af6), w(0xff7960), b(ST2), w(HP1),
          b(0xff884e + 0x86), b(0xff884e + 0x88), b(R2_IDNOW), b(R2_STRNOW), b(R2_CHAR), b(R2_GOLPE), b(R2_FORCA)))
        snap('20-reversal'); line('FIM')
        print('V11M_FINISH'); manager.machine:exit()
      end
    end
  end
  if frame > 9000 then print('V11M_TIMEOUT'); line('TIMEOUT'); print('V11M_FINISH'); manager.machine:exit() end
end)
