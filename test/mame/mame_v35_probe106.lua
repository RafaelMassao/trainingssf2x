-- V35 PROBE 106 - que campos da vitima dizem, no quadro do golpe, que ele ja
-- estava em sequencia (combo) vs. sendo o primeiro golpe da sequencia?
-- Roda tudo em NORMAL (DIZZY_MODE=0) para nao alterar nada; so le.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v35/'
local LOG = io.open(OUT .. 'p106.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end end
local fh = io.open(CHIP, 'rb'); local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
say('P106 chip recarregado\n')

local P2 = 0xff884e
local function b8(a) return prog:read_u8(a) end
local function b16(a) return prog:read_u16(a) end

local ports = manager.machine.ioport.ports
local in2, in0 = ports[':IN2'], ports[':IN0']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local function f(name) return in0.fields[name] end
local r1, d1, u1, b1, b3 = f('P1 Right'), f('P1 Down'), f('P1 Up'), f('P1 Button 1'), f('P1 Button 3')
local dn2, lf2, bf2 = f('P2 Down'), f('P2 Left'), f('P2 Button 1')

-- fase: [inicio,fim) -> modo
local PH = { {90,170,'1-solo'}, {210,300,'2-combo'}, {340,430,'3-derruba'},
             {470,560,'4-pulo'}, {600,690,'5-baixo'}, {730,820,'6-anda'} }
local function phase(t)
  for _,p in ipairs(PH) do if t>=p[1] and t<p[2] then return p[3],p[1] end end
  return nil, nil end

local frame, tfight = 0, nil
local prev = {}
local function sig()
  return table.concat({b8(P2+0x03), b8(P2+0x49), b8(P2+0x55), b8(P2+0x123), b8(P2+0x124),
    b8(P2+0x143), b8(P2+0x14b), b8(P2+0x1f0), b16(P2+0x1f2), b16(P2+0x005c), b16(P2+0x005e),
    b8(P2+0x256), b8(P2+0x2b1), b16(P2+0x002a), b16(0xff842a)}, ',') end

emu.register_frame_done(function()
  frame = frame + 1
  if frame == 1100 then coin:set_value(1) end
  if frame == 1104 then coin:clear_value() end
  if frame == 1120 then coin:set_value(1) end
  if frame == 1124 then coin:clear_value() end
  if frame == 1160 then s1:set_value(1) end
  if frame == 1168 then s1:clear_value() end
  if frame == 1240 then s2:set_value(1) end
  if frame == 1248 then s2:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, 0x0a); prog:write_u8(0xff8bdf, 0x0a) end
  if b16(0xff8008) == 0x0a and not tfight then
    tfight = frame
    prog:write_u8(0xff7f04, 0)      -- NORMAL
    prog:write_u8(0xff7f00, 1)      -- vida P1 cheia
    prog:write_u8(0xff7f02, 1)      -- vida P2 cheia
    prog:write_u8(0xff7f03, 0)      -- medidor do boneco sem trava
    say(string.format('P106 LUTA %d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  local ph, t0 = phase(t)
  -- zerar inputs e reconfigurar por fase
  r1:clear_value(); d1:clear_value(); u1:clear_value(); b1:clear_value(); b3:clear_value()
  dn2:clear_value(); lf2:clear_value(); bf2:clear_value()
  if ph then
    if t - t0 < 26 then r1:set_value(1) end          -- fecha distancia no comeco
    local k = t - t0
    if ph == '1-solo' then
      if k % 40 < 3 then b1:set_value(1) end
    elseif ph == '2-combo' then
      if k % 8 < 3 then b1:set_value(1) end
    elseif ph == '3-derruba' then
      if k % 40 < 4 then d1:set_value(1); b3:set_value(1) end
    elseif ph == '4-pulo' then
      if k % 40 == 0 then u1:set_value(1) end
      if k % 40 >= 6 and k % 40 < 10 then b3:set_value(1) end
    elseif ph == '5-baixo' then
      dn2:set_value(1)                                -- boneco agachado
      if k % 40 < 3 then b1:set_value(1) end
    elseif ph == '6-anda' then
      lf2:set_value(1)                                -- boneco anda pra tras
      if k % 12 < 3 then b1:set_value(1) end
      if k % 12 >= 4 and k % 12 < 6 then r1:set_value(1) end
    end
  end
  local s = sig()
  if ph and (s ~= prev[1] or t % 5 == 0) then
    local v = {}
    for x in s:gmatch('[^,]+') do v[#v+1] = x end
    say(string.format('TR t=%d %-9s st=%s blk=%s atk=%s f=%s 124=%s 143=%s 14b=%s 1f0=%s 1f2=%s win=%s met=%s diz=%s step=%s hp2=%s hp1=%s\n',
      t, ph, v[1], v[2], v[3], v[4], v[5], v[6], v[7], v[8], v[9], v[10], v[11], v[12], v[13], v[14], v[15]))
  end
  prev[1] = s
  if t == 830 then say('P106 FIM\n'); manager.machine:exit() end
  if frame > 14000 then say('P106 TIMEOUT\n'); manager.machine:exit() end
end)
say('P106 inicio\n')
