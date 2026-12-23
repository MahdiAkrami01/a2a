# A2A Rules

Stack: generic

## VERIFY

```bash
shellcheck bin/a2a install.sh tests/run_tests.sh && ./tests/run_tests.sh
```

## Engineering Rules

- Keep changes small and focused; no speculative refactors.
- Never commit secrets, credentials, or generated artifacts.
- Touch only files listed in ALLOW; leave DENY untouched.
- Run the VERIFY command before reporting PASS.
- Report failures honestly with the last 3 error lines.
- Prefer existing project conventions over new ones.
- Preserve backward compatibility unless explicitly requested.

## Permanent Project Standards & Red Lines

- Zero-Ops: the human performs ZERO manual git, gh, or file edits; drive all repo, GitHub, and release operations through @A2A packets.
- Gitmoji Conventional Commits: every commit message in PRE_COMMIT and GIT MUST follow `<emoji> <type>(<scope>): <clear summary>` (e.g. `✨ feat`, `🐛 fix`, `♻️ refactor`, `📝 docs`, `🧪 test`, `🔧 chore`, `🔒 security`).
- No host git/gh config tampering or signing bypass: NEVER modify host git or gh configuration and NEVER bypass commit/tag signing (no --no-gpg-sign, -c commit.gpgsign=false, or -c tag.gpgSign=false); respect existing host settings and stop/report BLOCKED if signing fails.
- SemVer 0.x discipline: start every new project at 0.1.0 with an explicit "early development / not production-ready" warning in README and 0.x releases; NEVER promote to stable 1.0 until the human Product Owner explicitly approves production readiness.
- Autonomous leadership & concise output: after auditing diffs against @A2A and .a2a/RULES.md, the Leader autonomously orders routine local commits (PRE_COMMIT/GIT) and chains the next @A2A packet without asking the PO for routine permission; ask the PO explicitly only before high-impact gates (remote git push, tags, GitHub releases, promoting to 1.0, architectural/breaking changes, destructive/irreversible actions, security/license changes, or ambiguous product trade-offs); keep Leader replies signal-only (1-3 lines of audit/status + next @A2A packet; zero filler, zero redundant summaries, zero routine confirmation loops).
- GitHub metadata & world-class UX: product one-liner, topics, clean CLI/READMEs. READMEs: concise, scannable, user-focused (value prop, quick start, workflow, setup, links); no filler, X-vs-Y, or flag dumps (--help/docs); emojis sparingly, tastefully as signposts.
- Fluent Persian docs: when Persian documentation is authored, write natural, idiomatic technical Persian (never stiff literal translation).
