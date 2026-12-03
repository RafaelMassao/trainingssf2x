-- V18i: ACEITACAO em cenarios curtos.
--
-- Por que cenarios?  Medido (mame_coin_capacity.lua): depois de ~9 fichas o
-- jogo afirma o COIN LOCKOUT (credito no maximo) e o MAME passa a mascarar os
-- bits de ficha na porta IN2 -- Start continua funcionando, so as fichas somem.
-- Entao nenhuma execucao do MAME consegue entregar 30 toques.  Cada cenario
-- abaixo usa no maximo 7 fichas, com NVRAM limpa por execucao, e uma trilha por
-- quadro (CSV) + a lista de toques planejados (TAPs).  O agregador
-- (aggregate_v18i.py) confere, toque a toque, se o ROM aceitou a borda (o
-- contador de anti-rebote GH_XDBNC fica != 0 por ~12 frames apos cada borda
-- aceita) e depois soma as provas de todos os cenarios.
--
-- Cenarios (o teste pedido pelo usuario):
--   S1 LOOP=NAO: grava "anda + soco", para, toca 3 vezes seguidas
--   S2 LOOP=NAO: grava "abaixado + pula", para, toca 2 vezes
--   S3 LOOP=NAO: grava "pula para tras + chute fraco", para, toca 2 vezes
--   S4 LOOP=NAO: grava A, toca; 2 fichas gravam B por ~37 frames e 1 ficha
--                desfaz -- o record A tem que voltar e tocar
--   S5 LOOP=NAO: rebote (re-borda a 2 frames = 1 toque) + par RAPIDO a 8 frames
--                (grava) + par ESPACADO a 45 frames (grava)
--   S6 LOOP=SIM: grava, roda em loop com wraps, 1 ficha para, 1 ficha retoma
--   S7 LOOP=SIM: grava A, em loop; 2 fichas regravam B por cima; B em loop
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local MODE = os.getenv('V18I_MODE') or 'noloop'
local SCEN = os.getenv('V18I_SCEN') or 'S1'
local OUT = os.getenv('V18I_OUT') or (ROOT .. 'reversal_impl/qa/v18i/')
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
local P1L, P1U = in0.fields['P1 Left'], in0.fields['P1 Up']
local P1MP = in0.fields['P1 Button 2']
local P1LK = in1.fields['P1 Button 4']
local P1HK = in1.fields['P1 Button 6']
for nm, k in pairs({ coin = coin, s1 = s1, s2 = s2, P1R = P1R, P1D = P1D, P1L = P1L,
                     P1U = P1U, P1MP = P1MP, P1LK = P1LK, P1HK = P1HK }) do
  assert(k, 'campo ioport ausente: ' .. nm)
end
local function bt(a) return p:read_u8(a) end
local function wd(a) return p:read_u16(a) end
local function putb(a, v) p:write_u8(a, v); p:write_direct_u8(a, v) end
local GH = { MAGIC = 0xff3000, STATE = 0xff3002, FLAGS = 0xff3003, ERR = 0xff3004,
             BANNER = 0xff3005, LEN = 0xff3006, POS = 0xff3008, SEQ = 0xff300c,
             COIN = 0xff3010, CTIMER = 0xff3011, XBASE = 0xff7940, XPLEN = 0xff7942,
             XDBNC = 0xff7944 }
local IN2W, HP1, HP2 = 0x804020, 0xff8478, 0xff8878

local frame, f0, hp = 0, nil, nil
local function log(fmt, ...) io.write('SC ' .. string.format(fmt, ...) .. '\n'); io.flush() end

