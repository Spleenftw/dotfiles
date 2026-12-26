#!/usr/bin/env bash
# WireGuard via NetworkManager : premier profil wireguard, ou celui de $WG_PROFILE.
pending="${XDG_RUNTIME_DIR:-/tmp}/wireguard-pending-$UID"

active() { nmcli -t -f UUID,TYPE connection show --active 2>/dev/null | awk -F: '$2 == "wireguard" {print $1; exit}'; }
profile() { nmcli -t -f UUID,TYPE connection show 2>/dev/null | awk -F: '$2 == "wireguard" {print $1; exit}'; }

if [ "${1:-}" = toggle ]; then
  touch "$pending"
  trap 'rm -f "$pending"; pkill -RTMIN+9 waybar' EXIT   # refresh with the real state
  pkill -RTMIN+9 waybar                                 # instant refresh: shows "..."
  current=$(active)
  target=${WG_PROFILE:-$(profile)}
  if [ -n "$current" ]; then
    out=$(nmcli connection down "$current" 2>&1)
  elif [ -n "$target" ]; then
    out=$(nmcli --wait 20 connection up "$target" 2>&1)
  else
    out="Aucun profil WireGuard dans NetworkManager"; false
  fi || notify-send "WireGuard" "$out"
  exit
fi

if [ -f "$pending" ]; then
  echo '{"text":"...","class":"pending"}'
elif [ -n "$(active)" ]; then
  echo '{"text":"on","class":"up"}'
else
  echo '{"text":"off","class":"down"}'
fi
