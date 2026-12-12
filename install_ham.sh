#!/bin/bash
# Portable comms station: HF digital modes, CW, Meshtastic, ADS-B, AIS, weather satellites / GOES, GPS and radio tools.
# Platforms (detected in lib/common.sh): macos | debian (Ubuntu/Debian PC) | rpi (Raspberry Pi) | uconsole (CM4 + AIO v2).
# Only transmit where you are licensed and authorised.
# Skips what is already installed, so it is safe to re-run.
source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"

echo "Platform: $platform"

#   Package lists
#   ===============================================================
apps_hf="fldigi flrig js8call direwolf cw xcwcp cwdaemon morse2ascii ebook2cw"
apps_sdr="rtl-sdr rtl-433 multimon-ng gqrx-sdr gpredict sox"
apps_debian="wsjtx libhamlib-utils soapysdr-module-rtlsdr lighttpd pipx python3-gi gir1.2-gtk-3.0 \
    build-essential cmake git pkg-config libusb-1.0-0-dev librtlsdr-dev libairspy-dev libsoapysdr-dev libncurses-dev \
    zlib1g-dev libzstd-dev libnng-dev libpng-dev libjpeg-dev libproj-dev libopencv-dev libcurl4-openssl-dev"
apps_uconsole="sdrpp-brown"                             # sdrpp-brown / satdump come from the uConsole apt repo
apps_macos_formulae="hamlib rtl-sdr librtlsdr multimon-ng rtl_433 direwolf sox ebook2cw unixcw gpredict pipx cmake"
apps_macos_casks="wsjtx fldigi gqrx sdrpp satdump"      # names unverified: missing ones are skipped, not fatal

# Install packages one by one so a name that doesn't exist on this release doesn't abort the rest
apt_install_each() { for p in "$@"; do sudo -E apt-get install -y "$p" >/dev/null 2>&1 && echo "  + $p" || echo "  - $p (not available, skipped)"; done; }

# Meshtastic CLI (a Meshcore client can be added the same way with pipx)
install_meshtastic() {
    command -v meshtastic >/dev/null 2>&1 || pipx install "meshtastic[cli]"
    pipx ensurepath >/dev/null
}

#   macOS
#   ===============================================================
if [ "$platform" == "macos" ]; then
    ensure_brew
    for f in $apps_macos_formulae; do brew list "$f" >/dev/null 2>&1 || brew install "$f" || echo "  - $f (skipped)"; done
    for c in $apps_macos_casks; do brew list --cask "$c" >/dev/null 2>&1 || brew install --cask "$c" || echo "  - $c (skipped)"; done
    install_meshtastic
    echo
    echo "macOS: no GPS daemon, ADS-B/AIS/GOES decoders or hotspot here. Use the uConsole or a Linux box for those."
    exit 0
fi

#   Linux (apt)
#   ===============================================================
[ "$os" == "Linux" ] && [ -e /usr/bin/apt ] || { echo "Only macOS, Debian/Ubuntu and Raspberry Pi OS are supported"; exit 1; }

export DEBIAN_FRONTEND=noninteractive
apt_refresh
if [ "$platform" == "uconsole" ]; then
    apt_install_each $apps_hf $apps_sdr ${apps_debian/wsjtx /}     # wsjtx handled below
    apt_install_each $apps_uconsole satdump
    # The uConsole repo's wsjtx 2.7.0 clashes with Debian's wsjtx-data: use the matching Debian build
    dpkg -s wsjtx >/dev/null 2>&1 || sudo -E apt-get install -y wsjtx=2.6.1+repack-1
else
    apt_install_each $apps_hf $apps_sdr $apps_debian
    command -v satdump >/dev/null 2>&1 || echo "satdump: install from https://github.com/SatDump/SatDump/releases"
    command -v sdrpp >/dev/null 2>&1 || echo "sdrpp: install from https://github.com/AlexandreRouma/SDRPlusPlus/releases"
fi

# Serial / audio access for the Digirig, GPS and radios
sudo usermod -aG dialout,plugdev,audio "$USER"

install_meshtastic

