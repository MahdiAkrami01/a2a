#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
set -euo pipefail

export A2A_NO_CLIP=1
export A2A_NO_UPDATE_CHECK=1
unset A2A_SIZE A2A_PLAIN A2A_PART_LIMIT || true
export GIT_AUTHOR_NAME="${GIT_AUTHOR_NAME:-A2A Test}"
export GIT_AUTHOR_EMAIL="${GIT_AUTHOR_EMAIL:-a2a@example.invalid}"
export GIT_COMMITTER_NAME="${GIT_COMMITTER_NAME:-A2A Test}"
export GIT_COMMITTER_EMAIL="${GIT_COMMITTER_EMAIL:-a2a@example.invalid}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
A2A_BIN="$REPO_ROOT/bin/a2a"
INSTALL_SH="$REPO_ROOT/install.sh"
VERSION_FILE="$REPO_ROOT/VERSION"
CURRENT_VERSION="$(tr -d '[:space:]' < "$VERSION_FILE")"

WORK="$(mktemp -d "${TMPDIR:-/tmp}/a2a-tests.XXXXXX")"
export HOME="$WORK/home"
mkdir -p "$HOME"

MOCK_SERVER_PID=""

cleanup_mock() {
  if [[ -n "${MOCK_SERVER_PID:-}" ]]; then
    kill "$MOCK_SERVER_PID" 2>/dev/null || true
    wait "$MOCK_SERVER_PID" 2>/dev/null || true
    MOCK_SERVER_PID=""
  fi
}

cleanup() {
  local rc
  local pid
  rc=$?
  if [[ -f "$WORK/server.pids" ]]; then
    while IFS= read -r pid; do
      [[ -n "$pid" ]] || continue
      kill "$pid" 2>/dev/null || true
      wait "$pid" 2>/dev/null || true
    done < "$WORK/server.pids"
  fi
  rm -rf "$WORK"
  exit "$rc"
}
trap cleanup EXIT

die() {
  printf '  ASSERT FAILED: %s\n' "$*" >&2
  exit 1
}

assert_eq() {
  local actual="$1"
  local expected="$2"
  local label="${3:-value}"
  [[ "$actual" == "$expected" ]] || die "$label: expected [$expected], got [$actual]"
}

assert_contains() {
  local file="$1"
  local needle="$2"
  grep -qF -- "$needle" "$file" || die "expected $file to contain: $needle"
}

assert_not_contains() {
  local file="$1"
  local needle="$2"
  if grep -qF -- "$needle" "$file"; then
    die "expected $file to NOT contain: $needle"
  fi
}

assert_line_present() {
  local file="$1"
  local line="$2"
  grep -qxF -- "$line" "$file" || die "expected line in $file: $line"
}

assert_line_absent() {
  local file="$1"
  local line="$2"
  if grep -qxF -- "$line" "$file"; then
    die "expected line absent from $file: $line"
  fi
}

pick_port() {
  python3 -c 'import socket; s = socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1]); s.close()'
}

write_release_binary() {
  local dest="$1"
  local version="$2"
  local built="${dest}.built.tmp"
  rm -f -- "$built"
  "$REPO_ROOT/scripts/build.sh" --out "$built" > /dev/null
  sed \
    -e "s/^A2A_VERSION=\"[^\"]*\"$/A2A_VERSION=\"${version}\"/" \
    -e 's/^A2A_COMMIT="[^"]*"$/A2A_COMMIT="deadbee"/' \
    -e 's/^A2A_BUILD_DATE="[^"]*"$/A2A_BUILD_DATE="2026-01-02"/' \
    "$built" > "$dest"
  rm -f -- "$built"
  chmod 0755 "$dest"
  grep -qxF "A2A_VERSION=\"${version}\"" "$dest" || die "failed to set version in $dest"
  grep -qxF 'A2A_COMMIT="deadbee"' "$dest" || die "failed to stamp commit in $dest"
  grep -qxF 'A2A_BUILD_DATE="2026-01-02"' "$dest" || die "failed to stamp build date in $dest"
}

test_01_version_and_check() {
  local d v1 v2 v3 vcolor esc re tmpd unstamped
  d=$(mktemp -d "$WORK/t01.XXXXXX")
  v1=$("$A2A_BIN" version)
  v2=$("$A2A_BIN" --version)
  v3=$("$A2A_BIN" -v)
  assert_eq "$v1" "$v2" "version vs --version"
  assert_eq "$v1" "$v3" "version vs -v"
  re="^a2a ${CURRENT_VERSION} \\([0-9a-f]+(-dirty)?, [0-9]{4}-[0-9]{2}-[0-9]{2}\\)\$"
  if [[ ! "$v1" =~ $re ]]; then
    die "version output does not match metadata pattern: $v1"
  fi
  esc=$'\033'
  if [[ "$v1" == *"$esc"* ]]; then
    die "version output contains ANSI escapes"
  fi
  vcolor=$(A2A_COLOR=always "$A2A_BIN" --version)
  assert_eq "$vcolor" "$v1" "A2A_COLOR=always --version"
  if [[ "$vcolor" == *"$esc"* ]]; then
    die "A2A_COLOR=always --version emitted ANSI escapes"
  fi

  tmpd="$d/unstamped"
  mkdir -p "$tmpd"
  cp "$A2A_BIN" "$tmpd/a2a"
  chmod 0755 "$tmpd/a2a"
  unstamped=$( cd "$tmpd" && "$tmpd/a2a" --version )
  assert_eq "$unstamped" "a2a ${CURRENT_VERSION} (dev)" "unstamped version"

  "$A2A_BIN" check > "$d/check.out" 2>&1
  assert_contains "$d/check.out" "a2a check"
  assert_contains "$d/check.out" "MAX_SIZE: 250KB (256000 bytes, source: default)"
}

test_02_start_auto_init_and_init_idempotent() {
  local d p bundle gi_before state_before config_before count bundle0
  d=$(mktemp -d "$WORK/t02.XXXXXX")
  p="$d/project"
  mkdir -p "$p"
  cd "$p" || exit 1

  "$A2A_BIN" start > "$d/start.out" 2>&1

  [[ -d .git ]] || die "start did not initialize git"
  [[ -f .gitignore ]] || die "start did not create .gitignore"
  assert_line_present .gitignore ".a2a/out/"
  [[ -f .a2a/STATE.md ]] || die "start did not create .a2a/STATE.md"
  [[ -f .a2a/config ]] || die "start did not create .a2a/config"
  [[ ! -e .a2a/RULES.md ]] || die "start should not create .a2a/RULES.md"
  [[ ! -e AGENTS.md ]] || die "start should not create AGENTS.md"
  assert_contains .a2a/STATE.md "a2a checkpoint"
  bundle=".a2a/out/bundle_1.txt"
  [[ -f "$bundle" ]] || die "start did not write $bundle"
  assert_contains "$bundle" "===== FILE: .a2a/STATE.md ====="
  assert_not_contains "$bundle" "===== FILE: .a2a/RULES.md ====="
  assert_not_contains "$bundle" "===== FILE: AGENTS.md ====="

  bundle0=".a2a/out/bundle_0.txt"
  [[ -f "$bundle0" ]] || die "start did not write $bundle0"
  assert_contains "$bundle0" "Zero-Ops Leader session"
  assert_contains "$bundle0" "Repo: project"
  assert_contains "$bundle0" "Bundle: .a2a/out/bundle_1.txt (1 part(s))"
  assert_contains "$bundle0" "=== LIVE GIT STATE ==="
  assert_contains "$bundle0" "Working Tree:"
  assert_contains "$bundle0" "HEAD: (unborn - no commits yet)"
  assert_contains "$bundle0" "Tags at HEAD: none"
  assert_contains "$bundle0" "Latest Tag: none"
  assert_contains "$bundle0" "STATE.md: present (unborn repo)"
  assert_contains "$bundle0" "Recent Commits (last 5):"
  assert_contains "$bundle0" "- (no commits yet)"
  assert_contains "$bundle0" "Roles:"
  assert_contains "$bundle0" "@A2A packet schema:"
  assert_contains "$bundle0" "Global a2a rules (global a2a rules live in this file; AGENTS.md (if present) adds project specifics):"

  # Global a2a standards are delivered via bundle_0, not project rule files.
  assert_contains "$bundle0" "Zero-Ops"
  assert_contains "$bundle0" "manual git, gh, or file edits"
  assert_contains "$bundle0" "Gitmoji Conventional Commits"
  assert_contains "$bundle0" "Signing protection"
  assert_contains "$bundle0" "SemVer 0.x discipline"
  assert_contains "$bundle0" "0.1.0"
  assert_contains "$bundle0" "not production-ready"
  assert_contains "$bundle0" "GitHub metadata, UX & Docs"
  assert_contains "$bundle0" "Leader authors all human-facing docs"
  assert_contains "$bundle0" "README.md, guides, CONTRIBUTING.md, SECURITY.md"
  assert_contains "$bundle0" "verbatim without paraphrasing"
  assert_contains "$bundle0" "strictly consumer-focused"
  assert_contains "$bundle0" "NEVER include internal PO-Leader discussions"
  assert_contains "$bundle0" "centered hero header"
  assert_contains "$bundle0" "standard repository badges (CI, Release, License, runtime)"
  assert_contains "$bundle0" "dedicated, never-merged top-level sections"
  assert_contains "$bundle0" "NEVER merge unrelated sections"
  assert_contains "$bundle0" "Adaptive per-project judgment"
  assert_contains "$bundle0" "zero filler or flag dumps"
  assert_contains "$bundle0" "emojis sparingly as signposts"
  assert_contains "$bundle0" "Fluent Persian docs"
  assert_contains "$bundle0" "Clean BiDi / RTL readability"
  assert_contains "$bundle0" "gh repo edit"
  assert_contains "$bundle0" "autonomously judge timing and order commits"
  assert_contains "$bundle0" "remote git push, and 0.x tags/GitHub releases"
  assert_contains "$bundle0" "promoting to stable 1.0"
  assert_contains "$bundle0" "ambiguous product trade-offs"
  assert_contains "$bundle0" "signal-only"
  assert_contains "$bundle0" "AGENTS.md (if present)"
  assert_contains "$bundle0" "global a2a rules live in this file"
  assert_contains "$bundle0" "Session start judgment"
  assert_contains "$bundle0" "Source-of-truth precedence"
  assert_not_contains "$bundle0" ".a2a/RULES.md"
  assert_not_contains "$bundle0" "NEVER order a commit"
  assert_not_contains "$bundle0" "Ask the human Product Owner for approval"
  assert_not_contains "$bundle0" "high-impact gates"

  # Concise clipboard/stdout prompt without inline rules dump.
  assert_contains "$d/start.out" "Zero-Ops Leader session (Repo: project)."
  assert_contains "$d/start.out" ".a2a/out/bundle_0.txt"
  assert_contains "$d/start.out" "Read .a2a/out/bundle_0.txt FIRST"
  assert_contains "$d/start.out" "strictly follow every rule, role, and @A2A schema defined in it"
  assert_contains "$d/start.out" "supersede .a2a/STATE.md if stale"
  assert_contains "$d/start.out" "wrote .a2a/out/bundle_0.txt (rules & git state)"
  assert_not_contains "$d/start.out" "Gitmoji Conventional Commits"
  assert_not_contains "$d/start.out" "Signing protection"
  assert_not_contains "$d/start.out" "NEVER include internal PO-Leader discussions"
  assert_not_contains "$d/start.out" ".a2a/RULES.md"

  "$A2A_BIN" checkpoint > "$d/cp.out" 2>&1
  assert_contains "$d/cp.out" "Zero-Ops"
  assert_contains "$d/cp.out" "The Leader autonomously judges timing and orders commits"
  assert_contains "$d/cp.out" "remote git push, and 0.x tags/GitHub releases"
  assert_contains "$d/cp.out" "promoting to stable 1.0"
  assert_contains "$d/cp.out" "ambiguous product trade-offs"
  assert_contains "$d/cp.out" "signal-only"
  assert_not_contains "$d/cp.out" ".a2a/RULES.md"
  assert_not_contains "$d/cp.out" "The Agent also autonomously orders"
  assert_not_contains "$d/cp.out" "high-impact gates"

  printf 'REVIEW_MARKER\n' > review.txt
  "$A2A_BIN" review > "$d/r.out" 2>&1
  assert_contains "$d/r.out" "AGENTS.md (if present)"
  assert_contains "$d/r.out" "autonomously judge timing and order commits"
  assert_contains "$d/r.out" "remote git push, and 0.x tags/GitHub releases"
  assert_contains "$d/r.out" "promoting to stable 1.0"
  assert_contains "$d/r.out" "signal-only"
  assert_not_contains "$d/r.out" ".a2a/RULES.md"
  assert_not_contains "$d/r.out" "Ask the human Product Owner for approval"
  assert_not_contains "$d/r.out" "high-impact gates"
  rm -f review.txt

  printf '\n- custom edit\n' >> .a2a/STATE.md
  printf 'my-extra-line\n' >> .gitignore
  gi_before=$(cat .gitignore)
  state_before=$(cat .a2a/STATE.md)
  config_before=$(cat .a2a/config)

  "$A2A_BIN" init > "$d/init1.out" 2>&1
  "$A2A_BIN" init > "$d/init2.out" 2>&1

  assert_eq "$(cat .gitignore)" "$gi_before" ".gitignore after re-init"
  assert_eq "$(cat .a2a/STATE.md)" "$state_before" "STATE.md after re-init"
  assert_eq "$(cat .a2a/config)" "$config_before" "config after re-init"
  [[ ! -e .a2a/RULES.md ]] || die "init created .a2a/RULES.md"
  [[ ! -e AGENTS.md ]] || die "init created AGENTS.md"
  count=$(grep -cxF -- ".a2a/out/" .gitignore)
  assert_eq "$count" "1" "duplicate .a2a/out/ lines"
  assert_line_present .gitignore "my-extra-line"
  assert_contains .a2a/STATE.md "custom edit"
}

