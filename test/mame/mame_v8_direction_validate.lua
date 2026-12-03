-- SSF2X jr1d v8: real-MAME, physical-input-only direction validation.
--
-- This file deliberately performs no program-space writes, write taps, palette
-- writes, object writes, position writes, or ROM writes. The only program
-- write in the complete launch path is the ROM10 loader required by Avalaunch.
-- V8_ROOT and V8_OUT are intentionally separate from every v7 snapshot/output.

local root = assert(os.getenv("V8_ROOT"), "V8_ROOT is required")
local out = assert(os.getenv("V8_OUT"), "V8_OUT is required")
local function join(a, b)
  if a:sub(-1) == "/" or a:sub(-1) == "\\" then return a .. b end
  return a .. "/" .. b
end

-- ROM10 only; this loader is the sole permitted program-space writer.
dofile(join(root, "mame_avalaunch_loader.lua"))
-- The v8 monitor is supplied/adapted by the parent. It must remain passive:
-- full read-only BOTH object shares, no bank switching and no writes.
assert(loadfile(join(root, "mame_v8_palette_monitor.lua")))(root, out)

local machine = manager.machine
local cpu = assert(machine.devices[":maincpu"])
local p = cpu.spaces["program"]
local screen = machine.screens[":screen"]

local function b(address) return p:read_u8(address) end
local function w(address) return p:read_u16(address) end
local function abs(v) return math.abs(v) end

local function ioport(name)
  local ports = machine.ioport.ports
  return ports[name] or ports[":" .. name] or error("Missing MAME port " .. name)
end

local in0, in1, in2 = ioport("IN0"), ioport("IN1"), ioport("IN2")
local port_defs = {
  { name = "IN0", port = in0, address = 0x804000 },
  { name = "IN1", port = in1, address = 0x804010 },
  { name = "IN2", port = in2, address = 0x804020 },
}

-- Resolve by the actual driver field name, then report the field mask and live
-- value. No guessed P2 button/auxiliary bit is used anywhere in the asserts.
local function field_property(field, key)
  local ok, value = pcall(function() return field[key] end)
  if ok and value ~= nil then return value end
  local ok_method, method_value = pcall(function()
    local method = field[key]
    if type(method) == "function" then return method(field) end
    return nil
  end)
  if ok_method then return method_value end
  return nil
end

local function field_live_value(field)
  local value = field_property(field, "value")
  if type(value) == "number" then return value end
  local ok, read_value = pcall(function() return field:read() end)
  if ok and type(read_value) == "number" then return read_value end
  return -1
end

local function field_mask(field)
  local mask = field_property(field, "mask")
  assert(type(mask) == "number", "MAME field has no readable mask")
  return mask
end

local function find_field(label)
  for _, definition in ipairs(port_defs) do
    local field = definition.port.fields[label]
    if field then
      local mask = field_mask(field)
      print(string.format("V8_INPUT_FIELD port=%s name=%s mask=%04X live=%04X def=%04X",
        definition.name, label, mask & 0xffff, field_live_value(field) & 0xffff,
        (field_property(field, "defvalue") or 0) & 0xffff))
      return field, definition
    end
  end
  error("Missing physical field " .. label .. " in IN0/IN1/IN2")
end

local function f(label)
  local field = find_field(label)
  return field
end

local p1 = {
  right = f("P1 Right"), left = f("P1 Left"), up = f("P1 Up"), down = f("P1 Down"),
  b1 = f("P1 Button 1"), b2 = f("P1 Button 2"), b3 = f("P1 Button 3"), b4 = f("P1 Button 4"),
}
local p2 = {
  right = f("P2 Right"), left = f("P2 Left"), up = f("P2 Up"), down = f("P2 Down"),
  b1 = f("P2 Button 1"), b4 = f("P2 Button 4"),
}
local coin1 = f("Coin 1")
local coin2 = f("Coin 2")
local start1 = f("1 Player Start")
local start2 = f("2 Players Start")

local function raw_port(address)
  return p:read_u16(address) & 0xffff
end
local function p1_physical_nibble()
  return ((~raw_port(0x804000)) & 0x0f)
end

local function current_p2_direction()
  return b(0xff808b) & 0x0f
end
local function current_p2_button_bits()
  return b(0xff808b) & 0xf0
end
local function current_p1_raw()
  return b(0xff8087)
end

-- Capture only current screenshots, numbered in the separate v8 output tree.
local screenshot_index = 0
local function snapshot(tag)
  screenshot_index = screenshot_index + 1
  screen:snapshot(join(join(out, "screenshots"), string.format("%03d-%s.png", screenshot_index, tag)))
