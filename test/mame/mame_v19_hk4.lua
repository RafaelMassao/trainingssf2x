-- V19 HK4: prova funcional definitiva de que o chute FORTE gravado chega ao
-- boneco sem o gancho da ROM4.  Durante a tocada o P1 anda para frente (pressao)
-- e fica exposto: se o boneco executa o chute gravado, o P1 entra em estado de
-- hit (0xff8451 = 0x0e) e a vida cai.  Compara hook ROM4 OFF (chip V19) x ON.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local ROM10 = ROOT .. 'delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local _o = cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if _o then _o:write_direct_u16(a, v) end end
local raw = assert(io.open(ROM10, 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end

local ports = manager.machine.ioport.ports
local in0, in1, in2 = ports[':IN0'], ports[':IN1'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local P1R, P1HK = in0.fields['P1 Right'], in1.fields['P1 Button 6']
local function b(a) return p:read_u8(a) end
local function w(a) return p:read_u16(a) end
local function putb(a, v) p:write_u8(a, v); p:write_direct_u8(a, v) end

local ST1, ST2, HP1, HP2 = 0xff8451, 0xff8851, 0xff8478, 0xff8878
local GH_STATE, GH_FLAGS, GH_LEN, GH_POS, GH_ERR = 0xff3002, 0xff3003, 0xff3006, 0xff3008, 0xff3004

local Q, frame = {}, 0
local function at(f, fn) Q[#Q + 1] = { f = f, fn = fn } end
local function tap(f) at(f, function() coin:set_value(1) end) at(f + 4, function() coin:clear_value() end) end
local function pair(f) tap(f) tap(f + 8) end
local function on(f, k) at(f, function() k:set_value(1) end) end
local function off(f, k) at(f, function() k:clear_value() end) end

local win, w_start, hits1, hurt1, kick2, hkFrames, hp1_start, hp2_start
local hist1, hist2 = {}, {}
local function fmt_hist(h)
  local out = {}
  for k, v in pairs(h) do out[#out + 1] = string.format('%02x:%d', k, v) end
  table.sort(out)
  return table.concat(out, ' ')
end
local function close_win()
  if win then
    io.write(string.format('V19HK4 %-13s vb=%-5d hp1=%d->%-4d hp2=%d->%-4d P1_HIT=%-4d P1_hurt=%-5d P2_KICKST=%-4d HKinj=%-5d d=%d->%-4d st=%d len=%d err=%d\n',
      win, frame - w_start, hp1_start, b(HP1), hp2_start, b(HP2), hits1, hurt1, kick2, hkFrames,
      0, w(0xff8854) - w(0xff8454), b(GH_STATE), w(GH_LEN), b(GH_ERR)))
    io.write(string.format('V19HK4 %-13s estados_P1[%s] estados_P2[%s]\n', win, fmt_hist(hist1), fmt_hist(hist2)))
    io.flush()
  end
end
local function open_win(n)
  close_win()
  win, w_start, hits1, hurt1, kick2, hkFrames = n, frame, 0, 0, 0, 0
  hp1_start, hp2_start = b(HP1), b(HP2)
  hist1, hist2 = {}, {}
end

local prev_hp1, prev_st1, prev_st2 = 127, 0, 0
local function set_hook(mode)
  if mode == 'ON' then
    poke16(0xe9962, 0x4ef9); poke16(0xe9964, 0x0038); poke16(0xe9966, 0x3e52)
  else
    poke16(0xe9962, 0x3639); poke16(0xe9964, 0x0080); poke16(0xe9966, 0x4020)
  end
  io.write(string.format('V19HK4 gancho_ROM4=%s bytes=%04x %04x %04x\n', mode,
    p:read_direct_u16(0xe9962), p:read_direct_u16(0xe9964), p:read_direct_u16(0xe9966)))
  io.flush()
end

local phase, t0 = 'boot', nil
emu.register_frame_done(function()
  frame = frame + 1
  for j = #Q, 1, -1 do
    if frame >= Q[j].f then Q[j].fn(); table.remove(Q, j) end
  end

  if phase == 'boot' then
    if frame == 1100 or frame == 1120 then tap(frame) end
    if frame == 1160 then on(frame, s1) off(frame + 8, s1) end
    if frame == 1240 then on(frame, s2) off(frame + 8, s2) putb(0xff87df, 0x0a) putb(0xff8bdf, 0x0a) end
    if w(0xff8008) == 0x0a and frame > 3200 then
      putb(0xff7950, 0); putb(0xff7952, 0)
      phase, t0 = 'fight', frame
      io.write(string.format('V19HK4 LUTA f=%d x1=%d x2=%d hp1=%d hp2=%d\n', frame, w(0xff8454), w(0xff8854), b(HP1), b(HP2)))
      io.flush()
      set_hook('OFF')
      open_win('P0_aproxima')
    end
    if frame > 90000 then io.write('V19HK4 FAIL_NOFIGHT\n'); io.flush(); manager.machine:exit() end
    return
  end

  local rel = frame - t0
  if rel == 60 then on(frame, P1R) end                                   -- cola
  if rel == 240 then off(frame, P1R) end
  if rel == 260 then putb(GH_FLAGS, 1) pair(frame + 4) open_win('P1_controle_parado') end
  if rel == 300 then on(frame, P1R) end                                  -- anda para tras do boneco? nao: frente
  if rel == 340 then
    for k = 0, 21 do on(frame + k * 24, P1HK) off(frame + k * 24 + 12, P1HK) end
  end
  if rel == 560 then off(frame, P1HK) end
  if rel == 900 then off(frame, P1R) end
  if rel == 940 then tap(frame) open_win('P2_toca_OFF') end              -- para de gravar -> toca
  if rel == 960 then on(frame, P1R) end                                  -- pressao de P1 durante a tocada
  if rel == 1560 then off(frame, P1R) tap(frame) open_win('P3_entre') end
  if rel == 1600 then on(frame, P1R) end
  if rel == 1700 then off(frame, P1R) end
  if rel == 1760 then set_hook('ON') open_win('P4_toca_ON') end
  if rel == 1780 then tap(frame) on(frame + 20, P1R) end
  if rel == 2400 then off(frame, P1R) tap(frame) open_win('P5_parado') end
  if rel == 2640 then open_win('fim') io.write('V19HK4 FIM\n') io.flush(); manager.machine:exit() end

  local hp1, st1, st2 = b(HP1), b(ST1), b(ST2)
  if hp1 ~= prev_hp1 then if hp1 < prev_hp1 then hits1 = hits1 + 1 end prev_hp1 = hp1 end
  if st1 ~= prev_st1 then if st1 == 0x0e then hurt1 = hurt1 + 1 end prev_st1 = st1 end
  if st2 ~= prev_st2 then if st2 == 0x0c or st2 == 0x08 then kick2 = kick2 + 1 end prev_st2 = st2 end
  hist1[st1] = (hist1[st1] or 0) + 1
  hist2[st2] = (hist2[st2] or 0) + 1
  if math.floor(b(0xff808a) / 4) % 2 == 1 then hkFrames = hkFrames + 1 end
end)
