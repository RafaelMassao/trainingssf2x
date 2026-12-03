-- V19 TICK2: medir a TAXA de ticks do motor por VBlank em regime de total quietude
-- (P1 parado, P2 parado, sem contato nenhum), alternando ghost parado / gravando /
-- tocando.  Se tocando cair de 1,00 tick/VBlank para ~0,82, o slow down e real e nao
-- e hitstop.  Também registra o tempo local da CPU por quadro (ciclos consumidos).
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local _o = cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if _o then _o:write_direct_u16(a, v) end end
local raw = assert(io.open(ROOT .. 'delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10', 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
assert(p:read_direct_u16(0x782a0) == 0x4ef9, 'ROM3 sem hook')
print('V19T2 cpu attrs: lt=' .. tostring(cpu.local_time) .. ' type=' .. tostring(cpu.type))

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local GH = { STATE = 0xff3002, FLAGS = 0xff3003, LEN = 0xff3006, POS = 0xff3008, SEQ = 0xff300c }
local function bt(a) return p:read_u8(a) end
local function wd(a) return p:read_u16(a) end
local function putb(a, v) p:write_u8(a, v); p:write_direct_u8(a, v) end

local Q = {}
local function at(f, fn) Q[#Q + 1] = { f = f, fn = fn } end
local function tap(f) at(f, function() coin:set_value(1) end); at(f + 4, function() coin:clear_value() end) end
local function pair(f) tap(f); tap(f + 8) end
local function hold(k, f, on, d) at(f, function() k:set_value(on and 1 or 0) end); if d then at(f + d, function() k:set_value(0) end) end end

local AT = 0xff8466            -- word: timer da animacao (byte baixo)
local frame, t0 = 0, nil
local prev, ticks, vbl, lt0, ltmin, ltmax = nil, 0, 0, nil, nil, nil
local hist = {}
local phase = 'boot'

local function close_phase()
  local span = {}
  for _, v in ipairs(hist) do span[#span + 1] = string.format('%d:%d', v.n, v.t) end
  io.write(string.format('V19T2 %-16s vblank=%d ticks=%d tick/VBlank=%.3f ghpos=%d len=%d hist[%s]\n',
      phase, vbl, ticks, vbl > 0 and ticks / vbl or 0, wd(GH.POS), wd(GH.LEN), table.concat(span, ' ')))
  io.flush()
  prev, ticks, vbl, hist = nil, 0, 0, {}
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
      phase = 'I1_sem_ghost'
      io.write('V19T2 LUTA f=' .. frame .. '\n'); io.flush()
    end
    if frame > 60000 then manager.machine:exit() end
    return
  end

  -- tempo de CPU consumido no quadro
  local lt = cpu.local_time
  if lt0 then
    local d = lt - lt0
    hist[#hist + 1] = { n = d // 1000, t = d % 1000 }   -- milhares de attosegundos
    if not ltmin or d < ltmin then ltmin = d end
    if not ltmax or d > ltmax then ltmax = d end
  end
  lt0 = lt

  -- tick = o timer da animacao decrementou de 1
  local a = wd(AT) & 0xffff
  if prev ~= nil then
    if (prev - a) == 1 then ticks = ticks + 1 end
  end
  prev = a
  vbl = vbl + 1

  local rel = frame - t0
  if rel == 400 then
    close_phase(); phase = 'I2_gravando'
    putb(GH.FLAGS, 1); pair(frame)
  end
  if rel == 820 then
    close_phase(); phase = 'I3_tocando'
    tap(frame)                       -- GRAVANDO -> TOCANDO (record neutro, loop)
  end
  if rel == 1240 then
    close_phase(); phase = 'I4_parado'
    tap(frame)                       -- TOCANDO -> PARADO
  end
  if rel == 1660 then
    close_phase(); phase = 'I5_tocando2'
    tap(frame + 4)                   -- PARADO -> TOCANDO
  end
  if rel == 2080 then
    close_phase()
    io.write(string.format('V19T2 CPU quadros min=%d max=%d (unidade=1e3 as)\n', ltmin // 1000, ltmax // 1000))
    io.write('V19T2 FIM\n'); io.flush()
    manager.machine:exit()
  end
end)
