-- Sonda V38-MENU-HUD3 (rodadas v59..): prova de ACEITACAO dos dois bugs.
--  1) navegar o menu com inputs REAIS ate MISC e desligar HUD, fechar, e then
--     religar e LIGAR HITBOX com HUD desligado -> a luta NAO pode resetar;
--  2) com HUD=0 as caixas tem de aparecer (histograma de attr no pool + PNG);
--  3) trava do agarrão amarelo: um poke simples nos campos de throw do P2 tem
--     de manter o retangulo amarelo vivo por ~30 quadros (antes durava 1).
-- A navegacao e feita por feedback (le MENU_TAB / MENU_SEL), nao por contagem
-- fixa de toques: assim ela nao descobre quando o menu lembra da aba anterior.
local TAG = os.getenv('V38_TAG') or 'v59'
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
local HUD_ON, HIT_ON, SENT, PREV = 0xff7f06, 0xff7f37, 0xff7f3b, 0xff7f19
local PLOW, SP = 0xff7fb8, 0xff7fd8
local P1B, P2B = 0xff844e, 0xff884e
local frame, tfight, rel, holds = 0, nil, {}, {}
local function pulse(k, n) k:set_value(1); rel[#rel + 1] = { k = k, at = frame + (n or 4) } end
local function hold(k, n) k:set_value(1); holds[#holds + 1] = { k = k, at = frame + n } end
local function linha(nm, t)
  say(string.format('%s t=%d %-12s lut=%04X open=%d tab=%d sel=%d HUD=%d HIT=%d PREV=%d PLOW=%d SENT=%02X SP=%06X\n',
      TAG, t, nm, w(0xff8008), b(MENU_OPEN), b(MENU_TAB), b(MENU_SEL), b(HUD_ON), b(HIT_ON),
      b(PREV), w(PLOW), b(SENT), prog:read_u32(SP)))
end
-- maquina de navegacao: alvo = (aba, linha) e SO aperta o botao se o valor da
-- linha ainda nao e o desejado (apertar de proposito desligava o HITBOX).
local nav = nil   -- {nome=, tab=, sel=, espera=, feito=}
-- Aperta UMA vez, sempre: checar o valor da linha enquanto o menu esta aberto
-- nao funciona (a 0xFF7F06 e do nosso bloco e o menu mexe nela no desenho --
-- medido em v60: o NAV leu 0, nao apertou, e depois do fechar HUD estava 1).
local function para(nm, tab, sel)
  nav = { nome = nm, tab = tab, sel = sel, espera = 0, feito = false }
  say(TAG .. ' NAV ' .. nm .. ' -> aba ' .. tab .. ' linha ' .. sel .. '\n')
end
local function navega(t)
  if not nav then return end
  if nav.espera > 0 then nav.espera = nav.espera - 1; return end
  if b(MENU_OPEN) == 0 then return end
  if b(MENU_TAB) ~= nav.tab then
    pulse(K.b3); nav.espera = 16; return
  end
  if b(MENU_SEL) ~= nav.sel then
    if nav.sel > b(MENU_SEL) then pulse(K.down) else pulse(K.up) end
    nav.espera = 16; return
  end
  if not nav.feito then
    nav.feito = true
    say(TAG .. ' NAV ' .. nav.nome .. ' apertou direita t=' .. t ..
        ' (antes HUD=' .. b(HUD_ON) .. ' HIT=' .. b(HIT_ON) .. ')\n')
    pulse(K.right); nav.espera = 16
  end
end

-- histograma de azulejos das caixas no pool 800..1023 (banco B = exibido)
local function cores(nm, t)
  local hist, n = {}, 0
  for i = 800, 1023 do
    local a = 0x708000 + i * 8
    local tt = w(a + 4)
    if tt == 0xf273 or tt == 0xf2a8 then
      local at = w(a + 6)
      hist[at] = (hist[at] or 0) + 1
      n = n + 1
    end
  end
  local s = {}
  for k, v in pairs(hist) do s[#s + 1] = string.format('attr%04X=%d', k, v) end
  table.sort(s)
  say(string.format('%s t=%d CORES %-14s azulejos=%d  %s\n', TAG, t, nm, n, table.concat(s, ' ')))
  return n
end

local am = {}        -- medicoes da trava amarela
local function foto(nm, t)
  manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. nm .. '.png')
  say(TAG .. ' SHOT ' .. nm .. ' t=' .. t .. '\n')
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

  -- fase A: menu -> HITBOX LIGADO (uma linha abaixo), fecha.  HUD continua 1.
  if t == 60 then hold(s1, 45) end
  if t == 130 then para('hit-on', 2, 1) end
  if t == 260 then pulse(K.b2); say(TAG .. ' fecha A\n') end
  if t == 320 then linha('A:baseline', t); cores('A:baseline', t); foto('A-hud1', t) end
  -- fase B: menu -> HUD DESLIGADO (o caminho que resetava), fecha e mede
  if t == 420 then hold(s1, 45) end
  if t == 490 then para('hud-off', 2, 0) end
  if t == 620 then pulse(K.b2); say(TAG .. ' fecha B\n') end
  if t == 650 then linha('B:fechado', t) end
  if t > 660 and t < 900 then
    if (t % 22) < 3 then pulse(K.b1, 16) end
    if (t % 22) == 12 then pulse(K.b2, 16) end
    if (t % 55) == 30 then hold(K.right, 26) end
    if (t % 70) == 45 then hold(K.down, 20); pulse(K.b3, 22) end
  end
  if t == 720 then cores('B:hud0-lutando', t); foto('B-hud0', t); linha('B:720', t) end
  if t == 800 then cores('B:hud0-2', t); foto('B-hud0b', t) end
  if t == 880 then linha('B:estavel', t) end
  -- fase C: trava do amarelo -- UM poke nos campos de throw do P2 e a caixa
  -- tem de sobreviver ~30 quadros (antes durava 1 quadro)
  if t == 980 then
    prog:write_u16(P2B + 0x64, 0x0020)
    prog:write_u16(P2B + 0x66, 0x0010)
    prog:write_u16(P2B + 0x68, 0x0025)
    prog:write_u16(P2B + 0x6A, 0x003C)
    am.at = t
    say(TAG .. ' POKE throw do P2 t=' .. t .. ' HIT=' .. b(HIT_ON) .. ' HUD=' .. b(HUD_ON) .. '\n')
  end
  if am.at then
    for _, dd in ipairs({ 1, 4, 10, 20, 29, 34, 45 }) do
      if t == am.at + dd then
        cores('C:am+' .. dd, t)
        if dd == 29 then foto('C-am29', t) end
        if dd == 45 then foto('C-am45', t) end
      end
    end
  end
  -- limpa os campos: a trava nao pode recarregar e o amarelo tem de sumir
  if t == 980 + 40 then
    prog:write_u16(P2B + 0x64, 0); prog:write_u16(P2B + 0x66, 0)
    prog:write_u16(P2B + 0x68, 0); prog:write_u16(P2B + 0x6A, 0)
    say(TAG .. ' ZERO campos t=' .. t .. '\n')
  end
  for _, dd in ipairs({ 45, 55, 75 }) do
    if t == 980 + dd then cores('C:pos-zero+' .. dd, t); foto('C-pos' .. dd, t) end
  end
  if t == 1070 then linha('C:fim', t) end
  if t == 1120 then
    say(TAG .. ' FIM\n'); LOG:close(); manager.machine:exit()
  end
  if frame > 26000 then say(TAG .. ' TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say(TAG .. ' inicio\n')
