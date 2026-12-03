-- Traço de boot: injeta o chip escolhido e registra o estado bruto a cada frame
-- nos primeiros 400 frames, para ver onde o V10 diverge do V9S.
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local CHIP = ({
  v10 = ROOT .. 'delivery/avalaunch_v10_reversal_pilot/ssf2xjdi_training.10',
  v9s = ROOT .. 'delivery/avalaunch_v9_shadow_UNTESTED/ssf2xjdi_training.10',
})[os.getenv('TRACE_CHIP') or 'v10']
local cpu = manager.machine.devices[':maincpu']
local p, o = cpu.spaces['program'], cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if o then o:write_direct_u16(a, v) end end
local raw = assert(io.open(CHIP, 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
-- TRACE_PATCH="3827f4:4e714e71"  (mesma sintaxe do diag)
for spec in (os.getenv('TRACE_PATCH') or ''):gmatch('[^;]+') do
  local a, h = spec:match('^(%x+):(%x+)$')
  if a and h then
    local base = tonumber(a, 16)
    for i = 1, #h, 4 do
      local word = h:sub(i, i + 3)
      if #word == 4 then poke16(base + (i - 1) // 2, tonumber(word, 16)) end
    end
    print(string.format('TRACE patch %s em %06X -> %04X', h, base, p:read_direct_u16(base)))
  end
end

local frame, prev = 0, nil
local LIMIT = tonumber(os.getenv('TRACE_FRAMES') or '400')
local counts = {}
emu.register_frame_done(function()
  frame = frame + 1
  local g = p:read_u16(0xff8008)
  if g ~= prev then
    print(string.format('TRACE f=%d global %04X->%04X magic=%04X bloco=%s', frame, prev or 0, g,
      p:read_u16(0xff795e),
      (function() local t = {} for a = 0xff7950, 0xff7963, 2 do t[#t + 1] = string.format('%04X', p:read_u16(a)) end return table.concat(t, ' ') end)()))
    prev = g
  end
  counts[g] = (counts[g] or 0) + 1
  if frame % 200 == 0 then
    print(string.format('TRACE f=%d global=%04X t=%04X magic=%04X bloco=%s op=%04X%04X',
      frame, g, p:read_u16(0xff8dce), p:read_u16(0xff795e),
      (function() local t = {} for a = 0xff7950, 0xff795f, 2 do t[#t + 1] = string.format('%04X', p:read_u16(a)) end return table.concat(t, ' ') end)(),
      p:read_u16(0xff7f00), p:read_u16(0xff7f02)))
  end
  if frame == LIMIT then
    local t = {}
    for k, v in pairs(counts) do t[#t + 1] = string.format('%04X:%d', k, v) end
    print('TRACE_RESUMO f=400 globais=' .. table.concat(t, ' '))
    print(string.format('TRACE_RESUMO entrada_vblank=%04X palavra0=%04X assinatura_v9s=%04X menu_flag=%02X',
      p:read_u16(0x380000), p:read_u16(0x380002), p:read_u16(0xff7f0e), p:read_u8(0xff7f07)))
    manager.machine:exit()
  end
end)
