<div align="center">

# a2a

**Minimal single-file Bash CLI for pairing a chat-based planner with a local coding agent in any Git repository.**

[![CI](https://github.com/MahdiAkrami01/a2a/actions/workflows/ci.yml/badge.svg)](https://github.com/MahdiAkrami01/a2a/actions/workflows/ci.yml)
[![Release](https://github.com/MahdiAkrami01/a2a/actions/workflows/release.yml/badge.svg)](https://github.com/MahdiAkrami01/a2a/actions/workflows/release.yml)
[![Latest Release](https://img.shields.io/github/v/release/MahdiAkrami01/a2a?color=blue)](https://github.com/MahdiAkrami01/a2a/releases/latest)
[![Bash 3.2+](https://img.shields.io/badge/bash-3.2%2B-4EAA25?logo=gnubash&logoColor=white)](bin/a2a)
[![License: AGPL-3.0](https://img.shields.io/badge/license-AGPL--3.0-blue.svg)](LICENSE)

[Install](#-install) • [Quick Start](#-quick-start) • [Commands](#-commands) • [Documentation](#-documentation) • [Contributing](#-contributing)

</div>

> [!WARNING]
> `a2a` is in early `0.x` development and is not production-ready. Commands and output formats may change before `1.0`.

## ✨ Highlights

- **Single-file & portable:** pure Bash 3.2+ CLI with no daemons or extra frameworks — works on macOS and Linux.
- **Safe context bundling:** automatically skips `.env` secrets, lockfiles, binaries, and build output.
- **Session continuity:** maintains a compact `.a2a/STATE.md` snapshot across fresh planner chats.
- **Verified self-updates:** downloads GitHub Releases with `SHA256SUMS` verification.

## ⚡ Install

```bash
curl -fsSL https://raw.githubusercontent.com/MahdiAkrami01/a2a/main/install.sh | bash
```

Requires `bash` (3.2+), `git`, and `curl`.

## 🚀 Quick Start

1. **Configure your local coding agent once:**

```bash
a2a agent
```

Paste the copied system prompt into your local coding agent.

2. **Start a session inside any Git repository:**

```bash
a2a s
```

Paste the copied session prompt into your chat planner and attach `.a2a/out/bundle_*.txt`.

3. **Review changes after each task:**

```bash
a2a r
```

Paste the copied review prompt into your chat planner and attach `.a2a/out/review.txt`.

4. **Continue in a fresh chat anytime:**

Run `a2a cp` to refresh `.a2a/STATE.md`, then run `a2a s` in the new chat.

## 📋 Commands

| Command | Alias | Description |
| --- | --- | --- |
| `a2a start` | `a2a s` | Bundle repository context and copy the session prompt |
| `a2a review` | `a2a r` | Package uncommitted changes (or last commit) for review |
| `a2a checkpoint` | `a2a cp` | Copy a prompt to refresh `.a2a/STATE.md` before a new chat |
| `a2a agent` | — | Print and copy the coding agent system prompt |
| `a2a init` | — | Initialize `.a2a/` (`STATE.md`, `config`) in a repository |
| `a2a check` | `a2a c` | Check environment, dependencies, and repository status |
| `a2a update` | `a2a u` | Update `a2a` to the latest verified release |

Run `a2a help <command>` for flags and options.

## ⚙️ Workspace Files

- `.a2a/STATE.md` — concise rolling snapshot of project state for session continuity
- `.a2a/config` — optional repository settings (e.g. `MAX_SIZE`)
- `.a2a/out/` — generated context bundles and review diffs (gitignored)
- `AGENTS.md` — optional project-specific engineering rules at the repository root

## 📚 Documentation

- [راهنمای فارسی (Persian Guide)](docs/ONBOARDING_FA.md)
- [Changelog](CHANGELOG.md)

## 🤝 Contributing

Contributions, bug reports, and pull requests are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md) for development guidelines and how to run checks.

## 🔒 Security

Please report security vulnerabilities privately rather than opening a public issue. See [SECURITY.md](SECURITY.md) for reporting instructions and safeguards.

## 📄 License

Licensed under the [GNU Affero General Public License v3.0 or later (AGPL-3.0-or-later)](LICENSE).
