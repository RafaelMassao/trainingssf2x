-- mame_v38_pal5.lua - prova definitiva (mesmo run, sem cruzar dados):
-- pinta as linhas 0..5 da paleta de OBJETO com cores arbitrarias e desenha
-- tracos com attr = essas linhas nos registros 700..711 (ja provados visiveis
-- com HITBOX=1).  Se o azulejo sair com a cor pintada, a estrategia da V38
-- (escolher linhas livres a cada quadro e regravar a paleta) esta validada.
local CHIP = os.getenv('V37_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local TAG = os.getenv('V38_TAG') or 'v38pb2'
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
local OBJB = 0x708000
local function put(idx, x, y, tile, attr)
  local a = 0x701368 + (idx - 621) * 8
  for _, base in ipairs({a, a + 0x8000}) do
    prog:write_u16(base, 0xE000 | (64 + x))
    prog:write_u16(base + 2, y)
    prog:write_u16(base + 4, tile)
    prog:write_u16(base + 6, attr)
  end
end
local function despeja(nm)
  local fd = io.open(OUT .. TAG .. '_' .. nm .. '.txt', 'w')
  for L = 0, 63 do
    fd:write(string.format('%d', L))
    for pen = 0, 15 do fd:write(string.format(' %04X', w(PAL + L * 32 + pen * 2))) end
    fd:write('\n')
  end
  fd:close()
  say(TAG .. ' despejou ' .. nm .. '\n')
end
local function scan()
  local us = {}
  for i = 400, 799 do
    local a = OBJB + i * 8
    if w(a + 4) ~= 0 then us[w(a + 6) % 128] = true end
  end
  local k = {}
  for L in pairs(us) do k[#k + 1] = L end
  table.sort(k)
  return k
end
local TINTA = {0xF0F0, 0xFF0F, 0xF0FF, 0xFFF0, 0xFF80, 0xF00F}
local NOMES = {'verde', 'magenta', 'ciano', 'amarelo', 'laranja', 'azul'}
local function shot(nm)
  manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. nm .. '.png')
  say(TAG .. ' shot ' .. nm .. '\n')
end
local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local frame, tfight, step = 0, nil, 0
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
  if frame == 1250 then prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10) end
  if w(0xff8008) == 0x0a and not tfight then
    tfight = frame
    prog:write_u8(0xff7f04, 0); prog:write_u8(0xff7f06, 0)
    prog:write_u8(0xff7f35, 0); prog:write_u8(0xff7f37, 1)
    say(string.format('%s LUTA %d usadas=%s\n', TAG, tfight, table.concat(scan(), ',')))
  end
  if not tfight then return end
  local t = frame - tfight
  if step == 0 and t == 80 then
    despeja('antes'); step = 1
  elseif step == 1 and t == 90 then
    shot('sem-tinta'); step = 2
  elseif step == 2 and t == 100 then
    for L = 0, 5 do
      for pen = 0, 15 do prog:write_u16(PAL + L * 32 + pen * 2, TINTA[L + 1]) end
      put(700 + L, L * 16, 41, 0xF273, L)
      put(706 + L, L * 16, 57, 0xF2A8, L)
      say(string.format('%s pintou linha %d (%s)=%04X\n', TAG, L, NOMES[L + 1], TINTA[L + 1]))
    end
    step = 3
  elseif step == 3 and t == 106 then
    shot('com-tinta'); step = 4
  elseif step == 4 and t == 112 then
    despeja('depois')
    say(TAG .. ' FIM\n'); LOG:close(); manager.machine:exit()
  end
  if frame > 20000 then say('TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say(TAG .. ' inicio\n')
