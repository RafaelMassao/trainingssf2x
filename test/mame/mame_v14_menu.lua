-- QA V14 do MENU: aba DUMMY em modo ALEAT, linha USAR (SIM/NAO) marcando as
-- candidatas que entram no sorteio, e depois prova de que o sorteio so usa as
-- marcadas.  Age como um humano: manche + botoes, nada de escrever no motor.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local OUT  = os.getenv('V14_OUT') or (ROOT .. 'reversal_impl/qa/v14/menu/')
if not OUT:match('^/') then OUT = ROOT .. OUT end

local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local o = cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if o then o:write_direct_u16(a, v) end end
local raw = assert(io.open(ROOT .. 'delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10', 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
assert(p:read_direct_u16(0x782a0) == 0x4ef9, 'ROM3 sem hook')

local function b(a) return p:read_u8(a) end
local function w(a) return p:read_u16(a) end
local function put(a, v) p:write_u8(a, v) end
local function name()
  local s = ''
  for i = 0, 7 do s = s .. string.char(b(0xff7ad4 + i)) end
  return s:gsub('%s+$', ''):gsub('%-', ''):gsub('%.', '')
end
local MENU_OPEN, MENU_SEL, MENU_TAB = 0xff7f07, 0xff7f08, 0xff7f12
local REV_SCROLL = 0xff795c
local REV_MODE, REV_TRIGGER = 0xff7950, 0xff7951
local R2_GOLPE, R2_FORCA, R2_NCAND = 0xff7ac6, 0xff7ac7, 0xff7ac8
local R2_POOL, R2_IDNOW, R2_CHAR = 0xff7ace, 0xff7aca, 0xff7acc
local D_HOOK, D_APPLY, D_FIRED = 0xff7af0, 0xff7af2, 0xff7af4
local HP1 = 0xff8478
local ST2 = 0xff8851
local X1, X2 = 0xff8454, 0xff8854
local CHAR2 = 0xff884e + 0x391

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local p1r, p1d, p1u = in0.fields['P1 Right'], in0.fields['P1 Down'], in0.fields['P1 Up']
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
    'V14M %-16s f=%d open=%d tab=%d sel=%d scroll=%d | mode=%d | golpe=%d forca=%d ncand=%d pool=%02X char=%02X idnow=%d nome=%s | hook=%d apply=%d fired=%d st2=%02X hp1=%04X',
    t, frame, b(MENU_OPEN), b(MENU_TAB), b(MENU_SEL), b(REV_SCROLL),
    b(REV_MODE), b(R2_GOLPE), b(R2_FORCA), b(R2_NCAND), b(R2_POOL), b(R2_CHAR), b(R2_IDNOW), name(),
    w(D_HOOK), w(D_APPLY), w(D_FIRED), b(ST2), w(HP1)))
  io.flush()
end

