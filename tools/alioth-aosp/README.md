# Mainline Trampoline & Packaging Pipeline

- **`trampoline/preinit1.c`**: Pure C freestanding static init trampoline executed as PID 1. Configures early devtmpfs, serial console, mounts Android rootfs, and hands off to stage 2.
- **`trampoline/mainline_stage2.c`**: Extracts in-memory OVR1 vendor overlay (`mainline_vendor_ovr.bin`), sets up loopback devices, and mounts overlayfs over `/vendor`.
- **`trampoline/stub_sleeper.c`**: 968-byte static sleeper binary that replaces dormant Qualcomm proprietary vendor daemons (e.g. `qseecomd`, `netmgrd`, `qti`) to satisfy init service dependencies without crashes.
- **`pack_ovr_v40.py`**: Deterministic Python packager for OVR1 archive with correct SELinux file contexts and permissions.
- **`build_v40.sh`**: Complete end-to-end boot image build pipeline producing `boot_clover_aosp_mainline_v40.img`.

## Alioth QCA6390 power and probe checks

The Alioth defconfig links ath11k PCI into the kernel. Its PMU provider
must also be available during early boot on images without a separate
module-loading step. The default Qualcomm setting builds that provider
as a module. Select it built-in on Alioth only.

From the root of a Linux checkout with LLVM and device-tree-compiler:

```sh
make ARCH=arm64 LLVM=1 alioth_aosp_defconfig
make -j2 ARCH=arm64 LLVM=1 qcom/sm8250-xiaomi-alioth.dtb \
    drivers/power/sequencing/ \
    drivers/pci/pwrctrl/pci-pwrctrl-pwrseq.o \
    drivers/net/wireless/ath/ath11k/mhi.o \
    drivers/net/wireless/ath/ath11k/pci.o
llvm-ar t drivers/power/sequencing/built-in.a | grep pwrseq-qcom-wcn.o
bash tools/alioth-aosp/test_qca6390.sh
bash tools/alioth-aosp/test_qca6390_device.sh
```

For an out-of-tree build pass the output directory to test_qca6390.sh.
The first test checks built-in dependencies and the PMU relationship
used by pwrseq_qcom_wcn_match(). The second uses a temporary mock sysfs.

Only after booting a kernel containing the change, run the read-only
probe from a Linux host with ADB:

```sh
adb shell sh < tools/alioth-aosp/check_qca6390_device.sh
```

Exit codes 2, 3, 4 and 5 identify a missing or unreadable PCI endpoint,
driver binding, PHY and netdev respectively. Exit 0 confirms those four
objects are visible. Firmware availability, Android HAL integration,
association and traffic still need independent checks. An Android shell
with restricted sysfs access can also return an incomplete result.
