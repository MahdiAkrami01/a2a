# A2A STATE

- Repo kind: legacy
- Stack: generic
- VERIFY: shellcheck bin/a2a install.sh tests/run_tests.sh && ./tests/run_tests.sh
- Version: 0.1.1
- License: AGPL-3.0-or-later
- Updated: 2026-12-23 (v0.1.1 early-preview release with clipboard feedback)
- Release: v0.1.1

## Project Goal

`a2a` is a Zero-Ops Agent-to-Agent orchestration CLI (Leader + Agent) that lets a
human Product Owner coordinate an AI Leader (architect/planner/auditor) and a
strict local Executor Agent without manual file edits or git/gh operations.

## Current Baseline — v0.1.1 (early preview)

- `VERSION` is `0.1.1`; `bin/a2a` `A2A_VERSION="0.1.1"`.
- Pre-1.0 policy: this is an early development preview and not production-ready.
  Do not promote to `1.0` until the Product Owner explicitly approves.
- Permanent standards and red lines are baked into `bin/a2a` prompts and the
  `a2a init` RULES template, and mirrored in `.a2a/RULES.md`:
  - Zero-Ops including `gh` repository operations.
  - Gitmoji Conventional Commits.
  - No host `git`/`gh` config tampering or signing bypass.
  - SemVer `0.x` start at `0.1.0` + pre-1.0 production warning.
  - Clean product-focused GitHub description/topics + world-class UX.
  - Fluent idiomatic Persian docs.
- `README.md` rewritten for the `0.1.0` baseline (warning banner, Mermaid
  architecture diagram, init vs start table, command reference).
- `write_bundle()` uses `split -C` when supported and falls back to a portable
  line-preserving chunk splitter on macOS/BSD.
- `a2a agent` explicitly forbids signing bypass (`--no-gpg-sign`,
  `commit.gpgsign=false`) and host `git`/`gh` config changes, and allows
  explicit `gh` operations only in `GIT` after `VERIFY`.

## Completed Work

### T01 — Core Zero-Ops CLI
- `bin/a2a` single-file Bash CLI (`set -euo pipefail`).
- Bundle generation (`.a2a/out/bundle_*.txt`) with size-limited splitting.
- Stack detection: rust, wordpress, php, node, python, generic.
- Exclusions: `.a2a/out`, lockfiles, vendor dirs, binaries, dotfiles, `.env`.
- Config `.a2a/config` (`MAX_SIZE`), `.a2a/RULES.md`, `.a2a/STATE.md`,
  baseline ref `.git/a2a.last`.

### T02 — Release & Install Pipeline
- `install.sh` verified downloads, `--dir`, `--ref`, `--uninstall`, `--plain`.
- `a2a update` with checksum verification, syntax validation, atomic replace,
  `--check` (exit 10 when update available).
- Tag-triggered release workflow stamps commit/build date and publishes
  `a2a`, `install.sh`, `SHA256SUMS`.

### T03 — Standardized Leader/Agent CLI & Tests
- Commands: `start`/`s`, `review`/`r`, `checkpoint`/`cp`, `leader`, `agent`,
  `init`, `check`/`c`, `update`/`u`, `version`/`-v` (`--version`).
- `start` flags: `-s/--size`, `--changed`, `--since <REF>`, path scope, `--`.
- UI policy: color/emoji fallback; clipboard or stdout (`--no-clip`).
- `tests/run_tests.sh`: end-to-end suite with mock HTTP server.

### T04 — Repository Documentation
- `README.md`, `docs/ONBOARDING_FA.md`, `CHANGELOG.md`, `CONTRIBUTING.md`,
  `SECURITY.md`.

### T09 — Clean v0.1.0 Rebuild & Permanent Standards
- Baked permanent cross-project standards into `cmd_leader`, `cmd_start`,
  `cmd_agent`, and the `cmd_init` RULES template.
- Added `## Permanent Project Standards & Red Lines` to `init` output and
  this repo's `.a2a/RULES.md`.
- Updated version metadata and docs to `0.1.0` / `v0.1.0`; added test coverage
  for signing red lines, Gitmoji, `0.1.0` policy, GitHub metadata, Zero-Ops.
- Clean git history rebuilt with signed commits; `v0.1.0` signed tag.

### T10 — Clipboard Feedback
- Explicit clipboard confirmation messages across `start`, `review`, and
  `checkpoint`, plus `--no-clip` / unavailable-clipboard notices on stderr and
  next-step tips for Leader bundle attachment.
- `test_14_clipboard_feedback` added to `tests/run_tests.sh`.

### T11 — Release v0.1.1
- Bumped `VERSION` and `A2A_VERSION` to `0.1.1`; updated `CHANGELOG.md`
  (`0.1.1` section and compare links); refreshed `.a2a/STATE.md`.
- Signed `v0.1.1` release cut from the verified `0.1.1` baseline.

## Finalized CLI Surface (v0.1.1)

LEADER:
- `start`, `s` — daily context bundling + Leader bootstrap prompt (auto-init)
- `review`, `r` — package changes (or last commit/tags) for Leader audit
- `checkpoint`, `cp` — copy prompt to refresh `.a2a/STATE.md` (<150 lines)
- `leader` — print and copy the standalone Leader system prompt

AGENT:
- `agent` — print and copy the vendor-neutral strict Executor Agent prompt

WORKSPACE & CLI:
- `init` — one-time workspace setup; save persistent `MAX_SIZE` (no bundling)
- `check`, `c` — inspect build metadata, config, repo status, dependencies
- `update`, `u` — upgrade from latest verified GitHub release
- `version`, `-v`, `--version` — show version, commit SHA, build date

GLOBAL FLAGS:
- `--no-clip`, `--plain`, `-h`/`--help` (or `a2a help <command>`)

@A2A fields: ID, PRE_COMMIT, READ, ALLOW, DENY, DO, VERIFY, GIT, STOP_IF.
@REPORT: ID, ST (PASS|FAIL|BLOCKED), EXIT, DEV (<80 tokens).

## Key Decisions

- Single-file Bash binary; no runtime deps beyond git, curl, coreutils.
- Strict `@A2A` protocol; commits only after audit and Product Owner approval.
- `.a2a/out/` always ignored and never committed.
- Prompts copied to clipboard with stdout fallback.
- Release assets verified by SHA256SUMS and `bash -n` before replacement.
- Host git/gh config and signing are never modified or bypassed.

## Files in Play

- `bin/a2a`, `install.sh`, `tests/run_tests.sh`
- `VERSION` (`0.1.1`)
- `.a2a/RULES.md`, `.a2a/STATE.md`
- `README.md`, `docs/ONBOARDING_FA.md`, `CHANGELOG.md`, `CONTRIBUTING.md`,
  `SECURITY.md`
- `.github/workflows/ci.yml`, `.github/workflows/release.yml`

## Repository Metadata (GitHub)

- Description: Zero-Ops CLI for orchestrating AI Leader and local coding Agent
  workflows.
- Topics: cli, bash, ai-agents, agent-to-agent, developer-tools, git-workflow,
  zero-ops.

## Open Issues

- None known; full VERIFY green on the v0.1.1 early-preview release.

## Next Steps

- Confirm Release workflow for `v0.1.1` publishes `a2a`, `install.sh`,
  `SHA256SUMS`.
- Smoke-test `install.sh --ref v0.1.1` and `a2a update --check`.
- Continue `0.x` development via new `@A2A` packets; `1.0` only upon explicit
  Product Owner approval.
