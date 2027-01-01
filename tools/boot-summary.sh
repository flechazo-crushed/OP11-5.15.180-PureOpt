#!/system/bin/sh
# Read-only, run after boot as root. Script gaps include ksud overhead.
set -eu
cd /data/adb/ksu/log
for suffix in '' .old; do
    echo "=== ${suffix:-latest} ==="
    d=dmesg$suffix.log
    l=logcat$suffix.log
    if [ -r "$d" ]; then
        awk '/init: .*ksud post-fs-data.*waiting took/ {print "ksud total:", $(NF-1), $NF}
             /init: .*restorecon .*skip-ce .*took/ {for(i=1;i<NF;i++) if($i=="took") print "restorecon:", $(i+1)}' "$d"
    fi
    [ -r "$l" ] || continue
    awk '$6=="KernelSU:" && /post-fs-data triggered/ {pid=$3; prev=""}
         pid && $3==pid && $6=="KernelSU:" {
             split($2,t,":"); now=t[1]*3600+t[2]*60+t[3]
             if (prev!="" && $1==date && now>=last && now-last>=0.1)
                 printf "%7.3fs  %s%s\n", now-last,prev,($7=="Set" && $8=="feature" ? " (" $9 ")" : "")
             prev=""
             if (/Running script: .*\/post-fs-data.sh/) {
                 n=split($NF,path,"/"); prev=path[n-1] " -> next ksud log"
             } else if (/Set feature /) prev="after feature " $9 " -> next ksud log"
             last=now; date=$1
             if (/post-fs-data completed/) pid=0
         }' "$l"
done
