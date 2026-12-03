-- Dump dos campos de input do ssf2xjr1d (bancada: nomear botao certo nos cintos).
local OUT = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/ports.txt'
local f = io.open(OUT, 'w')
local n = 0
emu.register_frame_done(function()
  n = n + 1
  if n == 5 then
    for pid, port in pairs(manager.machine.ioport.ports) do
      f:write(pid .. '\n')
      for fid, fld in pairs(port.fields) do
        f:write('   ' .. fid .. '  (' .. fld.name .. ')\n')
      end
    end
    f:close()
    manager.machine:exit()
  end
end)
