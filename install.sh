#!/data/data/com.termux/files/usr/bin/bash
set -Eeuo pipefail

PROJECT_DIR="$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)"
CODEX_INSTALL_ROOT="$HOME/.local/codex-termux"
CODEX_TERMUX_VERSION="${CODEX_TERMUX_VERSION:-latest}"
CODEX_PACKAGE="@mmmbuto/codex-cli-termux@$CODEX_TERMUX_VERSION"
ARCH="${CODEX_MOBILE_ARCH:-$(uname -m)}"

if [[ "${CODEX_MOBILE_TESTING:-0}" != "1" ]]; then
  if [[ -z "${PREFIX:-}" ]] || ! command -v pkg >/dev/null 2>&1; then
    printf '%s\n' 'This installer must be run inside Termux.' >&2
    exit 1
  fi
fi

if [[ -z "${PREFIX:-}" ]]; then
  printf '%s\n' 'PREFIX is not set; run this script inside Termux.' >&2
  exit 1
fi

CODEX_COMMAND="$PREFIX/bin/codex"
CODEX_COMMAND_BACKUP="$PREFIX/bin/codex.codex-mobile-backup"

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

backup_codex_command=0
if [[ -e "$CODEX_COMMAND" || -L "$CODEX_COMMAND" ]]; then
  if [[ ! -L "$CODEX_COMMAND" ]] || \
     [[ "$(readlink "$CODEX_COMMAND")" != "codex-mobile" ]]; then
    if [[ -e "$CODEX_COMMAND_BACKUP" || -L "$CODEX_COMMAND_BACKUP" ]]; then
      printf 'Cannot install %s because both it and backup %s already exist.\n' \
        "$CODEX_COMMAND" "$CODEX_COMMAND_BACKUP" >&2
      exit 1
    fi
    backup_codex_command=1
  fi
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

if ((backup_codex_command)); then
  mv "$CODEX_COMMAND" "$CODEX_COMMAND_BACKUP"
  printf 'Backed up the existing codex command to %s.\n' "$CODEX_COMMAND_BACKUP"
fi

if ! ln -sfn codex-mobile "$CODEX_COMMAND"; then
  printf 'Unable to install the codex command at %s.\n' "$CODEX_COMMAND" >&2
  if ((backup_codex_command)); then
    rm -f "$CODEX_COMMAND"
    if mv "$CODEX_COMMAND_BACKUP" "$CODEX_COMMAND"; then
      printf '%s\n' 'The previous codex command was restored.' >&2
    else
      printf 'Restore failed; the previous command remains at %s.\n' \
        "$CODEX_COMMAND_BACKUP" >&2
    fi
  fi
  exit 1
fi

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
printf '%s\n' 'Authenticate: codex login --device-auth'
printf '%s\n' 'Start Codex:  codex'
printf '%s\n' 'Resume last:  codex-mobile-resume'
printf '%s\n' 'Widget shortcuts were added under ~/.shortcuts (Termux:Widget app required).'
