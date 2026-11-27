#!/usr/bin/env bash
# Same logic as install.ps1 (Linux/macOS/Git-Bash). Needs python3 for JSON.
set -e
command -v python3 >/dev/null 2>&1 || { echo "Error: python3 is required but was not found. Nothing was changed." >&2; exit 1; }
src="$(cd "$(dirname "$0")" && pwd)"; dst="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"

# Pre-flight: validate every file we will touch BEFORE writing anything.
python3 - "$dst" <<'PY'
import sys,re,json,os
dst=sys.argv[1]
s=f"{dst}/settings.json"
if os.path.exists(s):
    if not os.access(s,os.W_OK): sys.exit(f"Error: {s} is not writable. Nothing was changed.")
    try: json.load(open(s,encoding="utf-8"))
    except Exception as e: sys.exit(f"Error: {s} is not valid JSON ({e}). Fix it first. Nothing was changed.")
p=f"{dst}/CLAUDE.md"
if os.path.exists(p):
    cur=open(p,encoding="utf-8").read()
    if re.search(r"^<!-- routing:start -->[ \t\r]*$",cur,re.M) and not re.search(r"^<!-- routing:start -->[ \t\r]*\n.*?^<!-- routing:end -->[ \t\r]*$",cur,re.M|re.S):
        sys.exit(f"Error: {p} has a routing:start line without a matching routing:end line. Fix or remove it first. Nothing was changed.")
PY

mkdir -p "$dst/agents"; bk="$dst/backups/routing-$(date +%Y%m%d-%H%M%S)-$$"; mkdir -p "$bk"
for f in CLAUDE.md settings.json; do [ -f "$dst/$f" ] && cp "$dst/$f" "$bk/"; done
cp -r "$dst/agents" "$bk/agents"
python3 - "$src" "$dst" <<'PY'
import sys,re,json,os
src,dst=sys.argv[1:]
blk="<!-- routing:start -->\n"+open(f"{src}/CLAUDE.global.md",encoding="utf-8").read().rstrip()+"\n<!-- routing:end -->"
p=f"{dst}/CLAUDE.md"; cur=open(p,encoding="utf-8").read() if os.path.exists(p) else ""
# Markers count only when alone on their own line, so prose that mentions them is left alone.
# Only the first block is replaced.
pat=re.compile(r"^<!-- routing:start -->[ \t\r]*\n.*?^<!-- routing:end -->[ \t\r]*$",re.M|re.S)
cur=pat.sub(lambda m:blk,cur,count=1) if pat.search(cur) else (cur.rstrip()+"\n\n"+blk+"\n").lstrip()
open(p,"w",encoding="utf-8").write(cur)
for a in sorted(os.listdir(f"{src}/agents")):
    if not a.endswith(".md"): continue
    t=f"{dst}/agents/{a}"
    if os.path.exists(t): print("kept existing",a)
    else: open(t,"w",encoding="utf-8").write(open(f"{src}/agents/{a}",encoding="utf-8").read())
s=f"{dst}/settings.json"; j=json.load(open(s,encoding="utf-8")) if os.path.exists(s) else {}
if "model" not in j: j["model"]="sonnet"; json.dump(j,open(s,"w",encoding="utf-8"),indent=2); print("settings: model=sonnet added")
else: print("settings: model already set, untouched")
PY
echo "Done. Backup: $bk"
