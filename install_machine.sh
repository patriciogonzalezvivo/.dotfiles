#!/bin/bash
# One entry point to make a new Linux machine match blade: shell/vim/tmux/kitty config, git identity,
# dev tools, Rex + tailnet nodes, GNOME settings/hotkeys. Needs sudo (asks once); safe to re-run.
#
#   ./install_machine.sh              # host name = $(hostname -s)
#   ./install_machine.sh stealth
#
# Tailscale/Rex print sign-in links the first time: approve both in your browser.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
host="${1:-$(hostname -s)}"

sudo -v
./install_core.sh
./install_git.sh
./install_dev.sh
REX_TAILNET="$host" ./install_rex.sh
TS_NAME="$host-ts" ./install_tailscale.sh
./install_gnome.sh
./install_power.sh
echo "Done. Log out and back in to apply GNOME extensions/hotkeys."
