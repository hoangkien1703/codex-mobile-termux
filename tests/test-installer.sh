#!/usr/bin/env bash
set -Eeuo pipefail

PROJECT_DIR="$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)"
TEST_ROOT="$(mktemp -d)"
trap 'rm -rf "$TEST_ROOT"' EXIT

MOCK_BIN="$TEST_ROOT/mock-bin"
REAL_LN="$(command -v ln)"
mkdir -p "$MOCK_BIN"

cat > "$MOCK_BIN/pkg" <<'EOF'
#!/usr/bin/env bash
printf 'pkg:%s\n' "$*" >> "$LOG"
EOF

cat > "$MOCK_BIN/npm" <<'EOF'
#!/usr/bin/env bash
printf 'npm:%s\n' "$*" >> "$LOG"
prefix=''
while (($#)); do
  if [[ "$1" == '--prefix' ]]; then
    prefix="$2"
    shift 2
  else
    shift
  fi
done
native="$prefix/node_modules/@mmmbuto/codex-cli-termux/bin/codex"
mkdir -p "$(dirname -- "$native")"
printf '%s\n' '#!/usr/bin/env bash' 'exit 0' > "$native"
chmod +x "$native"
EOF

cat > "$MOCK_BIN/ln" <<EOF
#!/usr/bin/env bash
if [[ -n "\${MOCK_LN_FAIL_TARGET:-}" ]] && \
   [[ "\${*: -1}" == "\$MOCK_LN_FAIL_TARGET" ]]; then
  exit 1
fi
exec "$REAL_LN" "\$@"
EOF

chmod +x "$MOCK_BIN/pkg" "$MOCK_BIN/npm" "$MOCK_BIN/ln"
export PATH="$MOCK_BIN:$PATH"

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  exit 1
}

new_case() {
  local name="$1"
  CASE_ROOT="$TEST_ROOT/$name"
  TEST_HOME="$CASE_ROOT/home"
  TEST_PREFIX="$CASE_ROOT/prefix"
  LOG="$CASE_ROOT/install.log"
  mkdir -p "$TEST_HOME" "$TEST_PREFIX/bin"
  : > "$LOG"
  export LOG
  unset MOCK_LN_FAIL_TARGET
}

run_installer() {
  HOME="$TEST_HOME" PREFIX="$TEST_PREFIX" CODEX_MOBILE_TESTING=1 \
    CODEX_MOBILE_ARCH=aarch64 CODEX_TERMUX_VERSION="${1:-next}" \
    node "$PROJECT_DIR/npm-bin/install.js"
}

run_uninstaller() {
  HOME="$TEST_HOME" PREFIX="$TEST_PREFIX" CODEX_MOBILE_TESTING=1 \
    node "$PROJECT_DIR/npm-bin/install.js" uninstall "$@"
}

node "$PROJECT_DIR/npm-bin/install.js" --help | \
  grep -F 'uninstall [--purge]' >/dev/null || fail 'npm command help is missing'

new_case invalid-command
if HOME="$TEST_HOME" PREFIX="$TEST_PREFIX" CODEX_MOBILE_TESTING=1 \
  node "$PROJECT_DIR/npm-bin/install.js" uninstal >/dev/null 2>&1; then
  fail 'unknown npm command should fail'
fi

# A fresh installation creates the managed command without a backup.
new_case fresh-install
run_installer 9.9.9 >/dev/null
[[ -x "$TEST_PREFIX/bin/codex-mobile" ]] || fail 'start launcher not installed'
[[ -x "$TEST_PREFIX/bin/codex-mobile-resume" ]] || fail 'resume launcher not installed'
[[ -L "$TEST_PREFIX/bin/codex" ]] || fail 'codex command symlink not installed'
[[ "$(readlink "$TEST_PREFIX/bin/codex")" == "codex-mobile" ]] || \
  fail 'codex command points to the wrong launcher'
[[ ! -e "$TEST_PREFIX/bin/codex.codex-mobile-backup" ]] || \
  fail 'fresh install unexpectedly created a backup'
[[ -x "$TEST_HOME/.shortcuts/Codex Mobile" ]] || fail 'Widget launcher not installed'
[[ -x "$TEST_HOME/.local/codex-termux/node_modules/@mmmbuto/codex-cli-termux/bin/codex" ]] || \
  fail 'native package not installed'
grep -F '@mmmbuto/codex-cli-termux@9.9.9' "$LOG" >/dev/null || \
  fail 'version override not passed to npm'

# Reinstalling must remain successful and refresh the same files.
run_installer >/dev/null
[[ ! -e "$TEST_PREFIX/bin/codex.codex-mobile-backup" ]] || \
  fail 'repeat install unexpectedly created a backup'

# An existing command is backed up and restored by uninstall.
new_case existing-command
printf '%s\n' '#!/usr/bin/env bash' 'printf old-codex' > "$TEST_PREFIX/bin/codex"
chmod +x "$TEST_PREFIX/bin/codex"
run_installer >/dev/null
[[ -x "$TEST_PREFIX/bin/codex.codex-mobile-backup" ]] || \
  fail 'existing codex command not backed up'

run_uninstaller >/dev/null
[[ ! -e "$TEST_PREFIX/bin/codex-mobile" ]] || fail 'launcher not removed'
[[ -x "$TEST_PREFIX/bin/codex" ]] || fail 'previous codex command not restored'
[[ ! -e "$TEST_PREFIX/bin/codex.codex-mobile-backup" ]] || \
  fail 'codex backup not consumed'
grep -F 'old-codex' "$TEST_PREFIX/bin/codex" >/dev/null || \
  fail 'restored codex command is incorrect'
[[ -d "$TEST_HOME/.local/codex-termux" ]] || fail 'runtime removed without --purge'

run_uninstaller --purge >/dev/null
[[ ! -e "$TEST_HOME/.local/codex-termux" ]] || fail 'runtime not purged'

# A command/backup collision fails before downloads or filesystem changes.
new_case collision
printf '%s\n' 'original-command' > "$TEST_PREFIX/bin/codex"
printf '%s\n' 'original-backup' > "$TEST_PREFIX/bin/codex.codex-mobile-backup"
if run_installer >/dev/null 2>&1; then
  fail 'command/backup collision should fail'
fi
[[ ! -s "$LOG" ]] || fail 'collision invoked a package manager'
[[ ! -e "$TEST_PREFIX/bin/codex-mobile" ]] || fail 'collision installed a launcher'
[[ ! -e "$TEST_HOME/.local" ]] || fail 'collision created the runtime directory'
[[ ! -e "$TEST_HOME/.shortcuts" ]] || fail 'collision created shortcuts'
grep -Fx 'original-command' "$TEST_PREFIX/bin/codex" >/dev/null || \
  fail 'collision changed the existing command'
grep -Fx 'original-backup' "$TEST_PREFIX/bin/codex.codex-mobile-backup" >/dev/null || \
  fail 'collision changed the existing backup'

# A failed replacement restores the command that was moved to the backup path.
new_case rollback
printf '%s\n' '#!/usr/bin/env bash' 'printf rollback-codex' > "$TEST_PREFIX/bin/codex"
chmod +x "$TEST_PREFIX/bin/codex"
MOCK_LN_FAIL_TARGET="$TEST_PREFIX/bin/codex"
export MOCK_LN_FAIL_TARGET
if run_installer >/dev/null 2>&1; then
  fail 'failed symlink creation should fail the installer'
fi
unset MOCK_LN_FAIL_TARGET
[[ -x "$TEST_PREFIX/bin/codex" ]] || fail 'rollback did not restore the command'
[[ ! -L "$TEST_PREFIX/bin/codex" ]] || fail 'rollback left a managed symlink'
[[ ! -e "$TEST_PREFIX/bin/codex.codex-mobile-backup" ]] || \
  fail 'rollback left the backup path occupied'
grep -F 'rollback-codex' "$TEST_PREFIX/bin/codex" >/dev/null || \
  fail 'rollback restored the wrong command'

new_case validation
if HOME="$TEST_HOME" PREFIX="$TEST_PREFIX" CODEX_MOBILE_TESTING=1 \
  CODEX_MOBILE_ARCH=x86_64 bash "$PROJECT_DIR/install.sh" >/dev/null 2>&1; then
  fail 'unsupported architecture should fail'
fi

if HOME="$TEST_HOME" PREFIX="$TEST_PREFIX" CODEX_MOBILE_TESTING=1 \
  node "$PROJECT_DIR/npm-bin/install.js" uninstall --pruge >/dev/null 2>&1; then
  fail 'unknown uninstall option should fail'
fi

printf '%s\n' 'Installer tests passed.'
