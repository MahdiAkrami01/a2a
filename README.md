# a2a

[![CI](https://github.com/MahdiAkrami01/a2a/actions/workflows/ci.yml/badge.svg)](https://github.com/MahdiAkrami01/a2a/actions/workflows/ci.yml)
[![Release](https://github.com/MahdiAkrami01/a2a/actions/workflows/release.yml/badge.svg)](https://github.com/MahdiAkrami01/a2a/actions/workflows/release.yml)
[![License: AGPL-3.0](https://img.shields.io/badge/license-AGPL--3.0-blue.svg)](LICENSE)

> [!WARNING]
> `a2a` is in **early `0.x` development** (current release **`v0.1.3`**) and is **not production-ready**.
> Interfaces may change until a stable `1.0` release is explicitly approved by the Product Owner.

A vendor-neutral, single-binary Bash CLI that orchestrates a Product Owner, an AI Leader, and a strict local Agent through atomic `@A2A` packets — zero manual git or file edits by the human.

## ⚡ Quick Start

```bash
curl -fsSL https://raw.githubusercontent.com/MahdiAkrami01/a2a/main/install.sh | bash
a2a agent   # copy the strict Executor Agent system prompt
a2a s       # bundle repo context + copy the Leader bootstrap prompt
a2a r       # package uncommitted changes for Leader audit
a2a cp      # refresh .a2a/STATE.md before switching Leader chats
```

## 🔁 How It Works

- **Product Owner (human):** sets goals and approves high-impact gates only.
- **Leader (architect / planner / auditor):** audits changes and issues one atomic `@A2A` packet at a time.
- **Agent (strict local executor):** reads `READ`, edits `ALLOW`, runs the exact `VERIFY`, then replies with a tiny `@REPORT`.

```mermaid
flowchart TD
    PO["Product Owner"] -->|goals + gates| L["Leader"]
    L -->|atomic @A2A packet| A["Agent"]
    A -->|edits + VERIFY + @REPORT| W["git repo + .a2a/"]
    W -->|.a2a/out/ bundles in files| L
    L -->|prompt only via clipboard| PO
```

Deliverables stay file-first in `.a2a/out/` while the clipboard carries only the Leader prompt. After auditing diffs, the Leader autonomously orders routine local commits and chains the next packet, reserving explicit Product Owner approval for high-impact gates such as remote push, tags, releases, `1.0`, or breaking/destructive/security changes.

## 🧠 Session Memory (`.a2a/STATE.md`)

`.a2a/STATE.md` is the handoff memory between Leader chats: it keeps the current goal, stack, decisions, files in play, open issues, and next steps so a fresh Leader can continue immediately.

You never edit it by hand. It is created automatically on first run and bundled first by `a2a s` for a fresh Leader; before switching chats, run `a2a cp` so the Agent rewrites it as a `<150`-line rolling snapshot rather than a growing log — full history belongs in `git log` and `CHANGELOG.md`.

## ⌨️ Commands

| Command | Alias | Purpose |
| --- | --- | --- |
| `a2a start` | `s` | Bundle repo context into `.a2a/out/` and copy the Leader prompt |
| `a2a review` | `r` | Package uncommitted changes for Leader audit |
| `a2a checkpoint` | `cp` | Copy the prompt that refreshes `.a2a/STATE.md` |
| `a2a agent` | — | Print and copy the strict Executor Agent system prompt |
| `a2a leader` | — | Print and copy the standalone Leader system prompt |
| `a2a init` | — | One-time workspace setup and persistent `MAX_SIZE` |
| `a2a check` | `c` | Inspect version, config, repository status, and dependencies |
| `a2a update` | `u` | Upgrade to the latest verified GitHub release |

Run `a2a help <command>` for flags, `MAX_SIZE` precedence, and fork/mirror overrides.

## 🤖 Agent Setup

- Use `a2a agent` output as your local coding agent's **system prompt**.
- Run the Agent in **Session** mode (single agent), not multi-agent `Lead` mode.
- Grant a least-privilege tool allowlist: `Read`, `Edit`, `Shell`, and `Search` only.

## 🔄 Updates

- `a2a update` upgrades to the latest release, verified against SHA-256 checksums.
- A non-blocking background check reports newer releases from a local cache; opt out with `A2A_NO_UPDATE_CHECK=1`.
- After updating, `a2a` warns automatically if the Agent or Leader system prompt changed.

## 📚 Docs & License

- [Persian onboarding guide](docs/ONBOARDING_FA.md)
- [Changelog](CHANGELOG.md) · [Contributing](CONTRIBUTING.md) · [Security](SECURITY.md)
- Licensed under **AGPL-3.0-or-later** — see [LICENSE](LICENSE).
