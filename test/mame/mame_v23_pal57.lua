-- V23 PROBE 57 - PEGAR OS AZULEJOS REAIS DO HUD DO JOGO (LIDA DE VIDA E NUMEROS).
-- Nas sondas anteriores eu lia a lista no FIM do quadro, quando o jogo ja
-- consumiu e limpou a area: so sobravam os meus registros (0x701368/0x709368).
-- Aqui a leitura e no COMECO do quadro (register_frame), com a lista nativa
-- ainda montada, nos dois bancos.  Junto vai um PNG do mesmo instante para a
-- analise offline casar cada registro com o pixel que ele pinta; assim eu descubro
-- qual azulejo e solido (o da barra de vida) em vez de chutar tile da UI.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/'
local TAG = 'p57'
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
local frame, tfight, shot = 0, nil, false
emu.register_frame(function()
  if not shot then return end
  local n, nat = 0, 0
  for _, base in ipairs({ 0x700000, 0x708000 }) do
    for a = base, base + 0x1368 - 1, 8 do
      local w0 = prog:read_u16(a)
      local w1 = prog:read_u16(a + 2)
      local w2 = prog:read_u16(a + 4)
      local w3 = prog:read_u16(a + 6)
      if w0 ~= 0xFFFF and (w0 ~= 0 or w1 ~= 0 or w2 ~= 0 or w3 ~= 0) then
        if w0 >= 0xE000 and w0 <= 0xE3FF then
          local x = w0 % 0x400
          local y = w1 % 0x400
          n = n + 1
          if y <= 0x60 and nat < 240 then
            nat = nat + 1
            say(string.format('NAT %06X sx=%3d sy=%3d tile=%04X at=%04X\n', a, x - 64, y - 16, w2, w3))
          end
        end
      end
    end
  end
  say(string.format('P57 registros na faixa nativa: %d (topo: %d)\n', n, nat))
  say('P57 FIM\n')
  manager.machine:exit()
end)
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
    prog:write_u8(0xff88ad, 17)
    prog:write_u8(0xff88ab, 90)
    say(string.format('P57 LUTA %d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  prog:write_u8(0xff88ad, 17)
  prog:write_u8(0xff88ab, 90)
  if t == 100 then
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-luta.png')
    shot = true
    say('P57 snapshot tiro\n')
  end
end)
say('P57 inicio\n')
