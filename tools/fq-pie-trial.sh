#!/system/bin/sh
# Temporary trial on ONE rmnet_data0 MQ leaf. Never replace the root or Wi-Fi.
# Run as root: sh tools/fq-pie-trial.sh [status|on|off]
set -eu
tc=/system/bin/tc
dev=rmnet_data0
mode=${1:-status}
show() { "$tc" -s qdisc show dev "$dev"; }
summary() {
    awk '/^qdisc / { leaf=($4=="parent" && $5==":1"); if (leaf) print; next }
         leaf && /Sent |backlog / {print}'
}
state() {
    show | awk '
      $1=="qdisc" && $2=="mq" && $3=="0:" && $4=="root" {root++}
      $1=="qdisc" && $4=="parent" && $5==":1" {
        n++; if ($2=="pfifo_fast" && ($3=="0:" || $3=="fa12:")) s="stock"
        if ($2=="fq_pie" && $3=="fa11:") s="trial"
      }
      END {if (root==1 && n==1 && s!="") print s; else print "unknown"}'
}
case "$mode" in
    status) stats=$(show); printf '%s\n' "$stats" | summary; exit 0 ;;
    on) before=stock; after=trial; set -- handle fa11: fq_pie ;;
    off) before=trial; after=stock; set -- ;;
    *) echo 'usage: fq-pie-trial.sh [status|on|off]' >&2; exit 2 ;;
esac
actual=$(state)
if [ "$actual" = "$before" ]; then
    if [ "$mode" = on ]; then
        zcat /proc/config.gz | grep -qx 'CONFIG_NET_SCH_FQ_PIE=y' || {
            echo 'FQ-PIE not confirmed in running kernel' >&2; exit 1;
        }
    else
        # Restore the original algorithm explicitly, not a noqueue leaf.
        set -- handle fa12: pfifo_fast
    fi
    "$tc" qdisc replace dev "$dev" parent :1 "$@"
fi
[ "$(state)" = "$after" ] || { echo 'Unexpected queue state; inspect with status' >&2; exit 1; }
show | summary
