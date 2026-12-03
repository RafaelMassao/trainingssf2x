-- V19 GATE: bisect da injecao de input.  Mede em cada janela quantos VBlanks o
-- relogio do round (0xFF8DCE) gasta por mudanca (22,4 = velocidade cheia do motor;
-- 25,9 = motor ~19% mais lento) e o airtime dos pulos.
-- Variante em os.getenv('V19V') ou qa/v19/variant.txt.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local VAR = os.getenv('V19V')
if not VAR then
  local f = io.open(ROOT .. 'reversal_impl/qa/v19/variant.txt', 'r')
  if f then VAR = f:read('*l'); f:close() end
end
VAR = VAR or '0'

local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local _o = cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if _o then _o:write_direct_u16(a, v) end end
local raw = assert(io.open(os.getenv('V19_CHIP') or (ROOT .. 'delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'), 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
assert(p:read_direct_u16(0x782a0) == 0x4ef9, 'ROM3 sem hook')

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local P1U = in0.fields['P1 Up']
local function bt(a) return p:read_u8(a) end
local function wd(a) return p:read_u16(a) end
local function putb(a, v) p:write_u8(a, v); p:write_direct_u8(a, v) end
local function putw(a, v) p:write_u16(a, v); p:write_direct_u16(a, v) end

local SYM = {
  tick = 0x383b4c, coin = 0x383c3c, step = 0x383e62, banner = 0x384142,
  g_in0 = 0x384010, g_in1 = 0x38404e, g_in2b = 0x38408c,
}
local SITE = {
  rom3_in2 = { a = 0x1bb4, orig = 0x3039, tail = 0x0080, tail2 = 0x4020 },
  rom4_in2 = { a = 0xe9962, orig = 0x3639, tail = 0x0080, tail2 = 0x4020 },
}
local SET = { s0 = 0xff3014, s1 = 0xff3016, s2 = 0xff3018 }

local function apply()
  io.write('V19G variante=' .. VAR .. '\n')
  io.write(string.format('V19G sitios rom3=%04x rom4=%04x payload=%04x/%04x/%04x\n', wd(0x1bb4), wd(0xe9962), wd(SYM.g_in0), wd(SYM.g_in1), wd(SYM.g_in2b)))
  io.flush()
  if VAR == '1' then                                  -- so o OR dos gates morre (jsr vira rts)
    poke16(SYM.g_in0, 0x4e75); poke16(SYM.g_in1, 0x4e75); poke16(SYM.g_in2b, 0x4e75)
  elseif VAR == '2' then                              -- stub vivo do IN2 volta ao original da ROM3
    poke16(SITE.rom3_in2.a, SITE.rom3_in2.orig); poke16(SITE.rom3_in2.a + 2, SITE.rom3_in2.tail)
    poke16(SITE.rom3_in2.a + 4, SITE.rom3_in2.tail2)
  elseif VAR == '3' then                              -- gates in0/in1/in2b + stubs ROM3 e ROM4 originais
    poke16(SYM.g_in0, 0x4e75); poke16(SYM.g_in1, 0x4e75); poke16(SYM.g_in2b, 0x4e75)
    poke16(SITE.rom3_in2.a, SITE.rom3_in2.orig); poke16(SITE.rom3_in2.a + 2, SITE.rom3_in2.tail)
    poke16(SITE.rom3_in2.a + 4, SITE.rom3_in2.tail2)
    poke16(SITE.rom4_in2.a, SITE.rom4_in2.orig); poke16(SITE.rom4_in2.a + 2, SITE.rom4_in2.tail)
    poke16(SITE.rom4_in2.a + 4, SITE.rom4_in2.tail2)
  elseif VAR == '4' then                              -- injecao continua, valores viram 'tudo solto'
    putw(SET.s0, 0xff00); putw(SET.s1, 0x0030); putw(SET.s2, 0x4000)
  elseif VAR == '5' then                              -- injecao com mascara toda liberada no IN1
    putw(SET.s1, 0xffff)
  end
end

local Q = {}
local function at(f, fn) Q[#Q + 1] = { f = f, fn = fn } end
local function tap(f) at(f, function() coin:set_value(1) end); at(f + 4, function() coin:clear_value() end) end
local function pair(f) tap(f); tap(f + 8) end
local function hold(k, f, on, d) at(f, function() k:set_value(on and 1 or 0) end); if d then at(f + d, function() k:set_value(0) end) end end

local TM = 0xff8dce
local frame, t0 = 0, nil
local wname, w_start, w_lasttm, w_tmdrops, w_dropat, airs, cur = nil, 0, nil, 0, 0, {}, nil

local function W(n)
  if wname then
    local vb = frame - w_start
    io.write(string.format('V19G VAR=%s %-14s vblank=%-4d timer_drops=%-3d VBlank/drop=%.2f airs=[%s] st=%d pos=%d\n',
        VAR, wname, vb, w_tmdrops, w_tmdrops > 0 and vb / w_tmdrops or 0,
        table.concat((function() local s = {} for _, v in ipairs(airs) do s[#s + 1] = tostring(v) end return s end)(), ','),
        bt(0xff3002), wd(0xff3008)))
    io.flush()
  end
  wname, w_start, w_lasttm, w_tmdrops, w_dropat, airs, cur = n, frame, bt(TM), 0, frame, {}, nil
end

emu.register_frame_done(function()
  frame = frame + 1
  for j = #Q, 1, -1 do
    if frame >= Q[j].f then Q[j].fn(); table.remove(Q, j) end
  end
  if t0 == nil then
    if frame == 1100 or frame == 1120 then tap(frame) end
    if frame == 1160 then hold(s1, frame, true, 8) end
    if frame == 1240 then hold(s2, frame, true, 8); putb(0xff87df, 0x0a); putb(0xff8bdf, 0x0a) end
    if wd(0xff8008) == 0x0a and frame > 3200 then t0 = frame; W('W1_sem_ghost'); if os.getenv('V19_HIT') then putb(0xff7f37, 1) end; if os.getenv('V19_HUDOFF') then putb(0xff7f06, 0) end; io.write('V19G LUTA ' .. frame .. ' hit=' .. (os.getenv('V19_HIT') or '0') .. ' hudoff=' .. (os.getenv('V19_HUDOFF') or '0') .. '\n'); io.flush() end
    if frame > 90000 then manager.machine:exit() end
    return
  end

  local tm = bt(TM)
  if tm ~= w_lasttm then w_tmdrops = w_tmdrops + 1; w_lasttm = tm; w_dropat = frame end
  if VAR == '4' or VAR == '5' then          -- mantem os valores forcados (o step os reescreve)
    if VAR == '4' then putw(SET.s0, 0xff00); putw(SET.s1, 0x0030); putw(SET.s2, 0x4000)
    else putw(SET.s1, 0xffff) end
  end
  local air = (wd(0xff8458) ~= 0x28)
  if air then cur = (cur or 0) + 1
  elseif cur then airs[#airs + 1] = cur; cur = nil end

  local rel = frame - t0
  if rel == 40 then hold(P1U, frame, true, 10); hold(P1U, frame + 200, true, 10) end
  if rel == 700 then W('W2_gravando'); putb(0xff3003, 1); pair(frame) end
  if rel == 1400 then W('W3_tocando'); tap(frame) end
  if rel == 1500 then hold(P1U, frame, true, 10); hold(P1U, frame + 250, true, 10); hold(P1U, frame + 500, true, 10) end
  if rel == 2100 then W('W4_variante'); apply() end
  if rel == 2160 then hold(P1U, frame, true, 10); hold(P1U, frame + 250, true, 10); hold(P1U, frame + 500, true, 10); hold(P1U, frame + 750, true, 10) end
  if rel == 3000 then W('fim'); io.write('V19G FIM\n'); io.flush(); manager.machine:exit() end
end)
