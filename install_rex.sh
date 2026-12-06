#!/bin/bash
# Rex (https://www.superlogical.com/rex): terminal multiplexer + server.
#   Linux : installs the per-user server (no sudo) and starts it at boot via systemd --user.
#   macOS : Rex.app is installed by hand; this only puts its CLI on PATH (~/.local/bin).
# The config (rex/init.lua) is symlinked to ~/.config/rex by install_core.sh.
# Safe to re-run (it also updates Rex on Linux).
#
#   ./install_rex.sh              install / update
#   REX_TAILNET=blade ./install_rex.sh   also expose this machine's server on your tailnet as "blade",
#                                        now and after every reboot (Linux: systemd drop-in + rex.service
#                                        enabled). Prints a sign-in link the first time; HTTPS certificates
#                                        must be enabled for the tailnet: https://login.tailscale.com/admin/dns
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
# `rex server tailscale on` alone only lasts until the server restarts, so on Linux we also
# (1) add a systemd drop-in so the server starts with --tailscale, and (2) enable rex.service so the
# server (and therefore the tailnet node) comes up at boot, not only when the first `rex` command connects.
if [ -n "${REX_TAILNET:-}" ]; then
    # the name ends up in a systemd unit and on the tailnet: hostname characters only
    if ! [[ "$REX_TAILNET" =~ ^[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?$ ]]; then
        echo "REX_TAILNET must be a hostname (letters, digits, '-'): '$REX_TAILNET'" >&2
        exit 1
    fi
    if [ "$os" == "Linux" ] && command -v systemctl >/dev/null 2>&1; then
        dropin=~/.config/systemd/user/rex.service.d
        mkdir -p "$dropin"
        cat > "$dropin/tailscale.conf" <<EOF
[Service]
ExecStart=
ExecStart=%h/.local/bin/rex server run --log-format text --tailscale --tailscale-hostname $REX_TAILNET
EOF
        systemctl --user daemon-reload
        systemctl --user enable rex.service
        echo "rex.service enabled at boot with --tailscale (drop-in: $dropin/tailscale.conf)"
    fi
    # turn it on now too, without restarting the server (a restart would end running sessions)
    rex server tailscale on --hostname "$REX_TAILNET"
    rex server status | grep -A3 '^tailscale' || true
    echo "If it says 'needs login', open the link above, then re-run: rex server tailscale on"
fi

rex version
