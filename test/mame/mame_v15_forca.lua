-- QA V15/V16: prova visual da linha FORCA (ALEAT/FRACO/MEDIO/FORTE) da aba DUMMY,
-- incluindo o sumico dela quando o REV sai do ALEAT.  So manche/botao.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local OUT  = os.getenv('V15F_OUT') or (ROOT .. 'reversal_impl/qa/v15/forca/')
if not OUT:match('^/') then OUT = ROOT .. OUT end
local ROW = tonumber(os.getenv('V15F_ROW') or '0', 10) or 0
local COL = tonumber(os.getenv('V15F_COL') or '0', 10) or 0
local TAG = 'r' .. ROW .. 'c' .. COL

local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local o = cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if o then o:write_direct_u16(a, v) end end
local raw = assert(io.open(ROOT .. 'delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10', 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
assert(p:read_direct_u16(0x782a0) == 0x4ef9, 'ROM3 sem hook')

local function b(a) return p:read_u8(a) end
local function w(a) return p:read_u16(a) end
local function name()
  local s = ''
  for i = 0, 7 do s = s .. string.char(b(0xff7ad4 + i)) end
  return s:gsub('%s+$', ''):gsub('%-', ''):gsub('%.', '')
end
local MENU_OPEN, MENU_SEL, MENU_TAB = 0xff7f07, 0xff7f08, 0xff7f12
local REV_MODE = 0xff7950
local R2_GOLPE, R2_NCAND, R2_POOL, R2_FMODE = 0xff7ac6, 0xff7ac8, 0xff7ace, 0xff7acf
local CHAR2 = 0xff884e + 0x391

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local p1d, p1u = in0.fields['P1 Down'], in0.fields['P1 Up']
local b1, b3 = in0.fields['P1 Button 1'], in0.fields['P1 Button 3']
local p2r, p2d = in0.fields['P2 Right'], in0.fields['P2 Down']
local start = in2.fields['1 Player Start']

local frame, releases = 0, {}
local function pulse(k, n) k:set_value(1); releases[#releases + 1] = { k = k, at = frame + (n or 4) } end
local function hold(k, v) if v then k:set_value(1) else k:clear_value() end end
local function snap(t)
  pcall(function() manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. t .. '.png') end)
end
local verdict = ''
local function line(t, want, teto)
  print(string.format('V15F %s %-16s f=%d char_p2=%02X ncand=%d open=%d tab=%02X sel=%d | mode=%d golpe=%d fmode=%d pool=%02X nome=%s',
    TAG, t, frame, b(CHAR2), b(R2_NCAND), b(MENU_OPEN), b(MENU_TAB), b(MENU_SEL),
    b(REV_MODE), b(R2_GOLPE), b(R2_FMODE), b(R2_POOL), name()))
  if teto then
    local ok = (b(MENU_SEL) == 5 and b(REV_MODE) == 1 and b(R2_FMODE) == 0)
    verdict = verdict .. string.format('  %-16s sel=%d teto=USAR(5) mode=%d -> %s\n',
      t, b(MENU_SEL), b(REV_MODE), ok and 'OK' or 'ERRO')
    print('V15F ' .. TAG .. ' CHECK ' .. t .. ' sel=' .. b(MENU_SEL) .. ' esperado=5 '
      .. (ok and 'OK' or 'ERRO'))
  elseif want ~= nil then
    local ok = (b(R2_FMODE) == want and b(MENU_SEL) == 6 and b(MENU_TAB) == 1)
    verdict = verdict .. string.format('  %-16s fmode=%d sel=%d esperado=%d -> %s\n',
      t, b(R2_FMODE), b(MENU_SEL), want, ok and 'OK' or 'ERRO')
    print('V15F ' .. TAG .. ' CHECK ' .. t .. ' fmode=' .. b(R2_FMODE) .. ' sel=' .. b(MENU_SEL)
      .. ' esperado=' .. want .. ' ' .. (ok and 'OK' or 'ERRO'))
  end
  io.flush()
end

local WAIT = 40
local sel = {}
for i = 1, ROW do sel[#sel + 1] = { f = 2180 + i * 30, act = function() pulse(p2d, 4) end } end
for i = 1, COL do sel[#sel + 1] = { f = 2400 + i * 30, act = function() pulse(p2r, 4) end } end
sel[#sel + 1] = { f = 2900, act = function() pulse(p2d, 4) end }   -- igual ao QA V14b
sel[#sel + 1] = { f = 3050, act = function() pulse(p2d, 4) end }
sel[#sel + 1] = { f = 3200, act = function() pulse(p2r, 4) end }

local seq = {
  { k = 'start_hold', hold = true }, { k = 'wait', n = 50 },
  { k = 'start_hold', hold = false }, { k = 'wait', n = 60 },
  { k = 'shot', t = '1-treino', tag = 'TREINO' },
  { k = 'press', f = b3, n = 4 },  { k = 'wait', n = WAIT },      -- atalho: aba DUMMY
  { k = 'press', f = p1d, n = 4 }, { k = 'wait', n = WAIT },      -- POS
  { k = 'press', f = p1d, n = 4 }, { k = 'wait', n = WAIT },      -- DIR
  { k = 'press', f = p1d, n = 4 }, { k = 'wait', n = WAIT },      -- REV
  { k = 'press', f = b1, n = 4 },  { k = 'wait', n = WAIT },      -- DESLIGA -> FIXO
  { k = 'shot', t = '2-dummy-fixo-6linhas', tag = 'FIXO_6_LINHAS' },
  { k = 'press', f = b1, n = 4 },  { k = 'wait', n = WAIT },      -- FIXO -> ALEAT (7 linhas)
  { k = 'shot', t = '3-aleat-7linhas', tag = 'ALEAT_7_LINHAS' },
  { k = 'press', f = p1d, n = 4 }, { k = 'wait', n = WAIT },      -- GOLPE
  { k = 'press', f = p1d, n = 4 }, { k = 'wait', n = WAIT },      -- USAR
  { k = 'press', f = p1d, n = 4 }, { k = 'wait', n = WAIT },      -- FORCA
  { k = 'shot', t = '4-forca-aleat', tag = 'FORCA_ALEAT', want = 0 },
  { k = 'press', f = b1, n = 4 },  { k = 'wait', n = WAIT },      -- FRACO
  { k = 'shot', t = '5-forca-fraco', tag = 'FORCA_FRACO', want = 1 },
  { k = 'press', f = b1, n = 4 },  { k = 'wait', n = WAIT },      -- MEDIO
  { k = 'shot', t = '6-forca-medio', tag = 'FORCA_MEDIO', want = 2 },
  { k = 'press', f = b1, n = 4 },  { k = 'wait', n = WAIT },      -- FORTE
  { k = 'shot', t = '7-forca-forte', tag = 'FORCA_FORTE', want = 3 },
  { k = 'press', f = b1, n = 4 },  { k = 'wait', n = WAIT },      -- volta a ALEAT
  { k = 'shot', t = '8-forca-volta', tag = 'FORCA_VOLTA_ALEAT', want = 0 },
  { k = 'press', f = p1u, n = 4 }, { k = 'wait', n = WAIT },      -- USAR
  { k = 'press', f = p1u, n = 4 }, { k = 'wait', n = WAIT },      -- GOLPE
  { k = 'press', f = p1u, n = 4 }, { k = 'wait', n = WAIT },      -- REV
  { k = 'press', f = b1, n = 4 },  { k = 'wait', n = WAIT },      -- ALEAT -> DESLIGA
  { k = 'press', f = b1, n = 4 },  { k = 'wait', n = WAIT },      -- DESLIGA -> FIXO (6 linhas)
  { k = 'shot', t = '9-fixo-sem-forca', tag = 'FIXO_SEM_FORCA' },
  { k = 'press', f = p1d, n = 4 }, { k = 'wait', n = WAIT },      -- tente descer:
  { k = 'press', f = p1d, n = 4 }, { k = 'wait', n = WAIT },      -- no FIXO o teto
  { k = 'press', f = p1d, n = 4 }, { k = 'wait', n = WAIT },      -- e a linha 5 (USAR)
  { k = 'press', f = p1d, n = 4 }, { k = 'wait', n = WAIT },
  { k = 'shot', t = '10-fixo-teto-6', tag = 'FIXO_TETO', teto = true },
  { k = 'end' },
}

local i, until_frame, pi, started = 1, nil, 1, false
local function advance()
  local s = seq[i]; i = i + 1
  if s.k == 'wait' then until_frame = frame + s.n
  elseif s.k == 'press' then pulse(s.f, s.n or 4); until_frame = frame + WAIT
  elseif s.k == 'start_hold' then hold(start, s.hold); until_frame = frame + (s.n or 20)
  elseif s.k == 'shot' then snap(s.t); line(s.tag, s.want, s.teto); until_frame = frame + WAIT
  elseif s.k == 'end' then
    print('V15F ' .. TAG .. ' VEREDITO\n' .. verdict)
    print('V15F ' .. TAG .. ' FIM sel=' .. b(MENU_SEL) .. ' fmode=' .. b(R2_FMODE)
      .. ' pool=' .. string.format('%02X', b(R2_POOL)) .. ' (esperado: FORCA some no FIXO)')
    print('V15F ' .. TAG .. ' RESUMO'); manager.machine:exit()
  end
end

emu.register_frame_done(function()
  frame = frame + 1
  for j = #releases, 1, -1 do
    if frame >= releases[j].at then releases[j].k:clear_value(); table.remove(releases, j) end
  end
  if not started then
    if frame == 1100 or frame == 1120 then pulse(coin, 6) end
    if frame == 1160 then pulse(s1, 6) end
    if frame == 1240 then pulse(s2, 6) end
    while pi <= #sel and frame >= sel[pi].f do sel[pi].act(); pi = pi + 1 end
    if w(0xff8008) == 0x0a and frame > 1500 then
      started = true; until_frame = frame + 90
      print('V15F ' .. TAG .. ' LUTA f=' .. frame .. ' char_p2=' .. string.format('%02X', b(CHAR2)))
      io.flush(); advance()
    elseif frame > 9000 then print('V15F ' .. TAG .. ' FAIL_NOFIGHT'); manager.machine:exit() end
  else
    if until_frame and frame >= until_frame then advance() end
  end
  if frame > 12000 then print('V15F ' .. TAG .. ' TIMEOUT'); manager.machine:exit() end
end)
