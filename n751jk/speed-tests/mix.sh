#!/bin/bash
# args: base gro<us> cw bt. Loads the test driver once; always ends on the installed driver.
S=${ANTFIX_DIR:?set ANTFIX_DIR to your build directory}/caltest/mt76x0; IF=wlp3s0f0; T0=$(date '+%F %T'); G=/sys/module/mt76x0_common_git/parameters/mt7630_gro_us; BT=/sys/bus/usb/devices/1-5/power/control; B0=$(cat $BT)
up(){ for i in $(seq 40); do ip -4 addr show dev $IF 2>/dev/null | grep -q inet && return 0; sleep .4; done; return 1; }
un(){ kill $P 2>/dev/null; wait 2>/dev/null; modprobe -r mt76x0e_git; for m in mt76x0_common_git mt76x02_lib_git mt76_git; do [ -d /sys/module/$m ] && rmmod $m; done; }
trap 'echo $B0 >$BT; un; modprobe mt76x0e_git; up; echo "installed restored: $(for m in mt76_git mt76x02_lib_git mt76x0_common_git mt76x0e_git; do [ $(cat /sys/module/$m/srcversion) = $(modinfo -F srcversion $m) ] && echo -n "ok " || echo -n "MISMATCH:$m "; done) bt=$(cat $BT)"; echo "kernel issues: $(journalctl -k --no-pager --since "$T0" | grep -cE "WARNING|timed out|BUG|hang")"' EXIT; trap 'exit 1' INT TERM
un; insmod $S/../mt76_git.ko && insmod $S/../mt76x02_lib_git.ko && insmod $S/mt76x0_common_git.ko && insmod $S/mt76x0e_git.ko && up || exit 1
D=$(ls -d /sys/kernel/debug/ieee80211/phy*/mt76 | head -1); rd(){ echo $(($1)) >$D/regidx; cat $D/regval; }; wr(){ echo $(($1)) >$D/regidx; printf '0x%08x' $(($2)) >$D/regval; }
E0=$(rd 0x1300); W=$(rd 0x218); echo "edca_be=$E0 cwmin=$W"
c(){ cat /sys/class/net/$IF/statistics/$1; }
P=; for k in 1 2; do curl -4 -s -o /dev/null --interface $IF -m 95 https://fsn1-speed.hetzner.com/1GB.bin & P="$P $!"; done; sleep 2.5
for v in "$@"; do echo 0 >$G; wr 0x1300 $E0; wr 0x218 $W; echo $B0 >$BT
 case $v in gro*) echo ${v#gro} >$G;; cw) wr 0x1300 $(( (E0 & ~0xff00) | 0x6700 )); wr 0x218 $(( (W & ~0xf) | 6 ));; bt) echo auto >$BT; sleep 1.5; btst=$(cat ${BT%control}runtime_status);; esac
 sleep .7; rd 0x1700 >/dev/null; b=$(c rx_bytes); rp=$(c rx_packets); tp=$(c tx_packets); t=$(date +%s%N); sleep 3; k=$(( ($(c rx_bytes)-b)*80000/($(date +%s%N)-t) ))
 echo "$v $((k/10)).$((k%10)) crc=$(( $(rd 0x1700)&0xffff )) ack%=$(( ($(c tx_packets)-tp)*100/($(c rx_packets)-rp+1) )) sig=$(iw dev $IF link | awk '/signal/{print $2}') $([ $v = bt ] && echo $btst)"; done
