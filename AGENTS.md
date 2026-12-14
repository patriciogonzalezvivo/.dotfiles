# AGENTS.md

Personal dotfiles and machine installers for macOS (`mac`) and my Linux machines. Read this first, and **keep it and `README.md` up to date in the same commit as any change** (new script, moved file, new machine, new gotcha).

`README.md` is the user-facing list of install scripts. This file holds conventions, the machine inventory and the lessons learned.

## Conventions

- Scripts are `install_<thing>.sh` at the repo root, bash, idempotent (safe to re-run), and sourcing `lib/common.sh`:
  `source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"`. It provides `$os`, `$arq`, `$here` (repo dir), `$platform`
  (`macos|uconsole|rpi|debian|arch|other`), `apt_refresh`, `apt_install`, `ensure_brew`, `venv_install`.
  `install_core.sh` is the exception: it must work via `curl` before the repo exists.
- Never `sudo pip install` (PEP 668). Libraries go in a venv, CLI apps through `pipx`.
- Hardware-specific installers (SDR, ham, uConsole) are never part of `install_machine.sh`. GPU/NVIDIA ones are allowed only if they are a no-op without the hardware (`install_power.sh`).
- Helper commands live in `local/bin/` (installed to `~/.local/bin`, or `/usr/local/bin` for root services). everything uConsole-only (installers, `uconsole-*` commands in `uconsole/bin/`, systemd units, udev rules, Reticulum config) lives in `uconsole/`; generic Raspberry Pi scripts are in `rpi/`; GNOME settings in `gnome/`; per-app config in `nvim/ kitty/ git/ ssh/ rex/ gpsd/ razer/ gnuradio/ mbp/`.
- Pin versions that break (see Gotchas). Prefer a pinned download in `~/.local` over distro packages when the distro version is wrong.
- Commit with the Copilot `Co-authored-by` trailer. Don't commit secrets: ssh keys, tailnet auth, AP passwords are generated or typed at install time.
- `install_sdr.sh` may carry the owner's own uncommitted edits: don't commit or reformat it unless asked.

## Script map

