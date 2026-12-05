#!/bin/bash
# Network / security tools. Only run on machines/networks you own or are authorised to test.
source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"

apps_common="nmap ngrep aircrack-ng"                          # cross-platform
apps_linux_common="lsof tcpdump iotop fail2ban netcat-openbsd macchanger net-tools"
apps_linux_ubuntu="wireshark"
apps_linux_arch="gnu-netcat"
# dropped: dstat (unmaintained; use `dool` or `btop`), `nc` (built into macOS; not a brew formula)

if [ "$os" == "Linux" ]; then

    if [ -e /usr/bin/apt ]; then
        apt_refresh
        apt_install $apps_common $apps_linux_common
        is_rpi_32 || apt_install $apps_linux_ubuntu
    elif [ -e /usr/bin/pacman ]; then
        sudo pacman -Sy --needed $apps_common $apps_linux_arch
    fi

    # Out-of-tree driver for TP-Link TL-WN722N v2/v3 (RTL8188EUS). Often fails to build on
    # recent kernels (6.x) and the mainline rtl8xxxu driver may already work — opt in explicitly:
    #   INSTALL_RTL8188EUS=1 ./install_net.sh
    if [ "${INSTALL_RTL8188EUS:-0}" = "1" ]; then
        apt_install build-essential dkms "linux-headers-$(uname -r)" git
        cd ~ && git clone https://github.com/aircrack-ng/rtl8188eus.git && cd rtl8188eus || exit 1
        make && sudo make install
        printf 'blacklist r8188eu\nblacklist rtl8xxxu\n' | sudo tee /etc/modprobe.d/realtek.conf >/dev/null
        sudo rmmod r8188eu rtl8xxxu 2>/dev/null
        sudo modprobe 8188eu
    fi

elif [ "$os" == "Darwin" ]; then
    ensure_brew
    brew install $apps_common
fi
