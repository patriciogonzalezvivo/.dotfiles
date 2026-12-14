#!/bin/bash
# qrz: command line QRZ.com XML client (https://github.com/rruchte/qrzclient).
# Upstream only ships x86_64 binaries, so on other machines (uConsole is aarch64) it is built from source with Conan.
# That builds OpenSSL and Poco: expect 30+ minutes on a Raspberry Pi CM4. Installs ~/.local/bin/qrz; skipped if already present.
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"
here="$(dirname "$here")"   # repo root (common.sh sets it to this directory)

[ "$os" == "Linux" ] && [ -e /usr/bin/apt ] || { echo "Debian/Ubuntu/Raspberry Pi OS only"; exit 1; }
[ -x ~/.local/bin/qrz ] && [ -z "$QRZ_REBUILD" ] && { echo "qrz already installed (QRZ_REBUILD=1 to rebuild)"; exit 0; }

apt_install build-essential git pipx
export PATH="$HOME/.local/bin:$PATH"
pipx install conan >/dev/null 2>&1 || true
pipx install cmake >/dev/null 2>&1 || true   # the project needs cmake >= 3.27 (Debian 12 ships 3.25)
conan profile detect --exist-ok >/dev/null

src=~/.cache/qrzclient
if [ -d "$src/.git" ]; then git -C "$src" pull -q --ff-only || true; else git clone -q https://github.com/rruchte/qrzclient "$src"; fi

cd "$src"
conan install . --build=missing -s build_type=Release -s compiler.cppstd=20 || exit 1
cmake --preset conan-release && cmake --build --preset conan-release -j"$(nproc)" --target qrz || exit 1
install -m 755 "$(find build -type f -name qrz -perm -u+x | head -1)" ~/.local/bin/qrz
echo "qrz installed: first run asks for your QRZ.com callsign and password (XML subscription required)"
