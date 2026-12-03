-- V40o: mede o cursor da fila do PROPRIO jogo (COLL/CMAX na RAM 0xFF7FE0/0xFF7FE4)
-- durante uma luta movimentada dos dois lados, com HITBOX desligada e depois
-- ligada.  Se CMAX >= 0x701900, o nosso pool de caixas esta em cima dos objetos
-- do jogo: e a causa do reset (sintoma 3 do usuario).
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local TAG = os.getenv('V38_TAG') or 'q1'
local CHIP = os.getenv('V37_CHIP') or '/tmp/chip_q1.bin'
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v); if opcodes then opcodes:write_direct_u16(a, v) end
end
local fh = io.open(CHIP, 'rb'); local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
say(TAG .. ' chip ' .. CHIP .. '\n')
local ports = manager.machine.ioport.ports
local F0 = ports[':IN0'].fields
local F1 = ports[':IN1'] and ports[':IN1'].fields or {}
local F2 = ports[':IN2'].fields
local HUD_ON, HIT_ON, STATE, TICK = 0xff7f06, 0xff7f37, 0xff8008, 0xff801c
local COLL, CMAX, PLOW = 0xff7fe0, 0xff7fe4, 0xff7fb8
local PREV = 0xff7f19
local NF = tonumber(os.getenv('V38_N')) or 1600
local HITALL = (os.getenv('V38_HITALL') == '1')
local function press(f, names, on)
  for _, n in ipairs(names) do
    local x = f[n]
    if x then if on then x:set_value(1) else x:clear_value() end end
  end
end
local P1S = { 'P1 Weak Punch', 'P1 Medium Punch', 'P1 Strong Punch' }
local P1K = { 'P1 Weak Kick', 'P1 Medium Kick', 'P1 Strong Kick' }
local P2S = { 'P2 Weak Punch', 'P2 Medium Punch', 'P2 Strong Punch' }
local P2D = { 'P2 Down', 'P2 Left' }
local frame, tfight, n = 0, nil, 0
local fora0, maxcoll, maxplow = nil, 0, 0
emu.register_frame_done(function()
  frame = frame + 1
  if frame == 1100 then F2['Coin 1']:set_value(1) end
  if frame == 1104 then F2['Coin 1']:clear_value() end
  if frame == 1120 then F2['Coin 1']:set_value(1) end
  if frame == 1124 then F2['Coin 1']:clear_value() end
  if frame == 1160 then F2['1 Player Start']:set_value(1) end
  if frame == 1168 then F2['1 Player Start']:clear_value() end
  if frame == 1240 then F2['2 Players Start']:set_value(1) end
  if frame == 1248 then F2['2 Players Start']:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10) end
  if prog:read_u16(STATE) == 0x0a and not tfight then
    tfight = frame
    prog:write_u32(COLL, 0); prog:write_u32(CMAX, 0)
    prog:write_u8(HUD_ON, 0); prog:write_u8(HIT_ON, 0)
    say(TAG .. ' LUTA ' .. tfight .. '\n')
  end
  if not tfight then return end
  n = n + 1
  -- fase 1 (n<=600): so o jogo, sem caixa. fase 2: HITBOX ligada.
  if HITALL then prog:write_u8(HIT_ON, 1); prog:write_u8(HUD_ON, 0) end
  if n == 601 and not HITALL then prog:write_u8(HIT_ON, 1); say(TAG .. ' n=601 HITBOX LIGADA\n') end
  -- estresse: carga atras + super (tres socos), headbutt, pulo, e P2 batendo
  local m = n % 120
  if m == 1 then press(F0, { 'P1 Left' }, true) end
  if m == 45 then press(F0, { 'P1 Left' }, false); press(F0, P1S, true) end
  if m == 49 then press(F0, P1S, false) end
  if m == 60 then press(F0, { 'P1 Down' }, true) end
  if m == 70 then press(F0, P1S, true) end
  if m == 74 then press(F0, P1S, false); press(F0, { 'P1 Down' }, false) end
  if m == 85 then press(F0, { 'P1 Up' }, true) end
  if m == 88 then press(F0, { 'P1 Up' }, false); press(F0, P1K, true) end
  if m == 92 then press(F0, P1K, false) end
  if m == 100 then press(F0, { 'P1 Right' }, true) end
  if m == 112 then press(F0, { 'P1 Right' }, false) end
  if m == 20 then press(F1, P2S, true) end
  if m == 24 then press(F1, P2S, false) end
  if m == 55 then press(F1, P2D, true) end
  if m == 60 then press(F1, P2D, false); press(F1, { 'P2 Strong Kick' }, true) end
  if m == 64 then press(F1, { 'P2 Strong Kick' }, false) end
  local c = prog:read_u32(COLL)
  if c > maxcoll then maxcoll = c end
  local pl = prog:read_u16(PLOW)
  if pl > maxplow then maxplow = pl end
  if n % 100 == 0 then
    say(string.format('%s n=%d COLL=%d CMAX=%06x PLOW=%d PREV=%d HIT=%d HUD=%d estado=%04x\n',
        TAG, n, c, prog:read_u32(CMAX), pl, prog:read_u8(PREV), prog:read_u8(HIT_ON), prog:read_u8(HUD_ON),
        prog:read_u16(STATE)))
  end
  if prog:read_u16(STATE) ~= 0x0a then
    if not fora0 then fora0 = n; say(TAG .. ' SAIU DA LUTA n=' .. n .. '\n') end
    if n - fora0 > 90 then
      say(TAG .. ' >>> PERDEU A LUTA POR >90 QUADROS (reset provavel) n=' .. n ..
          ' COLL=' .. c .. ' CMAX=' .. string.format('%06x', prog:read_u32(CMAX)) .. '\n')
      LOG:close(); manager.machine:exit()
    end
  else
    fora0 = nil
  end
  if n >= NF then
    say(TAG .. ' FIM n=' .. n .. ' COLL=' .. prog:read_u32(COLL) ..
        ' CMAX=' .. string.format('%06x', prog:read_u32(CMAX)) ..
        ' lim_pool=0x701900 maxPLOW=' .. maxplow .. ' maior_coll=' .. maxcoll ..
        ' PREV=' .. prog:read_u8(PREV) .. '\n')
    if prog:read_u32(CMAX) >= 0x701900 then say(TAG .. ' >>> COLISAO CONFIRMADA <<<\n')
    else say(TAG .. ' >>> sem colisao: fila do jogo ficou abaixo do pool <<<\n') end
    LOG:close(); manager.machine:exit()
  end
end)
say(TAG .. ' inicio\n')
