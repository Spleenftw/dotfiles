#!/bin/sh
# Battery label for hyprlock: same Font Awesome icons as the waybar battery module.
b=$(ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -n1)
[ -n "$b" ] || exit 0
c=$(cat "$b/capacity")
s=$(cat "$b/status")
case "$s" in
  Charging)       i='\357\203\247' ;;  # U+F0E7 bolt
  Full)           i='\357\211\200' ;;  # U+F240
  "Not charging") i='\357\207\246' ;;  # U+F1E6 plug
  *)
    n=$((c * 5 / 100))
    [ "$n" -gt 4 ] && n=4
    # U+F244, F243, F242, F241, F240 (empty to full)
    set -- '\357\211\204' '\357\211\203' '\357\211\202' '\357\211\201' '\357\211\200'
    shift "$n"
    i=$1
    ;;
esac
printf "$i %s%%\n" "$c"
