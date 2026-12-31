#!/bin/bash
# usage: rxtune.sh LABEL:REG:CLEARMASK:SETBITS ...   (baseline measured between every two)
D=$(ls -d /sys/kernel/debug/ieee80211/phy*/mt76 | head -1); IF=wlp3s0f0
rd(){ echo $(($1)) >$D/regidx; cat $D/regval; }
wr(){ echo $(($1)) >$D/regidx; printf '0x%08x' $(($2)) >$D/regval; }
declare -A O; for r in 0x20 0x4c 0x2320 0x237c 0x2384 0x23dc; do O[$r]=$(rd $r); [[ ${O[$r]} =~ ^0x && ${O[$r]} != 0xffffffff ]] || exit 1; echo "orig $r=${O[$r]}"; done
R(){ for r in "${!O[@]}"; do wr $r ${O[$r]}; done; }
trap 'R; for r in "${!O[@]}"; do [[ $(rd $r) == ${O[$r]} ]] || echo "RESTORE MISMATCH $r"; done; echo restored; echo 0 >$D/regidx; kill $P 2>/dev/null' EXIT; trap 'exit 1' INT TERM
P=; for k in 1 2; do curl -4 -s -o /dev/null --interface $IF -m 80 -w 'stream %{http_code} %{size_download}\n' https://fsn1-speed.hetzner.com/1GB.bin & P="$P $!"; done
rx(){ cat /sys/class/net/$IF/statistics/rx_bytes; }
win(){ local b t e k; sleep .5; rd 0x1700 >/dev/null; b=$(rx); t=$(date +%s%N); sleep 3; e=$(date +%s%N); k=$(( ($(rx)-b)*80000/(e-t) ))
 echo "$1 $((k/10)).$((k%10)) crc=$(( $(rd 0x1700) & 0xffff )) sig=$(iw dev $IF link | awk '/signal/{print $2}')"; }
sleep 2; n=0
for c in "$@"; do IFS=: read l r m s <<<"$c"
 ((n++ % 2)) || { R; win base; }
 R; wr $r $(( (O[$r] & ~m) | s )); win $l
done; R; win base
