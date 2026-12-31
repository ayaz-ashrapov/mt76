#!/bin/bash
IF=wlp3s0f0; T0=$(date '+%F %T')
modprobe -r mt76x0e_git; modprobe mt76x0e_git || exit 1
for i in $(seq 40); do ip -4 addr show dev $IF 2>/dev/null | grep -q inet && break; sleep .5; done
echo "loaded=$(cat /sys/module/mt76x0_common_git/srcversion) disk=$(modinfo -F srcversion mt76x0_common_git)"
D=$(ls -d /sys/kernel/debug/ieee80211/phy*/mt76|head -1); echo 128 >$D/regidx; echo "reg80 $(cat $D/regval)"; echo 0 >$D/regidx
ping -I $IF -c 20 -i .2 -W 1 192.168.178.1 | tail -2
f(){ cat /sys/class/net/$IF/statistics/$1_bytes; }
P=; for k in 1 2; do curl -4 -s -o /dev/null --interface $IF -m 32 -w 'stream %{http_code} %{size_download}\n' https://fsn1-speed.hetzner.com/1GB.bin & P="$P $!"; done
sleep 2; for w in 1 2 3; do b=$(f rx); t=$(date +%s%N); sleep 9; k=$(( ($(f rx)-b)*80000/($(date +%s%N)-t) )); echo "down $((k/10)).$((k%10)) Mbps"; done; wait $P
b=$(f tx); t=$(date +%s%N); head -c 60000000 /dev/zero | curl -4 -s -o /dev/null --interface $IF -m 8 -w 'up http %{http_code}\n' --data-binary @- https://speed.cloudflare.com/__up; k=$(( ($(f tx)-b)*80000/($(date +%s%N)-t) )); echo "up $((k/10)).$((k%10)) Mbps"
iw dev $IF station dump | grep -E 'signal:|bitrate|tx failed|beacon loss'
echo "kernel warnings since reload: $(journalctl -k --no-pager --since "$T0" | grep -c WARNING)"; journalctl -k --no-pager --since "$T0" | grep -iE 'antenna|disassoc|deauthenticated' | cut -c1-120
