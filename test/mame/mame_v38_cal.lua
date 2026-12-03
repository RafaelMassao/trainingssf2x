-- Sonda de CALIBRACAO: qual pagina de paleta a maquina usa para cada attr.
-- O modulo (modo DBG=0x5A) escreve uma escada de 32 tracos horizontais nos
-- registros 1000..1031 do banco B, com attr = 0..31, em x de tela 340 e y de
-- tela 30+4*p.  A partir daqui, a cada quadro pintamos a caneta 1 de cada
-- pagina com uma cor unica e, depois, tiramos a foto: o analizador procura a
-- cor observada na paleta real e devolve (attr -> pagina efetivamente usada).
-- Roda na tela de titulo mesmo, entao o hook do modulo ja esta vivo.
local CHIP = os.getenv('V37_CHIP') or
    '/home/ubuntu/work/ssf2x_analysis/delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10'
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/'
local TAG = os.getenv('V38_TAG') or 'v38cal'
os.execute('mkdir -p ' .. OUT)
local LOG = io.open(OUT .. TAG .. '.log', 'w')
local function say(s) LOG:write(s .. '\n'); LOG:flush() end

local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local opcodes = cpu.spaces['opcodes']
local function b(a) return prog:read_u8(a) end
local function w(a) return prog:read_u16(a) end
local function prog_w(a, v)
  prog:write_direct_u16(a, v)
  if opcodes then opcodes:write_direct_u16(a, v) end
end

local fh = io.open(CHIP, 'rb'); local raw = fh:read('*a'); fh:close()
for i = 1, #raw, 2 do prog_w(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end

local COL = {}
for p = 0, 31 do
  local r, g, bl = (p >> 0) & 3, (p >> 2) & 3, (p >> 4) & 3
  COL[p + 1] = 0xf000 | (((bl * 5) & 15) << 8) | (((g * 5) & 15) << 4) | ((r * 5) & 15)
end

local N0, N1 = 300, 340            -- janela da calibracao (~5 s depois do boot)
local n = 0
emu.register_frame_done(function()
  n = n + 1
  if n == N0 then
    prog:write_direct_u8(0xff7f72, 0x5a)
    say('DBG=0x5A escrito no quadro ' .. n)
  end
  if n > N0 and n <= N1 then
    for p = 0, 31 do
      prog_w(0x900000 + p * 32, 0xf000)
      prog_w(0x900000 + p * 32 + 2, COL[p + 1])
    end
    if n == N0 + 4 then
      local l = {}
      for i = 996, 1035 do
        local a = 0x708000 + i * 8
        if w(a + 4) == 0xf273 then
          l[#l + 1] = string.format('%d:%04X,%04X,%04X,%04X', i, w(a), w(a + 2), w(a + 4), w(a + 6))
        end
      end
      say('DBG agora=' .. b(0xff7f72) .. ' escada=' .. #l .. ' registros')
      say('ESCADA ' .. table.concat(l, ' '))
      local pl = {}
      for p = 0, 31 do pl[#pl + 1] = string.format('%d:%03X', p, w(0x900000 + p * 32 + 2)) end
      say('CALPAL ' .. table.concat(pl, ' '))
    end
    if n == N1 then
      manager.machine.screens[':screen']:snapshot(OUT .. TAG .. '.png')
      say('SNAP_OK ' .. TAG .. '.png no quadro ' .. n)
      LOG:close()
    end
  end
end)
say('cal iniciada TAG=' .. TAG .. ' janela ' .. N0 .. '..' .. N1)
