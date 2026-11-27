#!/usr/bin/env bash
# Verify claude-global-setup/install.sh against a throwaway CLAUDE_CONFIG_DIR.
# Never touches the real ~/.claude. Prints PASS/FAIL per check, exits 1 on any FAIL.
root="${CLAUDE_PROJECT_DIR:-$(git rev-parse --show-toplevel 2>/dev/null || pwd)}"
inst="$root/claude-global-setup/install.sh"
[ -f "$inst" ] || { echo "FAIL install.sh not found at $inst"; exit 1; }

fail=0
ok()  { echo "PASS $1"; }
bad() { echo "FAIL $1"; fail=1; }
chk() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }

T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
export CLAUDE_CONFIG_DIR="$T/a"; mkdir -p "$T/a/agents"

# Scenario A: existing user config
printf '# my notes\n' > "$T/a/CLAUDE.md"
printf '{"theme":"dark"}\n' > "$T/a/settings.json"
printf 'mine\n' > "$T/a/agents/haiku-worker.md"
cp "$T/a/CLAUDE.md" "$T/orig-claude.md"

bash "$inst" >"$T/run1.log" 2>&1; r1=$?
chk "run 1 exits 0" "[ $r1 -eq 0 ]"
cp "$T/a/CLAUDE.md" "$T/after1-claude.md"; cp "$T/a/settings.json" "$T/after1-settings.json"
bash "$inst" >"$T/run2.log" 2>&1; r2=$?
chk "run 2 exits 0" "[ $r2 -eq 0 ]"

chk "exactly one routing block"          "[ \"\$(grep -c 'routing:start' \"$T/a/CLAUDE.md\")\" -eq 1 ]"
chk "user text in CLAUDE.md preserved"   "grep -q 'my notes' \"$T/a/CLAUDE.md\""
chk "run 2 changes nothing (CLAUDE.md)"  "cmp -s \"$T/after1-claude.md\" \"$T/a/CLAUDE.md\""
chk "run 2 changes nothing (settings)"   "cmp -s \"$T/after1-settings.json\" \"$T/a/settings.json\""
chk "existing agent not overwritten"     "[ \"\$(cat \"$T/a/agents/haiku-worker.md\")\" = mine ]"
chk "missing agents created (3 total)"   "[ \"\$(ls \"$T/a/agents\" | wc -l)\" -eq 3 ]"
chk "settings.json valid JSON"           "python3 -m json.tool \"$T/a/settings.json\" >/dev/null"
chk "user settings key preserved"        "grep -q '\"theme\"' \"$T/a/settings.json\""
chk "model=sonnet added when absent"     "grep -q '\"model\": \"sonnet\"' \"$T/a/settings.json\""
chk "one backup holds the untouched original" "[ \"\$(grep -L 'routing:start' \"$T\"/a/backups/*/CLAUDE.md | wc -l)\" -eq 1 ] && grep -Lq 'routing:start' \"$T\"/a/backups/*/CLAUDE.md"
chk "two runs made two backup dirs"      "[ \"\$(ls \"$T/a/backups\" | wc -l)\" -eq 2 ]"

# Scenario B: model already set must stay untouched
export CLAUDE_CONFIG_DIR="$T/b"; mkdir -p "$T/b"
printf '{"model":"opus"}\n' > "$T/b/settings.json"
bash "$inst" >/dev/null 2>&1
chk "existing model setting untouched"   "grep -q '\"model\":\"opus\"' \"$T/b/settings.json\" || grep -q '\"model\": \"opus\"' \"$T/b/settings.json\""

# Scenario C: clean machine (no config at all)
export CLAUDE_CONFIG_DIR="$T/c"
bash "$inst" >/dev/null 2>&1; rc=$?
chk "fresh install on empty dir works"   "[ $rc -eq 0 ] && grep -q 'routing:start' \"$T/c/CLAUDE.md\" && [ \"\$(ls \"$T/c/agents\" | wc -l)\" -eq 3 ]"

