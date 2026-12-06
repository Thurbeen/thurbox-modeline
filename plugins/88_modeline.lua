local theme = require("lib.theme")

local STATE_ORDER = {
  "working",
  "running",
  "blocked",
  "done",
  "background",
  "idle",
  "stopped",
  "failed",
  "unreachable",
  "uncovered",
  "unreported",
}
local PRIORITY = {
  branch = 80,
  states = 75,
  diff = 70,
  context = 60,
  clock = 55,
  repo = 50,
  place = 45,
  model = 40,
  files = 35,
  cost = 30,
  system = 20,
}
local GAP = "  "
local EDGE_LEFT = "▌"
local EDGE_RIGHT = "▐"
local SURFACE_STRENGTH = 0.14
local MARGIN = " "
local BUSY_PERCENT = 70
local FULL_PERCENT = 90
local ZONE_RUN = "utc-offset"
local ZONE_PROGRAM = "date +%z"
local ZONE_TTL_SECONDS = 3600
local MS_PER_MINUTE = 60000
local MINUTES_PER_DAY = 1440

local function selected_session()
  local id = store.selected
  for _, session in ipairs(thurbox.sessions or {}) do
    if session.id == id then
      return session
    end
  end
  return nil
end

local function offset_minutes(answer)
  if not (answer and answer.state == "done" and answer.ok and answer.stdout) then
    return nil
  end
  local sign, hours, minutes = answer.stdout:match("([+-])(%d%d)(%d%d)")
  if not sign then
    return nil
  end
  local total = tonumber(hours) * 60 + tonumber(minutes)
  return sign == "-" and -total or total
end

local function clock()
  run(ZONE_RUN, ZONE_PROGRAM, { machine = "local", ttl = ZONE_TTL_SECONDS })
  local offset = offset_minutes((thurbox.runs or {})[ZONE_RUN])
  if not offset or thurbox.taken_at_ms <= 0 then
    return nil
  end
  local minute_of_day = (math.floor(thurbox.taken_at_ms / MS_PER_MINUTE) + offset) % MINUTES_PER_DAY
  return string.format("%02d:%02d", math.floor(minute_of_day / 60), minute_of_day % 60)
end

local function load_colour(percent)
  if percent >= FULL_PERCENT then
    return theme.bad
  end
  if percent >= BUSY_PERCENT then
    return theme.warn
  end
  return theme.info
end

local function percent_of(used, total)
  return math.floor(used / total * 100 + 0.5)
end

local function segment(priority, bg, spans)
  return { priority = priority, bg = bg, spans = spans }
end

local function plain(priority, spans)
  return { priority = priority, spans = spans }
end

local function surfaces()
  local row = theme.role("modal_bg")
  return {
    row = row,
    place = theme.tint(theme.text, SURFACE_STRENGTH) or row,
    ink = theme.role("inverted_fg"),
  }
end

local function git_extras(git)
  local spans = {}
  if git.files > 0 then
    local noun = git.files == 1 and " file" or " files"
    spans[#spans + 1] = { text = GAP .. git.files .. noun, style = { fg = theme.muted } }
  end
  if git.ahead > 0 then
    spans[#spans + 1] = { text = " ↑" .. git.ahead, style = { fg = theme.info } }
  end
  if git.behind > 0 then
    spans[#spans + 1] = { text = " ↓" .. git.behind, style = { fg = theme.warn } }
  end
  return spans
end

local function session_parts(session, tone)
  local parts = {}
  local place = session.place or session.host or "local"
  parts[#parts + 1] = segment(PRIORITY.place, tone.place, {
    { text = " ⌂ " .. place .. " ", style = { fg = theme.text } },
  })
  if session.repo then
    parts[#parts + 1] = plain(PRIORITY.repo, {
      { text = " " .. session.repo, style = { fg = theme.secondary } },
    })
  end
  if session.branch then
    parts[#parts + 1] = plain(PRIORITY.branch, {
      { text = " on ", style = { fg = theme.muted } },
      { text = session.branch, style = { fg = theme.branch, bold = true } },
    })
  end
  local git = session.git
  if git then
    parts[#parts + 1] = plain(PRIORITY.diff, {
      { text = GAP .. "+" .. git.insertions, style = { fg = theme.role("diff_added") } },
      { text = " −" .. git.deletions, style = { fg = theme.role("diff_removed") } },
    })
    local extras = git_extras(git)
    if #extras > 0 then
      parts[#parts + 1] = plain(PRIORITY.files, extras)
    end
  end
  return parts
end

local function left_parts(session, tone)
  if not session then
    return {
      plain(PRIORITY.branch, { { text = " no session selected", style = { fg = theme.muted } } }),
    }
  end
  return session_parts(session, tone)
end

local function states_part()
  local counts = {}
  for _, session in ipairs(thurbox.sessions or {}) do
    counts[session.status] = (counts[session.status] or 0) + 1
  end
  local spans = {}
  for _, status in ipairs(STATE_ORDER) do
    if counts[status] then
      local spec = theme.status(status)
      spans[#spans + 1] = {
        text = GAP .. spec.glyph .. " " .. counts[status],
        style = { fg = spec.color, bold = true },
      }
    end
  end
  return #spans > 0 and plain(PRIORITY.states, spans) or nil
end

local function program_name(command)
  local program = command and command:match("^%S+")
  return program and program:match("[^/\\]+$")
end

local function agent_parts(session)
  local metrics = session and thurbox.metrics.sessions[session.id] or {}
  local agent = metrics.agent or {}
  local parts = {}
  local model = agent.model or program_name(session and session.agent)
  if model and model ~= "" then
    parts[#parts + 1] =
      plain(PRIORITY.model, { { text = GAP .. model, style = { fg = theme.accent } } })
  end
  if agent.cost_usd then
    parts[#parts + 1] = plain(PRIORITY.cost, {
      { text = string.format(" $%.2f", agent.cost_usd), style = { fg = theme.muted } },
    })
  end
  local context = agent.context_used_percent
  if context then
    local percent = math.floor(context + 0.5)
    parts[#parts + 1] = plain(PRIORITY.context, {
      { text = GAP .. "ctx ", style = { fg = theme.muted } },
      { text = percent .. "%", style = { fg = load_colour(percent), bold = true } },
    })
  end
  return parts
