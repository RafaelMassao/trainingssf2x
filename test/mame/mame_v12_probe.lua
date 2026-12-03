-- Sonda V12: sequencia de estados do P2 (dummy) em 4 situacoes distintas, com os
-- contadores do motor e as flags de queda.  2 jogadores, P1 controlado pelo script.
--  A) soco leve (dano sem queda)
--  B) varrida (queda limpa)
--  C) sequencia de golpe forte terminando em varrida (fim de combo com queda)
--  D) aproximacao + soco medio colado (tentativa de agarron do P1 no dummy)
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local OUT  = os.getenv('V12_OUT') or (ROOT .. 'reversal_impl/qa/v12/probe/')
if not OUT:match('^/') then OUT = ROOT .. OUT end
local TAG = os.getenv('V12_TAG') or 'p0'

local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local o = cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if o then o:write_direct_u16(a, v) end end
local raw = assert(io.open(ROOT .. 'delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10', 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
assert(p:read_direct_u16(0x782a0) == 0x4ef9, 'ROM3 sem hook')

local function b(a) return p:read_u8(a) end
local function w(a) return p:read_u16(a) end
local function putb(a, v) p:write_u8(a, v) end
local REV_MODE, REV_TRIGGER, REV_ARM, REV_EPISODE, REV_KNOCK, REV_WINDOW, REV_ONCE = 0xff7950, 0xff7951, 0xff7952, 0xff7953, 0xff7954, 0xff7955, 0xff7959
local D_HOOK, D_APPLY, D_FIRED, D_EPIS, D_EXPIRE, D_SKIP, D_P2OK = 0xff7af0, 0xff7af2, 0xff7af4, 0xff7960, 0xff7af6, 0xff7af8, 0xff796e
local P1, P2 = 0xff844e, 0xff884e

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local function f1(n) return in0.fields[n] end
local L, R, U, Dwn = f1('P1 Left'), f1('P1 Right'), f1('P1 Up'), f1('P1 Down')
local LP, MP, HP, LK, MK, HK = f1('P1 Button 1'), f1('P1 Button 2'), f1('P1 Button 3'), f1('P1 Button 4'), f1('P1 Button 5'), f1('P1 Button 6')
local frame, releases = 0, {}
local p2b = f1('P2 Button 1')
local function pulse(k, n) if not k then return end; k:set_value(1); releases[#releases + 1] = { k = k, at = frame + (n or 4) } end
local function hold(k, v) if not k then return end; if v then k:set_value(1) else k:clear_value() end end

local function row(lbl)
  io.write(string.format('V12P %s %s f=%d st1=%02X st2=%02X f49_1=%02X f49_2=%02X hp1=%04X hp1s=%04X hp2=%04X hp2s=%04X | ARM=%d WIN=%d EPI=%d KNOCK=%d ONCE=%d | hook=%d p2ok=%d apply=%d fired=%d exp=%d skip=%d | in2=%02X/%02X x1=%04X x2=%04X\n',
    TAG, lbl, frame, b(P1 + 3), b(P2 + 3), b(P1 + 0x49), b(P2 + 0x49),
    w(P1 + 0x2A), w(P1 + 0x2C), w(P2 + 0x2A), w(P2 + 0x2C),
    b(REV_ARM), b(REV_WINDOW), b(REV_EPISODE), b(REV_KNOCK), b(REV_ONCE),
    w(D_HOOK), w(D_P2OK), w(D_APPLY), w(D_FIRED), w(D_EXPIRE), w(D_SKIP),
    b(P2 + 0x392), b(P2 + 0x394), w(P1 + 6), w(P2 + 6)))
  io.flush()
end

-- plano: cada acao e (frame_rel, duracao, nome, funcao de input)
local plan = {}
local function at(f, name, fn, dur) plan[#plan + 1] = { f = f, name = name, fn = fn, dur = dur or 6 } end
at(120, 'A_soco_leve', function() pulse(LP, 4) end)
at(320, 'B_varrida', function() hold(Dwn, true); pulse(HK, 4) end, 8)
at(700, 'C1_forte', function() pulse(HP, 4) end)
at(716, 'C2_forte', function() pulse(HP, 4) end)
at(732, 'C3_varrida', function() hold(Dwn, true); pulse(HK, 4) end, 8)
at(1050, 'D_aproxima', function() hold(R, true) end, 40)
at(1100, 'D_agarron_MP', function() pulse(MP, 4) end)
at(1160, 'D_agarron_HP', function() pulse(HP, 4) end)

local mode, t0, pi = 'boot', nil, 1
local down_until = 0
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
    if w(0xff8008) == 0x0a and frame > 1500 then
      mode = 'fight'; t0 = frame
      putb(REV_MODE, 1)          -- FIXO
      putb(REV_TRIGGER, 0)       -- SEMPRE: rearma a cada contato
      row('START')
    elseif frame > 9000 then print('V12P ' .. TAG .. ' FAIL_NOFIGHT'); manager.machine:exit() end
  else
    local rel = frame - t0
    while pi <= #plan and rel >= plan[pi].f do
      local st = plan[pi]; pi = pi + 1
      row(st.name)
      if st.name:find('varrida') or st.name == 'D_aproxima' then down_until = frame + (st.dur - 1) end
      st.fn()
    end
    if rel >= 120 and rel % 4 == 0 then
      local dx = w(P2 + 6) - w(P1 + 6)
      hold(R, math.abs(dx) > 30 and dx > 0); hold(L, math.abs(dx) > 30 and dx < 0)
    end
    if rel % 2 == 0 and rel < 1300 then row('t' .. rel) end
    if rel > 1350 then row('FIM'); print('V12P ' .. TAG .. ' DONE'); manager.machine:exit() end
  end
end)
    if frame == 2600 then pulse(p2b, 4) end
    if frame == 2680 then pulse(p2b, 4) end
