-- V37 PREC: qual e a CONVENCAO DE BORDA real do jogo?
--
-- Motivo: o usuario usa a hitbox desenhada para decidir se um golpe CURTA o
-- golpe do adversario.  Se o traco sai 1 px por fora da caixa real, a leitura
-- fica otimista e errada.  Nao da para decidir isso no olho: a unica pergunta
-- honesta e "em que penetracao M (em pixels, medida PELAS TABELAS DO PROPRIO
-- JOGO) o jogo comeca a registrar o acerto?".
--
-- Metodo: P1 e P2 ficam a uma distancia fixa entre centros (posx regravado a
-- cada quadro, para o empurrao nao separar os dois).  P1 da UM golpe.  Em cada
-- quadro ativo calcula-se, para cada par (caixa de golpe de P1) x (caixa
-- atingivel de P2) que se sobrepoe verticalmente, a penetracao horizontal
--   M = (x1 + vx1 + rx1) - (x2 + vx2 - rx2)
-- que e exatamente "quanto a borda direita da hitbox ja passou da borda
-- esquerda da hurtbox".  O maior M do quadro e Mmax.  Hit = byte +0x03 da
-- vitima em 0x0E/0x14 (os dois unicos valores de "apanhando" medidos na V35).
--
-- Mmax(d) = C - d, entao uma calibracao devolve C e a varredura percorre
-- d = C-6 .. C+6, ou seja, Mmax de +6 ate -6.  Se o acerto comeca em Mmax >= 0
-- a caixa e INCLUSIVA (traco em L/R esta no lugar exato).  Se comeca em
-- Mmax >= 1, a borda de fora NAO pertence a caixa e o traco tem de entrar 1 px.
local CHIP = os.getenv('V37_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local TAG = os.getenv('V37_PTAG') or 'v37prec'
local BTN = os.getenv('V37_BTN') or 'P1 Button 1'
local C1 = tonumber(os.getenv('V37_C1')) or 10
local C2 = tonumber(os.getenv('V37_C2')) or 10
local PADRAO = tonumber(os.getenv('V37_D0')) or 60
os.execute('mkdir -p ' .. OUT)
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
for i = 1, #raw, 2 do
  poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i))
