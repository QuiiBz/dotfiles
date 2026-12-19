# Enable profiling
# zmodload zsh/zprof

# Aliases
alias vim="nvim"
alias ls="eza"
alias ll="eza -lh"
alias l="eza -lah"
alias cat="bat"
alias flushdns="sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder"
alias pnpx="pnpm dlx"
alias lg="lazygit"
alias k="kubectl"
alias kk6="kubectl -n k6-operator-system"
alias tf="terraform"
alias ts="tailscale"

# Use sfw for package-fetching commands
_sfw_wrap() {
  local package_manager="$1"
  shift
  local argument
  for argument in "$@"; do
    case "$argument" in
      install|i|ci|add|update|up|upgrade|uninstall|un|remove|rm|link|unlink|exec|x|dlx|create|init|import|fetch|install-test|it|install-ci-test|cit|audit)
        command sfw "$package_manager" "$@"
        return
        ;;
    esac
  done
  command "$package_manager" "$@"
}
npm() { _sfw_wrap npm "$@"; }
pnpm() { _sfw_wrap pnpm "$@"; }
yarn() { _sfw_wrap yarn "$@"; }
bun() { _sfw_wrap bun "$@"; }

# Paths
export PATH="/Users/tom/Library/Python/3.10/bin:$PATH"
export PATH="/Users/tom/.local/share/mise/shims:$PATH"
export GOBIN="$HOME/go/bin"
export PATH="$GOBIN:$PATH"
export PATH=/Users/tom/.opencode/bin:$PATH
export PATH="$PATH:/Users/tom/.lmstudio/bin"
export PATH="$HOME/Library/Application Support/bob/nvim-bin:$PATH"
export PATH="$PATH:/Users/tom/.local/bin"
export PATH="$HOME/.local/share/pi-compiled/bin:$PATH"

# Configurations
export RUSTC_WRAPPER="/opt/homebrew/bin/sccache"
export LC_ALL=en_US.UTF-8
export FZF_DEFAULT_OPTS=" \
--color=bg+:#363A4F,bg:-1,spinner:#F4DBD6,hl:#ED8796 \
--color=fg:#CAD3F5,header:#ED8796,info:#C6A0F6,pointer:#F4DBD6 \
--color=marker:#B7BDF8,fg+:#CAD3F5,prompt:#C6A0F6,hl+:#ED8796 \
--color=selected-bg:#494D64 \
--color=border:#6E738D,label:#CAD3F5"
export XDG_CONFIG_HOME="$HOME/.config"
export HOMEBREW_NO_AUTO_UPDATE=1
export ZSH_AUTOSUGGEST_USE_ASYNC=1
export PURE_GIT_DOWN_ARROW='↓'
export PURE_GIT_UP_ARROW='↑'
export MANPAGER="sh -c 'awk '\''{ gsub(/\x1B\[[0-9;]*m/, \"\", \$0); gsub(/.\x08/, \"\", \$0); print }'\'' | bat -lman'"
export BAT_STYLE="plain"
export KUBECOLOR_OBJ_FRESH="1h"
export EDITOR="nvim"
export NODE_COMPILE_CACHE="/Users/tom/.cache/node/compile-cache"
export NODE_COMPILE_CACHE_PORTABLE=1
export CARGO_NET_GIT_FETCH_WITH_CLI=true

# PNPM
export PNPM_HOME="/Users/tom/Library/pnpm"
for dir in "$PNPM_HOME" "$PNPM_HOME/bin"; do
  case ":$PATH:" in
    *":$dir:"*) ;;
    *) export PATH="$dir:$PATH" ;;
  esac
done

# Check if 'kubectl' is a command in $PATH
if [ $commands[kubectl] ]; then
  # Remove any existing alias to allow function definition
  unalias kubectl 2>/dev/null
  # Lazy-load kubectl completions and alias to kubecolor
  kubectl() {
    # Remove this function, subsequent calls will execute 'kubecolor' directly
    unfunction "$0"
    # Load auto-completion
    source <(kubectl completion zsh)
    # Alias when lazy loading since we already have a kubectl function
    alias kubectl="kubecolor"
    # Use the completions for kubecolor
    compdef kubecolor=kubectl
    # Execute 'kubectl' binary
    kubecolor "$@"
  }
fi

