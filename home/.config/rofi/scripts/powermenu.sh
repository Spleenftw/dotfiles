#!/usr/bin/env bash
set -euo pipefail
choice=$(printf 'Verrouiller\nVeille\nDéconnexion\nRedémarrer\nÉteindre' | rofi -dmenu -p Session)
case "$choice" in
  Verrouiller) exec hyprlock ;;
  Veille) hyprlock & sleep 1; systemctl suspend ;;
  Déconnexion|Redémarrer|Éteindre)
    [[ $(printf 'Non\nOui' | rofi -dmenu -p "$choice ?") == Oui ]] || exit 0
    case "$choice" in
      Déconnexion) hyprctl dispatch exit ;;
      Redémarrer) systemctl reboot ;;
      Éteindre) systemctl poweroff ;;
    esac ;;
esac
