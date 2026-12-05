# ~/.zshrc — shared across macOS (work + personal), Ubuntu and Raspberry Pi.
#
# RULES
#   * No secrets, tokens or work-only settings in this file (it is public).
#     Put them in ~/.localrc (untracked, chmod 600) — it is sourced at the end.
#   * No hardcoded /Users/<name> or /home/<name>: use $HOME.
#   * Anything OS- or tool-specific must be guarded by a test.

# Keep PATH free of duplicates (zsh ties $path <-> $PATH)
typeset -U path PATH

# --- Base PATH / build env ------------------------------------------------
path=(/usr/local/sbin /usr/local/bin $path)
export MANPATH=/usr/local/man:$MANPATH
export INCLUDE=/usr/local/include:/usr/include
export LIBDIR=/usr/local/lib:/usr/lib

# --- macOS / Homebrew -----------------------------------------------------
if [[ "$OSTYPE" == darwin* && -d /opt/homebrew ]]; then
    path=(/opt/homebrew/sbin /opt/homebrew/bin $path)
    export INCLUDE=/opt/homebrew/include:$INCLUDE
    export LIBDIR=/opt/homebrew/lib:$LIBDIR
    export HOMEBREW_NO_ANALYTICS=1
fi

# --- oh-my-zsh ------------------------------------------------------------
export ZSH=$HOME/.oh-my-zsh
ZSH_THEME="gallois"
plugins=(git git-extras tmux python pip brew vscode colored-man-pages themes sudo fzf-zsh-plugin)
COMPLETION_WAITING_DOTS="true"

[[ -r $ZSH/oh-my-zsh.sh ]] && source $ZSH/oh-my-zsh.sh

# --- History ----------------------------------------------------------------
HISTSIZE=50000
SAVEHIST=50000
setopt HIST_IGNORE_SPACE HIST_IGNORE_DUPS SHARE_HISTORY   # leading space = keep out of history

# --- Toolchains (each guarded; order = priority) ---------------------------
[[ -d /Library/TeX/texbin ]] && path=(/Library/TeX/texbin $path)
[[ -d $HOME/gocode ]] && { export GOPATH=$HOME/gocode; path=($GOPATH/bin $path) }
[[ -d $HOME/.cargo/bin ]] && path=($HOME/.cargo/bin $path)
[[ -d /opt/gradle ]] && path+=(/opt/gradle/bin)
[[ -d /usr/local/cuda ]] && { path=(/usr/local/cuda/bin $path); export LD_LIBRARY_PATH=/usr/local/cuda/lib64${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}; }
[[ -d $HOME/.yarn/bin ]] && path=($HOME/.yarn/bin $HOME/.config/yarn/global/node_modules/.bin $path)

# Android (Linux install under /opt)
if [[ -d /opt/Android ]]; then
    export ANDROID_HOME=/opt/Android
    # NOTE: JDK 11 is end-of-life for Android tooling; point this at JDK 17+ when you update.
    export JAVA_HOME=$ANDROID_HOME/JDK/jdk-11.0.8+10
    path=($JAVA_HOME/bin $ANDROID_HOME/cmdline-tools/tools/bin $ANDROID_HOME/platform-tools $path)
fi

# pnpm
if [[ "$OSTYPE" == darwin* ]]; then export PNPM_HOME=$HOME/Library/pnpm; else export PNPM_HOME=$HOME/.local/share/pnpm; fi
[[ -d $PNPM_HOME ]] && path=($PNPM_HOME $path)

# ~/.local/bin wins over everything above (pipx, rex, user installs)
[[ -d $HOME/.local/bin ]] && path=($HOME/.local/bin $path)

# --- nvm (lazy: saves ~300-500ms per shell start) ---------------------------
export NVM_DIR=$HOME/.nvm
if [[ -s $NVM_DIR/nvm.sh ]]; then
    _nvm_lazy_load() {
        unfunction nvm node npm npx pnpm yarn corepack 2>/dev/null
        source $NVM_DIR/nvm.sh
        [[ -s $NVM_DIR/bash_completion ]] && source $NVM_DIR/bash_completion
    }
    for _cmd in nvm node npm npx pnpm yarn corepack; do
        eval "$_cmd() { _nvm_lazy_load; $_cmd \"\$@\"; }"
    done
    unset _cmd
fi

# --- Conda (path resolved from $HOME, so it works on any machine) -----------
for _conda in $HOME/miniconda3 $HOME/anaconda3 /opt/miniconda3; do
    if [[ -x $_conda/bin/conda ]]; then
        __conda_setup="$($_conda/bin/conda shell.zsh hook 2>/dev/null)"
        if [[ $? -eq 0 ]]; then
            eval "$__conda_setup"
        elif [[ -f $_conda/etc/profile.d/conda.sh ]]; then
            . $_conda/etc/profile.d/conda.sh
        else
            path=($_conda/bin $path)
        fi
        unset __conda_setup
        break
    fi
done
unset _conda

# --- fzf ----------------------------------------------------------------------
[[ -f ~/.fzf.zsh ]] && source ~/.fzf.zsh

# --- SSH agent --------------------------------------------------------------
# Keys are loaded on demand via ~/.ssh/config (AddKeysToAgent / UseKeychain),
# so there is no `ssh-add` at shell startup (it ran on every shell and failed on Linux).

# --- Aliases ----------------------------------------------------------------
command -v code &>/dev/null && alias vs="code --disable-gpu"

[[ -f /usr/bin/gnuradio-companion ]] && \
    alias gnuradio-companion="env PYTHONPATH=$PYTHONPATH:/usr/lib/python3/dist-packages:/usr/local/lib/python3/dist-packages gnuradio-companion"

if [[ -x $HOME/Applications/Blender/blender ]]; then
    alias Blender="$HOME/Applications/Blender/blender"
    alias Blender_python="PYTHONPATH=/usr/local/lib/python3/dist-packages $HOME/Applications/Blender/blender --python-use-system-env"
fi

# --- Machine-local / work overrides (UNTRACKED, chmod 600) -------------------
# Secrets, ARTIFACTORY_*, NPM_AUTH, GRAPH_SDK_ENV, Bedrock keys ... go here.
[[ -f ~/.localrc ]] && source ~/.localrc
