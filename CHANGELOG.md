# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.2.2] - 2026-12-24

> **Early pre-1.0 preview:** `0.2.2` (`v0.2.2`) is an early development release and is **not production-ready**.

### Added

- `.a2a/out/bundle_0.txt` written by `a2a start` with live Git state snapshot, session roles, `@A2A` schema, and global rules.
- Source-of-truth precedence, milestone state sync, and session-start judgment rules in `prompts/RULES.md`.
- `test_20_live_git_state_and_bundle_zero` covering live Git state and `bundle_0.txt`.

### Changed

- Concise 3-line `a2a start` clipboard prompt directing the Leader to read `.a2a/out/bundle_0.txt` first.
- `CONTRIBUTING.md` check command updated to include `scripts/build.sh`.

## [0.2.1] - 2026-12-24

> **Early pre-1.0 preview:** `0.2.1` (`v0.2.1`) is an early development release and is **not production-ready**.

### Added

- `prompts/RULES.md` as the readable dev source for global `a2a` rules and `scripts/build.sh` to embed them into standalone release binaries (also supported in CI, release workflow, and `install.sh` raw-branch fallback); permanent rules for a consistent professional README structure (centered hero header, standard repository badges, dedicated non-merged sections, and adaptive per-project sections), README-to-GitHub metadata sync (`gh repo edit`), and clean BiDi/RTL readability.

### Changed

- Redesigned `README.md` with a centered hero header, standard repository badges (CI, Release, Latest Release, Bash 3.2+, License), highlights, and dedicated Documentation, Contributing, Security, and License sections.

## [0.2.0] - 2026-12-24

> **Early pre-1.0 preview:** `0.2.0` (`v0.2.0`) is an early development release and is **not production-ready**.

### Changed

- Global `a2a` rules now live in `bin/a2a` session prompts (`Leader session prompt`) while optional project-specific rules use root `AGENTS.md`; legacy `.a2a/RULES.md` files are skipped automatically by `a2a start`; streamlined `README.md`, `CONTRIBUTING.md`, `SECURITY.md`, and `docs/ONBOARDING_FA.md` into minimal, consumer-focused docs.

### Removed

- Removed `.a2a/RULES.md` generation from `a2a init` and removed the global `a2a leader` subcommand (along with `LEADER_SHA` prompt tracking).

## [0.1.5] - 2026-12-24

> **Early pre-1.0 preview:** `0.1.5` (`v0.1.5`) is an early development release and is **not production-ready**.

### Changed

- `a2a start` now skips license files (`LICENSE*`, `LICENCE*`, `COPYING*`, case-insensitive) to save bundle context, while tracked license diffs stay visible in `a2a review`.

## [0.1.4] - 2026-12-23

> **Early pre-1.0 preview:** `0.1.4` (`v0.1.4`) is an early development release and is **not production-ready**.

### Changed

- `a2a cp` (`checkpoint`) prompt now rewrites `.a2a/STATE.md` as a `<150`-line rolling snapshot (not an append-only log), keeping only current goal, stack, active decisions, files in play, baseline with the last 3-5 changes, open issues, and next steps while history stays in `git log` and `CHANGELOG.md`.
- Permanent concise-README standard added to the Leader prompts and `.a2a/RULES.md`: concise, scannable, user-focused READMEs with no filler or flag dumps.
- Streamlined `README.md` rewrite into a concise, scannable guide (value proposition, quick start, workflow, session memory, commands, agent setup, updates, docs/license).

## [0.1.3] - 2026-12-23

> **Early pre-1.0 preview:** `0.1.3` (`v0.1.3`) is an early development release and is **not production-ready**.

### Added

- Non-blocking background update check after normal commands (`init`, `start`, `review`, `checkpoint`, `leader`, `agent`, `check`): latest release fetched with `curl --max-time 30` in a detached subshell and cached in `${XDG_CACHE_HOME:-$HOME/.cache}/a2a/update_check` (`CHECKED_AT`, `LATEST`) with a default 24-hour TTL, opt-out via `A2A_NO_UPDATE_CHECK=1`, and a TTY-only stderr notice (`a2a: update available: <current> -> <latest> (run 'a2a update')`).
- Post-update system prompt change detection: Executor Agent and Leader prompt SHA-256 fingerprints stored in `${XDG_CACHE_HOME:-$HOME/.cache}/a2a/prompt_state` (`AGENT_SHA`, `LEADER_SHA`); `a2a update` reports changed prompts, and later commands warn on stderr to run `a2a agent` / `a2a leader` to refresh.
- Tests `test_17_async_update_check` and `test_18_prompt_change_notice`.

