-- V51: despeja a gfxram (192 KB) em varios momentos para achar, off-line, as
-- bases das tilemaps pelas assinaturas de layout (stride 32/64/128 celulas).
-- Frames: d0 = inicio da luta; d1/d2 = depois de andar com P1 (camera anda);
-- d3 = com HUD ligado (a camada de objetos nao deve mexer na gfxram, mas a
-- paleta sim - queremos ver exatamente o que muda).
local TAG = os.getenv('V38_TAG') or 'v51dmp'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local CHIP = os.getenv('V37_CHIP') or '/tmp/chip_v49a.bin'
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
if not fh then say(TAG .. ' SEM CHIP\n'); os.exit(1) end
local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local fR = in0.fields['P1 Right']
say('campo right=' .. tostring(fR ~= nil) .. '\n')

local VR, NW = 0x900000, 98304
local function dump(nome)
  local f = io.open(OUT .. TAG .. '_' .. nome .. '.bin', 'wb')
  local b = {}
  for i = 0, NW - 1 do b[i + 1] = prog:read_u16(VR + i * 2) end
  for i = 1, NW do
    local v = b[i]
    f:write(string.char(math.floor(v / 256) % 256, v % 256))
  end
  f:close()
  say('dump ' .. nome .. ' palavras=' .. NW .. '\n')
end

local frame, tfight, n, etapa = 0, nil, 0, 0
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
  if prog:read_u16(0xff8008) ~= 0x0a then return end
  if not tfight then
    tfight = frame
    prog:write_u8(0xff7f06, 0); prog:write_u8(0xff7f37, 0)
    say(TAG .. ' LUTA ' .. tfight .. '\n')
    return
  end
  n = n + 1
  if n == 40 then
    dump('d0')
    local ok, err = pcall(function() manager.machine:save(OUT .. TAG .. '.state') end)
    say('save state ok=' .. tostring(ok) .. ' ' .. tostring(err) .. '\n')
  end
  if n == 60 then fR:set_value(1); say('anda pra frente\n') end
  if n == 180 then dump('d1') end
  if n == 300 then dump('d2'); fR:clear_value(); say('parou\n') end
  if n == 320 then
    prog:write_u8(0xff7f06, 1); prog:write_u8(0xff7f37, 1)
  end
  if n == 380 then dump('d3'); prog:write_u8(0xff7f06, 0); prog:write_u8(0xff7f37, 0) end
  if n == 420 then
    say(TAG .. ' FIM\n'); LOG:close(); manager.machine:exit()
  end
end)
say(TAG .. ' inicio\n')
