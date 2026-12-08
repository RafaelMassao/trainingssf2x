-- V86: censo de RAM livre na janela BAIXA da pagina 0xFF7xxx (0xFF7000..0xFF7800).
-- O scan historico (mame_ram_free_scan.lua) cobriu 0xFF7800..0xFF7FFF e disse
-- "limpo". Falta saber de 0xFF7000..0xFF7800, onde o cache de poses das caixas
-- quer morar (~1,1 KB).  CENARIO: o mesmo do oraculo (moeda, 1P, 2P, personagens
-- forcados em Boxer, luta real com soco/chute/pulo), com HUD e HITBOX ligados --
-- assim painel, caixas e paleta ficam todos trabalhando durante a varredura.
-- O que aparecer alterado AQUI esta queimado para o cache.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local CHIP = os.getenv('V37_CHIP') or (ROOT .. 'delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10')
local OUT = ROOT .. 'reversal_impl/probe/ramscan_v86/'
local BASE = 0xff7000
local SIZE = 0x800
local CH = tonumber(os.getenv('V38_CHAR')) or 10
os.execute('mkdir -p ' .. OUT)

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
local d1, d2 = in0.fields['P1 Button 1'], in0.fields['P2 Button 1']
local up1 = in0.fields['P1 Up']
local p1r, p2l = in0.fields['P1 Right'], in0.fields['P2 Left']
local frame, releases = 0, {}
local function pulse(k, n) k:set_value(1); releases[#releases + 1] = { k = k, at = frame + (n or 4) } end
local function hold(k, v) if v then k:set_value(1) else k:clear_value() end end

local snap = {}
for i = 0, SIZE - 2, 2 do snap[i] = p:read_u16(BASE + i) end
local dirty = {}
for i = 0, SIZE - 2, 2 do dirty[i] = 0 end
local fight = nil

local function report(why)
  local blocks = {}
  for i = 0, SIZE - 2, 2 do
    local blk = math.floor(i / 128)
    blocks[blk] = blocks[blk] or { changed = 0 }
    if dirty[i] > 0 then blocks[blk].changed = blocks[blk].changed + 1 end
  end
  local f = assert(io.open(OUT .. 'scan.csv', 'w'))
  f:write('offset,changes\n')
  for i = 0, SIZE - 2, 2 do f:write(string.format('%06X,%d\n', BASE + i, dirty[i])) end
  f:close()
  print('RAMSCAN86 ' .. why .. ' chip=' .. CHIP)
  for blk = 0, SIZE // 128 - 1 do
    local b = blocks[blk] or { changed = 0 }
    print(string.format('RAMSCAN86 %06X..%06X alterados=%d', BASE + blk * 128, BASE + blk * 128 + 127, b.changed))
  end
  local free = {}
  for blk = 0, SIZE // 128 - 1 do
    if (blocks[blk] or { changed = 1 }).changed == 0 then free[#free + 1] = string.format('%06X', BASE + blk * 128) end
  end
  print('RAMSCAN86 blocos_128b_limpos: ' .. table.concat(free, ' '))
  print(string.format('RAMSCAN86 frames=%d luta_em=%s', frame, tostring(fight)))
  manager.machine:exit()
end

emu.register_frame_done(function()
  frame = frame + 1
  for i = #releases, 1, -1 do if frame >= releases[i].at then releases[i].k:clear_value(); table.remove(releases, i) end end
  if frame == 1100 or frame == 1120 then pulse(coin, 6) end
  if frame == 1160 then pulse(s1, 6) end
  if frame == 1240 then in2.fields['2 Players Start']:set_value(1) end
  if frame == 1248 then in2.fields['2 Players Start']:clear_value() end
  if frame == 1250 then p:write_direct_u8(0xff87df, CH); p:write_direct_u8(0xff8bdf, CH) end
  if not fight and w(0xff8008) == 0x0a then
    fight = frame; print('RAMSCAN86_FIGHT frame=' .. frame)
  end
  if fight then
    if frame % 15 == 0 then p:write_direct_u8(0xff7f06, 1); p:write_direct_u8(0xff7f37, 1) end
    local rel = frame - fight
    if rel < 900 then
      local dx = math.abs(w(0xff8854) - w(0xff8454))
      if dx > 30 then hold(p1r, true) else hold(p1r, false); if frame % 16 == 0 then pulse(d1, 3) end end
      if frame % 40 == 0 then pulse(d2, 3) end
      if frame % 130 == 0 then pulse(up1, 5) end
    else
      hold(p1r, false)
      if frame % 200 == 0 then pulse(d1, 3); pulse(d2, 3) end
    end
    if rel > 1400 then report('luta completa') end
  end
  if frame % 8 == 0 then
    for i = 0, SIZE - 2, 2 do
      local v = p:read_u16(BASE + i)
      if v ~= snap[i] then dirty[i] = dirty[i] + 1; snap[i] = v end
    end
  end
  if frame > 9000 then report('limite de frames') end
end)
