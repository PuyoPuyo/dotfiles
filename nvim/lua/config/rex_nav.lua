-- ctrl+h/j/k/l navigation that works in Rex (and falls back to tmux).
-- Moves between Neovim windows; at the edge of Neovim, hands focus to the
-- neighboring Rex pane with `rex focus`.
local M = {}

local rex_direction = { h = "left", j = "down", k = "up", l = "right" }
local tmux_command = {
  h = "TmuxNavigateLeft",
  j = "TmuxNavigateDown",
  k = "TmuxNavigateUp",
  l = "TmuxNavigateRight",
}

function M.go(key)
  if vim.env.TMUX then
    return vim.cmd(tmux_command[key])
  end

  local window = vim.api.nvim_get_current_win()
  vim.cmd("wincmd " .. key)

  -- Still in the same window means we hit the edge of Neovim.
  if vim.api.nvim_get_current_win() == window and vim.env.REX_BLOCK then
    vim.system({ "rex", "focus", rex_direction[key] })
  end
end

return M
