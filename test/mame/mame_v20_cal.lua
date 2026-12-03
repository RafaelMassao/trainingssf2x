-- V20 PROBE 19 - calibrar V20_STEP_M / V20_STEP_L com o round vivo
--
-- Descoberta que motivou esta sonda: as fases B..G das sondas 16/17 nao tinham
-- golpe nenhum porque o TIMER do round expirava (o script do POF congela
-- 0xFF8DCE = 0x9928, linhas 36-40, e reabastece a vida em 0xFF8478/0xFF847A e
-- 0xFF8878/0xFF887A, linhas 60-71).  Sem isso a luta entra em fim de round e o
-- stun nunca acumula.
--
-- Aqui: trava tempo/vida, da HK no boneco com cadencia fixa e grava, no quadro
-- em que o golpe conecta, a janela completa de stun do P2 (+0x5A..+0x60) e o
-- flag de dizzy (+0x123).  O pico do medidor ate o dizzy da a escala da barra.
local CHIP = (os.getenv('V20_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10')
local OUT = (os.getenv('V20_OUT') or '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v20/')
local TAG = (os.getenv('V20_TAG') or 'cal')
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end

local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function r8(a) return prog:read_u8(a) end
local function r16(a) return prog:read_u16(a) end
local function w8(a, v) prog:write_u8(a, v) end
local function w16(a, v) prog:write_u16(a, v) end
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end
end
local fh = io.open(CHIP, 'rb')
local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
say('CAL chip ' .. CHIP .. '\n')

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local HK = ports[':IN1'].fields['P1 Button 6']
local Q = {}
local function at(f, fn) Q[#Q + 1] = { f = f, fn = fn } end
at(1100, function() coin:set_value(1) end); at(1104, function() coin:clear_value() end)
at(1120, function() coin:set_value(1) end); at(1124, function() coin:clear_value() end)
at(1160, function() s1:set_value(1) end);   at(1168, function() s1:clear_value() end)
at(1240, function() s2:set_value(1) end);   at(1248, function() s2:clear_value() end)
at(1250, function() w8(0xff87df, 0x0a); w8(0xff8bdf, 0x0a) end)

local frame, tfight = 0, nil
local hits, cycles = 0, 0
local peak = {}
local function ler(prefix)
  local v = { a = r8(0xff8852), b = r8(0xff8853), c = r16(0xff88aa),
              d = r16(0xff88ac), e = r16(0xff88ae), f = r8(0xff88af) }
  for k, x in pairs(v) do peak[k] = math.max(peak[k] or 0, x) end
  say(string.format('%s t=%d +5A=%02X +5B=%02X +5C(w)=%04X +5E(w)=%04X +5F=%02X '
      .. 'dizzy=%02X st=%02X\n', prefix, frame, v.a, v.b, v.c, v.d, v.e,
      r8(0xff8971), r8(0xff8851)))
end
local function bate()
  hits = hits + 1
  local p1x, p2x = r16(0xff8454), r16(0xff8854)
  local side = (p2x >= p1x) and 1 or -1
  w16(0xff8854, (p1x + side * 34) & 0xffff)
  HK:set_value(1)
  at(frame + 6, function() HK:clear_value(); ler('CAL pos') end)
  at(frame + 14, function()
    if r8(0xff8971) ~= 0 then
      cycles = cycles + 1
      say(string.format('CAL DIZZY #%d depois de %d golpes (hits=%d) '
          .. '+5C=%04X +5E=%04X +5F=%02X\n', cycles, hits, hits,
          r16(0xff88ac), r16(0xff88ae), r8(0xff88ad)))
      at(frame + 200, function() hits = 0 end)   -- espera levantar e recomeca
    end
  end)
end

emu.register_frame_done(function()
  frame = frame + 1
  for j = #Q, 1, -1 do
    if frame >= Q[j].f then local e = table.remove(Q, j); pcall(e.fn) end
  end
  if prog:read_u16(0xff8008) == 0x000a and not tfight then
    tfight = frame
    w8(0xff7f04, 0)          -- STUN normal: queremos o valor vivo
    w8(0xff7f06, 1)          -- HUD ligado
    say(string.format('CAL LUTA frame=%d\n', frame))
  end
  if not tfight then return end
  -- tempo e vida travados (POF 36-40 e 60-71)
  w16(0xff8dce, 0x9928)
  w16(0xff8478, 0x0090); w16(0xff847a, 0x0090)
  w16(0xff8878, 0x0090); w16(0xff887a, 0x0090)
  local t = frame - tfight
  if t >= 300 and t <= 4200 and (t - 300) % 34 == 0 then bate() end
  if frame % 600 == 0 then
    say(string.format('CAL ..t=%d hits=%d dizzy=%d global=%04X st=%02X\n',
        t, hits, cycles, r16(0xff8008), r8(0xff8851)))
  end
  if t >= 4400 or cycles >= 6 then
    local s = 'CAL PICOS: '
    for _, k in ipairs({ 'a', 'b', 'c', 'd', 'e', 'f' }) do
      s = s .. k .. '=' .. (peak[k] or 0) .. ' '
    end
    say(s .. string.format('\nCAL FIM hits=%d dizzy=%d\n', hits, cycles))
    manager.machine:exit()
  end
  if frame > 12000 then say('CAL TIMEOUT\n'); manager.machine:exit() end
end)
say('CAL inicio\n')
