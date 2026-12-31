#!/bin/bash
# Run with: sudo bash rollback.sh   Restores the original driver source and rebuilds it.
set -e
B=${ANTFIX_DIR:?set ANTFIX_DIR to your build directory}/backup
cp -p $B/phy.c $B/pci.c /usr/src/mt76-1.0/mt76x0/
for k in 7.0.0-48-generic 7.0.0-43-generic; do
  [ -d /lib/modules/$k/build ] || continue
  dkms build --force mt76/1.0 -k $k; dkms install --force mt76/1.0 -k $k
done
modprobe -r mt76x0e_git; modprobe mt76x0e_git
