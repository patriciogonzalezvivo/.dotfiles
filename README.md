
## Install with out cloning

```bash
curl -fsSL https://raw.githubusercontent.com/patriciogonzalezvivo/.dotfiles/main/install_core.sh -o install_core.sh
less install_core.sh   # read it first
bash install_core.sh   
```

## Install by cloning this repo

1. Install `git` 

```bash
sudo apt-get install git
```

2. Clone this repo at the home folder

```bash
cd ~  
git clone https://github.com/patriciogonzalezvivo/.dotfiles.git
cd .dotfiles
```

3. Run Install Core Apps

```bash
./install_core.sh
```

## Make a new Linux machine match blade

```bash
./install_machine.sh <hostname>   # core config + git + dev tools + Rex (<host>) + Tailscale (<host>-ts) + GNOME
```

Per-script details are below. Hardware-specific installers (SDR, ham, GPU) are never part of it.

## Other install scripts

* `install_dev.sh`: baseline CLI/dev toolchain (compilers, ripgrep, jq, Go, Rust, pipx, neovim...) shared by all my Linux machines

* `install_tools.sh`: Install desktop apps like Inkscape, Gimp, blender, etc

* `install_net.sh`: Install basic network tools

* `install_sdr.sh`: Software Define Radio apps

* `install_ham.sh`: Portable comms station (HF/FT8, Meshtastic, ADS-B, AIS, GOES, GPS, Starlink hotspot) for the uConsole + AIO v2. On the uConsole it calls `uconsole/install_uconsole.sh` (radio scripts and settings: `docs/uconsole-radio.md`)
* `uconsole/install_js8spotter.sh`: JS8Spotter (JS8Call companion, cloned to `~/.local/share/js8spotter`, launcher `js8spotter`); installed by `uconsole/install_uconsole.sh`
* `uconsole/install_qrz.sh`: `qrz` QRZ.com lookup CLI built from source with Conan (no arm64 release, 30+ min on a CM4); `WITH_QRZ=1 uconsole/install_uconsole.sh` or run it directly
* `uconsole/install_uconsole.sh`: uConsole-only setup: AIO v2 GPS off at boot with gpsd started only while it is powered (`uconsole-gps-watch`), LoRa SPI, MeshCore, hotspot, Reticulum, Digirig/TX-500

* `install_python.sh`: Install Python with env sandboxes

* `install_of.sh`: Install OpenFrameworks, my project and the addons I use the most

* `install_rex.sh`: Install [Rex](https://www.superlogical.com/rex) (Linux: per-user server started at boot; macOS: link the CLI from Rex.app). See `rex/README.md` for the tailnet setup

* `install_tailscale.sh`: system Tailscale node `<hostname>-ts` (+ sshd) so my Linux machines can SSH to each other. Pair with `REX_TAILNET=<hostname> ./install_rex.sh` for the Rex node

* `install_power.sh`: NVIDIA laptops: disable GPU runtime power management and enable the nvidia suspend/resume services (fixes GPU hangs and bad resume on blade)
* `install_gnome.sh`: load blade's GNOME settings and hotkeys (`gnome/blade.dconf`) on zenbook / stealth

## Raspberry Pi specific scripts

* `rpi/install_xfce.sh`: Replace the X11 window manager for Xfce

* `rpi/install_rplay.sh`: Install RPlay

* `rpi/install_gpsd.sh`: Install GPS device

* `rpi/install_hotspot.sh`: Install Automatic HotSpot deamon. In case of using Buster distribution use: `install_hotspot_buster.sh`

## Hardware Specific documentation

* [Razer Blade Stealth late 2019](razer/README.md)

* [MacBook Pro](mbp/README.md)

* [RaspberryPi Zero controlling Celestron Telescope](rpi/telescope.md)

## Work vs personal separation

* `.gitconfig` (tracked) defaults to the **personal** identity. Work repos (remote under an Adobe org, or under `~/work/`) automatically switch to `~/.gitconfig-work` via `includeIf`. Check with `git whoami`.
* Never tracked, always per-machine: `~/.localrc` (secrets/work env vars, `chmod 600`), `~/.gitconfig-work`, `~/.gitconfig.local`, `~/.ssh/config`.
* `./install_git.sh` creates `~/.gitconfig.local`; the work file is opt-in (`INSTALL_WORK=1 ./install_git.sh`, work machine only); `ssh/config.example` is the SSH template (one key per identity).
* Templates: `git/`, `ssh/`. Rex config: `rex/` (symlinked to `~/.config/rex`).
