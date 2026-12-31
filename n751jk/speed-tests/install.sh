#!/bin/bash
set -e
W=${ANTFIX_DIR:?set ANTFIX_DIR to your build directory}; S=/usr/src/mt76-1.0; B=$W/backup
[ ! -e $B ] || { echo "backup exists, refusing"; exit 1; }
mkdir $B; cp -p $S/mt76x0/{phy,pci}.c $B/
for k in 7.0.0-48-generic 7.0.0-43-generic; do mkdir $B/$k; cp -p /lib/modules/$k/updates/dkms/mt76*.ko.zst $B/$k/; done
cp $W/src/mt76x0/{phy,pci}.c $S/mt76x0/
for k in 7.0.0-48-generic 7.0.0-43-generic; do
  if ! { dkms build --force mt76/1.0 -k $k && dkms install --force mt76/1.0 -k $k; }; then
    echo "FAILED $k: restoring"; cp -p $B/{phy,pci}.c $S/mt76x0/; cp -p $B/$k/*.zst /lib/modules/$k/updates/dkms/; depmod $k; exit 1; fi
done
dkms status mt76
for k in 7.0.0-48-generic 7.0.0-43-generic; do echo "$k $(modinfo -k $k -p mt76x0_common_git)"; done
