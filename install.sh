#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
mode=full
case "${1:-}" in
  --configs-only) mode=configs ;;
  --dry-run) mode=dry ;;
  --help) echo 'Usage: ./install.sh [--configs-only|--dry-run]'; exit 0 ;;
  '') ;;
  *) echo "Option inconnue: $1" >&2; exit 2 ;;
esac
if [[ $mode == dry ]]; then
  exec python3 "$ROOT/scripts/install-configs.py" --dry-run
fi
[[ $EUID != 0 ]] || { echo 'Lancer avec votre utilisateur, sans sudo.' >&2; exit 1; }
if [[ $mode == full ]]; then
  "$ROOT/scripts/packages-debian.sh"
fi
wal_binary=$(command -v wal || true)
if [[ -z $wal_binary && -x $HOME/.local/bin/wal ]]; then wal_binary=$HOME/.local/bin/wal; fi
[[ -n $wal_binary ]] || { echo 'pywal16 est nécessaire : installer les dépendances avant --configs-only.' >&2; exit 1; }
python3 "$ROOT/scripts/install-configs.py"
"$wal_binary" -n -s -e -i "$HOME/.local/share/dotfiles/wallpaper.jpg"
python3 "$ROOT/home/.local/bin/dotfiles-theme" --no-reload
if command -v fc-cache >/dev/null; then fc-cache -f "$HOME/.local/share/fonts/dotfiles"; fi
if [[ $mode == full ]]; then
  if [[ $(getent passwd "$(id -un)" | cut -d: -f7) != /usr/bin/fish ]]; then
    sudo chsh -s /usr/bin/fish "$(id -un)"
  fi
  "$ROOT/scripts/check-desktop.sh"
fi
printf 'Configuration installée. Choisir Hyprland au prochain login.\n'
printf 'Ouvrir Bitwarden et activer son agent SSH ; connecter les comptes manuellement.\n'
