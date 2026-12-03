-- Sonda V38: visualizador completo (vermelho, azul, verde, branco, preto, amarelo).
-- Carrega o chip por Lua, chega na luta com inputs fisicos, Boxer/Boxer, liga o
-- HITBOX e passa por fases: em pe, colado, soco, pulo (caixa preta no ar),
-- tentativa de agarrao (caixa amarela) e agachado.  Em cada fase despeja o estado
-- do alocador de paleta (GH_V38_*), as canetas 0/1 das linhas 0..31 e os
-- atributos dos tracos desenhados, e tira print.
local CHIP = os.getenv('V37_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local TAG = os.getenv('V38_TAG') or 'v38a'
local HUD = tonumber(os.getenv('V38_HUD')) or 1
local C1 = tonumber(os.getenv('V38_C1')) or 10
local C2 = tonumber(os.getenv('V38_C2')) or 10
os.execute('mkdir -p ' .. OUT)
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s .. '\n'); LOG:flush() end

local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end
end
local fh = io.open(CHIP, 'rb'); local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end

local function b(a) return prog:read_u8(a) end
local function w(a) return prog:read_u16(a) end
local function q(a) return prog:read_u32(a) end
local function sw(a) local v = w(a); return v < 0x8000 and v or v - 0x10000 end

