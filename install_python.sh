#!/bin/bash
# Python dev environment. Python 2 packages are gone from every supported distro; this
# uses python3 + venv (stdlib) and never touches the system site-packages.
source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"

apps_osx="python freetype pyqt sdl2 sdl2_image sdl2_ttf sdl2_mixer gstreamer pipx"
apps_linux_common="python3-dev python3-pip python3-venv python3-setuptools pipx libxml2-dev libxslt1-dev python3-lxml xclip xsel"
apps_linux_rpi="libsdl2-dev libsdl2-image-dev libsdl2-mixer-dev libsdl2-ttf-dev libgl-dev libgles-dev libgstreamer1.0-dev gstreamer1.0-plugins-base gstreamer1.0-plugins-good gstreamer1.0-plugins-bad gstreamer1.0-plugins-ugly gstreamer1.0-alsa libmtdev-dev"
apps_linux_ubuntu="ffmpeg libsdl2-dev libsdl2-image-dev libsdl2-mixer-dev libsdl2-ttf-dev libportmidi-dev libswscale-dev libavformat-dev libavcodec-dev zlib1g-dev libgstreamer1.0-dev gstreamer1.0-plugins-base gstreamer1.0-plugins-good"
apps_linux_jetson="libopenblas-dev gfortran libhdf5-serial-dev hdf5-tools nodejs-dev node-gyp libssl-dev"   # libatlas-base-dev / libssl1.0-dev no longer exist
apps_linux_arch="python python-pip python-virtualenv python-pipx"
python_base_modules="numpy scipy matplotlib"
venv_dir=~/.virtualenvs/base

if [ "$os" == "Linux" ]; then
    if [ -e /usr/bin/apt ]; then
        apt_refresh
        apt_install $apps_linux_common
        if is_rpi_32; then
            apt_install $apps_linux_rpi
        else
            apt_install $apps_linux_ubuntu
            [ "$arq" = "aarch64" ] && apt_install $apps_linux_jetson
        fi
    elif [ -e /usr/bin/pacman ]; then
        sudo pacman -Sy --needed $apps_linux_arch
    fi
elif [ "$os" == "Darwin" ]; then
    ensure_brew
    brew install $apps_osx
fi

# Base environment (replaces virtualenvwrapper's mkvirtualenv, which also needed a sourced .zshrc).
# Activate with:  source ~/.virtualenvs/base/bin/activate
venv_install "$venv_dir" $python_base_modules
echo "base venv ready: source $venv_dir/bin/activate"
