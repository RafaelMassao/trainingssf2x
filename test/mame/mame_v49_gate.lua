-- V49: Raio-X do guarda do painel, quadro a quadro.
--
-- A bateria flagrou flicker na V49b: os quadros RUINS sao 1,2,65,66,129 -- os
-- primeiros depois de cada redesenho forcado do guarda (tick mod 64 = 0).  Esta
-- sonda nao tira print: no fim de cada quadro le a sombra do guarda e a RAM de
-- objetos e responde tres perguntas:
--   1) quantos registros do painel tem azulejo vivo, e em que endereco;
--   2) onde estao o cursor salvo (SIGB+20), a saida do painel (+18) e o rastro (+1c);
--   3) o padrao bate com o tick do guarda?
-- Se o painel some com SIGOUT/TAILPC acima do bloco, a cauda com delta esta
-- apagando os proprios registros; se o cursor salvo muda de pool, o guarda mentiu.
--
-- Envs: V37_CHIP (obrig), V38_TAG, V38_NF (quadros logados, default 150),
--       V38_W0 (onde comeca a janela, default 880 -- a mesma do flick probe).
local CHIP = os.getenv('V37_CHIP') or '/tmp/chip_v49b.bin'
local TAG = os.getenv('V38_TAG') or 'g49'
local NF = tonumber(os.getenv('V38_NF') or '150')
local W0 = tonumber(os.getenv('V38_W0') or '880')
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local log = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) log:write(s); log:flush() end

local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end
end
local f = io.open(CHIP, 'rb'); local raw = f:read('*a'); f:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
say(TAG .. ' chip ' .. CHIP .. '\n')

local ports = manager.machine.ioport.ports
local F2 = ports[':IN2'].fields
local SIGB = 0xff7a00        -- 0..f assinatura, 10/16 tick, 14 cursor, 18 saida, 1c rastro
local PAIN_BASE = 0x00701368 -- registro 621 = OBJ_FIRST do pool da luta
local NREC = 64              -- 64 registros = 512 bytes
local frame, n = 0, nil

-- Azulejo vivo: codigo != 0 e cor != 0 no par de long do banco A.
local function vivos()
  local best, besta = 0, -1
  for a = PAIN_BASE, PAIN_BASE + NREC * 8 - 8, 8 do
    local c = prog:read_direct_u16(a + 4)
    local code = prog:read_direct_u16(a + 6)
    if code ~= 0 and c ~= 0 then
      best = best + 1
      if besta < 0 then besta = a end
    end
  end
  return best, besta
end

emu.register_frame_done(function()
  frame = frame + 1
  -- mesma sequencia do mame_v40_flick.lua (ficha, starts, dois Boxer): sem o char
  -- 10 o corpo do painel nem roda, e foi assim que a primeira versao desta sonda
  -- devolveu a sombra zerada.
  if frame == 1100 then F2['Coin 1']:set_value(1) end
  if frame == 1104 then F2['Coin 1']:clear_value() end
  if frame == 1120 then F2['Coin 1']:set_value(1) end
  if frame == 1124 then F2['Coin 1']:clear_value() end
  if frame == 1160 then F2['1 Player Start']:set_value(1) end
  if frame == 1168 then F2['1 Player Start']:clear_value() end
  if frame == 1240 then F2['2 Players Start']:set_value(1) end
  if frame == 1248 then F2['2 Players Start']:clear_value() end
  if frame == 1250 then
    prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10)
  end
  if prog:read_direct_u16(0xff8008) == 0x0a and not n then
    n = 0
    prog:write_direct_u8(0xff7f06, 1)   -- HUD ligado
    prog:write_direct_u8(0xff7f37, 0)   -- caixas desligadas: só o painel
    say(string.format('%s LUTA %d\n', TAG, frame))
  end
  if not n then return end
  n = n + 1
  if n < W0 then return end
  local k = n - W0
  local nv, na = vivos()
  say(string.format(
    '%s q=%d tick=%d cur=%06x out=%06x tail=%06x prev=%d vivos=%d base=%06x sig=%08x\n',
    TAG, k, prog:read_direct_u16(SIGB + 16),
    prog:read_direct_u32(SIGB + 20), prog:read_direct_u32(SIGB + 24),
    prog:read_direct_u32(SIGB + 28), prog:read_direct_u8(0xff7f19),
    nv, na, prog:read_direct_u32(SIGB)))
  if k == NF then
    say(string.format('%s FIM q=%d\n', TAG, k))
    log:close(); manager.machine:exit()
  end
end)
