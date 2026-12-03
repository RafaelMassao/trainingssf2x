-- V23 PROBE 69 - TESTE DECISIVO DA PALETA: escreve um valor sentinela (0x0F5A)
-- em TODAS as 8192 palavras da paleta e depois de 1 quadro e de 200 quadros (com
-- P1 batendo no P2) verifica quais linhas o jogo NAO reescreveu.  Essas linhas
-- sao livres de verdade: podemos fabricar nelas preto/branco/amarelo/ciano.
-- Em seguida aponta HUD (texto), medidor e janela para tres dessas linhas e
-- fotografa, para medir se o texto fica 100% branco e as barras solidas.
local CHIP = '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v21/'
local TAG = 'p69'
local SENT = 0x0F5A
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

local sites = {}
for p = 0x380000, 0x390000, 2 do
  local w = prog:read_u16(p)
  if w == 0x387C then
    local v = prog:read_u16(p + 2)
    if v == 0x0080 and not sites.txt then sites.txt = p + 2 end
    if v == 0x0002 and not sites.off then sites.off = p + 2 end
  elseif w == 0x2C3C then
    local v = prog:read_u16(p + 2) * 65536 + prog:read_u16(p + 4)
    if v == 0x00000081 and not sites.m then sites.m = p + 4 end
    if v == 0x00000082 and not sites.l then sites.l = p + 4 end
  end
end
say(string.format('P69 sites txt=%s med=%s jan=%s off=%s\n',
    sites.txt and string.format('%06X', sites.txt) or 'NAO',
    sites.m and string.format('%06X', sites.m) or 'NAO',
    sites.l and string.format('%06X', sites.l) or 'NAO',
    sites.off and string.format('%06X', sites.off) or 'NAO'))

local function write_all(v)
  for i = 0, 8191 do prog:write_u16(0x900000 + i * 2, v) end
end
local function untouched()
  local list = {}
  for row = 0, 511 do
    local ok = true
    for pen = 0, 15 do
      if prog:read_u16(0x900000 + (row * 16 + pen) * 2) ~= SENT then ok = false; break end
    end
    if ok then list[#list + 1] = row end
  end
  return list
end

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local in1 = ports[':IN0']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local b2, b5 = in1.fields['P1 Button 2'], in1.fields['P1 Button 5']
local frame, tfight = 0, nil
local free1, free2 = {}, {}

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
    say(string.format('P69 LUTA %d\n', tfight))
  end
  if not tfight then return end
  local t = frame - tfight
  if t == 60 then
    write_all(SENT)
    say('P69 sentinela gravada em tudo\n')
  elseif t == 61 then
    free1 = untouched()
    say(string.format('P69 livres apos 1 quadro: %d\n', #free1))
  elseif t >= 70 and t <= 250 then
    prog:write_u8(0xff88ad, 20)
    prog:write_u8(0xff88ab, 100)
    if (t % 24) == 0 then b2:set_value(1) end
    if (t % 24) == 4 then b2:clear_value() end
    if (t % 24) == 12 then b5:set_value(1) end
    if (t % 24) == 16 then b5:clear_value() end
  elseif t == 260 then
    free2 = untouched()
    local map = {}
    for _, r in ipairs(free2) do map[r] = true end
    local ambos = {}
    for _, r in ipairs(free1) do if map[r] then ambos[#ambos + 1] = r end end
    local s = {}
    for i = 1, math.min(#ambos, 24) do s[#s + 1] = string.format('%03X', ambos[i]) end
    say(string.format('P69 livres 1q=%d livres apos 200q com hits=%d intersecao=%d\n',
        #free1, #free2, #ambos))
    say('P69 primeiras livres: ' .. table.concat(s, ' ') .. '\n')
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-sentinela.png')
    _G.AMBOS = ambos
  elseif t == 300 then
    local a = _G.AMBOS or {}
    if #a < 4 then say('P69 SEM CANDIDATOS SUFICIENTES\n'); manager.machine:exit(); return end
    -- escolher linhas altas (menos provavel de efeito de palco) e diferentes de 0x109
    local function pick(minv)
      for _, r in ipairs(a) do
        if r >= minv and r ~= 0x109 then
          for i = 1, #a do if a[i] == r then table.remove(a, i); break end end
          return r
        end
      end
      local r = table.remove(a)
      return r
    end
    local rt = pick(0x150)
    local rm = pick(0x110)
    local rl = pick(0x0C0)
    for pen = 0, 15 do
      prog:write_u16(0x900000 + (rt * 16 + pen) * 2, 0x0FFF)
      prog:write_u16(0x900000 + (rm * 16 + pen) * 2, 0x00FF)
      prog:write_u16(0x900000 + (rl * 16 + pen) * 2, 0x0FF0)
    end
    if sites.txt then poke16(sites.txt, rt) end
    if sites.m then poke16(sites.m, rm) end
    if sites.l then poke16(sites.l, rl) end
    say(string.format('P69 escolhido txt=%03X med=%03X jan=%03X\n', rt, rm, rl))
  elseif t == 340 then
    manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '-linhas-livres.png')
    local chk = {}
    for _, r in ipairs({ (_G.RT or 0) }) do end
    say(string.format('P69 leitura txt=%04X med=%04X jan=%04X\n',
        prog:read_u16(0x900000 + ((sites.txt and prog:read_u16(sites.txt) or 0) * 16) * 2),
        prog:read_u16(0x900000 + ((sites.m and prog:read_u16(sites.m) or 0) * 16) * 2),
        prog:read_u16(0x900000 + ((sites.l and prog:read_u16(sites.l) or 0) * 16) * 2)))
    say('P69 FIM\n')
    manager.machine:exit()
  end
  if frame > 20000 then say('P69 TIMEOUT\n'); manager.machine:exit() end
end)
say('P69 inicio\n')