### Changed

- File-first `a2a review`: review packaging writes `.a2a/out/review.txt` and `.a2a/out/review_stat.txt` and copies only the Leader prompt to the clipboard.
- Autonomous Leader flow and concise-output rules in the Leader and Executor Agent system prompts, reducing round-trips and prompt noise.

## [0.1.2] - 2026-12-23

> **Early pre-1.0 preview:** `0.1.2` (`v0.1.2`) is an early development release and is **not production-ready**.

### Added

- Step-by-step update progress UX in `a2a update`: `Checking`, `Downloading SHA256SUMS`, `Downloading a2a` with KB size, `Verifying SHA-256 checksum` with 12-char digest prefix, `Validating script integrity`, and `Installing`.
- Live TTY spinner (Braille UTF-8 / ASCII fallback) with parent-shell cached elapsed timer (`date +%s%3N` probe with `$SECONDS` fallback).
- Plain/non-TTY output without `\r` or cursor-hide escapes, release notes URL for release updates, and unified `EXIT`/`INT`/`TERM` cleanup restoring cursor and stopping active background step PIDs.
- Non-alarming yellow fallback (`not available; falling back to raw` with `$UI_RESET`) when `SHA256SUMS` is absent on `--ref <branch>` (`mode="auto"`).
- Top-5 largest included files listing and scope/chunk-size hints on stderr when `a2a start` produces `> 10` parts.
- Tests `test_15_clean_out_padding_and_skips` and `test_16_update_progress_ux`.

### Changed

- Bidirectional stale `.a2a/out/` cleanup: `a2a review` removes stale `bundle_*.txt` on both dirty and clean trees; `a2a start` removes stale `review.txt` and `review_stat.txt` alongside `bundle_*.txt` after validation.
- Dynamic zero-padded bundle numbering matching `first_bundle` prompt paths (`bundle_1.txt` for `<10`, `bundle_01.txt` for `10..99`, `bundle_001.txt` for `>=100`).
- Expanded `should_skip_path()` exclusions (`svg`, `svgz`, `bmp`, `tif`, `tiff`, `avif`, `heic`, `lockb`, `go.sum`, `*.log`, `*.tsbuildinfo`) while keeping `A2A_EXCLUDE_PATHS` unchanged so tracked diffs remain visible in `a2a review`.

## [0.1.1] - 2026-12-23

> **Early pre-1.0 preview:** `0.1.1` (`v0.1.1`) is an early development release and is **not production-ready**.

### Added

- Explicit clipboard confirmation messages across `start`, `review`, and `checkpoint`, so the Product Owner sees exactly what was copied (or that it was not).
- `--no-clip` and unavailable-clipboard notices emitted on stderr, keeping stdout clean for piping and scripting.
- Next-step tips for Leader bundle attachment after bundling and review packaging.
- `test_14_clipboard_feedback` in `tests/run_tests.sh` covering clipboard confirmations, `--no-clip` / unavailable-clipboard stderr notices, and next-step tips.

## [0.1.0] - 2026-12-23

> **Early pre-1.0 preview:** `0.1.0` (`v0.1.0`) is an early development release and is **not production-ready**.

### Added

- Zero-Ops Leader/Agent CLI with a vendor-neutral three-role model: Human Product Owner (zero manual git/file edits), Leader (architect / planner / code auditor), and Agent (strict local coding executor).
- `LEADER` command group:
  - `start` / `s` to bundle repository context into `.a2a/out/bundle_*.txt` and copy the Leader bootstrap prompt, with auto-initialization of git and `.a2a/`.
  - `review` / `r` to package uncommitted changes into `.a2a/out/review.txt` and `.a2a/out/review_stat.txt`, with clean-tree fallback showing the last commit and tags.
  - `checkpoint` / `cp` to copy the Zero-Ops checkpoint prompt for refreshing `.a2a/STATE.md` before a fresh Leader chat.
  - `leader` to print and copy the standalone Leader system prompt.
