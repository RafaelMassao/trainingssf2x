-- V46: PRECISAO DAS CAIXAS ASSADAS EM CENARIO REAL.
--
-- O motor novo trocou PRIMITIVA DE TRACO (linha de 1 azulejo -> faixa de azulejos
-- assados).  A geometria das caixas nao foi tocada, mas isso e justamente o que
-- precisa de prova: o traco tem de cair pixel a pixel na borda da caixa que as
-- TABELAS DO JOGO apontam, sem vazar para fora.  Este cinto fotografa e, no MESMO
-- quadro, despeja no CSV os retangulos calculados com a MESMA formula do
-- tools/v37_boxes.inc (GH_V37_TBL, tipos 0/1/2, clamp 0..383 / 0..223, INSET).
-- A conferencia e feita por tools/v46_prec.py em cima do PNG.
--
-- Cenario: 2P (o dummy so vive no 2P), P1 e P2 batendo de verdade, P2 chutando,
-- pulo e tentativa de agarrão para a branca/preta/amarela aparecerem.
--
-- Envs: V37_CHIP (obrig), V38_TAG, V38_NSHOT (padrao 40), V38_PASSO (padrao 3).
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local TAG = os.getenv('V38_TAG') or 'p46'
local CHIP = os.getenv('V37_CHIP')
local CAM = OUT .. TAG
local NSHOT = tonumber(os.getenv('V38_NSHOT')) or 40
local PASSO = tonumber(os.getenv('V38_PASSO')) or 3
-- V38_LUTA=0: os dois ficam PARADOS.  Serve para medir o ALINHAMENTO PURO do traco,
-- sem o ruido do 1 quadro de atraso entre a foto e a leitura de RAM dos bonecos andando.
local LUTA = tonumber(os.getenv('V38_LUTA')) or 1
os.execute('mkdir -p ' .. CAM)
local LOG = io.open(OUT .. TAG .. '.csv', 'w')
local RLOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) RLOG:write(s); RLOG:flush() end

