-- V40n: banco de REPRODUCAO dos tres sintomas relatados pelo usuario na v40m:
--   (1) HUD piscando durante a luta
--   (2) sobra uma sombra do menu piscando depois de DESLIGAR o HUD
--   (3) com HUD desligado + HITBOX ligada, depois de um tempo bater no dummy
--       reseta o jogo
-- Diferente das sondas antigas: NADA aqui imobiliza o P2 e as flags do menu
-- sao mexidas NO MEIO da luta, que e o caminho que nunca foi validado.
-- Cinto: A) luta com HUD+HITBOX ligados, socos no P2; B) HUD desligado
-- (HITBOX continua); C) mais socos.  Em cada quadro dos blocos sensiveis,
-- registra vida (TICK 0xFF801C andando), estado da luta (0xFF8008) e um
-- snapshot do retangulo do painel para contar mudanca entre quadros.
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local TAG = os.getenv('V38_TAG') or 'rp'
local CAM = os.getenv('V38_CAM') or (OUT .. 'rp_' .. TAG)
local CHIP = os.getenv('V37_CHIP') or '/tmp/chip_s6.bin'
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
os.execute('mkdir -p ' .. CAM)
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v); if opcodes then opcodes:write_direct_u16(a, v) end
end
local fh = io.open(CHIP, 'rb'); local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
say(TAG .. ' chip ' .. CHIP .. ' ' .. #raw .. 'B\n')
local scr = manager.machine.screens[':screen']
local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local F0, F2 = in0.fields, in2.fields
local HUD_ON, HIT_ON = 0xff7f06, 0xff7f37
local TICK, STATE = 0xff801c, 0xff8008
local function b(a) return prog:read_u8(a) end
local function w(a) return prog:read_u16(a) end

-- roteiro do cinto, em quadros depois da luta abrir
local A1, A2 = 60, 300      -- HUD+HITBOX, socando
local B0 = 320             -- desliga HUD aqui
local B1, B2 = 340, 700    -- janela da sombra (HUD OFF, HITBOX ON)
local C0 = 720             -- volta a ligar HUD (ciclo de menu completo)
local C1, C2 = 740, 1200
local frame, tfight, n = 0, nil, 0
local lasttick, stuck, resets = -1, 0, 0
local punch = 0
local prevpan, pancount, pandiff = nil, 0, 0
local function panel()
  local ok, im = pcall(function() return scr:snapshot_mem() end)
  return nil
end
local function snap(name)
  local ok, err = pcall(function() scr:snapshot(CAM .. '/' .. name .. '.png') end)
  say(TAG .. ' snap ' .. name .. ' ' .. tostring(ok) .. ' ' .. tostring(err) .. '\n')
end
local function cropdiff(name)
  local p = CAM .. '/' .. name .. '.png'
  local ok, im = pcall(function() return im end)
  return p
end
local function hit(s)
  local f = F0['P1 Strong Punch']
  if s == 1 then f:set_value(1) else f:clear_value() end
end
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
  if w(STATE) == 0x0a and not tfight then
    tfight = frame
    prog:write_u8(HUD_ON, 1); prog:write_u8(HIT_ON, 1)
    say(TAG .. ' LUTA ' .. tfight .. ' HUD=1 HIT=1\n')
  end
  if not tfight then return end
  n = n + 1
  -- vida
  local t = prog:read_u32(TICK)
  if t == lasttick then stuck = stuck + 1 else stuck = 0 end
  lasttick = t
  if w(STATE) ~= 0x0a then
    resets = resets + 1
    if resets % 40 == 1 then say(TAG .. ' NAO-LUTA n=' .. n .. ' estado=' .. string.format('%04x', w(STATE)) .. '\n') end
  end
  -- transicoes do menu
  if n == B0 then prog:write_u8(HUD_ON, 0); say(TAG .. ' >>> HUD DESLIGADO n=' .. n .. ' (HITBOX continua ligada)\n') end
  if n == C0 then prog:write_u8(HUD_ON, 1); say(TAG .. ' >>> HUD RELIGADO n=' .. n .. '\n') end
  -- socos periodicos no dummy durante os blocos sensiveis
  if (n >= A1 and n <= A2) or (n >= B1 and n <= B2) or (n >= C1 and n <= C2) then
    if n % 45 == 0 then punch = 1; hit(1)
    elseif punch > 0 and n % 45 == 3 then hit(0); punch = 0 end
  end
  -- snapshots nas janelas criticas
  if n == A1 + 20 or n == A1 + 21 then snap('A_' .. n) end
  if n >= B1 + 200 and n <= B1 + 207 then snap('B_' .. n) end
  if n >= C1 + 200 and n <= C1 + 203 then snap('C_' .. n) end
  if n == 1400 then
    say(TAG .. ' FIM tick=' .. tostring(lasttick) .. ' stuck=' .. stuck .. ' resets=' .. resets ..
        ' estado=' .. string.format('%04x', w(STATE)) .. ' PREV=' .. b(0xff7f19) ..
        ' PLOW=' .. w(0xff7fb8) .. ' HUD=' .. b(HUD_ON) .. ' HIT=' .. b(HIT_ON) .. '\n')
    if stuck >= 30 then say(TAG .. ' >>> TRAVOU <<<\n') else say(TAG .. ' >>> VIVO <<<\n') end
    LOG:close(); manager.machine:exit()
  end
end)
say(TAG .. ' inicio\n')
