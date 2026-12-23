# A2A STATE

- Repo kind: legacy
- Stack: generic
- VERIFY: shellcheck bin/a2a install.sh tests/run_tests.sh && ./tests/run_tests.sh
- Version: 0.1.3
- License: AGPL-3.0-or-later
- Updated: 2026-12-24 (post-v0.1.3 checkpoint: T22 committed, signed tag v0.1.3 created, main + v0.1.3 pushed to origin)
- Release: v0.1.3 (released, signed tag pushed)

## Project Goal

`a2a` is a Zero-Ops Agent-to-Agent orchestration CLI (Leader + Agent) that lets a
human Product Owner coordinate an AI Leader (architect/planner/auditor) and a
strict local Executor Agent without manual file edits or git/gh operations.

## Current Baseline — v0.1.3 (released, early preview)

- `VERSION` is `0.1.3`; `bin/a2a` `A2A_VERSION="0.1.3"`; signed tag `v0.1.3`
  created and pushed with `main` to `origin`.
- Pre-1.0 policy: early development preview, not production-ready; do not
  promote to `1.0` until the Product Owner explicitly approves.
- Permanent standards in `bin/a2a` prompts and `.a2a/RULES.md`:
  - Zero-Ops including `gh` repository operations.
  - Gitmoji Conventional Commits.
  - No host `git`/`gh` config tampering or signing bypass.
  - SemVer `0.x` from `0.1.0` with pre-1.0 production warning.
  - Clean product-focused GitHub metadata + world-class UX.
  - Fluent idiomatic Persian docs.
- `a2a review` is file-first: writes `review.txt`/`review_stat.txt` and copies
  only the Leader prompt to the clipboard.
- Leader prompt enables autonomous flow; Agent/Leader prompts favor concise output.
- Background update check runs after normal commands (cached, 24h TTL,
  `A2A_NO_UPDATE_CHECK=1` opt-out) and warns on stderr; prompt SHA-256
  fingerprints in cache detect system-prompt changes after updates.
- `a2a update`: step progress UX, TTY spinner with elapsed timer, plain/non-TTY
  output, release notes URL, `EXIT`/`INT`/`TERM` cleanup, and no-alarm fallback.
- `a2a start`: top-5 largest files and scope/chunk-size hints when `> 10` parts.
- Stale `.a2a/out/` cleanup is bidirectional; bundle numbering is zero-padded.

## Completed Work

### T01–T04 — Core CLI, Release Pipeline, Tests, Docs
- Single-file Bash CLI (`bin/a2a`), bundle splitting, stack detection, exclusions,
  `.a2a/config` (`MAX_SIZE`), RULES/STATE templates, `.git/a2a.last`.
- `install.sh` (`--dir`, `--ref`, `--uninstall`, `--plain`), verified `a2a update`
  (`--check` exit 10), atomic replacement, signed release workflow publishing
  `a2a`, `install.sh`, and `SHA256SUMS`.
- End-to-end `tests/run_tests.sh` with mock HTTP server.
- `README.md`, `docs/ONBOARDING_FA.md`, `CHANGELOG.md`, `CONTRIBUTING.md`,
  `SECURITY.md`.

### T09–T14 — Standards, Clipboard, Cleanup, UX, Releases
- Baked permanent standards (signing, Gitmoji, `0.x`, GitHub metadata, Zero-Ops).
- Clipboard confirmations and next-step tips (`test_14`).
- Releases `v0.1.1` and `v0.1.2`, stale cleanup, padded bundles, expanded skips,
  update progress UX (`test_15`, `test_16`).

### T15 — File-first `a2a review`
- `review` writes review files and copies only the Leader prompt to the clipboard.

### T16 — Autonomous Leader & Concise Output
- Leader system prompt supports autonomous flow; concise-output rules added to
  Leader and Executor Agent prompts.

### T17 — Docs Sync (File-first Review & Autonomous Leader)
- README, SECURITY, and Persian onboarding updated for the new review/prompt UX.

### T18 — Async Update Check
- Non-blocking background update check with cached state, TTL, opt-out, and
  TTY-only stderr notice.

### T19 — Post-update Prompt Change Detection
- Prompt SHA-256 fingerprints cached; `a2a update` reports changed prompts and
  later commands warn to refresh prompts.

### T20 — Docs for Update Check & Prompt Change Alerts
- Documented the background update check and prompt-change notices.

### T21 — Release Prep v0.1.3
- Bumped `VERSION`/`A2A_VERSION` to `0.1.3`; updated `CHANGELOG.md`, `README.md`,
  `docs/ONBOARDING_FA.md`, and `.a2a/STATE.md`.
- `tests/run_tests.sh` covers 18 test groups.

### T22 — Release v0.1.3
- Committed the `v0.1.3` release prep, created signed tag `v0.1.3`, and pushed
  `main` + `v0.1.3` to `origin`.

## Finalized CLI Surface (v0.1.3)

- LEADER: `start`/`s`, `review`/`r`, `checkpoint`/`cp`, `leader`
- AGENT: `agent`
- WORKSPACE & CLI: `init`, `check`/`c`, `update`/`u`, `version`/`-v`, `help`
- GLOBAL FLAGS: `--no-clip`, `--plain`, `-h`/`--help`
- @A2A fields: ID, PRE_COMMIT, READ, ALLOW, DENY, DO, VERIFY, GIT, STOP_IF
- @REPORT: ID, ST (PASS|FAIL|BLOCKED), EXIT, DEV (<80 tokens)

## Key Decisions

- Single-file Bash binary; no runtime deps beyond git, curl, coreutils.
- Strict `@A2A` protocol; Leader autonomously orders routine local commits
  after audit, while explicit PO approval is reserved for high-impact gates
  (remote push, tags, releases, `1.0` promotion, breaking/architectural/
  destructive/security/license changes, or ambiguous product trade-offs).
- Concise signal-only Leader replies (audit/status + next packet).
- `.a2a/out/` always ignored and never committed.
- File-first `a2a review` (writes review files; copies only Leader prompt).
- Non-blocking async update check (`--max-time 30`, 24h TTL,
  `A2A_NO_UPDATE_CHECK=1` opt-out) plus post-update prompt SHA-256 change
  detection.
- Release assets verified by SHA256SUMS and `bash -n` before replacement.
- Host git/gh config and signing are never modified or bypassed.

## Files in Play

- `bin/a2a`, `install.sh`, `tests/run_tests.sh`, `VERSION` (`0.1.3`)
- `.a2a/RULES.md`, `.a2a/STATE.md`
- `README.md`, `docs/ONBOARDING_FA.md`, `CHANGELOG.md`, `CONTRIBUTING.md`,
  `SECURITY.md`, `.github/workflows/ci.yml`, `.github/workflows/release.yml`

## Repository Metadata (GitHub)

- Description: Zero-Ops CLI for orchestrating AI Leader and local coding Agent
  workflows.
- Topics: cli, bash, ai-agents, agent-to-agent, developer-tools, git-workflow,
  zero-ops.

## Open Issues

- None known; all 18 test groups green on `v0.1.3`.

## Next Steps

- Verify the `v0.1.3` GitHub Release assets `a2a`, `install.sh`, and
  `SHA256SUMS`.
- Smoke-test `a2a update`, `install.sh --ref v0.1.3`, the async update check,
  and post-update prompt-change alert.
- Push this local checkpoint commit when ready or with the next release; keep
  `0.x` until explicit PO approval for `1.0`.
