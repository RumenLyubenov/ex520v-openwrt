#!/bin/sh
# Builds OpenWrt for the TP-Link EX520v from pinned upstream sources plus the
# device support patch in patches/. Output: openwrt/bin/targets/mediatek/filogic/
#
# Usage: ./build.sh [jobs]

set -e

HOST="github.com"
REPO="openwrt/openwrt.git"
OPENWRT_URL="https://${HOST}/${REPO}"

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

# 1. Zapret ve Gelismis Terminal Araclari
echo "CONFIG_PACKAGE_curl=y" >> .config
echo "CONFIG_PACKAGE_gawk=y" >> .config
echo "CONFIG_PACKAGE_unzip=y" >> .config
echo "CONFIG_PACKAGE_coreutils-sort=y" >> .config
echo "CONFIG_PACKAGE_iptables-mod-ipopt=y" >> .config
echo "CONFIG_PACKAGE_iptables-nft=y" >> .config
echo "CONFIG_PACKAGE_kmod-ipt-ipopt=y" >> .config
echo "CONFIG_PACKAGE_libnetfilter-queue1=y" >> .config
echo "CONFIG_PACKAGE_nano=y" >> .config
echo "CONFIG_PACKAGE_htop=y" >> .config

# 2. Mevcut Tum Arayuz Uygulamalarin ve Turkce Dil Paketleri
echo "CONFIG_PACKAGE_luci-ssl=y" >> .config
echo "CONFIG_PACKAGE_luci-i18n-base-tr=y" >> .config
echo "CONFIG_PACKAGE_luci-i18n-firewall-tr=y" >> .config
echo "CONFIG_PACKAGE_luci-i18n-package-manager-tr=y" >> .config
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

# 3. USB Depolama ve Tum Dosya Sistemi Suruculeri (NTFS, exFAT, FAT32, EXT4)
echo "CONFIG_PACKAGE_block-mount=y" >> .config
echo "CONFIG_PACKAGE_kmod-usb-storage=y" >> .config
echo "CONFIG_PACKAGE_kmod-usb-storage-uas=y" >> .config
echo "CONFIG_PACKAGE_kmod-fs-ntfs3=y" >> .config
echo "CONFIG_PACKAGE_kmod-fs-exfat=y" >> .config
echo "CONFIG_PACKAGE_kmod-fs-vfat=y" >> .config
echo "CONFIG_PACKAGE_kmod-fs-ext4=y" >> .config

# 4. Ag Dosya Paylasimi (ksmbd - Hafif SMB Sunucusu)
echo "CONFIG_PACKAGE_ksmbd-server=y" >> .config
echo "CONFIG_PACKAGE_luci-app-ksmbd=y" >> .config
echo "CONFIG_PACKAGE_luci-i18n-ksmbd-tr=y" >> .config

# 5. Hafif Indirme ve Torrent Yoneticisi (Aria2 + Modern Web Arayuzu AriaNg)
echo "CONFIG_PACKAGE_aria2=y" >> .config
echo "CONFIG_PACKAGE_ariang=y" >> .config

make defconfig

rm -rf files
cp -R "$TOP/files" files

make -j"$JOBS" download
make -j"$JOBS" world
ls -l bin/targets/mediatek/filogic/
