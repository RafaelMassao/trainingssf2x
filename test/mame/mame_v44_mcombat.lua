-- V44: flicker do MENU DE TREINO EM CENARIO REAL.
--
-- O cinto anterior (mame_v44_mflick.lua) mostrou o menu estavel com os dois bonecos
-- parados.  Na vida real, com o menu aberto: o dummy continua batendo, as CAIXAS vao
-- para a fila e o ghost pode estar tocando -- ou seja, a fila de objetos enche.  Este
-- cinto reproduz isso e fotografa com o menu aberto.
--
-- Envs: V37_CHIP (obrig), V38_TAG, V38_CAM, V38_HUD (padrao 1), V38_HIT (padrao 1),
--       V38_LUTA (padrao 1 = P1 e P2 batendo de verdade), V38_ABA (0/1/2), V38_NSHOT.
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local TAG = os.getenv('V38_TAG') or 'mc'
local CHIP = os.getenv('V37_CHIP') or '/tmp/chip_v42.bin'
local CAM = os.getenv('V38_CAM') or (OUT .. TAG)
local HUDW = tonumber(os.getenv('V38_HUD') or '1')
local HITW = tonumber(os.getenv('V38_HIT') or '1')
local LUTA = tonumber(os.getenv('V38_LUTA') or '1')
local NSHOT = tonumber(os.getenv('V38_NSHOT') or '140')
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
say(TAG .. ' chip ' .. CHIP .. ' hud=' .. HUDW .. ' hit=' .. HITW .. ' luta=' .. LUTA .. '\n')

local ports = manager.machine.ioport.ports
local F0, F2 = ports[':IN0'].fields, ports[':IN2'].fields
-- Medido em qa/v37/ports.txt: B1..B3 dos dois jogadores ficam em IN0, B4/B5/B6 do P1
-- em IN1 e o B6 do P2 em IN2.  Resolver por nome evita nil.
local function campo(nome)
  for _, p in pairs(ports) do
    if p.fields[nome] then return p.fields[nome] end
  end
  error('campo inexistente: ' .. nome)
end
local P2HK, P1UP = campo('P2 Button 6'), campo('P1 Up')
local scr = manager.machine.screens[':screen']
local HUD_ON, HIT_ON, MENU_OPEN = 0xff7f06, 0xff7f37, 0xff7f07
local PREV, PLOW = 0xff7f19, 0xff7fb8
local STATE = 0xff8008

local frame, n, shot, aberto = 0, 0, 0, false
emu.register_frame_done(function()
  frame = frame + 1
  if frame == 1100 then F2['Coin 1']:set_value(1) end
  if frame == 1104 then F2['Coin 1']:clear_value() end
  if frame == 1120 then F2['Coin 1']:set_value(1) end
  if frame == 1124 then F2['Coin 1']:clear_value() end
  if frame == 1240 then F2['2 Players Start']:set_value(1) end
  if frame == 1248 then F2['2 Players Start']:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10) end
  if prog:read_u16(STATE) == 0x0a and n == 0 then
    n = 1
    prog:write_u8(HUD_ON, HUDW); prog:write_u8(HIT_ON, HITW)
    say(TAG .. ' LUTA ' .. frame .. '\n')
  end
  if n == 0 then return end
  n = n + 1

  -- luta de verdade o tempo todo (P1 soco, P2 soco/chute), antes e durante o menu
  if LUTA == 1 then
    if n % 24 == 0 then F0['P1 Button 3']:set_value(1) end
    if n % 24 == 4 then F0['P1 Button 3']:clear_value() end
    if n % 31 == 10 then F0['P2 Button 3']:set_value(1) end
    if n % 31 == 14 then F0['P2 Button 3']:clear_value() end
    if n % 53 == 20 then P2HK:set_value(1) end
    if n % 53 == 24 then P2HK:clear_value() end
    -- P1 Up NAO e apertado de proposito: dentro do menu ele troca de aba e polui a
    -- serie (aconteceu em mc_v42, que caiu na aba MISC no meio da medicao).
  end

  -- abre o menu e deixa aberto
  if n == 220 then F2['1 Player Start']:set_value(1) end
  if n == 280 then F2['1 Player Start']:clear_value() end
  if not aberto and prog:read_u8(MENU_OPEN) == 1 then
    aberto = true
    say(TAG .. ' MENU-ABRIU n=' .. n .. ' PREV=' .. prog:read_u8(PREV) ..
        ' PLOW=' .. prog:read_u16(PLOW) .. '\n')
  end
  if aberto and n >= 320 and shot < NSHOT then
    scr:snapshot(string.format('%s/m%03d.png', CAM, shot))
    if shot % 20 == 0 then
      say(TAG .. ' m' .. string.format('%03d', shot) .. ' n=' .. n ..
          ' MENU=' .. prog:read_u8(MENU_OPEN) .. ' HUD=' .. prog:read_u8(HUD_ON) ..
          ' HIT=' .. prog:read_u8(HIT_ON) ..
          ' PREV=' .. prog:read_u8(PREV) .. ' PLOW=' .. prog:read_u16(PLOW) ..
          ' estado=' .. string.format('%04x', prog:read_u16(STATE)) .. '\n')
    end
    shot = shot + 1
  end
  if shot >= NSHOT then
    say(TAG .. ' FIM shots=' .. shot .. ' n=' .. n .. ' MENU=' .. prog:read_u8(MENU_OPEN) ..
        ' estado=' .. string.format('%04x', prog:read_u16(STATE)) .. '\n')
    LOG:close(); manager.machine:exit()
  end
end)
say(TAG .. ' inicio\n')
