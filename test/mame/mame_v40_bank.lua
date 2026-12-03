-- Sonda V40-H (v81): O CURSOR DO JOGO ALTERNA DE BANCO?
-- cps2.cpp:1280-1281: 0x700000.. escreve em m_objram[bank^0] e 0x708000.. em
-- m_objram[bank^1]; 0x8040e0 bit 0 troca o bank.  Se o jogo alternar o banco a
-- cada quadro, o espelho que escrevemos nos DOIS bancos e necessario; se o
-- cursor do jogo (salvo pela ROM em 0xFF7FB4) ficar sempre no mesmo banco, o
-- espelho e metade do trabalho das caixas feito duas vezes a toa.
-- Le tambem 0xFF7FBA (PLOW) e 0xFF7F19 (PREV) para confirmar que desenho ocorre.
local TAG = os.getenv('V38_TAG') or 'v81'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local CHIP = os.getenv('V37_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end
end
local fh = io.open(CHIP, 'rb'); local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
local function b(a) return prog:read_u8(a) end
local function w(a) return prog:read_u16(a) end
local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local frame, tfight = 0, nil
local seen = {}
local n = 0
emu.register_frame_done(function()
  frame = frame + 1
  if frame == 1100 then in2.fields['Coin 1']:set_value(1) end
  if frame == 1104 then in2.fields['Coin 1']:clear_value() end
  if frame == 1120 then in2.fields['Coin 1']:set_value(1) end
  if frame == 1124 then in2.fields['Coin 1']:clear_value() end
  if frame == 1160 then in2.fields['1 Player Start']:set_value(1) end
  if frame == 1168 then in2.fields['1 Player Start']:clear_value() end
  if frame == 1240 then in2.fields['2 Players Start']:set_value(1) end
  if frame == 1248 then in2.fields['2 Players Start']:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10) end
  if w(0xff8008) == 0x0a and not tfight then
    tfight = frame
    say(TAG .. ' LUTA ' .. tfight .. '\n')
  end
  if not tfight then return end
  n = n + 1
  if n == 60 then
    prog:write_u8(0xff7f06, 1); prog:write_u8(0xff7f37, 1)   -- HUD + HITBOX
    say(TAG .. ' POKE hud=1 hit=1\n')
  end
  if n >= 60 and n <= 110 then
    local cur = prog:read_u32(0xff7fb4)
    local bit15 = math.floor(cur / 0x8000) % 2
    seen[bit15] = (seen[bit15] or 0) + 1
    say(string.format('%s q%d a1=%06X bit15=%d PREV=%d PLOW=%d tick=%d hud=%d hit=%d menu=%d\n',
        TAG, n, cur % 0x1000000, bit15, b(0xff7f19), w(0xff7fb8), b(0xff801c), b(0xff7f06), b(0xff7f37), b(0xff7f07)))
  end
  if n == 110 then
    local t = {}
    for k, v in pairs(seen) do t[#t + 1] = 'bit15=' .. k .. ' vezes=' .. v end
    say(TAG .. ' RESUMO ' .. table.concat(t, ' | ') .. '\n')
    LOG:close(); manager.machine:exit()
  end
  if frame > 20000 then say(TAG .. ' TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say(TAG .. ' inicio\n')
