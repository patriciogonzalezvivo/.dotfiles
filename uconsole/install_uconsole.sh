#!/bin/bash
# uConsole (CM4 + AIO v2) specifics, also called by install_ham.sh:
#   AIO v2 GPS (off at boot, gpsd only while powered), LoRa SPI + MeshCore, Starlink hotspot, Reticulum, Digirig/TX-500.
# On a plain Raspberry Pi only the platform-neutral parts (hotspot, Reticulum, Digirig) are installed.
# Needs gpsd and pipx: run install_ham.sh (which calls this) or install_gpsd.sh first.
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"
here="$(dirname "$here")"   # repo root (common.sh sets it to this directory)

[ "$platform" == "uconsole" ] || [ "$platform" == "rpi" ] || { echo "uConsole / Raspberry Pi only" >&2; exit 1; }

if [ "$platform" == "uconsole" ]; then
    sudo sed -i 's|^DEVICES=.*|DEVICES="/dev/ttyS0"|' /etc/default/gpsd   # AIO v2 GPS, not the USB dongle (ttyACM0)
    # -b: read-only. gpsd's u-blox probing switches this (non-u-blox) module to a binary mode with a frozen fake position
    sudo sed -i 's|^GPSD_OPTIONS=.*|GPSD_OPTIONS="-n -b"|' /etc/default/gpsd
    # the AIO v2 GPS stays off at boot (power it with: aiov2_ctl GPS on); gpsd only runs while it is powered
    sudo systemctl disable --now aiov2-gps.service 2>/dev/null || true
    sudo rm -f /etc/systemd/system/aiov2-gps.service
    sudo systemctl disable gpsd.service gpsd.socket 2>/dev/null || true
    sudo install -m 755 "$here/uconsole/bin/uconsole-gps-watch" /usr/local/bin/uconsole-gps-watch
    sudo install -m 644 "$here/uconsole/uconsole-gps-watch.service" /etc/systemd/system/uconsole-gps-watch.service
    sudo systemctl daemon-reload && sudo systemctl enable --now uconsole-gps-watch.service

    # LoRa (SX1262) sits on SPI1; the radio is powered on demand by uconsole-lora
    if ! grep -q '^dtoverlay=spi1-1cs' /boot/firmware/config.txt; then
        printf '\n# LoRa (SX1262 on SPI1)\ndtparam=spi=on\ndtoverlay=spi1-1cs\n' | sudo tee -a /boot/firmware/config.txt >/dev/null
        echo "SPI1 enabled for LoRa: reboot required"
    fi
    # MeshCore console: the apt repo only serves the trixie build, so take the matching release .deb
    if ! dpkg -s meshcore-uconsole >/dev/null 2>&1; then
        mc_deb="meshcore-uconsole_1.14.0-1.$(lsb_release -cs)_arm64.deb"
        curl -fsSL -o "/tmp/$mc_deb" "https://github.com/cwill747/meshcore-uconsole/releases/download/v1.14.0/$mc_deb" \
            && sudo -E apt-get install -y "/tmp/$mc_deb" || echo "meshcore-uconsole: install failed"
    fi
fi

