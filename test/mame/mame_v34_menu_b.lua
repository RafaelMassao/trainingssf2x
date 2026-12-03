-- Sonda 102b (V34) - mesma cosa, mas com VARREDURA AMPLA (0x700000..0x71FFFF) e
-- logando MENU_OPEN + modo (0xFF8008) + cursor em cada passo, porque a sonda 102
-- nao achou nenhuma peca na aba DUMMY (t=170): precisa saber se o menu fechou,
-- se o modo mudou ou se a lista de objetos comecou fora da janela de antes.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v34/'
local TAG = 'v34b'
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
say('P102b chip V34 recarregado\n')

local NOMES = { [0xF270] = 'xadrez', [0xF273] = 'hairH', [0xF2A8] = 'hairV' }
local frame = 0

local function estado(nm)
  say(string.format('P102b %s OPEN=%d tab=%d cap=%d modo=%04X cursor=%06X\n',
      nm, prog:read_u8(0xff7f07), prog:read_u8(0xff7f12), prog:read_u8(0xff7f35),
      prog:read_u16(0xff8008), prog:read_u32(0xff7f40) or 0))
end

-- varre toda a RAM de objetos e resume por peca: contagem + faixa de enderecos
local function pecas_amplas(nm)
  local res, seen = {}, {}
  for a = 0x700000, 0x71ffff, 8 do
    local code = prog:read_u16(a + 4)
    if NOMES[code] and prog:read_u16(a) >= 0xe000 then
      local k = string.format('%04X/%04X/%04X/%04X', code, prog:read_u16(a),
          prog:read_u16(a + 2), prog:read_u16(a + 6))
      if not seen[k] then
        seen[k] = true
        local r = res[code]
        if not r then r = { n = 0, first = a, last = a, xs = {}, ys = {} } res[code] = r end
        r.n = r.n + 1
        r.last = a
        r.xs[('%04X'):format(prog:read_u16(a))] = true
        r.ys[('%04X'):format(prog:read_u16(a + 2))] = true
      end
    end
  end
  for code, r in pairs(res) do
    local xs, ys = {}, {}
    for v in pairs(r.xs) do xs[#xs + 1] = v end
    for v in pairs(r.ys) do ys[#ys + 1] = v end
    table.sort(xs) table.sort(ys)
    say(string.format('P102b %s %s t%04X n=%d addr%06X..%06X x=%s y=%s\n',
        nm, NOMES[code], code, r.n, r.first, r.last, table.concat(xs, ','), table.concat(ys, ',')))
  end
  if not next(res) then say('P102b ' .. nm .. ' SEM PECAS\n') end
end

local function glifos_amplios(nm)
  local por = {}
  for a = 0x700000, 0x71ffff, 8 do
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
  say('P102b ' .. nm .. ' glifos: ' .. table.concat(out, ' ') .. '\n')
end

local function foto(nm) manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. nm .. '.png') end
local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']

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
    prog:write_u8(0xff7f12, 0)
    prog:write_u8(0xff7f35, 0)
    say(string.format('P102b LUTA %d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight

  if t == 60 then estado('fechado'); pecas_amplas('fechado'); foto('fechado') end
  if t == 100 then s1:set_value(1) end
  if t == 141 then s1:clear_value() end
  for _, step in ipairs({ 160, 165, 170, 175, 180 }) do
    if t == step then estado('q' .. step); pecas_amplas('q' .. step); glifos_amplios('q' .. step) end
  end
  if t == 170 then foto('aba0') end
  -- aba DUMMY: navegar com o manche de verdade (o print dele mostra as guias)
  if t == 200 then prog:write_u8(0xff7f12, 1) end
  for _, step in ipairs({ 210, 220, 240, 260 }) do
    if t == step then estado('tab1@' .. step); pecas_amplas('tab1@' .. step); glifos_amplios('tab1@' .. step) end
  end
  if t == 240 then foto('aba1-poke') end
  if t == 300 then
    -- agora por navegamcao real: seta para baixo (P1 Down) segurando um quadro
    local f = manager.machine.ioport.ports[':IN0'].fields['P1 Down']
    f:set_value(1)
  end
  if t == 302 then manager.machine.ioport.ports[':IN0'].fields['P1 Down']:clear_value() end
  if t == 320 then estado('nav320'); pecas_amplas('nav320'); glifos_amplios('nav320'); foto('aba-nav') end
  if t == 340 then prog:write_u8(0xff7f12, 2) end
  if t == 360 then estado('tab2'); pecas_amplas('tab2'); glifos_amplios('tab2'); foto('aba2') end
  if t == 420 then estado('fim'); foto('fim') end
  if t == 440 then say('P102b FIM\n'); LOG:close(); manager.machine:exit() end
  if frame > 20000 then say('P102b TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say('P102b inicio\n')
