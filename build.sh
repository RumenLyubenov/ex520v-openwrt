#!/bin/sh
# Builds OpenWrt for the TP-Link EX520v from pinned upstream sources plus the
# device support patch in patches/. Output: openwrt/bin/targets/mediatek/filogic/
#
# Usage: ./build.sh [jobs]

set -e

OPENWRT_URL=https://github.com/openwrt/openwrt.git

TOP=$(cd "$(dirname "$0")" && pwd)
JOBS="${1:-$(nproc)}"

if [ ! -d "$TOP/openwrt/.git" ]; then
	git clone "$OPENWRT_URL" "$TOP/openwrt"
fi
cd "$TOP/openwrt"
git checkout -q openwrt-25.12
git checkout -q -B ex520v
git -c user.name=build -c user.email=build@localhost am -q "$TOP"/patches/*.patch

cp "$TOP/config/feeds.conf" feeds.conf
./scripts/feeds update -a
./scripts/feeds install -a

cp "$TOP/config/ex520v.diffconfig" .config
echo "CONFIG_PACKAGE_luci-app-sqm=y" >> .config
echo "CONFIG_PACKAGE_luci-i18n-sqm-tr=y" >> .config
make defconfig

rm -rf files
cp -R "$TOP/files" files

make -j"$JOBS" download
make -j"$JOBS" world
ls -l bin/targets/mediatek/filogic/
