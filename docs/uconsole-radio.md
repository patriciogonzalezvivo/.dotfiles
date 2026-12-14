# uConsole radio setup (TX-500 + Digirig)

Installed by `install_ham.sh` (uConsole/Raspberry Pi only).

| Piece | File | Notes |
|---|---|---|
| Stable CAT port | `uconsole/99-digirig.rules` | `/dev/digirig`, ModemManager ignored, starts rigctld on plug-in |
| Rig control | `uconsole/rigctld-lab599.service` | Hamlib 2050, 9600 baud, `localhost:4532` (bound to all interfaces), RTS/DTR held low |
| SDR++ <-> radio | `uconsole/bin/uconsole-sdrpp-rig` | Adds Rigctl Client + Scanner to `~/.config/sdrpp-brown` (the installed fork) |
| Radio audio | `uconsole/bin/uconsole-rx-audio` | Digirig input -> speaker loopback (default sink is the speaker) |
| CW decoder | `uconsole/bin/uconsole-cw` | Decodes Digirig audio to text |
| JS8Call | `uconsole/bin/uconsole-js8call-setup` | Rig = Hamlib NET rigctl, `localhost:4532`, grid FM05, TCP API on; timestamped backup of the ini |
| WSJT-X | manual | Rig = Hamlib NET rigctl, `localhost:4532`, audio = USB PnP Sound Device, PTT VOX |

## Lessons / safety
- RTS/DTR left high on the Digirig keys the radio (TX stuck even after a power cycle). `rigctld` runs with `-C rts_state=OFF,dtr_state=OFF`.
- Only `rigctld` may hold the serial port; flrig/fldigi must use Hamlib NET (`localhost:4532`), not the serial device.
- Keep **Enable Tx** and **Tune** off in WSJT-X/JS8Call unless transmitting; no callsign is set (listen only).
- VarAC (Windows x86) is not set up: it needs Wine + box64 on this ARM64 CM4.

## JS8Call previous values (before setup)
`Rig=None`, `CATNetworkPort=` (empty), `MyGrid=` (empty), `MyCall=` (empty), `TCPEnabled=false`, PTT = VOX,
audio in = Digirig (USB PnP Sound Device), audio out = built-in speaker.
Backups: `~/.config/JS8Call.ini.bak-*` on the device.

## uconsole-* commands (installed to `~/.local/bin` by `uconsole/install_uconsole.sh`)
| Command | What it does |
|---|---|
| `uconsole-lora meshtastic\|meshcore\|rnode\|off\|status` | Powers the AIO v2 LoRa radio and runs the chosen service/GUI |
| `uconsole-sdr-share start rtl_tcp\|sdrpp [port]` / `stop` / `status` | Shares the SDR over the network (rtl_tcp 1234, SDR++ server 5259) |
| `uconsole-ap-gui` | GTK on/off switch for the Starlink/Wi-Fi hotspot (`uconsole-ap` profile) |
| `uconsole-gps-watch` | Runs gpsd only while the AIO v2 GPS is powered (service `uconsole-gps-watch`) |
| `uconsole-rx-audio on\|off\|status` | Plays the Digirig receive audio on the speaker |
| `uconsole-cw [-w WPM] [-t HZ] [-v]` | Decodes CW audio from the Digirig to text (close other audio apps first) |
| `uconsole-sdrpp-rig` | Adds Rigctl Client + Scanner to SDR++ (close SDR++ first); then click **Start** in the Rigctl Client panel |
| `uconsole-js8call-setup [--grid FM05] [--call CALL]` | Points JS8Call at `rigctld` `localhost:4532`; close JS8Call first; backs up `~/.config/JS8Call.ini` |
| `uconsole-js8 [--calls]` | Listen-only console view of JS8Call through its TCP API (port 2442): received text, directed messages, spots. JS8Call must be running |
| `uconsole-js8map [--home FM05] [--port 8088]` | Leaflet map of heard JS8Call stations at `http://localhost:8088` (needs internet for tiles; stations show once their grid is known); data in `~/.local/share/uconsole-js8map/` |

**GridTracker 2** (arm64 .deb, ~150 MB, installed by `uconsole/install_uconsole.sh`) is the full-featured alternative. Its JS8Call support targets the *JS8Call-Improved* fork through the WSJT-X UDP server; the Debian JS8Call 2.2.0 may not work with it, so `uconsole-js8map` is the dependable option.

Rerun `uconsole/install_uconsole.sh` (or `install_ham.sh`, which calls it) to reinstall all of them.
