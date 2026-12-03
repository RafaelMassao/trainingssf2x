-- Sonda 101c (V32) - divisa preta com as pecas marcadas (0xF1E0 em cima, 0xF1F0
-- embaixo), linha de paleta 09 (#111111, o mesmo preto do quadriculado).
--  (1) VARREDURA da RAM de objetos: em que enderecos as pecas aparecem.  Precisamos
--      de 3 copias em cada banco (0x709xxx e 0x70Bxxx, distancia real 0x2000), senao
--      a divisa depende do banco e o flicker da V29 volta.
--  (2) fotos de 12 quadros ociosos + 12 com efeito + 12 com hit + 7 com medidor alto;
--      a banda preta e medida pixel a pixel depois (768/768 px = presente sempre).
--  (3) decodificacao das etiquetas para confirmar que nada do HUD mudou.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v32/'
local TAG = 'v32'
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
say('P101c chip V32 recarregado (' .. #raw .. ' B)\n')

local HUD = 0x709308
local PECAS = { 0xF1E0, 0xF1F0 }
local frame = 0

local function scan(base, span)
  local hits = {}
  for i = 0, span do
    local a = base + i * 8
    local code = prog:read_u16(a + 4)
    for k = 1, #PECAS do
      if code == PECAS[k] and prog:read_u16(a) >= 0xe000 then
        hits[#hits + 1] = string.format('%06X:r%d t%04X x%04X y%04X a%04X', a, i,
          code, prog:read_u16(a), prog:read_u16(a + 2), prog:read_u16(a + 6))
      end
    end
  end
  return hits
end

local function labels()
  local por = {}
  for i = 0, 160 do
    local a = HUD + i * 8
    local code = prog:read_u16(a + 4)
    if code >= 0x8021 and code <= 0x805a then
      local y = prog:read_u16(a + 2)
      por[y] = por[y] or {}
      table.insert(por[y], { x = prog:read_u16(a) - 0xe000, ch = string.char(code - 0x8000) })
    end
  end
  local out = {}
  for _, y in ipairs({ 0x40, 0x4c, 0x58 }) do
    local l = por[y] or {}
    table.sort(l, function(p, q) return p.x < q.x end)
    local s, prev = '', nil
    for _, e in ipairs(l) do
      if prev and e.x > prev + 8 then s = s .. '~' end
      s = s .. e.ch
      prev = e.x
    end
    out[#out + 1] = string.format('y%02X[%s]', y, s)
  end
  return table.concat(out, ' ')
end

local function foto(nm) manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. nm .. '.png') end

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local in0 = ports[':IN0']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local function pk(name, down)
  local f = in0.fields[name]
  if not f then return false end
  if down then f:set_value(1) else f:clear_value() end
  return true
end

local tfight = nil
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
    say(string.format('P101c LUTA %d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight

  if t == 100 then
    local all = scan(0x700000, 6000)
    say('P101c SCAN TOTAL 0x700000..0x70BB00: ' .. #all .. ' copias de F1E0/F1F0\n')
    for i = 1, #all do say('   ' .. all[i] .. '\n') end
    local hi = scan(0x710000, 6000)
    say('P101c SCAN ALTO 0x710000..: ' .. #hi .. ' copias\n')
    for i = 1, math.min(#hi, 8) do say('   ' .. hi[i] .. '\n') end
    say('P101c labels @t100: ' .. labels() .. '\n')
    foto('tela')
  end

  if t >= 60 and t <= 71 then
    local h = scan(HUD, 200)
    say(string.format('P101c idle%02d q%d no_cursor=%d %s | %s\n',
        t - 59, frame, #h, table.concat(h, ' '), labels()))
    foto('idle' .. (t - 59))
  end

  if t == 200 then pk('P1 Button 3', true) end
  if t == 204 then pk('P1 Button 3', false) end
  if t >= 210 and t <= 221 then
    local h = scan(HUD, 200)
    say(string.format('P101c fx%02d q%d no_cursor=%d\n', t - 209, frame, #h))
    foto('fx' .. (t - 209))
  end
  if t == 300 then pk('P1 Button 2', true) end
  if t == 303 then pk('P1 Button 2', false) end
  if t == 310 then pk('P1 Button 2', true) end
  if t == 313 then pk('P1 Button 2', false) end
  if t >= 314 and t <= 325 then
    local h = scan(HUD, 200)
    say(string.format('P101c hit%02d q%d no_cursor=%d\n', t - 313, frame, #h))
    foto('hit' .. (t - 313))
  end

  if t >= 400 and t <= 520 then
    prog:write_u8(0xFF88AD, 20 + math.floor((t - 400) / 30) * 4)
    prog:write_u8(0xFF88AB, 96)
    prog:write_u16(0xFF88AE, 90)
  end
  if t >= 400 and t <= 520 and (t - 400) % 30 == 29 then
    local v = 20 + math.floor((t - 400) / 30) * 4
    say(string.format('P101c cheio-v%d sombra=%d janela=%d | %s\n', v,
        prog:read_u8(0xFF301C), prog:read_u8(0xFF301D), labels()))
    foto('cheio-v' .. v)
  end

  if t == 600 then say('P101c FIM\n'); LOG:close(); manager.machine:exit() end
  if frame > 20000 then say('P101c TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say('P101c inicio\n')
