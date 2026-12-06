#!/usr/bin/env bash
set -euo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${1:-$REPO/.demo}"
COLS="${COLS:-120}"
ROWS="${ROWS:-24}"

bin() {
  local dir="$1" name="$2"
  if [ -n "$dir" ]; then echo "$dir/$name"; else command -v "$name"; fi
}
missing=
for tool in asciinema agg ffmpeg tmux git python3; do
  command -v "$tool" >/dev/null || missing="$missing $tool"
done
THURBOX="$(bin "${THURBOX_BIN:-}" thurbox)" || missing="$missing thurbox"
THURBOX_CLI="$(bin "${THURBOX_BIN:-}" thurbox-cli)" || missing="$missing thurbox-cli"
FLEET="$(bin "${FLEET_BIN:-}" fleet)" || missing="$missing fleet"
[ -n "$missing" ] && { echo "missing:$missing" >&2; exit 2; }

ROOT="$(mktemp -d "${TMPDIR:-/tmp}/modeline-demo.XXXXXX")"
export HOME="$ROOT/home" XDG_CONFIG_HOME="$ROOT/config" XDG_DATA_HOME="$ROOT/data"
export XDG_STATE_HOME="$ROOT/state" XDG_CACHE_HOME="$ROOT/cache"
export TMUX_TMPDIR="$ROOT/tmux" THURBOX_SOCKET="modeline-demo"
unset THURBOX_CONFIG_DIR THURBOX_DATA_DIR THURBOX_UI_DIR FLEET_CONFIG TMUX
unset THURBOX_SESSION THURBOX_SESSION_ID THURBOX_SOCKET_FOR
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_OBJECT_DIRECTORY GIT_COMMON_DIR
mkdir -p "$HOME" "$XDG_CONFIG_HOME" "$XDG_DATA_HOME" "$XDG_STATE_HOME" "$XDG_CACHE_HOME" "$TMUX_TMPDIR"
TM=(tmux -L modeline-demo-rec)
cleanup() {
  kill "$(jobs -p)" >/dev/null 2>&1 || true
  "${TM[@]}" kill-server >/dev/null 2>&1 || true
  tmux -L "$THURBOX_SOCKET" kill-server >/dev/null 2>&1 || true
  rm -rf "$ROOT"
}
trap cleanup EXIT INT TERM

WORK="$HOME/work/api-server"
mkdir -p "$WORK/src"
printf 'pub fn add(a: i64, b: i64) -> i64 {\n    a + b\n}\n' >"$WORK/src/lib.rs"
git -C "$WORK" init -q -b main
git -C "$WORK" -c user.email=demo@example.invalid -c user.name=demo add -A
git -C "$WORK" -c user.email=demo@example.invalid -c user.name=demo commit -q -m init
git -C "$WORK" checkout -q -b feat/rate-limit
printf 'pub fn limit(burst: u32) -> u32 {\n    burst.min(64)\n}\n' >>"$WORK/src/lib.rs"
sed -i 's/a + b/a.wrapping_add(b)/' "$WORK/src/lib.rs"

FLEET_DIR="$ROOT/fleet"
mkdir -p "$FLEET_DIR"
cat >"$FLEET_DIR/fleet.toml" <<'TOML'
version = 1
[data]
dir = "data"
[runtime]
kind = "fake"
dir = "fake-host"
TOML
task() {
  printf '{"apiVersion":"fleet/v1alpha1","kind":"Task","metadata":{"name":"%s"},"spec":{"harness":"sh","host":"local","brief":"%s","workspace":["file://%s"],"dispatch":true}}' \
    "$1" "$2" "$WORK"
}
printf '[%s,%s,%s]' \
  "$(task rate-limit 'Add a rate limiter.')" \
  "$(task auth-refactor 'Refactor the auth module.')" \
  "$(task docs-sweep 'Sweep the docs.')" >"$FLEET_DIR/tasks.json"
