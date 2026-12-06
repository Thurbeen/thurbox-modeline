# modeline

A [thurbox](https://github.com/Thurbeen/thurbox) pane: one row above the
status band and the footer that says, at a glance, where you are and how
your sessions are doing.

![The modeline under thurbox's sessions list: focus moves from the agent to the sessions list and the selection steps through three sessions, and the row follows with the selected session's place, repository and diff, the count of sessions in each state, the agent, the machine's CPU and memory, and the clock](https://github.com/Thurbeen/thurbox-modeline/releases/download/v0.1.0/demo.gif)

The recording is thurbox and Fleet 3.38.0 with a throwaway HOME and Fleet's
fake runtime, so no agent runs and nothing real is read. There is also an
[MP4](https://github.com/Thurbeen/thurbox-modeline/releases/download/v0.1.0/demo.mp4) and a [narrow terminal](https://github.com/Thurbeen/thurbox-modeline/releases/download/v0.1.0/narrow.gif). Reproduce them
with `demo/record.sh` (`COLS=80 demo/record.sh` for the narrow one).

## What it shows

From left to right:

- the selected session's place (`⌂ local`) and repository;
- its branch, its uncommitted `+`/`−` line counts, how many files changed,
  and how many commits it is ahead `↑` and behind `↓` its upstream;
- how many sessions are in each state;
- the agent's model, its cost so far and its context use (`ctx 42%`), when
  the agent reports them, else the agent's program;
- this machine's CPU and memory use;
- a clock.

Context, CPU and memory turn to the warning colour at 70% and to the danger
colour at 90%. Colours are the theme's roles, so the row follows your theme.

On a narrow terminal the modeline drops whole facts, never part of one. It
drops them in this order: machine load, cost, file and commit counts, model,
place, repository, clock, context, the `+`/`−` counts, the state counts, the
branch.

It repeats nothing thurbox's own bars show. The header already names the
selected session, and the footer names the focused pane and counts the
sessions, so the modeline shows neither. Its state counts break the footer's
total down by state. The header, the status band and the footer stay as they
are: the modeline adds one row and replaces nothing.

## Install

```sh
thurbox-cli mod install git+https://github.com/Thurbeen/thurbox-modeline
thurbox-cli mod check
```

No layout edit is needed: the modeline is a strip, and thurbox's layout
places every strip. `thurbox-cli mod update` fetches a newer version.

## Remove

```sh
thurbox-cli mod remove modeline
```

## Keys

None. The modeline only draws.

## Capabilities

- **`run`**. Once an hour it runs `date +%z` on this machine, in your home
  directory, to learn the local time zone offset. The clock is the snapshot's
  own timestamp moved by that offset. Where `date +%z` does not exist (the
  Windows console), the clock is left out.
- No `files`, `sessions` or `program` capability. Apart from that one run,
  the pane only reads the snapshot thurbox publishes.

## Development

See [AGENTS.md](AGENTS.md): `selene . && stylua --check .`, `tests/run.sh`
and `tests/e2e/install_draw_remove.sh`.

## Licence

MIT
