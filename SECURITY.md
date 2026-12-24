# Security Policy

## Supported Versions

`a2a` is in early `0.x` development. Security fixes are applied to the latest release on `main`.

## Reporting a Vulnerability

Do not open a public GitHub issue for security vulnerabilities.

Instead, report vulnerabilities privately through [GitHub Security Advisories](https://github.com/MahdiAkrami01/a2a/security/advisories/new) with:

- A description of the issue and its potential impact
- Steps to reproduce or a minimal proof of concept
- Affected `a2a` version and platform

## Scope & Safeguards

- `a2a start` skips `.env` files (except example templates), binaries, lockfiles, and `.a2a/out/` by default, but always review generated bundles before sharing them externally.
- Release downloads via `install.sh` and `a2a update` are verified against published `SHA256SUMS`.
