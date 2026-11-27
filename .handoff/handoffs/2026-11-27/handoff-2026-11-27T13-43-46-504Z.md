---
date: 2026-11-27T13:43:46.504Z
project: Mariya
session: e94efdf7
schema_version: 1
next_steps_count: 3
has_blockers: false
keywords: craft-anything, mcp setup, claude code plugin, craft-anything-cli
headline: Goal: install Craft Anything (github storytold/craft-anything) as tool/MCP for Claude Code. Intent: user wants rebuild/s
---

# Session Handoff Snapshot
> **Generated:** 11/27/2026, 1:43:46 PM

## 🎯 High-Level Objective
* **Goal:** Goal: install Craft Anything (github storytold/craft-anything) as tool/MCP for Claude Code. Intent: user wants rebuild/study tooling usable in own Claude Code workflow.

## 📌 Current State & Next Steps
* **Status:** Done in container: build, doctor, setup, ai backend. Container install temporary, lost at session end. Remaining: user installs on own machine; rebuild not yet tried.
* **Next Action:** User installs on own machine: git clone https://github.com/storytold/craft-anything; cargo install --path apps/craft-anything-cli (Rust 1.97+); craft-anything-cli doctor; setup --client claude_code --yes; ai add Claude Code --kind agent_cli --model claude-code; restart Claude Code

### Remaining Queue
- [ ] Optionally test craft-anything-cli rebuild on a sample site
- [ ] If doctor misses Claude Code, check open issue about detection and share doctor output

## 🛠️ Modified Files Delta
* /root/.claude.json: added mcpServers.craft-anything (container only)
* /root/.claude/skills/craft-anything: skill installed (container only)

## 🚫 Failed Approaches (DO NOT RETRY)
* Approach: GitHub releases API via curl → Result: 403 repo not enabled for session → Lesson: call add_repo first
* Approach: sleep-based polling of build → Result: blocked by harness → Lesson: use Monitor with until-loop

## Key Decisions
- Decision: clone via add_repo read access to /home/user/storytold/craft-anything — Reason: GitHub API returned 403 until repo attached
- Decision: run setup without --allow-run — Reason: code-running tools should still ask before executing
- Decision: do not edit Default cloud environment setup script — Reason: user interrupted and chose own-machine install; Default env is shared across all repos

## 🙋 User Decisions (made by the human)
- **Install Craft Anything on own machine, not via cloud environment setup script**
  - Rejected: Environment setup script that builds tool each session

## Summary
Built craft-anything-cli v0.6.1 from source in ephemeral cloud container (Rust 1.97, ~7min). doctor healthy, MCP self-test ok (30 tools default). Registered via setup --client claude_code (no --allow-run), skill installed, Claude Code added as agent_cli backend, ai test ok. User then chose own-machine install over environment setup-script; Default env not modified.

---
*A short hint surfaces on session start; full context loads only if your next prompt matches a keyword above, or via manual `/handoff-resume`. The same record is available as a sibling `.json` file for external tools.*