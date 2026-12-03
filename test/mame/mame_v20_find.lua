-- V20 PROBE 8 - descobrir os campos de stun de verdade
-- (a) dump do codigo nativo 0x7F000..0x7F1FF para desmontar depois
-- (b) diff byte-a-byte do objeto do P2 (0xFF8800..0xFF8BFF) ao dar golpes
local KIT = (os.getenv('V20_KIT') or
    '/home/ubuntu/work/ssf2x_analysis/windows_v19_build/SSF2X_TREINO_V19_KIT_COMPLETO')
local OUT = (os.getenv('V20_OUT') or '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v20/')
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local r8 = function(a) return prog:read_u8(a) end
local r16 = function(a) return prog:read_u16(a) end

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

-- (a) dump
local f = io.open(OUT .. 'code7f.hex', 'w')
for a = 0x7f000, 0x7f1ff, 16 do
  local s = string.format('%06X ', a)
  for i = 0, 15 do s = s .. string.format('%02X ', r8(a + i)) end
  f:write(s .. '\n')
end
f:close()
f = io.open(OUT .. 'code7f2.hex', 'w')
for a = 0x7f200, 0x7f3ff, 16 do
  local s = string.format('%06X ', a)
  for i = 0, 15 do s = s .. string.format('%02X ', r8(a + i)) end
  f:write(s .. '\n')
end
f:close()

local frame, tfight, base = 0, nil, nil
local function snap()
  local t = {}
  for i = 0, 0x3ff do t[i] = r8(0xff8800 + i) end
  return t
end
local function diff(tag)
  if not base then return end
  local cur = snap()
  local partes = {}
  for i = 0, 0x3ff do
    if cur[i] ~= base[i] then
      partes[#partes + 1] = string.format('+%03X:%02X>%02X', i, base[i], cur[i])
    end
  end
  print(string.format('V20V %s diffs=%d %s\n', tag, #partes, table.concat(partes, ' ')))
end

local function batida(k)
  at(4400 + k * 40, function()
    prog:write_u16(0xff8854, r16(0xff8454) - 40)
    base = snap()
    HK:set_value(1)
  end)
  at(4400 + k * 40 + 6, function() HK:clear_value() end)
  at(4400 + k * 40 + 14, function() diff('g' .. k .. ' f+14 st=' .. string.format('%02X', r8(0xff8851))) end)
  at(4400 + k * 40 + 30, function() diff('g' .. k .. ' f+30 st=' .. string.format('%02X', r8(0xff8851))) end)
end
for k = 1, 12 do batida(k) end

emu.register_frame_done(function()
  frame = frame + 1
  for j = #Q, 1, -1 do
    if frame >= Q[j].f then Q[j].fn(); table.remove(Q, j) end
  end
  if prog:read_u16(0xff8008) == 0x0a and not tfight then
    tfight = frame
    print(string.format('V20V LUTA frame=%d dizzy=%d stun_menu=%d\n',
        frame, r8(0xff7f04), r8(0xff7f06)))
    prog:write_u8(0xff7f04, 0)
    print(string.format('V20V dizzy agora=%d\n', r8(0xff7f04)))
  end
  if tfight and frame - tfight == 5200 then
    print('V20V repouso 3s depois:\n')
    base = snap(); at(frame + 180, function() diff('repouso') end)
  end
  if frame > 11000 then print('V20V FIM\n'); manager.machine:exit() end
end)
print('V20V inicio\n')
