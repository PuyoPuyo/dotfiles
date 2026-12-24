#=====Inits======
# Git/less pager: F quits when output fits one screen, X keeps output on exit
export LESS=-RFX

# Init fzf
source <(fzf --zsh)

# Init zoxide
eval "$(zoxide init zsh)"
bindkey "ç" fzf-cd-widget

# Init histfile
HISTFILE=~/.zsh_history
HISTSIZE=10000
SAVEHIST=10000
setopt INC_APPEND_HISTORY
setopt appendhistory

#======Plugins======
ANTIDOTEPATH="$HOME/.config/.zsh"
source "$ANTIDOTEPATH/antidote/antidote.zsh"
antidote load "$ANTIDOTEPATH/pluginlist.txt"

#======Starship======
# Init starship
eval "$(starship init zsh)"
export STARSHIP_CONFIG=~/.config/starship/starship.toml

#======Exports======
# Default editor nvim
export EDITOR=/opt/homebrew/bin/nvim
export XDG_CONFIG_HOME=$HOME/.config

path+=('/Applications/Xcode.app/Contents/Developer/Toolchains/xcodeDefault.xctoolchain/usr/bin/sourcekit-lsp')
export PATH
export TOOLCHAIN_PATH=/Applications/Xcode.app/Contents/Developer/Toolchains/xcodeDefault.xctoolchain

# Nvim as default pager
export MANPAGER="nvim -c 'Man!' -"

# Fzf options
export FZF_DEFAULT_OPTS="
-m
--ansi --preview-window 'right:60%' --preview 'bat --color=always --style=header,grid --line-range :300 {}'
--bind 'ctrl-e:execute(echo {+} | xargs -o nvim)'
--bind 'F2:toggle-preview'
--bind 'ctrl-j:down,ctrl-k:up,ctrl-h:preview-down,ctrl-l:preview-up'
"

#======.env=========
# Required: ~/.env (not in git), KEY=VALUE lines: JIRA_BASE_URL, JIRA_EMAIL, JIRA_API_TOKEN (for jira.nvim)
setopt allexport ; . ~/.env ; unsetopt allexport

#======Aliases======
alias startmtn="shortcuts run 'Start My Next Meeting'"
alias v=nvim
# Private repo for ~/.claude and ~/.agents; its work tree is $HOME and every other file there is "ignored",
# so refuse the commands that delete or stash ignored files. The allow-list is ~/.agent-config.gitignore.
# shortcut: checks only the first argument (`acfg -c x=y clean` gets past it); parse options if that ever matters.
acfg() {
  case "$1" in
    clean|staash) print -u2 "acfg: '$1' is blocked: the work tree is \$HOME"; return 1 ;;
    # -a alone or in a bundle (-ua), and --all or its git prefixes (--a, --al); -mall is a false positive
    stash) if (( ${@[(I)-a*]} || ${@[(I)-[^-]*a*]} || ${@[(I)--a(|l|ll)]} )); then print -u2 "acfg: 'stash --all' is blocked"; return 1; fi ;;
  esac
  git --git-dir="$HOME/.agent-config.git" --work-tree="$HOME" "$@"
}
alias ll="ls -la"
alias lm="ls -lma"
alias cls="clear"
alias md="mkdir"
alias fzfp="fzf --preview 'bat --color=always {}'"
alias f='cd $(fd --type directory | fzf --preview "tree -C {}")'
alias mds_off="sudo mdutil -a -i off"
alias mds_on="sudo mdutil -a -i on"
alias cpwd="pwd | pbcopy"

alias tf="terraform"

alias ..="cd .."
alias ...="cd ../.."
alias ....="cd ../../.."
alias .....="cd ../../../.."
alias ......="cd ../../../../.."

# Git
alias gc="git commit -m"
alias gca="git commit -a -m"
alias gp="git push origin HEAD"
alias gpu="git pull origin"
alias gst="git status"
alias glog="git log --graph --topo-order --pretty='%w(100,0,6)%C(yellow)%h%C(bold)%C(black)%d %C(cyan)%ar %C(green)%an%n%C(bold)%C(white)%s %N' --abbrev-commit"
alias gdiff="git diff"
alias gwdiff="git diff --word-diff"
alias gsta="git stash push --patch --no-keep-index"
alias gstash_patch="git stash push --patch --no-keep-index"
alias gco="git checkout"
alias gb='git branch'
alias gba='git branch -a'
alias gadd='git add'
alias ga='git add -p'
alias gcoall='git checkout -- .'
alias gr='git remote'
alias gre='git reset'
alias gconf='git config --list --show-origin --show-scope'
alias gwi='git init --bare .git'
alias gwcr='git config remote.origin.fetch "+refs/heads/*:refs/remotes/origin/*"'
alias wtsc="wt switch -c"

# Claude
alias cl="claude"
alias cc="claude --continue"
alias cr="claude --resume"

# Add ssh keys to keychain
eval "$(ssh-add --apple-use-keychain ~/.ssh/id_puyo)"

#======Functions======
# https://github.com/Homebrew/brew/issues/3933#issuecomment-373771217
# Script used for maintaining an up to date Brewfile for configfiles
newbrew() {
  local dump_commands=('install' 'uninstall') # Include all commands that should do a brew dump
  local main_command="${1}"

  brew ${@}

  for command in "${dump_commands[@]}"; do
    [[ "${command}" == "${main_command}" ]] && brew bundle dump --file="${HOME}/.Brewfile" --force
done
}

fzg() {
	# Switch between Ripgrep mode and fzf filtering mode (CTRL-T)
	rm -f /tmp/rg-fzf-{r,f}
	RG_PREFIX="rg --column --line-number --no-heading --color=always --smart-case "
	INITIAL_QUERY="${*:-}"
	fzf --ansi --disabled --query "$INITIAL_QUERY" \
		--bind "start:reload:$RG_PREFIX {q}" \
		--bind "change:reload:sleep 0.1; $RG_PREFIX {q} || true" \
		--bind 'ctrl-t:transform:[[ ! $FZF_PROMPT =~ ripgrep ]] &&
		  echo "rebind(change)+change-prompt(1. ripgrep> )+disable-search+transform-query:echo \{q} > /tmp/rg-fzf-f; cat /tmp/rg-fzf-r" ||
		  echo "unbind(change)+change-prompt(2. fzf> )+enable-search+transform-query:echo \{q} > /tmp/rg-fzf-r; cat /tmp/rg-fzf-f"' \
		--color "hl:-1:underline,hl+:-1:underline:reverse" \
		--prompt '1. ripgrep> ' \
		--delimiter : \
		--header 'CTRL-T: Switch between ripgrep/fzf' \
		--preview 'bat --color=always {1} --highlight-line {2}' \
		--preview-window 'up,60%,border-bottom,+{2}+3/3,~3' \
		--bind 'enter:become(vim {1} +{2})'
}

. "$HOME/.local/bin/env"
export PATH="/opt/homebrew/opt/postgresql@17/bin:$PATH"

# bun completions
[ -s "/Users/sammy/.bun/_bun" ] && source "/Users/sammy/.bun/_bun"

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"

# opencode
export PATH=/Users/sammy/.opencode/bin:$PATH


# Added by Antigravity CLI installer
export PATH="$HOME/.local/bin:$PATH"

if command -v wt >/dev/null 2>&1; then eval "$(command wt config shell init zsh)"; fi
