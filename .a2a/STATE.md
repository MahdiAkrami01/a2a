# A2A STATE

- Repo kind: legacy
- Stack: generic
- VERIFY: `shellcheck bin/a2a install.sh tests/run_tests.sh && ./tests/run_tests.sh`
- License: AGPL-3.0-or-later
- Updated: 2026-12-24 (T39: rolling-snapshot checkpoint for `v0.2.0` release prep)

## Goal & Stack

Single-file Bash 3.2-portable Zero-Ops Agent-to-Agent orchestration CLI
(`bin/a2a`, `generic`) that lets a human Product Owner coordinate an AI
Leader (architect/planner/auditor) and a strict local Executor Agent with
zero manual git, gh, or file operations.

## Baseline

- `v0.2.0` release prep on `main`.
- `VERSION` and `A2A_VERSION` are `0.2.0`; `CHANGELOG.md` has `[0.2.0] -
  2026-12-24` with the pre-1.0 early-preview warning and updated compare
  links.
- `v0.1.5` tag is already pushed; `v0.2.0` tag is not yet cut.
- Pre-1.0 policy: early development preview, not production-ready; stay on
  `0.x` until the Product Owner explicitly approves `1.0`.

## Recent Changes (last 4)

- `T30b`–`T35`: license-file skip in `a2a start`; `v0.1.5` release.
- `T36b`: removed `.a2a/RULES.md` and `a2a leader`; global rules moved into
  `bin/a2a` session prompts; optional root `AGENTS.md`; `AGENT_SHA`-only
  prompt tracking; autonomous `0.x` commit/push/release leadership.
- `T37`–`T38`: streamlined consumer-only `README.md`, `CONTRIBUTING.md`,
  `SECURITY.md`, and `docs/ONBOARDING_FA.md`.
- `T39`: `v0.2.0` release prep.

## Active Key Decisions

- Single-file Bash CLI; no runtime deps beyond git, curl, coreutils.
- Global `a2a` rules live solely in `bin/a2a` session prompts.
- `.a2a/` holds only `config`, `STATE.md`, and `out/`.
- Optional project-specific rules live in root `AGENTS.md`.
- Legacy `.a2a/RULES.md` files are skipped automatically by `a2a start`.
- Leader autonomously orders commits, `git push`, and `0.x` tags/releases
  after audit; PO gates apply only for `1.0`, breaking/architectural/
  destructive/security/license changes, or ambiguous product trade-offs.
- Leader authors human-facing consumer-only docs verbatim.
- `a2a review` stays manual and file-first (`.a2a/out/review.txt`,
  `review_stat.txt`; prompt-only clipboard).
- `.a2a/STATE.md` is a `<150`-line rolling snapshot, not an append-only log.
- Non-blocking async update check (`curl --max-time 30`, 24h TTL,
  `A2A_NO_UPDATE_CHECK=1`) + post-update prompt SHA-256 change alerts.
- Host git/gh config and signing are never modified or bypassed.

## Files in Play

- `VERSION` (`0.2.0`), `bin/a2a` (`A2A_VERSION="0.2.0"`), `.a2a/STATE.md`
- `CHANGELOG.md`, `README.md`, `docs/ONBOARDING_FA.md`
- Reference only (not modified here): `install.sh`, `tests/run_tests.sh`,
  `CONTRIBUTING.md`, `SECURITY.md`, `.github/workflows/*`

## Open Issues

- None known.

## Next Steps

- Cut and push signed tag `v0.2.0` and verify Release workflow assets
  (`a2a`, `install.sh`, `SHA256SUMS`).
- Keep `0.x` until explicit PO approval for `1.0`.
