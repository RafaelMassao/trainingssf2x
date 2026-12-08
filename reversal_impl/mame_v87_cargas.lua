-- V87: onde moram as "cargas" de cada lutador?
-- Cenario: moeda, 2P, personagem forcado (V38_CHAR), luta real.  Depois da
-- luta abrir: 60q parado, 180q SEGURANDO TRAS (carga), 60q solto, 120q
-- apertando soco.  Ao final imprime, para cada byte do ator na faixa
-- 0xC0..0x17F (relativo a 0xFF8400), quantas vezes ele mudou em cada etapa.
-- Um byte de carga de personagem que funciona para todos aparece como
-- "sobe durante o SEGURA" e "zera no SOLTAR".
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local CHIP = os.getenv('V37_CHIP') or (ROOT .. 'delivery/v86_rom10_caixas/ssf2xjdi_training.10')
local CH = tonumber(os.getenv('V38_CHAR')) or 10
local TAG = os.getenv('V87_TAG') or ('char' .. CH)
local OUT = ROOT .. 'reversal_impl/qa/v87/'
os.execute('mkdir -p ' .. OUT)
local LOG = assert(io.open(OUT .. 'cargas_' .. TAG .. '.log', 'w'))
local function say(s) LOG:write(s); LOG:flush(); print(s) end

local cpu = manager.machine.devices[':maincpu']
local p, o = cpu.spaces['program'], cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if o then o:write_direct_u16(a, v) end end
local raw = assert(io.open(CHIP, 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
local function b(a) return p:read_u8(a) end
local function w(a) return p:read_u16(a) end

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local left = in0.fields['P1 Left']
local btn = in0.fields['P1 Button 1']
local frame, fight, rel, stage = 0, nil, 0, 0
local LO, HI = 0xc0, 0x17f
local base = 0xff8400
local snap, changed = {}, {}
for a = LO, HI do snap[a] = b(base + a); changed[a] = 0 end
local series = {}

emu.register_frame_done(function()
  frame = frame + 1
  if frame == 1100 then coin:set_value(1) end
  if frame == 1104 then coin:clear_value() end
  if frame == 1230 then s1:set_value(1) end
  if frame == 1236 then s1:clear_value() end
  if frame == 1240 then s2:set_value(1) end
  if frame == 1248 then s2:clear_value() end
  if frame == 1250 then p:write_direct_u8(0xff87df, CH); p:write_direct_u8(0xff8bdf, CH) end
  if not fight and w(0xff8008) == 0x0a then
    fight = frame; say('LUTA ' .. fight .. ' char=' .. CH)
    for a = LO, HI do snap[a] = b(base + a); changed[a] = 0 end
  end
  if not fight then return end
  rel = frame - fight
  if rel < 60 then stage = 0; left:clear_value()
  elseif rel < 240 then stage = 1; left:set_value(1)
  elseif rel < 300 then stage = 2; left:clear_value()
  elseif rel < 420 then stage = 3; left:clear_value(); if frame % 12 == 0 then btn:set_value(1) end
      if frame % 12 == 3 then btn:clear_value() end
  else stage = 4 end
  for a = LO, HI do
    local v = b(base + a)
    if v ~= snap[a] then changed[a] = changed[a] + 1; snap[a] = v end
  end
  if rel % 4 == 0 then
    series[#series + 1] = string.format('%d %d %d %02x %02x %02x %02x %02x %02x %02x',
      rel, stage, w(0xff8454), b(base + 0xce), b(base + 0xd6), b(base + 0x10e),
      b(base + 0x122), b(base + 0x124), b(base + 0x12b), b(base + 0x5f))
  end
  if rel > 430 then
    say('SERIE rel stg x ce d6 10e 122 124 12b 5f')
    for _, l in ipairs(series) do say('S ' .. l) end
    local o = {}
    for a = LO, HI do if changed[a] > 0 then o[#o + 1] = string.format('+%02X:%d', a, changed[a]) end end
    say('MUDARAM ' .. table.concat(o, ' '))
    say('FIM ' .. TAG)
    LOG:close()
    manager.machine:exit()
  end
end)
