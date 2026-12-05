#!/bin/bash
# Wires up git identity separation on this machine. Safe to re-run; never overwrites existing files.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# machine-local config
if [ ! -e ~/.gitconfig.local ]; then
    case "$(uname)" in
        Darwin) cp "$here/git/macos.gitconfig" ~/.gitconfig.local ;;
        *)      cp "$here/git/linux.gitconfig" ~/.gitconfig.local ;;
    esac
    echo "created ~/.gitconfig.local"
fi

# work identity — opt-in, only on a machine where you work:  INSTALL_WORK=1 ./install_git.sh
# (personal boxes/Pis get no work file at all, so nothing work-related ever lands there)
if [ "${INSTALL_WORK:-0}" = "1" ] && [ ! -e ~/.gitconfig-work ]; then
    cp "$here/git/gitconfig-work.example" ~/.gitconfig-work
    chmod 600 ~/.gitconfig-work
    echo "created ~/.gitconfig-work  <-- edit it with your work name/email"
fi

# an old plaintext credential store is a liability
if [ -s ~/.git-credentials ]; then
    echo "WARNING: ~/.git-credentials contains plaintext credentials. Rotate them and delete the file."
fi
