-- Sonda V40f: rajada de PNGs com inputs FIXOS (deterministicos) para provar que
-- o CARIMBO desenha exatamente igual ao caminho cheio.  Roda a mesma rifa com
-- chip sem carimbo e com chip de carimbo e compara-se pixel a pixel.
local TAG = os.getenv('V38_TAG') or 'stamptest'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local CAM = os.getenv('V38_CAM') or (OUT .. TAG)
local CHIP = os.getenv('V37_CHIP') or '/tmp/chip_s1.bin'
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
say(TAG .. ' chip ' .. CHIP .. ' ' .. #raw .. 'B\n')
local scr = manager.machine.screens[':screen']
local function b(a) return prog:read_u8(a) end
local function w(a) return prog:read_u16(a) end
local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local F = in0.fields
local HUD_ON, HIT_ON = 0xff7f06, 0xff7f37
local NOST = tonumber(os.getenv('V38_NOST') or '0')  -- 1 = desliga o carimbo
local HUDV = tonumber(os.getenv('V38_HUD') or '1')
local STEP = tonumber(os.getenv('V38_STEP') or '2')
local NEND = tonumber(os.getenv('V38_END') or '170')

-- roteiro fixo: {quadro_na_luta, botao, quadros_pressionado}
local SCRIPT = {
  { 70,  'P1 Medium Punch', 4 },
  { 84,  'P1 Up',           5 },   -- pulo
  { 96,  'P1 Weak Kick',    4 },
  { 112, 'P1 Down',         6 },   -- agachado
  { 124, 'P1 Medium Punch', 4 },
  { 136, 'P1 Right',        8 },   -- anda para frente
  { 150, 'P1 Strong Punch', 5 },
  { 162, 'P1 Up',           5 },
}
local frame, tfight, n = 0, nil, 0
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
    prog:write_u8(HUD_ON, HUDV); prog:write_u8(HIT_ON, 1); prog:write_u8(0xff7f3e, NOST)
  end
  if not tfight then return end
  n = n + 1
  if n == 60 or n == 90 or n == 120 or n == 150 then
    prog:write_u8(HUD_ON, HUDV); prog:write_u8(HIT_ON, 1); prog:write_u8(0xff7f3e, NOST)
  end
  for _, e in ipairs(SCRIPT) do
    local at, btn, dur = e[1], e[2], e[3]
    local f = F[btn]
    if f then
      if n == at then f:set_value(1) end
      if n == at + dur then f:clear_value() end
    end
  end
  if n >= 62 and n <= NEND and n % STEP == 0 then
    scr:snapshot(string.format('%s/s%03d.png', CAM, n))
  end
  if n % 40 == 0 then
    say(string.format('%s n=%d PREV=%d PLOW=%d hit=%d hud=%d CAR=%d/%d\n', TAG, n, b(0xff7f19), w(0xff8210) or 0, w(0xff8212) or 0,
        w(0xff7fb8), b(HIT_ON), b(HUD_ON)))
  end
  if n > NEND then
    say(TAG .. ' FIM n=' .. n .. '\n'); LOG:close(); manager.machine:exit()
  end
end)
say(TAG .. ' inicio\n')
local ks = {}
for k in pairs(F) do ks[#ks+1] = k end
table.sort(ks)
say(TAG .. ' campos IN0: ' .. table.concat(ks, '|') .. '\n')
