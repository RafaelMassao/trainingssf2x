-- V19 JUMP: o teste do usuario, medido.
--
-- "grave um replay apertando soco fraco varias vezes por ~5 s, encerre, fique
--  pulando com o P1 sem rodar o replay (ele toca o chao num tempo X), ative o
--  replay e pule de novo: o pulo fica X mais lento."  fps de VBlank nao cai.
--
-- Metrica: durante o pulo a altura do P1 muda um pouco a CADA tick do motor do
-- jogo, mas o que se conta em quadro e o VBlank do MAME.  Entao, para cada voo:
--   voo_vblank  = VBlanks gastados no ar          (o que o usuario ve)
--   ticks_de_Y  = quantos valores DISTINTOS de Y apareceram (o motor processou)
--   ticks/quadro = ticks_de_Y / voo_vblank        (<1 == motor mais lento)
-- Se o replay faz ticks/quadro cair, o jogo esta comendo tick - slow down real,
-- invisivel para medidor de fps.
--
-- Y e descoberto por varredura: durante UM pulo, escolhe a palavra do objeto do
-- P1 com maior excursao (max-min) e pelo menos 10 valores distintos.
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
local P1U, P1LP = in0.fields['P1 Up'], in0.fields['P1 Button 1']
local GH = { STATE = 0xff3002, FLAGS = 0xff3003, ERR = 0xff3004, LEN = 0xff3006,
             POS = 0xff3008, SEQ = 0xff300c, MAGIC = 0xff3000 }
local function bt(a) return p:read_u8(a) end
local function wd(a) return p:read_u16(a) end
local function putb(a, v) p:write_u8(a, v); p:write_direct_u8(a, v) end

local Q = {}
local function at(f, fn) Q[#Q + 1] = { f = f, fn = fn } end
local function tap(f) at(f, function() coin:set_value(1) end); at(f + 4, function() coin:clear_value() end) end
local function pair(f) tap(f); tap(f + 8) end
local function hold(k, f, on, d) at(f, function() k:set_value(on and 1 or 0) end); if d then at(f + d, function() k:set_value(0) end) end end

local OBJ = 0xff8454
local NC = 64
local frame, t0 = 0, nil
local y_addr, y_base = nil, nil
local stats = {}           -- addr -> {mn, mx, distinct, last}
local cur, jumps = nil, {}
local phase_name = 'calibracao'
local host, host_mark, frames_mark = 0, 0, 0
local rate = {}            -- por fase: host/VBlank

local function sample()
  local jx = wd(OBJ + 6)
  if not cur then
    cur = { vb = 0, steps = 0, lasty = nil, name = phase_name, peak = 0, jx0 = jx }
  end
  if y_addr then
    local y = wd(y_addr)
    cur.vb = cur.vb + 1
    if y ~= cur.lasty then cur.steps = cur.steps + 1; cur.lasty = y end
    local d = math.abs(y - y_base)
    if d > cur.peak then cur.peak = d end
  else
    for i = 0, NC - 1 do
      local a = OBJ + i * 2
      local v = wd(a)
      local s = stats[a]
      if not s then s = { mn = v, mx = v, n = 0, last = v }; stats[a] = s end
      if v < s.mn then s.mn = v elseif v > s.mx then s.mx = v end
      if v ~= s.last then s.n = s.n + 1; s.last = v end
    end
    cur.vb = cur.vb + 1
  end
end

local function flush_jump()
  if not cur then return end
  if y_addr then
    io.write(string.format('V19JM %-22s voo_vblank=%-4d ticks_de_Y=%-4d pico=%-6d ticks/quadro=%.3f vazao=%.2f state=%d len=%d pos=%d\n',
        cur.name, cur.vb, cur.steps, cur.peak, cur.vb > 0 and cur.steps / cur.vb or 0,
        (rate[cur.name] or 0), bt(GH.STATE), wd(GH.LEN), wd(GH.POS)))
    io.flush()
  end
  cur = nil
end

local function pick_y()
  local best, bestr = nil, -1
  for a, s in pairs(stats) do
    local r = s.mx - s.mn
    if s.n >= 10 and r > bestr then bestr, best = r, a end
  end
  return best, bestr
end

emu.register_frame_done(function()
  frame = frame + 1
  host = os.clock()
  for j = #Q, 1, -1 do
    if frame >= Q[j].f then Q[j].fn(); table.remove(Q, j) end
  end

  if t0 == nil then
    if frame == 1100 or frame == 1120 then tap(frame) end
    if frame == 1160 then hold(s1, frame, true, 8) end
    if frame == 1240 then hold(s2, frame, true, 8); putb(0xff87df, 0x0a); putb(0xff8bdf, 0x0a) end
    if wd(0xff8008) == 0x0a and frame > 3200 then
      t0 = frame
      io.write(string.format('V19JM LUTA f=%d magic=%04x\n', frame, wd(GH.MAGIC))); io.flush()
    end
    if frame > 60000 then io.write('V19JM FAIL_NOFIGHT\n'); manager.machine:exit() end
    return
  end

  local rel = frame - t0
  if rel == 60 then hold(P1U, frame, true, 10); frames_mark, host_mark = frame, host end

  if y_addr == nil then
    if rel > 70 then sample() end
    if rel == 220 then
      local a, r = pick_y()
      if a then
        y_addr, y_base = a, wd(a)
        io.write(string.format('V19JM Y_P1=0x%x excursao=%d base=%d\n', a, r, y_base)); io.flush()
        local top = {}
        for aa, s in pairs(stats) do top[#top + 1] = string.format('0x%x:%d(%d)', aa, s.mx - s.mn, s.n) end
        table.sort(top, function(x, y) return tonumber(x:match(':(%d+)')) > tonumber(y:match(':(%d+)')) end)
        io.write('V19JM top=' .. table.concat(top, ' ', 1, 8) .. '\n'); io.flush()
      end
      phase_name = 'A_sem_ghost'
      cur = nil
    end
    return
  end

  -- voo em andamento?
  local airborne = (wd(y_addr) ~= y_base)
  if airborne then sample() else flush_jump() end

  if rel == 300 then
    for i = 0, 3 do hold(P1U, frame + i * 130, true, 10) end
  end
  if rel == 900 then
    phase_name = 'B_gravando_spam'
    putb(GH.FLAGS, 1)
    pair(frame)
    for i = 0, 299 do hold(P1LP, frame + 60 + i * 6, true, 4) end
  end
  if rel == 1400 then
    phase_name = 'C_tocando_loop'
    tap(frame)
    for i = 0, 3 do hold(P1U, frame + 60 + i * 130, true, 10) end
  end
  if rel == 2000 then
    phase_name = 'D_sem_tocar'
    tap(frame)
    for i = 0, 3 do hold(P1U, frame + 60 + i * 130, true, 10) end
  end
  if rel == 2600 then
    phase_name = 'E_tocando_de_novo'
    tap(frame)
    for i = 0, 3 do hold(P1U, frame + 60 + i * 130, true, 10) end
  end
  if rel == 3300 then
    flush_jump()
    io.write('V19JM FIM\n'); io.flush()
    manager.machine:exit()
  end

  local nm = phase_name
  if not rate[nm] then rate[nm] = 0; frames_mark, host_mark = frame, host end
  if frame - frames_mark >= 200 then
    rate[nm] = ((frame - frames_mark) / 60) / (host - host_mark)
    frames_mark, host_mark = frame, host
  end
end)
