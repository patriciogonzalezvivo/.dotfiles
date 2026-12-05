#!/bin/bash
# GPS dongle for Raspberry Pi (based on km4ack's pi-scripts).
source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"

apps_linux_debian_common="gpsd gpsd-clients python3-gps chrony"   # python-gps (py2) no longer exists

[ "$os" == "Linux" ] && [ -e /usr/bin/apt ] || { echo "Debian/Ubuntu/Raspberry Pi OS only"; exit 1; }

apt_refresh
apt_install $apps_linux_debian_common

# gpsd defaults from this repo (backup the stock file once)
[ -e /etc/default/gpsd.org ] || sudo cp /etc/default/gpsd /etc/default/gpsd.org
sudo cp "$here/gpsd" /etc/default/gpsd

grep -q 'refclock SHM 0' /etc/chrony/chrony.conf 2>/dev/null || \
    echo "refclock SHM 0 offset 0.5 delay 0.2 refid NMEA" | sudo tee -a /etc/chrony/chrony.conf >/dev/null

sudo systemctl enable --now gpsd chrony 2>/dev/null || true

echo
echo "Instructions: https://github.com/km4ack/pi-scripts (gps-instruction). Reboot to complete."