#   Starlink sharing (Raspberry Pi / uConsole): Starlink -> Ethernet (USB adapter), shared over Wi-Fi.
#   A NetworkManager hotspot profile that never autostarts, plus a small GTK on/off switch with live traffic.
#   ===============================================================
if [ "$platform" == "uconsole" ] || [ "$platform" == "rpi" ]; then
    if command -v nmcli >/dev/null 2>&1 && ! nmcli -t -f NAME connection show | grep -qx uconsole-ap; then
        ap_pass="${AP_PASSWORD:-$(head -c 12 /dev/urandom | base64 | tr -dc 'A-Za-z0-9' | head -c 12)}"
        sudo nmcli connection add type wifi ifname wlan0 con-name uconsole-ap autoconnect no ssid "${AP_SSID:-uconsole}" \
            802-11-wireless.mode ap 802-11-wireless.band bg ipv4.method shared \
            wifi-sec.key-mgmt wpa-psk wifi-sec.psk "$ap_pass"
        echo "Hotspot profile uconsole-ap created (SSID ${AP_SSID:-uconsole}, password $ap_pass)"
    fi
    mkdir -p ~/.local/bin ~/.local/share/applications
    install -m 755 "$here/uconsole/bin/uconsole-ap-gui" ~/.local/bin/uconsole-ap-gui
    install -m 755 "$here/uconsole/bin/uconsole-sdr-share" ~/.local/bin/uconsole-sdr-share
    install -m 755 "$here/uconsole/bin/uconsole-lora" ~/.local/bin/uconsole-lora
    install -m 755 "$here/uconsole/bin/uconsole-cw" ~/.local/bin/uconsole-cw
    install -m 755 "$here/uconsole/bin/uconsole-rx-audio" ~/.local/bin/uconsole-rx-audio
    install -m 755 "$here/uconsole/bin/uconsole-sdrpp-rig" ~/.local/bin/uconsole-sdrpp-rig
    install -m 755 "$here/uconsole/bin/uconsole-js8call-setup" ~/.local/bin/uconsole-js8call-setup
    install -m 755 "$here/uconsole/bin/uconsole-js8" ~/.local/bin/uconsole-js8
    install -m 755 "$here/uconsole/bin/uconsole-js8map" ~/.local/bin/uconsole-js8map
    # Reticulum: nomadnet (pulls rns/lxmf), config and boot-time rnsd
    pipx install nomadnet >/dev/null 2>&1 || true
    pipx install rns >/dev/null 2>&1 || true
    pipx upgrade rns >/dev/null 2>&1 || true   # rnsd must match the RNS version bundled in nomadnet
    mkdir -p ~/.reticulum
    [ -f ~/.reticulum/config ] && ! grep -q 'TCP Server' ~/.reticulum/config && cp ~/.reticulum/config ~/.reticulum/config.bak
    grep -q 'TCP Server' ~/.reticulum/config 2>/dev/null || install -m 644 "$here/uconsole/reticulum.config" ~/.reticulum/config
    sed "s|@USER@|$USER|; s|@HOME@|$HOME|" "$here/uconsole/rnsd.service" | sudo tee /etc/systemd/system/rnsd.service >/dev/null
    sudo systemctl daemon-reload   # rnsd is not enabled at boot: start it with 'sudo systemctl start rnsd'
    install -m 644 "$here/uconsole/uconsole-ap.desktop" ~/.local/share/applications/uconsole-ap.desktop

    ~/.local/bin/uconsole-sdrpp-rig || true   # SDR++ Rigctl Client + Scanner modules
    ~/.local/bin/uconsole-js8call-setup || true   # JS8Call -> rigctld (needs JS8Call run once, and closed)

    # GridTracker 2 (station map; arm64 .deb from gridtracker.org, ~150 MB, updates itself). JS8Call needs its "WSJT-X server" mode.
    if ! dpkg -s gridtracker2 >/dev/null 2>&1; then
        gt_deb="GridTracker2-2.261211.0-arm64.deb"
        curl -fsSL -o "/tmp/$gt_deb" "https://download2.gridtracker.org/$gt_deb" \
            && sudo apt-get install -y "/tmp/$gt_deb" || echo "GridTracker: install failed"
    fi

    "$here/uconsole/install_js8spotter.sh" || echo "JS8Spotter: install failed"
    # qrz is built from source (30+ min on a CM4): run uconsole/install_qrz.sh yourself, here it only runs when asked
    [ -n "$WITH_QRZ" ] && { "$here/uconsole/install_qrz.sh" || echo "qrz: install failed"; }

    # Lab599 TX-500 via Digirig: /dev/digirig + rigctld on 127.0.0.1:4532 when plugged in
    sudo install -m 644 "$here/uconsole/99-digirig.rules" /etc/udev/rules.d/99-digirig.rules
    sed "s|@USER@|$USER|" "$here/uconsole/rigctld-lab599.service" | sudo tee /etc/systemd/system/rigctld-lab599.service >/dev/null
    sudo systemctl daemon-reload && sudo udevadm control --reload
fi

echo
[ "$platform" == "uconsole" ] && echo "Power AIO v2 modules with: aiov2_ctl SDR on / GPS on / LORA on"
exit 0
