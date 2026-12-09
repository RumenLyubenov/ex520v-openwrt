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

# Mevcut kullanimdaki faydali paketler
echo "CONFIG_PACKAGE_luci-app-sqm=y" >> .config
echo "CONFIG_PACKAGE_luci-i18n-sqm-tr=y" >> .config
echo "CONFIG_PACKAGE_luci-app-adblock-fast=y" >> .config
echo "CONFIG_PACKAGE_luci-i18n-adblock-fast-tr=y" >> .config
echo "CONFIG_PACKAGE_luci-app-https-dns-proxy=y" >> .config
echo "CONFIG_PACKAGE_luci-i18n-https-dns-proxy-tr=y" >> .config
echo "CONFIG_PACKAGE_luci-app-ddns=y" >> .config
echo "CONFIG_PACKAGE_luci-i18n-ddns-tr=y" >> .config
echo "CONFIG_PACKAGE_luci-app-upnp=y" >> .config
echo "CONFIG_PACKAGE_luci-i18n-upnp-tr=y" >> .config
echo "CONFIG_PACKAGE_luci-app-dashboard=y" >> .config
echo "CONFIG_PACKAGE_luci-i18n-dashboard-tr=y" >> .config

# USB Depolama ve Dosya Sistemi Suruculeri (NTFS, exFAT, FAT32, EXT4)
echo "CONFIG_PACKAGE_block-mount=y" >> .config
echo "CONFIG_PACKAGE_kmod-usb-storage=y" >> .config
echo "CONFIG_PACKAGE_kmod-usb-storage-uas=y" >> .config
echo "CONFIG_PACKAGE_kmod-fs-ntfs3=y" >> .config
echo "CONFIG_PACKAGE_kmod-fs-exfat=y" >> .config
echo "CONFIG_PACKAGE_kmod-fs-vfat=y" >> .config
echo "CONFIG_PACKAGE_kmod-fs-ext4=y" >> .config

# Ag Dosya Paylasimi (Hafif SMB Sunucusu - ksmbd)
echo "CONFIG_PACKAGE_ksmbd-server=y" >> .config
echo "CONFIG_PACKAGE_luci-app-ksmbd=y" >> .config
echo "CONFIG_PACKAGE_luci-i18n-ksmbd-tr=y" >> .config

make defconfig

rm -rf files
cp -R "$TOP/files" files

make -j"$JOBS" download
make -j"$JOBS" world
ls -l bin/targets/mediatek/filogic/
