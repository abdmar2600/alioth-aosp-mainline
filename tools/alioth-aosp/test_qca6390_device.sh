#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
set -eu
probe=$(dirname "$0")/check_qca6390_device.sh
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
expect() {
    rc=0
    sh "$probe" "$tmp" >/dev/null 2>&1 || rc=$?
    [ "$rc" -eq "$1" ] || { echo "expected $1, got $rc"; exit 1; }
}
dev=$tmp/0000:01:00.0
mkdir -p "$dev"
echo 0x17cb >"$dev/vendor"
echo 0x1103 >"$dev/device"
expect 2
echo 0x1101 >"$dev/device"
expect 3
ln -s ../ath11k_pci "$dev/driver"
expect 4
mkdir -p "$dev/ieee80211/phy0" "$dev/net/wlan0"
expect 5
ln -s ../../ieee80211/phy0 "$dev/net/wlan0/phy80211"
expect 0
echo "PASS: 5 simulated PCI/PHY/netdev states"
