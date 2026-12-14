#!/system/bin/sh
# SPDX-License-Identifier: GPL-2.0-only
# Run from adb shell on a booted Alioth mainline kernel. Never starts Wi-Fi.
set -eu

fail() {
    echo "INCOMPLETE: $2" >&2
    exit "$1"
}

printf 'Kernel: %s\n' "$(uname -r)"
pci=${1:-/sys/bus/pci/devices}
[ -d "$pci" ] || fail 2 "PCI sysfs unavailable"
for dev in "$pci"/*; do
    [ -r "$dev/vendor" ] && [ -r "$dev/device" ] || continue
    [ "$(cat "$dev/vendor")" = 0x17cb ] || continue
    [ "$(cat "$dev/device")" = 0x1101 ] || continue
    echo "QCA6390: ${dev##*/}"
    driver=$(readlink "$dev/driver" || true)
    [ "${driver##*/}" = ath11k_pci ] || fail 3 "ath11k_pci binding absent or unreadable"
    echo "PCI driver: ath11k_pci"
    for phy in "$dev"/ieee80211/phy*; do
        [ -d "$phy" ] || continue
        echo "Registered PHY: ${phy##*/}"
        for iface in "$dev"/net/*; do
            [ -e "$iface/phy80211" ] || continue
            echo "Netdev: ${iface##*/}"
            echo "PCI, PHY and netdev present. Android HAL and connectivity not tested."
            exit 0
        done
        fail 5 "PHY present but no visible wireless netdev"
    done
    fail 4 "driver bound but no visible PHY"
done
fail 2 "QCA6390 PCI endpoint absent or unreadable"
