-- V21 PROBE 27 - (1) glifo fino + paleta por DIFERENCA de pixels e (2) teto real
-- do contador de stun, na mesma sessao.
--
-- Por que difernca: na sonda 25 eu medir a "tinta" contra a cor mais frequente da
-- caixa, mas a caixa caiu em cima do cenario (cor do chao/plateia), entao o que se
-- media era o proprio cenario.  Aqui cada lote e fotografado sobre a MESMA região
-- (fundo estatico, acima da cabeca dos lutadores) e comparado com a foto base:
-- pixel que mudou = tinta real do tile, e a extensao vertical = espessura.
--
-- Parte 2: para a barra superior (medidor) preciso do teto verdadeiro do contador
-- do jogo.  A referencia do POF mostra 34.  Congelo a vida dos dois (para a rodada
-- nao acabar) e BATER forte ate estornar, registrando os bytes do bloco do P2.
local CHIP = (os.getenv('V20_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10')
local OUT = (os.getenv('V20_OUT') or '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/')
local TAG = (os.getenv('V21_TAG') or 'p36')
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

local TAB = 0x381c8a   -- fast_hud_underlay_v7 (nm do build V21)
local salvos = {}
for i = 0, 9 do for k = 0, 3 do salvos[i * 4 + k + 1] = prog:read_u16(TAB + i * 8 + k * 2) end end
local function restaurar()
  for i = 0, 9 do for k = 0, 3 do poke16(TAB + i * 8 + k * 2, salvos[i * 4 + k + 1]) end end
end

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local f0 = ports[':IN0'].fields
local f1 = ports[':IN1'].fields
local RT = f0['P1 Right']
local B3, B5, B6 = f1['P1 Button 3'], f1['P1 Button 5'], f1['P1 Button 6']
-- PROBE 36: foto do HUD da V21 em tres estados (vazio, stun normal, stun NUNCA)
-- e correlacao com os campos reais do jogo.
local X1, X2 = 0xff8454, 0xff8854
local METER, LINK, DIZZY, STATE = 0xff88ac, 0xff88aa, 0xff8871, 0xff8851
local SHM, SHL = 0xff301c, 0xff301d
local frame, tfight, perto = 0, nil, false
local function foto(nome)
  manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. nome .. '.png')
  say(string.format('P36 FOTO %s t=%d med=%d link=%d sombra=%d/%d st=%02X dz=%02X\n',
    nome, tfight and frame - tfight or 0, prog:read_u16(METER), prog:read_u16(LINK),
    prog:read_u8(SHM), prog:read_u8(SHL), prog:read_u8(STATE), prog:read_u8(DIZZY)))
end
local function bate(n)
  if (frame % 11) < 4 then B3:set_value(1) else B3:clear_value() end
  if (frame % 47) < 5 then B5:set_value(1) else B5:clear_value() end
  if not perto then
    local dx = prog:read_u16(X2) - prog:read_u16(X1); if dx < 0 then dx = -dx end
    if dx > 60 then RT:set_value(1) else RT:clear_value(); perto = true end
  end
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
    prog:write_u8(0xff7f06, 1)   -- HUD LIGADO
    prog:write_u8(0xff7f04, 0)   -- stun normal
    say(string.format('P36 LUTA frame=%d hud=%d modo=%d\n', tfight, prog:read_u8(0xff7f06), prog:read_u8(0xff7f04)))
  end
  if not tfight then return end
  local t = frame - tfight
  if t == 60 then foto('vazio') end
  if t >= 80 and t < 700 then bate() end
  if t == 700 then foto('normal') end
  if t == 720 then prog:write_u8(0xff7f04, 1); say('P36 modo NUNCA\n') end
  if t >= 760 and t < 1400 then bate() end
  if t == 1400 then foto('nunca') end
  if t == 1420 then
    prog:write_u8(0xff7f04, 0)
    prog:write_u8(0xff88ac, 0); prog:write_u8(0xff88ad, 26)
    prog:write_u8(0xff88aa, 0); prog:write_u8(0xff88ab, 110)
  end
  if t == 1460 then foto('forcado') end
  if t == 1500 then say('P36 FIM\n'); manager.machine:exit() end
  if frame > 9600 then say('P36 TIMEOUT\n'); manager.machine:exit() end
end)
say('P36 inicio\n')
