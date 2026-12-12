# Shared helpers for install_*.sh. Source with:  source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"
# (install_core.sh is excluded on purpose: it can run via curl before the repo exists.)

os=$(uname)
arq=$(uname -m)
here="$(cd "$(dirname "${BASH_SOURCE[1]:-$0}")" && pwd)"

is_rpi_32() { [ "$arq" = "armv6l" ] || [ "$arq" = "armv7l" ]; }

# Platform detection: macos | uconsole | rpi | debian (Ubuntu/Debian PC) | arch | other
is_rpi() { grep -qi "raspberry pi" /proc/device-tree/model 2>/dev/null; }
is_uconsole() { is_rpi && { command -v aiov2_ctl >/dev/null 2>&1 || grep -qs "clockworkpi-uconsole" /boot/firmware/config.txt /boot/config.txt; }; }
detect_platform() {
    if [ "$os" == "Darwin" ]; then echo macos
    elif is_uconsole; then echo uconsole
    elif is_rpi; then echo rpi
    elif [ -e /usr/bin/apt ]; then echo debian
    elif [ -e /usr/bin/pacman ]; then echo arch
    else echo other
    fi
}
platform=$(detect_platform)

# Homebrew (the old `ruby -e "$(curl ...)"` installer was removed upstream)
ensure_brew() {
    if ! command -v brew >/dev/null 2>&1 && [ ! -x /opt/homebrew/bin/brew ] && [ ! -x /usr/local/bin/brew ]; then
        /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    fi
    [ -x /opt/homebrew/bin/brew ] && eval "$(/opt/homebrew/bin/brew shellenv)"
    brew update
}

apt_refresh() { sudo apt-get update; }
apt_install() { sudo apt-get install -y "$@"; }

# Python packages: NEVER `sudo pip install` (PEP 668 "externally-managed-environment" on
# Ubuntu >= 23.04 / Raspberry Pi OS >= Bookworm, and it can break system tools).
# Libraries go into a venv; command-line apps go through pipx.
venv_install() {   # venv_install <venv-dir> <pip packages...>
    local dir="$1"; shift
    [ -d "$dir" ] || python3 -m venv "$dir"
    "$dir/bin/pip" install --upgrade pip
    "$dir/bin/pip" install "$@"
}
