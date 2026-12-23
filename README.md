# a2a — Zero-Ops Agent-to-Agent Orchestration

[![CI](https://github.com/MahdiAkrami01/a2a/actions/workflows/ci.yml/badge.svg)](https://github.com/MahdiAkrami01/a2a/actions/workflows/ci.yml)
[![Release](https://github.com/MahdiAkrami01/a2a/actions/workflows/release.yml/badge.svg)](https://github.com/MahdiAkrami01/a2a/actions/workflows/release.yml)
[![License: AGPL-3.0](https://img.shields.io/badge/license-AGPL--3.0-blue.svg)](LICENSE)

> [!WARNING]
> `a2a` is in **early `0.x` development** (current release **`v0.1.3`**) and is **not yet production-ready**.
> Interfaces may change without notice until a stable `1.0` release is explicitly approved by the Product Owner.

A vendor-neutral, single-binary Bash CLI that connects a human **Product Owner**, an AI **Leader** (architect/planner/auditor), and a strict local **Agent** executor through atomic `@A2A` packets — with zero manual git or file edits by the human.

## Why a2a?

- **Zero-Ops by design** — the human describes goals and approves results; git, GitHub, and file work are driven through `@A2A` packets.
- **Least-privilege execution** — the Agent reads only `READ`/`ALLOW`, edits only `ALLOW`, runs the exact `VERIFY`, and replies with a tiny `@REPORT`.
- **Vendor-neutral & local** — works with any chat model as Leader and any local executor as Agent; no daemons, accounts, or framework. Just git + `.a2a/`.

## 30-second Quick Start

```bash
curl -fsSL https://raw.githubusercontent.com/MahdiAkrami01/a2a/main/install.sh | bash
a2a agent   # print/copy the strict Executor Agent system prompt
a2a s       # bundle repo context + copy the Leader bootstrap prompt
a2a r       # package uncommitted changes for Leader audit
a2a cp      # checkpoint prompt to refresh .a2a/STATE.md
```

## How it works

```mermaid
flowchart TD
    H["Human — Product Owner<br/>zero manual git / gh / file edits"] -->|goals + high-impact approval gates| L["Leader — architect / planner / auditor<br/>autonomous routine local commits after audit"]
    L -->|one atomic @A2A packet| A["Agent — strict local executor"]
    A -->|edits ALLOW, runs VERIFY, @REPORT| W["Workspace<br/>git repo + .a2a/"]
    W -->|bundle / review data in .a2a/out/| L
    L -->|Leader prompt only via clipboard| H
```

**Golden rule:** the Agent never commits, tags, pushes, or changes GitHub unless the packet explicitly orders it in `PRE_COMMIT` or `GIT` (after `VERIFY` passes). After auditing diffs against `@A2A` and `.a2a/RULES.md`, the Leader autonomously orders routine local commits and chains the next packet without asking for routine permission; explicit Product Owner approval is reserved for high-impact actions (remote push, tags, GitHub releases, promoting to `1.0`, architectural/breaking/destructive/security/license changes, or ambiguous product trade-offs).

## `init` vs `start`

| Command | Purpose |
| --- | --- |
| `a2a init` | One-time workspace setup: creates `.a2a/` (`RULES.md`, `STATE.md`, `config`) and saves persistent `MAX_SIZE`. Does **not** bundle. |
| `a2a start` / `a2a s` | Daily context bundling into `.a2a/out/bundle_*.txt` plus the Leader bootstrap prompt. Auto-initializes with defaults if needed. |

`a2a init` is idempotent: existing `.a2a/` files are preserved. Stack detection covers `rust`, `wordpress`, `php`, `node`, `python`, and `generic`.

## Command reference

### LEADER — planning, review & session continuity

| Command | Alias | Description |
| --- | --- | --- |
| `a2a start [flags] [--] [paths...]` | `s` | Bundle repo context and copy the Leader bootstrap prompt. Auto-inits git and `.a2a/` if needed. |
| `a2a review` | `r` | Package uncommitted changes into `.a2a/out/review.txt` (+ `review_stat.txt`), or on a clean tree write the last commit and tags to `.a2a/out/review.txt`. Review data always stays in `.a2a/out/`; the clipboard carries only the Leader prompt. |
| `a2a checkpoint` | `cp` | Copy the checkpoint prompt so the Agent refreshes `.a2a/STATE.md` (<150 lines) before a fresh Leader chat. |
| `a2a leader` | — | Print and copy the standalone Leader system prompt. |

`start` / `s` flags:

| Flag | Description |
| --- | --- |
| `-s`, `--size <SIZE>` | Max size per bundle file (e.g. `70KB`, `250KB`, `1MB`) |
| `--changed` | Bundle only files changed since `.git/a2a.last` |
| `--since <REF>` | Bundle only files changed since `<REF>` |
| `-h`, `--help` | Show command help |
| `--` | Treat remaining arguments as path scope |

`--changed` and `--since` are mutually exclusive. Large files are split across parts, with a warning above 10 parts.

### AGENT — local coding executor

| Command | Alias | Description |
| --- | --- | --- |
| `a2a agent` | — | Print and copy the vendor-neutral strict Executor Agent system prompt. |

### WORKSPACE & CLI

| Command | Alias | Description |
| --- | --- | --- |
| `a2a init [-s <SIZE>] [-y\|--yes]` | — | One-time workspace setup; save persistent `MAX_SIZE` (no bundling). |
| `a2a check` | `c` | Inspect build metadata, effective config, repository status, and dependencies. |
| `a2a update [--check] [--ref <tag\|branch>] [--force]` | `u` | Upgrade `a2a` to the latest verified GitHub release (SHA-256 verified). |
| `a2a version` | `-v`, `--version` | Show version, commit SHA, and build date. |
| `a2a help [command]` | `-h`, `--help` | Show global help or command-specific help. |

### Global flags

Global flags work before or after the subcommand:

| Flag | Description |
| --- | --- |
| `--no-clip` | Disable clipboard and print prompts to stdout (equivalent to `A2A_NO_CLIP=1`) |
| `--plain` | Disable colors and emojis (equivalent to `A2A_PLAIN=1`) |
| `-h`, `--help` | Show help (or `a2a help <command>`) |

### `.a2a/config` and `MAX_SIZE`

`.a2a/config` is a plain `KEY=VALUE` file created by `a2a init`:

```ini
MAX_SIZE=250KB
```

Effective bundle size precedence, highest first:

1. CLI flag `-s` / `--size` on `a2a init` or `a2a s`
2. Environment variable `A2A_SIZE`
3. `MAX_SIZE` in `.a2a/config`
4. Default `250KB`

Accepted units: `B`, `K`/`KB`/`KiB` (1024), `M`/`MB`/`MiB` (1048576). Zero, negative, empty, or malformed values fail with exit code `2`.

## Commit & signing conventions

- **Gitmoji Conventional Commits:** every commit message in `PRE_COMMIT` and `GIT` follows `<emoji> <type>(<scope>): <clear summary>` — e.g. `✨ feat`, `🐛 fix`, `♻️ refactor`, `📝 docs`, `🧪 test`, `🔧 chore`, `🔒 security`.
- **Host signing preservation:** the Agent never changes host `git`/`gh` configuration and never bypasses commit/tag signing (no `--no-gpg-sign`, `-c commit.gpgsign=false`, or `-c tag.gpgSign=false`). If signing fails, it stops and reports `BLOCKED`.
- **`0.x` discipline:** new projects start at `0.1.0` with an explicit "early development / not production-ready" warning in the README and `0.x` releases, and are not promoted to stable `1.0` until the Product Owner explicitly approves.

## One-time Executor Agent setup

`a2a agent` prints and copies the strict Executor Agent system prompt. Configure a dedicated local coding agent with that prompt as its system prompt, using **Session** mode — not multi-subagent `Lead` mode — when executing `@A2A` packets.

Example configuration for OpenChamber:

| Setting | Value |
| --- | --- |
| Mode | `Session` (not `Lead`) |
| Max steps | `30` |
| Temperature | *(empty)* |
| Top P | *(empty)* |
| Override model | *(empty)* |
| Default tool policy | `Deny` |
| Allow | `Shell`, `Edit`, `Read`, `Glob`, `Grep` only |
| Deny | everything else, including `Skill`, `Openchamber *`, and all MCP servers |
| System prompt | output of `a2a agent` |

## `@A2A` packet schema

The Leader issues one atomic packet at a time:

```text
@A2A
ID: <id>
PRE_COMMIT: none | <exact commit message>
READ: <files to read>
ALLOW: <files to edit>
DENY: <files not to touch>
DO:
- <ordered instructions>
VERIFY: <exact command>
GIT: none | <exact git/gh commands, run only after VERIFY passes>
STOP_IF: missing_dep | scope_conflict | verify_fail_3x
```

## `@REPORT` schema

The Agent's final message must be **only** the report block, under 80 tokens, with no prose and no markdown fences:

```text
@REPORT
ID: <id>
ST: PASS | FAIL | BLOCKED
EXIT: <code>
DEV: <none OR last 3 error lines>
```

If `STOP_IF` triggers (`missing_dep`, `scope_conflict`, `verify_fail_3x`), the Agent stops and reports `ST: BLOCKED`.

## Installation & self-update

```bash
# One-line install (verified against SHA256SUMS)
curl -fsSL https://raw.githubusercontent.com/MahdiAkrami01/a2a/main/install.sh | bash

# Install a specific release tag
curl -fsSL https://raw.githubusercontent.com/MahdiAkrami01/a2a/main/install.sh | bash -s -- --ref v0.1.3

# Self-update
a2a update
a2a update --check    # 0 = up to date, 10 = update available
a2a update --ref v0.1.3
```

`install.sh` supports `--dir <path>`, `--ref <tag|branch>`, `--uninstall`, and `--plain`. Installs go to `${A2A_INSTALL_DIR:-$HOME/.local/bin}`.

### Background update check & prompt change detection

After normal commands (`init`, `start`/`s`, `review`/`r`, `checkpoint`/`cp`, `leader`, `agent`, `check`/`c`), `a2a` runs a **non-blocking, background** update check; `update`, `version`, `help`, and `-h`/`--help` skip it.

- The latest release tag is fetched with `curl --max-time 30` in a detached background subshell and cached in `${XDG_CACHE_HOME:-$HOME/.cache}/a2a/update_check` (`CHECKED_AT`, `LATEST`).
- The cache is refreshed at most once per TTL (default 24 hours / `86400` seconds). Set `A2A_NO_UPDATE_CHECK=1` to disable the check, the update notice, and prompt-change detection.
- When the cached version is newer than the running binary, a TTY stderr notice is printed: `a2a: update available: <current> -> <latest> (run 'a2a update')`. Network failures are silent and never block or fail the command.

SHA-256 fingerprints of the Executor Agent and Leader system prompts are stored in `${XDG_CACHE_HOME:-$HOME/.cache}/a2a/prompt_state` (`AGENT_SHA`, `LEADER_SHA`). `a2a update` compares the prompts of the old and new binaries and reports changed prompts; subsequent commands also warn on stderr and tell you to run `a2a agent` or `a2a leader` to refresh your configured system prompts.

<details>
<summary>Advanced fork / mirror self-update overrides</summary>

These variables are for **forks and mirrors of `a2a` only** — they are not your target project repository:

| Variable | Default | Purpose |
| --- | --- | --- |
| `A2A_REPO` | `MahdiAkrami01/a2a` | GitHub repository hosting `a2a` |
| `A2A_API_URL` | `https://api.github.com` | GitHub API base URL |
| `A2A_RAW_URL` | `https://raw.githubusercontent.com` | Raw content base URL |
| `A2A_RELEASE_URL` | `https://github.com` | Release download base URL |

`install.sh` also honors `A2A_INSTALL_DIR` and `A2A_PLAIN=1`.

</details>

## Documentation

- [Persian onboarding guide](docs/ONBOARDING_FA.md)
- [Changelog](CHANGELOG.md)
- [Contributing](CONTRIBUTING.md)
- [Security](SECURITY.md)

## License

This project is licensed under the **GNU Affero General Public License v3.0 or later** (AGPL-3.0-or-later). See [LICENSE](LICENSE) for the full text. Source files carry the SPDX identifier `AGPL-3.0-or-later`.
