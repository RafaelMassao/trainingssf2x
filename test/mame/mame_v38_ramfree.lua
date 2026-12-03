-- SONDAS V38-RAMFREE: caada por RAM que o jogo NAO usa, para alojar o estado
-- das caixas (a V38 atual usa 0xFF7F60..0xFF7FA0 e isso COLIDE com dados do
-- jogo: EST leria 240, C1/C2 244/246).
-- Metodo: o chumbo 0x5A so e escrito DEPOIS que a luta nasceu (assim o boot, a
-- selecao e o attract nao podem ser estragados pela sonda).  Depois, a cada
-- fase, lemos de volta e marcamos qualquer byte que saiu do padrao.  No fim
-- imprimo os runs de bytes que aguentaram tudo, e o maior deles.
local TAG = os.getenv('V38_TAG') or 'v51'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local CHIP = os.getenv('V37_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
os.execute('mkdir -p ' .. OUT)
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end
end
local fh = io.open(CHIP, 'rb')
local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
local function b(a) return prog:read_u8(a) end
local function w(a) return prog:read_u16(a) end

local A0 = tonumber(os.getenv('V38_A0') or 'ff7f40', 16)
local A1 = tonumber(os.getenv('V38_A1') or 'ff7fdf', 16)
local N = A1 - A0 + 1
local viol, primeira = {}, {}
local ports = manager.machine.ioport.ports
local in2, in0 = ports[':IN2'], ports[':IN0']
local coin, s1 = in2.fields['Coin 1'], in2.fields['1 Player Start']
local f = in0.fields
local K = {
  up = f['P1 Up'], down = f['P1 Down'], left = f['P1 Left'], right = f['P1 Right'],
  b1 = f['P1 Button 1'], b2 = f['P1 Button 2'], b3 = f['P1 Button 3'],
}
local frame, tfight, rel, holds = 0, nil, {}, {}
local function pulse(k, n) k:set_value(1); rel[#rel + 1] = { k = k, at = frame + (n or 4) } end
local function hold(k, n) k:set_value(1); holds[#holds + 1] = { k = k, at = frame + n } end
local function chumba(q)
  for a = A0, A1 do if q or b(a) ~= 0x5a then prog:write_u8(a, 0x5a) end end
end
local function vistoria(nm)
  local ruins, ln = 0, {}
  for a = A0, A1 do
    if b(a) ~= 0x5a then
      ruins = ruins + 1
      viol[a - A0] = 1
      if not primeira[a - A0] then primeira[a - A0] = nm end
      if #ln < 24 then ln[#ln + 1] = string.format('%04X', a) end
    end
  end
  say(string.format('   VISTORIA %-16s lut=%04X ruins=%d  ex: %s\n', nm, w(0xff8008), ruins, table.concat(ln, ' ')))
  chumba()                          -- re-arma o padrao para a proxima fase
end
local function runs_livres(nm)
  local livres, out, cur = 0, {}, nil
  for i = 0, N - 1 do
    if not viol[i] then
      livres = livres + 1
      if cur == nil then cur = i end
    else
      if cur then out[#out + 1] = { A0 + cur, A0 + i - 1 } end
      cur = nil
    end
  end
  if cur then out[#out + 1] = { A0 + cur, A0 + N - 1 } end
  table.sort(out, function(x, y) return (x[2] - x[1]) > (y[2] - y[1]) end)
  local s = {}
  for i = 1, math.min(8, #out) do
    s[#s + 1] = string.format('%04X..%04X(%d)', out[i][1], out[i][2], out[i][2] - out[i][1] + 1)
  end
  say(string.format('%s %s LIVRES=%d/%d  %s\n', TAG, nm, livres, N, table.concat(s, ' ')))
end

emu.register_frame_done(function()
  frame = frame + 1
  for i = #rel, 1, -1 do if frame >= rel[i].at then rel[i].k:clear_value(); table.remove(rel, i) end end
  for i = #holds, 1, -1 do if frame >= holds[i].at then holds[i].k:clear_value(); table.remove(holds, i) end end
  if frame == 1100 then coin:set_value(1) end
  if frame == 1104 then coin:clear_value() end
  if frame == 1120 then coin:set_value(1) end
  if frame == 1124 then coin:clear_value() end
  if frame == 1160 then s1:set_value(1) end
  if frame == 1168 then s1:clear_value() end
  if frame == 1240 then in2.fields['2 Players Start']:set_value(1) end
  if frame == 1248 then in2.fields['2 Players Start']:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10) end
  if w(0xff8008) == 0x0a and not tfight then
    tfight = frame
    prog:write_u8(0xff7f04, 0)
    prog:write_u8(0xff7f35, 0)
    chumba(true)
    say(string.format('%s LUTA %d chumbo %04X..%04X\n', TAG, tfight, A0, A1))
  end
  if not tfight then return end
  local t = frame - tfight

  if t == 60 then vistoria('luta-pe') end
  -- trabalho: socos, chutes, pulo+especial, agarrão, defesa
  if t > 70 and t < 400 then
    if (t % 20) < 3 then pulse(K.b1, 18) end
    if (t % 40) == 12 then pulse(K.b2, 22) end
    if (t % 60) == 30 then hold(K.up, 20); pulse(K.b3, 24) end
    if (t % 80) == 50 then hold(K.left, 40); pulse(K.b1, 40) end
    if (t % 100) == 70 then hold(K.down, 30); pulse(K.b3, 30) end
  end
  if t == 200 then vistoria('luta-golpes') end
  if t == 380 then vistoria('luta-especial') end
  -- menu: abre, vai em MISC, desliga HUD, liga HITBOX, fecha
  if t == 420 then hold(s1, 45) end
  if t == 500 then pulse(K.b3) end
  if t == 530 then pulse(K.b3) end
  if t == 560 then vistoria('menu-misc') end
  if t == 570 then pulse(K.right) end
  if t == 600 then vistoria('menu-hud-off') end
  if t == 610 then pulse(K.down) end
  if t == 630 then pulse(K.right) end
  if t == 660 then vistoria('menu-hit-on') end
  if t == 670 then pulse(K.b2) end
  if t == 740 then vistoria('apos-fechar') end
  -- volta a lutar com HUD off + HITBOX on
  if t > 760 and t < 1000 then
    if (t % 20) < 3 then pulse(K.b1, 18) end
    if (t % 90) == 40 then hold(K.right, 40) end
  end
  if t == 900 then vistoria('luta-hud0-hit1') end
  -- ghost: 2 toques gravam, 1 toque reproduz
  if t == 940 then pulse(coin, 3) end
  if t == 948 then pulse(coin, 3) end
  if t > 960 and t < 1060 then
    if (t % 18) < 3 then pulse(K.b1, 16) end
    if (t % 50) == 25 then hold(K.right, 18) end
  end
  if t == 1080 then vistoria('ghost-grava') end
  if t == 1090 then pulse(coin, 3) end
  if t == 1200 then vistoria('ghost-replay') end
  if t == 1300 then vistoria('fim') end
  if t == 1330 then
    runs_livres('FINAL')
    local l = {}
    for i = 0, N - 1 do if viol[i] then l[#l + 1] = string.format('%04X:%s', A0 + i, primeira[i]) end end
    say('   USADOS PELO JOGO: ' .. table.concat(l, ' ') .. '\n')
    say(TAG .. ' FIM\n')
    LOG:close(); manager.machine:exit()
  end
  if frame > 26000 then say(TAG .. ' TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say(TAG .. ' inicio\n')
