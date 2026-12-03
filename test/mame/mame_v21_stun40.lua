-- V21 PROBE 40 - PROVAR A MATEMATICA DO STUN COM GOLPES DE VERDADE.
--
-- O usuario marcou na referencia do POF: barra de cima = medidor que memoriza o
-- stun (limite 34 = ponto do dizzy) e barra de baixo = cronometro que mantem a
-- barra de cima viva; se o cronometro zera antes de um novo golpe, o contador e
-- ZERADO.  A desmontagem ja mostrava isso (0x0077EDC: subq.w #1,$5c(a6) ...
-- clr.w $5e(a6)).  Aqui a prova e empirica, sem escrever no medidor:
--
--  FASE A: bate forte algumas vezes, congela a vida e deixa o medidor subir.
--  FASE B: PARA DE BATER e acompanha quadro a quadro; quando o cronometro chega
--          em 0 o medidor tem que cair para 0 na frente da camera.
--  FASE C: so segura o cronometro cheio (o efeito de bater sem dar pausa) e bate
--          ate o medidor cruzar o limite da tabela; o dizzy do proprio jogo tem
--          que ligar sozinho e a sonda fotografa.  Depois continua batendo para
--          mostrar que o SEGUNDO dizzy exige 34 (indice 2 da tabela), igual ao
--          "34" da referencia.
--
-- Modo stun = 0 (NORMAL): e o stun do jogo trabalhando; as barras do HUD sao
-- alimentadas pelo proprio tick da ROM, que copia medidor/cronometro reais.
local CHIP = (os.getenv('V20_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10')
local OUT = (os.getenv('V20_OUT') or '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/')
local TAG = (os.getenv('V21_TAG') or 'p40')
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
local f0 = ports[':IN0'].fields
local f1 = ports[':IN1'].fields
local RT = f0['P1 Right']
local B3 = f1['P1 Button 3']          -- soco forte

local X1, X2 = 0xff8454, 0xff8854
local HP1, HP2 = 0xff8478, 0xff8878
local METER, LINK, DIZZY, STATE, IDX = 0xff88ac, 0xff88aa, 0xff8871, 0xff8851, 0xff8aff
local TABLE = 0x007f1c6
local function limite()
  return prog:read_u16(TABLE + prog:read_u8(IDX))
end

local frame, tfight, fase, t0, perto = 0, nil, 'wait', 0, false
local lastM, lastL, hits, dz1, dz2 = -1, -1, 0, nil, nil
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
    prog:write_u8(0xff7f06, 1)        -- HUD do Boxer LIGADO: e ele que我们要 fotografar
    prog:write_u8(0xff7f04, 0)        -- stun NORMAL (o dizzy tem que vir do jogo)
    fase = 'A'; t0 = frame
    say(string.format('P40 LUTA x1=%d x2=%d limite=%d idx=%d\n',
      prog:read_u16(X1), prog:read_u16(X2), limite(), prog:read_u8(IDX)))
  end
  if not tfight then return end
  local t = frame - tfight
  prog:write_u16(HP1, 120); prog:write_u16(HP2, 120)     -- nada de KO no meio da prova

  -- aproximacao estilo sonda 33: ANDA ate colar, SOLTA o manche e so then SOCA.
  local dx = prog:read_u16(X2) - prog:read_u16(X1)
  if dx < 0 then dx = -dx end
  if t < 60 then return end
  if perto then
    if dx > 96 then perto = false; RT:set_value(1) end
  else
    if dx > 60 then RT:set_value(1) else RT:clear_value(); perto = true
      say(string.format('P40 PERTO t=%d dx=%d\n', t, dx)) end
  end
  if not perto then B3:clear_value(); return end

  if fase == 'A' then
    if (t % 16) == 0 then B3:set_value(1) end
    if (t % 16) == 6 then B3:clear_value() end
    if t >= t0 + 16 * 14 then
      fase = 'B'; t0 = frame
      say(string.format('P40 A:fim med=%d link=%d\n', prog:read_u16(METER), prog:read_u16(LINK)))
      B3:clear_value()
    end
  elseif fase == 'B' then
    if (t - t0) > 500 then
      fase = 'C'; t0 = frame
      say(string.format('P40 C:segurando cronometro (med=%d link=%d)\n', prog:read_u16(METER), prog:read_u16(LINK)))
    end
  elseif fase == 'C' then
    prog:write_u16(LINK, 120)
    if (t % 12) == 0 then B3:set_value(1) end
    if (t % 12) == 5 then B3:clear_value() end
  end

  local m, l = prog:read_u16(METER), prog:read_u16(LINK)
  if m ~= lastM or l ~= lastL then
    if fase ~= 'C' or (t % 6) == 0 then
      say(string.format('P40 %-2s t=%4d med=%3d link=%3d lim=%d idx=%d st=%02X dz=%02X hits=%d\n',
        fase, t, m, l, limite(), prog:read_u8(IDX), prog:read_u8(STATE), prog:read_u8(DIZZY), hits))
    end
    if m > lastM then hits = hits + (m - lastM > 0 and 1 or 0) end
    lastM, lastL = m, l
  end
  if prog:read_u8(DIZZY) ~= 0 then
    if not dz1 then
      dz1 = t
      say(string.format('P40 DIZZY-1 t=%d med=%d link=%d lim=%d idx=%d\n', t, m, l, limite(), prog:read_u8(IDX)))
      manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-dizzy1.png')
      prog:write_u8(0xff7f04, 1)   -- NUNCA a partir daqui: o boneco para de tomar dizzy e da para medir o 34
      prog:write_u8(DIZZY, 0)                      -- deixa bater para o segundo
      prog:write_u16(LINK, 120)
    elseif not dz2 then
      dz2 = t
      say(string.format('P40 DIZZY-2 t=%d med=%d link=%d lim=%d idx=%d\n', t, m, l, limite(), prog:read_u8(IDX)))
      manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-dizzy2.png')
    end
  end
  if (t % 90) == 0 then
    say(string.format('P40 .. %-2s t=%d med=%d link=%d lim=%d idx=%d st=%02X dz=%02X perto=%s hitsROM=%d\n',
      fase, t, m, l, limite(), prog:read_u8(IDX), prog:read_u8(STATE), prog:read_u8(DIZZY), tostring(perto), prog:read_u8(0xff301f)))
  end
  if dz2 or t > 6000 then
    say(string.format('P40 FIM t=%d hits=%d dizzy1=%s dizzy2=%s\n', t, hits, tostring(dz1), tostring(dz2)))
    manager.machine:exit()
  end
  if frame > 9000 then say('P40 TIMEOUT\n'); manager.machine:exit() end
end)
say('P40 inicio\n')
