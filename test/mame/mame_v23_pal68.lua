-- V23 PROBE 68 - ACHAR LINHAS DE PALETA ESTAVEIS E PRETAS (o jogo nao escreve
-- nelas durante a luta) e provar, escrevendo pelo ESPACO NORMAL (prog:write_u16,
-- que passa pelo handler da paleta - write_direct nao muda o video, visto na
-- sonda 66), que o texto fica branco puro e continua branco 40 quadros depois.
-- Tambem pokea os imediatios do HUD (cor do texto, recheio do medidor, recheio
-- da janela e trilha) para as linhas escolhidas, para a foto sair como no build
-- final.  Resultado esperado do offline: texto ~100% branco na caixa dos rotulos,
-- medidor amarelo solido, janela ciana solida, painel preto solido.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/'
local TAG = 'p68'
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end
end
local function palewrite(row, pen, v)
  prog:write_u16(0x900000 + (row * 16 + pen) * 2, v)
end
local fh = io.open(CHIP, 'rb')
local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end

local function readpal()
  local t = {}
  for row = 0, 511 do
    local s = {}
    for pen = 0, 15 do s[pen + 1] = prog:read_u16(0x900000 + (row * 16 + pen) * 2) end
    t[row + 1] = s
  end
  return t
end

-- imediatios do HUD neste build
local attr_sites = { txt = nil, m = nil, l = nil, off = nil }
for p = 0x380000, 0x390000, 2 do
  local w = prog:read_u16(p)
  if w == 0x387C then
    local v = prog:read_u16(p + 2)
    if v == 0x0080 and not attr_sites.txt then attr_sites.txt = p + 2 end
    if v == 0x0002 and not attr_sites.off then attr_sites.off = p + 2 end
  elseif w == 0x2C3C then
    local v = prog:read_u16(p + 2) * 65536 + prog:read_u16(p + 4)
    if v == 0x00000081 and not attr_sites.m then attr_sites.m = p + 4 end
    if v == 0x00000082 and not attr_sites.l then attr_sites.l = p + 4 end
  end
end
say(string.format('P68 sites txt=%s off=%s med=%s jan=%s\n',
    attr_sites.txt and string.format('%06X', attr_sites.txt) or 'NAO',
    attr_sites.off and string.format('%06X', attr_sites.off) or 'NAO',
    attr_sites.m and string.format('%06X', attr_sites.m) or 'NAO',
    attr_sites.l and string.format('%06X', attr_sites.l) or 'NAO'))

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local frame, tfight, pal1, pal2 = 0, nil, nil, nil
local picks = {}

local function is_black(row)
  for pen = 1, 15 do
    local v = row[pen + 1]
    if v > 0x0222 then return false end
  end
  return true
end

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
    prog:write_u8(0xff7f04, 0)
    prog:write_u8(0xff88ad, 28)
    prog:write_u8(0xff88ab, 90)
    say(string.format('P68 LUTA %d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  prog:write_u8(0xff88ad, 28)
  prog:write_u8(0xff88ab, 90)
  if t == 60 then
    pal1 = readpal()
    say('P68 dump1 ok\n')
  elseif t == 120 then
    pal2 = readpal()
    local estaveis, pretas = 0, 0
    for row = 0, 511 do
      local a, b = pal1[row + 1], pal2[row + 1]
      local same = true
      for pen = 0, 15 do if a[pen + 1] ~= b[pen + 1] then same = false; break end end
      if same then
        estaveis = estaveis + 1
        if is_black(a) then
          pretas = pretas + 1
          if #picks < 6 and row ~= 0x109 then picks[#picks + 1] = row end
        end
      end
    end
    say(string.format('P68 estaveis=%d pretas_estaveis=%d escolhas=%s\n', estaveis, pretas,
        table.concat((function() local s = {} for _, r in ipairs(picks) do s[#s + 1] = string.format('%03X', r) end; return s end)(), ' ')))
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-antes.png')
  elseif t == 140 and #picks >= 3 and attr_sites.txt then
    local R1, R2, R3 = picks[1], picks[2], picks[3]
    for pen = 0, 15 do
      palewrite(R1, pen, 0x0FFF)   -- branco
      palewrite(R2, pen, 0x00FF)   -- amarelo
      palewrite(R3, pen, 0x0FF0)   -- ciano
    end
    poke16(attr_sites.txt, R1)
    if attr_sites.m then poke16(attr_sites.m, R2) end
    if attr_sites.l then poke16(attr_sites.l, R3) end
    say(string.format('P68 escritas: txt=%03X med=%03X jan=%03X off=%s\n', R1, R2, R3,
        attr_sites.off and string.format('%06X', attr_sites.off) or 'NAO'))
  elseif t == 180 then
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-depois40.png')
    local r = {}
    for _, row in ipairs({ picks[1] or 0, picks[2] or 0, picks[3] or 0 }) do
      local s = string.format('VAL %03X:', row)
      for pen = 0, 3 do s = s .. string.format(' %04X', prog:read_u16(0x900000 + (row * 16 + pen) * 2)) end
      r[#r + 1] = s
    end
    say('P68 ' .. table.concat(r, ' | ') .. '\n')
    say('P68 FIM\n')
    manager.machine:exit()
  end
  if frame > 20000 then say('P68 TIMEOUT\n'); manager.machine:exit() end
end)
say('P68 inicio\n')
