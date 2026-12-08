# modeline

One row that shows where the selected session is and how your sessions are
doing.

## What you see

A one-row strip in the `modeline` slot, which the shipped `layout.lua` puts
above the bars with no layout edit. From left to right: the selected
session's place and repository, its branch, `+`/`−` line counts, changed
files and commits ahead and behind; the number of sessions in each state;
the agent's model, cost and context use; this machine's CPU and memory; a
clock. No key opens it: it is always on screen.

## Interface

- Reads: `store.selected` and `thurbox.sessions` (each session's `id`,
  `status`, `place` or `host`, `repo`, `branch`, `agent` and `git`),
  `thurbox.metrics.sessions[id].agent` (`model`, `cost_usd`,
  `context_used_percent`), `thurbox.metrics.system` (`cpu_percent`,
  `memory_used`, `memory_total`), `thurbox.runs["utc-offset"]` and
  `thurbox.taken_at_ms`. No setting and no file.
- Runs: `date +%z` on this machine, run id `utc-offset`, once an hour, to
  learn the time zone offset for the clock. It declares the `run`
  capability for that.
- Exposes: no setting, no `store` key and no event.
- Keys: none. The modeline only draws.

## Setup

1. Run `thurbox-cli mod check`.
2. If it reports that `layout.lua` has no strip loop, add the loop it names
   to `layout.lua`.

## Integration

This mod provides no topic and accepts none.

## Watch out

- It runs `date +%z` on this machine once an hour. When that fails, the row
  has no clock.
- On a narrow terminal the row drops whole facts, machine load first and
  branch last, so a missing fact is not a bug.
- It needs thurbox 3.38.0 or later.

## Remove

None. Leave a strip loop you added to `layout.lua`: with no strip installed
it places nothing.

## Done when

`thurbox-cli mod check` exits 0, and a row with the clock appears above the
bars. With a session selected, it shows that session's place and branch.
