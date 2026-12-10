-- Sonda V40-G: mesma metrica calibrada da V19 (duracao do pulo do P1 em quadros
-- emulados; saudavel 36-40, slow down da V19 aparecia como 44), mas com dois
-- consertos que a v82 pediu:
--   1) o pulo so e disparado quando w(0xff8458) esta ESTAVEL ha 6 quadros, ou
--      seja, com o lutador no chao.  A v82 mediu [7,7] porque o pulo comecou no
--      ar -- numero sem sentido.
--   2) se as flags forem pokadas no frame exato em que a luta abre, o jogo limpa
--      a RAM na abertura do round e apaga; aqui as flags sao reafirmadas a cada
--      15 quadros da fase.
-- Reporta os saltos e a MEDIANA por fase, mais PREV/PLOW e VBlanks/decremento do
-- relogio do round (0xff8fe3/0xff8fe7).
local TAG = os.getenv('V38_TAG') or 'v83'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local CHIP = os.getenv('V37_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local NOMES = { ['00'] = 'nada', ['10'] = 'soHUD', ['01'] = 'soHIT', ['11'] = 'junto' }
local cods = {}
for s in (os.getenv('V38_FASES') or '00,11,00,11,01,10'):gmatch('([^,]+)') do
  cods[#cods + 1] = s
end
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
local function b(a) return prog:read_u8(a) end
local function w(a) return prog:read_u16(a) end
local ports = manager.machine.ioport.ports
local in2, in0 = ports[':IN2'], ports[':IN0']
local coin, s1 = in2.fields['Coin 1'], in2.fields['1 Player Start']
local UP = in0.fields['P1 Up']
local HUD_ON, HIT_ON = 0xff7f06, 0xff7f37
local SKIP_PAL, SKIP_DRAW = 0xff7f3c, 0xff7f3d   -- V40d: atribuicao de custo
local PREV, PLOW = 0xff7f19, 0xff7fb8
local PY = 0xff8458
local CALLS, TILES = 0xff7fac, 0xff7fa8
local BANCOS = { 0x700000, 0x708000 }

-- V84 - ABLACAO DE TAREFAS NATIVAS (tirar trabalho do 68000 do jogo original).
-- A ROM3 mantem uma tabela de 16 tarefas de 32 bytes em 0xFF0000; o init esta em
-- 0x78140 (lea %a5@(-32768),%fp; 16x; long escrito em +12 = ponteiro de codigo) e
-- o laco principal em 0x78230 só executa tarefa com byte+0 < 4 (move.b (a0),d1;
-- cmpi.b #4,d1; bcc sair).  Parkar uma tarefa = o 68000 PARA de gastar ciclo com
-- aquele subsistema inteiro, coisa que a ablacao V80 nao fazia (ela zerava
-- registros ja montados, depois do calculo -- por isso nao liberava quadro).
-- ENV: V38_TASKS = mascara HEX de 16 bits (bit k = tarefa k); V38_TMODE:
--        0 = escreve V38_TVAL no byte+0;  1 = aponta +12 para o rts de 0x7826e;
--        3 = escreve o rts de 0x7826e no vetor de codigo (+4);
--        4 = byte+0 e vetor de codigo juntos.
local TMASK = tonumber(os.getenv('V38_TASKS') or '0', 16) or 0
local TVAL = tonumber(os.getenv('V38_TVAL') or '4') or 4
local TMODE = tonumber(os.getenv('V38_TMODE') or '0') or 0
local TBASE, TSTRIDE, TRTS = 0xff0000, 32, 0x007826e
local function tasks_park()
  if TMASK == 0 then return end
  for k = 0, 15 do
    if ((TMASK >> k) & 1) == 1 then
      local a = TBASE + TSTRIDE * k
      if TMODE == 0 then prog:write_u8(a, TVAL) end
      if TMODE == 3 then prog:write_u32(a + 4, TRTS) end   -- vetor de codigo da tarefa (+4)
      if TMODE == 4 then prog:write_u8(a, TVAL); prog:write_u32(a + 4, TRTS) end
    end
  end
end
local function tasks_dump(q)
  local o = {}
  for k = 0, 15 do
    local a = TBASE + TSTRIDE * k
    o[#o + 1] = string.format('t%d q%d [%02x %02x %02x %02x] %06x %06x %06x %06x %06x %06x %06x %06x',
      k, q, b(a), b(a + 1), b(a + 2), b(a + 3),
      prog:read_u32(a) & 0xffffff, prog:read_u32(a + 4) & 0xffffff,
      prog:read_u32(a + 8) & 0xffffff, prog:read_u32(a + 12) & 0xffffff,
      prog:read_u32(a + 16) & 0xffffff, prog:read_u32(a + 20) & 0xffffff,
      prog:read_u32(a + 24) & 0xffffff, prog:read_u32(a + 28) & 0xffffff)
  end
  say(TAG .. ' TASKDUMP ' .. table.concat(o, ' | ') .. '\n')
end
local function azulejos()
  local rec, til = 0, 0
  for _, base in ipairs(BANCOS) do
    for i = 0, 1023 do
      local c = prog:read_u16(base + i * 8 + 6)
      if c ~= 0 then
        rec = rec + 1
        til = til + (((c and 0x0f00) >> 8) + 1) * (((c and 0xf000) >> 12) + 1)
      end
    end
  end
  return rec, til
end
-- V51: modelo de custo do find_last_sprite (cps2.cpp).  O laco de desenho vai
-- de m_cps2_last_sprite_offset para 0, e esse offset e a posicao do PRIMEIRO
-- registro com y >= 0x8000 OU colour >= 0xff00; se nao existir marcador, o
-- MAME desenha as 1024 filas inteiras.  O custo e o COMPRIMENTO DA VARREDURA,
-- nao o numero de registros que escrevemos.  Sonda por banco.
local function varredura(base)
  local mk, hi, nz = -1, -1, 0
  for i = 0, 1023 do
    local o = base + i * 8
    local y = prog:read_u16(o + 2)
    local c = prog:read_u16(o + 6)
    if mk < 0 and (y >= 0x8000 or c >= 0xff00) then mk = i end
    if prog:read_u16(o) ~= 0 or y ~= 0 or prog:read_u16(o + 4) ~= 0 or c ~= 0 then
      nz = nz + 1; hi = i
    end
  end
  return mk, hi, nz
end
local function med2(a) if #a == 0 then return 0 end table.sort(a) return a[math.floor((#a + 1) / 2)] end
local TIMER = { 0xff8fe3, 0xff8fe7 }
local N = tonumber(os.getenv('V38_NF')) or 900
local CH = tonumber(os.getenv('V38_CHAR')) or 10
local JUMPS = { 150, 420, 690 }
local frame, tfight, rel = 0, nil, {}
local st = nil
local function abre(i)
  local c = cods[i]
  local h, t = tonumber(c:sub(1, 1)), tonumber(c:sub(2, 2))
  local pl, dr = tonumber(c:sub(3, 3)) or 0, tonumber(c:sub(4, 4)) or 0
  local nd = tonumber(c:sub(5, 5)) or 0          -- V40f: 1 = desliga carimbo
  st = { i = i, c = c, h = h, t = t, pl = pl, dr = dr, n = 0, w0 = frame, tv = {}, dec = {},
         jumps = {}, air = nil, y0 = 0, yest = -1, ystable = 0, pedidos = 0, nd = nd, r = {}, t2 = {} }
  for k = 1, #TIMER do st.tv[k] = b(TIMER[k]); st.dec[k] = 0 end
  UP:clear_value()
  prog:write_u32(CALLS, 0); prog:write_u32(TILES, 0)
  st.call0 = 0; st.tile0 = 0
  prog:write_u8(HUD_ON, h); prog:write_u8(HIT_ON, t)
  prog:write_u8(SKIP_PAL, pl); prog:write_u8(SKIP_DRAW, dr)
  prog:write_u8(0xff7f3e, nd)
  prog:write_u8(0xff7d10, tonumber(os.getenv('V38_NOWRITE') or '0'))
  prog:write_u8(0xff7a20, tonumber(os.getenv('V38_ABL') or '0'))
  prog:write_u8(0xff7a24, tonumber(os.getenv('V38_ABL2') or '0'))   -- V59: knobs extras   -- V54: maquina de ablacao
  tasks_dump(st.i)
  say(string.format('%s FASE %s(%s) HUD=%d HIT=%d SKIPPAL=%d SKIPDRAW=%d\n', TAG, c, NOMES[c] or '?', h, t, pl, dr))
end
local function med(s)
  if #s == 0 then return -1 end
  local a = {}
  for i = 1, #s do a[i] = s[i] end
  for i = 1, #a do for j = i + 1, #a do
    if a[j] < a[i] then local x = a[i]; a[i] = a[j]; a[j] = x end end end
  return a[math.floor((#a + 1) / 2)]
end
local function fecha()
  local s = st
  -- V86: prova de que o cache esta de fato acendendo (ENV V86_STATS=1).  Os
  -- contadores moram em 0xFF7D60..0xFF7D77 e os dois blocos em 0xFF7100/0xFF7430.
  -- Chip sem o knob GH_V86_CACHE montado nao escreve nessa area: la vem lixo de
  -- RAM (0xFFFFFFFF) e isso mesmo ja diferencia os dois builds.
  if tonumber(os.getenv('V86_STATS') or '0') ~= 0 then
    local function q(a) return prog:read_u32(a) end
    say(string.format('%s V86 %s exato=%d desloca=%d miss=%d grande=%d overflow=%d stores=%d | ass=%04x/%04x nrec=%d/%d\n',
        TAG, s.c, q(0x00ff7d60), q(0x00ff7d64), q(0x00ff7d68), q(0x00ff7d6c),
        q(0x00ff7d70), q(0x00ff7d74), prog:read_u16(0x00ff7100 + 46),
        prog:read_u16(0x00ff7470 + 46), prog:read_u16(0x00ff7100 + 44),
        prog:read_u16(0x00ff7470 + 44)))
  end
  -- V86-DEBUG (ENV V86_DUMP=1): o que ha de fato no pool das caixas no fim da
  -- fase, e se os registradores de apoio estao coerentes.  Decisivo para
  -- distinguir "cache gravando lixo" de "cache gravando certo e alguem apaga".
  if tonumber(os.getenv('V86_DUMP') or '0') ~= 0 then
    local n, o = 0, {}
    for i = 0, 223 do if prog:read_u16(0x701900 + i * 8 + 6) ~= 0 then n = n + 1 end end
    -- ASSINATURA DOS REGISTROS: a prova de que o cache emite exatamente o mesmo
    -- que o caminho cheio.  varre os 224 registros do pool nos DOIS bancos e
    -- acumula um hash posicional (x, y, code, attr).  Comparar novo vs controle
    -- no mesmo quadro da fase: se o hash bater, cada traco esta no mesmo pixel,
    -- com a mesma cor -- nao sobra duvida de "caixa a mais / caixa velha".
    local function poolhash(base)
      local h, k = 0, 0
      for i = 0, 223 do
        local x = prog:read_u16(base + i * 8)
        local y = prog:read_u16(base + i * 8 + 2)
        local c = prog:read_u16(base + i * 8 + 4)
        local a = prog:read_u16(base + i * 8 + 6)
        k = (k + (x ~= 0 or y ~= 0 or c ~= 0 or a ~= 0) and 1 or 0) % 1000000007
        h = (h * 31 + x) % 4294967296
        h = (h * 31 + y) % 4294967296
        h = (h * 31 + c) % 4294967296
        h = (h * 31 + a) % 4294967296
      end
      return h, k
    end
    local hA, kA = poolhash(0x701900)
    local hB, kB = poolhash(0x709900)
    say(string.format('%s V86HASH %s A=%08x/%d B=%08x/%d\n', TAG, s.c, hA, kA, hB, kB))
    for i = 0, 3 do
      o[#o + 1] = string.format('r%d=%04x %04x %04x %04x', i, prog:read_u16(0x701900 + i * 8),
        prog:read_u16(0x701900 + i * 8 + 2), prog:read_u16(0x701900 + i * 8 + 4),
        prog:read_u16(0x701900 + i * 8 + 6))
      o[#o + 1] = string.format('c%d=%04x %04x %04x %04x', i, prog:read_u16(0x701900 + 320 + i * 8),
        prog:read_u16(0x701900 + 320 + i * 8 + 2), prog:read_u16(0x701900 + 320 + i * 8 + 4),
        prog:read_u16(0x701900 + 320 + i * 8 + 6))
    end
    say(string.format('%s V86ACC %s pool_acumulado=%08x\n', TAG, s.c, (V86H or {})[s.c] or 0))
    say(string.format('%s V86DUMP %s pool_naozero=%d PLOW=%d PBEG=%06x SUSE=%d ass=%04x/%04x nrec=%d/%d kbuf=%08x,%08x | %s\n',
        TAG, s.c, n, w(0x00ff7fb8), prog:read_u32(0x00ff7d78), prog:read_u32(0x00ff7d80),
        prog:read_u16(0x00ff7100 + 46), prog:read_u16(0x00ff7470 + 46),
        prog:read_u16(0x00ff7100 + 44), prog:read_u16(0x00ff7470 + 44),
        prog:read_u32(0x00ff7d28), prog:read_u32(0x00ff7d30), table.concat(o, ' ')))
  end
    -- throughput: decrementos reais do cronometro em N quadros.  Saudavel = o
  -- numero que a fase 00 dá; se cair, o 68000 nao deu conta do frame (slowdown).
  local decmin = math.min(s.dec[1] or 0, s.dec[2] or 0)
  say(string.format('%s RES %s MED=%d DEC=%d/%d PREV=%d PLOW=%d AZU rec=%d til=%d\n',
      TAG, s.c, med(s.jumps), decmin, s.n, b(PREV), w(PLOW), med2(s.r or {}), med2(s.t2 or {})))
  local m0, h0, z0 = varredura(BANCOS[1])
  local m1, h1, z1 = varredura(BANCOS[2])
  local function ld(a) return prog:read_u32(a) end
  say(string.format('%s MARK %s b0 mk=%d hi=%d nz=%d | b1 mk=%d hi=%d nz=%d | DBG ent=%d ini=%x ach=%x mar=%x mka=%x mkb=%d\n',
      TAG, s.c, m0, h0, z0, m1, h1, z1, ld(0x00ff7a24), ld(0x00ff7a28), ld(0x00ff7a2c),
      ld(0x00ff7a30), ld(0x00ff7a38), b(0x00ff7a34)))
  local mar = ld(0x00ff7a30)
  if mar > 0 and mar < 0x800000 then
    local a = mar - 0x8000
    say(string.format('%s MARDUMP %s B[%x]=%x,%x,%x,%x | A[%x]=%x,%x,%x,%x | i=%d\n',
        TAG, s.c, mar, w(mar), w(mar+2), w(mar+4), w(mar+6), a, w(a), w(a+2), w(a+4), w(a+6),
        (mar - 0x00708000) // 8))
  end
end
emu.register_frame_done(function()
  frame = frame + 1
  tasks_park()
  for i = #rel, 1, -1 do if frame >= rel[i].at then rel[i].k:clear_value(); table.remove(rel, i) end end
  if frame == 1100 then coin:set_value(1) end
  if frame == 1104 then coin:clear_value() end
  if frame == 1120 then coin:set_value(1) end
  if frame == 1124 then coin:clear_value() end
  if frame == 1160 then s1:set_value(1) end
  if frame == 1168 then s1:clear_value() end
  if frame == 1240 then in2.fields['2 Players Start']:set_value(1) end
  if frame == 1248 then in2.fields['2 Players Start']:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, CH); prog:write_u8(0xff8bdf, CH) end
  local lut = (w(0xff8008) == 0x0a)
  if lut and not tfight then tfight = frame; say(TAG .. ' LUTA ' .. tfight .. '\n'); abre(1) end
  if not st then return end
  if not lut then
    if frame - st.w0 > 3000 then
      say(TAG .. ' SEM LUTA HA 3000q\n'); fecha()
      if cods[st.i + 1] then abre(st.i + 1) else say(TAG .. ' ABORT\n'); LOG:close(); manager.machine:exit() end
    end
    return
  end
  st.n = st.n + 1
  st.call0 = prog:read_u32(CALLS); st.tile0 = prog:read_u32(TILES)
  prog:write_u32(CALLS, 0); prog:write_u32(TILES, 0)
  do local r, t = azulejos() st.r = st.r or {}; st.t2 = st.t2 or {}
     if st.n > 30 then st.r[#st.r+1] = r; st.t2[#st.t2+1] = t end end
  -- V86-PROVA: acumula um hash do CONTEUDO dos 224 registros do pool (banco B,
  -- que e onde eles aparecem no fim do quadro) a cada 5 quadros.  Dois chips com
  -- acumulador igual desenharam o MESTRA stream de registros no MESMO quadro,
  -- com a mesma cor e o mesmo pixel -- prova muito mais forte que rec/til.
  if tonumber(os.getenv('V86_DUMP') or '0') ~= 0 and st.n % 5 == 0 then
    V86H = V86H or {}
    local hb = 0
    for i = 0, 223 do
      local b0 = 0x709900 + i * 8
      hb = (hb * 31 + prog:read_u16(b0)) % 4294967296
      hb = (hb * 31 + prog:read_u16(b0 + 2)) % 4294967296
      hb = (hb * 31 + prog:read_u16(b0 + 4)) % 4294967296
      hb = (hb * 31 + prog:read_u16(b0 + 6)) % 4294967296
    end
    V86H[s.c] = ((V86H[s.c] or 0) * 31 + hb) % 4294967296
  end
  if st.n % 15 == 0 then
    prog:write_u8(HUD_ON, st.h); prog:write_u8(HIT_ON, st.t)
    prog:write_u8(SKIP_PAL, st.pl); prog:write_u8(SKIP_DRAW, st.dr)
    prog:write_u8(0xff7f3e, st.nd)
  end
  for k = 1, #TIMER do
    local v = b(TIMER[k])
    if v < st.tv[k] then st.dec[k] = st.dec[k] + 1 end
    if v ~= st.tv[k] then st.tv[k] = v end
  end
  local y = w(PY)
  if y == st.yest then st.ystable = st.ystable + 1 else st.ystable = 0 end
  st.yest = y
  if st.air then
    st.air = st.air + 1
    if st.air > 8 and y == st.y0 and st.ystable >= 2 then
      st.jumps[#st.jumps + 1] = st.air; st.air = nil
    elseif st.air > 150 then
      st.jumps[#st.jumps + 1] = -st.air; st.air = nil
    end
  elseif st.pedidos < #JUMPS and st.n >= JUMPS[st.pedidos + 1] and st.ystable >= 6 then
    st.pedidos = st.pedidos + 1
    UP:set_value(1)
    st.y0 = y; st.air = 0
    rel[#rel + 1] = { k = UP, at = frame + 5 }
  end
  if st.n >= N then
    fecha()
    if cods[st.i + 1] then abre(st.i + 1)
    else say(TAG .. ' FIM\n'); LOG:close(); manager.machine:exit() end
  end
  if frame > 60000 then say(TAG .. ' TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say(TAG .. ' inicio\n')
