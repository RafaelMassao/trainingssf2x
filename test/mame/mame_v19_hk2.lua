-- V19 HK2: PROVA FUNCIONAL de que, sem o gancho da ROM4, o ghost ainda entrega
-- o CHUTE FORTE gravado.  Roteiro:
--   1) cola no boneco (P1 anda para a direita ate ficar em distancia de alcance)
--   2) controle: P1 fica 100% parado e a vida nao pode cair
--   3) PLIM-PLIM (par de 8 frames) para GRAVAR spam de HK
--   4) para de gravar, P1 continua parado, 1 ficha para TOCAR em loop
--   5) se a vida do P1 cair aqui, o HK gravado chegou ao boneco de verdade
--   6) ficha para parar; vida deve congelar
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local ROM10 = ROOT .. 'delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'

local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local _o = cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if _o then _o:write_direct_u16(a, v) end end
local raw = assert(io.open(ROM10, 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
assert(p:read_direct_u16(0x782a0) == 0x4ef9, 'ROM3 sem hook')
io.write(string.format('V19HK2 rom4_bytes=%04x %04x %04x (esperado 3639 0080 4020 = original)\n',
  p:read_direct_u16(0xe9962), p:read_direct_u16(0xe9964), p:read_direct_u16(0xe9966)))

local ports = manager.machine.ioport.ports
local in0, in1, in2 = ports[':IN0'], ports[':IN1'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local P1R, P1HK = in0.fields['P1 Right'], in1.fields['P1 Button 6']
local function b(a) return p:read_u8(a) end
local function w(a) return p:read_u16(a) end
local function putb(a, v) p:write_u8(a, v); p:write_direct_u8(a, v) end

local GH_STATE, GH_FLAGS, GH_LEN, GH_POS, GH_SEQ, GH_ERR = 0xff3002, 0xff3003, 0xff3006, 0xff3008, 0xff300c, 0xff3004
local MIRRORA, MIRRORB = 0xff808a, 0xff808b
local X1, X2, HP1, HP2 = 0xff8454, 0xff8854, 0xff8478, 0xff8878
local P1KEYS = { P1R, P1HK }

local Q, frame = {}, 0
local function at(f, fn) Q[#Q + 1] = { f = f, fn = fn } end
local function tap(f) at(f, function() coin:set_value(1) end); at(f + 4, function() coin:clear_value() end) end
local function pair(f) tap(f); tap(f + 8) end
local function holdon(f, k) at(f, function() k:set_value(1) end) end
local function holdoff(f, k) at(f, function() k:clear_value() end) end

local win, w_start, hits, hkbit_seen, presses, hp_start = nil, 0, 0, 0, 0, 127
local prev_hp1 = 127
local function report(n)
  if win then
    io.write(string.format('V19HK2 %-14s vblank=%-5d hp1=%d->%-3d quedas=%-3d HKespelhado=%-5d estado=%d len=%d pos=%d seq=%d err=%d\n',
      win, frame - w_start, hp_start, b(HP1), hits, hkbit_seen, b(GH_STATE), w(GH_LEN), w(GH_POS), w(GH_SEQ), b(GH_ERR)))
    io.flush()
  end
  win, w_start, hits, hkbit_seen, presses, hp_start, prev_hp1 = n, frame, 0, 0, 0, b(HP1), b(HP1)
end

local phase, t0, walk_until = 'boot', nil, nil
emu.register_frame_done(function()
  frame = frame + 1
  for j = #Q, 1, -1 do
    if frame >= Q[j].f then Q[j].fn(); table.remove(Q, j) end
  end

  if phase == 'boot' then
    if frame == 1100 or frame == 1120 then tap(frame) end
    if frame == 1160 then holdon(frame, s1); holdoff(frame + 8, s1) end
    if frame == 1240 then holdon(frame, s2); holdoff(frame + 8, s2); putb(0xff87df, 0x0a); putb(0xff8bdf, 0x0a) end
    if w(0xff8008) == 0x0a and frame > 3200 then
      putb(0xff7950, 0); putb(0xff7952, 0)   -- sem reversal: so queremos ver o chute gravado
      phase, t0 = 'fight', frame
      io.write(string.format('V19HK2 LUTA f=%d x1=%d x2=%d hp1=%d hp2=%d\n', frame, w(X1), w(X2), b(HP1), b(HP2)))
      io.flush()
      report('K1_aproxima')
    end
    if frame > 90000 then io.write('V19HK2 FAIL_NOFIGHT\n'); io.flush(); manager.machine:exit() end
    return
  end

  local rel = frame - t0
  -- 1) andar ate o alcance: segura direita e solta quando a distancia ficar <= 70
  if rel == 40 then walk_until = rel + 900; holdon(frame, P1R) end
  if walk_until and rel >= walk_until then holdoff(0 + frame, P1R); walk_until = nil end
  local d = w(X2) - w(X1)
  if walk_until and (d <= 70 or d < 0) then
    holdoff(frame, P1R); walk_until = nil
    io.write(string.format('V19HK2 COLA rel=%d x1=%d x2=%d d=%d\n', rel, w(X1), w(X2), d)); io.flush()
    report('K2_controle_p1_parado')
  end

  -- 2) controle: P1 parado, nada de ghost; vida nao pode cair
  if rel == 320 then
    putb(GH_FLAGS, 1)                 -- loop ligado
    pair(frame + 4)                  -- PLIM-PLIM: gravar
    report('K3_grava_hk')
  end
  -- 3) gravar spam de HK: 12 frames apertado, 12 solto
  if rel == 360 then
    for k = 0, 33 do
      holdon(frame + k * 24, P1HK)
      holdoff(frame + k * 24 + 12, P1HK)
    end
  end
  if rel == 1200 then holdoff(frame, P1HK); holdoff(frame, P1R) end
  -- 4) para de gravar e depois toca em loop, com P1 100% parado
  if rel == 1240 then tap(frame); report('K4_pos_gravacao') end
  if rel == 1320 then report('K5_tocando_loop'); tap(frame) end
  if rel == 2200 then report('K6_parou'); tap(frame) end
  if rel == 2900 then report('K7_fim'); io.write('V19HK2 FIM\n'); io.flush(); manager.machine:exit() end

  -- contadores por janela
  local hp = b(HP1)
  if hp ~= prev_hp1 then hits = hits + 1; prev_hp1 = hp end
  if math.floor(b(MIRRORA) / 4) % 2 == 1 then hkbit_seen = hkbit_seen + 1 end
end)
