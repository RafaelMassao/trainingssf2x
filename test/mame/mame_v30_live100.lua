-- Sonda 93 (V29) - o painel agora e IGUAL nos dois bancos e nao flicka.
-- Espera: records 0..10 = faixa de baixo (y 0x58), record 11 = ultima coluna do
-- topo (x 0x198, y 0x38), records 12..21 = tabela (y 0x38), 22.. = etiquetas.
-- Toma fotos em quadros ociosos e com efeito/hit e mede a presenca da faixa de
-- baixo (y 84/86) e do topo (y 44) quadro a quadro.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v30/'
local TAG = 'pb'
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
say('P93 chip V29 recarregado\n')

local OV = 0x709368
local frame = 0

local function is_checker(c)
  return (c >= 0xF270 and c <= 0xF271) or (c >= 0xF280 and c <= 0xF281)
end

-- espera: 22 pastilhas nos records 0..21
local function painel(rotulo, snap)
  local ok, linhas, glyphs = 0, {}, 0
  for i = 0, 21 do
    local w1 = prog:read_u16(OV + i * 8 + 2)
    local w2 = prog:read_u16(OV + i * 8 + 4)
    local w3 = prog:read_u16(OV + i * 8 + 6)
    if is_checker(w2) then ok = ok + 1 else
      linhas[#linhas + 1] = string.format('%d:%04X/%04X', i, w2, w3)
    end
  end
  for i = 22, 78 do
    local w2 = prog:read_u16(OV + i * 8 + 4)
    if w2 >= 0x8000 and w2 <= 0x87ff then glyphs = glyphs + 1 end
  end
  say(string.format('P93 %-8s q%d pastilhas=%d/22 glifos=%d %s\n',
      rotulo, frame, ok, glyphs, table.concat(linhas, ' ')))
  if snap then manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. snap .. '.png') end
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
    say(string.format('P93 LUTA %d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight

  if t >= 60 and t <= 71 then painel('IDLE' .. (t - 59), 'idle' .. (t - 59)) end

  if t == 200 then pk('P1 Button 3', true) end
  if t == 204 then pk('P1 Button 3', false) end
  if t >= 210 and t <= 221 then painel('FX' .. (t - 209), 'fx' .. (t - 209)) end

  if t == 300 then pk('P1 Button 2', true) end
  if t == 303 then pk('P1 Button 2', false) end
  if t == 310 then pk('P1 Button 2', true) end
  if t == 313 then pk('P1 Button 2', false) end
  if t >= 314 and t <= 321 then painel('HIT' .. (t - 313), 'hit' .. (t - 313)) end

  -- e durante o ghost (gravando), onde o corte ja bateu no passado
  if t == 400 then coin:set_value(1) end
  if t == 404 then coin:clear_value() end
  if t == 408 then coin:set_value(1) end
  if t == 412 then coin:clear_value() end
  if t == 460 then painel('GRAVANDO', 'gravando') end

  local METER = 0xFF88AD
  local function ck(b)
    local n = 0
    for i = 0, 21 do
      local w = prog:read_u16(b + i*8 + 4)
      if (w >= 0xF270 and w <= 0xF281) then n = n + 1 end
    end
    return n
  end
  -- anda/mexe de proposito para ver se a luta esta viva
  if t >= 40 and t % 30 < 6 then pk('P1 Right', true) end
  if t >= 40 and t % 30 == 6 then pk('P1 Button 1', true) end
  if t >= 40 and t % 30 == 10 then pk('P1 Button 1', false); pk('P1 Right', false) end
  if t % 20 == 0 and t <= 420 then
    say(string.format('PB t=%-4d st=%04X w1=%04X w2=%04X p1x=%04X p2x=%04X hp1=%04X hp2=%04X A=%d B=%d med=%d link=%04X',
      t, prog:read_u16(0xff8008), prog:read_u16(0xff800a), prog:read_u16(0xff800c),
      prog:read_u16(0xff8454), prog:read_u16(0xff8854),
      prog:read_u16(0xff8408), prog:read_u16(0xff8808),
      ck(0x701368), ck(0x709368), prog:read_u8(METER), prog:read_u16(0xFF88AB)))
    if prog:read_u8(0xff8014) then end
    say(string.format(' | 8010=%04X 8012=%04X 8014=%04X 8016=%04X 8018=%04X\n',
      prog:read_u16(0xff8010), prog:read_u16(0xff8012), prog:read_u16(0xff8014),
      prog:read_u16(0xff8016), prog:read_u16(0xff8018)))
  end
  if t == 150 or t == 260 or t == 380 then
    prog:write_u8(METER, 20); prog:write_u8(0xFF88AF, 2)
    local nm = 'viva-t' .. t
    painel(nm, nm)
  end
  if t == 460 then say('P93 FIM\n'); LOG:close(); manager.machine:exit() end
  if frame > 20000 then say('P93 TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say('P93 inicio\n')
