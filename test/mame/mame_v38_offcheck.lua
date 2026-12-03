-- Sonda V38-OFFCHECK (rodada v66): a pergunta e uma só.
--   Depois de DESLIGAR o HITBOX pelo menu, com a luta EM ANDAMENTO (lut=0x0a,
--   sem KO), os azulejos das caixas somem da fila e da tela?
-- A sonda navega com inputs reais (HUD fica LIGADO para o painel do Boxer chamar
-- o trim, depois desliga, depois desliga o HITBOX) e fotografa +2/+4/+8/+16
-- quadros depois do fechar.  Conta os codigos de traco (0xF273/0xF2A8) no pool
-- 800..1023 dos dois bancos, que e a unica medicao que nao depende de palpite.
local TAG = os.getenv('V38_TAG') or 'v66'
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
local ports = manager.machine.ioport.ports
local in2, in0 = ports[':IN2'], ports[':IN0']
local coin, s1 = in2.fields['Coin 1'], in2.fields['1 Player Start']
local f = in0.fields
local K = {
  up = f['P1 Up'], down = f['P1 Down'], left = f['P1 Left'], right = f['P1 Right'],
  b1 = f['P1 Button 1'], b2 = f['P1 Button 2'], b3 = f['P1 Button 3'],
}
local MENU_OPEN, MENU_SEL, MENU_TAB = 0xff7f07, 0xff7f08, 0xff7f12
local HUD_ON, HIT_ON, SENT, PREV = 0xff7f07, 0xff7f08, 0xff7f12, 0xff7f19
local PLOW = 0xff7fb8
local frame, tfight, rel, holds = 0, nil, {}, {}
local function pulse(k, n) k:set_value(1); rel[#rel + 1] = { k = k, at = frame + (n or 4) } end
local function hold(k, n) k:set_value(1); holds[#holds + 1] = { k = k, at = frame + n } end

-- enderecos REAIS do bloco do modulo (equates em tools/v37_boxes.inc)
local A_HUD, A_HIT, A_TAB, A_SEL, A_OPEN = 0xff7f06, 0xff7f37, 0xff7f12, 0xff7f08, 0xff7f07
local A_BANK, A_EST, A_DBG, A_C1, A_C2, A_C3 = 0xff7f8a, 0xff7f8b, 0xff7f92, 0xff7f93, 0xff7f94, 0xff7f95
local function linha(nm, t)
  say(string.format('%s t=%d %-14s lut=%04X open=%d tab=%d sel=%d HUD=%d HIT=%d EST=%d BANK=%d PLOW=%d DBG=%d C=%d/%d/%d PREV=%d\n',
      TAG, t, nm, w(0xff8008), b(A_OPEN), b(A_TAB), b(A_SEL), b(A_HUD), b(A_HIT), b(A_EST), b(A_BANK),
      w(PLOW), b(A_DBG), b(A_C1), b(A_C2), b(A_C3), b(0xff7f19)))
end
local nav = nil
local function para(nm, tab, sel)
  nav = { nome = nm, tab = tab, sel = sel, espera = 0, feito = false }
  say(TAG .. ' NAV ' .. nm .. ' -> aba ' .. tab .. ' linha ' .. sel .. '\n')
end
local function navega(t)
  if not nav then return end
  if nav.espera > 0 then nav.espera = nav.espera - 1; return end
  if b(A_OPEN) == 0 then return end
  if b(A_TAB) ~= nav.tab then pulse(K.b3); nav.espera = 16; return end
  if b(A_SEL) ~= nav.sel then
    if nav.sel > b(A_SEL) then pulse(K.down) else pulse(K.up) end
    nav.espera = 16; return
  end
  if not nav.feito then
    nav.feito = true
    say(TAG .. ' NAV ' .. nav.nome .. ' apertou direita t=' .. t ..
        ' (antes HUD=' .. b(A_HUD) .. ' HIT=' .. b(A_HIT) .. ')\n')
    pulse(K.right); nav.espera = 16
  end
end
-- conagem de azulejos de traco nos DOIS bancos (banco B e o exibido)
local function cores(nm, t)
  local nh, nb, hist = 0, 0, {}
  for i = 800, 1023 do
    for _, base in ipairs({ 0x700000, 0x708000 }) do
      local a = base + i * 8
      local tt = w(a + 4)
      if tt == 0xf273 or tt == 0xf2a8 then
        if base == 0x700000 then nb = nb + 1 else nh = nh + 1 end
        local at = w(a + 6)
        hist[at] = (hist[at] or 0) + 1
      end
    end
  end
  local s = {}
  for k, v in pairs(hist) do s[#s + 1] = string.format('attr%04X=%d', k, v) end
  table.sort(s)
  say(string.format('%s t=%d TRACOS %-16s bancoA=%d bancoB(exibido)=%d  %s\n',
      TAG, t, nm, nb, nh, table.concat(s, ' ')))
  return nh
end
-- pode de pixels que sao EXATAMENTE as nossas seis canetas, direto do PNG
local function taca(foto, nm)
  say(TAG .. ' SHOT ' .. nm .. ' -> ' .. foto .. '\n')
end
local function foto(nm, t)
  manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. nm .. '.png')
  taca(OUT .. TAG .. '-' .. nm .. '.png', nm .. ' t=' .. t)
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
    say(string.format('%s LUTA %d\n', TAG, tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  navega(t)
  -- fase 1: LIGAR HITBOX (HUD continua ligado) e conferir que ha tracos
  if t == 60 then hold(s1, 45) end
  if t == 130 then para('hit-on', 2, 1) end
  if t == 260 then pulse(K.b2); say(TAG .. ' fecha 1\n') end
  if t == 300 then linha('1:hit-on', t); cores('1:hit-on', t); foto('1-hit-on', t) end
  -- fase 2: desligar HUD, fechar, continuar lutando com as caixas ligadas
  if t == 420 then hold(s1, 45) end
  if t == 490 then para('hud-off', 2, 0) end
  if t == 620 then pulse(K.b2); say(TAG .. ' fecha 2\n') end
  if t > 640 and t < 760 then
    if (t % 22) < 3 then pulse(K.b1, 16) end
    if (t % 55) == 30 then hold(K.right, 26) end
  end
  if t == 700 then linha('2:hud0-hit1', t); cores('2:hud0-hit1', t); foto('2-hud0-hit1', t) end
  -- fase 3: DESLIGAR HITBOX pelo menu, fechar e medir +2/+4/+8/+16 quadros
  if t == 820 then hold(s1, 45) end
  if t == 890 then para('hit-off', 2, 1) end
  if t == 1020 then pulse(K.b2); say(TAG .. ' fecha 3 (HITBOX desligada)\n') end
  if t == 1030 then linha('3:logo-fechou', t) end
  if t == 1032 then cores('3:+2', t); foto('3-off-mais2', t) end
  if t == 1034 then cores('3:+4', t); foto('3-off-mais4', t) end
  if t == 1038 then cores('3:+8', t); foto('3-off-mais8', t) end
  if t == 1046 then cores('3:+16', t); foto('3-off-mais16', t) end
  if t > 1020 and t < 1200 then
    if (t % 20) < 3 then pulse(K.b1, 16) end
    if (t % 40) == 12 then hold(K.right, 24) end
  end
  if t == 1120 then linha('3:lutando', t); cores('3:lutando', t); foto('3-lutando', t) end
  -- fase 4: religar (prova de que o off nao quebr nada) e conferir de novo
  if t == 1240 then hold(s1, 45) end
  if t == 1310 then para('hit-on-de-novo', 2, 1) end
  if t == 1440 then pulse(K.b2); say(TAG .. ' fecha 4\n') end
  if t == 1500 then linha('4:religada', t); cores('4:religada', t); foto('4-religada', t) end
  if t == 1560 then
    linha('fim', t); cores('fim', t)
    say(TAG .. ' FIM\n'); LOG:close(); manager.machine:exit()
  end
  if frame > 26000 then say(TAG .. ' TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say(TAG .. ' inicio\n')
