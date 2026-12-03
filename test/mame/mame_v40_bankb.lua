-- Sonda V40-I: o banco B (janela 0x708000) chega a ser EXIBIDO em algum quadro?
-- Roda com um chip MIR=1, em que os azulejos das caixas vao SOMENTE para o banco
-- B.  Se em nenhum dos 100 PNG aparecer pixel das nossas canetas, o banco B nao
-- aparece nunca e todo espelho (painel, banner, trim) pode ser cortado.
local TAG = os.getenv('V38_TAG') or 'v86'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local CAM = os.getenv('V38_CAM') or (OUT .. TAG)
local CHIP = os.getenv('V37_CHIP') or '/tmp/chip_mir1.bin'
os.execute('mkdir -p ' .. CAM)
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
local scr = manager.machine.screens[':screen']
local function b(a) return prog:read_u8(a) end
local function w(a) return prog:read_u16(a) end
local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local HUD_ON, HIT_ON = 0xff7f06, 0xff7f37
local STEP = tonumber(os.getenv('V38_STEP') or '5')
local NSHOT = tonumber(os.getenv('V38_NSHOT') or '100')
local HUDV = tonumber(os.getenv('V38_HUD') or '0')
local frame, tfight, n, shots = 0, nil, 0, 0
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
    tfight = frame; say(TAG .. ' LUTA ' .. tfight .. '\n')
    prog:write_u8(HUD_ON, HUDV); prog:write_u8(HIT_ON, 1)
  end
  if not tfight then return end
  n = n + 1
  if n == 60 or n == 160 or n == 260 then
    prog:write_u8(HUD_ON, HUDV); prog:write_u8(HIT_ON, 1)
  end
  if n % STEP == 0 and shots < NSHOT then
    shots = shots + 1
    scr:snapshot(string.format('%s/b%03d.png', CAM, shots))
  end
  if n % 50 == 0 then
    say(string.format('%s n=%d PREV=%d PLOW=%d hit=%d\n', TAG, n, b(0xff7f19), w(0xff7fb8), b(HIT_ON)))
  end
  if shots >= NSHOT then say(TAG .. ' FIM shots=' .. shots .. '\n'); LOG:close(); manager.machine:exit() end
  if frame > 30000 then say(TAG .. ' TIMEOUT shots=' .. shots .. '\n'); LOG:close(); manager.machine:exit() end
end)
say(TAG .. ' inicio ' .. CHIP .. '\n')
