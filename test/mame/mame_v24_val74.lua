-- V24 PROBE 74 - dois resultados numa rodada:
--  (1) despeja a lista de objetos durante a luta para achar OS AZULEJOS REAIS da
--      barra de life/super (o HUD nativo) - e o pitch/y deles.
--  (2) monta uma grade de 20 celulas com azulejos candidatos (os 20 indices mais
--      frequentes na faixa do HUD, mais os vizinhos) na linha 0x0A1 pintada por
--      nos de MAGENTA.  Magenta nao existe no palco, entao a fracao de pixels
--      magenta por celula mede a cobertura REAL do azulejo sem contaminacao.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/../'
CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/'
local TAG = 'p74'
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end
end
local fh = io.open(CHIP, 'rb')
local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end

local UNDER = nil
for p = 0x380000, 0x38ffff, 2 do
  if prog:read_u16(p) == 0xe058 and prog:read_u16(p + 2) == 0x0038 then UNDER = p; break end
end
say(string.format('P74 UNDER=%s\n', UNDER and string.format('%06X', UNDER) or 'NAO'))

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local frame, tfight, done = 0, nil, false

local function dump_list()
  local freq, lines = {}, {}
  for i = 0, 178 do
    local e = 0x709368 + i * 8   -- 0x700000 e write-only; ler pelo espelho
    local w0 = prog:read_u16(e)
    local y = prog:read_u16(e + 2)
    local t = prog:read_u16(e + 4)
    local a = prog:read_u16(e + 6)
    if t ~= 0 then
      local x = w0 & 0x1ff
      lines[#lines + 1] = string.format('%3d x=%3d y=%3d t=%04X a=%04X', i, x - 64, y - 16, t, a)
      if y - 16 <= 60 then freq[t] = (freq[t] or 0) + 1 end
    end
  end
  table.sort(lines)
  say('P74 lista (' .. #lines .. ' registros nao vazios, faixa superior):\n')
  for _, l in ipairs(lines) do say('  ' .. l .. '\n') end
  local arr = {}
  for t, n in pairs(freq) do arr[#arr + 1] = { t = t, n = n } end
  table.sort(arr, function(p, q) return p.n > q.n end)
  local s = {}
  for i = 1, math.min(24, #arr) do s[#s + 1] = string.format('%04X x%d', arr[i].t, arr[i].n) end
  say('P74 tiles mais frequentes na faixa do HUD (tela y<=60): ' .. table.concat(s, ' ') .. '\n')
  return arr
end

emu.register_frame_done(function()
  frame = frame + 1
  if frame == 1100 then coin:set_value(1) end
  if frame == 1104 then coin:clear_value() end
  if frame == 1120 then coin:set_value(1) end
  if frame == 1124 then coin:clear_value() end
  if frame == 1160 then s1:set_value(1) end
  if frame == 1168 then s1:clear_value() end
  if frame == 1240 then s2:set_value(1) end
  if frame == 1248 then s2:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, 0x0a); prog:write_u8(0xff8bdf, 0x0a) end
  if prog:read_u16(0xff8008) == 0x0a and not tfight then
    tfight = frame
    prog:write_u8(0xff7f04, 0)
    say(string.format('P74 LUTA %d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  if t == 200 and not done then
    done = true
    local arr = dump_list()
    -- linha 0x0A1 = magenta (cor inexistente no palco)
    for pen = 0, 15 do prog:write_u16(0x900000 + (0x0a1 * 16 + pen) * 2, 0x0F0F) end
    -- candidatos: os 12 tiles mais frequentes + 8 vizinhos deles + controles
    local cand = {}
    for i = 1, math.min(12, #arr) do cand[#cand + 1] = arr[i].t end
    for i = 1, math.min(4, #arr) do
      cand[#cand + 1] = arr[i].t + 1
      cand[#cand + 1] = arr[i].t - 1
    end
    cand[#cand + 1] = 0xf130; cand[#cand + 1] = 0xf244; cand[#cand + 1] = 0xf3cc
    while #cand < 40 and #arr > 0 do cand[#cand + 1] = arr[1].t + #cand end
    local col = 0
    for i = 1, 40 do
      local e = UNDER + (i - 1) * 8
      local xobj = 0x58 + (col % 10) * 32
      local yobj = 0x90 + math.floor(col / 10) * 20
      poke16(e + 0, 0xe000 + xobj)
      poke16(e + 2, yobj)
      poke16(e + 4, 0xf000 + ((cand[i] & 0x0fff)))   -- mesmos flags do nosso painel
      poke16(e + 6, 0x10a1)
      if col < 10 then
        say(string.format('P74 cel%2d x=%3d y=%3d tile=%04X\n', col, xobj - 64, yobj - 16, cand[i]))
      end
      col = col + 1
    end
    say('P74 grade montada\n')
  elseif t == 240 then
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-grade.png')
    say('P74 FIM\n')
    manager.machine:exit()
  end
  if frame > 20000 then say('P74 TIMEOUT\n'); manager.machine:exit() end
end)
say('P74 inicio\n')
