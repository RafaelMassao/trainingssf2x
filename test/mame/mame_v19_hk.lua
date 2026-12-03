-- V19 HK: o gancho da ROM4 (0xE9962, leitura do IN2) ainda e necessario?
-- Grava spam de HK (Botao 6 do P1) e reproduce com o P1 parado do lado.
-- Se o HP do P1 cair, o chute do record chegou ao boneco mesmo sem o gancho.
-- Mede tambem VBlank/decremento do relogio e ar dos pulos.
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
local raw = assert(io.open(ROOT .. 'delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10', 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
assert(p:read_direct_u16(0x782a0) == 0x4ef9, 'ROM3 sem hook')

local ports = manager.machine.ioport.ports
local in0, in1, in2 = ports[':IN0'], ports[':IN1'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local P1U, P1HK = in0.fields['P1 Up'], in1.fields['P1 Button 6']
local function bt(a) return p:read_u8(a) end
local function wd(a) return p:read_u16(a) end
local function putb(a, v) p:write_u8(a, v); p:write_direct_u8(a, v) end

local Q = {}
local function at(f, fn) Q[#Q + 1] = { f = f, fn = fn } end
local function tap(f) at(f, function() coin:set_value(1) end); at(f + 4, function() coin:clear_value() end) end
local function pair(f) tap(f); tap(f + 8) end
local function hold(k, f, on, d) at(f, function() k:set_value(on and 1 or 0) end); if d then at(f + d, function() k:set_value(0) end) end end

local function apply()
  if VAR == '6' then                     -- so o gancho da ROM4 vira o codigo original
    poke16(0xe9962, 0x3639); poke16(0xe9964, 0x0080); poke16(0xe9966, 0x4020)
  elseif VAR == '7' then                 -- ROM4 e o stub vivo da ROM3 fora do caminho
    poke16(0xe9962, 0x3639); poke16(0xe9964, 0x0080); poke16(0xe9966, 0x4020)
    poke16(0x1bb4, 0x3039); poke16(0x1bb6, 0x0080); poke16(0x1bb8, 0x4020)
  end
  io.write(string.format('V19HK variante=%s rom4=%04x rom3=%04x\n', VAR, wd(0xe9962), wd(0x1bb4)))
  io.flush()
end

local TM = 0xff8dce
local frame, t0 = 0, nil
local wname, w_start, w_last, w_drops, airs, cur, hp0 = nil, 0, nil, 0, {}, nil, 0

local function W(n)
  if wname then
    local s = {}
    for _, v in ipairs(airs) do s[#s + 1] = tostring(v) end
    io.write(string.format('V19HK VAR=%s %-13s vblank=%-4d drops=%-3d VBlank/drop=%.2f airs=[%s] hp1=%d->%d st=%d pos=%d\n',
        VAR, wname, frame - w_start, w_drops, w_drops > 0 and (frame - w_start) / w_drops or 0,
        table.concat(s, ','), hp0, bt(0xff8478), bt(0xff3002), wd(0xff3008)))
    io.flush()
  end
  wname, w_start, w_last, w_drops, airs, cur, hp0 = n, frame, bt(TM), 0, {}, nil, bt(0xff8478)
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
    if wd(0xff8008) == 0x0a and frame > 3200 then t0 = frame; W('H1_sem_ghost'); io.write('V19HK LUTA ' .. frame .. '\n'); io.flush() end
    if frame > 90000 then manager.machine:exit() end
    return
  end
  local tm = bt(TM)
  if tm ~= w_last then w_drops = w_drops + 1; w_last = tm end
  local air = (wd(0xff8458) ~= 0x28)
  if air then cur = (cur or 0) + 1
  elseif cur then airs[#airs + 1] = cur; cur = nil end

  local rel = frame - t0
  if rel == 60 then
    -- P1 cola no boneco: anda para a direita ate encostar
    hold(in0.fields['P1 Right'], frame, true, 90)
    hold(P1U, frame + 250, true, 10)
  end
  if rel == 500 then W('H2_grava_hk'); putb(0xff3003, 1); pair(frame) end
  if rel == 560 then for i = 0, 55 do hold(P1HK, frame + i * 8, true, 5) end end
  if rel == 1100 then W('H3_toca_ghost'); tap(frame) end      -- TOCANDO com tudo vivo
  if rel == 1800 then W('H4_variante'); apply() end
  if rel == 1900 then tap(frame) end                          -- para
  if rel == 1960 then tap(frame) end                          -- toca de novo (agora sem o gancho)
  if rel == 2000 then hold(P1U, frame + 60, true, 10); hold(P1U, frame + 320, true, 10) end
  if rel == 2500 then W('H5_depois'); tap(frame); end
  if rel == 2700 then W('fim'); io.write('V19HK FIM\n'); io.flush(); manager.machine:exit() end
end)
