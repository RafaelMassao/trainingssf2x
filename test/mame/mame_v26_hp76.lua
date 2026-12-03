-- V26 PROBE 76 - achar o azulejo da BARRA DE VIDA (HP) nativa.
-- pedido do usuario: o recheio da barra de stun tem que ser o MESMO azulejo da
-- barra de vida.  Cada banco de objetos comeca em 0x700000 (A) / 0x708000 (B) e a
-- nossa overlay escreve no offset 0x1368, entao os objetos NATIVOS estao antes.
-- Varremos os dois bancos em quadros consecutivos (o jogo troca o banco a cada
-- IRQ e um dos dois le zero).  Somente LEITURA: nada e escrito no estado do jogo.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/windows_v22_build/SSF2X_TREINO_V22_KIT_COMPLETO/chips/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/'
local TAG = 'p76'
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
say('P76 chip V22 re-carregado\n')

local function dumpwin(base, label, limit)
  local nz, shown = 0, 0
  for i = 0, limit do
    local a = base + i * 8
    local w0, w1, w2, w3 = prog:read_u16(a), prog:read_u16(a + 2),
        prog:read_u16(a + 4), prog:read_u16(a + 6)
    if w0 ~= 0 or w1 ~= 0 or w2 ~= 0 or w3 ~= 0 then
      nz = nz + 1
      local sx = (w0 % 0x0100) - 64
      local sy = w1 - 16
      if sy >= 0 and sy <= 96 and shown < 260 then
        say(string.format('P76 %s r%03d w0=%04X w1=%04X sx=%4d sy=%4d tile=%04X attr=%04X\n',
            label, i, w0, w1, sx, sy, w2, w3))
        shown = shown + 1
      end
    end
  end
  say(string.format('P76 %s: nao-zero=%d exibidos=%d (base %06X)\n', label, nz, shown, base))
  return nz
end

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local frame, tfight = 0, nil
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
    say(string.format('P76 LUTA %d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  if t >= 4 and t <= 12 and t % 2 == 0 then
    say(string.format('P76 ===== quadro %d =====\n', t))
    dumpwin(0x708000, 'B' .. t, 0x1367 // 8)
    dumpwin(0x700000, 'A' .. t, 0x1367 // 8)
  end
  if t == 14 then
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-hp.png')
    say('P76 foto\nP76 FIM\n')
    manager.machine:exit()
  end
  if frame > 20000 then say('P76 TIMEOUT\n'); manager.machine:exit() end
end)
say('P76 inicio\n')
