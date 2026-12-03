-- V40h: prova de conceito de BLOCKED SPRITES escrevendo objram pelo Lua.
-- Pergunta unica: existe grupo de 16 codes cujos azulejos sao interchangeaveis
-- (todos = linha horizontal, ou todos = linha vertical)?  Se sim, uma borda de
-- ate 256 px custa 1 registro em vez de 16, e o custo das caixas desaba.
local TAG = 'BLK'
local DIR = '/home/ubuntu/work/ssf2x_analysis/reversal_impl/qa/v37/blk'
local LOG = io.open(DIR .. '/blk.log', 'w')
local function say(s) LOG:write(s); LOG:flush() end
local cpu = manager.machine.devices[':maincpu']
local prog = cpu.spaces['program']
local scr = manager.machine.screens[':screen']
local ports = manager.machine.ioport.ports
local in2, in0 = ports[':IN2'], ports[':IN0']
local coin, s1 = in2.fields['Coin 1'], in2.fields['1 Player Start']
local p2s = in2.fields['2 Players Start']
local POOL = 0x701900
local NFRAME, snaps, tfight = 0, 0, nil

local function b(a) return prog:read_u8(a) end
local function w(a) return prog:read_u16(a) end

-- registro: [x|0xe000] [y] [code] [attr]   (sem biblioteca bit: campos nao se
-- sobrepoe, entao soma simples resolve)
local function rec(i, x, y, code, attr)
    local a = POOL + i * 8
    local xx = x % 1024
    prog:write_direct_u16(a + 0, 0xe000 + xx)
    prog:write_direct_u16(a + 2, y % 1024)
    prog:write_direct_u16(a + 4, code)
    prog:write_direct_u16(a + 6, attr)
end

-- nx-1 nos bits 8-11, ny-1 nos bits 12-15 (cps2.cpp:906-912)
local function blk(i, x, y, code, nx, ny)
    rec(i, x, y, code, 0x0f + (nx - 1) * 256 + (ny - 1) * 4096)
end

local function card()
    local y = 40
    rec(0, 40, y, 0xf273, 0x0f)             -- referencia horizontal
    blk(1, 96, y, 0xf270, 8, 1)             -- run 8x1 base 0xf270
    blk(2, 236, y, 0xf273, 8, 1)            -- run 8x1 base 0xf273 (desalinhado)
    y = y + 24
    blk(3, 40, y, 0xf270, 16, 1)            -- run 16x1 = 256 px
    blk(4, 300, y, 0xf273, 16, 1)
    y = y + 24
    rec(5, 40, y, 0xf2a8, 0x0f)             -- referencia vertical
    blk(6, 96, y, 0xf2a0, 1, 8)
    blk(7, 126, y, 0xf2a8, 1, 8)
    blk(8, 156, y, 0xf2a0, 1, 16)
    for k = 0, 15 do rec(9 + k, 24 + k * 24, 150, 0xf270 + k, 0x0f) end
    for k = 0, 15 do rec(25 + k, 24 + k * 24, 180, 0xf2a0 + k, 0x0f) end
    for k = 0, 7 do rec(41 + k, 24 + k * 32, 210, 0xf200 + k * 0x10, 0x0f) end
end

emu.register_frame_done(function()
    NFRAME = NFRAME + 1
    if NFRAME == 1100 then coin:set_value(1) end
    if NFRAME == 1104 then coin:clear_value() end
    if NFRAME == 1120 then coin:set_value(1) end
    if NFRAME == 1124 then coin:clear_value() end
    if NFRAME == 1160 then s1:set_value(1) end
    if NFRAME == 1168 then s1:clear_value() end
    if NFRAME == 1240 then p2s:set_value(1) end
    if NFRAME == 1248 then p2s:clear_value() end
    if NFRAME == 1250 then prog:write_u8(0xff87df, 10); prog:write_u8(0xff8bdf, 10) end
    if w(0xff8008) == 0x0a then
        if not tfight then
            tfight = NFRAME
            prog:write_u8(0xff7f06, 0); prog:write_u8(0xff7f37, 0)
            say(TAG .. ' LUTA ' .. tfight .. '\n')
        end
        if NFRAME > tfight + 60 then
            card()
            if snaps < 3 then
                snaps = snaps + 1
                scr:snapshot(string.format('%s/b%02d.png', DIR, snaps))
                say(TAG .. ' snap ' .. snaps .. ' n=' .. NFRAME .. '\n')
            else
                say(TAG .. ' FIM\n'); LOG:close(); manager.machine:exit()
            end
        end
    end
    if NFRAME == 1400 or NFRAME == 2600 or NFRAME == 5000 then
        card()
        scr:snapshot(string.format('%s/x%04d.png', DIR, NFRAME))
        say(TAG .. ' x' .. NFRAME .. ' luta=' .. w(0xff8008) .. ' state=' .. w(0xff8000) .. '\n')
    end
    if NFRAME % 600 == 0 then say(TAG .. ' n=' .. NFRAME .. ' luta=' .. w(0xff8008) .. '\n') end
    if NFRAME > 9000 then say(TAG .. ' TIMEOUT luta=' .. w(0xff8008) .. '\n'); LOG:close(); manager.machine:exit() end
end)

say(TAG .. ' inicio\n')
