# A2A STATE

- Repo kind: legacy
- Stack: generic
- VERIFY: `shellcheck bin/a2a install.sh scripts/build.sh tests/run_tests.sh && ./tests/run_tests.sh`
- License: AGPL-3.0-or-later
- Updated: 2026-12-24 (T43: rolling-snapshot checkpoint for `v0.2.1` release prep)

## Goal & Stack

Single-file Bash 3.2-portable Zero-Ops CLI (`bin/a2a` + `prompts/RULES.md`
+ `scripts/build.sh`, `generic`) that lets a human Product Owner coordinate
an AI Leader (architect/planner/auditor) and a strict local Executor Agent
with zero manual git, gh, or file operations.

## Baseline

- `v0.2.1` release prep on `main`; `v0.2.0` is already tagged/pushed.
- `VERSION` and `A2A_VERSION` are `0.2.1`; `CHANGELOG.md` keeps an empty
  `[Unreleased]` above `[0.2.1] - 2026-12-24` with the pre-1.0 warning and
  updated compare links.
- Pre-1.0 policy: early development preview, not production-ready; stay on
  `0.x` until the Product Owner explicitly approves `1.0`.

## Recent Changes (last 4)

- `T36b`–`T40`: removed `.a2a/RULES.md` and `a2a leader`; optional root
  `AGENTS.md`; `v0.2.0` release.
- `T41`: externalized `prompts/RULES.md`; added `scripts/build.sh`
  standalone embedding in CI, Release, and `install.sh`.
- `T42`: redesigned `README.md` (centered hero header, badges, dedicated
  sections); added permanent README layout, GitHub metadata sync, and
  BiDi/RTL readability rules.
- `T43`: `v0.2.1` release prep.

## Active Key Decisions

- Global dev rules live in `prompts/RULES.md` and embed into standalone
  binaries via `scripts/build.sh`.
- `.a2a/` holds only `config`, `STATE.md`, `out/`.
- Optional project rules live in root `AGENTS.md`.
- Leader autonomously orders commits, `git push`, and `0.x` tags/releases
  after audit; PO gates apply only for `1.0`, breaking/architectural/
  destructive/security/license changes, or ambiguous trade-offs.
- Leader authors consumer-only docs verbatim with a centered hero README
  structure and synced GitHub repo metadata.
- BiDi/RTL readability is enforced for RTL chats.
- Host git/gh config and signing are never modified or bypassed.

## Files in Play

- `VERSION` (`0.2.1`), `bin/a2a` (`A2A_VERSION="0.2.1"`), `.a2a/STATE.md`
- `CHANGELOG.md`, `docs/ONBOARDING_FA.md`
- Reference only (not modified here): `prompts/RULES.md`,
  `scripts/build.sh`, `install.sh`, `tests/run_tests.sh`, `README.md`,
  `CONTRIBUTING.md`, `SECURITY.md`, `.github/workflows/*`

## Open Issues

- None known.

## Next Steps

- Commit, tag, and push `v0.2.1`.
- Sync GitHub repo description and topics via `gh repo edit`.
- Verify Release assets (`a2a`, `install.sh`, `SHA256SUMS`).
- Keep `0.x` until explicit PO approval for `1.0`.
