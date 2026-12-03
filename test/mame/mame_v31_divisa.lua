-- Sonda 101b (V31) - divisa de moldura + etiquetas renomeadas + numeros encostados.
--  (1) VARREDURA completa da RAM de objetos: em que enderecos o tile da divisa
--      (0xF1A6) aparece.  Se existir so uma copia, a divisa depende do banco e o
--      flicker da V29 volta -- por isso a (2) mede pixel a pixel tambem com efeito
--      e com hit, que foi exatamente onde o flicker apareceu na epoca.
--  (2) fotos de 12 quadros ociosos + 12 com efeito + 12 com hit.
--  (3) decodificacao das etiquetas (glifos 0x8021..0x805a) na ordem de x.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v31/'
local TAG = 'v31'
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
say('P101b chip V31 recarregado\n')

local HUD = 0x709308          -- onde a cadeia do HUD e escrita (cursor %a1)
local DIV = 0xF1A6
local frame = 0

local function scan_div(base, span)
  local hits = {}
  for i = 0, span do
    local a = base + i * 8
    if prog:read_u16(a + 4) == DIV and prog:read_u16(a) >= 0xe000 then
      hits[#hits + 1] = string.format('%06X:r%d x%04X y%04X a%04X', a, i,
        prog:read_u16(a), prog:read_u16(a + 2), prog:read_u16(a + 6))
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

-- presenca da divisa na foto: 672 px azuis em 248..262 x 40..87 = presente
local AZUL = { [0x66CCFF]=1, [0x88DDFF]=1, [0xCCFFFF]=1 }
local function medir_divisa(snap)
  if not snap then return end
  manager.machine.screens[':screen']:snapshot(snap)
end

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
    say(string.format('P101b LUTA %d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight

  if t == 100 then
    local all = scan_div(0x700000, 6000)
    say('P101b SCAN TOTAL 0x700000..0x70BB00: ' .. #all .. ' copias de 0xF1A6\n')
    for i = 1, #all do say('   ' .. all[i] .. '\n') end
    local hi = scan_div(0x710000, 6000)
    say('P101b SCAN ALTO 0x710000..: ' .. #hi .. ' copias\n')
    for i = 1, math.min(#hi, 8) do say('   ' .. hi[i] .. '\n') end
    say('P101b labels @t100: ' .. labels() .. '\n')
    medir_divisa(OUT .. TAG .. '-tela.png')
  end

  if t >= 60 and t <= 71 then
    local h = scan_div(HUD, 160)
    say(string.format('P101b idle%02d q%d divisa_no_cursor=%d %s | %s\n',
        t - 59, frame, #h, table.concat(h, ' '), labels()))
    medir_divisa(OUT .. TAG .. '-idle' .. (t - 59) .. '.png')
  end

  -- efeito (soco forte do P1: faiscas) e hit real no boneco
  if t == 200 then pk('P1 Button 3', true) end
  if t == 204 then pk('P1 Button 3', false) end
  if t >= 210 and t <= 221 then
    local h = scan_div(HUD, 160)
    say(string.format('P101b fx%02d q%d divisa_no_cursor=%d\n', t - 209, frame, #h))
    medir_divisa(OUT .. TAG .. '-fx' .. (t - 209) .. '.png')
  end
  if t == 300 then pk('P1 Button 2', true) end
  if t == 303 then pk('P1 Button 2', false) end
  if t == 310 then pk('P1 Button 2', true) end
  if t == 313 then pk('P1 Button 2', false) end
  if t >= 314 and t <= 325 then
    local h = scan_div(HUD, 160)
    say(string.format('P101b hit%02d q%d divisa_no_cursor=%d\n', t - 313, frame, #h))
    medir_divisa(OUT .. TAG .. '-hit' .. (t - 313) .. '.png')
  end

  -- medidor alto para as fotos de cor
  if t >= 400 and t <= 520 then
    prog:write_u8(0xFF88AD, 20 + math.floor((t - 400) / 30) * 4)
    prog:write_u8(0xFF88AB, 96)
    prog:write_u16(0xFF88AE, 90)
  end
  if t >= 400 and t <= 520 and (t - 400) % 30 == 29 then
    local v = 20 + math.floor((t - 400) / 30) * 4
    local nm = 'cheio-v' .. v
    say(string.format('P101b %s sombra=%d janela=%d | %s\n', nm,
        prog:read_u8(0xFF301C), prog:read_u8(0xFF301D), labels()))
    medir_divisa(OUT .. TAG .. '-' .. nm .. '.png')
  end

  if t == 600 then say('P101b FIM\n'); LOG:close(); manager.machine:exit() end
  if frame > 20000 then say('P101b TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say('P101b inicio\n')
