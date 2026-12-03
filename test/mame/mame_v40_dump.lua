-- V40k: dump da RAM de objetos + custo por quadro.
-- Abre a luta (mesma sequencia da engine3), liga HUD+HITBOX, deixa estabilizar
-- e despeja o intervalo de objetos em hex.  Rodado com dois chips diferentes, o
-- diff prova que o laco magro escreve EXATAMENTE os mesmos azulejos, nas mesmas
-- posicoes.  TILES (0xff7fa8) e CALLS (0xff7fac) sao somados em 200 quadros pra
-- dizer quantos registros o desenho das caixas custa por quadro.
local TAG = os.getenv('V38_TAG') or 'dump'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local CHIP = os.getenv('V37_CHIP') or '/tmp/chip_s7.bin'
local DFIRST = tonumber(os.getenv('V38_DFIRST')) or 4400
local DSTEP = tonumber(os.getenv('V38_DSTEP')) or 60
local DNPIC = tonumber(os.getenv('V38_DNPIC')) or 4
local LOG = io.open(OUT .. 'dump_' .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end

local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end
end
local fh = io.open(CHIP, 'rb')
if not fh then say('SEM CHIP ' .. CHIP .. '\n'); LOG:close(); manager.machine:exit() return end
local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
say(TAG .. ' chip ' .. CHIP .. ' ' .. #raw .. 'B\n')

local function b(a) return prog:read_u8(a) end
local function w(a) return prog:read_u16(a) end
local ports = manager.machine.ioport.ports
local in2, in0 = ports[':IN2'], ports[':IN0']
local coin, s1 = in2.fields['Coin 1'], in2.fields['1 Player Start']
local P2F = {}
for pn, pt in pairs(ports) do
  for fn, f in pairs(pt.fields) do if fn:find('P2') then P2F[#P2F + 1] = f end end
end
local HUD_ON, HIT_ON = 0xff7f06, 0xff7f37
local FASE = os.getenv('V38_FASE') or '11'
local FH, FT = tonumber(FASE:sub(1,1)), tonumber(FASE:sub(2,2))
local CALLS, TILES = 0xff7fac, 0xff7fa8
local LIM = 0xff7fb0
local frame, tfight, nd, tsum, csum, lsum, nsum = 0, nil, 0, 0, 0, 0, 0
local function dump()
  -- registros de objeto: 4 words.  Varre o pool baixo e o do painel.
  local s = {}
  local a = 0x701368
  local lim = 0x702000                   -- painel + pool das caixas, fixo
  while a < lim do
    local x = w(a); local y = w(a + 2); local c = w(a + 4); local t = w(a + 6)
    s[#s + 1] = string.format('%06x:%04x,%04x,%04x,%04x', a, x, y, c, t)
    a = a + 8
  end
  say(TAG .. ' DUMP n=' .. #s .. ' lim=' .. string.format('%06x', lim) .. '\n')
  say(TAG .. ' ' .. table.concat(s, ' ') .. '\n')
end
emu.register_frame_done(function()
  frame = frame + 1
  if frame == 1100 then coin:set_value(1) end
  if frame == 1104 then coin:clear_value() end
  if frame == 1120 then coin:set_value(1) end
  if frame == 1124 then coin:clear_value() end
  if frame == 1160 then s1:set_value(1) end
  if frame == 1168 then s1:clear_value() end
  if frame == 1240 then in2.fields['2 Players Start']:set_value(1) end
  if frame == 1248 then in2.fields['2 Players Start']:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10) end
  if w(0xff8008) ~= 0x0a then return end
  if not tfight then
    tfight = frame
    prog:write_u8(HUD_ON, FH); prog:write_u8(HIT_ON, FT)
    say(TAG .. ' LUTA ' .. tfight .. ' FASE ' .. FASE .. '\n')
  end
  for k = 1, #P2F do P2F[k]:clear_value() end
  if frame > tfight + 40 and frame <= DFIRST then
    tsum = tsum + prog:read_u32(TILES)
    csum = csum + prog:read_u32(CALLS)
    lsum = lsum + (prog:read_u32(LIM) - 0x701368)
    nsum = nsum + 1
  end
  prog:write_u32(CALLS, 0); prog:write_u32(TILES, 0)
  if frame == DFIRST then
    say(string.format('%s CUSTO n=%d tiles_q=%.1f calls_q=%.2f cursor_q=%.1f\n',
        TAG, nsum, tsum / nsum, csum / nsum, lsum / nsum / 8))
  end
  if frame >= DFIRST and nd < DNPIC and (frame - DFIRST) % DSTEP == 0 then
    nd = nd + 1
    dump()
  end
  if nd >= DNPIC then
    say(TAG .. ' FIM ' .. frame .. '\n')
    LOG:close(); manager.machine:exit()
  end
end)
say(TAG .. ' inicio\n')
