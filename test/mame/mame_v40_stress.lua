-- V40n: cauda do SINTOMA 3 do usuario ("com HUD desligado e HITBOX ligada,
-- chega uma hora que ao bater no dummy o jogo reseta").  O cinto de reproducao
-- nao achou porque nunca trocou de round.  Aqui, alem de bater no dummy:
--   * alterna HUD_ON / HIT_ON a cada 30 quadros (e o caminho do menu);
--   * segura START 90 quadros de tempos em tempos (abre o menu de verdade)
--     e solta (fecha), que e como o usuario liga/desliga as opcoes;
--   * zera o relogio do round (0xFF8FE7) para forcar TIME OVER e round novo,
--     o caminho que reescreve a fila inteira;
--   * observa vida: TICK 0xFF801C andando, estado 0xFF8008 == 0x000A, e
--     conta quantas vezes caiu fora da luta (reset de verdade).
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local TAG = os.getenv('V38_TAG') or 'st'
local CHIP = os.getenv('V37_CHIP') or '/tmp/chip_t1.bin'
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
local F0, F2 = ports[':IN0'].fields, ports[':IN2'].fields
local HUD_ON, HIT_ON, MENU_OPEN = 0xff7f06, 0xff7f37, 0xff7f07
local TICK, STATE, CLOCK = 0xff801c, 0xff8008, 0xff8fe7
local frame, tfight, n = 0, nil, 0
local lasttick, stuck, maxstuck, fora, rounds, clockset = -1, 0, 0, 0, 0, 0
local inmenu = false
local function flag(x) return prog:read_u8(x) end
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
    prog:write_u8(HUD_ON, 1); prog:write_u8(HIT_ON, 1)
    say(TAG .. ' LUTA ' .. tfight .. '\n')
  end
  if not tfight then return end
  n = n + 1
  local t = prog:read_u32(TICK)
  if t == lasttick then stuck = stuck + 1; maxstuck = math.max(maxstuck, stuck) else stuck = 0 end
  lasttick = t
  if prog:read_u16(STATE) ~= 0x0a then
    fora = fora + 1
    if fora % 30 == 1 then say(TAG .. ' FORA-LUTA n=' .. n .. ' estado=' .. string.format('%04x', prog:read_u16(STATE)) .. ' tick=' .. tostring(t) .. '\n') end
  end
  -- alternancia de flags: e exatamente o que o menu faz ao ligar/desligar
  if n % 30 == 0 then
    local h = flag(HUD_ON); local i = flag(HIT_ON)
    if h == 1 and i == 1 then prog:write_u8(HUD_ON, 0)
    elseif h == 0 and i == 1 then prog:write_u8(HIT_ON, 0)
    elseif h == 0 and i == 0 then prog:write_u8(HUD_ON, 1)
    else prog:write_u8(HIT_ON, 1) end
  end
  -- menu aberto de verdade: segura start 90 quadros, solta
  if n % 400 == 100 then F2['1 Player Start']:set_value(1); inmenu = true end
  if n % 400 == 190 then F2['1 Player Start']:clear_value(); inmenu = false end
  -- soco forte no dummy quase o tempo todo
  if n % 20 == 0 then F0['P1 Button 3']:set_value(1) end
  if n % 20 == 3 then F0['P1 Button 3']:clear_value() end
  -- forca TIME OVER: relagio do round em 1 (escreve no byte baixo)
  if n % 600 == 300 then prog:write_u8(CLOCK, 1); clockset = clockset + 1 end
  if n % 600 == 360 then say(TAG .. ' n=' .. n .. ' tick=' .. tostring(t) .. ' estado=' .. string.format('%04x', prog:read_u16(STATE)) .. ' HUD=' .. flag(HUD_ON) .. ' HIT=' .. flag(HIT_ON) .. ' MENU=' .. flag(MENU_OPEN) .. ' PREV=' .. flag(0xff7f19) .. ' PLOW=' .. prog:read_u16(0xff7fb8) .. ' fora=' .. fora .. '\n') end
  if n >= 4000 then
    say(TAG .. ' FIM n=' .. n .. ' maxstuck=' .. maxstuck .. ' fora=' .. fora ..
        ' timeovers=' .. clockset .. ' tick=' .. tostring(lasttick) ..
        ' estado=' .. string.format('%04x', prog:read_u16(STATE)) .. '\n')
    if maxstuck >= 30 then say(TAG .. ' >>> TRAVOU <<<\n') else say(TAG .. ' >>> VIVO <<<\n') end
    LOG:close(); manager.machine:exit()
  end
end)
say(TAG .. ' inicio\n')
