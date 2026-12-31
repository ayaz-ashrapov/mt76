#!/bin/bash
# args: request numbers. Loads test common module, screens calibrations, always reloads installed driver.
S=${ANTFIX_DIR:?set ANTFIX_DIR to your build directory}/caltest/mt76x0; IF=wlp3s0f0; Q=/sys/module/mt76x0_common_git/parameters/mt7630_cal_req; T0=$(date '+%F %T')
up(){ for i in $(seq 40); do ip -4 addr show dev $IF 2>/dev/null | grep -q inet && return 0; sleep .5; done; return 1; }
fin(){ kill $P 2>/dev/null; journalctl -k --no-pager --since "$T0" | grep -iE 'caltest|timeout|timed|hang|MCU|WARNING' | cut -c1-140 | head -20
 modprobe -r mt76x0e_git; modprobe -r mt76x0_common_git; modprobe mt76x0e_git; up && echo "installed driver restored: $([ $(cat /sys/module/mt76x0_common_git/srcversion) = $(modinfo -F srcversion mt76x0_common_git) ] && echo match)  $(iw dev $IF link | grep signal)" || echo "WIFI NOT UP AFTER RESTORE"; }
trap fin EXIT; trap 'exit 1' INT TERM
modprobe -r mt76x0e_git; modprobe -r mt76x0_common_git; insmod $S/mt76x0_common_git.ko && insmod $S/mt76x0e_git.ko || exit 1
up || exit 1; D=$(ls -d /sys/kernel/debug/ieee80211/phy*/mt76 | head -1)
P=; for k in 1 2; do curl -4 -s -o /dev/null --interface $IF -m 90 -w 'stream %{http_code} %{size_download}\n' https://fsn1-speed.hetzner.com/1GB.bin & P="$P $!"; done
rx(){ cat /sys/class/net/$IF/statistics/rx_bytes; }; crc(){ echo 5888 >$D/regidx; echo $(( $(cat $D/regval) & 0xffff )); }
rt(){ iw dev $IF station dump | awk '/tx retries/{print $3}'; }
win(){ local b t k q m=; crc >/dev/null; q=$(rt); b=$(rx); t=$(date +%s%N); for i in 1 2 3 4 5 6; do sleep .45; m="$m $(iw dev $IF link | awk '/rx bitrate/{print $3}')"; done
 k=$(( ($(rx)-b)*80000/($(date +%s%N)-t) )); echo "$1 $((k/10)).$((k%10)) crc=$(crc) retr=$(( $(rt)-q )) sig=$(iw dev $IF link | awk '/signal/{print $2}') rates:$m"; }
sleep 2.5; for i in 1 2 3; do win none; done
for r in "$@"; do echo $r >$Q; for i in $(seq 60); do [ "$(cat $Q)" = 0 ] && break; sleep .1; done; sleep 1.2
 journalctl -k --no-pager --since "$T0" | grep caltest | tail -1 | grep -q "req=$r ret=0" || { echo "req $r failed, stopping"; exit 1; }
 for i in 1 2 3; do win cal$r; done; done
