-- V21 PROBE 45 - SEQUENCIA LIMPA: partida real -> stun real -> ghost real.
-- Lições das sondas 40..44: (a) sem a partida REAL o jogo fica no attract e
-- nada conecta; (b) a distancia que faz o straight forte acertar e ~44 px (a
-- sonda 33 connectava com dx=42); com 68 px o soco vai no vazio; (c) fases com
-- relogio proprio, senao a transicao de round engole os marcadores.
local CHIP = (os.getenv('V20_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10')
local OUT = (os.getenv('V20_OUT') or '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/')
local TAG = (os.getenv('V21_TAG') or 'p45')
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
local METER, LINK, DIZZY, OSTATE, IDX = 0xff88ac, 0xff88aa, 0xff8871, 0xff8851, 0xff8aff
local TABLE = 0x007f1c6
local function limite() return prog:read_u16(TABLE + prog:read_u8(IDX)) end

local frame = 0
local fase = 'boot'
local okSt, quiet, xLast, tent = 0, 0, -1, 0
local u, lastM, nDz, maxM, coinsPulsados, lenMax, stMax, bannerMax = 0, 0, 0, 0, 0, 0, 0, 0
local coins = { 700, 780, 860 }

emu.register_frame_done(function()
  frame = frame + 1
  for _, f in ipairs(coins) do
    if frame == f then coin:set_value(1) end
    if frame == f + 4 then coin:clear_value() end
  end

  if fase == 'boot' then
    if frame >= 1000 and ((frame - 1000) % 60) == 0 and tent < 30 then
      tent = tent + 1
      s1:set_value(1)
    elseif ((frame - 1000) % 60) == 4 then s1:clear_value() end
    if prog:read_u16(0xff8008) == 0x0a then okSt = okSt + 1 else okSt = 0 end
    local x = prog:read_u16(X1)
    if x == xLast then quiet = quiet + 1 else quiet = 0; xLast = x end
    if okSt >= 30 and quiet >= 40 then
      prog:write_u8(0xff87df, 0x0a); prog:write_u8(0xff8bdf, 0x0a)
      prog:write_u8(0xff7f06, 1); prog:write_u8(0xff7f04, 0)
      fase = 'stun'; u = 0
      say(string.format('P45 PARTIDA-REAL tent=%d f=%d x1=%d x2=%d lim=%d\n',
        tent, frame, prog:read_u16(X1), prog:read_u16(X2), limite()))
    end
    if frame >= 2600 then say('P45 SEM-PARTIDA\n'); manager.machine:exit() end
    return
  end

  u = u + 1
  if prog:read_u16(0xff8008) ~= 0x0a then
    say(string.format('P45 SAIU-DO-ROUND fase=%s u=%d maxMed=%d dizzy=%d\n', fase, u, maxM, nDz))
    if fase == 'stun' then fase = 'ghost'; u = 0      -- round novo nao invalida o teste do ghost
    else say('P45 FIM\n'); manager.machine:exit() end
  end
  if prog:read_u16(HP2) < 40 then prog:write_u16(HP2, 120) end
  if prog:read_u16(HP1) < 40 then prog:write_u16(HP1, 120) end

  if fase == 'stun' then
    if u < 40 then return end
    local dx = prog:read_u16(X2) - prog:read_u16(X1)
    if dx < 0 then dx = -dx end
    if dx > 52 then RT:set_value(1); LF:clear_value()
    elseif dx < 36 then LF:set_value(1); RT:clear_value()
    else RT:clear_value(); LF:clear_value() end
    local naZona = (dx >= 36 and dx <= 52)
    if (u % 13) == 0 then B3:set_value(1) end
    if (u % 13) == 5 then B3:clear_value() end
    local m, l = prog:read_u16(METER), prog:read_u16(LINK)
    if m > maxM then maxM = m end
    if m ~= lastM then
      say(string.format('P45 u=%4d med=%3d link=%3d lim=%d idx=%d dx=%d est=%02X dz=%02X\n',
        u, m, l, limite(), prog:read_u8(IDX), dx, prog:read_u8(OSTATE), prog:read_u8(DIZZY)))
      lastM = m
    end
    if prog:read_u8(DIZZY) ~= 0 then
      nDz = nDz + 1
      say(string.format('P45 *** DIZZY %d (dizzy do proprio jogo) med=%d lim=%d idx=%d\n', nDz, m, limite(), prog:read_u8(IDX)))
      manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-dizzy' .. nDz .. '.png')
      if nDz == 1 then manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-quase.png') end
      prog:write_u16(METER, 0)
    end
    if u == 900 then
      B3:clear_value(); RT:clear_value(); LF:clear_value()
      say(string.format('P45 STUN-FIM maxMed=%d dizzy=%d idx=%d -> ghost\n', maxM, nDz, prog:read_u8(IDX)))
      fase = 'ghost'; u = 0
    end
    return
  end

  if fase == 'ghost' then
    -- toque duplo: PLIM-PLIM (12 quadros entre as duas fichas)
    if u == 10 then coin:set_value(1); coinsPulsados = coinsPulsados + 1 end
    if u == 14 then coin:clear_value() end
    if u == 22 then coin:set_value(1); coinsPulsados = coinsPulsados + 1 end
    if u == 26 then coin:clear_value() end
    if prog:read_u8(ST) > stMax then stMax = prog:read_u8(ST) end
    if prog:read_u8(LN) > lenMax then lenMax = prog:read_u8(LN) end
    if prog:read_u8(BN) > bannerMax then bannerMax = prog:read_u8(BN) end
    if (u % 20) == 0 then
      say(string.format('P45 gh u=%d st=%d flags=%02X banner=%d len=%d pos=%d seq=%d face=%d err=%d x1=%d x2=%d\n',
        u, prog:read_u8(ST), prog:read_u8(FL), prog:read_u8(BN), prog:read_u8(LN),
        prog:read_u8(PS), prog:read_u16(SQ), prog:read_u8(FC), prog:read_u8(ER),
        prog:read_u16(X1), prog:read_u16(X2)))
    end
    if u == 30 then
      manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-gravando.png')
      RT:set_value(1)                        -- durante a gravacao o meu manche move o boneco
    end
    if u == 120 then RT:clear_value() end
    if u == 150 then
      coin:set_value(1)
      say('P45 um toque para tocar o replay\n')
    end
    if u == 154 then coin:clear_value() end
    if u == 260 then
      manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-tocando.png')
    end
    if u == 340 then
      say(string.format('P45 VEREDITO stMax=%d lenMax=%d bannerMax=%d pulsos=%d\n', stMax, lenMax, bannerMax, coinsPulsados))
      manager.machine:exit()
    end
    return
  end
end)
say('P45 inicio\n')
