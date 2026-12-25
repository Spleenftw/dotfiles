#!/usr/bin/env bash
# Remplace les copies de ~/.config et ~/.local par des liens vers ce dépôt.
# Sans argument : lie les fichiers identiques et liste les différents.
# Avec des chemins relatifs à home/ : adopte aussi la version du dépôt pour eux.
set -euo pipefail
SRC="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)/home"
BACKUP="${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles/backups/link-$(date +%Y%m%d-%H%M%S)-$$"

for arg in "$@"; do
  [[ -f $SRC/$arg ]] || { echo "Absent du dépôt : $arg" >&2; exit 2; }
done

linked=0
while IFS= read -r -d '' src; do
  rel=${src#"$SRC"/}
  dst=$HOME/$rel
  if [[ -L $dst ]]; then
    [[ $(readlink -f -- "$dst") == "$(readlink -f -- "$src")" ]] || echo "Lien vers ailleurs, ignoré : $rel"
    continue
  fi
  [[ -f $dst ]] || { echo "Non installé, ignoré : $rel"; continue; }
  if ! cmp -s -- "$src" "$dst"; then
    adopt=0
    for arg in "$@"; do [[ $arg == "$rel" ]] && adopt=1; done
    (( adopt )) || { echo "DIFFÉRENT, ignoré : $rel"; continue; }
  fi
  if [[ -x $dst && ! -x $src ]]; then chmod +x -- "$src"; fi
  mkdir -p -- "$BACKUP/$(dirname -- "$rel")"
  cp -p -- "$dst" "$BACKUP/$rel"
  ln -sfn -- "$src" "$dst"
  linked=$((linked + 1))
done < <(find "$SRC" -type f -not -path '*/__pycache__/*' -not -path '*/generated/*' -print0 | sort -z)

echo "$linked fichier(s) lié(s)."
if (( linked )); then echo "Sauvegarde : $BACKUP"; fi
