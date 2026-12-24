#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
set -euo pipefail

A2A_REPO="${A2A_REPO:-MahdiAkrami01/a2a}"
A2A_API_URL="${A2A_API_URL:-https://api.github.com}"
A2A_RAW_URL="${A2A_RAW_URL:-https://raw.githubusercontent.com}"
A2A_RELEASE_URL="${A2A_RELEASE_URL:-https://github.com}"
A2A_INSTALL_DIR="${A2A_INSTALL_DIR:-$HOME/.local/bin}"

INSTALL_DIR="$A2A_INSTALL_DIR"
REF=""
REF_SET=0
UNINSTALL=0
TMP_FILE=""
RULES_TMP=""
EMBED_TMP=""

cleanup() {
  if [[ -n "${TMP_FILE:-}" ]]; then
    rm -f -- "$TMP_FILE" || true
  fi
  if [[ -n "${RULES_TMP:-}" ]]; then
    rm -f -- "$RULES_TMP" || true
  fi
  if [[ -n "${EMBED_TMP:-}" ]]; then
    rm -f -- "$EMBED_TMP" || true
  fi
}
trap cleanup EXIT

UI_BAD="[!!]"
UI_INFO="[--]"
UI_WARN="[!]"
UI_PKG="[+]"
UI_ROCKET="[+]"
UI_BOLD=""
UI_CYAN=""
UI_GREEN=""
UI_YELLOW=""
UI_RESET=""
ER_RESET=""
ER_RED=""
ER_YELLOW=""

color_enabled() {
  local fd="${1:-1}"
  local mode="${A2A_COLOR:-auto}"
  [[ "${A2A_PLAIN:-0}" != "1" ]] || return 1
  case "$mode" in
    always) return 0 ;;
    never) return 1 ;;
    auto|"") ;;
    *) mode="auto" ;;
  esac
  [[ -t "$fd" ]] || return 1
  [[ "${TERM:-}" != "dumb" ]] || return 1
  [[ -z "${NO_COLOR:-}" ]] || return 1
  return 0
}

emoji_enabled() {
  local loc
  [[ "${A2A_PLAIN:-0}" != "1" ]] || return 1
  [[ "${A2A_NO_EMOJI:-0}" != "1" ]] || return 1
  [[ "${TERM:-}" != "dumb" ]] || return 1
  loc="${LC_ALL:-${LC_CTYPE:-${LANG:-}}}"
  loc="${loc,,}"
  case "$loc" in
    *utf-8*|*utf8*) return 0 ;;
    *) return 1 ;;
  esac
}

setup_ui() {
  UI_RESET=""
  UI_BOLD=""
  UI_CYAN=""
  UI_GREEN=""
  UI_YELLOW=""
  if color_enabled 1; then
    UI_RESET=$'\033[0m'
    UI_BOLD=$'\033[1m'
    UI_CYAN=$'\033[36m'
    UI_GREEN=$'\033[32m'
    UI_YELLOW=$'\033[33m'
  fi
  ER_RESET=""
  ER_RED=""
  ER_YELLOW=""
  if color_enabled 2; then
    ER_RESET=$'\033[0m'
    ER_RED=$'\033[31m'
    ER_YELLOW=$'\033[33m'
  fi
  if emoji_enabled; then
    UI_BAD="❌"
    UI_INFO="💡"
    UI_WARN="⚡"
    UI_PKG="📦"
    UI_ROCKET="🚀"
  else
    UI_BAD="[!!]"
    UI_INFO="[--]"
    UI_WARN="[!]"
    UI_PKG="[+]"
    UI_ROCKET="[+]"
  fi
}

