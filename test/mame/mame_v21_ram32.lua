-- V21 PROBE 27 - (1) glifo fino + paleta por DIFERENCA de pixels e (2) teto real
-- do contador de stun, na mesma sessao.
--
-- Por que difernca: na sonda 25 eu medir a "tinta" contra a cor mais frequente da
-- caixa, mas a caixa caiu em cima do cenario (cor do chao/plateia), entao o que se
-- media era o proprio cenario.  Aqui cada lote e fotografado sobre a MESMA região
-- (fundo estatico, acima da cabeca dos lutadores) e comparado com a foto base:
-- pixel que mudou = tinta real do tile, e a extensao vertical = espessura.
--
-- Parte 2: para a barra superior (medidor) preciso do teto verdadeiro do contador
-- do jogo.  A referencia do POF mostra 34.  Congelo a vida dos dois (para a rodada
-- nao acabar) e BATER forte ate estornar, registrando os bytes do bloco do P2.
local CHIP = (os.getenv('V20_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10')
local OUT = (os.getenv('V20_OUT') or '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/')
local TAG = (os.getenv('V21_TAG') or 'p32')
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

local TAB = 0x381c8a   -- fast_hud_underlay_v7 no build CCEC037E (nm)
local salvos = {}
for i = 0, 9 do for k = 0, 3 do salvos[i * 4 + k + 1] = prog:read_u16(TAB + i * 8 + k * 2) end end
local function restaurar()
  for i = 0, 9 do for k = 0, 3 do poke16(TAB + i * 8 + k * 2, salvos[i * 4 + k + 1]) end end
end

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local f0 = ports[':IN0'].fields
local f1 = ports[':IN1'].fields
local RT = f0['P1 Right']
local B3, B5, B6 = f1['P1 Button 3'], f1['P1 Button 5'], f1['P1 Button 6']
-- PROBE 32: onde mora o contador de stun?  varre a RAM do jogo no pico de stun e
-- compara com uma baseline sem stun.  Metodo:
--   fase A: luta comeca, nao faco nada -> baseline (bytes 0xFF8000..0xFFBFFF)
--   fase B: rajada de golpes o mais rapido possivel -> no pico, le tudo de novo e
--           imprime cada byte que mudou; depois continuo batendo e marco quais
--             desses bytes sobem de valor a cada golpe (candidatos a medidor)
local LO, HI = 0xff8000, 0xffc000
local base, cand = {}, {}
local frame, tfight = 0, nil
local DBGHIT = 0xff301f
local function varredura(tabela)
  for a = LO, HI do tabela[a - LO + 1] = prog:read_u8(a) end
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
    prog:write_u8(0xff7f06, 0)
    prog:write_u8(0xff7f04, 0)
    say(string.format('P32 LUTA frame=%d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  if t == 60 then varredura(base); say('P32 baseline coletada\n') end
  if t >= 80 and t < 700 then
    -- anda e bate sem parar (jab + forte + chute alternados, janela curta)
    if (t % 40) < 22 then RT:set_value(1) else RT:clear_value() end
    if (t % 9) == 0 then B3:set_value(1) end
    if (t % 9) == 3 then B3:clear_value() end
    if (t % 23) == 0 then B5:set_value(1) end
    if (t % 23) == 4 then B5:clear_value() end
    if (t % 31) == 0 then B6:set_value(1) end
    if (t % 31) == 4 then B6:clear_value() end
  end
  if t == 700 then
    local cur = {}
    varredura(cur)
    local n = 0
    for i = 1, HI - LO + 1 do
      if cur[i] ~= base[i] then
        local a = LO + i - 1
        n = n + 1
        cand[a] = { min = 255, max = 0, nz = 0 }
        if n <= 400 then
          say(string.format('P32 DIF %06X %02X->%02X st=%02X\n', a, base[i], cur[i], prog:read_u8(0xff8851)))
        end
      end
    end
    say(string.format('P32 total_diferentes=%d dbghit=%d\n', n, prog:read_u8(DBGHIT)))
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-pico.png')
  end
  if t > 700 and t < 1500 then
    if (t % 40) < 22 then RT:set_value(1) else RT:clear_value() end
    if (t % 9) == 0 then B3:set_value(1) end
    if (t % 9) == 3 then B3:clear_value() end
    if (t % 23) == 0 then B5:set_value(1) end
    if (t % 23) == 4 then B5:clear_value() end
    if (t % 31) == 0 then B6:set_value(1) end
    if (t % 31) == 4 then B6:clear_value() end
    for a, e in pairs(cand) do
      local v = prog:read_u8(a)
      if v < e.min then e.min = v end
      if v > e.max then e.max = v end
      if v ~= 0 then e.nz = e.nz + 1 end
    end
  end
  if t == 1500 then
    -- candidatos: byte que oscila (cresce com golpe, decai com o tempo) em faixa razoavel
    local lista = {}
    for a, e in pairs(cand) do
      if e.max > e.min and e.nz > 3 and e.max <= 200 and (HI - a) > 200 then
        lista[#lista + 1] = { a = a, e = e }
      end
    end
    table.sort(lista, function(x, y) return (x.e.max - x.e.min) > (y.e.max - y.e.min) end)
    for i = 1, math.min(#lista, 60) do
      local L = lista[i]
      say(string.format('P32 CAND %06X min=%d max=%d nz=%d\n', L.a, L.e.min, L.e.max, L.e.nz))
    end
    say(string.format('P32 fim dbghit=%d st=%02X\n', prog:read_u8(DBGHIT), prog:read_u8(0xff8851)))
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-fim.png')
    manager.machine:exit()
  end
  if frame > 9500 then say('P32 TIMEOUT\n'); manager.machine:exit() end
end)
say('P32 inicio\n')
