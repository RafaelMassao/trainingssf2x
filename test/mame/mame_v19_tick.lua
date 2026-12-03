-- V19 TICK: existe slow down de motor no record/replay, ou e hitstop do jogo?
--
-- Metrica 1 (ticks perdidos): o timer de animacao do P1 (wd 0xff8466) conta
-- 4,3,2,1,4,3,2,1 no idle - NUNCA repete o valor em dois VBlanks seguidos quando
-- o motor esta processando 1 tick por quadro.  Repeticao = tick nao processado.
--   (hitstop tambem congela de proposito; por isso as fases sem contato separam
--    o custo do nosso codigo do comportamento original do jogo.)
-- Metrica 2 (airtime do pulo): wd 0xff8458 vale 0x28 no chao; o VBlanks entre
-- sair e voltar e exatamente o que o usuario esta medindo no olho.
-- Metrica 3: HP do P1, para denunciar contato durante a tocada.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local _o = cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if _o then _o:write_direct_u16(a, v) end end
local raw = assert(io.open(ROOT .. 'delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10', 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
assert(p:read_direct_u16(0x782a0) == 0x4ef9, 'ROM3 sem hook')

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local P1U, P1LP, P1L = in0.fields['P1 Up'], in0.fields['P1 Button 1'], in0.fields['P1 Left']
local GH = { STATE = 0xff3002, FLAGS = 0xff3003, LEN = 0xff3006, POS = 0xff3008, SEQ = 0xff300c }
local function bt(a) return p:read_u8(a) end
local function wd(a) return p:read_u16(a) end
local function putb(a, v) p:write_u8(a, v); p:write_direct_u8(a, v) end

local Q = {}
local function at(f, fn) Q[#Q + 1] = { f = f, fn = fn } end
local function tap(f) at(f, function() coin:set_value(1) end); at(f + 4, function() coin:clear_value() end) end
local function pair(f) tap(f); tap(f + 8) end
local function hold(k, f, on, d) at(f, function() k:set_value(on and 1 or 0) end); if d then at(f + d, function() k:set_value(0) end) end end

local AT, AIR, GROUND = 0xff8466, 0xff8458, 0x28
local frame, t0 = 0, nil
local prev_at, dups, vbl, airs, cur_air = nil, 0, 0, {}, nil
local phase, hp0 = 'boot', nil

local function close_phase()
  local s = {}
  for _, v in ipairs(airs) do s[#s + 1] = tostring(v) end
  io.write(string.format(
      'V19TK %-18s vblank=%-4d dup_timer=%-3d dup%%=%.2f aires=[%s] hp1=%d->%d state=%d len=%d pos=%d\n',
      phase, vbl, dups, vbl > 0 and 100.0 * dups / vbl or 0, table.concat(s, ','),
      hp0, bt(0xff8478), bt(GH.STATE), wd(GH.LEN), wd(GH.POS)))
  io.flush()
  prev_at, dups, vbl, airs, cur_air = nil, 0, 0, {}, nil
  hp0 = bt(0xff8478)
end

local function setphase(n)
  close_phase()
  phase = n
end

emu.register_frame_done(function()
  frame = frame + 1
  for j = #Q, 1, -1 do
    if frame >= Q[j].f then Q[j].fn(); table.remove(Q, j) end
  end

  if t0 == nil then
    if frame == 1100 or frame == 1120 then tap(frame) end
    if frame == 1160 then hold(s1, frame, true, 8) end
    if frame == 1240 then hold(s2, frame, true, 8); putb(0xff87df, 0x0a); putb(0xff8bdf, 0x0a) end
    if wd(0xff8008) == 0x0a and frame > 3200 then
      t0 = frame
      phase, hp0 = 'A_idle_sem_ghost', bt(0xff8478)
      io.write(string.format('V19TK LUTA f=%d chao=%04x\n', frame, wd(AIR))); io.flush()
    end
    if frame > 60000 then manager.machine:exit() end
    return
  end

  -- amostra por quadro
  local a = wd(AT)
  if prev_at ~= nil and a == prev_at then dups = dups + 1 end
  prev_at = a
  vbl = vbl + 1
  local airborne = (wd(AIR) ~= GROUND)
  if airborne then
    cur_air = (cur_air or 0) + 1
  elseif cur_air then
    airs[#airs + 1] = cur_air; cur_air = nil
  end

  local rel = frame - t0
  if rel == 60 then
    hold(P1U, frame, true, 10); hold(P1U, frame + 200, true, 10); hold(P1U, frame + 400, true, 10)
  end
  if rel == 700 then                       -- B: grava 300 frames de pura neutralidade
    setphase('B_grava_neutro')
    putb(GH.FLAGS, 1)
    pair(frame)
  end
  if rel == 1060 then                      -- C: toca em loop o record neutro
    setphase('C_toca_neutro')
    tap(frame)
    hold(P1U, frame + 120, true, 10); hold(P1U, frame + 320, true, 10); hold(P1U, frame + 520, true, 10)
  end
  if rel == 1700 then                      -- D: grava LP-spam
    setphase('D_grava_lp')
    tap(frame)                             -- para a tocada antes
    pair(frame + 20)
    for i = 0, 59 do hold(P1LP, frame + 80 + i * 8, true, 5) end
  end
  if rel == 2300 then                      -- E: toca o LP-spam de longe (sem contato)
    setphase('E_toca_lp_longe')
    tap(frame)
    hold(P1L, frame + 40, true, 260)       -- anda para tras e fica fora do alcance
    hold(P1U, frame + 320, true, 10); hold(P1U, frame + 520, true, 10)
  end
  if rel == 2950 then                      -- F: para, volta a colar e toca de novo
    setphase('F_toca_lp_cola')
    tap(frame + 4)                         -- TOCANDO -> PARADO
    hold(P1U, frame + 60, true, 10)        -- pulo curto ainda parado (referencia sem tocada)
    hold(in0.fields['P1 Right'], frame + 120, true, 200)   -- volta para cima do dummy
    tap(frame + 360)                       -- PARADO -> TOCANDO (replay colado)
    hold(P1U, frame + 440, true, 10); hold(P1U, frame + 620, true, 10)
  end
  if rel == 3600 then                      -- G: volta ao idle sem ghost (referencia final)
    setphase('G_idle_de_novo')
    tap(frame + 4)
    hold(P1U, frame + 120, true, 10); hold(P1U, frame + 320, true, 10); hold(P1U, frame + 520, true, 10)
  end
  if rel == 4250 then
    close_phase()
    io.write('V19TK FIM\n'); io.flush()
    manager.machine:exit()
  end
end)
