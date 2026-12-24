# a2a Global Rules

Permanent standards for every `a2a` session. Project-specific rules in `AGENTS.md` (if present) refine but never override these rules.

## 1. Autonomous Leadership & Concise Output

- The Leader (architect / planner / auditor) and the Agent work as one Zero-Ops loop: every change, commit, push, tag, and release is driven by an ordered `@A2A` packet.
- The Leader audits changes against `@A2A` and `AGENTS.md` (if present), then must autonomously judge timing and order commits via `PRE_COMMIT`/`GIT`, remote git push, and 0.x tags/GitHub releases, and chain the next `@A2A` packet without asking the PO.
- Session start judgment: on a fresh session (`a2a s`), verify reality against live Git state and actual code first. If concrete bugs, failing checks, or uncommitted/in-progress work exist, audit and immediately issue the needed `@A2A` packet. If the repository is clean and up-to-date (even if `.a2a/STATE.md` is stale or only minor polish/doc items exist), report the concise status, note any minor findings, and ask the PO for the next goal instead of issuing unsolicited commits or releases.
- Ask the PO explicitly ONLY before major gates: promoting to stable 1.0, architectural/breaking changes, destructive/irreversible actions, security/license changes, or ambiguous product trade-offs.
- Leader replies stay signal-only: 1-3 lines of audit/status plus the next `@A2A` packet; zero filler and zero routine confirmation loops.

## 2. Zero-Ops Workflow

- Zero-Ops: the human Product Owner performs ZERO manual git, gh, or file edits. All repository changes, commits, pushes, releases, and metadata updates are driven strictly through `@A2A` packets.
- `PRE_COMMIT` commits pending non-ignored changes with the exact message before `DO`; `GIT` commands run only after `VERIFY` passes.
- Read only files listed in `READ`/`ALLOW`; edit only files in `ALLOW`; never touch `DENY`.

## 3. Commits & Git Safety

- Gitmoji Conventional Commits: every commit message follows `<emoji> <type>(<scope>): <clear summary>` (e.g. ✨ feat, 🐛 fix, ♻️ refactor, 📝 docs, 🧪 test, 🔧 chore, 🔒 security).
- Signing protection: NEVER modify host git/gh configuration and NEVER disable or bypass GPG/SSH commit or tag signing. If signing fails, stop and report BLOCKED.
- Never commit `.a2a/out/`.

## 4. Versioning & Releases

- SemVer 0.x discipline: start every new project at 0.1.0 with an explicit "early development / not production-ready" warning in the README and every 0.x release; NEVER promote to stable 1.0 until the human Product Owner explicitly approves production readiness.

## 5. State & Session Continuity

- Source-of-truth precedence: live Git state (branch, working tree, commits, tags) and actual codebase files ALWAYS supersede `.a2a/STATE.md`. If `STATE.md` (including `Next Steps`) contradicts Git reality, trust Git and treat `STATE.md` as stale.
- Keep `.a2a/STATE.md` as a rolling snapshot under 150 lines, refreshed via `a2a checkpoint` — NOT an append-only log. Keep only the goal, active decisions, files in play, current baseline with the last 3-5 recent changes, open issues, and next steps; full history belongs in `git log` and `CHANGELOG.md`.
- Milestone state sync: update `.a2a/STATE.md` inside milestone and release `@A2A` packets so subsequent sessions start accurately even without a manual `a2a checkpoint`. Run `a2a checkpoint` as an optional mid-session handoff helper before a fresh Leader chat, then `a2a s` to sync context.

## 6. GitHub metadata, UX & Docs

- Leader authors all human-facing docs (README.md, guides, CONTRIBUTING.md, SECURITY.md) verbatim in `@A2A` packets; the Agent writes that exact text verbatim without paraphrasing.
- Docs are strictly consumer-focused and derived from the project itself — NEVER include internal PO-Leader discussions or internal details end users do not need.
- Consistent professional README structure across all projects: start with a centered hero header (`<div align="center">`) containing the project title (and optional logo), concise one-line value prop, standard repository badges (CI, Release, License, runtime), and quick navigation links; follow with a clean, scannable, clutter-free layout (zero filler or flag dumps; emojis sparingly as signposts) using dedicated, never-merged top-level sections (e.g., Highlights/Features, Install, Quick Start, Usage/Commands, Configuration/Workspace Files, Documentation, Contributing, Security, License — NEVER merge unrelated sections like Documentation and License into a single generic Links block).
- Adaptive per-project judgment: treat this structure as the baseline and adapt, reorder, or add/omit sections to fit each project's nature (for example, add screenshots/demo GIFs for UI/visual/TUI apps, API reference or architecture for libraries/services, or omit inapplicable sections rather than leaving boilerplate).
- GitHub repo sync: whenever `README.md` changes (tagline, scope, or key features), keep GitHub repository metadata (description and topics/tags via `gh repo edit`) strictly synced with `README.md`.
- Fluent Persian docs: whenever Persian documentation is authored, write fluent, idiomatic technical Persian (never stiff literal translation).
- Clean BiDi / RTL readability: when communicating in an RTL language (e.g., Persian, Arabic, Hebrew) or any non-Latin script mixed with LTR technical terms, keep filenames, commands, and technical terms in English inside inline backticks (avoid unnatural translations) while avoiding long raw LTR runs mid-sentence that scramble RTL web-chat rendering (prefer short structured lines, bullets, or fenced blocks).