test_03_stack_detection() {
  local d p
  d=$(mktemp -d "$WORK/t03.XXXXXX")

  p="$d/rust"
  mkdir -p "$p"
  printf '[package]\nname = "demo"\nversion = "0.1.0"\n' > "$p/Cargo.toml"
  ( cd "$p" || exit 1; "$A2A_BIN" init > "$d/rust.out" 2>&1 )
  assert_contains "$p/.a2a/STATE.md" "- Stack: rust"
  assert_contains "$d/rust.out" "stack=rust"

  p="$d/wordpress"
  mkdir -p "$p"
  printf '<?php\n/* Plugin Name: Demo Plugin */\n' > "$p/demo.php"
  ( cd "$p" || exit 1; "$A2A_BIN" init > "$d/wp.out" 2>&1 )
  assert_contains "$p/.a2a/STATE.md" "- Stack: wordpress"
  assert_contains "$d/wp.out" "stack=wordpress"

  p="$d/php"
  mkdir -p "$p"
  printf '{}\n' > "$p/composer.json"
  ( cd "$p" || exit 1; "$A2A_BIN" init > "$d/php.out" 2>&1 )
  assert_contains "$p/.a2a/STATE.md" "- Stack: php"
  assert_contains "$d/php.out" "stack=php"
}

test_04_start_exclusions_and_order() {
  local d p bundle manifest first second
  d=$(mktemp -d "$WORK/t04a.XXXXXX")
  p="$d/project"
  mkdir -p "$p/src" "$p/web" "$p/vendor/lib"
  cd "$p" || exit 1

  printf 'APP_SOURCE_CONTENT\n' > src/app.txt
  printf 'EXAMPLE_ENV_VALUE\n' > .env.example
  printf 'SECRET_ENV_VALUE\n' > .env
  printf 'PACKAGE_LOCK_SECRET\n' > web/package-lock.json
  printf 'CARGO_LOCK_SECRET\n' > Cargo.lock
  printf 'VENDOR_SECRET\n' > vendor/lib/code.php
  printf 'PNG_BINARY_SECRET\n' > logo.png
  printf 'BINARY_SECRET\n' > data.bin
  printf 'RAW\0BINARY_NUL_SECRET\n' > raw.dat
  printf 'AGENTS_PROJECT_RULES\n' > AGENTS.md
  mkdir -p .a2a
  printf 'LEGACY_RULES_SECRET\n' > .a2a/RULES.md

  "$A2A_BIN" init > "$d/init.out" 2>&1
  mkdir -p .a2a/out
  printf 'A2A_OUT_SECRET\n' > .a2a/out/leak.txt
  git add -f .a2a/out/leak.txt

  "$A2A_BIN" start > "$d/start.out" 2>&1

  bundle=".a2a/out/bundle_1.txt"
  [[ -f "$bundle" ]] || die "bundle not created"
  manifest="$d/manifest.txt"
  awk '
    /^===== MANIFEST =====$/ { in_manifest = 1; next }
    /^====================$/ { in_manifest = 0; next }
    in_manifest { print }
  ' "$bundle" > "$manifest"

  first=$(sed -n '1p' "$manifest")
  second=$(sed -n '2p' "$manifest")
  assert_eq "$first" ".a2a/STATE.md" "first manifest entry"
  assert_eq "$second" "AGENTS.md" "second manifest entry"

  assert_contains "$bundle" "APP_SOURCE_CONTENT"
  assert_contains "$bundle" "AGENTS_PROJECT_RULES"
  assert_contains "$bundle" "===== FILE: AGENTS.md ====="
  assert_not_contains "$bundle" "===== FILE: .a2a/RULES.md ====="
  assert_not_contains "$bundle" "LEGACY_RULES_SECRET"
  assert_line_absent "$manifest" ".a2a/RULES.md"
  assert_contains "$bundle" "EXAMPLE_ENV_VALUE"
  assert_line_present "$manifest" "src/app.txt"
  assert_line_present "$manifest" ".env.example"
  assert_line_absent "$manifest" "web/package-lock.json"
  assert_line_absent "$manifest" "Cargo.lock"
  assert_line_absent "$manifest" ".env"
  assert_line_absent "$manifest" "vendor/lib/code.php"
  assert_line_absent "$manifest" "logo.png"
  assert_line_absent "$manifest" "data.bin"
  assert_line_absent "$manifest" "raw.dat"
  assert_line_absent "$manifest" ".a2a/out/leak.txt"
  assert_line_absent "$manifest" ".a2a/config"

  assert_not_contains "$bundle" "SECRET_ENV_VALUE"
  assert_not_contains "$bundle" "PACKAGE_LOCK_SECRET"
  assert_not_contains "$bundle" "CARGO_LOCK_SECRET"
  assert_not_contains "$bundle" "VENDOR_SECRET"
  assert_not_contains "$bundle" "PNG_BINARY_SECRET"
  assert_not_contains "$bundle" "BINARY_SECRET"
  assert_not_contains "$bundle" "BINARY_NUL_SECRET"
  assert_not_contains "$bundle" "A2A_OUT_SECRET"
}

