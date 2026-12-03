-- V17 SCAN: achar o sinal de BLOQUEIO REAL dentro do objeto.
-- Fase A: dummy em guarda baixa + P1 colado apertando medio (golpe BLOQUEADO).
-- Fase B: dummy em guarda baixa + P1 colado sem apertar nada (so postura).
-- Diffa o objeto inteiro (0x000..0x17F) frame a frame e imprime os offsets que
-- mudam NA fase A e nunca na fase B: esses sao os candidatos a blockstun.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local OUT  = os.getenv('V17_OUT') or (ROOT .. 'reversal_impl/qa/v17/scan/')
if not OUT:match('^/') then OUT = ROOT .. OUT end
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
local function putw(a, v) p:write_u16(a, v) end
local P1, P2 = 0xff844e, 0xff884e
local REV_MODE, REV_TRIGGER = 0xff7950, 0xff7951

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local function f1(n) return in0.fields[n] end
local right, left = f1('P1 Right'), f1('P1 Left')
local MP, HP = f1('P1 Button 2'), f1('P1 Button 3')
local p2r, p2d = f1('P2 Right'), f1('P2 Down')
local frame, releases = 0, {}
local function pulse(k, n) k:set_value(1); releases[#releases + 1] = { k = k, at = frame + (n or 4) } end
local function hold(k, v) if v then k:set_value(1) else k:clear_value() end end

local A_END, B_END = 760, 1520
local chgA, chgB, trace = {}, {}, {}
local prev2, prev1 = nil, nil
local mode, t0, block_evt, hit_evt = 'boot', nil, 0, 0
local SZ = 0x180

local function readobj(base)
  local t = {}
  for i = 0, SZ - 1 do t[i] = b(base + i) end
  return t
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
      putb(REV_MODE, 0)          -- motor PARADO: quero ver so o jogo
      putb(REV_TRIGGER, 0)
      hold(p2d, true); hold(p2r, true)
      prev2, prev1 = readobj(P2), readobj(P1)
      io.write(string.format('V17S LUTA f=%d char_p2=%02X x1=%04X x2=%04X\n',
        frame, b(P2 + 0x391), w(P1 + 6), w(P2 + 6))); io.flush()
    elseif frame > 9000 then print('V17S FAIL_NOFIGHT'); manager.machine:exit() end
    return
  end
  local rel = frame - t0
  if rel < 40 then return end
  if rel > B_END then
    -- relatorio
    local list = {}
    for off = 0, SZ - 1 do
      local a, bb = (chgA[off] or 0), (chgB[off] or 0)
      if a > 0 and bb == 0 then list[#list + 1] = { off = off, a = a } end
    end
    table.sort(list, function(x, y) return x.a > y.a end)
    print('V17S A_ONLY (muda na fase de bloqueio e NUNCA na fase de postura):')
    for i = 1, math.min(#list, 40) do
      local e = list[i]
      print(string.format('V17S   +%03X (%03X) mudancas=%d traco=%s',
        e.off, e.off, e.a, table.concat(trace[e.off] or {}, ' ')))
    end
    local both = 0
    for off = 0, SZ - 1 do if (chgA[off] or 0) > 0 and (chgB[off] or 0) > 0 then both = both + 1 end end
    print(string.format('V17S FIM block_evt=%d hit_evt=%d offsets_A=%d offsets_AB=%d',
      block_evt, hit_evt, #list, both))
    manager.machine:exit()
    return
  end
  hold(p2d, true); hold(p2r, true)                 -- guarda baixa o tempo todo
  local dx = w(P2 + 6) - w(P1 + 6)
  local near = 12
  hold(right, dx > near); hold(left, dx < -near)
  if math.abs(dx) <= near then hold(right, false); hold(left, false) end
  local phase = (rel <= A_END) and 'A' or 'B'
  if phase == 'A' and rel % 26 == 0 then pulse(MP, 4) end   -- soco medio: BLOQUEIA
  local cur2, cur1 = readobj(P2), readobj(P1)
  local st2 = cur2[3]
  local hp2 = cur2[0x2A] * 256 + cur2[0x2B]
  if hp2 < (prev2[0x2A] * 256 + prev2[0x2B]) then hit_evt = hit_evt + 1 end
  local T = {}
  for off = 0, SZ - 1 do
    if cur2[off] ~= prev2[off] then
      T = (phase == 'A') and chgA or chgB
      T[off] = (T[off] or 0) + 1
      trace[off] = trace[off] or {}
      if #trace[off] < 24 then trace[off][#trace[off] + 1] = string.format('%02X', cur2[off]) end
    end
  end
  if st2 == 0x08 and phase == 'A' and rel % 26 == 6 then block_evt = block_evt + 1 end
  prev2, prev1 = cur2, cur1
  if rel % 200 == 0 then
    io.write(string.format('V17S f=%d rel=%d ph=%s dx=%d st2=%02X sub2=%02X fz2=%02X st1=%02X hp2=%04X hit=%d\n',
      frame, rel, phase, dx, st2, cur2[4], cur2[0x47], cur1[3], hp2, hit_evt)); io.flush()
  end
end)
