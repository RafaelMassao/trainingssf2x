-- V26 PROBE 84 - o texto do HUD e do banner GRAVANDO/TOCANDO saiu da linha 0x0008
-- (avermelhada) para a linha branca viva do menu?  Dumpeia os attrs de fonte nos
-- quatro estados (HUD, MENU aberto, GRAVANDO, TOCANDO) e fotografa cada um.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/'
local TAG = 'p84'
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
say('P84 chip V26 recarregado\n')

local OBJ = 0x709368
local function fontes(rotulo, snap)
  local attrs, amostra, n = {}, {}, 0
  for i = 0, 239 do
    local o = OBJ + i * 8
    local w0 = prog:read_u16(o)
    if w0 == 0 then break end
    local w1 = prog:read_u16(o + 2)
    local w2 = prog:read_u16(o + 4)
    local w3 = prog:read_u16(o + 6)
    local code = w2 + (((w1 // 8192) % 4) * 0x10000)
    if code >= 0x8000 and code <= 0x87ff then
      n = n + 1
      local key = string.format('%04X', w3)
      attrs[key] = (attrs[key] or 0) + 1
      if #amostra < 6 then
        table.insert(amostra, string.format('sx=%d sy=%d code=%04X attr=%04X',
            w0 % 512 - 64, (w1 % 512) - 16, code, w3))
      end
    end
  end
  local t = {}
  for k, v in pairs(attrs) do table.insert(t, k .. 'x' .. v) end
  table.sort(t)
  say(string.format('P84 %-8s: %d registros de fonte | attrs: %s\n', rotulo, n, table.concat(t, ' ')))
  for _, s in ipairs(amostra) do say('P84     ' .. s .. '\n') end
  say(string.format('P84     FONT_WHITE act=%d slot=%d | GREEN act=%d slot=%d | DRAW=%04X | MENU_OPEN=%d | GH_STATE=%d\n',
      prog:read_u8(0xff7f16), prog:read_u8(0xff7f17), prog:read_u8(0xff7f1c),
      prog:read_u8(0xff7f1d), prog:read_u16(0xff7f1e), prog:read_u8(0xff7f07), prog:read_u8(0xff3002)))
  if snap then manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. snap .. '.png') end
end

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local frame, tfight = 0, nil
local function tap(n)
  -- n toques rapidos de ficha (cadencia do kit: par rapido = gravar, 1 toque = tocar)
  if n >= 1 then coin:set_value(1) end
  if n >= 2 then coin:clear_value() end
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
  if frame == 1250 then prog:write_u8(0xff87df, 0x0a); prog:write_u8(0xff8bdf, 0x0a) end
  if prog:read_u16(0xff8008) == 0x0a and not tfight then
    tfight = frame
    prog:write_u8(0xff7f04, 0)
    prog:write_u8(0xff7f06, 1)
    prog:write_u8(0xff7f07, 0)
    say(string.format('P84 LUTA %d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight

  if t == 60 then fontes('HUD', 'hud') end
  if t == 100 then s1:set_value(1) end
  if t == 190 then s1:clear_value() end
  if t == 240 then fontes('MENU', 'menu') end
  -- par RAPIDO de fichas: grava o ghost
  if t == 300 then coin:set_value(1) end
  if t == 304 then coin:clear_value() end
  if t == 308 then coin:set_value(1) end
  if t == 312 then coin:clear_value() end
  if t == 420 then fontes('GRAVANDO', 'gravando') end
  if t == 430 then coin:set_value(1) end
  if t == 434 then coin:clear_value() end
  if t == 520 then fontes('TOCANDO', 'tocando') end
  if t == 620 then
    say('P84 FIM\n'); manager.machine:exit()
  end
  if frame > 20000 then say('P84 TIMEOUT\n'); manager.machine:exit() end
end)
say('P84 inicio\n')
