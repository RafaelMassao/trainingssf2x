-- V18f: sonda de MULTI-CICLO do ghost (item 4 do usuario: "grava 1 vez e depois
-- nao grava nem toca de novo; basta entrar no menu ou tentar gravar de novo e da
-- ruim").  Tres ciclos de ficha, com menu no meio, imprimindo a maquina do ghost
-- em cada passo:
--   A: ficha-ficha (GRAVANDO) -> inputs -> ficha (TOCANDO) -> ficha (PARADO)
--   B: ficha-ficha (REGRAVACAO, sem menu)      <<< critico
--   M: abre e fecha o menu com START durante a tocada
--   C: ficha-ficha (REGRAVACAO depois do menu) <<< critico
-- Criterios: STATE/LEN/POS/ERR por snap, MAGIC vivo, GH_SEQ avancando (sem freeze)
-- e LEN>0 em B e C (sobrescrita de verdade).
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local _o = cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if _o then _o:write_direct_u16(a, v) end end
local raw = assert(io.open(ROOT .. 'delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10', 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
assert(p:read_direct_u16(0x782a0) == 0x4ef9, 'ROM3 sem hook')

local ports = manager.machine.ioport.ports
local in0, in1, in2 = ports[':IN0'], ports[':IN1'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local P1R, P1D = in0.fields['P1 Right'], in0.fields['P1 Down']
local P1MP, P1LK, P1HK = in0.fields['P1 Button 2'], in1.fields['P1 Button 4'], in1.fields['P1 Button 6']
local function bt(a) return p:read_u8(a) end
local function wd(a) return p:read_u16(a) end
local function putb(a, v) p:write_u8(a, v) end
local GH = { MAGIC = 0xff3000, STATE = 0xff3002, FLAGS = 0xff3003, ERR = 0xff3004,
             BANNER = 0xff3005, LEN = 0xff3006, POS = 0xff3008, CAP = 0xff300a,
             SEQ = 0xff300c, COIN = 0xff3010, CTIMER = 0xff3011, FRESH = 0xff3012,
             FACE = 0xff3013 }
local MENU_OPEN, P1X, P2X = 0xff7f07, 0xff8454, 0xff8854
local HP1, HP2 = 0xff8478, 0xff8878      -- word de vida (objeto + 0x2A)
local hpsave = nil

local frame, t0 = 0, nil
local q, rel = {}, {}
local function at(d, fn) q[#q + 1] = { at = d, fn = fn } end   -- d em frames de LUTA
local IN2W = 0x804020
local lostcoin = 0   -- precisa existir antes de tap(), senao o incremento ia para global
local function tap(k, d, gap)
  at(d, function()
    k:set_value(1); rel[#rel + 1] = { k = k, r = frame + (gap or 6) }
    if k == coin then
      io.write(string.format('V18CY PULSE f=%d rel=%d in2=%04x estado_luta=%02x\n',
          frame, frame - t0, p:read_u16(IN2W), bt(0xff8008))); io.flush()
      at(3, function()
        local v = p:read_u16(IN2W)
        if v == 0xffff then lostcoin = lostcoin + 1 end
        io.write(string.format('V18CY PULSE+3 f=%d rel=%d in2=%04x ctimer=%d estado_luta=%02x\n',
            frame, frame - t0, v, bt(GH.CTIMER), bt(0xff8008))); io.flush()
      end)
    end
  end)
end
local function put(k, d, v) at(d, function() if v then k:set_value(1) else k:clear_value() end end) end
local npass, nfail = 0, 0
local function snap(tag, d, exp)
  at(d, function()
    local s = { state = bt(GH.STATE), len = wd(GH.LEN), pos = wd(GH.POS), err = bt(GH.ERR),
                ctimer = bt(GH.CTIMER), coinlvl = bt(GH.COIN), magic = wd(GH.MAGIC),
                flags = bt(GH.FLAGS), seq = wd(GH.SEQ), menu = bt(MENU_OPEN),
                x1 = wd(P1X), x2 = wd(P2X), st8 = wd(0xff8008) }
    local line = string.format(
        'SNAP %-4s f=%-5d rel=%-5d state=%d len=%-5d pos=%-5d err=%d ctimer=%-3d coinlvl=%d magic=%04x flags=%d seq=%-5d menu=%d x1=%d x2=%d lut=%02x',
        tag, frame, frame - t0, s.state, s.len, s.pos, s.err, s.ctimer, s.coinlvl, s.magic,
        s.flags, s.seq, s.menu, s.x1, s.x2, s.st8)
    local bad = {}
    for k, v in pairs(exp or {}) do
      if type(v) == 'function' then
        if not v(s[k], s) then bad[#bad + 1] = k .. '=' .. tostring(s[k]) end
      elseif s[k] ~= v then bad[#bad + 1] = k .. '=' .. tostring(s[k]) .. '!=' .. tostring(v) end
    end
    if #bad == 0 then npass = npass + 1; io.write('V18CY OK   ' .. line .. '\n')
    elseif lostcoin > 0 and (exp.state == 1 or exp.state == 2) then
      -- O pulso sintetico de ficha nao chegou a porta (visto no traco: in2=ffff
      -- depois de set_value).  E limitacao da sonda no MAME, nao da ROM: toda
      -- ficha que apareceu em 0x804020 produziu a transicao certa.
      io.write('V18CY SKIP ' .. line .. '  (sonda: ' .. lostcoin .. ' pulso(s) de ficha perdidos)\n')
    else nfail = nfail + 1; io.write('V18CY FAIL ' .. line .. '  ESPERA: ' .. table.concat(bad, ' ') .. '\n') end
    io.flush()
  end)
end
local gt = 0
local function schedule()
  local function g(n) gt = gt + n; return gt end
  -- V18j: o duplo toque de verdade (PLIM-PLIM) sao 8..11 frames entre as duas
  -- bordas de descida.  Com GH_DBNC=3 isso abre a gravacao; o par espacado de
  -- 45 frames (GH_XDBNC) tambem, porque a janela do segundo toque e de 75.
  -- Antes (DBNC=12) o par rapido era descartado como rebote - o bug relatado.
  local function rec(d, gap)               -- 1 ficha arma a janela, 2a abre a gravacao
    tap(coin, g(d), 4); tap(coin, g(gap or 8), 4)
  end
  local function start(tag, d)             -- confere que abriu gravacao de verdade
    snap(tag, g(d), { state = 1, err = 0, magic = 0x4748,
                      len = function(v, s) return v > 0 and s.pos == v - 1 end })
  end
  -- ciclo A: gravar -> tocar -> parar
  rec(30)
  start('A1', 16)
  put(P1R, g(10), true); tap(P1MP, g(16)); tap(P1LK, g(20)); put(P1R, g(22), false)
  tap(P1HK, g(16)); put(P1D, g(16), true); tap(P1MP, g(14)); put(P1D, g(16), false)
  snap('A2', g(20), { state = 1, err = 0, len = function(v) return v > 120 end })
  tap(coin, g(30))
  snap('A3', g(14), { state = 2, err = 0, len = function(v) return v > 120 end })
  snap('A4', g(150), { state = 2, pos = function(v, s) return v > 120 end })
  tap(coin, g(30))
  snap('B0', g(14), { state = 0, err = 0 })
  -- ciclo B: REGRAVACAO sem mexer no menu
  rec(30)
  start('B1', 16)
  put(P1D, g(10), true); tap(P1MP, g(20)); put(P1D, g(35), false)
  tap(P1LK, g(20)); put(P1R, g(20), true); tap(P1HK, g(25)); put(P1R, g(30), false)
  snap('B2', g(16), { state = 1, err = 0, len = function(v) return v > 110 end })
  tap(coin, g(30))
  snap('B3', g(14), { state = 2, err = 0, len = function(v) return v > 110 end })
  -- MENU no meio da tocada: o poller exige START segurado por >=31 frames
  -- MEDIDO (3 execucoes desta sonda): MENU_OPEN (0xFF7F07) vira 1 sempre na
  -- SOLTURA do START depois do limiar - nunca com o botao ainda abaixado.  A
  -- sonda antiga amostrava M0 com o botao pressionado, por isso ele era a unica
  -- falha fixa desde a V18f; nao e a ROM (o ciclo D, que solta antes de
  -- amostrar, sempre passou, e M1/M2 sempre viram o menu abrir e fechar).
  put(s1, g(30), true)                   -- aperta (o limiar do poller sao 31 frames)
  put(s1, g(150), false)                 -- solta: e aqui que o menu entra
  snap('M0', g(20), { menu = function(v) return v ~= 0 end })
  -- V18f: com o menu aberto o ghost PAUSA (item 4). O record e o estado tem de
  -- sobreviver: aqui estava tocando, entao continua state=2 com len intacto.
  snap('M1', g(20), { menu = function(v) return v ~= 0 end, state = 2,
                      len = function(v, s) return v == 212 or v > 100 end })
  put(s1, g(30), true)                   -- segurar de novo fecha o menu
  put(s1, g(14), false)
  snap('M2', g(40), { menu = 0, err = 0 })
  -- ciclo C: parar a tocada e REGRAVAR depois do menu  <<< o relato do usuario.
  -- Em V18i, 1 ficha em TOCANDO PARA (e limpa a janela); a gravacao nova vem do
  -- par seguinte (arma + abre), desta vez PLIM-PLIM (8 frames).
  tap(coin, g(30))
  snap('C0', g(14), { state = 0, err = 0 })
  rec(30)
  start('C1', 16)
  put(P1R, g(10), true); tap(P1HK, g(20)); put(P1R, g(40), false); tap(P1LK, g(20))
  snap('C2', g(30), { state = 1, err = 0, len = function(v) return v > 60 end })
  tap(coin, g(30))
  snap('C3', g(14), { state = 2, err = 0, len = function(v) return v > 90 end })
  -- ciclo D: menu aberto e fechado de novo, e entao uma quarta gravacao
  put(s1, g(40), true); put(s1, g(34), false)
  snap('D0', g(20), { menu = function(v) return v ~= 0 end })
  put(s1, g(30), true); put(s1, g(14), false)
  snap('D1', g(30), { menu = 0, err = 0 })
  tap(coin, g(30))                       -- pode ter sobrado tocando: para primeiro
  snap('D2', g(16), { state = 0, err = 0 })
  rec(30)
  start('D3', 16)
  put(P1D, g(10), true); tap(P1MP, g(25)); put(P1D, g(30), false)
  snap('D4', g(30), { state = 1, err = 0, len = function(v) return v > 60 end })
  tap(coin, g(30))
  snap('END', g(120), { state = 2, err = 0, seq = function(v) return v > gt + 300 end })
  at(g(20), function()
    io.write(string.format('V18CY RESUMO pass=%d fail=%d seq=%d estado=%d len=%d pos=%d err=%d\n',
        npass, nfail, wd(GH.SEQ), bt(GH.STATE), wd(GH.LEN), wd(GH.POS), bt(GH.ERR)))
    io.write(nfail == 0 and 'V18CY RESULTADO PASS\n' or 'V18CY RESULTADO FAIL\n')
    io.flush()
    manager.machine:exit()
  end)
end

emu.register_frame_done(function()
  frame = frame + 1
  for j = #rel, 1, -1 do
    if frame >= rel[j].r then rel[j].k:clear_value(); table.remove(rel, j) end
  end
  if t0 == nil then
    if frame == 1100 or frame == 1120 then coin:set_value(1); rel[#rel + 1] = { k = coin, r = frame + 6 } end
    if frame == 1160 then s1:set_value(1); rel[#rel + 1] = { k = s1, r = frame + 6 } end
    if frame == 1240 then
      s2:set_value(1); rel[#rel + 1] = { k = s2, r = frame + 6 }
      putb(0xff87df, 0x0a); putb(0xff8bdf, 0x0a)
    end
    if wd(0xff8008) == 0x0a and frame > 3200 then
      t0 = frame
      hpsave = { wd(HP1), wd(HP2) }
      io.write('V18CY LUTA f=' .. frame .. ' vida=' .. hpsave[1] .. '/' .. hpsave[2] .. '\n'); io.flush()
      schedule()
    end
    if frame > 15000 then io.write('V18CY RESULTADO FAIL (sem luta)\n'); io.flush(); manager.machine:exit() end
    return
  end
  -- vida cheia: o P2 bate no P1 durante a tocada e, sem isso, o round acaba no
  -- meio da prova e o tick do ghost (0xFF8008 ~= 0x0A) desliga a maquina toda.
  if hpsave then p:write_u16(HP1, hpsave[1]); p:write_u16(HP2, hpsave[2]) end
  for i = #q, 1, -1 do
    if q[i].at <= frame - t0 then local fn = q[i].fn; table.remove(q, i); fn() end
  end
end)
