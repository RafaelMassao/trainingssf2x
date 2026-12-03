-- V20 PROBE 12 - tentar ler a lista de objetos por outro caminho
--
-- O janela 0x700000 e so escrita no espaco program (reads dao 0). Se a RAM de
-- objetos morar numa region compartilhada ("share1" e o nome classico do CPS),
-- eu consigo LER a lista: ai vejo os registros do HUD nativo (barras de vida,
-- timer) e descubro o codigo de tile solido, o atributo e o pitch correto --
-- sem achismo. Tambem testo o espaco 'io' e o 'program' em 0x900000.
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local regs = manager.machine.memory.regions
local function try(desc, fn)
  local ok, res = pcall(fn)
  print(string.format('V20Z %-34s ok=%s res=%s\n', desc, tostring(ok), tostring(res)))
  return ok, res
end

try("regions['share1']", function() return regs['share1'] end)
try("regions['shared1']", function() return regs['shared1'] end)
try("regions['maincpu_shar']", function() return regs['maincpu_shar'] end)
try("regions length", function() return regs:length() end)
try("regions[':share1']", function() return regs[':share1'] end)

local sh = nil
for _, nome in ipairs({ 'share1', 'shared1', 'cps_obj', 'objects' }) do
  local ok, r = pcall(function() return regs[nome] end)
  if ok and r then sh = r; print('V20Z region encontrada: ' .. nome .. '\n'); break end
end

local function hexdump(nome, data, n)
  local f = io.open('/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v20/' .. nome, 'w')
  if not f then print('V20Z sem arquivo ' .. nome .. '\n'); return end
  for i = 0, n - 1, 16 do
    local s = string.format('%06X ', i)
    for k = 0, 15 do
      local ok, v = pcall(function() return data:read_u8(i + k) end)
      s = s .. (ok and string.format('%02X ', v) or '-- ')
    end
    f:write(s .. '\n')
  end
  f:close()
  print('V20Z dump escrito: ' .. nome .. '\n')
end

if sh then
  hexdump('objs_share1.hex', sh, 0x8000)
else
  print('V20Z sem region de objetos\n')
end

-- alternativas no espaco program
for _, base in ipairs({ 0x700000, 0x708000, 0x900000, 0xf00000, 0x200000 }) do
  local vs = {}
  for k = 0, 15 do
    local ok, v = pcall(function() return prog:read_u8(base + k) end)
    vs[#vs + 1] = ok and string.format('%02X', v) or 'xx'
  end
  print(string.format('V20Z program %06X: %s\n', base, table.concat(vs, ' ')))
end

-- region de ROM do programa, para comparar
try("regions['maincpu.program']", function()
  local r = regs['maincpu.program']
  return r and r:length()
end)
print('V20Z FIM\n')
emu.register_frame_done(function()
  if manager.machine.frame_count > 30 then manager.machine:exit() end
end)
