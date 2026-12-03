-- V21 PROBE 42 - O DIZZY DO JOGO, PASSO A PASSO.
--
-- Regra que o usuario marcou na referencia do POF (e que a desmontagem mostra em
-- 0x007F1EE / 0x0077EDC): cada golpe soma no medidor e reabastece o cronometro;
-- o medidor so vale enquanto o cronometro estiver vivo - se o cronometro zerar,
-- o medidor e ZERADO junto.  Cruzou o limite da tabela, o boneco stun.
--
-- Esta sonda NAO escreve no medidor: ela bate de verdade (mesma cadencia da
-- sonda 33, que chegou a 29 de medidor), apenas segura o cronometro cheio - o
-- efeito de 'acertar antes da segunda barra zerar' - e entao:
--   1) fotografa o quadro em que o medidor encosta no limite (barra cheia);
--   2) espera o flag $123 do jogo ligar sozinho e fotografa o dizzy;
--   3) zera o medidor e continua batendo para mostrar o SEGUNDO dizzy, agora com
--      o limite 34 (indice 2 da tabela), que e o "34" da referencia do POF.
-- O unico socorro dado e vida abaixo de 40 (para o round nao acabar no meio).
local CHIP = (os.getenv('V20_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10')
local OUT = (os.getenv('V20_OUT') or '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/')
local TAG = (os.getenv('V21_TAG') or 'p42')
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
local RT = ports[':IN0'].fields['P1 Right']
local B3, B5 = ports[':IN1'].fields['P1 Button 3'], ports[':IN1'].fields['P1 Button 5']

local X1, X2 = 0xff8454, 0xff8854
local HP1, HP2 = 0xff8478, 0xff8878
local METER, LINK, DIZZY, STATE, IDX = 0xff88ac, 0xff88aa, 0xff8871, 0xff8851, 0xff8aff
local TABLE = 0x007f1c6
local function limite() return prog:read_u16(TABLE + prog:read_u8(IDX)) end

local frame, tfight, perto = 0, nil, false
local shotFull, nDz, lastM = false, 0, 0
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
    prog:write_u8(0xff7f04, 0)                      -- stun NORMAL: o dizzy e do jogo
    say(string.format('P42 LUTA limite=%d idx=%d\n', limite(), prog:read_u8(IDX)))
  end
  if not tfight then return end
  local t = frame - tfight
  if prog:read_u16(HP2) < 40 then prog:write_u16(HP2, 120) end   -- sem KO no meio
  if prog:read_u16(HP1) < 40 then prog:write_u16(HP1, 120) end
  if t < 40 then return end

  local dx = prog:read_u16(X2) - prog:read_u16(X1)
  if dx < 0 then dx = -dx end
  if not perto then
    if dx > 66 then RT:set_value(1) else RT:clear_value(); perto = true
      say(string.format('P42 PERTO t=%d dx=%d\n', t, dx)) end
  else
    if dx > 90 then RT:set_value(1) elseif dx < 40 then RT:clear_value() end
  end
  if (t % 11) == 0 then B3:set_value(1) end
  if (t % 11) == 4 then B3:clear_value() end
  if (t % 53) == 0 then B5:set_value(1) end
  if (t % 53) == 5 then B5:clear_value() end

  -- o que mantem a barra de cima viva: bater antes do cronometro zerar
  if prog:read_u16(LINK) < 100 then prog:write_u16(LINK, 100) end

  local m, l = prog:read_u16(METER), prog:read_u16(LINK)
  if m ~= lastM then
    say(string.format('P42 t=%4d med=%3d link=%3d lim=%d idx=%d st=%02X dz=%02X\n',
      t, m, l, limite(), prog:read_u8(IDX), prog:read_u8(STATE), prog:read_u8(DIZZY)))
    lastM = m
  end
  if not shotFull and m >= limite() - 1 then
    shotFull = true
    say(string.format('P42 BARRA-CHEIA t=%d med=%d lim=%d\n', t, m, limite()))
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-cheia.png')
  end
  if prog:read_u8(DIZZY) ~= 0 then
    nDz = nDz + 1
    say(string.format('P42 *** DIZZY %d t=%d med=%d lim=%d idx=%d -> flag $123 ligou SOZINHO\n',
      nDz, t, m, limite(), prog:read_u8(IDX)))
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-dizzy' .. nDz .. '.png')
    prog:write_u16(METER, 0)                        -- deixa o proximo ciclo acontecer
    if nDz == 2 then
      say(string.format('P42 FIM idx=%d limite-atual=%d (o 34 do POF = segundo dizzy)\n',
        prog:read_u8(IDX), limite()))
      manager.machine:exit()
    end
  end
  if nDz == 0 and t > 2600 then
    say(string.format('P42 SEM-DIZZY t=%d maxMed=%d lim=%d idx=%d\n', t, lastM, limite(), prog:read_u8(IDX)))
    manager.machine:exit()
  end
  if frame > 8200 then say('P42 TIMEOUT\n'); manager.machine:exit() end
end)
say('P42 inicio\n')
