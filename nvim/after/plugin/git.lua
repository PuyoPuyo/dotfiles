require('gitsigns').setup {
  signs = {
    add          = { text = '┃' },
    change       = { text = '┃' },
    delete       = { text = '_' },
    topdelete    = { text = '‾' },
    changedelete = { text = '~' },
    untracked    = { text = '┆' },
  },
  signs_staged = {
    add          = { text = '┃' },
    change       = { text = '┃' },
    delete       = { text = '_' },
    topdelete    = { text = '‾' },
    changedelete = { text = '~' },
    untracked    = { text = '┆' },
  },
  current_line_blame = false,
  on_attach = function(bufnr)
    local gs = package.loaded.gitsigns

    local function map(mode, l, r, opts)
      opts = opts or {}
      opts.buffer = bufnr
      vim.keymap.set(mode, l, r, opts)
    end

    -- Navigation
    map('n', ']h', function()
      vim.schedule(function() gs.next_hunk() end)
      return '<Ignore>'
    end, {expr=true})

    map('n', '[h', function()
      vim.schedule(function() gs.prev_hunk() end)
      return '<Ignore>'
    end, {expr=true})

    -- Actions
    map({'n', 'v'}, '<leader>hs', ':Gitsigns stage_hunk<CR>')
    map({'n', 'v'}, '<leader>hr', ':Gitsigns reset_hunk<CR>')
    map('n', '<leader>hS', gs.stage_buffer)
    map('n', '<leader>ha', gs.stage_hunk)
    map('n', '<leader>hu', gs.undo_stage_hunk)
    map('n', '<leader>hR', gs.reset_buffer)
    map('n', '<leader>hl', gs.preview_hunk_inline)
    map('n', '<leader>hp', gs.preview_hunk)
    map('n', '<leader>hb', function() gs.blame_line{full=true} end)
    map('n', '<leader>tB', gs.toggle_current_line_blame)
    map('n', '<leader>hd', gs.diffthis)
    map('n', '<leader>hD', function() gs.diffthis('~') end)

    -- Text object
    map({'o', 'x'}, 'ih', ':<C-U>Gitsigns select_hunk<CR>')
  end
}

vim.keymap.set("n", "<leader>gB", ":Gitsigns blame<CR>",
	{silent = true, noremap = true}
	)

vim.keymap.set("n", "<leader>gd", function() require("mini.diff").toggle_overlay() end, { desc = "Toggle diff overlay" })

-- Side-by-side delta view of the diff vs HEAD in a floating terminal; `q` closes it.
-- While it is open, `<leader>gD` from another window jumps back to it; after `q` it opens a fresh diff.
-- Current file; in a buffer without a file, the whole repo (cwd).
-- No pager: delta writes to the terminal itself, so it sees the real width and nerd-font glyphs render.
-- The terminal stays in normal mode after delta exits, so scroll with <C-u>/<C-d>.
local delta_term
vim.keymap.set("n", "<leader>gD", function()
	if delta_term and delta_term:valid() then
		delta_term:focus()
		return
	end
	local file = vim.api.nvim_buf_get_name(0)
	local pathspec = (file ~= "" and vim.bo.buftype == "") and file or "."
	local script = 'git diff HEAD --color=always -- "$1" | delta --side-by-side --paging=never'
	delta_term = Snacks.terminal({ "sh", "-c", script, "sh", pathspec }, {
		cwd = pathspec == "." and vim.fn.getcwd() or vim.fn.fnamemodify(file, ":h"),
		interactive = false,
		-- "close" (not the default "hide") so the next open runs a fresh diff
		win = { position = "float", width = 0.95, height = 0.9, border = "rounded", keys = { q = "close" } },
	})
end, { desc = "Delta side-by-side diff (file)" })

-- Same git keys as craftzdog's dotfiles
vim.keymap.set("n", "<leader>gb", function() require("gitsigns").blame_line() end, { desc = "Blame current line" })

vim.keymap.set("n", "<leader>gh", function() require("gitsigns").stage_hunk() end, { desc = "Toggle stage hunk" })

vim.keymap.set("n", "<leader>gs", function()
	local gs = require("gitsigns")
	if #(gs.get_hunks() or {}) > 0 then
		gs.stage_buffer()
	else
		gs.reset_buffer_index()
	end
end, { desc = "Toggle stage buffer" })

vim.keymap.set("n", "<leader>go", function()
	local async = require("gitsigns.async")
	local cache = require("gitsigns.cache").cache

	async.run(function()
		local bufnr = vim.api.nvim_get_current_buf()
		local lnum = vim.api.nvim_win_get_cursor(0)[1]
		local bcache = cache[bufnr]
		if not bcache then
			return
		end

		bcache:get_blame(lnum)
		local blame = bcache.blame
		if not blame or not blame.entries or not blame.entries[lnum] then
			return
		end

		local info = blame.entries[lnum]
		local sha = info.commit.sha

		-- sha of all zeros means the line is not committed yet
		if tonumber("0x" .. sha:sub(1, 8)) == 0 then
			vim.notify("Line not committed yet", vim.log.levels.WARN)
			return
		end

		vim.cmd.tabnew()
		require("gitsigns.actions.diffthis").show(bufnr, sha, info.filename)
		async.schedule()
		pcall(vim.api.nvim_win_set_cursor, 0, { info.orig_lnum or lnum, 0 })
	end)
end, { desc = "Open file from blamed commit" })

vim.keymap.set('n', '<leader>sS', require('telescope.builtin').git_status,
	{ desc = '' }
	)

vim.keymap.set("n", "<Leader>sr", "<CMD>lua require('telescope').extensions.git_worktree.git_worktrees()<CR>",
	{silent = true, noremap = true}
	)

vim.keymap.set("n", "<Leader>sR", "<CMD>lua require('telescope').extensions.git_worktree.create_git_worktree()<CR>",
	{silent = true, noremap = true}
	)

