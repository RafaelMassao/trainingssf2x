-- V23 PROBE 70 - confirmar que as linhas altas candidatas (0x1A0..0x1A3) estao
-- LIVRES DE VERDADE: pintura magenta nelas nao pode aparecer em lugar nenhum do
-- video fora do nosso HUD.  Depois monta o visual definitivo (painel tile 0xF130
-- nao e alterado aqui, apenas as CORES): texto em linha branca, medidor amarelo,
-- janela ciano.  O personagem do P2 vem de /tmp/p70_p2.txt para testar 2 palcos.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/'
local TAG = 'p70'
local pf = io.open('/tmp/p70_p2.txt', 'rb')
local P2 = pf and tonumber(pf:read('*a'), 16) or 0x00
if pf then pf:close() end
local LOG = io.open(OUT .. TAG .. '-' .. string.format('%02X', P2) .. '.log', 'w')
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
say(string.format('P70 P2=%02X\n', P2))

local sites = {}
for p = 0x380000, 0x390000, 2 do
  local w = prog:read_u16(p)
  if w == 0x387C then
    local v = prog:read_u16(p + 2)
    if v == 0x0080 and not sites.txt then sites.txt = p + 2 end
  elseif w == 0x2C3C then
    local v = prog:read_u16(p + 2) * 65536 + prog:read_u16(p + 4)
    if v == 0x00000081 and not sites.m then sites.m = p + 4 end
    if v == 0x00000082 and not sites.l then sites.l = p + 4 end
  end
end

local RX = { 0x1A0, 0x1A1, 0x1A2, 0x1A3 }
local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local b2 = ports[':IN0'].fields['P1 Button 2']
local frame, tfight = 0, nil
local function rowvals(r)
  local s = {}
  for pen = 0, 15 do s[#s + 1] = string.format('%04X', prog:read_u16(0x900000 + (r * 16 + pen) * 2)) end
  return table.concat(s, ' ')
end
local function magenta_count()
  local scr = manager.machine.screens[':screen']
  local n, tot = 0, 0
  local bitmap = scr:getbitmap()
  return nil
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
    prog:write_u8(0xff87df, 0x0a)
    prog:write_u8(0xff8bdf, P2)
  end
  if prog:read_u16(0xff8008) == 0x0a and not tfight then
    tfight = frame
    prog:write_u8(0xff7f04, 0)
    say(string.format('P70 LUTA %d\n', tfight))
    for _, r in ipairs(RX) do say(string.format('P70 linha %03X original: %s\n', r, rowvals(r))) end
  end
  if not tfight then return end
  local t = frame - tfight
  if t == 60 then
    for _, r in ipairs(RX) do
      for pen = 0, 15 do prog:write_u16(0x900000 + (r * 16 + pen) * 2, 0x0F0F) end
    end
    say('P70 magenta nas 4 linhas candidatas\n')
  elseif t == 62 then
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. string.format('%02X', P2) .. '-magenta.png')
    say('P70 foto magenta tirada\n')
  elseif t == 90 then
    for _, r in ipairs(RX) do say(string.format('P70 linha %03X apos 30q: %s\n', r, rowvals(r))) end
  elseif t == 120 then
    for pen = 0, 15 do
      prog:write_u16(0x900000 + (RX[1] * 16 + pen) * 2, 0x0FFF)
      prog:write_u16(0x900000 + (RX[2] * 16 + pen) * 2, 0x00FF)
      prog:write_u16(0x900000 + (RX[3] * 16 + pen) * 2, 0x0FF0)
      prog:write_u16(0x900000 + (RX[4] * 16 + pen) * 2, 0x0000)
    end
    if sites.txt then poke16(sites.txt, RX[1]) end
    if sites.m then poke16(sites.m, RX[2]) end
    if sites.l then poke16(sites.l, RX[3]) end
    prog:write_u8(0xff88ad, 24)
    prog:write_u8(0xff88ab, 100)
    say(string.format('P70 attrs txt=%s med=%s jan=%s\n', string.format('%03X', RX[1]),
        string.format('%03X', RX[2]), string.format('%03X', RX[3])))
  elseif t >= 121 and t <= 260 then
    prog:write_u8(0xff88ad, 24)
    prog:write_u8(0xff88ab, 100)
    if (t % 22) == 0 then b2:set_value(1) end
    if (t % 22) == 4 then b2:clear_value() end
  elseif t == 200 then
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. string.format('%02X', P2) .. '-cores.png')
  elseif t == 300 then
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. string.format('%02X', P2) .. '-depois-hits.png')
    for _, r in ipairs(RX) do say(string.format('P70 linha %03X no fim: %s\n', r, rowvals(r))) end
    say('P70 FIM\n')
    manager.machine:exit()
  end
  if frame > 20000 then say('P70 TIMEOUT\n'); manager.machine:exit() end
end)
say('P70 inicio\n')
