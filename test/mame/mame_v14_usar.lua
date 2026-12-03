-- QA V14b: prova visual da linha USAR (SIM/NAO) para varios personagens.
-- Opera so com manche/botao: seleciona o boneco, abre o menu, poe REV=ALEAT,
-- desce ate GOLPE e USAR e aperta o botao, fotografando cada passo.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local OUT  = os.getenv('V14U_OUT') or (ROOT .. 'reversal_impl/qa/v14/usar/')
if not OUT:match('^/') then OUT = ROOT .. OUT end
local ROW = tonumber(os.getenv('V14U_ROW') or '0', 10) or 0
local COL = tonumber(os.getenv('V14U_COL') or '1', 10) or 1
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
local R2_GOLPE, R2_NCAND, R2_POOL = 0xff7ac6, 0xff7ac8, 0xff7ace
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
local function line(t)
  print(string.format('V14U %s %-14s f=%d char_p2=%02X ncand=%d open=%d tab=%d sel=%d | mode=%d golpe=%d pool=%02X nome=%s',
    TAG, t, frame, b(CHAR2), b(R2_NCAND), b(MENU_OPEN), b(MENU_TAB), b(MENU_SEL),
    b(REV_MODE), b(R2_GOLPE), b(R2_POOL), name()))
  io.flush()
end

local WAIT = 40
local sel = {}
for i = 1, ROW do sel[#sel + 1] = { f = 2180 + i * 30, act = function() pulse(p2d, 4) end } end
for i = 1, COL do sel[#sel + 1] = { f = 2400 + i * 30, act = function() pulse(p2r, 4) end } end
sel[#sel + 1] = { f = 2900, act = function() pulse(b3 == b3 and p2d or p2d, 4) end }   -- confirma o boneco
sel[#sel + 1] = { f = 3050, act = function() pulse(p2d, 4) end }
sel[#sel + 1] = { f = 3200, act = function() pulse(p2r, 4) end }

local seq = {
  { k = 'start_hold', hold = true }, { k = 'wait', n = 50 },
  { k = 'start_hold', hold = false }, { k = 'wait', n = 60 },
  { k = 'shot', t = '1-treino', tag = 'TREINO' },
  { k = 'press', f = b3, n = 4 },  { k = 'wait', n = WAIT },      -- aba DUMMY
  { k = 'shot', t = '2-dummy', tag = 'DUMMY' },
  { k = 'press', f = p1d, n = 4 }, { k = 'wait', n = WAIT },      -- POS
  { k = 'press', f = p1d, n = 4 }, { k = 'wait', n = WAIT },      -- DIR
  { k = 'press', f = p1d, n = 4 }, { k = 'wait', n = WAIT },      -- REV
  { k = 'shot', t = '3-rev-fixo', tag = 'NAO_ALEAT_AINDA' },
  { k = 'press', f = b1, n = 4 },  { k = 'wait', n = WAIT },      -- FIXO
  { k = 'press', f = b1, n = 4 },  { k = 'wait', n = WAIT },      -- ALEAT
  { k = 'shot', t = '4-aleat', tag = 'REV_ALEAT' },
  { k = 'press', f = p1d, n = 4 }, { k = 'wait', n = WAIT },      -- GOLPE
  { k = 'shot', t = '5-golpe', tag = 'GOLPE' },
  { k = 'press', f = p1d, n = 4 }, { k = 'wait', n = WAIT },      -- USAR
  { k = 'shot', t = '6-usar-sim', tag = 'USAR_SIM' },
  { k = 'press', f = b1, n = 4 },  { k = 'wait', n = WAIT },      -- -> NAO
  { k = 'shot', t = '7-usar-nao', tag = 'USAR_NAO' },
  { k = 'press', f = b1, n = 4 },  { k = 'wait', n = WAIT },      -- -> SIM de novo
  { k = 'shot', t = '8-usar-sim2', tag = 'USAR_SIM_DE_NOVO' },
  { k = 'press', f = p1u, n = 4 }, { k = 'wait', n = WAIT },      -- volta GOLPE
  { k = 'press', f = b1, n = 4 },  { k = 'wait', n = WAIT },      -- proxima candidata
  { k = 'shot', t = '9-golpe-1', tag = 'GOLPE_1' },
  { k = 'press', f = p1d, n = 4 }, { k = 'wait', n = WAIT },      -- USAR
  { k = 'press', f = b1, n = 4 },  { k = 'wait', n = WAIT },      -- desmarca
  { k = 'shot', t = '10-final', tag = 'POOL_FINAL' },
  { k = 'end' },
}

local i, until_frame, pi, started, fin = 1, nil, 1, false, false
local function advance()
  local s = seq[i]; i = i + 1
  if s.k == 'wait' then until_frame = frame + s.n
  elseif s.k == 'press' then pulse(s.f, s.n or 4); until_frame = frame + WAIT
  elseif s.k == 'start_hold' then hold(start, s.hold); until_frame = frame + (s.n or 20)
  elseif s.k == 'shot' then snap(s.t); line(s.tag); until_frame = frame + WAIT
  elseif s.k == 'end' then
    print('V14U ' .. TAG .. ' RESUMO ncand=' .. b(R2_NCAND) .. ' pool_final=' .. string.format('%02X', b(R2_POOL))
      .. ' (esperado: dois bits a menos que ' .. string.format('%02X', (2 ^ b(R2_NCAND)) - 1) .. ')')
    print('V14U ' .. TAG .. ' FIM'); manager.machine:exit()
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
      print('V14U ' .. TAG .. ' LUTA f=' .. frame .. ' char_p2=' .. string.format('%02X', b(CHAR2)))
      io.flush(); advance()
    elseif frame > 9000 then print('V14U ' .. TAG .. ' FAIL_NOFIGHT'); manager.machine:exit() end
  else
    if until_frame and frame >= until_frame and not fin then advance() end
  end
  if frame > 11000 then print('V14U ' .. TAG .. ' TIMEOUT'); manager.machine:exit() end
end)
