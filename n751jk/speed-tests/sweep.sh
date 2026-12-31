#!/bin/bash
# Live antenna register sweep on the loaded driver. Restores registers on exit.
D=$(ls -d /sys/kernel/debug/ieee80211/phy*/mt76 | head -1); IF=wlp3s0f0
rd(){ echo $(($1)) >$D/regidx; cat $D/regval; }
wr(){ echo $(($1)) >$D/regidx; printf '0x%08x' $(($2)) >$D/regval; }
W=$(rd 0x80); C=$(rd 0x20); X=$(rd 0x4c); X0=$(rd 0x40); E1=$(rd 0x104)
for v in "$W" "$C" "$X"; do [[ $v =~ ^0x[0-9a-f]+$ && $v != 0xffffffff ]] || { echo "bad read $v"; exit 1; }; done
echo "orig wlan80=$W cmb20=$C coex4c=$X coex40=$X0 cfg104=$E1"
restore(){ wr 0x80 $W; wr 0x20 $C; wr 0x4c $X; echo 0 >$D/regidx; }
trap 'restore; echo "restored 80=$(rd 0x80) 20=$(rd 0x20) 4c=$(rd 0x4c)"; echo 0 >$D/regidx' EXIT
trap 'exit 1' INT TERM
meas(){ for n in 1 2 3; do
  timeout 5 iw dev $IF scan freq 2412 2>&1 | awk -v l="$1" '/^BSS/{b=substr($2,1,17)} /signal:/{s=$2} /SSID:/{sub(/.*SSID: /,""); printf "%s | %s | %s\n",l,s,$0} /failed|busy/{print l" | ERR "$0}'
 done; }
for r in 1 2; do
 meas base
 wr 0x80 $((W ^ 0x40)); meas inv_ant; restore
 wr 0x80 $((W ^ 0x20)); meas frc_ant; restore
 wr 0x80 $((W ^ 0x60)); meas frc+inv; restore
 wr 0x20 $((C ^ 0x1000)); meas cmb12; restore
 wr 0x20 $((C ^ 0x0800)); meas cmb11; restore
 wr 0x20 $((C ^ 0x4000)); meas cmb14; restore
 wr 0x4c $((X ^ 0x10)); meas coex4; restore
 wr 0x4c $((X ^ 0x08)); meas coex3; restore
done
