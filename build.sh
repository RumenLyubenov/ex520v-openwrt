#!/usr/bin/env bash
set -e

GH_HOST="github.com"
OPENWRT_URL="https://${GH_HOST}/openwrt/openwrt.git"
OPENWRT_COMMIT=44b73b738d18e424d86a34be3fb1d93cf3d718d6   # openwrt-25.12

TOP=$(cd "$(dirname "$0")" && pwd)
JOBS="${1:-$(nproc)}"

git clone --filter=blob:none --no-checkout "$OPENWRT_URL" openwrt
cd openwrt
git checkout -q "$OPENWRT_COMMIT"
git checkout -q -B ex520v
git -c user.name=build -c user.email=build@localhost am -q "$TOP"/patches/*.patch

# Genisletilmis tek parca UBI alani (parantez yapisini bozmadan regex ile)
python3 -c '
import re
p = "target/linux/mediatek/dts/mt7981b-tplink-ex520v.dts"
s = open(p).read()
s = re.sub(
    r"partition@2100000\s*\{[^}]*\};\s*partition@4900000\s*\{[^}]*\};",
    "partition@2100000 {\n\t\t\t\tlabel = \"ubi\";\n\t\t\t\treg = <0x2100000 0x1bf00000>;\n\t\t\t};",
    s,
    flags=re.S
)
open(p, "w").write(s)
'
sed -i 's/CI_UBIPART="ubi0"/CI_UBIPART="ubi"/' target/linux/mediatek/filogic/base-files/lib/upgrade/platform.sh

cp "$TOP/config/feeds.conf" feeds.conf
./scripts/feeds update -a
./scripts/feeds install -a

cp -a "$TOP/files/." files/
cp "$TOP/config/ex520v.diffconfig" .config
make defconfig

make -j"$JOBS" download
make -j"$JOBS" || make -j1 V=s
