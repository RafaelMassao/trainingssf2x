-- V44-sonda2: em que estagio a rotina do fundo do menu para, e onde fica o cursor?
-- Le (por quadro, com o menu aberto):
--   0xff7d10 estagio  11=fundo 22=topo 33=rodape 44=laterais 5a=completou
--   0xff7d11 0xff     algum WREC2M bateu no teto OBJ_END
--   0xff7d12 word     registro onde %a1 comecou   (base da fila do overlay)
--   0xff7d14 word     registro onde %a1 terminou
--   0xff7f19 PREV, 0xff7fb8 PLOW, 0xff7f07 MENU, 0xff7f37 HIT
-- Fotografa o mesmo indice do log.
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local TAG = os.getenv('V38_TAG') or 'ms'
local CHIP = os.getenv('V37_CHIP') or '/tmp/chip_v44probe2.bin'
local CAM = os.getenv('V38_CAM') or (OUT .. TAG)
local HUDW = tonumber(os.getenv('V38_HUD') or '1')
local HITW = tonumber(os.getenv('V38_HIT') or '0')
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
say(TAG .. ' chip ' .. CHIP .. ' luta=' .. LUTA .. ' hit=' .. HITW .. '\n')

local ports = manager.machine.ioport.ports
local function campo(nome)
  for _, p in pairs(ports) do
    if p.fields[nome] then return p.fields[nome] end
  end
  error('campo inexistente: ' .. nome)
end
local scr = manager.machine.screens[':screen']
local P1LP, P2LP, P2HK = campo('P1 Button 3'), campo('P2 Button 3'), campo('P2 Button 6')
local STG, CLIP, R0, R1 = 0xff7d10, 0xff7d11, 0xff7d12, 0xff7d14
local HUD_ON, HIT_ON, MENU_OPEN = 0xff7f06, 0xff7f37, 0xff7f07
local PREV, PLOW, STATE = 0xff7f19, 0xff7fb8, 0xff8008
local NOME = { [0x11] = 'PAROU_NO_FUNDO', [0x22] = 'PAROU_NO_TOPO',
               [0x33] = 'PAROU_NO_RODAPE', [0x44] = 'OK_LATERAIS', [0x5a] = 'OK' }

local frame, n, shot, aberto = 0, 0, 0, false
emu.register_frame_done(function()
  frame = frame + 1
  if frame == 1100 then campo('Coin 1'):set_value(1) end
  if frame == 1104 then campo('Coin 1'):clear_value() end
  if frame == 1120 then campo('Coin 1'):set_value(1) end
  if frame == 1124 then campo('Coin 1'):clear_value() end
  if frame == 1240 then campo('2 Players Start'):set_value(1) end
  if frame == 1248 then campo('2 Players Start'):clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10) end
  if prog:read_u16(STATE) == 0x0a and n == 0 then
    n = 1
    prog:write_u8(HUD_ON, HUDW); prog:write_u8(HIT_ON, HITW)
    say(TAG .. ' LUTA ' .. frame .. '\n')
  end
  if n == 0 then return end
  n = n + 1
  if LUTA == 1 then
    if n % 24 == 0 then P1LP:set_value(1) end
    if n % 24 == 4 then P1LP:clear_value() end
    if n % 31 == 10 then P2LP:set_value(1) end
    if n % 31 == 14 then P2LP:clear_value() end
    if n % 53 == 20 then P2HK:set_value(1) end
    if n % 53 == 24 then P2HK:clear_value() end
  end
  if n == 220 then campo('1 Player Start'):set_value(1) end
  if n == 280 then campo('1 Player Start'):clear_value() end
  if not aberto and prog:read_u8(MENU_OPEN) == 1 then
    aberto = true
    say(TAG .. ' MENU-ABRIU n=' .. n .. '\n')
  end
  if aberto then
    local st = prog:read_u8(STG)
    local cl = prog:read_u8(CLIP)
    local r0 = prog:read_u16(R0)
    local r1 = prog:read_u16(R1)
    if shot < NSHOT then
      scr:snapshot(string.format('%s/m%03d.png', CAM, shot))
      say(TAG .. string.format(' m%03d n=%d est=%02x(%s) clip=%s R0=%3d R1=%3d PREV=%3d PLOW=%3d HIT=%d',
          shot, n, st, NOME[st] or '?', cl == 0xff and 'PERDEU' or 'ok',
          r0, r1, prog:read_u8(PREV), prog:read_u16(PLOW), prog:read_u8(HIT_ON)) .. '\n')
      shot = shot + 1
    end
    prog:write_u8(STG, 0); prog:write_u8(CLIP, 0)
    if shot >= NSHOT then
      say(TAG .. ' FIM shots=' .. shot .. '\n')
      LOG:close(); manager.machine:exit()
    end
  end
end)
say(TAG .. ' inicio\n')
