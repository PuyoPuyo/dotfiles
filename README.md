# dotfiles

My macOS config, linked into place with GNU Stow (the `.stowrc` sets the target to `~/.config`).

## Restore on a new Mac

1. Install [Homebrew](https://brew.sh), then the tools:
   ```sh
   brew bundle --file ~/dotfiles/.Brewfile
   ```
2. Clone this repo to `~/dotfiles` and link it:
   ```sh
   cd ~/dotfiles && stow .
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
4. Get the private agent config (`~/.claude`, `~/.agents`). Its work tree is `$HOME`, and `acfg` (in `.zshrc`) runs git on it:
   ```sh
   git clone --bare git@github_p:PuyoPuyo/agent-config.git ~/.agent-config.git
   acfg checkout        # if it reports files that would be overwritten, move them away and run it again
   acfg config core.excludesFile ~/.agent-config.gitignore
   ```
5. Start tmux and press `prefix + I`, so that TPM installs the plugins.
