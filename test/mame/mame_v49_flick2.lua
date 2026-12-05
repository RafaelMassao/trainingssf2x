-- V49: flicker + estado no MESMO indice de quadro.
--
-- O v43_flick.py marcou os quadros ruins da V49b como 1,2 / 65,66 / 129 da serie
-- de 140 snapshots.  A sonda de estado separada (mame_v49_gate.lua) mostrou que o
-- guarda esta batendo (cur=701368, out=701478, prev=34, tick cicla em 64) e que a
-- redecoracao forcada cai ~2 quadros ANTES do par ruim.  Entao a pergunta agora e
-- fisica: o painel sumiu da fila (registros zerados), mudou de lugar, ou esta na
-- fila com a paleta errada (preto)?
--
-- Esta sonda faz o mesmo roteiro do mame_v40_flick.lua (ficha, starts, dois Boxer,
-- 140 quadros parados) e, para cada snapshot, loga:
--   * assinatura do guarda: tick, cur, out, tail, prev, GH_STATE e HUD/HIT;
--   * soma A e soma B dos 34 registros do painel (banco A = 0x701368, B = +0x8000);
--   * soma da CRAM inteira (0x900000..0x900800) para pegar mudanca de paleta;
--   * os 8 primeiros longs do bloco, hex, para conferir azulejo/cor na mao.
-- Assim da para bater indice por indice com o verdict do v43_flick.py.
--
-- Envs: V37_CHIP (obrig), V38_TAG, V38_CAM, V38_NSHOT (default 140).
local CHIP = os.getenv('V37_CHIP') or '/tmp/chip_v49b.bin'
local TAG = os.getenv('V38_TAG') or 'f49'
local CAM = os.getenv('V38_CAM') or ('/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/' .. TAG)
local NSHOT = tonumber(os.getenv('V38_NSHOT') or '140')
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
os.execute('mkdir -p ' .. CAM)
local log = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) log:write(s); log:flush() end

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
local F2 = ports[':IN2'].fields
local scr = manager.machine.screens[':screen']
local SIGB = 0xff7a00
local PAIN = 0x00701368
local NBLOCO = 34
local frame, n, shot = 0, 0, 0

local function soma(base)
  local s = 0
  for a = base, base + NBLOCO * 8 - 1, 2 do s = (s + prog:read_u16(a)) % 0x100000000 end
  return s
end
local function cramsum()
  local s = 0
  for a = 0x900000, 0x9007fe, 2 do s = (s + prog:read_u16(a)) % 0x100000000 end
  return s
end
local function hexbloco(base, k)
  local t = {}
  for a = base, base + k * 2 - 1, 2 do t[#t + 1] = string.format('%04x', prog:read_u16(a)) end
  return table.concat(t, ' ')
end

emu.register_frame_done(function()
  frame = frame + 1
  if frame == 1100 then F2['Coin 1']:set_value(1) end
  if frame == 1104 then F2['Coin 1']:clear_value() end
  if frame == 1120 then F2['Coin 1']:set_value(1) end
  if frame == 1124 then F2['Coin 1']:clear_value() end
  if frame == 1160 then F2['1 Player Start']:set_value(1) end
  if frame == 1168 then F2['1 Player Start']:clear_value() end
  if frame == 1240 then F2['2 Players Start']:set_value(1) end
  if frame == 1248 then F2['2 Players Start']:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10) end
  if prog:read_u16(0xff8008) == 0x0a and n == 0 then
    n = 1
    prog:write_u8(0xff7f06, 1); prog:write_u8(0xff7f37, 0); prog:write_u8(0xff7f3e, 0)
    say(TAG .. ' LUTA ' .. frame .. '\n')
  end
  if n == 0 then return end
  n = n + 1
  if n >= 900 and shot < NSHOT then
    scr:snapshot(string.format('%s/s%03d.png', CAM, shot))
    say(string.format(
      '%s s%03d tick=%d cur=%06x out=%06x tail=%06x prev=%d st=%d sA=%08x sB=%08x cram=%08x blk=%s\n',
      TAG, shot, prog:read_u16(SIGB + 16), prog:read_u32(SIGB + 20),
      prog:read_u32(SIGB + 24), prog:read_u32(SIGB + 28), prog:read_u8(0xff7f19),
      prog:read_u8(0xff3002), soma(PAIN), soma(PAIN + 0x8000), cramsum(),
      hexbloco(PAIN, 16)))
    shot = shot + 1
  end
  if shot >= NSHOT then
    say(TAG .. ' FIM shots=' .. shot .. '\n')
    log:close(); manager.machine:exit()
  end
end)
