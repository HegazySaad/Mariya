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

It runs `claude-global-setup/install.sh` against temporary `CLAUDE_CONFIG_DIR` folders, never the real `~/.claude`, in these scenarios: existing user config run twice, a config that already sets `model`, a clean machine, invalid `settings.json` (must abort before any write), a routing marker mentioned inline in user prose (user text must survive), a dangling start marker (must abort), two complete blocks (must not multiply), and missing `python3` (clear early error).

Report each `FAIL` line with the check name and the most likely cause in `install.sh`. Do not edit the installer unless asked.

Limits: this covers `install.sh` only. `install.ps1` is not executed here (no PowerShell in the sandbox), so also compare its logic against `install.sh` by reading both.

Back-to-back runs (no pause between them) are deliberate: backup folder names include the process id, so two installs in the same second must still make two separate backups, and the first backup must keep the original files.
