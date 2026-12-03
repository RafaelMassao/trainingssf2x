-- V23 PROBE 53 - LER A LISTA DE OBJETOS REAL (0x900000) E NAMPEAR CADA UM COM
-- O PIXEL QUE ELE PINTA NA TELA.  O objetivo e sair do chute: descobrir qual
-- azulejo e qual linha de paleta o JOGO usa para a barra de vida (amarelo
-- solido, borda preta) e para os numeros brancos com contorno preto do HUD.
-- Formato assumido = o mesmo que o meu proprio HUD escreve e que aparece na
-- tela: w0 = 0xE000|x (com flips em cima), w1 = y, w2 = tile, w3 = attr.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/'
local TAG = 'p53'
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
local frame, tfight, done = 0, nil, false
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
    say(string.format('P53 LUTA frame=%d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  prog:write_u8(0xff88ad, 20)
  prog:write_u8(0xff88ab, 90)
  if t == 90 then
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-luta.png')
    say('P53 snapshot\n')
  end
  if t == 96 and not done then
    done = true
    -- 1) crua: primeiros 24 registros de cada banco, para descobrir o formato
    for _, base in ipairs({ 0x900000, 0x700000, 0x708000 }) do
      say(string.format('P53 RAW %06X\n', base))
      for a = base, base + 24 * 8 - 1, 8 do
        say(string.format('RAW %06X %04X %04X %04X %04X\n', a, prog:read_u16(a),
            prog:read_u16(a + 2), prog:read_u16(a + 4), prog:read_u16(a + 6)))
      end
    end
    -- 2) registros que casam com o MEU formato (0xE000|x) nos tres bancos
    local n = 0
    for _, base in ipairs({ 0x900000, 0x700000, 0x708000 }) do
      for a = base, base + 0x2800, 8 do
        local w0 = prog:read_u16(a)
        if w0 >= 0xE000 and w0 <= 0xE3FF then
          local x = w0 % 0x400
          local y = prog:read_u16(a + 2) % 0x400
          if y < 0x120 and x < 0x180 and n < 900 then
            n = n + 1
            say(string.format('REC %06X sx=%3d sy=%3d tile=%04X at=%04X\n', a, x - 64, y - 16,
                prog:read_u16(a + 4), prog:read_u16(a + 6)))
          end
        end
      end
    end
    say(string.format('P53 %d registros no formato do meu HUD\n', n))
    say('P53 FIM\n')
    manager.machine:exit()
  end
end)
say('P53 inicio\n')