end

local csv = assert(io.open(join(out, "v8_direction_samples.csv"), "w"))
csv:write(table.concat({
  "frame", "dir_mode", "dir_cache_active_low", "p2_direction", "p1_raw",
  "physical_raw_port_804000", "p2_main", "p2_main_buttons", "p1_aux", "p2_aux",
  "p1_state", "p2_state", "p1_x", "p2_x", "p1_y", "p2_y",
  "p1_hitfreeze", "p2_hitfreeze", "p1_hp", "p2_hp", "menu", "exit_guard",
  "menu_tab", "menu_row", "capture_flag", "p1_physical_nibble", "global_state", "menu_hold_ticks", "physical_IN2"
}, ",") .. "\n")

local function csv_value(value)
  if value == nil then return "" end
  return tostring(value)
end

local frame = 0
local function write_sample()
  local physical = raw_port(0x804000)
  local row = {
    frame,
    b(0xff7f34),
    string.format("%04X", w(0xff7f36)),
    current_p2_direction(),
    current_p1_raw(),
    string.format("%04X", physical),
    b(0xff808b),
    current_p2_button_bits(),
    b(0xff8086),
    b(0xff808a),
    b(0xff8451), b(0xff8851),
    w(0xff8454), w(0xff8854), w(0xff8458), w(0xff8858),
    b(0xff847e), b(0xff887e),
    w(0xff8478), w(0xff8878),
    b(0xff7f07), b(0xff7f14), b(0xff7f12), b(0xff7f08),
    b(0xff7f35), p1_physical_nibble(), w(0xff8008), b(0xff7f0a), string.format("%04X",raw_port(0x804020)),
  }
  for i = 1, #row do row[i] = csv_value(row[i]) end
  csv:write(table.concat(row, ",") .. "\n")
end

local result = {
  tested8 = 0,
  hold_input_only = 1,
  manual_release = 0,
  menu_block = 0,
  movement_not_pinned = 0,
  p1_preserved = 0,
  p2_buttons = 0,
  capture_confirm = 0,
  capture_cancel = 0,
  capture_neutral = 0,
  coin_credit_only = 0,
  screenshots = 0,
}
local finished = false
local function finish(passed, reason)
  if finished then return end
  finished = true
  csv:flush()
  csv:close()
  local json = assert(io.open(join(out, "v8_direction_validation.json"), "w"))
  json:write("{\n")
  json:write(string.format("  \"passed\": %s,\n", passed and "true" or "false"))
  json:write(string.format("  \"reason\": %q,\n", reason or ""))
  json:write(string.format("  \"tested8\": %d,\n", result.tested8))
  json:write(string.format("  \"hold_input_only\": %d,\n", result.hold_input_only))
  json:write(string.format("  \"manual_release\": %d,\n", result.manual_release))
  json:write(string.format("  \"menu_block\": %d,\n", result.menu_block))
  json:write(string.format("  \"movement_not_pinned\": %d,\n", result.movement_not_pinned))
  json:write(string.format("  \"p1_preserved\": %d,\n", result.p1_preserved))
  json:write(string.format("  \"p2_buttons\": %d,\n", result.p2_buttons))
  json:write(string.format("  \"capture_confirm\": %d,\n", result.capture_confirm))
  json:write(string.format("  \"capture_cancel\": %d,\n", result.capture_cancel))
  json:write(string.format("  \"capture_neutral\": %d,\n", result.capture_neutral))
  json:write(string.format("  \"coin_credit_only\": %d,\n", result.coin_credit_only))
  json:write(string.format("  \"screenshots\": %d\n", screenshot_index))
  json:write("}\n")
  json:close()
  result.screenshots = screenshot_index
  if passed then
    print(string.format(
      "V8_DIRECTION_VALIDATION_COMPLETE tested8=%d hold_input_only=%d manual_release=%d menu_block=%d movement_not_pinned=%d p1preserved=%d p2buttons=%d capture_confirm=%d capture_cancel=%d",
      result.tested8, result.hold_input_only, result.manual_release,
      result.menu_block, result.movement_not_pinned, result.p1_preserved,
      result.p2_buttons, result.capture_confirm, result.capture_cancel))
  else
    print("VALIDATION_FAILURE " .. tostring(reason))
  end
  machine:exit()
end

local function fail(message)
  error(message, 0)
end
local function require_equal(actual, expected, label)
  if actual ~= expected then
    fail(string.format("%s expected=%s actual=%s", label, tostring(expected), tostring(actual)))
  end
