-- V20 PROBE 11 - testar opacidade de candidatos a tile de barra
--
-- Truque: para cada configuracao tiro DOIS snapshots com 4 quadros de diferenca.
-- Se o tile for SOLIDO e opaco, os dois recortes da mesma regiao sao identicos;
-- se for translucido/checker/ausente, o cenario por baixo muda e eles diferem.
-- Isso nao depende de saber onde a banda cai na tela: eu comparo A vs A' vs base.
local KIT = (os.getenv('V20_KIT') or
    '/home/ubuntu/work/ssf2x_analysis/windows_v19_build/SSF2X_TREINO_V19_KIT_COMPLETO')
local OUT = (os.getenv('V20_OUT') or '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v20/pool/')
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end
end
local r8 = function(a) return prog:read_u8(a) end
local r16 = function(a) return prog:read_u16(a) end

local fh = io.open(KIT .. '/chips/ssf2xjdi_training.10', 'rb')
local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
print('V20Y chip carregada\n')

local TAB = 0x381ca0
local salvos = {}
for i = 0, 9 do
  for k = 0, 3 do salvos[i * 4 + k + 1] = r16(TAB + i * 8 + k * 2) end
end
local function restaurar()
  for i = 0, 9 do
    for k = 0, 3 do poke16(TAB + i * 8 + k * 2, salvos[i * 4 + k + 1]) end
  end
end

-- cada config: lista de {tile, attr} por slot; y e x iguais aos do chip
local cands = {
  { 0x0000, 0x0041, 0x0020, 0x0047, 0x0041, 0x005f, 0x0030, 0x006e },
}
local grupos = {
  { 'g0', { { 0xf270, 0x1109 }, { 0xf270, 0x0d09 }, { 0xf270, 0x0d0b }, { 0x8041, 0x0d09 },
            { 0x0000, 0x0d09 }, { 0x0001, 0x0d09 }, { 0x0002, 0x0d09 }, { 0x0003, 0x0d09 },
            { 0x00ff, 0x0d09 }, { 0x01ff, 0x0d09 } } },
  { 'g1', { { 0x0041, 0x0d09 }, { 0x0020, 0x0d09 }, { 0x0030, 0x0d09 }, { 0x0039, 0x0d09 },
            { 0x00a9, 0x0d09 }, { 0x00df, 0x0d09 }, { 0x00fe, 0x0d09 }, { 0x00ff, 0x0d09 },
            { 0x0100, 0x0d09 }, { 0x0200, 0x0d09 } } },
  { 'g2', { { 0x0400, 0x0d09 }, { 0x0800, 0x0d09 }, { 0x1000, 0x0d09 }, { 0x2000, 0x0d09 },
            { 0x3000, 0x0d09 }, { 0x4000, 0x0d09 }, { 0x5000, 0x0d09 }, { 0x6000, 0x0d09 },
            { 0x7000, 0x0d09 }, { 0x7270, 0x1109 } } },
}

local function aplicar(lst)
  for i = 1, 10 do
    local rec = lst[i]
    poke16(TAB + (i - 1) * 8 + 4, rec[1])
    poke16(TAB + (i - 1) * 8 + 6, rec[2])
  end
end
local function shot(n)
  local ok, e = pcall(function() manager.machine.screens[':screen']:snapshot(OUT .. n) end)
  print(string.format('V20Y shot %s %s %s\n', n, tostring(ok), tostring(e or '')))
end

local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local Q = {}
local function at(f, fn) Q[#Q + 1] = { f = f, fn = fn } end
at(1100, function() coin:set_value(1) end); at(1104, function() coin:clear_value() end)
at(1120, function() coin:set_value(1) end); at(1124, function() coin:clear_value() end)
at(1160, function() s1:set_value(1) end);   at(1168, function() s1:clear_value() end)
at(1240, function() s2:set_value(1) end);   at(1248, function() s2:clear_value() end)
at(1250, function() prog:write_u8(0xff87df, 0x0a); prog:write_u8(0xff8bdf, 0x0a) end)
at(3200, function() prog:write_u8(0xff87df, 0x0a); prog:write_u8(0xff8bdf, 0x0a) end)

local frame, tfight = 0, nil
local tbase = 5000
for gi = 1, #grupos do
  local nome, lst = grupos[gi][1], grupos[gi][2]
  at(tbase + (gi - 1) * 120, function() aplicar(lst); print('V20Y ' .. nome .. ' aplicado\n') end)
  at(tbase + (gi - 1) * 120 + 40, function() shot('op-' .. nome .. '-a.png') end)
  at(tbase + (gi - 1) * 120 + 44, function() shot('op-' .. nome .. '-b.png') end)
end
at(tbase + #grupos * 120, function() restaurar(); print('V20Y restaurado\n') end)
at(tbase + #grupos * 120 + 40, function() shot('op-base-a.png') end)
at(tbase + #grupos * 120 + 44, function() shot('op-base-b.png') end)
at(tbase + #grupos * 120 + 90, function() print('V20Y FIM\n'); manager.machine:exit() end)

emu.register_frame_done(function()
  frame = frame + 1
  for j = #Q, 1, -1 do
    if frame >= Q[j].f then Q[j].fn(); table.remove(Q, j) end
  end
  if prog:read_u16(0xff8008) == 0x0a and not tfight then
    tfight = frame
    print(string.format('V20Y LUTA frame=%d hud=%d dizzy=%d\n', frame, r8(0xff7f06), r8(0xff7f04)))
  end
  if frame > 7000 then print('V20Y TIMEOUT\n'); restaurar(); manager.machine:exit() end
end)
print('V20Y inicio\n')
