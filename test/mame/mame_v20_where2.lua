-- V20 PROBE 3 - onde esta a tabela de objetos de verdade (regioes do MAME)
--
-- Objetivo: achar a VRAM/CPS2 share onde os registros do HUD caem, ler o
-- terminador original da lista e descobrir quantos slots existem depois dele.
-- Sem isso nao ha como saber se cabem banner + etiquetas + barras de stun.

local KIT = (os.getenv('V20_KIT') or
    '/home/ubuntu/work/ssf2x_analysis/windows_v19_build/SSF2X_TREINO_V19_KIT_COMPLETO')
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end
end

local fh = io.open(KIT .. '/chips/ssf2xjdi_training.10', 'rb')
if fh then
  local raw = fh:read('*a'); fh:close()
  for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
  print(string.format('V20R ROM10=%d bytes hook_rom3=0x%04x\n', #raw, prog:read_direct_u16(0x782a0)))
end

print('V20R --- regioes ---\n')
for name, reg in pairs(manager.machine.memory.regions) do
  print(string.format('V20R region %-18s size=%d word_size=%d\n', name, reg.byte_size, reg.word_size))
end
print('V20R --- devices com space ram? ---\n')
for dname, dev in pairs(manager.machine.devices) do
  for sname, sp in pairs(dev.spaces) do
    if sname == 'program' then print(string.format('V20R space %s:%s\n', dname, sname)) end
  end
end

local SIG = { 0xe058, 0x0040, 0xf270, 0x1109 }
print('V20R --- procurando assinatura do underlay nas regioes ---\n')
for name, reg in pairs(manager.machine.memory.regions) do
  local ws = reg.word_size
  if ws == 2 then
    local n = reg.byte_size // 2
    local hits, shown = 0, 0
    local lim = math.min(n, 0x40000)
    for i = 0, lim - 4 do
      local ok = true
      for k = 0, 3 do
        if reg:read_u16(i + k) ~= SIG[k + 1] then ok = false break end
      end
      if ok then
        hits = hits + 1
        if shown < 8 then
          print(string.format('V20R HIT %s word=%d (byte=%d)\n', name, i, i * 2)); shown = shown + 1
        end
      end
    end
    print(string.format('V20R region %s hits=%d (varrido ate word=%d)\n', name, hits, lim))
  end
end

-- tambem tenta ler a janela 0x700000 pelos dois caminhos
local function leitura_janela()
  for off = 0x1360, 0x1380, 2 do
    print(string.format('V20R prog:read_u16(0x%06X)=0x%04X read_direct=0x%04X\n',
        off, prog:read_u16(0x700000 + off), prog:read_direct_u16(0x700000 + off)))
  end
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
emu.register_frame_done(function()
  frame = frame + 1
  for j = #Q, 1, -1 do
    if frame >= Q[j].f then Q[j].fn(); table.remove(Q, j) end
  end
  if prog:read_u16(0xff8008) == 0x0a and not tfight then tfight = frame end
  if tfight and frame == tfight + 80 then leitura_janela(); print('V20R FIM\n'); manager.machine:exit() end
  if frame > 6000 then print('V20R TIMEOUT\n'); manager.machine:exit() end
end)
print('V20R inicio\n')
