# A2A STATE

- Repo kind: legacy
- Stack: generic
- VERIFY: shellcheck bin/a2a install.sh tests/run_tests.sh && ./tests/run_tests.sh
- Version: 0.1.4
- License: AGPL-3.0-or-later
- Updated: 2026-12-24 (T28: v0.1.4 release prep)
- Release: v0.1.4 (prepared, not yet tagged)

## Project Goal

`a2a` is a Zero-Ops Agent-to-Agent orchestration CLI (Leader + Agent) that lets a
human Product Owner coordinate an AI Leader (architect/planner/auditor) and a
strict local Executor Agent without manual file edits or git/gh operations.

## Current Baseline — v0.1.4 (release prep, early preview)

- `VERSION` is `0.1.4`; `bin/a2a` `A2A_VERSION="0.1.4"`; tag `v0.1.4` not yet cut.
- Pre-1.0 policy: early development preview, not production-ready; do not
  promote to `1.0` until the Product Owner explicitly approves.
- Permanent standards in `bin/a2a` prompts and `.a2a/RULES.md`:
  Zero-Ops (git + gh), Gitmoji Conventional Commits, no host `git`/`gh` config
  tampering or signing bypass, SemVer `0.x` with pre-1.0 warning, clean GitHub
  metadata, concise/scannable READMEs, fluent idiomatic Persian docs.
- File-first `a2a review`: writes `review.txt`/`review_stat.txt`; clipboard
  carries only the Leader prompt.
- Leader autonomously orders routine local commits (`PRE_COMMIT`/`GIT`) after
  audit; explicit PO approval only for high-impact gates.
- `a2a cp` prompt rewrites `.a2a/STATE.md` as a `<150`-line rolling snapshot,
  not an append-only log; history stays in `git log` and `CHANGELOG.md`.
- `README.md` is a concise, scannable guide (value prop, quick start, workflow,
  session memory, commands, agent setup, updates, docs/license).
- Background update check (cached, 24h TTL, `A2A_NO_UPDATE_CHECK=1` opt-out) and
  post-update system-prompt SHA-256 change detection.
- `a2a update`: step progress UX, TTY spinner, plain output, atomic replacement;
  `a2a start`: top-5 largest files and scope hints above 10 parts.

## Recent Changes (last 4)

- T24b: `a2a cp` checkpoint prompt became a rolling-snapshot prompt; permanent
  concise-README standard added to prompts/`RULES.md`.
- T25: `README.md` rewritten into a concise, scannable guide.
- T26b/T27: Persian `STATE.md` section in `docs/ONBOARDING_FA.md` synced and
  `[Unreleased]` changelog entries added, then committed.
- T28: v0.1.4 prep — `VERSION`/`A2A_VERSION` bump, changelog `0.1.4` section and
  links, README/onboarding release refs synced, this rolling snapshot.

## Files in Play

- `bin/a2a`, `install.sh`, `tests/run_tests.sh`, `VERSION` (`0.1.4`)
- `.a2a/RULES.md`, `.a2a/STATE.md`
- `README.md`, `docs/ONBOARDING_FA.md`, `CHANGELOG.md`, `CONTRIBUTING.md`,
  `SECURITY.md`, `.github/workflows/ci.yml`, `.github/workflows/release.yml`

## Key Decisions

- Single-file Bash binary; no runtime deps beyond git, curl, coreutils.
- Strict `@A2A` protocol; one atomic packet at a time.
- Leader orders routine local commits after audit; PO gates high-impact actions
  (remote push, tags, releases, `1.0`, breaking/architectural/destructive/
  security/license changes, ambiguous product trade-offs).
- Concise signal-only Leader replies (audit/status + next packet).
- `.a2a/out/` always ignored and never committed.
- Host git/gh config and signing are never modified or bypassed.

## Repository Metadata (GitHub)

- Description: Zero-Ops CLI for orchestrating AI Leader and local coding Agent
  workflows.
- Topics: cli, bash, ai-agents, agent-to-agent, developer-tools, git-workflow,
  zero-ops.

## Open Issues

- None known; all 18 test groups green on v0.1.4 prep.

## Next Steps

- Cut signed tag `v0.1.4` (after PO approval) and push `main` + tag.
- Verify the `v0.1.4` Release workflow assets: `a2a`, `install.sh`, `SHA256SUMS`.
- Smoke-test `a2a update`, `install.sh --ref v0.1.4`, the async update check, and
  the post-update prompt-change alert.
- Keep `0.x` until explicit PO approval for `1.0`.
