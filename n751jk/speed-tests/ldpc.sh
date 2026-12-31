#!/bin/bash
# args: sequence of 0/1 for mt7630_ldpc. Reloads per phase; always ends on the installed driver.
S=${ANTFIX_DIR:?set ANTFIX_DIR to your build directory}/caltest/mt76x0; IF=wlp3s0f0; T0=$(date '+%F %T')
up(){ for i in $(seq 30); do ip -4 addr show dev $IF 2>/dev/null | grep -q inet && return 0; sleep .4; done; return 1; }
un(){ kill $P $BP 2>/dev/null; wait 2>/dev/null; modprobe -r mt76x0e_git; modprobe -r mt76x0_common_git; }
trap 'un; modprobe mt76x0e_git; up; echo "installed restored: $([ $(cat /sys/module/mt76x0_common_git/srcversion) = $(modinfo -F srcversion mt76x0_common_git) ] && echo match) $(iw dev $IF link | grep signal)"; journalctl -k --no-pager --since "$T0" | grep -cE "WARNING|timed out|hang"' EXIT; trap 'exit 1' INT TERM
rx(){ cat /sys/class/net/$IF/statistics/rx_bytes; }
for v in "$@"; do un; insmod $S/mt76x0_common_git.ko mt7630_ldpc=$v && insmod $S/mt76x0e_git.ko || exit 1
 up || { echo "ldpc$v NO LINK"; continue; }
 D=$(ls -d /sys/kernel/debug/ieee80211/phy*/mt76 | head -1); reg(){ echo $(($1)) >$D/regidx; cat $D/regval; }
 P=; for k in 1 2; do curl -4 -s -o /dev/null --interface $IF -m 25 https://fsn1-speed.hetzner.com/1GB.bin & P="$P $!"; done
 bpftrace -e 'kprobe:mt76x02_mac_process_rx { $r=*(uint16*)(arg2+10); if (($r>>13)==2) { @["ldpc",($r>>6)&1,"mcs",$r&0x3f]=count(); } } interval:s:13 { exit(); }' >/tmp/bt.$$ 2>&1 & BP=$!
 sleep 2.5; for i in 1 2 3 4; do reg 0x1700 >/dev/null; b=$(rx); t=$(date +%s%N); sleep 2.6; k=$(( ($(rx)-b)*80000/($(date +%s%N)-t) ))
 echo "ldpc$v $((k/10)).$((k%10)) crc=$(( $(reg 0x1700)&0xffff )) sig=$(iw dev $IF link | awk '/signal/{print $2}')"; done
 echo "rxo13=$(reg 0x2934)"; wait $BP; grep '@' /tmp/bt.$$; rm -f /tmp/bt.$$; done
