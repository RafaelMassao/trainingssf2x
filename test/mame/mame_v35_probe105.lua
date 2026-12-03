-- V35 PROBE 105 - medir o que acontece NA MAQUINA DE STUN quando o golpe e o
-- primeiro da sequencia vs. quando ele cai com o boneco ainda em hitstun (combo).
-- Nao muda nenhum comportamento: roda NORMAL (DIZZY_MODE=0) e SEMPRE (2) e traca
-- campo a campo, quadro a quadro.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v35/'
local LOG = io.open(OUT .. 'p105.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end end
local fh = io.open(CHIP, 'rb'); local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
say('P105 chip recarregado\n')

local P2 = 0xff884e
local function b8(a) return prog:read_u8(a) end
local function b16(a) return prog:read_u16(a) end
-- campos do objeto da vitima
local F_ST, F_ATK, F_BLK, F_FLAG, F_DIZ, F_STEP = P2+0x03, P2+0x55, P2+0x49, P2+0x123, P2+0x256, P2+0x2b1
local F_WIN, F_MET, F_1F2, F_1F0, F_124, F_1FC, F_2A0 = P2+0x5c, P2+0x5e, P2+0x1f2, P2+0x1f0, P2+0x124, P2+0x1fc, P2+0x2a0

local ports = manager.machine.ioport.ports
local in2, in0 = ports[':IN2'], ports[':IN0']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local right, jab = in0.fields['P1 Right'], in0.fields['P1 Button 1']

local frame, tfight = 0, nil
local prev_met, prev_win, prev_flag = 0, 0, 0
local function phase(t)
  if t >= 90 and t < 250 then return 'N-spacado' end
  if t >= 300 and t < 460 then return 'N-combo' end
  if t >= 520 and t < 680 then return 'S-spacado' end
  if t >= 720 and t < 880 then return 'S-combo' end
  return nil end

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
  if b16(0xff8008) == 0x0a and not tfight then
    tfight = frame
    prog:write_u8(0xff7f04, 0)
    say(string.format('P105 LUTA %d\n', tfight)) end
  if not tfight then return end
  local t = frame - tfight
  if t == 500 then prog:write_u8(0xff7f04, 2); say('P105 modo=SEMPRE\n') end
  -- andar ate perto no comeco
  if t < 80 then right:set_value(1) else right:clear_value() end
  local ph = phase(t)
  if ph then
    local per = (ph == 'N-combo' or ph == 'S-combo') and 8 or 40
    local p = (t - ({['N-spacado']=90,['N-combo']=300,['S-spacado']=520,['S-combo']=720})[ph]) % per
    if p == 0 then jab:set_value(1) elseif p == 3 then jab:clear_value() end
  else
    jab:clear_value()
  end
  if t >= 80 and t <= 900 then
    local st, met, win, flag = b8(F_ST), b16(F_MET), b16(F_WIN), b8(F_FLAG)
    local ev = ''
    if met > prev_met then ev = ev .. ' MET+' end
    if win > prev_win then ev = ev .. ' WIN+' end
    if flag == 1 and prev_flag == 0 then ev = ev .. ' DIZZY!' end
    if b8(F_124) ~= 0 then ev = ev .. ' 124' end
    say(string.format('%s t=%d %s st=%02X atk=%02X blk=%d win=%d met=%d f=%d 124=%d 1f2=%04X 1f0=%02X 1fc=%02X 2a0=%02X diz=%d step=%02X\n',
      'TR', t, ph or '-', st, b8(F_ATK), b8(F_BLK), win, met, flag, b8(F_124),
      b16(F_1F2), b8(F_1F0), b8(F_1FC), b8(F_2A0), b8(F_DIZ), b8(F_STEP), ev))
    prev_met, prev_win, prev_flag = met, win, flag
  end
  if t == 905 then
    right:clear_value(); jab:clear_value()
    say('P105 FIM\n'); manager.machine:exit() end
  if frame > 12000 then say('P105 TIMEOUT\n'); manager.machine:exit() end end)
say('P105 inicio\n')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
