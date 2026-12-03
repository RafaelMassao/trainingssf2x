-- V19 HK5: o gancho da ROM4 remove pressoes de HK do stream injetado?
-- Grava 12 pressoes de chute forte (12 frames apertado / 12 solto) sem direcao.
-- Toca duas vezes: com o gancho OFF (chip V19) e com o gancho ON (poke em tempo
-- de execucao).  Conta EPISODIOS (0->1 com duracao >= 6) no byte espelho que o
-- jogo ve (0xff808a bit 2), a duracao media, e quantas vezes o boneco entrou em
-- estado de ataque (0x0a) e o P1 em hitstun (0x0e).  Se os episodios batem com
-- as 12 pressoes gravadas nos dois casos, a remocao do gancho e inocua.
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

local ST1, ST2, HKBIT = 0xff8451, 0xff8851, 0xff808a
local GH_STATE, GH_FLAGS, GH_LEN, GH_ERR = 0xff3002, 0xff3003, 0xff3006, 0xff3004

local Q, frame = {}, 0
local function at(f, fn) Q[#Q + 1] = { f = f, fn = fn } end
local function tap(f) at(f, function() coin:set_value(1) end) at(f + 4, function() coin:clear_value() end) end
local function pair(f) tap(f) tap(f + 8) end
local function on(f, k) at(f, function() k:set_value(1) end) end
local function off(f, k) at(f, function() k:clear_value() end) end

local ep, eplen, cur_len, on_frames = 0, {}, 0, 0
local atk2, hurt1, prev1, prev2, win, w_start = 0, 0, 0, 0, nil, 0
local function close_win()
  if not win then return end
  local s, tot, n = {}, 0, 0
  for _, v in ipairs(eplen) do s[#s + 1] = tostring(v); tot = tot + v; n = n + 1 end
  io.write(string.format('V19HK4b %-12s vb=%-5d EPISODIOS_HK=%-3d duracoes=[%s] media=%.1f frames_ON=%-5d P2_ataque=%-4d P1_hitstun=%-4d st=%d len=%d err=%d\n',
    win, frame - w_start, ep, table.concat(s, ','), n > 0 and tot / n or 0, on_frames, atk2, hurt1,
    b(GH_STATE), w(GH_LEN), b(GH_ERR)))
  io.flush()
end
local function open_win(n)
  close_win()
  win, w_start, ep, eplen, cur_len, on_frames, atk2, hurt1 = n, frame, 0, {}, 0, 0, 0, 0
end

local function set_hook(mode)
  if mode == 'ON' then
    poke16(0xe9962, 0x4ef9); poke16(0xe9964, 0x0038); poke16(0xe9966, 0x3e52)
  else
    poke16(0xe9962, 0x3639); poke16(0xe9964, 0x0080); poke16(0xe9966, 0x4020)
  end
  io.write(string.format('V19HK4b gancho_ROM4=%s bytes=%04x\n', mode, p:read_direct_u16(0xe9962))); io.flush()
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
      io.write(string.format('V19HK4b LUTA f=%d x1=%d x2=%d\n', frame, w(0xff8454), w(0xff8854))); io.flush()
      set_hook('OFF')
      open_win('Q0_aproxima')
    end
    if frame > 90000 then io.write('V19HK4b FAIL_NOFIGHT\n'); io.flush(); manager.machine:exit() end
    return
  end

  local rel = frame - t0
  if rel == 40 then on(frame, P1R) end
  if rel == 210 then off(frame, P1R) end
  if rel == 240 then putb(GH_FLAGS, 1) pair(frame + 4) open_win('Q1_grava') end
  if rel == 300 then
    for k = 0, 11 do on(frame + k * 30, P1HK) off(frame + k * 30 + 12, P1HK) end
  end
  if rel == 680 then off(frame, P1HK) end
  if rel == 720 then tap(frame) open_win('Q2_toca_OFF') end
  if rel == 1200 then tap(frame) open_win('Q3_entre') end
  if rel == 1400 then set_hook('ON') open_win('Q4_toca_ON') end
  if rel == 1420 then tap(frame) end
  if rel == 1900 then tap(frame) open_win('Q5_parado') end
  if rel == 2100 then open_win('fim') io.write('V19HK4b FIM\n'); io.flush(); manager.machine:exit() end

  local hk = math.floor(b(HKBIT) / 4) % 2 == 1
  if hk then
    on_frames = on_frames + 1
    if cur_len == 0 then ep = ep + 1 end
    cur_len = cur_len + 1
  elseif cur_len > 0 then
    if cur_len >= 6 then eplen[#eplen + 1] = cur_len end
    cur_len = 0
  end
  local st2 = b(ST2)
  if st2 ~= prev2 then if st2 == 0x0a then atk2 = atk2 + 1 end prev2 = st2 end
  local st1 = b(ST1)
  if st1 ~= prev1 then if st1 == 0x0e then hurt1 = hurt1 + 1 end prev1 = st1 end
end)
