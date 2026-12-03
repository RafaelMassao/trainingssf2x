-- V40o: reproduzir o SINTOMA 3 do Massao do jeito do video dele: 1 jogador
-- contra a CPU (adversario ativo, com projeteis e super), HUD desligado e
-- HITBOX ligada, P1 Boxer fazendo carga+super, headbutt, dash, agarrao e pulo.
-- Detecta a saida da luta (reset) e le a migalha de pao (0xFF7FE8) para dizer
-- em que ponto do NOSSO codigo o quadro estava quando o 68000 caiu.
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local TAG = os.getenv('V38_TAG') or 'cf'
local CHIP = os.getenv('V37_CHIP') or '/tmp/chip_q4.bin'
local NF = tonumber(os.getenv('V38_N')) or 6000
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local scr = manager.machine.screens[':screen']
local function poke16(a, v)
  prog:write_direct_u16(a, v); if opcodes then opcodes:write_direct_u16(a, v) end
end
local fh = io.open(CHIP, 'rb'); local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
say(TAG .. ' chip ' .. CHIP .. '\n')
local ports = manager.machine.ioport.ports
local F0 = ports[':IN0'].fields
local F2 = ports[':IN2'].fields
local HUD_ON, HIT_ON, MENU_OPEN, STATE, TICK = 0xff7f06, 0xff7f37, 0xff7f07, 0xff8008, 0xff801c
local BREAD, COLL, CMAX, PLOW = 0xff7fe8, 0xff7fe0, 0xff7fe4, 0xff7fb8
local function press(names, on)
  for _, n in ipairs(names) do
    local x = F0[n]
    if x then if on then x:set_value(1) else x:clear_value() end end
  end
end
local S3 = { 'P1 Weak Punch', 'P1 Medium Punch', 'P1 Strong Punch' }
local K3 = { 'P1 Weak Kick', 'P1 Medium Kick', 'P1 Strong Kick' }
local frame, tfight, n = 0, nil, 0
local fora0, lasttick, stuck, shots = nil, -1, 0, 0
local bread_seen = {}
emu.register_frame_done(function()
  frame = frame + 1
  if frame == 1100 then F2['Coin 1']:set_value(1) end
  if frame == 1104 then F2['Coin 1']:clear_value() end
  if frame == 1160 then F2['1 Player Start']:set_value(1) end
  if frame == 1168 then F2['1 Player Start']:clear_value() end
  if frame == 1180 then prog:write_u8(0xff87df, 10) end
  if prog:read_u16(STATE) == 0x0a and not tfight then
    tfight = frame
    prog:write_u8(HUD_ON, 0); prog:write_u8(HIT_ON, 1)
    prog:write_u32(COLL, 0); prog:write_u32(CMAX, 0)
    say(TAG .. ' LUTA ' .. tfight .. ' HUD=0 HIT=1 (1P vs CPU)\n')
  end
  if not tfight then return end
  n = n + 1
  local b = prog:read_u8(BREAD)
  if b ~= 9 then bread_seen[b] = (bread_seen[b] or 0) + 1 end
  -- relógio do 68000: se parar, é trava (não reset)
  local t = prog:read_u32(TICK)
  if t == lasttick then stuck = stuck + 1 else stuck = 0 end
  lasttick = t
  local m = n % 150
  if m == 1 then press({ 'P1 Left' }, true) end
  if m == 50 then press({ 'P1 Left' }, false); press(S3, true) end
  if m == 54 then press(S3, false) end
  if m == 62 then press({ 'P1 Down' }, true) end
  if m == 70 then press({ 'P1 Down' }, false); press({ 'P1 Strong Punch' }, true) end
  if m == 74 then press({ 'P1 Strong Punch' }, false) end
  if m == 80 then press({ 'P1 Right' }, true) end
  if m == 86 then press({ 'P1 Medium Punch' }, true) end
  if m == 90 then press({ 'P1 Medium Punch' }, false); press({ 'P1 Right' }, false) end
  if m == 100 then press({ 'P1 Up' }, true) end
  if m == 103 then press({ 'P1 Up' }, false); press(K3, true) end
  if m == 107 then press(K3, false) end
  if m == 118 then press({ 'P1 Strong Punch' }, true); press({ 'P1 Strong Kick' }, true) end
  if m == 122 then press({ 'P1 Strong Punch' }, false); press({ 'P1 Strong Kick' }, false) end
  if n % 250 == 0 and shots < 14 then
    shots = shots + 1
    scr:snapshot(OUT .. TAG .. '_' .. string.format('%04d', n) .. '.png')
  end
  if n % 200 == 0 then
    say(string.format('%s n=%d BREAD=%d PLOW=%d estado=%04x stuck=%d SMIN=%06x SUSE=%d folga=%d\n',
        TAG, n, b, prog:read_u16(PLOW),
        prog:read_u16(STATE), stuck, prog:read_u32(SMIN), prog:read_u32(SUSE),
        prog:read_u32(SUSE) - (SSTK - SBOT)))
  end
  if prog:read_u16(STATE) ~= 0x0a then
    if not fora0 then
      fora0 = n
      say(TAG .. ' SAIU DA LUTA n=' .. n .. ' BREAD=' .. b ..
          ' estado=' .. string.format('%04x', prog:read_u16(STATE)) .. '\n')
    end
    if n - fora0 > 100 then
      say(TAG .. ' >>> RESET/COLLAPSO: ficou fora da luta por 100 quadros n=' .. n ..
          ' BREAD_ao_sair=' .. prog:read_u8(BREAD) ..
          ' BREAD_agora=' .. b .. ' TICK=' .. tostring(prog:read_u32(TICK)) .. '\n')
      LOG:close(); manager.machine:exit()
    end
  else
    if fora0 then
      say(TAG .. ' VOLTOU A LUTA n=' .. n .. ' (esteve fora ' .. (n - fora0) .. ' quadros)\n')
      fora0 = nil
    end
  end
  if stuck > 90 then
    say(TAG .. ' >>> TRAVOU n=' .. n .. ' BREAD=' .. b .. '\n')
    LOG:close(); manager.machine:exit()
  end
  if n >= NF then
    say(TAG .. ' FIM n=' .. n .. ' BREAD=' .. b .. ' COLL=' .. prog:read_u32(COLL) ..
        ' CMAX=' .. string.format('%06x', prog:read_u32(CMAX)) .. ' estado=' ..
        string.format('%04x', prog:read_u16(STATE)) .. '\n')
    local ks = {}
    for k, v in pairs(bread_seen) do ks[#ks + 1] = k .. ':' .. v end
    table.sort(ks)
    say(TAG .. ' migalhas fora do normal (esperado so 9): ' .. table.concat(ks, ' ') .. '\n')
    LOG:close(); manager.machine:exit()
  end
end)
say(TAG .. ' inicio\n')
local SMIN, SUSE, SSTK, SBOT = 0xff7ff0, 0xff7ff4, 0xff7ef0, 0xff7c00