# Update the cached tmux context after each command.
_update_tmux_context() {
  if [ -n "$TMUX" ]; then
    local aws_profile="${AWS_PROFILE:-}"
    local kube_config_paths="${KUBECONFIG:-${HOME}/.kube/config}"
    local kube_config_path
    local kube_context=""
    local config_line
    local status_context=""

    for kube_config_path in "${(@s.:.)kube_config_paths}"; do
      [[ -r "$kube_config_path" ]] || continue
      for config_line in "${(@f)$(<"$kube_config_path")}"; do
        [[ "$config_line" == current-context:* ]] || continue
        kube_context="${config_line#current-context:}"
        kube_context="${kube_context#"${kube_context%%[![:space:]]*}"}"
        kube_context="${kube_context%"${kube_context##*[![:space:]]}"}"
        kube_context="${kube_context#\"}"
        kube_context="${kube_context%\"}"
        break 2
      done
    done

    aws_profile="${aws_profile//\#/##}"
    kube_context="${kube_context//\#/##}"
    [[ -n "$aws_profile" ]] && status_context="#[fg=#eed49f,bold]   ${aws_profile}"
    [[ -n "$kube_context" ]] && status_context+="#[fg=#8aadf4,bold]    ${kube_context}"
    local context_target="${TMUX}:${TMUX_PANE}"
    if [[ "${_tmux_context_target:-}" == "$context_target" &&
          "${_tmux_context_aws_profile:-}" == "${AWS_PROFILE:-}" &&
          "${_tmux_context_status:-}" == "$status_context" ]]; then
      return
    fi
    typeset -g _tmux_context_target="$context_target"
    typeset -g _tmux_context_aws_profile="${AWS_PROFILE:-}"
    typeset -g _tmux_context_status="$status_context"
    tmux set-environment -g "PANE_${TMUX_PANE}_AWS_PROFILE" "${AWS_PROFILE:-}" \; \
      set-option -pq -t "$TMUX_PANE" @status_context "$status_context" \; \
      set-option -pq -t "$TMUX_PANE" @status_context_managed 1 &!
  fi
}

_set_cursor_bar() {
  printf '\e[5 q'
}

autoload -Uz add-zsh-hook
add-zsh-hook precmd _update_tmux_context
add-zsh-hook precmd _set_cursor_bar

typeset -U fpath
[[ -d /opt/homebrew/share/zsh/site-functions ]] && fpath=(/opt/homebrew/share/zsh/site-functions $fpath)
autoload -U promptinit; promptinit
prompt pure

# ZSH settings
bindkey -e
bindkey "\e[1;3D" backward-word
bindkey "\e[1;3C" forward-word
bindkey "\e[1;2D" backward-word
bindkey "\e[1;2C" forward-word
WORDCHARS=''
setopt menu_complete
setopt auto_menu
setopt complete_in_word
setopt always_to_end
HISTSIZE=10000 # Lines kept in memory during session
SAVEHIST=10000 # Lines saved to history file
setopt SHARE_HISTORY # Share command history data
setopt INC_APPEND_HISTORY # Append to history file immediately
setopt HIST_FIND_NO_DUPS # Avoid duplicates in searches
setopt HIST_IGNORE_DUPS # Remove consecutive duplicates
setopt HIST_IGNORE_ALL_DUPS # Remove older duplicates
setopt HIST_REDUCE_BLANKS # Remove superfluous blanks before saving
setopt autocd # cd to directory by typing its name
zstyle ':completion:*:*:*:*:*' menu select
zmodload zsh/complist
bindkey -M menuselect '^[[Z' reverse-menu-complete
zstyle ':completion:*' special-dirs true
LS_COLORS='di=1;34:ln=36:so=35:pi=33:ex=32:bd=33;46:cd=33;43:su=37;41:sg=30;43:tw=30;42:ow=34;42:st=37;44:mi=05;37;41:fi=0:no=0' # Match eza colors
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}
zstyle ':completion:*:*:kill:*:processes' list-colors '=(#b) #([0-9]#) ([0-9a-z-]#)*=01;34=0=01'
zstyle ':completion:*:cd:*' tag-order local-directories directory-stack path-directories
zstyle ':completion:*' use-cache yes
zstyle ':completion:*' cache-path $ZSH_CACHE_DIR
zstyle ':prompt:pure:path' color 'cyan'
zstyle ':prompt:pure:prompt:success' color 'green'
zstyle ':prompt:pure:git:branch' color 'magenta'
zstyle ':prompt:pure:git:dirty' color 'magenta'
zstyle ':prompt:pure:git:arrow' color 'red'