# Scenario D: invalid settings.json must abort BEFORE any write
export CLAUDE_CONFIG_DIR="$T/d"; mkdir -p "$T/d"
printf '# notes\n' > "$T/d/CLAUDE.md"; printf '{bad' > "$T/d/settings.json"
cp "$T/d/CLAUDE.md" "$T/d.orig"
bash "$inst" >"$T/d.log" 2>&1; rc=$?
chk "invalid settings.json: exits non-zero"       "[ $rc -ne 0 ]"
chk "invalid settings.json: clear error message"  "grep -q 'not valid JSON' \"$T/d.log\""
chk "invalid settings.json: CLAUDE.md untouched"  "cmp -s \"$T/d.orig\" \"$T/d/CLAUDE.md\""
chk "invalid settings.json: no agents/backup written" "[ ! -e \"$T/d/agents\" ] && [ ! -e \"$T/d/backups\" ]"
chk "invalid settings.json: file left as is"      "[ \"\$(cat \"$T/d/settings.json\")\" = '{bad' ]"

# Scenario E: marker mentioned inline in user prose must not swallow user text
export CLAUDE_CONFIG_DIR="$T/e"; mkdir -p "$T/e"
printf 'doc: use <!-- routing:start --> to open\nIMPORTANT USER TEXT\n<!-- routing:start -->\nold\n<!-- routing:end -->\n' > "$T/e/CLAUDE.md"
bash "$inst" >/dev/null 2>&1; rc=$?
chk "inline marker: install succeeds"             "[ $rc -eq 0 ]"
chk "inline marker: user text survives"           "grep -q 'IMPORTANT USER TEXT' \"$T/e/CLAUDE.md\" && grep -q 'use <!-- routing:start --> to open' \"$T/e/CLAUDE.md\""
chk "inline marker: real block updated once"      "[ \"\$(grep -c '^<!-- routing:start -->\$' \"$T/e/CLAUDE.md\")\" -eq 1 ] && grep -q 'Adaptive Routing' \"$T/e/CLAUDE.md\" && ! grep -qx 'old' \"$T/e/CLAUDE.md\""

# Scenario F: start marker without end marker must abort without writing
export CLAUDE_CONFIG_DIR="$T/f"; mkdir -p "$T/f"
printf '# x\n<!-- routing:start -->\nhalf a block\n' > "$T/f/CLAUDE.md"; cp "$T/f/CLAUDE.md" "$T/f.orig"
bash "$inst" >"$T/f.log" 2>&1; rc=$?
chk "dangling start marker: aborts, nothing written" "[ $rc -ne 0 ] && cmp -s \"$T/f.orig\" \"$T/f/CLAUDE.md\" && grep -q 'routing:end' \"$T/f.log\""

# Scenario G: two complete blocks must not multiply or change on re-run
export CLAUDE_CONFIG_DIR="$T/g"; mkdir -p "$T/g"
printf '<!-- routing:start -->\na\n<!-- routing:end -->\nmiddle text\n<!-- routing:start -->\nb\n<!-- routing:end -->\n' > "$T/g/CLAUDE.md"
bash "$inst" >/dev/null 2>&1; cp "$T/g/CLAUDE.md" "$T/g.after1"; bash "$inst" >/dev/null 2>&1
chk "two blocks: middle text kept, count stays 2" "grep -q 'middle text' \"$T/g/CLAUDE.md\" && [ \"\$(grep -c '^<!-- routing:start -->\$' \"$T/g/CLAUDE.md\")\" -eq 2 ]"
chk "two blocks: re-run is a no-op"               "cmp -s \"$T/g.after1\" \"$T/g/CLAUDE.md\""

# Scenario H: missing python3 must fail early with a clear message and write nothing
export CLAUDE_CONFIG_DIR="$T/h"
PATH=/nonexistent /bin/bash "$inst" >"$T/h.log" 2>&1; rc=$?
chk "no python3: clear error, nothing created"    "[ $rc -ne 0 ] && grep -q 'python3 is required' \"$T/h.log\" && [ ! -e \"$T/h\" ]"

[ $fail -eq 0 ] && echo "ALL CHECKS PASSED" || echo "SOME CHECKS FAILED"
exit $fail
