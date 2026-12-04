-- V47: BARRAS DE STUN ASSADAS EM CENA REAL (P1 anda ate o P2 e soqueia sem parar).
--
-- Por que cena real e nao poke na RAM: a sombra do stun (tools/v21_hud_stun.inc,
-- GH20_P2M/GH20_P2L) so acumula quando o jogo VE um golpe chegar -- medir em
-- 0xff88aa/0xff88ac ou escrever direto em GH20_P2M devolve med=0 nos DOIS chips
-- (provado nesta rodada: os dois comportam-se identicos, o que tambem e uma
-- prova).  Entao a unica varredura honesta de k=0..12 e de baldes e uma lista de
-- golpes de verdade, e o cinto python casa as fotos pelo VALOR DO MEDIDOR.
--
-- O que a V47 muda: cada barra era 12 registros de pastilha e passa a ser 1
-- registro de faixa (nx = pares de bolinhas) + 1 do rabo impar.  A cor vem do
-- mesmo par (caneta,linha) medido na V30, entao a sequencia de cores ao longo da
-- linha da barra tem de ser IGUAL entre os dois chips para o mesmo valor.
--
-- Envs: V37_CHIP (obrig), V38_TAG, V38_CAM, V38_NSHOT (padrao 140).
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local TAG = os.getenv('V38_TAG') or 'br'
local CHIP = os.getenv('V37_CHIP')
local CAM = os.getenv('V38_CAM') or (OUT .. TAG)
local NSHOT = tonumber(os.getenv('V38_NSHOT')) or 140
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
if not CHIP then say(TAG .. ' SEM CHIP\n'); LOG:close(); os.exit(1) end
os.execute('mkdir -p ' .. CAM)
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v); if opcodes then opcodes:write_direct_u16(a, v) end
end
local fh = io.open(CHIP, 'rb'); local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
say(TAG .. ' chip ' .. CHIP .. ' nshot=' .. NSHOT .. '\n')
local ports = manager.machine.ioport.ports
local F2 = ports[':IN2'].fields
local F0 = ports[':IN0'].fields
local coin, s1p, s2p = F2['Coin 1'], F2['1 Player Start'], F2['2 Players Start']
local jab, strong, rt = F0['P1 Button 1'], F0['P1 Button 3'], F0['P1 Right']
local scr = manager.machine.screens[':screen']
local HUD_ON, HIT_ON, MENU_OPEN = 0xff7f06, 0xff7f37, 0xff7f07
local GH20_P2M, GH20_P2L = 0xff301c, 0xff301d
local P2_ST, PREV, PLOW, STATE = 0xff8851, 0xff7f19, 0xff7fb8, 0xff8008
local X1, X2 = 0xff8454, 0xff8854

local frame, t0, k = 0, nil, 0
emu.register_frame_done(function()
  frame = frame + 1
  if frame == 1100 then coin:set_value(1) end
  if frame == 1104 then coin:clear_value() end
  if frame == 1160 then s1p:set_value(1) end
  if frame == 1168 then s1p:clear_value() end
  if frame == 1240 then s2p:set_value(1) end
  if frame == 1248 then s2p:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10) end
  if t0 == nil then
    if prog:read_u16(STATE) == 0x0a then
      t0 = frame
      prog:write_u8(HUD_ON, 1); prog:write_u8(HIT_ON, 0); prog:write_u8(MENU_OPEN, 0)
      say(TAG .. ' LUTA ' .. frame .. '\n')
    end
    return
  end
  local n = frame - t0
  if n == 60 then rt:set_value(1) end                    -- anda para dentro
  if n >= 120 and n % 16 == 0 then jab:set_value(1) end  -- jab continuo
  if n >= 120 and n % 16 == 6 then jab:clear_value() end
  if n >= 120 and n % 160 == 15 then strong:set_value(1) end  -- e o forte, de vez em quando
  if n >= 120 and n % 160 == 21 then strong:clear_value() end
  if n >= 150 and n % 3 == 0 then
    local m = prog:read_u8(GH20_P2M)
    say(TAG .. string.format(' b%03d med=%d rel=%d prev=%d plow=%d p2st=%02X d=%d\n',
        k, m, prog:read_u8(GH20_P2L), prog:read_u8(PREV), prog:read_u16(PLOW),
        prog:read_u8(P2_ST), prog:read_u16(X2) - prog:read_u16(X1)))
    scr:snapshot(string.format('%s/b%03d-m%02d.png', CAM, k, m)); k = k + 1
    if k >= NSHOT then say(TAG .. ' FIM shots=' .. k .. '\n'); LOG:close(); manager.machine:exit() end
  end
  if n > 6000 then say(TAG .. ' FIM-TEMPO shots=' .. k .. '\n'); LOG:close(); manager.machine:exit() end
end)
say(TAG .. ' inicio\n')
