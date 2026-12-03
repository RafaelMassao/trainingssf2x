-- Sonda V40-H: RESIDUO das caixas nas transicoes.  A janela 0x700000 do CPS-2 e
-- de ESCREITA apenas no mapa do MAME (cps2.cpp:1280, sem handler de leitura),
-- entao ler 0x701900 de fora devolve zero e nao diz nada.  A prova tem de vir do
-- video: cada etapa do roteiro tira 8 PNG em quadros consecutivos e o analisador
-- conta os pixels das nossas canetas (R/G/B/A/Branco).
-- Etapas: ligada -> HITBOX desligada -> HITBOX de novo -> menu aberto (START
-- segurado) -> menu fechado -> luta normal.  Residuo = caneta viva depois de
-- desligar, ou caixas desenhadas com o menu na frente.
local TAG = os.getenv('V38_TAG') or 'v87'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local CAM = os.getenv('V38_CAM') or (OUT .. TAG)
local CHIP = os.getenv('V37_CHIP') or '/tmp/chip_mir0.bin'
os.execute('mkdir -p ' .. CAM)
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v); if opcodes then opcodes:write_direct_u16(a, v) end
end
local fh = io.open(CHIP, 'rb'); local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
local scr = manager.machine.screens[':screen']
local function b(a) return prog:read_u8(a) end
local function w(a) return prog:read_u16(a) end
local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local UP, MK = in0.fields['P1 Up'], in0.fields['P1 Button 1']
local HUD_ON, HIT_ON = 0xff7f06, 0xff7f37
local PREV, PLOW = 0xff7f19, 0xff7fb8
local frame, tfight, n, rel = 0, nil, 0, {}
local etapa, kshot = 'boot', 0
local function set(e)
  etapa, kshot = e, 0
  prog:write_u32(0xff7fac, 0); prog:write_u32(0xff7fa8, 0)
  say(TAG .. ' ETAPA ' .. e .. ' n=' .. n .. '\n')
end
local function soco(at)
  rel[#rel + 1] = { k = MK, at = at + 6 }
  MK:set_value(1)
end
emu.register_frame_done(function()
  frame = frame + 1
  for i = #rel, 1, -1 do if frame >= rel[i].at then rel[i].k:clear_value(); table.remove(rel, i) end end
  if frame == 1100 then in2.fields['Coin 1']:set_value(1) end
  if frame == 1104 then in2.fields['Coin 1']:clear_value() end
  if frame == 1120 then in2.fields['Coin 1']:set_value(1) end
  if frame == 1124 then in2.fields['Coin 1']:clear_value() end
  if frame == 1160 then in2.fields['1 Player Start']:set_value(1) end
  if frame == 1168 then in2.fields['1 Player Start']:clear_value() end
  if frame == 1240 then in2.fields['2 Players Start']:set_value(1) end
  if frame == 1248 then in2.fields['2 Players Start']:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10) end
  if w(0xff8008) == 0x0a and not tfight then
    tfight = frame; say(TAG .. ' LUTA ' .. tfight .. '\n'); set('espera')
  end
  if not tfight then return end
  n = n + 1
  if n % 20 == 3 and n < 260 then UP:set_value(1); rel[#rel + 1] = { k = UP, at = frame + 4 } end
  if n == 60 then
    prog:write_u8(HUD_ON, 1); prog:write_u8(HIT_ON, 1); set('ligada')
  elseif n == 200 then
    prog:write_u8(HIT_ON, 0); set('hit-off')
  elseif n == 300 then
    prog:write_u8(HIT_ON, 1); set('hit-on')
  elseif n == 420 then
    in0.fields['P1 Start']:set_value(1)
    rel[#rel + 1] = { k = in0.fields['P1 Start'], at = frame + 60 }
    set('menu')
  elseif n == 520 then
    in0.fields['P1 Button 2']:set_value(1)
    rel[#rel + 1] = { k = in0.fields['P1 Button 2'], at = frame + 6 }
    set('pos-menu')
  elseif n == 620 then
    prog:write_u8(HUD_ON, 0); set('hud-off')
  elseif n == 720 then
    prog:write_u8(HUD_ON, 1); prog:write_u8(HIT_ON, 1); set('volta')
  end
  if kshot < 8 and n > 60 then
    kshot = kshot + 1
    scr:snapshot(string.format('%s/%s%d.png', CAM, etapa, kshot))
    if kshot == 8 then
      say(string.format('%s %s PREV=%d PLOW=%d hit=%d hud=%d\n', TAG, etapa, b(PREV), w(PLOW), b(HIT_ON), b(HUD_ON)))
    end
  end
  if n >= 820 then
    say(string.format('%s FIM cham=%d azul=%d\n', TAG, prog:read_u32(0xff7fac), prog:read_u32(0xff7fa8)))
    LOG:close(); manager.machine:exit()
  end
end)
say(TAG .. ' inicio ' .. CHIP .. '\n')
