# Contributing to a2a

Thanks for your interest in improving `a2a`.

## Development Guidelines

- Keep `bin/a2a` a single-file Bash script portable to Bash 3.2+ (macOS default) and Linux.
- Avoid adding runtime dependencies beyond standard POSIX tools, `git`, `curl`, and coreutils.
- Keep pull requests small, focused, and accompanied by tests in `tests/run_tests.sh`.

## Running Checks

Before opening a pull request, run the linter and full test suite:

```bash
shellcheck bin/a2a install.sh scripts/build.sh tests/run_tests.sh && ./tests/run_tests.sh
```

## Pull Requests

1. Fork the repository and create a branch from `main`.
2. Make your changes and verify all checks pass.
3. Open a pull request describing what changed and why.

## Reporting Issues

Open a GitHub issue with your OS, `bash --version`, `a2a version`, and minimal steps to reproduce the problem.
