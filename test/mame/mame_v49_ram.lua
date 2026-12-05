-- V49 SONDA 3 - CAÇA À RAM LIVRE.
-- Motivo: o bloco GH_V40_SIGB do guarda da V40 foi posto em 0xFF7F60, que e a
-- janela do FONT_GREEN_BACKUP (32 bytes, linhas 48/607/1009/1063 do fonte
-- mestre) -- ou seja, o guarda NUNCA poderia ter funcionado.  Antes de escrever
-- o novo guarda e preciso um endereco comprovadamente livre.
-- Metodo: planta um padrao de 16 bytes em cada janela no comeco da luta e
-- confere TODOS os quadros; janela violada = alguem escreve ali (jogo ou chip).
-- Controles embutidos: 0xFF7950 (REV_BLOCK, nosso), 0xFF7F60 (backup da fonte)
-- e 0xFF7FB0 (contadores PROF) - estes DEVEm violar, provando a sonda.
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v49/'
local TAG = os.getenv('V38_TAG') or 'ram'
local CHIP = os.getenv('V37_CHIP')
os.execute('mkdir -p ' .. OUT)
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v); if opcodes then opcodes:write_direct_u16(a, v) end end
local fh = io.open(CHIP, 'rb'); local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
local function b(a) return prog:read_u8(a) end
local function w(a) return prog:read_u16(a) end
local ports = manager.machine.ioport.ports
local F2 = ports[':IN2'].fields
local F0 = ports[':IN0'].fields
local PAT = { 0xdead, 0xbeef, 0xcafe, 0xbabe, 0x1234, 0x5678, 0x9abc, 0xdef0 }
local NW = tonumber(os.getenv('V38_WIN')) or 8
for k = 9, NW do PAT[k] = 0xa000 + k end
local WIDE = os.getenv('V38_WIDE')
local BASES = WIDE and { 0xff7a00, 0xff7a20, 0xff7950, 0xff7fb0 } or {
  0xff78e0, 0xff7900, 0xff7950, 0xff7970, 0xff79a0, 0xff7a00, 0xff7a40,
  0xff7a80, 0xff7aa0, 0xff7b00, 0xff7b40, 0xff7b80, 0xff7bc0,
  0xff7f60, 0xff7fb0,
}
local viol, planted = {}, false
local HUD_ON, HIT_ON = 0xff7f06, 0xff7f37
local frame, tfight, ph = 0, nil, 0
local function planta()
  for _, base in ipairs(BASES) do
    for k = 1, NW do prog:write_u16(base + (k - 1) * 2, PAT[k]) end
    viol[base] = 0
  end
  planted = true
  say(TAG .. ' plantado em quadro ' .. frame .. ' (' .. #BASES .. ' janelas)\n')
end
local function confere()
  for _, base in ipairs(BASES) do
    for k = 1, NW do
      if prog:read_u16(base + (k - 1) * 2) ~= PAT[k] then
        viol[base] = viol[base] + 1
        if viol[base] == 1 or viol[base] == 20 then
          say(TAG .. string.format('  VIOLACAO base=%06x off=%02x esperado=%04x achou=%04x (quadro %d, %da vez)\n',
              base, (k - 1) * 2, PAT[k], prog:read_u16(base + (k - 1) * 2), frame, viol[base]))
        end
        break
      end
    end
  end
end
emu.register_frame_done(function()
  frame = frame + 1
  if frame == 400 then F2['Coin 1']:set_value(1) end
  if frame == 404 then F2['Coin 1']:clear_value() end
  if frame == 420 then F2['Coin 1']:set_value(1) end
  if frame == 424 then F2['Coin 1']:clear_value() end
  if frame == 460 then F2['1 Player Start']:set_value(1) end
  if frame == 468 then F2['1 Player Start']:clear_value() end
  if frame == 540 then F2['2 Players Start']:set_value(1) end
  if frame == 548 then F2['2 Players Start']:clear_value() end
  if frame == 550 then prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10) end
  if w(0xff8008) == 0x0a and not tfight then
    tfight = frame
    prog:write_u8(HUD_ON, 1); prog:write_u8(HIT_ON, 1)
  end
  if not tfight then return end
  if frame == tfight + 30 then planta() end
  -- movimentacao: P1 anda/pula/soca, P2 idem (exercita engine, ghost e overlay)
  local k = frame - tfight
  if k % 40 == 5 then F0['P1 Right']:set_value(1) end
  if k % 40 == 12 then F0['P1 Right']:clear_value(); F0['P1 Medium Punch']:set_value(1) end
  if k % 40 == 16 then F0['P1 Medium Punch']:clear_value() end
  if k % 90 == 60 then F0['P1 Up']:set_value(1) end
  if k % 90 == 66 then F0['P1 Up']:clear_value(); F0['P1 Strong Punch']:set_value(1) end
  if k % 90 == 72 then F0['P1 Strong Punch']:clear_value() end
  if planted and k < 900 then confere() end
  if k >= 900 then
    say(TAG .. ' resultado (' .. (k - 30) .. ' quadros conferidos, HUD+HITBOX ligados, lutando):\n')
    for _, base in ipairs(BASES) do
      say(TAG .. string.format('  %06x  violacoes=%d  %s\n', base, viol[base] or -1,
          (viol[base] or 1) == 0 and 'LIVRE' or 'usadas'))
    end
    say(TAG .. ' FIM\n'); LOG:close(); manager.machine:exit()
  end
  if frame > 30000 then say(TAG .. ' TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say(TAG .. ' inicio\n')
