-- V44-sonda: por que o menu de treino pisca?
--
-- Le, a cada quadro com o menu aberto:
--   GH_V44_MBCAL (0xff7d10)  = 0x5a  -> gh_v34_menu_bg_v34 DESENHOU o fundo neste quadro
--   GH_V44_CLIP  (0xff7d11)  = 0xff  -> algum WREC2 bateu no teto OBJ_END e PERDEU registro
--   PREV (0xff7f19) / PLOW (0xff7fb8)
--   presenca do registro da linha de cima da moldura (0xe0300070 / 0xf2730009) na fila,
--   varrendo a janela espelhada (0x708000 mirror 0x6000 -> 0x709368 = OBJ_FIRST no banco B).
-- Depois limpa as sondas para o proximo quadro.  Fotografa os primeiros NSHOT quadros com o
-- mesmo indice do log, para casar sintoma de tela com a contagem.
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local TAG = os.getenv('V38_TAG') or 'mp'
local CHIP = os.getenv('V37_CHIP') or '/tmp/chip_v44probe.bin'
local CAM = os.getenv('V38_CAM') or (OUT .. TAG)
local HUDW = tonumber(os.getenv('V38_HUD') or '1')
local HITW = tonumber(os.getenv('V38_HIT') or '0')
local LUTA = tonumber(os.getenv('V38_LUTA') or '1')
-- V38_REASSERT=1 reafirma HIT_ON todo quadro: ABRIR o menu zera o flag (comportamento
-- conhecido do wrapper), entao sem isto o cinto nunca mede "menu + caixas" de verdade,
-- que e o cenario que o usuario usa (MISC -> HITBOX -> LIGADO com o menu aberto).
local REASSERT = tonumber(os.getenv('V38_REASSERT') or '0')
local NSHOT = tonumber(os.getenv('V38_NSHOT') or '60')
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
local scr = manager.machine.screens[':screen']
local HUD_ON, HIT_ON, MENU_OPEN = 0xff7f06, 0xff7f37, 0xff7f07
local MBCAL, MCLIP, PREV, PLOW = 0xff7d10, 0xff7d11, 0xff7f19, 0xff7fb8
local STATE = 0xff8008
local BASES = {0x709368, 0x701368}     -- banco B (legivel) e banco A (leitura devolve 0)
-- Primeiro registro do fundo do menu, na codificacao real do WREC2:
--   long1 = 0xe0000000 | (x<<16) | y   com x=V34_BG_X0=0x70, y=V34_BG_Y0=0x40
--   long2 = swap(0x0000f270) | attr    com attr=V34_BG_ATTR=0x0109
local TOPO_HI, TOPO_LO = 0xe0700040, 0xf2700109
-- ultimo registro do fundo (ultima coluna da ultima fileira) para contar presenca
local function quantos_menu(base)
  local c = 0
  for i = 0, 199 do
    if prog:read_u32(base + 8 * i) == TOPO_HI and prog:read_u32(base + 8 * i + 4) == TOPO_LO then
      c = c + 1
    end
  end
  return c
end

local function acha_borda(base)
  for i = 0, 199 do
    if prog:read_u32(base + 8 * i) == TOPO_HI and prog:read_u32(base + 8 * i + 4) == TOPO_LO then
      return i
    end
  end
  return -1
end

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

  if LUTA == 1 then
    if n % 24 == 0 then F0['P1 Button 3']:set_value(1) end
    if n % 24 == 4 then F0['P1 Button 3']:clear_value() end
    if n % 31 == 10 then F0['P2 Button 3']:set_value(1) end
    if n % 31 == 14 then F0['P2 Button 3']:clear_value() end
  end

  if n == 220 then F2['1 Player Start']:set_value(1) end
  if n == 280 then F2['1 Player Start']:clear_value() end
  if not aberto and prog:read_u8(MENU_OPEN) == 1 then
    aberto = true
    say(TAG .. ' MENU-ABRIU n=' .. n .. '\n')
  end
  if aberto then
    if REASSERT == 1 and HITW == 1 then prog:write_u8(HIT_ON, 1) end
    local mb = prog:read_u8(MBCAL)
    local cl = prog:read_u8(MCLIP)
    local pv = prog:read_u8(PREV)
    local pl = prog:read_u16(PLOW)
    local b1 = acha_borda(BASES[1])
    local b2 = acha_borda(BASES[2])
    if shot < NSHOT then
      scr:snapshot(string.format('%s/m%03d.png', CAM, shot))
      say(TAG .. string.format(' m%03d n=%d f=%d par=%d fundo=%s clip=%s PREV=%3d PLOW=%3d menuEmB=%2d posB=%3d MENU=%d HIT=%d',
          shot, n, frame, frame % 2, mb == 0x5a and 'SIM' or 'nao',
          cl == 0xff and 'PERDEU' or 'ok', pv, pl, quantos_menu(BASES[1]), b1,
          prog:read_u8(MENU_OPEN), prog:read_u8(HIT_ON)) .. '\n')
      shot = shot + 1
    end
    prog:write_u8(MBCAL, 0); prog:write_u8(MCLIP, 0)
    if shot >= NSHOT then
      say(TAG .. ' FIM shots=' .. shot .. ' n=' .. n .. '\n')
      LOG:close(); manager.machine:exit()
    end
  end
end)
say(TAG .. ' inicio\n')
