# modeline

A [thurbox](https://github.com/Thurbeen/thurbox) pane: one row that shows
where the selected session is and how your sessions are doing.

![The modeline under thurbox's sessions list: focus moves from the agent to the sessions list and the selection steps through three sessions, and the row follows with the selected session's place, repository and diff, the count of sessions in each state, the agent, the machine's CPU and memory, and the clock](https://github.com/Thurbeen/thurbox-modeline/releases/download/v0.1.0/demo.gif)

`demo/record.sh` records the demo with Fleet's fake runtime, so no agent runs.
There is also an
[MP4](https://github.com/Thurbeen/thurbox-modeline/releases/download/v0.1.0/demo.mp4)
and a
[narrow terminal](https://github.com/Thurbeen/thurbox-modeline/releases/download/v0.1.0/narrow.gif)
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

## Develop

- `selene . && stylua --check .`
- `tests/run.sh` (needs Lua 5.4)
- `tests/e2e/install_draw_remove.sh` (needs tmux, `thurbox` and `thurbox-cli`)

See [AGENTS.md](AGENTS.md).

## Licence

MIT
