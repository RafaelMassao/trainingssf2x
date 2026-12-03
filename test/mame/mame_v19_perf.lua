-- V19 PERF: quanto o ghost custa em ciclo de 68k dentro de cada estado?
--
-- Com -nothrottle o MAME anda o mais rapido que o host permite, e a vazao
-- (tempo de maquina / tempo de host) e proporcional ao numero de instrucoes 68k
-- executadas por segundo.  Mede-se a vazao em fases com o MESMO trabalho de jogo,
-- mudando so o estado do ghost.  Queda de vazao = ciclo comido = slow down na
-- placa real (e no emulador, onde o usuario viu a queda).
--
-- Fases:
--   P0 parado, sem record                        (referencia)
--   P1 GRAVANDO, manche em neutro                (custo do gravador + banner)
--   P2 GRAVANDO, sequencia de golpes             (gravador com acao)
--   P3 TOCANDO em loop essa gravacao             (custo do replay)
--   P4 parado de novo                            (referencia, confere deriva)
--   P5 SEM ghost tocando a mesma sequencia       (controle de acao)
local ROOT = '/home/ubuntu/work/ssf2x_analysis/'
local cpu = manager.machine.devices[':maincpu']
local p = cpu.spaces['program']
local _o = cpu.spaces['opcodes']
local function poke16(a, v) p:write_direct_u16(a, v); if _o then _o:write_direct_u16(a, v) end end
local raw = assert(io.open(ROOT .. 'delivery/avalaunch_v11_reversal_pilot/ssf2xjdi_training.10', 'rb')):read('*a')
for i = 1, #raw, 2 do poke16(0x380000 + i - 1, raw:byte(i + 1) * 256 + raw:byte(i)) end
assert(p:read_direct_u16(0x782a0) == 0x4ef9, 'ROM3 sem hook')

local ports = manager.machine.ioport.ports
local in0, in2 = ports[':IN0'], ports[':IN2']
local coin, s1, s2 = in2.fields['Coin 1'], in2.fields['1 Player Start'], in2.fields['2 Players Start']
local P1R, P1D = in0.fields['P1 Right'], in0.fields['P1 Down']
local P1MP = in0.fields['P1 Button 2']
local P1HP = in0.fields['P1 Button 3']
local GH = { STATE = 0xff3002, FLAGS = 0xff3003, ERR = 0xff3004, LEN = 0xff3006,
             POS = 0xff3008, SEQ = 0xff300c }
local function bt(a) return p:read_u8(a) end
local function wd(a) return p:read_u16(a) end
local function putb(a, v) p:write_u8(a, v); p:write_direct_u8(a, v) end

local HAVE_CLOCK = (type(os) == 'table' and type(os.clock) == 'function')
local function oval() return nil end
local function hostsec() return HAVE_CLOCK and os.clock() or 0 end

local Q = {}
local function at(f, fn) Q[#Q + 1] = { f = f, fn = fn } end
local function tap(f)                                  -- PLIM de 4 frames
  at(f, function() coin:set_value(1) end)
  at(f + 4, function() coin:clear_value() end)
end
local function pair(f) tap(f); tap(f + 8) end          -- PLIM-PLIM = gravar
local function key(k, f, on, d)
  at(f, function() k:set_value(on and 1 or 0) end)
  if d then at(f + d, function() k:set_value(0) end) end
end

-- a mesma sequencia, seja ela gravada pelo ghost ou tocada ao vivo
local function seq(off)
  key(P1R, off + 20, true); key(P1R, off + 110, false)
  key(P1MP, off + 130, true, 8); key(P1MP, off + 170, true, 8); key(P1MP, off + 210, true, 8)
  key(P1HP, off + 250, true, 8)
  key(P1D, off + 300, true); key(P1MP, off + 330, true, 8); key(P1D, off + 380, false)
  key(P1R, off + 420, true); key(P1R, off + 510, false)
  key(P1HP, off + 540, true, 8)
end

local L = 600
local plan = {
  { n = 'P0_parado',              d = L },
  { n = 'P1_gravando_neutro',     d = L },
  { n = 'P2_gravando_sequencia',  d = L },
  { n = 'P3_tocando_loop',        d = 2 * L },
  { n = 'P4_parado',              d = L },
  { n = 'P5_vivo_sem_ghost',      d = L },
}
local frame, t0, pi, ps_f, ps_e, ps_r, seq0 = 0, nil, 1, nil, nil, nil, 0

local function mtime()
  -- tempo de maquina = vblank/60 ; tempo de host = os.clock() (CPU do processo)
  return frame / 60.0, hostsec()
end

emu.register_frame_done(function()
  frame = frame + 1
  for j = #Q, 1, -1 do
    if frame >= Q[j].f then Q[j].fn(); table.remove(Q, j) end
  end

  if t0 == nil then
    if frame == 1100 or frame == 1120 then tap(frame) end
    if frame == 1160 then key(s1, frame, true, 8) end
    if frame == 1240 then key(s2, frame, true, 8); putb(0xff87df, 0x0a); putb(0xff8bdf, 0x0a) end
    if wd(0xff8008) == 0x0a and frame > 3200 then
      t0 = frame
      io.write(string.format('V19PF LUTA f=%d os.clock disponivel=%s\n', frame, tostring(HAVE_CLOCK)))
      io.flush()
      if not HAVE_CLOCK then io.write('V19PF SEM_HOST_CLOCK\n'); manager.machine:exit() end
      ps_f, ps_e, ps_r = frame, frame / 60.0, hostsec()
    end
    if frame > 40000 then io.write('V19PF FAIL_NOFIGHT\n'); manager.machine:exit() end
    return
  end

  local rel = frame - t0
  local acc, start = 0, nil
  for k = 1, pi - 1 do acc = acc + plan[k].d end
  start = acc
  if rel == start then ps_f, ps_e, ps_r, seq0 = frame, frame / 60.0, hostsec(), wd(GH.SEQ) end
  -- eventos de borda de cada fase
  if rel == start then
    local nm = plan[pi].n
    if nm == 'P1_gravando_neutro' then pair(frame) end
    if nm == 'P2_gravando_sequencia' then seq(frame) end
    if nm == 'P3_tocando_loop' then putb(GH.FLAGS, 1); tap(frame) end
    if nm == 'P4_parado' then tap(frame + 2) end
    if nm == 'P5_vivo_sem_ghost' then putb(GH.FLAGS, 0); seq(frame) end
  end

  if rel == start + plan[pi].d then
    local dme, dhr = (frame / 60.0) - ps_e, hostsec() - ps_r
    local vbl = plan[pi].d
    local vaz = (dhr > 0) and (dme / dhr) or 0
    local sq = wd(GH.SEQ)
    io.write(string.format(
        'V19PF %-20s vblank=%d maquina_s=%.3f host_s=%.3f vazao=%.4f '
        .. 'gh_seq+=%d state=%d len=%d pos=%d err=%d\n',
        plan[pi].n, vbl, dme, dhr, vaz, sq - seq0,
        bt(GH.STATE), wd(GH.LEN), wd(GH.POS), bt(GH.ERR)))
    io.flush()
    pi = pi + 1
    if pi > #plan then io.write('V19PF FIM\n'); io.flush(); manager.machine:exit() end
  end
end)
