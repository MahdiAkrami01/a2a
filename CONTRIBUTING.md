# Contributing to a2a

Thanks for helping improve `a2a` — the Zero-Ops Agent-to-Agent orchestration CLI. Contributions are welcome as pull requests, bug reports, and documentation improvements.

## Development setup

Requirements:

- Bash >= 4
- `git`
- `curl`
- `shellcheck`
- `sha256sum` (or `shasum`)
- `python3` (used by the test suite for the mock HTTP server)

Clone the repository and run the CLI directly from the checkout:

```bash
git clone https://github.com/MahdiAkrami01/a2a.git
cd a2a
./bin/a2a --version
./bin/a2a check
```

No build step is required. `bin/a2a` and `install.sh` are standalone Bash scripts.

## Checks before opening a pull request

Run the same checks as CI:

```bash
shellcheck bin/a2a install.sh tests/run_tests.sh
./tests/run_tests.sh
```

Both commands must pass with exit code `0`. The test suite runs in isolated temporary directories and does not touch your working repository.

## Guidelines

- Keep changes small and focused; avoid speculative refactors.
- Preserve existing CLI behavior unless the change explicitly intends to alter it, and update tests for every behavior change.
- Keep the CLI vendor-neutral. Do not hardcode a specific vendor into `bin/a2a` command output; vendor-specific setup belongs in documentation.
- Keep `bin/a2a`, `install.sh`, and `tests/run_tests.sh` free of ShellCheck warnings.
- Update `README.md`, `docs/ONBOARDING_FA.md`, and `CHANGELOG.md` when user-facing behavior changes.
- Never commit secrets, credentials, generated artifacts, or `.a2a/out/`.
- Do not add runtime dependencies beyond Bash >= 4, `git`, `curl`, and a SHA-256 tool (`sha256sum` or `shasum`).
- Follow **Gitmoji Conventional Commits** for every commit message: `<emoji> <type>(<scope>): <clear summary>` (e.g. `✨ feat`, `🐛 fix`, `📝 docs`, `🔒 security`).
- Preserve host commit/tag signing: never change host `git`/`gh` config or bypass signing in scripts or instructions.
- `a2a` stays on the `0.x` line with an "early development / not production-ready" warning until the Product Owner explicitly approves a stable `1.0`.

## Releasing

`a2a` uses semantic versioning (`MAJOR.MINOR.PATCH`).

1. Update `VERSION` at the repository root (for example `0.2.0`).
2. Update `A2A_VERSION` in `bin/a2a` to the exact same value. **`VERSION` and `A2A_VERSION` must stay in sync** — CI and the release workflow both verify that `./bin/a2a --version` reports the version in `VERSION`.
3. Update `CHANGELOG.md` with the release notes.
4. Run `shellcheck bin/a2a install.sh tests/run_tests.sh` and `./tests/run_tests.sh`.
5. Commit the release prep with a Gitmoji Conventional Commit message, then push a signed tag `vX.Y.Z`:

   ```bash
   git tag -s v0.2.0 -m "🚀 release: a2a v0.2.0"
   git push origin v0.2.0
   ```

Pushing the tag triggers the release workflow, which re-runs checks, stamps `A2A_COMMIT` and `A2A_BUILD_DATE` into the release binary, generates `SHA256SUMS`, and publishes the release assets.

## License and contribution terms

This project is licensed under the **GNU Affero General Public License v3.0 or later** (AGPL-3.0-or-later). By submitting a contribution (code, documentation, or other material), you agree that your contribution is licensed under the same terms and that you have the right to submit it. New source files should include the SPDX identifier:

```bash
# SPDX-License-Identifier: AGPL-3.0-or-later
```

See [LICENSE](LICENSE) for the full license text.

## Reporting security issues

Please do not open public issues for vulnerabilities. Follow the process in [SECURITY.md](SECURITY.md).
