#!/bin/bash
# Desktop apps. Ubuntu/Debian, Arch and macOS.
source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"

apps_common="imagemagick ffmpeg"
apps_linux_ubuntu="inkscape gimp blender obs-studio nvidia-cuda-toolkit nvidia-modprobe"
apps_linux_arch="inkscape blender gimp"

projects=(hilma hypatia midigyver)

#   Install Applications
#   ===============================================================
if [ "$os" == "Linux" ]; then

    if [ -e /usr/bin/apt ]; then
        apt_refresh
        apt_install $apps_common

        # Raspberry Pi: only the common tools
        if ! is_rpi_32; then
            # Blender / OBS now come from Ubuntu's own repos (the old thomas-schiex and
            # obsproject PPAs are unmaintained / lag behind new releases).
            apt_install $apps_linux_ubuntu

            # Spotify: the apt repo needs a key that rotates; the snap is maintained by Spotify.
            if ! command -v spotify >/dev/null; then
                sudo snap install spotify
            fi

            # Visual Studio Code (apt-key is gone: use a keyring + signed-by)
            if ! command -v code >/dev/null; then
                sudo install -d -m 0755 /etc/apt/keyrings
                curl -fsSL https://packages.microsoft.com/keys/microsoft.asc | gpg --dearmor | sudo tee /etc/apt/keyrings/packages.microsoft.gpg >/dev/null
                echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/packages.microsoft.gpg] https://packages.microsoft.com/repos/code stable main" | sudo tee /etc/apt/sources.list.d/vscode.list >/dev/null
                apt_refresh
                apt_install code
            fi
        fi

    elif [ -e /usr/bin/pacman ]; then
        sudo pacman -Sy --needed $apps_common $apps_linux_arch
    fi

elif [ "$os" == "Darwin" ]; then
    ensure_brew
    brew install $apps_common
fi

[ -d ~/Desktop ] && cd ~/Desktop || exit 1

if [ ! -e /usr/local/bin/glslViewer ]; then
    git clone https://github.com/patriciogonzalezvivo/glslViewer.git
    ( cd glslViewer && make && sudo make install )
fi

for i in "${projects[@]}"; do
    git clone --depth 1 --recursive "git@github.com:patriciogonzalezvivo/${i}.git"
    ( cd "${i}" && mkdir -p build && cd build && cmake .. && make && sudo make install )
done
