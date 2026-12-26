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

if [ "${1:-}" = exit-node ]; then
  if ! tailscale status >/dev/null 2>&1; then
    notify-send "Tailscale" "Tailscale est coupé : clic gauche pour l'activer."
    exit
  fi
  # One "ip<TAB>label" line per exit node; offline ones only if currently selected.
  nodes=$(tailscale status --json | jq -r '
    [.Peer[]? | select(.ExitNode or (.ExitNodeOption and .Online))]
    | sort_by(.DNSName)[]
    | [.TailscaleIPs[0],
       (if .ExitNode then "● " else "○ " end) + (.DNSName | split(".")[0])
       + (if .Online then "" else " (hors ligne)" end)] | @tsv')
  none="○ Aucun"
  [[ $nodes == *"●"* ]] || none="● Aucun"
  rows=$(printf '\t%s\n%s' "$none" "$nodes")
  index=$(cut -f2 <<<"$rows" | rofi -dmenu -i -no-custom -format i -p "Exit node") || exit 0
  ip=$(sed -n "$((index + 1))p" <<<"$rows" | cut -f1)
  out=$(tailscale set --exit-node="$ip" 2>&1) || notify-send "Tailscale" "$out"
  pkill -RTMIN+8 waybar
  exit
fi

if [ -f "$pending" ]; then
  echo '{"text":"...","class":"pending"}'
elif command -v tailscale >/dev/null && tailscale status >/dev/null 2>&1; then
  # "on", or the exit node name when one is in use
  tailscale status --json | jq -c '
    ([.Peer[]? | select(.ExitNode)][0]) as $n
    | if $n == null then {text: "on", class: "up"}
      else ($n.DNSName | split(".")[0]) as $name
      | if $n.Online then {text: $name, class: "up"}
        else {text: ($name + " hors ligne"), class: "down"} end
      end'
else
  echo '{"text":"off","class":"down"}'
fi
