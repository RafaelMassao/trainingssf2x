-- Sonda V40-A (v68scan): ACHAR o "tick" do jogo.
-- Varre a RAM de trabalho 0xFF6000..0xFF8FFF quadro a quadro e procura enderecos
-- que somam +1 em quase todos os quadros (contadores de VBlank/animacao) ou que
-- somam -1 devagar (relogio do round).  Serve de relogio para medir se o MOTOR do
-- jogo esta atrasando quando HUD e HITBOX estao ligados juntos.
local TAG = os.getenv('V38_TAG') or 'v68scan'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local CHIP = os.getenv('V37_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end
end
local fh = io.open(CHIP, 'rb'); local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
local function b(a) return prog:read_u8(a) end
local function w(a) return prog:read_u16(a) end
local ports = manager.machine.ioport.ports
local in2, in0 = ports[':IN2'], ports[':IN0']
local coin, s1 = in2.fields['Coin 1'], in2.fields['1 Player Start']
local K = { up = in0.fields['P1 Up'], down = in0.fields['P1 Down'],
  left = in0.fields['P1 Left'], right = in0.fields['P1 Right'],
  b1 = in0.fields['P1 Button 1'], b2 = in0.fields['P1 Button 2'], b3 = in0.fields['P1 Button 3'] }
local LO, HI = 0xff6000, 0xff8fff
local N = HI - LO + 1
local prev, up, dn, seen = nil, {}, {}, {}
for i = 0, N - 1 do up[i] = 0; dn[i] = 0 end
local frame, tfight, rel = 0, nil, {}
local function pulse(k, n) k:set_value(1); rel[#rel + 1] = { k = k, at = frame + (n or 4) } end
local function snap()
  local s = {}
  for i = 0, N - 1 do s[i] = b(LO + i) end
  return s
end
emu.register_frame_done(function()
  frame = frame + 1
  for i = #rel, 1, -1 do if frame >= rel[i].at then rel[i].k:clear_value(); table.remove(rel, i) end end
  if frame == 1100 then coin:set_value(1) end
  if frame == 1104 then coin:clear_value() end
  if frame == 1120 then coin:set_value(1) end
  if frame == 1124 then coin:clear_value() end
  if frame == 1160 then s1:set_value(1) end
  if frame == 1168 then s1:clear_value() end
  if frame == 1240 then in2.fields['2 Players Start']:set_value(1) end
  if frame == 1248 then in2.fields['2 Players Start']:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10) end
  if w(0xff8008) == 0x0a and not tfight then tfight = frame; say(TAG .. ' LUTA ' .. tfight .. '\n') end
  if not tfight then return end
  local t = frame - tfight
  -- luta igual o tempo todo (jab + andar) para o custo do JOGO ser constante
  if (t % 20) < 3 then pulse(K.b1, 14) end
  if (t % 60) == 25 then pulse(K.right, 24) end
  local s = snap()
  if prev then
    for i = 0, N - 1 do
      local d = (s[i] - prev[i]) % 256
      if d == 1 then up[i] = up[i] + 1 elseif d == 255 then dn[i] = dn[i] + 1 end
    end
  end
  prev = s
  if t >= 300 then
    -- ordena os candidatos por regularidade
    local cand = {}
    for i = 0, N - 1 do
      if up[i] >= 40 or (dn[i] >= 3 and dn[i] <= 40) then
        cand[#cand + 1] = { a = LO + i, u = up[i], d = dn[i], v = prev[i] }
      end
    end
    table.sort(cand, function(x, y) return x.u > y.u end)
    say(TAG .. ' CANDIDATOS tick=+1 (janela de ' .. t .. ' quadros)\n')
    for k = 1, math.min(40, #cand) do
      local c = cand[k]
      say(string.format('  +%d  %06X up=%d dn=%d val=%d (%02X)\n', 1, c.a, c.u, c.d, c.v, c.v))
    end
    table.sort(cand, function(x, y) return x.d > y.d end)
    say(TAG .. ' CANDIDATOS tick=-1 (relogio/lifetime)\n')
    for k = 1, math.min(20, #cand) do
      local c = cand[k]
      if c.d > 0 then say(string.format('  -1  %06X dn=%d up=%d val=%d (%02X)\n', c.a, c.d, c.u, c.v, c.v)) end
    end
    say(TAG .. ' FIM\n'); LOG:close(); manager.machine:exit()
  end
  if frame > 30000 then say(TAG .. ' TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say(TAG .. ' inicio varredura\n')
