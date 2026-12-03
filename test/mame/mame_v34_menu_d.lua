-- Sonda 104 (V34 corrigida) - prova da moldura tile a tile.
-- O bug da tentativa anterior foi medido: na CPS-2 o campo nx/ny do atributo nao
-- replica o azulejo, ele consome azulejos CONSECUTIVOS da folha (0xF273 + 0xF274 +
-- 0xF275 ...), por isso a linha de 256 px virou uma linha de 16 px seguida de
-- tarugos e bolinhas pretas.  Agora cada traco sai com um registro por segmento
-- de 16 px, attr 0x0009 (sem bloco).  Esta sonda confere:
--   (a) todo registro de hairline (0xF273/0xF2A8) tem attr == 0x0009 exato;
--   (b) quantos registros de cada peca existem por aba e em que record a fila
--       termina (teto OBJ_END 0x701900 = record 800; overlay comeca no 621);
--   (c) o que vem depois da fila (nada de lixo);
--   (d) 30 quadros seguidos da aba TREINO para medida de pixel (sem flicker);
--   (e) com o menu fechado a divisa da V33 continua em 3 registros iguais.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v34/'
local TAG = 'v34d'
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
say('P104 chip V34 (84C95661) recarregado\n')

local HAIR = { [0xF273] = true, [0xF2A8] = true }
local frame = 0

local function auditoria(nm)
  for _, base in ipairs({ 0x709000, 0x70b000 }) do
    local cnt, mau, primeiro, ultimo = {}, {}, nil, nil
    for a = base, base + 0x0ff0, 8 do
      local x = prog:read_u16(a)
      local code = prog:read_u16(a + 4)
      if x >= 0xe000 and code ~= 0 then
        local rec = (a - base) // 8
        if not primeiro then primeiro = rec end
        ultimo = rec
        cnt[code] = (cnt[code] or 0) + 1
        if HAIR[code] then
          local attr = prog:read_u16(a + 6)
          if attr ~= 0x0009 then
            mau[#mau + 1] = string.format('t%04X x%04X y%04X a%04X', code, x, prog:read_u16(a + 2), attr)
          end
        end
      end
    end
    local partes = {}
    for code, n in pairs(cnt) do
      if code == 0xF270 or code == 0xF273 or code == 0xF2A8 or (code >= 0x8020 and code <= 0x805a) then
        partes[#partes + 1] = string.format('t%04X=%d', code, n)
      end
    end
    table.sort(partes)
    say(string.format('P104 %s banco%06X records %s..%s | %s | attr-err=%d %s\n',
        nm, base, tostring(primeiro), tostring(ultimo), table.concat(partes, ' '),
        #mau, table.concat(mau, ',')))
    local lixo = {}
    if ultimo then
      for a = base + (ultimo + 1) * 8, base + (ultimo + 9) * 8, 8 do
        local w = prog:read_u16(a)
        if w ~= 0 then
          lixo[#lixo + 1] = string.format('r%d x%04X y%04X t%04X a%04X', (a - base) // 8,
              w, prog:read_u16(a + 2), prog:read_u16(a + 4), prog:read_u16(a + 6))
        end
      end
    end
    say(string.format('P104 %s banco%06X depois da fila: %s\n', nm, base,
        #lixo == 0 and 'limpo (0)' or table.concat(lixo, ' | ')))
  end
end

local function divisoria(nm)
  local n = 0
  for a = 0x709000, 0x709ff0, 8 do
    if prog:read_u16(a + 4) == 0xF2A8 and prog:read_u16(a) == 0xE13E then n = n + 1 end
  end
  say(string.format('P104 %s divisa V33 (tF2A8 x0x13E) banco A: %d\n', nm, n))
end

local function foto(nm) manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-' .. nm .. '.png') end
local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']

local tfight = nil
emu.register_frame_done(function()
  frame = frame + 1
  if frame == 1100 then coin:set_value(1) end
  if frame == 1104 then coin:clear_value() end
  if frame == 1120 then coin:set_value(1) end
  if frame == 1124 then coin:clear_value() end
  if frame == 1160 then s1:set_value(1) end
  if frame == 1168 then s1:clear_value() end
  if frame == 1240 then s2:set_value(1) end
  if frame == 1248 then s2:clear_value() end
  if frame == 1250 then prog:write_u8(0xff87df, 0x0a); prog:write_u8(0xff8bdf, 0x0a) end
  if prog:read_u16(0xff8008) == 0x0a and not tfight then
    tfight = frame
    prog:write_u8(0xff7f04, 0); prog:write_u8(0xff7f06, 1)
    prog:write_u8(0xff7f12, 0); prog:write_u8(0xff7f35, 0)
    say(string.format('P104 LUTA %d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight

  if t == 60 then divisoria('fechado') foto('fechado') end
  if t == 100 then s1:set_value(1) end
  if t == 141 then s1:clear_value() end
  if t == 170 then
    say(string.format('P104 OPEN=%d\n', prog:read_u8(0xff7f07)))
    auditoria('treino')
    foto('treino')
  end
  if t >= 200 and t <= 229 then foto('f' .. string.format('%02d', t - 199)) end
  if t == 240 then prog:write_u8(0xff7f12, 1) end
  if t == 260 then auditoria('dummy') foto('dummy') end
  if t == 280 then prog:write_u8(0xff7f12, 2) end
  if t == 300 then auditoria('boxer') foto('boxer') end
  if t == 320 then prog:write_u8(0xff7f35, 1) end
  if t == 340 then auditoria('captura') foto('captura') end
  if t == 360 then prog:write_u8(0xff7f35, 0) prog:write_u8(0xff7f12, 0) end
  if t == 400 then s1:set_value(1) end
  if t == 415 then s1:clear_value() end
  if t == 450 then
    say(string.format('P104 apos fechar OPEN=%d\n', prog:read_u8(0xff7f07)))
    auditoria('fechado2')
    divisoria('fechado2')
    foto('fechado2')
  end
  if t >= 460 and t <= 471 then foto('hud' .. (t - 459)) end
  if t == 500 then say('P104 FIM\n'); LOG:close(); manager.machine:exit() end
  if frame > 20000 then say('P104 TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say('P104 inicio\n')
