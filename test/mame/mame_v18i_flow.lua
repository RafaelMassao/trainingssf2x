-- V18i: sonda do teste de ACEITACAO pedido pelo usuario para o ghost do dummy:
--   "gravar 3, 4, 5 replays diferentes (ex.: replay 1 anda e da soco; para de
--    gravar; toca varias vezes; pressiona ficha duas vezes para gravar o
--    proximo: abaixado e pular; roda varias vezes; apertar ficha novamente:
--    pular para tras com chute fraco; e por ai vai), tanto no modo loop quanto
--    no modo de loop desligado."
-- Além do roteiro de 5 gravacoes com tocadas repetidas entre elas, a sonda
-- confere as duas protecoes novas da V18i:
--   * REBOTE: dois flancos de ficha em < 12 frames valem um toque so (a maquina
--     nao pode abrir gravacao e apagar o record por causa disso);
--   * DESFAZER: gravar e parar com menos de 20 frames devolve a gravacao
--     anterior, que fica intacta na outra metade do buffer.
-- Cada toque e conferido na porta 0x804020 e reenviado, e cada tarefa espera o
-- estado que ela pede antes de seguir (nada de passo cego).
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local OUT = os.getenv('V18I_OUT') or (ROOT .. 'reversal_impl/qa/v18i/')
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
local P1L, P1U, P1LP = in0.fields['P1 Left'], in0.fields['P1 Up'], in0.fields['P1 Button 1']
local P1MP, P1LK, P1HK = in0.fields['P1 Button 2'], in1.fields['P1 Button 4'], in1.fields['P1 Button 6']
-- alguns romsets declaram o manche em campos separados; se 'Left'/'Up' nao
-- existirem, usa os que existem (o que a sonda mede e a maquina da ficha, nao
-- o golpe exato).
if not P1L then P1L = P1R end
if not P1U then P1U = P1D end
if not P1LP then P1LP = P1MP end
local function bt(a) return p:read_u8(a) end
local function wd(a) return p:read_u16(a) end
local function putb(a, v) p:write_u8(a, v); p:write_direct_u8(a, v) end
local GH = { MAGIC = 0xff3000, STATE = 0xff3002, FLAGS = 0xff3003, ERR = 0xff3004,
             BANNER = 0xff3005, LEN = 0xff3006, POS = 0xff3008, CAP = 0xff300a,
             SEQ = 0xff300c, SEEN = 0xff300e, COIN = 0xff3010, CTIMER = 0xff3011,
             FRESH = 0xff3012, XBASE = 0xff7940, XPLEN = 0xff7942, XDBNC = 0xff7944 }
local IN2W, HP1, HP2 = 0x804020, 0xff8478, 0xff8878
local WIN = 75                            -- GH_WIN_COIN na V18i
local DBNC = 3                            -- GH_DBNC (V18j)
local MINREC = 20                         -- GH_MINREC
local function coinbit() return math.floor(wd(IN2W) / 0x1000) % 2 == 0 end
local function yes(v) if v then return 'true' end return 'false' end
local function st() return bt(GH.STATE) end
local function len() return wd(GH.LEN) end
local function base() return wd(GH.XBASE) end

local frame, t0 = 0, nil
local rel, hpsave = {}, nil
local shotn = 0
local function shot(tag)
  shotn = shotn + 1
  pcall(function()
    manager.machine.screens[':screen']:snapshot(OUT .. string.format('%02d', shotn) .. '-' .. tag .. '.png')
  end)
end
local function log(fmt, ...) io.write('V18I ' .. string.format(fmt, ...) .. '\n'); io.flush() end

