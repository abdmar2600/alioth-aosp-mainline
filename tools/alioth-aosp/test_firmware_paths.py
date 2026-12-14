#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0
"""Compile and exercise the loader's actual directory and formatting code."""
from pathlib import Path
import re
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
loader = (ROOT / "drivers/base/firmware_loader/main.c").read_text()
config = (ROOT / "arch/arm64/configs/alioth_aosp_defconfig").read_text()
fallback = re.search(r'^CONFIG_FW_LOADER_FALLBACK_DIR="([^"]+)"$', config, re.M)[1]
vendor = "/vendor/firmware"
modem = "/vendor/firmware_mnt/image"
assert fallback == modem
for script in ("build_mainline.sh", "build_v40.sh", "build_v41.sh"):
    cmd = Path(__file__).with_name(script).read_text()
    assert re.findall(r'firmware_class.path=([^ "]+)', cmd) == [vendor], script

paths = loader[loader.index("static char fw_path_para"):loader.index(
    "};", loader.index("static const char * const fw_path[]")) + 2]
start = loader.index("for (i = 0; i < ARRAY_SIZE(fw_path);")
loop = loader[start:loader.index("fw_priv->size = 0;", start)]
source = """
#include <stdio.h>
#include <stddef.h>
#include <errno.h>
#include <limits.h>
#include <string.h>
#define UTS_RELEASE "test"
#define ARRAY_SIZE(x) (sizeof(x)/sizeof(*(x)))
""" + paths + """
int main(int argc, char **argv) {
    struct request { const char *fw_name; } req = {"qcom/file.bin"}, *fw_priv = &req;
    char path[PATH_MAX], *nt = NULL;
    const char *suffix = argv[2];
    int len, maxlen, rc = 0;
    size_t i;
    snprintf(fw_path_para, sizeof(fw_path_para), "%s", argv[1]);
""" + loop + """
    (void)file_size;
    (void)file_size_ptr;
    puts(path);
    }
    return rc;
}
"""
standard = ["/lib/firmware" + s for s in ("/updates/test", "/updates", "/test", "")]
with tempfile.TemporaryDirectory() as tmp:
    exe = Path(tmp) / "lookup"
    for extra in ("", fallback):
        subprocess.run(["gcc", "-Werror", "-Wall", "-x", "c",
                        f'-DCONFIG_FW_LOADER_FALLBACK_DIR="{extra}"',
                        "-", "-o", exe], input=source, text=True, check=True)
        for primary in ("", vendor, vendor + "\n"):
            for suffix in ("", ".zst"):
                dirs = ([vendor] if primary else []) + standard + ([extra] if extra else [])
                result = subprocess.check_output([exe, primary, suffix], text=True)
                assert result.splitlines() == [d + "/qcom/file.bin" + suffix for d in dirs]
print("PASS: 12 path-order cases and three Alioth boot scripts")
