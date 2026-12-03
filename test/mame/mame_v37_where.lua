-- Onde ESTAO os azulejos 0xF273/0xF2A8 que a V37 escreve?
-- A sonda mame_v37_boxes.lua le a fila em 0x701368..0x701900 e conta ZERO
-- tracos, enquanto o PNG mostra as bordas desenhadas: preciso saber o endereco
-- real (ou o instante do quadro em que a tabela ainda esta preenchida) antes de
-- usar a fila como prova sem lag.
local CHIP = os.getenv('V37_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local TAG = os.getenv('V37_TAG') or 'v37w'
os.execute('mkdir -p ' .. OUT)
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
say(string.format('WHERE chip=%d B hook=%04X\n', #raw, prog:read_u16(0x382794)))

local function b(a) return prog:read_u8(a) end
local function w(a) return prog:read_u16(a) end

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local rel = {}
local frame, tfight = 0, nil
local function pulse(k, n) k:set_value(1); rel[#rel + 1] = { k = k, at = frame + (n or 4) } end

local function varre(lo, hi, rot)
  local ach, tot = {}, 0
  for a = lo, hi, 8 do
    local t = w(a + 4)
    if t == 0xF273 or t == 0xF2A8 then
      tot = tot + 1
      if #ach < (rot or 10) then
        ach[#ach + 1] = string.format('%06X t%04X x%04X y%04X a%04X', a, t, w(a), w(a + 2), w(a + 6))
      end
    end
  end
  return tot, ach
end

local function despeja(nm, a, n)
  local s = {}
  for i = 0, n - 1 do s[#s + 1] = string.format('%04X', w(a + i * 2)) end
  say('  ' .. nm .. ': ' .. table.concat(s, ' ') .. '\n')
end

local function relatorio(nm)
  say(string.format('--- %s: estado=%04X HIT_ON=%d PREV=%d\n', nm, w(0xff8008), b(0xff7f37), b(0xff7f19)))
  for _, z in ipairs({ { 'fila 0x701368', 0x701368, 0x701900 },
                       { 'ram 0x700000', 0x700000, 0x70C000 },
                       { 'ram 0x70C000', 0x70C000, 0x718000 },
                       { 'ram 0x718000', 0x718000, 0x724000 },
                       { 'ram 0x7E0000', 0x7E0000, 0x7F0000 } }) do
    local n, ach = varre(z[2], z[3], 6)
    say(string.format('  %-16s n=%d  %s\n', z[1], n, table.concat(ach, ' | ')))
  end
  despeja('raw 0x701368', 0x701368, 24)
  despeja('raw 0x701900', 0x701900, 16)
end

emu.register_frame_done(function()
  frame = frame + 1
  for i = #rel, 1, -1 do if frame >= rel[i].at then rel[i].k:clear_value(); table.remove(rel, i) end end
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
    prog:write_u8(0xff7f04, 0)
    prog:write_u8(0xff7f06, 1)
    prog:write_u8(0xff7f35, 0)
    prog:write_u8(0xff7f37, 0)
    say(string.format('WHERE luta em %d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  if t == 130 then prog:write_u8(0xff7f37, 1) end
  if t == 300 then relatorio('t300') end
  if t == 302 then relatorio('t302') end
  if t == 400 then say('WHERE FIM\n'); LOG:close(); manager.machine:exit() end
  if frame > 20000 then LOG:close(); manager.machine:exit() end
end)
say('WHERE inicio\n')
