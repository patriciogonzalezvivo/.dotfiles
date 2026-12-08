#!/bin/bash
set -u

os=$(uname)
arq=$(uname -m)

apps_common="tmux mc htop vim zsh wget curl cmake pkg-config kitty mpv stow"
apps_osx="git sshfs glslang "
apps_linux_debian_common="git "   # git-core is a long-deprecated alias
apps_linux_rpi="avahi-daemon "
apps_linux_ubuntu="exfatprogs ranger mediainfo"   # exfat-utils/exfat-fuse were removed from Ubuntu
apps_linux_arch="git code glslang base-devel yajl "
config_files=(.gitconfig .tmux.conf .zshrc .vimrc .Xresources .fzf.zsh )   # .gitconfig-work / .gitconfig.local / .localrc are NEVER linked: they are per-machine
config_folders=(.vim .zsh .tmux)
config_subfolder=(kitty nvim rex)

#   Install Applications
#   ===============================================================
if [ "$os" == "Linux" ]; then

    # DEBIAN LINUX distributions
    if [ -e /usr/bin/apt ]; then

        # updata and install basics
        sudo apt-get update
        sudo apt-get upgrade -y
        sudo apt-get install $apps_common $apps_linux_debian_common

        # on RaspberryPi
        if [ "$arq" == "armv6l" ] || [ "$arq" == "armv7l" ]; then
            sudo apt-get install $apps_linux_rpi

        # regular Ubuntu distro
        else
            sudo apt-get install $apps_linux_ubuntu
        fi
    
    # ARCH LINUX distribution
    elif [ -e /usr/bin/pacman ]; then

        sudo pacman -Sy
        sudo pacman -S $apps_common $apps_linux_arch    
    fi

elif [ "$os" == "Darwin" ]; then
    
    # ON MacOX 
    if test ! -e "/usr/local/bin/brew"  &&  test ! -e "/opt/homebrew/bin/brew" ; then
        /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    fi

    brew update
    brew upgrade
    brew install $apps_common $apps_osx
fi

#   Install Config files
#   ===============================================================

# If is a remote install install this repository
if [ ! -d ~/.dotfiles ]; then
    git clone --depth 1 --recursive https://github.com/patriciogonzalezvivo/.dotfiles.git ~/.dotfiles
fi

if [ ! -d ~/.fzf ]; then
    git clone --depth 1 https://github.com/junegunn/fzf.git ~/.fzf
    # non-interactive; shell rc is already managed by this repo
    ~/.fzf/install --all --no-update-rc </dev/null
fi

#   update files and submodules
cd ~/.dotfiles
git pull
git submodule update --init .vim/bundle/Vundle.vim
cd  .vim/bundle/Vundle.vim 
git checkout master
git pull

#   go to root path
cd ~

if [ ! -d .oh-my-zsh ]; then
    # needs a password/tty: don't let a failure stop the rest of the install
    [ "$(basename "${SHELL:-}")" = "zsh" ] || chsh -s "$(which zsh)" </dev/tty || echo "NOTE: run 'chsh -s $(which zsh)' manually"
    # unattended: don't exec zsh mid-script, don't touch the shell again, keep our .zshrc
    RUNZSH=no CHSH=no KEEP_ZSHRC=yes sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
    git clone --depth 1 https://github.com/valentinocossar/vscode.git .oh-my-zsh/custom/plugins/vscode
    git clone --depth 1 https://github.com/unixorn/fzf-zsh-plugin.git .oh-my-zsh/custom/plugins/fzf-zsh-plugin
fi

# Back up anything that is a real file/dir (not already a symlink) instead of deleting it
backup=~/.dotfiles_backup/$(date +%Y%m%d-%H%M%S)
safe_link() {   # safe_link <target-in-dotfiles> <link-path>
    if [ -e "$2" ] && [ ! -L "$2" ]; then
        mkdir -p "$backup" && mv "$2" "$backup/" && echo "backed up $2 -> $backup/"
    fi
    ln -sfn "$1" "$2"
}

if [ ! -d .mutt ]; then
    mkdir -p .mutt/cache/headers/../bodies
    touch .mutt/certificates
    touch .mutt/credentials
    touch .mutt/folders
    touch .mutt/aliases
fi

mkdir -p ~/.config
for i in "${config_files[@]}";     do echo "${i}"; safe_link ~/.dotfiles/${i} ~/${i}; done
for i in "${config_folders[@]}";   do echo "${i}"; safe_link ~/.dotfiles/${i} ~/${i}; done
for i in "${config_subfolder[@]}"; do echo "${i}"; safe_link ~/.dotfiles/${i} ~/.config/${i}; done

# per-machine git identity / credential helper (never overwrites)
~/.dotfiles/install_git.sh

# local secrets file: exists, private, empty
[ -e ~/.localrc ] || { umask 077; echo "# machine-local secrets/overrides. UNTRACKED." > ~/.localrc; }

# Vundle needs a terminal (and the colorscheme error in a fresh .vimrc waits for ENTER)
if [ -t 0 ] && [ -t 1 ]; then
    vim +PluginInstall +qall
else
    printf '\n\n\n' | script -qec "vim +PluginInstall +qall" /dev/null >/dev/null 2>&1
fi
