-- Medida direta: quantos toques de ficha o ROM ainda ENXERGA ao longo de uma
-- luta.  Usa o contador interno do ghost (GH_COIN em 0xFF3010 = bordas aceitas)
-- como verdade, e apara todos os toques como ficha simples (sem gravar), com
-- 120 frames entre eles.  Cada passo mostra borda_aceita_antes/depois, ctimer,
-- dbnc, registro lido no aperto e porta lida no aperto.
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
local function b(a) return p:read_u8(a) end
local function wd(a) return p:read_u16(a) end
local GH = { STATE = 0xff3002, LEN = 0xff3006, COIN = 0xff3010, CTIMER = 0xff3011, XDBNC = 0xff7944 }
local IN2W = 0x804020
local function log(fmt, ...) io.write('CAP ' .. string.format(fmt, ...) .. '\n'); io.flush() end

local frame, f0, last = 0, nil, -1
local c0, r1 = 0, 0
local Q, qi = {}, 0
local function push(f, fn) Q[#Q + 1] = { f = f, fn = fn } end

local function plan(b0)
  for k = 1, 40 do
    local t = b0 + 120 + (k - 1) * 120
    push(t, function()
      c0 = b(GH.COIN)
      coin:set_value(1)
      r1 = wd(IN2W)
    end)
    push(t + 8, function()
      coin:clear_value()
      log('PASSO %02d f=%d reg_no_aperto=%04x bordas_antes=%d gh_coin=%d ctimer=%d dbnc=%d state=%d',
          k, frame, r1, c0, b(GH.COIN), b(GH.CTIMER), b(GH.XDBNC), b(GH.STATE))
    end)
  end
  push(b0 + 120 + 40 * 120 + 30, function()
    log('FIM bordas_totais=%d state=%d len=%d', b(GH.COIN), b(GH.STATE), wd(GH.LEN))
    manager.machine:exit()
  end)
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
      log('LUTA f=%d bordas_no_boot=%d', frame, b(GH.COIN))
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
end)