-- fila ordenada por quadro absoluto
local Q, qi = {}, 0
local function push(f, tag, fn) Q[#Q + 1] = { f = f, tag = tag, fn = fn } end
local taps = {}
-- os toques sao gravados SOB CADA toque: uma execucao cortada por
-- -seconds_to_run ainda deixa a prova completa na bancada
local tpf = assert(io.open(OUT .. 'taps_' .. SCEN .. '.part', 'w'))
tpf:write('f,kind\n')
local function tap(f)
  taps[#taps + 1] = { f = f, kind = 'tap' }
  tpf:write(string.format('%d,%s\n', f, 'tap')); tpf:flush()
  push(f, 'tap' .. f .. '.d', function() coin:set_value(1) end)
  push(f + 4, 'tap' .. f .. '.u', function() coin:clear_value() end)
end
-- V18j: o usuario comparou com o lua do FightCade.  La o duplo toque que grava e
-- RAPIDO (PLIM-PLIM, ~100-150 ms).  O par abaixo reproduce isso: borda em f,
-- soltura em f+4, nova borda em f+8 (4 frames de folga, acima de GH_DBNC=3).
local function pair(f) tap(f); tap(f + 8) end
-- par espacado: tambem tem de gravar (a janela e de 75 frames)
local function slowpair(f) tap(f); tap(f + 45) end
local function key(k, f, d, tag)
  push(f, tag .. '.d', function() k:set_value(1) end)
  push(f + d, tag .. '.u', function() k:clear_value() end)
end

local tr = assert(io.open(OUT .. 'trace_' .. SCEN .. '.csv', 'w'))
tr:write('f,state,len,pos,base,xplen,dbnc,ctimer,coin,porta,in2w,seq,err,flags,banner\n')
local alive = true
local function trace()
  if not alive then return end
  tr:write(string.format('%d,%d,%d,%d,%d,%d,%d,%d,%d,%04x,%04x,%d,%d,%d,%d\n',
      frame, bt(GH.STATE), wd(GH.LEN), wd(GH.POS), wd(GH.XBASE), wd(GH.XPLEN),
      bt(GH.XDBNC), bt(GH.CTIMER), (wd(IN2W) % 0x2000 >= 0x1000) and 1 or 0,
      in2:read(), wd(IN2W), wd(GH.SEQ), bt(GH.ERR), bt(GH.FLAGS), bt(GH.BANNER)))
  if frame % 120 == 0 then tr:flush() end
end
local function close_out()
  alive = false
  tr:flush(); tr:close()
  tpf:close(); tpf = nil
  local fh = assert(io.open(OUT .. 'taps_' .. SCEN .. '.csv', 'w'))
  fh:write('f,kind\n')
  for _, t in ipairs(taps) do fh:write(string.format('%d,%s\n', t.f, t.kind)) end
  fh:close()
end

-- ==== cenarios ====
local function scenario(b)
  putb(GH.FLAGS, MODE == 'loop' and 1 or 0)
  log('CENARIO %s mode=%s f0=%d flags=%d', SCEN, MODE, b, bt(GH.FLAGS))

  if SCEN == 'S1' then                       -- anda + soco, 3 tocadas
    pair(b + 100)
    key(P1R, b + 170, 70, 's.dir'); key(P1MP, b + 200, 6, 's.mp'); key(P1LK, b + 240, 6, 's.lk')
    tap(b + 300)
    tap(b + 560); tap(b + 820); tap(b + 1080)
    push(b + 1400, 'fim', function() log('FIM1') end)

  elseif SCEN == 'S2' then                   -- abaixado + pula, 2 tocadas
    pair(b + 100)
    key(P1D, b + 170, 50, 's.crou'); key(P1U, b + 220, 30, 's.jump'); key(P1MP, b + 225, 6, 's.mp')
    tap(b + 320)
    tap(b + 600); tap(b + 860)
    push(b + 1200, 'fim', function() log('FIM1') end)

  elseif SCEN == 'S3' then                   -- pula para tras + chute fraco
    pair(b + 100)
    key(P1L, b + 170, 60, 's.back'); key(P1U, b + 175, 30, 's.jump'); key(P1LK, b + 190, 6, 's.lk')
    tap(b + 300)
    tap(b + 560); tap(b + 820)
    push(b + 1150, 'fim', function() log('FIM1') end)

  elseif SCEN == 'S4' then                   -- desfazer: B de 12 frames volta A
    pair(b + 100)
    key(P1R, b + 170, 60, 'a.dir'); key(P1HK, b + 200, 6, 'a.hk')
    tap(b + 280)                              -- A gravado, toca sozinho
    pair(b + 700)                              -- para A (1) e abre B (2) em +708
    push(b + 718, 'b.mp', function() P1MP:set_value(1) end)
    push(b + 724, 'b.mp.u', function() P1MP:clear_value() end)
    -- Janela do desfazer: com o par rapido a gravacao B abre em +708, entao o
    -- abort em +745 fecha com ~37 frames gravados, menor que GH_MINREC=45, e a
    -- ROM desfaz (o record A volta e toca).  Um toque antes disso tambem
    -- desfaz; depois de 45 frames a gravacao e confirmada.
    tap(b + 745)                               -- B com ~37 frames => desfaz
    tap(b + 1100)                              -- e A ainda toca
    push(b + 1500, 'fim', function() log('FIM1') end)

  elseif SCEN == 'S5' then                   -- rebote x PLIM-PLIM
    pair(b + 100)
    key(P1R, b + 170, 60, 'a.dir'); key(P1MP, b + 200, 6, 'a.mp')
    tap(b + 280)                               -- A gravado e tocando
    -- (a) REBOTE de verdade: re-borda 2 frames depois da soltura. GH_DBNC=3
    --     descarta, entao isso continua valendo um toque simples.
    push(b + 700, 'rb.d1', function() coin:set_value(1); taps[#taps + 1] = { f = b + 700, kind = 'tap' } end)
    push(b + 702, 'rb.u1', function() coin:clear_value() end)
    push(b + 704, 'rb.d2', function() coin:set_value(1); taps[#taps + 1] = { f = b + 704, kind = 'tap' } end)
    push(b + 706, 'rb.u2', function() coin:clear_value() end)
    tap(b + 900)                               -- 1 ficha para a tocada
    -- (b) PLIM-PLIM: 8 frames entre as bordas.  TEM de abrir gravacao.
    pair(b + 1100)
    key(P1L, b + 1170, 50, 'c.dir'); key(P1MP, b + 1200, 6, 'c.mp')
    tap(b + 1300)                              -- para e toca
    -- (c) par ESPACADO (45 frames) tambem grava
    slowpair(b + 1600)
    key(P1D, b + 1680, 40, 'd.crou'); key(P1MP, b + 1700, 6, 'd.mp')
    tap(b + 1800)
    push(b + 2200, 'fim', function() log('FIM1') end)

  elseif SCEN == 'S6' then                   -- LOOP: grava, enrola, para, retoma
    pair(b + 100)
    key(P1R, b + 170, 60, 'a.dir'); key(P1MP, b + 200, 6, 'a.mp')
    tap(b + 300)                               -- toca em loop
    tap(b + 700)                               -- 1 ficha para
    tap(b + 820)                               -- 1 ficha retoma (loop)
    tap(b + 1300)                              -- para de novo
    push(b + 1500, 'fim', function() log('FIM1') end)

  elseif SCEN == 'S7' then                   -- LOOP: regrava por cima e enrola
    pair(b + 100)
    key(P1R, b + 170, 50, 'a.dir'); key(P1HK, b + 200, 6, 'a.hk')
    tap(b + 280)                               -- A em loop
    tap(b + 700)                               -- para A
    tap(b + 730)                               -- abre B (dentro da janela)
    key(P1D, b + 790, 40, 'b.crou'); key(P1LK, b + 830, 6, 'b.lk')
    tap(b + 900)                               -- B gravado, toca em loop
    push(b + 1500, 'fim', function() log('FIM1') end)

  elseif SCEN == 'S8' then                  -- SESSAO LONGA sem loop: 5 replays
    -- exatamente o teste pedido: replay 1 anda + soco, toca varias vezes,
    -- 2 fichas -> replay 2 abaixado + pula, toca varias vezes, 2 fichas ->
    -- replay 3 pula para tras + chute fraco, ... ate o replay 5.  Uma unica
    -- execucao, sem reset, sem NVRAM limpa no meio.
    -- Cadencia real da maquina da ficha (sem loop): a tocada dura ~LEN frames e
    -- termina sozinha; 1 ficha em PARADO arma a janela e o replay comeca ~75
    -- frames depois.  Por isso cada novo replay vem 30 frames depois do fim da
    -- tocada anterior e cada gravacao nova e aberta por um par de fichas.
    pair(b + 100)                              -- R1: anda + socio + chute leve
    key(P1R, b + 170, 70, 'r1.dir'); key(P1MP, b + 200, 6, 'r1.mp'); key(P1LK, b + 240, 6, 'r1.lk')
    tap(b + 330)                               -- confirma R1 e toca
    tap(b + 570); tap(b + 880)                 -- mais duas tocadas
    pair(b + 1200)                             -- R2: abaixado + pula com socio
    key(P1D, b + 1270, 50, 'r2.crou'); key(P1U, b + 1320, 30, 'r2.jump'); key(P1MP, b + 1335, 6, 'r2.mp')
    tap(b + 1440)
    tap(b + 1670); tap(b + 1980)
    pair(b + 2300)                             -- R3: pula para tras + chute fraco
    key(P1L, b + 2370, 60, 'r3.back'); key(P1U, b + 2375, 30, 'r3.jump'); key(P1LK, b + 2395, 6, 'r3.lk')
    tap(b + 2490)
    tap(b + 2720); tap(b + 3030)
    pair(b + 3350)                             -- R4: socio forte + medio
    key(P1HK, b + 3420, 6, 'r4.hk'); key(P1MP, b + 3470, 6, 'r4.mp')
    tap(b + 3560)
    tap(b + 3800); tap(b + 4110)
    pair(b + 4430)                             -- R5: abaixado + chute fraco + socio
    key(P1D, b + 4500, 40, 'r5.crou'); key(P1LK, b + 4545, 6, 'r5.lk'); key(P1MP, b + 4590, 6, 'r5.mp')
    tap(b + 4660)
    tap(b + 4900); tap(b + 5210)
    push(b + 5500, 'fim', function() log('FIM1') end)

  elseif SCEN == 'S9' then                  -- SESSAO LONGA em loop: 4 replays
    -- Em loop a tocada NAO termina sozinha: sao preciso 3 fichas para abrir uma
    -- gravacao nova (1 para PARAR o loop, 1 para armar a janela, 1 para abrir),
    -- sempre com a janela de 75 frames no meio.
    pair(b + 100)                              -- A: anda + socio
    key(P1R, b + 170, 60, 'a.dir'); key(P1MP, b + 200, 6, 'a.mp')
    tap(b + 330)                               -- A em loop
    tap(b + 900); tap(b + 1000); tap(b + 1030) -- para, arma, abre B
    key(P1D, b + 1100, 40, 'b.crou'); key(P1HK, b + 1150, 6, 'b.hk')
    tap(b + 1250)                              -- B em loop
    tap(b + 1800); tap(b + 1900); tap(b + 1930)-- para, arma, abre C
    key(P1L, b + 2000, 50, 'c.back'); key(P1U, b + 2005, 30, 'c.jump'); key(P1LK, b + 2030, 6, 'c.lk')
    tap(b + 2150)                              -- C em loop
    tap(b + 2700); tap(b + 2800); tap(b + 2830)-- para, arma, abre D
    key(P1R, b + 2900, 40, 'd.dir'); key(P1LK, b + 2950, 6, 'd.lk'); key(P1MP, b + 2990, 6, 'd.mp')
    tap(b + 3100)                              -- D em loop
    tap(b + 3600)                              -- para
    push(b + 3800, 'fim', function() log('FIM1') end)
  end
end

emu.register_frame_done(function()
  frame = frame + 1
  if f0 == nil then
    -- DUAS fichas: o 2P Start (frame 1240) precisa de um segundo credito, senao
    -- a luta nunca comeca (foi o que derrubou a primeira versao deste cenario).
    if frame == 1100 or frame == 1120 then coin:set_value(1) end
    if frame == 1110 or frame == 1130 then coin:clear_value() end
    if frame == 1160 then s1:set_value(1) end
    if frame == 1170 then s1:clear_value() end
    if frame == 1240 then s2:set_value(1); putb(0xff87df, 0x0a); putb(0xff8bdf, 0x0a) end
    if frame == 1250 then s2:clear_value() end
    if wd(0xff8008) == 0x0a and frame > 3200 then
      f0 = frame
      hp = { wd(HP1), wd(HP2) }
      log('LUTA f=%d vida=%d/%d', frame, hp[1], hp[2])
      scenario(frame)
    end
    if frame > 9000 then log('FALHOU: luta nao iniciou (estado=%04x)', wd(0xff8008)); close_out(); manager.machine:exit() end
    return
  end
  p:write_u16(HP1, hp[1]); p:write_u16(HP2, hp[2])
  while qi < #Q and Q[qi + 1].f <= frame do
    qi = qi + 1
    local ok, err = pcall(Q[qi].fn)
    if not ok then log('EVENTO FALHOU %s f=%d: %s', Q[qi].tag, frame, tostring(err)) end
  end
  trace()
  if qi >= #Q then
    log('FIM state=%d len=%d pos=%d base=%d xplen=%d flags=%d err=%d toques=%d',
        bt(GH.STATE), wd(GH.LEN), wd(GH.POS), wd(GH.XBASE), wd(GH.XPLEN), bt(GH.FLAGS),
        bt(GH.ERR), #taps)
    close_out()
    manager.machine:exit()
  end
end)
