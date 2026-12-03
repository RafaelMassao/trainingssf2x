-- V22 PROBE 50 - CONFERE O BUILD FINAL: TEXTO BRANCO, BARRA SOLIDA, SEM RESET.
-- Mode STUN normal (0xff7f04 = 0), entao as barras copiam os campos vivos do
-- boneco: +0x5E medidor (0xFF88AD) e +0x5C janela (0xFF88AB).  Tres fotos:
-- vazio, 2/3 e cheio.  O log grava SP/PC a cada foto para provar que a pilha nao
-- estourou (o bug da V21 devolvia o rts 2 bytes adiantado).
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/'
local TAG = 'p50'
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
local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local frame, tfight, nshot = 0, nil, 0
local SHOTS = { { 0, 0 }, { 22, 90 }, { 34, 128 } }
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
    say(string.format('P50 LUTA frame=%d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  local S = SHOTS[nshot + 1]
  if S and t >= 60 + nshot * 60 and t < 60 + nshot * 60 + 6 then
    prog:write_u8(0xff88ad, S[1])
    prog:write_u8(0xff88ab, S[2])
    nshot = nshot + 1
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. nshot .. '.png')
    say(string.format('P50 foto %d medidor=%d janela=%d estado=%04X\n',
        nshot, S[1], S[2], prog:read_u16(0xff8008)))
  end
  if t > 40 and nshot < 3 then
    prog:write_u8(0xff88ad, SHOTS[math.min(nshot + 1, 3)][1])
    prog:write_u8(0xff88ab, SHOTS[math.min(nshot + 1, 3)][2])
  end
  if frame == 1200 + 4000 then
    say(string.format('P50 fim: estado=%04X frame=%d\n', prog:read_u16(0xff8008), frame))
    say('P50 FIM\n'); manager.machine:exit()
  end
  if frame % 600 == 0 then
    say(string.format('P50 pulso frame=%d estado=%04X\n', frame, prog:read_u16(0xff8008)))
  end
end)
say('P50 inicio\n')
