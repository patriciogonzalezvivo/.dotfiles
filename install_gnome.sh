#!/bin/bash
# GNOME settings + hotkeys shared by blade / zenbook / stealth (Ubuntu GNOME).
# gnome/blade.dconf is a curated `dconf dump` of blade (keybindings, shell, dock, tiling, blur, terminal...).
# Per-machine stuff (notifications, gsconnect, background, world clocks) is deliberately excluded.
#
#   ./install_gnome.sh          load gnome/blade.dconf into the current user session
source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"
set -euo pipefail

[ "$os" == "Linux" ] || { echo "Linux only" >&2; exit 1; }
command -v dconf >/dev/null 2>&1 || apt_install dconf-cli

# over ssh there is no session bus: use the user's one
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
export DBUS_SESSION_BUS_ADDRESS="${DBUS_SESSION_BUS_ADDRESS:-unix:path=$XDG_RUNTIME_DIR/bus}"

# Ubuntu ships dock/ding/tiling-assistant/appindicators; blur-my-shell is the only user-installed one
if ! gnome-extensions list 2>/dev/null | grep -q '^blur-my-shell@aunetx$'; then
    apt_install pipx
    pipx install gnome-extensions-cli --system-site-packages || true
    ~/.local/bin/gext install blur-my-shell@aunetx || echo "install blur-my-shell by hand (Extension Manager)" >&2
fi
dconf load / < "$here/gnome/blade.dconf"
echo "GNOME settings loaded. Log out and back in (extensions are picked up at login)."
