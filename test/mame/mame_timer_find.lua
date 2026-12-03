-- Achar o endereco do cronometro do round na RAM (para as sondas congelarem a
-- luta: quando o round acaba no meio do teste de ghost, os pulsos sinteticos de
-- ficha param de chegar em 0x804020 e o roteiro inteiro desanda).
-- Boot identico ao das sondas que funcionam (fila `rel` com clear_value).
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local _o = cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if _o then _o:write_direct_u16(a, v) end end
local raw = assert(io.open(ROOT .. 'delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10', 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local function b(a) return p:read_u8(a) end
local function w(a) return p:read_u16(a) end
local function log(fmt, ...) io.write('TIMER ' .. string.format(fmt, ...) .. '\n'); io.flush() end
local rel = {}
local frame = 0
local function press(k, d) k:set_value(1); rel[#rel + 1] = { k = k, r = frame + d } end

local LO, HI, NS, STEP = 0xff8000, 0xff9fff, 20, 60
local snaps, fight0 = {}, nil
local function grab()
  local t = {}
  for a = LO, HI do t[#t + 1] = b(a) end
  return t
end

emu.register_frame_done(function()
  frame = frame + 1
  for j = #rel, 1, -1 do
    if frame >= rel[j].r then rel[j].k:clear_value(); table.remove(rel, j) end
  end
  if frame == 1100 or frame == 1120 then press(coin, 6) end
  if frame == 1160 then press(s1, 6) end
  if frame == 1240 then
    press(s2, 6)
    p:write_u8(0xff87df, 0x0a); p:write_u8(0xff8bdf, 0x0a)
  end
  if frame % 600 == 0 then log('f=%d estado=%04x', frame, w(0xff8008)) end
  if fight0 == nil then
    if w(0xff8008) == 0x0a and frame > 3200 then
      fight0 = frame
      log('LUTA f=%d', frame)
    elseif frame > 30000 then log('FAIL luta'); manager.machine:exit() end
    return
  end
  p:write_u16(0xff8478, 144); p:write_u16(0xff8878, 144)   -- vida congelada
  local rel0 = frame - fight0
  if rel0 % STEP == 0 and #snaps < NS then snaps[#snaps + 1] = grab() end
  if #snaps >= NS then
    local n = 0
    local dif = 0
    for i = 1, HI - LO + 1 do
      if snaps[1][i] ~= snaps[#snaps][i] then dif = dif + 1 end
    end
    local xa = 0xff885a - LO + 1
    log('DIAG mudaram=%d/%d P2x %02x%02x->%02x%02x hp1 %02x%02x', dif, HI - LO + 1,
        snaps[1][xa], snaps[1][xa + 1], snaps[#snaps][xa], snaps[#snaps][xa + 1],
        snaps[1][0xff8478 - LO + 1], snaps[1][0xff8478 - LO + 2])
    for i = 1, HI - LO + 1 do
      if snaps[1][i] ~= snaps[#snaps][i] then
        log('  mudou %06x: %02x(%d) -> %02x(%d)', LO + i - 1,
            snaps[1][i], snaps[1][i], snaps[#snaps][i], snaps[#snaps][i])
      end
    end
    -- O cronometro pode estar guardado como contagem de frames (99 s ~ 5940 =
    -- 0x1734), nao como o digito exibido.  Uma palavra que cai ~1 por frame e
    -- monotonica e o chifre mais distintivo que existe.
    local span = (#snaps - 1) * STEP
    -- Sem filtro de valor: lista tudo que CAIU de forma monotonica entre a
    -- primeira e a ultima amostra (bytes e palavras), com o delta.  O
    -- cronometro e um desses; o resto e ruído de animacao.
    for i = 1, HI - LO + 1 do
      local first, last = snaps[1][i], snaps[#snaps][i]
      if last < first and (first - last) >= 3 and (first - last) <= 45 then
        local mono = true
        for k = 2, #snaps do
          if snaps[k][i] > snaps[k - 1][i] then mono = false break end
        end
        if mono then
          n = n + 1
          if n <= 40 then log('BYTE %06x %02x(%d)->%02x(%d) delta=%d', LO + i - 1, first, first, last, last, first - last) end
        end
      end
    end
    for i = 1, HI - LO, 2 do
      local first = snaps[1][i] * 256 + snaps[1][i + 1]
      local last = snaps[#snaps][i] * 256 + snaps[#snaps][i + 1]
      if last < first and (first - last) >= 40 then
        local mono = true
        for k = 2, #snaps do
          local v = snaps[k][i] * 256 + snaps[k][i + 1]
          local pv = snaps[k - 1][i] * 256 + snaps[k - 1][i + 1]
          if v > pv then mono = false break end
        end
        if mono then
          n = n + 1
          if n <= 40 then log('WORD %06x %d->%d delta=%d span=%d', LO + i - 1, first, last, first - last, span) end
        end
      end
    end
    log('candidatos=%d amostras=%d span=%d frames', n, #snaps, (NS - 1) * STEP)
    manager.machine:exit()
  end
end)