end
say(string.format('%s chip carregado (%d B) hook=%04X btn=%s chars=%d/%d\n',
    TAG, #raw, prog:read_u16(0x382794), BTN, C1, C2))

local function b(a) return prog:read_u8(a) end
local function w(a) return prog:read_u16(a) end
local function q(a) return prog:read_u32(a) end
local function s8(v) return v < 128 and v or v - 256 end
local function sb(v) return v < 0x80 and v or v - 0x100 end

local P1B, P2B = 0xff844e, 0xff884e

-- Todas as caixas de um lutador, na MESMA formula do v37_boxes.inc.
-- Devolve tabela de registros {nome, id, vx, vy, rx, ry, L,R,T,B} em coords
-- DE TELA (x de tela = posx - screen_left), como o desenho.
local function boxes(base)
  local res = {}
  local anim, hbox = q(base + 0x1a), q(base + 0x34)
  if anim < 0x100000 or anim >= 0x400000 or hbox < 0x100000 or hbox >= 0x400000 then
    return res
  end
  local posx, posy, flip = w(base + 0x06), w(base + 0x0a), b(base + 0x12)
  local sl, st = w(0xff8ed4), w(0xff8ed6)
  local px, basey = posx - sl, 239 - posy + st
  local ESP = { { 'EMP', 0x0d, 8, 2 }, { 'V1', 0x08, 0, 2 }, { 'V2', 0x09, 2, 2 },
                { 'V3', 0x0a, 4, 2 }, { 'HIT', 0x0c, 6, 4 } }
  for _, c in ipairs(ESP) do
    local id = b(anim + c[2])
    if id ~= 0 then
      local off = w(hbox + c[3])
      if off >= 0x8000 then off = off - 0x10000 end
      local pp = hbox + off + (id << c[4])
      local vx, vy = s8(b(pp)), s8(b(pp + 1))
      local rx, ry = b(pp + 2), b(pp + 3)
      if c[1] == 'HIT' and b(pp + 5) >= 0x80 then vx = -sb(b(pp + 5)) end
      if flip ~= 0 then vx = -vx end
      local cx, cy = px + vx, basey - vy
      res[#res + 1] = { nome = c[1], id = id, pp = pp, vx = vx, vy = vy, rx = rx, ry = ry,
                        L = cx - rx, R = cx + rx, T = cy - ry, B = cy + ry }
    end
  end
  return res
end

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local btn = in0.fields[BTN]
local right, left = in0.fields['P1 Right'], in0.fields['P1 Left']

-- MAQUINA DE ESTADOS ---------------------------------------------------------
local frame = 0
local X2BASE = 700          -- posx do boneco que apanha
local hold_d = nil          -- distancia ordenada do quadro corrente
local phase, pcount, trial = 'boot', 0, nil
local hits, mmax, mbest, frames_active = 0, -999, nil, 0
local calib, Cconst, sweep_i, sweeps

local function registrar()
  local d_cmd = hold_d or 0
  local s = string.format('%s d=%d Mmax=%s hit=%d ativos=%d', TAG, d_cmd,
      mmax > -900 and tostring(mmax) or '-', hits, frames_active)
  s = s .. string.format(' flip=%d/%d', b(P1B + 0x12), b(P2B + 0x12))
  if mbest then
    s = s .. string.format(' | at=%s id%d vx%d rx%d | vl=%s id%d vx%d rx%d | d_real=%d',
        mbest.a.nome, mbest.a.id, mbest.a.vx, mbest.a.rx, mbest.v.nome, mbest.v.id,
        mbest.v.vx, mbest.v.rx, mbest.d)
  end
  say(s .. '\n')
end

emu.register_frame_done(function()
  frame = frame + 1
  local f = frame
  if f == 1100 or f == 1120 then coin:set_value(1) end
  if f == 1104 or f == 1124 then coin:clear_value() end
  if f == 1160 then s1:set_value(1) end
  if f == 1168 then s1:clear_value() end
  if f == 1240 then s2:set_value(1) end
  if f == 1248 then s2:clear_value() end
  if f == 1250 then
    prog:write_u8(0xff87df, C1); prog:write_u8(0xff8bdf, C2)
  end
  if w(0xff8008) ~= 0x000a then return end
  prog:write_u8(0xff7f06, 0)      -- painel do Boxer desligado: menos ruido
  prog:write_u8(0xff7f37, 0)      -- caixas desligadas (medida e por RAM)

  if phase == 'boot' then
    say(string.format('%s LUTA %d\n', TAG, f)); phase = 'repouso'; pcount = 60
    return
  end

  pcount = pcount - 1
  -- segura a distancia: regravado TODO quadro, inclusive durante o golpe
  if hold_d then
    prog:write_u16(P1B + 0x06, X2BASE - hold_d)
    prog:write_u16(P2B + 0x06, X2BASE)
  end

  if phase == 'repouso' then
    if pcount == 0 then
      if sweep_i then
        trial = 'med'
        local d = Cconst - sweeps[sweep_i]
        hold_d = d
        btn:set_value(1)
        phase, pcount = 'aperta', 4
        say(string.format('%s TRAZ M=%+d d=%d\n', TAG, sweeps[sweep_i], d))
      else
        trial = 'calib'
        hold_d = PADRAO
        btn:set_value(1)
        phase, pcount = 'aperta', 4
        say(string.format('%s CALIB d=%d\n', TAG, PADRAO))
      end
    end
    return
  end

  if phase == 'aperta' then
    if pcount == 0 then btn:clear_value(); phase, pcount = 'golpe', 70 end
    return
  end

  if phase == 'golpe' then
    -- amostra os quadros ativos
    local a, v = boxes(P1B), boxes(P2B)
    local st2 = b(P2B + 0x03)
    if st2 == 0x0e or st2 == 0x14 then hits = hits + 1 end
    for _, A in ipairs(a) do
      if A.nome == 'HIT' then
        for _, V in ipairs(v) do
          if V.nome ~= 'EMP' and V.nome ~= 'HIT' then
            frames_active = frames_active + 1
            -- sobreposicao vertical?
            if A.T <= V.B and V.T <= A.B then
              local M = A.R - V.L
              if M > mmax then
                mmax = M
                mbest = { a = A, v = V, d = w(P2B + 0x06) - w(P1B + 0x06) }
              end
            end
          end
        end
      end
    end
    if pcount == 0 then
      btn:clear_value()
      registrar()
      if trial == 'calib' then
        if mmax > -900 and hits > 0 then
          Cconst = mmax + hold_d
          say(string.format('%s CALIB C=%d (Mmax=%d em d=%d) -> varredura M de +6 a -6\n',
              TAG, Cconst, mmax, hold_d))
          sweeps, sweep_i = {}, 1
          for m = 6, -6, -1 do sweeps[#sweeps + 1] = m end
        elseif mmax > -900 then
          say(string.format('%s CALIB tem quadro ativo mas NAO acertou (Mmax=%d d=%d): ' ..
              'conferir flip/vuln; aborta\n', TAG, mmax, hold_d))
          LOG:close(); manager.machine:exit(); return
        else
          say(TAG .. ' CALIB sem quadro ativo - aumente V37_D0 ou troque o botao\n')
          manager.machine:exit()
        end
      else
        sweep_i = sweep_i + 1
        if sweep_i > #sweeps then
          say(TAG .. ' FIM\n'); LOG:close(); manager.machine:exit()
          return
        end
      end
      hold_d, hits, mmax, mbest, frames_active = nil, 0, -999, nil, 0
      phase, pcount = 'repouso', 90
    end
    return
  end
end)
