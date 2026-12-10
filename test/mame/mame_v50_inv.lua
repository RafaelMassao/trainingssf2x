-- V50: INVENTARIO da fila de objetos viva, decodificada pelo formato CPS-2 real.
--
-- A nota V45 (reversal_impl/V45_NOTAS_GFX.md, lida do cps2.cpp 0.264) crava o
-- formato: [x, y, code, colour], com nx = (colour>>8)&15 + 1 e
-- ny = (colour>>12)&15 + 1, paleta = colour & 31, e dentro do bloco os tiles sao
-- code + coluna + 16*linha.  Ou seja, UM registro pode cobrir ate 16x16 azulejos.
-- O custo do nosso HUD e proporcional ao NUMERO de registros emitidos por quadro
-- (medido por ablagao: ~33 registros de painel = +3 a 4 de MED; ~47 de caixa = +4 a 5).
--
-- Esta sonda nao tira print e nao pokada nada alem do chip: ela espera a luta,
-- liga HUD+HITBOX, e num quadro quieto despeja os registros vivos dos dois bancos
-- a partir de OBJ_FIRST (registro 621 = 0x701368 / 0x709368), com x, y, code,
-- nx, ny, paleta e quantos azulejos cada registro cobre.  No fim vem o resumo:
-- histograma de nx*ny e a conta de registros x azulejos por faixa de endereco,
-- que he o que precisa cair para o custo ir a zero.
--
-- Envs: V37_CHIP (obrig), V38_TAG, V38_REG (default 160 registros), V38_HIT.
local CHIP = os.getenv('V37_CHIP') or '/tmp/chip_v49a.bin'
local TAG = os.getenv('V38_TAG') or 'inv'
local NREG = tonumber(os.getenv('V38_REG') or '160')
local HIT = tonumber(os.getenv('V38_HIT') or '1')
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local log = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) log:write(s); log:flush() end

local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v); if opcodes then opcodes:write_direct_u16(a, v) end
end
local fh = io.open(CHIP, 'rb'); local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
say(TAG .. ' chip ' .. CHIP .. '\n')

local ports = manager.machine.ioport.ports
local F2 = ports[':IN2'].fields
local BANKS = { { 'A', 0x701368 }, { 'B', 0x709368 } }
local frame, n, dumped = 0, 0, false

local function dump(nome, base)
  local hist, reg, til = {}, 0, 0
  for i = 0, NREG - 1 do
    local a = base + i * 8
    local x = prog:read_u16(a)
    local y = prog:read_u16(a + 2)
    local code = prog:read_u16(a + 4)
    local col = prog:read_u16(a + 6)
    if col ~= 0 then
      local nx = ((col >> 8) & 15) + 1
      local ny = ((col >> 12) & 15) + 1
      local pal = col & 31
      reg = reg + 1; til = til + nx * ny
      local k = nx .. 'x' .. ny
      hist[k] = (hist[k] or 0) + 1
      say(string.format('%s r%-3d @%06x x=%04x y=%04x code=%04x col=%04x nx=%d ny=%d pal=%02d az=%d\n',
          nome, i, a, x, y, code, col, nx, ny, pal, nx * ny))
    end
  end
  local parts = {}
  for k, v in pairs(hist) do parts[#parts + 1] = k .. '=' .. v end
  table.sort(parts)
  say(string.format('%s RESUMO registros=%d azulejos=%d blocos: %s\n', nome, reg, til,
      table.concat(parts, ' ')))
end

emu.register_frame_done(function()
  frame = frame + 1
  if frame == 1100 then F2['Coin 1']:set_value(1) end
  if frame == 1104 then F2['Coin 1']:clear_value() end
  if frame == 1120 then F2['Coin 1']:set_value(1) end
  if frame == 1124 then F2['Coin 1']:clear_value() end
  if frame == 1160 then F2['1 Player Start']:set_value(1) end
  if frame == 1168 then F2['1 Player Start']:clear_value() end
  if frame == 1240 then F2['2 Players Start']:set_value(1) end
  if frame == 1248 then F2['2 Players Start']:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10) end
  if prog:read_u16(0xff8008) == 0x0a and n == 0 then
    n = 1
    say(TAG .. ' LUTA ' .. frame .. '\n')
  end
  if n == 0 then return end
  n = n + 1
  if n % 15 == 0 then prog:write_u8(0xff7f06, 1); prog:write_u8(0xff7f37, HIT) end
  if n == 700 and not dumped then
    dumped = true
    say(string.format('%s PREV=%d PLOW=%d\n', TAG, prog:read_u8(0xff7f19),
        prog:read_u8(0xff7f1a)))
    for _, b in ipairs(BANKS) do dump(b[1], b[2]) end
    say(TAG .. ' FIM\n')
    log:close(); manager.machine:exit()
  end
end)
say(TAG .. ' inicio\n')
