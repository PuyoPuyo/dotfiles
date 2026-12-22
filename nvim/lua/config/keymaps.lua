vim.api.nvim_set_keymap("i", "jj", "<Esc>", {noremap=false})

-- twilight
vim.api.nvim_set_keymap("n", "<leader>tw", ":Twilight<enter>", {noremap=false})

-- buffers
vim.api.nvim_set_keymap("n", "tk", ":bnext<enter>", {noremap=false})
vim.api.nvim_set_keymap("n", "tj", ":bprev<enter>", {noremap=false})
vim.api.nvim_set_keymap("n", "th", ":bfirst<enter>", {noremap=false})
vim.api.nvim_set_keymap("n", "tl", ":blast<enter>", {noremap=false})
vim.api.nvim_set_keymap("n", "td", ":bdelete<enter>", {noremap=false})

vim.api.nvim_set_keymap("n", "<leader>YA", 'gg"+yG', {noremap=false})

-- files
vim.api.nvim_set_keymap("n", "<leader>Q", ":q!<enter>", {noremap=false})
vim.api.nvim_set_keymap("n", "<leader>QA", ":qa<enter>", {noremap=false})

-- multicursor: <leader>l clears cursors if a session is active, otherwise restores the previous ones (gQ)
-- (CTRL-L default is taken by tmux/rex nav)
vim.keymap.set("n", "<leader>l", function()
  local ns = vim.api.nvim_create_namespace("nvim.multicursor")
  if #vim.api.nvim_buf_get_extmarks(0, ns, 0, -1, {}) > 0 then
    vim.api.nvim_buf_clear_namespace(0, ns, 0, -1)
  else
    vim.cmd.normal({ "gQ", bang = true })
  end
end, { desc = "Clear multicursors, or restore previous ones" })

-- editor utils (copied from craftzdog): path yanks, codeblock copy, package.json float
local editor = require("config.editor")
vim.keymap.set("n", "<leader>yf", editor.yank_relative_path_with_line, { desc = "Yank relative path with line number" })
vim.keymap.set("n", "<leader>yp", editor.yank_absolute_path_with_line, { desc = "Yank absolute path with line number" })
vim.keymap.set("v", "<leader>cc", ":<C-u>lua require('config.editor').copy_as_codeblock()<CR>", { desc = "Copy selection as codeblock" })
vim.keymap.set("n", "<leader>j", editor.open_package_json, { desc = "Open package.json in floating window" })

-- toggle LSP word highlight: highlights references of the word under cursor, or clears them if already shown
vim.keymap.set("n", "<leader>hw", function()
  local shown = 0
  for _, name in ipairs({ "nvim.lsp.references", "vim_lsp_references" }) do
    shown = shown + #vim.api.nvim_buf_get_extmarks(0, vim.api.nvim_create_namespace(name), 0, -1, {})
  end
  if shown > 0 then vim.lsp.buf.clear_references() else vim.lsp.buf.document_highlight() end
end, { desc = "Toggle highlight of references to word under cursor" })

-- multicursor: put a cursor on every match of the word under the cursor
vim.keymap.set("n", "<leader>ms", "zq*", { remap = true, desc = "Multicursor on every match of word" })

-- notifications: dismiss all on-screen and queued nvim-notify popups
vim.keymap.set("n", "<leader>nd", function()
  require("notify").dismiss({ pending = true, silent = true })
end, { desc = "Dismiss notifications" })

vim.api.nvim_set_keymap("n", "WW", ":w!<enter>", {noremap=false})
vim.api.nvim_set_keymap("n", "OO", ":only<enter>", {noremap=false})
vim.keymap.set("n", "<leader>ss", ":noh<CR>", { noremap = true, desc = "Clear search highlight" })

-- tabs and splits (from craftzdog)
vim.keymap.set("n", "te", ":tabedit<CR>", { desc = "New tab" })
vim.keymap.set("n", "<tab>", ":tabnext<CR>", { silent = true })
vim.keymap.set("n", "<s-tab>", ":tabprev<CR>", { silent = true })
vim.keymap.set("n", "ss", ":split<Return>", { silent = true, desc = "Split window" })
vim.keymap.set("n", "sv", ":vsplit<Return>", { silent = true, desc = "Vertical split" })
vim.keymap.set("n", "sh", "<C-w>h", { desc = "Window left" })
vim.keymap.set("n", "sk", "<C-w>k", { desc = "Window up" })
vim.keymap.set("n", "sj", "<C-w>j", { desc = "Window down" })
vim.keymap.set("n", "sl", "<C-w>l", { desc = "Window right" })

-- increment / decrement number under cursor (from craftzdog)
vim.keymap.set("n", "+", "<C-a>", { desc = "Increment number" })
vim.keymap.set("n", "-", "<C-x>", { desc = "Decrement number" })
vim.api.nvim_set_keymap("n", "<leader>sd", ":Zi<CR>", {noremap=true})

-- splits
vim.api.nvim_set_keymap("n", "<C-Up>", "<cmd>resize +2<cr>", {noremap=true})
vim.api.nvim_set_keymap("n", "<C-Down>", "<cmd>resize -2<cr>", {noremap=true})
vim.api.nvim_set_keymap("n", "<C-Right>", "<cmd>vertical resize +2<cr>", {noremap=true})
vim.api.nvim_set_keymap("n", "<C-Left>", "<cmd>vertical resize -2<cr>", {noremap=true})
vim.keymap.set('n', '<space><space>', "<cmd>set nohlsearch<CR>")

-- diffs
vim.api.nvim_set_keymap("n", "<leader>dt", "<cmd>windo diffthis<cr>", {noremap=true})
vim.api.nvim_set_keymap("n", "<leader>do", "<cmd>diffoff!<cr>", {noremap=true})

-- quickfix
vim.api.nvim_set_keymap("n", "]q", ":cn<CR>", {noremap=true})
vim.api.nvim_set_keymap("n", "[q", ":cp<CR>", {noremap=true})

-- Keymaps for better default experience
-- See `:help vim.keymap.set()`
vim.keymap.set({ 'n', 'v' }, '<Space>', '<Nop>', { silent = true })
vim.keymap.set({ 'n'}, '<C-d>', '<C-d>zz')
vim.keymap.set({ 'n'}, '<C-u>', '<C-u>zz')
vim.keymap.set({ 'n'}, 'n', 'nzzzv')
vim.keymap.set({ 'n'}, 'N', 'Nzzzv')


-- greatest remap ever, from primeagen
vim.keymap.set({'x'}, "<leader>p", "\"_dP")

-- next greatest remap ever : asbjornHaland
vim.keymap.set({"n", "v"}, "‹leader›y", "\"+y")
vim.keymap.set("n", "‹leader›Y", "\"+Y")

-- search and replace and enable execution on current file
vim.keymap.set("n", "<leader>s", [[:%s/\<<C-r><C-w>\>/<C-r><C-w>/gI<Left><Left><Left>]])
vim.keymap.set("n", "<leader>x", "<cmd>!chmod +x %<CR>", { silent = true })

vim.keymap.set("n", "<space>LS", "<cmd>lua vim.diagnostic.show()<CR>", {noremap=false})
vim.keymap.set("n", "<space>LH", "<cmd>lua vim.diagnostic.hide()<CR>", {noremap=false})

-- custom functions
vim.keymap.set("n", "<leader>fq", require('config.customfunctions').filter_quickfix_exclude_suffixes)
vim.keymap.set("n", "<leader>ni", require('config.customfunctions').open_in_inkdrop, { desc = "Open file:line in Inkdrop" })
