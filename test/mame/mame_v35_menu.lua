-- Sonda 102 (V34) - MENU DO TREINO (segurar START): sem rodape B1/B2, fundo do
-- tamanho da aba, texto 6 px mais baixo, moldura preta de 1 px em volta.
-- Metodos:
--  (1) varre a RAM de objetos procurando as tres pecas (0xF270 xadrez, 0xF273
--      hairline horizontal, 0xF2A8 hairline vertical) e imprime o conjunto
--      deduplicado -> da para conferir x/y/attr da caixa e da moldura nos 2 bancos;
--  (2) agrupa os glifos de fonte por y -> prova que o cabecalho caiu para 0x46,
--      que as linhas seguem em 0x58.. e que a linha 0x90 (B1 OK B2 VOLTA) sumiu;
--  (3) fotos: menu fechado, aba TREINO, DUMMY, BOXER, captura de manche, e 12
--      quadros seguidos da aba TREINO para medida de pixel a pixel;
--  (4) reabre/fecha com START de verdade (>=31 quadros segurando) e confirma que
--      a divisa da V33 (0xF2A8 em x 0x013E) continua com 3 copias por banco.
local CHIP = os.getenv('V35_CHIP') or '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v35/'
local TAG = os.getenv('V35_TAG') or 'v35'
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
say('P102 chip V34 recarregado (' .. #raw .. ' B)\n')

local PECAS = { [0xF270] = 'xadrez', [0xF273] = 'hairH', [0xF2A8] = 'hairV' }
local frame = 0

-- Varredura: devolve { [tile] = { 'r# xNNNN yNNNN aNNNN', ... } } deduplicada
local function pecas(base, span)
  local out, seen = {}, {}
  for i = 0, span do
    local a = base + i * 8
    local code = prog:read_u16(a + 4)
    if PECAS[code] and prog:read_u16(a) >= 0xe000 then
      local x, y, at = prog:read_u16(a), prog:read_u16(a + 2), prog:read_u16(a + 6)
      local k = string.format('%04X/%04X/%04X/%04X', code, x, y, at)
      if not seen[k] then
        seen[k] = true
        out[code] = out[code] or {}
        table.insert(out[code], string.format('x%04X y%04X a%04X', x, y, at))
      end
    end
  end
  return out
end

local function dump_pecas(nm)
  for _, base in ipairs({ 0x709000, 0x70b000 }) do
    local p = pecas(base, 1400)
    for code, lst in pairs(p) do
      table.sort(lst)
      say(string.format('P102 %s banco%06X %s t%04X n=%d: %s\n',
          nm, base, PECAS[code], code, #lst, table.concat(lst, ' ')))
    end
  end
end

-- Glifos de fonte agrupados por y (obj), virando texto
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

local function foto(nm) manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. nm .. '.png') end

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local in0 = ports[':IN0']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local MENU_OPEN = 0xff7f07
local MENU_TAB = 0xff7f12
local DIR_CAPTURE = 0xff7f35

local tfight = nil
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
  if prog:read_u16(0xff8008) == 0x0a and not tfight then
    tfight = frame
    prog:write_u8(0xff7f04, 0)
    prog:write_u8(0xff7f06, 1)
    prog:write_u8(MENU_TAB, 0)
    prog:write_u8(DIR_CAPTURE, 0)
    say(string.format('P102 LUTA %d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight

  if t == 40 then
    say(string.format('P102 fechado OPEN=%d\n', prog:read_u8(MENU_OPEN)))
    dump_pecas('fechado')
    say('P102 fechado glifos: ' .. glifos(0x709000, 1400) .. '\n')
    foto('fechado')
  end

  -- abrir de verdade: segurar START 40 quadros e soltar
  if t == 80 then s1:set_value(1) end
  if t == 120 then s1:clear_value() end

  if t == 140 then
    say(string.format('P102 aberto OPEN=%d tab=%d\n', prog:read_u8(MENU_OPEN), prog:read_u8(MENU_TAB)))
    dump_pecas('treino')
    say('P102 treino glifos: ' .. glifos(0x709000, 1400) .. '\n')
    foto('aba-treino')
  end
  if t == 150 then prog:write_u8(MENU_TAB, 1) end
  if t == 170 then
    dump_pecas('dummy')
    say('P102 dummy glifos: ' .. glifos(0x709000, 1400) .. '\n')
    foto('aba-dummy')
  end
  if t == 180 then prog:write_u8(MENU_TAB, 2) end
  if t == 200 then
    dump_pecas('boxer')
    say('P102 boxer glifos: ' .. glifos(0x709000, 1400) .. '\n')
    foto('aba-boxer')
  end
  if t == 210 then prog:write_u8(DIR_CAPTURE, 1) end
  if t == 230 then
    dump_pecas('captura')
    say('P102 captura glifos: ' .. glifos(0x709000, 1400) .. '\n')
    foto('aba-captura')
  end
  if t == 240 then prog:write_u8(DIR_CAPTURE, 0) prog:write_u8(MENU_TAB, 0) end

  -- 12 quadros seguidos da aba TREINO para medir pixel a pixel
  if t >= 260 and t <= 271 then
    foto('t' .. string.format('%02d', t - 259))
  end
  if t == 260 then
    say(string.format('P102 OPEN=%d tab=%d cap=%d\n', prog:read_u8(MENU_OPEN),
        prog:read_u8(MENU_TAB), prog:read_u8(DIR_CAPTURE)))
    dump_pecas('serie')
  end

  -- fechar de verdade e conferir HUD/divisa
  if t == 320 then s1:set_value(1) end
  if t == 335 then s1:clear_value() end
  if t == 360 then
    say(string.format('P102 reaberto OPEN=%d\n', prog:read_u8(MENU_OPEN)))
    dump_pecas('reaberto')
  end
  if t == 380 then s1:set_value(1) end
  if t == 395 then s1:clear_value() end
  if t == 420 then
    say(string.format('P102 fechado2 OPEN=%d\n', prog:read_u8(MENU_OPEN)))
    dump_pecas('fechado2')
    say('P102 fechado2 glifos: ' .. glifos(0x709000, 1400) .. '\n')
    foto('fechado2')
  end
  if t >= 430 and t <= 441 then
    foto('hud' .. (t - 429))
  end

  if t == 520 then say('P102 FIM\n'); LOG:close(); manager.machine:exit() end
  if frame > 20000 then say('P102 TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say('P102 inicio\n')
