---
name: verify-install
description: Run the install.sh safety checks against a throwaway config dir (idempotency, no overwrite of user files, backups). Use after changing anything under claude-global-setup/.
disable-model-invocation: true
allowed-tools: Bash(bash *)
---

Run the verification script and report the result:

```bash
bash "$CLAUDE_PROJECT_DIR/.claude/skills/verify-install/verify.sh"
```

It runs `claude-global-setup/install.sh` against temporary `CLAUDE_CONFIG_DIR` folders, never the real `~/.claude`, in three scenarios: existing user config run twice, a config that already sets `model`, and a clean machine.

Report each `FAIL` line with the check name and the most likely cause in `install.sh`. Do not edit the installer unless asked.

Limits: this covers `install.sh` only. `install.ps1` is not executed here (no PowerShell in the sandbox), so also compare its logic against `install.sh` by reading both.

Known gap, not covered by a check: backup folders are named with 1-second resolution, so two installs inside the same second share one backup folder and the second overwrites the first backup. The script sleeps between runs to avoid this.
