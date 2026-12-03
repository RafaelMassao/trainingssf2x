-- V20 PROBE 7 - curva dos campos de stun (medidor x janela de decaimento)
--
-- STUN normal (DIZZY_MODE=0), HK pesado no P2 encostado, amostrando a cada 4
-- quadros: word +0x5C (bytes 5C/5D), word +0x5E (5E/5F), word +0x60, byte de
-- estado, ponteiro de animacao e hp. Depois para de bater e acompanha o decaimento
-- por ~4 s. Assim fica claro qual dos campos e o acumulador que leva ao dizzy e
-- qual e a janela que "liga" os golpes antes de zerar.

local KIT = (os.getenv('V20_KIT') or
    '/home/ubuntu/work/ssf2x_analysis/windows_v19_build/SSF2X_TREINO_V19_KIT_COMPLETO')
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end
end
local r8 = function(a) return prog:read_u8(a) end
local r16 = function(a) return prog:read_u16(a) end

local fh = io.open(KIT .. '/chips/ssf2xjdi_training.10', 'rb')
if not fh then print('V20U ERRO sem chip\n') os.exit(1) end
local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local HK = ports[':IN1'].fields['P1 Button 6']
local Q = {}
local function at(f, fn) Q[#Q + 1] = { f = f, fn = fn } end
at(1100, function() coin:set_value(1) end); at(1104, function() coin:clear_value() end)
at(1120, function() coin:set_value(1) end); at(1124, function() coin:clear_value() end)
at(1160, function() s1:set_value(1) end);   at(1168, function() s1:clear_value() end)
at(1240, function() s2:set_value(1) end);   at(1248, function() s2:clear_value() end)
at(1250, function() prog:write_u8(0xff87df, 0x0a); prog:write_u8(0xff8bdf, 0x0a) end)
at(3200, function() prog:write_u8(0xff87df, 0x0a); prog:write_u8(0xff8bdf, 0x0a) end)

local frame, tfight, estados, anims = 0, nil, {}, {}
local function linha(tag)
  local b1, b2 = r8(0xff885d), r8(0xff885f)
  local w0 = r16(0xff885c)
  print(string.format('V20U %s 5D=%03d 5F=%03d w5C=%05d w5E=%04d w60=%04d st=%02X anim=%04X hp=%d\n',
      tag, b1, b2, w0, r16(0xff885e), r16(0xff8860), r8(0xff8851), r16(0xff886a), r8(0xff8878)))
end

local function batida(k)
  at(4200 + k * 26, function()
    prog:write_u16(0xff8854, r16(0xff8454) - 34)
    HK:set_value(1)
  end)
  at(4200 + k * 26 + 8, function() HK:clear_value() end)
end
for k = 1, 40 do batida(k) end

emu.register_frame_done(function()
  frame = frame + 1
  for j = #Q, 1, -1 do
    if frame >= Q[j].f then Q[j].fn(); table.remove(Q, j) end
  end
  if prog:read_u16(0xff8008) == 0x0a and not tfight then
    tfight = frame; prog:write_u8(0xff7f04, 0)
    print(string.format('V20U LUTA frame=%d dizzy=%d\n', frame, r8(0xff7f04)))
  end
  if not tfight then return end
  local t = frame - tfight
  if t >= 741 and t <= 2400 and (frame - 4200) % 4 == 0 then
    linha('b' .. string.format('%04d', frame - 4200))
    estados[string.format('%02X', r8(0xff8851))] = (estados[string.format('%02X', r8(0xff8851))] or 0) + 1
    anims[string.format('%04X', r16(0xff886a))] = (anims[string.format('%04X', r16(0xff886a))] or 0) + 1
  end
  if t == 2600 then linha('fim_de_bater') end
  if t >= 2600 and t <= 3600 and (t - 2600) % 8 == 0 then linha('decai' .. string.format('%04d', t - 2600)) end
  if t == 3700 then
    local e = {}
    for k, v in pairs(estados) do e[#e + 1] = k .. 'x' .. v end
    local a = {}
    for k, v in pairs(anims) do a[#a + 1] = k .. 'x' .. v end
    table.sort(a); table.sort(e)
    print('V20U estados: ' .. table.concat(e, ' '))
    print('V20U anims: ' .. table.concat(a, ' ') .. '\n')
    print('V20U FIM\n'); manager.machine:exit()
  end
  if frame > 9000 then print('V20U TIMEOUT\n'); manager.machine:exit() end
end)
print('V20U inicio\n')
