-- V20 PROBE 6 - (a) tile solido p/ barra e (b) campos de stun com STUN normal
--
-- (a) A tabela de underlay do HUD (payload 0x381CA0, 10 registros de 8 bytes) e
--     copiada VERBATIM para a lista de objetos, inclusive a palavra de atributo.
--     Troco os 10 por variantes de tile/atributo e fotografio: e assim descubro
--     qual combinacao desenha um bloco solido na cor da fonte.
-- (b) Posa DIZZY_MODE=0 (normal) para o stun nativo acontecer, encosto o P2 e
--     aperto HK 24 vezes, amostrando +0x58..+0x62 do objeto do P2 a cada quadro.
--     Quem muda e onde fica o acumulador e a janela de decaimento.

local KIT = (os.getenv('V20_KIT') or
    '/home/ubuntu/work/ssf2x_analysis/windows_v19_build/SSF2X_TREINO_V19_KIT_COMPLETO')
local OUT = (os.getenv('V20_OUT') or './')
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
if not fh then print('V20T ERRO sem chip\n') os.exit(1) end
local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
print(string.format('V20T ROM10=%dB hook=0x%04X\n', #raw, prog:read_direct_u16(0x782a0)))

local UNDER = 0x381ca0
local backup = {}
for i = 0, 9 do
  backup[i * 4 + 1], backup[i * 4 + 2] = prog:read_direct_u16(UNDER + i * 8), prog:read_direct_u16(UNDER + i * 8 + 2)
  backup[i * 4 + 3], backup[i * 4 + 4] = prog:read_direct_u16(UNDER + i * 8 + 4), prog:read_direct_u16(UNDER + i * 8 + 6)
end
-- variantes: tile, atributo (grupo<<8 | zoom)
local VAR = {
  { 0x0000, 0x0d08 }, { 0x0000, 0x0d09 }, { 0x0000, 0x0d04 }, { 0x0000, 0x1108 },
  { 0x0000, 0x1109 }, { 0x8000, 0x0d08 }, { 0x0041, 0x0d08 }, { 0xf270, 0x0d08 },
  { 0x0000, 0x0d05 }, { 0x0000, 0x0d0c },
}
local function escreve_variantes()
  for n, v in ipairs(VAR) do
    local b = UNDER + (n - 1) * 8
    poke16(b, 0xe000 | (16 + (n - 1) * 36))
    poke16(b + 2, 0x00a0)
    poke16(b + 4, v[1])
    poke16(b + 6, v[2])
    print(string.format('V20T var%02d tile=%04X attr=%04X x=%d y=160\n', n - 1, v[1], v[2], 16 + (n - 1) * 36))
  end
end
local function restaura_underlay()
  for i = 0, 9 do
    local b = UNDER + i * 8
    poke16(b, backup[i * 4 + 1]); poke16(b + 2, backup[i * 4 + 2])
    poke16(b + 4, backup[i * 4 + 3]); poke16(b + 6, backup[i * 4 + 4])
  end
end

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

local MAX = {}
local function amostra(tag)
  local s = {}
  for k = 0x58, 0x64 do
    local a = 0xff8800 + 0x4e + k
    local v = r8(a)
    local key = string.format('+%02X', k)
    MAX[key] = math.max(MAX[key] or 0, v)
    s[#s + 1] = key .. '=' .. string.format('%02X', v)
  end
  print(string.format('V20T %-10s state=%02X hp=%d %s | +5C=%04X +5E=%04X\n', tag,
      r8(0xff8851), r8(0xff8878), table.concat(s, ' '), r16(0xff885c), r16(0xff885e)))
end

local frame, tfight = 0, nil
emu.register_frame_done(function()
  frame = frame + 1
  for j = #Q, 1, -1 do
    if frame >= Q[j].f then Q[j].fn(); table.remove(Q, j) end
  end
  if prog:read_u16(0xff8008) == 0x0a and not tfight then
    tfight = frame
    prog:write_u8(0xff7f04, 0)                     -- STUN normal
    print(string.format('V20T LUTA frame=%d dizzy_mode=%d\n', frame, r8(0xff7f04)))
  end
  if not tfight then return end
  local t = frame - tfight
  if t == 200 then escreve_variantes() end
  if t == 260 then
    manager.machine.screens[':screen']:snapshot(OUT .. 'variantes.png')
    restaura_underlay()
    print('V20T underlay restaurado\n')
  end
  if t >= 400 and t <= 1500 and (t - 400) % 40 == 0 then       -- 24 toques de HK
    local k = (t - 400) // 40
    prog:write_u16(0xff8854, r16(0xff8454) - 34)
    HK:set_value(1)
    at(frame + 8, function() HK:clear_value() end)
    if k % 4 == 0 then amostra('toque' .. k) end
  end
  if t == 1560 then amostra('parou') end
  if t == 1700 then amostra('mais_tarde') end
  if t == 2400 then amostra('fim') end
  if t == 2500 then
    print('V20T MAXimos: ')
    local chaves = {}
    for k in pairs(MAX) do chaves[#chaves + 1] = k end
    table.sort(chaves)
    for _, k in ipairs(chaves) do io.write(string.format('%s=%02X ', k, MAX[k])) end
    print('\nV20T FIM\n'); manager.machine:exit()
  end
  if frame > 8000 then print('V20T TIMEOUT\n'); manager.machine:exit() end
end)
print('V20T inicio\n')