# Ctrl+R history search via fzf
fzf-history-widget() {
  local selected
  selected=$(
    tac "$HISTFILE" \
    | LC_ALL=C sed -E 's/^: [0-9]+:[0-9]+;//' \
    | awk '!seen[$0]++' \
    | fzf --height 40% --no-border --prompt="> " --no-sort --query="$LBUFFER"
  )
  if [[ -n $selected ]]; then
    BUFFER=$selected
    CURSOR=${#BUFFER}
  fi
  zle reset-prompt
}
zle     -N   fzf-history-widget
bindkey '^R' fzf-history-widget

kctx() {
  if (( $# == 0 )); then
    kubectl config current-context
  else
    kubectl config use-context "$@"
  fi
}

# Quickly switch between AWS profiles
awsp() {
  if [ -n "$1" ]; then
    export AWS_PROFILE="$1"
    echo "Switched to $AWS_PROFILE"
    return
  fi
  echo $AWS_PROFILE
}

# Utility to lowercase a string, print & copy to clipboard
lower() {
  printf '%s' "$*" | tr '[:upper:]' '[:lower:]' | tee >(pbcopy)
}

_wt_worktree_dir() {
  git worktree list --porcelain |
    awk -v branch="refs/heads/$1" '
      $1 == "worktree" { path = substr($0, 10) }
      $1 == "branch" && $2 == branch {
        print path
        exit
      }
    '
}

# Wrapper for `git worktree` to simplify creating, switching, and removing worktrees
# - wt add <branch> creates a new worktree for the given branch (or creates the branch if it doesn't exists) and switches to it
# - wt checkout <branch> switches to the worktree for the given branch
# - wt remove <branch> removes the worktree for the given branch
# - wt ... executes git worktree with the given args
wt() {
  local command="$1"
  local branch="$2"
  local worktree_dir
  local main_worktree_dir

  case "$command" in
    add)
      [[ -z "$branch" ]] && {
        echo "Usage: wt add <branch>" >&2
        return 1
      }

      main_worktree_dir="$(git worktree list --porcelain | awk '/^worktree / { print substr($0, 10); exit }')" || return 1
      worktree_dir="$HOME/dev/${main_worktree_dir:t}-${branch//\//-}"
      mkdir "$worktree_dir" || return 1

      if git show-ref --verify --quiet "refs/heads/$branch"; then
        git worktree add "$worktree_dir" "$branch"
      else
        git worktree add -b "$branch" "$worktree_dir"
      fi

      if (( $? == 0 )); then
        cd "$worktree_dir"
      else
        rmdir "$worktree_dir" 2>/dev/null
        return 1
      fi
      ;;

    checkout | remove)
      [[ -z "$branch" ]] && {
        if [[ "$command" == "remove" ]]; then
          echo "Usage: wt remove <branch> [--force]" >&2
        else
          echo "Usage: wt checkout <branch>" >&2
        fi
        return 1
      }

      worktree_dir="$(_wt_worktree_dir "$branch")"

      [[ -z "$worktree_dir" ]] && {
        echo "No worktree found for branch: $branch" >&2
        return 1
      }

      if [[ "$command" == "remove" ]]; then
        main_worktree_dir="$(git worktree list --porcelain | awk '/^worktree / { print substr($0, 10); exit }')"
        git worktree remove "${@:3}" "$worktree_dir" || return 1
        [[ -d "$PWD" ]] || cd "$main_worktree_dir"
      else
        cd "$worktree_dir"
      fi
      ;;

    *)
      git worktree "$@"
      ;;
  esac
}

autoload -Uz compinit
compinit -C
completion_dump="${ZDOTDIR:-$HOME}/.zcompdump"
if [[ -f "$completion_dump" && ( ! -e "$completion_dump.zwc" || "$completion_dump" -nt "$completion_dump.zwc" ) ]]; then
  zcompile "$completion_dump"
fi
unset completion_dump

# Plugins
source /opt/homebrew/share/zsh-autosuggestions/zsh-autosuggestions.zsh
source /opt/homebrew/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

# Enable profiling
# zprof
