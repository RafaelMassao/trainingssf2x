-- V40q: reproduzir o ESCURECIMENTO PROGRESSIVO que o Massao viu com o HUD ligado
-- (e HITBOX desligada).  Cenario: luta 2 jogadores, HUD_ON=1, HIT_ON=0,
-- socos periodicos, sem menu.  Fotografia a cada 120 quadros e medida depois:
-- brilho medio do quadro inteiro e da faixa do cenario (fora do painel).
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local TAG = os.getenv('V38_TAG') or 'dk'
local CHIP = os.getenv('V37_CHIP') or '/tmp/chip_p1.bin'
local CAM = OUT .. TAG
os.execute('mkdir -p ' .. CAM)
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
local F0, F2 = ports[':IN0'].fields, ports[':IN2'].fields
local HUD_ON, HIT_ON, MENU_OPEN, STATE = 0xff7f06, 0xff7f37, 0xff7f07, 0xff8008
local frame, tfight, n = 0, nil, 0
-- amostra da area que NAO e nosso painel: faixa central-direita do cenario
local SAMPLE = { 0xff8100, 0xff8110, 0xff8120, 0xff8130, 0xff8140, 0xff8150, 0xff8160, 0xff8170 }
emu.register_frame_done(function()
  frame = frame + 1
  if frame == 1100 then F2['Coin 1']:set_value(1) end
  if frame == 1104 then F2['Coin 1']:clear_value() end
  if frame == 1160 then F2['1 Player Start']:set_value(1) end
  if frame == 1168 then F2['1 Player Start']:clear_value() end
  if frame == 1240 then F2['2 Players Start']:set_value(1) end
  if frame == 1248 then F2['2 Players Start']:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10) end
  if prog:read_u16(STATE) == 0x0a and not tfight then
    tfight = frame
    prog:write_u8(HUD_ON, 1); prog:write_u8(HIT_ON, 0)
    local s = {}
    for _, a in ipairs(SAMPLE) do s[#s + 1] = string.format('%04x', prog:read_u16(a)) end
    say(TAG .. ' LUTA ' .. tfight .. ' SHA[' .. table.concat(s, ' ') .. ']\n')
  end
  if not tfight then return end
  n = n + 1
  if n % 22 == 0 then F0['P1 Strong Punch']:set_value(1) end
  if n % 22 == 4 then F0['P1 Strong Punch']:clear_value() end
  if n % 61 == 0 then F0['P1 Medium Kick']:set_value(1) end
  if n % 61 == 5 then F0['P1 Medium Kick']:clear_value() end
  if n % 120 == 0 then
    scr:snapshot(CAM .. '/d' .. string.format('%04d', n) .. '.png')
  end
  if n % 300 == 0 then
    local s = {}
    for _, a in ipairs(SAMPLE) do s[#s + 1] = string.format('%04x', prog:read_u16(a)) end
    say(TAG .. ' n=' .. n .. ' SHA[' .. table.concat(s, ' ') .. '] estado=' ..
        string.format('%04x', prog:read_u16(STATE)) .. ' HUD=' .. prog:read_u8(HUD_ON) .. '\n')
  end
  if n >= 2400 then
    say(TAG .. ' FIM n=' .. n .. ' estado=' .. string.format('%04x', prog:read_u16(STATE)) .. '\n')
    LOG:close(); manager.machine:exit()
  end
end)
say(TAG .. ' inicio\n')
