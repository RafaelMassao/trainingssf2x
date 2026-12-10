-- mame_v51_play.lua -- MODO DE RODAR O JOGO AQUI NO SANDBOX (inspirado no
-- v18i_loader.lua do kit do Massao, que so instala a ROM10 em 0x380000 e nao
-- aperta botao nenhum).  Este faz tres coisas:
--   1) instala o chip da ROM10 (mesmo truque do loader dele: poke em program
--      e no cache de opcodes, sem mexer em ROM3/ROM4);
--   2) leva o jogo ate a LUTA sozinho (fichas + start, igual a sonda), liga
--      HUD/HITBOX e reafirma as flags (o jogo limpa a RAM na abertura do round);
--   3) le um "controle remoto" de /tmp/ssf2x.key para que eu consiga apertar
--      botao durante a captura (um comando por linha; a cada quadro consumimos
--      a fila).  Isso permite validar cenario real: golpe saindo, hitbox
--      vermelha, knockdown, reversao, fim de round.
-- Env: V51_CHIP (chip a instalar), V51_HUD/V51_HIT (1/0), V51_AUTO (1 = boot
-- automatico ate a luta; 0 = deixa o usuario jogar), V51_CHAR (padrao 10).
local CHIP = os.getenv('V51_CHIP') or '/tmp/chip_v49a.bin'
local HUD  = tonumber(os.getenv('V51_HUD') or '1')
local HIT  = tonumber(os.getenv('V51_HIT') or '1')
local AUTO = tonumber(os.getenv('V51_AUTO') or '1')
local CH   = tonumber(os.getenv('V51_CHAR') or '10')
local KEY  = '/tmp/ssf2x.key'
local STAT = '/tmp/ssf2x.state'

local cpu = assert(manager.machine.devices[':maincpu'])
local prog, opcodes = cpu.spaces['program'], cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end
end
local fh = io.open(CHIP, 'rb')
assert(fh, 'sem chip: ' .. CHIP)
local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
print('V51_PLAY chip=' .. CHIP .. ' ' .. #raw .. 'B  hook782a0=' ..
      string.format('%04x', prog:read_direct_u16(0x782a0)))

local ports = manager.machine.ioport.ports
local in0, in1, in2 = ports[':IN0'], ports[':IN1'], ports[':IN2']
-- nomes reais dos campos (mediidos em 05/12): IN0 = P1/P2 direcionais + Button
-- 1..3; IN1 = P1 Button 4..6 e P2 Button 4/5; IN2 = P2 Button 6, starts, fichas.
local F = {}
local function fld(port, nome)
  local f = port and port.fields[nome]
  if f then F[nome] = f end
  return f
end
for _, n in ipairs({ 'P1 Up','P1 Down','P1 Left','P1 Right','P1 Button 1',
                    'P1 Button 2','P1 Button 3' }) do fld(in0, n) end
for _, n in ipairs({ 'P1 Button 4','P1 Button 5','P1 Button 6' }) do fld(in1, n) end
for _, n in ipairs({ 'P2 Up','P2 Down','P2 Left','P2 Right','P2 Button 1',
                    'P2 Button 2','P2 Button 3' }) do fld(in0, n) end
for _, n in ipairs({ 'P2 Button 4','P2 Button 5' }) do fld(in1, n) end
for _, n in ipairs({ 'P2 Button 6','Coin 1','1 Player Start','2 Players Start',
                    'Service Mode' }) do fld(in2, n) end

-- apelidos de comando -> lista de campos
local MAP = {
  fraca = {'P1 Button 1'}, media = {'P1 Button 2'}, forte = {'P1 Button 3'},
  jk    = {'P1 Button 4'}, mk = {'P1 Button 5'}, hk = {'P1 Button 6'},
  cfraca = {'P1 Button 4'}, cmedia = {'P1 Button 5'}, cforte = {'P1 Button 6'},
  frente = {'P1 Right'}, tras = {'P1 Left'}, cima = {'P1 Up'}, baixo = {'P1 Down'},
  p2fraca = {'P2 Button 1'}, p2media = {'P2 Button 2'}, p2forte = {'P2 Button 3'},
  p2jk = {'P2 Button 4'}, p2mk = {'P2 Button 5'}, p2hk = {'P2 Button 6'},
  p2frente = {'P2 Left'}, p2tras = {'P2 Right'}, p2cima = {'P2 Up'}, p2baixo = {'P2 Down'},
  -- V63: apelidos. A sonda de imagem gravou duas fotos IDENTICAS porque o
  -- operador usou 'soco', nome que nao existia no MAP: a fila era consumida sem
  -- apertar botao nenhum e o cenario de golpe nunca aconteceu (caixa nenhuma na
  -- tela, medida sem o caso real). Agora soco/chute existem e viram medium.
  soco = {'P1 Button 2'}, chute = {'P1 Button 5'},
  socof = {'P1 Button 1'}, socoforte = {'P1 Button 3'},
  chute_fraca = {'P1 Button 4'}, chute_forte = {'P1 Button 6'},
  p2soco = {'P2 Button 2'}, p2chute = {'P2 Button 5'},
  p2socoforte = {'P2 Button 3'}, p2chuteforte = {'P2 Button 6'},
  coin = {'Coin 1'}, start = {'1 Player Start'}, start2 = {'2 Players Start'},
}
local HELD = {}          -- campo -> quadros restantes pressionado
local function press(nome, q)
  local f = F[nome]
  if f then HELD[f] = q or 6 end
end

local HUD_ON, HIT_ON = 0xff7f06, 0xff7f37

