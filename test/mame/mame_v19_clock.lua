-- V19 CLOCK: relogio do round (POF: 0xFF8DCE) como cronometro do MOTOR do jogo.
-- Intervalo em VBlanks entre dois decrementos do timer = quantos quadros de video
-- o motor precisa para produzir 1 segundo de jogo.  60 = velocidade cheia.
-- Fases: parado (sem ghost) -> gravando -> tocando -> parado -> tocando.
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

local TM = 0xff8dce
local frame, t0 = 0, nil
local last, drops, phase, drop_at = nil, {}, 'boot', 0
local phase_start = 0

local function close_phase()
  local n = #drops
  local tot = 0
  for _, v in ipairs(drops) do tot = tot + v end
  local s = {}
  for _, v in ipairs(drops) do s[#s + 1] = tostring(v) end
  io.write(string.format('V19CK %-16s vblank=%-4d segundos=%-2d VBlank/seg=%s media=%.2f drops=[%s]\n',
      phase, frame - phase_start, n, n > 0 and 'sim' or 'NAO', n > 0 and tot / n or 0, table.concat(s, ',')))
  io.flush()
  drops = {}
  phase_start = frame
  drop_at = frame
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
      t0 = frame; phase = 'C1_sem_ghost'; phase_start = frame; drop_at = frame
      last = bt(TM)
      io.write('V19CK LUTA ' .. frame .. ' timer=' .. last .. '\n'); io.flush()
    end
    if frame > 90000 then manager.machine:exit() end
    return
  end

  local v = bt(TM)
  if last ~= nil and v ~= last then
    drops[#drops + 1] = frame - drop_at      -- VBlanks gastos para 1 segundo de jogo
  end
  if v ~= last then drop_at = frame end
  last = v

  local rel = frame - t0
  if rel == 700 then close_phase(); putb(0xff3003, 1); pair(frame); phase = 'C2_gravando' end
  if rel == 1400 then close_phase(); tap(frame); phase = 'C3_tocando' end
  if rel == 2100 then close_phase(); tap(frame); phase = 'C4_parado' end
  if rel == 2800 then close_phase(); tap(frame + 4); phase = 'C5_tocando' end
  if rel == 3500 then close_phase(); tap(frame); phase = 'C6_parado' end
  if rel == 4000 then
    io.write('V19CK FIM timer=' .. v .. '\n'); io.flush()
    manager.machine:exit()
  end
end)
