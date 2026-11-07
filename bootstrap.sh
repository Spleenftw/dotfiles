#!/usr/bin/env bash
# Keep execution at the end so a truncated download cannot start installation.
set -euo pipefail
main() {
  local repo=${DOTFILES_REPO:-https://git.interlope.xyz/interlope/dotfiles}
  local destination=${DOTFILES_DIR:-$HOME/.local/share/dotfiles-repo}
  local staging
  if [[ ${1:-} == --help ]]; then
    printf 'Usage: curl -fsSL https://git.interlope.xyz/interlope/dotfiles/raw/branch/main/bootstrap.sh | bash -s -- [--configs-only|--dry-run]\nDOTFILES_DIR : emplacement permanent du dépôt.\nDOTFILES_REPO : URL du dépôt Git (par défaut : https://git.interlope.xyz/interlope/dotfiles).\n'
    return
  fi
  case "${1:-}" in ''|--configs-only|--dry-run) ;; *) echo 'Option inconnue.' >&2; return 2 ;; esac
  [[ $EUID != 0 ]] || { echo 'Lancer sans sudo avec votre utilisateur.' >&2; return 1; }
  if ! command -v git >/dev/null; then
    if [[ ${1:-} == --dry-run ]]; then
      echo 'Git est nécessaire pour télécharger le dépôt.' >&2; return 1
    fi
    . /etc/os-release
    [[ $ID == debian && $VERSION_ID == 13 ]] || { echo 'Installer git puis relancer.' >&2; return 1; }
    sudo apt-get update
    sudo apt-get install -y git ca-certificates
  fi
  if [[ -e $destination || -L $destination ]]; then
    [[ -d $destination/.git ]] || { echo "Destination déjà occupée : $destination" >&2; return 1; }
    [[ $(git -C "$destination" remote get-url origin) == "$repo" ]] || { echo 'Ce dossier appartient à un autre dépôt.' >&2; return 1; }
    [[ -z $(git -C "$destination" status --porcelain) ]] || { echo "Modifications locales dans $destination : les enregistrer avant de relancer." >&2; return 1; }
    git -C "$destination" pull --ff-only origin main
  else
    mkdir -p -- "$(dirname -- "$destination")"
    staging=$(mktemp -d "${destination}.download.XXXXXX")
    if ! git clone --depth 1 --branch main -- "$repo" "$staging"; then
      rm -rf -- "$staging"; return 1
    fi
    mv -T -- "$staging" "$destination"
  fi
  bash "$destination/install.sh" "$@"
}
main "$@"
