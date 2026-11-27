# AGENTS.md

<!-- handoff:learnings:begin -->
## Session Learnings (auto-updated by handoff)

### Implicit Rules
- Reply to user (Hegazy, call him Hegazy or Abu Mariya) in Egyptian Arabic; TV scripts in Emirati Arabic; no tashkeel; no emoji
- Dev branch claude/peaceful-knuth-0lm3qz only; no PR unless asked
- Commit trailers: Co-Authored-By + Claude-Session
- install.sh needs python3
- Test installers only with CLAUDE_CONFIG_DIR on temp dir, never real ~/.claude
- Routing markers <!-- routing:start/end --> must not change

### Key Decisions
- Decision: install via claude plugin install name@anthropic-plugin-directory — Reason: SuggestPluginInstall card invisible to user, no tool enables claude.ai account plugins.
- Decision: env setup script installs plugins so every new cloud session gets them — Reason: persistent across sessions; unproven until fresh session.
- Decision: verify.sh is fixed script, not free-form skill prose — Reason: deterministic result.
- Decision: backup folder suffixed with PID — Reason: 1-second timestamp let second run overwrite original backup.
- Decision: backup check order-independent — Reason: PID suffix broke chronological name sort.

<!-- handoff:learnings:end -->
