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
# uConsole / Raspberry Pi specifics (AIO v2 GPS + LoRa, hotspot, Reticulum, Digirig): see uconsole/install_uconsole.sh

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

if [ "$platform" == "uconsole" ] || [ "$platform" == "rpi" ]; then
    bash "$here/uconsole/install_uconsole.sh"
fi

echo
echo "Done. Log out/in for the new groups."
exit 0
