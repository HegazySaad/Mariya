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
