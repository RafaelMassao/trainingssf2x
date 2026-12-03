-- V18i sonda de ACEITACAO (versao 2, deterministica).
--
-- Contexto: a versao antiga usava callbacks assincronos e a maquina de ficha
-- da ROM nunca era testada de verdade (a linha de ficha ficava presa).  Esta
-- versao tem UMA FILA ORDENADA de eventos por quadro absoluto (indexada, sem
-- tabela-hash, sem callback do MAME) e loga CADA evento executado, com o valor
-- da porta imediatamente depois.  Alem disso grava uma linha por quadro num
-- CSV, analisado depois em Python: a medicao nao depende de nenhum callback.
--
-- Roteiro = o teste pedido pelo usuario: gravar 5 replays diferentes, tocando
-- varias vezes entre eles; conferir o anti-rebote (2 flancos em <12 frames =
-- 1 toque) e o desfazer (gravar <20 frames devolve o record anterior).  Roda
-- com LOOP=NAO (modo=noloop) e LOOP=SIM (modo=loop) em duas execucoes.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local MODE = os.getenv('V18I_MODE') or 'noloop'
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
local P1LK = in1.fields['P1 Button 4']          -- manche em IN0, botões 4/6 em IN1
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
local function log(fmt, ...) io.write('V18I2 ' .. string.format(fmt, ...) .. '\n'); io.flush() end
-- ==== fila ordenada ====
local Q, qi = {}, 0
local function push(f, tag, fn) Q[#Q + 1] = { f = f, tag = tag, fn = fn } end
local function flush_q()
  table.sort(Q, function(a, b) if a.f == b.f then return a.tag < b.tag end return a.f < b.f end)
end
local function down(k, tag)
  push(frame, tag, function() k:set_value(1) end)
end
local function up(k, tag)
  push(frame, tag, function() k:clear_value() end)
end
-- toque de ficha: segura `d` quadros (a linha e lida pelo jogo no seu tempo)
local function tapk(k, f, d, tag)
  d = d or 10
  push(f, tag .. '.down', function()
    k:set_value(1)
    log('EVT %-18s f=%d porta_ago=%04x reg=%04x state=%d ctimer=%d dbnc=%d',
        tag, frame, in2:read(), wd(IN2W), bt(GH.STATE), bt(GH.CTIMER), bt(GH.XDBNC))
  end)
  push(f + d, tag .. '.up', function() k:clear_value() end)
end
-- manche/botao: pressiona em f, solta em f+d
local function key(k, f, d, tag)
  push(f, tag .. '.down', function() k:set_value(1) end)
  push(f + d, tag .. '.up', function() k:clear_value() end)
end
local function tap(f) tapk(coin, f, 10, 'coin' .. (f - 0)) end
local function pair(f) tap(f); tap(f + 30) end
local btn = { R = P1R, D = P1D, L = P1L, U = P1U, MP = P1MP, LK = P1LK, HK = P1HK }
local function log(fmt, ...) io.write('V18I2 ' .. string.format(fmt, ...) .. '\n'); io.flush() end
-- ==== trilha: uma linha por quadro ====
local tr = assert(io.open(OUT .. 'trace_' .. MODE .. '.csv', 'w'))
tr:write('f,state,len,pos,base,xplen,dbnc,ctimer,coin,porta,in2w,p1,p2,seq,err,flags,banner,gcoin\n')
local alive = true
local function trace()
  if not alive then return end
  tr:write(string.format('%d,%d,%d,%d,%d,%d,%d,%d,%d,%04x,%04x,%04x,%04x,%d,%d,%d,%d,%d\n',
      frame, bt(GH.STATE), wd(GH.LEN), wd(GH.POS), wd(GH.XBASE), wd(GH.XPLEN),
      bt(GH.XDBNC), bt(GH.CTIMER), (wd(IN2W) % 0x2000 >= 0x1000) and 1 or 0,
      in2:read(), wd(IN2W), in0:read(), in1:read(), wd(GH.SEQ), bt(GH.ERR),
      bt(GH.FLAGS), bt(GH.BANNER), bt(GH.COIN)))
  if frame % 240 == 0 then tr:flush() end
end
-- ============================== ROTEIRO ====================================
local function plan()
  local b = f0
  putb(GH.FLAGS, MODE == 'loop' and 1 or 0)
  log('PLANO mode=%s f0=%d flags=%d', MODE, b, bt(GH.FLAGS))
  -- 1) anda e da soco
  pair(b + 100)
  key(P1R, b + 170, 70, 'r1.dir'); key(P1MP, b + 200, 6, 'r1.mp'); key(P1LK, b + 240, 6, 'r1.lk')
  tap(b + 300)                                       -- para de gravar -> toca
  tap(b + 560); tap(b + 820); tap(b + 1080)           -- toca mais tres vezes
  -- 2) abaixado e pular
  pair(b + 1400)
  key(P1D, b + 1470, 50, 'r2.crou'); key(P1U, b + 1520, 30, 'r2.jump'); key(P1MP, b + 1525, 6, 'r2.mp')
  tap(b + 1620)
  tap(b + 1900); tap(b + 2160); tap(b + 2420)
  -- 3) pular para tras com chute fraco
  pair(b + 2700)
  key(P1L, b + 2770, 60, 'r3.back'); key(P1U, b + 2775, 30, 'r3.jump'); key(P1LK, b + 2790, 6, 'r3.lk')
  tap(b + 2900)
  tap(b + 3160); tap(b + 3420); tap(b + 3680)
  -- 4) ANTI-REBOTE: dois flancos a 2 frames (< GH_DBNC=3) contam como UM toque
  tapk(coin, b + 4000, 4, 'bounce.a')
  tapk(coin, b + 4002, 4, 'bounce.b')
  tap(b + 4300)                                       -- em TOCANDO: 1 ficha para
  tap(b + 4400)                                       -- de novo: arma a janela e toca
  -- 4b) DUPLO RAPIDO (o 'PLIM-PLIM' de 8 frames do usuario).  Agendado depois de a
  --     tocada do passo 4 terminar sozinha: maquina parada e janela limpa, entao os
  --     dois flancos sao 1o e 2o toques da MESMA janela e tem que abrir gravacao.
  tapk(coin, b + 4760, 4, 'fast.a')
  tapk(coin, b + 4768, 4, 'fast.b')
  tap(b + 4920)                                       -- ~160 frames (>= GH_MINREC): vale
  -- 5) DESFAZER: dupla ficha a partir de PARADO, gravacao cortada com 38 frames
  tap(b + 5180)                                       -- 1 ficha: toca o novo
  pair(b + 5300)                                      -- 1a arma, 2a comeca a gravar (~5332)
  key(P1MP, b + 5350, 6, 'undo.mp')
  tap(b + 5410)                                       -- fiapo de ~40 frames (< GH_MINREC=45): desfaz
  tap(b + 5600)                                       -- e ainda toca o antigo (160 do passo 4b)
  -- 6) gravacao depois do desfazer (deve valer a de 160 do passo 4b)
  pair(b + 6100)
  key(P1R, b + 6170, 60, 'r6.dir'); key(P1HK, b + 6200, 6, 'r6.hk'); key(P1MP, b + 6250, 6, 'r6.mp')
  tap(b + 6320)
  tap(b + 6600); tap(b + 6860)
  -- 7) sexta gravacao
  pair(b + 7000)
  key(P1D, b + 7070, 40, 'r5.crou'); key(P1LK, b + 7100, 6, 'r5.lk')
  key(P1R, b + 7150, 60, 'r5.dir'); key(P1HK, b + 7190, 6, 'r5.hk')
  tap(b + 7260)
  tap(b + 7550); tap(b + 7810); tap(b + 8070); tap(b + 8330)
  push(b + 8600, 'fim', function()
    log('FIM state=%d len=%d pos=%d base=%d xplen=%d dbnc=%d flags=%d err=%d seq=%d magic=%04x',
        bt(GH.STATE), wd(GH.LEN), wd(GH.POS), wd(GH.XBASE), wd(GH.XPLEN), bt(GH.XDBNC),
        bt(GH.FLAGS), bt(GH.ERR), wd(GH.SEQ), wd(GH.MAGIC))
    log('FILA eventos=%d executados=%d', #Q, qi)
    alive = false
    tr:close(); tr:flush()
    log('TRILHA %s', OUT .. 'trace_' .. MODE .. '.csv')
    manager.machine:exit()
  end)
  flush_q()
  log('PLANO montado: %d eventos, primeiro=%d ultimo=%d', #Q, Q[1].f, Q[#Q].f)
end
-- ============================== BOOT / LUTA ==================================
emu.register_frame_done(function()
  frame = frame + 1
  if f0 == nil then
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
      plan()
    end
    if frame > 60000 then log('FALHOU: luta nao iniciou'); manager.machine:exit() end
    return
  end
  p:write_u16(HP1, hp[1]); p:write_u16(HP2, hp[2])
  while qi < #Q and Q[qi + 1].f <= frame do
    qi = qi + 1
    local ev = Q[qi]
    local ok, err = pcall(ev.fn)
    if not ok then log('EVENTO FALHOU %s f=%d: %s', ev.tag, frame, tostring(err)) end
  end
  if f0 ~= nil and frame % 500 == 0 then
    log('ESPIDAO f=%d gsm=%04x tmr=%d dizzy=%d state=%d len=%d base=%d',
        frame, wd(0xff8008), bt(0xff8dce), bt(0xff8971), bt(GH.STATE),
        wd(GH.LEN), wd(GH.XBASE))
  end
  trace()
end)