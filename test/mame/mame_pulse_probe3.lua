-- Diagnostico V3: depois de ~f0+1600 o campo Coin 1 para de responder a
-- set_value (a porta IN2 continua ffff durante o aperto), enquanto IN0/IN1
-- continuam funcionando.  Este script aperta, num passo de 120 frames, sempre
-- UM campo diferente (Coin1, Coin2, 1P Start, 2P Start, Service, P1 Button2)
-- e mede, quadro a quadro, se o bit apareceu na porta e no registro 0x804020.
-- Cobre o periodo antes e depois do congelamento.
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
local coin = in2.fields['Coin 1']
local coin2 = in2.fields['Coin 2']
local s1 = in2.fields['1 Player Start']
local s2 = in2.fields['2 Players Start']
local svc = in2.fields['Service']
local mp = in0.fields['P1 Button 2']
local CAND = { { 'Coin1', coin, in2, 0x1000 }, { 'Coin2', coin2, in2, 0x2000 },
               { '1PStart', s1, in2, 0x0010 }, { '2PStart', s2, in2, 0x0020 },
               { 'Service', svc, in2, 0x0040 }, { 'P1B2(IN0)', mp, in0, 0x0002 } }
local FIELDS = {}
for _, c in ipairs(CAND) do
  if c[2] then FIELDS[#FIELDS + 1] = c end
end
local function bt(a) return p:read_u8(a) end
local function wd(a) return p:read_u16(a) end
local IN2W = 0x804020
local function log(fmt, ...) io.write('P3 ' .. string.format(fmt, ...) .. '\n'); io.flush() end
log('campos disponiveis: %d', #FIELDS)

local frame, f0 = 0, nil
local step, phase, cur, seen_port, seen_reg, press_from = 0, 0, nil, false, false, 0
local Q, qi = {}, 0
local function push(f, fn) Q[#Q + 1] = { f = f, fn = fn } end

local function boot()
  for f = 1100, 1300, 1 do end
  push(1100, function() coin:set_value(1) end); push(1110, function() coin:clear_value() end)
  push(1120, function() coin:set_value(1) end); push(1130, function() coin:clear_value() end)
  push(1160, function() s1:set_value(1) end); push(1170, function() s1:clear_value() end)
  push(1240, function() s2:set_value(1); p:write_u8(0xff87df, 0x0a); p:write_u8(0xff8bdf, 0x0a) end)
  push(1250, function() s2:clear_value() end)
end

-- 44 passos de 120 frames: cada passo testa um campo (rotativo), duas voltas
local function plan(b)
  for k = 1, 44 do
    local fd = FIELDS[((k - 1) % #FIELDS) + 1]
    local t = b + 60 + (k - 1) * 120
    local prt, bit = fd[3], fd[4]
    push(t, function()
      cur = { fd = fd, prt = prt, bit = bit, saw_port = false, saw_reg = false }
      fd[2]:set_value(1)
    end)
    push(t + 20, function()
      log('PASSO %02d f=%d campo=%s porta=%04x reg=%04x viu_porta=%s viu_reg=%s gh=%d',
          k, frame, fd[1], prt:read(), wd(IN2W),
          cur.saw_port and 'SIM' or 'NAO', cur.saw_reg and 'SIM' or 'NAO', bt(0xff3002))
      fd[2]:clear_value()
      cur = nil
    end)
  end
    push(b + 60 + 44 * 120 + 60, function() log('FIM'); manager.machine:exit() end)
end

emu.register_frame_done(function()
  frame = frame + 1
  if f0 == nil then
    if frame == 1100 or frame == 1120 then coin:set_value(1) end
    if frame == 1110 or frame == 1130 then coin:clear_value() end
    if frame == 1160 then s1:set_value(1) end
    if frame == 1170 then s1:clear_value() end
    if frame == 1240 then s2:set_value(1); p:write_u8(0xff87df, 0x0a); p:write_u8(0xff8bdf, 0x0a) end
    if frame == 1250 then s2:clear_value() end
    if wd(0xff8008) == 0x0a and frame > 3200 then
      f0 = frame
      log('LUTA f=%d', frame)
      plan(frame)
    end
    if frame > 60000 then log('sem luta'); manager.machine:exit() end
    return
  end
  p:write_u16(0xff8478, 144); p:write_u16(0xff8878, 144)
  while qi < #Q and Q[qi + 1].f <= frame do
    qi = qi + 1
    local ok, err = pcall(Q[qi].fn)
    if not ok then log('EVENTO FALHOU f=%d: %s', frame, tostring(err)) end
  end
  if cur then
    if cur.prt:read() % (cur.bit * 2) < cur.bit then cur.saw_port = true end
    if wd(IN2W) % (cur.bit * 2) < cur.bit then cur.saw_reg = true end
  end
end)
