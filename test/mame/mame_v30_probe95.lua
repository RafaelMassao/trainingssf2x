-- Sonda 95 (V30-PROBE) - qual indice de linha de paleta o ATRIBUTO do objeto usa
-- e quais dessas linhas o jogo reescreve depois de nos.
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v30/'
local TAG = 'p95'
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end
end
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local fh = io.open(CHIP, 'rb')
local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
say('P95 chip recarregado (' .. #raw .. ' B)\n')
local frame, tfight = 0, nil
local TBL_A, TBL_B = 0x701830, 0x709830
local function dump(rotulo, snap)
  -- 1) pastilhas de teste no banco legivel
  local s = {}
  for c = 0, 19 do
    local xa = prog:read_u16(TBL_A + c * 8)
    local ya = prog:read_u16(TBL_A + c * 8 + 2)
    local co = prog:read_u16(TBL_A + c * 8 + 4)
    local at = prog:read_u16(TBL_A + c * 8 + 6)
    local xb = prog:read_u16(TBL_B + c * 8)
    if co ~= 0xF08A or at ~= c then
      s[#s + 1] = string.format('c%d=%.4X/%.4X/%.4X/%.4X(b=%.4X)', c, xa, ya, co, at, xb)
    end
  end
  say(string.format('P95 %-10s pastilhas ruins: %s\n', rotulo, #s == 0 and 'nenhuma' or table.concat(s, ' ')))
  -- 2) caneta 2 das linhas 0..63 (o que sobrou depois do jogo)
  local linhas = {}
  for i = 0, 63 do
    local v = prog:read_u16(0x900004 + i * 32)
    local esperado = (i % 16) + math.floor(i / 16) % 16 * 256  -- asm: g<<8 | r
    if v ~= esperado then linhas[#linhas + 1] = string.format('%d:%04X', i, v) end
  end
  say(string.format('P95 %-10s linhas que NAO seguraram a sentinela (%d): %s\n', rotulo,
      #linhas, table.concat(linhas, ' ')))
  -- 3) caneta 2 das linhas 0x1A0..0x1A3 e 0x080..0x082 (historico da V23/V24)
  local extra = {}
  for _, i in ipairs({0x080, 0x081, 0x082, 0x1A0, 0x1A1, 0x1A2, 0x1A3}) do
    extra[#extra + 1] = string.format('%X:%04X', i, prog:read_u16(0x900004 + i * 32))
  end
  say('P95 ' .. rotulo .. ' linhas historicas ' .. table.concat(extra, ' ') .. '\n')
  if snap then manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. snap .. '.png') end
end
local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local in0 = ports[':IN0']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local function pk(name, down)
  local f = in0.fields[name]
  if not f then return false end
  if down then f:set_value(1) else f:clear_value() end
  return true
end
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
    say(string.format('P95 LUTA %d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  if t == 60 or t == 240 or t == 420 then dump('t' .. t, t == 60 and 'idle' or (t == 240 and 'luta' or 'fim')) end
  if t == 150 then pk('P1 Button 3', true) end
  if t == 154 then pk('P1 Button 3', false) end
  if t == 300 then pk('P1 Button 2', true) end
  if t == 304 then pk('P1 Button 2', false) end
  if t == 560 then say('P95 FIM\n'); LOG:close(); manager.machine:exit() end
  if frame > 20000 then say('P95 TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say('P95 inicio\n')
