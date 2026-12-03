-- V26 PROBE 77 - tabela COMPLETA de objetos (sem filtro) + paleta viva.
-- Agora sabemos o formato real pelo codigo do MAME (cps2.cpp::cps2_render_sprites):
--   x      = word0 (bits 0-8), prioridade = bits 13-15   -> tela = x - 64
--   y      = word1 (bits 0-8)                            -> tela = y - 16
--   code   = word2 + ((word1 & 0x6000) << 3)
--   colour = word3: col = colour & 0x1f (base de caneta!), bit5/6 = flipx/flipy,
--            bit7 = offset-fix, nx = ((colour>>8)&0xF)+1, ny = ((colour>>12)&0xF)+1
-- => bit 12 NAO e translucencia: e ny=2 (bloco de 2 linhas).  bit 8 = nx=2 (bloco de
--    2 colunas) - e por isso que a fonte esgarou com 0x01A0.  E o "numero da linha"
--    da paleta e na verdade a BASE DE CANETA (colour & 0x1f), caneta = col + pen.
-- Este probe imprime TODOS os registros nao-zero do banco vivo, decodificados, e a
-- paleta (indices 0..63) para escolher a base de caneta que da branco/cinza.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/windows_v22_build/SSF2X_TREINO_V22_KIT_COMPLETO/chips/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/'
local TAG = 'p77'
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end
end
local fh = io.open(CHIP, 'rb')
local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
say('P77 chip V22 recarregado\n')

local function dec(win, label, lim)
  local n = 0
  for i = 0, lim do
    local a = win + i * 8
    local w0, w1, w2, w3 = prog:read_u16(a), prog:read_u16(a + 2),
        prog:read_u16(a + 4), prog:read_u16(a + 6)
    if w0 ~= 0 or w1 ~= 0 or w2 ~= 0 or w3 ~= 0 then
      local sx = (w0 % 0x200) - 64
      local sy = (w1 % 0x200) - 16
      local code = w2 + ((w1 // 0x2000) % 4) * 0x2000
      local col = w3 % 0x20
      local nx = ((w3 // 0x100) % 0x10) + 1
      local ny = ((w3 // 0x1000) % 0x10) + 1
      say(string.format('P77 %s r%03d @%06X sx=%4d sy=%4d code=%04X col=%2d nx=%d ny=%d w3=%04X pri=%d\n',
          label, i, a, sx, sy, code, col, nx, ny, w3, (w0 // 0x2000) % 8))
      n = n + 1
    end
  end
  say(string.format('P77 %s: %d registros\n', label, n))
  return n
end

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local frame, tfight = 0, nil
emu.register_frame_done(function()
  frame = frame + 1
  if frame == 1100 then coin:set_value(1) end
  if frame == 1104 then coin:clear_value() end
  if frame == 1120 then coin:set_value(1) end
  if frame == 1124 then coin:clear_value() end
  if frame == 1160 then s1:set_value(1) end
  if frame == 1168 then s1:clear_value() end
  if frame == 1240 then s2:set_value(1) end
  if frame == 1248 then s2:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, 0x0a); prog:write_u8(0xff8bdf, 0x0a) end
  if prog:read_u16(0xff8008) == 0x0a and not tfight then
    tfight = frame
    say(string.format('P77 LUTA %d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  if t == 20 then
    say('P77 ===== banco 0x708000 =====\n')
    dec(0x708000, 'B', 0x7FF)
    say('P77 ===== banco 0x700000 =====\n')
    dec(0x700000, 'A', 0x7FF)
  end
  if t == 22 then
    say('P77 ===== paleta: indice 0..79 (caneta absoluta) =====\n')
    for idx = 0, 79 do
      local w = prog:read_u16(0x900000 + idx * 2)
      local r, g, b = w % 16, (w // 16) % 16, (w // 256) % 16
      say(string.format('P77 pal[%02d]=%04X rgb=(%d,%d,%d)\n', idx, w, r * 17, g * 17, b * 17))
    end
  end
  if t == 24 then
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-luta.png')
    say('P77 foto\nP77 FIM\n')
    manager.machine:exit()
  end
  if frame > 20000 then say('P77 TIMEOUT\n'); manager.machine:exit() end
end)
say('P77 inicio\n')
