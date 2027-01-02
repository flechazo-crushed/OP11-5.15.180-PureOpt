#!/system/bin/sh
# OP11: a short-lived policy lease, not a replacement for normal reclaim.
MODDIR=${0%/*}
MC=/sys/kernel/mm/memcomp
PANEL=/sys/class/drm/card0-DSI-1/dpms
TOP=/dev/cpuset/top-app/cgroup.procs
GAME=/proc/game_opt/game_pid

pick_mode() {
  mode=0
  panel=unknown
  IFS= read -r panel < "$PANEL" || { off_count=0; return 0; }
  case "$panel" in
    Off)
      # Debounce without binder calls. Confirm sleep before every idle lease.
      if [ "$off_count" -lt 5 ]; then off_count=$((off_count + 1)); return 0; fi
      if dumpsys power 2>/dev/null | grep -qE '^[[:space:]]*mWakefulness=(Asleep|Dozing)[[:space:]]*$'; then
        IFS= read -r panel < "$PANEL" || { off_count=0; return 0; }
        if [ "$panel" = Off ]; then mode=2; else off_count=0; fi
      else
        off_count=0
      fi
      return 0 ;;
    On) off_count=0 ;;
    *) off_count=0; return 0 ;;
  esac
  # ColorOS game PID, plus a fallback for Honor of Kings without game mode.
  IFS= read -r game < "$GAME" || return 0
  case "$game" in 0|-1) ;; *) return 0 ;; esac
  seen=0
  while IFS= read -r pid; do
    case "$pid" in ''|*[!0-9]*) continue ;; esac
    [ -r "/proc/$pid/cmdline" ] || continue
    name=
    IFS= read -r -d '' name < "/proc/$pid/cmdline" || continue
    case "$name" in com.tencent.tmgp.sgame|com.tencent.tmgp.sgame:*|com.levelinfinite.sgameGlobal*) return 0 ;; esac
    seen=1
  done < "$TOP"
  if [ "$seen" = 1 ]; then mode=1; fi
}

[ -w "$MC/async_enabled" ] && [ -w "$MC/proactive_mode" ] || exit 0
[ -r "$PANEL" ] && [ -r "$GAME" ] && [ -r "$TOP" ] || exit 0
[ ! -f "$MODDIR/no_proactive" ] || exit 0
printf '0\n' > "$MC/proactive_mode" || exit 1
printf '1\n' > "$MC/async_enabled" || exit 1
trap 'printf "0\n" > "$MC/proactive_mode"' EXIT
trap 'exit 0' HUP INT TERM
off_count=0
while [ ! -f "$MODDIR/disable" ] && [ ! -f "$MODDIR/remove" ] && [ ! -f "$MODDIR/no_proactive" ]; do
  IFS= read -r enabled < "$MC/async_enabled" || break
  [ "$enabled" = 1 ] || break
  pick_mode
  printf '%s\n' "$mode" > "$MC/proactive_mode" || break
  # 15s kernel lease. During idle, check panel every 4s, renew every 8s.
  if [ "$mode" = 2 ]; then
    sleep 4
    panel=unknown
    if IFS= read -r panel < "$PANEL" && [ "$panel" = Off ]; then
      sleep 4
    else
      off_count=0
      printf '0\n' > "$MC/proactive_mode" || break
    fi
  else
    sleep 5
  fi
done
