-- V49 SONDA: o CPS-2 tem 3 tilemaps de custo FIXO (SC1 8x8/gfx0-1, SC2 16x16/gfx2 =
-- MESMA base dos objetos!, TX 32x32/gfx3).  Se o HUD for pintado num tilemap, a lista
-- de objetos nao cresce => custo zero no ciclo do quadro.  Antes de escrever 1 byte de
-- 68000 esta sonda responde tres perguntas com o jogo rodando em cena real:
--   (1) quais camadas o SSF2X usa na luta e elas Rolam com a camera?
--   (2) o jogo reescreve a camada durante a luta (ou seja, meu desenho survives)?
--   (3) um poke meu aparece na tela, em que posicao, com que paleta?
-- Mapa lido da fonte do MAME (capcom/cps1.h, cps1_v.cpp, cps2.cpp):
--   CPS-A regs em 0x804100 (palavras): +00 OBJ +02 SC1 +04 SC2 +06 TX +08 OTHER +0a PAL
--     +0c/+0e SC1x/y  +10/+12 SC2x/y  +14/+16 TXx/y  +22 videocontrol
--   base = reg*256 alinhado a 0x4000, janela 0x900000..0x92ffff
--   celula = 2 palavras: w0 = code (&0x3fff), w1 = attr (pal = (attr&0x1f)+0x20/0x40/0x60,
--     flip = (attr&0x60)>>5, group = (attr&0x180)>>7)
--   tilemap1 (SC2, 16x16): idx = (row&0x0f) + ((col&0x3f)<<4) + ((row&0x30)<<6)
--   tilemap2 (TX, 32x32):  idx = (row&0x07) + ((col&0x3f)<<3) + ((row&0x38)<<6)
--   paleta: cor n -> 0x900000 + n*0x20 ; obj 0..31, SC1 32..63, SC2 64..95, TX 96..127
-- Envs: V37_CHIP (obrig), V38_TAG, V38_CAM.
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v49/'
local TAG = os.getenv('V38_TAG') or 'tx1'
local CHIP = os.getenv('V37_CHIP')
local CAM = os.getenv('V38_CAM') or (OUT .. TAG)
os.execute('mkdir -p ' .. OUT .. ' ' .. CAM)
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
if not CHIP then say(TAG .. ' SEM CHIP\n'); LOG:close(); os.exit(1) end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v); if opcodes then opcodes:write_direct_u16(a, v) end
end
local fh = io.open(CHIP, 'rb'); local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
local function b(a) return prog:read_u8(a) end
local function w(a) return prog:read_u16(a) end
local function rw(a) return prog:read_direct_u16(a) end
local ports = manager.machine.ioport.ports
local F2 = ports[':IN2'].fields
local F0 = ports[':IN0'].fields
local coin, s1p, s2p = F2['Coin 1'], F2['1 Player Start'], F2['2 Players Start']
local scr = manager.machine.screens[':screen']
local HUD_ON, HIT_ON = 0xff7f06, 0xff7f37

-- bases declaradas pelo jogo
local A = 0x804100
local names = { 'OBJ', 'SC1', 'SC2', 'TX', 'OTHER', 'PAL' }
local function bases()
  local t = {}
  for i = 1, 6 do
    local r = rw(A + (i - 1) * 2)
    local base = (r * 256) % 0x400000
    base = base - (base % 0x40000)
    t[names[i]] = { reg = r, addr = 0x900000 + (base % 0x40000) }
  end
  return t
end
local function entropy(addr, n)
  -- quantas celulas usadas (code/attr nao zerados) e codes distintos
  local used, seen, first = 0, {}, nil
  for i = 0, n - 1 do
    local c = rw(addr + i * 4)
    local a = rw(addr + i * 4 + 2)
    if c ~= 0 or a ~= 0 then
      used = used + 1
      if not seen[c] then seen[c] = true end
      if not first then first = i end
    end
  end
  local dis = 0; for _ in pairs(seen) do dis = dis + 1 end
  return used, dis, first or -1
