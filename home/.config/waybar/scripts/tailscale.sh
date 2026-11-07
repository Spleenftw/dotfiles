#!/usr/bin/env bash
pending="${XDG_RUNTIME_DIR:-/tmp}/tailscale-pending-$UID"

if [ "${1:-}" = toggle ]; then
  command -v tailscale >/dev/null || exit 0
  touch "$pending"
  pkill -RTMIN+8 waybar          # instant refresh: shows "..."
  if tailscale status >/dev/null 2>&1; then
    tailscale down
  else
    timeout 20 tailscale up
  fi
  rm -f "$pending"
  pkill -RTMIN+8 waybar          # refresh with the real state
  exit
fi

if [ -f "$pending" ]; then
  echo '{"text":"...","class":"pending"}'
elif command -v tailscale >/dev/null && tailscale status >/dev/null 2>&1; then
#  echo "{\"text\":\"$(tailscale ip -4 | head -n1)\",\"class\":\"up\"}"
  echo '{"text":"on","class":"up"}'
else
  echo '{"text":"off","class":"down"}'
fi
