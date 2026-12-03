-- V21 PROBE 46 - CUSTO DE QUADRO, A/B NA MESMA PARTIDA.
-- A bateria nao mediu slowdown porque a sonda velha nao sobe mais partida real
-- neste ambiente.  Aqui e a sequencia da sonda 33 (que funciona nos dois chips)
-- e a metrica e a velocidade do emulador com -throttle ligado: se o apendice V21
-- (painel condensado + 24 pastilhas de barra por quadro) custasse quadros, a
-- media de speed% cairia em relacao ao chip V20.
local CHIP = (os.getenv('V20_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10')
local OUT = (os.getenv('V20_OUT') or '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/')
local TAG = (os.getenv('V21_TAG') or 'p46')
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
say(string.format('P46 chip=%s bytes=%d\n', CHIP, #raw))

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local RT = ports[':IN0'].fields['P1 Right']
local f1 = ports[':IN1'].fields
local B3, B5 = f1['P1 Button 3'], f1['P1 Button 5']
local X1, X2 = 0xff8454, 0xff8854
local METER = 0xff88ac
local frame, tfight, perto = 0, nil, false
local amostras, soma, minS, maxS = 0, 0, 999, 0
local relogio, ultimoTique, tiques = 0xff8032, nil, 0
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
    prog:write_u8(0xff7f04, 0)
    say(string.format('P46 LUTA frame=%d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  if t < 40 then return end
  local dx = prog:read_u16(X2) - prog:read_u16(X1)
  if dx < 0 then dx = -dx end
  if not perto then
    if dx > 66 then RT:set_value(1) else RT:clear_value(); perto = true end
  else
    if dx > 90 then RT:set_value(1) elseif dx < 40 then RT:clear_value() end
  end
  -- sem pancada nesta metrica: o que importa e o custo do caminho de desenho
  -- (painel condensado + barras) e do tick, que rodam todo quadro de qualquer
  -- forma.  Os campos de botao desta maquina dao nil fora do contexto da sonda
  -- 33, entao o teste fica so de CPU/desenho, identsico nos dois chips.

  -- 1) velocidade do emulador (throttle ligado = tem que ficar em ~100%)
  if t > 200 then
    local sp = manager.machine.speed_partial() * 100
    if sp > 0 and sp < 500 then
      amostras = amostras + 1; soma = soma + sp
      if sp < minS then minS = sp end
      if sp > maxS then maxS = sp end
    end
  end
  -- 2) tiques do relogio do round: os quadros por tique sao o custo real visto
  --    pelo jogador (o relogio desconta a cada 60 quadros em jogo sano)
  local r = prog:read_u8(relogio)
  if ultimoTique and r ~= ultimoTique then
    tiques = tiques + 1
    say(string.format('P46 tique %d aos quadros %d (delta=%d) med=%d\n', tiques, t, t - lastFrameTick, prog:read_u16(METER)))
  end
  if not ultimoTique or r ~= ultimoTique then lastFrameTick = t end
  ultimoTique = r

  if t == 2000 then
    say(string.format('P46 RESUMO speed_media=%.2f%% amostras=%d min=%.2f max=%.2f tiques=%d\n',
      amostras > 0 and soma / amostras or -1, amostras, minS, maxS, tiques))
    manager.machine:exit()
  end
  if frame > 7400 then say('P46 TIMEOUT\n'); manager.machine:exit() end
end)
say('P46 inicio\n')
