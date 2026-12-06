local ROOT = arg[1]

local COLOURS = setmetatable({}, {
  __index = function(_, name)
    return "#" .. name
  end,
})

package.preload["lib.theme"] = function()
  local glyphs = { working = "◐", blocked = "◆", idle = "○", failed = "✗" }
  return setmetatable({
    role = function(name)
      return COLOURS[name]
    end,
    tint = function(colour)
      return colour .. "-tint"
    end,
    status = function(name)
      return { glyph = glyphs[name] or "·", color = COLOURS[name] }
    end,
  }, { __index = COLOURS })
end

text = {
  width = function(value)
    return utf8.len(value)
  end,
}
store = {}
run = function() end

local function session(name, status, extra)
  local row = { id = name, name = name, status = status, repo = "api-server", agent = "claude" }
  for key, value in pairs(extra or {}) do
    row[key] = value
  end
  return row
end

local function world(selected)
  store.selected = selected.id
  thurbox = {
    focus = "",
    taken_at_ms = 0,
    runs = {},
    metrics = { sessions = {}, system = { cpu_percent = 0, memory_used = 0, memory_total = 0 } },
    sessions = {
      selected,
      session("auth-refactor", "blocked"),
      session("docs-sweep", "idle"),
      session("crashed", "failed"),
    },
  }
end

local function rate_limit()
  return session("rate-limit", "working", {
    place = "local",
    branch = "feat/rate-limit",
    git = { files = 2, insertions = 41, deletions = 12, ahead = 1, behind = 3 },
  })
end

local pane = dofile(ROOT .. "/plugins/88_modeline.lua")

local function line_at(width)
  local node = pane.render({ width = width, height = 1 })
  local parts = {}
  for _, span in ipairs(node.text[1]) do
    parts[#parts + 1] = span.text
  end
  return table.concat(parts)
end

local failures, count = 0, 0
local function test(name, body)
  count = count + 1
  local ok, err = pcall(body)
  if not ok then
    failures = failures + 1
    print("FAIL " .. name .. ": " .. tostring(err))
  end
end
local function has(line, wanted)
  if not line:find(wanted, 1, true) then
    error(string.format("%q missing from %q", wanted, line), 2)
  end
end
local function lacks(line, unwanted)
  if line:find(unwanted, 1, true) then
    error(string.format("%q should not be in %q", unwanted, line), 2)
  end
end

test("a wide row names the place, repository, branch, diff, counts and agent", function()
  world(rate_limit())
  local line = line_at(160)
  has(line, " ⌂ local ▌ api-server on feat/rate-limit")
  for _, wanted in ipairs({
    "+41 −12",
    "2 files ↑1 ↓3",
    "◐ 1",
    "◆ 1",
    "○ 1",
    "✗ 1",
    "claude",
  }) do
    has(line, wanted)
  end
end)

test("every width fills the row exactly", function()
  world(rate_limit())
  for _, width in ipairs({ 160, 90, 70, 50, 36 }) do
    local got = utf8.len(line_at(width))
    if got ~= width then
      error(string.format("%d columns drew %d", width, got))
    end
  end
end)

test("a narrowing terminal drops whole facts, lowest priority first", function()
  world(rate_limit())
  local cases = {
    { 90, { "⌂ local", "on feat/rate-limit", "+41 −12", "✗ 1", "claude" }, { "2 files" } },
    { 70, { "on feat/rate-limit", "+41 −12", "✗ 1" }, { "claude", "2 files" } },
    { 50, { "on feat/rate-limit", "+41", "✗ 1" }, { "⌂ local", "api-server" } },
    { 36, { "on feat/rate-limit" }, { "+41", "✗ 1" } },
  }
  for _, case in ipairs(cases) do
    local line = line_at(case[1])
    for _, wanted in ipairs(case[2]) do
      has(line, wanted)
    end
    for _, unwanted in ipairs(case[3]) do
      lacks(line, unwanted)
    end
  end
end)

test("the row repeats nothing the header and footer already show", function()
  world(rate_limit())
  thurbox.focus = "sessions"
  for _, width in ipairs({ 160, 90, 50 }) do
    local line = line_at(width)
    lacks(line, "SESSIONS")
    lacks(line, "THURBOX")
    lacks(line, "◐ rate-limit")
  end
end)

test("an agent command is named by its program alone", function()
  world(session("rate-limit", "working", { agent = "/opt/agents/bin/claude --resume" }))
  local line = line_at(160)
  has(line, "  claude")
  lacks(line, "/opt/agents")
end)

test("reported agent and machine metrics appear, coloured by load", function()
  world(rate_limit())
  thurbox.metrics.sessions["rate-limit"] =
    { agent = { model = "Opus 4.5", cost_usd = 1.234, context_used_percent = 91.6 } }
  thurbox.metrics.system = { cpu_percent = 23.4, memory_used = 6, memory_total = 8 }
  local line = line_at(200)
  for _, wanted in ipairs({ "Opus 4.5", "$1.23", "ctx 92%", "cpu 23%", "mem 75%" }) do
    has(line, wanted)
  end
end)

test("a clock appears once the time zone is known", function()
  world(rate_limit())
  thurbox.taken_at_ms = (13 * 60 + 5) * 60000
  thurbox.runs["utc-offset"] = { state = "done", ok = true, stdout = "+0100\n" }
  has(line_at(160), "claude  ▐ 14:05 ")
end)

test("with no session selected the row says so", function()
  world(rate_limit())
  store.selected = nil
  has(line_at(120), "no session selected")
end)

print(string.format("%d/%d passed", count - failures, count))
os.exit(failures == 0 and 0 or 1)
