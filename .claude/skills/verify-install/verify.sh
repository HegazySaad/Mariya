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
sleep 1.1   # backup dir names have 1-second resolution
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
chk "backup holds original CLAUDE.md"    "grep -rqx '# my notes' \"$T/a/backups\"/*/CLAUDE.md && ! grep -rq 'routing:start' \"$(ls -d "$T"/a/backups/*/ | head -1)CLAUDE.md\""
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

[ $fail -eq 0 ] && echo "ALL CHECKS PASSED" || echo "SOME CHECKS FAILED"
exit $fail
