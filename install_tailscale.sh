#!/bin/bash
# System Tailscale node "<hostname>-ts": plain SSH between my machines over the tailnet.
# Separate from Rex's embedded node ("<hostname>", see install_rex.sh), so both names exist per machine.
# Linux only. Prints a sign-in link the first time.
#
#   ./install_tailscale.sh            # node name = $(hostname)-ts
#   TS_NAME=stealth-ts ./install_tailscale.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"
set -euo pipefail

[ "$os" == "Linux" ] || { echo "Linux only (macOS: install the Tailscale app)" >&2; exit 1; }

name="${TS_NAME:-$(hostname -s)-ts}"
if ! [[ "$name" =~ ^[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?$ ]]; then
    echo "TS_NAME must be a hostname (letters, digits, '-'): '$name'" >&2
    exit 1
fi

# sshd must be up: the tailnet node only routes to it
if [ -e /usr/bin/apt ]; then
    apt_refresh
    apt_install openssh-server curl
fi
sudo systemctl enable --now ssh 2>/dev/null || sudo systemctl enable --now sshd

if ! command -v tailscale >/dev/null 2>&1; then
    tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
    curl -fsSL https://tailscale.com/install.sh -o "$tmp/install.sh"
    sudo sh "$tmp/install.sh"
fi
sudo systemctl enable --now tailscaled

sudo tailscale up --hostname "$name"
tailscale status | head -5
