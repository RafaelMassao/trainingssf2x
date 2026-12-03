-- V43: sonda da sentinela do bloco estatico + A/B visual contra a V42.
-- Cronograma deterministico depois da abertura da luta (Boxer vs Boxer, 2P):
--   n=40/100/160  painel plantado            -> esperado CLEAN=1
--   n=240..315    menu abre e FECHA (2 toques de start)
--   n=360         painel repostado           -> esperado CLEAN=1 de novo
--   n=420         HUD desligado (caminho do banner, que trima a fila)
--   n=500         HUD religado
--   n=560         painel repostado           -> esperado CLEAN=1
--   n>=600        P2 bate de verdade no P1 (rajadas de strong punch)
--   n=700         HITBOX ligada junto com o HUD (o cenario caro)
--   n=760/860/960 snapshots em luta com as duas coisas
--   n=1000        fim
-- Rodar com /tmp/chip_v42.bin e /tmp/chip_v43.bin e comparar os PNG par a par:
-- painel identico = a reescrita nao mudou o desenho, so parou de regrava-lo.
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local TAG = os.getenv('V38_TAG') or 'v43probe'
local CHIP = os.getenv('V37_CHIP') or '/tmp/chip_v43.bin'
local CAM = os.getenv('V38_CAM') or (OUT .. TAG)
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local raw = io.open(CHIP, 'rb'):read('*a')
for i = 1, #raw, 2 do
  prog:write_direct_u16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i))
end
local opc = cpu.spaces['opcodes']
if opc then
  for i = 1, #raw, 2 do
    opc:write_direct_u16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i))
  end
end
say(TAG .. ' chip ' .. CHIP .. '\n')
local ports = manager.machine.ioport.ports
local scr = manager.machine.screens[':screen']
local F0, F2 = ports[':IN0'].fields, ports[':IN2'].fields
local HUD_ON, HIT_ON, MENU_OPEN = 0xff7f06, 0xff7f37, 0xff7f07
local STATE, CLEAN, PAL, PREV = 0xff8008, 0xff7d10, 0xff7d14, 0xff7f19
local frame, luta = 0, 0
local function snap(nome)
  local ok, err = pcall(function() scr:snapshot(string.format('%s/%s.png', CAM, nome)) end)
  if not ok then say('FALHA snap ' .. nome .. ': ' .. tostring(err) .. '\n') end
end
local function mar(n, nome)
  say(string.format('%s n=%d f=%d CLEAN=%d PREV=%d PAL=%08x MENU=%d HUD=%d HIT=%d estado=%04x\n',
      nome, n, frame, prog:read_u8(CLEAN), prog:read_u8(PREV), prog:read_u32(PAL),
      prog:read_u8(MENU_OPEN), prog:read_u8(HUD_ON), prog:read_u8(HIT_ON),
      prog:read_u16(STATE)))
end
emu.register_frame_done(function()
  frame = frame + 1
  if frame == 1100 or frame == 1120 then F2['Coin 1']:set_value(1) end
  if frame == 1104 or frame == 1124 then F2['Coin 1']:clear_value() end
  if frame == 1160 then F2['1 Player Start']:set_value(1) end
  if frame == 1168 then F2['1 Player Start']:clear_value() end
  if frame == 1240 then F2['2 Players Start']:set_value(1) end
  if frame == 1248 then F2['2 Players Start']:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10) end
  if luta == 0 and prog:read_u16(STATE) == 0x0a then
    luta = frame
    prog:write_u8(HUD_ON, 1); prog:write_u8(HIT_ON, 0); prog:write_u8(MENU_OPEN, 0)
    say('LUTA ' .. frame .. '\n')
  end
  if luta == 0 then return end
  local n = frame - luta
  -- menu: dois toques (abre e fecha)
  if n == 240 then F2['1 Player Start']:set_value(1) end
  if n == 252 then F2['1 Player Start']:clear_value() end
  if n == 300 then F2['1 Player Start']:set_value(1) end
  if n == 312 then F2['1 Player Start']:clear_value() end
  if n == 260 then mar(n, 'menu-aberto') end
  if n == 340 then mar(n, 'menu-fecha') end
  -- HUD desligado (caminho do banner) e religado
  if n == 420 then prog:write_u8(HUD_ON, 0); mar(n, 'hud-off') end
  if n == 500 then prog:write_u8(HUD_ON, 1); mar(n, 'hud-on') end
  -- luta de verdade: P2 acerta o P1
  if n >= 600 and n <= 980 then
    if n % 26 == 0 then F0['P2 Button 3']:set_value(1) end
    if n % 26 == 5 then F0['P2 Button 3']:clear_value() end
    if n % 26 == 13 then F0['P1 Button 3']:set_value(1) end
    if n % 26 == 18 then F0['P1 Button 3']:clear_value() end
  end
  if n == 700 then prog:write_u8(HIT_ON, 1); say('HITBOX ON n=' .. n .. '\n') end
  if n == 40 then snap('p00'); mar(n, 'p00') end
  if n == 100 then snap('p01'); mar(n, 'p01') end
  if n == 160 then snap('p02'); mar(n, 'p02') end
  if n == 360 then snap('p03'); mar(n, 'p03-pos-menu') end
  if n == 560 then snap('p04'); mar(n, 'p04-pos-hudoff') end
  if n == 660 then snap('p05'); mar(n, 'p05-lutando') end
  if n == 760 then snap('p06'); mar(n, 'p06-hud+hit') end
  if n == 860 then snap('p07'); mar(n, 'p07-hud+hit') end
  if n == 960 then snap('p08'); mar(n, 'p08-hud+hit') end
  if n == 1000 then
    mar(n, 'fim')
    say('V43PROBE FIM frame=' .. frame .. '\n')
    LOG:close(); manager.machine:exit()
  end
end)
say(TAG .. ' inicio\n')
