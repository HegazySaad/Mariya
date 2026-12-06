#!/usr/bin/env python3
"""One-time global setup: installs SkillSpector, the gate hook, and a CLAUDE.md policy.
Run on YOUR machine:  python setup.py        (undo: restore the *.bak.skillspector files)"""
import json, os, shutil, subprocess, sys
from pathlib import Path

HOME = Path.home() / ".claude"
HOOK_DST = HOME / "hooks" / "skillspector_gate.py"
AUDIT_DST = HOME / "hooks" / "skillspector_audit.py"
SETTINGS = HOME / "settings.json"
CLAUDE_MD = HOME / "CLAUDE.md"
MARK = "<!-- skillspector-policy -->"
POLICY = f"""
{MARK}
## Security gate: scan before installing
- Before installing, enabling, cloning or running ANY third-party skill, plugin, agent or MCP server,
  scan it first with `skillspector scan <path-or-git-url>` and report the result.
- Never install if exit code is 1 or 2 without my explicit approval after showing the report.
- If skillspector is missing, tell me instead of skipping the scan.
"""

def sh(*a):
    print("+", " ".join(a)); return subprocess.run(a).returncode

def install_tool():
    if shutil.which("skillspector"):
        print("skillspector already installed"); return
    src = "git+https://github.com/NVIDIA/skillspector.git"
    if shutil.which("uv"):
        rc = sh("uv", "tool", "install", "--python", "3.13", src)
    elif shutil.which("pipx"):
        rc = sh("pipx", "install", "--python", "python3.13", src)
    else:
        sys.exit("Need uv or pipx plus Python 3.12/3.13. Install one, then rerun.")
    if rc: sys.exit("skillspector install failed (see output above)")

def backup(p: Path):
    if p.exists():
        b = p.with_name(p.name + ".bak.skillspector")
        if not b.exists(): shutil.copy2(p, b)

def main():
    install_tool()
    HOOK_DST.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(Path(__file__).with_name("skillspector_gate.py"), HOOK_DST)

    shutil.copy2(Path(__file__).with_name("skillspector_audit.py"), AUDIT_DST)

    backup(SETTINGS)
    s = json.loads(SETTINGS.read_text(encoding="utf-8")) if SETTINGS.exists() else {}
    py = "python" if os.name == "nt" else "python3"
    cmd = f'{py} "{HOOK_DST}"'
    pre = s.setdefault("hooks", {}).setdefault("PreToolUse", [])
    if not any(cmd in h.get("command", "") for e in pre for h in e.get("hooks", [])):
        pre.append({"matcher": "Bash", "hooks": [{"type": "command", "command": cmd, "timeout": 180}]})
    acmd = f'{py} "{AUDIT_DST}" hook'
    ss = s["hooks"].setdefault("SessionStart", [])
    if not any(acmd in h.get("command", "") for e in ss for h in e.get("hooks", [])):
        ss.append({"hooks": [{"type": "command", "command": acmd, "timeout": 30}]})
    SETTINGS.write_text(json.dumps(s, indent=2, ensure_ascii=False), encoding="utf-8")

    backup(CLAUDE_MD)
    cur = CLAUDE_MD.read_text(encoding="utf-8") if CLAUDE_MD.exists() else ""
    if MARK not in cur:
        CLAUDE_MD.write_text(cur + POLICY, encoding="utf-8")
    print("Done. Restart Claude Code. Verify with: skillspector --help")

if __name__ == "__main__":
    main()
