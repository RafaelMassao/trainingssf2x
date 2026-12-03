-- V23 PROBE 66 - Dois pontos abertos no build V23:
--  (a) a tarja 0x1109 tem o BIT 12 = TRANSLUCENCIA da CPS-2: por isso o azulejo
--      solido apareceu as "florzinhas" (metade palco).  Grade compara o MESMO
--      azulejo com attr 0x8109 (opaco) e 0x1109 (translucido).
--  (b) o texto saiu AZUL, nao branco: a rotina que regrava a linha 0x080 nao
--      valeu.  Aqui a sonda escreve as linhas 0x080/0x081/0x082 direto no espaco
--      da paleta (mesmo endereco 0x900000 que o payload usa) e fotografa; se o
--      texto ficar branco, o endereco esta certo e o problema e o MOMENTO da
--      escrita no payload.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/'
local TAG = 'p66'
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
local UNDER = nil
for p = 0x380000, 0x388000, 2 do
  if prog:read_u16(p) == 0xF244 and prog:read_u16(p + 2) == 0x1109 then UNDER = p - 4; break end
end
say(string.format('P66 UNDER=%06X\n', UNDER or 0))
local TILE = { 0xF244, 0xF248, 0xF24C, 0xF254, 0x5000, 0x7A00, 0xDA00, 0xF130, 0xF3A0, 0xF3CC }
local SX = { 40, 76, 112, 148, 184 }

local function dump_pal(tag)
  local s = tag .. ':'
  for row = 0x080, 0x082 do
    s = s .. string.format(' [%03X]', row)
    for pen = 0, 3 do
      local v = prog:read_u16(0x900000 + (row * 16 + pen) * 2)
      s = s .. string.format(' %04X', v)
    end
  end
  say(s .. '\n')
end

local function grid(attr)
  for i = 1, 10 do
    poke16(UNDER + (i - 1) * 8 + 0, 0xE000 + 64 + SX[((i - 1) % 5) + 1])
    poke16(UNDER + (i - 1) * 8 + 2, (i - 1) < 5 and 0x00C0 or 0x00D8)
    poke16(UNDER + (i - 1) * 8 + 4, TILE[i])
    poke16(UNDER + (i - 1) * 8 + 6, attr)
  end
end

local function restore_production()
  for i = 0, 41 do
    local y, xo
    if i < 36 then
      y = 0x38 + (math.floor(i / 12)) * 0x10
      xo = 0x58 + (i % 12) * 16
    else
      y = 0x5c
      xo = 0x128 + (i - 36) * 16
    end
    poke16(UNDER + i * 8 + 0, 0xE000 + xo)
    poke16(UNDER + i * 8 + 2, y)
    poke16(UNDER + i * 8 + 4, 0xF244)
    poke16(UNDER + i * 8 + 6, 0x1109)
  end
end

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local frame, tfight, lote = 0, nil, 0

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
    prog:write_u8(0xff88ad, 28)
    prog:write_u8(0xff88ab, 90)
    say(string.format('P66 LUTA %d\n', tfight))
    dump_pal('PALETA_NO_FIGHT')
  end
  if not tfight then return end
  local t = frame - tfight
  prog:write_u8(0xff88ad, 28)
  prog:write_u8(0xff88ab, 90)
  if t == 100 then
    lote = 1
    grid(0x8109)
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-a-opaco.png')
    say('P66 lot1 attr 0x8109 (opaco)\n')
  elseif t == 140 and lote == 1 then
    lote = 2
    grid(0x1109)
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-b-translucido.png')
    say('P66 lot2 attr 0x1109 (translucido)\n')
  elseif t == 180 and lote == 2 then
    lote = 3
    restore_production()
    -- escreve as 3 linhas via Lua: branco / amarelo / ciano
    for pen = 0, 15 do
      poke16(0x900000 + (0x080 * 16 + pen) * 2, 0x0FFF)
      poke16(0x900000 + (0x081 * 16 + pen) * 2, 0x00FF)
      poke16(0x900000 + (0x082 * 16 + pen) * 2, 0x0FF0)
    end
    dump_pal('PALETA_APOES_POKER')
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-c-poker-pal.png')
    say('P66 lot3 tabela restaurada + paleta escrita em Lua\n')
  elseif t == 220 and lote == 3 then
    lote = 4
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-d-quadros-depois.png')
    dump_pal('PALETA_40_QUADROS_DEPOIS')
    say('P66 lot4 (o payload reescreve a cada quadro; ve se o jogo venceu)\n')
    say('P66 FIM\n')
    manager.machine:exit()
  end
  if frame > 20000 then say('P66 TIMEOUT\n'); manager.machine:exit() end
end)
say('P66 inicio\n')
