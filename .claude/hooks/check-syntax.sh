#!/usr/bin/env bash
# PostToolUse hook: check syntax of edited .sh and .json files.
# Reads the hook JSON on stdin. Exit 2 feeds the error back to Claude.
f="$(python3 -c 'import sys,json
try:
    print(json.load(sys.stdin).get("tool_input",{}).get("file_path",""))
except Exception:
    print("")' 2>/dev/null)"

[ -n "$f" ] && [ -f "$f" ] || exit 0

case "$f" in
  *.sh)
    out="$(bash -n "$f" 2>&1)" || { echo "bash syntax error in $f:" >&2; echo "$out" >&2; exit 2; }
    if command -v shellcheck >/dev/null 2>&1; then
      out="$(shellcheck -S warning "$f" 2>&1)" || { echo "shellcheck warnings in $f:" >&2; echo "$out" >&2; exit 2; }
    fi
    ;;
  *.json)
    out="$(python3 -m json.tool "$f" 2>&1 >/dev/null)" || { echo "invalid JSON in $f:" >&2; echo "$out" >&2; exit 2; }
    ;;
esac
exit 0