local WAIT = 45
local seq = {
  { k = 'start_hold', hold = true }, { k = 'wait', n = 50 },
  { k = 'start_hold', hold = false }, { k = 'wait', n = 60 },
  { k = 'shot', t = '01-treino', tag = 'TREINO' },
  { k = 'press', f = b3, n = 4 },  { k = 'wait', n = WAIT },      -- aba DUMMY
  { k = 'shot', t = '02-dummy', tag = 'DUMMY' },
  { k = 'press', f = p1d, n = 4 }, { k = 'wait', n = WAIT },      -- sel 1 POS
  { k = 'press', f = p1d, n = 4 }, { k = 'wait', n = WAIT },      -- sel 2 DIR
  { k = 'press', f = p1d, n = 4 }, { k = 'wait', n = WAIT },      -- sel 3 REV
  { k = 'shot', t = '03-rev', tag = 'SEL_REV' },
  { k = 'press', f = b1, n = 4 },  { k = 'wait', n = WAIT },      -- REV -> FIXO
  { k = 'press', f = b1, n = 4 },  { k = 'wait', n = WAIT },      -- REV -> ALEAT
  { k = 'shot', t = '04-aleat', tag = 'REV_ALEAT' },
  { k = 'press', f = p1d, n = 4 }, { k = 'wait', n = WAIT },      -- sel 4 GOLPE
  { k = 'shot', t = '05-golpe0', tag = 'GOLPE_0' },
  { k = 'press', f = b1, n = 4 },  { k = 'wait', n = WAIT },      -- golpe -> 1
  { k = 'shot', t = '06-golpe1', tag = 'GOLPE_1' },
  { k = 'press', f = p1d, n = 4 }, { k = 'wait', n = WAIT },      -- sel 5 USAR
  { k = 'shot', t = '07-usar-sim', tag = 'USAR_SIM' },
  { k = 'press', f = b1, n = 4 },  { k = 'wait', n = WAIT },      -- desmarca 1
  { k = 'shot', t = '08-usar-nao', tag = 'USAR_NAO' },
  { k = 'press', f = p1u, n = 4 }, { k = 'wait', n = WAIT },      -- volta GOLPE
  { k = 'press', f = b1, n = 4 },  { k = 'wait', n = WAIT },      -- golpe -> 2
  { k = 'shot', t = '09-golpe2', tag = 'GOLPE_2' },
  { k = 'press', f = p1d, n = 4 }, { k = 'wait', n = WAIT },      -- sel 5 USAR
  { k = 'press', f = b1, n = 4 },  { k = 'wait', n = WAIT },      -- desmarca 2
  { k = 'shot', t = '10-pool', tag = 'POOL_DOIS_FORA' },
  { k = 'press', f = b3, n = 4 },  { k = 'wait', n = WAIT },      -- sai da aba
  { k = 'shot', t = '11-treino-2', tag = 'TREINO2' },
  { k = 'start_hold', hold = true }, { k = 'wait', n = 40 },
  { k = 'start_hold', hold = false }, { k = 'wait', n = 60 },
  { k = 'shot', t = '12-fechado', tag = 'FECHADO' },
  { k = 'engine' },
}

local i, until_frame = 1, nil
local started, eng_end, engine_on = false, nil, nil
local fired_hist, fired_top = {}, 0
local function attack()
  local dx = math.abs(w(X2) - w(X1))
  hold(p1r, dx > 40)
  if frame % 70 == 0 then pulse(b3, 4) end            -- FORTE: derruba
  local f = w(D_FIRED)
  if f > fired_top then
    fired_top = f
    fired_hist[b(R2_GOLPE)] = (fired_hist[b(R2_GOLPE)] or 0) + 1
  end
end
local function advance()
  local s = seq[i]
  i = i + 1
  if s.k == 'wait' then until_frame = frame + s.n
  elseif s.k == 'press' then pulse(s.f, s.n or 4); until_frame = frame + WAIT
  elseif s.k == 'start_hold' then hold(start, s.hold); until_frame = frame + (s.n or 20)
  elseif s.k == 'shot' then snap(s.t); line(s.tag); until_frame = frame + WAIT
  elseif s.k == 'engine' then
    fired_top = w(D_FIRED)
    engine_on = true; eng_end = frame + 1800; line('ENGINE_ON')
    until_frame = frame + 100000
  end
end

local function hist_str()
  local parts = {}
  for k, v in pairs(fired_hist) do parts[#parts + 1] = string.format('g%d:%d', k, v) end
  table.sort(parts)
  return table.concat(parts, ' ')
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
      print(string.format('V14M_FIGHT f=%d p2char=%02X', frame, b(CHAR2)))
      until_frame = frame + 90
      advance()
    end
  elseif not engine_on then
    if until_frame and frame >= until_frame then
      if i <= #seq then advance() end
    end
  else
    attack()
    if frame >= eng_end then
      hold(p1r, false)
      print('V14M RESULTADO ncand=' .. b(R2_NCAND) .. ' pool=' .. string.format('%02X', b(R2_POOL))
        .. ' disparos=' .. (w(D_FIRED) - fired_top) .. ' [' .. hist_str() .. ']')
      snap('13-sorteio'); line('FIM')
      print('V14M_FINISH'); manager.machine:exit()
    end
  end
  if frame > 12000 then print('V14M_TIMEOUT'); line('TIMEOUT'); print('V14M_FINISH'); manager.machine:exit() end
end)
