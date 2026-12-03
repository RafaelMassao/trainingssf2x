-- mame_v38_pal4.lua - prova de fogo da estrategia V38:
--   1) varre os registros do proprio jogo (400..799) e marca as linhas de paleta
--      de objeto em uso;
--   2) escolhe 6 linhas LIVRES na janela 112..127;
--   3) pinta cada linha inteira (16 canetas) com uma cor alvo e desenha tracos
--      horizontais (0xF273) e verticais (0xF2A8) com attr = essas linhas;
--   4) snapshots antes/depois.
-- Queremos confirmar: (a) a cor vem exatamente como pintamos, (b) o traco continua
-- hairline (azulejo nao vira bloco solido quando todas as canetas tem cor),
-- (c) NENHUM pixel fora dos nossos azulejos mudou (nada do jogo foi estragado).
local CHIP = os.getenv('V37_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local TAG = os.getenv('V38_TAG') or 'v38p9'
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
local function w(a) return prog:read_u16(a) end
say(string.format('%s chip %d B\n', TAG, #raw))

local OBJB = 0x708000        -- banco B (visivel), registro 0
local PAL = 0x900000
local function put(idx, x, y, tile, attr)
  local a = 0x701368 + (idx - 621) * 8
  for _, base in ipairs({a, a + 0x8000}) do
    prog:write_u16(base, 0xE000 | (64 + x))
    prog:write_u16(base + 2, y)
    prog:write_u16(base + 4, tile)
    prog:write_u16(base + 6, attr)
  end
end
local function blank(idx)
  local a = 0x701368 + (idx - 621) * 8
  for _, base in ipairs({a, a + 0x8000}) do
    for o = 0, 6, 2 do prog:write_u16(base + o, 0) end
  end
end
local function scan()
  local us = {}
  for i = 400, 799 do
    local a = OBJB + i * 8
    if w(a + 4) ~= 0 then us[w(a + 6) % 128] = true end
  end
  return us
end
local ALVOS = {0xFF00, 0xF0F0, 0xF00F, 0xFFF0, 0xFFFF, 0xF222}
local NOMES = {'vermelho', 'verde', 'azul', 'amarelo', 'branco', 'cinza-escuro'}
local function shot(nm)
  manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. nm .. '.png')
  say(TAG .. ' shot ' .. nm .. '\n')
end
local linhas = {}
local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local f = in0.fields
local rt, b1 = f['P1 Right'], f['P1 Button 1']
local REL, frame, tfight, step = {}, 0, nil, 0
local function hold(k, n) k:set_value(1); REL[#REL + 1] = { k = k, at = frame + (n or 4) } end
emu.register_frame_done(function()
  frame = frame + 1
  for i = #REL, 1, -1 do if frame >= REL[i].at then REL[i].k:clear_value(); table.remove(REL, i) end end
  if frame == 1100 then coin:set_value(1) end
  if frame == 1104 then coin:clear_value() end
  if frame == 1120 then coin:set_value(1) end
  if frame == 1124 then coin:clear_value() end
  if frame == 1160 then s1:set_value(1) end
  if frame == 1168 then s1:clear_value() end
  if frame == 1240 then s2:set_value(1) end
  if frame == 1248 then s2:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10) end
  if w(0xff8008) == 0x0a and not tfight then
    tfight = frame
    prog:write_u8(0xff7f04, 0); prog:write_u8(0xff7f06, 0)
    prog:write_u8(0xff7f35, 0); prog:write_u8(0xff7f37, 1)
    say(string.format('%s LUTA %d\n', TAG, tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  if step == 0 and t == 80 then
    local us = scan()
    for L = 127, 112, -1 do if not us[L] and #linhas < 6 then linhas[#linhas + 1] = L end end
    say(string.format('%s livres: %s (usadas: ', TAG, table.concat(linhas, ',')))
    local k = {}
    for L in pairs(us) do k[#k + 1] = L end
    table.sort(k)
    say(table.concat(k, ',') .. ')\n')
    step = 1
  elseif step == 1 and t == 90 then
    shot('sem-tinta')
    step = 2
  elseif step == 2 and t == 100 then
    for i, L in ipairs(linhas) do
      for pen = 0, 15 do prog:write_u16(PAL + L * 32 + pen * 2, ALVOS[i]) end
      -- linha horizontal (0xF273) e vertical (0xF2A8) para cada cor
      put(760 + (i - 1) * 2, (i - 1) * 32, 40, 0xF273, L)
      put(761 + (i - 1) * 2, (i - 1) * 32, 57, 0xF2A8, L)
      say(string.format('%s linha %d = %s\n', TAG, L, NOMES[i]))
    end
    step = 3
  elseif step == 3 and t == 101 then
    for i, L in ipairs(linhas) do
      local a = 0x701368 + (760 + (i - 1) * 2 - 621) * 8 + 0x8000
      local a2 = a + 8
      say(string.format('%s cobre L=%d pal[0]=%04X reg=%04X,%04X,%04X,%04X  reg2=%04X,%04X,%04X,%04X\n',
          TAG, L, prog:read_u16(PAL + L * 32),
          w(a), w(a + 2), w(a + 4), w(a + 6), w(a2), w(a2 + 2), w(a2 + 4), w(a2 + 6)))
    end
    say(string.format('%s PREV=%d\n', TAG, prog:read_u8(0xff7f19)))
  elseif step == 3 and t == 106 then
    shot('com-tinta')
    step = 4
  elseif step == 4 and t == 116 then
    -- segunda foto com a mesma tinta, 10 quadros depois (estabilidade)
    shot('depois')
    for i = 0, 11 do blank(760 + i) end
    step = 5
  elseif step == 5 and t == 126 then
    say(TAG .. ' FIM\n'); LOG:close(); manager.machine:exit()
  end
  if frame > 20000 then say('TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say(TAG .. ' inicio\n')
