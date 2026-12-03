-- V23 PROBE 65 - VALIDACAO DO BUILD V23: painel preto solido, texto branco puro,
-- barras solidas (amarelo/ciano) e soak curto sem reset.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/'
local TAG = 'p65'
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
local in0 = ports[':IN0']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local b2, b5 = in0.fields['P1 Button 2'], in0.fields['P1 Button 5']
local frame, tfight, resets, laststate = 0, nil, 0, 0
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
    say(string.format('P65 LUTA %d\n', tfight))
  end
  if tfight then
    local st = prog:read_u16(0xff8008)
    if st ~= 0x0a and laststate == 0x0a then
      resets = resets + 1
      say(string.format('P65 SAIU DO MODO LUTA no quadro %d (estado %04X)\n', frame, st))
    end
    laststate = st
    local t = frame - tfight
    prog:write_u8(0xff88ad, 24)
    prog:write_u8(0xff88ab, 90)
    if t == 120 then
      manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-p1.png')
      say('P65 foto 1\n')
    end
    if t == 200 then
      b2:set_value(1); b5:set_value(1)
    end
    if t == 204 then b2:clear_value(); b5:clear_value() end
    if t == 260 then
      manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-p2.png')
      say('P65 foto 2 (apos golpe)\n')
    end
    if t == 1400 then
      say(string.format('P65 SOAK ok: resets=%d estado=%04X medidor=%d janela=%d\n',
          resets, prog:read_u16(0xff8008), prog:read_u8(0xff88ad), prog:read_u8(0xff88ab)))
      manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-p3.png')
      say('P65 FIM\n')
      manager.machine:exit()
    end
  end
end)
say('P65 inicio\n')
