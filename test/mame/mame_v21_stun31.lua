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
local TAG = (os.getenv('V21_TAG') or 'p31')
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

local YB = 0x4c                    -- obj y 76 -> screen 60..76 (dentro do painel, estatico)
local XB = 64 + 40                 -- obj x -> screen x 40
-- PROBE 28: teto real do medidor de stun, com PROVA de que o golpe encosta
-- (vida do P2 caindo) e com o contador de acerto do proprio ghost como second
-- opinion.  Sem congelar a vida: deixo cair ate 40 e restauro para 100, assim a
-- rodada nao acaba mas cada hit aparece como queda.
local A1 = { 0x0000 }
local LOTES = {}
local frame, tfight = 0, nil
local W_AB, W_AD = 0xff885e, 0xff885c
local HP2, DBGHIT, SHAD = 0xff8878, 0xff301f, 0xff301c
local MAXAB, MAXAD, MAXSH, hits, drops, KO = 0, 0, 0, 0, 0, 0
local LASTHP, LASTAB, LASTAD0, SNAP, STLOG = 144, 0, 0, false, false
local HISTO = {}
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
    prog:write_u8(0xff7f06, 0)     -- HUD off: quero o jogo puro
    prog:write_u8(0xff7f04, 0)     -- stun NORMAL (sem NUNCA)
    say(string.format('P31 LUTA frame=%d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  if t < 40 then return end
  -- anda para dentro e bate: 3 apertos diferentes em ciclo
  if (t % 60) < 26 then RT:set_value(1) else RT:clear_value() end
  local apertado = 0
  if (t % 12) == 0 then B3:set_value(1); apertado = 1 end
  if (t % 12) == 3 then B3:clear_value() end
  if (t % 50) == 0 then B5:set_value(1); apertado = 2 end
  if (t % 50) == 4 then B5:clear_value() end
  if (t % 37) == 0 then B6:set_value(1); apertado = 3 end
  if (t % 37) == 3 then B6:clear_value() end
  if apertado > 0 then hits = hits + 1 end
  local hp = prog:read_u8(HP2)
  if hp < LASTHP then drops = drops + 1 end
  if hp <= 40 then prog:write_u8(HP2, 100); hp = 100 end
  LASTHP = hp
  local ab, ad = prog:read_u8(W_AB), prog:read_u8(W_AD)
  if ab > MAXAB then MAXAB = ab end
  if ad > MAXAD then
    MAXAD = ad
    local d = {}
    for i = -3, 7 do d[#d+1] = string.format('%02X=%02X', W_AD + i - 1, prog:read_u8(W_AD + i - 1)) end
    say(string.format('P31 NOVO MAX stun=%d t=%d ab=%d [%s]\n', ad, t, ab, table.concat(d, ' ')))
  end
  local sh = prog:read_u8(SHAD)
  if sh > MAXSH then MAXSH = sh end
  if LASTAB >= 10 and ad == 0 and ab == 0 then
    say(string.format('P31 ZEROU t=%d de=%d drops=%d hits=%d sh=%d\n', t, LASTAD0, drops, hits, sh))
  end
  if ad > 0 then LASTAD0 = ad end
  LASTAB = ad
  if t % 200 == 0 then
    HISTO[#HISTO + 1] = t
    say(string.format('P31 t=%d hits=%d drops=%d timer=%d stun=%d maxT=%d maxS=%d sh=%d maxSh=%d dbghit=%d st=%02X hp=%d\n',
      t, hits, drops, ab, ad, MAXAB, MAXAD, sh, MAXSH, prog:read_u8(DBGHIT), prog:read_u8(0xff8851), prog:read_u8(HP2)))
  end
  if ad >= 28 and not SNAP then SNAP = true; say(string.format('P31 ALTA ad=%d ab=%d t=%d st=%02X\n', ad, ab, t, prog:read_u8(0xff8851))) end
  if ad >= 20 and prog:read_u8(0xff8851) ~= 0x0E and prog:read_u8(0xff8851) ~= 0x00 and prog:read_u8(0xff8851) ~= 0x14 and not STLOG then
    STLOG = true
    say(string.format('P31 ESTADO RARO st=%02X ad=%d ab=%d t=%d\n', prog:read_u8(0xff8851), ad, ab, t))
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-raro.png')
  end
  if t == 1700 then
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-fim.png')
    say(string.format('P31 FIM hits=%d drops=%d maxAB=%d maxAD=%d maxShadow=%d dbghit=%d\n',
      hits, drops, MAXAB, MAXAD, MAXSH, prog:read_u8(DBGHIT)))
    manager.machine:exit()
  end
  if frame > 9800 then say('P31 TIMEOUT\n'); manager.machine:exit() end
end)
say('P31 inicio\n')
