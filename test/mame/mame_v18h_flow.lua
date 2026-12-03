-- V18h: sonda do fluxo REAL de ficha no ghost, exatamente como o usuario relatou:
--   "apos a gravacao se eu apertar ficha ele para e nao grava novamente e nem
--    toca o replay anterior".
-- Comportamento exigido nesta rodada:
--   2 fichas  -> GRAVA por cima (apaga o anterior), quantas vezes quiser
--   1 ficha   -> para de gravar e TOCA; em TOCANDO, 1 ficha = PARA
--   depois de PARA, 1 ficha -> TOCA o replay anterior (uma vez, ou em loop se
--   LOOP=SIM no menu); ao PARAR, o replay nao pode recomecar sozinho
-- Cada toque e confirmado na porta (0x804020) e reenviado ate 4x, porque o pulso
-- sintetico do MAME as vezes nao chega (visto no traco da V18f: in2=ffff).
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local OUT = os.getenv('V18H_OUT') or (ROOT .. 'reversal_impl/qa/v18h/')
local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local _o = cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if _o then _o:write_direct_u16(a, v) end end
local raw = assert(io.open(ROOT .. 'delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10', 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
assert(p:read_direct_u16(0x782a0) == 0x4ef9, 'ROM3 sem hook')

local ports = manager.machine.ioport.ports
local in0, in1, in2 = ports[':IN0'], ports[':IN1'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local coin2 = in2.fields['Coin 2']
local P1R, P1D = in0.fields['P1 Right'], in0.fields['P1 Down']
local P1MP, P1LK, P1HK = in0.fields['P1 Button 2'], in1.fields['P1 Button 4'], in1.fields['P1 Button 6']
local function bt(a) return p:read_u8(a) end
local function wd(a) return p:read_u16(a) end
local function putb(a, v) p:write_u8(a, v); p:write_direct_u8(a, v) end
local GH = { MAGIC = 0xff3000, STATE = 0xff3002, FLAGS = 0xff3003, ERR = 0xff3004,
             BANNER = 0xff3005, LEN = 0xff3006, POS = 0xff3008, CAP = 0xff300a,
             SEQ = 0xff300c, COIN = 0xff3010, CTIMER = 0xff3011, FRESH = 0xff3012 }
local IN2W, HP1, HP2 = 0x804020, 0xff8478, 0xff8878
local WIN = 60                       -- GH_WIN_COIN na V18h
local function coinbit() return math.floor(wd(IN2W) / 0x1000) % 2 == 0 end
local function yes(v) if v then return 'true' end return 'false' end

local frame, t0 = 0, nil
local rel, hpsave = {}, nil
local shotn = 0
local function shot(tag)
  shotn = shotn + 1
  pcall(function()
    manager.machine.screens[':screen']:snapshot(OUT .. string.format('%02d', shotn) .. '-' .. tag .. '.png')
  end)
end
local function log(fmt, ...) io.write('V18H ' .. string.format(fmt, ...) .. '\n'); io.flush() end

-- ==== interpretador sequencial: um passo por vez; `after` e fila de temporizadores
-- ==== independente (para os inputs do roteiro), `sched` e o unico "esperar e seguir".
local prog, pi, waiting, timers = {}, 0, nil, {}
local function sched(d, fn) waiting = { u = (frame - t0) + d, fn = fn } end
local function after(d, fn) timers[#timers + 1] = { u = (frame - t0) + d, fn = fn } end
local function step(fn) prog[#prog + 1] = fn end
local finish
local function advance()
  pi = pi + 1
  if pi <= #prog then prog[pi]() else finish() end
end

local res, wraps, moveframes, lastpos = {}, 0, 0, nil
local function setflag(k, v) if v then res[k] = true end end

local function tap(name, cb)
  local tries = 0
  local function attempt()
    tries = tries + 1
    -- O MAME as vezes descarta o pulso curto de ficha (ja medido na V18f:
    -- in2=ffff logo depois de set_value).  Aqui o hold cresce com a tentativa e,
    -- a partir da terceira, usa tambem a segunda linha de ficha - a maquina da
    -- ROM escuta Coin1|Coin2 (mascara 0x3000), entao qualquer uma vale um toque.
    local holdf = 6 + tries * 6
    local k = (tries >= 3) and coin2 or coin
    k:set_value(1); rel[#rel + 1] = { k = k, r = frame + holdf }
    sched(math.floor(holdf / 2), function()
      local ok = coinbit()
      log('TAP %-10s tentativa=%d linha=%s hold=%d in2=%04x na_porta=%s state=%d len=%d pos=%d ctimer=%d err=%d',
          name, tries, (k == coin2) and 'Coin2' or 'Coin1', holdf, wd(IN2W), yes(ok),
          bt(GH.STATE), wd(GH.LEN), wd(GH.POS), bt(GH.CTIMER), bt(GH.ERR))
      if ok then cb(tries)
      elseif tries < 6 then sched(12, attempt)
      else log('TAP %-10s PERDIDO (6 tentativas, a porta nunca viu a ficha)', name); cb(nil) end
    end)
  end
  attempt()
end
local function hold(k, d) k:set_value(1); rel[#rel + 1] = { k = k, r = frame + d } end
local function press(k) k:set_value(1); rel[#rel + 1] = { k = k, r = frame + 6 } end

-- Roda por `d` frames amostrando a maquina; conta wraps do loop e frames em que
-- o ghost estava de fato tocando (o boneco recebendo input gravado).
local function watch(d, label)
  local i = 0
  local function once()
    i = i + 1
    local st, pos = bt(GH.STATE), wd(GH.POS)
    if st == 2 then
      moveframes = moveframes + 1
      if lastpos and pos < lastpos then wraps = wraps + 1 end
      lastpos = pos
    else
      lastpos = nil
    end
    if i % 40 == 0 then
      log('  %s t=%d state=%d len=%d pos=%d wraps=%d banner=%d', label, i, st, wd(GH.LEN), pos, wraps, bt(GH.BANNER))
    end
    if i < d then sched(1, once) else advance() end
  end
  once()
end

finish = function()
  local ok = res.grava and res.toca and res.loop and res.para and res.cancela
      and res.regrava and res.uma_vez and res.replay_off and moveframes > 40
  log('VEREDITO %s grava=%s toca=%s uma_vez=%s replay_off=%s para=%s cancela=%s regrava=%s loop_wraps=%d replay_on=%s frames_tocando=%d',
      yes(ok), yes(res.grava), yes(res.toca), yes(res.uma_vez), yes(res.replay_off),
      yes(res.para), yes(res.cancela), yes(res.regrava), wraps, yes(res.replay_on), moveframes)
  log('ESTADO_FINAL state=%d len=%d pos=%d err=%d flags=%d seq=%d magic=%04x',
      bt(GH.STATE), wd(GH.LEN), wd(GH.POS), bt(GH.ERR), bt(GH.FLAGS), wd(GH.SEQ), wd(GH.MAGIC))
  manager.machine:exit()
end

-- ============================== ROTEIRO =====================================
-- Ordem escolhida de proposito: as medicoes criticas (toque simples = replay)
-- vem enquanto os pulsos sinteticos de ficha ainda chegam a porta; a fase de
-- loop longo, que ocupa muitos frames, fica por ultimo.
--   FASE 1 (LOOP=NAO): 2 fichas grava -> 1 ficha toca -> roda uma vez e para ->
--                      1 ficha toca de novo -> 1 ficha para -> 90 frames sem
--                      ficha continuam parado
--   FASE 2 (LOOP=SIM): 2 fichas regravam por cima -> 1 ficha toca -> enrola
--                      (wrap) -> 1 ficha para -> 1 ficha toca de novo
step(function()
  putb(GH.FLAGS, 0)                       -- LOOP desligado no menu
  log('SETUP LOOP=NAO flags=%d state=%d len=%d err=%d', bt(GH.FLAGS), bt(GH.STATE), wd(GH.LEN), bt(GH.ERR))
  advance()
end)

-- ---- FASE 1: duas fichas abrem a gravacao --------------------------------
step(function()
  tap('1-grava1', function(g1)
    if not g1 then advance() return end
    sched(WIN - 20, function()
      tap('1-grava2', function(g2)
        if not g2 then advance() return end
        sched(10, function()
          local st, len = bt(GH.STATE), wd(GH.LEN)
          log('F1 duas fichas: state=%d len=%d ctimer=%d err=%d (esperado 1 = GRAVANDO)', st, len, bt(GH.CTIMER), bt(GH.ERR))
          setflag('grava', st == 1)
          advance()
        end)
      end)
    end)
  end)
end)
step(function()                            -- conteudo do record
  hold(P1R, 60); press(P1MP)
  after(20, function() press(P1LK) end)
  after(40, function() hold(P1D, 40); press(P1HK) end)
  after(90, function() press(P1MP) end)
  sched(150, function()
    log('F1 gravado: state=%d len=%d pos=%d', bt(GH.STATE), wd(GH.LEN), wd(GH.POS))
    advance()
  end)
end)

-- ---- uma ficha durante a gravacao toca ------------------------------------
step(function()
  tap('1-toca', function(g)
    sched(12, function()
      local st = bt(GH.STATE)
      log('F1 uma ficha gravando: state=%d len=%d (esperado 2 = TOCANDO)', st, wd(GH.LEN))
      setflag('toca', st == 2)
      if st == 2 then shot('loop-off-tocando') end
      advance()
    end)
  end)
end)

-- ---- com LOOP=NAO a tocada roda uma vez e para ---------------------------
step(function()
  local n, was = 0, false
  local function once()
    n = n + 1
    local st = bt(GH.STATE)
    if st == 2 then was = true end
    if st == 0 and was then
      log('F1 tocada terminou sozinha em t=%d (len=%d pos=%d) -> PARADO', n, wd(GH.LEN), wd(GH.POS))
      setflag('uma_vez', true)
      advance()
      return
    end
    if n < 420 then sched(1, once)
    else log('F1: a tocada nao terminou em 420 frames (len=%d pos=%d state=%d)', wd(GH.LEN), wd(GH.POS), bt(GH.STATE)); advance() end
  end
  once()
end)

-- ---- A MEDICAO PEDIDA: parado + uma ficha = toca o replay anterior -------
step(function()
  tap('1-replay', function(g)
    sched(WIN + 30, function()
      local st = bt(GH.STATE)
      log('F1 uma ficha em PARADO, janela expirada: state=%d len=%d pos=%d (esperado 2 = TOCANDO DE NOVO)',
          st, wd(GH.LEN), wd(GH.POS))
      setflag('replay_off', st == 2)
      if st == 2 then shot('loop-off-replay') end
      advance()
    end)
  end)
end)

-- ---- e uma ficha para; parar NAO pode reativar o replay sozinho ----------
step(function()
  tap('1-parar', function(g)
    sched(12, function()
      local st, ct = bt(GH.STATE), bt(GH.CTIMER)
      log('F1 uma ficha tocando: state=%d ctimer=%d (esperado 0 e janela cancelada)', st, ct)
      setflag('para', st == 0)
      setflag('cancela', st == 0 and ct == 0)
      advance()
    end)
  end)
end)
step(function()
  sched(90, function()
    local st = bt(GH.STATE)
    log('F1 90 frames sem ficha depois de PARAR: state=%d (tem que continuar 0)', st)
    if st ~= 0 then res.cancela = nil end
    advance()
  end)
end)

-- ---- FASE 2: LOOP ligado, regravacao por cima ----------------------------
step(function()
  putb(GH.FLAGS, 1)
  log('F2 LOOP=SIM flags=%d state=%d len=%d', bt(GH.FLAGS), bt(GH.STATE), wd(GH.LEN))
  advance()
end)
step(function()
  tap('2-grava1', function(g1)
    if not g1 then advance() return end
    sched(WIN - 25, function()
      tap('2-grava2', function(g2)
        if not g2 then advance() return end
        sched(10, function()
          local st, len = bt(GH.STATE), wd(GH.LEN)
          log('F2 duas fichas depois de tudo: state=%d len=%d (esperado 1 e len pequeno = apagou o anterior)', st, len)
          setflag('regrava', st == 1 and len < 40)
          if st == 1 then shot('regravando') end
          advance()
        end)
      end)
    end)
  end)
end)
step(function()
  hold(P1D, 50); press(P1MP)
  after(30, function() hold(P1R, 70); press(P1HK) end)
  after(80, function() press(P1LK) end)
  sched(130, function()
    log('F2 gravado: state=%d len=%d', bt(GH.STATE), wd(GH.LEN))
    advance()
  end)
end)
step(function()
  tap('2-toca', function(g)
    sched(12, function()
      local st = bt(GH.STATE)
      log('F2 uma ficha gravando: state=%d (esperado 2)', st)
      if st == 2 then shot('loop-on-tocando') end
      advance()
    end)
  end)
end)
step(function() watch(300, 'F2_loop') end)
step(function()
  setflag('loop', wraps >= 1)
  log('F2 loop: wraps=%d state=%d len=%d', wraps, bt(GH.STATE), wd(GH.LEN))
  advance()
end)
step(function()
  tap('2-parar', function(g)
    sched(12, function()
      local st, ct = bt(GH.STATE), bt(GH.CTIMER)
      log('F2 uma ficha tocando: state=%d ctimer=%d', st, ct)
      if st == 0 and ct == 0 then setflag('para', true) end
      advance()
    end)
  end)
end)
step(function()
  tap('2-replay', function(g)
    sched(WIN + 30, function()
      local st = bt(GH.STATE)
      log('F2 uma ficha em PARADO (LOOP=SIM): state=%d pos=%d (esperado 2 = TOCANDO DE NOVO)', st, wd(GH.POS))
      setflag('replay_on', st == 2)
      if st == 2 then shot('loop-on-replay') end
      advance()
    end)
  end)
end)
step(function()
  sched(200, function()
    log('F2 depois de 200 frames: state=%d len=%d pos=%d wraps=%d err=%d banner=%d',
        bt(GH.STATE), wd(GH.LEN), wd(GH.POS), wraps, bt(GH.ERR), bt(GH.BANNER))
    advance()
  end)
end)
-- ============================== BOOT / LUTA ==================================
emu.register_frame_done(function()
  frame = frame + 1
  for j = #rel, 1, -1 do
    if frame >= rel[j].r then rel[j].k:clear_value(); table.remove(rel, j) end
  end
  if t0 == nil then
    if frame == 1100 or frame == 1120 then coin:set_value(1); rel[#rel + 1] = { k = coin, r = frame + 6 } end
    if frame == 1160 then s1:set_value(1); rel[#rel + 1] = { k = s1, r = frame + 6 } end
    if frame == 1240 then
      s2:set_value(1); rel[#rel + 1] = { k = s2, r = frame + 6 }
      putb(0xff87df, 0x0a); putb(0xff8bdf, 0x0a)
    end
    if wd(0xff8008) == 0x0a and frame > 3200 then
      t0 = frame
      hpsave = { wd(HP1), wd(HP2) }
      log('LUTA f=%d vida=%d/%d', frame, hpsave[1], hpsave[2])
      advance()
    end
    if frame > 22000 then log('VEREDITO FAIL (luta nunca iniciou)'); manager.machine:exit() end
    return
  end
  if hpsave then p:write_u16(HP1, hpsave[1]); p:write_u16(HP2, hpsave[2]) end
  for j = #timers, 1, -1 do
    if timers[j].u <= frame - t0 then local fn = timers[j].fn; table.remove(timers, j); fn() end
  end
  if waiting and (frame - t0) >= waiting.u then
    local fn = waiting.fn; waiting = nil; fn()
  end
end)
