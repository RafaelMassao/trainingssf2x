-- mame_v38_pal.lua - mapa definitivo attr -> cor na tela.
-- Escreve 64 azulejos de linha (0xF273) por lote, um por valor de attr 0..255,
-- em 4 linhas de tela (y=40,56,72,88) x 16 colunas, e tira um snapshot por lote.
-- Com HUD=0 e HITBOX=1 o trim da ROM limpa apenas [621, 621+PREV), entao os
-- registros 700..763 escritos aqui sobrevivem e sao renderizados.
local CHIP = os.getenv('V37_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local TAG = os.getenv('V38_TAG') or 'v38pal'
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end
end
local fh = io.open(CHIP, 'rb'); local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
local function b(a) return prog:read_u8(a) end
local function w(a) return prog:read_u16(a) end
local function q(a) return prog:read_u32(a) end
say(string.format('%s chip %d B hook=%04X\n', TAG, #raw, w(0x382794)))

local FIRST = 0x701368            -- registro 621
local IDX0 = 700
local function put(idx, x, y, tile, attr)
  local a = FIRST + (idx - 621) * 8
  for _, base in ipairs({a, a + 0x8000}) do
    prog:write_u16(base, 0xE000 | (64 + x))
    prog:write_u16(base + 2, y)
    prog:write_u16(base + 4, tile)
    prog:write_u16(base + 6, attr)
  end
end
local function blank(idx)
  local a = FIRST + (idx - 621) * 8
  for _, base in ipairs({a, a + 0x8000}) do
    for o = 0, 6, 2 do prog:write_u16(base + o, 0) end
  end
end
local function lote(k)
  for i = 0, 63 do
    local attr = k * 64 + i
    put(IDX0 + i, (i % 16) * 16, 41 + (i // 16) * 16, 0xF273, attr)
  end
  say(string.format('%s lote %d attrs %d..%d\n', TAG, k, k * 64, k * 64 + 63))
end

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local frame, tfight, nextlote, shotat = 0, nil, 0, nil
local function shot(nm)
  manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. nm .. '.png')
  say(TAG .. ' shot ' .. nm .. '\n')
end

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
  if frame == 1250 then
    prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10)
  end
  if w(0xff8008) == 0x0a and not tfight then
    tfight = frame
    prog:write_u8(0xff7f04, 0)   -- painel de treino desligado
    prog:write_u8(0xff7f06, 0)   -- HUD off
    prog:write_u8(0xff7f35, 0)   -- direcao livre
    prog:write_u8(0xff7f37, 1)   -- HITBOX on (trim pequeno)
    say(string.format('%s LUTA %d PREV=%d anim=%06X hbox=%06X\n',
        TAG, tfight, b(0xff7f19), q(0xff8468), q(0xff8482)))
    shot('antes')
  end
  if not tfight then return end
  local t = frame - tfight
  if nextlote < 4 and t >= 60 and (t - 60) % 14 == 0 then
    lote(nextlote); nextlote = nextlote + 1; shotat = frame + 3
  elseif shotat and frame == shotat then
    shot('lote' .. (nextlote - 1)); shotat = nil
    if nextlote == 4 then
      for i = 0, 63 do blank(IDX0 + i) end
      say(TAG .. ' FIM\n'); LOG:close(); manager.machine:exit()
    end
  end
  if frame > 20000 then say('TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say(TAG .. ' inicio')
