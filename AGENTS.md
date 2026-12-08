# Agent rules

The modeline is a thurbox interface pane (Lua): one row of facts about the
selected session and the machine. Read README.md first.

- For an issue, first write a test that reproduces it, and see it fail for
  the intended reason. New behaviour starts with a failing test.
- Never give estimates of time, effort or completion.
- Keep it simple. Prefer a diagram to a long explanation.
- Check versions in registries and release pages; never guess one.
- Write no comments in code.

## Boundaries

- The pane only reads the snapshot thurbox publishes. Its one `run` is
  `date +%z`, once an hour, for the clock.
- It draws theme roles only, never a literal colour.
- On a narrow terminal it drops whole facts by priority (`PRIORITY` in
  `plugins/88_modeline.lua`), never part of one. README.md lists the order:
  change both together.
- The mod VM has no `os`, `io` or clock. `selene .` checks the sandbox
  against the vendored `thurbox.yml`, which must match CI's `THURBOX_TAG`.

## Tests

| Command | Proves |
| --- | --- |
| `selene . && stylua --check .` | The Lua is sound and stays in the sandbox |
| `tests/run.sh` | The row's content and narrowing, under Lua 5.4 with the kernel stubbed |
| `tests/independence.sh` | No other mod's repository is named or required, and README.md has an Interface section |
| `tests/recipe.sh` | mod.toml's [agent] and RECIPE.md follow thurbox's recipe contract |
| `tests/media.sh` | No screenshot, GIF, video or cast is committed, and `demo/record.sh` pins thurbox's `doom` theme |
| `tests/e2e/install_draw_remove.sh` | `mod install`, `mod check` and `mod remove` in a real thurbox |

The e2e runs under a throwaway HOME. Inside a thurbox session,
`THURBOX_CONFIG_DIR` points at the real config; the script unsets it and
refuses any interface outside its sandbox. Keep that guard.

## Publishing

Publishing uses the `publish` skill and `.publish.yaml`. Squash merge only,
with a conventional PR title.
