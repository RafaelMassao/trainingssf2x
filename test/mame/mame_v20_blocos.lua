-- V20 PROBE 9 - qual codigo de tile desenha bloco SOLIDO na paleta da fonte
--
-- A tabela fast_hud_underlay_v7 (payload 0x381ca0, 10 registros) e copiada
-- VERBATIM pelo HUD todo quadro, entao ela e o canal perfeito para testar
-- tile/atributo sem rebuild. Cada rodada poe 9 candidatos + 1 controle
-- (o checker F270/1109 que ja sabemos que renderiza) e tira snapshot.
-- A analise e por DIFERENCA contra o baseline, entao nao preciso saber em que
-- linha da tela o y=64 cai.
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
if not fh then print('V20W ERRO sem chip\n') os.exit(1) end
local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
print('V20W chip carregada\n')

local TAB = 0x381ca0            -- fast_hud_underlay_v7 (10 registros x 8 bytes)
local salvos = {}
for i = 0, 9 do
  salvos[i * 4 + 1] = r16(TAB + i * 8)
  salvos[i * 4 + 2] = r16(TAB + i * 8 + 2)
  salvos[i * 4 + 3] = r16(TAB + i * 8 + 4)
  salvos[i * 4 + 4] = r16(TAB + i * 8 + 6)
end

local round1 = { 0x8000, 0x8001, 0x8002, 0x8020, 0x8041, 0x80a5, 0x80b0, 0x80db, 0x80df }
local round2 = { 0x8004, 0x8008, 0x8010, 0x8030, 0x80a0, 0x80a8, 0x80aa, 0x80af, 0x80ff }
local round3 = { 0x8007, 0x800f, 0x801f, 0x803f, 0x805f, 0x806f, 0x807f, 0x80c0, 0x80e2 }

local function aplicar(cands, attr)
  for i = 0, 9 do
    local base = TAB + i * 8
    if i < #cands then
      poke16(base + 0, 0xe000 + (88 + i * 32))
      poke16(base + 2, 64)
      poke16(base + 4, cands[i + 1])
      poke16(base + 6, attr)
    else                              -- controle: checker conhecido
      poke16(base + 0, 0xe000 + (88 + i * 32))
      poke16(base + 2, 64)
      poke16(base + 4, 0xf270)
      poke16(base + 6, 0x1109)
    end
  end
end
local function restaurar()
  for i = 0, 9 do
    poke16(TAB + i * 8 + 0, salvos[i * 4 + 1])
    poke16(TAB + i * 8 + 2, salvos[i * 4 + 2])
    poke16(TAB + i * 8 + 4, salvos[i * 4 + 3])
    poke16(TAB + i * 8 + 6, salvos[i * 4 + 4])
  end
end
local function shot(nome)
  local ok, err = pcall(function()
    manager.machine.screens[':screen']:snapshot(OUT .. nome)
  end)
  print(string.format('V20W shot %s ok=%s %s\n', nome, tostring(ok), tostring(err or '')))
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

local frame, tfight, fase = 0, nil, 0
at(4200, function()
  prog:write_u8(0xff7f06, 1)   -- HUD_ON
  fase = 1; shot('bloco-0-base.png')
end)
at(4260, function() fase = 2; aplicar(round1, 0x0d09); end)
at(4320, function() shot('bloco-1.png') end)
at(4360, function() fase = 3; aplicar(round2, 0x0d09); end)
at(4420, function() shot('bloco-2.png') end)
at(4460, function() fase = 4; aplicar(round3, 0x0d09); end)
at(4520, function() shot('bloco-3.png') end)
at(4560, function() fase = 5; aplicar(round1, 0x0d0b); end)
at(4620, function() shot('bloco-4-zoom0b.png'); restaurar(); fase = 6 end)
at(4700, function() shot('bloco-5-restaurado.png');
  print('V20W FIM fases=' .. fase .. '\n'); manager.machine:exit() end)

emu.register_frame_done(function()
  frame = frame + 1
  for j = #Q, 1, -1 do
    if frame >= Q[j].f then Q[j].fn(); table.remove(Q, j) end
  end
  if prog:read_u16(0xff8008) == 0x0a and not tfight then
    tfight = frame
    print(string.format('V20W LUTA frame=%d hud=%d\n', frame, r8(0xff7f06)))
  end
  if frame > 9000 then print('V20W TIMEOUT\n'); restaurar(); manager.machine:exit() end
end)
print('V20W inicio\n')