------------------------------------------------------------------------------
-- PROTOTIPO SC2 (V51): pinta o painel na camada de tiles 16x16 em vez de
-- registros de objeto.  Escrever com prog:write_u16 (NAO write_direct) cai no
-- handler cps1_gfxram_w, que atualiza o tilemap de verdade -- da para provar
-- geometria, paleta e prioridade antes de gastar um byte de ROM10.
-- Formulas conferidas em cps2.cpp (tools/v51_sim.py) e no dump v51dmp_d0:
--   idx = (row & 0x0f) + ((col & 0x3f) << 4) + ((row & 0x30) << 6) celulas,
--   celula = 4 bytes [code, attr] em 0x904000, paleta SC2 = (attr & 0x1f) + 0x40,
--   group = (attr & 0x0180) >> 7 (2 = na frente dos objetos).
------------------------------------------------------------------------------
local VR, SC2 = 0x900000, 0x904000
local function sc2_idx(col, row)
  return (row % 16) + ((col % 64) * 16) + (((row // 16) % 4) * 1024)
end
local function sc2_put(col, row, code, attr)
  local o = SC2 + sc2_idx(col, row) * 4
  prog:write_u16(o, code); prog:write_u16(o + 2, attr)
end
local function pal_copy(src, dst)
  for i = 0, 15 do
    prog:write_u16(VR + dst * 32 + i * 2, prog:read_u16(VR + src * 32 + i * 2))
  end
end
local CODE_BODY = 0x1C0B5 - 0x10000      -- xadrez do underlay
local CODE_VAL  = 0x1C085 - 0x10000      -- cadeia 2 4 6 8 10 12
local CODE_LAB  = 0x1C06B - 0x10000      -- cadeia de etiqueta (2 chars/tile)
local function sc2_spike()
  for _, l in ipairs({ 0, 9, 0x0c, 0x0e, 0x1a }) do pal_copy(l, l + 0x40) end
  for col = 0, 23 do
    for row = 2, 5 do sc2_put(col, row, CODE_BODY, 0x0009) end
  end
  for i = 0, 5 do sc2_put(10 + i, 3, CODE_VAL + i, 0x0009) end
  for i = 0, 4 do sc2_put(2 + i, 4, CODE_LAB + i, 0x0009) end
  for col = 0, 23 do sc2_put(col, 6, CODE_BODY, 0x0109) end   -- grupo 2 = na frente?
  print('V51_PLAY SC2 spike: 4x24 xadrez + 6 digitos + 5 etiquetas, linhas 0/9/C/E/1A copiadas')
end
local function sc2_clear()
  for col = 0, 23 do
    for row = 2, 6 do sc2_put(col, row, 0x2000, 0) end
  end
  print('V51_PLAY SC2 limpo (filler 0x2000 de volta)')
end
local function sc2_probe()
  local codes, attrs = {}, {}
  for col = 0, 23 do
    for row = 0, 13 do
      local o = SC2 + sc2_idx(col, row) * 4
      local c, a = prog:read_u16(o), prog:read_u16(o + 2)
      codes[c] = (codes[c] or 0) + 1; attrs[a] = (attrs[a] or 0) + 1
    end
  end
  local s, t = {}, {}
  for c, n in pairs(codes) do s[#s + 1] = string.format('%04x:%d', c, n) end
  for a, n in pairs(attrs) do t[#t + 1] = string.format('%02x:%d', a, n) end
  print('V51_PLAY SC2 codes ' .. table.concat(s, ' '):sub(1, 300))
  print('V51_PLAY SC2 attrs ' .. table.concat(t, ' '):sub(1, 200))
  for _, l in ipairs({ 0, 9, 0x0c, 0x0e, 0x1a, 0x40, 0x49, 0x4c, 0x4e, 0x5a }) do
    local w = {}
    for i = 0, 3 do w[#w + 1] = string.format('%04x', prog:read_u16(VR + l * 32 + i * 2)) end
    print(string.format('V51_PLAY pal %3d = %s', l, table.concat(w, ' ')))
  end
end

local frame, tfight = 0, nil
-- O spike anterior pintou 96 celulas e NADA apareceu na foto.  Antes de culpar
-- a escrita, medir: (a) o que os registradores CPS-A/CPS-B dizem (base de cada
-- camada, layer control, prioridade) e (b) QUAIS codigos a SC2 consegue ver --
-- cps1_v.cpp faz code = gfxrom_bank_mapper(GFXTYPE_SCROLL2, code<<1) e devolve
-- -1 (azulejo VAZIO) para codigo fora da faixa do banco.  A varredura abaixo
-- pinta codigos diferentes: o que aparecer prova escrita + camada viva; o que
-- ficar invisivel e codigo fora de alcance.
local function regs_dump()
  local s = {}
  for a = 0x804100, 0x80413e, 2 do
    s[#s + 1] = string.format('A%02x=%04x', a - 0x804100, prog:read_u16(a))
  end
  print('V51_PLAY regsA ' .. table.concat(s, ' '))
  s = {}
  for a = 0x804140, 0x80417e, 2 do
    s[#s + 1] = string.format('B%02x=%04x', a - 0x804140, prog:read_u16(a))
  end
  print('V51_PLAY regsB ' .. table.concat(s, ' '))
  -- cps1_v.cpp: as camadas 8x8/16x16 so desenham se (layercontrol & mask[i]) e
  -- BIT(videocontrol,2/3).  O jogo poe 0x12CE (mascara 0x0E = bits 1,2,3): se a
  -- camada dos 16x16 for o bit 0, ela esta DESLIGADA -- eis por que nada saiu.
  print(string.format('V51_PLAY lc=%04x vc=%04x baseA=%04x baseB=%04x baseC=%04x',
    prog:read_u16(0x804166), prog:read_u16(0x804122), prog:read_u16(0x804100),
    prog:read_u16(0x804104), prog:read_u16(0x804108)))
  print(string.format('V51_PLAY pri=%04x objbase=%04x bankswap=%04x',
    prog:read_u16(0x400004), prog:read_u16(0x400000), prog:read_u16(0x8040e0)))
end
local LC = nil   -- se definido, reafirmado todo quadro no registro 0x804166
local SWEEP = { 0x0001, 0x0010, 0x0020, 0x0040, 0x0060, 0x0080, 0x00a0, 0x00c0,
                0x00e0, 0x0100, 0x1000, 0x2000, 0x3000, 0x4000, 0x5000, 0x6000,
                0x7000, 0x8000, 0x9000, 0xa000, 0xb000, 0xc000, 0xc085, 0xc0b5,
                0xd000, 0xe000, 0xf000, 0xf270, 0xff00, 0xfffe }
local function sc2_sweep()
  for _, l in ipairs({ 0, 9, 0x0c, 0x0e, 0x1a }) do pal_copy(l, l + 0x40) end
  for i, c in ipairs(SWEEP) do
    local col = (i - 1) % 12
    local row = 2 + math.floor((i - 1) / 12)
    sc2_put(col, row, c, 0x0009)              -- linha 9  -> paleta SC2 0x49
    sc2_put(12 + col, row, c, 0x0000)         -- linha 0  -> paleta SC2 0x40
  end
  for i, c in ipairs(SWEEP) do
    local col = (i - 1) % 24
    sc2_put(col, 5, c, 0x0109)                -- grupo 2: na frente dos objetos?
    sc2_put(col, 6, c, 0x001a)                -- linha 1a -> paleta SC2 0x5a
  end
  print('V51_PLAY SC2 sweep: 30 codigos x 4 variantes de attr')
end

------------------------------------------------------------------------------
-- SC3 (32x32) e a tabela de scroll por linha.  Formulas conferidas em
-- /tmp/cps1_v.cpp (master 0.264):
--   m_bg_tilemap[2] = 32x32, 64 col x 64 linhas, base = reg 0x9080 -> CPU
--   0x908000 (cps1_base multiplica o registrador por 256 e alinha em 0x4000),
--   idx = (row & 0x07) + ((col & 0x3f) << 3) + ((row & 0x38) << 6),
--   code = palavra & 0x3fff -> gfxrom_bank_mapper(GFXTYPE_SCROLL3, code),
--   paleta = (attr & 0x1f) + 0x60, flip = (attr & 0x60) >> 5,
--   grupo  = (attr & 0x180) >> 7.
--   SC2 (tilemap[1], 16x16) aceita SCROLL POR LINHA quando BIT(videocontrol,0):
--   scrollx(row) = m_scrollx[1] + m_other[(i + otheroffs) & 0x3ff], com
--   m_other na base 0x9100 -> CPU 0x910000.  Isso e o que permite fixar as
--   linhas do painel enquanto o resto da camada continua com a camera.
-- O ponto que derrubou o spike anterior: escrever em frame_done pode ser mais
-- tarde que o jogo reconstruir a camada -> nada aparece.  persist() mede isso.
------------------------------------------------------------------------------
local SC3, OTH = 0x908000, 0x910000
local function sc3_idx(col, row)
  return (row % 8) + ((col % 64) * 8) + (((row // 8) % 8) * 512)
end
local function sc3_put(col, row, code, attr)
  local o = SC3 + sc3_idx(col, row) * 4
  prog:write_u16(o, code); prog:write_u16(o + 2, attr)
  return o
end
local function sc3_get(col, row)
  local o = SC3 + sc3_idx(col, row) * 4
  return prog:read_u16(o), prog:read_u16(o + 2)
end
local function sc3_census()
  local codes, attrs = {}, {}
  for col = 0, 31 do
    for row = 0, 7 do
      local c, a = sc3_get(col, row)
      codes[c] = (codes[c] or 0) + 1; attrs[a] = (attrs[a] or 0) + 1
    end
  end
  local s, t = {}, {}
  for c, n in pairs(codes) do s[#s + 1] = string.format('%04x:%d', c, n) end
  for a, n in pairs(attrs) do t[#t + 1] = string.format('%02x:%d', a, n) end
  table.sort(s); table.sort(t)
  print('V51_PLAY SC3 codes ' .. table.concat(s, ' '):sub(1, 400))
  print('V51_PLAY SC3 attrs ' .. table.concat(t, ' '):sub(1, 200))
end
local function rowtbl()
  local nz, first, last, s = 0, nil, nil, {}
  for i = 0, 0x3ff do
    local v = prog:read_u16(OTH + i * 2)
    if v ~= 0 then nz = nz + 1; first = first or i; last = i end
    if i < 24 then s[#s + 1] = string.format('%04x', v) end
  end
  print(string.format('V51_PLAY rowtbl nz=%d first=%s last=%s [0..23]=%s',
    nz, tostring(first), tostring(last), table.concat(s, ' ')))
end
-- persistencia: pinta uma celula e relê nos proximos quadros.  Se o valor
-- sumir, o jogo reescreve a camada no quadro seguinte (e por isso o spike da
-- Lua nunca apareceu); se ficar, a celula e nossa e so falta a camada acender.
local PEND = {}
local function persist(tag, addr, val)
  prog:write_u16(addr, val)
  PEND[#PEND + 1] = { tag, addr, val, 0 }
  print(string.format('V51_PLAY persist %s pinta %06x=%04x', tag, addr, val))
end
local function persist_tick()
  if #PEND == 0 then return end
  local kept = {}
  for _, e in ipairs(PEND) do
    e[4] = e[4] + 1
    local v = prog:read_u16(e[2])
    print(string.format('V51_PLAY persist %s %06x q+%d agora=%04x %s',
      e[1], e[2], e[4], v, v == e[3] and 'VIVO' or 'PISADO'))
    if e[4] < 4 then kept[#kept + 1] = e end
  end
  PEND = kept
end


-- SC2 com tiles REAIS do atlas.  Para CPS-2 no 0.264:
--   gfxrom_bank_mapper e identidade (bank_sizes do CPS_B_21_DEF sao todos 0,
--   entao base=0 e a mascara fica 0xffffffff -> code passa igual);
--   m_bg_tilemap[1] usa gfx(2) = cps1_layout16x16, total_bytes = 4*16*16 = 1024
--   -> o tile esta em regiao[code*1024];
--   os objetos usam 128 bytes por tile de 16x16 (gfx_bake.bake_tiles escreve em
--   dec[code*128]) -> regiao[code_obj*128];
--   igualando: code_sc2 = code_obj / 8  (so os codigos multiplos de 8 do atlas
--   caem exatamente num tile SC2; os demais compartilham).
-- Tambem zera os registradores de scroll da camada (0x804110 / 0x804112 =
-- CPS1_SCROLL2_SCROLLX/Y, cps1_v.cpp:2035) para ver se o painel fica parado.
local function sc2_atlas()
  prog:write_u16(0x804110, 0)   -- scroll2 X
  prog:write_u16(0x804112, 0)   -- scroll2 Y
  prog:write_u16(0x910000, 0)
  for i = 0, 0x3ff do prog:write_u16(0x910000 + i * 2, 0) end
  local base = 0xC088 // 8                  -- digito do atlas (multiplo de 8)
  for col = 0, 23 do sc2_put(col, 4, 0xC0B5 // 8, 0x0009) end       -- corpo
  for i = 0, 7 do sc2_put(2 + i, 3, base + i, 0x0009) end           -- digitos
  for i = 0, 7 do sc2_put(2 + i, 5, 0xC06B // 8 + i, 0x0009) end    -- etiquetas
  print(string.format('V51_PLAY SC2 atlas: corpo %04x digitos %04x..%04x etiquetas %04x scroll2=0 rowscroll=0',
    0xC0B5 // 8, base, base + 7, 0xC06B // 8))
end


-- V53 teste definitivo da camada 16x16.  Dois erros do spike V51 corrigidos:
--  (1) PALETA: a fonte he CPS1_PALETTE_BASE (reg 0x0a em CPS-A -> 0x80410A),
--      valor 0x9140 -> regiao CPU 0x914000, linha L em 0x914000 + L*32, e o
--      rebuild so acontece quando escrevem no propriissimo registrador base
--      (cps1_cps_a_w: offset==CPS1_PALETTE_BASE -> cps1_build_palette).  O
--      spike anterior copiava de 0x900000, que he a SC1 (tilemap!), por isso
--      a paleta nunca mudou.  SC2 usa linhas (attr&0x1f)+0x40 -> 64..95.
--  (2) CODIGO: o atlas grava em dec[code*128] com code INCLUINDO o bit 0x10000
--      (extensao de y da V45).  Para a SC2, o tile esta em regiao[code*1024],
--      entao code_sc2 = code_atlas/8 (0x1C088/8 = 0x3811, NAO 0x1811).  So
--      codigos multiplos de 8 tem tile proprio; 0x1C0E0 (vcol) e 0x1C088
--      (digito '8') sao os dois alinhados que temos hoje.
local PAL = 0x914000
local function cell2(col, row) return SC2 + sc2_idx(col, row) * 4 end
local function pal_fix(lines)
  for _, l in ipairs(lines) do
    for i = 0, 15 do
      prog:write_u16(PAL + (l + 0x40) * 32 + i * 2, prog:read_u16(PAL + l * 32 + i * 2))
    end
  end
  prog:write_u16(0x80410a, prog:read_u16(0x80410a))   -- forca cps1_build_palette
  print('V51_PLAY pal OK linhas ' .. table.concat(lines, ',') .. ' -> +0x40 (fonte 914000)')
end
local function sc2_ok()
  pal_fix({ 0, 9, 0x0c, 0x0e, 0x1a })
  prog:write_u16(0x804110, 0)          -- CPS1_SCROLL2_SCROLLX = 0 (painel parado)
  prog:write_u16(0x804112, 0)          -- CPS1_SCROLL2_SCROLLY = 0
  local d8  = 0x1C088 // 8             -- digito '8' do atlas
  local vc  = 0x1C0E0 // 8             -- coluna vertical do atlas
  for i = 0, 7 do sc2_put(4 + i, 3, d8 + i, 0x0009) end       -- fileira de digitos
  for row = 0, 9 do sc2_put(2, row, vc, 0x0009) end           -- coluna vertical
  for row = 0, 9 do sc2_put(11, row, vc, 0x0089) end          -- grupo 2 (frente?)
  print(string.format('V51_PLAY SC2 ok: digitos %04x..%04x  vcol %04x  (attr 09 e 89)',
    d8, d8 + 7, vc))
end


-- V53b CALIBRACAO do endereco de azulejo na SC2 (uma foto responde tudo):
--  * 0x580  = regiao 0x580*1024 = 0x580000, o MESMO byte offset do tile de
--    ceu que o jogo mostra na SC3 com code 0x5600 (&0x3fff = 0x1600;
--    0x1600*4096 = 0x580000).  Se 0x580 aparecer com a arte do ceu, o passo
--    da SC2 e 1024 bytes e o problema era so o codigo do atlas.
--  * 0xC08  = (0x1C088 & 0xFFFF) * 128 / 1024 : azulejo do atlas SEM o bit
--    0x10000 (que na V45 e extensao de y do objeto, nao parte do indice).
--  * 0x7022 e 0x1C11 = alternativas com passo 512 e 2048.
-- Cada linha usa uma paleta diferente (0x09 e 0x00) para tambem separar o
-- efeito da paleta da SC2.
local function sc2_find()
  prog:write_u16(0x804110, 0); prog:write_u16(0x804112, 0)
  local cand = { 0x0580, 0x0c08, 0x7022, 0x1c11, 0x3811, 0x1811, 0x0000, 0x2000 }
  for r = 0, 1 do
    for i, c in ipairs(cand) do
      sc2_put(1 + (i - 1) * 2, 2 + r * 4,     c, 0x0009)          -- linha 0x49
      sc2_put(1 + (i - 1) * 2 + 1, 2 + r * 4, c, 0x0000)          -- linha 0x40
    end
  end
  print('V53b SC2 find: linhas y=32 e y=96 com 0x580(calib ceu) 0xC08 0x7022 0x1C11 0x3811 0x1811 0x0000 0x2000')
end

------------------------------------------------------------------------------
-- V53c MOSAICO: o teste que nao deixa margem.  Em vez de adivinhar codigo,
-- geometria, scroll e paleta, pintamos as 4096 celulas da camada 16x16 e
-- deixamos o proprio MAME responder.
--   sc2mos  : code = idx (0..4095) em ordem linear da TABELA.  Se camada,
--             escrita e paleta estiverem vivas, a tela vira um mosaico de
--             arte da ROM.  O padrao visto entrega o passo real (1024/512/
--             2048 bytes por code) e a ordem linha/coluna do idx.
--   sc2attr : code fixo 0x0580 em todas as celulas e attr = row&0x1f, assim
--             cada fileira horizontal usa uma linha de paleta SC2 diferente
--             ((attr&0x1f)+0x40).  Revela quantas linhas o ctrl da CPS-B
--             realmente habilita e se o problema era so cor transparente.
-- As cores sao escritas por inteiro (bright=f, r/g/b maximizados) porque
-- copiar linha a linha do jogo pode herdar caneta 0 = transparente.
------------------------------------------------------------------------------
local MOS = false
local DUMP_EVERY = 0
local CYC = nil   -- V54: medicao de ciclos do 68000 (comando 'cyc <tag>')   -- V54: se >0, despeja a fila a cada DUMP_EVERY quadros
local FORCV = nil   -- videocontrol (0x804122) forcado todo quadro, se definido
local COLS = { 0xff00, 0xf0f0, 0xf00f, 0xffff, 0xfff0, 0xf0ff, 0xff0f, 0xfe00 }
local function pal_bright()
  -- cps1_build_palette le a gfxram SEQUENCIALMENTE: pagina p comeca na palavra
  -- p*0x200 (CPU 0x914000 + p*0x400) e cada pagina tem 0x200 canetas.  As
  -- camadas escolhem a caneta base: SC1 = (attr&0x1f)+0x20, SC2 = (attr&0x1f)
  -- +0x40, SC3 = (attr&0x1f)+0x60 -- todas dentro da pagina 0.  Escrever em
  -- PAL + L*32 (como a versao antiga fazia) caia nas paginas 2 e 3 e apagava o
  -- fundo do palco inteiro (foto v53l_hud1: tela preta).  Agora s6o as 32
  -- canetas do bloco 0x40..0x5f = CPU 0x914080..0x9140be.
  for pen = 0x40, 0x5f do
    prog:write_u16(PAL + pen * 2, COLS[(pen % 8) + 1])
  end
  prog:write_u16(0x80410a, prog:read_u16(0x80410a))   -- forca cps1_build_palette
end
local function sc2_mos(mode)
  pal_bright()
  local vc0 = prog:read_u16(0x804122)
  for col = 0, 63 do
    for row = 0, 63 do
      local code, attr
      if mode == 'attr' then
        code = 0x0580
        attr = row % 0x20
      else
        code = (row * 64 + col) % 0x1000
        attr = 0x0009
      end
      sc2_put(col, row, code, attr)
    end
  end
  MOS = true
  print(string.format('V53c SC2 %s: 4096 celulas pintadas, vc(lido)=%04x pal 64..95 gravada',
    mode, vc0))
end

------------------------------------------------------------------------------
-- V53d A FORMULA.  Fonte 0.264, cps1_v.cpp:
--   get_tile1_info:  code = m_scroll2[i]            (palavra inteira, sem mask)
--                    code = gfxrom_bank_mapper(GFXTYPE_SCROLL2, code)
--                    mapper_cps2 = { 0x20000, 0x20000, 0, 0 }, mapper_cps2_table
--                    shift(SCROLL2) = 1  e  a faixa valida e 0x00000..0x1ffff
--                    => code_gfx = (0x20000 + (code<<1 & 0x1ffff)) >> 1
--                               = 0x10000 + code
--   cps2.cpp:945    gfx(2) dos OBJETOS = palavra_do_objeto + ((y & 0x6000) << 3)
--   regio gfx = 0x1000000 e layout 16x16 tem total_bytes = 4*16*16 = 1024
--                    => max_char = 0x4000, entao 0x10000 + code morre na mascara
--                    => code_sc2_que_mostra_o_azulejo_de_objeto_C = C & 0x3fff
-- Os tiles assados no atlas (V45/V51) tem codigos de objeto 0x1C0xx; & 0x3fff
-- da 0x40xx.  Esta sonda pinta exatamente isso: se aparecer '2 4 6 8 10 12' e
-- o xadrez do painel, a formula esta provada e o HUD inteiro vira tilemap.
------------------------------------------------------------------------------
local function sc2_dig()
  pal_bright()
  MOS = true
  local dig = { 0x4085, 0x4086, 0x4087, 0x4088, 0x4089, 0x408a }   -- 2 4 6 8 10 12
  local lab = { 0x406b, 0x406c, 0x406d, 0x406e, 0x406f }           -- etiquetas
  for i, c in ipairs(dig) do
    sc2_put(3 + i, 3, c, 0x0009)
    sc2_put(3 + i, 4, c, 0x0001)
    sc2_put(3 + i, 5, c + 0x100, 0x0009)   -- variante: alias de bit 8 (0x4185..)
  end
  for col = 0, 15 do sc2_put(col, 7, 0x40b5, 0x0009) end   -- corpo xadrez
  for i, c in ipairs(lab) do sc2_put(2 + i, 9, c, 0x0009) end
  for row = 2, 9 do sc2_put(18, row, 0x40e0, 0x0009) end   -- coluna vertical
  print('V53d SC2 dig: codigos 0x4085..8A (digitos) 0x40B5 (corpo) 0x406B.. (labels) 0x40E0 (vcol)')
end

------------------------------------------------------------------------------
-- V53g QUAL E A FORMULA code_atlas -> code_sc2?  Sete azulejos conhecidos do
-- atlas (etiqueta, digitos, corpo xadrez, vazio, barra vertical) sao pintados
-- em SEIS linhas diferentes, cada linha sob uma hipotese:
--   1 as-is  0x1C0B4   2 and 0xFFFF   3 and 0x3FFF   4 /8   5 (and 0xFFFF)/8
--   6 (and 0x3FFF) or 0x10000
-- Cada linha usa ainda uma linha de paleta propria (attr = r-1), entao a foto
-- responde codigo E paleta de uma vez.  O que aparecer como xadrez/digito na
-- paleta neon que gravamos e a formula vencedora.
------------------------------------------------------------------------------
local function sc2_form()
  pal_bright()
  MOS = true
  local base = { 0x1C06B, 0x1C085, 0x1C0B4, 0x1C0B5, 0x1C0C1, 0x1C0C2, 0x1C0E0 }
  local forms = {
    { 'as-is',        function(c) return c end },
    { 'and-ffff',     function(c) return c & 0xFFFF end },
    { 'and-3fff',     function(c) return c & 0x3FFF end },
    { 'div8',         function(c) return c // 8 end },
    { 'ffff-div8',    function(c) return (c & 0xFFFF) // 8 end },
    { 'or-10000',     function(c) return (c & 0x3FFF) | 0x10000 end },
  }
  for r, f in ipairs(forms) do
    for i, c in ipairs(base) do
      sc2_put(1 + (i - 1) * 3,     r, f[2](c),     (r - 1) % 0x20)
      sc2_put(1 + (i - 1) * 3 + 1, r, f[2](c) + 1, (r - 1) % 0x20)
    end
    print(string.format('V53g linha %d = formula %s (primeiro code=%04x)', r, f[1], f[2](0x1C06B)))
  end
end

------------------------------------------------------------------------------
-- V53i MARCADOR ASSADO NA ROM: tools/v53_marker.py gravou dois azulejos de
-- degrade (canetas 1..15, nunca transparentes) nos codigos de atlas T1 e T2.
-- Aqui cada celula mostra T1 (ou T2) sob uma HIPOTESE de codigo da camada
-- 16x16.  O degrade que aparecer entrega a formula, sem teoria.  As ultimas
-- celulas sao controles: codigos que o mosaico ja provou desenharem arte.
------------------------------------------------------------------------------
local function sc2_mark(t1, t2)
  pal_bright()
  MOS = true
  local forms = { t1, t1 & 0xFFFF, t1 & 0x3FFF, t1 // 8, (t1 & 0xFFFF) // 8,
                  (t1 & 0x3FFF) | 0x10000 }
  local forms2 = { t2, t2 & 0xFFFF, t2 & 0x3FFF, t2 // 8, (t2 & 0xFFFF) // 8,
                   (t2 & 0x3FFF) | 0x10000 }
  for i = 1, 6 do
    sc2_put(i, 8, forms[i], 0x0009)
    sc2_put(9 + i, 9, forms2[i], 0x0009)
  end
  for i, c in ipairs({ 0x0040, 0x0080, 0x00c1, 0x0100 }) do
    sc2_put(17 + i, 8, c, 0x0009)     -- controle: arte que o mosaico mostrou
  end
  print(string.format('V53i mark: T1=%05X candidatos %04x %04x %04x %04x %04x %04x | T2=%05X',
    t1, forms[1], forms[2], forms[3], forms[4], forms[5], forms[6], t2))
end

------------------------------------------------------------------------------
-- V53k BANDAS.  O Lua nao consegue escrever nos registradores CPS-A (medido:
-- SCROLL2_X/Y continuam os do jogo, entao as celulas pintadas caiam fora da
-- janela de 24x14 celulas).  Solucao: cobrir o mapa INTEIRO com quatro faixas
-- de 14 linhas (a janela tem exatamente 14 linhas), separadas por 2 linhas
-- virgens.  Cada faixa usa um azulejo-marker diferente da ROM (tools/
-- v53_marker.py) sob uma formula diferente:
--   faixa 0  A  code = T              (as-is)      0x1C100
--   faixa 1  B  code = T & 0xFFFF     (palavra)    0xC108
--   faixa 2  C  code = T & 0x3FFF     (mascara)    0x0110
--   faixa 3  D  code = T // 8         (passo 1024) 0x3823
-- Na foto aparece UM marcador (no maximo dois, na emenda) e o desenho dele
-- entrega a formula; a posicao vertical entrega o scroll da camada.
------------------------------------------------------------------------------
local function sc2_bands()
  pal_bright()
  local codes = { 0x1C100, 0xC108, 0x0110, 0x3823 }
  for k, c in ipairs(codes) do
    local r0 = (k - 1) * 16
    for row = r0, r0 + 13 do
      for col = 0, 63 do sc2_put(col, row, c, 0x0009) end
    end
    for row = r0 + 14, r0 + 15 do
      for col = 0, 63 do sc2_put(col, row, 0x2000, 0) end   -- emenda virgem
    end
    print(string.format('V53k banda %d: linhas %d..%d code=%04x', k - 1, r0, r0 + 13, c))
  end
  MOS = true
end

------------------------------------------------------------------------------
-- V53l celulas ISOLADAS, agora com o scroll da camada zerado pelo PAYLOAD
-- (PATCH 53 em tools/v53_sc2.inc).  Como a janela passa a ser (0,0), cada
-- celulo corresponde a um retangulo fixo da tela: x = col*16, y = row*16.
-- Assa o azulejo-marker A (tile 0x1C0D8, area virgem do census 0x1C0D1..DF)
-- por quatro formulas de code -> tile e mais um digito real do atlas (0x1C085
-- = '2'), para provar as duas coisas de uma vez.
------------------------------------------------------------------------------
local function sc2_cells()
  pal_bright()
  local T = 0x1C0D8                       -- marcador A (diagonal x+y)
  local cand = {
    { '&0x3FFF',  bit.band(T, 0x3fff) },   -- 0x00D8
    { '-0x10000', bit.band(T, 0xffff) },   -- 0xC0D8
    { '/2',       bit.rshift(T, 1) },      -- 0xE06C
    { '/8',       bit.rshift(T, 3) },      -- 0x381B
  }
  for k, h in ipairs(cand) do
    sc2_put(1 + k * 2, 2, h[2], 0x0009)   -- linha de celulas 2
    sc2_put(1 + k * 2, 6, h[2], 0x0009)   -- linha de celulas 6 (checa Y)
    print(string.format('V53l hipotese %s: code=%04x em col %d rows 2 e 6',
      h[1], h[2], 1 + k * 2))
  end
  sc2_put(3, 10, bit.band(0x1C085, 0x3fff), 0x0009)   -- digito '2' do atlas
  sc2_put(5, 10, bit.band(0x1C0B4, 0x3fff), 0x0009)   -- corpo do painel
  print('V53l digitos/extra em col 3 e 5 row 10')
  MOS = true
end

------------------------------------------------------------------------------
-- V53n QUADRANTES.  A corrida B (chip_v52, so LC|=4 e VC|=4) escureceu o
-- palco inteiro: a pagina da SC2 esta cheia de azulejo OPAQUE do proprio
-- jogo, entao habilitar a camada cobre o fundo.  Para o painel funcionar e
-- preciso que o restante da camada seja TRANSPARENTE -- e isso depende da
-- formula code -> azulejo, que ainda nao esta provada.  Este spike divide o
-- mapa em quatro faixas verticais de 16 colunas; cada faixa usa o code que,
-- SOB A SUA HIPOTESE, aponta para o azulejo virgem do atlas (0x1C0E2 blank)
-- e dentro dela assa dois celulas com o marcador (0x1C0D8).  O quarto que
-- ficar transparente entrega a formula; a posicao do marcador entrega o
-- mapeamento celula -> tela (o payload ja zerou SCROLL2 X/Y).
------------------------------------------------------------------------------
local function sc2_quad()
  pal_bright()
  local BLANK, MARK = 0x1C0E2, 0x1C0D8
  local hip = {
    { '+0x10000', bit.band(BLANK, 0xffff), bit.band(MARK, 0xffff) },
    { '*2',       bit.rshift(BLANK, 1),    bit.rshift(MARK, 1) },
    { '&0x3FFF',  bit.band(BLANK, 0x3fff), bit.band(MARK, 0x3fff) },
    { '*8',       bit.rshift(BLANK, 3),    bit.rshift(MARK, 3) },
  }
  for k, h in ipairs(hip) do
    for col = (k - 1) * 16, (k - 1) * 16 + 15 do
      for row = 0, 63 do sc2_put(col, row, h[2], 0x0009) end
    end
    sc2_put((k - 1) * 16 + 3, 4, h[3], 0x0009)
    sc2_put((k - 1) * 16 + 9, 12, h[3], 0x0009)
    print(string.format('V53n quarto %d (%s): blank=%04x mark=%04x cols %d..%d',
      k - 1, h[1], h[2], h[3], (k - 1) * 16, (k - 1) * 16 + 15))
  end
  MOS = true
end

------------------------------------------------------------------------------
-- V54: despejo da fila de objetos.  O painel atual acrescenta ~33 registros
-- por quadro (hi sai de 620 para 653) e isso custa 3 quadros; o plano e
-- REAPROVEITAR registros que o proprio jogo ja emite (decoracao do palco),
-- entao antes precisamos saber quem e quem: indice, x, y, code, colour dos
-- dois bancos (0x700000 = banco que o CPU escreve agora; 0x708000 = o outro,
-- que o latch da VBLANK copia e o MAME desenha).
------------------------------------------------------------------------------
local function qdump(tag)
  local f = io.open('/tmp/qdump_' .. tostring(tag) .. '.txt', 'w')
  if not f then print('qdump: sem arquivo') return end
  for _, base in ipairs({ 0x700000, 0x708000 }) do
    f:write(string.format('# banco %06x\n', base))
    for i = 0, 1023 do
      local o = base + i * 8
      local x, y, c, col = prog:read_u16(o), prog:read_u16(o + 2),
        prog:read_u16(o + 4), prog:read_u16(o + 6)
      if x ~= 0 or y ~= 0 or c ~= 0 or col ~= 0 then
        f:write(string.format('%d %04x %04x %04x %04x\n', i, x, y, c, col))
      end
    end
  end
  f:close()
  print('V54 qdump ' .. tostring(tag))
end

local function flag(p) local f = io.open(p, 'w'); if f then f:write('ok'); f:close() end end

-- V72 sc2diag: veredito da camada 16x16 gravado em ARQUIVO (o stdout do MAME nao
-- chega ate o harness, entao nao da para confiar em "nada apareceu" sem dados).
-- Perguntas que esta sonda responde numa foto so: (a) a escrita em 0x904000 cola?
-- (b) quem e o dono da camada (valores antes de escrever)? (c) a camada esta
-- ligada no layer control e com scroll zerado? (d) a linha de paleta +0x40 existe?
-- V72 sc2glow: a copia de paleta dos spikes V51/V53 lia 0x914000, mas a regiao de
-- paleta da CPS-2 he S6 ESCRITA (ler devolve 0000 -- medido no sc2diag: linha09 e
-- linha49 deram 0000). Entao "pintar a SC2" nunca pintou cor alguma:细胞 com
-- canetas todas zero = nada em cima de nada. Aqui escrevemos cores DIRETO nas
-- linhas 0x40 e 0x49, sem ler, e desenhamos uma faixa reconhecivel.
local function pal_glow(line, val)
  for i = 1, 15 do prog:write_u16(PAL + line * 32 + i * 2, val) end
  prog:write_u16(PAL + line * 32, 0)          -- caneta 0 = vazada
  prog:write_u16(0x80410a, prog:read_u16(0x80410a))   -- forca rebuild
end
local function sc2glow()
  prog:write_u16(0x804110, 0); prog:write_u16(0x804112, 0)
  pal_glow(0x49, 0x0fff)   -- azul/verde maximo no formato da casa
  pal_glow(0x40, 0xfff0)
  for i = 0, 11 do sc2_put(2 + i, 3, 0x0580, 0x0009) end   -- faixa calibrada
  for i = 0, 11 do sc2_put(2 + i, 7, 0x0580, 0x0000) end   -- outra linha
  local f = io.open('/tmp/ssf2x.sc2glow.txt', 'w')
  if f then f:write(string.format('c(2,3)=%04x/%04x c(2,7)=%04x/%04x glow ok\n',
    prog:read_u16(cell2(2, 3)), prog:read_u16(cell2(2, 3) + 2),
    prog:read_u16(cell2(2, 7)), prog:read_u16(cell2(2, 7) + 2))); f:close() end
  print('V51_PLAY sc2glow: linhas 49 e 40 escritas direto, faixa em rows 3 e 7')
end
-- V72 sc2lc: registro CPS-A e so-escrita (ler 0x804166 devolve ffff), entao a
-- unica maneira de saber se a camada 16x16 esta desligada pelo jogo e ESCREVER o
-- layer control nosx valores que a ROM usa e ver se a faixa pintada aparece.
-- V72 sc3where: a conclusao "a SC2 esta em 0x904000" veio de leitura de fonte,
-- nunca de prova ao vivo. Como a paleta e os registros CPS-A sao so-escrita, a
-- unica ancora real e a SC3, que com certeza e desenhada: contar em cada bloco de
-- 4K os codigos conhecidos (0x0580 = ceu, 0x2000 = filler) para descobrir onde de
-- fato mora cada tabela e com que passo.
-- V74 sc2force: o driver CPS (cps1_v.cpp, secao de documentacao) diz duas coisas
-- que mudam tudo: (1) o campo de code das camadas e bits de endereco de ROM e
-- "se o PAL decidir que o code esta fora do alcance, nenhuma ROM e lida e o pullup
-- forca tudo 1 = tile TRANSPARENTE"; (2) o video control CPS-A em 0x804122 tem
-- "3a = scroll2 desabilitada", ou seja bit 2 liga a camada 16x16. Ler 0x804122
-- devolve lixo (so-escrita), entao agora a gente ESCREVE todo quadro (callback
-- periodico de 1/60 s no relogio emulado) e varre FAIXAS DE CODE diferentes, uma
-- por linha de tela, cada uma com sua linha de paleta pintada com cor chapada.
-- Se alguma linha aparecer colorida, sabemos ao mesmo tempo que a camada existe,
-- em que faixa de code o PAL responde, e que escrever paleta direto funciona.
local cpsb_log = {}
local cpsb_seen = {}
local sc2_forcado = 0x003e
local function cpsb_watch_unused(offset, data, mem_mask)
  local k = string.format('%04x', offset)
  cpsb_seen[k] = (cpsb_seen[k] or 0) + 1
  if #cpsb_log < 400 then cpsb_log[#cpsb_log + 1] = string.format('%s<-%04x', k, data) end
end
local function sc2force()
  -- MAME 0.264 nao expoe install_write_handler no Lua ✗; a forcadeira periodica
  -- abaixo e o que importa: escreve o video control todo quadro.
  local ok = pcall(function()
    machine.time:periodic(function()
      prog:write_u16(0x804122, sc2_forcado)
      prog:write_u16(0x804110, 0); prog:write_u16(0x804112, 0)
    end, 1 / 60)
  end)
  if not ok then
    prog:write_u16(0x804122, sc2_forcado)
    print('V51_PLAY sc2force: machine.time indisponivel, escreveu uma vez')
  end
  -- faixas candidatas: code de 16 bits. 0xC094/0xC0B4/0xC0C2/0xC0D1 = atlas das
  -- caixas (ja assado), 0xF270 = azulejo nativo do HUD, 0x0580 = arte do ceu.
  local codes = { 0x0000, 0x0400, 0x0800, 0x0C00, 0x1000, 0x1400, 0x1800, 0x1C00,
                  0x2000, 0x4000, 0x8000, 0xA000, 0xC094, 0xC0B4, 0xC0C2, 0xF270 }
  prog:write_u16(0x804110, 0); prog:write_u16(0x804112, 0)
  for row = 0, 15 do
    pal_glow(0x40 + row, (row % 2 == 0) and 0x0fff or 0xfff0)
    for col = 0, 39 do
      local a = SC2 + ((row & 0x0f) + ((col & 0x3f) << 4) + ((row & 0x30) << 6)) * 4
      prog:write_u16(a, codes[row + 1])
      prog:write_u16(a + 2, row)          -- linha de paleta 0x40+row
    end
  end
  local f = io.open('/tmp/ssf2x.sc2force.txt', 'w')
  if f then
    f:write('vctrlforcado=' .. string.format('%04x', sc2_forcado) .. ' periodic=' ..
      tostring(ok) .. '\n')
    local n = 0
    for k, v in pairs(cpsb_seen) do n = n + 1; f:write('escritas ' .. k .. ' x' .. v .. '\n') end
    f:write('log: ' .. table.concat(cpsb_log, ' ', 1, math.min(#cpsb_log, 60)) .. '\n')
    f:close()
  end
  print('V51_PLAY sc2force: 16 faixas de code, video control forcado por frame')
end
-- V75 v75blitz: nunca escrevemos o registrador CPS-A de BASE da RAM da camada
-- (tabela de documentacao do driver: 0x00 OBJ, 0x02 scroll1 8x8, 0x04 scroll2
-- 16x16, 0x06 scroll3 32x32, 0x08 rowscroll, 0x0a paleta -- todos /256). Sem
-- saber o valor que o jogo poe em 0x804104, pintar 0x904000 pode ser pintura na
-- tabela de outra camada. Este blitz pinta TODAS as 16 tabelas de 4K possiveis de
-- 0x900000 a 0x90FFFF com faixas de code variadas e TODAS as linhas de paleta, e
-- liga todos os bits do video control. O que aparecer na foto diz onde mora a
-- scroll2, com que codigo, e se a camada esta viva.
local function v75blitz()
  prog:write_u16(0x804122, 0x003e)      -- video control: bits 1-5 = camadas + starfield
  for blk = 0, 15 do
    local base = 0x900000 + blk * 0x1000
    for i = 0, 1023 do
      local a = base + i * 4
      prog:write_u16(a, (i % 16) * 0x0400 + 0x0800)   -- faixa de code 0x0800..0x4400
      prog:write_u16(a + 2, (i % 32) + (blk % 2) * 16) -- linha de paleta variada
    end
  end
  for L = 0, 127 do
    pal_glow(L, (L % 2 == 0) and 0x0fff or 0xfff0)
  end
  local f = io.open('/tmp/ssf2x.v75blitz.txt', 'w')
  if f then
    f:write(string.format('vctrl=%04x c(0,0)=@%06x:%04x/%04x c@904000:%04x/%04x\n',
      0x003e, 0x900000, prog:read_u16(0x900000), prog:read_u16(0x900002),
      prog:read_u16(0x904000), prog:read_u16(0x904002)))
    f:close()
  end
  print('V51_PLAY v75blitz: 16 tabelas + 128 linhas de paleta pintadas')
end
-- V75v veredito de bloco: o blitz provou que a RAM 0x900000..0x90FFFF e lida
-- (a tela virou caos). Agora, para cada bloco de 4K, pintamos apenas as celulas
-- com (i % 16) == numero_do_bloco. Se o bloco for uma camada viva, aparece uma
-- UNICA faixa horizontal na linha de tiles correspondente, com cor forte
-- (linha de paleta impares = 0xfff0 = vermelho, conferido no blitz). As
-- estrelas/paleta voltam ao normal antes, para nao confundir.
local function v75v()
  prog:write_u16(0x804122, 0x003e)
  for blk = 0, 15 do
    local base = 0x900000 + blk * 0x1000
    for i = 0, 1023 do
      if i % 16 == blk then
        prog:write_u16(base + i * 4, 0x0800)       -- code fixo
        prog:write_u16(base + i * 4 + 2, 0x0049)   -- linha de paleta 0x49 (vermelho)
      end
    end
  end
  pal_glow(0x49, 0xfff0)
  local f = io.open('/tmp/ssf2x.v75v.txt', 'w')
  if f then f:write('marcas postas; vermelho na linha 0x49\n'); f:close() end
  print('V51_PLAY v75v: uma faixa por bloco vivo')
end
local SC2OWN = 0x90C000   -- ver V77: 0x90c0*256
-- V76 sc2own: o jogo nao usa a scroll2 (tabela em filler 0x2000), entao a BASE
-- dela (CPS-A 0x804104, valor = offset/256 dentro da gfxram 0x900000..0x92FFFF)
-- e nossa. Pintamos em 0x910000 (reg 0x0100), com grupo de prioridade alto no
-- attr (bits 7-8 = 0x180) para nao sumir atras do cenario, e um code comprovado
-- visivel na rota de sprites por linha. Paginas 0x40..0x7F de paleta pintadas
-- com cor chapada, entao qualquer attr que a camada usar produz pixel visivel.
local function sc2own()
  for L = 0x40, 0x7f do pal_glow(L, (L % 2 == 0) and 0x0fff or 0xfff0) end
  prog:write_u16(0x804122, 0x003e)
  prog:write_u16(0x804104, 0x90c0)   -- scroll2 base 0x90C000 (driver)
  prog:write_u16(0x804166, 0x12ce)
  prog:write_u16(0x804110, 0); prog:write_u16(0x804112, 0)
  local codes = { 0xF270, 0xC0C2, 0xC094, 0xC0B4, 0xC000, 0xC00E, 0xC01F, 0xC02F,
                  0xC0D1, 0x0580, 0x0800, 0x1000, 0x2000, 0x4000, 0x8000, 0xA000 }
  for row = 0, 15 do
    for col = 0, 39 do
      local a = SC2OWN + ((row & 0x0f) + ((col & 0x3f) << 4) + ((row & 0x30) << 6)) * 4
      prog:write_u16(a, codes[row + 1]); prog:write_u16(a + 2, 0x0180 + row)
    end
  end
  local f = io.open('/tmp/ssf2x.sc2own.txt', 'w')
  if f then
    f:write(string.format('reg=%04x c(0,0)=%04x/%04x c(0,3)=%04x/%04x\n', 0x0100,
      prog:read_u16(SC2OWN), prog:read_u16(SC2OWN + 2),
      prog:read_u16(SC2OWN + 12), prog:read_u16(SC2OWN + 14)))
    f:close()
  end
  _G.SC2FORCAR = true
  print('V51_PLAY sc2own: base tomada para 0x910000')
end
-- V78 sc2sweep: falta o teste que a tabela de pinos da placa exige. O mapa de
-- ROMs do PAL decide que code e tile de verdade, e para a scroll2 a janela e
-- 4000..6FFF (palavras). Ja pintamos 0x90C000 com a base certa do driver (0x90c0)
-- e video control 0x3e forcado todo quadro, mas so com 16 codigos esparsos. Aqui
-- varremos a janela INTEIRA com 640 amostras: code = 0x4000 + (i*19) % 0x3000.
-- O criterio de leitura nao depende de cor: se qualquer code cair num tile real
-- de personagem/HUD, ele substitui o azulejo do cenario naquela posicao e a foto
-- mostra arte estrangeira. Se as 640 posicoes ficarem identicas ao normal, a
-- camada 16x16 esta morta para este set emulado e a rota de custo zero fecha.
local function sc2sweep()
  _G.SC2FORCAR = true
  prog:write_u16(0x804122, 0x003e)
  prog:write_u16(0x804104, 0x90c0)
  prog:write_u16(0x804166, 0x12ce)
  prog:write_u16(0x804110, 0); prog:write_u16(0x804112, 0)
  local i = 0
  for row = 0, 15 do
    for col = 0, 39 do
      local code = 0x4000 + (i * 19) % 0x3000
      local a = SC2OWN + ((row & 0x0f) + ((col & 0x3f) << 4) + ((row & 0x30) << 6)) * 4
      prog:write_u16(a, code); prog:write_u16(a + 2, 0x0180 + (i % 32))
      i = i + 1
    end
  end
  local f = io.open('/tmp/ssf2x.sc2sweep.txt', 'w')
  if f then
    f:write(string.format('celulas=%d base=%06x primeiro=%04x ultimo=%04x meio=%04x/%04x\n',
      i, SC2OWN, 0x4000, 0x4000 + ((i - 1) * 19) % 0x3000,
      prog:read_u16(SC2OWN + 20 * 4), prog:read_u16(SC2OWN + 20 * 4 + 2)))
    f:close()
  end
  print('V51_PLAY sc2sweep: 640 amostras na janela 4000..6FFF')
end
-- V79 nativeq: o que preenche a fila de objetos DO JOGO. Fila em 0x700000, 8
-- bytes por registro, cursor em OBJ_END=0x7015F0. Despeja CSV cru com os quatro
-- words de cada registro vivo para o python agrupar por assinatura: sprites de
-- lutador, sombra, plateia animada do palco, HUD nativo (barras/rounds/tempo),
-- efeitos de impacto. Sem isso nao ha como escolher o que cortar.
local function nativeq(tag)
  local base = 0x700000
  local fim = tonumber(prog:read_u32(0x7015F0)) or 0
  local n = math.floor((fim - base) / 8)
  if n < 0 or n > 1024 then n = 702 end
  local f = io.open('/tmp/ssf2x.nativeq.csv', 'w')
  if not f then return end
  f:write('idx,w0,w1,w2,w3\n')
  for i = 0, n - 1 do
    local a = base + i * 8
    f:write(string.format('%d,%04x,%04x,%04x,%04x\n', i,
      prog:read_u16(a), prog:read_u16(a + 2), prog:read_u16(a + 4), prog:read_u16(a + 6)))
  end
  f:close()
  local g = io.open('/tmp/ssf2x.nativeq.txt', 'w')
  if g then g:write(string.format('cursor=%08x registros=%d tag=%s\n', fim, n, tostring(tag))); g:close() end
  print(string.format('V51_PLAY nativeq: %d registros despejados', n))
end
-- V79b nativeq2: a CPS-2 tem DOIS bancos de object RAM (0x700000 e 0x708000,
-- espelhados em 0x70E000; troca por 0x8040E0). Um quadro esta sendo montado em
-- um banco enquanto o outro e desenhado, entao dumpar 0x700000 a seco devolve
-- tudo zero (visto na V79). Aqui lemos os dois bancos, contamos registros vivos
-- por banco e agrupamos por assinatura: nibble alto de w0 (faixa de code),
-- faixa de w2 (y em blocos de 48px) e w3. O resumo sai pronto no arquivo, porque
-- stdout do MAME nao chega ao harness.
local function bank_sum(f, base, rot)
  local vivo, ccode, cy = 0, {}, {}
  for i = 0, 1023 do
    local a = base + i * 8
    local w0, w1, w2, w3 = prog:read_u16(a), prog:read_u16(a + 2), prog:read_u16(a + 4), prog:read_u16(a + 6)
    if w0 ~= 0 or w1 ~= 0 or w2 ~= 0 or w3 ~= 0 then
      vivo = vivo + 1
      local k = string.format('%X', (w0 >> 12) & 0xF); ccode[k] = (ccode[k] or 0) + 1
      local y = (w2 >> 8) & 0xFF; local b = math.floor(y / 48); cy[b] = (cy[b] or 0) + 1
      if vivo <= 6 then
        f:write(string.format('  %s[%d] %04x %04x %04x %04x\n', rot, i, w0, w1, w2, w3))
      end
    end
  end
  local t = {}
  for k, v in pairs(ccode) do t[#t + 1] = string.format('code%X=%d', k, v) end
  table.sort(t)
  local u = {}
  for k, v in pairs(cy) do u[#u + 1] = string.format('y%d=%d', k, v) end
  table.sort(u, function(a, b) return a < b end)
  f:write(string.format('%s: vivos=%d  %s  |  faixas-de-y: %s\n', rot, vivo,
    table.concat(t, ' '), table.concat(u, ' ')))
  return vivo
end
local function nativeq2(tag)
  local f = io.open('/tmp/ssf2x.nativeq.txt', 'w')
  if not f then return end
  f:write('nativo (HUD/caixas ligados, banco A entao B):\n')
  local a = bank_sum(f, 0x700000, 'bancoA')
  local b = bank_sum(f, 0x708000, 'bancoB')
  f:write(string.format('objbank(8040E0 lido)=%04x total=%d\n', prog:read_u16(0x8040E0), a + b))
  f:close()
  print(string.format('V51_PLAY nativeq2: A=%d B=%d', a, b))
end
-- V80 ablacao de item NATIVO da fila. A CPS-2 monta o banco de objetos de um
-- quadro enquanto desenha o outro (0x700000 / 0x708000), entao zerar registros no
-- register_frame_done mata o que o jogo acabou de construir antes de virar pixel.
-- O modo vem de /tmp/ssf2x.abl no boot, assim o oraculo roda sem encanamento novo.
-- Classes por posicao/pagina de arte, conferidas no dump do banco ativo:
--   topo   y < 0x50          (barras, rondas, placar)
--   hud    y < 0x80 e code em 7xxx  (arte de HUD, visto em 0x7EA4/0x7EA5)
--   cod7   code 7xxx em qualquer y
--   meio   0x50 <= y < 0xC0  (plateia animada do palco + lutadores)
--   chao   y >= 0xC0         (sombras e decoracao de chao)
--   codeE  code 0xE/0xF xxx  (outra pagina de sprites)
local ABL = { modo = nil, zerados = 0, vivos = 0, varrido = 0 }
local function abl_classe(w1, w2, modo)
  local y = w1 & 0xFF
  local cn = (w2 >> 12) & 0xF
  if modo == 'topo' then return y < 0x50 end
  if modo == 'hud' then return y < 0x80 and cn == 7 end
  if modo == 'cod7' then return cn == 7 end
  if modo == 'meio' then return y >= 0x50 and y < 0xC0 end
  if modo == 'chao' then return y >= 0xC0 end
  if modo == 'codeE' then return cn == 0xE or cn == 0xF end
  return false
end
function v80_abl()
  if not ABL.modo then return end
  ABL.zerados = 0
  ABL.vivos = 0
  for _, base in ipairs({ 0x700000, 0x708000 }) do
    for i = 0, 1023 do
      local a = base + i * 8
      local w0, w1, w2, w3 = prog:read_u16(a), prog:read_u16(a + 2), prog:read_u16(a + 4), prog:read_u16(a + 6)
      if w0 ~= 0 or w2 ~= 0 then ABL.vivos = ABL.vivos + 1 end
      if (w0 ~= 0 or w2 ~= 0) and abl_classe(w1, w2, ABL.modo) then
        prog:write_u16(a, 0x0000); prog:write_u16(a + 2, 0x0100)
        prog:write_u16(a + 4, 0x0000); prog:write_u16(a + 6, 0x0000)
        ABL.zerados = ABL.zerados + 1
      end
      ABL.varrido = ABL.varrido + 1
    end
  end
  ABL_quadros = (ABL_quadros or 0) + 1
  ABL_maxz = math.max(ABL_maxz or 0, ABL.zerados)
  ABL_vivos = math.max(ABL_vivos or 0, ABL.vivos)
  if tfight and (frame - tfight) % 60 == 0 then
    local f = io.open('/tmp/ssf2x.abl.log', 'a')
    if f then f:write(string.format('modo=%s q=%d z=%d maxz=%d vivos=%d\n',
      ABL.modo, frame - tfight, ABL.zerados, ABL_maxz, ABL_vivos)); f:close() end
  end
end
local function abl_init()
  local f = io.open('/tmp/ssf2x.abl', 'r')
  if f then ABL.modo = f:read('l'); f:close()
    print('V51_PLAY ablacao ligada: ' .. tostring(ABL.modo)) end
end
abl_init()
local function sc3where()
  local out = {}
  local function w(x) out[#out + 1] = x end
  for blk = 0, 15 do
    local base = 0x900000 + blk * 0x1000
    local sky, fill, first = 0, 0, -1
    for off = 0, 0x0ffe, 4 do
      local c = prog:read_u16(base + off)
      if c == 0x0580 then sky = sky + 1; if first < 0 then first = off end
      elseif c == 0x2000 then fill = fill + 1 end
    end
    if sky > 0 or fill > 64 then
      w(string.format('blk%02x base=%06x sky=%4d fill=%4d firstsky=%s',
        blk, base, sky, fill, first < 0 and '---' or string.format('%04x', first)))
    end
  end
  local f = io.open('/tmp/ssf2x.sc3where.txt', 'w')
  if f then f:write(table.concat(out, '\n') .. '\n'); f:close() end
  print('V51_PLAY sc3where: censo em /tmp/ssf2x.sc3where.txt')
end
-- V72 sc2full: se a camada estiver sendo lida, pintar as 40x16 celulas com a arte
-- do ceu deve mudar MEIA tela. Diferente da faixa pequena, que pode estar
-- escondida atras de um tile opaco da SC3.
local function sc2full(base)
  local b = tonumber(base, 16) or tonumber(base) or SC2
  prog:write_u16(0x804110, 0); prog:write_u16(0x804112, 0)
  pal_glow(0x49, 0x0fff); pal_glow(0x40, 0xfff0)
  for row = 0, 15 do
    local attr = (row % 2 == 0) and 0x0009 or 0x0000
    for col = 0, 39 do
      local a = b + ((row & 0x0f) + ((col & 0x3f) << 4) + ((row & 0x30) << 6)) * 4
      prog:write_u16(a, 0x0580); prog:write_u16(a + 2, attr)
    end
  end
  local a0 = b + ((3 & 0x0f) + (2 << 4)) * 4
  local f = io.open('/tmp/ssf2x.sc2full.txt', 'w')
  if f then f:write(string.format('base=%06x readback=%04x/%04x\n',
    b, prog:read_u16(a0), prog:read_u16(a0 + 2))); f:close() end
  print(string.format('V51_PLAY sc2full base=%06x', b))
end
local function sc2lc(v)
  local x = tonumber(v, 16) or tonumber(v) or 0x12ce
  prog:write_u16(0x804166, x)
  prog:write_u16(0x804160, 0x0106)   -- m_pri_ctrl (saida em 0x400004), como a ROM
  local f = io.open('/tmp/ssf2x.sc2lc.txt', 'w')
  if f then f:write(string.format('layerctrl=%04x pri=%04x\n', x, 0x0106)); f:close() end
  print(string.format('V51_PLAY sc2lc layerctrl=%04x', x))
end
local function sc2diag()
  local out = {}
  local function w(s) out[#out + 1] = s end
  local function hx(x) return string.format('%04x', x) end
  local function cell(col, row) return SC2 + sc2_idx(col, row) * 4 end
  w(string.format('ANTES  c(2,3)=%s/%s  c(11,3)=%s/%s  c(2,5)=%s/%s',
    hx(prog:read_u16(cell(2, 3))), hx(prog:read_u16(cell(2, 3) + 2)),
    hx(prog:read_u16(cell(11, 3))), hx(prog:read_u16(cell(11, 3) + 2)),
    hx(prog:read_u16(cell(2, 5))), hx(prog:read_u16(cell(2, 5) + 2))))
  pal_fix({ 0, 9, 0x0c, 0x0e, 0x1a })
  prog:write_u16(0x804110, 0); prog:write_u16(0x804112, 0)
  for i = 0, 11 do sc2_put(2 + i, 3, 0x0580, 0x0009) end   -- calib do ceu (SC3)
  for i = 0, 11 do sc2_put(2 + i, 5, 0x3811, 0x0009) end   -- atlas/8 do digito 8
  w(string.format('DEPOIS c(2,3)=%s/%s  c(11,3)=%s/%s  c(2,5)=%s/%s',
    hx(prog:read_u16(cell(2, 3))), hx(prog:read_u16(cell(2, 3) + 2)),
    hx(prog:read_u16(cell(11, 3))), hx(prog:read_u16(cell(11, 3) + 2)),
    hx(prog:read_u16(cell(2, 5))), hx(prog:read_u16(cell(2, 5) + 2))))
  w(string.format('layerctrl(804166)=%s videoctrl(804122)=%s sc2x=%s sc2y=%s',
    hx(prog:read_u16(0x804166)), hx(prog:read_u16(0x804122)),
    hx(prog:read_u16(0x804110)), hx(prog:read_u16(0x804112))))
  w(string.format('pal: linha09=%s linha49=%s  (0x914000 + L*32)',
    hx(prog:read_u16(0x914000 + 9 * 32)), hx(prog:read_u16(0x914000 + 0x49 * 32))))
  local f = io.open('/tmp/ssf2x.sc2diag.txt', 'w')
  if f then f:write(table.concat(out, '\n') .. '\n'); f:close() end
end
-- V54b: fila de comandos.  Antes TODAS as linhas do arquivo eram consumidas na
-- mesma iteracao (nao dava para esperar N quadros entre um qwr e um qdump).
-- Agora entra um comando por iteracao (a cada 2 quadros) e uma linha '#n'
-- significa "espera n iteracoes antes do proximo comando".
local PENDING = {}
local SKIPQ = 0

-- V54b: grava um registro de objeto nos dois bancos, no indice dado.
-- Formato medido no payload (macro WREC2): [+0]=0xe000|x, [+2]=y,
-- [+4]=code, [+6]=attr/colour.
local function qwr(i, x, y, code, col)
  for _, base in ipairs({ 0x700000, 0x708000 }) do
    local o = base + i * 8
    prog:write_u16(o, 0xe000 + x)
    prog:write_u16(o + 2, y)
    prog:write_u16(o + 4, code)
    prog:write_u16(o + 6, col)
  end
  print(string.format('V54 qwr i=%d x=%d y=%d code=%04x col=%04x', i, x, y, code, col))
end

local function write_state()
  local f = io.open(STAT, 'w'); if not f then return end
  f:write(string.format('frame=%d tfight=%s estado=%04x yP1=%d meter2=%d link2=%d hud=%d hit=%d'
    .. ' id1=%02x id2=%02x canal=%02x fam=%02x forca=%02x super=%02x\n',
    frame, tostring(tfight), prog:read_u16(0xff8008), prog:read_u16(0xff8458),
    prog:read_u8(0xff88ad), prog:read_u8(0xff88ab), HUD, HIT,
    prog:read_u8(0xff87df), prog:read_u8(0xff8bdf), prog:read_u8(0xff8569),
    prog:read_u8(0xff856a), prog:read_u8(0xff856b), prog:read_u8(0xff860a)))
  f:close()
end

emu.register_frame_done(function()
  if MOS then
    prog:write_u16(0x804110, 0)   -- SCROLL2_X = 0 (painel parado)
    prog:write_u16(0x804112, 0)   -- SCROLL2_Y = 0
    if FORCV then prog:write_u16(0x804122, FORCV) end
  end
  if LC then prog:write_u16(0x804166, LC) end   -- vence a reescrita do jogo
  frame = frame + 1

  -- consome o controle remoto (um comando por linha; #n = ficar n quadros)
  if frame % 2 == 0 then
    local k = io.open(KEY, 'r')
    if k then
      local todo = k:read('*a'); k:close()
      os.remove(KEY)
      for linha in (todo or ''):gmatch('([^\n]+)') do PENDING[#PENDING + 1] = linha end
    end
    local w
    if SKIPQ > 0 then SKIPQ = SKIPQ - 1
    elseif #PENDING > 0 then
      w = table.remove(PENDING, 1)
      local sw = w:match('^#(%d+)$')
      if sw then SKIPQ = tonumber(sw); w = nil end
    end
    if w then
      local linha = w
        -- '%a+' descartava 'sc2' e 'sc2probe' (tem digito): agora aceita %w_.
        local cmd, n = linha:match('^(%w+)%s*(.-)$')  -- V54: aceita argumento alfabetico (qdump base0)
        if cmd and MAP[cmd] then
          for _, nome in ipairs(MAP[cmd]) do press(nome, tonumber(n) or 6) end
        elseif cmd == 'soltar' then
          for f0 in pairs(HELD) do f0:clear_value() end
          HELD = {}
        elseif cmd == 'hud' then HUD = tonumber(n) or 1
        elseif cmd == 'hit' then HIT = tonumber(n) or 1
        elseif cmd == 'print' then flag('/tmp/ssf2x.snap.flag')
        elseif cmd == 'sc2' then sc2_spike()
        elseif cmd == 'sc2off' then sc2_clear()
        elseif cmd == 'sc2probe' then sc2_probe()
        elseif cmd == 'sweep' then sc2_sweep()
        elseif cmd == 'sc2find' then sc2_find()
        elseif cmd == 'sc2ok' then sc2_ok()
        elseif cmd == 'palok' then pal_fix({ 0, 9, 0x0c, 0x0e, 0x1a })
        elseif cmd == 'sc2atlas' then sc2_atlas()
        elseif cmd == 'sc2mos' then sc2_mos('mos')
        elseif cmd == 'sc2dig' then sc2_dig()
        elseif cmd == 'sc2form' then sc2_form()
        elseif cmd == 'sc2mark' then sc2_mark(0x1C100, 0x1C108)
        elseif cmd == 'sc2bands' then sc2_bands()
        elseif cmd == 'sc2cells' then sc2_cells()
        elseif cmd == 'sc2quad' then sc2_quad()
        elseif cmd == 'sc2lc' then sc2lc(n)
        elseif cmd == 'v75blitz' then v75blitz()
        elseif cmd == 'sc2own' then sc2own()
        elseif cmd == 'sc2sweep' then sc2sweep()
        elseif cmd == 'nativeq' then nativeq(n)
        elseif cmd == 'nativeq2' then nativeq2(n)
        elseif cmd == 'abl' then ABL.modo = (n ~= '' and n ~= 'off') and n or nil
        elseif cmd == 'v75v' then v75v()
        elseif cmd == 'sc2force' then
          local okk, err = pcall(sc2force)
          local fe = io.open('/tmp/ssf2x.sc2force.err.txt', 'w')
          if fe then fe:write(tostring(okk) .. ' | ' .. tostring(err) .. '\n'); fe:close() end
        elseif cmd == 'sc3where' then sc3where()
        elseif cmd == 'sc2full' then sc2full(n)
        elseif cmd == 'sc2glow' then sc2glow()
        elseif cmd == 'sc2diag' then sc2diag()
        elseif cmd == 'qdump' then qdump(n)
        elseif cmd == 'qwr' then
          local a, b, c, d, e = n:match('(%d+)%s+(%d+)%s+(%w+)%s+(%w+)%s+(%w+)')
          if a then qwr(tonumber(a), tonumber(b), tonumber(c),
                      tonumber(d, 16) or 0, tonumber(e, 16) or 0) end
        elseif cmd == 'cyc' then
          -- V54b: cpu.total_cycles devolve nil no MAME 0.264 deste sandbox
          -- (testado com pcall em /tmp/cyctest.lua: PCALL true, nil).  Sem
          -- contador de ciclos, a medicao de custo e feita pelo oraculo de
          -- quadros (tools/v54_med.sh) e pelo censo de registros.
          print('V54 cyc indisponivel: cpu.total_cycles = nil neste MAME')
        elseif cmd == 'qdumpon' then DUMP_EVERY = tonumber(n) or 30
        elseif cmd == 'qdumpoff' then DUMP_EVERY = 0
        elseif cmd == 'vc' then
          FORCV = tonumber(n) or tonumber(n, 16)
          print('V53h videocontrol forcada = ' .. string.format('%04x', FORCV or 0))
          if FORCV == 0 then FORCV = nil end
        elseif cmd == 'sc2attr' then sc2_mos('attr')
        elseif cmd == 'sc3census' then sc3_census()
        elseif cmd == 'sc3pinta' then
          local c0 = sc3_get(4, 2)
          for col = 2, 7 do sc3_put(col, 2, c0, 0x0060) end
          print(string.format('V51_PLAY SC3 pinta: copia code=%04x em 6 celulas', c0))
        elseif cmd == 'persist' then
          persist('sc2', SC2 + sc2_idx(6, 3) * 4, 0x0a5a)
          persist('sc3', SC3 + sc3_idx(6, 2) * 4, 0x0a5b)
          persist('oth', OTH + 8, 0x1234)
        elseif cmd == 'rowtbl' then rowtbl()
        elseif cmd == 'regs' then regs_dump()
        elseif cmd == 'rw' then
          -- V90: rw <addr> <hex>  escreve UM byte na RAM do programa.
          local aa, vv = n:match('(%x+)%s+(%x+)')
          if aa then prog:write_u8(tonumber(aa, 16), tonumber(vv, 16)) end
        elseif cmd == 'rr' then
          -- V90: rr <base> <fim>  despeja bytes do ator em /tmp/ssf2x.rr.txt
          local lo, hi = n:match('(%x+)%s+(%x+)')
          if lo then
            local f = io.open('/tmp/ssf2x.rr.txt', 'w')
            for q = tonumber(lo, 16), tonumber(hi, 16) do
              f:write(string.format('%06x %02x\n', q, prog:read_u8(q)))
            end
            f:close()
          end
        elseif cmd == 'lc' then
          LC = tonumber(n, 10) or 0
          print('V51_PLAY lc=' .. tostring(LC))
          if LC == 0 then LC = nil end
        else
          -- V63b: na V63 este ramo vinha ANTES dos manipuladores e, por ser
          -- elseif, engolia TUDO (hud, hit, sc2mos, sc2dig, qdump, vc, persist,
          -- regs... nunca rodavam). O "mosaico SC2 nao apareceu" que medi ha
          -- poucos minutos portanto nao media nada: nenhuma celula foi pintada.
          -- Agora so marca comando realmente desconhecido, no fim da cadeia.
          if cmd ~= nil then flag('/tmp/ssf2x.cmd_unknown.'..tostring(cmd)) end
        end
      end
  end
  for f0, q in pairs(HELD) do
    if q <= 0 then f0:clear_value(); HELD[f0] = nil
    -- ioport_field em 0.264 NAO tem .value(): chamar derrubava o callback de
    -- quadro inteiro e a maquina congelava no frame em que um botao era apertado.
    else f0:set_value(1); HELD[f0] = q - 1 end
  end

  -- boot automatico ate a luta (meses timings da sonda validada)
  if AUTO == 1 then
    if frame == 1100 then press('Coin 1', 4) end
    if frame == 1120 then press('Coin 1', 4) end
    if frame == 1160 then press('1 Player Start', 8) end
    if frame == 1240 then press('2 Players Start', 8) end
    if frame == 1250 then
      prog:write_u8(0xff87df, CH); prog:write_u8(0xff8bdf, CH)
    end
  end

  if (not tfight) and prog:read_u16(0xff8008) == 0x0a then
    tfight = frame
    print('V51_PLAY LUTA ' .. tfight)
    flag('/tmp/ssf2x_fight.flag')
  end
  if _G.SC2FORCAR then
    prog:write_u16(0x804122, 0x003e)   -- video control: scroll2 ligada
    prog:write_u16(0x804104, 0x90c0)   -- base da scroll2 = 0x90C000
    prog:write_u16(0x804110, 0); prog:write_u16(0x804112, 0)
  end
  v80_abl()
  if tfight and (frame - tfight) % 15 == 0 then
    prog:write_u8(HUD_ON, HUD); prog:write_u8(HIT_ON, HIT)
  end
  persist_tick()
  if DUMP_EVERY > 0 and tfight and frame % DUMP_EVERY == 0 then qdump('p' .. frame) end
  if tfight and (frame - tfight) == 30 then flag('/tmp/ssf2x_ready.flag') end
  if frame % 30 == 0 then write_state() end
end)
