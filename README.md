# dotfiles

My macOS config, linked into place with GNU Stow (the `.stowrc` sets the target to `~/.config`).

## Restore on a new Mac

1. Install [Homebrew](https://brew.sh). Clone this repo with its submodules (antidote and TPM), then install the tools:
   ```sh
   git clone --recurse-submodules https://github.com/PuyoPuyo/dotfiles.git ~/dotfiles
   brew bundle --file ~/dotfiles/.Brewfile
   ```
2. Link the config:
   ```sh
   mkdir -p ~/.config && cd ~/dotfiles && stow .
   ln -s dotfiles/.zshrc ~/.zshrc
   ln -s dotfiles/.gitconfig ~/.gitconfig
   ln -s dotfiles/.Brewfile ~/.Brewfile
   ln -s dotfiles/.env ~/.env
   mkdir -p ~/.zsh && (cd ~/.zsh && ln -s ../dotfiles/.zsh/* .)
   ```
3. Make the files that git does not hold (they contain secrets):
   - `~/dotfiles/.env`: the keys in the `Required:` comment in `.zshrc`.
   - `~/.gitconfig.local`: your identity, in the format of the comment in `.gitconfig`.
   - `~/.claude.json`: the Inkdrop MCP server env, as the comment in `nvim/lua/config/customfunctions.lua` describes.
   - The SSH key that `.zshrc` adds to the agent, and a `Host github_p` entry (`HostName github.com`, that key as `IdentityFile`) in `~/.ssh/config`.
   - `~/.local/bin/env`, which `.zshrc` sources: the [uv](https://docs.astral.sh/uv/) installer makes it.
4. Get the private agent config (`~/.claude`, `~/.agents`). Its work tree is `$HOME`, and `acfg` (in `.zshrc`) runs git on it:
   ```sh
   git clone --bare git@github_p:PuyoPuyo/agent-config.git ~/.agent-config.git
   acfg checkout        # if it reports files that would be overwritten, move them away and run it again
   acfg config core.excludesFile ~/.agent-config.gitignore
   ```
5. Start tmux and press `prefix + I`, so that TPM installs the plugins.
