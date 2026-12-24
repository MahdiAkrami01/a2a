# a2a

Minimal single-file CLI for pairing a chat-based planner with a local coding agent in any Git repository.

> [!WARNING]
> `a2a` is in early `0.x` development (`v0.1.5`) and is not production-ready. Commands and output formats may change before `1.0`.

## ⚡ Install

```bash
curl -fsSL https://raw.githubusercontent.com/MahdiAkrami01/a2a/main/install.sh | bash
```

Requires `bash` (3.2+), `git`, and `curl`.

## 🚀 Quick Start

1. Configure your local coding agent once:

```bash
a2a agent
```

Paste the copied system prompt into your local coding agent.

2. Start a session inside any Git repo:

```bash
a2a s
```

Paste the copied session prompt into your chat planner and attach `.a2a/out/bundle_*.txt`.

3. Review changes after the agent finishes a task:

```bash
a2a r
```

Paste the copied review prompt into your chat planner and attach `.a2a/out/review.txt`.

## 📋 Core Commands

| Command | Alias | Purpose |
| --- | --- | --- |
| `a2a start` | `a2a s` | Bundle repo context and copy the session prompt |
| `a2a review` | `a2a r` | Package git diff (or last commit) for review |
| `a2a checkpoint` | `a2a cp` | Copy a prompt to refresh `.a2a/STATE.md` before a new chat |
| `a2a agent` | — | Print and copy the coding agent system prompt |
| `a2a init` | — | Initialize `.a2a/` (`STATE.md`, `config`) in a repo |
| `a2a check` | `a2a c` | Check environment and repository status |
| `a2a update` | `a2a u` | Update `a2a` to the latest release |

Run `a2a help <command>` for flags and options.

## ⚙️ Project Files

- `.a2a/STATE.md` — concise snapshot of project state for session continuity
- `.a2a/config` — optional repository settings (e.g. bundle size limit)
- `.a2a/out/` — generated bundles and diffs (gitignored)
- `AGENTS.md` — optional project-specific coding rules at the repo root

## 🔗 Links

- [راهنمای فارسی (Persian Guide)](docs/ONBOARDING_FA.md)
- [Changelog](CHANGELOG.md)
- [Contributing](CONTRIBUTING.md)
- [Security](SECURITY.md)
- [License (AGPL-3.0-or-later)](LICENSE)
