-- V18: levantamento de RAM para o GHOST do dummy.
--  (1) passa um teste de escrita/restauracao em toda a faixa 0xFF0000..0xFFFFFF
--      para provar quais blocos sao RAM de verdade (a chamada Lua roda entre frames,
--      entao a CPU nao executa nada durante o teste = atomico);
--  (2) durante uma luta real + uso do menu, marca cada long que MUDOU em algum frame;
--  (3) no fim, imprime a mapa por blocos de 256 B e os maiores spans contiguos que sao
--      RAM escrita-e-restauravel E nunca mudaram.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local OUT = ROOT .. 'reversal_impl/qa/v18/ramscan/'
local BASE, END_ = 0xff0000, 0x1000000   -- 64 KB: todo o espaco de RAM do 68000
local NLONG = (END_ - BASE) // 4          -- 16384 longwords
local BLK = 256                            -- bloco de reporte

local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local CHIP = ROOT .. 'delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local _o = cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if _o then _o:write_direct_u16(a, v) end end
local _raw = assert(io.open(CHIP, 'rb')):read('*a')
for _i = 1, #_raw, 2 do poke16(0x380000 + _i - 1, _raw:byte(_i + 1) * 256 + _raw:byte(_i)) end
assert(p:read_direct_u16(0x782a0) == 0x4ef9, 'ROM3 sem hook')
io.write('V18X payload_carregado bytes=' .. tostring(#_raw) .. '\n')
local ports = manager.machine.ioport.ports
local in0, in1, in2 = ports[':IN0'], ports[':IN1'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local f = function(port, name) return port and port.fields[name] end

local frame, releases = 0, {}
local function pulse(k, n)
  if not k then return end
  k:set_value(1); releases[#releases + 1] = { k = k, at = frame + (n or 4) }
end
local function hold(k, v) if k then if v then k:set_value(1) else k:clear_value() end end end

local snap, changed, rammap = {}, {}, {}
for i = 0, NLONG - 1 do snap[i] = 0; changed[i] = 0 end

-- ---------- (1) teste de escrita ----------
local function writability()
  for b = 0, (END_ - BASE) // BLK - 1 do
    local a = BASE + b * BLK
    local saved = {}
    for j = 0, BLK // 4 - 1 do saved[j] = p:read_u32(a + j * 4) end
    for j = 0, BLK // 4 - 1 do p:write_u32(a + j * 4, 0xA55AA5A5) end
    local hits = 0
    for j = 0, BLK // 4 - 1 do
      if p:read_u32(a + j * 4) == 0xA55AA5A5 then hits = hits + 1 end
    end
    for j = 0, BLK // 4 - 1 do p:write_u32(a + j * 4, saved[j]) end
    rammap[b] = (hits == BLK // 4) and 1 or 0
    if hits ~= 0 and hits ~= BLK // 4 then
      print(string.format('V18W %06X..%06X parcialmente_escritavel %d/%d', a, a + BLK - 1, hits, BLK // 4))
    end
  end
  local tot = 0
  for b = 0, (END_ - BASE) // BLK - 1 do tot = tot + rammap[b] end
  print(string.format('V18W blocos_256B_escritaveis=%d de %d (= %d KB de RAM escrita)', tot,
    (END_ - BASE) // BLK, tot // 4))
end

-- ---------- (2) difusao por frame ----------
local function sample()
  for i = 0, NLONG - 1 do
    local v = p:read_u32(BASE + i * 4)
    if v ~= snap[i] then changed[i] = changed[i] + 1; snap[i] = v end
  end
end

local positive = {}
local function report(why)
  print('V18R ===== RESULTADO (' .. why .. ') frames=' .. frame .. ' =====')
  for _, k in ipairs(positive) do
    print(string.format('V18R controle_positivo %06X mudancas=%d', k, changed[(k - BASE) // 4] or -1))
  end
  local freeblk = 0
  for b = 0, (END_ - BASE) // BLK - 1 do
    if rammap[b] == 1 then
      local dirt = 0
      for j = 0, BLK // 4 - 1 do
        if changed[b * (BLK // 4) + j] > 0 then dirt = dirt + 1 end
      end
      if dirt == 0 then
        freeblk = freeblk + 1
        print(string.format('V18R LIVRE %06X..%06X', BASE + b * BLK, BASE + b * BLK + BLK - 1))
      else
        print(string.format('V18R usado  %06X..%06X longs_alterados=%d/%d', BASE + b * BLK,
          BASE + b * BLK + BLK - 1, dirt, BLK // 4))
      end
    end
  end
  print(string.format('V18R blocos_256B_de_RAM_nunca_alterados=%d (= %d KB)', freeblk, freeblk // 4))
  -- maiores spans contiguos (RAM escrita + nunca alterada)
  local spans, run_start = {}, nil
  for i = 0, NLONG do
    local a = BASE + i * 4
    local ok = i < NLONG and rammap[i // (BLK // 4)] == 1 and changed[i] == 0
    if ok then
      run_start = run_start or a
    elseif run_start then
      spans[#spans + 1] = { lo = run_start, hi = a - 1 }
      run_start = nil
    end
  end
  table.sort(spans, function(x, y) return (x.hi - x.lo) > (y.hi - y.lo) end)
  for n = 1, math.min(12, #spans) do
    local s = spans[n]
    print(string.format('V18R span %d: %06X..%06X = %d bytes', n, s.lo, s.hi, s.hi - s.lo + 1))
  end
  local best = spans[1] and (spans[1].hi - spans[1].lo + 1) or 0
  print(string.format('V18R MAIOR_SPAN=%d bytes', best))
  for _, lim in ipairs({ 512, 1024, 2048, 4096, 8192, 16384 }) do
    local tot = 0
    for _, s in ipairs(spans) do tot = tot + math.min(s.hi - s.lo + 1, lim) end
    local fits = 0
    for _, s in ipairs(spans) do if s.hi - s.lo + 1 >= lim then fits = fits + 1 end end
    print(string.format('V18R limites %5d B: spans_que_atendem=%d soma_limitada=%d B', lim, fits, tot))
  end
  local fh = assert(io.open(OUT .. 'changed.csv', 'w'))
  fh:write('addr,changes,ram\n')
  for i = 0, NLONG - 1, 64 do
    fh:write(string.format('%06X,%d,%d\n', BASE + i * 4, changed[i], rammap[i // 64]))
  end
  fh:close()
  manager.machine:exit()
end

local fight, t0, phase = nil, nil, 'boot'
local menu_opened = false

emu.register_frame_done(function()
  frame = frame + 1
  for j = #releases, 1, -1 do
    if frame >= releases[j].at then releases[j].k:clear_value(); table.remove(releases, j) end
  end
  if frame == 40 then writability(); sample(); return end
  if frame < 40 then return end

  -- sequencia comprovada: 2 fichas, start P1, start P2
  if frame == 1100 or frame == 1120 then pulse(coin, 6) end
  if frame == 1160 then pulse(s1, 6) end
  if frame == 1240 then pulse(s2, 6) end
  if not fight and p:read_u16(0xff8008) == 0x0a and frame > 3200 then
    fight = frame
    print(string.format('V18F LUTA frame=%d p1char=%02X p2char=%02X', frame,
      p:read_u8(0xff87df), p:read_u8(0xff8bdf)))
    positive = { 0xff8008, 0xff8854, 0xff8454, 0xff87df, 0xff7950, 0xff7955 }
  end
  sample()
  if not fight then
    if frame > 15000 then report('sem luta (falha de sequencia)') end
    return
  end

  local rel = frame - fight
  if rel < 120 then return end
  if phase == 'boot' then phase = 'fight1' end

  -- luta 1: P1 anda e bate; o dummy (P2) tambem age
  if phase == 'fight1' then
    local dx = math.abs(p:read_u16(0xff8854) - p:read_u16(0xff8454))
    hold(f(in0, 'P1 Right'), dx > 40)
    if rel % 13 == 0 then pulse(f(in0, 'P1 Button 1'), 3) end
    if rel % 29 == 0 then pulse(f(in0, 'P1 Button 3'), 3) end
    if rel % 17 == 0 then pulse(f(in0, 'P2 Button 1'), 3) end
    if rel % 31 == 0 then pulse(f(in1, 'P2 Button 4'), 3) end
    if rel % 37 == 0 then pulse(f(in0, 'P2 Up'), 5) end
    if rel % 41 == 0 then pulse(f(in0, 'P2 Down'), 5) end
    if rel > 1600 then phase = 'menu'; print('V18F fase MENU frame=' .. frame) end
  elseif phase == 'menu' then
    -- abrir o menu de treino (START P1) e andar nas linhas
    if rel % 60 == 0 then pulse(s1, 6); menu_opened = true end
    if rel % 7 == 0 then pulse(f(in0, 'P1 Down'), 4) end
    if rel % 11 == 0 then pulse(f(in0, 'P1 Right'), 4) end
    if rel > 2200 then phase = 'fight2'; print('V18F fase LUTA2 frame=' .. frame) end
  elseif phase == 'fight2' then
    local dx = math.abs(p:read_u16(0xff8854) - p:read_u16(0xff8454))
    hold(f(in0, 'P1 Left'), dx > 40)
    if rel % 9 == 0 then pulse(f(in0, 'P1 Button 2'), 3) end
    if rel % 23 == 0 then pulse(f(in1, 'P1 Button 4'), 3) end
    if rel % 19 == 0 then pulse(f(in2, 'P2 Button 6'), 3) end
    if rel % 15 == 0 then pulse(f(in0, 'P2 Button 2'), 3) end
    if rel > 2600 then report('luta+menu+luta2 completos') end
  end
  if frame > 16000 then report('limite de frames') end
end)
