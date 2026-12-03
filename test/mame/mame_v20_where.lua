-- V20 PROBE 2 - onde vive a tabela de objetos do overlay?
--
-- A leitura de 0x700000 (espaco program) devolveu tudo zero e um poke de teste
-- nao persistiu: ou a regiao e espelhada em outro endereco, ou o read_u16 passa
-- por um handler que devolve 0. Este probe procura a assinatura do registro do
-- proprio HUD (E058 0040 F270 1109, o underlay que o HUD escreve todo quadro)
-- varrendo as faixas candidatas com read_direct_u16.

local OUT = (os.getenv('V20_OUT') or './')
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
  print(string.format('V20Q ROM10 bytes=%d hook_rom3=0x%04x\n', #raw, prog:read_direct_u16(0x782a0)))
end

local SIG = { 0xe058, 0x0040, 0xf270, 0x1109 }
local FAIXAS = {
  { 'obj 700000', 0x700000, 0x70c000 },
  { 'video 900000', 0x900000, 0x910000 },
  { 'ram ffffff',   0xff0000, 0x1000000 },
  { 'baixos 600000', 0x600000, 0x700000 },
}

local function scan()
  for _, f in ipairs(FAIXAS) do
    local nome, ini, fim = f[1], f[2], f[3]
    local achados = 0
    local a = ini
    while a + 8 <= fim do
      if prog:read_direct_u16(a) == SIG[1] and prog:read_direct_u16(a + 2) == SIG[2]
         and prog:read_direct_u16(a + 4) == SIG[3] and prog:read_direct_u16(a + 6) == SIG[4] then
        achados = achados + 1
        if achados <= 6 then
          print(string.format('V20Q %s assinatura em 0x%06X (slot=%d)\n', nome, a, (a - 0x700000) // 8))
        end
        if achados > 60 then break end
      end
      a = a + 2
    end
    print(string.format('V20Q %s total_assinaturas=%d\n', nome, achados))
  end
end

-- prova de escrita/leitura na regiao 0x700000
local function teste_escrita()
  poke16(0x701368, 0x1234)
  local back = prog:read_direct_u16(0x701368)
  local back2 = prog:read_u16(0x701368)
  print(string.format('V20Q poke 0x701368=0x1234 read_direct=0x%04X read=0x%04X\n', back, back2))
  poke16(0x701368, SIG[1])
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
  if prog:read_u16(0xff8008) == 0x0a and not tfight then
    tfight = frame; print(string.format('V20Q LUTA frame=%d hud_on=%d menu=%d\n', frame,
        prog:read_u8(0xff7f06), prog:read_u8(0xff7f07)))
  end
  if tfight and frame == tfight + 60 then teste_escrita(); scan() end
  if tfight and frame == tfight + 90 then
    -- relatorio do estado real da tabela, se estiver em 0x700000
    local nz = 0
    for i = 600, 760 do
      if prog:read_direct_u16(0x700000 + i * 8) ~= 0 then nz = nz + 1 end
    end
    print(string.format('V20Q slots 600..760 com word0<>0 = %d\n', nz))
    print('V20Q FIM\n'); manager.machine:exit()
  end
  if frame > 6000 then print('V20Q TIMEOUT\n'); manager.machine:exit() end
end)
print('V20Q inicio\n')
