-- V17 BLK: separar BLOQUEIO REAL de POSTURA de guarda.
-- Motor do reversal fica PARADO (REV_MODE=0): aqui so se observa o jogo.
-- 4 fases de 300 frames:
--   F1 guarda baixa segurada, P1 longe sem apertar nada  (so POSTURA)
--   F2 guarda baixa segurada, P1 colado apertando medio  (BLOQUEIO)
--   F3 guarda em pe (tras),  P1 colado apertando medio   (BLOQUEIO)
--   F4 dummy passivo,        P1 colado apertando medio   (DANO)
-- Para cada fase: histograma de +03, histograma de (+03,+04), conjuntos de
-- valores de bytes candidatos, contagem de hit-freeze (+0x47) dos dois.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local o = cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if o then o:write_direct_u16(a, v) end end
local raw = assert(io.open(ROOT .. 'delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10', 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
assert(p:read_direct_u16(0x782a0) == 0x4ef9, 'ROM3 sem hook')
local function b(a) return p:read_u8(a) end
local function w(a) return p:read_u16(a) end
local function putb(a, v) p:write_u8(a, v) end
local P1, P2 = 0xff844e, 0xff884e
local REV_MODE, REV_TRIGGER = 0xff7950, 0xff7951

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local function f1(n) return in0.fields[n] end
local right, left = f1('P1 Right'), f1('P1 Left')
local MP = f1('P1 Button 2')
local p2r, p2l, p2d = f1('P2 Right'), f1('P2 Left'), f1('P2 Down')
local frame, releases = 0, {}
local function pulse(k, n) k:set_value(1); releases[#releases + 1] = { k = k, at = frame + (n or 4) } end
local function hold(k, v) if v then k:set_value(1) else k:clear_value() end end

local CAND = { 0x04, 0x05, 0x11, 0x19, 0x47, 0x48, 0x49, 0x4B, 0x4C, 0x54, 0x55, 0x63,
               0x143, 0x16E, 0x181, 0x1A1, 0x1BF, 0x1C0, 0x1C1, 0x142 }
local phases = {}
for i = 1, 4 do
  phases[i] = { st = {}, ss = {}, val = {}, fz2 = 0, fz1 = 0, dmg = 0, n = 0 }
  for _, off in ipairs(CAND) do phases[i].val[off] = {} end
end
local mode, t0, hp2_top, last2 = 'boot', nil, nil, nil

local function phase_of(rel)
  if rel < 300 then return 1 end
  if rel < 600 then return 2 end
  if rel < 900 then return 3 end
  if rel < 1200 then return 4 end
  return nil
end

emu.register_frame_done(function()
  frame = frame + 1
  for j = #releases, 1, -1 do
    if frame >= releases[j].at then releases[j].k:clear_value(); table.remove(releases, j) end
  end
  if mode == 'boot' then
    if frame == 1100 or frame == 1120 then pulse(coin, 6) end
    if frame == 1160 then pulse(s1, 6) end
    if frame == 1240 then pulse(s2, 6) end
    if w(0xff8008) == 0x0a and frame > 1500 then
      mode = 'fight'; t0 = frame
      putb(REV_MODE, 0); putb(REV_TRIGGER, 0)     -- engine OFF: comportamento puro
      hp2_top = w(P2 + 0x2A)
      io.write(string.format('V17B LUTA f=%d char_p2=%02X\n', frame, b(P2 + 0x391))); io.flush()
    elseif frame > 9000 then print('V17B FAIL_NOFIGHT'); manager.machine:exit() end
    return
  end
  local rel = frame - t0
  local ph = phase_of(rel)
  if not ph then
    local names = { 'F1 postura/P1 longe/sem botao', 'F2 guarda baixa + P1 colado + MP',
                    'F3 guarda pe + P1 colado + MP', 'F4 dummy passivo + P1 colado + MP' }
    for i = 1, 4 do
      local P = phases[i]
      local function h(t) local u = {}
        for k, v in pairs(t) do u[#u + 1] = string.format('%s:%d', k, v) end
        table.sort(u); return table.concat(u, ' ') end
      print('V17B ' .. names[i] .. ' n=' .. P.n .. ' fz2=' .. P.fz2 .. ' fz1=' .. P.fz1 .. ' dmg=' .. P.dmg)
      print('V17B    +03[' .. h(P.st) .. ']')
      print('V17B    +03/+04[' .. h(P.ss) .. ']')
      for _, off in ipairs(CAND) do
        print(string.format('V17B    +%03X[%s]', off, h(P.val[off])))
      end
    end
    manager.machine:exit(); return
  end
  if rel < 20 then return end
  -- postura do dummy por fase
  hold(p2d, ph == 1 or ph == 2)
  hold(p2r, ph == 1 or ph == 2 or ph == 3)        -- P2 na direita: tras = direita
  hold(p2l, false)
  local dx = w(P2 + 6) - w(P1 + 6)
  local want = (ph == 1) and 160 or 14
  hold(right, dx > want); hold(left, dx < -want)
  if math.abs(dx) <= want then hold(right, false); hold(left, false) end
  if ph >= 2 and rel % 26 == 0 then pulse(MP, 4) end
  local P = phases[ph]
  P.n = P.n + 1
  local st = b(P2 + 3)
  P.st[string.format('%02X', st)] = (P.st[string.format('%02X', st)] or 0) + 1
  local key = string.format('%02X/%02X', st, b(P2 + 4))
  P.ss[key] = (P.ss[key] or 0) + 1
  if b(P2 + 0x47) ~= 0 then P.fz2 = P.fz2 + 1 end
  if b(P1 + 0x47) ~= 0 then P.fz1 = P.fz1 + 1 end
  if w(P2 + 0x2A) < hp2_top then P.dmg = P.dmg + 1; hp2_top = w(P2 + 0x2A) end
  for _, off in ipairs(CAND) do
    local v = b(P2 + off)
    P.val[off][string.format('%02X', v)] = (P.val[off][string.format('%02X', v)] or 0) + 1
  end
  if rel % 100 == 0 then
    io.write(string.format('V17B ph=%d rel=%d dx=%d st=%02X sub=%02X fz2=%02X fz1=%02X st1=%02X c47=%02X\n',
      ph, rel, dx, st, b(P2 + 4), b(P2 + 0x47), b(P1 + 0x47), b(P1 + 3), b(P2 + 0x47))); io.flush()
  end
end)
