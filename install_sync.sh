#!/bin/bash
# Syncthing. Uses the distro package (the old apt-key + apt.syncthing.net "stable" setup is deprecated).
# For the very latest release see https://docs.syncthing.net/ (apt repo with a signed-by keyring).
source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"

if [ "$os" == "Linux" ]; then
    apt_refresh
    apt_install syncthing
elif [ "$os" == "Darwin" ]; then
    ensure_brew
    brew install syncthing
fi