- `AGENT` command group: `agent` to print and copy the strict Executor Agent system prompt.
- `WORKSPACE & CLI` command group:
  - `init` to initialize `.a2a/` (`RULES.md`, `STATE.md`, `config`, and `out/`) with stack detection for `rust`, `wordpress`, `php`, `node`, `python`, and `generic`.
  - `check` / `c` to inspect build metadata, effective config, repository status, and dependencies.
  - `update` / `u` to self-update from the latest verified GitHub release, with `--check`, `--ref`, and `--force`.
  - `version` / `-v` to report version, commit SHA, and build date.
  - `help` / `-h` / `--help` with dedicated per-command help topics.
- Global flags `--no-clip`, `--plain`, and `-h` / `--help`, accepted before or after the subcommand.
- `.a2a/config` with `MAX_SIZE` bundle size control (default `250KB`) and precedence: CLI `-s` / `--size` > `A2A_SIZE` env > `.a2a/config` `MAX_SIZE` > default.
- Incremental bundling via `start --changed` (baseline in `.git/a2a.last`) and `start --since <ref>`, plus optional path scoping.
- Bundle splitting across multiple parts with per-part size limits and manifest metadata.
- Review packaging for small, medium, and large changesets, including 2-stage audit guidance using `review_stat.txt`.
- `install.sh` one-line installer with `--dir`, `--ref`, `--uninstall`, and `--plain`, using SHA-256 checksum verification, shebang validation, and Bash syntax checking.
- Self-update with `SHA256SUMS` verification and atomic binary replacement, including raw-branch fallback with syntax validation.
- Fork/mirror overrides: `A2A_REPO`, `A2A_API_URL`, `A2A_RAW_URL`, and `A2A_RELEASE_URL`.
- `@A2A` packet schema (`ID`, `PRE_COMMIT`, `READ`, `ALLOW`, `DENY`, `DO`, `VERIFY`, `GIT`, `STOP_IF`) and `<80`-token `@REPORT` schema (`ID`, `ST`, `EXIT`, `DEV`).
- Test suite (`tests/run_tests.sh`) covering version metadata, init, stack detection, exclusions, bundle splitting, review, incremental bundling, prompts, install/update end-to-end, config precedence, UI policy, help, and strict argument validation.
- GitHub Actions CI workflow (ShellCheck + tests + version check) and Release workflow triggered by `v*` tags that stamps commit/build date metadata and publishes `a2a`, `install.sh`, and `SHA256SUMS`.
- Documentation: `README.md`, Persian onboarding guide (`docs/ONBOARDING_FA.md`), `CONTRIBUTING.md`, `SECURITY.md`, and this changelog.

### Security

- `install.sh` and `a2a update` verify release assets against `SHA256SUMS` before installing, and validate shebang and Bash syntax before replacing the binary.
- `.a2a/config` is parsed as plain `KEY=VALUE` data without `eval` or `source`.
- Bundle and review generation exclude secrets (`.env` and variants, except example templates), lockfiles, `.a2a/out/`, `vendor/`, `node_modules/`, build output, and binary assets.

[Unreleased]: https://github.com/MahdiAkrami01/a2a/compare/v0.2.2...HEAD
[0.2.2]: https://github.com/MahdiAkrami01/a2a/compare/v0.2.1...v0.2.2
[0.2.1]: https://github.com/MahdiAkrami01/a2a/compare/v0.2.0...v0.2.1
[0.2.0]: https://github.com/MahdiAkrami01/a2a/compare/v0.1.5...v0.2.0
[0.1.5]: https://github.com/MahdiAkrami01/a2a/compare/v0.1.4...v0.1.5
[0.1.4]: https://github.com/MahdiAkrami01/a2a/compare/v0.1.3...v0.1.4
[0.1.3]: https://github.com/MahdiAkrami01/a2a/compare/v0.1.2...v0.1.3
[0.1.2]: https://github.com/MahdiAkrami01/a2a/compare/v0.1.1...v0.1.2
[0.1.1]: https://github.com/MahdiAkrami01/a2a/compare/v0.1.0...v0.1.1
[0.1.0]: https://github.com/MahdiAkrami01/a2a/releases/tag/v0.1.0
