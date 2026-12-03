-- Sonda V12b: localizar o campo que distingue queda BRANDA de queda ARDUA (e agarrão).
-- Faz um dump de 0x400 bytes do objeto do P2 a cada frame e imprime só os offsets que
-- mudaram, junto do estado.  P2 e escolhido por toques no manche do P2 (V12_ROW/V12_COL).
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local OUT  = os.getenv('V12_OUT') or (ROOT .. 'reversal_impl/qa/v12/diff/')
if not OUT:match('^/') then OUT = ROOT .. OUT end
local TAG = os.getenv('V12_TAG') or 'd0'
local ROW = tonumber(os.getenv('V12_ROW') or '0', 10) or 0
local COL = tonumber(os.getenv('V12_COL') or '0', 10) or 0

local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local o = cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if o then o:write_direct_u16(a, v) end end
local raw = assert(io.open(ROOT .. 'delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10', 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end

local function b(a) return p:read_u8(a) end
local function w(a) return p:read_u16(a) end
local function putb(a, v) p:write_u8(a, v) end
local REV_MODE, REV_TRIGGER, REV_ARM, REV_EPISODE, REV_KNOCK, REV_WINDOW, REV_ONCE, REV_ID, REV_STR =
  0xff7950, 0xff7951, 0xff7952, 0xff7953, 0xff7954, 0xff7955, 0xff7959, 0xff7956, 0xff7957
local D_HOOK, D_APPLY, D_FIRED, D_EPIS, D_EXPIRE, D_SKIP = 0xff7af0, 0xff7af2, 0xff7af4, 0xff7960, 0xff7af6, 0xff7af8
local P1, P2 = 0xff844e, 0xff884e
local N = 0x400

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local function f1(n) return in0.fields[n] end
local L, R, U, Dwn = f1('P1 Left'), f1('P1 Right'), f1('P1 Up'), f1('P1 Down')
local LP, MP, HP, LK, MK, HK = f1('P1 Button 1'), f1('P1 Button 2'), f1('P1 Button 3'), f1('P1 Button 4'), f1('P1 Button 5'), f1('P1 Button 6')
local p2d, p2r, p2b = f1('P2 Down'), f1('P2 Right'), f1('P2 Button 1')
local frame, releases = 0, {}
local function pulse(k, n) if not k then return end; k:set_value(1); releases[#releases + 1] = { k = k, at = frame + (n or 4) } end
local function hold(k, v) if not k then return end; if v then k:set_value(1) else k:clear_value() end end

local plan = {}
for i = 1, ROW do plan[#plan + 1] = { f = 2180 + i * 30, act = function() pulse(p2d, 4) end, tag = 'down' .. i } end
for i = 1, COL do plan[#plan + 1] = { f = 2400 + i * 30, act = function() pulse(p2r, 4) end, tag = 'right' .. i } end
plan[#plan + 1] = { f = 2900, act = function() pulse(p2b, 4) end, tag = 'confirmar_p2' }

-- ataques do P1, com folga entre eles: cada um e (rel_frame, nome, fn, frames_de_down)
local atk = {}
local function at(f, name, fn, dh) atk[#atk + 1] = { f = f, name = name, fn = fn, dh = dh or 0 } end
at(160, 'A_leve',        function() pulse(LP, 4) end)
at(300, 'B_medio',       function() pulse(MP, 4) end)
at(440, 'C_varrida',     function() hold(Dwn, true); pulse(HK, 4) end, 8)
at(620, 'D_forte',       function() pulse(HP, 4) end)
at(800, 'E_pulo_forte',  function() pulse(U, 4); pulse(HP, 4) end)
at(980, 'F_agarrao_MP',  function() pulse(MP, 4) end)
at(1010, 'G_agarrao_HP', function() pulse(HP, 4) end)
at(1200, 'H_varrida2',   function() hold(Dwn, true); pulse(HK, 4) end, 8)

local prev = {}
local function dump()
  local ch = {}
  for i = 0, N - 1 do
    local v = b(P2 + i)
    if prev[i] ~= nil and prev[i] ~= v then ch[#ch + 1] = string.format('%03X:%02X>%02X', i, prev[i], v) end
    prev[i] = v
  end
  return ch
end
local mode, t0, pi, ai, down_until = 'boot', nil, 1, 1, 0
emu.register_frame_done(function()
  frame = frame + 1
  for j = #releases, 1, -1 do
    if frame >= releases[j].at then releases[j].k:clear_value(); table.remove(releases, j) end
  end
  if frame > down_until then hold(Dwn, false) end
  if mode == 'boot' then
    if frame == 1100 then pulse(coin, 6) end
    if frame == 1120 then pulse(coin, 6) end
    if frame == 1160 then pulse(s1, 6) end
    if frame == 1240 then pulse(s2, 6) end
    while pi <= #plan and frame >= plan[pi].f do
      local st = plan[pi]; pi = pi + 1; st.act()
    end
    if w(0xff8008) == 0x0a and frame > 1500 then
      mode = 'fight'; t0 = frame
      putb(REV_MODE, 0)   -- motor desligado: queremos so a fisica do jogo, sem interferencia
      prev = {}
      io.write(string.format('V12D %s LUTA f=%d char_p2=%02X\n', TAG, frame, b(P2 + 0x391)))
      dump()
    elseif frame > 9000 then print('V12D ' .. TAG .. ' FAIL_NOFIGHT'); manager.machine:exit() end
  else
    local rel = frame - t0
    while ai <= #atk and rel >= atk[ai].f do
      local st = atk[ai]; ai = ai + 1
      io.write(string.format('V12D %s %s f=%d rel=%d\n', TAG, st.name, frame, rel))
      if st.dh > 0 then down_until = frame + st.dh - 1 end
      st.fn()
    end
    if rel < 40 then hold(R, false) elseif rel >= 60 and rel < 1300 then
      local dx = w(P2 + 6) - w(P1 + 6)
      hold(R, dx > 24 and dx < 200); hold(L, dx < -24 and dx > -200)
    end
    local ch = dump()
    if #ch > 0 then
      io.write(string.format('V12D %s r=%d st2=%02X hook=%d | %s\n', TAG, rel, b(P2 + 3), w(D_HOOK), table.concat(ch, ' ')))
    end
    if rel > 1350 then print('V12D ' .. TAG .. ' DONE'); manager.machine:exit() end
  end
end)
