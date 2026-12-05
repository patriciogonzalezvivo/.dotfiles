# Setup fzf (portable: no hardcoded home directory)
# ---------
if [[ ! "$PATH" == *$HOME/.fzf/bin* && -d $HOME/.fzf/bin ]]; then
  PATH="${PATH:+${PATH}:}$HOME/.fzf/bin"
fi

command -v fzf &>/dev/null && source <(fzf --zsh)
