#!/bin/bash
# B/A/B comparison: B = FRC_WL_ANT_SEL set, INV_ANT_SEL clear. Restores on exit.
D=$(ls -d /sys/kernel/debug/ieee80211/phy*/mt76 | head -1); IF=wlp3s0f0
rd(){ echo $(($1)) >$D/regidx; cat $D/regval; }
wr(){ echo $(($1)) >$D/regidx; printf '0x%08x' $(($2)) >$D/regval; }
W=$(rd 0x80); [[ $W == 0xff000143 ]] || { echo "unexpected 0x80=$W"; exit 1; }
trap 'wr 0x80 $W; echo "restored $(rd 0x80)"; echo 0 >$D/regidx' EXIT
trap 'exit 1' INT TERM
ph(){ echo "=== $1"; wr 0x80 $2; echo "reg $(rd 0x80)"; sleep 3
 if ! ip -4 addr show dev $IF | grep -q inet || ! iw dev $IF link | grep -q Connected; then
   timeout 30 nmcli -w 28 dev connect $IF 2>&1 | tail -1; fi
 ip -4 -br addr show dev $IF; ip route show dev $IF | head -3
 iw dev $IF station dump | grep -E 'signal:|tx retries|tx failed'
 ping -I $IF -c 15 -i 0.2 -W 1 192.168.178.1 | tail -2
 for n in 1 2; do b=$(cat /sys/class/net/$IF/statistics/rx_bytes)
  curl -4 -s -o /dev/null --interface $IF --connect-timeout 5 -m 9 -w 'down %{speed_download} B/s size %{size_download} code %{http_code}\n' 'https://speed.cloudflare.com/__down?bytes=40000000' | awk '{printf "%s  => %.1f Mbps\n",$0,$2*8/1e6}'
  echo "wifi rx delta $(( $(cat /sys/class/net/$IF/statistics/rx_bytes)-b ))"; done
 head -c 15000000 /dev/zero | curl -4 -s -o /dev/null --interface $IF --connect-timeout 5 -m 9 -w '%{speed_upload}\n' --data-binary @- 'https://speed.cloudflare.com/__up' | awk '{printf "up => %.1f Mbps\n",$1*8/1e6}'
 iw dev $IF station dump | grep -E 'signal:|bitrate|tx retries|tx failed'; }
ph "B1 fixed antenna" 0xff000123
ph "A original" 0xff000143
ph "B2 fixed antenna" 0xff000123
