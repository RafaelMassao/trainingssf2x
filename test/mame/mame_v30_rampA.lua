-- Sonda 93 (V29) - o painel agora e IGUAL nos dois bancos e nao flicka.
-- Espera: records 0..10 = faixa de baixo (y 0x58), record 11 = ultima coluna do
-- topo (x 0x198, y 0x38), records 12..21 = tabela (y 0x38), 22.. = etiquetas.
-- Toma fotos em quadros ociosos e com efeito/hit e mede a presenca da faixa de
-- baixo (y 84/86) e do topo (y 44) quadro a quadro.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v30/'
local TAG = 'pa'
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
  local LINKW = 0xFF88AB
  local PAL_M = 0x900000 + 0x16 * 32
  local seq_moves, seq_last = 0, nil

  local function bancobase(b)
    local ok = 0
    for i = 0, 21 do
      local w = prog:read_u16(b + i*8 + 4)
      if (w >= 0xF270 and w <= 0xF271) or (w >= 0xF280 and w <= 0xF281) then ok = ok + 1 end
    end
    return ok
  end

  -- diagnostico quadro a quadro ate t=40
  if t <= 40 then
    local sq = prog:read_u16(0xff300c)
    if seq_last and sq ~= seq_last then seq_moves = seq_moves + 1 end
    seq_last = sq
    if t % 8 == 0 then
      say(string.format('P93 SEQ t=%d q=%d A=%d B=%d seq=%04X pal16=%04X/%04X st=%04X med=%d link=%04X p1x=%04X p2x=%04X',
        t, frame, bancobase(0x701368), bancobase(0x709368), sq,
        prog:read_u16(PAL_M + 4), prog:read_u16(PAL_M + 6),
        prog:read_u16(0xff8008), prog:read_u8(METER), prog:read_u16(LINKW),
        prog:read_u16(0xff8454), prog:read_u16(0xff8854)))
      local ln = {}
      for i = 0, 11 do
        ln[#ln+1] = string.format('%04X', prog:read_u16(0x7090f8 + 8*i + 4))
      end
      say(' [' .. table.concat(ln, ' ') .. ']\n')
    end
  end

  -- rampa forcada: medidor 0..33 em 7 passos, foto de cada balde
  local vals = {1, 4, 9, 14, 20, 26, 33}
  local kk = t - 60
  if kk >= 0 and kk < 7 * 60 then
    local idx = math.floor(kk / 60)
    prog:write_u8(METER, vals[idx + 1])
    prog:write_u16(LINKW, 60)
    prog:write_u8(0xFF88AF, 2)
    if kk % 60 == 40 then
      local name = string.format('rampa-b%d-v%02d', math.min(5, math.floor(vals[idx+1]*6/34)), vals[idx+1])
      painel(name, name)
    end
  end

  if t == 520 then say('P93 FIM\n'); LOG:close(); manager.machine:exit() end
  if frame > 20000 then say('P93 TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say('P93 inicio\n')
