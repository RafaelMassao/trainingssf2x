-- V47: GHOST FUNCIONANDO COM O PAINEL ASSADO.
--
-- A sonda velha (mame_v21_ghost43.lua) monta uma fila de pulsos e um dos campos
-- ('P1 Button 1' em IN1) nao existe neste set: no quadro em que esse pulo vence,
-- o callback morre ANTES de apertar a ficha e o teste nunca liga a gravacao --
-- por isso ele devolvia st=0/len=0 para TODOS os chips (V42, V44, V46, V47).
-- Esta sonda fala direto com as portas, sem fila, e usa os enderecos REAIS do
-- motor (tools/ghost_v18.inc): GH_STATE 0xff3002 (0 parado, 1 gravando, 2
-- tocando), GH_LEN 0xff3006, GH_POS 0xff3008, GH_BANNER 0xff3005, GH_ERR
-- 0xff3004, GH_SEQ 0xff300c.
--
-- O ponto que importa para a V47: o aviso GRAVANDO/TOCANDO e o painel do Boxer
-- compartilham a fila de objetos e o espelho do banco B (a base do espelho mudou
-- de 0x7093C8 para 0x709398 porque gh_v28_painel passou de 12 para 6 registros).
-- Entao a sonda fotografa com o painel LIGADO durante os tres estados e o cinto
-- python confere se o painel aparece inteiro em todo quadro.
--
-- Envs: V37_CHIP (obrig), V38_TAG, V38_CAM.
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local TAG = os.getenv('V38_TAG') or 'gh'
local CHIP = os.getenv('V37_CHIP')
local CAM = os.getenv('V38_CAM') or (OUT .. TAG)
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
say(TAG .. ' chip ' .. CHIP .. '\n')

local ports = manager.machine.ioport.ports
local F0, F2 = ports[':IN0'].fields, ports[':IN2'].fields
local coin = F2['Coin 1']
local RT, LT, DN = F0['P1 Right'], F0['P1 Left'], F0['P1 Down']
local scr = manager.machine.screens[':screen']
local HUD_ON, HIT_ON, MENU_OPEN = 0xff7f06, 0xff7f37, 0xff7f07
local GH_STATE, GH_FLAGS, GH_ERR, GH_BANNER = 0xff3002, 0xff3003, 0xff3004, 0xff3005
local GH_LEN, GH_POS, GH_SEQ = 0xff3006, 0xff3008, 0xff300c
local PREV = 0xff7f19
local STATE = 0xff8008
local X2 = 0xff8854

local frame, t0, shot = 0, nil, 0
local function tap(rel, frames)          -- aperta a ficha em t0+rel por N quadros
  if frame == t0 + rel then coin:set_value(1) end
  if frame == t0 + rel + (frames or 6) then coin:clear_value() end
end
local function stick(rel, dur)           -- manche para a direita durante a gravacao
  if frame == t0 + rel then RT:set_value(1) end
  if frame == t0 + rel + dur then RT:clear_value() end
end
local function ler(nome)
  say(string.format(TAG .. ' %-14s st=%d flags=%02X err=%d banner=%d len=%d pos=%d ' ..
      'prev=%d x2=%d\n', nome, prog:read_u8(GH_STATE), prog:read_u8(GH_FLAGS),
      prog:read_u8(GH_ERR), prog:read_u8(GH_BANNER), prog:read_u16(GH_LEN),
      prog:read_u16(GH_POS), prog:read_u8(PREV), prog:read_u16(X2)))
end
local function foto(nome)
  scr:snapshot(string.format('%s/g%02d-%s.png', CAM, shot, nome)); shot = shot + 1
end

emu.register_frame_done(function()
  frame = frame + 1
  if frame == 1100 then F2['Coin 1']:set_value(1) end
  if frame == 1104 then coin:clear_value() end
  if frame == 1160 then F2['1 Player Start']:set_value(1) end
  if frame == 1168 then F2['1 Player Start']:clear_value() end
  if frame == 1240 then F2['2 Players Start']:set_value(1) end
  if frame == 1248 then F2['2 Players Start']:clear_value() end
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
  -- PLIM-PLIM (toque rapido, 14 quadros de intervalo) liga a gravacao
  tap(60, 6); tap(74, 6)
  stick(90, 60)
  if n == 100 or n == 130 or n == 150 then ler('gravando'); foto('grav') end
  -- um toque simples = para de gravar e toca
  tap(170, 6)
  if n == 200 or n == 240 or n == 300 then ler('tocando'); foto('toc') end
  -- segundo play (mais um toque) nao deve travar
  tap(330, 6)
  if n == 380 then ler('depois-2toque') end
  -- e regravar por cima
  tap(400, 6); tap(414, 6)
  if n == 450 then ler('regravando'); foto('rev') end
  if n == 470 then
    local st = prog:read_u8(GH_STATE)
    local bn = prog:read_u8(GH_BANNER)
    local len = prog:read_u16(GH_LEN)
    ler('fim')
    say(TAG .. ' VEREDITO st_final=' .. st .. ' banner_visto=' .. bn ..
        ' len=' .. len .. ' shots=' .. shot ..
        (st ~= 0 and len > 0 and ' >>> GHOST VIVO <<<\n' or ' >>> GHOST MORTO <<<\n'))
    LOG:close(); manager.machine:exit()
  end
end)
say(TAG .. ' inicio\n')
