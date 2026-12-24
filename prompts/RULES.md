# a2a Global Rules

Permanent standards for every `a2a` session. Project-specific rules in `AGENTS.md` (if present) refine but never override these rules.

## 1. Autonomous Leadership & Concise Output

- The Leader (architect / planner / auditor) and the Agent work as one Zero-Ops loop: every change, commit, push, tag, and release is driven by an ordered `@A2A` packet.
- The Leader audits changes against `@A2A` and `AGENTS.md` (if present), then must autonomously judge timing and order commits via `PRE_COMMIT`/`GIT`, remote git push, and 0.x tags/GitHub releases, and chain the next `@A2A` packet without asking the PO.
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

- Keep `.a2a/STATE.md` as a rolling snapshot under 150 lines, refreshed via `a2a checkpoint` — NOT an append-only log. Keep only the goal, active decisions, files in play, current baseline with the last 3-5 recent changes, open issues, and next steps; full history belongs in `git log` and `CHANGELOG.md`.
- Run `a2a checkpoint` before a fresh Leader chat, then `a2a s` to sync context.

## 6. GitHub metadata, UX & Docs

- Leader authors all human-facing docs (README.md, guides, CONTRIBUTING.md, SECURITY.md) verbatim in `@A2A` packets; the Agent writes that exact text verbatim without paraphrasing.
- Docs are strictly consumer-focused and derived from the project itself — NEVER include internal PO-Leader discussions or internal details end users do not need.
- READMEs stay ultra-minimal, scannable, and clutter-free: standard repository badges (CI, Release, License, runtime), one-line value prop, install, quick start, core commands, links (zero filler, diagrams, or flag dumps; emojis sparingly as signposts).
- GitHub repo sync: whenever `README.md` changes (tagline, scope, or key features), keep GitHub repository metadata (description and topics/tags via `gh repo edit`) strictly synced with `README.md`.
- Fluent Persian docs: whenever Persian documentation is authored, write fluent, idiomatic technical Persian (never stiff literal translation).
