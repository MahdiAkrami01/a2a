# Security Policy

## Supported versions

Security fixes are provided for the latest `0.x` release line. Please upgrade with `a2a update` (or reinstall via `install.sh`) before reporting an issue.

## Reporting a vulnerability

Please report security issues **privately** using GitHub Security Advisories:

1. Open the repository's **Security** tab and choose **Report a vulnerability**.
2. Include:
   - the `a2a` version and build metadata from `a2a version`
   - your operating system and Bash version
   - a clear description of the issue and its impact
   - minimal reproduction steps or a proof of concept
   - any suggested mitigation

Do not open a public issue, pull request, or discussion for an unpatched vulnerability. You will receive an acknowledgment as soon as possible, and coordinated disclosure will be arranged after a fix is available.

## Security model

`a2a` is a local CLI that operates on the current git repository. It does not run a daemon, does not store credentials, and does not transmit repository contents by itself. The Leader and Agent prompts are copied to the clipboard or printed to stdout for the human to paste into their chosen tools.

### Download and self-update verification

`install.sh` and `a2a update` apply the following checks before replacing an installed binary:

- **SHA-256 verification against `SHA256SUMS`**: release assets are downloaded together with the release's `SHA256SUMS`; the checksum for `a2a` is extracted and compared against the downloaded file. A mismatch aborts the install/update and leaves any existing binary untouched.
- **Raw-branch fallback validation**: when no release asset exists (for example `--ref <branch>` or repositories without releases), the raw `bin/a2a` file is still validated before use.
- **Shebang validation**: the candidate must start with `#!/usr/bin/env bash`.
- **Bash syntax validation**: the candidate must pass `bash -n` before installation.
- **Atomic replacement**: the candidate is written to a temporary file in the target directory, made executable, and moved into place with `mv -f`. Temporary files are cleaned up on exit.
- **Release metadata**: release binaries are stamped with `A2A_COMMIT` and `A2A_BUILD_DATE`, which `a2a version` reports.

`install.sh` and `a2a update` require `curl` and `sha256sum` (or `shasum`). Installer and updater URLs can be overridden for forks and mirrors with `A2A_REPO`, `A2A_API_URL`, `A2A_RAW_URL`, and `A2A_RELEASE_URL`; only use overrides you trust.

### Safe `.a2a/config` parsing

`.a2a/config` is treated as data, never as shell code:

- Values are read with `awk` using a literal `KEY=` prefix match; the file is **never** executed with `eval` or `source`.
- Values are written with an `awk` rewrite into a temporary file followed by an atomic `mv`.
- `MAX_SIZE` is validated by a strict parser: a positive integer plus an optional unit (`B`, `K`/`KB`/`KiB`, `M`/`MB`/`MiB`). Empty, negative, zero, malformed, or out-of-range values are rejected with exit code `2`.
- Unknown lines in `.a2a/config` are preserved as-is and ignored by the CLI.

### Secret and lockfile exclusion rules

Bundle generation (`a2a start` / `a2a s`) and review packaging (`a2a review` / `a2a r`) avoid collecting secrets, generated output, and large binary artifacts:

- `.a2a/out/` and `.a2a/config` are always excluded.
- Environment files: `.env` and `.env.*` are excluded, except `.env.example`, `.env.sample`, and `.env.template`.
- Lockfiles: `package-lock.json`, `yarn.lock`, `pnpm-lock.yaml`, `poetry.lock`, `Gemfile.lock`, and `*.lock` are excluded.
- Dependency and build directories: `vendor/`, `node_modules/`, `target/`, `dist/`, and `build/` are excluded.
- Dotfiles and hidden directories are excluded by default, except `.a2a/STATE.md`, `.a2a/RULES.md`, `.gitignore`, and `.github/*`.
- Minified assets (`*.min.js`, `*.min.css`, `*.map`) and binary/media/font/archive/executable extensions are excluded.
- Additional `should_skip_path()` exclusions: `go.sum`, `*.log`, `*.tsbuildinfo`, and the `svg`, `svgz`, `bmp`, `tif`, `tiff`, `avif`, `heic`, and `lockb` extensions. These apply to bundle generation and untracked file collection; tracked diffs remain visible in `a2a review`.
- Non-text files (binary content) are skipped.
- Untracked files included in `review.txt` are truncated at 50 KB.
- `.a2a/out/` is added to `.gitignore` by `a2a init`, and the Executor Agent is instructed never to stage `.a2a/out/`.

These rules reduce accidental exposure, but they are not a substitute for keeping real secrets out of the repository. Review `git status` and `.a2a/out/` contents before sharing any bundle or review artifact with an external model.

### Executor Agent guardrails

The `a2a agent` prompt enforces least-privilege execution:

- The Agent accepts only `@A2A` packets and edits only files listed in `ALLOW`.
- The Agent never touches `DENY` or files outside `ALLOW`.
- The Agent never runs `git commit`, `git tag`, or `git push` unless explicitly ordered in `PRE_COMMIT` or `GIT`.
- The Agent never bypasses commit/tag signing or alters host `git`/`gh` configuration; explicit `gh` repository operations are executed only when ordered in `GIT` after `VERIFY` passes.
- Commits are ordered autonomously by the Leader after auditing diffs against `@A2A` and `.a2a/RULES.md`; explicit Product Owner approval gates apply only to high-impact actions (remote push, tags, GitHub releases, promoting to `1.0`, architectural/breaking/destructive/security/license changes, or ambiguous product trade-offs).
- `STOP_IF` conditions (`missing_dep`, `scope_conflict`, `verify_fail_3x`) stop execution and report `BLOCKED`.

When configuring a local executor (for example OpenChamber), deny all tools by default and allow only the minimal set required to read, edit, and verify files.

## License

`a2a` is licensed under the GNU Affero General Public License v3.0 or later (AGPL-3.0-or-later). See [LICENSE](LICENSE).
