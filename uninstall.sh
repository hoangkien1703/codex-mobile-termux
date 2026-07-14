#!/data/data/com.termux/files/usr/bin/bash
set -Eeuo pipefail

if [[ -z "${PREFIX:-}" ]]; then
  printf '%s\n' 'PREFIX is not set; run this script inside Termux.' >&2
  exit 1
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
