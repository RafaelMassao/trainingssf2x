-- Sonda 91 - por que o painel "flicka"?
-- Em quadros consecutivos: (a) le os registros do nosso bloco no espelho legivel
-- (banco B) e diz se as 22 pastilhas continuam com code de xadrez; (b) conta
-- ate que record o JOGO usa antes de 621; (c) tira foto do quadro.
-- Registro inteiro mas ausente na foto => corte por VERBA DE DESENHO.
-- Registro com code diferente => o jogo nos sobrescreve.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/'
local TAG = 'p91'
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
say('P91 chip V28 recarregado\n')

local MIRROR = 0x708000      -- banco B legivel
local OV = 0x709368          -- nosso bloco (record 621)
local frame = 0

local function is_checker(c)
  return (c >= 0xF270 and c <= 0xF271) or (c >= 0xF280 and c <= 0xF281)
end

-- ultimo record usado pelo jogo antes do nosso bloco
local function jogo_usados()
  local n = 0
  for i = 0, 620 do
    if prog:read_u16(MIRROR + i * 8 + 4) ~= 0 then n = i + 1 end
  end
  return n
end

-- as 22 pastilhas: 10 da tabela (x 0x58..0x178, pitch 32, y 0x38, nx2 ny2)
-- + 11 da faixa de baixo (x 0x58..0x198, y 0x58, nx2 ny1) + 1 de topo (x 0x198, y 0x38)
local function painel(rotulo, snap)
  local linhas, intactas = {}, 0
  for i = 0, 29 do
    local o = OV + i * 8
    local w0 = prog:read_u16(o)
    local w1 = prog:read_u16(o + 2)
    local w2 = prog:read_u16(o + 4)
    local w3 = prog:read_u16(o + 6)
    if i < 22 and is_checker(w2) then intactas = intactas + 1 end
    linhas[#linhas + 1] = string.format('%d:%02X/%02X/%s%04X/%04X', i,
        w0 % 0x200, w1, is_checker(w2) and '#' or '.', w2, w3)
  end
  say(string.format('P91 %-8s q%d pastilhas_inteiras=%d/22 jogo_usa=%d | %s\n',
      rotulo, frame, intactas, jogo_usados(), table.concat(linhas, ' ')))
  if snap then manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. snap .. '.png') end
end

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local in0 = ports[':IN0']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local fNames = {}
for k in pairs(in0.fields) do fNames[#fNames + 1] = k end
table.sort(fNames)
say('P91 IN0: ' .. table.concat(fNames, ',') .. '\n')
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
    say(string.format('P91 LUTA %d\n', tfight))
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

  if t == 400 then say('P91 FIM\n'); LOG:close(); manager.machine:exit() end
  if frame > 20000 then say('P91 TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say('P91 inicio\n')
