-- Lazygit float (Snacks) that opens files back into the pane it was launched from.
-- Adapted from craftzdog/dotfiles; the os.edit command is POSIX sh so it runs under zsh.
local M = {}

-- Window from which lazygit was launched; files opened from lazygit go here.
local origin_win = nil

--- Opens lazygit, remembering the focused window as the target for files opened from it.
function M.open()
	origin_win = vim.api.nvim_get_current_win()
	Snacks.lazygit()
end

--- Focuses the launch window so the following `nvim --remote <file>` edits there.
function M.focus_origin()
	if origin_win and vim.api.nvim_win_is_valid(origin_win) then
		pcall(vim.api.nvim_set_current_win, origin_win)
	end
end

-- Talks to the neovim instance that launched lazygit ($NVIM is its RPC socket).
local nvim_server = 'nvim --server "$NVIM"'
local focus_launch_pane = nvim_server
	.. [[ --remote-send '<Cmd>lua require("config.lazygit").focus_origin()<CR>']]

--- Builds the lazygit `os.edit` / `os.editAtLine` command (POSIX sh).
--- lazygit fills in `{{filename}}` (shell-quoted) and `{{line}}`.
--- @param opts? { at_line?: boolean }
--- @return string
function M.edit_command(opts)
	local at_line = opts and opts.at_line

	-- No $NVIM: lazygit was launched outside neovim, so just edit directly.
	local outside_neovim = at_line and "nvim +{{line}} -- {{filename}}" or "nvim -- {{filename}}"

	-- Inside neovim: quit lazygit, return to the launch pane, open the file there.
	local inside_neovim = {
		nvim_server .. ' --remote-send "q"',
		focus_launch_pane,
		nvim_server .. " --remote {{filename}}",
	}
	if at_line then
		inside_neovim[#inside_neovim + 1] = nvim_server .. ' --remote-send ":{{line}}<CR>"'
	end

	return ('if [ -z "$NVIM" ]; then %s; else %s; fi'):format(
		outside_neovim,
		table.concat(inside_neovim, "; ")
	)
end

return M
