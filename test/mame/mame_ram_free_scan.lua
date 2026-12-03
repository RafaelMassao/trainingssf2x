-- Varredura de RAM livre: roda o jogo de verdade (base V9S, ROM3 original) e
-- registra quais bytes de cada janela de 128 bytes mudam em algum momento.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local CHIP = ROOT .. 'delivery/avalaunch_v9_shadow_UNTESTED/ssf2xjdi_training.10'
local OUT = ROOT .. 'reversal_impl/probe/ramscan/'
local BASE = 0xff7800
local SIZE = 0x800          -- 0xFF7800..0xFF7FFF
local STEP = 8

local cpu = manager.machine.devices[':maincpu']
local p, o = cpu.spaces['program'], cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if o then o:write_direct_u16(a, v) end end
local raw = assert(io.open(CHIP, 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local d1, d2 = in0.fields['P1 Button 1'], in0.fields['P2 Button 1']
local p1r, p2l = in0.fields['P1 Right'], in0.fields['P2 Left']
local frame, releases = 0, {}
local function pulse(k, n) k:set_value(1); releases[#releases + 1] = { k = k, at = frame + (n or 4) } end
local function hold(k, v) if v then k:set_value(1) else k:clear_value() end end

local snap = {}
for i = 0, SIZE - 2, 2 do snap[i] = p:read_u16(BASE + i) end
local dirty = {}
for i = 0, SIZE - 2, 2 do dirty[i] = 0 end
local seen_global, seen_states = {}, {}
local glist = {}
local fight = nil

local function report(why)
  local blocks = {}
  for i = 0, SIZE - 2, 2 do
    local blk = math.floor(i / 128)
    blocks[blk] = blocks[blk] or { changed = 0, ever = 0 }
    if dirty[i] > 0 then blocks[blk].changed = blocks[blk].changed + 1 end
  end
  local f = assert(io.open(OUT .. 'scan.csv', 'w'))
  f:write('offset,changes\n')
  for i = 0, SIZE - 2, 2 do f:write(string.format('%06X,%d\n', BASE + i, dirty[i])) end
  f:close()
  print('RAMSCAN ' .. why)
  for blk = 0, SIZE // 128 - 1 do
    local b = blocks[blk] or { changed = 0 }
    local lo, hi = BASE + blk * 128, BASE + blk * 128 + 127
    if blk == 0 or b.changed == 0 then
      print(string.format('RAMSCAN bloco %06X..%06X bytes_alterados=%d', lo, hi, b.changed))
    end
  end
  local free = {}
  for blk = 0, SIZE // 128 - 1 do
    if (blocks[blk] or { changed = 1 }).changed == 0 then free[#free + 1] = string.format('%06X', BASE + blk * 128) end
  end
  print('RAMSCAN blocos_128b_sem_nenhuma_mudanca: ' .. table.concat(free, ' '))
  local contiguous, start = 0, nil
  for i = 0, SIZE - 2, 2 do
    if dirty[i] == 0 then start = start or i; contiguous = math.max(contiguous, i - start + 2)
    else start = nil end
  end
  print(string.format('RAMSCAN maior_faixa_contigua_sem_mudanca=%d bytes', contiguous))
  print(string.format('RAMSCAN frames=%d luta_em=%d globais_vistos=%s', frame, fight or -1, table.concat(glist, ',')))
  manager.machine:exit()
end

emu.register_frame_done(function()
  frame = frame + 1
  for i = #releases, 1, -1 do if frame >= releases[i].at then releases[i].k:clear_value(); table.remove(releases, i) end end
  -- sequencia comprovada pelo probe de carga: moedas, 1P/2P start, confirma cursor
  if frame == 1100 or frame == 1120 then pulse(coin, 6) end
  if frame == 1160 then pulse(s1, 6) end
  if frame == 1280 or frame == 1340 then pulse(s2, 6) end
  if not fight and frame >= 1420 and frame % 20 == 0 then pulse(d1, 4); pulse(d2, 4) end
  -- luta real exige personagem carregado dos dois lados, nao apenas global 0x0A (attract)
  if not fight and p:read_u16(0xff8008) == 0x0a and p:read_u8(0xff87df) ~= 0 and p:read_u8(0xff8bdf) ~= 0 then
    fight = frame; print('RAMSCAN_FIGHT frame=' .. frame)
  end
  if not fight and frame == 4400 then
    print(string.format('RAMSCAN_SEM_LUTA global=%04X p1char=%02X p2char=%02X',
      p:read_u16(0xff8008), p:read_u8(0xff87df), p:read_u8(0xff8bdf)))
  end
  if fight then
    local rel = frame - fight
    if rel < 1500 then
      local dx = math.abs(p:read_u16(0xff8854) - p:read_u16(0xff8454))
      if dx > 30 then hold(p1r, true) else hold(p1r, false); if frame % 16 == 0 then pulse(d1, 3) end end
      if frame % 40 == 0 then pulse(d2, 3) end
    end
    if rel > 1700 then report('luta completa') end
  end
  if frame % STEP == 0 then
    for i = 0, SIZE - 2, 2 do
      local v = p:read_u16(BASE + i)
      if v ~= snap[i] then dirty[i] = dirty[i] + 1; snap[i] = v end
    end
    local g = p:read_u16(0xff8008)
    if not seen_global[g] then seen_global[g] = true; glist[#glist + 1] = string.format('%04X', g) end
  end
  if frame > 7000 then report('limite de frames') end
end)
