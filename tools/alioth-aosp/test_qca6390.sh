#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
# Check the early Wi-Fi probe dependencies, not RF or Android HAL operation.
set -eu
out=${1:-.}
dtb="$out/arch/arm64/boot/dts/qcom/sm8250-xiaomi-alioth.dtb"
fail() { echo "FAIL: $*" >&2; exit 1; }

for symbol in PCIE_QCOM PHY_QCOM_QMP_PCIE PCI_PWRCTRL_PWRSEQ POWER_SEQUENCING \
    POWER_SEQUENCING_QCOM_WCN MHI_BUS QRTR QRTR_MHI QCOM_QMI_HELPERS \
    CFG80211 MAC80211 ATH11K ATH11K_PCI; do
    grep -qx "CONFIG_$symbol=y" "$out/.config" || fail "CONFIG_$symbol must be built in"
done
command -v fdtget >/dev/null || fail "install device-tree-compiler"
[ -s "$dtb" ] || fail "missing $dtb"
pmu=/qca6390-pmu
host=/soc@0/pcie@1c00000
wifi=$host/pcie@0/wifi@0
for node in "$pmu" "$host" "$host/pcie@0" "$wifi"; do
    status=$(fdtget -t s -d okay "$dtb" "$node" status)
    case "$status" in
        ok|okay) ;;
        *) fail "$node disabled" ;;
    esac
done
[ "$(fdtget -t s "$dtb" "$pmu" compatible)" = qcom,qca6390-pmu ] || fail "wrong PMU"
[ "$(fdtget -t s "$dtb" "$wifi" compatible)" = pci17cb,1101 ] || fail "wrong endpoint"
gpio=$(fdtget -t u "$dtb" "$pmu" wlan-enable-gpios)
[ -n "$gpio" ] || fail "missing WLAN enable GPIO"
# pwrseq_qcom_wcn_match() walks the AON regulator parent chain to the PMU.
aon=$(fdtget -t x "$dtb" "$pmu/regulators/ldo1" phandle)
supply=$(fdtget -t x "$dtb" "$wifi" vddaon-supply)
[ -n "$aon" ] && [ "$supply" = "$aon" ] || fail "WLAN AON regulator mismatch"
echo "PASS: Alioth QCA6390 built-in drivers and DTB power wiring"
