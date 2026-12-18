# Driver WiFi Unisoc UWE5621 untuk Advan AT01 / Akari AX810 (devmfc image)

Paket ini berisi driver WiFi yang **tidak ada di image devmfc** (kernel devmfc
tidak menyertakan modul UWE5621). Diambil dari STB Advan AT01 (hostname AX810)
yang sebelumnya sukses menjalankan WiFi dengan image devmfc Ubuntu 26.04
kernel `6.18.40-meson64`.

Chip WiFi: **Unisoc UWE5621** (chipid `0x56630001`, SDIO, 2.4 GHz + 5 GHz).

## Isi paket

| Path | Keterangan |
|---|---|
| `files/lib/firmware/unisoc/wcnmodem.bin` | Firmware WiFi (wajib) |
| `files/vendor/etc/wifi_56630001_3ant.ini` | Konfigurasi RF/antenna 3-ant (wajib, path hard-coded di driver) |
| `files/etc/modules-load.d/wifi-uwe5621.conf` | Auto-load modul saat boot (`uwe5621_bsp_sdio`, `sprdwl_ng`) |
| `prebuilt/6.18.64/` | Modul **siap pakai untuk kernel 6.18.64-meson64** (image devmfc terbaru v6.18.64: Debian Trixie 13.8 / Ubuntu Stonking 26.10) |
| `prebuilt/6.18.40/` | Modul asli yang bekerja di STB saat ini (kernel 6.18.40-meson64) |
| `src/uwe5631-aml/` | Source driver (sudah dipatch agar bisa dibuild di kernel 6.18) |
| `uwe5631-aml-src.tar.gz` | Arsip source yang sama |
| `install-wifi.sh` | Script install (firmware + config + modul sesuai `uname -r`) |
| `build-modules.sh` | Script build ulang dari source untuk kernel yang sedang berjalan |

## Kompatibilitas versi kernel (penting)

Modul `.ko` terikat versi kernel (vermagic). Cek dengan `uname -r`.

- `prebuilt/6.18.64/*.ko` → **untuk kernel `6.18.64-meson64`** (image devmfc
  rilis `v6.18.64`, 22 Nov 2026). Dibuild di STB memakai
  `linux-headers-6.18.64-meson64_20261122_arm64.deb` resmi devmfc.
  Vermagic terverifikasi: `6.18.64-meson64 SMP preempt mod_unload aarch64`.
  *Catatan: modul belum diuji boot di kernel 6.18.64 karena STB masih
  menjalankan 6.18.40. Kalau gagal dimuat, jalankan `build-modules.sh`.*
- `prebuilt/6.18.40/*.ko` → hanya untuk kernel `6.18.40-meson64`.
- Kernel versi lain → pakai `build-modules.sh` (butuh internet).

## Cara pakai di STB (setelah install Debian/Ubuntu devmfc terbaru)

1. Copy folder `wifi-uwe5621` ini ke STB, misal ke `/root/wifi-uwe5621`
   (bisa via `scp -r wifi-uwe5621 root@IP_STB:/root/`, USB flashdisk, atau
   ekstrak `wifi-uwe5621-devmfc.tar.gz`).

2. Cek kernel:

   ```bash
   uname -r
   # harus: 6.18.64-meson64  (agar prebuilt 6.18.64 bisa dipakai)
   ```

3. Install (sebagai root):

   ```bash
   cd /root/wifi-uwe5621
   chmod +x install-wifi.sh build-modules.sh
   ./install-wifi.sh --load
   ```

   Atau tanpa langsung load: `./install-wifi.sh` lalu reboot.

4. Kalau kernel bukan `6.18.64-meson64` (mis. image lebih baru lagi):

   ```bash
   ./build-modules.sh          # install build tools + headers, compile, install
   ./install-wifi.sh --load    # pasang firmware/config, muat driver
   ```

   Jika `--load` gagal saat driver sudah otomatis dimuat, reboot sekali:
   `reboot`.

5. Verifikasi:

   ```bash
   lsmod | grep -E 'uwe5621|sprdwl'
   dmesg | grep -i "WCN:" | tail
   iw dev                      # harus muncul wlan0
   rfkill list                 # wifi tidak soft-blocked
   ```

6. Konek ke WiFi:

   ```bash
   nmtui
   # atau:
   nmcli device wifi connect "NAMA_SSID" password "PASSWORD_ANDA"
   ```

## Yang dilakukan `install-wifi.sh`

- `/lib/firmware/unisoc/wcnmodem.bin`
- `/vendor/etc/wifi_56630001_3ant.ini`
- `/etc/modules-load.d/wifi-uwe5621.conf` (auto-load saat boot)
- `/lib/modules/<uname -r>/updates/uwe5621_bsp_sdio.ko`
- `/lib/modules/<uname -r>/updates/sprdwl_ng.ko`
- `depmod -a <uname -r>`

## Catatan

- **Bluetooth tidak termasuk**: driver BT UWE5621 tidak dibuat/dikonfigurasi;
  di STB sebelumnya bluetooth modul ada tapi tidak ada adapter `hci` yang muncul.
- Warning kernel `netdevice: wlan0: Incorrect netdev->dev_addr` saat wlan0
  dibuka bersifat non-fatal; WiFi tetap bisa scan dan konek.
- Jika menggunakan NetworkManager, service bawaan `wpa_supplicant@wlan0` bisa
  dimatikan agar tidak failed: `systemctl disable --now wpa_supplicant@wlan0`.
- Asal source: attachment `uwe5631-aml.zip` di diskusi devmfc
  https://github.com/devmfc/debian-on-amlogic/discussions/240 (berbasis
  https://github.com/CoreELEC/uwe5631-aml, branch `linux-5.15`, dipatch untuk
  kernel 6.18). Lisensi GPLv2. Firmware & ini diambil dari STB yang berjalan.
- SHA256:
  - `wcnmodem.bin`: `2FA921E105FE98DC29B14E0D6EB0CEADDD7555E2AAEE81ABC83BD9618C4D74D0`
  - `wifi_56630001_3ant.ini`: `66650CF7682C767A10399020E5294B74DA233CDFFEE20310CDB005AE43B79B9F`
  - `prebuilt/6.18.64/uwe5621_bsp_sdio.ko`: `2604A81C183DB6FCA76D3B4FA011F5303B0C966F61C42BD6790A1DAECCB085DF`
  - `prebuilt/6.18.64/sprdwl_ng.ko`: `206FAF342277FAB0201B3FDF0395AA08C115AF6CDDFEA9E58FE5E0AE25BCC01E`
  - `prebuilt/6.18.40/uwe5621_bsp_sdio.ko`: `2BBEF831DE2B5EE80DC82EF86C9A93EA70BEEE2F249A29BE9911C228202204F7`
  - `prebuilt/6.18.40/sprdwl_ng.ko`: `60A7ACE410335228DAB9C18FF09217B9E422B81A598FA26BA2C68F5A08FDA98F`