#   GPS: gpsd (+ chrony time sync)
#   ===============================================================
bash "$here/install_gpsd.sh"
if [ "$platform" == "uconsole" ]; then
    sudo sed -i 's|^DEVICES=.*|DEVICES="/dev/ttyS0"|' /etc/default/gpsd   # AIO v2 GPS, not the USB dongle (ttyACM0)
    sudo systemctl restart gpsd 2>/dev/null || true
    # the AIO v2 GPS is powered off after every boot
    sudo install -m 644 "$here/rpi/aiov2-gps.service" /etc/systemd/system/aiov2-gps.service
    sudo systemctl daemon-reload && sudo systemctl enable --now aiov2-gps.service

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

#   ADS-B: readsb decoder + tar1090 map (http://<host>/tar1090)
#   ===============================================================
if ! command -v readsb >/dev/null 2>&1; then
    curl -fsSL https://raw.githubusercontent.com/wiedehopf/adsb-scripts/master/readsb-install.sh | sudo bash
fi
if [ ! -d /usr/local/share/tar1090 ]; then
    curl -fsSL https://raw.githubusercontent.com/wiedehopf/tar1090/master/install.sh | sudo bash
fi

#   AIS (marine): rtl-ais
#   ===============================================================
if ! command -v rtl_ais >/dev/null 2>&1; then
    cd ~ && git clone --depth 1 https://github.com/dgiardini/rtl-ais.git && cd rtl-ais || exit 1
    make && sudo make install
    cd ~ && rm -rf rtl-ais
fi

#   GOES HRIT/LRIT images and weather reports: goestools (goesrecv + goesproc)
#   ===============================================================
if ! command -v goesrecv >/dev/null 2>&1; then
    cd ~ && git clone --depth 1 --recursive https://github.com/pietern/goestools.git && cd goestools || exit 1
    mkdir build && cd build && cmake .. -DCMAKE_INSTALL_PREFIX=/usr/local && make -j"$(nproc)" && sudo make install
    cd ~ && rm -rf goestools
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
    install -m 755 "$here/local/bin/uconsole-ap-gui" ~/.local/bin/uconsole-ap-gui
    install -m 755 "$here/local/bin/uconsole-sdr-share" ~/.local/bin/uconsole-sdr-share
    install -m 755 "$here/local/bin/uconsole-lora" ~/.local/bin/uconsole-lora
    install -m 755 "$here/local/bin/uconsole-cw" ~/.local/bin/uconsole-cw
    install -m 755 "$here/local/bin/uconsole-rx-audio" ~/.local/bin/uconsole-rx-audio
    install -m 755 "$here/local/bin/uconsole-sdrpp-rig" ~/.local/bin/uconsole-sdrpp-rig
    # Reticulum: nomadnet (pulls rns/lxmf), config and boot-time rnsd
    pipx install nomadnet >/dev/null 2>&1 || true
    pipx install rns >/dev/null 2>&1 || true
    pipx upgrade rns >/dev/null 2>&1 || true   # rnsd must match the RNS version bundled in nomadnet
    mkdir -p ~/.reticulum
    [ -f ~/.reticulum/config ] && ! grep -q 'TCP Server' ~/.reticulum/config && cp ~/.reticulum/config ~/.reticulum/config.bak
    grep -q 'TCP Server' ~/.reticulum/config 2>/dev/null || install -m 644 "$here/reticulum/config.uconsole" ~/.reticulum/config
    sed "s|@USER@|$USER|; s|@HOME@|$HOME|" "$here/rpi/rnsd.service" | sudo tee /etc/systemd/system/rnsd.service >/dev/null
    sudo systemctl daemon-reload   # rnsd is not enabled at boot: start it with 'sudo systemctl start rnsd'
    install -m 644 "$here/local/share/applications/uconsole-ap.desktop" ~/.local/share/applications/uconsole-ap.desktop

    ~/.local/bin/uconsole-sdrpp-rig || true   # SDR++ Rigctl Client + Scanner modules

    # Lab599 TX-500 via Digirig: /dev/digirig + rigctld on 127.0.0.1:4532 when plugged in
    sudo install -m 644 "$here/rpi/99-digirig.rules" /etc/udev/rules.d/99-digirig.rules
    sed "s|@USER@|$USER|" "$here/rpi/rigctld-lab599.service" | sudo tee /etc/systemd/system/rigctld-lab599.service >/dev/null
    sudo systemctl daemon-reload && sudo udevadm control --reload
fi

echo
echo "Done. Log out/in for the new groups."
[ "$platform" == "uconsole" ] && echo "Power AIO v2 modules with: aiov2_ctl SDR on / GPS on / LORA on"
exit 0
