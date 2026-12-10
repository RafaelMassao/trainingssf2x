-- V50/V51: qual camada de scroll esta VIVA e ONDE mora o tilemap dela na VRAM?
--
-- A sonda mame_v50_vram.lua provou que a VRAM (0x900000..0x92ffff) e quase toda
-- estavel durante a luta: 1224 de 98304 palavras mudaram em 600 quadros.  Entao o
-- painel PODE viver num tilemap: pintamos uma vez, o jogo nao apaga.
--
-- Falta saber: para onde escreve cada camada.  Este script varre candidatos de
-- base (passo de 512 palavras) e, a cada 24 quadros, poke UMA celula dessa base
-- com um codigo de azulejo diferente por candidato.  Depois compara a tela com a
-- do quadro anterior: se mexeu, aquele candidato e uma camada viva e o log diz em
-- que pixel da tela ele apareceu (linha/coluna de celula = posicao na tela).
--
-- Escrevo via prog:write_u16 (NAO direct) de proposito: e o handler
-- cps1_gfxram_w que da mark_tile_dirty na tilemap; sem isso nada aparece.
local TAG = os.getenv('V38_TAG') or 'v50scan'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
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
if not fh then say(TAG .. ' SEM CHIP ' .. CHIP .. '\n'); os.exit(1) end
local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
say(TAG .. ' chip ' .. CHIP .. '\n')

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1 = in2.fields['Coin 1'], in2.fields['1 Player Start']

local VR = 0x900000
local STEP = 512                 -- palavras = 1 KB por candidato
local CAND = {}
for w = 0x0000, 0x2F000, STEP do CAND[#CAND + 1] = w end
say(TAG .. ' candidatos=' .. #CAND .. ' (base +0x0000..+0x2f000, passo 0x'
  .. string.format('%x', STEP) .. ')\n')

local function pixels()
  local p = scr:pixels()
  local h, wd = #p, #p[1]
  local s, minx, miny, maxx, maxy = 0, 9999, 9999, -1, -1
  for y = 0, h - 1 do
    local row = p[y + 1]
    for x = 0, wd - 1 do
      local v = row[x + 1]
      if v ~= 0 then
        s = s + v
        if x < minx then minx = x end
        if y < miny then miny = y end
        if x > maxx then maxx = x end
        if y > maxy then maxy = y end
      end
    end
  end
  return s, minx, miny, maxx, maxy
end

local frame, tfight, n, phase = 0, nil, 0, 0
local before = nil
local lastpoke = nil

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
    return
  end
  n = n + 1
  if n < 40 then return end
  if n % 24 == 1 then
    phase = phase + 1
    if phase > #CAND then
      say(TAG .. ' FIM\n'); LOG:close(); manager.machine:exit()
    end
    -- desfaz o poke do candidato anterior (celula volta a zero)
    if lastpoke then
      prog:write_u16(VR + lastpoke, 0); prog:write_u16(VR + lastpoke + 2, 0)
    end
    local base = CAND[phase]
    -- celula (col=2,row=2): para SC1 (8px, 64 col x 64 row, col-major por 32)
    --   idx = row + (col<<5); para SC2 idx = row + (col<<4); SC3 idx = row + (col<<3)
    -- escrevemos nos tres indices possiveis na mesma base: um deles acerta.
    local code = 0x100 + phase
    local attr = 0x0060
    for _, idx in ipairs({ 2 + (2 << 5), 2 + (2 << 4), 2 + (2 << 3) }) do
      prog:write_u16(VR + base + idx * 2, code)
      prog:write_u16(VR + base + idx * 2 + 2, attr)
    end
    lastpoke = base + (2 + (2 << 5)) * 2
    before = nil
    return
  end
  if n % 24 == 6 then
    local s, x0, y0, x1, y1 = pixels()
    if not before then before = s; beforebox = { x0, y0, x1, y1 }; return end
    if s ~= before then
      say(string.format('%s VIVO fase=%d base=0x%05x soma=%d box=%d,%d..%d,%d\n',
        TAG, phase, CAND[phase], s - before, x0, y0, x1, y1))
    end
    before = s
  end
  if frame > 60000 then say(TAG .. ' TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say(TAG .. ' inicio\n')
