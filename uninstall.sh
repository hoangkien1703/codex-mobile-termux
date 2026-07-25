#!/data/data/com.termux/files/usr/bin/bash
set -Eeuo pipefail

if [[ -z "${PREFIX:-}" ]]; then
  printf '%s\n' 'PREFIX is not set; run this script inside Termux.' >&2
  exit 1
fi

CODEX_COMMAND="$PREFIX/bin/codex"
CODEX_COMMAND_BACKUP="$PREFIX/bin/codex.codex-mobile-backup"

if [[ -L "$CODEX_COMMAND" ]] && \
   [[ "$(readlink "$CODEX_COMMAND")" == "codex-mobile" ]]; then
  rm -f "$CODEX_COMMAND"
fi

if [[ ! -e "$CODEX_COMMAND" && ! -L "$CODEX_COMMAND" ]] && \
   [[ -e "$CODEX_COMMAND_BACKUP" || -L "$CODEX_COMMAND_BACKUP" ]]; then
  mv "$CODEX_COMMAND_BACKUP" "$CODEX_COMMAND"
  printf '%s\n' 'The previous codex command was restored.'
fi

rm -f \
  "$PREFIX/bin/codex-mobile" \
  "$PREFIX/bin/codex-mobile-resume" \
  "$HOME/.shortcuts/Codex Mobile" \
  "$HOME/.shortcuts/Codex Mobile Resume"

if [[ "${1:-}" == "--purge" ]]; then
  rm -rf "$HOME/.local/codex-termux"
  printf '%s\n' 'Launchers, shortcuts, and the Termux-native Codex package were removed.'
else
  printf '%s\n' 'Launchers and shortcuts were removed.'
  printf '%s\n' 'The runtime remains in ~/.local/codex-termux; use --purge to remove it too.'
fi

printf '%s\n' 'Your Codex settings and credentials under ~/.codex were not removed.'
