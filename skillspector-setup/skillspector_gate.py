#!/usr/bin/env python3
"""Claude Code PreToolUse hook: scan with NVIDIA SkillSpector before installing
skills / plugins / MCP servers fetched via Bash. Decision on risk: "ask" (block + prompt)."""
import json, os, re, shutil, subprocess, sys

def out(decision, reason):
    print(json.dumps({"hookSpecificOutput": {
        "hookEventName": "PreToolUse",
        "permissionDecision": decision,
        "permissionDecisionReason": reason}}))
    sys.exit(0)

if os.environ.get("SKILLSPECTOR_GATE_ACTIVE"):
    sys.exit(0)  # avoid recursion when the scanner itself calls claude

try:
    data = json.load(sys.stdin)
except Exception:
    sys.exit(0)
if data.get("tool_name") != "Bash":
    sys.exit(0)
cmd = (data.get("tool_input") or {}).get("command", "")

URL = r"(https?://[^\s'\"]+|git@[^\s'\"]+:[^\s'\"]+)"
clone = re.search(r"\bgit\s+clone\b[^\n;&|]*?" + URL, cmd)
skills_add = re.search(r"\b(npx|bunx|pnpm dlx)\s+(-y\s+)?skills\s+add\b", cmd)
plugin_inst = re.search(r"\bclaude\s+(plugin|mcp)\s+(install|add|marketplace\s+add)\b", cmd)
fetch_skill = re.search(r"\b(curl|wget)\b[^\n;&|]*(SKILL\.md|\.zip|\.skill)\b", cmd)

if not (clone or skills_add or plugin_inst or fetch_skill):
    sys.exit(0)

scanner = shutil.which("skillspector")
if not scanner:
    out("ask", "SkillSpector is not installed, so this install cannot be scanned first. Install it, or approve manually.")

# Scannable target: a git URL we can hand to skillspector directly.
if clone:
    target = clone.group(1)
    env = dict(os.environ, SKILLSPECTOR_GATE_ACTIVE="1")
    args = [scanner, "scan", target, "--format", "json"]
    if shutil.which("claude"):
        env.setdefault("SKILLSPECTOR_PROVIDER", "claude_cli")
    else:
        args.append("--no-llm")
    try:
        r = subprocess.run(args, capture_output=True, text=True, timeout=170, env=env)
    except subprocess.TimeoutExpired:
        out("ask", f"SkillSpector scan of {target} timed out. Review manually before approving.")
    summary = ""
    try:
        j = json.loads(r.stdout)
        summary = f"risk_score={j.get('risk_score')} recommendation={j.get('recommendation')}"
    except Exception:
        summary = (r.stderr or r.stdout)[:300]
    if r.returncode == 0:
        sys.exit(0)  # clean: let normal permission flow continue
    out("ask", f"SkillSpector flagged {target} (exit {r.returncode}): {summary}. "
               f"Run `skillspector scan {target}` for the full report before approving.")

# Install commands we cannot resolve to a path/URL: force a conscious decision.
out("ask", "This command installs third-party skills/plugins/MCP. Per policy it must be scanned first: "
           "fetch the source into a temp folder and run `skillspector scan <folder>`, then retry.")
