#!/usr/bin/env bash
set -euo pipefail

HERE="$(cd "$(dirname "$0")/../.." && pwd)"

die() {
  printf 'FAIL: %s\n' "$*" >&2
  if [ -n "${STARTED:-}" ]; then
    printf '%s\n' '--- last frame ---' >&2
    frame >&2 || true
  fi
  exit 1
}

bin() {
  local dir="$1" name="$2"
  if [ -n "$dir" ]; then echo "$dir/$name"; else command -v "$name"; fi
}
THURBOX="$(bin "${THURBOX_BIN:-}" thurbox)" || die "thurbox not found"
THURBOX_CLI="$(bin "${THURBOX_BIN:-}" thurbox-cli)" || die "thurbox-cli not found"
command -v tmux >/dev/null || die "tmux not found"

ROOT="$(mktemp -d "${TMPDIR:-/tmp}/thurbox-modeline-e2e.XXXXXX")"
export HOME="$ROOT/home" XDG_CONFIG_HOME="$ROOT/config" XDG_DATA_HOME="$ROOT/data"
export XDG_STATE_HOME="$ROOT/state" XDG_CACHE_HOME="$ROOT/cache"
export TMUX_TMPDIR="$ROOT/tmux" THURBOX_SOCKET="thurbox-modeline-e2e"
unset THURBOX_CONFIG_DIR THURBOX_DATA_DIR THURBOX_UI_DIR FLEET_CONFIG TMUX
mkdir -p "$HOME" "$XDG_CONFIG_HOME" "$XDG_DATA_HOME" "$XDG_STATE_HOME" "$XDG_CACHE_HOME" "$TMUX_TMPDIR"
DRIVER="modeline-e2e"
cleanup() {
  tmux -L "$DRIVER" kill-server >/dev/null 2>&1 || true
  tmux -L "$THURBOX_SOCKET" kill-server >/dev/null 2>&1 || true
  if [ -n "${KEEP:-}" ]; then echo "sandbox kept at $ROOT"; else rm -rf "$ROOT"; fi
}
trap cleanup EXIT INT TERM

frame() { tmux -L "$DRIVER" capture-pane -p -t modeline; }
wait_for() {
  for _ in $(seq 75); do
    if frame | grep -Fq -- "$1"; then return 0; fi
    sleep 0.2
  done
  die "$2"
}
wait_gone() {
  for _ in $(seq 75); do
    if ! frame | grep -Fq -- "$1"; then return 0; fi
    sleep 0.2
  done
  die "$2"
}

tmux -L "$DRIVER" -f /dev/null new-session -d -s modeline -x 140 -y 40 "$THURBOX"
STARTED=1
wait_for "No sessions yet" "thurbox did not start"
case "$("$THURBOX_CLI" --json mod check | grep -o '"dir":"[^"]*"' | head -1)" in
  *"$ROOT"*) ;;
  *) die "the interface is outside the sandbox" ;;
esac
if frame | grep -Fq "no session selected"; then die "a modeline is drawn before the install"; fi

"$THURBOX_CLI" mod install "$HERE" >/dev/null || die "mod install failed"
"$THURBOX_CLI" --json mod check | grep -q '"ok":true' || die "mod check is not ok"
"$THURBOX_CLI" --json mod check | grep -q '"modeline"' || die "the modeline is not loaded"
wait_for "no session selected" "the modeline did not appear"

"$THURBOX_CLI" mod remove modeline >/dev/null || die "mod remove failed"
wait_gone "no session selected" "the modeline stayed after mod remove"
echo "ok: installed, drawn and removed"
