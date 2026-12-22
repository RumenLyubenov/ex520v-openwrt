#!/usr/bin/env bash
set -e

GH_HOST="github.com"
OPENWRT_URL="https://${GH_HOST}/openwrt/openwrt.git"
OPENWRT_COMMIT="v25.12.7"

TOP=$(cd "$(dirname "$0")" && pwd)
JOBS="${1:-$(nproc)}"

git clone --filter=blob:none --no-checkout "$OPENWRT_URL" openwrt
cd openwrt
git checkout -q "$OPENWRT_COMMIT"
git checkout -q -B ex520v
git -c user.name=build -c user.email=build@localhost am -q "$TOP"/patches/*.patch

# 1) ubi0 (40MB) ve ubi (407MB) tek parca 447MB (0x1bf00000) olarak birlestirilir
python3 -c '
import re
p = "target/linux/mediatek/dts/mt7981b-tplink-ex520v.dts"
s = open(p).read()
s = re.sub(
    r"partition@2100000\s*\{[^}]*\};",
    "partition@2100000 {\n\t\t\t\tlabel = \"ubi0\";\n\t\t\t\treg = <0x02100000 0x1bf00000>;\n\t\t\t};",
    s,
    flags=re.S
)
s = re.sub(r"\s*partition@4900000\s*\{[^}]*\};", "", s, flags=re.S)
s = re.sub(r"\s*partition@ad00000\s*\{[^}]*\};", "", s, flags=re.S)
open(p, "w").write(s)
'

# 2) U-Boot acilisinda "kernel" volume guncellemesi icin standart sysupgrade ayari
python3 -c '
p = "target/linux/mediatek/image/filogic.mk"
s = open(p).read()
idx = s.index("define Device/tplink_ex520v")
end = s.index("endef", idx)
block = s[idx:end]
if "KERNEL_IN_UBI" in block and "CI_KERNPART" not in block:
    block = block.replace("KERNEL_IN_UBI := 1", "KERNEL_IN_UBI := 1\n  CI_KERNPART := kernel")
s = s[:idx] + block + s[end:]
open(p, "w").write(s)
'

cp "$TOP/config/feeds.conf" feeds.conf
./scripts/feeds update -a
./scripts/feeds install -a

cp -a "$TOP/files/." files/
cp "$TOP/config/ex520v.diffconfig" .config
make defconfig

make -j"$JOBS" download
make -j"$JOBS" || make -j1 V=s
