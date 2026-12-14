#!/bin/bash
# JS8Spotter (https://github.com/DanDawson/js8spotter): search-term traffic scanner companion for JS8Call (Python/tkinter).
# Cloned to ~/.local/share/js8spotter (its database lives there), launcher: ~/.local/bin/js8spotter.
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"
here="$(dirname "$here")"   # repo root (common.sh sets it to this directory)

[ "$os" == "Linux" ] && [ -e /usr/bin/apt ] || { echo "Debian/Ubuntu/Raspberry Pi OS only"; exit 1; }

apt_install git python3 python3-tk python3-pil python3-pil.imagetk

dir=~/.local/share/js8spotter
if [ -d "$dir/.git" ]; then git -C "$dir" pull -q --ff-only || echo "js8spotter: not updated (local changes?)"; else git clone -q https://github.com/DanDawson/js8spotter "$dir"; fi
[ -f "$dir/js8spotter.db" ] || cp "$dir/js8spotter.db.blank" "$dir/js8spotter.db"

mkdir -p ~/.local/bin ~/.local/share/applications
cat > ~/.local/bin/js8spotter <<EOF
#!/bin/sh
cd "$dir" && exec python3 js8spotter.py "\$@"
EOF
chmod 755 ~/.local/bin/js8spotter
cat > ~/.local/share/applications/js8spotter.desktop <<EOF
[Desktop Entry]
Type=Application
Name=JS8Spotter
Comment=Search term traffic scanner for JS8Call
Exec=$HOME/.local/bin/js8spotter
Icon=$dir/js8spotter.ico
Terminal=false
Categories=HamRadio;
EOF
echo "JS8Spotter installed: run js8spotter (JS8Call must have its TCP API enabled)"
