-- nvim-treesitter (main) does not start highlighting on its own: start it for
-- every buffer whose filetype has a parser. pcall skips filetypes without one.
vim.api.nvim_create_autocmd("FileType", {
	callback = function(ev)
		pcall(vim.treesitter.start, ev.buf)
	end,
})
