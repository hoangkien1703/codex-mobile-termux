#!/usr/bin/env bash
set -Eeuo pipefail

PROJECT_DIR="$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)"
TEST_ROOT="$(mktemp -d)"
trap 'rm -rf "$TEST_ROOT"' EXIT

MOCK_BIN="$TEST_ROOT/bin"
LOG="$TEST_ROOT/calls.log"
NATIVE="$TEST_ROOT/codex-native"
mkdir -p "$MOCK_BIN"

cat > "$NATIVE" <<'EOF'
#!/usr/bin/env bash
printf 'native:%s\n' "$*" >> "$LOG"
EOF

cat > "$MOCK_BIN/tmux" <<'EOF'
#!/usr/bin/env bash
printf 'tmux:%s\n' "$*" >> "$LOG"
if [[ "$1" == "has-session" ]]; then
  exit "${MOCK_HAS_SESSION:-1}"
fi
EOF

cat > "$MOCK_BIN/termux-wake-lock" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' 'wake-lock' >> "$LOG"
EOF

chmod +x "$NATIVE" "$MOCK_BIN/tmux" "$MOCK_BIN/termux-wake-lock"
export PATH="$MOCK_BIN:$PATH" LOG

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  exit 1
}

assert_log() {
  if ! grep -F -- "$1" "$LOG" >/dev/null; then
    printf '%s\n' 'Recorded calls:' >&2
    sed 's/^/  /' "$LOG" >&2
    fail "missing log line: $1"
  fi
}

: > "$LOG"
TMUX=inside CODEX_NATIVE="$NATIVE" \
  bash "$PROJECT_DIR/bin/codex-mobile" "Review this repo"
assert_log 'wake-lock'
assert_log 'native:--no-alt-screen -c tui.animations=false Review this repo'

: > "$LOG"
env -u TMUX CODEX_NATIVE="$NATIVE" MOCK_HAS_SESSION=1 \
  bash "$PROJECT_DIR/bin/codex-mobile" --model test-model
assert_log "tmux:new-session -s codex -- $NATIVE --no-alt-screen -c tui.animations=false --model test-model"

: > "$LOG"
env -u TMUX CODEX_NATIVE="$NATIVE" MOCK_HAS_SESSION=0 \
  bash "$PROJECT_DIR/bin/codex-mobile"
assert_log 'tmux:attach-session -t =codex'

: > "$LOG"
TMUX=inside CODEX_NATIVE="$NATIVE" \
  bash "$PROJECT_DIR/bin/codex-mobile-resume" --model test-model
assert_log 'native:--no-alt-screen -c tui.animations=false resume --last --model test-model'

if CODEX_NATIVE="$TEST_ROOT/missing" \
  bash "$PROJECT_DIR/bin/codex-mobile" 2>/dev/null; then
  fail 'missing native launcher should fail'
fi

printf '%s\n' 'Launcher tests passed.'