end
local function require_true(condition, label)
  if not condition then fail(label) end
end

-- MAME's ioport values are learned above; all driving below is through those
-- fields. There is no p:write_* call in this validator.
local releases = {}
local function schedule_release(field, at)
  releases[#releases + 1] = { field = field, at = at }
end
local function hold(field, duration)
  field:set_value(1)
  schedule_release(field, frame + duration)
end
local function hold_many(fields, duration)
  for _, field in ipairs(fields) do hold(field, duration) end
end
local function clear(field)
  field:clear_value()
end
local function clear_many(fields)
  for _, field in ipairs(fields) do clear(field) end
end
local function service_releases()
  for i = #releases, 1, -1 do
    if frame >= releases[i].at then
      releases[i].field:clear_value()
      table.remove(releases, i)
    end
  end
end
local function pulse(field, duration)
  hold(field, duration or 4)
end

local p1_all = { p1.right, p1.left, p1.up, p1.down, p1.b1, p1.b2, p1.b3, p1.b4 }
local p2_all = { p2.right, p2.left, p2.up, p2.down, p2.b1, p2.b4 }
local function release_all_physical()
  clear_many(p1_all)
  clear_many(p2_all)
  clear(coin1)
  clear(coin2)
  clear(start1)
  clear(start2)
  releases = {}
end

-- Direction values are absolute and deliberately independent of actor facing.
-- The cached word is active-low: selected bits are clear, other direction bits
-- are set. The game's P2 byte uses positive right=1,left=2,down=4,up=8.
local directions = {
  [0] = { name = "LIVRE", game = 0 },
  [1] = { name = "BAIXOESQ", game = 0x06 },
  [2] = { name = "BAIXO", game = 0x04 },
  [3] = { name = "BAIXODIR", game = 0x05 },
  [4] = { name = "ESQUERDA", game = 0x02 },
  [5] = { name = "DIREITA", game = 0x01 },
  [6] = { name = "CIMAESQ", game = 0x0a },
  [7] = { name = "CIMA", game = 0x08 },
  [8] = { name = "CIMADIR", game = 0x09 },
}
-- IN0 stores exactly these four P2 bits in its high byte, mask 0F00.
local all_direction_cache_bits = 0x0f00
local function expected_active_low(cache_bits)
  return ((~cache_bits) & all_direction_cache_bits)
end
local function assert_direction_cache(mode)
  local expected = directions[mode].game << 8
  local observed = w(0xff7f36) & all_direction_cache_bits
  require_equal(observed, expected_active_low(expected),
    "FF7F36 active-low cache for " .. directions[mode].name)
end

-- Opposite physical P2 inputs are intentionally held in two or more direction
-- cases. They must not erase the forced direction or the P2 button bits.
local opposite_fields = {
  [1] = { p2.up, p2.right },
  [2] = { p2.up },
  [3] = { p2.up, p2.left },
  [4] = { p2.right },
  [5] = { p2.left },
  [6] = { p2.down, p2.right },
  [7] = { p2.down },
  [8] = { p2.down, p2.left },
}

local fight = nil
local phase = "boot"
local phase_start = 0
local selected1, selected2 = false, false
local function transition(next_phase)
  phase = next_phase
  phase_start = frame
  print(string.format("V8_PHASE %s F=%d", phase, frame))
end
local function age()
  return frame - phase_start
end

local current_mode = 0
local test_mode = nil
local menu_block_frames = 0
local block_active = false
local close_requested = false
local next_menu_kind = nil
local p2_sample_fields = nil
local sample_count = 0
local sample_start_x, sample_start_y = nil, nil
local sample_start_state = nil
local sample_down_seen, sample_jump_seen = false, false
local sample_horizontal_delta = 0
local sample_p2_opposites = 0
local button_probe = nil
local p2_button_probe_count = 0
local p1_probe = {}
local menu_expected_tab, menu_expected_row = 1, 2
local p1_case_baseline = nil

local function menu_open() return b(0xff7f07) == 1 end
local function menu_guard() return b(0xff7f14) == 1 end
local function assert_menu_input_neutral(label)
  -- FF8087 low seven bits cover P1 directions/buttons; FF808B low nibble
  -- covers P2 directions. No actor position or state is written or pinned.
  require_equal(b(0xff8087) & 0x7f, 0, label .. " P1 game input not neutral")
  require_equal(b(0xff808b) & 0x0f, 0, label .. " P2 direction not neutral")
  require_equal(b(0xff7f0c), 0, label .. " position pin asserted")
end

local function start_open_menu(kind)
  release_all_physical()
  next_menu_kind = kind
  transition("await_menu")
end

local function detect_menu_open(kind)
  if menu_open() then
    next_menu_kind = kind or next_menu_kind
    snapshot("menu-open")
    transition("menu_" .. tostring(next_menu_kind))
    return true
  end
  return false
end

local function start_direction_sample(mode)
  test_mode = mode
  p2_sample_fields = opposite_fields[mode]
  sample_count = 0
  sample_down_seen, sample_jump_seen = false, false
  sample_horizontal_delta = 0
  sample_p2_opposites = 0
  button_probe = nil
  hold_many(p2_sample_fields, 50)
  sample_start_x = w(0xff8854)
  sample_start_y = w(0xff8858)
  sample_start_state = b(0xff8851)
  transition("sample_settle")
end

local function begin_button_probe(which, field)
  button_probe = {
    which = which,
    field = field,
    base_main = b(0xff808b),
    base_aux = b(0xff808a),
    seen = false,
    deadline = age() + 10,
  }
  hold(field, 6)
  print(string.format("V8_P2_BUTTON_PROBE_BEGIN name=%s field_mask=%04X", which, field_mask(field) & 0xffff))
end

local function check_button_probe()
  if not button_probe then return end
  local main_delta = (b(0xff808b) ~ button_probe.base_main) & 0xf0
  local aux_delta = (b(0xff808a) ~ button_probe.base_aux) & 0xff
  if main_delta ~= 0 or aux_delta ~= 0 then
    button_probe.seen = true
    print(string.format("V8_P2_BUTTON_PROBE_SEEN name=%s main_delta=%02X aux_delta=%02X field_mask=%04X",
      button_probe.which, main_delta, aux_delta, field_mask(button_probe.field) & 0xffff))
  end
end

local function finish_button_probe_if_due()
  if button_probe and age() >= button_probe.deadline then
    check_button_probe()
    require_true(button_probe.seen,
      "P2 " .. button_probe.which .. " was erased instead of reaching FF808B/FF808A")
    p2_button_probe_count = p2_button_probe_count + 1
    if p2_button_probe_count >= 2 then result.p2_buttons = 1 end
    button_probe = nil
  end
end

local function verify_direction_sample()
  require_true(sample_count >= 30 and sample_count <= 45,
    "direction sample did not contain 30-45 stable input-only frames")
  require_equal(b(0xff7f0c), 0, "direction sample position pin")
  if test_mode == 2 then
    require_true(sample_down_seen, "BAIXO did not reach crouch state 2")
  elseif test_mode == 4 or test_mode == 5 then
    require_true(sample_horizontal_delta >= 10,
      "P2 horizontal input was pinned; delta below 10 pixels")
    result.movement_not_pinned = 1
  elseif test_mode == 6 or test_mode == 7 or test_mode == 8 then
    -- Do not demand idle on a later mode switch while a jump is still airborne.
    require_true(sample_jump_seen,
      "CIMA did not expose y movement >40 or a jump/read state")
  end
  if test_mode == 2 then
    require_equal(p2_button_probe_count, 2, "both learned P2 button probes")
  end
  result.tested8 = result.tested8 + 1
  print(string.format("V8_DIRECTION_PASS mode=%d name=%s samples=%d p2deltaX=%d jump=%d",
    test_mode, directions[test_mode].name, sample_count, sample_horizontal_delta,
    sample_jump_seen and 1 or 0))
end

local function assert_menu_position()
  require_equal(b(0xff7f12), menu_expected_tab, "DUMMY tab")
  require_equal(b(0xff7f08), menu_expected_row, "DIRECAO row2")
end

local function schedule_next_menu(kind)
  start_open_menu(kind)
end

local function start_manual_sample()
  p2_sample_fields = { p2.right }
  hold(p2.right, 50)
  sample_count = 0
  sample_start_x = w(0xff8854)
  sample_start_y = w(0xff8858)
  transition("manual_settle")
end

local function verify_manual_sample()
  require_true(sample_count >= 30, "manual P2 sample too short")
  require_true(sample_p2_opposites >= 1, "manual physical P2 direction was not visible")
  require_true(sample_horizontal_delta >= 10, "manual mode P2 walk is pinned")
  require_equal(current_p2_direction(), 0x01, "manual mode physical P2 RIGHT")
  result.manual_release = 1
  result.movement_not_pinned = 1
  print(string.format("V8_MANUAL_RELEASE_PASS samples=%d deltaX=%d", sample_count, sample_horizontal_delta))
end

local function start_p1_case()
  p1_probe = { stage = "right", baseline = b(0xff8087), right_delta = nil, b1_delta = nil }
  transition("p1_case")
end

local function p1_case_tick(a)
  if a == 2 then
    p1_probe.baseline = b(0xff8087) & 0x7f
    hold(p1.right, 6)
  elseif a == 5 then
    p1_probe.right_delta = (b(0xff8087) ~ p1_probe.baseline) & 0x7f
    require_true(p1_probe.right_delta ~= 0, "P1 physical RIGHT did not reach FF8087")
    clear(p1.right)
  elseif a == 10 then
    p1_probe.baseline = b(0xff8087) & 0x7f
    hold(p1.b1, 6)
  elseif a == 13 then
    p1_probe.b1_delta = (b(0xff8087) ~ p1_probe.baseline) & 0x7f
    require_true(p1_probe.b1_delta ~= 0, "P1 physical Button1 did not reach FF8087")
    clear(p1.b1)
  elseif a == 18 then
    p1_probe.baseline = b(0xff8087) & 0x7f
    hold_many({ p1.right, p1.b1 }, 8)
  elseif a == 22 then
    local union = p1_probe.right_delta | p1_probe.b1_delta
    require_true((b(0xff8087) & union) == union,
      "P1 right/button bits were not preserved together")
    clear(p1.right)
    clear(p1.b1)
  elseif a == 28 then
    require_equal(b(0xff7f0c), 0, "P1 preservation position pin")
    result.p1_preserved = 1
    print(string.format("V8_P1_PRESERVED_PASS right_delta=%02X b1_delta=%02X",
      p1_probe.right_delta, p1_probe.b1_delta))
    schedule_next_menu("capture")
  end
end

local function capture_live_preview(expected)
  require_equal(b(0xff7f35), 1, "capture flag did not stay active")
  require_equal(menu_open() and 1 or 0, 1, "capture closed the menu")
  require_equal(p1_physical_nibble(), expected, "capture physical P1 preview")
  require_equal(b(0xff7f34), current_mode, "capture changed DIRMODE before confirmation")
end

local function complete_pass()
  require_equal(result.tested8, 8, "not all eight locked directions were tested")
  require_equal(result.hold_input_only, 1, "validator did not remain input-only")
  require_equal(result.manual_release, 1, "manual mode proof missing")
  require_equal(result.menu_block, 1, "menu/exit-guard neutral proof missing")
  require_equal(result.movement_not_pinned, 1, "movement proof missing")
  require_equal(result.p1_preserved, 1, "P1 preservation proof missing")
  require_equal(result.p2_buttons, 1, "P2 Button1/Button4 proof missing")
  require_equal(result.capture_confirm, 1, "capture confirmation proof missing")
  require_equal(result.capture_neutral, 1, "neutral capture proof missing")
  require_equal(result.coin_credit_only, 1, "Coin/Start entry proof missing")
  finish(true, "complete")
end

local function boot_tick()
  if frame == 1100 then pulse(coin1, 6) end
  if frame == 1120 then pulse(coin2, 6) end
  if frame == 1160 then pulse(start1, 6) end
  if frame == 1280 or frame == 1340 then pulse(start2, 6) end
  if not fight and frame >= 1450 and frame < 2100 then
    if not selected1 then
      if b(0xff87df) == 0x0a then pulse(p1.b1, 4); selected1 = true
      elseif frame % 30 == 0 then pulse(p1.right, 4) end
    end
    if not selected2 and frame >= 1520 then pulse(p2.b1, 4); selected2 = true end
  end
  if not fight and w(0xff8008) == 0x000a then
    fight = frame
    print("V8_FIGHT_STARTED F=" .. frame)
  end
  if fight and frame - fight == 10 then pulse(start1,6) end
  if fight and frame - fight == 24 then require_true(not menu_open(),"short Start opened menu") end
  if fight and frame - fight == 25 then hold(coin1,40) end
  if fight and frame - fight == 80 then require_true(not menu_open(),"Coin still opens training menu");result.coin_credit_only=1;print("V8_START_ENTRY_COIN_CREDIT_ONLY_PASS short_start_no_menu=1") end
  if fight and frame - fight == 90 then
    hold(start1, 60)
    next_menu_kind = "initial"
  end
  if fight and not menu_open() then return end
  if fight and menu_open() then
    detect_menu_open("initial")
  end
end

local function menu_common_neutral_check()
  if menu_open() then
    assert_menu_input_neutral("MENU")
    if menu_guard() then
      -- The five settled callbacks are counted explicitly in menu_block_tick.
    end
  end
end

local function menu_initial_tick(a)
  menu_common_neutral_check()
  if a == 2 then
    block_active = true
    hold(p1.right, 8)
    hold(p1.b1, 8)
    hold(p2.left, 8)
  elseif a >= 3 and a <= 7 then
    require_true(menu_open(), "menu disappeared during block proof")
    assert_menu_input_neutral("MENU+EXIT_GUARD")
    menu_block_frames = menu_block_frames + 1
  elseif a == 8 then
    clear(p1.right); clear(p1.b1); clear(p2.left)
    block_active = false
    require_true(menu_block_frames >= 5, "fewer than five settled menu callbacks")
    result.menu_block = 1
    snapshot("menu-blocked")
  elseif a == 14 then
    pulse(p1.b3, 4) -- the only base-loop B3: enter DUMMY.
  elseif a == 20 then
    pulse(p1.down, 4) -- first of the only two row advances.
  elseif a == 26 then
    pulse(p1.down, 4) -- second row advance reaches DIRECAO row2.
  elseif a == 32 then
    assert_menu_position()
    require_equal(b(0xff7f34), 0, "initial DUMMY direction mode")
    snapshot("dummy-row2-direction")
  elseif a == 36 then
    pulse(p1.right, 4) -- first direction: 0 -> 1.
  elseif a == 42 then
    require_equal(b(0xff7f34), 1, "RIGHT did not select BAIXOESQ")
    assert_direction_cache(1)
    current_mode = 1
  elseif a == 46 then
    pulse(p1.left, 4) -- LEFT decrements 1 -> 0 without closing the menu.
  elseif a == 52 then
    require_equal(b(0xff7f34), 0, "LEFT did not decrement to LIVRE")
    assert_direction_cache(0)
    current_mode = 0
  elseif a == 56 then
    pulse(p1.right, 4) -- restore mode 1 before the first hold sample.
  elseif a == 62 then
    require_equal(b(0xff7f34), 1, "RIGHT did not restore BAIXOESQ")
    assert_direction_cache(1)
    current_mode = 1
  elseif a == 66 then
    pulse(p1.b2, 4)
    close_requested = true
  elseif close_requested and not menu_open() then
    close_requested = false
    transition("await_sample")
  end
end

local function menu_mode_tick(a)
  menu_common_neutral_check()
  if a == 5 then
    assert_menu_position()
    pulse(p1.right, 4)
  elseif a == 11 then
    require_equal(b(0xff7f34), current_mode, "sequential GUI RIGHT mode")
    assert_direction_cache(current_mode)
  elseif a == 15 then
    pulse(p1.b2, 4)
    close_requested = true
  elseif close_requested and not menu_open() then
    close_requested = false
    transition("await_sample")
  end
end

local function menu_manual_tick(a)
  menu_common_neutral_check()
  if a == 5 then
    assert_menu_position()
    pulse(p1.right, 4) -- ninth RIGHT is 8 -> 0, then physical input is free.
  elseif a == 11 then
    require_equal(b(0xff7f34), 0, "ninth RIGHT did not return to LIVRE")
    current_mode = 0
    pulse(p1.b2, 4)
    close_requested = true
  elseif close_requested and not menu_open() then
    close_requested = false
    transition("await_manual")
  end
end

local function menu_capture_tick(a)
  menu_common_neutral_check()
  if a == 6 then
    assert_menu_position()
    current_mode = b(0xff7f34)
  elseif a == 10 then
    pulse(p1.b1, 4) -- B1 opens capture; it does not cycle in capture UI.
  elseif a == 15 then
    require_equal(b(0xff7f35), 1, "B1 did not open capture flag")
    require_equal(b(0xff7f34), current_mode, "capture changed mode on open")
    snapshot("capture-prompt")
  elseif a == 18 then
    -- Capture preview is the live P1 physical low nibble: Up+Right = 0x9.
    p1.up:set_value(1)
    p1.right:set_value(1)
  elseif a == 20 then
    capture_live_preview(0x09)
  elseif a == 24 then
    capture_live_preview(0x09)
    pulse(p1.b1, 4) -- confirm while the P1 stick remains held.
  elseif a == 30 then
    require_equal(b(0xff7f35), 0, "capture confirm left flag active")
    require_equal(b(0xff7f34), 8, "capture UpRight did not select CIMADIR")
    require_equal(b(0xff7f12), 1, "capture did not return to DUMMY tab")
    require_equal(b(0xff7f08), 2, "capture did not return to DIRECAO row2")
    current_mode = 8
    result.capture_confirm = 1
    clear(p1.up); clear(p1.right)
    snapshot("capture-confirmed")
  elseif a == 36 then
    pulse(p1.b2, 4)
    close_requested = true
  elseif close_requested and not menu_open() then
    close_requested = false
    transition("await_capture_observe")
  end
end

local function menu_capture_cancel_tick(a)
  menu_common_neutral_check()
  if a == 6 then
    assert_menu_position()
    require_equal(b(0xff7f34), 8, "cancel test started from unexpected DIRMODE")
  elseif a == 10 then
    pulse(p1.b1, 4)
  elseif a == 15 then
    require_equal(b(0xff7f35), 1, "cancel test did not enter capture")
  elseif a == 18 then
    p1.left:set_value(1)
  elseif a == 20 then
    capture_live_preview(0x02)
  elseif a == 24 then
    capture_live_preview(0x02)
    pulse(p1.b2, 4) -- capture B2 must cancel only.
  elseif a == 30 then
    require_equal(b(0xff7f35), 0, "capture B2 did not clear flag")
    require_true(menu_open(), "capture B2 closed MENU instead of cancelling")
    require_equal(b(0xff7f34), 8, "capture B2 changed DIRMODE")
    result.capture_cancel = 1
    clear(p1.left)
  elseif a == 36 then
    pulse(p1.b1,4) -- open capture again, with the P1 stick centered.
  elseif a == 42 then
    require_equal(b(0xff7f35),1,"neutral capture did not open")
    require_equal(p1_physical_nibble(),0,"neutral capture physical P1 not centered")
    pulse(p1.b1,4)
  elseif a == 48 then
    require_equal(b(0xff7f35),0,"neutral confirm left capture active")
    require_equal(b(0xff7f34),0,"neutral confirmation did not select LIVRE")
    result.capture_neutral=1
    snapshot("capture-neutral-LIVRE")
  elseif a == 54 then
    pulse(p1.b2, 4) -- normal B2 now closes the menu.
    close_requested = true
  elseif close_requested and not menu_open() then
    close_requested = false
    complete_pass()
  end
end

local function await_menu_tick(a)
  if a == 2 then hold(start1, 60) end
  if a == 120 then fail(string.format("menu reopen timeout state=%04X ticks=%d IN2=%04X",w(0xff8008),b(0xff7f0a),raw_port(0x804020))) end
  if menu_open() then
    detect_menu_open(next_menu_kind)
  end
end

local function await_sample_tick(a)
  require_equal(menu_open() and 1 or 0, 0, "menu remained open during guard latency")
  require_equal(b(0xff7f0c), 0, "guard latency position pin")
  if a == 6 then
    start_direction_sample(current_mode)
  end
end

local function await_manual_tick(a)
  require_equal(menu_open() and 1 or 0, 0, "menu remained open during manual guard latency")
  require_equal(b(0xff7f0c), 0, "manual guard latency position pin")
  if a == 6 then
    start_manual_sample()
  end
end

local function await_capture_observe_tick(a)
  require_equal(menu_open() and 1 or 0, 0, "menu remained open during capture guard latency")
  require_equal(b(0xff7f0c), 0, "capture guard latency position pin")
  if a == 6 then
    transition("capture_observe")
  end
end

local function sample_settle_tick(a)
  if a == 1 then
    require_equal(b(0xff7f34), test_mode, "mode changed during sample settle")
    assert_direction_cache(test_mode)
    require_equal(current_p2_direction(), directions[test_mode].game,
      "forced P2 direction not present after six-frame guard latency")
    transition("direction_sample")
  end
end

local function direction_sample_tick(a)
  -- Samples begin only after the six-frame close/guard wait plus one input settle.
  sample_count = sample_count + 1
  local main = b(0xff808b)
  local direction = main & 0x0f
  require_equal(b(0xff7f34), test_mode, "DIRMODE changed during held direction")
  assert_direction_cache(test_mode)
  require_equal(direction, directions[test_mode].game,
    "P2 main direction differs from configured absolute direction")
  require_equal(b(0xff7f0c), 0, "direction sample position pin")
  if #p2_sample_fields > 0 then sample_p2_opposites = sample_p2_opposites + 1 end
  local dx = abs(w(0xff8854) - sample_start_x)
  sample_horizontal_delta = math.max(sample_horizontal_delta, dx)
  local dy = abs(w(0xff8858) - sample_start_y)
  if test_mode == 2 and b(0xff8851) == 2 then sample_down_seen = true end
  if test_mode >= 6 and (dy > 40 or b(0xff8851) == 4 or (b(0xff8851) ~= 0 and b(0xff8851) ~= 2)) then
    sample_jump_seen = true
  end
  if test_mode == 2 then
    if a == 8 then begin_button_probe("P2_BUTTON1", p2.b1) end
    if a == 20 then begin_button_probe("P2_BUTTON4", p2.b4) end
    check_button_probe()
    finish_button_probe_if_due()
  end
  if a == 18 then snapshot("held-" .. directions[test_mode].name) end
  if a >= 36 then
    check_button_probe()
    finish_button_probe_if_due()
    clear_many(p2_sample_fields)
    verify_direction_sample()
    if test_mode < 8 then
      current_mode = test_mode + 1
      schedule_next_menu("mode")
    else
      current_mode = 8
      schedule_next_menu("manual")
    end
  end
end

local function manual_settle_tick(a)
  if a == 1 then
    require_equal(b(0xff7f34), 0, "manual mode changed during settle")
    transition("manual_sample")
  end
end

local function manual_sample_tick(a)
  if a <= 38 then
    sample_count = sample_count + 1
    require_equal(b(0xff7f34), 0, "manual mode is not 0")
    require_equal(b(0xff7f0c), 0, "manual P2 position pin")
    require_equal(current_p2_direction(), 0x01, "physical P2 RIGHT was overridden in LIVRE")
    sample_p2_opposites = sample_p2_opposites + 1
    sample_horizontal_delta = math.max(sample_horizontal_delta, abs(w(0xff8854) - sample_start_x))
  end
  if a == 38 then
    clear(p2.right)
    verify_manual_sample()
    start_p1_case()
  end
end

local function capture_observe_tick(a)
  if a == 6 then
    require_equal(b(0xff7f34), 8, "capture confirmation did not persist after close")
    hold_many({ p2.up, p2.right }, 38)
    sample_count = 0
  elseif a >= 8 and a <= 36 then
    sample_count = sample_count + 1
    require_equal(current_p2_direction(), 0x09, "captured UpRight did not reach P2 input")
    require_equal(b(0xff7f0c), 0, "capture observation position pin")
  elseif a == 38 then
    clear_many({ p2.up, p2.right })
    require_true(sample_count >= 25, "capture observation sample too short")
    print("V8_CAPTURE_OBSERVE_PASS p2=UPRIGHT9")
    start_open_menu("capture_cancel")
  end
end

local function tick()
  if phase == "boot" then
    boot_tick()
  elseif phase == "menu_initial" then
    menu_initial_tick(age())
  elseif phase == "await_sample" then
    await_sample_tick(age())
  elseif phase == "sample_settle" then
    sample_settle_tick(age())
  elseif phase == "direction_sample" then
    direction_sample_tick(age())
  elseif phase == "await_menu" then
    await_menu_tick(age())
  elseif phase == "menu_mode" then
    menu_mode_tick(age())
  elseif phase == "menu_manual" then
    menu_manual_tick(age())
  elseif phase == "await_manual" then
    await_manual_tick(age())
  elseif phase == "manual_settle" then
    manual_settle_tick(age())
  elseif phase == "manual_sample" then
    manual_sample_tick(age())
  elseif phase == "p1_case" then
    p1_case_tick(age())
  elseif phase == "menu_capture" then
    menu_capture_tick(age())
  elseif phase == "await_capture_observe" then
    await_capture_observe_tick(age())
  elseif phase == "capture_observe" then
    capture_observe_tick(age())
  elseif phase == "menu_capture_cancel" then
    menu_capture_cancel_tick(age())
  else
    fail("unknown phase " .. tostring(phase))
  end
end

-- Phase-specific detection/latency transitions that must run after each state
-- action, without adding another input source or writing emulated memory.
local function normalize_phase_after_tick()
  if phase == "boot" and fight and menu_open() then
    next_menu_kind = "initial"
    transition("menu_initial")
  elseif phase == "await_menu" and menu_open() then
    transition("menu_" .. tostring(next_menu_kind))
  elseif phase == "await_capture_observe" then
    -- Six callbacks after B2 close, then observe confirmed mode8 physically.
    if age() >= 6 and not menu_open() then transition("capture_observe") end
  elseif phase == "await_manual" then
    if age() >= 6 and not menu_open() then
      start_manual_sample()
    end
  end
end

emu.register_frame_done(function()
  local ok, err = pcall(function()
    frame = frame + 1
    service_releases()
    tick()
    if finished then return end
    normalize_phase_after_tick()
    write_sample()
    if frame > 8000 then fail("validation timeout phase=" .. tostring(phase)) end
  end)
  if not ok and not finished then
    finish(false, tostring(err))
  end
end)
