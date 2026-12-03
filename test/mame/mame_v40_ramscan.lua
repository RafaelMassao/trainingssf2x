-- V40n: varredura PASSIVA de RAM livre na CPS-2.  Nao escreve nada: so observa
-- blocos de 512 bytes entre 0xFF0200 e 0xFFFF00 e registra se ficaram
-- integralmente zerados durante uma luta de verdade (com HUD + caixas ligados).
-- Um bloco que nunca viu um bit 1 em 1.500 quadros e candidato a area de
-- trabalho do painel estatico; depois disso faco o teste ativo (sentinela com
-- restauracao) antes de usar.
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local TAG = os.getenv('V38_TAG') or 'ramscan'
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local BS = 512
local blocks = {}
for a = 0xFF0200, 0xFFFF00, BS do blocks[#blocks + 1] = a end
local live = {}
for i = 1, #blocks do live[i] = true end
local samples = 0
local frame = 0
local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local tfight, lutaf = nil, 0
local function allzero(a)
  for o = 0, BS - 2, 2 do
    if prog:read_u16(a + o) ~= 0 then return false end
  end
  return true
end
emu.register_frame_done(function()
  frame = frame + 1
  if frame == 1100 then in2.fields['Coin 1']:set_value(1) end
  if frame == 1104 then in2.fields['Coin 1']:clear_value() end
  if frame == 1120 then in2.fields['Coin 1']:set_value(1) end
  if frame == 1124 then in2.fields['Coin 1']:clear_value() end
  if frame == 1160 then in2.fields['1 Player Start']:set_value(1) end
  if frame == 1168 then in2.fields['1 Player Start']:clear_value() end
  if frame == 1240 then in2.fields['2 Players Start']:set_value(1) end
  if frame == 1248 then in2.fields['2 Players Start']:clear_value() end
  if frame == 1250 then
    prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10)
  end
  if prog:read_u16(0xff8008) == 0x0a and not tfight then
    tfight = frame
    prog:write_u8(0xff7f06, 1); prog:write_u8(0xff7f37, 1)
    say(TAG .. ' LUTA em ' .. tfight .. '\n')
  end
  if not tfight then return end
  lutaf = lutaf + 1
  if lutaf % 150 == 0 then
    samples = samples + 1
    for i, a in ipairs(blocks) do
      if live[i] and not allzero(a) then
        live[i] = false
        say(TAG .. ' bloco ' .. string.format('%06X', a) .. ' VIVO no quadro ' .. lutaf .. '\n')
      end
    end
    say(TAG .. ' amostra ' .. samples .. ' lutaf=' .. lutaf .. ' livres=' ..
        (function() local n = 0; for i = 1, #blocks do if live[i] then n = n + 1 end end; return n end)() .. '\n')
  end
  if lutaf >= 1500 then
    say(TAG .. '===== CANDIDATOS (zerados os 1500 quadros da luta) =====\n')
    for i, a in ipairs(blocks) do
      if live[i] then say(TAG .. string.format('  %06X..%06X  livre\n', a, a + BS - 1)) end
    end
    LOG:close(); manager.machine:exit()
  end
end)
say(TAG .. ' inicio blocos=' .. #blocks .. '\n')
