#!/bin/bash
# Temporary crystal trim sweep, RF bank0 reg22. args: signed offsets from factory value
D=$(ls -d /sys/kernel/debug/ieee80211/phy*/mt76 | head -1); IF=wlp3s0f0
rd(){ echo $(($1)) >$D/regidx; cat $D/regval; }
wr(){ echo $(($1)) >$D/regidx; printf '0x%08x' $(($2)) >$D/regval; }
frd(){ wr 0x500 0x80001600; sleep .02; local v=$(( $(rd 0x500) )); (( (v>>31)&1 || ((v>>8)&0x7f)!=22 || ((v>>15)&7)!=0 )) && { echo BAD; return; }; echo $((v&0xff)); }
fwr(){ wr 0x500 $((0xC0001600 | $1)); sleep .02; [ "$(frd)" = "$1" ] || echo "WRITE MISMATCH want $1 got $(frd)"; }
F=$(frd); echo "factory trim=$F"; [ "$F" = 115 ] || { echo "unexpected, stopping"; exit 1; }
trap 'fwr $F; echo "restored trim=$(frd)"; echo 0 >$D/regidx; kill $P 2>/dev/null' EXIT; trap 'exit 1' INT TERM
P=; for k in 1 2; do curl -4 -s -o /dev/null --interface $IF -m 85 -w 'stream %{http_code} %{size_download}\n' https://fsn1-speed.hetzner.com/1GB.bin & P="$P $!"; done
rx(){ cat /sys/class/net/$IF/statistics/rx_bytes; }; rt(){ iw dev $IF station dump | awk '/tx retries/{print $3}'; }
sleep 2.5
for o in "$@"; do fwr $((F+o)); sleep .5; rd 0x1700 >/dev/null; q=$(rt); b=$(rx); t=$(date +%s%N); m=
 for i in 1 2 3 4 5 6; do sleep .45; m="$m $(iw dev $IF link | awk '/rx bitrate/{print $3}')"; done
 k=$(( ($(rx)-b)*80000/($(date +%s%N)-t) )); echo "trim $o $((k/10)).$((k%10)) crc=$(( $(rd 0x1700)&0xffff )) retr=$(( $(rt)-q )) sig=$(iw dev $IF link | awk '/signal/{print $2}') rates:$m"; done