test_04_start_part_splitting() {
  local d p i j part size count f
  d=$(mktemp -d "$WORK/t04b.XXXXXX")
  p="$d/project"
  mkdir -p "$p/src"
  cd "$p" || exit 1

  for i in 1 2 3 4; do
    {
      for (( j = 1; j <= 20; j++ )); do
        printf 'file%s-line%03d padding-padding-padding\n' "$i" "$j"
      done
    } > "src/file${i}.txt"
  done

  A2A_SIZE=500 "$A2A_BIN" start > "$d/start.out" 2>&1
  [[ -f .a2a/out/bundle_0.txt ]] || die "start did not create .a2a/out/bundle_0.txt"

  local -a parts=()
  while IFS= read -r f; do
    [[ -n "$f" ]] || continue
    parts+=("$f")
  done < <(find .a2a/out -maxdepth 1 -name 'bundle_*.txt' ! -name 'bundle_0.txt' -print | sort)

  count=${#parts[@]}
  (( count >= 2 )) || die "expected multiple bundle parts, got $count"
  for part in "${parts[@]}"; do
    size=$(wc -c < "$part" | tr -d ' ')
    (( size <= 500 )) || die "bundle part $part exceeds 500 bytes: $size"
  done
}

test_05_review() {
  local d p
  d=$(mktemp -d "$WORK/t05.XXXXXX")
  p="$d/project"
  mkdir -p "$p"
  cd "$p" || exit 1

  "$A2A_BIN" init > "$d/init.out" 2>&1
  printf 'ORIGINAL_TRACKED_CONTENT\n' > tracked.txt
  git add -A
  git commit -q -m "initial commit"

  printf 'MODIFIED_TRACKED_CONTENT\n' >> tracked.txt
  printf 'NEW_UNTRACKED_CONTENT\n' > new.txt
  mkdir -p web
  printf 'REVIEW_LOCKFILE_SECRET\n' > web/package-lock.json
  printf 'REVIEW_CARGO_LOCK_SECRET\n' > Cargo.lock

  "$A2A_BIN" review > "$d/review_dirty.out" 2>&1

  [[ -f .a2a/out/review.txt ]] || die "review.txt missing"
  [[ -f .a2a/out/review_stat.txt ]] || die "review_stat.txt missing for dirty tree"
  assert_contains .a2a/out/review.txt "MODIFIED_TRACKED_CONTENT"
  assert_contains .a2a/out/review.txt "===== UNTRACKED FILE: new.txt ====="
  assert_contains .a2a/out/review.txt "NEW_UNTRACKED_CONTENT"
  assert_not_contains .a2a/out/review.txt "REVIEW_LOCKFILE_SECRET"
  assert_not_contains .a2a/out/review.txt "REVIEW_CARGO_LOCK_SECRET"

  rm -f new.txt Cargo.lock web/package-lock.json
  rmdir web
  git add -A
  git commit -q -m "modify tracked"
  mkdir -p .a2a/out
  printf 'stale\n' > .a2a/out/review_stat.txt

  "$A2A_BIN" review > "$d/review_clean.out" 2>&1

  assert_contains .a2a/out/review.txt "=== CLEAN TREE: LAST COMMIT & TAGS ==="
  [[ ! -e .a2a/out/review_stat.txt ]] || die "stale review_stat.txt was not removed"
  assert_contains "$d/review_clean.out" "clean tree"
}

test_06_start_incremental() {
  local d p rc before_last after_last base_commit short_base count part size
  local q
  d=$(mktemp -d "$WORK/t06.XXXXXX")
  p="$d/project"
  mkdir -p "$p/src" "$p/docs"
  cd "$p" || exit 1

  "$A2A_BIN" init -y > "$d/init.out" 2>&1
  printf 'BASE_UNCHANGED\n' > src/keep.txt
  printf 'BASE_CHANGED\n' > src/change.txt
  printf 'DOC_BASE\n' > docs/readme.md
  git add -A
  git commit -q -m "base"

  rc=0
  "$A2A_BIN" start --changed < /dev/null > "$d/changed_missing.out" 2>&1 || rc=$?
  assert_eq "$rc" "1" "start --changed missing baseline exit"
  assert_contains "$d/changed_missing.out" ".git/a2a.last"
  assert_contains "$d/changed_missing.out" "--since"

  rc=0
  "$A2A_BIN" start --changed --since HEAD < /dev/null > "$d/both.out" 2>&1 || rc=$?
  assert_eq "$rc" "2" "start --changed --since exit"

  rc=0
  "$A2A_BIN" start --since does-not-exist < /dev/null > "$d/badref.out" 2>&1 || rc=$?
  assert_eq "$rc" "1" "start --since invalid ref exit"

  "$A2A_BIN" start < /dev/null > "$d/start_base.out" 2>&1
  [[ -f .git/a2a.last ]] || die ".git/a2a.last not created by start"
  before_last=$(cat .git/a2a.last)

  printf 'CHANGED_CONTENT_NEW\n' >> src/change.txt
  printf 'NEW_FILE_CONTENT\n' > src/new.txt
  printf 'UNTRACKED_DOC\n' > docs/new.md
  printf 'LOCK_SECRET\n' > package-lock.json
  mkdir -p .a2a/out
  printf 'stale\n' > .a2a/out/bundle_99.txt

  "$A2A_BIN" s --changed < /dev/null > "$d/changed.out" 2>&1
  [[ ! -e .a2a/out/bundle_99.txt ]] || die "stale bundle_99.txt was not removed"
  [[ -f .a2a/out/bundle_0.txt ]] || die "incremental bundle_0.txt not created"
  [[ -f .a2a/out/bundle_1.txt ]] || die "incremental bundle_1.txt not created"
  assert_contains .a2a/out/bundle_1.txt "CHANGED_CONTENT_NEW"
  assert_contains .a2a/out/bundle_1.txt "NEW_FILE_CONTENT"
  assert_contains .a2a/out/bundle_1.txt "UNTRACKED_DOC"
  assert_not_contains .a2a/out/bundle_1.txt "LOCK_SECRET"
  assert_not_contains .a2a/out/bundle_1.txt "BASE_UNCHANGED"
  assert_not_contains .a2a/out/bundle_1.txt "DOC_BASE"
  assert_contains .a2a/out/bundle_0.txt "=== LIVE GIT STATE ==="
  assert_contains .a2a/out/bundle_0.txt "Changed since:"
  assert_contains .a2a/out/bundle_0.txt "autonomously judge timing and order commits"
  assert_contains .a2a/out/bundle_0.txt "remote git push, and 0.x tags/GitHub releases"
  assert_contains .a2a/out/bundle_0.txt "major gates"
  assert_contains .a2a/out/bundle_0.txt "promoting to stable 1.0"
  assert_contains .a2a/out/bundle_0.txt "Leader authors all human-facing docs"
  assert_contains .a2a/out/bundle_0.txt "verbatim without paraphrasing"
  assert_contains .a2a/out/bundle_0.txt "NEVER include internal PO-Leader discussions"
  assert_contains .a2a/out/bundle_0.txt "centered hero header"
  assert_contains .a2a/out/bundle_0.txt "dedicated, never-merged top-level sections"
  assert_contains .a2a/out/bundle_0.txt "Adaptive per-project judgment"
  assert_contains .a2a/out/bundle_0.txt "Clean BiDi / RTL readability"
  assert_not_contains .a2a/out/bundle_0.txt "routine local commits"
  assert_contains "$d/changed.out" "changed since"
  assert_contains "$d/changed.out" "Zero-Ops Leader context sync"
  assert_contains "$d/changed.out" ".a2a/out/bundle_0.txt"
  assert_contains "$d/changed.out" "Read .a2a/out/bundle_0.txt FIRST"
  assert_not_contains "$d/changed.out" "routine local commits"
  assert_not_contains "$d/changed.out" "Leader authors all human-facing docs"
  after_last=$(cat .git/a2a.last)
  assert_eq "$after_last" "$before_last" "baseline after incremental start"

  "$A2A_BIN" start src < /dev/null > "$d/start_paths.out" 2>&1
  assert_eq "$(cat .git/a2a.last)" "$before_last" "baseline after path-scoped start"

  rm -f package-lock.json src/new.txt docs/new.md
  git add -A
  git commit -q -m "incremental changes"
  "$A2A_BIN" start < /dev/null > "$d/start_refresh.out" 2>&1
  rc=0
  "$A2A_BIN" start --changed < /dev/null > "$d/empty.out" 2>&1 || rc=$?
  assert_eq "$rc" "0" "start --changed with no changes exit"
  assert_contains "$d/empty.out" "no changed files"
  [[ ! -e .a2a/out/bundle_1.txt ]] || die "stale bundle not cleared on empty incremental run"
  [[ ! -e .a2a/out/bundle_0.txt ]] || die "stale bundle_0 not cleared on empty incremental run"

  q="$d/project2"
  mkdir -p "$q/src" "$q/other"
  cd "$q" || exit 1
  "$A2A_BIN" init -y > "$d/init2.out" 2>&1
  printf 'ORIGINAL\n' > src/base.txt
  git add -A
  git commit -q -m "base"
  base_commit=$(git rev-parse HEAD)
  short_base=$(git rev-parse --short "$base_commit")
  printf 'TRACKED_DIFF\n' >> src/base.txt
  local i j
  for i in 1 2 3 4; do
    {
      for (( j = 1; j <= 15; j++ )); do
        printf 'since-file%s-line%03d padding-padding-padding\n' "$i" "$j"
      done
    } > "src/since${i}.txt"
  done
  printf 'OUTSIDE_SCOPE\n' > other/out.txt
  git add -A
  git commit -q -m "changes"
  "$A2A_BIN" start < /dev/null > "$d/start2.out" 2>&1
  before_last=$(cat .git/a2a.last)
  mkdir -p .a2a/out
  printf 'stale\n' > .a2a/out/bundle_99.txt

  "$A2A_BIN" start "--since=$base_commit" -s 1K src < /dev/null > "$d/since.out" 2>&1
  [[ ! -e .a2a/out/bundle_99.txt ]] || die "stale bundle not removed by --since"
  [[ -f .a2a/out/bundle_1.txt ]] || die "--since bundle_1.txt not created"
  cat .a2a/out/bundle_*.txt > "$d/since_all.txt"
  assert_contains "$d/since_all.txt" "TRACKED_DIFF"
  assert_contains "$d/since_all.txt" "since-file1"
  assert_contains "$d/since_all.txt" "since-file4"
  assert_not_contains "$d/since_all.txt" "OUTSIDE_SCOPE"
  assert_contains "$d/since.out" "changed since"
  assert_contains "$d/since.out" "$short_base"
  assert_contains "$d/since.out" ".a2a/out/bundle_0.txt"
  assert_contains .a2a/out/bundle_0.txt "=== LIVE GIT STATE ==="
  count=$(find .a2a/out -maxdepth 1 -name 'bundle_*.txt' ! -name 'bundle_0.txt' | wc -l | tr -d ' ')
  (( count >= 2 )) || die "--since -s 1K did not split bundles (got $count)"
  for part in .a2a/out/bundle_*.txt; do
    [[ -f "$part" ]] || continue
    if [[ "$part" == ".a2a/out/bundle_0.txt" ]]; then
      continue
    fi
    size=$(wc -c < "$part" | tr -d ' ')
    (( size <= 1024 )) || die "--since part $part exceeds 1024 bytes: $size"
  done
  assert_eq "$(cat .git/a2a.last)" "$before_last" "baseline after --since"
}

test_07_checkpoint_and_agent() {
  local d checkpoint_out cp_out agent_out combined term rc
  d=$(mktemp -d "$WORK/t07.XXXXXX")
  cd "$d" || exit 1

  checkpoint_out=$("$A2A_BIN" checkpoint)
  cp_out=$("$A2A_BIN" cp)
  assert_eq "$checkpoint_out" "$cp_out" "checkpoint vs cp alias"
  agent_out=$("$A2A_BIN" agent)
  combined="$checkpoint_out"$'\n'"$agent_out"

  for term in PRE_COMMIT GIT @REPORT STATE.md; do
    [[ "$combined" == *"$term"* ]] || die "missing protocol term in combined output: $term"
  done
  [[ "$checkpoint_out" == *"Zero-Ops"* ]] || die "checkpoint missing Zero-Ops"
  [[ "$checkpoint_out" == *"STATE.md"* ]] || die "checkpoint missing STATE.md"
  [[ "$checkpoint_out" == *"a2a checkpoint"* ]] || die "checkpoint missing checkpoint reference"
  [[ "$checkpoint_out" == *"a2a s"* ]] || die "checkpoint missing a2a s reference"
  [[ "$checkpoint_out" == *"rolling snapshot"* ]] || die "checkpoint missing rolling snapshot rule"
  [[ "$checkpoint_out" == *"NOT an append-only log"* ]] || die "checkpoint missing not-append-only rule"
  [[ "$checkpoint_out" == *"git log"* ]] || die "checkpoint missing git log history rule"
  [[ "$checkpoint_out" == *"last 3-5 recent changes"* ]] || die "checkpoint missing recent changes baseline rule"
  [[ "$checkpoint_out" == *"The Leader autonomously judges timing and orders commits"* ]] || die "checkpoint missing Leader commit/push/tag grant"
  [[ "$checkpoint_out" == *"remote git push, and 0.x tags/GitHub releases"* ]] || die "checkpoint missing push/tag/release autonomy"
  [[ "$checkpoint_out" == *"major gates (promoting to stable 1.0"* ]] || die "checkpoint missing PO gate list"
  [[ "$checkpoint_out" == *"ambiguous product trade-offs"* ]] || die "checkpoint missing PO trade-off gate"
  [[ "$checkpoint_out" != *"The Agent also autonomously orders"* ]] || die "checkpoint still grants Agent commit ordering"
  [[ "$checkpoint_out" != *"high-impact gates"* ]] || die "checkpoint still lists push/tags/releases as PO gates"

  [[ "$agent_out" == *"strict A2A Executor Agent"* ]] || die "agent missing Executor Agent role"
  [[ "$agent_out" == *"@REPORT"* ]] || die "agent missing @REPORT"
  [[ "$agent_out" != *"OpenChamber"* ]] || die "agent mentions OpenChamber"
  [[ "$agent_out" == *"--no-gpg-sign"* ]] || die "agent missing no-gpg-sign red line"
  [[ "$agent_out" == *"commit.gpgsign=false"* ]] || die "agent missing commit.gpgsign=false red line"
  [[ "$agent_out" == *"NEVER modify host git or gh configuration"* ]] || die "agent missing host git/gh config red line"
  [[ "$agent_out" == *"gh repository operations"* ]] || die "agent missing explicit gh operations rule"

  rc=0
  "$A2A_BIN" leader > "$d/leader.out" 2>&1 || rc=$?
  assert_eq "$rc" "2" "removed leader command exit code"
  assert_contains "$d/leader.out" "unknown command"

  "$A2A_BIN" s < /dev/null > "$d/s_prompt.out" 2>&1
  [[ -f .a2a/out/bundle_0.txt ]] || die "s did not write .a2a/out/bundle_0.txt"
  assert_contains .a2a/out/bundle_0.txt "Zero-Ops Leader session"
  assert_contains .a2a/out/bundle_0.txt "=== LIVE GIT STATE ==="
  assert_contains .a2a/out/bundle_0.txt "manual git, gh, or file edits"
  assert_contains .a2a/out/bundle_0.txt "Gitmoji Conventional Commits"
  assert_contains .a2a/out/bundle_0.txt "0.1.0"
  assert_contains .a2a/out/bundle_0.txt "not production-ready"
  assert_contains .a2a/out/bundle_0.txt "topics"
  assert_contains .a2a/out/bundle_0.txt "GitHub metadata, UX & Docs"
  assert_contains .a2a/out/bundle_0.txt "Leader authors all human-facing docs"
  assert_contains .a2a/out/bundle_0.txt "verbatim without paraphrasing"
  assert_contains .a2a/out/bundle_0.txt "strictly consumer-focused"
  assert_contains .a2a/out/bundle_0.txt "NEVER include internal PO-Leader discussions"
  assert_contains .a2a/out/bundle_0.txt "centered hero header"
  assert_contains .a2a/out/bundle_0.txt "standard repository badges (CI, Release, License, runtime)"
  assert_contains .a2a/out/bundle_0.txt "dedicated, never-merged top-level sections"
  assert_contains .a2a/out/bundle_0.txt "NEVER merge unrelated sections"
  assert_contains .a2a/out/bundle_0.txt "Adaptive per-project judgment"
  assert_contains .a2a/out/bundle_0.txt "zero filler or flag dumps"
  assert_contains .a2a/out/bundle_0.txt "emojis sparingly as signposts"
  assert_contains .a2a/out/bundle_0.txt "Clean BiDi / RTL readability"
  assert_contains .a2a/out/bundle_0.txt "gh repo edit"
  assert_contains .a2a/out/bundle_0.txt "Signing protection"
  assert_contains .a2a/out/bundle_0.txt "autonomously judge timing and order commits"
  assert_contains .a2a/out/bundle_0.txt "remote git push, and 0.x tags/GitHub releases"
  assert_contains .a2a/out/bundle_0.txt "major gates"
  assert_contains .a2a/out/bundle_0.txt "promoting to stable 1.0"
  assert_contains .a2a/out/bundle_0.txt "ambiguous product trade-offs"
  assert_contains .a2a/out/bundle_0.txt "signal-only"
  assert_contains .a2a/out/bundle_0.txt "global a2a rules live in this file"
  assert_contains .a2a/out/bundle_0.txt "Session start judgment"
  assert_contains .a2a/out/bundle_0.txt "Source-of-truth precedence"
  assert_not_contains .a2a/out/bundle_0.txt ".a2a/RULES.md"
  assert_not_contains .a2a/out/bundle_0.txt "NEVER order a commit"
  assert_not_contains .a2a/out/bundle_0.txt "routine local commits"
  assert_not_contains .a2a/out/bundle_0.txt "high-impact gates"
  assert_contains "$d/s_prompt.out" "Zero-Ops Leader session (Repo:"
  assert_contains "$d/s_prompt.out" ".a2a/out/bundle_0.txt"
  assert_contains "$d/s_prompt.out" "Read .a2a/out/bundle_0.txt FIRST"
  assert_contains "$d/s_prompt.out" "strictly follow every rule, role, and @A2A schema defined in it"
  assert_not_contains "$d/s_prompt.out" "Gitmoji Conventional Commits"
  assert_not_contains "$d/s_prompt.out" "NEVER include internal PO-Leader discussions"
  assert_not_contains "$d/s_prompt.out" "high-impact gates"

  "$A2A_BIN" r > "$d/r_prompt.out" 2>&1
  assert_contains "$d/r_prompt.out" "autonomously judge timing and order commits"
  assert_contains "$d/r_prompt.out" "remote git push, and 0.x tags/GitHub releases"
  assert_contains "$d/r_prompt.out" "major gates"
  assert_contains "$d/r_prompt.out" "promoting to stable 1.0"
  assert_contains "$d/r_prompt.out" "signal-only"
  assert_not_contains "$d/r_prompt.out" "Ask the human Product Owner for approval"
  assert_not_contains "$d/r_prompt.out" "high-impact gates"

  rc=0
  "$A2A_BIN" reset > "$d/reset.out" 2>&1 || rc=$?
  assert_eq "$rc" "2" "removed reset command exit code"
}

test_08_install_and_update_e2e() {
  local d root rel base tmpbin upbin fail1 fail2 port esc
  local server_pid i rc hash before after leftovers ready
  d=$(mktemp -d "$WORK/t08.XXXXXX")
  root="$d/server"
  rel="$root/test/a2a/releases/download/v9.9.9"
  mkdir -p "$rel" "$root/repos/test/a2a/releases"
  mkdir -p "$root/raw/test/a2a/main/bin" "$root/raw/test/a2a/main/prompts"
  cp "$A2A_BIN" "$root/raw/test/a2a/main/bin/a2a"
  cp "$REPO_ROOT/prompts/RULES.md" "$root/raw/test/a2a/main/prompts/RULES.md"
  printf '{"tag_name":"v9.9.9"}\n' > "$root/repos/test/a2a/releases/latest"

  write_release_binary "$rel/a2a" "9.9.9"
  hash=$(sha256sum "$rel/a2a" | awk '{print $1}')
  printf '%s  a2a\n' "$hash" > "$rel/SHA256SUMS"

  port=$(pick_port)
  ( cd "$root" || exit 1
    exec python3 -m http.server "$port" --bind 127.0.0.1 > "$d/server.log" 2>&1
  ) &
  server_pid=$!
  printf '%s\n' "$server_pid" >> "$WORK/server.pids"
  MOCK_SERVER_PID="$server_pid"
  trap cleanup_mock EXIT

  base="http://127.0.0.1:${port}"
  ready=0
  for (( i = 0; i < 50; i++ )); do
    if curl -fsS "$base/repos/test/a2a/releases/latest" > /dev/null 2>&1; then
      ready=1
      break
    fi
    sleep 0.1
  done
  assert_eq "$ready" "1" "mock http server readiness"

  export A2A_REPO="test/a2a"
  export A2A_API_URL="$base"
  export A2A_RELEASE_URL="$base"
  export A2A_RAW_URL="$base/raw"

  esc=$'\033'
  "$INSTALL_SH" --help > "$d/install_help.out" 2>&1
  assert_contains "$d/install_help.out" "--plain"
  A2A_COLOR=always A2A_PLAIN=1 "$INSTALL_SH" --help > "$d/install_plain_env.out" 2>&1
  if grep -q "$esc" "$d/install_plain_env.out"; then
    die "install.sh A2A_PLAIN=1 help emitted ANSI colors"
  fi
  assert_not_contains "$d/install_plain_env.out" "🚀"
  A2A_COLOR=always "$INSTALL_SH" --plain --help > "$d/install_plain_flag.out" 2>&1
  if grep -q "$esc" "$d/install_plain_flag.out"; then
    die "install.sh --plain help emitted ANSI colors"
  fi

  tmpbin="$d/installed"
  "$INSTALL_SH" --dir "$tmpbin" > "$d/install.out" 2>&1
  [[ -x "$tmpbin/a2a" ]] || die "install.sh did not install executable a2a"
  assert_eq "$("$tmpbin/a2a" --version)" "a2a 9.9.9 (deadbee, 2026-01-02)" "installed version"
  leftovers=$(find "$tmpbin" -maxdepth 1 -name '.a2a-install.*' -print)
  assert_eq "$leftovers" "" "install temp leftovers"

  upbin="$d/upgrade"
  mkdir -p "$upbin"
  cp "$A2A_BIN" "$upbin/a2a"
  chmod 0755 "$upbin/a2a"
  assert_eq "$("$upbin/a2a" --version)" "a2a ${CURRENT_VERSION} (dev)" "pre-upgrade version"

  rc=0
  "$upbin/a2a" u --check > "$d/check_before.out" 2>&1 || rc=$?
  assert_eq "$rc" "10" "update --check exit before upgrade"
  assert_contains "$d/check_before.out" "update available"

  "$upbin/a2a" update > "$d/update.out" 2>&1
  [[ -x "$upbin/a2a" ]] || die "upgraded binary is not executable"
  assert_eq "$("$upbin/a2a" --version)" "a2a 9.9.9 (deadbee, 2026-01-02)" "upgraded version"
  leftovers=$(find "$upbin" -maxdepth 1 -name '.a2a-update.*' -print)
  assert_eq "$leftovers" "" "update temp leftovers"

  rc=0
  "$upbin/a2a" update --check > "$d/check_after.out" 2>&1 || rc=$?
  assert_eq "$rc" "0" "update --check exit after upgrade"
  assert_contains "$d/check_after.out" "up to date"

  fail1="$d/mismatch"
  mkdir -p "$fail1"
  cp "$A2A_BIN" "$fail1/a2a"
  chmod 0755 "$fail1/a2a"
  before=$(sha256sum "$fail1/a2a" | awk '{print $1}')
  printf '0000000000000000000000000000000000000000000000000000000000000000  a2a\n' > "$rel/SHA256SUMS"
  rc=0
  "$fail1/a2a" update > "$d/mismatch.out" 2>&1 || rc=$?
  (( rc != 0 )) || die "update succeeded despite SHA256SUMS mismatch"
  after=$(sha256sum "$fail1/a2a" | awk '{print $1}')
  assert_eq "$after" "$before" "binary after checksum mismatch"
  assert_eq "$("$fail1/a2a" --version)" "a2a ${CURRENT_VERSION} (dev)" "mismatch binary version"
  assert_contains "$d/mismatch.out" "checksum mismatch"
  leftovers=$(find "$fail1" -maxdepth 1 -name '.a2a-update.*' -print)
  assert_eq "$leftovers" "" "mismatch leftover temp"

  fail2="$d/badsyntax"
  mkdir -p "$fail2"
  cp "$A2A_BIN" "$fail2/a2a"
  chmod 0755 "$fail2/a2a"
  before=$(sha256sum "$fail2/a2a" | awk '{print $1}')
  printf '#!/usr/bin/env bash\nif then fi\n' > "$rel/a2a"
  chmod 0755 "$rel/a2a"
  hash=$(sha256sum "$rel/a2a" | awk '{print $1}')
  printf '%s  a2a\n' "$hash" > "$rel/SHA256SUMS"
  rc=0
  "$fail2/a2a" update > "$d/badsyntax.out" 2>&1 || rc=$?
  (( rc != 0 )) || die "update succeeded despite invalid bash syntax"
  after=$(sha256sum "$fail2/a2a" | awk '{print $1}')
  assert_eq "$after" "$before" "binary after invalid syntax"
  assert_eq "$("$fail2/a2a" --version)" "a2a ${CURRENT_VERSION} (dev)" "badsyntax binary version"
  assert_contains "$d/badsyntax.out" "syntax"
  leftovers=$(find "$fail2" -maxdepth 1 -name '.a2a-update.*' -print)
  assert_eq "$leftovers" "" "badsyntax leftover temp"

  "$INSTALL_SH" --uninstall --dir "$tmpbin" > "$d/uninstall.out" 2>&1
  [[ ! -e "$tmpbin/a2a" ]] || die "uninstall left a2a binary"
  assert_contains "$d/uninstall.out" "removed"
  leftovers=$(find "$tmpbin" -maxdepth 1 -name '.a2a-install.*' -print)
  assert_eq "$leftovers" "" "uninstall temp leftovers"
}

test_09_config_and_max_size() {
  local d p rc cfg i j count part size esc
  d=$(mktemp -d "$WORK/t09.XXXXXX")
  p="$d/project"
  mkdir -p "$p/src"
  cd "$p" || exit 1

  "$A2A_BIN" init < /dev/null > "$d/init1.out" 2>&1
  [[ -f .a2a/config ]] || die "init did not create .a2a/config"
  assert_line_present .a2a/config "MAX_SIZE=250KB"
  assert_line_absent .a2a/config "PART_LIMIT=250KB"
  cfg=$(cat .a2a/config)

  "$A2A_BIN" init < /dev/null > "$d/init2.out" 2>&1
  assert_eq "$(cat .a2a/config)" "$cfg" ".a2a/config after idempotent init"
  assert_line_present .a2a/config "MAX_SIZE=250KB"

  for bad in 0 -1 abc 1XB; do
    rc=0
    "$A2A_BIN" init -s "$bad" < /dev/null > "$d/bad.out" 2>&1 || rc=$?
    assert_eq "$rc" "2" "init -s $bad exit code"
  done
  rc=0
  "$A2A_BIN" init --size= < /dev/null > "$d/bad.out" 2>&1 || rc=$?
  assert_eq "$rc" "2" "init --size= exit code"
  rc=0
  "$A2A_BIN" init -s "" < /dev/null > "$d/bad.out" 2>&1 || rc=$?
  assert_eq "$rc" "2" "init -s empty exit code"
  assert_eq "$(cat .a2a/config)" "$cfg" ".a2a/config after invalid init -s"

  "$A2A_BIN" init -s 2K < /dev/null > "$d/init2k.out" 2>&1
  assert_line_present .a2a/config "MAX_SIZE=2K"
  "$A2A_BIN" init --size 1MiB < /dev/null > "$d/init1m.out" 2>&1
  assert_line_present .a2a/config "MAX_SIZE=1MiB"
  "$A2A_BIN" init --size=1KB < /dev/null > "$d/init1kb.out" 2>&1
  assert_line_present .a2a/config "MAX_SIZE=1KB"

  for i in 1 2 3 4; do
    {
      for (( j = 1; j <= 10; j++ )); do
        printf 'file%s-line%03d padding-padding-padding\n' "$i" "$j"
      done
    } > "src/file${i}.txt"
  done

  "$A2A_BIN" start < /dev/null > "$d/start_saved.out" 2>&1
  [[ -f .a2a/out/bundle_0.txt ]] || die "start did not write bundle_0.txt"
  assert_contains .a2a/out/bundle_1.txt "Part Limit: 1024 bytes"
  count=$(find .a2a/out -maxdepth 1 -name 'bundle_*.txt' ! -name 'bundle_0.txt' | wc -l | tr -d ' ')
  (( count >= 2 )) || die "saved 1KB limit did not split bundles (got $count)"
  for part in .a2a/out/bundle_*.txt; do
    [[ -f "$part" ]] || continue
    if [[ "$part" == ".a2a/out/bundle_0.txt" ]]; then
      continue
    fi
    size=$(wc -c < "$part" | tr -d ' ')
    (( size <= 1024 )) || die "saved-limit part $part exceeds 1024 bytes: $size"
  done

  A2A_SIZE=5KB "$A2A_BIN" start < /dev/null > "$d/start_env.out" 2>&1
  assert_contains .a2a/out/bundle_1.txt "Part Limit: 5120 bytes"
  count=$(find .a2a/out -maxdepth 1 -name 'bundle_*.txt' ! -name 'bundle_0.txt' | wc -l | tr -d ' ')
  assert_eq "$count" "1" "part count with A2A_SIZE=5KB"

  A2A_SIZE="" "$A2A_BIN" start < /dev/null > "$d/start_empty_env.out" 2>&1
  count=$(find .a2a/out -maxdepth 1 -name 'bundle_*.txt' ! -name 'bundle_0.txt' | wc -l | tr -d ' ')
  (( count >= 2 )) || die "empty A2A_SIZE did not fall back to saved config"

  A2A_SIZE=5KB "$A2A_BIN" start -s 1KB < /dev/null > "$d/start_cli.out" 2>&1
  assert_contains .a2a/out/bundle_1.txt "Part Limit: 1024 bytes"
  count=$(find .a2a/out -maxdepth 1 -name 'bundle_*.txt' ! -name 'bundle_0.txt' | wc -l | tr -d ' ')
  (( count >= 2 )) || die "CLI -s 1KB did not override env"

  A2A_SIZE=1KB "$A2A_BIN" start --size=5KB < /dev/null > "$d/start_cli_eq.out" 2>&1
  count=$(find .a2a/out -maxdepth 1 -name 'bundle_*.txt' ! -name 'bundle_0.txt' | wc -l | tr -d ' ')
  assert_eq "$count" "1" "CLI --size=5KB should produce one part"

  esc=$'\033'
  if grep -q "$esc" .a2a/config .a2a/STATE.md .a2a/out/bundle_0.txt .a2a/out/bundle_1.txt; then
    die "generated files contain ANSI escapes"
  fi

  git add -A
  git commit -q -m "base"
  "$A2A_BIN" start < /dev/null > "$d/start_base.out" 2>&1
  for i in 1 2 3 4; do
    printf 'diff-change-%s\n' "$i" >> "src/file${i}.txt"
  done
  "$A2A_BIN" s --changed < /dev/null > "$d/changed_saved.out" 2>&1
  assert_contains .a2a/out/bundle_1.txt "Part Limit: 1024 bytes"
  count=$(find .a2a/out -maxdepth 1 -name 'bundle_*.txt' ! -name 'bundle_0.txt' | wc -l | tr -d ' ')
  (( count >= 2 )) || die "incremental start did not use saved 1KB limit"
  A2A_SIZE=5KB "$A2A_BIN" s --changed < /dev/null > "$d/changed_env.out" 2>&1
  count=$(find .a2a/out -maxdepth 1 -name 'bundle_*.txt' ! -name 'bundle_0.txt' | wc -l | tr -d ' ')
  assert_eq "$count" "1" "incremental start with A2A_SIZE=5KB should produce one part"

  A2A_SIZE=5KB "$A2A_BIN" s --changed -s 1K < /dev/null > "$d/changed_cli.out" 2>&1
  assert_contains .a2a/out/bundle_1.txt "Part Limit: 1024 bytes"
  count=$(find .a2a/out -maxdepth 1 -name 'bundle_*.txt' ! -name 'bundle_0.txt' | wc -l | tr -d ' ')
  (( count >= 2 )) || die "incremental -s 1K CLI override did not split bundles"
  for part in .a2a/out/bundle_*.txt; do
    [[ -f "$part" ]] || continue
    if [[ "$part" == ".a2a/out/bundle_0.txt" ]]; then
      continue
    fi
    size=$(wc -c < "$part" | tr -d ' ')
    (( size <= 1024 )) || die "incremental -s 1K part $part exceeds 1024 bytes: $size"
  done
}

test_10_help_check_and_ui() {
  local d p empty esc rc
  d=$(mktemp -d "$WORK/t10.XXXXXX")
  "$A2A_BIN" -h > "$d/help.out" 2>&1
  assert_contains "$d/help.out" "LEADER"
  assert_contains "$d/help.out" "AGENT"
  assert_contains "$d/help.out" "WORKSPACE & CLI"
  assert_contains "$d/help.out" "GLOBAL FLAGS"
  assert_contains "$d/help.out" "start, s"
  assert_contains "$d/help.out" "review, r"
  assert_contains "$d/help.out" "checkpoint, cp"
  assert_not_contains "$d/help.out" "leader"
  assert_contains "$d/help.out" "agent"
  rc=0
  "$A2A_BIN" leader > "$d/leader.out" 2>&1 || rc=$?
  (( rc != 0 )) || die "a2a leader should fail as an unknown command"
  assert_contains "$d/leader.out" "unknown command"
  assert_contains "$d/help.out" "check, c"
  assert_contains "$d/help.out" "update, u"
  assert_contains "$d/help.out" "version, -v"
  assert_contains "$d/help.out" -- "--plain"
  assert_contains "$d/help.out" -- "--no-clip"
  assert_contains "$d/help.out" "Run 'a2a <command> --help'"
  assert_not_contains "$d/help.out" "OpenChamber"
  assert_not_contains "$d/help.out" "Environment:"
  assert_not_contains "$d/help.out" "A2A_REPO"
  assert_not_contains "$d/help.out" "A2A_PART_LIMIT"
  assert_not_contains "$d/help.out" "A2A_SIZE"
  assert_not_contains "$d/help.out" "reset"
  assert_not_contains "$d/help.out" "diff"
  assert_not_contains "$d/help.out" "handoff"
  assert_not_contains "$d/help.out" "doctor"

  "$A2A_BIN" update -h > "$d/update_help.out" 2>&1
  assert_contains "$d/update_help.out" -- "--check"
  assert_contains "$d/update_help.out" -- "--ref"
  assert_contains "$d/update_help.out" -- "--force"
  assert_contains "$d/update_help.out" "A2A_REPO"
  assert_contains "$d/update_help.out" "A2A_API_URL"
  assert_contains "$d/update_help.out" "A2A_RAW_URL"
  assert_contains "$d/update_help.out" "A2A_RELEASE_URL"
  assert_contains "$d/update_help.out" "NOT"
  assert_contains "$d/update_help.out" "forks/mirrors"

  empty="$d/empty"
  mkdir -p "$empty"
  ( cd "$empty" || exit 1; "$A2A_BIN" check > "$d/check_default.out" 2>&1 )
  assert_contains "$d/check_default.out" "a2a check"
  assert_contains "$d/check_default.out" "MAX_SIZE: 250KB (256000 bytes, source: default)"
  assert_contains "$d/check_default.out" "clipboard: disabled via A2A_NO_CLIP=1"
  assert_contains "$d/check_default.out" "UI: color="
  assert_contains "$d/check_default.out" "emoji="

  p="$d/project"
  mkdir -p "$p"
  ( cd "$p" || exit 1; "$A2A_BIN" init -s 2KB < /dev/null > /dev/null 2>&1 )
  ( cd "$p" || exit 1; "$A2A_BIN" check > "$d/check.out" 2>&1 )
  assert_contains "$d/check.out" "a2a check"
  assert_contains "$d/check.out" "self-update source:"
  assert_contains "$d/check.out" "MAX_SIZE: 2KB (2048 bytes, source: from .a2a/config)"
  assert_contains "$d/check.out" "repo: project"
  assert_contains "$d/check.out" "stack: generic"
  assert_contains "$d/check.out" ".a2a/config: present"
  assert_contains "$d/check.out" ".a2a/STATE.md: present"
  assert_contains "$d/check.out" "AGENTS.md: missing"
  assert_not_contains "$d/check.out" ".a2a/RULES.md"
  assert_not_contains "$d/check.out" "A2A_REPO:"

  ( cd "$p" || exit 1; A2A_SIZE=5KB "$A2A_BIN" check > "$d/check_env.out" 2>&1 )
  assert_contains "$d/check_env.out" "MAX_SIZE: 5KB (5120 bytes, source: from env A2A_SIZE)"

  rc=0
  ( cd "$p" || exit 1; A2A_SIZE=bogus A2A_NO_EMOJI=1 A2A_COLOR=never "$A2A_BIN" check > "$d/check_bad.out" 2>&1 ) || rc=$?
  (( rc != 0 )) || die "check did not fail on invalid A2A_SIZE"
  assert_contains "$d/check_bad.out" "[!!]"
  assert_contains "$d/check_bad.out" "MAX_SIZE"

  esc=$'\033'
  A2A_COLOR=always A2A_NO_EMOJI=1 "$A2A_BIN" check > "$d/check_color.out" 2>&1
  grep -q "$esc" "$d/check_color.out" || die "A2A_COLOR=always did not emit ANSI colors"
  assert_contains "$d/check_color.out" "[ok]"
  assert_not_contains "$d/check_color.out" "✅"

  A2A_COLOR=never "$A2A_BIN" check > "$d/check_nocolor.out" 2>&1
  if grep -q "$esc" "$d/check_nocolor.out"; then
    die "A2A_COLOR=never emitted ANSI colors"
  fi

  A2A_COLOR=always A2A_PLAIN=1 "$A2A_BIN" check > "$d/check_plain_env.out" 2>&1
  if grep -q "$esc" "$d/check_plain_env.out"; then
    die "A2A_PLAIN=1 emitted ANSI colors"
  fi
  assert_contains "$d/check_plain_env.out" "[ok]"
  assert_contains "$d/check_plain_env.out" "UI: color=never (A2A_PLAIN)"
  assert_not_contains "$d/check_plain_env.out" "✅"

  A2A_COLOR=always "$A2A_BIN" --plain check > "$d/check_plain_before.out" 2>&1
  if grep -q "$esc" "$d/check_plain_before.out"; then
    die "--plain before subcommand emitted ANSI colors"
  fi
  assert_contains "$d/check_plain_before.out" "UI: color=never (A2A_PLAIN)"
  A2A_COLOR=always "$A2A_BIN" check --plain > "$d/check_plain_after.out" 2>&1
  if grep -q "$esc" "$d/check_plain_after.out"; then
    die "--plain after subcommand emitted ANSI colors"
  fi
  assert_contains "$d/check_plain_after.out" "UI: color=never (A2A_PLAIN)"

  ( unset A2A_NO_CLIP; "$A2A_BIN" --no-clip check > "$d/check_noclip_before.out" 2>&1 )
  assert_contains "$d/check_noclip_before.out" "clipboard: disabled via A2A_NO_CLIP=1"
  ( unset A2A_NO_CLIP; "$A2A_BIN" check --no-clip > "$d/check_noclip_after.out" 2>&1 )
  assert_contains "$d/check_noclip_after.out" "clipboard: disabled via A2A_NO_CLIP=1"

  LC_ALL=C "$A2A_BIN" check > "$d/check_locale.out" 2>&1
  assert_contains "$d/check_locale.out" "[ok]"
  assert_not_contains "$d/check_locale.out" "✅"
}

test_11_size_errors_and_help_color() {
  local d p rc esc ver
  d=$(mktemp -d "$WORK/t11.XXXXXX")
  p="$d/project"
  mkdir -p "$p"
  cd "$p" || exit 1
  "$A2A_BIN" init < /dev/null > "$d/init.out" 2>&1
  git add -A
  git commit -q -m "base"

  for cmd in init start; do
    rc=0
    "$A2A_BIN" "$cmd" --size= < /dev/null > "$d/bad.out" 2>&1 || rc=$?
    assert_eq "$rc" "2" "$cmd --size= exit code"
    rc=0
    "$A2A_BIN" "$cmd" -s 0 < /dev/null > "$d/bad.out" 2>&1 || rc=$?
    assert_eq "$rc" "2" "$cmd -s 0 exit code"
    rc=0
    "$A2A_BIN" "$cmd" -s bad < /dev/null > "$d/bad.out" 2>&1 || rc=$?
    assert_eq "$rc" "2" "$cmd -s bad exit code"
    rc=0
    "$A2A_BIN" "$cmd" -s "" < /dev/null > "$d/bad.out" 2>&1 || rc=$?
    assert_eq "$rc" "2" "$cmd -s empty exit code"
  done

  rc=0
  "$A2A_BIN" diff > "$d/diff.out" 2>&1 || rc=$?
  assert_eq "$rc" "2" "removed diff command exit code"

  esc=$'\033'
  ver=$(A2A_COLOR=always "$A2A_BIN" --version)
  assert_eq "$ver" "$("$A2A_BIN" --version)" "A2A_COLOR=always --version"
  if [[ "$ver" == *"$esc"* ]]; then
    die "A2A_COLOR=always --version emitted ANSI escapes"
  fi
  ver=$(A2A_COLOR=always "$A2A_BIN" version)
  if [[ "$ver" == *"$esc"* ]]; then
    die "A2A_COLOR=always version emitted ANSI escapes"
  fi

  A2A_COLOR=always "$A2A_BIN" -h > "$d/help_color.out" 2>&1
  grep -q "$esc" "$d/help_color.out" || die "A2A_COLOR=always -h did not emit ANSI colors"
  A2A_COLOR=never "$A2A_BIN" -h > "$d/help_nocolor.out" 2>&1
  if grep -q "$esc" "$d/help_nocolor.out"; then
    die "A2A_COLOR=never -h emitted ANSI colors"
  fi
  "$A2A_BIN" -h > "$d/help_pipe.out" 2>&1
  if grep -q "$esc" "$d/help_pipe.out"; then
    die "piped -h emitted ANSI colors"
  fi
  A2A_COLOR=always "$A2A_BIN" --plain -h > "$d/help_plain.out" 2>&1
  if grep -q "$esc" "$d/help_plain.out"; then
    die "--plain -h emitted ANSI colors"
  fi
}

test_12_short_aliases() {
  local d p
  d=$(mktemp -d "$WORK/t12.XXXXXX")
  p="$d/project"
  mkdir -p "$p"
  cd "$p" || exit 1

  "$A2A_BIN" init -y > "$d/init.out" 2>&1
  printf 'ALIAS_CONTENT\n' > a.txt
  git add -A
  git commit -q -m "base"

  "$A2A_BIN" s < /dev/null > "$d/s.out" 2>&1
  [[ -f .a2a/out/bundle_1.txt ]] || die "s alias did not bundle"
  assert_contains .a2a/out/bundle_1.txt "ALIAS_CONTENT"
  "$A2A_BIN" start < /dev/null > "$d/start.out" 2>&1
  [[ -f .a2a/out/bundle_1.txt ]] || die "start did not bundle"

  printf 'DIRTY\n' >> a.txt
  "$A2A_BIN" r > "$d/r.out" 2>&1
  [[ -f .a2a/out/review.txt ]] || die "r alias did not review"
  assert_contains .a2a/out/review.txt "DIRTY"
  "$A2A_BIN" review > "$d/review.out" 2>&1
  [[ -f .a2a/out/review.txt ]] || die "review did not review"

  "$A2A_BIN" c > "$d/c.out" 2>&1
  assert_contains "$d/c.out" "a2a check"
  "$A2A_BIN" check > "$d/check.out" 2>&1
  assert_contains "$d/check.out" "a2a check"

  assert_eq "$("$A2A_BIN" -v)" "$("$A2A_BIN" version)" "-v vs version"
  assert_eq "$("$A2A_BIN" -v)" "$("$A2A_BIN" --version)" "-v vs --version"

  "$A2A_BIN" u -h > "$d/u_help.out" 2>&1
  assert_contains "$d/u_help.out" -- "--check"
  "$A2A_BIN" update -h > "$d/update_help.out" 2>&1
  assert_contains "$d/update_help.out" -- "--check"
}

test_13_help_and_strict_args() {
  local d cmd topic rc esc
  d=$(mktemp -d "$WORK/t13.XXXXXX")
  cd "$d" || exit 1

  for cmd in init start review checkpoint agent check update version; do
    "$A2A_BIN" "$cmd" --help > "$d/${cmd}_flag.out" 2>&1
    assert_contains "$d/${cmd}_flag.out" "USAGE"
    "$A2A_BIN" help "$cmd" > "$d/${cmd}_help.out" 2>&1
    assert_contains "$d/${cmd}_help.out" "USAGE"
    assert_eq "$(cat "$d/${cmd}_flag.out")" "$(cat "$d/${cmd}_help.out")" "$cmd --help vs help $cmd"
  done

  "$A2A_BIN" help s > "$d/help_s.out" 2>&1
  assert_contains "$d/help_s.out" -- "--changed"
  "$A2A_BIN" help cp > "$d/help_cp.out" 2>&1
  assert_contains "$d/help_cp.out" "checkpoint"
  "$A2A_BIN" help u > "$d/help_u.out" 2>&1
  assert_contains "$d/help_u.out" -- "--check"
  "$A2A_BIN" help c > "$d/help_c.out" 2>&1
  assert_contains "$d/help_c.out" "check"

  "$A2A_BIN" start --help > "$d/start_help.out" 2>&1
  assert_contains "$d/start_help.out" -- "-s, --size"
  assert_contains "$d/start_help.out" -- "--changed"
  assert_contains "$d/start_help.out" -- "--since"
  "$A2A_BIN" init --help > "$d/init_help.out" 2>&1
  assert_contains "$d/init_help.out" -- "-s, --size"
  assert_contains "$d/init_help.out" -- "-y, --yes"

  for topic in reset nope diff handoff doctor leader; do
    rc=0
    "$A2A_BIN" help "$topic" > "$d/unknown_help.out" 2>&1 || rc=$?
    assert_eq "$rc" "2" "help $topic exit code"
  done

  for cmd in review checkpoint agent check version; do
    rc=0
    "$A2A_BIN" "$cmd" --bogus > "$d/bad_flag.out" 2>&1 || rc=$?
    assert_eq "$rc" "2" "$cmd --bogus exit code"
    rc=0
    "$A2A_BIN" "$cmd" extra > "$d/bad_arg.out" 2>&1 || rc=$?
    assert_eq "$rc" "2" "$cmd extra exit code"
  done

  esc=$'\033'
  A2A_COLOR=always "$A2A_BIN" --plain -h > "$d/plain_before_help.out" 2>&1
  if grep -q "$esc" "$d/plain_before_help.out"; then
    die "--plain before -h emitted ANSI colors"
  fi
  A2A_COLOR=always "$A2A_BIN" -h --plain > "$d/plain_after_help.out" 2>&1
  if grep -q "$esc" "$d/plain_after_help.out"; then
    die "--plain after -h emitted ANSI colors"
  fi
  assert_eq "$("$A2A_BIN" --plain version)" "$("$A2A_BIN" version --plain)" "global --plain before/after version"
  assert_eq "$("$A2A_BIN" --no-clip agent)" "$("$A2A_BIN" agent --no-clip)" "global --no-clip before/after agent"
}

test_14_clipboard_feedback() {
  local d p stub clip_out out
  d=$(mktemp -d "$WORK/t14.XXXXXX")
  p="$d/project"
  stub="$d/bin"
  mkdir -p "$p" "$stub"

  cat > "$stub/wl-copy" <<'EOF'
#!/usr/bin/env bash
cat > "$CLIP_STUB_OUT"
EOF
  chmod 0755 "$stub/wl-copy"

  cd "$p" || exit 1
  "$A2A_BIN" init -y > "$d/init.out" 2>&1
  printf 'CLIP_BASE\n' > a.txt
  git add -A
  git commit -q -m "base"

  clip_out="$d/s.clip"
  out="$d/s.out"
  env -u A2A_NO_CLIP A2A_COLOR=never PATH="$stub:$PATH" WAYLAND_DISPLAY=wayland-0 CLIP_STUB_OUT="$clip_out" \
    "$A2A_BIN" s < /dev/null > "$out" 2> "$d/s.err"
  assert_contains "$out" "copied to clipboard"
  assert_contains "$out" "Leader session prompt copied to clipboard"
  [[ -s "$clip_out" ]] || die "s did not write clipboard payload"
  assert_contains "$clip_out" "Zero-Ops Leader session (Repo: project)."
  assert_contains "$clip_out" ".a2a/out/bundle_0.txt"
  assert_contains "$clip_out" "Read .a2a/out/bundle_0.txt FIRST"
  assert_contains "$clip_out" "strictly follow every rule, role, and @A2A schema defined in it"
  assert_contains "$clip_out" "supersede .a2a/STATE.md if stale"
  assert_not_contains "$clip_out" "Gitmoji Conventional Commits"
  assert_not_contains "$clip_out" "Leader authors all human-facing docs"
  [[ -f .a2a/out/bundle_0.txt ]] || die "s did not write bundle_0.txt"
  assert_contains .a2a/out/bundle_0.txt "Gitmoji Conventional Commits"
  assert_contains .a2a/out/bundle_0.txt "=== LIVE GIT STATE ==="

  printf 'CLIP_DIRTY\n' >> a.txt
  clip_out="$d/r.clip"
  out="$d/r.out"
  env -u A2A_NO_CLIP A2A_COLOR=never PATH="$stub:$PATH" WAYLAND_DISPLAY=wayland-0 CLIP_STUB_OUT="$clip_out" \
    "$A2A_BIN" r > "$out" 2> "$d/r.err"
  assert_contains "$out" "copied to clipboard"
  assert_contains "$out" "Leader audit prompt copied to clipboard"
  [[ -s "$clip_out" ]] || die "r did not write clipboard payload"
  assert_contains .a2a/out/review.txt "CLIP_DIRTY"
  assert_contains "$clip_out" ".a2a/out/review.txt"
  assert_not_contains "$clip_out" "CLIP_DIRTY"
  assert_contains "$out" "paste into Leader chat and attach .a2a/out/review.txt"

  git checkout -q -- a.txt
  clip_out="$d/r_clean.clip"
  out="$d/r_clean.out"
  env -u A2A_NO_CLIP A2A_COLOR=never PATH="$stub:$PATH" WAYLAND_DISPLAY=wayland-0 CLIP_STUB_OUT="$clip_out" \
    "$A2A_BIN" r > "$out" 2> "$d/r_clean.err"
  assert_contains .a2a/out/review.txt "=== CLEAN TREE: LAST COMMIT & TAGS ==="
  assert_contains "$out" "copied to clipboard"
  assert_contains "$out" "clean-tree audit prompt copied to clipboard"
  [[ -s "$clip_out" ]] || die "r (clean tree) did not write clipboard payload"
  assert_contains "$clip_out" ".a2a/out/review.txt"
  assert_not_contains "$clip_out" "=== CLEAN TREE: LAST COMMIT & TAGS ==="
  assert_contains "$out" "paste into Leader chat and attach .a2a/out/review.txt"

  clip_out="$d/cp.clip"
  out="$d/cp.out"
  env -u A2A_NO_CLIP A2A_COLOR=never PATH="$stub:$PATH" WAYLAND_DISPLAY=wayland-0 CLIP_STUB_OUT="$clip_out" \
    "$A2A_BIN" cp > "$out" 2> "$d/cp.err"
  assert_contains "$out" "copied to clipboard"
  assert_contains "$out" "checkpoint prompt copied to clipboard"
  [[ -s "$clip_out" ]] || die "cp did not write clipboard payload"
  assert_contains "$clip_out" "Zero-Ops checkpoint"
}

test_15_clean_out_padding_and_skips() {
  local d p i f all
  d=$(mktemp -d "$WORK/t15.XXXXXX")

  # 1. review clears stale bundle artifacts on dirty and clean trees.
  p="$d/review_proj"
  mkdir -p "$p"
  cd "$p" || exit 1
  "$A2A_BIN" init -y > "$d/init_review.out" 2>&1
  printf 'BASE_TRACKED\n' > tracked.txt
  printf 'LICENSE_BASE\n' > LICENSE
  git add -A
  git commit -q -m "base"
  printf 'DIRTY_TRACKED\n' >> tracked.txt
  printf 'LICENSE_TRACKED_EDIT_SECRET\n' >> LICENSE
  mkdir -p .a2a/out
  printf 'stale\n' > .a2a/out/bundle_0.txt
  printf 'stale\n' > .a2a/out/bundle_1.txt
  printf 'stale\n' > .a2a/out/bundle_2.txt
  "$A2A_BIN" r > "$d/r_dirty.out" 2>&1
  [[ ! -e .a2a/out/bundle_0.txt ]] || die "review dirty did not remove stale bundle_0.txt"
  [[ ! -e .a2a/out/bundle_1.txt ]] || die "review dirty did not remove stale bundle_1.txt"
  [[ ! -e .a2a/out/bundle_2.txt ]] || die "review dirty did not remove stale bundle_2.txt"
  assert_contains .a2a/out/review.txt "LICENSE_TRACKED_EDIT_SECRET"
  git checkout -q -- tracked.txt LICENSE
  printf 'stale\n' > .a2a/out/bundle_0.txt
  printf 'stale\n' > .a2a/out/bundle_1.txt
  printf 'stale\n' > .a2a/out/bundle_2.txt
  "$A2A_BIN" r > "$d/r_clean.out" 2>&1
  [[ ! -e .a2a/out/bundle_0.txt ]] || die "review clean did not remove stale bundle_0.txt"
  [[ ! -e .a2a/out/bundle_1.txt ]] || die "review clean did not remove stale bundle_1.txt"
  [[ ! -e .a2a/out/bundle_2.txt ]] || die "review clean did not remove stale bundle_2.txt"
  [[ -f .a2a/out/review.txt ]] || die "review clean did not write review.txt"

  # 2 & 3. start clears stale review artifacts and skips bulky assets.
  p="$d/bundle_proj"
  mkdir -p "$p/src"
  cd "$p" || exit 1
  "$A2A_BIN" init -y > "$d/init_bundle.out" 2>&1
  printf 'CODE_CONTENT\n' > src/code.txt
  printf 'SVG_SECRET\n' > src/logo.svg
  printf 'LOG_SECRET\n' > debug.log
  printf 'GOSUM_SECRET\n' > go.sum
  printf 'LICENSE_PLAIN_SECRET\n' > LICENSE
  printf 'LICENSE_MD_SECRET\n' > LICENSE.md
  printf 'LICENSE_MIT_SECRET\n' > src/LICENSE-MIT
  printf 'LICENCE_SECRET\n' > LICENCE
  printf 'COPYING_SECRET\n' > src/COPYING
  printf 'LICENSE_TXT_SECRET\n' > license.txt
  mkdir -p .a2a/out
  printf 'stale\n' > .a2a/out/review.txt
  printf 'stale\n' > .a2a/out/review_stat.txt
  "$A2A_BIN" s < /dev/null > "$d/s_clean.out" 2>&1
  [[ ! -e .a2a/out/review.txt ]] || die "start did not remove stale review.txt"
  [[ ! -e .a2a/out/review_stat.txt ]] || die "start did not remove stale review_stat.txt"
  [[ -f .a2a/out/bundle_0.txt ]] || die "start did not write bundle_0.txt"
  [[ -f .a2a/out/bundle_1.txt ]] || die "start did not write bundle_1.txt"
  all="$d/bundle_all.txt"
  cat .a2a/out/bundle_*.txt > "$all"
  assert_contains "$all" "CODE_CONTENT"
  assert_not_contains "$all" "SVG_SECRET"
  assert_not_contains "$all" "LOG_SECRET"
  assert_not_contains "$all" "GOSUM_SECRET"
  assert_not_contains "$all" "logo.svg"
  assert_not_contains "$all" "debug.log"
  assert_not_contains "$all" "go.sum"
  assert_not_contains "$all" "LICENSE_PLAIN_SECRET"
  assert_not_contains "$all" "LICENSE_MD_SECRET"
  assert_not_contains "$all" "LICENSE_MIT_SECRET"
  assert_not_contains "$all" "LICENCE_SECRET"
  assert_not_contains "$all" "COPYING_SECRET"
  assert_not_contains "$all" "LICENSE_TXT_SECRET"
  assert_not_contains "$all" "===== FILE: LICENSE"
  assert_not_contains "$all" "===== FILE: LICENCE"
  assert_not_contains "$all" "===== FILE: COPYING"
  assert_not_contains "$all" "===== FILE: license.txt"
  assert_not_contains "$all" "===== FILE: src/LICENSE-MIT"
  assert_not_contains "$all" "===== FILE: src/COPYING"

  # 4. > 10 parts -> zero-padded numbering, prompt path, largest-files hint.
  p="$d/big_proj"
  mkdir -p "$p/src"
  cd "$p" || exit 1
  "$A2A_BIN" init -y > "$d/init_big.out" 2>&1
  for i in 01 02 03 04 05 06 07 08 09 10 11; do
    f="src/file${i}.txt"
    printf 'MARKER_%s\n' "$i" > "$f"
    head -c 880 /dev/zero | tr '\0' 'x' >> "$f"
  done
  f="src/zz_largest.txt"
  printf 'ZZ_LARGEST_MARKER\n' > "$f"
  head -c 1000 /dev/zero | tr '\0' 'y' >> "$f"
  "$A2A_BIN" --no-clip s -s 1KB < /dev/null > "$d/big.out" 2> "$d/big.err"
  [[ -f .a2a/out/bundle_01.txt ]] || die "expected bundle_01.txt for >9 parts"
  [[ -f .a2a/out/bundle_10.txt ]] || die "expected bundle_10.txt for >9 parts"
  [[ ! -e .a2a/out/bundle_1.txt ]] || die "unpadded bundle_1.txt should not exist"
  assert_contains "$d/big.out" "starting at .a2a/out/bundle_01.txt"
  assert_contains "$d/big.err" "largest included files:"
  assert_contains "$d/big.err" "zz_largest.txt"

  # 5. < 10 parts keeps single-digit naming.
  p="$d/small_proj"
  mkdir -p "$p/src"
  cd "$p" || exit 1
  "$A2A_BIN" init -y > "$d/init_small.out" 2>&1
  printf 'SMALL_CONTENT\n' > src/small.txt
  "$A2A_BIN" s -s 50KB < /dev/null > "$d/small.out" 2>&1
  [[ -f .a2a/out/bundle_1.txt ]] || die "expected bundle_1.txt for <10 parts"
  [[ ! -e .a2a/out/bundle_01.txt ]] || die "padded bundle_01.txt should not exist for <10 parts"

  # 6. >= 100 parts uses 3-digit numbering.
  p="$d/hundred_proj"
  mkdir -p "$p/src"
  cd "$p" || exit 1
  "$A2A_BIN" init -y > "$d/init_hundred.out" 2>&1
  for (( i = 1; i <= 102; i++ )); do
    f=$(printf 'src/file_%03d.txt' "$i")
    printf 'HUNDRED_MARKER_%03d\n' "$i" > "$f"
    head -c 100 /dev/zero | tr '\0' 'z' >> "$f"
  done
  "$A2A_BIN" --no-clip s -s 200B < /dev/null > "$d/hundred.out" 2>&1
  [[ -f .a2a/out/bundle_001.txt ]] || die "expected bundle_001.txt for >=100 parts"
  [[ ! -e .a2a/out/bundle_01.txt ]] || die "padded bundle_01.txt should not exist for >=100 parts"
  assert_contains "$d/hundred.out" "starting at .a2a/out/bundle_001.txt"
}

test_16_update_progress_ux() {
  local d root rel base tmpbin upbin before rc
  local server_pid i hash short_hash ready
  local rawbin timerbin timerstub timer_count timer_lines
  d=$(mktemp -d "$WORK/t16.XXXXXX")
  root="$d/server"
  rel="$root/test/a2a/releases/download/v9.9.9"
  mkdir -p "$rel" "$root/repos/test/a2a/releases"
  printf '{"tag_name":"v9.9.9"}\n' > "$root/repos/test/a2a/releases/latest"

  write_release_binary "$rel/a2a" "9.9.9"
  hash=$(sha256sum "$rel/a2a" | awk '{print $1}')
  short_hash="${hash:0:12}"
  printf '%s  a2a\n' "$hash" > "$rel/SHA256SUMS"

  port=$(pick_port)
  ( cd "$root" || exit 1
    exec python3 -m http.server "$port" --bind 127.0.0.1 > "$d/server.log" 2>&1
  ) &
  server_pid=$!
  printf '%s\n' "$server_pid" >> "$WORK/server.pids"
  MOCK_SERVER_PID="$server_pid"
  trap cleanup_mock EXIT

  base="http://127.0.0.1:${port}"
  ready=0
  for (( i = 0; i < 50; i++ )); do
    if curl -fsS "$base/repos/test/a2a/releases/latest" > /dev/null 2>&1; then
      ready=1
      break
    fi
    sleep 0.1
  done
  assert_eq "$ready" "1" "mock http server readiness (ux)"

  export A2A_REPO="test/a2a"
  export A2A_API_URL="$base"
  export A2A_RELEASE_URL="$base"
  export A2A_RAW_URL="$base/raw"

  upbin="$d/upgrade"
  mkdir -p "$upbin"
  cp "$A2A_BIN" "$upbin/a2a"
  chmod 0755 "$upbin/a2a"

  A2A_PLAIN=1 "$upbin/a2a" update > "$d/ux.out" 2>&1
  assert_eq "$("$upbin/a2a" --version)" "a2a 9.9.9 (deadbee, 2026-01-02)" "ux upgraded version"
  assert_contains "$d/ux.out" "Checking"
  assert_contains "$d/ux.out" "Downloading"
  assert_contains "$d/ux.out" "Verifying"
  assert_contains "$d/ux.out" "Validating"
  assert_contains "$d/ux.out" "Installing"
  assert_contains "$d/ux.out" " KB"
  assert_contains "$d/ux.out" "$short_hash"
  assert_contains "$d/ux.out" "${base}/test/a2a/releases/tag/v9.9.9"
  if grep -qF -- $'\033[?25l' "$d/ux.out"; then
    die "update plain output emitted cursor-hide escape"
  fi
  if grep -qF -- $'\r' "$d/ux.out"; then
    die "update plain output emitted carriage return"
  fi

  printf '0000000000000000000000000000000000000000000000000000000000000000  a2a\n' > "$rel/SHA256SUMS"
  tmpbin="$d/mismatch"
  mkdir -p "$tmpbin"
  cp "$A2A_BIN" "$tmpbin/a2a"
  chmod 0755 "$tmpbin/a2a"
  before=$(sha256sum "$tmpbin/a2a" | awk '{print $1}')
  rc=0
  A2A_PLAIN=1 "$tmpbin/a2a" update > "$d/mismatch.out" 2>&1 || rc=$?
  (( rc != 0 )) || die "ux update succeeded despite checksum mismatch"
  assert_contains "$d/mismatch.out" "[!!]"
  assert_contains "$d/mismatch.out" "checksum mismatch"
  assert_eq "$(sha256sum "$tmpbin/a2a" | awk '{print $1}')" "$before" "ux binary after mismatch"
  assert_eq "$("$tmpbin/a2a" --version)" "a2a ${CURRENT_VERSION} (dev)" "ux mismatch version"

  mkdir -p "$root/raw/test/a2a/dev-branch/bin"
  write_release_binary "$root/raw/test/a2a/dev-branch/bin/a2a" "9.9.9"
  rm -f "$root/test/a2a/releases/download/dev-branch/SHA256SUMS"
  rawbin="$d/rawupgrade"
  mkdir -p "$rawbin"
  cp "$A2A_BIN" "$rawbin/a2a"
  chmod 0755 "$rawbin/a2a"
  rc=0
  A2A_PLAIN=1 "$rawbin/a2a" update --ref dev-branch > "$d/raw.out" 2>&1 || rc=$?
  assert_eq "$rc" "0" "raw fallback update exit"
  assert_not_contains "$d/raw.out" "[!!]"
  assert_contains "$d/raw.out" "falling back to raw"
  assert_contains "$d/raw.out" "checksum verification unavailable"
  assert_eq "$("$rawbin/a2a" --version)" "a2a 9.9.9 (deadbee, 2026-01-02)" "raw fallback upgraded version"

  hash=$(sha256sum "$rel/a2a" | awk '{print $1}')
  printf '%s  a2a\n' "$hash" > "$rel/SHA256SUMS"
  timerbin="$d/timer"
  timerstub="$d/timerbin"
  mkdir -p "$timerbin" "$timerstub"
  cp "$A2A_BIN" "$timerbin/a2a"
  chmod 0755 "$timerbin/a2a"
  cat > "$timerstub/date" <<'EOF'
#!/usr/bin/env bash
if [[ "${1:-}" == "+%s%3N" ]]; then
  printf 'probe\n' >> "$TIMER_COUNT_FILE"
  printf '100%%3N\n'
  exit 0
fi
command -p date "$@"
EOF
  chmod 0755 "$timerstub/date"
  timer_count="$d/timer_count"
  : > "$timer_count"
  A2A_PLAIN=1 TIMER_COUNT_FILE="$timer_count" PATH="$timerstub:$PATH" \
    "$timerbin/a2a" update > "$d/timer.out" 2>&1
  timer_lines=$(wc -l < "$timer_count" | tr -d ' ')
  assert_eq "$timer_lines" "1" "timer probe cache line count"
  assert_eq "$("$timerbin/a2a" --version)" "a2a 9.9.9 (deadbee, 2026-01-02)" "timer update version"

  rm -f "$rel/a2a"
  tmpbin="$d/faildl"
  mkdir -p "$tmpbin"
  cp "$A2A_BIN" "$tmpbin/a2a"
  chmod 0755 "$tmpbin/a2a"
  before=$(sha256sum "$tmpbin/a2a" | awk '{print $1}')
  rc=0
  A2A_PLAIN=1 "$tmpbin/a2a" update > "$d/faildl.out" 2>&1 || rc=$?
  (( rc != 0 )) || die "ux update succeeded despite failed asset download"
  assert_contains "$d/faildl.out" "[!!]"
  assert_contains "$d/faildl.out" "failed to download"
  assert_eq "$(sha256sum "$tmpbin/a2a" | awk '{print $1}')" "$before" "ux binary after failed download"
}

test_17_async_update_check() {
  local d p root rel base port server_pid i ready hash cachehome cachefile
  local out err upbin rc checked_before checked_after
  d=$(mktemp -d "$WORK/t17.XXXXXX")
  root="$d/server"
  rel="$root/test/a2a/releases/download/v9.9.9"
  mkdir -p "$rel" "$root/repos/test/a2a/releases"
  printf '{"tag_name":"v9.9.9"}\n' > "$root/repos/test/a2a/releases/latest"
  write_release_binary "$rel/a2a" "9.9.9"
  hash=$(sha256sum "$rel/a2a" | awk '{print $1}')
  printf '%s  a2a\n' "$hash" > "$rel/SHA256SUMS"

  port=$(pick_port)
  ( cd "$root" || exit 1
    exec python3 -m http.server "$port" --bind 127.0.0.1 > "$d/server.log" 2>&1
  ) &
  server_pid=$!
  printf '%s\n' "$server_pid" >> "$WORK/server.pids"
  MOCK_SERVER_PID="$server_pid"
  trap cleanup_mock EXIT

  base="http://127.0.0.1:${port}"
  ready=0
  for (( i = 0; i < 50; i++ )); do
    if curl -fsS "$base/repos/test/a2a/releases/latest" > /dev/null 2>&1; then
      ready=1
      break
    fi
    sleep 0.1
  done
  assert_eq "$ready" "1" "mock http server readiness (update check)"

  export A2A_REPO="test/a2a"
  export A2A_API_URL="$base"
  export A2A_RELEASE_URL="$base"
  export A2A_RAW_URL="$base/raw"

  cachehome="$d/cache"
  export XDG_CACHE_HOME="$cachehome"
  cachefile="$cachehome/a2a/update_check"

  p="$d/project"
  mkdir -p "$p"
  cd "$p" || exit 1
  "$A2A_BIN" init -y > "$d/init.out" 2>&1

  # 1. normal command populates cache asynchronously without touching stdout
  out="$d/s1.out"
  err="$d/s1.err"
  A2A_NO_UPDATE_CHECK=0 "$A2A_BIN" s < /dev/null > "$out" 2> "$err"
  assert_contains "$out" "wrote"
  assert_not_contains "$out" "update available"
  assert_not_contains "$err" "update available"
  for (( i = 0; i < 100; i++ )); do
    [[ -f "$cachefile" ]] && break
    sleep 0.1
  done
  [[ -f "$cachefile" ]] || die "async update check did not write cache file"
  assert_line_present "$cachefile" "LATEST=9.9.9"
  grep -qE '^CHECKED_AT=[0-9]+$' "$cachefile" || die "cache missing numeric CHECKED_AT"
  checked_before=$(awk 'index($0, "CHECKED_AT=") == 1 { print substr($0, 12); exit }' "$cachefile")

  # 2. next command emits notice on stderr when LATEST > A2A_VERSION
  out="$d/s2.out"
  err="$d/s2.err"
  A2A_NO_UPDATE_CHECK=0 A2A_UPDATE_NOTICE_FORCE=1 "$A2A_BIN" s < /dev/null > "$out" 2> "$err"
  assert_not_contains "$out" "update available"
  assert_contains "$err" "a2a: update available: ${CURRENT_VERSION} -> 9.9.9 (run 'a2a update')"
  checked_after=$(awk 'index($0, "CHECKED_AT=") == 1 { print substr($0, 12); exit }' "$cachefile")
  assert_eq "$checked_after" "$checked_before" "TTL should skip refresh of CHECKED_AT"

  # 3a. no notice when LATEST <= A2A_VERSION
  printf 'CHECKED_AT=%s\nLATEST=0.0.1\n' "$(date +%s)" > "$cachefile"
  err="$d/s3a.err"
  A2A_NO_UPDATE_CHECK=0 A2A_UPDATE_NOTICE_FORCE=1 "$A2A_BIN" s < /dev/null > "$d/s3a.out" 2> "$err"
  assert_not_contains "$err" "update available"

  # 3b. no notice when A2A_NO_UPDATE_CHECK=1
  printf 'CHECKED_AT=%s\nLATEST=9.9.9\n' "$(date +%s)" > "$cachefile"
  err="$d/s3b.err"
  A2A_NO_UPDATE_CHECK=1 A2A_UPDATE_NOTICE_FORCE=1 "$A2A_BIN" s < /dev/null > "$d/s3b.out" 2> "$err"
  assert_not_contains "$err" "update available"

  # 4. successful a2a update refreshes cache so stale notices disappear
  printf 'CHECKED_AT=%s\nLATEST=9.9.9\n' "$(date +%s)" > "$cachefile"
  upbin="$d/upgrade"
  mkdir -p "$upbin"
  cp "$A2A_BIN" "$upbin/a2a"
  chmod 0755 "$upbin/a2a"
  rc=0
  A2A_NO_UPDATE_CHECK=0 A2A_PLAIN=1 "$upbin/a2a" update > "$d/update.out" 2>&1 || rc=$?
  assert_eq "$rc" "0" "update exit code"
  assert_eq "$("$upbin/a2a" --version)" "a2a 9.9.9 (deadbee, 2026-01-02)" "update upgraded version"
  assert_line_present "$cachefile" "LATEST=9.9.9"
  err="$d/s4.err"
  A2A_NO_UPDATE_CHECK=0 A2A_UPDATE_NOTICE_FORCE=1 "$upbin/a2a" s < /dev/null > "$d/s4.out" 2> "$err"
  assert_not_contains "$err" "update available"

  # 4b. update --check up to date refreshes a stale cache as well
  printf 'CHECKED_AT=%s\nLATEST=10.0.0\n' "$(date +%s)" > "$cachefile"
  rc=0
  A2A_NO_UPDATE_CHECK=0 "$upbin/a2a" update --check > "$d/check.out" 2>&1 || rc=$?
  assert_eq "$rc" "0" "up-to-date update --check exit code"
  assert_line_present "$cachefile" "LATEST=9.9.9"
  err="$d/s4b.err"
  A2A_NO_UPDATE_CHECK=0 A2A_UPDATE_NOTICE_FORCE=1 "$upbin/a2a" s < /dev/null > "$d/s4b.out" 2> "$err"
  assert_not_contains "$err" "update available"
}

test_18_prompt_change_notice() {
  local d root rel base port server_pid i ready hash
  local modbin samebin out err cache1 cache2 cache3 p
  local current_agent prompt_state
  d=$(mktemp -d "$WORK/t18.XXXXXX")
  root="$d/server"
  rel="$root/test/a2a/releases/download/v9.9.9"
  mkdir -p "$rel" "$root/repos/test/a2a/releases"
  mkdir -p "$root/raw/test/a2a/main/bin" "$root/raw/test/a2a/main/prompts"
  cp "$A2A_BIN" "$root/raw/test/a2a/main/bin/a2a"
  cp "$REPO_ROOT/prompts/RULES.md" "$root/raw/test/a2a/main/prompts/RULES.md"
  printf '{"tag_name":"v9.9.9"}\n' > "$root/repos/test/a2a/releases/latest"

  port=$(pick_port)
  ( cd "$root" || exit 1
    exec python3 -m http.server "$port" --bind 127.0.0.1 > "$d/server.log" 2>&1
  ) &
  server_pid=$!
  printf '%s\n' "$server_pid" >> "$WORK/server.pids"
  MOCK_SERVER_PID="$server_pid"
  trap cleanup_mock EXIT

  base="http://127.0.0.1:${port}"
  ready=0
  for (( i = 0; i < 50; i++ )); do
    if curl -fsS "$base/repos/test/a2a/releases/latest" > /dev/null 2>&1; then
      ready=1
      break
    fi
    sleep 0.1
  done
  assert_eq "$ready" "1" "mock http server readiness (prompt notice)"

  export A2A_REPO="test/a2a"
  export A2A_API_URL="$base"
  export A2A_RELEASE_URL="$base"
  export A2A_RAW_URL="$base/raw"

  # 1. release with modified agent prompt only -> warning mentions a2a agent only
  write_release_binary "$rel/a2a" "9.9.9"
  sed -i 's/You are the strict A2A Executor Agent\./You are the strict A2A Executor Agent (revised)./' "$rel/a2a"
  chmod 0755 "$rel/a2a"
  hash=$(sha256sum "$rel/a2a" | awk '{print $1}')
  printf '%s  a2a\n' "$hash" > "$rel/SHA256SUMS"

  modbin="$d/modup"
  mkdir -p "$modbin"
  cp "$A2A_BIN" "$modbin/a2a"
  chmod 0755 "$modbin/a2a"
  cache1="$d/cache1"
  out="$d/update_agent.out"
  XDG_CACHE_HOME="$cache1" A2A_PLAIN=1 A2A_NO_UPDATE_CHECK=0 \
    "$modbin/a2a" update > "$out" 2>&1
  assert_eq "$("$modbin/a2a" --version)" "a2a 9.9.9 (deadbee, 2026-01-02)" "prompt notice upgraded version"
  assert_contains "$out" "system prompt changed"
  assert_contains "$out" "a2a agent"
  assert_not_contains "$out" "a2a leader"
  prompt_state="$cache1/a2a/prompt_state"
  [[ -f "$prompt_state" ]] || die "update did not write prompt_state"
  current_agent=$(A2A_NO_UPDATE_CHECK=1 "$modbin/a2a" --no-clip --plain agent 2>/dev/null | sha256sum | awk '{print $1}')
  assert_line_present "$prompt_state" "AGENT_SHA=$current_agent"
  assert_not_contains "$prompt_state" "LEADER_SHA"

  # 2. release with identical prompts -> no prompt-change warning
  write_release_binary "$rel/a2a" "9.9.9"
  hash=$(sha256sum "$rel/a2a" | awk '{print $1}')
  printf '%s  a2a\n' "$hash" > "$rel/SHA256SUMS"
  samebin="$d/sameup"
  mkdir -p "$samebin"
  cp "$A2A_BIN" "$samebin/a2a"
  chmod 0755 "$samebin/a2a"
  cache2="$d/cache2"
  out="$d/update_same.out"
  XDG_CACHE_HOME="$cache2" A2A_PLAIN=1 A2A_NO_UPDATE_CHECK=0 \
    "$samebin/a2a" update > "$out" 2>&1
  assert_eq "$("$samebin/a2a" --version)" "a2a 9.9.9 (deadbee, 2026-01-02)" "same-prompt upgraded version"
  assert_not_contains "$out" "system prompt changed"
  assert_not_contains "$out" "a2a agent"
  assert_not_contains "$out" "a2a leader"
  prompt_state="$cache2/a2a/prompt_state"
  [[ -f "$prompt_state" ]] || die "same-prompt update did not write prompt_state"
  current_agent=$(A2A_NO_UPDATE_CHECK=1 "$samebin/a2a" --no-clip --plain agent 2>/dev/null | sha256sum | awk '{print $1}')
  assert_line_present "$prompt_state" "AGENT_SHA=$current_agent"
  assert_not_contains "$prompt_state" "LEADER_SHA"

  # 3. out-of-band upgrade -> one-time stderr warning, then silent
  p="$d/project"
  mkdir -p "$p"
  cd "$p" || exit 1
  "$A2A_BIN" init -y > "$d/init.out" 2>&1
  current_agent=$(A2A_NO_UPDATE_CHECK=1 "$A2A_BIN" --no-clip --plain agent 2>/dev/null | sha256sum | awk '{print $1}')
  cache3="$d/cache3"
  mkdir -p "$cache3/a2a"
  prompt_state="$cache3/a2a/prompt_state"
  printf 'AGENT_SHA=%s\n' "0000000000000000000000000000000000000000000000000000000000000000" > "$prompt_state"

  err="$d/oob1.err"
  XDG_CACHE_HOME="$cache3" A2A_NO_UPDATE_CHECK=0 A2A_UPDATE_NOTICE_FORCE=1 \
    "$A2A_BIN" s < /dev/null > "$d/oob1.out" 2> "$err"
  assert_contains "$err" "system prompt changed"
  assert_contains "$err" "a2a agent"
  assert_not_contains "$err" "a2a leader"
  assert_line_present "$prompt_state" "AGENT_SHA=$current_agent"
  assert_not_contains "$prompt_state" "LEADER_SHA"

  err="$d/oob2.err"
  XDG_CACHE_HOME="$cache3" A2A_NO_UPDATE_CHECK=0 A2A_UPDATE_NOTICE_FORCE=1 \
    "$A2A_BIN" s < /dev/null > "$d/oob2.out" 2> "$err"
  assert_not_contains "$err" "system prompt changed"
  assert_not_contains "$err" "a2a agent"
  assert_not_contains "$err" "a2a leader"
}

test_19_build_standalone_and_raw_install() {
  local d root buildbin standalone work st_out rawbin rawout riwork rc line
  d=$(mktemp -d "$WORK/t19.XXXXXX")

  mkdir -p "$d/built"
  buildbin="$d/built/a2a"
  "$REPO_ROOT/scripts/build.sh" --out "$buildbin" > "$d/build.out" 2>&1
  [[ -x "$buildbin" ]] || die "scripts/build.sh did not produce executable output"
  assert_contains "$buildbin" "# __A2A_EMBEDDED_RULES_START__"
  assert_contains "$buildbin" "# __A2A_EMBEDDED_RULES_END__"
  assert_contains "$buildbin" "cat <<'__A2A_RULES_EOF__'"

  standalone="$d/standalone"
  work="$d/standalone_work"
  mkdir -p "$standalone" "$work"
  cp "$buildbin" "$standalone/a2a"
  chmod 0755 "$standalone/a2a"
  [[ ! -e "$standalone/prompts/RULES.md" ]] || die "standalone dir unexpectedly has prompts/RULES.md"
  [[ ! -e "$d/prompts/RULES.md" ]] || die "isolated parent unexpectedly has prompts/RULES.md"
  st_out="$d/standalone_s.out"
  ( cd "$work" && A2A_NO_CLIP=1 A2A_NO_UPDATE_CHECK=1 "$standalone/a2a" --plain s < /dev/null > "$st_out" 2> "$d/standalone_s.err" )
  [[ -f "$work/.a2a/out/bundle_0.txt" ]] || die "standalone start did not write bundle_0.txt"
  while IFS= read -r line || [[ -n "$line" ]]; do
    [[ -n "$line" ]] || continue
    assert_contains "$work/.a2a/out/bundle_0.txt" "$line"
  done < "$REPO_ROOT/prompts/RULES.md"
  assert_contains "$work/.a2a/out/bundle_0.txt" "=== LIVE GIT STATE ==="
  assert_contains "$work/.a2a/out/bundle_0.txt" "gh repo edit"
  assert_contains "$work/.a2a/out/bundle_0.txt" "standard repository badges (CI, Release, License, runtime)"
  assert_contains "$work/.a2a/out/bundle_0.txt" "whenever \`README.md\` changes"
  assert_contains "$work/.a2a/out/bundle_0.txt" "centered hero header"
  assert_contains "$work/.a2a/out/bundle_0.txt" "dedicated, never-merged top-level sections"
  assert_contains "$work/.a2a/out/bundle_0.txt" "Adaptive per-project judgment"
  assert_contains "$work/.a2a/out/bundle_0.txt" "Clean BiDi / RTL readability"
  assert_contains "$st_out" "Zero-Ops Leader session"
  assert_contains "$st_out" ".a2a/out/bundle_0.txt"
  assert_contains "$st_out" "Read .a2a/out/bundle_0.txt FIRST"
  assert_not_contains "$st_out" "gh repo edit"

  # Dev-mode binary without sibling prompts/RULES.md must fail clearly.
  mkdir -p "$d/devnode"
  cp "$A2A_BIN" "$d/devnode/a2a"
  chmod 0755 "$d/devnode/a2a"
  rc=0
  ( cd "$d/devnode" && A2A_NO_CLIP=1 A2A_NO_UPDATE_CHECK=1 ./a2a --plain s < /dev/null > "$d/dev_s.out" 2> "$d/dev_s.err" ) || rc=$?
  (( rc != 0 )) || die "dev binary without prompts/RULES.md should fail"
  assert_contains "$d/dev_s.err" "missing global rules"
  assert_not_contains "$d/dev_s.out" "wrote .a2a/out/bundle_0.txt"
  [[ ! -e "$d/devnode/.a2a/out/bundle_0.txt" ]] || die "dev failure should not create bundle_0.txt"
  assert_eq "$(find "$d/devnode/.a2a/out" -maxdepth 1 -name '.bundle_0.*' -print)" "" "dev failure leftover bundle temp"

  # install.sh raw-branch fallback embeds prompts/RULES.md.
  root="$d/server"
  mkdir -p "$root/raw/test/a2a/raw-branch/bin" "$root/raw/test/a2a/raw-branch/prompts"
  cp "$A2A_BIN" "$root/raw/test/a2a/raw-branch/bin/a2a"
  cp "$REPO_ROOT/prompts/RULES.md" "$root/raw/test/a2a/raw-branch/prompts/RULES.md"
  local port server_pid i ready base
  port=$(pick_port)
  ( cd "$root" || exit 1
    exec python3 -m http.server "$port" --bind 127.0.0.1 > "$d/server.log" 2>&1
  ) &
  server_pid=$!
  printf '%s\n' "$server_pid" >> "$WORK/server.pids"
  MOCK_SERVER_PID="$server_pid"
  trap cleanup_mock EXIT
  base="http://127.0.0.1:${port}"
  ready=0
  for (( i = 0; i < 50; i++ )); do
    if curl -fsS "$base/raw/test/a2a/raw-branch/prompts/RULES.md" > /dev/null 2>&1; then
      ready=1
      break
    fi
    sleep 0.1
  done
  assert_eq "$ready" "1" "raw mock http server readiness"

  A2A_REPO="test/a2a" A2A_API_URL="$base" A2A_RELEASE_URL="$base" A2A_RAW_URL="$base/raw" \
    "$INSTALL_SH" --dir "$d/rawinstalled" --ref raw-branch > "$d/raw_install.out" 2>&1
  rawbin="$d/rawinstalled/a2a"
  [[ -x "$rawbin" ]] || die "raw install did not install executable a2a"
  [[ ! -e "$d/rawinstalled/prompts/RULES.md" ]] || die "raw install left prompts/RULES.md"
  assert_contains "$rawbin" "gh repo edit"
  assert_contains "$rawbin" "standard repository badges (CI, Release, License, runtime)"
  assert_contains "$rawbin" "Clean BiDi / RTL readability"
  local leftovers
  leftovers=$(find "$d/rawinstalled" -maxdepth 1 -name '.a2a-*' -print)
  assert_eq "$leftovers" "" "raw install temp leftovers"

  riwork="$d/rawinstalled_work"
  mkdir -p "$riwork"
  rawout="$d/raw_s.out"
  ( cd "$riwork" && A2A_NO_CLIP=1 A2A_NO_UPDATE_CHECK=1 "$rawbin" --plain s < /dev/null > "$rawout" 2> "$d/raw_s.err" )
  [[ -f "$riwork/.a2a/out/bundle_0.txt" ]] || die "raw install start did not write bundle_0.txt"
  while IFS= read -r line || [[ -n "$line" ]]; do
    [[ -n "$line" ]] || continue
    assert_contains "$riwork/.a2a/out/bundle_0.txt" "$line"
  done < "$REPO_ROOT/prompts/RULES.md"
  assert_contains "$rawout" "Zero-Ops"
  assert_contains "$rawout" ".a2a/out/bundle_0.txt"
  assert_not_contains "$rawout" "gh repo edit"
}

test_20_live_git_state_and_bundle_zero() {
  local d p stub clip_out out lines short
  d=$(mktemp -d "$WORK/t20.XXXXXX")
  p="$d/project"
  mkdir -p "$p"
  cd "$p" || exit 1

  "$A2A_BIN" init -y > "$d/init.out" 2>&1
  printf 'HELLO\n' > a.txt
  git add -A
  git commit -q -m "initial commit"
  git tag v0.2.1

  "$A2A_BIN" start < /dev/null > "$d/start_fresh.out" 2>&1
  [[ -f .a2a/out/bundle_0.txt ]] || die "start did not write bundle_0.txt"
  assert_contains .a2a/out/bundle_0.txt "=== LIVE GIT STATE ==="
  assert_contains .a2a/out/bundle_0.txt "Working Tree: clean"
  assert_contains .a2a/out/bundle_0.txt "Tags at HEAD: v0.2.1"
  assert_contains .a2a/out/bundle_0.txt "Latest Tag: v0.2.1"
  assert_contains .a2a/out/bundle_0.txt "STATE.md: fresh (updated at HEAD)"
  assert_contains .a2a/out/bundle_0.txt "Recent Commits (last 5):"
  short=$(git rev-parse --short HEAD)
  assert_contains .a2a/out/bundle_0.txt "  - ${short} "
  assert_contains .a2a/out/bundle_0.txt "initial commit"

  printf 'SECOND\n' >> a.txt
  git add -A
  git commit -q -m "second commit"
  "$A2A_BIN" start < /dev/null > "$d/start_stale.out" 2>&1
  assert_contains .a2a/out/bundle_0.txt "STATE.md: stale (1 commit(s) behind HEAD; last updated at "
  assert_contains .a2a/out/bundle_0.txt "Tags at HEAD: none"
  assert_contains .a2a/out/bundle_0.txt "Latest Tag: v0.2.1"

  printf 'DIRTY\n' >> a.txt
  printf '\n- dirty state edit\n' >> .a2a/STATE.md
  "$A2A_BIN" start < /dev/null > "$d/start_dirty.out" 2>&1
  assert_contains .a2a/out/bundle_0.txt "Working Tree: dirty"
  assert_contains .a2a/out/bundle_0.txt "STATE.md: modified (uncommitted changes)"

  stub="$d/bin"
  mkdir -p "$stub"
  cat > "$stub/wl-copy" <<'EOF'
#!/usr/bin/env bash
cat > "$CLIP_STUB_OUT"
EOF
  chmod 0755 "$stub/wl-copy"
  clip_out="$d/s.clip"
  out="$d/s_clip.out"
  env -u A2A_NO_CLIP A2A_COLOR=never PATH="$stub:$PATH" WAYLAND_DISPLAY=wayland-0 CLIP_STUB_OUT="$clip_out" \
    "$A2A_BIN" s < /dev/null > "$out" 2> "$d/s_clip.err"
  [[ -s "$clip_out" ]] || die "s did not write clipboard prompt"
  lines=$(wc -l < "$clip_out" | tr -d ' ')
  (( lines > 0 && lines <= 6 )) || die "clipboard prompt not concise: $lines line(s)"
  assert_contains "$clip_out" "Zero-Ops Leader session (Repo: project)."
  assert_contains "$clip_out" ".a2a/out/bundle_0.txt"
  assert_contains "$clip_out" "Read .a2a/out/bundle_0.txt FIRST"
  assert_contains "$clip_out" "strictly follow every rule, role, and @A2A schema defined in it"
  assert_contains "$clip_out" "Live git state and actual code always supersede .a2a/STATE.md if stale."
  assert_not_contains "$clip_out" "Gitmoji Conventional Commits"
  assert_not_contains "$clip_out" "prompts/RULES.md"
}

FAILED=0

run_test() {
  local name="$1"
  shift
  local rc
  set +e
  ( set -euo pipefail; "$@" )
  rc=$?
  set -e
  if (( rc == 0 )); then
    printf 'PASS: %s\n' "$name"
  else
    printf 'FAIL: %s\n' "$name"
    FAILED=$((FAILED + 1))
  fi
}

run_test "01 version metadata and check" test_01_version_and_check
run_test "02 start auto-init and idempotent init" test_02_start_auto_init_and_init_idempotent
run_test "03 stack auto-detection" test_03_stack_detection
run_test "04a start exclusions and ordering" test_04_start_exclusions_and_order
run_test "04b start part splitting" test_04_start_part_splitting
run_test "05 review dirty and clean tree" test_05_review
run_test "06 start incremental changed and since" test_06_start_incremental
run_test "07 checkpoint and agent prompts" test_07_checkpoint_and_agent
run_test "08 install and update end-to-end" test_08_install_and_update_e2e
run_test "09 config and MAX_SIZE precedence" test_09_config_and_max_size
run_test "10 help, check, and UI policy" test_10_help_check_and_ui
run_test "11 size errors and help color" test_11_size_errors_and_help_color
run_test "12 short aliases" test_12_short_aliases
run_test "13 dedicated help and strict argument validation" test_13_help_and_strict_args
run_test "14 clipboard feedback" test_14_clipboard_feedback
run_test "15 clean out, padding, and skips" test_15_clean_out_padding_and_skips
run_test "16 update progress UX" test_16_update_progress_ux
run_test "17 async update check and notice" test_17_async_update_check
run_test "18 prompt change notice" test_18_prompt_change_notice
run_test "19 build standalone and raw install embed rules" test_19_build_standalone_and_raw_install
run_test "20 live git state and bundle zero" test_20_live_git_state_and_bundle_zero

if (( FAILED > 0 )); then
  printf '%d test(s) failed\n' "$FAILED" >&2
  exit 1
fi
printf 'All tests passed\n'
