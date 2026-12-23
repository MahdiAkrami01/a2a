# A2A STATE

- Repo kind: legacy
- Stack: generic
- VERIFY: shellcheck bin/a2a install.sh tests/run_tests.sh && ./tests/run_tests.sh
- Version: 0.1.2
- License: AGPL-3.0-or-later
- Updated: 2026-12-23 (v0.1.2 early-preview release with update progress UX)
- Release: v0.1.2

## Project Goal

`a2a` is a Zero-Ops Agent-to-Agent orchestration CLI (Leader + Agent) that lets a
human Product Owner coordinate an AI Leader (architect/planner/auditor) and a
strict local Executor Agent without manual file edits or git/gh operations.

## Current Baseline — v0.1.2 (early preview)

- `VERSION` is `0.1.2`; `bin/a2a` `A2A_VERSION="0.1.2"`.
- Pre-1.0 policy: early development preview, not production-ready; do not
  promote to `1.0` until the Product Owner explicitly approves.
- Permanent standards in `bin/a2a` prompts and `.a2a/RULES.md`:
  - Zero-Ops including `gh` repository operations.
  - Gitmoji Conventional Commits.
  - No host `git`/`gh` config tampering or signing bypass.
  - SemVer `0.x` from `0.1.0` with pre-1.0 production warning.
  - Clean product-focused GitHub metadata + world-class UX.
  - Fluent idiomatic Persian docs.
- `write_bundle()` uses `split -C` when supported, with a portable line-preserving
  fallback on macOS/BSD.
- `a2a agent` forbids signing bypass and host `git`/`gh` config changes; explicit
  `gh` operations run only in `GIT` after `VERIFY`.
- `a2a update`: step progress UX, TTY spinner with elapsed timer, plain/non-TTY
  output, release notes URL, `EXIT`/`INT`/`TERM` cleanup, and no-alarm fallback.
- `a2a start`: top-5 largest files and scope/chunk-size hints when `> 10` parts.
- Stale `.a2a/out/` cleanup is bidirectional; bundle numbering is zero-padded.

## Completed Work

### T01 — Core Zero-Ops CLI
- Single-file Bash CLI (`bin/a2a`, `set -euo pipefail`), bundle splitting,
  stack detection (rust, wordpress, php, node, python, generic), exclusions,
  `.a2a/config` (`MAX_SIZE`), RULES/STATE templates, `.git/a2a.last`.

### T02 — Release & Install Pipeline
- `install.sh` (`--dir`, `--ref`, `--uninstall`, `--plain`), verified `a2a update`
  (`--check` exit 10), atomic replacement, and tag-triggered signed release
  workflow publishing `a2a`, `install.sh`, and `SHA256SUMS`.

### T03 — Standardized Leader/Agent CLI & Tests
- Commands `start`/`s`, `review`/`r`, `checkpoint`/`cp`, `leader`, `agent`,
  `init`, `check`/`c`, `update`/`u`, `version`/`-v`, plus global UI flags.
- `tests/run_tests.sh` end-to-end suite with mock HTTP server.

### T04 — Repository Documentation
- `README.md`, `docs/ONBOARDING_FA.md`, `CHANGELOG.md`, `CONTRIBUTING.md`,
  `SECURITY.md`.

### T09 — Clean v0.1.0 Rebuild & Permanent Standards
- Baked permanent standards into `cmd_leader`, `cmd_start`, `cmd_agent`, and
  `cmd_init` RULES; added coverage for signing, Gitmoji, `0.x`, GitHub metadata,
  and Zero-Ops. Signed `v0.1.0` release.

### T10 — Clipboard Feedback
- Explicit clipboard confirmations in `start`, `review`, `checkpoint`;
  `--no-clip`/unavailable notices on stderr; next-step Leader tips.
- Added `test_14_clipboard_feedback`.

### T11 — Release v0.1.1
- Bumped `VERSION`/`A2A_VERSION` to `0.1.1`, refreshed changelog and STATE, and
  cut signed `v0.1.1`.

### T12 — Stale Cleanup, Padded Bundles & Expanded Skips
- `review` removes stale `bundle_*.txt` on dirty and clean trees; `start` removes
  stale `review.txt` and `review_stat.txt` alongside bundles after validation.
- Zero-padded numbering matching prompt paths: `bundle_1.txt` (`<10`),
  `bundle_01.txt` (`10..99`), `bundle_001.txt` (`>=100`).
- Expanded `should_skip_path()` exclusions while keeping `A2A_EXCLUDE_PATHS`
  unchanged so tracked diffs remain visible in `a2a review`.
- Added `test_15_clean_out_padding_and_skips`.

### T13 — Update Progress UX
- Step progress: `Checking`, `Downloading SHA256SUMS`, `Downloading a2a` (KB),
  `Verifying SHA-256 checksum` (12-char prefix), `Validating script integrity`,
  `Installing`.
- TTY spinner (Braille UTF-8 / ASCII fallback), cached elapsed timer, plain
  output without `\r`/cursor-hide escapes, release notes URL, unified cleanup.
- Yellow fallback when `SHA256SUMS` is absent on `--ref <branch>` (`mode="auto"`);
  top-5 largest files and hints for `> 10` bundle parts.
- Added `test_16_update_progress_ux`.

### T14 — Release v0.1.2
- Bumped `VERSION`/`A2A_VERSION` to `0.1.2`; updated `CHANGELOG.md`,
  `SECURITY.md`, and `.a2a/STATE.md`; cut signed `v0.1.2` from verified baseline.
- `tests/run_tests.sh` covers 16 test groups.

## Finalized CLI Surface (v0.1.2)

- LEADER: `start`/`s`, `review`/`r`, `checkpoint`/`cp`, `leader`
- AGENT: `agent`
- WORKSPACE & CLI: `init`, `check`/`c`, `update`/`u`, `version`/`-v`, `help`
- GLOBAL FLAGS: `--no-clip`, `--plain`, `-h`/`--help`
- @A2A fields: ID, PRE_COMMIT, READ, ALLOW, DENY, DO, VERIFY, GIT, STOP_IF
- @REPORT: ID, ST (PASS|FAIL|BLOCKED), EXIT, DEV (<80 tokens)

## Key Decisions

- Single-file Bash binary; no runtime deps beyond git, curl, coreutils.
- Strict `@A2A` protocol; commits only after audit and Product Owner approval.
- `.a2a/out/` always ignored and never committed.
- Prompts copied to clipboard with stdout fallback.
- Release assets verified by SHA256SUMS and `bash -n` before replacement.
- Host git/gh config and signing are never modified or bypassed.

## Files in Play

- `bin/a2a`, `install.sh`, `tests/run_tests.sh`, `VERSION` (`0.1.2`)
- `.a2a/RULES.md`, `.a2a/STATE.md`
- `README.md`, `docs/ONBOARDING_FA.md`, `CHANGELOG.md`, `CONTRIBUTING.md`,
  `SECURITY.md`, `.github/workflows/ci.yml`, `.github/workflows/release.yml`

## Repository Metadata (GitHub)

- Description: Zero-Ops CLI for orchestrating AI Leader and local coding Agent
  workflows.
- Topics: cli, bash, ai-agents, agent-to-agent, developer-tools, git-workflow,
  zero-ops.

## Open Issues

- None known; full VERIFY green on the v0.1.2 early-preview release.

## Next Steps

- Confirm Release workflow for `v0.1.2` publishes `a2a`, `install.sh`,
  `SHA256SUMS`.
- Smoke-test `install.sh --ref v0.1.2` and `a2a update --check`.
- Continue `0.x` via new `@A2A` packets; `1.0` only on explicit approval.
