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
local TAG = (os.getenv('V21_TAG') or 'p27')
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
local B6 = f1['P1 Button 6']

local YB = 0x4c                    -- obj y 76 -> screen 60..76 (dentro do painel, estatico)
local XB = 64 + 40                 -- obj x -> screen x 40
local LOTES = {}
local A1 = { 0x0000, 0x0001, 0x0002, 0x0003, 0x0004, 0x0005, 0x0006, 0x0007, 0x0008, 0x0009 }
local A2 = { 0x000a, 0x000b, 0x000c, 0x000d, 0x000e, 0x000f, 0x1109, 0x0109, 0x1009, 0x110d }
local LOTES = {}
for _, par in ipairs({ {0xf270,A1,'h0'}, {0xf270,A2,'h1'}, {0xf25c,A1,'q0'}, {0xf25c,A2,'q1'},
                       {0x802d,A1,'d0'}, {0x805f,A1,'u0'} }) do
  LOTES[#LOTES + 1] = { nome = par[3], code = par[1], attrs = par[2] }
end
local function pinta(l, k)
  if l.code then
    for i = 0, 9 do
      poke16(TAB + i * 8 + 0, 0xe000 + (XB + i * 16))
      poke16(TAB + i * 8 + 2, YB)
      poke16(TAB + i * 8 + 4, l.code)
      poke16(TAB + i * 8 + 6, l.attrs[i + 1])
    end
    say('LOTE ' .. l.nome .. ' code=' .. string.format('%04X', l.code) .. ' attrs=0..9\n')
  else
    for i = 0, 9 do
      poke16(TAB + i * 8 + 0, 0xe000 + (XB + i * 16))
      poke16(TAB + i * 8 + 2, YB)
      poke16(TAB + i * 8 + 4, l.codes[i + 1])
      poke16(TAB + i * 8 + 6, l.attr)
    end
    local s = 'LOTE ' .. l.nome .. ' attr=000D codes='
    for i = 1, 10 do s = s .. string.format(' %04X', l.codes[i]) end
    say(s .. '\n')
  end
end

-- parte 2: historia compacta dos dois campos de stun do P2
local HIST = {}
local hits, dizzy = 0, nil
local MAX1, MAX2, LAST1, LAST2, ZEROS = 0, 0, 0, 0, 0
local frame, tfight = 0, nil
local W1, W2 = 0xff88ab, 0xff88ad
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
  if frame == 1250 then
    prog:write_u8(0xff87df, 0x0a); prog:write_u8(0xff8bdf, 0x0a)
  end
  if prog:read_u16(0xff8008) == 0x0a and not tfight then
    tfight = frame
    prog:write_u8(0xff7f06, 1)     -- HUD LIGADO: e o copiao do underlay que desenha
    prog:write_u8(0xff7f04, 0)     -- stun NORMAL
    say(string.format('P27 LUTA frame=%d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  if t == 60 then
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-base.png'); say('P27 shot base\n')
  end
  for k = 1, #LOTES do
    if t == 80 + (k - 1) * 30 then restaurar(); pinta(LOTES[k], k) end
    if t == 95 + (k - 1) * 30 then
      manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. LOTES[k].nome .. '.png')
      say('P27 shot ' .. LOTES[k].nome .. '\n')
    end
  end
  if t == 80 + #LOTES * 30 + 20 then restaurar(); say('P27 tiles fim\n') end
  -- a partir daqui o HUD nao interessa mais: desliga para nao mudar a faixa
  if t == 80 + #LOTES * 30 + 40 then prog:write_u8(0xff7f06, 0); say('P27 HUD off\n') end
  -- fase 2: bater ate estornar (vida congelada para a rodada nao acabar)
  if t > 340 then
    prog:write_u8(0xff8478, 144); prog:write_u8(0xff8878, 144)
    prog:write_u8(0xff860a, 144); prog:write_u8(0xff8a0a, 144)
    if t > 360 then
      if (t % 30) < 8 then RT:set_value(1) else RT:clear_value() end
      if (t % 20) < 4 then B6:set_value(1) else B6:clear_value() end
      if (t % 20) == 4 then hits = hits + 1 end
    end
    local v1, v2 = prog:read_u8(W1), prog:read_u8(W2)
    if v1 > MAX1 then MAX1 = v1 end
    if v2 > MAX2 then MAX2 = v2 end
    if LAST1 >= 12 and v1 == 0 then
      ZEROS = ZEROS + 1
      say(string.format('P27 ZEROU #%d t=%d de=%d hits=%d st=%02X\n', ZEROS, t, LAST1, hits, prog:read_u8(0xff8851)))
      manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-zero' .. ZEROS .. '.png')
    end
    LAST1 = v1
    HIST[#HIST + 1] = string.format('%d,%d,%d,%02X', t, v1, v2, prog:read_u8(0xff8851))
    if t % 300 == 0 then
      say(string.format('P27 t=%d hits=%d MAX w1=%d w2=%d ab=%02X st=%02X\n',
                        t, hits, MAX1, MAX2, v1, prog:read_u8(0xff8851)))
    end
    if t == 2200 then
      local f = io.open(OUT .. TAG .. '-hist.txt', 'w')
      for _, s2 in ipairs(HIST) do f:write(s2 .. '\n') end
      f:close()
      say(string.format('P27 FIM hits=%d MAX_w1=%d MAX_w2=%d zeros=%d\n', hits, MAX1, MAX2, ZEROS))
      manager.machine:exit()
    end
  end
  if frame > 9500 then say('P27 TIMEOUT\n'); manager.machine:exit() end
end)
say('P27 inicio\n')
