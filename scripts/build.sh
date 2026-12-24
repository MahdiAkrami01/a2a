#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
SRC="$REPO_ROOT/bin/a2a"
RULES="$REPO_ROOT/prompts/RULES.md"
OUT=""
TMP=""

usage() {
  printf 'Usage: scripts/build.sh --out <path> [--src <bin/a2a>] [--rules <prompts/RULES.md>]\n\n'
  printf 'Builds a standalone a2a binary with prompts/RULES.md embedded between\n'
  printf 'the __A2A_EMBEDDED_RULES_START__ / __A2A_EMBEDDED_RULES_END__ markers.\n'
}

cleanup() {
  if [[ -n "${TMP:-}" ]]; then
    rm -f -- "$TMP" || true
  fi
}

trap cleanup EXIT

while (( $# > 0 )); do
  case "$1" in
    --out)
      if (( $# < 2 )); then
        printf 'build.sh: --out requires a path\n' >&2
        exit 2
      fi
      OUT="$2"
      shift 2
      ;;
    --out=*)
      OUT="${1#--out=}"
      shift
      ;;
    --src)
      if (( $# < 2 )); then
        printf 'build.sh: --src requires a path\n' >&2
        exit 2
      fi
      SRC="$2"
      shift 2
      ;;
    --src=*)
      SRC="${1#--src=}"
      shift
      ;;
    --rules)
      if (( $# < 2 )); then
        printf 'build.sh: --rules requires a path\n' >&2
        exit 2
      fi
      RULES="$2"
      shift 2
      ;;
    --rules=*)
      RULES="${1#--rules=}"
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      printf 'build.sh: unknown option: %s\n' "$1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

if [[ -z "$OUT" ]]; then
  printf 'build.sh: --out is required\n' >&2
  usage >&2
  exit 2
fi
if [[ ! -f "$SRC" ]]; then
  printf 'build.sh: source script not found: %s\n' "$SRC" >&2
  exit 1
fi
if [[ ! -s "$RULES" ]]; then
  printf 'build.sh: rules file missing or empty: %s\n' "$RULES" >&2
  exit 1
fi

OUT_DIR="$(dirname -- "$OUT")"
mkdir -p -- "$OUT_DIR"
TMP="$(mktemp "${OUT_DIR%/}/.a2a-build.XXXXXX")"

if ! A2A_RULES_FILE="$RULES" awk '
  BEGIN {
    rules_file = ENVIRON["A2A_RULES_FILE"]
    start_seen = 0
    end_seen = 0
    in_region = 0
    bad = 0
  }
  $0 == "# __A2A_EMBEDDED_RULES_START__" {
    if (start_seen) {
      print "build.sh: duplicate embedded rules start marker" > "/dev/stderr"
      bad = 1
      exit 2
    }
    start_seen = 1
    in_region = 1
    print
    print "print_global_rules() {"
    print "  cat <<'\''__A2A_RULES_EOF__'\''"
    while ((getline line < rules_file) > 0) {
      print line
    }
    close(rules_file)
    print "__A2A_RULES_EOF__"
    print "}"
    next
  }
  $0 == "# __A2A_EMBEDDED_RULES_END__" {
    if (!in_region) {
      print "build.sh: embedded rules end marker without start marker" > "/dev/stderr"
      bad = 1
      exit 2
    }
    end_seen = 1
    in_region = 0
    print
    next
  }
  {
    if (!in_region) {
      print
    }
  }
  END {
    if (bad) {
      exit 2
    }
    if (!start_seen || !end_seen) {
      print "build.sh: embedded rules markers not found in source" > "/dev/stderr"
      exit 2
    }
  }
' "$SRC" > "$TMP"; then
  printf 'build.sh: failed to embed rules into %s\n' "$SRC" >&2
  exit 1
fi

if ! chmod 0755 "$TMP"; then
  printf 'build.sh: failed to make build output executable\n' >&2
  exit 1
fi
if ! bash -n "$TMP"; then
  printf 'build.sh: built output failed bash -n\n' >&2
  exit 1
fi
if ! mv -f -- "$TMP" "$OUT"; then
  printf 'build.sh: failed to write %s\n' "$OUT" >&2
  exit 1
fi
TMP=""
if ! bash -n "$OUT"; then
  printf 'build.sh: output failed bash -n after install: %s\n' "$OUT" >&2
  exit 1
fi
printf 'build.sh: wrote %s\n' "$OUT"
