-- V49 SONDA 2: raio-X da FILA.  PLOW=80 registros para desenhar ~6 caixas e o
-- painel custa +4 MED com 34 registros.  A hipotese (lida em v37_boxes.inc:334 e
-- 344) e que as caixas moram num pool FIXO em 0x701900 (registro 800) enquanto o
-- cursor do jogo para em ~0x7016F0 (registro ~734): entre um e outro o nosso
-- motor precisa PREENCHER ~66 registros invisiveis por quadro so para o marcador
-- de fim de lista cair depois das caixas.  Este dump responde: quantos registros
-- existem entre o cursor do jogo e o nosso pool, o que ha em cada um e o que e
-- preenchimento.  Sem rebuild: so le RAM e fotografia.
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v49/'
local TAG = os.getenv('V38_TAG') or 'fila'
local CHIP = os.getenv('V37_CHIP')
local CAM = os.getenv('V38_CAM') or (OUT .. TAG)
os.execute('mkdir -p ' .. OUT .. ' ' .. CAM)
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v); if opcodes then opcodes:write_direct_u16(a, v) end
end
local fh = io.open(CHIP, 'rb'); local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
local function b(a) return prog:read_u8(a) end
local function w(a) return prog:read_u16(a) end
local function L(a) return prog:read_u32(a) end
local ports = manager.machine.ioport.ports
local F2 = ports[':IN2'].fields
local F0 = ports[':IN0'].fields
local okscr, scr = pcall(function() return manager.machine.screens[':screen'] end)
local HUD_ON, HIT_ON = 0xff7f06, 0xff7f37
local PREV, PLOW = 0xff7f19, 0xff7fb8
local SAVE = 0xff7fb4          -- GH_V38_SAVE (long)
local A_BASE = { 0x700000, 0x708000 }
local function rec(base, i)
  return w(base + i * 8), w(base + i * 8 + 2), w(base + i * 8 + 4), w(base + i * 8 + 6)
end
local function acha_cursor(base, from, to)
  -- primeiro registro com marcador de fim (y>=0x8000 ou attr>=0xff00)
  for i = from, to do
    local x, y, c, a = rec(base, i)
    if y >= 0x8000 or a >= 0xff00 then return i end
  end
  return -1
end
local function escaneia(tagq, base)
  say(TAG .. ' --- ' .. tagq .. ' banco ' .. string.format('%06x', base) .. '\n')
  local last = acha_cursor(base, 0, 1023)
  say(TAG .. '  marcador_em_registro=' .. last .. ' (addr ' ..
      string.format('%06x', base + last * 8) .. ')\n')
  -- ocupa=C1 (primeiro offset>=0x1900 com bit15=0 lido por v37_boxes.inc:527)
  local usados, zero = 0, 0
  for i = 0, 1023 do
    local x, y, c, a = rec(base, i)
    if x ~= 0 or y ~= 0 or c ~= 0 or a ~= 0 then usados = usados + 1 else zero = zero + 1 end
  end
  say(TAG .. '  registros_nao_zerados=' .. usados .. ' zerados=' .. zero .. '\n')
  -- histograma por fatia de 64 registros
  for s = 0, 15 do
    local n = 0
    for i = s * 64, s * 64 + 63 do
      local x, y, c, a = rec(base, i)
      if x ~= 0 or y ~= 0 or c ~= 0 or a ~= 0 then n = n + 1 end
    end
    if n > 0 then say(TAG .. string.format('   regs %4d..%4d usados=%d\n', s * 64, s * 64 + 63, n)) end
  end
  -- janela ao redor do cursor do jogo e do nosso pool fixo
  local j = math.max(0, (last > 0 and last or 734) - 6)
  for i = j, math.min(1023, j + 12) do
    local x, y, c, a = rec(base, i)
    say(TAG .. string.format('   [%4d] x=%04x y=%04x code=%04x attr=%04x\n', i, x, y, c, a))
  end
  for i = 796, 830 do
    local x, y, c, a = rec(base, i)
    if i == 796 or i == 830 or (x ~= 0 or y ~= 0 or c ~= 0 or a ~= 0) then
      say(TAG .. string.format('   POOL [%4d] x=%04x y=%04x code=%04x attr=%04x\n', i, x, y, c, a))
    end
  end
  -- quantos registros entre o cursor do jogo e 800 estao preenchidos
  if last > 0 and last < 800 then
    local cheios = 0
    for i = last, 799 do
      local x, y, c, a = rec(base, i)
      if x ~= 0 or y ~= 0 or c ~= 0 or a ~= 0 then cheios = cheios + 1 end
    end
    say(TAG .. '  ENTR_O_CORTE = ' .. (800 - last) .. ' registros; preenchidos=' .. cheios .. '\n')
  end
end
local frame, tfight, ph = 0, nil, 0
emu.register_frame_done(function()
  frame = frame + 1
  if frame == 400 then F2['Coin 1']:set_value(1) end
  if frame == 404 then F2['Coin 1']:clear_value() end
  if frame == 420 then F2['Coin 1']:set_value(1) end
  if frame == 424 then F2['Coin 1']:clear_value() end
  if frame == 460 then F2['1 Player Start']:set_value(1) end
  if frame == 468 then F2['1 Player Start']:clear_value() end
  if frame == 540 then F2['2 Players Start']:set_value(1) end
  if frame == 548 then F2['2 Players Start']:clear_value() end
  if frame == 550 then prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10) end
  if w(0xff8008) == 0x0a and not tfight then tfight = frame end
  if not tfight then return end
  if ph == 0 and frame - tfight > 200 then
    ph = 1
    prog:write_u8(HUD_ON, 0); prog:write_u8(HIT_ON, 0)
  elseif ph == 1 and frame - tfight > 240 then
    ph = 2
    escaneia('SEM_OVERLAY', A_BASE[1])
    prog:write_u8(HUD_ON, 1); prog:write_u8(HIT_ON, 1)
  elseif ph == 2 and frame - tfight > 260 then
    ph = 3
    escaneia('HUD_HIT_ON', A_BASE[1])
    escaneia('HUD_HIT_ON_B', A_BASE[2])
    say(TAG .. '  PREV=' .. b(PREV) .. ' PLOW=' .. w(PLOW) .. '\n')
    local sv = L(SAVE)
    if sv >= 0x700000 and sv < 0x702000 then say(TAG .. '  SAVE=' .. string.format('%06x', sv) .. '\n') end
    if okscr and scr then pcall(function() scr:snapshot(CAM .. '/fila.png') end) end
    say(TAG .. ' FIM\n'); LOG:close(); manager.machine:exit()
  end
  if frame > 30000 then say(TAG .. ' TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say(TAG .. ' inicio\n')
