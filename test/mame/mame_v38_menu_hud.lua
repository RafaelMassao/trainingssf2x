-- Sonda V38-MENU-HUD: reproduz o relato do usuario ("desativar HUD e ativar as
-- hitbox o jogo reinicia").  Navega o menu com TOQUES REAIS de manche/botao:
-- aba MISC -> HUD = DESLIGADO -> cursor em HITBOX = LIGADO -> fecha -> deixa a
-- luta rodar e procura o reset (a palavra de estado 0xff8008 sai de 0x0a).
local TAG = os.getenv('V38_TAG') or 'v45'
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
say(string.format('%s chip carregado (%d B)\n', TAG, #raw))
local function b(a) return prog:read_u8(a) end
local function w(a) return prog:read_u16(a) end
local function sw(a) local v = w(a); if v >= 0x8000 then v = v - 0x10000 end; return v end

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local in0 = ports[':IN0']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local K = {
  up = in0.fields['P1 Up'], down = in0.fields['P1 Down'],
  left = in0.fields['P1 Left'], right = in0.fields['P1 Right'],
  b1 = in0.fields['P1 Button 1'], b2 = in0.fields['P1 Button 2'],
  b3 = in0.fields['P1 Button 3'],
}
local MENU_OPEN, MENU_SEL, MENU_TAB, MENU_FOCUS = 0xff7f07, 0xff7f08, 0xff7f12, 0xff7f09
local HUD_ON, HIT_ON = 0xff7f06, 0xff7f37
local PREV = 0xff7f19

local frame, tfight, rel, holds = 0, nil, {}, {}
local function pulse(k, n) k:set_value(1); rel[#rel + 1] = { k = k, at = frame + (n or 4) } end
local function hold(k, n) k:set_value(1); holds[#holds + 1] = { k = k, at = frame + n } end

local function estado(nm, t)
  say(string.format('%s t=%d %s OPEN=%d tab=%d sel=%d focus=%d HUD=%d HIT=%d lut=%04X PREV=%d 6A=(%d,%d,%d,%d)\n',
      TAG, t, nm, b(MENU_OPEN), b(MENU_TAB), b(MENU_SEL), b(MENU_FOCUS), b(HUD_ON), b(HIT_ON),
      w(0xff8008), w(PREV),
      sw(0xff88b2), sw(0xff88b4), sw(0xff88b6), sw(0xff88b8)))
end
local function foto(nm)
  manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. nm .. '.png')
  say('   SHOT ' .. nm .. '\n')
end

local perdido = nil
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
  if frame == 1240 then s2:set_value(1) end
  if frame == 1248 then s2:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10) end
  if w(0xff8008) == 0x0a and not tfight then
    tfight = frame
    prog:write_u8(0xff7f04, 0)
    prog:write_u8(HUD_ON, 1)
    prog:write_u8(0xff7f35, 0)
    prog:write_u8(HIT_ON, 0)
    say(string.format('%s LUTA %d\n', TAG, tfight))
  end
  if not tfight then return end
  local t = frame - tfight

  -- detecta o reset: 60 quadros fora do estado de luta = quebrou
  if t > 30 and b(0xff8008) ~= 0x0a and not perdido then
    perdido = t
    say(string.format('*** %s PERDEU O ESTADO DE LUTA em t=%d (lut=%04X HUD=%d HIT=%d PREV=%d)\n',
        TAG, t, w(0xff8008), b(HUD_ON), b(HIT_ON), w(PREV)))
    estado('quebra', t); foto('quebra')
  end
  if perdido and t > perdido + 40 and b(0xff8008) == 0x0a then
    say(string.format('   %s voltou a lutar em t=%d\n', TAG, t))
    estado('volta', t); foto('volta')
    perdido = nil
  end

  if t == 40 then estado('antes', t) end
  if t == 60 then hold(s1, 45) end            -- abre o menu de verdade (segurar START)
  if t == 130 then estado('aba0', t) end
  if t == 140 then pulse(K.b3) end            -- DUMMY
  if t == 170 then pulse(K.b3) end            -- MISC
  if t == 200 then estado('misc', t); foto('misc') end
  if t == 210 then pulse(K.right) end         -- HUD: LIGADO -> DESLIGADO
  if t == 235 then estado('hud-off', t); foto('hud-off') end
  if t == 245 then pulse(K.down) end          -- cursor em HITBOX
  if t == 260 then estado('cursor-hit', t) end
  if t == 270 then pulse(K.right) end         -- HITBOX: DESLIGADO -> LIGADO
  if t == 295 then estado('hit-on', t); foto('hit-on') end
  if t == 305 then pulse(K.b2) end            -- fecha
  if t == 330 then estado('fechado', t); foto('fechado') end
  -- deixa a luta seguir com P1 atacando, para dar trabalho ao caminho das caixas
  if t > 340 and t < 900 then
    if (t % 30) < 6 then pulse(K.b1, 30) end
    if (t % 120) < 40 then hold(K.right, 40) end
  end
  if t > 340 and (t % 60) == 0 then estado('andamento', t) end
  if t == 900 then estado('fim', t); foto('fim') end
  if t >= 940 then say(string.format('%s FIM perdido=%s HUD=%d HIT=%d PREV=%d\n',
      TAG, tostring(perdido), b(HUD_ON), b(HIT_ON), w(PREV)))
    LOG:close(); manager.machine:exit()
  end
  if frame > 22000 then say(TAG .. ' TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say(TAG .. ' inicio\n')
