-- V19 HK6: a gravacao e a mesma; tocada com o gancho da ROM4 OFF (chip V19) e
-- ON (poke em tempo de execucao).  A assinatura do golpe e o ponteiro de
-- animacao do objeto do boneco (word em 0xff8864 = objeto+0x16), que nao depende
-- de distancia nem de dano.  Compara com o que o P1 produz ao apertar 12 vezes
-- de verdade (controle positivo do metrico).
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

local AN1, AN2, ST1, ST2 = 0xff846a, 0xff886a, 0xff8451, 0xff8851
local GH_STATE, GH_FLAGS, GH_LEN, GH_ERR, GH_POS = 0xff3002, 0xff3003, 0xff3006, 0xff3004, 0xff3008

local Q, frame = {}, 0
local function at(f, fn) Q[#Q + 1] = { f = f, fn = fn } end
local function tap(f) at(f, function() coin:set_value(1) end) at(f + 4, function() coin:clear_value() end) end
local function pair(f) tap(f) tap(f + 8) end
local function on(f, k) at(f, function() k:set_value(1) end) end
local function off(f, k) at(f, function() k:clear_value() end) end

local GH_SEQ = 0xff300c
local win, w_start, tr2, tr1, val2, prev2, prev1, hist2, seq_start
local function close_win()
  if not win then return end
  local out, n = {}, 0
  for k, v in pairs(hist2) do if v >= 3 then out[#out + 1] = string.format('%04x:%d', k, v); n = n + 1 end end
  table.sort(out, function(a, c) return tonumber(a:sub(6)) > tonumber(c:sub(6)) end)
  local dseq = w(GH_SEQ) - seq_start
  if dseq < 0 then dseq = dseq + 65536 end
  local dp = w(GH_POS) - pos_start
  if dp < 0 then dp = dp + w(GH_LEN) + 1 end
  io.write(string.format('V19HK6 %-12s vb=%-5d ticks=%-5d TRANS_P2=%-4d passos=%-5d por100passos=%-6.1f TRANS_P1=%-4d st=%d len=%d pos=%d err=%d top=%d [%s]\n',
    win, frame - w_start, dseq, tr2, dp, dp > 0 and tr2 * 100 / dp or 0, tr1,
    b(GH_STATE), w(GH_LEN), w(GH_POS), b(GH_ERR), n, table.concat(out, ' ')))
  io.flush()
end
local function open_win(n)
  close_win()
  win, w_start, tr2, tr1, val2, prev2, prev1, hist2, seq_start, pos_start = n, frame, 0, 0, 0, w(AN2), w(AN1), {}, w(GH_SEQ), w(GH_POS)
end

local function set_hook(mode)
  if mode == 'ON' then
    poke16(0xe9962, 0x4ef9); poke16(0xe9964, 0x0038); poke16(0xe9966, 0x3e52)
  else
    poke16(0xe9962, 0x3639); poke16(0xe9964, 0x0080); poke16(0xe9966, 0x4020)
  end
  io.write(string.format('V19HK6 gancho_ROM4=%s bytes=%04x\n', mode, p:read_direct_u16(0xe9962))); io.flush()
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
      io.write(string.format('V19HK6 LUTA f=%d x1=%d x2=%d\n', frame, w(0xff8454), w(0xff8854))); io.flush()
      set_hook('OFF')
      open_win('R0_aproxima')
    end
    if frame > 90000 then io.write('V19HK6 FAIL_NOFIGHT\n'); io.flush(); manager.machine:exit() end
    return
  end

  local rel = frame - t0
  if rel == 40 then on(frame, P1R) end
  if rel == 200 then off(frame, P1R) end
  if rel == 240 then putb(GH_FLAGS, 1) pair(frame + 4) open_win('R1_grava_12hk') end
  if rel == 300 then
    for k = 0, 11 do on(frame + k * 30, P1HK) off(frame + k * 30 + 12, P1HK) end
  end
  if rel == 680 then off(frame, P1HK) end
  if rel == 720 then tap(frame) open_win('R2_toca_OFF') end
  if rel == 1260 then tap(frame) open_win('R3_entre') end
  if rel == 1460 then set_hook('ON') open_win('R4_toca_ON') end
  if rel == 1480 then tap(frame) end
  if rel == 2020 then tap(frame) open_win('R5_parado') end
  if rel == 2260 then open_win('fim') io.write('V19HK6 FIM\n'); io.flush(); manager.machine:exit() end

  local a2, a1 = w(AN2), w(AN1)
  if a2 ~= prev2 then tr2 = tr2 + 1; prev2 = a2 end
  if a1 ~= prev1 then tr1 = tr1 + 1; prev1 = a1 end
  hist2[a2] = (hist2[a2] or 0) + 1
end)
