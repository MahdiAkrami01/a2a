# AGENTS.md

Project-specific engineering constraints for the `a2a` repository:

- Stack: `generic`
- Single-file Bash 3.2-portable CLI in `bin/a2a`
- No runtime dependencies beyond standard POSIX tools, git, curl, and coreutils
- `.a2a/out/` is never committed
- VERIFY: `shellcheck bin/a2a install.sh tests/run_tests.sh && ./tests/run_tests.sh`
