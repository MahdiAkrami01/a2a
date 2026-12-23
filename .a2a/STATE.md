# A2A STATE

- Repo kind: legacy
- Stack: generic
- VERIFY: shellcheck bin/a2a install.sh tests/run_tests.sh && ./tests/run_tests.sh
- License: AGPL-3.0-or-later
- Updated: 2026-12-24 (T34: rolling-snapshot checkpoint before v0.1.5 release)

## Project Goal

`a2a` is a single-file Bash Zero-Ops Agent-to-Agent orchestration CLI
(Leader + Agent) that lets a human Product Owner coordinate an AI Leader
(architect/planner/auditor) and a strict local Executor Agent with zero
manual git, gh, or file operations.

## Current Baseline

- `v0.1.4` released and pushed with a signed tag; `VERSION` at `HEAD` is
  `0.1.4`.
- Local `main` is ahead of `origin/main` by 2 commits (`T30b`–`T32`):
  `a2a start` skips license files (`LICENSE*`/`LICENCE*`/`COPYING*`,
  case-insensitive, Bash 3.2-portable globs) while keeping tracked license
  diffs visible in `a2a review`; `CHANGELOG.md` `[Unreleased]` updated.
- `T33` (`v0.1.5` prep) exists only as pending, uncommitted working-tree
  edits (`VERSION`/`A2A_VERSION` -> `0.1.5`, `CHANGELOG.md` `[0.1.5]`,
  `README.md`, `docs/ONBOARDING_FA.md`, `.a2a/STATE.md`); awaiting audit
  and commit. Tag `v0.1.5` not yet cut.
- Pre-1.0 policy: early development preview, not production-ready; keep
  `0.x` until the Product Owner explicitly approves `1.0`.

## Recent Changes (last 4)

- `T24b`: rolling-snapshot `a2a cp` prompt + permanent concise-README
  standard.
- `T25`–`T27`: streamlined `README.md` rewrite + Persian `STATE.md`
  onboarding guide and changelog sync.
- `T28`–`T29`: cut and pushed signed `v0.1.4` early preview.
- `T30b`–`T32`: skip license files in `a2a start` bundles (Bash 3.2
  portable, `a2a review` diffs preserved) + changelog update.

## Active Key Decisions

- Single-file Bash CLI; no runtime deps beyond git, curl, coreutils.
- Strict atomic `@A2A` packets; one packet at a time.
- Leader autonomously orders routine local commits (`PRE_COMMIT`/`GIT`)
  after audit; PO asked only for high-impact gates (remote push, tags,
  releases, `1.0`, breaking/architectural/destructive/security/license
  changes, ambiguous product trade-offs).
- Concise signal-only Leader replies (audit/status + next packet).
- `a2a review` stays manual by PO for audit independence; file-first
  (`.a2a/out/review.txt`, `review_stat.txt`), prompt-only clipboard.
- `.a2a/STATE.md` is a `<150`-line rolling snapshot, not an append-only
  log; full history stays in `git log` and `CHANGELOG.md`.
- Concise, scannable README standard with restrained signpost emojis.
- Non-blocking async update check (`curl --max-time 30`, 24h TTL,
  `A2A_NO_UPDATE_CHECK=1`) + post-update prompt SHA-256 change alerts.
- Host git/gh config and signing are never modified or bypassed.

## Files in Play

- `bin/a2a`, `install.sh`, `tests/run_tests.sh` (18 test groups),
  `VERSION` (`0.1.5` in working tree), `.a2a/RULES.md`, `.a2a/STATE.md`
- `README.md`, `docs/ONBOARDING_FA.md`, `CHANGELOG.md`, `CONTRIBUTING.md`,
  `SECURITY.md`, `.github/workflows/ci.yml`, `.github/workflows/release.yml`

## Open Issues

- None known (all 18 test groups green).

## Next Steps

- Audit and commit the pending `T33` `v0.1.5` prep edits.
- Cut signed tag `v0.1.5`, push `main` + `v0.1.5` (PO already approved
  the `v0.1.5` release), and verify Release assets (`a2a`, `install.sh`,
  `SHA256SUMS`).
- Keep `0.x` until explicit PO approval for `1.0`.
