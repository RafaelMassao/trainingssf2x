-- V43: a pergunta que decide tudo.  A fila de objetos (0x701368 em diante)
-- SOBREVIVE de um quadro para o outro, ou o jogo zera a area antes de nos
-- entregar o cursor?  Medido, nao chutado: com o HUD ligado e a sentinela
-- GH_V43_CLEAN=1, nos NAO regravamos os registros 621..695.  Entao basta ler
-- esses enderegos quadro a quadro: se o carimbo 0xE058/0xF270 continuar la, o
-- jogo nao limpa nada (e o painel sumido e outro bug); se virar 0, o jogo limpa
-- e a ideia de bloco estatico e inviavel nesta arquitetura.
-- Tambem varre o pool dos azulejos (0x701900) com HITBOX ligada, porque a nota
-- da V40k afirma que "o jogo nao limpa aquela regiao da fila".
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local TAG = os.getenv('V38_TAG') or 'v43persist'
local CHIP = os.getenv('V37_CHIP') or '/tmp/chip_v43.bin'
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local raw = io.open(CHIP, 'rb'):read('*a')
for i = 1, #raw, 2 do
  prog:write_direct_u16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i))
end
local opc = cpu.spaces['opcodes']
if opc then
  for i = 1, #raw, 2 do
    opc:write_direct_u16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i))
  end
end
say(TAG .. ' chip ' .. CHIP .. '\n')
local ports = manager.machine.ioport.ports
local F2 = ports[':IN2'].fields
local HUD_ON, HIT_ON = 0xff7f06, 0xff7f37
local STATE, CLEAN = 0xff8008, 0xff7d10
local frame, luta = 0, 0
local function reg(a)
  return string.format('%08x/%08x', prog:read_u32(a), prog:read_u32(a + 4))
end
emu.register_frame_done(function()
  frame = frame + 1
  if frame == 1100 or frame == 1120 then F2['Coin 1']:set_value(1) end
  if frame == 1104 or frame == 1124 then F2['Coin 1']:clear_value() end
  if frame == 1160 then F2['1 Player Start']:set_value(1) end
  if frame == 1168 then F2['1 Player Start']:clear_value() end
  if frame == 1240 then F2['2 Players Start']:set_value(1) end
  if frame == 1248 then F2['2 Players Start']:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10) end
  if luta == 0 and prog:read_u16(STATE) == 0x0a then
    luta = frame
    prog:write_u8(HUD_ON, 1); prog:write_u8(HIT_ON, 0)
    say('LUTA ' .. frame .. '\n')
  end
  if luta == 0 then return end
  local n = frame - luta
  if n >= 20 and n <= 400 then
    prog:write_u8(HUD_ON, 1)                    -- painel no caminho todo quadro
    if n == 60 or n == 61 or n == 62 or n == 63 or n == 100 or n == 140 or n == 200 or n == 300 then
      say(string.format(
        'n=%d CLEAN=%d rec621_A=%s rec621_B=%s rec640_A=%s rec660_A=%s rec733_A=%s pool800_A=%s\n',
        n, prog:read_u8(CLEAN),
        reg(0x701368), reg(0x709368), reg(0x701468), reg(0x701508), reg(0x7017c8), reg(0x701900)))
    end
  end
  if n == 400 then
    say('V43PERSIST FIM frame=' .. frame .. '\n')
    LOG:close(); manager.machine:exit()
  end
end)
say(TAG .. ' inicio\n')