end

local function system_part()
  local system = thurbox.metrics.system
  if not system or system.memory_total <= 0 then
    return nil
  end
  local cpu = math.floor(system.cpu_percent + 0.5)
  local memory = percent_of(system.memory_used, system.memory_total)
  return plain(PRIORITY.system, {
    { text = GAP .. "cpu ", style = { fg = theme.muted } },
    { text = cpu .. "%", style = { fg = load_colour(cpu) } },
    { text = " mem ", style = { fg = theme.muted } },
    { text = memory .. "%", style = { fg = load_colour(memory) } },
  })
end

local function clock_part(tone)
  local time = clock()
  if not time then
    return nil
  end
  return segment(PRIORITY.clock, theme.info, {
    { text = " " .. time .. " ", style = { fg = tone.ink, bold = true } },
  })
end

local function right_parts(session, tone)
  local parts = {}
  local function add(part)
    if part then
      parts[#parts + 1] = part
    end
  end
  add(states_part())
  for _, part in ipairs(agent_parts(session)) do
    add(part)
  end
  add(system_part())
  add(clock_part(tone))
  return parts
end

local function edge(from_bg, to_bg, row)
  if from_bg then
    return { text = EDGE_LEFT, style = { fg = from_bg, bg = to_bg or row } }
  end
  return { text = GAP .. EDGE_RIGHT, style = { fg = to_bg, bg = row } }
end

local function join(parts, row, from_bg, trailing_edge)
  local spans = {}
  local previous_bg = from_bg
  for _, part in ipairs(parts) do
    if part.bg ~= previous_bg then
      spans[#spans + 1] = edge(previous_bg, part.bg, row)
    end
    for _, span in ipairs(part.spans) do
      local style = span.style or {}
      spans[#spans + 1] = {
        text = span.text,
        style = {
          fg = style.fg,
          bold = style.bold,
          bg = part.bg or row,
        },
      }
    end
    previous_bg = part.bg
  end
  if trailing_edge and previous_bg then
    spans[#spans + 1] = edge(previous_bg, nil, row)
  end
  return spans
end

local function width_of(spans)
  local total = 0
  for _, span in ipairs(spans) do
    total = total + text.width(span.text)
  end
  return total
end

local function drop_lowest(left, right)
  local lowest
  for _, parts in ipairs({ left, right }) do
    for index, part in ipairs(parts) do
      if not lowest or part.priority < lowest.priority then
        lowest = { parts = parts, index = index, priority = part.priority }
      end
    end
  end
  if not lowest then
    return false
  end
  table.remove(lowest.parts, lowest.index)
  return true
end

local function fit(left, right, width, row)
  while true do
    local line_left = join(left, row, left[1] and left[1].bg, true)
    local line_right = join(right, row, nil, false)
    local spare = width - width_of(line_left) - width_of(line_right)
    if spare >= 0 or not drop_lowest(left, right) then
      return line_left, line_right, math.max(spare, 0)
    end
  end
end

return {
  name = "modeline",
  slot = "modeline",
  strip = true,
  pure = true,
  capabilities = { "run" },

  render = function(ctx)
    local tone = surfaces()
    local session = selected_session()
    local left, right, spare =
      fit(left_parts(session, tone), right_parts(session, tone), ctx.width - #MARGIN, tone.row)
    local line = {}
    for _, span in ipairs(left) do
      line[#line + 1] = span
    end
    line[#line + 1] = { text = string.rep(" ", spare) }
    for _, span in ipairs(right) do
      line[#line + 1] = span
    end
    line[#line + 1] = { text = MARGIN }
    return { type = "text", style = { bg = tone.row }, text = { line } }
  end,
}
