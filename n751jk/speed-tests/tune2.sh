#!/bin/bash
D=$(ls -d /sys/kernel/debug/ieee80211/phy*/mt76 | head -1); IF=wlp3s0f0
rd(){ echo $(($1)) >$D/regidx; cat $D/regval; }
wr(){ echo $(($1)) >$D/regidx; printf '0x%08x' $(($2)) >$D/regval; }
C0=$(rd 0x40); C3=$(rd 0x4c); [[ $C0 == 0x6f008843 && $C3 == 0x0000001b ]] || { echo unexpected $C0 $C3; exit 1; }
R(){ wr 0x40 $C0; wr 0x4c $C3; }
trap 'R; echo "restored 40=$(rd 0x40) 4c=$(rd 0x4c)"; echo 0 >$D/regidx; kill $P 2>/dev/null' EXIT; trap 'exit 1' INT TERM
P=; for k in 1 2 3 4; do curl -4 -s -o /dev/null --interface $IF -m 75 -w 'stream %{http_code} %{size_download}\n' https://fsn1-speed.hetzner.com/1GB.bin & P="$P $!"; done
rx(){ cat /sys/class/net/$IF/statistics/rx_bytes; }
win(){ local b t e k; sleep .7; rd 0x1700 >/dev/null; b=$(rx); t=$(date +%s%N); sleep 3.8; e=$(date +%s%N); k=$(( ($(rx)-b)*80000/(e-t) ))
 echo "$1 $((k/10)).$((k%10)) stat=$(rd 0x1700) sig=$(iw dev $IF link | awk '/signal/{print $2}')"; }
sleep 3
for r in 1 2 3 4 5; do
 if ((r%2)); then R; win base; wr 0x4c $((C3&~2)); win c3off; else wr 0x4c $((C3&~2)); win c3off; R; win base; fi
done
for r in 1 2; do R; wr 0x40 $((C0&~1)); win coexen_off; R; win base2; done
