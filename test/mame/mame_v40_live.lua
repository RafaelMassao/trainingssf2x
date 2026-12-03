-- V40k: TESTE DE VIDA.  O que a regula do pulo nunca disse e o usuario sentiu:
-- com o guarda do painel ligado (GH_V40_PG=1) a partida pode CONGELAR, e um jogo
-- congelado engana a metrica (o Y para, o pulo vira 9, PREV satura em 179).
-- Aqui perguntamos direto ao jogo: o relogio de animacao ainda anda? Os lutadores
-- ainda tem Y variavel? O estado da partida mudou?  Fases pelo RAM (mesmos bytes
-- que o menu escreve): V38_FASE=00/10/01/11.
local TAG = os.getenv('V38_TAG') or 'live'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local CHIP = os.getenv('V37_CHIP') or '/tmp/chip_s7.bin'
local FASE = os.getenv('V38_FASE') or '11'
local LOGW = io.open(OUT .. 'live_' .. TAG .. '.log', 'w')
local function say(s) LOGW:write(s); LOGW:flush() end

local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end
end
local fh = io.open(CHIP, 'rb')
if not fh then say('SEM CHIP ' .. CHIP .. '\n'); LOGW:close(); manager.machine:exit() return end
local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end

local function b(a) return prog:read_u8(a) end
local function w(a) return prog:read_u16(a) end
local function l(a) return prog:read_u32(a) end
local ports = manager.machine.ioport.ports
local in2, in0 = ports[':IN2'], ports[':IN0']
local coin, s1 = in2.fields['Coin 1'], in2.fields['1 Player Start']
local UP = in0.fields['P1 Up']
local RT = in0.fields['P1 Right']

local HUD_ON, HIT_ON, MENU_OPEN, SENT = 0xff7f06, 0xff7f37, 0xff7f07, 0xff7f3b
local TICK, PREV, LIM, SIGC = 0xff801c, 0xff7f19, 0xff7fb0, 0xff7f60 + 20
local SIGSENT = 0xff7f60 + 24
local P1Y, P2Y, P1X, P2X = 0xff8458, 0xff8858, 0xff8454, 0xff8854
local P1ST, P2ST = 0xff8400, 0xff8800

local FH, FT = tonumber(FASE:sub(1,1)), tonumber(FASE:sub(2,2))
local frame, tfight, mark = 0, nil, nil
local t0, y1set, y2set, x1lo, x1hi, dead = 0, {}, {}, 99999, -1, 0
local function reset()
  y1set, y2set = {}, {}
  x1lo, x1hi, dead = 99999, -1, 0
  t0 = w(TICK)
end
emu.register_frame_done(function()
  frame = frame + 1
  if frame == 1100 then coin:set_value(1) end
  if frame == 1104 then coin:clear_value() end
  if frame == 1120 then coin:set_value(1) end
  if frame == 1124 then coin:clear_value() end
  if frame == 1160 then s1:set_value(1) end
  if frame == 1168 then s1:clear_value() end
  if frame == 1240 then in2.fields['2 Players Start']:set_value(1) end
  if frame == 1248 then in2.fields['2 Players Start']:clear_value() end
  if frame == 1250 then
    prog:write_u8(0xff87df, tonumber(os.getenv('V38_P1') or '10'))
    prog:write_u8(0xff8bdf, tonumber(os.getenv('V38_P2') or '10'))
  end
  if w(0xff8008) ~= 0x0a then return end
  if not tfight then
    tfight = frame
    prog:write_u8(SENT, 0xa5)
    prog:write_u8(HUD_ON, FH); prog:write_u8(HIT_ON, FT)
    reset()
    prog:write_u32(SIGSENT, 0xbeef7777)
    say(TAG .. ' FASE ' .. FASE .. ' LUTA ' .. tfight .. ' chip ' .. CHIP .. '\n')
  end
  if frame <= tfight + 20 then return end
  -- andadura do relogio de animacao: se o jogo congela, ele para de andar
  local t = w(TICK)
  if t ~= t0 then dead = 0 else dead = dead + 1 end
  t0 = t
  y1set[w(P1Y)] = true; y2set[w(P2Y)] = true
  local x = w(P1X)
  if x < x1lo then x1lo = x end
  if x > x1hi then x1hi = x end
  if frame == tfight + 600 then
    local n1, n2 = 0, 0
    for _ in pairs(y1set) do n1 = n1 + 1 end
    for _ in pairs(y2set) do n2 = n2 + 1 end
    say(string.format('%s VIDA fase=%s frames=600 estado=%04x tick_parou_ha=%d Y1_distintos=%d Y2_distintos=%d X1=[%d,%d] LIM=%06x SIGC=%06x SENT=%08x PREV=%d CH_P2=%02x\n',
        TAG, FASE, w(0xff8008), dead, n1, n2, x1lo, x1hi, l(LIM), l(SIGC), l(SIGSENT), b(PREV), b(0xff87df)))
    if dead >= 30 then say(TAG .. ' >>> CONGELADO <<<\n') else say(TAG .. ' >>> VIVO <<<\n') end
    local ok, err = pcall(function()
      manager.machine.screens[':screen']:snapshot(OUT .. 'vida_' .. TAG .. '.png')
    end)
    say(TAG .. ' SNAPSHOT ' .. tostring(ok) .. ' ' .. tostring(err) .. '\n')
    LOGW:close(); manager.machine:exit()
  end
  if frame > tfight + 20000 then say(TAG .. ' TIMEOUT\n'); LOGW:close(); manager.machine:exit() end
end)
say(TAG .. ' inicio\n')
