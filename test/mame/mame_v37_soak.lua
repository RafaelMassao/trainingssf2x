-- SOAK V37: parti sanidade + custo do trim por rastro.
--  (1) liga/desliga HITBOX em plena luta e verifica que NENHUM azulejo nosso
--      (0xF273/0xF2A8) sobra na fila quando a opcao esta desligada -- e exatamente
--      o que o trim novo precisa garantir (antes quem garantia era o
--      clear_training_overlay de 179 registros);
--  (2) abre e fecha o menu com a opcao ligada (o caminho do menu tambem passou a
--      anotar o rastro);
--  (3) conta os registros que o trim limpa por quadro (o rastro) e compara com as
--      179 de antes: esse e o numero do slowdown;
--  (4) porteira de luta: estado, ponteiros de caixa, timer, knockdown, sem reset.
local CHIP = os.getenv('V37_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local TAG = os.getenv('V37_STAG') or 'v37s'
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
say(string.format('%s chip %d B\n', TAG, #raw))

local function b(a) return prog:read_u8(a) end
local function w(a) return prog:read_u16(a) end
local function q(a) return prog:read_u32(a) end

local OBJ_FIRST, OBJ_END = 0x701368, 0x701900
local HIT_ON, MENU_OPEN = 0xff7f37, 0xff7f07
local PREV = 0xff7f19
local HUD = tonumber(os.getenv('V37_SHUD')) or 0
-- A divisa preta do painel do Boxer (V33) usa o MESMO azulejo de traco
-- vertical (0xF2A8): tres registros, sempre la enquanto o painel e desenhado.
-- Sem isso o detector de "sobras" acusa falsamente o painel de azulejo velho.
local DIVISORIA = 3
local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local K = {}
for _, n in ipairs({'P1 Button 1', 'P1 Button 2', 'P1 Right', 'P1 Left', 'P1 Up', 'P1 Down', 'P1 Button 3'}) do
  K[n] = in0.fields[n]
end
local rel, hold = {}, {}
local frame, tfight = 0, nil
local function pulse(k, n) k:set_value(1); rel[#rel + 1] = { k = k, at = frame + (n or 4) } end
local function estado() return w(0xff8008) end

-- nossos azulejos na area do overlay, nos dois bancos
local function nossos()
  local n = 0
  for base = 0, 0x8000, 0x8000 do
    for a = OBJ_FIRST, OBJ_END - 8, 8 do
      local t = prog:read_u16(a + 4 + base)
      if t == 0xF273 or t == 0xF2A8 then n = n + 1 end
    end
  end
  return n
end
-- registros nao-zero na area (qualquer coisa nossa ou sobra)
local function sujos()
  local n = 0
  for base = 0, 0x8000, 0x8000 do
    for a = OBJ_FIRST, OBJ_END - 8, 8 do
      if prog:read_u32(a + base) ~= 0 or prog:read_u32(a + 4 + base) ~= 0 then n = n + 1 end
    end
  end
  return n
end

local ok, dumps, stale, ptrbad, resets, sum_prev, max_prev = 0, 0, 0, 0, 0, 0, 0
local last_hit = nil

emu.register_frame_done(function()
  frame = frame + 1
  for i = #rel, 1, -1 do if frame >= rel[i].at then rel[i].k:clear_value(); table.remove(rel, i) end end
  if frame == 1100 then coin:set_value(1) end
  if frame == 1104 then coin:clear_value() end
  if frame == 1120 then coin:set_value(1) end
  if frame == 1124 then coin:clear_value() end
  if frame == 1160 then s1:set_value(1) end
  if frame == 1168 then s1:clear_value() end
  if frame == 1240 then s2:set_value(1) end
  if frame == 1248 then s2:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10) end
  if estado() == 0x0a and not tfight then
    tfight = frame
    prog:write_u8(0xff7f04, 0)
    prog:write_u8(0xff7f06, HUD)
    prog:write_u8(HIT_ON, 1)
    prog:write_u8(0xff8702, 0x30); prog:write_u8(0xff8b02, 0x30)
    say(string.format('%s LUTA em %d\n', TAG, tfight))
  end
  if not tfight then return end
  local t = frame - tfight

  -- atividade: socos, pulos, defesa,andando (P1) e o dummy apanhando
  if t % 24 == 4 then pulse(K['P1 Button 1'], 3) end
  if t % 48 == 20 then pulse(K['P1 Up'], 3) end
  if t % 64 == 40 then pulse(K['P1 Right'], 6) end
  if t % 64 == 52 then pulse(K['P1 Left'], 6) end
  if t % 96 == 70 then pulse(K['P1 Button 2'], 3) end
  -- liga/desliga a opcao a cada 150 quadros, sem menu
  if t % 150 == 30 then prog:write_u8(HIT_ON, 1 - b(HIT_ON)) end
  -- abre e fecha o menu uma vez (segurar START 45f, fechar com B2)
  if t == 400 then s1:set_value(1) end
  if t == 445 then s1:clear_value() end
  if t == 470 then pulse(K['P1 Button 2'], 4) end

  if t % 3 == 0 then
    dumps = dumps + 1
    local hit = b(HIT_ON)
    local nn = nossos()
    local esperado_quando_off = (b(0xff7f06) ~= 0 and b(0xff87df) == 10) and DIVISORIA or 0
    if hit == 0 and t > 40 and nn > esperado_quando_off and b(MENU_OPEN) == 0 then
      stale = stale + 1
      if stale <= 6 then
        say(string.format('%s STALE t=%d nossos=%d esperado=%d hit=%d prev=%d\n', TAG, t, nn, esperado_quando_off, hit, b(PREV)))
      end
    end
    if hit == 1 and nn == 0 and b(MENU_OPEN) == 0 and t > 40 then
      say(string.format('%s VAZIO t=%d hit=%d prev=%d sujos=%d\n', TAG, t, hit, b(PREV), sujos()))
    else ok = ok + 1 end
    local p1, p2 = b(0xff87df), b(0xff8bdf)
    for _, base in ipairs({ 0xff844e, 0xff884e }) do
      local an, hb = q(base + 0x1a), q(base + 0x34)
      if an < 0x100000 or an >= 0x400000 or hb < 0x100000 or hb >= 0x400000 then
        ptrbad = ptrbad + 1
        say(string.format('%s PONTEIRO FORA t=%d base=%06X anim=%06X hbox=%06X\n', TAG, t, base, an, hb))
      end
    end
    if estado() ~= 0x0a then
      resets = resets + 1
      say(string.format('%s ESTADO t=%d -> %04X\n', TAG, t, estado()))
    end
    local pv = b(PREV)
    sum_prev = sum_prev + pv
    if pv > max_prev then max_prev = pv end
    if t % 60 == 0 then
      say(string.format('%s t=%d hit=%d prev=%d nossos=%d sujos=%d timer=%d hp=%d/%d\n',
          TAG, t, hit, pv, nn, sujos(), w(0xff8dce), w(0xff8478), w(0xff8878)))
    end
  end
  if t >= 620 then
    say(string.format('%s FIM dumps=%d ok=%d stale=%d ptrbad=%d resets=%d prev_medio=%.1f prev_max=%d (antes: 179 todo quadro)\n',
        TAG, dumps, ok, stale, ptrbad, resets, sum_prev / math.max(1, dumps), max_prev))
    LOG:close(); manager.machine:exit()
  end
  if frame > 20000 then say(TAG .. ' TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say(TAG .. ' inicio\n')
