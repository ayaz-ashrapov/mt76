#!/bin/bash
IF=wlp3s0f0; D=$(ls -d /sys/kernel/debug/ieee80211/phy*/mt76 | head -1)
trap 'echo 0 >$D/regidx; kill $P 2>/dev/null' EXIT
P=; for k in 1 2; do curl -4 -s -o /dev/null --interface $IF -m 30 https://fsn1-speed.hetzner.com/1GB.bin & P="$P $!"; done
sleep 3; sv(){ iw dev $IF survey dump | grep -A6 'in use' | grep time; }; st(){ iw dev $IF station dump | grep -E 'rx bytes|rx packets|tx packets|tx retries|tx failed|rx duration|tx duration|rx drop'; }
echo "== before"; sv; st
timeout 15 bpftrace -e 'kprobe:mt76x02_mac_process_rx { @n=count(); } interval:s:12 { exit(); }' 2>&1 | tail -3 & 
for i in $(seq 40); do iw dev $IF link | awk '/rx bitrate/{r=$3" MCS"$6} /tx bitrate/{t=$3" MCS"$6} END{print "rx "r" / tx "t}'; sleep .3; done | sort | uniq -c | sort -rn
echo "== after"; sv; st
N=$(ls -d /sys/kernel/debug/ieee80211/phy*/netdev:$IF/stations/* | head -1); ls $N; cat $N/rc_stats 2>/dev/null; cat $N/agg_status 2>/dev/null | head -8; cat $D/../ampdu_stat $D/ampdu_stat 2>/dev/null
echo 1280 >$D/regidx; echo "rfcsr500 $(cat $D/regval)"
