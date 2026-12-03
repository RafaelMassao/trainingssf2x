-- mame_v37_pen.lua - varre as 32 canetas do banco usado pelos tracos.
-- Com o painel do Boxer DESLIGADO e HITBOX ligada, a limpeza do overlay passa a
-- ser o nosso trim, que limpa apenas [OBJ_FIRST, OBJ_FIRST+PREV) (PREV ~ 36..50
-- registros).  Entao azulejos escritos pela Lua nos registros 760..791
-- sobrevivem ao quadro e vao para a tela: cada azulejo 0xF273 pinta 16 colunas
-- de UMA linha com a caneta (attr) escolhida.  O PNG responde a cor real.
local CHIP = os.getenv('V37_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local TAG = os.getenv('V37_PTAG') or 'v37pen'
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end
end
local fh = io.open(CHIP, 'rb'); local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
say(string.format('%s chip %d B hook=%04X\n', TAG, #raw, prog:read_u16(0x382794)))
local function b(a) return prog:read_u8(a) end
local function w(a) return prog:read_u16(a) end
local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1 = in2.fields['Coin 1'], in2.fields['1 Player Start']
local frame, tfight, done = 0, nil, false
local function foto(nm) manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. nm .. '.png') end
local function put(idx, x, y, tile, attr)
  local a = 0x701368 + (idx - 621) * 8
  for _, base in ipairs({a, a + 0x8000}) do
    prog:write_u16(base, 0xE000 | (64 + x))
    prog:write_u16(base + 2, y)
    prog:write_u16(base + 4, tile)
    prog:write_u16(base + 6, attr)
  end
end
emu.register_frame_done(function()
  frame = frame + 1
  if frame == 1100 then coin:set_value(1) end
  if frame == 1104 then coin:clear_value() end
  if frame == 1120 then coin:set_value(1) end
  if frame == 1124 then coin:clear_value() end
  if frame == 1660 then s1:set_value(1) end
  if frame == 1668 then s1:clear_value() end
  if w(0xff8008) == 0x0a and not tfight then
    tfight = frame
    prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10)
    prog:write_u8(0xff7f04, 0)
    prog:write_u8(0xff7f06, 0)   -- painel do Boxer DESLIGADO
    prog:write_u8(0xff7f35, 0)
    prog:write_u8(0xff7f37, 1)   -- HITBOX ligada -> caminho do trim
    say(string.format('%s LUTA %d HUD=0 HITBOX=1\n', TAG, tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  if t == 120 then
    prog:write_u8(0xff801c, 0)
    say(string.format('%s PREV antes=%d\n', TAG, b(0xff7f19)))
  end
  if t == 130 then foto('antes') end
  if t == 140 and not done then
    done = true
    for i = 0, 31 do
      put(760 + i, (i % 16) * 16, 41 + (i // 16) * 16, 0xF273, i)
    end
    say(string.format('%s varredura escrita em 760..791 (canetas 0..31)\n', TAG))
  end
  if t == 146 then foto('canetas') end
  if t == 152 then
    say(string.format('%s PREV depois=%d\n', TAG, b(0xff7f19)))
    LOG:close(); manager.machine:exit()
  end
  if frame > 20000 then say('TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say(TAG .. ' inicio')
