-- Sonda V38-MENU-HUD2: pinar QUAL fechamento de menu derruba a luta.
-- Passo A: HUD=DESLIGADO, HITBOX continua DESLIGADO -> fecha -> espera 150 q.
-- Passo B: reabre, HITBOX=LIGADO -> fecha -> espera 150 q.
-- Loga o word de estado da luta (0xff8008) e as nossas chaves TODO quadro no
-- intervalo do fechamento, entao o frame exato do reset fica no log.
local TAG = os.getenv('V38_TAG') or 'v46'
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
local K = {
  up = in0.fields['P1 Up'], down = in0.fields['P1 Down'],
  left = in0.fields['P1 Left'], right = in0.fields['P1 Right'],
  b1 = in0.fields['P1 Button 1'], b2 = in0.fields['P1 Button 2'],
  b3 = in0.fields['P1 Button 3'],
}
local MENU_OPEN, MENU_SEL, MENU_TAB = 0xff7f07, 0xff7f08, 0xff7f12
local HUD_ON, HIT_ON, PREV, SENT = 0xff7f06, 0xff7f37, 0xff7f19, 0xff7f3b
local PLOW = 0xff7fb8          -- word: rastro do pool baixo (se subir muito, o trim escreve longe)

local DBGH = tonumber(os.getenv('V38_DBGH') or '0')
local frame, tfight, rel, holds = 0, nil, {}, {}
local function pulse(k, n) k:set_value(1); rel[#rel + 1] = { k = k, at = frame + (n or 4) } end
local function hold(k, n) k:set_value(1); holds[#holds + 1] = { k = k, at = frame + n } end
local function linha(nm, t)
  say(string.format('%s t=%d %-10s lut=%04X open=%d tab=%d sel=%d HUD=%d HIT=%d PREV=%d SENT=%02X PLOW=%d DBG=%02X C1=%d C2=%d EST=%d SP=%06X\n',
      TAG, t, nm, w(0xff8008), b(MENU_OPEN), b(MENU_TAB), b(MENU_SEL), b(HUD_ON), b(HIT_ON),
      b(PREV), b(SENT), w(PLOW), b(0xff7f92), b(0xff7f93), b(0xff7f94), b(0xff7f8b), prog:read_u32(0xff7fd8)))
end

-- janela de log por quadro (fechamento A e B)
local J = {}
local function janela(a, b2) J[#J + 1] = { a, b2 } end
local function na_janela(t)
  for _, x in ipairs(J) do if t >= x[1] and t <= x[2] then return true end end
  return false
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
    prog:write_u8(HUD_ON, 1)
    prog:write_u8(0xff7f35, 0)
    prog:write_u8(HIT_ON, 0)
    say(string.format('%s LUTA %d\n', TAG, tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  if na_janela(t) then linha('q', t) end

  -- Passo A: HUD desligado, HITBOX fica desligado
  if t == 60 then hold(s1, 45) end
  if t == 140 then pulse(K.b3) end
  if t == 170 then pulse(K.b3) end          -- aba MISC
  if t == 210 then linha('A:misc', t) end
  if t == 220 then pulse(K.right) end       -- HUD -> DESLIGADO
  if t == 250 then linha('A:hud-off', t) end
  if t == 255 and DBGH ~= 0 then prog:write_u8(0xff7f92, DBGH); say(string.format('%s poke DBG=%02X\n', TAG, DBGH)) end
  if t == 260 then pulse(K.b2) end          -- fecha SEM hitbox
  if t == 256 then janela(256, 300) end
  if t == 420 then linha('A:fim', t) end

  -- Passo B: reabre e liga HITBOX com HUD desligado
  if t == 440 then hold(s1, 45) end
  if t == 520 then pulse(K.b3) end
  if t == 550 then pulse(K.b3) end
  if t == 590 then linha('B:misc', t) end
  if t == 600 then pulse(K.down) end        -- cursor em HITBOX
  if t == 620 then pulse(K.right) end       -- HITBOX -> LIGADO
  if t == 650 then linha('B:hit-on', t) end
  if t == 660 then pulse(K.b2) end          -- fecha COM hitbox + hud off
  if t == 670 then janela(670, 700) end
  if t == 830 then linha('B:fim', t); say(TAG .. ' FIM\n'); LOG:close(); manager.machine:exit() end
  if frame > 24000 then say(TAG .. ' TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say(TAG .. ' inicio\n')