| Script | Purpose |
|---|---|
| `install_core.sh` | symlink base dotfiles, zsh + oh-my-zsh |
| `install_git.sh` | git config (`~/.gitconfig.local` per machine) |
| `install_dev.sh` | apt toolchain + Vera/Astros build deps (X11 + Wayland dev headers, libcurl) + pinned nvim |
| `install_rex.sh` | Rex server as a per-user systemd service, tailnet node `<host>` (`REX_TAILNET=<host>`) |
| `install_tailscale.sh` | system Tailscale node `<host>-ts` + sshd (SSH between machines) |
| `install_gnome.sh` | load `gnome/blade.dconf` (blade's settings and hotkeys) |
| `install_power.sh` | NVIDIA laptops: runtime PM off + nvidia suspend/resume services |
| `install_machine.sh <host>` | core + git + dev + Rex + Tailscale + GNOME + power |
| `install_ham.sh` | comms station tools; on uConsole/Pi calls `uconsole/install_uconsole.sh` |
| `uconsole/install_uconsole.sh` | uConsole + AIO v2: GPS, LoRa, MeshCore, hotspot, Reticulum, Digirig/TX-500 (docs: `docs/uconsole-radio.md`) |
| `uconsole/install_js8spotter.sh`, `uconsole/install_qrz.sh` | JS8Spotter (git clone + launcher) and the `qrz` CLI (Conan source build, slow on Pi; opt-in from `uconsole/install_uconsole.sh` via `WITH_QRZ=1`) |
| `install_gpsd.sh`, `install_sdr.sh`, `install_net.sh`, `install_tools.sh`, `install_python.sh`, `install_of.sh`, `install_sync.sh` | single-purpose installers, see README |

## Machines

All Linux machines: user `patricio`. Each has a Rex tailnet node `<host>` and a system Tailscale node `<host>-ts` used for SSH.

| Host | Hardware / OS | Notes |
|---|---|---|
| mac | MacBook/Mac, macOS | the control machine; ssh config has `blade` (key `id_ed25519_blade`) |
| blade | Razer Blade 14 (2022), AMD 680M + RTX 3080 Ti, Ubuntu 26.04, kernel 6.11 OEM, NVIDIA 580 | reference for stealth/zenbook; `prime-select on-demand`; s2idle only |
| stealth | Razer Blade Stealth 2019, Intel Iris + GTX 1650 Max-Q, Ubuntu 26.04, kernel 7.0, NVIDIA 595-open | Wayland GNOME; right USB-C is Thunderbolt 3; its `~/.dotfiles` is an rsynced copy (no GitHub key) |
| zenbook | Asus Zenbook, Linux | sshd was off at last check: not set up yet |
| uconsole | ClockworkPi uConsole CM4 + HackerGadgets AIO v2, Raspberry Pi OS | labwc Wayland; GPS via `aiov2_ctl` (GPIO27) |

Reach them with `ssh blade`, `ssh stealth-ts`, `ssh uconsole-ts`. Steps needing `sudo` need a password: run `ssh -t <host> '<cmd>'` and let the owner type it, or ask the owner to run it.

## Gotchas learned (keep adding here)

- **Neovim:** 0.13 breaks the NvChad config. `install_dev.sh` pins `NVIM_VERSION` (v0.12.7) into `~/.local/nvim`.
- **Rex tailnet node** needs HTTPS certificates enabled on the tailnet and a sign-in link the first time. It is separate from the system `<host>-ts` node (plain sshd, `RunSSH false`).
- **NVIDIA modules must match the running kernel:** `linux-modules-nvidia-<ver>-open-<kernel>`; the `-generic-hwe-26.04` metapackage keeps them following updates. Missing modules show up as "only the Intel GPU".
- **NVIDIA hangs/resume (blade):** `NVreg_DynamicPowerManagement=0x02` (packaged default) caused Xid 119/154 GPU hangs on a power-source event; `NVreg_PreserveVideoMemoryAllocations=1` needs `nvidia-suspend/resume/hibernate.service` enabled. `install_power.sh` fixes both; the override file must keep the packaged name `nvidia-runtimepm.conf`.
- **uConsole GPS:** the AIO v2 GPS is off at boot and `gpsd`/`gpsd.socket` are disabled. `uconsole-gps-watch` (system service) polls GPIO27 (`pinctrl get 27`) and starts/stops gpsd to follow `aiov2_ctl GPS on|off` or its GUI. Clients (`cgps`) started while the GPS is off can't connect: start them after powering it on. `aiov2_ctl` only manages `meshtasticd` itself, not gpsd. gpsd must run with `-b` (read-only, set in `/etc/default/gpsd` by `uconsole/install_uconsole.sh`): its u-blox probing flips the module (NMEA `$GN…` at 9600 on `/dev/ttyS0`, not a real u-blox) into a binary mode reporting a frozen fake position `3000.0000,N,11960.0000,E`. Recover by power-cycling (`pinctrl 27 op dl`, then `dh`). Verify raw with `cat /dev/ttyS0` while gpsd is stopped.
- **uConsole LoRa:** `aiov2_ctl LORA on` starts `meshtasticd`; `uconsole-lora` stops it when another stack needs the radio.
- **Machine sync without GitHub keys:** rsync the repo (`rsync -a ~/.dotfiles/ host:.dotfiles/`); `git pull` on that machine would conflict with the copy.
- **Related project (Vera, Astros, glslViewer):** Vera auto-selects the Wayland/X11/DRM backend (`VERA_BACKEND`) and the discrete GPU on hybrid laptops (`VERA_GPU=integrated` opts out; falls back to the integrated GPU if window creation fails). Its build deps are installed by `install_dev.sh`. Details live in Vera's `AGENTS.md`.

## Adding things

1. New installer: `install_<thing>.sh`, executable, sources `lib/common.sh`, idempotent, header comment with usage.
2. Add it to the **README** list and to the **Script map** above (and to `install_machine.sh` only if it is hardware-independent or a safe no-op).
3. New machine: add a row to **Machines**, run `./install_machine.sh <host>`, verify `<host>` and `<host>-ts` appear in `tailscale status`.
4. Record any surprise in **Gotchas** with the cause and the fix.
