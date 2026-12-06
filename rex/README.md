# Rex

`init.lua` is symlinked to `~/.config/rex/init.lua` by `install_core.sh` (macOS and Linux both use `~/.config`).

## Install

* Linux: `./install_rex.sh` (per-user, no sudo; the server starts at boot through `systemd --user`).
* macOS: install `Rex.app`, then `./install_rex.sh` links its CLI to `~/.local/bin/rex` (already first on PATH in `.zshrc`).
* Both also run `rex skill setup` to install the Claude Code skill into `~/.claude/skills/rex`.

## Reaching another machine

Rex hosts are per machine / per account (not tracked). From the machine you work on:

```bash
rex hosts add blade ssh://blade          # needs a Host entry in ~/.ssh/config (template: ssh/config.example)
rex server install --label blade ssh://blade   # installs Rex on the remote over ssh, no sudo (Linux only)
```

### Over the tailnet (works behind a VPN)

Run this ON each machine you want reachable (it only works against the local server):

```bash
REX_TAILNET=blade ./install_rex.sh       # = rex server tailscale on --hostname blade; on Linux also a systemd drop-in + rex.service enabled, so it comes back after a reboot. Prints a sign-in link
```

Requirements: the tailnet needs **HTTPS Certificates** enabled (https://login.tailscale.com/admin/dns), and the *client* machine needs a real Tailscale client (`brew install tailscale` / `tailscale up`) to resolve `*.ts.net` and route to it. Rex's embedded node only serves; it gives the machine no tailnet route.

```bash
rex hosts edit blade --endpoint https://blade.<tailnet>.ts.net --endpoint ssh://blade   # tailnet first, LAN ssh fallback
rex -S https://blade.<tailnet>.ts.net whoami    # should say "over tailscale"
```
