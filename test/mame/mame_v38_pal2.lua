-- mame_v38_pal2.lua - quais das 128 linhas de paleta de OBJETO estao livres e
-- se podemos pintar uma delas e ver o azulejo com attr=linha mudar de cor.
-- Passo 1: despeja as 128 linhas em dois quadros e marca as "todas pretas" e as
-- estaveis.  Passo 2: pinta 6 linhas candidatas com (vermelho, verde, azul,
-- amarelo, branco, preto), escreve 6 azulejos com attr = essas linhas e tira
-- snapshot; depois compara com o snapshot anterior para ver se MAIS ALGUMA
-- coisa na tela mudou (se mudar, a linha e usada por grafico do jogo).
local CHIP = os.getenv('V37_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local TAG = os.getenv('V38_TAG') or 'v38p2'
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

local PAL = 0x900000
local function linha(L) return PAL + L * 32 end
local function dump()
  local t = {}
  for L = 0, 127 do
    local s = {}
    for i = 0, 15 do s[i + 1] = w(linha(L) + i * 2) end
    t[L + 1] = s
  end
  return t
end
local function pretas(s)
  for _, v in ipairs(s) do if v ~= 0 then return false end end
  return true
end
local function uniforme(s)
  for i = 2, 16 do if s[i] ~= s[1] then return false end end
  return true
end

local FIRST = 0x701368
local function put(idx, x, y, tile, attr)
  local a = FIRST + (idx - 621) * 8
  for _, base in ipairs({a, a + 0x8000}) do
    prog:write_u16(base, 0xE000 | (64 + x))
    prog:write_u16(base + 2, y)
    prog:write_u16(base + 4, tile)
    prog:write_u16(base + 6, attr)
  end
end
local function shot(nm)
  manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. nm .. '.png')
  say(TAG .. ' shot ' .. nm .. '\n')
end
local RGB = {0x000f, 0x00f0, 0x0f00, 0x0ff0, 0x0fff, 0x0000}
local NOMES = {'vermelho', 'verde', 'azul', 'amarelo', 'branco', 'preto'}
local alvos = {}

say(TAG .. ' .1\n')
local ports = manager.machine.ioport.ports
say(TAG .. ' .2\n')
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
say(TAG .. ' .3\n')
local frame, tfight, step, d1 = 0, nil, 0, nil
emu.register_frame_done(function()
  frame = frame + 1
  if frame % 600 == 0 then say(string.format('%s t=%d st=%04X cont=%04X\n', TAG, frame, w(0xff8008), w(0xff800a))) end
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
    prog:write_u8(0xff7f35, 0); prog:write_u8(0xff7f37, 0)
    say(string.format('%s LUTA %d\n', TAG, tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  if step == 0 and t == 70 then
    d1 = dump(); step = 1
    local fd = io.open(OUT .. TAG .. '_pal.txt', 'w')
    for L = 0, 127 do
      fd:write(string.format('%d', L))
      for i = 1, 16 do fd:write(string.format(' %04X', d1[L + 1][i])) end
      fd:write('\n')
    end
    fd:close()
    say(TAG .. ' dump1 ok\n')
  elseif step == 1 and t == 110 then
    local d2 = dump()
    local livres, estaveis = {}, 0
    for L = 0, 127 do
      local a, c = d1[L + 1], d2[L + 1]
      local igual = true
      for i = 1, 16 do if a[i] ~= c[i] then igual = false break end end
      if igual then estaveis = estaveis + 1 end
      if igual and pretas(a) then livres[#livres + 1] = L end
      if igual and uniforme(a) and not pretas(a) then
        say(string.format('L=%3d uniforme nao-preta valor=%04X\n', L, a[1]))
      end
    end
    say(string.format('%s estaveis=%d/128 todas-pretas-estaveis=%s\n',
        TAG, estaveis, table.concat(livres, ',')))
    for i = 1, math.min(6, #livres) do alvos[i] = livres[i] end
    step = 2
  elseif step == 2 and t == 120 then
    shot('sem-tinta')
    step = 3
  elseif step == 3 and t == 130 then
    for i, L in ipairs(alvos) do
      for j = 0, 15 do prog:write_u16(linha(L) + j * 2, RGB[i]) end
      put(740 + i, (i - 1) * 16, 105, 0xF273, L)
      say(string.format('%s linha %d pintada %s (attr=%d)\n', TAG, L, NOMES[i], L))
    end
    step = 4
  elseif step == 4 and t == 136 then
    shot('com-tinta')
    say(TAG .. ' FIM\n'); LOG:close(); manager.machine:exit()
  end
  if frame > 20000 then say('TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say(TAG .. ' inicio\n')
