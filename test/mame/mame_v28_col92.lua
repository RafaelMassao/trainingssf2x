-- Sonda 92 - ONDE estao as 12 pastilhas de gh_v28_painel?
-- A tabela escreve o topo em 0x709368 (record 621, via lea imediato no %a3) mas o
-- %a1 que chega em .fast_hud_draw_v7 pode ter outra base; se o meu espelho
-- (%a1+0x8000) cair DENTRO da area do jogo, as pastilhas sao sobrescritas e o
-- painel flicka.  Este probe varre o banco legivel inteiro atras dos codes de
-- xadrez e informa o record de cada um.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/'
local TAG = 'p92'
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
say('P92 chip V28 recarregado\n')

local function is_checker(c)
  return (c >= 0xF270 and c <= 0xF271) or (c >= 0xF280 and c <= 0xF281)
end

local frame, tfight = 0, nil

-- varre records [i0,i1) do banco legivel e lista os de xadrez
local function varre(rotulo, i0, i1, snap)
  local a, b = {}, {}
  for i = i0, i1 - 1 do
    local o = 0x708000 + i * 8
    local w0 = prog:read_u16(o)
    local w1 = prog:read_u16(o + 2)
    local w2 = prog:read_u16(o + 4)
    local w3 = prog:read_u16(o + 6)
    if is_checker(w2) then
      -- em qual banco?  0x708000 + i*8  -> i
      a[#a + 1] = string.format('B:%d(x%02X,y%02X,%04X)', i, w0 % 0x200, w1, w3)
      -- mesmo offset no banco A legivel?  (0x709000 e o espelho real usado pelo
      -- HUD: records 621.. = 0x709368 -> i-621)
    end
  end
  -- tambem no espelho alto (o bloco do HUD e lido em 0x709368 = record 621)
  say(string.format('P92 %s q%d | %d pastilhas | %s\n', rotulo, frame, #a, table.concat(a, ' ')))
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
    say(string.format('P92 LUTA %d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight

  if t == 60 then varre('IDLE', 0, 1024, 'idle') end
  if t == 200 then pk('P1 Button 3', true) end
  if t == 204 then pk('P1 Button 3', false) end
  if t == 212 then varre('FX', 0, 1024, 'fx') end
  if t == 214 then varre('FX2', 0, 1024, 'fx2') end

  if t == 400 then say('P92 FIM\n'); LOG:close(); manager.machine:exit() end
  if frame > 20000 then say('P92 TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say('P92 inicio\n')
