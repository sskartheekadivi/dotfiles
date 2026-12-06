#!/usr/bin/env bash
# tmux status: cpu / mem / network speed / battery (+ disk when nearly full). Reads /proc only, no deps.
# args: client_width  muted  yellow  red.   Wide enough → everything; medium → no network; narrow → nothing.
# tmux asks several times per interval (panes, clients): answers inside 2s come from a cache, so rates stay honest.
w=${1:-200}; muted=${2:-colour8}; yellow=${3:-yellow}; red=${4:-red}
[ "$w" -ge 100 ] || exit 0
cache=${XDG_RUNTIME_DIR:-/tmp}/tmux-sysstat-$UID
now=${EPOCHREALTIME/./}                       # microseconds

if [ -r "$cache" ]; then
  IFS='|' read -r t0 tot0 idl0 rx0 tx0 out < "$cache"
  if [ -n "$out" ] && (( now - t0 < 2000000 )); then printf '%s' "$out"; exit 0; fi
fi

read -r _ u n s id io irq sirq st _ < /proc/stat
tot=$((u+n+s+id+io+irq+sirq+st)); idl=$((id+io))

iface=$(awk '$2=="00000000"{print $1; exit}' /proc/net/route 2>/dev/null)
rx=0; tx=0
[ -n "$iface" ] && read -r rx tx < <(tr ':' ' ' < /proc/net/dev | awk -v i="$iface" '$1==i{print $2, $10}')
rx=${rx:-0}; tx=${tx:-0}

hr() { awk -v b="$1" 'BEGIN{ if (b>=1048576) printf "%.1fM", b/1048576; else if (b>=1024) printf "%.0fK", b/1024; else printf "%dB", b }'; }

cpu=0 down=0 up=0
if [ -n "${t0:-}" ] && (( now - t0 > 0 && now - t0 < 60000000 )); then
  dt=$((now - t0)); dtot=$((tot - tot0))
  (( dtot > 0 )) && cpu=$(( (dtot - (idl - idl0)) * 100 / dtot ))
  (( rx >= rx0 )) && down=$(( (rx - rx0) * 1000000 / dt ))
  (( tx >= tx0 )) && up=$(( (tx - tx0) * 1000000 / dt ))
fi
mem=$(awk '/^MemTotal/{t=$2} /^MemAvailable/{a=$2} END{ if (t) printf "%d", (t-a)*100/t }' /proc/meminfo)

o="#[fg=$muted]"
o+=$(printf 'cpu %2d%%  mem %2d%% ' "$cpu" "${mem:-0}")
[ "$w" -ge 140 ] && [ -n "$iface" ] && o+=" ↓$(hr "$down") ↑$(hr "$up") "

for b in /sys/class/power_supply/BAT*; do          # laptops only
  [ -r "$b/capacity" ] || continue
  cap=$(<"$b/capacity"); stat=$(<"$b/status"); sym=''
  [ "$stat" = Charging ] && sym='+'; [ "$stat" = Discharging ] && sym='-'
  col="$muted"; [ "$stat" = Discharging ] && { (( cap < 30 )) && col="$yellow"; (( cap < 15 )) && col="$red"; }
  o+=" #[fg=$col]bat ${cap}%${sym}#[fg=$muted] "
  break
done
d=$(df -P / 2>/dev/null | awk 'NR==2{gsub("%","",$5); print $5}')
[ "${d:-0}" -ge 90 ] && o+=" #[fg=$red]disk ${d}%#[fg=$muted] "

printf '%s|%s|%s|%s|%s|%s' "$now" "$tot" "$idl" "$rx" "$tx" "$o" > "$cache.$$" && mv -f "$cache.$$" "$cache"
printf '%s' "$o"
