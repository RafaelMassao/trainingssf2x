-- V19 HK3: A/B funcional do gancho da ROM4 (0xE9962) durante a TOCADA do ghost.
-- Grava uma vez [anda para a direita + spam de chute forte] e reproduce a mesma
-- gravacao duas vezes: R1 com o gancho OFF (chip V19) e R2 com o gancho ON
-- (poke do jmp de volta em tempo de execucao).  Conta quantos chutes do boneco
-- acertaram o P1 (quedas de vida do P1) e a distancia no fim de cada fase.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local ROM10 = ROOT .. 'delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'

local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local _o = cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if _o then _o:write_direct_u16(a, v) end end
local raw = assert(io.open(ROM10, 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
assert(p:read_direct_u16(0x782a0) == 0x4ef9, 'ROM3 sem hook')

local ports = manager.machine.ioport.ports
local in0, in1, in2 = ports[':IN0'], ports[':IN1'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local P1R, P1HK = in0.fields['P1 Right'], in1.fields['P1 Button 6']
local function b(a) return p:read_u8(a) end
local function w(a) return p:read_u16(a) end
local function putb(a, v) p:write_u8(a, v); p:write_direct_u8(a, v) end

local GH_STATE, GH_FLAGS, GH_LEN, GH_POS = 0xff3002, 0xff3003, 0xff3006, 0xff3008
local GH_SEQ, GH_ERR, GH_FRESH = 0xff300c, 0xff3004, 0xff3012
local MIRRORA = 0xff808a
local X1, X2, HP1, HP2 = 0xff8454, 0xff8854, 0xff8478, 0xff8878
local S16, S4E = 0x4ef9, 0x0038

local Q, frame = {}, 0
local function at(f, fn) Q[#Q + 1] = { f = f, fn = fn } end
local function tap(f) at(f, function() coin:set_value(1) end); at(f + 4, function() coin:clear_value() end) end
local function pair(f) tap(f); tap(f + 8) end
local function on(f, k) at(f, function() k:set_value(1) end) end
local function off(f, k) at(f, function() k:clear_value() end) end

local win, w_start, drops, hkFrames, hp_start, hp2_start, dist_start = nil, 0, 0, 0, 127, 127, 0
local prev_hp1, prev_hp2, drops2 = 127, 127, 0
local function close_win()
  if not win then return end
  io.write(string.format('V19HK3 %-12s vb=%-5d hp1=%d->%-4d ACERTOS_NO_P1=%-3d hp2=%d->%-4d quedas_p2=%-3d HKinj=%-5d d=%d->%-4d st=%d len=%d pos=%d err=%d\n',
    win, frame - w_start, hp_start, b(HP1), drops, hp2_start, b(HP2), drops2, hkFrames,
    dist_start, w(X2) - w(X1), b(GH_STATE), w(GH_LEN), w(GH_POS), b(GH_ERR)))
  io.flush()
end
local function open_win(n)
  close_win()
  win, w_start, drops, hkFrames, dist_start = n, frame, 0, 0, w(X2) - w(X1)
  hp_start, prev_hp1, prev_hp2, drops2, hp2_start = b(HP1), b(HP1), b(HP2), 0, b(HP2)
end

local hook = 'OFF'
local function set_hook(mode)
  hook = mode
  if mode == 'ON' then
    poke16(0xe9962, 0x4ef9); poke16(0xe9964, 0x0038); poke16(0xe9966, 0x3e52)
  else
    poke16(0xe9962, 0x3639); poke16(0xe9964, 0x0080); poke16(0xe9966, 0x4020)
  end
  io.write(string.format('V19HK3 gancho_ROM4=%s bytes=%04x %04x %04x\n', hook,
    p:read_direct_u16(0xe9962), p:read_direct_u16(0xe9964), p:read_direct_u16(0xe9966)))
  io.flush()
end

local phase, t0, walking = 'boot', nil, false

emu.register_frame_done(function()
  frame = frame + 1
  for j = #Q, 1, -1 do
    if frame >= Q[j].f then Q[j].fn(); table.remove(Q, j) end
  end

  if phase == 'boot' then
    if frame == 1100 or frame == 1120 then tap(frame) end
    if frame == 1160 then on(frame, s1); off(frame + 8, s1) end
    if frame == 1240 then on(frame, s2); off(frame + 8, s2); putb(0xff87df, 0x0a); putb(0xff8bdf, 0x0a) end
    if w(0xff8008) == 0x0a and frame > 3200 then
      putb(0xff7950, 0); putb(0xff7952, 0)
      phase, t0, phase_rel = 'fight', frame, 0
      io.write(string.format('V19HK3 LUTA f=%d x1=%d x2=%d\n', frame, w(X1), w(X2))); io.flush()
      set_hook('OFF')
      open_win('P0_aproxima')
    end
    if frame > 90000 then io.write('V19HK3 FAIL_NOFIGHT\n'); io.flush(); manager.machine:exit() end
    return
  end

  local rel = frame - t0
  phase_rel = rel
  local d = w(X2) - w(X1)

  -- aproxima: segura direita ate colar (ou estourar o prazo)
  if walking and (d <= walking.lim or rel >= walking.until_rel) then
    off(frame, P1R); walking = false
    io.write(string.format('V19HK3 distancia=%d em rel=%d\n', d, rel)); io.flush()
  end

  if rel == 120 then putb(GH_FLAGS, 1); pair(frame + 4); open_win('P1_grava') end
  if rel == 160 then on(frame, P1R); off(frame + 45, P1R) end     -- grava um avanco curto
  if rel == 220 then for k = 0, 24 do on(frame + k * 24, P1HK); off(frame + k * 24 + 12, P1HK) end end
  if rel == 860 then off(frame, P1HK); off(frame, P1R) end
  if rel == 900 then tap(frame); open_win('P2_toca_OFF') end       -- para de gravar -> toca
  if rel == 1500 then tap(frame); open_win('P3_reaproxima') end    -- para a tocada
  if rel == 1520 then on(frame, P1R); off(frame + 200, P1R) end
  if rel == 1760 then set_hook('ON'); open_win('P4_toca_ON') end
  if rel == 1780 then tap(frame) end                                -- toca de novo
  if rel == 2360 then tap(frame); open_win('P5_parado') end
  if rel == 2600 then open_win('fim'); io.write('V19HK3 FIM\n'); io.flush(); manager.machine:exit() end

  local hp = b(HP1)
  if hp ~= prev_hp1 then if hp < prev_hp1 then drops = drops + 1 end; prev_hp1 = hp end
  local hp2 = b(HP2)
  if hp2 ~= prev_hp2 then if hp2 < prev_hp2 then drops2 = drops2 + 1 end; prev_hp2 = hp2 end
  if math.floor(b(MIRRORA) / 4) % 2 == 1 then hkFrames = hkFrames + 1 end
end)