local function prog_w(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end
end

local ZTEST = tonumber(os.getenv('V38_Z')) or 0
local CAL = tonumber(os.getenv('V38_CAL')) or 0
local CUSTO = tonumber(os.getenv('V38_CUSTO') or 0)
local CW = nil; local CT = 0; local CN = 0; local CON = true
local THR = tonumber(os.getenv('V38_THR')) or 0
local CALCOL = {}
for p = 0, 31 do
  local r, g, bl = (p >> 0) & 3, (p >> 2) & 3, (p >> 4) & 3
  CALCOL[p + 1] = 0xf000 | (((bl * 5) & 15) << 8) | (((g * 5) & 15) << 4) | ((r * 5) & 15)
end
local calpal = nil
local POOL_LO, POOL_HI = 774, 1023  -- pool das caixas (V38): rabo da tabela, por cima dos sprites
-- pinta as linhas 3 (azul) e 4 (verde) e desenha dois retangulos de TRAFO:
-- um nos registros 2..48 (fila BAIXA) e outro nos 740..772 (fila ALTA), ambos
-- nos dois bancos.  Serve para medir a ordem de desenho: se a CPS-2 poe os
-- sprites do jogo POR CIMA de quem esta mais cedo na tabela, o retangulo
-- azul (baixo) sai picotado atras do boneco e o verde (alto) nao.
-- desenha o CONTORNO de um retangulo de tela (x0..x1, y0..y1) comecando no
-- registro `base` da fila, nos DOIS bancos, e devolve o proximo registro livre.
local function zeta(x0, y0, x1, y1, base, attr)
  local i = base
  local function put(xx, yy, tile)
    for _, off in ipairs({ 0x700000, 0x708000 }) do
      local a = off + i * 8
      prog_w(a, 0xe000 + xx + 64); prog_w(a + 2, yy + 1)
      prog_w(a + 4, tile); prog_w(a + 6, attr)
    end
    i = i + 1
  end
  for xx = x0, x1, 16 do put(xx, y0, 0xf273); put(xx, y1, 0xf273) end
  for yy = y0 + 16, y1 - 1, 16 do put(x0, yy, 0xf2a8); put(x1, yy, 0xf2a8) end
  return i
end

local OBJ_FIRST = 0x701368
local HIT_ON = 0xff7f37

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local f = in0.fields
local up, dn, lf, rt = f['P1 Up'], f['P1 Down'], f['P1 Left'], f['P1 Right']
local b1, b2, b3 = f['P1 Button 1'], f['P1 Button 2'], f['P1 Button 3']
local b4, b5, b6 = f['P1 Button 4'], f['P1 Button 5'], f['P1 Button 6']
local g1, g2, g3 = f['P2 Button 1'], f['P2 Button 2'], f['P2 Button 3']
local lf2 = f['P2 Left']
local REL, frame, tfight = {}, 0, nil
local PREVBLK = nil
local function hold(k, n) k:set_value(1); REL[#REL + 1] = { k = k, at = frame + (n or 4) } end

-- linhas que os objetos do JOGO usam (mesma varredura do codigo: & 0x1f)
local function usadas()
  local u, n = {}, 0
  for _, bank in ipairs({ 0x700000, 0x708000 }) do
    for i = 421, 620 do
      local L = w(bank + i * 8 + 6) & 0x1f
      if not u[L] then u[L] = true; n = n + 1 end
    end
    for i = 774, 799 do
      local L = w(bank + i * 8 + 6) & 0x1f
      if not u[L] then u[L] = true; n = n + 1 end
    end
  end
  local l = {}
  for i = 0, 31 do if u[i] then l[#l + 1] = i end end
  return l
end

local NOME = { 'REDD', 'BLUD', 'GRND', 'WHT', 'DRK', 'YEL' }
local function diag(nm)
  local mask, dbg = q(0xff7f80), b(0xff7f92)
  local tak = {}
  for s = 0, 5 do tak[#tak + 1] = b(0xff7f8c + s) end
  local ml = {}
  for i = 0, 31 do if (mask >> i) & 1 == 1 then ml[#ml + 1] = i end end
  local linhas = {}
  for s = 0, 5 do
    local L = b(0xff7f84 + s)
    linhas[#linhas + 1] = string.format('%s=%d:%03X', NOME[s + 1], L,
        L < 0x1f and w(0x900000 + L * 32) or 0)
  end
  local uu = usadas()
  say(string.format('%s %s mask=%08X{%s} usados_lua={%s} dbg=%d %s tak=%s C=%d/%d/%d', TAG, nm, mask,
      table.concat(ml, ','), table.concat(uu, ','), dbg, table.concat(linhas, ' '),
      table.concat(tak, ','), b(0xff7f93), b(0xff7f94), b(0xff7f95)))
  local sn = {}
  for s2 = 0, 5 do sn[#sn + 1] = string.format('%03X,%03X', w(0xff7f98 + s2 * 4), w(0xff7f98 + s2 * 4 + 2)) end
  say('   SNAP ' .. table.concat(sn, ' '))
  -- escolha tem de ser disjunta do que o jogo usa
  local ruins = {}
  for s = 0, 5 do
    local L = b(0xff7f84 + s)
    if L < 0x1f then for _, u in ipairs(uu) do if u == L then ruins[#ruins + 1] = NOME[s + 1] .. '@' .. L end end end
  end
  if #ruins > 0 then say('   CONFLITO LINHA/JOGO: ' .. table.concat(ruins, ' ')) end
  -- canetas 0/1 das 32 linhas baixas: pinta = nossa cor?
  local pal = {}
  for L = 0, 31 do
    pal[#pal + 1] = string.format('L%d:%03X,%03X', L, w(0x900000 + L * 32), w(0x900000 + L * 32 + 2))
  end
  say('   PAL ' .. table.concat(pal, ' '))
  -- tracos desenhados por nos: tile + attr
  local h, v, attrs, nz = 0, 0, {}, 0
  for _, bank in ipairs({ 0x700000, 0x708000 }) do
    for i = 621, 773 do
      local a = bank + i * 8   -- registro i, base da fila por banco
      local t = w(a + 4)
      if t == 0xf273 or t == 0xf2a8 then
        if t == 0xf273 then h = h + 1 else v = v + 1 end
        local L = w(a + 6) & 0x1f
        attrs[L] = (attrs[L] or 0) + 1
      elseif w(a) ~= 0 or t ~= 0 then
        nz = nz + 1
      end
    end
  end
  local sa = {}
  for L = 0, 31 do if attrs[L] then sa[#sa + 1] = string.format('L%d:%d', L, attrs[L]) end end
  say(string.format('   TRACOS H=%d V=%d outros=%d por linha: %s', h, v, nz, table.concat(sa, ' ')))
  -- idem, mas no POOL BAIXO (registros 0..351) onde as caixas vivem na V38
  local lh, lv, lattrs, lnz, lmax = 0, 0, {}, 0, 0
  for _, bank in ipairs({ 0x700000, 0x708000 }) do
    for i = POOL_LO, POOL_HI do
      local a = bank + i * 8
      local t = w(a + 4)
      if t == 0xf273 or t == 0xf2a8 then
        if t == 0xf273 then lh = lh + 1 else lv = lv + 1 end
        local L = w(a + 6) & 0x1f
        lattrs[L] = (lattrs[L] or 0) + 1
      elseif w(a) ~= 0 or t ~= 0 then
        lnz = lnz + 1
      end
      if i > lmax and (w(a) ~= 0 or t ~= 0) then lmax = i end
    end
  end
  local ls = {}
  for L = 0, 31 do if lattrs[L] then ls[#ls + 1] = string.format('L%d:%d', L, lattrs[L]) end end
  say(string.format('   POOL H=%d V=%d outros=%d maxreg=%d por linha: %s', lh, lv, lnz, lmax, table.concat(ls, ' ')))
  local lb = {}
  for i = POOL_LO, POOL_HI do
    local a = 0x708000 + i * 8
    local t = w(a + 4)
    if t == 0xf273 or t == 0xf2a8 then
      lb[#lb + 1] = string.format('%d:%04X,%04X,%s,%04X', i, w(a), w(a + 2), t == 0xf273 and 'H' or 'V', w(a + 6))
      if #lb >= 200 then break end
    end
  end
  say('   POOLLST ' .. table.concat(lb, ' '))
  local dp = {}
  for i = 617, 700 do
    local a = 0x700000 + i * 8
    if w(a + 4) ~= 0 or w(a) ~= 0 then
      dp[#dp + 1] = string.format('%d:%04X,%04X,%04X,%04X', i, w(a), w(a + 2), w(a + 4), w(a + 6))
      if #dp >= 46 then break end
    end
  end
  local lst = {}
  for _, bank in ipairs({ 0x700000, 0x708000 }) do
    for i = 621, 773 do
      local a = bank + i * 8
      local t = w(a + 4)
      if t == 0xf273 or t == 0xf2a8 then
        lst[#lst + 1] = string.format('%02X%d:%04X,%04X,%02X', bank == 0x708000 and 1 or 0, i, w(a), w(a + 2), w(a + 6))
        if #lst >= 24 then break end
      end
    end
  end
  say('   LST ' .. table.concat(lst, ' '))
  local dp2 = {}
  for i = 617, 700 do
    local a = 0x708000 + i * 8
    if w(a + 4) ~= 0 or w(a) ~= 0 then
      dp2[#dp2 + 1] = string.format('%d:%04X,%04X,%04X,%04X', i, w(a), w(a + 2), w(a + 4), w(a + 6))
      if #dp2 >= 46 then break end
    end
  end
  say(string.format('   CURSORES LIM=%06X SAVE=%06X PLOW=%d', q(0xff7fb0), q(0xff7fb4), w(0xff7fb8)))
  local low = {}
  for _, bank in ipairs({ 0x700000, 0x708000 }) do
    local n2 = 0
    for i = 0, 1023 do local a = bank + i * 8; if w(a) ~= 0 or w(a + 4) ~= 0 then n2 = n2 + 1 end end
    local idx = {}
    for i = 0, 1023 do local a = bank + i * 8
      if (w(a) ~= 0 or w(a + 4) ~= 0) and #idx < 24 then idx[#idx + 1] = i end
    end
    low[#low + 1] = string.format('%06X:%d/1024[%s]', bank, n2, table.concat(idx, ','))
  end
  say('   REGISTROS_BAIXOS ' .. table.concat(low, ' '))
  mapa()
  say('   DUMPA ' .. table.concat(dp, ' '))
  say('   DUMPB ' .. table.concat(dp2, ' '))
  -- estado dos dois lutadores
  for _, base in ipairs({ 0xff844e, 0xff884e }) do
    local anim, hbox = q(base + 0x1a), q(base + 0x34)
    say(string.format('   %s st=%04X flip=%d 181=%d 143=%d 1A1=%d 1BF=%d modo=%02X ' ..
        'THROW=(%d,%d,%d,%d) ABL=(%d,%d) id=%02X/%02X/%02X/%02X anim=%06X hbox=%06X',
        base == 0xff844e and 'P1' or 'P2', w(base + 2), b(base + 0x12), b(base + 0x181),
        b(base + 0x143), b(base + 0x1a1), b(base + 0x1bf), b(base + 3),
        sw(base + 0x64), sw(base + 0x66), w(base + 0x68), w(base + 0x6a),
        sw(base + 0x6c), sw(base + 0x6e),
        b(anim + 8), b(anim + 9), b(anim + 0x0a), b(anim + 0x0c), anim, hbox))
  end
  local prev = b(0xff7f19)
  say('   PREV=' .. prev)
end


-- V38: varredura COMPLETA da fila (0..1023) nos dois bancos, para escolher um
-- pool ALTO (desenhado por cima dos sprites do jogo) que caiba as seis caixas.
function mapa()
  for _, bank in ipairs({ 0x700000, 0x708000 }) do
    local used, game, ours, mx = 0, 0, 0, -1
    local free_runs, st = {}, nil
    for i = 0, 1023 do
      local a = bank + i * 8
      local nz = (w(a) ~= 0 or w(a + 4) ~= 0)
      if nz then
        used = used + 1
        if i > mx then mx = i end
        local t = w(a + 4)
        if t >= 0xef00 then game = game + 1 elseif t == 0xf273 or t == 0xf2a8 then ours = ours + 1 end
        if st then free_runs[#free_runs + 1] = st .. '..' .. (i - 1); st = nil end
      else
        if not st then st = i end
      end
    end
    if st then free_runs[#free_runs + 1] = st .. '..1023' end
    local big = {}
    for _, r in ipairs(free_runs) do
      local lo, hi = r:match('(%d+)%.%.(%d+)')
      if tonumber(hi) - tonumber(lo) >= 19 then big[#big + 1] = r .. '(' .. (tonumber(hi) - tonumber(lo) + 1) .. ')' end
    end
    say(string.format('   MAPA %06X usados=%d jogo(0xEFxx)=%d nossos=%d max=%d livres>=20: %s',
        bank, used, game, ours, mx, table.concat(big, ' ')))
  end
end

local function foto(nm)
  manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. nm .. '.png')
  say('   SHOT ' .. nm)
end

local fase, f0, dir = nil, 0, nil
local function vai(nm, n) fase, f0 = nm, frame; say('## FASE ' .. nm) end
local function tf() return frame - f0 end

emu.register_frame_done(function()
  frame = frame + 1
  for i = #REL, 1, -1 do if frame >= REL[i].at then REL[i].k:clear_value(); table.remove(REL, i) end end
  if frame == 1100 then coin:set_value(1) end
  if frame == 1104 then coin:clear_value() end
  if frame == 1120 then coin:set_value(1) end
  if frame == 1124 then coin:clear_value() end
  if frame == 1160 then s1:set_value(1) end
  if frame == 1168 then s1:clear_value() end
  if frame == 1240 then s2:set_value(1) end
  if frame == 1248 then s2:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, C1); prog:write_u8(0xff8bdf, C2) end
  if w(0xff8008) == 0x0a and not tfight then
    tfight = frame
    prog:write_u8(0xff7f04, 0)
    prog:write_u8(0xff7f06, HUD)
    prog:write_u8(0xff7f35, 0)
    prog:write_u8(HIT_ON, 0)
    say(string.format('%s LUTA=%d HUD=%d chars=%d/%d', TAG, tfight, HUD, C1, C2))
    vai('pe')
  end
  if not tfight then return end
  local t = frame - tfight
-- SONDAS: modo CALIBRACAO (V38_CAL=1).  O modulo em DBG=0x5A escreve uma
-- escada de 32 tracos (um por attr) nos registros 1000..1031 do banco B; aqui
-- pintamos cada pagina com uma cor unica e fotografamos.  Assim medimos, na
-- tela, que pagina a maquina usa para cada attr.

  if CAL == 1 then
    if t == 20 then prog:write_direct_u8(0xff7f92, 0x5a); say('   CAL DBG=0x5A') end
    if t > 20 and t <= 44 then
      for p = 0, 31 do
        prog_w(0x900000 + p * 32, CALCOL[p + 1])      -- caneta 0 (nossos azulejos usam a 0!)
        prog_w(0x900000 + p * 32 + 2, CALCOL[p + 1])  -- caneta 1
      end
      if t == 40 then
        local l = {}
        for i = 996, 1035 do
          local a = 0x708000 + i * 8
          if w(a + 4) == 0xf273 then
            l[#l + 1] = string.format('%d:%04X,%04X,%04X,%04X', i, w(a), w(a + 2), w(a + 4), w(a + 6))
          end
        end
        say(string.format('   CAL DBG=%d linhas=%d', b(0xff7f92), #l))
        say('   ESCADA ' .. table.concat(l, ' '))
        local pl = {}
        for p = 0, 31 do pl[#pl + 1] = string.format('%d:%03X/%03X', p, w(0x900000 + p * 32), w(0x900000 + p * 32 + 2)) end
        say('   CALPAL ' .. table.concat(pl, ' '))
      end
      if t == 44 then foto('cal'); CAL = 0; say('   CAL_DONE') end
    end
    if CAL == 1 then return end
  end
  if fase == 'pe' then
    if t == 100 then
      diag('desligado'); foto('desligado')
      -- PROVA DA DEVOLUCAO: com HITBOX desligado, nenhuma das seis paginas pode
      -- estar com uma das nossas cores.  Imprime o valor vivo e o que estava
      -- guardado em SNAP (original capturado antes de tomar a pagina).
      local NOS = {[0xff00]='VERM',[0xf00f]='AZUL',[0xf0f0]='VERD',[0xffff]='BRAN',[0xf222]='PRET',[0xfff0]='AMAR'}
      local FIXO = {15,17,18,19,20,22}
      local ruins = 0; local ln = {}
      for k, pg in ipairs(FIXO) do
        local v0 = w(0x900000 + pg * 32); local v1 = w(0x900000 + pg * 32 + 2)
        local s0 = w(0xff7f98 + (k - 1) * 4); local s1 = w(0xff7f98 + (k - 1) * 4 + 2)
        if NOS[v0] or NOS[v1] then ruins = ruins + 1 end
        ln[#ln + 1] = string.format('p%d:%04X/%04X(snap %04X/%04X)', pg, v0, v1, s0, s1)
      end
      say(string.format('   OFFPAL paginas vivas vs SNAP: %s | ainda-nossa=%d', table.concat(ln, ' '), ruins))
      local nz = 0
      for i = 800, 1023 do
        local a = (w(0x708000 + i * 8 + 6) & 0x1f)
        if a == 15 or a == 17 or a == 18 or a == 19 or a == 20 or a == 22 then nz = nz + 1 end
      end
      say(string.format('   OFFPOOL registros 800..1023 com attr de caixa = %d (RAM residual; a fila do jogo termina antes, entao nada e desenhado - confira no PNG)', nz))
    end
    if t == 110 and ZTEST == 1 then
      for _, L in ipairs({ 3, 4 }) do
        prog_w(0x900000 + L * 32, L == 3 and 0xff00 or 0xf0f0)
        prog_w(0x900000 + L * 32 + 2, L == 3 and 0xff00 or 0xf0f0)
      end
      local n1 = zeta(60, 70, 140, 150, 2, 3)      -- AZUL: registros BAIXOS (2..)
      local n2 = zeta(148, 70, 228, 150, 740, 4)   -- VERDE: registros ALTOS (740..)
      say(string.format('   ZTEST azul=reg2..%d verde=reg740..%d', n1 - 1, n2 - 1))
      prog:write_u8(0xff7f06, 0)                    -- sem painel: nada na fila alta por nos
      vai('zfoto')
    elseif t == 110 then prog:write_u8(HIT_ON, 1); say('   LIGOU HITBOX') end
    if t == 124 then
      diag('ligado'); foto('ligado')
      if CUSTO == 1 then CW = {}; CT = os.clock(); CN = 0; CON = true; vai('custo') else vai('aproxima') end
    end
  elseif fase == 'custo' then
    -- A/B de custo: 300 quadros com as caixas LIGADAS, 300 desligadas, 300 de
    -- novo ligadas.  Como -nothrottle corre o mais rapido que a maquina permite,
    -- o tempo de parede por quadro emulado mede o trabalho extra do nosso hook
    -- (varredura da fila + desenho) sobre o proprio jogo.
    CN = CN + 1
    if CN >= 300 then
      CW[#CW + 1] = {on = CON, ms = (os.clock() - CT) * 1000 / CN}
      say(string.format('   CUSTO %s: %.3f ms/quadro em %d quadros', CON and 'LIGADO' or 'DESLIGADO',
        (os.clock() - CT) * 1000 / CN, CN))
      CON = not CON
      prog:write_u8(HIT_ON, CON and 1 or 0)
      CT = os.clock(); CN = 0
      if #CW >= 3 then
        local on1 = CW[1].ms; local off = CW[2].ms; local on2 = CW[3].ms
        say(string.format('   CUSTO_RESUMO ligado=%.3f/%.3f desligado=%.3f ms/q | delta=%.3f ms/q (%.1f%% do quadro de 16,7ms)',
          on1, on2, off, (on1 + on2) / 2 - off, ((on1 + on2) / 2 - off) / 16.67 * 100))
        diag('custo'); foto('custo'); LOG:close()
        manager.machine:exit()
      end
    end
  elseif fase == 'desligou' then
    -- o modulo devolve as canetas no proximo quadro do hook; espera 6 quadros
    if tf() == 6 then
      diag('desligou'); foto('desligou')
      local NOS = {[0xff00]='VERM',[0xf00f]='AZUL',[0xf0f0]='VERD',[0xffff]='BRAN',[0xf222]='PRET',[0xfff0]='AMAR'}
      local iguais = 0; local ainda = 0; local ln = {}
      for _, pg in ipairs({15,17,18,19,20,22}) do
        local v0 = w(0x900000 + pg * 32); local v1 = w(0x900000 + pg * 32 + 2)
        if pal_on[pg] and pal_on[pg][1] == v0 and pal_on[pg][2] == v1 then iguais = iguais + 1 end
        if NOS[v0] or NOS[v1] then ainda = ainda + 1 end
        ln[#ln + 1] = string.format('p%d:%04X/%04X', pg, v0, v1)
      end
      local nz = 0
      for i = 800, 1023 do
        local a = (w(0x708000 + i * 8 + 6) & 0x1f)
        if a == 15 or a == 17 or a == 18 or a == 19 or a == 20 or a == 22 then nz = nz + 1 end
      end
      say(string.format('   DEVOLVEU: %s', table.concat(ln, ' ')))
      say(string.format('   DEVOLVEU igual-ao-ligado=%d  com-cor-nossa=%d  azulejos-de-caixa-no-pool=%d', iguais, ainda, nz))
      say(string.format('%s FIM PREV=%d', TAG, b(0xff7f19)))
      LOG:close(); manager.machine:exit()
    end
  elseif fase == 'aproxima' then
    if tf() < 120 and (sw(0xff8854) - sw(0xff8454)) > 70 then rt:set_value(1)
      else rt:clear_value() end
    if tf() >= 120 or (sw(0xff8854) - sw(0xff8454)) < 48 then
      rt:clear_value(); diag('colado'); foto('colado')
      if THR == 1 then prog:write_u8(HIT_ON, 1); vai('thr') else vai('soco') end
    end
  elseif fase == 'thr' then
    -- tentativa REAL de agarrão: PPP colado no boneco.  O POF so mostra a caixa
    -- amarela no quadro em que o jogo preenche +0x64..+0x6A (e ele mesmo zera
    -- depois), entao fotografamos quadro a quadro.
    -- cola na marra: escreve posx do P1 a 26 unidades do P2 (POF mede o
    -- alcance do Boxer em ~24; a 69 o jogo nem testa o agarrão)
    if tf() == 2 then
      prog:write_u16(0xff8454, w(0xff8854) - 26)
      prog:write_u16(0xff84b2, 0)
    end
    if tf() == 3 then b1:set_value(1); b2:set_value(1); b3:set_value(1) end
    if tf() == 12 then b1:clear_value(); b2:clear_value(); b3:clear_value() end
    local n22b = 0
    for i = 800, 1023 do
      if (w(0x708000 + i * 8 + 6) & 0x1f) == 22 then n22b = n22b + 1 end
    end
    say(string.format('   THR t=%d P1=%d,%d,%d,%d P2=%d,%d,%d,%d az22=%d st=%d/%d dist=%d',
      tf(), sw(0xff84b2), sw(0xff84b4), sw(0xff84b6), sw(0xff84b8),
      sw(0xff88b2), sw(0xff88b4), sw(0xff88b6), sw(0xff88b8), n22b,
      b(0xff8450), b(0xff8850), sw(0xff8854) - sw(0xff8454)))
    if b(0xff84b2) ~= 0 or b(0xff84b4) ~= 0 or b(0xff84b6) ~= 0 then
      say(string.format('   *** THR ACHOU t=%d P1=%d,%d,%d,%d', tf(),
        sw(0xff84b2), sw(0xff84b4), sw(0xff84b6), sw(0xff84b8)))
    end
    for _, q in ipairs({ 3, 4, 5, 6, 8, 12, 20 }) do
      if tf() == q then diag('th' .. q); foto('th' .. q) end
    end
    -- e o DUMMY que tenta o agarrão (PPP do P2): assim o jogo executa o teste
    -- de grab pelo caminho normal do P2 e a caixa amarela deve aparecer nele
    if tf() == 16 then prog:write_u16(0xff8854, w(0xff8454) + 40) end
    if tf() == 17 then g1:set_value(1); g2:set_value(1); g3:set_value(1) end
    if tf() == 26 then g1:clear_value(); g2:clear_value(); g3:clear_value() end
    if b(0xff88b2) ~= 0 or b(0xff88b4) ~= 0 or b(0xff88b6) ~= 0 or b(0xff88b8) ~= 0 then
      say(string.format('   *** P2 THROW VIVO t=%d campos=%d,%d,%d,%d az22=%d st=%02X/%02X',
        tf(), sw(0xff88b2), sw(0xff88b4), sw(0xff88b6), sw(0xff88b8), n22b,
        b(0xff8450), b(0xff8850)))
      foto('t' .. tf())
    end
    if tf() % 4 == 0 then
      say(string.format('   RV t=%d P2=(%d,%d,%d,%d) P1=(%d,%d,%d,%d) az22=%d st=%02X/%02X',
        tf(), sw(0xff88b2), sw(0xff88b4), sw(0xff88b6), sw(0xff88b8),
        sw(0xff84b2), sw(0xff84b4), sw(0xff84b6), sw(0xff84b8), n22b,
        b(0xff8450), b(0xff8850)))
    end
    -- e pelo NOSSO motor de reversal (dummy agarrao) que o jogo executa um
    -- agarrão de verdade: REV_MODE=1 fixo, REV_ID=2 agarrao, gatilho sempre
    if tf() == 14 then
      prog:write_u8(0xff7950, 1); prog:write_u8(0xff7951, 0)
      prog:write_u8(0xff7956, 2); prog:write_u8(0xff7957, 1)
      say('   REV throw armado')
    end
    if tf() == 15 then rt:clear_value(); hold(b2, 3) end
    -- PROVA SINTETICA DO AMARELO: escreve o retangulo de alcance no bloco do
    -- P2 (hval=26, vval=40, hrad=18, vrad=30) por alguns quadros, igual ao que
    -- o jogo preencheria no quadro do teste de grab.  Se o modulo desenha a
    -- caixa amarela com esses dados, o caminho de desenho/cor esta certo.
    if tf() == 30 then
      prog:write_u16(0xff88b2, 26); prog:write_u16(0xff88b4, 40)
      prog:write_u16(0xff88b6, 18); prog:write_u16(0xff88b8, 30)
      say('   SINT amarelo escrito P2=26,40,18,30')
    end
    if tf() >= 30 and tf() <= 36 then
      say(string.format('   SINT t=%d campos=(%d,%d,%d,%d) az22=%d', tf(),
        sw(0xff88b2), sw(0xff88b4), sw(0xff88b6), sw(0xff88b8), n22b))
      if n22b > 0 then foto('am' .. tf()) end
    end
    if tf() == 37 then
      prog:write_u16(0xff88b2, 0); prog:write_u16(0xff88b4, 0)
      prog:write_u16(0xff88b6, 0); prog:write_u16(0xff88b8, 0)
    end
    if tf() >= 46 then
      prog:write_u8(0xff7950, 0); prog:write_u8(0xff7956, 0)
      vai('soco')
    end
  elseif fase == 'soco' then
    if b(0xff88b2) ~= 0 or b(0xff88b4) ~= 0 or b(0xff88b6) ~= 0 or b(0xff88b8) ~= 0 then
      say(string.format('   *** P2 THROW (soco) t=%d campos=%d,%d,%d,%d', tf(),
        sw(0xff88b2), sw(0xff88b4), sw(0xff88b6), sw(0xff88b8)))
    end
    if tf() == 2 then hold(b2, 3) end
    if tf() == 8 then diag('soco1'); foto('soco1') end
    if tf() == 14 then diag('soco2'); foto('soco2') end
    if tf() == 22 then diag('soco3'); foto('soco3') end
    if tf() == 40 then hold(b3, 3) end
    if tf() == 46 then diag('socoF1'); foto('socoF1') end
    if tf() == 52 then diag('socoF2'); foto('socoF2') end
    if tf() == 60 then diag('socoF3'); foto('socoF3'); vai('pulo') end
  elseif fase == 'pulo' then
    if tf() == 2 then hold(up, 6) end
    if tf() == 14 then diag('ar1'); foto('ar1') end
    if tf() == 20 then diag('ar2'); foto('ar2') end
    if tf() == 26 then diag('ar3'); foto('ar3') end
    if tf() == 32 then diag('ar4'); foto('ar4') end
    if tf() >= 70 then diag('pousou'); vai('agarra') end
  elseif fase == 'agarra' then
    -- VARREDURA do agarrão: 3 receitas (PPP, KKK, frente+PPP) coladas na marra.
    -- A cada quadro imprime os campos +0x64..+0x6A e as palavras que MUDARAM no
    -- bloco do P1 (0x40..0x9E) - assim descobrimos onde o jogo escreve quando
    -- testa o agarrão, mesmo que nao seja em +0x64.
    local function tenta(t, dir, trio)
      if tf() == t then
        prog:write_u16(0xff8454, w(0xff8854) - 40)
        if dir then rt:set_value(1) end
        for _, k in ipairs(trio) do k:set_value(1) end
        say('   TRY t=' .. t .. ' dir=' .. tostring(dir and 1 or 0))
      end
      if tf() == t + 2 then
        for _, k in ipairs(trio) do k:clear_value() end
        if dir then rt:clear_value() end
      end
    end
    local function campos(o)
      return string.format('%d,%d,%d,%d', sw(o + 0x64), sw(o + 0x66), sw(o + 0x68), sw(o + 0x6a))
    end
    if PREVBLK == nil then
      PREVBLK = {}
      for o = 0x40, 0x9e, 2 do PREVBLK[o] = w(0xff844e + o) end
    end
    local dif = {}
    for o = 0x40, 0x9e, 2 do
      local v = w(0xff844e + o)
      if PREVBLK[o] ~= v then dif[#dif + 1] = string.format('+%02X:%04X>%04X', o, PREVBLK[o], v); PREVBLK[o] = v end
    end
    local n22 = 0
    for i = 800, 1023 do
      if (w(0x708000 + i * 8 + 6) & 0x1f) == 22 then n22 = n22 + 1 end
    end
    say(string.format('   AG t=%d P1=(%s) P2=(%s) az22=%d st=%02X/%02X dist=%d mud=%s',
      tf(), campos(0xff844e), campos(0xff884e), n22, b(0xff8450), b(0xff8850),
      sw(0xff8854) - sw(0xff8454), table.concat(dif, ' ')))
    if n22 > 0 then foto('am' .. tf()) end
    tenta(4,  false, { b1, b2, b3 })
    tenta(20, false, { b4, b5, b6 })
    tenta(36, true,  { b1, b2, b3 })
    for _, q in ipairs({ 6, 8, 12, 22, 26, 40, 44, 52 }) do
      if tf() == q then diag('ag' .. q); foto('ag' .. q) end
    end
    local n22 = 0
    for i = 800, 1023 do
      if (w(0x708000 + i * 8 + 6) & 0x1f) == 22 then n22 = n22 + 1 end
    end
    say(string.format('   THR t=%d P1=%d,%d,%d,%d P2=%d,%d,%d,%d az22=%d',
      tf(), sw(0xff84b2), sw(0xff84b4), sw(0xff84b6), sw(0xff84b8),
      sw(0xff88b2), sw(0xff88b4), sw(0xff88b6), sw(0xff88b8), n22))
    for _, q in ipairs({ 10, 12, 16, 20, 26, 34, 44, 52 }) do
      if tf() == q then diag('ag' .. q); foto('ag' .. q) end
    end
    if tf() >= 66 then diag('fim_agarra'); vai('agacha') end
  elseif fase == 'agacha' then
    if tf() == 2 then dn:set_value(1) end
    if tf() == 20 then diag('agachado'); foto('agachado') end
    if tf() == 40 then dn:clear_value(); diag('levantou') end
    if tf() >= 60 then
      prog:write_u8(HIT_ON, 0)
      pal_on = {}   -- fotografa as seis paginas ENQUANTO as caixas estao ligadas
      for _, pg in ipairs({15,17,18,19,20,22}) do
        pal_on[pg] = {w(0x900000 + pg * 32), w(0x900000 + pg * 32 + 2)}
      end
      vai('desligou')
    end
  end
  if frame > 20000 then say('V38 TIMEOUT'); LOG:close(); manager.machine:exit() end
end)
say(TAG .. ' inicio')
