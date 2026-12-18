#!/bin/bash
# Install driver WiFi Unisoc UWE5621 (Advan AT01 / Akari AX810)
# ke image devmfc (Debian Trixie / Ubuntu) yang sedang berjalan.
# Usage: sudo ./install-wifi.sh [--load]
set -u

DIR="$(cd "$(dirname "$0")" && pwd)"
KREL="$(uname -r)"
LOAD=0
[ "${1:-}" = "--load" ] && LOAD=1

if [ "$(id -u)" -ne 0 ]; then
    echo "Jalankan sebagai root: sudo $0"
    exit 1
fi

echo "[*] Kernel aktif: $KREL"

# 1. Firmware, ini, dan konfigurasi modules-load
install -d /lib/firmware/unisoc
install -m 644 "$DIR/files/lib/firmware/unisoc/wcnmodem.bin" /lib/firmware/unisoc/wcnmodem.bin
install -d /vendor/etc
install -m 644 "$DIR/files/vendor/etc/wifi_56630001_3ant.ini" /vendor/etc/wifi_56630001_3ant.ini
install -d /etc/modules-load.d
install -m 644 "$DIR/files/etc/modules-load.d/wifi-uwe5621.conf" /etc/modules-load.d/wifi-uwe5621.conf
echo "[+] firmware (/lib/firmware/unisoc/wcnmodem.bin), ini (/vendor/etc/wifi_56630001_3ant.ini),"
echo "    dan /etc/modules-load.d/wifi-uwe5621.conf terpasang"

# 2. Modul kernel sesuai versi kernel yang sedang berjalan
KO_DIR="$DIR/prebuilt/$KREL"
if [ -f "$KO_DIR/uwe5621_bsp_sdio.ko" ] && [ -f "$KO_DIR/sprdwl_ng.ko" ]; then
    install -d "/lib/modules/$KREL/updates"
    install -m 644 "$KO_DIR/uwe5621_bsp_sdio.ko" "/lib/modules/$KREL/updates/uwe5621_bsp_sdio.ko"
    install -m 644 "$KO_DIR/sprdwl_ng.ko" "/lib/modules/$KREL/updates/sprdwl_ng.ko"
    depmod -a "$KREL"
    echo "[+] Modul prebuilt untuk $KREL terpasang di /lib/modules/$KREL/updates/"
else
    echo "[!] Belum ada modul prebuilt untuk kernel $KREL."
    echo "    Jalankan dulu: sudo $DIR/build-modules.sh"
    echo "    lalu ulangi  : sudo $DIR/install-wifi.sh --load"
    exit 2
fi

# 3. Opsional: langsung muat driver sekarang tanpa reboot
if [ "$LOAD" = "1" ]; then
    modprobe uwe5621_bsp_sdio
    sleep 3
    modprobe sprdwl_ng
    sleep 2
    ip link set wlan0 up 2>/dev/null || true
    echo
    echo "[*] Status interface WiFi:"
    iw dev 2>/dev/null | grep -E "Interface|type" || true
    echo "[*] Entri terakhir dmesg WCN:"
    dmesg | grep -i "WCN:" | tail -3
fi

echo
echo "Selesai. Setelah reboot, driver akan dimuat otomatis lewat /etc/modules-load.d/wifi-uwe5621.conf."
echo "Konek ke WiFi: nmtui   (atau)   nmcli device wifi connect \"NAMA_SSID\" password \"PASSWORD\""
