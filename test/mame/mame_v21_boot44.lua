-- V21 PROBE 44 - PARTIDA DE VERDADE ANTES DE QUALQUER CONCLUSAO.
-- As sondas de hoje bateram no DEMO DE ATRACT (o x1 muda sozinho, some em ~2 s,
-- nenhum soco meu conecta, GH nunca entra em gravacao) e por isso a bateria
-- reprova igual nos chips V20 e V21.  Esta sonda sobe a partida com logica:
--   * fichas em pulsos curtos, depois 1P START e confere; se nao virou partida,
--     aperta START de novo a cada 60 quadros (ate 40 tentativas);
--   * PARTIDA REAL = estado 0x0A por 30 quadros seguidos E x1 parado durante 40
--     quadros sem eu tocar em nada (no attract o boneco anda sozinho);
--   - ai, e SO ai: (1) escada de stun com socos reais para registrar medidor /
--     cronometro / dizzy, (2) toque duplo de ficha para o ghost e leitura de
--     GH_STATE/LEN/BANNER.
local CHIP = (os.getenv('V20_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10')
local OUT = (os.getenv('V20_OUT') or '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/')
local TAG = (os.getenv('V21_TAG') or 'p44')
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
local in2 = ports[':IN2'].fields
local f0 = ports[':IN0'].fields
local f1 = ports[':IN1'].fields
local coin, s1 = in2['Coin 1'], in2['1 Player Start']
local RT, LF = f0['P1 Right'], f0['P1 Left']
local B3 = f1['P1 Button 3']
local ST, FL, ER, BN, LN, PS, SQ, FC = 0xff3002, 0xff3003, 0xff3004, 0xff3005,
                                      0xff3006, 0xff3008, 0xff300c, 0xff3013
local X1, X2 = 0xff8454, 0xff8854
local HP1, HP2 = 0xff8478, 0xff8878
local METER, LINK, DIZZY, STATE, IDX = 0xff88ac, 0xff88aa, 0xff8871, 0xff8851, 0xff8aff
local TABLE = 0x007f1c6
local function limite() return prog:read_u16(TABLE + prog:read_u8(IDX)) end

local frame = 0
local fase, t0, perto = 'boot', 0, false
local okSt, estavel, xLast, quiet = 0, 0, -1, 0
local tentativas, lastM, nDz, tap, tapT = 0, 0, 0, 0, 0
local coins = { 700, 706, 780, 786, 860, 866 }
emu.register_frame_done(function()
  frame = frame + 1
  -- pulsos de ficha bem curtos
  for _, f in ipairs(coins) do
    if frame == f then coin:set_value(1) end
    if frame == f + 4 then coin:clear_value() end
  end
  if fase == 'boot' then
    if frame >= 1000 and ((frame - 1000) % 60) == 0 and tentativas < 40 then
      tentativas = tentativas + 1
      s1:set_value(1)
      emu.register_frame_done(function() end)
      if (frame % 2) == 0 then end
    end
    if frame >= 1002 and ((frame - 1000) % 60) == 2 then s1:clear_value() end
    local st = prog:read_u16(0xff8008)
    if st == 0x0a then okSt = okSt + 1 else okSt = 0 end
    local x = prog:read_u16(X1)
    if x == xLast then quiet = quiet + 1 else quiet = 0; xLast = x end
    if okSt >= 30 and quiet >= 40 and fase == 'boot' then
      fase = 'luta'; t0 = frame
      prog:write_u8(0xff87df, 0x0a)
      prog:write_u8(0xff8bdf, 0x0a)
      prog:write_u8(0xff7f06, 1)
      prog:write_u8(0xff7f04, 0)
      say(string.format('P44 PARTIDA-REAL tentativas=%d frame=%d x1=%d x2=%d limite=%d\n',
        tentativas, frame, prog:read_u16(X1), prog:read_u16(X2), limite()))
      manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-partida.png')
    end
    if (frame % 200) == 0 and frame < 3000 then
      say(string.format('P44 boot f=%d st=%04X okSt=%d quiet=%d x1=%d x2=%d GHst=%d seq=%d tent=%d\n',
        frame, prog:read_u16(0xff8008), okSt, quiet, prog:read_u16(X1), prog:read_u16(X2),
        prog:read_u8(ST), prog:read_u16(SQ), tentativas))
    end
    if frame >= 3400 then
      say(string.format('P44 SEM-PARTIDA tentativas=%d okSt=%d quiet=%d st=%04X\n',
        tentativas, okSt, quiet, prog:read_u16(0xff8008)))
      manager.machine:exit()
    end
    return
  end

  local t = frame - t0
  if prog:read_u16(HP2) < 40 then prog:write_u16(HP2, 120) end
  if prog:read_u16(HP1) < 40 then prog:write_u16(HP1, 120) end

  if t < 60 then return end
  if tap == 1 then
    -- toque duplo de ficha (PLIM-PLIM) para o ghost, com relogio proprio
    local u = t - tapT
    if u == 0 then coin:set_value(1) end
    if u == 4 then coin:clear_value() end
    if u == 12 then coin:set_value(1) end
    if u == 16 then coin:clear_value() end
    if u == 70 then
      say(string.format('P44 GHOST apos-toque-duplo st=%d flags=%02X banner=%d len=%d pos=%d face=%d err=%d\n',
        prog:read_u8(ST), prog:read_u8(FL), prog:read_u8(BN), prog:read_u8(LN), prog:read_u8(PS), prog:read_u8(FC), prog:read_u8(ER)))
      manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-ghost.png')
      tap = 2
    end
    return
  end
  if tap == 2 then
    if t == tapT + 320 then
      say(string.format('P44 GHOST fim st=%d banner=%d len=%d pos=%d err=%d\n',
        prog:read_u8(ST), prog:read_u8(BN), prog:read_u8(LN), prog:read_u8(PS), prog:read_u8(ER)))
      manager.machine:exit()
    end
    return
  end

  -- escada de stun com socos reais
  -- DISTANCIA DE TRABALHO: nem colado (soco no vazio), nem longe demais.
  local dx = prog:read_u16(X2) - prog:read_u16(X1)
  if dx < 0 then dx = -dx end
  local want = 68
  if dx > want + 8 then RT:set_value(1); LF:clear_value(); perto = false
  elseif dx < want - 12 then LF:set_value(1); RT:clear_value(); perto = false
  else
    RT:clear_value(); LF:clear_value()
    if not perto then perto = true; say(string.format('P44 NA-DISTANCIA t=%d dx=%d\n', t, dx)) end
  end
  if perto then
    if (t % 13) == 0 then B3:set_value(1) end
    if (t % 13) == 5 then B3:clear_value() end
  end

  local m, l = prog:read_u16(METER), prog:read_u16(LINK)
  if m ~= lastM then
    say(string.format('P44 t=%4d med=%3d link=%3d lim=%d idx=%d st=%02X dz=%02X GH=%d len=%d\n',
      t, m, l, limite(), prog:read_u8(IDX), prog:read_u8(STATE), prog:read_u8(DIZZY),
      prog:read_u8(ST), prog:read_u8(LN)))
    lastM = m
  end
  if prog:read_u8(DIZZY) ~= 0 then
    nDz = nDz + 1
    say(string.format('P44 *** DIZZY %d t=%d med=%d lim=%d idx=%d\n', nDz, t, m, limite(), prog:read_u8(IDX)))
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-dizzy' .. nDz .. '.png')
    prog:write_u16(METER, 0)
    if nDz == 2 then say('P44 FIM-DIZZY\n'); manager.machine:exit() end
  end
  if t == 1200 then
    say(string.format('P44 STUN-ACABOU maxMed=%d idx=%d dizzy=%d -> testando ghost\n', lastM, prog:read_u8(IDX), nDz))
    B3:clear_value(); RT:clear_value(); LF:clear_value(); tap = 1; tapT = t
  end
  if frame > 6000 then say('P44 TIMEOUT\n'); manager.machine:exit() end
end)
say('P44 inicio\n')
