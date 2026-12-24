# A2A STATE

- Repo kind: legacy
- Stack: generic
- VERIFY: `shellcheck bin/a2a install.sh scripts/build.sh tests/run_tests.sh && ./tests/run_tests.sh`
- License: AGPL-3.0-or-later
- Updated: 2026-12-24 (T47: v0.2.2 released, tagged, pushed)

## Goal & Stack

Single-file Bash 3.2-portable Zero-Ops CLI (`bin/a2a` + `prompts/RULES.md`
+ `scripts/build.sh`, `generic`) that lets a human Product Owner coordinate
an AI Leader (architect/planner/auditor) and a strict local Executor Agent
with zero manual git, gh, or file operations.

## Baseline

- `v0.2.2` is released, tagged (`v0.2.2`), and pushed on `main`
  (previously `v0.2.1`).
- `VERSION` and `A2A_VERSION` are `0.2.2`; `CHANGELOG.md` has `[0.2.2] - 2026-12-24`
  with an empty `[Unreleased]` above it; `docs/ONBOARDING_FA.md` targets `v0.2.2`.
- Pre-1.0 policy: early development preview, not production-ready; stay on
  `0.x` until the Product Owner explicitly approves `1.0`.

## Recent Changes (last 5)

- `T42`: optional root `AGENTS.md`, external `prompts/RULES.md`,
  `scripts/build.sh` standalone embedding.
- `T44`: released/tagged/pushed `v0.2.1` and synced GitHub metadata.
- `T45`: `bundle_0.txt` (rules + live Git state), concise `a2a s` clipboard
  prompt, truth-precedence/session-start rules, CI/test updates, and
  `CONTRIBUTING.md` check-command fix.
- `T46`: atomic `bundle_0.txt` write ordering (`tmp0` in `.a2a/out`, "wrote"
  message only after `mv`), dev-failure test assertions, `v0.2.2` changelog
  and Persian onboarding guide.
- `T47`: fixed plain install URLs in `docs/ONBOARDING_FA.md`; released,
  tagged, and pushed `v0.2.2` on `main`.

## Active Key Decisions

- Global dev rules live in `prompts/RULES.md` and embed into standalone
  binaries via `scripts/build.sh`; `a2a s` writes them to
  `.a2a/out/bundle_0.txt` with live Git state instead of inlining in chat.
- Live Git state and actual code always supersede `.a2a/STATE.md`.
- `.a2a/` holds only `config`, `STATE.md`, `out/`; optional project rules live
  in root `AGENTS.md`.
- Leader autonomously orders commits, `git push`, and `0.x` tags/releases
  after audit; PO gates apply only for `1.0`, breaking/architectural/
  destructive/security/license changes, or ambiguous trade-offs.
- Leader authors consumer-only docs verbatim with a centered hero README and
  synced GitHub metadata; BiDi/RTL readability is enforced for RTL chats.
- Host git/gh config and signing are never modified or bypassed.
- `bundle_0.txt` is written to a same-filesystem temp file and moved into
  place atomically; no "wrote" claim if `print_global_rules` fails.

## Files in Play

- `bin/a2a`: `A2A_VERSION` 0.2.2, `cmd_start` atomic `bundle_0.txt` write
- `VERSION`: 0.2.2
- `CHANGELOG.md`: `v0.2.2` section + compare links
- `docs/ONBOARDING_FA.md`: verbatim `v0.2.2` Persian guide
- `tests/run_tests.sh`: `test_19` dev-mode failure assertions

## Open Issues

- None known.

## Next Steps

- Continue `0.x` development; keep `0.x` until explicit PO approval for `1.0`.
