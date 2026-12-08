# modeline

A [thurbox](https://github.com/Thurbeen/thurbox) pane: one row that shows
where the selected session is and how your sessions are doing.

![The modeline under thurbox's sessions list: focus moves from the agent to the sessions list and the selection steps through three sessions, and the row follows with the selected session's place, repository and diff, the count of sessions in each state, the agent, the machine's CPU and memory, and the clock](https://github.com/Thurbeen/thurbox-modeline/releases/download/v0.1.0/demo.gif)

`demo/record.sh` records the demo with Fleet's fake runtime, so no agent runs.
There is also an
[MP4](https://github.com/Thurbeen/thurbox-modeline/releases/download/v0.1.0/demo.mp4)
and an
[80-column recording](https://github.com/Thurbeen/thurbox-modeline/releases/download/v0.1.0/narrow.gif)
(`COLS=80 demo/record.sh`).

From left to right, the row shows:

- the selected session's place (`⌂ local`) and repository;
- its branch, its uncommitted `+`/`−` line counts, the number of changed
  files, and the commits ahead `↑` and behind `↓` its upstream;
- the number of sessions in each state;
- the agent's model, cost and context use (`ctx 42%`) when the agent reports
  them, else the agent's program;
- this machine's CPU and memory use;
- a clock.

Context, CPU and memory turn to the theme's warning colour at 70% and to its
danger colour at 90%. The row uses only theme colours, so it follows your
theme. On a narrow terminal the row drops whole facts in this
order: machine load, cost, file and commit counts, model, place, repository,
clock, context, `+`/`−` counts, state counts, branch.

## Install

```sh
thurbox-cli mod install git+https://github.com/Thurbeen/thurbox-modeline
thurbox-cli mod check
```

The modeline is a strip, so thurbox places it without a layout edit.
`RECIPE.md` tells the agent that installs the mod what it needs and offers.
`thurbox-cli mod update` fetches a newer version.

## Keys

None. The modeline only draws.

## Settings

None.

## Remove

```sh
thurbox-cli mod remove git+https://github.com/Thurbeen/thurbox-modeline
```

## Requirements

- thurbox 3.38.0 or later.
- The `run` capability: once an hour the pane runs `date +%z` on this
  machine to learn the time zone offset for the clock. If that fails, the row
  has no clock. The pane reads nothing else outside the thurbox snapshot.
- Linux or macOS.

## Interface

The modeline knows no other mod. This is everything it reads and offers, for
anyone wiring it to something else.

Reads:

| Input | Shape |
| --- | --- |
| Settings | none |
| `store.selected` | the selected session id, which the row follows |
| `thurbox.sessions` | each session's `id`, `status`, `place` or `host`, `repo`, `branch`, `agent`, and `git.insertions`, `.deletions`, `.files`, `.ahead`, `.behind` |
| `thurbox.metrics.sessions[id].agent` | `model`, `cost_usd`, `context_used_percent` |
| `thurbox.metrics.system` | `cpu_percent`, `memory_used`, `memory_total` |
| `thurbox.runs["utc-offset"]`, `thurbox.taken_at_ms` | the `date +%z` answer and the snapshot time, for the clock |
| `lib.theme` | thurbox's theme roles and status glyphs |

Offers:

| Output | Shape |
| --- | --- |
| Pane | `modeline`, a one-row strip in the `modeline` slot |
| Capability | `run`, declared by the pane and held once it loads, for the clock's UTC offset |
| Run | `date +%z` on the local machine, id `utc-offset`, once an hour |
| Actions, keys, pills | none |

It writes no `store` key and exposes no file or CLI.

## Develop

- `selene . && stylua --check .`
- `tests/run.sh` (needs Lua 5.4)
- `tests/independence.sh`
- `tests/recipe.sh`
- `tests/e2e/install_draw_remove.sh` (needs tmux, `thurbox` and `thurbox-cli`)

See [AGENTS.md](AGENTS.md).

## Licence

MIT