fleet_() { "$FLEET" --config "$FLEET_DIR/fleet.toml" "$@" >/dev/null; }
fleet_ apply -f "$FLEET_DIR/tasks.json"
fleet_ reconcile --max-passes 10
signal() {
  local file
  file="$(python3 - "$FLEET_DIR/fake-host/state.json" "$1" <<'PY'
import json, sys
state = json.load(open(sys.argv[1]))
for key, session in state["sessions"].items():
    if key.startswith(sys.argv[2] + "."):
        print(session["env"]["FLEET_SIGNAL_FILE"])
PY
)"
  FLEET_SIGNAL_FILE="$file" FLEET_HARNESS=sh "$FLEET" --config "$FLEET_DIR/fleet.toml" signal "$2" </dev/null
}
signal rate-limit working
signal auth-refactor blocked
signal docs-sweep idle
fleet_ reconcile --max-passes 10
FLEET_CONFIG="$FLEET_DIR/fleet.toml" "$FLEET" up >"$ROOT/fleet-up.log" 2>&1 &

"$THURBOX_CLI" mod check >/dev/null 2>&1 || true
UI_DIR="$("$THURBOX_CLI" mod dir | sed -n 's/^dir: //p')"
case "$UI_DIR" in "$ROOT"/*) ;; *) echo "interface '$UI_DIR' is outside the sandbox" >&2; exit 1 ;; esac
CONFIG="$(dirname "$UI_DIR")"
"$THURBOX_CLI" mod install "$REPO" >/dev/null
printf '[features]\nversion_check = false\nauto_update = false\nnotifications = false\n' >"$CONFIG/settings.toml"
printf '{"theme": "%s"}\n' "${THEME:-doom}" >"$CONFIG/interface.json"

cat >"$ROOT/run.sh" <<RUN
export TERM=xterm-256color COLORTERM=truecolor SHELL=/bin/sh PS1='\$ '
export FLEET_CONFIG="$FLEET_DIR/fleet.toml"
export PATH="$(dirname "$FLEET"):\$PATH"
cd "$HOME"
exec "$THURBOX"
RUN
chmod +x "$ROOT/run.sh"

CAST="$ROOT/demo.cast"
"${TM[@]}" new-session -d -x "$COLS" -y "$ROWS" \
  "asciinema rec --overwrite --quiet --cols $COLS --rows $ROWS --command '$ROOT/run.sh' '$CAST'"

screen() { "${TM[@]}" capture-pane -p -t 0; }
k() { "${TM[@]}" send-keys -t 0 "$1"; sleep "${2:-0.8}"; }
wait_for() {
  for _ in $(seq 100); do
    screen | grep -Eq -- "$1" && return 0
    sleep 0.2
  done
  echo "never saw '$1'" >&2
  screen >&2
  exit 1
}

wait_for '◆ 1'
k C-h 2.5
wait_for '▸ Sessions'
k j 2
k j 2
k k 2
k C-l 2.5
k C-q 2
for _ in $(seq 20); do [ -s "$CAST" ] && break; sleep 1; done

python3 - "$CAST" <<'TRIM'
import json, sys
path = sys.argv[1]
lines = open(path).read().splitlines()
for i, line in enumerate(lines[1:], start=1):
    if "\x1b[?1049l" in json.loads(line)[2]:
        open(path, "w").write("\n".join(lines[:i]) + "\n")
        break
TRIM

python3 - "$CAST" "$(id -un)" "$(uname -n)" "$REPO" "$ROOT" <<'PRIVATE'
import json, sys
path, *needles = sys.argv[1:]
text = "".join(json.loads(line)[2] for line in open(path).read().splitlines()[1:])
found = [n for n in needles if n and n in text]
if found:
    sys.exit(f"the recording contains {found!r}; not rendering it")
PRIVATE

mkdir -p "$OUT"
agg --font-size 16 --idle-time-limit 3 --last-frame-duration 3 "$CAST" "$OUT/demo.gif"
ffmpeg -loglevel error -y -i "$OUT/demo.gif" -movflags faststart -pix_fmt yuv420p \
  -vf "scale=trunc(iw/2)*2:trunc(ih/2)*2" "$OUT/demo.mp4"
ls -lh "$OUT"