usage() {
  printf '%s %s%sinstall.sh — install the a2a CLI%s\n\n' "$UI_ROCKET" "$UI_BOLD" "$UI_CYAN" "$UI_RESET"
  printf '%s%sUSAGE%s\n' "$UI_BOLD" "$UI_CYAN" "$UI_RESET"
  printf '  install.sh [flags]\n\n'
  printf '%s%sFLAGS%s\n' "$UI_BOLD" "$UI_CYAN" "$UI_RESET"
  printf "  %s--dir <path>%s        Install directory (default: \${A2A_INSTALL_DIR:-\$HOME/.local/bin})\n" "$UI_CYAN" "$UI_RESET"
  printf '  %s--ref <tag|branch>%s  Install from a specific release tag or branch\n' "$UI_CYAN" "$UI_RESET"
  printf '  %s--uninstall%s         Remove a2a from the install directory\n' "$UI_CYAN" "$UI_RESET"
  printf '  %s--plain%s             Disable colors and emojis\n' "$UI_CYAN" "$UI_RESET"
  printf '  %s-h, --help%s          Show this help\n\n' "$UI_CYAN" "$UI_RESET"
  printf '%s%sADVANCED OVERRIDES%s\n' "$UI_BOLD" "$UI_CYAN" "$UI_RESET"
  printf '  %sA2A_INSTALL_DIR%s     Default install directory\n' "$UI_YELLOW" "$UI_RESET"
  printf '  %sA2A_PLAIN=1%s         Disable colors and emojis\n' "$UI_YELLOW" "$UI_RESET"
  printf '  %sA2A_REPO%s            GitHub repo (default: MahdiAkrami01/a2a)\n' "$UI_YELLOW" "$UI_RESET"
  printf '  %sA2A_API_URL%s         GitHub API base URL (default: https://api.github.com)\n' "$UI_YELLOW" "$UI_RESET"
  printf '  %sA2A_RAW_URL%s         Raw content base URL (default: https://raw.githubusercontent.com)\n' "$UI_YELLOW" "$UI_RESET"
  printf '  %sA2A_RELEASE_URL%s     Release download base URL (default: https://github.com)\n' "$UI_YELLOW" "$UI_RESET"
}

parse_args() {
  while (( $# > 0 )); do
    case "$1" in
      --dir)
        if (( $# < 2 )); then
          printf '%s %sinstall: --dir requires a path%s\n' "$UI_BAD" "$ER_RED" "$ER_RESET" >&2
          exit 2
        fi
        INSTALL_DIR="$2"
        shift 2
        ;;
      --dir=*)
        INSTALL_DIR="${1#--dir=}"
        shift
        ;;
      --ref)
        if (( $# < 2 )); then
          printf '%s %sinstall: --ref requires a tag or branch%s\n' "$UI_BAD" "$ER_RED" "$ER_RESET" >&2
          exit 2
        fi
        REF="$2"
        REF_SET=1
        shift 2
        ;;
      --ref=*)
        REF="${1#--ref=}"
        REF_SET=1
        shift
        ;;
      --uninstall)
        UNINSTALL=1
        shift
        ;;
      --plain)
        A2A_PLAIN=1
        shift
        ;;
      -h|--help)
        usage
        exit 0
        ;;
      *)
        printf '%s %sinstall: unknown option: %s%s\n' "$UI_BAD" "$ER_RED" "$1" "$ER_RESET" >&2
        usage >&2
        exit 2
        ;;
    esac
  done
}

latest_release_tag() {
  local json tag
  if ! json=$(curl -fsSL "${A2A_API_URL}/repos/${A2A_REPO}/releases/latest" 2>/dev/null); then
    return 1
  fi
  tag=$(printf '%s' "$json" \
    | grep -o '"tag_name"[[:space:]]*:[[:space:]]*"[^"]*"' \
    | head -n 1 \
    | sed -E 's/.*"tag_name"[[:space:]]*:[[:space:]]*"([^"]*)".*/\1/' || true)
  [[ -n "$tag" ]] || return 1
  printf '%s\n' "$tag"
}

extract_sha256() {
  local sums="$1"
  local asset="$2"
  printf '%s\n' "$sums" | tr -d '\r' | awk -v asset="$asset" '
    $2 == asset || $2 == ("*" asset) || $2 == ("./" asset) || $2 == ("*./" asset) {
      print $1
      exit
    }
  '
}

sha256_file() {
  local file="$1"
  local out
  if command -v sha256sum >/dev/null 2>&1; then
    out=$(sha256sum "$file") || return 1
    printf '%s\n' "${out%% *}"
  elif command -v shasum >/dev/null 2>&1; then
    out=$(shasum -a 256 "$file") || return 1
    printf '%s\n' "${out%% *}"
  else
    printf '%s %sinstall: sha256sum or shasum is required%s\n' "$UI_BAD" "$ER_RED" "$ER_RESET" >&2
    return 1
  fi
}

validate_candidate() {
  local file="$1"
  local first=""
  if [[ ! -s "$file" ]]; then
    printf '%s %sinstall: downloaded binary is empty%s\n' "$UI_BAD" "$ER_RED" "$ER_RESET" >&2
    return 1
  fi
  first=$(head -n 1 "$file")
  if [[ "$first" != "#!/usr/bin/env bash" ]]; then
    printf '%s %sinstall: downloaded binary has unexpected shebang%s\n' "$UI_BAD" "$ER_RED" "$ER_RESET" >&2
    return 1
  fi
  if ! bash -n "$file"; then
    printf '%s %sinstall: downloaded binary failed syntax check%s\n' "$UI_BAD" "$ER_RED" "$ER_RESET" >&2
    return 1
  fi
  return 0
}

