#!/usr/bin/env python3
"""Periodic SkillSpector audit of installed skills.
  SessionStart hook:  python skillspector_audit.py hook   (fast; may spawn a background run)
  Manual / background: python skillspector_audit.py run [--force]
Only skills whose content hash changed since the last scan are rescanned.
Env: SKILLSPECTOR_AUDIT_HOURS (default 24), SKILLSPECTOR_AUDIT_LLM=1 to use LLM analysis."""
import hashlib, json, os, shutil, subprocess, sys, time
from pathlib import Path

HOME = Path.home() / ".claude"
ROOTS = [HOME / "skills", HOME / "plugins"]
DIR = HOME / "skillspector-reports"
STATE = DIR / "state.json"
LOCK = DIR / "run.lock"
INTERVAL = float(os.environ.get("SKILLSPECTOR_AUDIT_HOURS", "24")) * 3600
RISK_LIMIT = 50  # same threshold SkillSpector uses for exit code 1

def load():
    try: return json.loads(STATE.read_text(encoding="utf-8"))
    except Exception: return {"last_run": 0, "skills": {}}

def skill_dirs():
    seen = set()
    for root in ROOTS:
        if root.exists():
            for f in root.rglob("SKILL.md"):
                if f.parent not in seen:
                    seen.add(f.parent); yield f.parent

def dir_hash(d: Path):
    h = hashlib.sha256()
    for f in sorted(p for p in d.rglob("*") if p.is_file())[:500]:
        try: h.update(str(f.relative_to(d)).encode()); h.update(f.read_bytes())
        except OSError: pass
    return h.hexdigest()

def flagged(st):
    return {k: v for k, v in st["skills"].items()
            if v.get("exit") not in (0, None) or (v.get("risk_score") or 0) > RISK_LIMIT}

def run(force=False):
    DIR.mkdir(parents=True, exist_ok=True)
    if LOCK.exists() and time.time() - LOCK.stat().st_mtime < 3600:
        return
    LOCK.write_text(str(os.getpid()))
    try:
        scanner = shutil.which("skillspector")
        st = load()
        if not scanner:
            st["error"] = "skillspector not installed"; st["last_run"] = time.time()
            STATE.write_text(json.dumps(st, indent=2)); return
        st.pop("error", None)
        env = dict(os.environ, SKILLSPECTOR_GATE_ACTIVE="1")
        use_llm = os.environ.get("SKILLSPECTOR_AUDIT_LLM") == "1"
        if use_llm and shutil.which("claude"): env.setdefault("SKILLSPECTOR_PROVIDER", "claude_cli")
        current = {}
        for d in skill_dirs():
            key, hsh = str(d), dir_hash(d)
            old = st["skills"].get(key)
            if old and old.get("hash") == hsh and not force:
                current[key] = old; continue
            args = [scanner, "scan", key, "--format", "json"] + ([] if use_llm else ["--no-llm"])
            try:
                r = subprocess.run(args, capture_output=True, text=True, timeout=300, env=env)
                try: j = json.loads(r.stdout)
                except Exception: j = {}
                current[key] = {"hash": hsh, "exit": r.returncode, "risk_score": j.get("risk_score"),
                                "recommendation": j.get("recommendation"), "scanned": time.time()}
            except subprocess.TimeoutExpired:
                current[key] = {"hash": hsh, "exit": 2, "recommendation": "TIMEOUT", "scanned": time.time()}
        st["skills"], st["last_run"] = current, time.time()
        STATE.write_text(json.dumps(st, indent=2), encoding="utf-8")
        bad = flagged(st)
        lines = [f"SkillSpector audit {time.strftime('%Y-%m-%d %H:%M')}: {len(current)} skills, {len(bad)} flagged"]
        lines += [f"- {k}: risk={v.get('risk_score')} rec={v.get('recommendation')} exit={v.get('exit')}" for k, v in bad.items()]
        (DIR / "latest.txt").write_text("\n".join(lines), encoding="utf-8")
    finally:
        try: LOCK.unlink()
        except OSError: pass

def hook():
    st = load()
    if time.time() - st.get("last_run", 0) > INTERVAL:
        kw = {"stdout": subprocess.DEVNULL, "stderr": subprocess.DEVNULL, "stdin": subprocess.DEVNULL}
        if os.name == "nt": kw["creationflags"] = 0x00000008 | 0x00000200
        else: kw["start_new_session"] = True
        subprocess.Popen([sys.executable, __file__, "run"], **kw)
    msg = ""
    if st.get("error"):
        msg = f"SkillSpector audit cannot run: {st['error']}."
    else:
        bad = flagged(st)
        if bad:
            msg = ("SkillSpector audit found risky installed skills (review before relying on them): "
                   + "; ".join(f"{Path(k).name} (risk {v.get('risk_score')}, {v.get('recommendation')})"
                               for k, v in list(bad.items())[:10])
                   + f". Full list: {DIR / 'latest.txt'}")
    if msg:
        print(json.dumps({"hookSpecificOutput": {"hookEventName": "SessionStart", "additionalContext": msg}}))

if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "run"
    hook() if mode == "hook" else run("--force" in sys.argv)