-- ==== fila de tarefas: cada uma recebe "done" e segue quando quiser ====
local tasks, ti = {}, 0
local timers, waiting = {}, nil
local function sched(d, fn) waiting = { u = (frame - t0) + d, fn = fn } end
local function after(d, fn) timers[#timers + 1] = { u = (frame - t0) + d, fn = fn } end
local function task(fn) tasks[#tasks + 1] = fn end
local finish
local function next_task()
  ti = ti + 1
  if ti <= #tasks then tasks[ti](next_task) else finish() end
end

local res, wraps, moveframes, lastpos = {}, 0, 0, nil
local lens, replays, finfoff, taps_lost = {}, 0, 0, 0
local function setflag(k, v) if v then res[k] = true end end

-- Um toque de ficha, conferido na porta (ate 8 tentativas, hold crescente,
-- Coin2 a partir da 3a).  Retorna o numero da tentativa em cb(n) ou nil.
local function tap(name, cb)
  local tries = 0
  local function attempt()
    tries = tries + 1
    local holdf = 4 + tries * 4
    local k = (tries >= 3) and coin2 or coin
    k:set_value(1); rel[#rel + 1] = { k = k, r = frame + holdf }
    sched(math.floor(holdf / 2), function()
      local ok = coinbit()
      if ok then
        log('TAP %-12s tentativa=%d hold=%d in2=%04x state=%d len=%d pos=%d ctimer=%d dbnc=%d base=%d',
            name, tries, holdf, wd(IN2W), st(), len(), wd(GH.POS), bt(GH.CTIMER), bt(GH.XDBNC), base())
        cb(tries)
      elseif tries < 8 then
        sched(10, attempt)
      else
        taps_lost = taps_lost + 1
        log('TAP %-12s PERDIDO (8 tentativas, in2=%04x)', name, wd(IN2W))
        cb(nil)
      end
    end)
  end
  attempt()
end
local function hold(k, d) k:set_value(1); rel[#rel + 1] = { k = k, r = frame + d } end
local function press(k) k:set_value(1); rel[#rel + 1] = { k = k, r = frame + 6 } end

-- espera (ate lim) que GH_STATE valha want; cb(ok, frames_esperados)
local function wait_state(want, lim, cb)
  local n = 0
  local function once()
    n = n + 1
    if st() == want then cb(true, n) return end
    if n >= lim then cb(false, n) return end
    sched(1, once)
  end
  once()
end

-- ==== acoes de alto nivel, fiéis ao que a mao do usuario faz ====
-- um toque com a maquina parada: arma a janela e, ao estourar, toca.
local function coin_replay(name, cb)
  tap(name, function(g)
    if not g then cb(false) return end
    sched(WIN + 14, function()
      wait_state(2, 40, function(ok, w)
        if ok then replays = replays + 1 end
        cb(ok)
      end)
    end)
  end)
end
-- dois toques dentro da janela: gravar por cima (na outra metade do buffer)
local function coin_record(name, cb)
  tap(name .. '1', function(g1)
    if not g1 then cb(false) return end
    sched(26, function()                       -- 26 < janela de 75 frames
      tap(name .. '2', function(g2)
        if not g2 then cb(false) return end
        wait_state(1, 30, cb)
      end)
    end)
  end)
end
-- conteudo da gravacao: uma sequencia de treino com `d` frames
local function content(fn, d, cb) fn(); sched(d, function() cb() end) end
-- parar a tocada e conferir que ela terminou sozinha (LOOP=NAO)
local function play_until_self_end(cb)
  wait_state(0, 900, function(ok, n)
    if ok then finfoff = finfoff + 1 end
    cb(ok, n)
  end)
end
-- rodar a tocada `k` vezes (LOOP=NAO: cada vez para sozinha; LOOP=SIM: 1 ficha para)
local function play_times(name, k, loop, cb)
  local i = 0
  local function once()
    i = i + 1
    if i > k then cb(true) return end
    coin_replay(name .. i, function(ok)
      if not ok then cb(false) return end
      if loop then
        sched(120, function()
          tap(name .. 'p' .. i, function(g)
            wait_state(0, 30, function(o2) once() end)
          end)
        end)
      else
        play_until_self_end(function(o2, n) once() end)
      end
    end)
  end
  once()
end

-- ==== roteiro ====
task(function(done)
  putb(GH.FLAGS, 0)
  log('SETUP LOOP=NAO state=%d len=%d base=%d xplen=%d dbnc=%d err=%d cap=%d',
      st(), len(), base(), wd(GH.XPLEN), bt(GH.XDBNC), bt(GH.ERR), wd(GH.CAP))
  done()
end)

-- 1) anda e da soco
task(function(done)
  coin_record('R1', function(ok)
    if not ok then log('R1: falhou ao abrir gravacao (state=%d)', st()); done() return end
    content(function() hold(P1R, 70); press(P1MP); after(30, function() press(P1LK) end) end, 120, function()
      tap('R1-stop', function(g)
        wait_state(2, 30, function(o)
          lens[#lens + 1] = len()
          log('R1 gravado: len=%d base=%d state=%d err=%d', len(), base(), st(), bt(GH.ERR))
          shot('r1-gravado')
          done()
        end)
      end)
    end)
  end)
end)
task(function(done) play_times('R1-play', 3, false, function(o) log('R1: 3 tocadas ok=%s', yes(o)) done() end) end)

-- 2) abaixado e pular
task(function(done)
  coin_record('R2', function(ok)
    if not ok then log('R2: falhou ao abrir gravacao (state=%d)', st()); done() return end
    content(function() hold(P1D, 45); after(45, function() hold(P1U, 25); press(P1MP) end) end, 130, function()
      tap('R2-stop', function(g)
        wait_state(2, 30, function(o)
          lens[#lens + 1] = len()
          log('R2 gravado: len=%d base=%d state=%d err=%d', len(), base(), st(), bt(GH.ERR))
          shot('r2-gravado')
          done()
        end)
      end)
    end)
  end)
end)
task(function(done) play_times('R2-play', 3, false, function(o) log('R2: 3 tocadas ok=%s', yes(o)) done() end) end)

-- 3) pular para tras com chute fraco
task(function(done)
  coin_record('R3', function(ok)
    if not ok then log('R3: falhou ao abrir gravacao (state=%d)', st()); done() return end
    content(function() hold(P1L, 60); hold(P1U, 45); press(P1LK) end, 120, function()
      tap('R3-stop', function(g)
        wait_state(2, 30, function(o)
          lens[#lens + 1] = len()
          log('R3 gravado: len=%d base=%d state=%d err=%d', len(), base(), st(), bt(GH.ERR))
          shot('r3-gravado')
          done()
        end)
      end)
    end)
  end)
end)
task(function(done) play_times('R3-play', 3, false, function(o) log('R3: 3 tocadas ok=%s', yes(o)) done() end) end)

-- 4) teste de REBOTE: dois flancos de ficha em 6 frames = UM toque
task(function(done)
  local b0, l0 = base(), len()
  coin:set_value(1); rel[#rel + 1] = { k = coin, r = frame + 4 }
  sched(8, function()
    coin:set_value(1); rel[#rel + 1] = { k = coin, r = frame + 6 }
    sched(16, function()
      local s, ct = st(), bt(GH.CTIMER)
      log('REBOTE logo depois dos 2 flancos: state=%d ctimer=%d dbnc=%d (nao pode estar gravando)', s, ct, bt(GH.XDBNC))
      sched(DBNC + 10, function()
        local s2v = st()
        setflag('bounce', s2v ~= 1 and s ~= 1)
        log('REBOTE +22 frames: state=%d ctimer=%d base=%d len=%d', s2v, bt(GH.CTIMER), base(), len())
        wait_state(2, WIN + 40, function(ok)
          if ok then replays = replays + 1 end
          log('REBOTE virou UM toque (tocou=%s) e nao abriu gravacao', yes(ok))
          play_until_self_end(function() done() end)
        end)
      end)
    end)
  end)
end)

-- 5) teste de DESFAZER: gravar 8 frames e parar -> record anterior volta
task(function(done)
  local l0, b0 = len(), base()
  coin_record('RU', function(ok)
    if not ok then log('RU: nao abriu gravacao'); done() return end
    content(function() press(P1MP) end, 10, function()
      local lmid, bmid = len(), base()
      tap('RU-stop', function(g)
        sched(8, function()
          local s, l1, b1 = st(), len(), base()
          log('DESFAZER: antes len=%d base=%d / gravado %d frames len=%d base=%d / depois state=%d len=%d base=%d',
              l0, b0, lmid - 0, lmid, bmid, s, l1, b1)
          setflag('undo', s == 2 and l1 == l0 and b1 == b0)
          shot('undo-anterior-volta')
          if s == 2 then
            play_until_self_end(function() done() end)
          else
            done()
          end
        end)
      end)
    end)
  end)
end)

-- 6) e depois disso ainda da para gravar de novo?
task(function(done)
  coin_record('R4', function(ok)
    if not ok then log('R4: nao abriu gravacao (state=%d) - depois de desfazer', st()); done() return end
    content(function() hold(P1R, 50); press(P1HK); after(40, function() press(P1MP) end) end, 140, function()
      tap('R4-stop', function(g)
        wait_state(2, 30, function(o)
          lens[#lens + 1] = len()
          log('R4 gravado depois do desfazer: len=%d base=%d', len(), base())
          shot('r4-pos-undo')
          done()
        end)
      end)
    end)
  end)
end)
task(function(done) play_times('R4-play', 3, false, function(o) log('R4: 3 tocadas ok=%s', yes(o)) done() end) end)

-- 7) quinta gravacao, ainda com LOOP=NAO
task(function(done)
  coin_record('R5', function(ok)
    if not ok then log('R5: nao abriu gravacao'); done() return end
    content(function() hold(P1D, 30); press(P1LK); after(50, function() hold(P1R, 60); press(P1HK) end) end, 150, function()
      tap('R5-stop', function(g)
        wait_state(2, 30, function(o)
          lens[#lens + 1] = len()
          log('R5 gravado: len=%d base=%d', len(), base())
          done()
        end)
      end)
    end)
  end)
end)
task(function(done) play_times('R5-play', 4, false, function(o) log('R5: 4 tocadas ok=%s', yes(o)) done() end) end)

-- ---- FASE LOOP=SIM: 3 gravacoes, tocando em loop, parando e retomando ----
task(function(done)
  putb(GH.FLAGS, 1)
  log('SETUP2 LOOP=SIM flags=%d state=%d len=%d base=%d', bt(GH.FLAGS), st(), len(), base())
  done()
end)
local function loop_cycle(tag, fn, d, done)
  coin_record(tag, function(ok)
    if not ok then log('%s: nao abriu gravacao (state=%d)', tag, st()); done() return end
    content(fn, d, function()
      tap(tag .. '-stop', function(g)
        wait_state(2, 30, function(o)
          lens[#lens + 1] = len()
          log('%s gravado: len=%d base=%d -> tocando em loop', tag, len(), base())
          shot(tag .. '-loop')
          local w0 = wraps
          sched(280, function()
            log('%s loop: wraps_no_ciclo=%d pos=%d', tag, wraps - w0, wd(GH.POS))
            tap(tag .. '-parar', function(g2)
              wait_state(0, 30, function(o2)
                log('%s 1 ficha parou: state=%d ctimer=%d ok=%s', tag, st(), bt(GH.CTIMER), yes(o2))
                coin_replay(tag .. '-retoma', function(o3)
                  log('%s 1 ficha retomou o replay: ok=%s state=%d', tag, yes(o3), st())
                  sched(200, function()
                    tap(tag .. '-parar2', function(g3) wait_state(0, 30, function() done() end) end)
                  end)
                end)
              end)
            end)
          end)
        end)
      end)
    end)
  end)
end
task(function(done)
  loop_cycle('L1', function() hold(P1R, 60); press(P1MP) end, 120, done)
end)
task(function(done)
  loop_cycle('L2', function() hold(P1D, 40); after(40, function() hold(P1U, 20); press(P1HK) end) end, 130, done)
end)
task(function(done)
  loop_cycle('L3', function() hold(P1L, 25); press(P1LK); after(60, function() press(P1MP) end) end, 110, done)
end)

task(function(done)
  log('FIM state=%d len=%d base=%d wraps=%d err=%d flags=%d seq=%d magic=%04x',
      st(), len(), base(), wraps, bt(GH.ERR), bt(GH.FLAGS), wd(GH.SEQ), wd(GH.MAGIC))
  done()
end)

-- enrolada do LOOP=SIM: qualquer volta ao comeco do buffer e um wrap
local function sample()
  local pos = wd(GH.POS)
  if st() == 2 then
    moveframes = moveframes + 1
    if lastpos and pos < lastpos then wraps = wraps + 1 end
    lastpos = pos
  else
    lastpos = nil
  end
end

finish = function()
  local distintos = {}
  for _, v in ipairs(lens) do distintos[v] = true end
  local nd = 0
  for _ in pairs(distintos) do nd = nd + 1 end
  local ok = #lens >= 5 and replays >= 10 and finfoff >= 6 and wraps >= 2
      and res.bounce and res.undo and bt(GH.ERR) == 0 and moveframes > 200
  log('VEREDITO %s gravacoes=%d distinct=%d tocadas=%d terminaram_sozinhas=%d wraps=%d bounce=%s undo=%s frames_tocando=%d fichas_perdidas=%d err=%d',
      yes(ok), #lens, nd, replays, finfoff, wraps, yes(res.bounce), yes(res.undo), moveframes, taps_lost, bt(GH.ERR))
  log('LENS %s', table.concat(lens, ','))
  log('ESTADO_FINAL state=%d len=%d pos=%d base=%d xplen=%d dbnc=%d flags=%d seq=%d magic=%04x',
      st(), len(), wd(GH.POS), base(), wd(GH.XPLEN), bt(GH.XDBNC), bt(GH.FLAGS), wd(GH.SEQ), wd(GH.MAGIC))
  manager.machine:exit()
end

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
      next_task()
    end
    if frame > 60000 then log('VEREDITO FAIL (luta nunca iniciou)'); manager.machine:exit() end
    return
  end
  if hpsave then p:write_u16(HP1, hpsave[1]); p:write_u16(HP2, hpsave[2]) end
  sample()
  for j = #timers, 1, -1 do
    if timers[j].u <= frame - t0 then local fn = timers[j].fn; table.remove(timers, j); fn() end
  end
  if waiting and (frame - t0) >= waiting.u then
    local fn = waiting.fn; waiting = nil; fn()
  end
end)
