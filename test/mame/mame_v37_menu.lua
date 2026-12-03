-- Sonda V37-MENU: valida a aba MISC (titulo, duas linhas, LIGA/DESLIGA,
-- teto de cursor sem dar a volta, persistencia de HITBOX_ON depois de fechar)
-- e confere que as caixas continuam desenhando com o menu fechado.
-- Metodos (todos ja validados na sonda P102 da V35):
--   glifos(): reconstroi o texto a partir dos codigos de fonte na fila;
--   pecas(): varre a fila atras dos azulejos do painel/moldura;
--   fotos nomeadas; pulsos de manche/botao de verdade (sem poke de MENU_TAB).
local CHIP = os.getenv('V37_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local TAG = os.getenv('V37_MTAG') or 'v37m'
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

local PECAS = { [0xF270] = 'xadrez', [0xF273] = 'hairH', [0xF2A8] = 'hairV' }
local function glifos(base, span)
  local por = {}
  for i = 0, span do
    local a = base + i * 8
    local code = prog:read_u16(a + 4)
    if code >= 0x8020 and code <= 0x805a then
      local y = prog:read_u16(a + 2)
      por[y] = por[y] or {}
      table.insert(por[y], { x = prog:read_u16(a) - 0xe000, ch = string.char(code - 0x8000) })
    end
  end
  local ys = {}
  for y in pairs(por) do ys[#ys + 1] = y end
  table.sort(ys)
  local out = {}
  for _, y in ipairs(ys) do
    local l = por[y]
    table.sort(l, function(p, q) return p.x < q.x end)
    local s, prev = '', nil
    for _, e in ipairs(l) do
      if prev and e.x > prev + 8 then s = s .. '~' end
      s = s .. e.ch
      prev = e.x
    end
    out[#out + 1] = string.format('y%02X[%s]', y, s)
  end
  return table.concat(out, ' ')
end
local function pecas(base, span)
  local n = {}
  for i = 0, span do
    local a = base + i * 8
    local code = prog:read_u16(a + 4)
    if PECAS[code] and prog:read_u16(a) >= 0xe000 then
      n[code] = (n[code] or 0) + 1
    end
  end
  local s = {}
  for c, k in pairs(n) do s[#s + 1] = string.format('%s=%d', PECAS[c], k) end
  table.sort(s)
  return table.concat(s, ' ')
end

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
local HIT_ON, DIR_CAPTURE = 0xff7f37, 0xff7f35
local REC, INI, CUT, MIROK = 0xff7f21, 0xff7f22, 0xff7f23, 0xff7f2c

local frame, tfight, rel, holds = 0, nil, {}, {}
local function pulse(k, n) k:set_value(1); rel[#rel + 1] = { k = k, at = frame + (n or 4) } end
local function hold(k, n) k:set_value(1); holds[#holds + 1] = { k = k, at = frame + n } end
local function estado(nm, t)
  say(string.format('%s t=%d %s OPEN=%d tab=%d sel=%d focus=%d HIT=%d rec=%d ini=%d cut=%d mir=%d | banco B: %s\n',
      TAG, t, nm, b(MENU_OPEN), b(MENU_TAB), b(MENU_SEL), b(MENU_FOCUS), b(HIT_ON),
      b(REC), b(INI), b(CUT), b(MIROK), pecas(0x70b000, 1000)))
  say('   glifos: ' .. glifos(0x70b000, 1000) .. '\n')
end
local function foto(nm)
  manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. nm .. '.png')
  say('   SHOT ' .. nm .. '\n')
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
  if frame == 1240 then s2:set_value(1) end
  if frame == 1248 then s2:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10) end
  if w(0xff8008) == 0x0a and not tfight then
    tfight = frame
    prog:write_u8(0xff7f04, 0)
    prog:write_u8(0xff7f06, 1)
    prog:write_u8(DIR_CAPTURE, 0)
    prog:write_u8(HIT_ON, 0)
    say(string.format('%s LUTA %d\n', TAG, tfight))
  end
  if not tfight then return end
  local t = frame - tfight

  if t == 40 then estado('antes-de-abrir', t); foto('fechado') end
  if t == 60 then hold(s1, 45) end            -- abrir de verdade: segurar START
  if t == 120 then estado('aba0', t); foto('aba0-treino') end
  if t == 130 then pulse(K.b3) end            -- proxima aba (DUMMY)
  if t == 150 then estado('aba1', t); foto('aba1-dummy') end
  if t == 160 then pulse(K.b3) end            -- proxima aba (MISC)
  if t == 180 then estado('aba2', t); foto('aba2-misc') end
  if t == 190 then pulse(K.down) end          -- cursor na linha HITBOX
  if t == 205 then estado('cursor-hitbox', t); foto('cursor-hitbox') end
  if t == 215 then pulse(K.right) end         -- LIGA
  if t == 235 then estado('liga', t); foto('liga') end
  if t == 245 then pulse(K.right) end         -- DESLIGA
  if t == 265 then estado('desliga', t); foto('desliga') end
  if t == 275 then pulse(K.right) end         -- LIGA de novo (ciclo de 2 valores)
  if t == 295 then estado('liga2', t) end
  if t == 305 then pulse(K.down) end          -- teto: nao pode dar a volta
  if t == 320 then estado('teto-down', t) end
  if t == 330 then pulse(K.up) end            -- volta pra HUD
  if t == 345 then estado('cursor-hud', t); foto('cursor-hud') end
  if t == 355 then pulse(K.up) end            -- teto de cima
  if t == 370 then estado('teto-up', t) end
  if t == 380 then pulse(K.right) end         -- na linha HUD: tem que mexer o HUD, nao o HITBOX
  if t == 395 then estado('hud-toggle', t) end
  if t == 405 then pulse(K.b2) end            -- fechar (B2)
  if t == 425 then estado('fechado-pos-menu', t); foto('pos-menu') end
  if t == 440 then estado('luta-caixas', t); foto('luta-caixas') end
  if t == 560 then say(string.format('%s persist HIT=%d open=%d\n', TAG, b(HIT_ON), b(MENU_OPEN))) end
  if t == 600 then say(TAG .. ' FIM\n'); LOG:close(); manager.machine:exit() end
  if frame > 20000 then say(TAG .. ' TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say(TAG .. ' inicio\n')
