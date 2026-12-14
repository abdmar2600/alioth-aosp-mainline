# Alioth OxygenOS 6.19 integration baseline

This branch targets the original Danda OxygenOS port for alioth. Keep the
source images read-only. Do not mix the Global port, OX4 diagnostics,
modified vendor_boot or framework experiments into this baseline.

The manifest identifies a local reference set. It is not a vendor signature.
Only hashes are tracked here. To check a separately obtained, extracted copy:

```sh
manifest="$PWD/tools/alioth-aosp/danda.sha256"
(cd "$DANDA_ROOT" && sha256sum -c "$manifest")
```

Expect five boot and AVB images in images/ and thirteen raw logical images
in parts/. Check the extracted files, not padded partition dumps.
Build and package only in a separate output directory.

The branch inherits the QCA6390 power change. Its offline test does not
demonstrate Android Wi-Fi operation. The initial graphics target is the
Adreno 650 with the original OxygenOS userspace. Check KGSL device matching,
firmware loading and DRM display ownership before attempting a boot.
The AOSP v41 overlay changes KeyMint and removes lock settings. Do not run
that overlay on this OxygenOS port. No image in this branch is flash-ready.

## Graphics check before enabling KGSL

At base e5a18fc the resolved configuration has DRM_MSM=y and QCOM_KGSL
unset. The Alioth DT inherits qcom,adreno from sm8250.dtsi. That compatible
also appears in the KGSL match table in drivers/gpu/msm-kgsl/adreno.c.
Despite the top-level README, drivers/gpu/drm/msm/Makefile still adds
$(adreno-y) to msm-y and msm_drv.c calls adreno_register() unconditionally
on the modeset initialization path. Enabling KGSL alone does not establish
exclusive device ownership.

Before packaging, check the resulting driver bindings and the interfaces
required by Danda EGL, gralloc and composer. Keep DPU/DSI available for
display. A matching device-tree compatible does not establish a working
GPU, successful firmware loading or userspace ABI compatibility.
