-- V26 PROBE 85 - fecha o menu, grava e toca um ghost e mede o attr do texto do
-- banner GRAVANDO/TOCANDO (bloco reservado em 0x701830 / espelho 0x709830).
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/'
local TAG = 'p90'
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
say('P86 chip V26 recarregado\n')

-- traduz glifo da fonte (0x8000 + ASCII, com 0..9 comprimidos) de volta para texto
local function glifo(code)
  local v = code % 0x100
  if v >= 0x30 and v <= 0x39 then return string.char(v) end
  if v >= 0x41 and v <= 0x5a then return string.char(v) end
  if v == 0x2e then return '.' end
  if v == 0x2f then return '/' end
  if v == 0x3a then return ':' end
  return '?'
end

local function banner(rotulo, snap)
  local txt, attrs, n = {}, {}, 0
  for i = 0, 25 do
    local o = 0x709830 + i * 8
    local w1 = prog:read_u16(o + 2)
    local w2 = prog:read_u16(o + 4)
    local w3 = prog:read_u16(o + 6)
    if w2 >= 0x8000 and w2 <= 0x87ff then
      n = n + 1
      table.insert(txt, glifo(w2))
      local key = string.format('%04X', w3)
      attrs[key] = (attrs[key] or 0) + 1
    end
  end
  local t = {}
  for k, v in pairs(attrs) do table.insert(t, k .. 'x' .. v) end
  table.sort(t)
  say(string.format('P86 %-9s: GH_STATE=%d GH_LEN=%d | %d glifos | attrs: %s | texto: %s\n',
      rotulo, prog:read_u8(0xff3002), prog:read_u16(0xff3006), n,
      table.concat(t, ' '), table.concat(txt, '')))
  if snap then manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. snap .. '.png') end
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
    prog:write_u8(0xff7f04, 0)
    prog:write_u8(0xff7f06, 1)
    say(string.format('P86 LUTA %d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight

  if t == 60 then banner('baseline', 'base') end          -- sem ghost: bloco limpo
  if t == 300 then coin:set_value(1) end                  -- par RAPIDO = gravar
  if t == 304 then coin:clear_value() end
  if t == 308 then coin:set_value(1) end
  if t == 312 then coin:clear_value() end
  if t == 400 then banner('GRAVANDO', 'gravando') end
  if t == 420 then coin:set_value(1) end                  -- para de gravar
  if t == 424 then coin:clear_value() end
  if t == 460 then coin:set_value(1) end                  -- 1 toque = tocar
  if t == 464 then coin:clear_value() end
  if t == 520 then banner('TOCANDO', 'tocando') end
  if t == 700 then
    say('P86 FIM\n'); manager.machine:exit()
  end
  if frame > 20000 then say('P86 TIMEOUT\n'); manager.machine:exit() end
end)
say('P86 inicio\n')
