# ==============================================================================
# ZSH Configuration
# ==============================================================================

# ==============================================================================
# profiler
# ==============================================================================
# zmodload zsh/zprof

# ==============================================================================
# zap plugin manager
# ==============================================================================
[ -f "${XDG_DATA_HOME:-$HOME/.local/share}/zap/zap.zsh" ] && source "${XDG_DATA_HOME:-$HOME/.local/share}/zap/zap.zsh"
plug "Aloxaf/fzf-tab"
plug "zsh-users/zsh-autosuggestions"
plug "zsh-users/zsh-syntax-highlighting"

# Keep interactive input readable and semantically colored even when Wallust
# generates a desaturated ANSI palette.  True-color values also make this
# consistent over SSH and in terminals other than Kitty.
typeset -A ZSH_HIGHLIGHT_STYLES
ZSH_HIGHLIGHT_STYLES[default]='fg=#CDD6F4'
ZSH_HIGHLIGHT_STYLES[arg0]='fg=#A6E3A1'
ZSH_HIGHLIGHT_STYLES[unknown-token]='fg=#F38BA8,bold'
ZSH_HIGHLIGHT_STYLES[reserved-word]='fg=#89B4FA,bold'
ZSH_HIGHLIGHT_STYLES[precommand]='fg=#A6E3A1,underline'
ZSH_HIGHLIGHT_STYLES[commandseparator]='fg=#89B4FA,bold'
ZSH_HIGHLIGHT_STYLES[redirection]='fg=#F9E2AF'
ZSH_HIGHLIGHT_STYLES[assign]='fg=#FAB387'
ZSH_HIGHLIGHT_STYLES[path]='fg=#94E2D5,underline'
ZSH_HIGHLIGHT_STYLES[path_prefix]='fg=#94E2D5,underline'
ZSH_HIGHLIGHT_STYLES[single-hyphen-option]='fg=#89DCEB'
ZSH_HIGHLIGHT_STYLES[double-hyphen-option]='fg=#89DCEB'
ZSH_HIGHLIGHT_STYLES[single-quoted-argument]='fg=#F9E2AF'
ZSH_HIGHLIGHT_STYLES[double-quoted-argument]='fg=#F9E2AF'
ZSH_HIGHLIGHT_STYLES[dollar-quoted-argument]='fg=#F9E2AF'
ZSH_HIGHLIGHT_STYLES[back-quoted-argument-delimiter]='fg=#CBA6F7'
ZSH_HIGHLIGHT_STYLES[command-substitution-delimiter]='fg=#CBA6F7'
ZSH_HIGHLIGHT_STYLES[process-substitution-delimiter]='fg=#CBA6F7'
ZSH_HIGHLIGHT_STYLES[globbing]='fg=#CBA6F7'
ZSH_HIGHLIGHT_STYLES[history-expansion]='fg=#CBA6F7'
ZSH_HIGHLIGHT_STYLES[comment]='fg=#7F849C,italic'

# Suggestions should be quieter than entered text, but still legible on a dark
# or transparent background.
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=#7F849C'

# ==============================================================================
# History
# ==============================================================================
HISTFILE=~/.zsh_history
HISTSIZE=1000
SAVEHIST=2000
setopt APPEND_HISTORY
setopt HIST_IGNORE_DUPS

# ==============================================================================
# Prompt
# ==============================================================================
# %F{...} sets the foreground color, %f resets it.
# On SSH, include the short hostname so otherwise-identical machines remain
# easy to distinguish without making the local prompt any busier.
if [[ -n ${SSH_CONNECTION:-} ]]; then
    PROMPT='%F{114}%n%f@%F{111}%m%f:%F{209}%1~%f$ '
else
    PROMPT='%F{114}%n%f:%F{209}%1~%f$ '
fi

# ==============================================================================
# Editor
# ==============================================================================
export EDITOR=nvim
export VISUAL=nvim

# ==============================================================================
# Keybinds
# ==============================================================================
bindkey -e

autoload -U up-line-or-beginning-search
autoload -U down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search

bindkey "^P" up-line-or-beginning-search
bindkey "^N" down-line-or-beginning-search
bindkey "^[[A" up-line-or-beginning-search # Up arrow
bindkey "^[[B" down-line-or-beginning-search # Down arrow

# Jump by word
bindkey "^[[1;5C" forward-word
bindkey "^[[1;5D" backward-word

# ==============================================================================
# Alias files and AOC
# ==============================================================================
if [ -f ~/.zsh_aliases ]; then
    source ~/.zsh_aliases
fi

if [ -f ~/projects/Advent-of-Code/alias ]; then
    source ~/projects/Advent-of-Code/alias
fi

# ==============================================================================
# Path and environment sourcing
# ==============================================================================
if [[ ":$PATH:" != *":/home/yakultbottle/Utils:"* ]]; then
    export PATH="$PATH:/home/yakultbottle/Utils"
fi

if [[ ":$PATH:" != *":/home/yakultbottle/.local/opt:"* ]]; then
    export PATH="$PATH:/home/yakultbottle/.local/opt"
fi

# source /home/yakultbottle/Xilinx/Vivado/2023.2/settings64.sh
. "$HOME/.cargo/env"
# . "$HOME/.local/bin/env"

# ==============================================================================
# Zoxide
# ==============================================================================
eval "$(zoxide init zsh)"

autoload -Uz compinit
compinit -C

# zprof
