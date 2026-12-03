-- V19 TIMER: localiza o relogio do round e mede a velocidade do MOTOR do jogo
-- (não o fps do MAME) com o ghost parado e com a tocada em loop.
-- Se o relogio andar mais devagar em VBlanks durante a tocada, o slow down e global
-- (tick perdido) e nao efeito local do pulo.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local _o = cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if _o then _o:write_direct_u16(a, v) end end
local raw = assert(io.open(ROOT .. 'delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10', 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
assert(p:read_direct_u16(0x782a0) == 0x4ef9, 'ROM3 sem hook')

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local function bt(a) return p:read_u8(a) end
local function wd(a) return p:read_u16(a) end
local function putb(a, v) p:write_u8(a, v); p:write_direct_u8(a, v) end

local Q = {}
local function at(f, fn) Q[#Q + 1] = { f = f, fn = fn } end
local function tap(f) at(f, function() coin:set_value(1) end); at(f + 4, function() coin:clear_value() end) end
local function pair(f) tap(f); tap(f + 8) end
local function hold(k, f, on, d) at(f, function() k:set_value(on and 1 or 0) end); if d then at(f + d, function() k:set_value(0) end) end end

local LO, HI = 0xff8000, 0xff8fff
local snaps, snapf = {}, {}
local TIMER = nil            -- endereco descoberto
local frame, t0 = 0, nil
local acc, last = {}, nil
local phase, pv, pt = 'boot', 0, 0

local function snap(f)
  at(f, function()
    local buf = {}
    for a = LO, HI, 2 do buf[#buf + 1] = { a = a, v = bt(a) } end
    snaps[#snaps + 1] = buf; snapf[#snapf + 1] = f
  end)
end

local function discover()
  if #snaps < 4 then return end
  local out = {}
  for k = 1, #snaps[1] do
    local e0, e1, e2, e3 = snaps[1][k], snaps[2][k], snaps[3][k], snaps[4][k]
    local d1, d2, d3 = e0.v - e1.v, e1.v - e2.v, e2.v - e3.v
    if d1 > 0 and d1 == d2 and d2 == d3 and e3.v > 0 and e0.v <= 160 and d1 * 3 <= e0.v then
      out[#out + 1] = string.format('%06x[%d,%d,%d,%d]', e0.a, e0.v, e1.v, e2.v, e3.v)
      if not TIMER then TIMER = e0.a end
    end
  end
  io.write('V19TM candidatos=' .. table.concat(out, ' ') .. '\n'); io.flush()
end

local function close_phase()
  local dv, dt = pv - (pt or 0), nil
  io.write(string.format('V19TM %-16s vblank=%d timer@%s valor=%d delta_vbl=%d\n',
      phase, dv, TIMER and string.format('%06x', TIMER) or '-', bt(TIMER or 0), 0))
  io.flush()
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
    if wd(0xff8008) == 0x0a and frame > 3200 then t0 = frame; io.write('V19TM LUTA ' .. frame .. '\n'); io.flush() end
    if frame > 90000 then manager.machine:exit() end
    return
  end
  local rel = frame - t0
  if rel == 20 then
    phase, pv = 'T1_sem_ghost', 0
    snap(20); snap(220); snap(420); snap(620)
  end
  if rel == 640 then
    local old = phase
    discover()
    io.write('V19TM ' .. old .. ' vblank=620 timer=' .. (TIMER and bt(TIMER) or '?') .. '\n'); io.flush()
    putb(0xff3003, 1); pair(frame)                 -- GRAVANDO neutro
    phase = 'T2_gravando'
  end
  if rel == 1000 then tap(frame); phase = 'T3_tocando' end   -- TOCANDO em loop
  if rel == 1400 then tap(frame); phase = 'T4_parado' end    -- PARADO
  if rel == 1800 then tap(frame + 4); phase = 'T5_tocando2' end
  if rel == 2200 then
    tap(frame)
    io.write('V19TM resumo: timer inicial=' .. tostring(TIMER and snaps[1] and '?') .. '\n')
    io.write('V19TM FIM timer=' .. (TIMER or 0) .. '\n'); io.flush()
    manager.machine:exit()
  end
  if TIMER and TIMER > 0 then
    local v = bt(TIMER)
    if v ~= last then
      acc[#acc + 1] = string.format('%s@%d', phase, rel)
      last = v
      io.write(string.format('V19TM TICK %s timer=%d rel=%d state=%d pos=%d\n', phase, v, rel, bt(0xff3002), wd(0xff3008)))
    end
  end
end)
