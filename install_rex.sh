#!/bin/bash
# Rex (https://www.superlogical.com/rex): terminal multiplexer + server.
#   Linux : installs the per-user server (no sudo) and starts it at boot via systemd --user.
#   macOS : Rex.app is installed by hand; this only puts its CLI on PATH (~/.local/bin).
# The config (rex/init.lua) is symlinked to ~/.config/rex by install_core.sh.
# Safe to re-run (it also updates Rex on Linux).
#
#   ./install_rex.sh              install / update
#   REX_TAILNET=blade ./install_rex.sh   also expose this machine's server on your tailnet as "blade"
#                                        (prints a sign-in link; HTTPS certificates must be enabled
#                                        for the tailnet: https://login.tailscale.com/admin/dns)
source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"
set -euo pipefail

mkdir -p ~/.local/bin
export PATH="$HOME/.local/bin:$PATH"

if [ "$os" == "Linux" ]; then
    # Read the official installer before running it (same habit as install_core.sh), then run it
    # per-user. It also runs `rex server install` when systemd is available.
    tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
    curl -fsSL https://pkgs.superlogical.com/rex/install.sh -o "$tmp/install.sh"
    sh "$tmp/install.sh" --user

elif [ "$os" == "Darwin" ]; then
    cli="/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex"
    if [ ! -x "$cli" ]; then
        echo "Rex.app not found in /Applications. Install the app first (https://www.superlogical.com/rex/docs/installation)." >&2
        exit 1
    fi
    ln -sfn "$cli" ~/.local/bin/rex
fi

# config symlink (install_core.sh does this too; harmless if already there)
mkdir -p ~/.config
[ -e ~/.config/rex ] || ln -sfn "$here/rex" ~/.config/rex

# Claude Code skill (per machine, not tracked)
rex skill setup || echo "note: 'rex skill setup' failed; run it by hand later"

# Optional: serve this machine's Rex server over the tailnet (Rex's built-in Tailscale node).
# This only works against the local server, so run it ON the machine you want to expose.
if [ -n "${REX_TAILNET:-}" ]; then
    rex server tailscale on
    rex server tailscale rename "$REX_TAILNET"
    rex server status | grep -A3 '^tailscale' || true
    echo "If it says 'needs login', open the link above, then re-run: rex server tailscale on"
fi

rex version