if not CHIP then say(TAG .. ' SEM CHIP\n'); os.exit(1) end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v); if opcodes then opcodes:write_direct_u16(a, v) end
end
local fh = io.open(CHIP, 'rb'); local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
say(TAG .. ' chip ' .. CHIP .. ' ' .. #raw .. 'B\n')

local function b(a) return prog:read_u8(a) end
local function w(a) return prog:read_u16(a) end
local function q(a) return prog:read_u32(a) end
local function s8(v) return v < 128 and v or v - 256 end
local function sb(v) return v < 0x8000 and v or v - 0x10000 end

local P1B, P2B = 0xff844e, 0xff884e
local YSAV = 0xff7fbc          -- GH_V38_YSAV: 2x16B, +0 tmr, +4 hval +6 vval +8 hrad +A vrad

-- As 5 entradas de ROM (off da tabela em hbox, byte do id no frame, shift, slot, golpe)
local ROMA = {
  { 'HIT', 0x06, 0x0c, 4, 0, 1 },
  { 'V1',  0x00, 0x08, 2, 1, 0 },
  { 'V2',  0x02, 0x09, 2, 1, 0 },
  { 'V3',  0x04, 0x0a, 2, 1, 0 },
  { 'EMP', 0x08, 0x0d, 2, 2, 0 },
}

local function boxes(base)
  local res = {}
  local anim, hbox = q(base + 0x1a), q(base + 0x34)
  if anim < 0x100000 or anim >= 0x400000 or hbox < 0x100000 or hbox >= 0x400000 then
    return res
  end
  local posx, posy, flip = w(base + 0x06), w(base + 0x0a), b(base + 0x12)
  local sl, st = w(0xff8ed4), w(0xff8ed6)
  local px, pe = posx - sl, 239 - posy + st

  for _, e in ipairs(ROMA) do
    local id = b(anim + e[3])
    if id ~= 0 then
      local off = w(hbox + e[2])
      if off >= 0x8000 then off = off - 0x10000 end
      local pp = hbox + off + (id << e[4])
      local vx, vy = s8(b(pp)), s8(b(pp + 1))
      local rx, ry = b(pp + 2), b(pp + 3)
      if e[6] == 1 and b(pp + 5) >= 0x80 then vx = -s8(b(pp + 5)) end
      if flip ~= 0 then vx = -vx end
      local cx, cy = px + vx, pe - vy
      res[#res + 1] = { n = e[1], s = e[5], L = cx - rx, R = cx + rx, T = cy - ry, B = cy + ry }
    end
  end

  -- AGARRAVEL: branca no chao (slot 3), preta no ar (slot 4); guarda do script
  if b(anim + 8) ~= 0 or b(anim + 9) ~= 0 or b(anim + 0x0a) ~= 0 then
    local modo = b(base + 3)
    if modo ~= 0x0e and modo ~= 0x14 and b(base + 0x143) == 0 and
       b(base + 0x1a1) == 0 and b(base + 0x1bf) == 0 then
      local hrad, vrad = w(base + 0x6c), w(base + 0x6e)
      if hrad ~= 0 and vrad ~= 0 then
        local slot = 3 + (b(base + 0x14) ~= 0 and 1 or 0)
        res[#res + 1] = { n = 'GRAB', s = slot, L = px - hrad, R = px + hrad,
                          T = pe - vrad, B = pe }
      end
    end
  end

  -- ALCANCE DO AGARRAO (amarela, slot 5): vivo ou na trava de 30 quadros do .inc
  local hv, vv, hr, vr = w(base + 0x64), w(base + 0x66), w(base + 0x68), w(base + 0x6a)
  local rec = YSAV + 16 * math.floor((base - P1B) / 0x400)
  if hv == 0 and vv == 0 and hr == 0 and vr == 0 then
    if b(rec) ~= 0 then
      hv, vv, hr, vr = w(rec + 4), w(rec + 6), w(rec + 8), w(rec + 10)
    end
  end
  if (hv ~= 0 or vv ~= 0 or hr ~= 0 or vr ~= 0) and hr ~= 0 and vr ~= 0 then
    if flip ~= 0 then hv = -sb(hv) else hv = sb(hv) end
    local cx, cy = px + hv, pe - sb(vv)
    res[#res + 1] = { n = 'THR', s = 5, L = cx - hr, R = cx + hr, T = cy - vr, B = cy + vr }
  end

  -- clamp identico ao .v37_rect
  local out = {}
  for _, r in ipairs(res) do
    if not (r.R < 0 or r.B < 0 or r.L > 383 or r.T > 223) then
      r.L = math.max(r.L, 0); r.R = math.min(r.R, 383)
      r.T = math.max(r.T, 0); r.B = math.min(r.B, 223)
      if r.R >= r.L and r.B >= r.T then out[#out + 1] = r end
    end
  end
  return out
end

local ports = manager.machine.ioport.ports
local function campo(nome)
  for _, p in pairs(ports) do if p.fields[nome] then return p.fields[nome] end end
  error('campo inexistente: ' .. nome)
end
local F2 = ports[':IN2'].fields
local scr = manager.machine.screens[':screen']
local HUD_ON, HIT_ON, MENU_OPEN, STATE = 0xff7f06, 0xff7f37, 0xff7f07, 0xff8008
local P1S, P1J, P1U, P1R, P1L = campo('P1 Button 3'), campo('P1 Button 1'),
                                campo('P1 Up'), campo('P1 Right'), campo('P1 Left')
local P2S, P2K, P2U, P2D = campo('P2 Button 3'), campo('P2 Button 6'),
                           campo('P2 Up'), campo('P2 Down')
local P2R, P2L = campo('P2 Right'), campo('P2 Left')

local frame, n, shot = 0, 0, 0
emu.register_frame_done(function()
  frame = frame + 1
  if frame == 1100 then F2['Coin 1']:set_value(1) end
  if frame == 1104 then F2['Coin 1']:clear_value() end
  if frame == 1120 then F2['Coin 1']:set_value(1) end
  if frame == 1124 then F2['Coin 1']:clear_value() end
  if frame == 1240 then F2['2 Players Start']:set_value(1) end
  if frame == 1248 then F2['2 Players Start']:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 1) end
  if w(STATE) == 0x0a and n == 0 then
    n = 1
    prog:write_u8(HUD_ON, 1); prog:write_u8(HIT_ON, 1)
    say(TAG .. ' LUTA ' .. frame .. '\n')
  end
  if n == 0 then return end
  n = n + 1
  prog:write_u8(HUD_ON, 1); prog:write_u8(HIT_ON, 1)

  -- LUTA DE VERDADE: os dois batem, andam, pulam e tentam agarrão
  if LUTA == 0 then
    if n > 60 and n % PASSO == 0 and shot < NSHOT then
      scr:snapshot(string.format('%s/p%03d.png', CAM, shot))
      for _, base in ipairs({ P1B, P2B }) do
        for _, r in ipairs(boxes(base)) do
          LOG:write(string.format('%d,%d,%s,%d,%d,%d,%d,%d\n', shot,
            base == P1B and 1 or 2, r.n, r.s, r.L, r.R, r.T, r.B))
        end
      end
      LOG:flush(); shot = shot + 1
      if shot >= NSHOT then
        say(TAG .. ' FIM shots=' .. shot .. ' n=' .. n .. '\n')
        LOG:close(); RLOG:close(); manager.machine:exit()
      end
    end
    return
  end
  if n % 24 == 0 then P1S:set_value(1) end
  if n % 24 == 4 then P1S:clear_value() end
  if n % 31 == 10 then P2S:set_value(1) end
  if n % 31 == 14 then P2S:clear_value() end
  if n % 53 == 20 then P2K:set_value(1) end
  if n % 53 == 24 then P2K:clear_value() end
  if n % 40 == 6 then P1J:set_value(1) end
  if n % 40 == 10 then P1J:clear_value() end
  if n % 97 == 30 then P1U:set_value(1) end
  if n % 97 == 38 then P1U:clear_value() end
  if n % 71 == 12 then P2U:set_value(1) end
  if n % 71 == 20 then P2U:clear_value() end
  -- aproximar para o agarrão acontecer
  if n % 100 < 55 then P1R:set_value(1) else P1R:clear_value() end
  if n % 100 >= 60 and n % 100 < 90 then P2L:set_value(1) else P2L:clear_value() end
  if n % 100 == 70 then P2D:set_value(1) end
  if n % 100 == 80 then P2D:clear_value() end
  if n % 100 == 92 then P1S:set_value(1) end
  if n % 100 == 96 then P1S:clear_value() end

  if n > 60 and n % PASSO == 0 and shot < NSHOT then
    scr:snapshot(string.format('%s/p%03d.png', CAM, shot))
    for _, base in ipairs({ P1B, P2B }) do
      for _, r in ipairs(boxes(base)) do
        LOG:write(string.format('%d,%d,%s,%d,%d,%d,%d,%d\n', shot,
          base == P1B and 1 or 2, r.n, r.s, r.L, r.R, r.T, r.B))
      end
    end
    LOG:flush()
    if shot % 10 == 0 then
      say(TAG .. ' p' .. shot .. ' n=' .. n .. ' PLOW=' .. w(0xff7fb8) ..
          ' estado=' .. string.format('%04x', w(STATE)) .. '\n')
    end
    shot = shot + 1
  end
  if shot >= NSHOT then
    say(TAG .. ' FIM shots=' .. shot .. ' n=' .. n .. '\n')
    LOG:close(); RLOG:close(); manager.machine:exit()
  end
end)
say(TAG .. ' inicio\n')
