-- V51: onde mora cada tilemap e quais codigos de grafico uma celula alcanga.
--
-- Estrategia: pinta 24 celulas (idx = row + col*8, que e o layout do SC3 de 32x32)
-- numa base candidata da gfxram, um quadro inteiro de snapshot por tentativa, e
-- desfaz em seguida.  A FORMA do mudanca na tela identifica a camada:
--   idx 0..23 em SC3 (32px, idx=row+col*8)  -> faixa de 12 celulas x 2 linhas
--   idx 0..23 em SC2 (16px, idx=row+col*16) -> duas colunas verticais
--   idx 0..23 em SC1 ( 8px, idx=row+col*32) -> uma coluna vertical de 8 px
-- Se nada mudar, aquela base nao he tilemap vivo.
--
-- Escreve por prog:write_u16 (handler cps1_gfxram_w -> mark_tile_dirty).
local TAG = os.getenv('V38_TAG') or 'v51map'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local SNAP = OUT .. TAG
local CHIP = os.getenv('V37_CHIP') or '/tmp/chip_v49a.bin'
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local scr = manager.machine.screens[':screen']
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end
end
local fh = io.open(CHIP, 'rb')
if not fh then say(TAG .. ' SEM CHIP\n'); os.exit(1) end
local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1 = in2.fields['Coin 1'], in2.fields['1 Player Start']

local VR = 0x900000
local BASES = { 0x4000, 0x8000, 0xc000, 0x10000, 0x14000, 0x18000, 0x1c000, 0x20000 }
local CODES = { 0x0002, 0x0100, 0x1000, 0x1c0d }
local ATTRS = { 0x0060, 0x0160 }
local PLANO = {}
for _, bs in ipairs(BASES) do
  for _, cd in ipairs(CODES) do
    for _, at in ipairs(ATTRS) do PLANO[#PLANO + 1] = { b = bs, c = cd, a = at } end
  end
end
say(TAG .. ' plano=' .. #PLANO .. ' (8 bases x 4 codigos x 2 attrs)\n')

local function pinta(p)
  for i = 0, 23 do prog:write_u16(VR + p.b + i * 4, p.c); prog:write_u16(VR + p.b + i * 4 + 2, p.a) end
end
local function limpa(p)
  for i = 0, 23 do prog:write_u16(VR + p.b + i * 4, 0); prog:write_u16(VR + p.b + i * 4 + 2, 0) end
end

local frame, tfight, n, fase = 0, nil, 0, 0
local atual, vivo = nil, {}
local function proxima()
  if atual then limpa(atual) end
  fase = fase + 1
  if fase > #PLANO then
    for _, p in ipairs(PLANO) do
      say(string.format('%s base=0x%05x code=%04x attr=%04x %s\n', TAG, p.b, p.c, p.a,
        vivo[p.b .. '/' .. p.c .. '/' .. p.a] and 'MUROU' or '--'))
    end
    say(TAG .. ' FIM\n'); LOG:close(); manager.machine:exit()
  end
  atual = PLANO[fase]
  pinta(atual)
end

emu.register_frame_done(function()
  frame = frame + 1
  if frame == 1100 then coin:set_value(1) end
  if frame == 1104 then coin:clear_value() end
  if frame == 1120 then coin:set_value(1) end
  if frame == 1124 then coin:clear_value() end
  if frame == 1160 then s1:set_value(1) end
  if frame == 1168 then s1:clear_value() end
  if frame == 1240 then in2.fields['2 Players Start']:set_value(1) end
  if frame == 1248 then in2.fields['2 Players Start']:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10) end
  if prog:read_u16(0xff8008) ~= 0x0a then return end
  if not tfight then
    tfight = frame
    prog:write_u8(0xff7f06, 0); prog:write_u8(0xff7f37, 0)
    say(TAG .. ' LUTA ' .. tfight .. '\n')
    scr:snapshot(SNAP .. '_ref.png')
    return
  end
  n = n + 1
  if n < 60 then return end
  if (n - 60) % 12 == 0 then proxima() end
  if (n - 60) % 12 == 6 then
    local n2 = string.format('%03d', fase)
    scr:snapshot(SNAP .. '_' .. n2 .. '.png')
    say(string.format('%s fase=%d base=0x%05x code=%04x attr=%04x shot=%s.png\n',
      TAG, fase, atual.b, atual.c, atual.a, n2))
  end
  if frame > 60000 then say(TAG .. ' TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say(TAG .. ' inicio\n')
