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
local TAG = (os.getenv('V21_TAG') or 'p33')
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

local TAB = 0x381c8a   -- fast_hud_underlay_v7 no build CCEC037E (nm)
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
-- PROBE 33: teto do medidor de stun COM ACERTO GARANTIDO.
-- Base do objeto do P2 = 0xFF884E (comprovado pelo gate de stun, que compara %a6
-- com 0xffff884e).  Entao +0x5C = 0xFF88AA (link) e +0x5E = 0xFF88AC (medidor);
-- flag de dizzy = +0x123 = 0xFF8871.  Coordenada x: P1 em 0xFF8454, P2 em 0xFF8854
-- (palavras, ja usadas pelo ghost).  Fecha a distancia ANDANDO ate estar perto e
-- depois so soca parado, que e o que gera stun de verdade.
local X1, X2 = 0xff8454, 0xff8854
local METER, LINK, DIZZY, STATE = 0xff88ac, 0xff88aa, 0xff8871, 0xff8851
local frame, tfight, perto = 0, nil, false
local MAXM, MAXL, DBGHIT = 0, 0, 0
local DZ = false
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
    prog:write_u8(0xff7f06, 0)
    prog:write_u8(0xff7f04, 0)
    say(string.format('P33 LUTA x1=%d x2=%d\n', prog:read_u16(X1), prog:read_u16(X2)))
  end
  if not tfight then return end
  local t = frame - tfight
  if t < 40 then return end
  local dx = prog:read_u16(X2) - prog:read_u16(X1)
  if dx < 0 then dx = -dx end
  if not perto then
    if dx > 66 then RT:set_value(1) else RT:clear_value(); perto = true
      say(string.format('P33 PERTO t=%d dx=%d x1=%d x2=%d\n', t, dx, prog:read_u16(X1), prog:read_u16(X2))) end
  else
    -- cola: se afastar, da um passo
    if dx > 90 then RT:set_value(1) elseif dx < 40 then RT:clear_value() end
  end
  if (t % 11) == 0 then B3:set_value(1) end
  if (t % 11) == 4 then B3:clear_value() end
  if (t % 53) == 0 then B5:set_value(1) end
  if (t % 53) == 5 then B5:clear_value() end
  local m = prog:read_u16(METER)
  local l = prog:read_u16(LINK)
  if m > MAXM then
    MAXM = m
    say(string.format('P33 MAX MED=%d link=%d t=%d st=%02X dx=%d\n', m, l, t, prog:read_u8(STATE), dx))
  end
  if l > MAXL then MAXL = l end
  if prog:read_u8(DIZZY) ~= 0 and not DZ then
    DZ = true
    say(string.format('P33 DIZZY! med=%d link=%d t=%d flag=%02X st=%02X\n', m, l, t, prog:read_u8(DIZZY), prog:read_u8(STATE)))
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-dizzy.png')
  end
  if t % 300 == 0 then
    say(string.format('P33 t=%d med=%d link=%d maxMed=%d maxLink=%d perto=%s st=%02X dz=%02X dbghit=%d\n',
      t, m, l, MAXM, MAXL, tostring(perto), prog:read_u8(STATE), prog:read_u8(DIZZY), prog:read_u8(0xff301f)))
  end
  if t == 2200 or DZ then
    if t == 2200 then manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-fim.png') end
    say(string.format('P33 FIM t=%d maxMed=%d maxLink=%d dizzy=%s\n', t, MAXM, MAXL, tostring(DZ)))
    if t >= 2200 then manager.machine:exit() end
  end
  if frame > 9600 then say('P33 TIMEOUT\n'); manager.machine:exit() end
end)
say('P33 inicio\n')