end
local function dump(tag, bs)
  local s = {}
  for _, n in ipairs(names) do s[#s + 1] = n .. '=' .. string.format('%04x@%06x', bs[n].reg, bs[n].addr) end
  say(TAG .. ' ' .. tag .. ' ' .. table.concat(s, ' ') .. '\n')
  say(TAG .. '  regs2 x/y: SC1=' .. string.format('%04x,%04x', rw(A + 0x0c), rw(A + 0x0e))
      .. ' SC2=' .. string.format('%04x,%04x', rw(A + 0x10), rw(A + 0x12))
      .. ' TX=' .. string.format('%04x,%04x', rw(A + 0x14), rw(A + 0x16))
      .. ' vidctl=' .. string.format('%04x', rw(A + 0x22)) .. '\n')
  say(TAG .. '  out: OBJBASE=' .. string.format('%04x', rw(0x400000))
      .. ' UNK1=' .. string.format('%04x', rw(0x400002))
      .. ' PRI=' .. string.format('%04x', rw(0x400004))
      .. ' UNK2=' .. string.format('%04x', rw(0x400006))
      .. ' XOFF=' .. string.format('%04x', rw(0x400008))
      .. ' YOFF=' .. string.format('%04x', rw(0x40000a)) .. '\n')
  for _, n in ipairs({ 'SC1', 'SC2', 'TX' }) do
    local u, d, f = entropy(bs[n].addr, 4096)
    say(TAG .. '  ' .. n .. ' celulas_usadas=' .. u .. ' codes_distintos=' .. d .. ' primeira=' .. f .. '\n')
  end
end
local function hexl(addr, n)
  local s = {}
  for i = 0, n - 1 do s[#s + 1] = string.format('%04x', rw(addr + i * 4)) end
  return table.concat(s, ' ')
end

-- pinta um retangulo de celulas com code/attr fixos, tilemap 16x16 (SC2) ou 32x32 (TX)
local function paint(addr, mode, c0, r0, cw, ch, code, attr)
  for dy = 0, ch - 1 do
    for dx = 0, cw - 1 do
      local idx
      if mode == 16 then idx = ((r0 + dy) & 0x0f) + (((c0 + dx) & 0x3f) << 4) + (((r0 + dy) & 0x30) << 6)
      else idx = ((r0 + dy) & 0x07) + (((c0 + dx) & 0x3f) << 3) + (((r0 + dy) & 0x38) << 6) end
      poke16(addr + idx * 4, code)
      poke16(addr + idx * 4 + 2, attr)
    end
  end
end
local function apagar(addr, mode, c0, r0, cw, ch) paint(addr, mode, c0, r0, cw, ch, 0, 0) end

local frame, tfight, ph, done = 0, nil, 0, false
local bs = nil
local marks = {}
local function shot(k) scr:snapshot(string.format('%s/%s-%02d.png', CAM, TAG, k)) end

local HUD = { SC2 = 0, TX = 0 }
emu.register_frame_done(function()
  frame = frame + 1
  for i = #marks, 1, -1 do if frame >= marks[i].at then marks[i].k:clear_value(); table.remove(marks, i) end end
  if frame == 400 then coin:set_value(1) end
  if frame == 404 then coin:clear_value() end
  if frame == 420 then coin:set_value(1) end
  if frame == 424 then coin:clear_value() end
  if frame == 460 then s1p:set_value(1) end
  if frame == 468 then s1p:clear_value() end
  if frame == 540 then s2p:set_value(1) end
  if frame == 548 then s2p:clear_value() end
  if frame == 550 then prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10) end
  local lut = (w(0xff8008) == 0x0a)
  if lut and not tfight then tfight = frame end
  if not tfight then return end
  if ph == 0 and frame - tfight > 120 then
    ph = 1
    bs = bases()
    dump('ATRASDA_LUTA', bs)
    say(TAG .. ' SC1[0..15]=' .. hexl(bs.SC1.addr, 16) .. '\n')
    say(TAG .. ' SC2[0..15]=' .. hexl(bs.SC2.addr, 16) .. '\n')
    say(TAG .. ' TX[0..15]=' .. hexl(bs.TX.addr, 16) .. '\n')
    prog:write_u8(HUD_ON, 1); prog:write_u8(HIT_ON, 1)
    shot(1)
    -- guarda o conteudo original das areas que vou rabiscar
    for _, n in ipairs({ 'SC2', 'TX' }) do
      local a = bs[n].addr
      HUD[n] = {}
      local mode = (n == 'SC2') and 16 or 32
      for r0 = 0, 3 do
        for c0 = 0, 7 do
          local idx
          if mode == 16 then idx = (r0 & 0x0f) + ((c0 & 0x3f) << 4) + ((r0 & 0x30) << 6)
          else idx = (r0 & 0x07) + ((c0 & 0x3f) << 3) + ((r0 & 0x38) << 6) end
          HUD[n][#HUD[n] + 1] = { idx = idx, c = rw(a + idx * 4), at = rw(a + idx * 4 + 2) }
        end
      end
    end
    say(TAG .. ' GUARDEI ' .. #HUD.SC2 .. ' + ' .. #HUD.TX .. ' celulas\n')
  elseif ph == 1 and frame - tfight > 160 then
    ph = 2
    -- rabisco: SC2 no canto sup. esquerdo (banda 0, cols 0..7, rows 0..3) e TX idem
    paint(bs.SC2.addr, 16, 0, 0, 8, 4, 0x2401, 0x0041)
    paint(bs.TX.addr, 32, 0, 0, 8, 4, 0x0401, 0x0041)
    -- e no canto inferior direito da area visivel (rows 12..15 / 6..7)
    paint(bs.SC2.addr, 16, 40, 12, 6, 3, 0x2401, 0x0055)
    say(TAG .. ' RABISQUEI sc2+tx\n')
  elseif ph == 2 and frame - tfight > 170 then
    ph = 3
    shot(2)
    -- sobreviveu? (o jogo reescreveu?)
    local ok2, ok3 = 0, 0
    for r0 = 0, 3 do for c0 = 0, 7 do
      local i2 = (r0 & 0x0f) + ((c0 & 0x3f) << 4)
      local i3 = (r0 & 0x07) + ((c0 & 0x3f) << 3)
      if rw(bs.SC2.addr + i2 * 4) == 0x2401 then ok2 = ok2 + 1 end
      if rw(bs.TX.addr + i3 * 4) == 0x0401 then ok3 = ok3 + 1 end
    end end
    say(TAG .. ' SOBREVIVEU sc2=' .. ok2 .. '/32 tx=' .. ok3 .. '/32\n')
    say(TAG .. ' pos-rabisco SC2 x/y=' .. string.format('%04x,%04x', rw(A + 0x10), rw(A + 0x12))
        .. ' TX x/y=' .. string.format('%04x,%04x', rw(A + 0x14), rw(A + 0x16)) .. '\n')
  elseif ph == 3 and frame - tfight > 190 then
    ph = 4
    -- anda ate o canto (camera anda) e vê se as camadas rolam
    F0['P1 Right']:set_value(1)
    marks[#marks + 1] = { k = F0['P1 Right'], at = frame + 120 }
  elseif ph == 4 and frame - tfight > 330 then
    ph = 5
    local u2, d2 = entropy(bs.SC2.addr, 4096)
    local u3, d3 = entropy(bs.TX.addr, 4096)
    say(TAG .. ' DEPOIS_DE_ANDAR SC2 x/y=' .. string.format('%04x,%04x', rw(A + 0x10), rw(A + 0x12))
        .. ' TX x/y=' .. string.format('%04x,%04x', rw(A + 0x14), rw(A + 0x16))
        .. ' usadas sc2=' .. u2 .. ' tx=' .. u3 .. '\n')
    shot(3)
  elseif ph == 5 and frame - tfight > 340 then
    ph = 6
    -- restaura
    for _, n in ipairs({ 'SC2', 'TX' }) do
      for _, e in ipairs(HUD[n]) do
        poke16(bs[n].addr + e.idx * 4, e.c); poke16(bs[n].addr + e.idx * 4 + 2, e.at)
      end
    end
    say(TAG .. ' RESTAUREI\n')
  elseif ph == 6 and frame - tfight > 360 then
    shot(4)
    done = true
    say(TAG .. ' FIM\n'); LOG:close(); manager.machine:exit()
  end
  if frame > 30000 then say(TAG .. ' TIMEOUT ph=' .. ph .. '\n'); LOG:close(); manager.machine:exit() end
end)
say(TAG .. ' inicio\n')