inline_raw_rules() {
  local file="$1"
  local ref="$2"
  local rules_url
  if ! grep -qF -- '# __A2A_EMBEDDED_RULES_START__' "$file"; then
    return 0
  fi
  rules_url="${A2A_RAW_URL}/${A2A_REPO}/${ref}/prompts/RULES.md"
  if ! RULES_TMP=$(mktemp "${INSTALL_DIR%/}/.a2a-rules.XXXXXX"); then
    printf '%s %sinstall: failed to create rules temp file%s\n' "$UI_BAD" "$ER_RED" "$ER_RESET" >&2
    return 1
  fi
  if ! curl -fsSL "$rules_url" -o "$RULES_TMP"; then
    printf '%s %sinstall: failed to download prompts/RULES.md from %s%s\n' "$UI_BAD" "$ER_RED" "$ref" "$ER_RESET" >&2
    return 1
  fi
  if [[ ! -s "$RULES_TMP" ]]; then
    printf '%s %sinstall: downloaded prompts/RULES.md is empty%s\n' "$UI_BAD" "$ER_RED" "$ER_RESET" >&2
    return 1
  fi
  if ! EMBED_TMP=$(mktemp "${INSTALL_DIR%/}/.a2a-embed.XXXXXX"); then
    printf '%s %sinstall: failed to create embed temp file%s\n' "$UI_BAD" "$ER_RED" "$ER_RESET" >&2
    return 1
  fi
  if ! A2A_RULES_FILE="$RULES_TMP" awk '
    BEGIN {
      rules_file = ENVIRON["A2A_RULES_FILE"]
      start_seen = 0
      end_seen = 0
      in_region = 0
      bad = 0
    }
    $0 == "# __A2A_EMBEDDED_RULES_START__" {
      if (start_seen) {
        print "install: duplicate embedded rules start marker" > "/dev/stderr"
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
        print "install: embedded rules end marker without start marker" > "/dev/stderr"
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
        print "install: embedded rules markers not found" > "/dev/stderr"
        exit 2
      }
    }
  ' "$file" > "$EMBED_TMP"; then
    printf '%s %sinstall: failed to inline prompts/RULES.md%s\n' "$UI_BAD" "$ER_RED" "$ER_RESET" >&2
    return 1
  fi
  if ! mv -f -- "$EMBED_TMP" "$file"; then
    printf '%s %sinstall: failed to update downloaded binary%s\n' "$UI_BAD" "$ER_RED" "$ER_RESET" >&2
    return 1
  fi
  EMBED_TMP=""
  rm -f -- "$RULES_TMP" || true
  RULES_TMP=""
  return 0
}

download_verified_asset() {
  local tag="$1"
  local sums="$2"
  local expected actual
  expected=$(extract_sha256 "$sums" "a2a")
  if [[ -z "$expected" ]]; then
    printf '%s %sinstall: SHA256SUMS has no entry for a2a%s\n' "$UI_BAD" "$ER_RED" "$ER_RESET" >&2
    return 1
  fi
  if ! curl -fsSL "${A2A_RELEASE_URL}/${A2A_REPO}/releases/download/${tag}/a2a" -o "$TMP_FILE"; then
    printf '%s %sinstall: failed to download release asset for %s%s\n' "$UI_BAD" "$ER_RED" "$tag" "$ER_RESET" >&2
    return 1
  fi
  if ! actual=$(sha256_file "$TMP_FILE"); then
    return 1
  fi
  if [[ "${actual,,}" != "${expected,,}" ]]; then
    printf '%s %sinstall: checksum mismatch for a2a%s\n' "$UI_BAD" "$ER_RED" "$ER_RESET" >&2
    return 1
  fi
  return 0
}

path_has_dir() {
  local dir="$1"
  local entry
  local -a entries=()
  IFS=':' read -r -a entries <<< "${PATH:-}"
  for entry in "${entries[@]}"; do
    [[ -n "$entry" ]] || continue
    if [[ "$entry" == "$dir" || "${entry%/}" == "${dir%/}" ]]; then
      return 0
    fi
  done
  return 1
}

