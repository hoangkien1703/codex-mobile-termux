#!/usr/bin/env bash
set -Eeuo pipefail

PROJECT_DIR="$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)"
TEST_ROOT="$(mktemp -d)"
trap 'rm -rf "$TEST_ROOT"' EXIT

MOCK_BIN="$TEST_ROOT/mock-bin"
TEST_HOME="$TEST_ROOT/home"
TEST_PREFIX="$TEST_ROOT/prefix"
LOG="$TEST_ROOT/install.log"
mkdir -p "$MOCK_BIN" "$TEST_HOME" "$TEST_PREFIX/bin"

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

chmod +x "$MOCK_BIN/pkg" "$MOCK_BIN/npm"
export PATH="$MOCK_BIN:$PATH" LOG

printf '%s\n' '#!/usr/bin/env bash' 'printf old-codex' \
  > "$TEST_PREFIX/bin/codex"
chmod +x "$TEST_PREFIX/bin/codex"

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  exit 1
}

run_installer() {
  HOME="$TEST_HOME" PREFIX="$TEST_PREFIX" CODEX_MOBILE_TESTING=1 \
    CODEX_MOBILE_ARCH=aarch64 \
    CODEX_TERMUX_VERSION="${1:-next}" node "$PROJECT_DIR/npm-bin/install.js"
}

node "$PROJECT_DIR/npm-bin/install.js" --help | \
  grep -F 'uninstall [--purge]' >/dev/null || fail 'npm command help is missing'

if HOME="$TEST_HOME" PREFIX="$TEST_PREFIX" CODEX_MOBILE_TESTING=1 \
  node "$PROJECT_DIR/npm-bin/install.js" uninstal >/dev/null 2>&1; then
  fail 'unknown npm command should fail'
fi

run_installer 9.9.9 >/dev/null
[[ -x "$TEST_PREFIX/bin/codex-mobile" ]] || fail 'start launcher not installed'
[[ -x "$TEST_PREFIX/bin/codex-mobile-resume" ]] || fail 'resume launcher not installed'
[[ -L "$TEST_PREFIX/bin/codex" ]] || fail 'codex command symlink not installed'
[[ "$(readlink "$TEST_PREFIX/bin/codex")" == "codex-mobile" ]] || fail 'codex command points to the wrong launcher'
[[ -x "$TEST_PREFIX/bin/codex.codex-mobile-backup" ]] || fail 'existing codex command not backed up'
[[ -x "$TEST_HOME/.shortcuts/Codex Mobile" ]] || fail 'Widget launcher not installed'
[[ -x "$TEST_HOME/.local/codex-termux/node_modules/@mmmbuto/codex-cli-termux/bin/codex" ]] || fail 'native package not installed'
grep -F '@mmmbuto/codex-cli-termux@9.9.9' "$LOG" >/dev/null || fail 'version override not passed to npm'

# Reinstalling must remain successful and refresh the same files.
run_installer >/dev/null

if HOME="$TEST_HOME" PREFIX="$TEST_PREFIX" CODEX_MOBILE_TESTING=1 \
  CODEX_MOBILE_ARCH=x86_64 bash "$PROJECT_DIR/install.sh" >/dev/null 2>&1; then
  fail 'unsupported architecture should fail'
fi

if HOME="$TEST_HOME" PREFIX="$TEST_PREFIX" CODEX_MOBILE_TESTING=1 \
  node "$PROJECT_DIR/npm-bin/install.js" uninstall --pruge >/dev/null 2>&1; then
  fail 'unknown uninstall option should fail'
fi

HOME="$TEST_HOME" PREFIX="$TEST_PREFIX" CODEX_MOBILE_TESTING=1 \
  node "$PROJECT_DIR/npm-bin/install.js" uninstall >/dev/null
[[ ! -e "$TEST_PREFIX/bin/codex-mobile" ]] || fail 'launcher not removed'
[[ -x "$TEST_PREFIX/bin/codex" ]] || fail 'previous codex command not restored'
[[ ! -e "$TEST_PREFIX/bin/codex.codex-mobile-backup" ]] || fail 'codex backup not consumed'
grep -F 'old-codex' "$TEST_PREFIX/bin/codex" >/dev/null || fail 'restored codex command is incorrect'
[[ -d "$TEST_HOME/.local/codex-termux" ]] || fail 'runtime removed without --purge'

HOME="$TEST_HOME" PREFIX="$TEST_PREFIX" CODEX_MOBILE_TESTING=1 \
  node "$PROJECT_DIR/npm-bin/install.js" uninstall --purge >/dev/null
[[ ! -e "$TEST_HOME/.local/codex-termux" ]] || fail 'runtime not purged'

printf '%s\n' 'Installer tests passed.'
