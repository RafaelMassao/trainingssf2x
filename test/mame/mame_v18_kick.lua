-- V18K: diagnostico do byte de CHUTES na tocada do ghost.
-- A sonda do ghost mostra direcao e socos injetados corretamente (mir==buf), mas
-- LK/MK/HK nunca aparecem em 0xFF808A durante a reproducao.  Esta sonda imprime,
-- quadro a quadro, tudo que participa do caminho:
--   buffer[pos] (o que gravamos) | GH_SET0/1/2 (o que o gate calculou) |
--   portas cruas 0x804000/10/20 | espelhos 0xFF808B/8A | SEQ/SEEN/STATE.
-- Assim da para dizer se o erro esta no calculo do SET* ou se o jogo reescreve o
-- byte dos chutes a partir de outra leitura, ignorando os gates do IN1/IN2.
--
-- V18j: o anti-rebote e GH_DBNC=3 frames (50 ms), ou seja, o PLIM-PLIM rapido do
-- dedo ABRE a gravacao.  A agenda aqui mantem toque 1 em rel=10 e toque 2 em rel=60
-- (50 frames, dentro da janela de 75) - continua valendo; o que mudou e que pares de
-- 8..11 frames, antes descartados como rebote, agora tambem gravam (S5 cobre isso).
-- A leitura do buffer tambem passou a somar a metade ativa (GH_XBASE em 0xFF7940).
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local _o = cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if _o then _o:write_direct_u16(a, v) end end
local _raw = assert(io.open(ROOT .. 'delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10', 'rb')):read('*a')
for _i = 1, #_raw, 2 do poke16(0x380000 + _i - 1, _raw:byte(_i + 1) * 256 + _raw:byte(_i)) end
assert(p:read_direct_u16(0x782a0) == 0x4ef9, 'ROM3 sem hook')

local ports = manager.machine.ioport.ports
local in1, in2 = ports[':IN1'], ports[':IN2']
local coin = in2.fields['Coin 1']
local P1LK = in1.fields['P1 Button 4']   -- V18e: a gravacao le o P1
local P1HK = in1.fields['P1 Button 6']   -- HK do P1 mora no IN1 bit2

local function b(a) return p:read_u8(a) end
local function w(a) return p:read_u16(a) end

local GH_STATE, GH_LEN, GH_POS, GH_SEQ, GH_SEEN = 0xff3002, 0xff3006, 0xff3008, 0xff300c, 0xff300e
local GH_SET0, GH_SET1, GH_SET2 = 0xff3014, 0xff3016, 0xff3018
local GH_XBASE, GH_XDBNC = 0xff7940, 0xff7944
local BUF, MIRRORB, MIRRORA = 0xff3020, 0xff808b, 0xff808a

local frame, releases = 0, {}
local function pulse(k, n)
  if not k then return end
  k:set_value(1); releases[#releases + 1] = { k = k, at = frame + (n or 6) }
end
local function hold(k, v) if k then if v then k:set_value(1) else k:clear_value() end end end

local phase, t0 = 'boot', nil
emu.register_frame_done(function()
  frame = frame + 1
  for j = #releases, 1, -1 do
    if frame >= releases[j].at then releases[j].k:clear_value(); table.remove(releases, j) end
  end

  if phase == 'boot' then
    if frame == 1100 or frame == 1120 then pulse(coin, 6) end
    if frame == 1160 then pulse(in2.fields['1 Player Start'], 6) end
    if w(0xff8008) == 0x0a and frame > 3200 then phase, t0 = 'rec', frame end
    if frame > 9000 then print('V18K FAIL_NOFIGHT'); manager.machine:exit() end
    return
  end

  local rel = frame - t0
  -- 2 fichas (gesto humano, 50 frames) -> gravando; depois 1 ficha -> tocando
  if rel == 10 then pulse(coin, 6) end
  if rel == 60 then pulse(coin, 6) end
  if rel == 80 then hold(P1HK, true) end            -- HK continuo para a gravacao
  if rel == 140 then hold(P1HK, false) end
  if rel == 160 then hold(P1LK, true) end           -- LK continuo
  if rel == 220 then hold(P1LK, false) end
  if rel == 260 then pulse(coin, 6) end             -- para de gravar e toca
  if rel > 560 then
    print('V18K FIM len=' .. w(GH_LEN) .. ' base=' .. w(GH_XBASE) ..
          ' dbnc=' .. b(GH_XDBNC) .. ' estado=' .. b(GH_STATE) .. ' pos=' .. w(GH_POS))
    manager.machine:exit()
  end

  local st = b(GH_STATE)
  local pos = w(GH_POS)
  local i = BUF + 2 * (w(GH_XBASE) + pos)
  local e0, e1 = (st == 2 and pos < w(GH_LEN)) and b(i) or -1,
                 (st == 2 and pos < w(GH_LEN)) and b(i + 1) or -1
  -- loga sempre na gravacao dos pulsos e, na tocada, em todo frame com algo de chute
  local show = (phase == 'rec' and rel >= 55 and rel <= 240)
    or (st == 2 and (e1 ~= 0 or b(MIRRORA) ~= 0))
    or (st == 2 and rel % 60 == 0)
  if show then
    print(string.format('V18K %s f=%d rel=%d st=%d pos=%d/%d buf=%02X/%02X set=%04X/%04X/%04X raw=%04X/%04X/%04X mir=%02X/%02X seq=%d seen=%d',
      phase, frame, rel, st, pos, w(GH_LEN), e0, e1,
      w(GH_SET0), w(GH_SET1), w(GH_SET2),
      w(0x804000), w(0x804010), w(0x804020),
      b(MIRRORB), b(MIRRORA), w(GH_SEQ), w(GH_SEEN)))
  end
  if phase == 'rec' and rel == 260 then phase = 'play' end
end)
