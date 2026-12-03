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
local TAG = (os.getenv('V21_TAG') or 'p41')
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
-- PROBE 37: serie graduada das barras.  Injeta (medidor, janela) na sombra a cada
-- quadro com STUN=NUNCA ligado, entao a foto pega exatamente o estado pedido.
local PAS = { {8,40}, {17,80}, {30,118} }
local frame, tfight, k = 0, nil, 0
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
    prog:write_u8(0xff7f06, 1)
    prog:write_u8(0xff7f04, 0)   -- stun NORMAL: a sonda 38/39 mostrou que com NUNCA ligado e a sombra forcada o round cai em tela preta depois de ~2s
    say(string.format('P41 LUTA frame=%d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  local par = PAS[k + 1]
  if par then
    prog:write_u16(0xff88ac, par[1])   -- medidor VIVO do proprio jogo (+0x5E do P2)
    prog:write_u16(0xff88aa, par[2])   -- cronometro VIVO (+0x5C): o tick da ROM copia
  end
  prog:write_u16(0xff8478, 120); prog:write_u16(0xff8878, 120)
  if t == 30 + k * 30 then
    local nome = string.format('p%02d', k + 1)
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. nome .. '.png')
    say(string.format('P41 %s med=%d link=%d sombra=%d/%d lim=%d\n', nome,
      prog:read_u8(0xff301c), prog:read_u8(0xff301d), prog:read_u8(0xff301c),
      prog:read_u8(0xff301d), prog:read_u16(0x007f1c6 + prog:read_u8(0xff8aff))))
    k = k + 1
    if k == #PAS then say('P41 FIM\n'); manager.machine:exit() end
  end
  if frame > 9000 then say('P41 TIMEOUT\n'); manager.machine:exit() end
end)
say('P41 inicio\n')
