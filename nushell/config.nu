# config.nu — translated from ~/.zshrc (zsh → nushell 0.117)

# ---- Settings ----
$env.config.show_banner = false
$env.config.edit_mode = "vi"                 # zsh-vim-mode
$env.config.cursor_shape.vi_insert = "line"
$env.config.cursor_shape.vi_normal = "block"
$env.config.history.max_size = 10000         # HISTSIZE / SAVEHIST
$env.config.history.sync_on_enter = true     # INC_APPEND_HISTORY
$env.config.completions.algorithm = "fuzzy"

# ---- Theme: Catppuccin Mocha (https://github.com/catppuccin/nushell) ----
source ~/.config/nushell/themes/catppuccin_mocha.nu

# ---- Inits: zoxide and starship (regenerate with `zoxide init nushell` / `starship init nu` after upgrades) ----
source ~/.config/nushell/vendor/zoxide.nu
source ~/.config/nushell/vendor/starship.nu

# ---- Keybindings (fzf widgets; nushell has no `fzf --nu`, so these are written out) ----
$env.config.keybindings = ($env.config.keybindings ++ [
    {
        # bindkey "ç" fzf-cd-widget
        name: fzf_cd
        modifier: none
        keycode: char_ç
        mode: [emacs vi_normal vi_insert]
        event: {
            send: executehostcommand
            cmd: r#'let d = (^fd --type directory | ^fzf --preview 'tree -C {}' | str trim); if ($d | is-not-empty) { cd $d }'#
        }
    }
    {
        # fzf --zsh: CTRL-T file picker
        name: fzf_file
        modifier: control
        keycode: char_t
        mode: [emacs vi_normal vi_insert]
        event: {
            send: executehostcommand
            cmd: r#'commandline edit --insert (^fd --type file | ^fzf --preview 'bat --color=always {}' | str trim)'#
        }
    }
    {
        # fzf --zsh: CTRL-R history search
        name: fzf_history
        modifier: control
        keycode: char_r
        mode: [emacs vi_normal vi_insert]
        event: {
            send: executehostcommand
            cmd: r#'commandline edit --replace (history | get command | reverse | uniq | str join (char nl) | ^fzf --tiebreak=index --layout=reverse | str trim)'#
        }
    }
])

# ---- Aliases ----
alias startmtn = ^shortcuts run "Start My Next Meeting"
alias v = nvim
alias cls = clear
alias md = mkdir
alias mds_off = ^sudo mdutil -a -i off
alias mds_on = ^sudo mdutil -a -i on

# Git
alias gc = ^git commit -m
alias gca = ^git commit -a -m
alias gp = ^git push origin HEAD
alias gpu = ^git pull origin
alias gst = ^git status
alias gdiff = ^git diff
alias gco = ^git checkout
alias gb = ^git branch
alias gba = ^git branch -a
alias gadd = ^git add
alias ga = ^git add -p
alias gr = ^git remote
alias gre = ^git reset

# Listing (ls -la / ls -lma: nushell's ls already shows a long table; -a includes hidden)
def ll [] { ls -a }
def lm [] { ls -a }

def gcoall [] { ^git checkout -- . }

def glog [] {
    let fmt = r#'%w(100,0,6)%C(yellow)%h%C(bold)%C(black)%d %C(cyan)%ar %C(green)%an%n%C(bold)%C(white)%s %N'#
    ^git log --graph --topo-order $"--pretty=($fmt)" --abbrev-commit
}

# Claude (alias claude='VISUAL=... EDITOR=... claude')
def --wrapped claude [...args: string] {
    with-env {
        VISUAL: ($env.HOME | path join .local bin tmux-nvim-split)
        EDITOR: ($env.HOME | path join .local bin tmux-nvim-split)
    } { ^claude ...$args }
}
def --wrapped cc [...args: string] { claude --continue ...$args }

def --wrapped fzfp [...args: string] { ^fzf --preview 'bat --color=always {}' ...$args }

# ---- Functions ----

# f: fuzzy-cd into a directory (fd + fzf)
def --env f [] {
    let dir = (^fd --type directory | ^fzf --preview 'tree -C {}' | str trim)
    if ($dir | is-not-empty) { cd $dir }
}

# newbrew: run brew, and on install/uninstall refresh ~/.Brewfile
def --wrapped newbrew [...args: string] {
    ^brew ...$args
    if ($args | is-not-empty) and (($args | first) in [install uninstall]) {
        ^brew bundle dump $"--file=($env.HOME | path join .Brewfile)" --force
    }
}

# fzg: switch between ripgrep mode and fzf filter mode (CTRL-T)
def fzg [...query: string] {
    ^rm -f /tmp/rg-fzf-r /tmp/rg-fzf-f
    let rg = "rg --column --line-number --no-heading --color=always --smart-case "
    let transform = r#'[[ ! $FZF_PROMPT =~ ripgrep ]] && echo "rebind(change)+change-prompt(1. ripgrep> )+disable-search+transform-query:echo \{q} > /tmp/rg-fzf-f; cat /tmp/rg-fzf-r" || echo "unbind(change)+change-prompt(2. fzf> )+enable-search+transform-query:echo \{q} > /tmp/rg-fzf-r; cat /tmp/rg-fzf-f"'#
    let fzf_args = [
        "--ansi" "--disabled"
        "--query" ($query | str join ' ')
        "--bind" $"start:reload:($rg) {q}"
        "--bind" $"change:reload:sleep 0.1; ($rg) {q} || true"
        "--bind" $"ctrl-t:transform:($transform)"
        "--color" "hl:-1:underline,hl+:-1:underline:reverse"
        "--prompt" "1. ripgrep> "
        "--delimiter" ":"
        "--header" "CTRL-T: Switch between ripgrep/fzf"
        "--preview" "bat --color=always {1} --highlight-line {2}"
        "--preview-window" "up,60%,border-bottom,+{2}+3/3,~3"
        "--bind" "enter:become(vim {1} +{2})"
    ]
    ^fzf ...$fzf_args
}

# ---- Startup: ssh key into keychain (the zshrc eval'd ssh-add's output; ssh-add alone is what's needed) ----
^ssh-add --apple-use-keychain ($env.HOME | path join .ssh id_puyo) | complete | ignore
