-- Sonda V37: visualizador de caixas (empurrao + golpe).
-- Modelo: mesma receita validada da sonda P102 (V35): chip carregado por Lua,
-- inputs fisicos para chegar na luta, poke dos personagens para Boxer/Boxer,
-- depois nada de input alem de um soco para fazer aparecer a hitbox.
local CHIP = os.getenv('V37_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local TAG = os.getenv('V37_TAG') or 'v37'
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
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
say(string.format('V37 chip carregado (%d B) hook=%04X gate=%04X\n', #raw,
    prog:read_u16(0x382794), prog:read_u16(0x383fd2)))

local function b(a) return prog:read_u8(a) end
local function w(a) return prog:read_u16(a) end
local function q(a) return prog:read_u32(a) end
local function s8(v) return v < 128 and v or v - 256 end

local OBJ_FIRST, OBJ_END = 0x708000, 0x710000
local HIT_ON = 0xff7f37
local function sw(a) local v = prog:read_u16(a); return v < 0x8000 and v or v - 0x10000 end

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local b1 = in0.fields['P1 Button 1']
local right = in0.fields['P1 Right']

-- replica da formula do v37_boxes.inc
local function replica(base)
  local res = {}
  local anim, hbox = q(base + 0x1a), q(base + 0x34)
  if anim < 0x100000 or anim >= 0x400000 or hbox < 0x100000 or hbox >= 0x400000 then
    return res, anim, hbox
  end
  local posx, posy, flip = w(base + 0x06), w(base + 0x0a), b(base + 0x12)
  local sl, st = w(0xff8ed4), w(0xff8ed6)
  local px = posx - sl
  local basey = 239 - posy + st
  for _, c in ipairs({ { nome = 'EMP', idoff = 0x0d, toff = 8, sh = 2, hit = false },
                       { nome = 'HIT', idoff = 0x0c, toff = 6, sh = 4, hit = true } }) do
    local id = b(anim + c.idoff)
    if id ~= 0 then
      local off = w(hbox + c.toff)
      if off >= 0x8000 then off = off - 0x10000 end
      local pp = hbox + off + (id << c.sh)
      local vx, vy = s8(b(pp)), s8(b(pp + 1))
      local rx, ry = b(pp + 2), b(pp + 3)
      if c.hit and b(pp + 5) >= 0x80 then vx = -(b(pp + 5)) end
      if flip ~= 0 then vx = -vx end
      local cx, cy = px + vx, basey - vy
      res[#res + 1] = { nome = c.nome, id = id, pp = pp, vx = vx, vy = vy, rx = rx, ry = ry,
                       L = cx - rx, R = cx + rx, T = cy - ry, B = cy + ry }
    end
  end
  return res, anim, hbox
end

-- conta os tracos nossos (tile 0xF273/0xF2A8) a partir do indice ini
local function tracos(ini)
  local h, v, amostra = 0, 0, {}
  for i = 0, 1023 do
    local a = OBJ_FIRST + i * 8
    local w0, w1, w2, w3 = prog:read_u16(a), prog:read_u16(a + 2), prog:read_u16(a + 4), prog:read_u16(a + 6)
    if w2 == 0xf273 or w2 == 0xf2a8 then
      if w2 == 0xf273 then h = h + 1 else v = v + 1 end
      if #amostra < 40 then
        amostra[#amostra + 1] = string.format('r%d x%d y%d t%04X a%04X',
          i, (w0 % 0x200) - 64, (w1 % 0x200) - 16, w2, w3)
      end
    end
  end
  return h, v, amostra
end

-- reconstroi retangulos a partir dos tracos: agrupa por y (horizontais) e x (verticais)
local function Agrupa(ini)
  local porY, porX = {}, {}
  for i = 0, 1023 do
    local a = OBJ_FIRST + i * 8
    local w0, w1, w2, w3 = prog:read_u16(a), prog:read_u16(a + 2), prog:read_u16(a + 4), prog:read_u16(a + 6)
    local x, y = (w0 % 0x200) - 64, (w1 % 0x200) - 16
    -- separa por ATTR: os MESMOS azulejos 0xF273/0xF2A8 desenharam a linha fina
    -- do painel/HUD (attr 0x0009, V34/V35) e as caixas (0x0015 branco,
    -- 0x0000 vermelho).  Sem isso o traco do HUD entra na conta como "coluna
    -- fantasma" e a prova fica suja.
    if w2 == 0xf273 then
      local k = y * 0x10000 + w3
      porY[k] = porY[k] or {}
      table.insert(porY[k], x)
    elseif w2 == 0xf2a8 then
      local k = x * 0x10000 + w3
      porX[k] = porX[k] or {}
      table.insert(porX[k], y)
    end
  end
  local function faixa(t)
    local lo, hi = math.huge, -math.huge
    for _, v in pairs(t) do lo = math.min(lo, v); hi = math.max(hi, v) end
    return lo, hi
  end
  local s = {}
  for k, l in pairs(porY) do
    local lo, hi = faixa(l)
    s[#s + 1] = string.format('H y=%d x=%d..%d n=%d a=%04X', math.floor(k / 0x10000), lo, hi, #l, k % 0x10000)
  end
  for k, l in pairs(porX) do
    local lo, hi = faixa(l)
    s[#s + 1] = string.format('V x=%d y=%d..%d n=%d a=%04X', math.floor(k / 0x10000), lo, hi, #l, k % 0x10000)
  end
  table.sort(s)
  return s
end

local function diag(nm)
  local rec, ini, cut, mok = b(0x7f21 + 0xff0000), b(0xff7f22), b(0xff7f23), b(0xff7f2c)
  say(string.format('V37 %s: rec=%d ini=%d cut=%d mir_ok=%d mir(L=%d R=%d T=%d B=%d) hit=%d open=%d tab=%d estado=%04X sl=%d st=%d\n',
      nm, rec, ini, cut, mok, sw(0xff7f24), sw(0xff7f26), sw(0xff7f28), sw(0xff7f2a),
      b(HIT_ON), b(0xff7f11), b(0xff7f12), w(0xff8008), w(0xff8ed4), w(0xff8ed6)))
  for _, c in ipairs({ { nm = 'P1', base = 0xff844e, ch = 0xff87df }, { nm = 'P2', base = 0xff884e, ch = 0xff8bdf } }) do
    local r, anim, hbox = replica(c.base)
    say(string.format('   %s char=%d pos=(%d,%d) flip=%d anim=%06X hbox=%06X\n',
        c.nm, b(c.ch), w(c.base + 6), w(c.base + 0x0a), b(c.base + 0x12), anim, hbox))
    for _, e in ipairs(r) do
      say(string.format('     %s id=%d p=%06X vx=%d vy=%d rx=%d ry=%d -> L=%d R=%d T=%d B=%d\n',
          e.nome, e.id, e.pp, e.vx, e.vy, e.rx, e.ry, e.L, e.R, e.T, e.B))
    end
  end
  local h, v, am = tracos(ini)
  say(string.format('   tracos[%d..800): H=%d V=%d\n', ini, h, v))
  for _, l in ipairs(Agrupa(ini)) do say('     ' .. l .. '\n') end
  for i = 1, math.min(#am, 20) do say('     ' .. am[i] .. '\n') end
  -- Lista EXATA de cada azulejo nosso (por attr), na coordenada de TELA que ele
  -- pinta.  Serve para o teste de canto: o traco horizontal tem de TERMINAR na
  -- coluna vertical, sem prever nada e sem depender do PNG (que atrasa 1 quadro
  -- em relacao a RAM quando a caixa esta andando).
  --   H: x = borda esquerda do azulejo, linha pintada = obj_y-1 = (y+16)-1 = y+15
  --   V: x = coluna pintada,            linhas = [y, y+15]
  local porA = {}
  local imin, imax = -1, -1
  for i = 0, 1023 do
    local a = OBJ_FIRST + i * 8
    local w0, w1, w2, w3 = prog:read_u16(a), prog:read_u16(a + 2), prog:read_u16(a + 4), prog:read_u16(a + 6)
    if w2 == 0xf273 or w2 == 0xf2a8 then
      if imin < 0 then imin = i end
      imax = i
      local t = porA[w3]
      if not t then t = { H = {}, V = {} }; porA[w3] = t end
      local x, y = (w0 % 0x200) - 64, (w1 % 0x200) - 16
      if w2 == 0xf273 then table.insert(t.H, x .. ',' .. (y + 15))
      else table.insert(t.V, x .. ',' .. y) end
    end
  end
  for at, t in pairs(porA) do
    say(string.format('   TILES a=%04X H[%d]: %s\n', at, #t.H, table.concat(t.H, ' ')))
    say(string.format('   TILES a=%04X V[%d]: %s\n', at, #t.V, table.concat(t.V, ' ')))
  end
  say(string.format('   REGS tracos: %d..%d  PREV=%d  (capacidade ate OBJ_END = reg 800)\n',
      imin, imax, b(0xff7f19)))
end

local function foto(nm) manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. nm .. '.png'); say('   SHOT ' .. nm .. '\n') end
-- onde a escrita realmente caiu: palavras brutas a partir de ini + varredura ampla
local function raw(nm, ini)
  local s = {}
  for i = ini - 2, ini + 14 do
    local a = OBJ_FIRST + i * 8
    s[#s + 1] = string.format('r%d:%04X %04X %04X %04X', i, prog:read_u16(a),
        prog:read_u16(a + 2), prog:read_u16(a + 4), prog:read_u16(a + 6))
  end
  say('   RAW ' .. nm .. ' A: ' .. table.concat(s, ' | ') .. '\n')
  local achados = {}
  for a = 0x700000, 0x70C000, 8 do
    local t = prog:read_u16(a + 4)
    if t == 0xF273 or t == 0xF2A8 then
      if prog:read_u16(a) >= 0xE000 then
        achados[#achados + 1] = string.format('%06X t%04X x%04X y%04X a%04X',
            a, t, prog:read_u16(a) % 0x200, prog:read_u16(a + 2) % 0x200, prog:read_u16(a + 6))
      end
    end
    if #achados > 90 then break end
  end
  say('   VARREDURA 0x700000-0x70C000 tracos (n=' .. #achados .. '): ' .. table.concat(achados, '  ') .. '\n')
end

local C1 = tonumber(os.getenv('V37_C1')) or 10
local C2 = tonumber(os.getenv('V37_C2')) or 10
local HUD = tonumber(os.getenv('V37_HUD')) or 1
local frame, tfight, rel, dir = 0, nil, {}, nil
local function pulse(k, n) k:set_value(1); rel[#rel + 1] = { k = k, at = frame + (n or 4) } end
emu.register_frame_done(function()
  frame = frame + 1
  for i = #rel, 1, -1 do if frame >= rel[i].at then rel[i].k:clear_value(); table.remove(rel, i) end end
  if frame == 1100 then coin:set_value(1) end
  if frame == 1104 then coin:clear_value() end
  if frame == 1120 then coin:set_value(1) end
  if frame == 1124 then coin:clear_value() end
  if frame == 1160 then s1:set_value(1) end
  if frame == 1168 then s1:clear_value() end
  if frame == 1240 then s2:set_value(1) end
  if frame == 1248 then s2:clear_value() end
  if frame == 1250 then
    prog:write_u8(0xff87df, C1); prog:write_u8(0xff8bdf, C2)
    say(string.format('V37 chars %d/%d\n', C1, C2))
  end
  if w(0xff8008) == 0x0a and not tfight then
    tfight = frame
    prog:write_u8(0xff7f04, 0)  -- stun normal
    prog:write_u8(0xff7f06, HUD)  -- painel do Boxer ligado/desligado
    say(string.format('V37 chars=%d/%d HUD=%d\n', C1, C2, HUD))
    prog:write_u8(0xff7f35, 0)
    prog:write_u8(HIT_ON, 0)
    say(string.format('V37 LUTA %d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  if t == 120 then diag('off'); foto('off') end
  if t == 130 then prog:write_u8(HIT_ON, 1) end
  if t == 140 then diag('liga-stand'); foto('stand') end
  if t == 148 then
    local f = io.open(OUT .. TAG .. '_pal.txt', 'w')
    for a = 0, 0x1fff do f:write(string.format('%04X ', prog:read_u16(0x900000 + a * 2))) end
    f:write('\n'); f:close(); say('   paleta despejada\n')
  end
  if t == 150 then prog:write_u8(0xff7f3d, 1) end
  if t == 158 then foto('esc'); prog:write_u8(0xff7f3d, 0) end
  if t == 200 then diag('stand2') end
  if t == 300 then diag('colado'); foto('colado') end
  if t == 200 then dir = 1 end
  if dir == 1 and t >= 200 and t <= 320 then
    local d = w(0xff8854) - w(0xff8454)
    if math.abs(d) > 46 then right:set_value(1) else right:clear_value(); dir = nil; say('   COLADO ' .. t .. ' d=' .. d .. '\n') end
  end
  if t == 340 then pulse(b1, 4); say('   SOC0 forte P1\n') end
  if t == 348 then diag('soco1'); foto('soco1') end
  if t == 354 then diag('soco2'); foto('soco2') end
  if t == 362 then diag('soco3'); foto('soco3') end
  if t == 372 then diag('soco4'); foto('soco4') end
  if t == 340 then diag('depois'); foto('depois') end
  if t == 400 then say('V37 FIM\n'); LOG:close(); manager.machine:exit() end
  if frame > 20000 then say('V37 TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say('V37 inicio\n')
