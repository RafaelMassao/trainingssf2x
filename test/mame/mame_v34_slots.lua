-- Sonda 103 (V34) - ORÇAMENTO de objetos do menu.  A RAM de objetos da CPS-2 fica
-- em 0x700000..0x701FFF (2 bancos de 512) e espelhada em +0x8000; o cursor do
-- nosso overlay anda por lá e OBJ_END = 0x7015F0.  Esta sonda dumpa a fila
-- inteira do banco primário (slot, x, y, tile, attr) com o menu FECHADO e ABERTO
-- nas três abas, para saber quantos slots ainda sobram antes do terminator.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v34/'
local LOG = io.open(OUT .. 'v34slots.log', 'w')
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
say('P103 chip V34 recarregado\n')

local function fila(nm)
  local n = 0
  local linhas = {}
  for a = 0x700000, 0x701fff, 8 do
    local code = prog:read_u16(a + 4)
    local x = prog:read_u16(a)
    if x < 0xe000 then
      table.insert(linhas, string.format('%06X r%d x%04X y%04X t%04X a%04X',
          a, (a - 0x700000) // 8, x, prog:read_u16(a + 2), code, prog:read_u16(a + 6)))
    elseif code ~= 0 and n < 4 then
      table.insert(linhas, string.format('%06X r%d terminator?', a, (a - 0x700000) // 8))
    end
    if x >= 0xe000 then n = n + 1 end
  end
  say('P103 ' .. nm .. ' entradas com x>=0xe000: ' .. n .. '\n')
  for _, l in ipairs(linhas) do say('  ' .. l .. '\n') end
end

-- só o intervalo do nosso overlay, compacto
local function overlay(nm, lo, hi)
  local cnt = { tot = 0, peca = 0, glifo = 0, outro = 0 }
  local first, last
  for a = lo, hi, 8 do
    local x = prog:read_u16(a)
    local code = prog:read_u16(a + 4)
    if x >= 0xe000 and code ~= 0 then
      cnt.tot = cnt.tot + 1
      if not first then first = a end
      last = a
      if code >= 0x8020 and code <= 0x805a then
        cnt.glifo = cnt.glifo + 1
      elseif code >= 0xf000 and code <= 0xffff then
        cnt.peca = cnt.peca + 1
      else
        cnt.outro = cnt.outro + 1
      end
    end
  end
  say(string.format('P103 %s overlay [%06X..%06X] tot=%d glifo=%d peca=%d outro=%d (slots ate OBJ_END 7015F0: %d)\n',
      nm, first or 0, last or 0, cnt.tot, cnt.glifo, cnt.peca, cnt.outro,
      first and ((0x7015f0 - first) // 8) or 0))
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
    prog:write_u8(0xff7f04, 0); prog:write_u8(0xff7f06, 1)
    prog:write_u8(0xff7f12, 0); prog:write_u8(0xff7f35, 0)
    say(string.format('P103 LUTA %d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  if t == 60 then overlay('fechado', 0x700000, 0x701fff) end
  if t == 100 then s1:set_value(1) end
  if t == 141 then s1:clear_value() end
  if t == 160 then overlay('treino', 0x700000, 0x701fff) end
  if t == 200 then prog:write_u8(0xff7f12, 1) end
  if t == 220 then overlay('dummy', 0x700000, 0x701fff) end
  if t == 260 then prog:write_u8(0xff7f12, 2) end
  if t == 280 then overlay('boxer', 0x700000, 0x701fff) end
  if t == 300 then
    local linhas = {}
    for a = 0x701300, 0x701700, 8 do
      local x = prog:read_u16(a)
      local code = prog:read_u16(a + 4)
      table.insert(linhas, string.format('%06X r%d x%04X y%04X t%04X a%04X',
          a, (a - 0x700000) // 8, x, prog:read_u16(a + 2), code, prog:read_u16(a + 6)))
    end
    say('P103 detalhe 0x701300..0x701700 (aba BOXER):\n  ' .. table.concat(linhas, '\n  ') .. '\n')
  end
  if t == 320 then say('P103 FIM\n'); LOG:close(); manager.machine:exit() end
  if frame > 20000 then say('P103 TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say('P103 inicio\n')
