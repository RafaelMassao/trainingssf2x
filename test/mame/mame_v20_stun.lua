-- V20 PROBE 5 - (a) formato de sprite p/ barras e (b) campos reais de stun
--
-- (a) Sobrescrevo o FIM da tabela de etiquetas do HUD (dados em ROM10, lidos a
--     cada quadro) por 14 registros de teste com combinacoes de codigo de tile,
--     nibble de tamanho do word0 e palavra de atributo. A foto diz qual deles
--     desenha um bloco solido, de que tamanho e cor.
-- (b) Encosto o P2 no P1 escrevendo X do objeto e aperto HK; logo os bytes ao
--     redor de +0x5A/+0x5C/+0x5E do objeto do P2 a cada quadro, junto com o
--     estado (0x0E = hitstun). Isso identifica acumulador de stun, janela de
--     decaimento ("link") e duracao do dizzy.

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

local fh = io.open(KIT .. '/chips/ssf2xjdi_training.10', 'rb')
if not fh then print('V20S ERRO sem chip\n') os.exit(1) end
local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
print(string.format('V20S ROM10=%dB hook=0x%04X\n', #raw, prog:read_direct_u16(0x782a0)))

local LABELS = 0x381cf0
local under_backup = {}
for i = 0, 13 do
  under_backup[i] = { prog:read_direct_u16(LABELS + 8 * (53 - 14) + i * 8),
                      prog:read_direct_u16(LABELS + 8 * (53 - 14) + i * 8 + 2),
                      prog:read_direct_u16(LABELS + 8 * (53 - 14) + i * 8 + 4),
                      prog:read_direct_u16(LABELS + 8 * (53 - 14) + i * 8 + 6) }
end

-- variante: {tile, nibble_word0, palavra4}
local VAR = {
  { 0x8000, 0xe, 0x1109 }, { 0x8000, 0xe, 0x1108 }, { 0x8000, 0xe, 0x0109 },
  { 0x0000, 0xe, 0x1109 }, { 0xf270, 0xe, 0x1109 }, { 0xf270, 0xd, 0x1109 },
  { 0xf270, 0xc, 0x1109 }, { 0x8000, 0xd, 0x1109 }, { 0x8000, 0xc, 0x1109 },
  { 0x804d, 0xe, 0x1109 }, { 0x8000, 0xe, 0x1116 }, { 0x8000, 0xe, 0x1112 },
  { 0x8000, 0xe, 0x110d }, { 0x8000, 0xe, 0x1100 },
}
local function escreve_teste()
  for n, v in ipairs(VAR) do
    local base = LABELS + 8 * (53 - 14) + (n - 1) * 8
    poke16(base, (v[2] * 4096) | (16 + (n % 7) * 48))
    poke16(base + 2, 0x0078 + ((n - 1) // 7) * 24)
    poke16(base + 4, v[1])
    poke16(base + 6, v[3])
  end
  print('V20S teste de sprites escrito nas ultimas 14 etiquetas\n')
end
local function restaura_teste()
  for i = 0, 13 do
    local base = LABELS + 8 * (53 - 14) + i * 8
    local w = under_backup[i]
    poke16(base, w[1]); poke16(base + 2, w[2]); poke16(base + 4, w[3]); poke16(base + 6, w[4])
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

local frame, tfight, fase, logado = 0, nil, 'luta', 0
local HIST = {}
local function amostra(tag)
  local b = {}
  for k = 0, 7 do b[k] = prog:read_u8(0xff885a + k) end
  local s = {}
  for k = 0, 7 do s[k + 1] = string.format('+%02X=%02X', 0x5a + k, b[k]) end
  print(string.format('V20S %s p2_state=%02X %s | p1 +5A=%02X +5C=%04X +5E=%04X\n', tag,
      prog:read_u8(0xff8851), table.concat(s, ' '), prog:read_u8(0xff845a),
      prog:read_u16(0xff845c), prog:read_u16(0xff845e)))
end
local function taps(n, ini, passo)
  for k = 0, n - 1 do
    at(ini + k * passo, function()
      prog:write_u16(0xff8854, prog:read_u16(0xff8454) - 36)
      HK:set_value(1)
    end)
    at(ini + k * passo + 8, function() HK:clear_value() end)
  end
end
taps(14, 4300, 40)

emu.register_frame_done(function()
  frame = frame + 1
  for j = #Q, 1, -1 do
    if frame >= Q[j].f then Q[j].fn(); table.remove(Q, j) end
  end
  if prog:read_u16(0xff8008) == 0x0a and not tfight then tfight = frame end
  if not tfight then return end
  local t = frame - tfight
  if t == 300 then escreve_teste() end
  if t == 380 then manager.machine.screens[':screen']:snapshot(OUT .. 'sprites.png'); restaura_teste() end
  if t == 400 then amostra('antes-de-bater') end
  if frame >= 4300 and frame <= 4860 and frame % 20 == 0 then
    amostra('hk' .. string.format('-%03d', frame - 4300))
  end
  if frame == 5100 then
    amostra('depois-de-parar')
    print(string.format('V20S p2 +5C(w)=%04X +5E(w)=%04X state=%02X\n',
        prog:read_u16(0xff885c), prog:read_u16(0xff885e), prog:read_u8(0xff8851)))
    manager.machine.screens[':screen']:snapshot(OUT .. 'stun-depois.png')
    print('V20S FIM\n'); manager.machine:exit()
  end
  if frame > 7000 then print('V20S TIMEOUT\n'); manager.machine:exit() end
end)
print('V20S inicio\n')