install_a2a() {
  if ! command -v curl >/dev/null 2>&1; then
    printf '%s %sinstall: curl is required%s\n' "$UI_BAD" "$ER_RED" "$ER_RESET" >&2
    return 1
  fi

  mkdir -p -- "$INSTALL_DIR"
  TMP_FILE=$(mktemp "${INSTALL_DIR%/}/.a2a-install.XXXXXX")

  local tag=""
  local sums=""
  if (( REF_SET == 1 )); then
    if sums=$(curl -fsSL "${A2A_RELEASE_URL}/${A2A_REPO}/releases/download/${REF}/SHA256SUMS" 2>/dev/null); then
      if ! download_verified_asset "$REF" "$sums"; then
        return 1
      fi
    else
      if ! curl -fsSL "${A2A_RAW_URL}/${A2A_REPO}/${REF}/bin/a2a" -o "$TMP_FILE"; then
        printf '%s %sinstall: failed to download bin/a2a from %s%s\n' "$UI_BAD" "$ER_RED" "$REF" "$ER_RESET" >&2
        return 1
      fi
      if ! inline_raw_rules "$TMP_FILE" "$REF"; then
        return 1
      fi
    fi
  elif tag=$(latest_release_tag); then
    if ! sums=$(curl -fsSL "${A2A_RELEASE_URL}/${A2A_REPO}/releases/download/${tag}/SHA256SUMS" 2>/dev/null); then
      printf '%s %sinstall: SHA256SUMS not available for %s%s\n' "$UI_BAD" "$ER_RED" "$tag" "$ER_RESET" >&2
      return 1
    fi
    if ! download_verified_asset "$tag" "$sums"; then
      return 1
    fi
  else
    if ! curl -fsSL "${A2A_RAW_URL}/${A2A_REPO}/main/bin/a2a" -o "$TMP_FILE"; then
      printf '%s %sinstall: failed to download bin/a2a from main%s\n' "$UI_BAD" "$ER_RED" "$ER_RESET" >&2
      return 1
    fi
    if ! inline_raw_rules "$TMP_FILE" "main"; then
      return 1
    fi
  fi

  if ! validate_candidate "$TMP_FILE"; then
    return 1
  fi
  if ! chmod 0755 "$TMP_FILE"; then
    printf '%s %sinstall: failed to chmod temp file%s\n' "$UI_BAD" "$ER_RED" "$ER_RESET" >&2
    return 1
  fi

  local target="${INSTALL_DIR%/}/a2a"
  if ! mv -f -- "$TMP_FILE" "$target"; then
    printf '%s %sinstall: failed to install %s%s\n' "$UI_BAD" "$ER_RED" "$target" "$ER_RESET" >&2
    return 1
  fi
  TMP_FILE=""
  printf '%s %sinstall: installed a2a to %s%s\n' "$UI_PKG" "$UI_GREEN" "$target" "$UI_RESET"

  if ! path_has_dir "$INSTALL_DIR"; then
    printf '%s %s%s is not in your PATH. Add this line to your ~/.bashrc or ~/.zshrc:%s\n' "$UI_WARN" "$ER_YELLOW" "$INSTALL_DIR" "$ER_RESET" >&2
    printf "export PATH=\"%s:\$PATH\"\n" "$INSTALL_DIR"
  fi
  return 0
}

pre_scan_plain() {
  local arg
  for arg in "$@"; do
    if [[ "$arg" == "--" ]]; then
      break
    fi
    if [[ "$arg" == "--plain" ]]; then
      A2A_PLAIN=1
      break
    fi
  done
}

main() {
  pre_scan_plain "$@"
  setup_ui
  parse_args "$@"

  if (( REF_SET == 1 )) && [[ -z "$REF" ]]; then
    printf '%s %sinstall: --ref requires a non-empty value%s\n' "$UI_BAD" "$ER_RED" "$ER_RESET" >&2
    exit 2
  fi

  if [[ -z "$INSTALL_DIR" ]]; then
    printf '%s %sinstall: install directory cannot be empty%s\n' "$UI_BAD" "$ER_RED" "$ER_RESET" >&2
    exit 2
  fi
  if [[ "$INSTALL_DIR" != "/" ]]; then
    INSTALL_DIR="${INSTALL_DIR%/}"
  fi

  local target="${INSTALL_DIR%/}/a2a"
  if (( UNINSTALL == 1 )); then
    if [[ -e "$target" || -L "$target" ]]; then
      if ! rm -f -- "$target"; then
        printf '%s %sinstall: failed to remove %s%s\n' "$UI_BAD" "$ER_RED" "$target" "$ER_RESET" >&2
        exit 1
      fi
      printf '%s %sinstall: removed %s%s\n' "$UI_PKG" "$UI_GREEN" "$target" "$UI_RESET"
    else
      printf '%s %sinstall: a2a is not installed at %s%s\n' "$UI_INFO" "$UI_YELLOW" "$target" "$UI_RESET"
    fi
    exit 0
  fi

  install_a2a
}

main "$@"
