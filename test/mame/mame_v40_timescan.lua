-- Sonda V40-G (v79): ACHAR O RELÓGIO DO ROUND em 0xFF9000..0xFFFFFE.
-- Motivo: na v78 os candidatos 0xFF8FE3/0xFF8FE7 nao decrementaram nada em 6 x 900
-- quadros (dec=[0,0]); eles estao DENTRO da area ja varrida pela v68 (que achou o
-- tick do VBlank 0xFF801C, nao o relogio).  A V19 mediu "relogio do round a 22,5
-- VBlanks por decremento", entao procuro um byte cuja queda seja ~13 em 300 quadros.
-- Metodo: tres fotos (quadro de luta 10, 310, 610) e guarda quem cai o MESMO tanto
-- nas duas janelas, com queda entre 4 e 40.  Cena PARADA (nenhum input), porque o
-- relogio so corre em cena parada de forma comparavel.
local TAG = os.getenv('V38_TAG') or 'v79'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local CHIP = os.getenv('V37_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function poke16(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end
end
local fh = io.open(CHIP, 'rb'); local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
local function b(a) return prog:read_u8(a) end
local function w(a) return prog:read_u16(a) end
local ports = manager.machine.ioport.ports
local in2 = ports[':IN2']
local A0, A1 = 0xff9000, 0xffffff
local SHOTS = { 10, 310, 610 }
local snap = {}
local frame = 0
local tfight = nil
local done = 0
local function foto(k)
  local t = {}
  local a = A0
  while a <= A1 do t[math.floor((a - A0) / 2) + 1] = b(a) * 256 + b(a + 1); a = a + 2 end
  snap[k] = t
  say(TAG .. ' foto ' .. k .. ' no quadro de luta ' .. done .. '\n')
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
  if frame == 1250 then prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10) end
  if w(0xff8008) == 0x0a and not tfight then
    tfight = frame; say(TAG .. ' LUTA ' .. tfight .. '\n')
  end
  if not tfight then return end
  done = done + 1
  for k, f in ipairs(SHOTS) do if done == f then foto(k) end end
  if done == SHOTS[#SHOTS] + 6 then
    local hits = {}
    local n = #snap[1]
    for i = 1, n do
      local a, bb, c = snap[1][i], snap[2][i], snap[3][i]
      local d1 = (a - bb) % 256
      local d2 = (bb - c) % 256
      if d1 >= 3 and d1 <= 45 and d1 == d2 then
        hits[#hits + 1] = { addr = A0 + (i - 1) * 2, d = d1, v0 = a, v1 = bb, v2 = c }
      end
    end
    say(TAG .. ' candidatos (queda igual nas duas janelas de 300q): ' .. #hits .. '\n')
    for _, h in ipairs(hits) do
      say(string.format('%s CAND %06X queda=%d/300q -> 1 a cada %.1f quadros  valores %d/%d/%d\n',
          TAG, h.addr, h.d, 300 / h.d, h.v0, h.v1, h.v2))
    end
    local t = {}
    for _, h in ipairs(hits) do t[tostring(h.d)] = (t[tostring(h.d)] or 0) + 1 end
    for k, v in pairs(t) do say(TAG .. ' queda=' .. k .. ' count=' .. v .. '\n') end
    LOG:close(); manager.machine:exit()
  end
  if frame > 20000 then say(TAG .. ' TIMEOUT\n'); LOG:close(); manager.machine:exit() end
end)
say(TAG .. ' inicio\n')
