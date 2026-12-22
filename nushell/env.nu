# env.nu — environment, PATH and exports translated from ~/.zshrc

$env.XDG_CONFIG_HOME = ($env.HOME | path join .config)
$env.EDITOR = "/opt/homebrew/bin/nvim"
$env.TOOLCHAIN_PATH = "/Applications/Xcode.app/Contents/Developer/Toolchains/xcodeDefault.xctoolchain"
$env.MANPAGER = "nvim -c 'Man!' -"
$env.STARSHIP_CONFIG = ($env.HOME | path join .config starship starship.toml)

# FZF_DEFAULT_OPTS (same options as the zsh export)
$env.FZF_DEFAULT_OPTS = r#'
-m
--ansi --preview-window 'right:60%' --preview 'bat --color=always --style=header,grid --line-range :300 {}'
--bind 'ctrl-e:execute(echo {+} | xargs -o nvim)'
--bind 'F2:toggle-preview'
--bind 'ctrl-j:down,ctrl-k:up,ctrl-h:preview-down,ctrl-l:preview-up'
'#

# PATH: ~/.local/bin first (as in zsh), then Homebrew, then the Xcode sourcekit-lsp entry from path+=
$env.PATH = ($env.PATH
    | prepend ($env.HOME | path join .local bin)
    | append "/Applications/Xcode.app/Contents/Developer/Toolchains/xcodeDefault.xctoolchain/usr/bin/sourcekit-lsp"
    | append ["/opt/homebrew/bin" "/opt/homebrew/sbin"]
    | uniq)

# .env: the zshrc runs `setopt allexport; . ~/.env` — load KEY=VALUE pairs from ~/.env if present.
# Values are read at runtime and never written into this file.
# Required: ~/.env (not in git), KEY=VALUE lines: JIRA_BASE_URL, JIRA_EMAIL, JIRA_API_TOKEN (for jira.nvim)
if ("~/.env" | path expand | path exists) {
    let pairs = (open --raw ("~/.env" | path expand)
        | lines
        | each {|l| $l | str trim }
        | where {|l| ($l | is-not-empty) and (not ($l | str starts-with "#")) and ($l | str contains "=") }
        | each {|l| $l | str replace -r '^export\s+' '' | split row -n 2 "=" }
        | each {|kv| {
            key: ($kv | first | str trim)
            value: ($kv | last | str trim | str trim -c '"' | str trim -c "'")
        } })
    load-env ($pairs | reduce -f {} {|it, acc| $acc | upsert $it.key $it.value })
}
