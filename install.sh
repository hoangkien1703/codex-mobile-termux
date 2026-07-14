#!/data/data/com.termux/files/usr/bin/bash
set -Eeuo pipefail

PROJECT_DIR="$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)"
CODEX_INSTALL_ROOT="$HOME/.local/codex-termux"
CODEX_TERMUX_VERSION="${CODEX_TERMUX_VERSION:-next}"
CODEX_PACKAGE="@mmmbuto/codex-cli-termux@$CODEX_TERMUX_VERSION"
ARCH="${CODEX_MOBILE_ARCH:-$(uname -m)}"

if [[ "${CODEX_MOBILE_TESTING:-0}" != "1" ]]; then
  if [[ -z "${PREFIX:-}" ]] || ! command -v pkg >/dev/null 2>&1; then
    printf '%s\n' 'This installer must be run inside Termux.' >&2
    exit 1
  fi
fi

case "$ARCH" in
  aarch64|arm64) ;;
  *)
    printf 'Unsupported architecture: %s (ARM64/aarch64 is required).\n' "$ARCH" >&2
    exit 1
    ;;
esac

if [[ ! -f "$PROJECT_DIR/bin/codex-mobile" ]] || \
   [[ ! -f "$PROJECT_DIR/bin/codex-mobile-resume" ]]; then
  printf '%s\n' 'Launcher files are missing. Clone the complete repository and try again.' >&2
  exit 1
fi

printf '%s\n' 'Installing Termux dependencies...'
pkg install -y nodejs-lts tmux termux-api

printf 'Installing %s into %s...\n' "$CODEX_PACKAGE" "$CODEX_INSTALL_ROOT"
mkdir -p "$CODEX_INSTALL_ROOT"
npm install --prefix "$CODEX_INSTALL_ROOT" --omit=dev "$CODEX_PACKAGE"

native_launcher="$CODEX_INSTALL_ROOT/node_modules/@mmmbuto/codex-cli-termux/bin/codex"
if [[ ! -x "$native_launcher" ]]; then
  printf 'Installation finished without an executable launcher at %s\n' "$native_launcher" >&2
  exit 1
fi

install -m 755 "$PROJECT_DIR/bin/codex-mobile" "$PREFIX/bin/codex-mobile"
install -m 755 "$PROJECT_DIR/bin/codex-mobile-resume" "$PREFIX/bin/codex-mobile-resume"

mkdir -p "$HOME/.shortcuts"
# Keep PREFIX and positional arguments literal for evaluation by the Widget.
# shellcheck disable=SC2016
printf '%s\n' \
  '#!/data/data/com.termux/files/usr/bin/bash' \
  'exec "${PREFIX:-/data/data/com.termux/files/usr}/bin/codex-mobile" "$@"' \
  > "$HOME/.shortcuts/Codex Mobile"
# shellcheck disable=SC2016
printf '%s\n' \
  '#!/data/data/com.termux/files/usr/bin/bash' \
  'exec "${PREFIX:-/data/data/com.termux/files/usr}/bin/codex-mobile-resume" "$@"' \
  > "$HOME/.shortcuts/Codex Mobile Resume"
chmod 700 "$HOME/.shortcuts/Codex Mobile" "$HOME/.shortcuts/Codex Mobile Resume"

printf '\n%s\n' 'Installation complete.'
printf '%s\n' 'Authenticate: codex-mobile login --device-auth'
printf '%s\n' 'Start Codex:  codex-mobile'
printf '%s\n' 'Resume last:  codex-mobile-resume'
printf '%s\n' 'Widget shortcuts were added under ~/.shortcuts (Termux:Widget app required).'
