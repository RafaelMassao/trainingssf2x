-- V26 PROBE 83 - de onde vem a cor do texto: HUD (menu fechado) vs MENU de treino.
-- Imprime os slots de paleta da fonte, todos os registros de fonte (code 0x8xxx)
-- com attr, fotografa os dois estados e ainda mede as canetas efetivas das linhas
-- usadas (col do attr + pen do glifo) para eu saber o que o menu tem que o HUD nao.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/'
local TAG = 'p83'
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
say('P83 chip V25 recarregado\n')

local OBJ = 0x709368          -- espelho legivel do overlay (banco B, slot 621)
local PAL = 0x900000
local function rgb(linha, pen)
  local v = prog:read_u16(PAL + (linha * 16 + pen) * 2)
  local b = v % 32 * 17
  local g = (v // 32) % 32 * 17
  local r = (v // 1024) % 16 * 17
  return string.format('%d,%d,%d', r, g, b)
end

-- status dos slots de paleta da fonte
local function slots()
  local white_a = prog:read_u8(0xff7f16)
  local white_s = prog:read_u8(0xff7f17)
  local green_a = prog:read_u8(0xff7f1c)
  local green_s = prog:read_u8(0xff7f1d)
  local draw = prog:read_u16(0xff7f1e)
  say(string.format('P83 slots: WHITE act=%d slot=%d | GREEN act=%d slot=%d | DRAW_WORD=%04X | MENU_OPEN=%d | HUD_ON=%d\n',
      white_a, white_s, green_a, green_s, draw, prog:read_u8(0xff7f07), prog:read_u8(0xff7f06)))
  for _, row in ipairs({ white_s, green_s, 8 }) do
    local s = ''
    for pen = 0, 15 do s = s .. string.format(' p%d(%s)', pen, rgb(row, pen)) end
    say(string.format('P83 linha %d:%s\n', row, s))
  end
end

-- dump dos registros de fonte visiveis
local function fontes(rotulo)
  local n, vistos = 0, {}
  for i = 0, 239 do
    local o = OBJ + i * 8
    local w0 = prog:read_u16(o)
    local w1 = prog:read_u16(o + 2)
    local w2 = prog:read_u16(o + 4)
    local w3 = prog:read_u16(o + 6)
    if w0 == 0 then break end
    local ext = ((w1 // 8192) % 4) * 0x10000     -- bits 13/14 do y extendem o code
    local code = w2 + ext
    if code >= 0x8000 and code <= 0x87ff then
      local sx = w0 % 512 - 64
      local sy = (w1 % 512) - 16
      table.insert(vistos, string.format('i%03d sx=%3d sy=%3d code=%04X attr=%04X col=%d nx=%d ny=%d',
          i, sx, sy, code, w3, w3 % 32, (w3 // 256) % 16 + 1, (w3 // 4096) % 16 + 1))
      n = n + 1
    end
  end
  say(string.format('P83 %s: %d registros de fonte\n', rotulo, n))
  for _, line in ipairs(vistos) do say('P83   ' .. line .. '\n') end
  local attrs = {}
  for _, line in ipairs(vistos) do
    local a = line:match('attr=(%x+)')
    attrs[a] = (attrs[a] or 0) + 1
  end
  say(string.format('P83 %s: attrs distintos = %s\n', rotulo, table.concat(
      (function() local t = {} for k, v in pairs(attrs) do table.insert(t, k .. 'x' .. v) end return t end)(), ' ')))
end

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local frame, tfight, fase = 0, nil, nil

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
    prog:write_u8(0xff7f04, 0)
    prog:write_u8(0xff7f06, 1)         -- HUD ligado
    say(string.format('P83 LUTA %d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight

  if t == 60 then
    fase = 'HUD'
    say('P83 ===== estado HUD (menu fechado) =====\n')
    slots(); fontes('HUD')
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-hud.png')
  end
  -- segurar P1 Start por mais de 31 ticks abre o menu
  if t == 100 then s1:set_value(1) end
  if t == 190 then
    s1:clear_value()
    say(string.format('P83 t=%d MENU_OPEN=%d\n', t, prog:read_u8(0xff7f07)))
  end
  if t == 230 and fase == 'HUD' and prog:read_u8(0xff7f07) ~= 0 then
    fase = 'MENU'
    say('P83 ===== estado MENU aberto =====\n')
    slots(); fontes('MENU')
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-menu.png')
  end
  if t == 230 and fase == 'HUD' then
    say('P83 MENU NAO ABRIU (MENU_OPEN=0)\n')
  end
  if t == 300 and fase == 'MENU' then
    say('P83 FIM dos dois estados\n'); manager.machine:exit()
  end
  if t == 340 and fase == 'HUD' then
    say('P83 FIM (so HUD)\n'); manager.machine:exit()
  end
  if frame > 20000 then say('P83 TIMEOUT\n'); manager.machine:exit() end
end)
say('P83 inicio\n')
