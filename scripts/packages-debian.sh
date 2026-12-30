#!/usr/bin/env bash
set -euo pipefail
. /etc/os-release
[[ $ID == debian && $VERSION_ID == 13 ]] || { echo 'Installation des paquets prévue pour Debian 13. Utiliser --configs-only ailleurs.' >&2; exit 1; }
arch=$(dpkg --print-architecture)
[[ $arch == amd64 || $arch == arm64 ]] || { echo "Architecture non gérée : $arch" >&2; exit 1; }
sudo -v
# Signed Debian repository, required for the Lua configuration shipped here.
printf '%s\n' 'deb http://deb.debian.org/debian trixie-backports main' | sudo tee /etc/apt/sources.list.d/dotfiles-backports.list >/dev/null
sudo apt-get update
ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
mapfile -t packages < <(sed '/^[[:space:]]*#/d; /^[[:space:]]*$/d' "$ROOT/scripts/packages-desktop.txt")
sudo apt-get install -y "${packages[@]}"
# Lua configuration targets this validated release. Fail if unavailable instead
# of silently installing a newer incompatible configuration API.
sudo apt-get install -y -t trixie-backports 'hyprland=0.55.2+ds-1~bpo13+1' 'hyprlock=0.9.6-1~bpo13+1'
# hypridle is only packaged in backports.
sudo apt-get install -y -t trixie-backports hypridle
if ! command -v wal >/dev/null && [[ ! -x $HOME/.local/bin/wal ]]; then
  (cd "$ROOT/assets/sources" && sha256sum --check SHA256SUMS)
  pipx install "$ROOT/assets/sources/pywal16-3.8.15.tar.gz"
fi
sudo systemctl enable --now bluetooth.service
sudo systemctl enable NetworkManager.service
if [[ ! -e /etc/systemd/system/display-manager.service ]]; then
  sudo systemctl enable gdm.service
fi
# Do not replace the network manager of a running installation automatically.
if ! systemctl is-active --quiet NetworkManager; then
  echo 'Activer NetworkManager avant la session Hyprland (les profils existants ne sont pas modifiés).' >&2
fi
# The reference desktop uses en_US.UTF-8. Also provide French dates when desired.
for locale_name in en_US.UTF-8 fr_FR.UTF-8; do
  if ! grep -q "^$locale_name UTF-8" /etc/locale.gen; then
    printf '%s UTF-8\n' "$locale_name" | sudo tee -a /etc/locale.gen >/dev/null
  fi
done
sudo locale-gen
# Brave's dedicated signed repository. Do not execute a remote shell script.
keyring=$(mktemp)
trap 'rm -f -- "$keyring"' EXIT
curl -fsSLo "$keyring" https://brave-browser-apt-release.s3.brave.com/brave-browser-archive-keyring.gpg
sudo install -m 644 "$keyring" /usr/share/keyrings/brave-browser-archive-keyring.gpg
rm -f -- "$keyring"
trap - EXIT
printf 'deb [arch=%s signed-by=/usr/share/keyrings/brave-browser-archive-keyring.gpg] https://brave-browser-apt-release.s3.brave.com/ stable main\n' "$arch" | sudo tee /etc/apt/sources.list.d/dotfiles-brave.list >/dev/null
sudo apt-get update
sudo apt-get install -y brave-browser
# Native desktop build: the SSH agent needs access to its Unix socket.
if ! command -v bitwarden >/dev/null && [[ ! -x /opt/Bitwarden/bitwarden-app ]]; then
  tmp=$(mktemp -d)
  trap 'rm -rf -- "$tmp"' EXIT
  curl -fL --retry 3 "https://vault.bitwarden.com/download/?app=desktop&platform=linux&variant=deb&arch=$arch" -o "$tmp/bitwarden.deb"
  chmod 755 "$tmp"
  chmod 644 "$tmp/bitwarden.deb"
  sudo apt-get install -y "$tmp/bitwarden.deb"
fi
Hyprland --version | head -n 1
