#!/usr/bin/env bash
set -euo pipefail

HERE="$(cd "$(dirname "$0")/.." && pwd)"
LUA="$(command -v lua5.4 || command -v lua)"
"$LUA" -v 2>&1 | grep -q "Lua 5.4" || { echo "Lua 5.4 not found" >&2; exit 1; }
"$LUA" "$HERE/tests/unit.lua" "$HERE"
