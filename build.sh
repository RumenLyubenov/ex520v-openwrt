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

# 1) Dual-Boot Haritasi:
#    - ubi0 (0x02100000, 40MB): OpenWrt sistem/cekirdek
#    - ubi1 (0x04900000, 40MB): Orijinal Turk Telekom yazilimi (yazilabilir)
#    - ubi  (0x07100000, 367MB): OpenWrt rootfs_data (~315MB net bos alan)
python3 -c '
import re
p = "target/linux/mediatek/dts/mt7981b-tplink-ex520v.dts"
s = open(p).read()
s = re.sub(r"\s*partition@(7100000|8000000|8f00000|9e00000|ad00000)\s*\{[^}]*\};", "", s, flags=re.S)
s = s.replace(
"""\t\t\tpartition@4900000 {
\t\t\t\tlabel = "ubi1";
\t\t\t\treg = <0x4900000 0x2800000>;
\t\t\t\tread-only;
\t\t\t};""",
"""\t\t\tpartition@4900000 {
\t\t\t\tlabel = "ubi1";
\t\t\t\treg = <0x04900000 0x02800000>;
\t\t\t};

\t\t\tpartition@7100000 {
\t\t\t\tlabel = "ubi";
\t\t\t\treg = <0x07100000 0x16f00000>;
\t\t\t};"""
)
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
