-- V53h: despejar a regiao "gfx" JA DECODIFICADA do MAME para o Python achar o
-- codigo real (passo 1024 no layout 16x16) dos azulejos que assamos no atlas.
local function dump(kind)
  local r = machine.region("gfx")
  if not r then print('V53h sem regiao gfx') return end
  print(string.format('V53h region size=%d', r.size))
  local blob = nil
  if kind == 'decoded' and r.decoded_contents then
    blob = r:decoded_contents()
  elseif r.raw_contents then
    blob = r:raw_contents()
  end
  if not blob then
    print('V53h API de conteudo indisponivel; metodos:')
    for k, v in pairs(r) do print('  ' .. tostring(k) .. ' = ' .. type(v)) end
    return
  end
  local p = '/tmp/gfx_' .. kind .. '.bin'
  local f = io.open(p, 'wb')
  f:write(blob)
  f:close()
  print(string.format('V53h dump %s %d bytes -> %s', kind, #blob, p))
end

emu.register_first(function()
  dump('decoded')
  emu.exit()
end)
