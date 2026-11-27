# Mariya

ريبو إعدادات، مش مشروع كود. بيسطّب إعدادات Claude Code العالمية (توجيه النماذج) على جهاز المستخدم.

## الملفات
- `claude-global-setup/CLAUDE.global.md`: المصدر الوحيد لبلوك التوجيه. بيتحقن في `~/.claude/CLAUDE.md`.
- `claude-global-setup/agents/*.md`: ثلاثة agents (haiku وsonnet وopus). تتنسخ لـ `~/.claude/agents` ولا تكتب فوق ملف موجود.
- `claude-global-setup/install.sh` و`install.ps1`: نفس المنطق بلغتين. أي تعديل في واحد لازم يتعكس في التاني.
- `.claude/settings.json`: البلجنز المفعّلة وhook فحص الـ syntax.

## قواعد
- ماتغيّرش علامتي `<!-- routing:start -->` و`<!-- routing:end -->`. الـ regex في الـ installers معتمد عليهم.
- التسطيب لازم يفضل idempotent: يعمل backup قبل أي كتابة، ولا يمسح ولا يكتب فوق إعدادات المستخدم الموجودة.
- التسطيب بيعدّل ملفات المستخدم الحقيقية. اختبره بـ `CLAUDE_CONFIG_DIR` على مجلد مؤقت، مش على `~/.claude`.
- `install.sh` محتاج `python3` للتعامل مع JSON.
- الريبو بيستخدم الفرع اللي الجلسة محددة. ماتعملش PR من غير طلب.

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
