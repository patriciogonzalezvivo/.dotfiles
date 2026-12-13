#!/bin/bash
# Baseline CLI / dev toolchain shared by all my Linux machines (blade, zenbook, stealth...).
# Hardware- or project-specific things (SDR, ham, GPU, CUDA) stay in their own install_*.sh.
source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"
set -euo pipefail

apps_dev="build-essential g++ gcc gdb make meson ninja-build autoconf automake nasm swig patchelf zlib1g-dev
          git-lfs jq ripgrep bat btop sqlite3 unzip zip tar pandoc tesseract-ocr sox ffmpeg imagemagick
          golang-go cargo rustc pipx python3-venv ca-certificates gnupg locate lsof tcpdump nmap net-tools
          xorg-dev libwayland-dev libxkbcommon-dev wayland-protocols freeglut3-dev libcurl4-openssl-dev
          dconf-cli dconf-editor earlyoom xvfb v4l-utils vulkan-tools mesa-vulkan-drivers"

if [ "$os" == "Linux" ] && [ -e /usr/bin/apt ]; then
    apt_refresh
    apt_install $apps_dev
fi

# Neovim: pinned release tarball into ~/.local (no sudo). The NvChad config in nvim/ breaks on 0.13, blade runs 0.12
NVIM_VERSION="${NVIM_VERSION:-v0.12.7}"
if [ "$os" == "Linux" ] && ! command -v nvim >/dev/null 2>&1; then
    case "$arq" in
        x86_64)  nv=nvim-linux-x86_64 ;;
        aarch64) nv=nvim-linux-arm64 ;;
        *) echo "no prebuilt nvim for $arq, skipping" >&2; nv="" ;;
    esac
    if [ -n "$nv" ]; then
        tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
        curl -fsSL "https://github.com/neovim/neovim/releases/download/$NVIM_VERSION/$nv.tar.gz" -o "$tmp/nvim.tar.gz"
        rm -rf ~/.local/nvim && mkdir -p ~/.local/nvim ~/.local/bin
        tar -xzf "$tmp/nvim.tar.gz" -C ~/.local/nvim --strip-components=1
        ln -sfn ~/.local/nvim/bin/nvim ~/.local/bin/nvim
    fi
fi
