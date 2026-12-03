-- V18f: prova do MULTI-CICLO do ghost guiada por ESTADO (item 4 do usuario:
-- "grava 1 vez, depois nao deixa gravar de novo nem tocar; basta entrar no menu
-- e da ruim").  Cada passo aperta a ficha e SO avanca quando a maquina do ghost
-- mostra o estado esperado, com orcamento de frames - sem contar frames às cegas.
-- Passos: A grava/toca/para -> B regrava (sobrescreve) -> menu no meio ->
-- C regrava depois do menu -> D toca -> menu de novo -> E regrava e toca.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local _o = cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if _o then _o:write_direct_u16(a, v) end end
local raw = assert(io.open(ROOT .. 'delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10', 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
assert(p:read_direct_u16(0x782a0) == 0x4ef9, 'ROM3 sem hook')
local ports = manager.machine.ioport.ports
local in0, in1, in2 = ports[':IN0'], ports[':IN1'], ports[':IN2']
local coin, coin2, s1 = in2.fields['Coin 1'], in2.fields['Coin 2'], in2.fields['1 Player Start']
local which = 1
local function acoin() which = 3 - which; return which == 1 and coin or coin2 end
local s2 = in2.fields['2 Players Start']
local P1R, P1D = in0.fields['P1 Right'], in0.fields['P1 Down']
local P1MP, P1LK, P1HK = in0.fields['P1 Button 2'], in1.fields['P1 Button 4'], in1.fields['P1 Button 6']
local function bt(a) return p:read_u8(a) end
local function wd(a) return p:read_u16(a) end
local GH = { MAGIC = 0xff3000, STATE = 0xff3002, FLAGS = 0xff3003, ERR = 0xff3004,
             BANNER = 0xff3005, LEN = 0xff3006, POS = 0xff3008, SEQ = 0xff300c,
             COIN = 0xff3010, CTIMER = 0xff3011 }
local MENU_OPEN = 0xff7f07
local HP1, HP2 = 0xff8478, 0xff8878

local frame, t0 = 0, nil
local rel, pending = {}, {}
local function later(d, fn) pending[#pending + 1] = { at = frame + d, fn = fn } end
local function press(k, gap)
  k:set_value(1); rel[#rel + 1] = { k = k, r = frame + (gap or 8) }
end
local function keep(k, v) if v then k:set_value(1) else k:clear_value() end end
local function S() return { state = bt(GH.STATE), len = wd(GH.LEN), pos = wd(GH.POS),
                            err = bt(GH.ERR), ctimer = bt(GH.CTIMER), coinlvl = bt(GH.COIN),
                            magic = wd(GH.MAGIC), menu = bt(MENU_OPEN), seq = wd(GH.SEQ) } end
local npass, nfail, steps = 0, 0, {}
local tracing = true
local function step(name, act, want, budget, settle)
  steps[#steps + 1] = { name = name, act = act, want = want, budget = budget or 120,
                        settle = settle or 6, retry = string.find(name, 'ficha') or
                        string.find(name, 'gravar') or string.find(name, 'tocar') or
                        string.find(name, 'parar') or string.find(name, 'sobrescrever') or
                        string.find(name, 'reset') }
end
local cur, deadline, oknow = nil, 0, false
local function advance()
  cur = table.remove(steps, 1)
  if not cur then
    io.write(string.format('V18ST RESUMO pass=%d fail=%d estado=%d len=%d err=%d seq=%d\n',
      npass, nfail, bt(GH.STATE), wd(GH.LEN), bt(GH.ERR), wd(GH.SEQ)))
    io.write(nfail == 0 and 'V18ST RESULTADO PASS\n' or 'V18ST RESULTADO FAIL\n')
    io.flush(); manager.machine:exit(); return
  end
  if cur.act then cur.act() end
  deadline = frame + cur.settle + cur.budget
  io.write(string.format('V18ST PASSO %s (acoes disparadas)\n', cur.name)); io.flush()
end

local function setup()
  local function coinPair(tag, want)                    -- ficha + ficha na janela
    step(tag, function()
      local c1 = acoin(); press(c1, 10)
      later(26, function() press(acoin(), 10) end)
    end, want or function(s) return s.state == 1 and s.len < 25 and s.err == 0
      and s.magic == 0x4748 end, 240, 4)
  end
  local function coinStep(tag, want)                     -- uma ficha sozinha
    step(tag, function() press(acoin(), 10) end, want, 200, 6)
  end
  local function menuOpen(tag)
    step(tag, function() keep(s1, true); later(60, function() keep(s1, false) end) end,
      function(s) return s.menu ~= 0 end, 200, 8)
  end
  local function menuClose(tag)
    step(tag, function() keep(s1, true); later(26, function() keep(s1, false) end) end,
      function(s) return s.menu == 0 end, 200, 8)
  end
  -- A: primeiro ciclo completo
  coinPair('A:gravar')
  step('A:manche', function() keep(P1R, true) end, function(s) return s.len > 90 end, 300)
  step('A:botao', function() keep(P1R, false); press(P1MP, 10); press(P1LK, 10) end,
      function(s) return s.len > 140 end, 240)
  coinStep('A:tocar', function(s) return s.state == 2 end)
  step('A:tocado', nil, function(s) return s.pos > 50 end, 220)
  coinStep('A:parar', function(s) return s.state == 0 end)
  -- B: regravar SEM mexer no menu  (sobrescrever o record)
  coinPair('B:sobrescrever')
  step('B:manche', function() keep(P1D, true) end, function(s) return s.len > 100 end, 300)
  step('B:botao', function() keep(P1D, false); press(P1HK, 10) end,
      function(s) return s.len > 140 end, 240)
  coinStep('B:tocar', function(s) return s.state == 2 and s.len > 140 end)
  step('B:tocado', nil, function(s) return s.pos > 40 end, 220)
  -- MENU durante a tocada: o ghost tem de PAUSAR (nao perder o record)
  menuOpen('M:abrir')
  step('M:pausa', nil, function(s) return s.err == 0 and s.magic == 0x4748 end, 60)
  menuClose('M:fechar')
  step('M:vivo', nil, function(s) return s.len > 140 end, 60)
  -- C: regravar depois do menu  <<< o relato do usuario
  coinStep('C:reset', function(s) return s.state == 0 end, 200)
  coinPair('C:gravar')
  step('C:manche', function() keep(P1R, true) end, function(s) return s.len > 90 end, 300)
  step('C:botao', function() keep(P1R, false); press(P1MP, 10); press(P1HK, 10) end,
      function(s) return s.len > 130 end, 240)
  coinStep('C:tocar', function(s) return s.state == 2 and s.len > 130 end)
  step('C:tocado', nil, function(s) return s.pos > 40 end, 220)
  -- D: menu de novo, mais uma gravacao e uma tocada
  coinStep('D:parar', function(s) return s.state == 0 end, 200)
  menuOpen('D:abrir')
  menuClose('D:fechar')
  coinPair('D:gravar')
  step('D:manche', function() keep(P1D, true); press(P1LK, 10) end,
      function(s) return s.len > 100 end, 300)
  coinStep('D:tocar', function(s) return s.state == 2 and s.len > 100 end)
  step('D:final', function() keep(P1D, false) end,
      function(s) return s.pos > 40 and s.err == 0 and s.magic == 0x4748 end, 240)
  advance()
end

emu.register_frame_done(function()
  frame = frame + 1
  for j = #rel, 1, -1 do
    if frame >= rel[j].r then rel[j].k:clear_value(); table.remove(rel, j) end
  end
  if t0 == nil then
    if frame == 1100 or frame == 1120 then press(acoin(), 8) end
    if frame == 1160 then press(s1, 8) end
    if frame == 1240 then press(s2, 8) end
    if wd(0xff8008) == 0x0a and frame > 3200 then
      t0 = frame
      io.write('V18ST LUTA f=' .. frame .. ' ids=' .. string.format('%02x/%02x', bt(0xff87df), bt(0xff8bdf)) .. '\n')
      io.flush(); setup()
    end
    if frame > 15000 then io.write('V18ST RESULTADO FAIL (sem luta)\n'); io.flush(); manager.machine:exit() end
    return
  end
  p:write_u16(HP1, 144); p:write_u16(HP2, 144)
  for j = #pending, 1, -1 do
    if frame >= pending[j].at then local fn = pending[j].fn; table.remove(pending, j); fn() end
  end
  if not cur then return end
  local s = S()
  if tracing then
    io.write(string.format('V18TR f=%d in2=%04x coinlvl=%d fval=%s state=%d ctimer=%d pos=%d\n',
      frame, wd(0x804020), s.coinlvl, tostring(coin.value), s.state, s.ctimer, s.pos))
    if frame % 25 == 0 then io.flush() end
  end
  if cur.retry and frame < deadline and frame % 22 == 0 then
    press(acoin(), 10)                          -- ritmo de quem esta apertando a ficha
  end
  if frame < deadline - cur.budget then return end          -- tempo de assentar
  if cur.want(s) then
    npass = npass + 1
    io.write(string.format('V18ST OK   %-14s f=%d state=%d len=%d pos=%d err=%d ctimer=%d menu=%d lut=%02x\n',
      cur.name, frame, s.state, s.len, s.pos, s.err, s.ctimer, s.menu, wd(0xff8008)))
    io.flush(); advance()
  elseif frame >= deadline then
    nfail = nfail + 1
    io.write(string.format('V18ST FAIL %-14s f=%d state=%d len=%d pos=%d err=%d ctimer=%d coinlvl=%d magic=%04x menu=%d lut=%02x in2=%04x vida=%d/%d\n',
      cur.name, frame, s.state, s.len, s.pos, s.err, s.ctimer, s.coinlvl, s.magic, s.menu,
      wd(0xff8008), wd(0x804020), wd(HP1), wd(HP2)))
    io.flush(); advance()
  end
end)
