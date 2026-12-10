-- V50/V51: onde a VRAM e ESTAVEL durante a luta?
--
-- A camada de objetos he reconstruida pelo jogo todo quadro (provado na V49b pela
-- mame_v49_flick2.lua: o bloco do painel aparece so no quadro em que redesenhamos e
-- some nos 63 seguintes).  Entao nao da para guardar HUD na camada de objetos.
--
-- A VRAM de graphic (0x900000..0x92ffff, m_gfxram no cps2.cpp 0.264) contem a
-- paleta e os TILEMAPS das tres camadas de scroll.  Tilemaps sao celulas que
-- PERSISTEM: o jogo escreve nelas quando o cenario muda, nao todo quadro.  Se
-- existir uma regiao grande que nunca muda durante a luta, nos podemos pintar o
-- painel ali UMA vez e o custo por quadro cai a zero.
--
-- Esta sonda nao presuppoe knowledge do layout: ela roda ~600 quadros de luta e
-- marca, palavra por palavra, o que MUDOU em algum quadro.  No fim imprime os
-- maiores intervalos de palavras estaveis (em enderecos de CPU), com um resumo do
-- conteudo, para eu reconhecer o formato de celula (par [atributo, code]).
--
-- Uso:  V37_CHIP=/tmp/chip_v49a.bin V38_TAG=v50vram \
--         mame ssf2xjr1d -rompath "roms_v45gfx;dependencia_HLE_SEM_SOM_NAO_GRAVAR" \
--           -autoboot_script ../reversal_impl/mame_v50_vram.lua -autoboot_delay 0 \
--           -nothrottle -video none -sound none -skip_gameinfo
local TAG = os.getenv('V38_TAG') or 'v50vram'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local CHIP = os.getenv('V37_CHIP') or '/tmp/chip_v49a.bin'
local N = tonumber(os.getenv('V38_NF')) or 600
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
if not fh then say(TAG .. ' SEM CHIP ' .. CHIP .. '\n'); os.exit(1) end
local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
say(TAG .. ' chip ' .. CHIP .. ' ' .. #raw .. 'B\n')

local ports = manager.machine.ioport.ports
local in2, in0 = ports[':IN2'], ports[':IN0']
local coin, s1 = in2.fields['Coin 1'], in2.fields['1 Player Start']
local HUD_ON, HIT_ON = 0xff7f06, 0xff7f37

local BASE, WORDS = 0x900000, 0x30000 / 2
local prev, dirty = nil, {}
local frame, tfight, n = 0, nil, 0

local function snapshot()
  local cur = {}
  for i = 0, WORDS - 1 do cur[i] = prog:read_u16(BASE + i * 2) end
  return cur
end

local function fim()
  local estaveis, run, s = {}, 0, nil
  for i = 0, WORDS - 1 do
    if not dirty[i] then
      if run == 0 then s = i end
      run = run + 1
    else
      if run >= 64 then estaveis[#estaveis + 1] = { s, run } end
      run = 0
    end
  end
  if run >= 64 then estaveis[#estaveis + 1] = { s, run } end
  table.sort(estaveis, function(a, b) return a[2] > b[2] end)
  say(string.format('%s quadros=%d palavras=%d estaveis=%d sujas=%d\n',
    TAG, n, WORDS, (function() local t = 0 for _, e in ipairs(estaveis) do t = t + e[2] end return t end)(),
    (function() local t = 0 for _ in pairs(dirty) do t = t + 1 end return t end)()))
  for k = 1, math.min(#estaveis, 24) do
    local e = estaveis[k]
    local a0 = BASE + e[1] * 2
    local hex = {}
    for j = 0, 7 do hex[#hex + 1] = string.format('%04x', prog:read_u16(a0 + j * 2)) end
    say(string.format('%s ESTAVEL w=%d %d palavras (0x%06x..0x%06x)  ini: %s\n',
      TAG, k, e[2], a0, a0 + e[2] * 2 - 2, table.concat(hex, ' ')))
  end
  say(TAG .. ' FIM\n'); LOG:close(); manager.machine:exit()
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
  local lut = (prog:read_u16(0xff8008) == 0x0a)
  if lut and not tfight then
    tfight = frame
    say(TAG .. ' LUTA ' .. tfight .. '\n')
    prog:write_u8(HUD_ON, 0); prog:write_u8(HIT_ON, 0)
    prev = snapshot()
    return
  end
  if not tfight then return end
  n = n + 1
  if n % 15 == 0 then
    prog:write_u8(HUD_ON, 0); prog:write_u8(HIT_ON, 0)   -- quadro limpo: so o jogo
  end
  if n > 30 then
    local cur = snapshot()
    for i = 0, WORDS - 1 do
      if cur[i] ~= prev[i] then dirty[i] = true end
    end
    prev = cur
  end
  if n >= N then fim() end
  if frame > 60000 then say(TAG .. ' TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say(TAG .. ' inicio\n')
