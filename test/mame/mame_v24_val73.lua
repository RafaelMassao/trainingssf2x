-- V24 PROBE 73 - o build V24 esgarou o texto: HUD_WHITE_ATTR=0x01A0 tem o BIT 8
-- LIGADO e, para a FONTE, bit 8 nao e bit de paleta - e outra flag (por isso as
-- letras viraram lixo).  Este probe responde tres coisas numa rodada so:
--  (1) o bloco 0x0A0..0x0BF esta livre de verdade?  pintamos ele de magenta e
--      medimos quantos pixels magenta aparecem no video (zero = livre).
--  (2) qual combinacao de attr pinta o painel SOLIDO e escuro:
--      banda A (screen 40..55) = tile 0xF130 @ 0x1109  (linha que a V23 usou)
--      banda B (screen 56..71) = tile 0xF130 @ 0x11a3  (como ficou no build)
--      banda C (screen 72..87) = tile 0xF244 @ 0x1109  (controle da V23)
--      plaqueta                = tile 0xF130 @ 0x10a1  (linha 0x0A1 vermelha)
--  (3) a fonte com linha < 0x100 (0x00A1) escreve as letras CERTAS?  poqueamos o
--      imediato do HUD_WHITE_ATTR para 0x00A1 (vermelho) e depois 0x01A0, e
--      fotografamos: se 0x00A1 voltar a escrever direito, o bit 8 e o culpado.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/'
local TAG = 'p73'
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

local UNDER, TXTSITE = nil, nil
for p = 0x380000, 0x38ffff, 2 do
  if not UNDER and prog:read_u16(p) == 0xe058 and prog:read_u16(p + 2) == 0x0038 then UNDER = p end
  if not TXTSITE and prog:read_u16(p) == 0x387C and prog:read_u16(p + 2) == 0x01a0 then TXTSITE = p + 2 end
end
say(string.format('P73 UNDER=%s TXTSITE=%s\n', UNDER and string.format('%06X', UNDER) or 'NAO',
    TXTSITE and string.format('%06X', TXTSITE) or 'NAO'))
if not UNDER or not TXTSITE then manager.machine:exit() return end

local function palwrite(row, v)
  for pen = 0, 15 do prog:write_u16(0x900000 + (row * 16 + pen) * 2, v) end
end
local function band(b, tile, attr)
  for i = 0, 11 do
    local e = UNDER + b * 12 * 8 + i * 8
    poke16(e + 4, tile); poke16(e + 6, attr)
  end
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
    prog:write_u8(0xff7f04, 0)
    say(string.format('P73 LUTA %d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  prog:write_u8(0xff88ad, 24)
  prog:write_u8(0xff88ab, 90)
  if t == 40 then
    for r = 0x0A0, 0x0BF do palwrite(r, 0x0F0F) end
    say('P73 bloco 0A0..0BF magenta\n')
  elseif t == 42 then
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-magenta-bloco.png')
    say('P73 foto magenta\n')
  elseif t == 90 then
    palwrite(0x0A1, 0x000F)   -- vermelho puro (linha < 0x100)
    palwrite(0x0A2, 0x0FFF)   -- branco   (linha < 0x100)
    band(0, 0xf130, 0x1109)   -- A
    band(1, 0xf130, 0x11a3)   -- B (como no build)
    band(2, 0xf244, 0x1109)   -- C (controle V23)
    for i = 0, 5 do
      local e = UNDER + 36 * 8 + i * 8
      poke16(e + 4, 0xf130); poke16(e + 6, 0x10a1)
    end
    poke16(TXTSITE, 0x00a2)   -- fonte na linha 0x0A2 (branca, bit 8 LIMPO)
    say('P73 bandas + fonte 0x0A2\n')
  elseif t == 130 then
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-bandas.png')
    say('P73 foto bandas\n')
  elseif t == 170 then
    poke16(TXTSITE, 0x01a0)   -- volta ao attr do build (bit 8 ligado)
    say('P73 fonte 0x01A0 (bit 8 ligado)\n')
  elseif t == 210 then
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-bit8.png')
    say(string.format('P73 leitura 0A1=%04X 0A2=%04X 1A3=%04X\n',
        prog:read_u16(0x900000 + 0x0a1 * 32), prog:read_u16(0x900000 + 0x0a2 * 32),
        prog:read_u16(0x900000 + 0x1a3 * 32)))
    say('P73 FIM\n')
    manager.machine:exit()
  end
  if frame > 20000 then say('P73 TIMEOUT\n'); manager.machine:exit() end
end)
say('P73 inicio\n')
