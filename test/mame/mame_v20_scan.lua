-- V20 PROBE 10 - varredura cega: qual byte cresce com os golpes que conectam
--
-- Amostra 0xFF8400..0xFF8BFF (objetos dos dois lutadores) a cada 4 quadros durante
-- 30 HK que conectam e guarda o maximo por byte. No fim imprime os campos com maior
-- variacao - assim o medidor de stun aparece sozinho, sem chute de offset.
-- Tambem imprime os enderecos que o script do POF usa, linha por linha.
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

local N = 0x800
local ini, mx = {}, {}
local frame, tfight, amostras, hits = 0, nil, 0, 0

local function batida(k)
  at(4000 + k * 30, function()
    prog:write_u16(0xff8854, r16(0xff8454) - 36)
    HK:set_value(1)
  end)
  at(4000 + k * 30 + 7, function() HK:clear_value(); hits = hits + 1 end)
end
for k = 1, 30 do batida(k) end

local function varredura()
  if amostras == 0 then
    for i = 0, N - 1 do
      local v = r8(0xff8400 + i); ini[i] = v; mx[i] = v
    end
  else
    for i = 0, N - 1 do
      local v = r8(0xff8400 + i)
      if v > mx[i] then mx[i] = v end
    end
  end
  amostras = amostras + 1
end

emu.register_frame_done(function()
  frame = frame + 1
  for j = #Q, 1, -1 do
    if frame >= Q[j].f then Q[j].fn(); table.remove(Q, j) end
  end
  if prog:read_u16(0xff8008) == 0x0a and not tfight then
    tfight = frame
    prog:write_u8(0xff7f04, 0)          -- STUN normal
    print(string.format('V20X LUTA frame=%d dizzy=%d hud=%d\n', frame, r8(0xff7f04), r8(0xff7f06)))
  end
  if not tfight then return end
  local t = frame - tfight
  if frame % 4 == 0 and t < 3400 then varredura() end
  if t == 40 then
    print(string.format('V20X hp %d/%d st %02X/%02X | POF p1_c=%04X p1_s=%02X p1_d=%04X f=%04X | p2_c=%04X p2_s=%02X p2_d=%04X f=%04X\n',
      r8(0xff8478), r8(0xff8878), r8(0xff8451), r8(0xff8851),
      r16(0xff84ab), r8(0xff84ad), r16(0xff84ae), r16(0xff863e),
      r16(0xff88ab), r8(0xff88ad), r16(0xff88ae), r16(0xff8a3e)))
  end
  if t >= 3500 and t % 200 == 0 then
    print(string.format('V20X t=%d hits=%d p2_st=%02X p2_c=%04X p2_s=%02X p2_d=%04X\n',
      t, hits, r8(0xff8851), r16(0xff88ab), r8(0xff88ad), r16(0xff88ae)))
  end
  if t == 4200 then
    local lista = {}
    for i = 0, N - 1 do
      local d = mx[i] - ini[i]
      if d ~= 0 then lista[#lista + 1] = { i = i, ini = ini[i], mx = mx[i], d = d } end
    end
    table.sort(lista, function(a, b) return a.i < b.i end)
    print('V20X ===== bytes que se moveram (base 0xFF8400, 0x100..=P1, 0x500..=P2) =====')
    for _, e in ipairs(lista) do
      print(string.format('V20X +0x%03X (%06X) ini=%3d max=%3d delta=%+d\n',
          e.i, 0xff8400 + e.i, e.ini, e.mx, e.d))
    end
    print(string.format('V20X amostras=%d hits=%d\n', amostras, hits))
    print('V20X FIM\n'); manager.machine:exit()
  end
  if frame > 8200 then print('V20X TIMEOUT\n'); manager.machine:exit() end
end)
print('V20X inicio\n')
