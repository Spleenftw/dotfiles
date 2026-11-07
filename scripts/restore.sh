#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
exec python3 "$ROOT/scripts/install-configs.py" --restore "${1:?Usage: scripts/restore.sh CHEMIN_SAUVEGARDE}"
