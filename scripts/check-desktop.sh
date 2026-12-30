#!/usr/bin/env bash
set -u
failed=0
if [[ ! -x /usr/bin/waybar ]]; then echo "MANQUANT : Waybar Debian (/usr/bin/waybar)"; failed=1; fi
for binary in Hyprland hyprctl hyprlock hypridle waybar fish alacritty kitty rofi wofi grim slurp wl-copy swaybg swaync nmcli bluetoothctl brightnessctl; do
  if ! command -v "$binary" >/dev/null; then echo "MANQUANT : $binary"; failed=1; fi
done
for path in "$HOME/.config/dotfiles/generated/colors.css" "$HOME/.config/dotfiles/generated/colors.rasi" "$HOME/.config/dotfiles/generated/wofi.css" "$HOME/.config/dotfiles/generated/colors-alacritty.toml" "$HOME/.config/dotfiles/generated/colors-kitty.conf" "$HOME/.config/dotfiles/generated/colors-hyprland.conf" "$HOME/.local/share/dotfiles/wallpaper.jpg" "$HOME/.local/share/dotfiles/lockscreen.jpg" "$HOME/.local/bin/dotfiles-session" "$HOME/.local/bin/dotfiles-screenshot"; do
  if [[ ! -s $path ]]; then echo "MANQUANT : $path"; failed=1; fi
done
if command -v Hyprland >/dev/null && ! Hyprland --version | grep -q 'Hyprland 0.55.2'; then
  echo 'Version Hyprland différente de 0.55.2 : vérifier la compatibilité Lua.'; failed=1
fi
if ! command -v wal >/dev/null && [[ ! -x $HOME/.local/bin/wal ]]; then echo 'MANQUANT : wal (pywal16)'; failed=1; fi
if command -v Hyprland >/dev/null && ! Hyprland --verify-config -c "$HOME/.config/hypr/hyprland.lua" >/dev/null 2>&1; then
  echo 'La configuration Hyprland est invalide.'; failed=1
fi
if [[ $failed == 0 ]]; then echo 'Dépendances et fichiers du bureau présents.'; fi
exit "$failed"
