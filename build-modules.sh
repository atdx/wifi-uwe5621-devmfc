#!/bin/bash
# Build ulang driver UWE5621 untuk kernel yang sedang berjalan.
# Dipakai kalau versi kernel image devmfc bukan 6.18.64-meson64
# (atau kalau modul prebuilt gagal dimuat).
# Butuh internet + hak root. Usage: sudo ./build-modules.sh
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
SRC="$DIR/src/uwe5631-aml"
KREL="$(uname -r)"

if [ "$(id -u)" -ne 0 ]; then
    echo "Jalankan sebagai root: sudo $0"
    exit 1
fi
if [ ! -d "$SRC" ]; then
    echo "Folder source tidak ditemukan: $SRC"
    exit 1
fi

echo "[*] Install paket build..."
apt-get update -qq
DEBIAN_FRONTEND=noninteractive apt-get install -y -qq \
    build-essential make gcc libc6-dev bison flex libssl-dev bc libelf-dev dpkg wget ca-certificates

BUILD="/lib/modules/$KREL/build"
if [ ! -e "$BUILD" ]; then
    TAG="v${KREL%%-*}"   # contoh: 6.18.64-meson64 -> v6.18.64
    echo "[*] linux-headers untuk $KREL belum terpasang, mencari di GitHub release $TAG ..."
    API="https://api.github.com/repos/devmfc/debian-on-amlogic/releases/tags/$TAG"
    URL="$(wget -qO- "$API" | grep -oE 'https://[^"]*linux-headers-[^"]*_arm64\.deb' | head -n1)"
    if [ -z "$URL" ]; then
        echo "Gagal menemukan linux-headers untuk $KREL di release $TAG"
        echo "Cek manual: https://github.com/devmfc/debian-on-amlogic/releases"
        exit 1
    fi
    echo "[*] Download: $URL"
    wget -q -O "/tmp/linux-headers-$KREL.deb" "$URL"
    dpkg -i "/tmp/linux-headers-$KREL.deb"
    rm -f "/tmp/linux-headers-$KREL.deb"
fi

echo "[*] Build modul terhadap $KREL ..."
cd "$SRC"
export KERNEL_SRC="$BUILD"
export ARCH=arm64
export CROSS_COMPILE=
export M="$SRC"
unset OUT_DIR
make modules

echo "[*] Install modul ke /lib/modules/$KREL/updates/ ..."
install -d "/lib/modules/$KREL/updates"
install -m 644 BSP/uwe5621_bsp_sdio.ko "/lib/modules/$KREL/updates/uwe5621_bsp_sdio.ko"
install -m 644 WIFI/sprdwl_ng.ko "/lib/modules/$KREL/updates/sprdwl_ng.ko"
depmod -a "$KREL"

echo "[+] Build & install selesai untuk $KREL."
echo "    Lanjutkan dengan: sudo $DIR/install-wifi.sh --load"
