require('dapui').setup()
-- Open the UI when a debug session starts, close it when the session ends
local dap, dapui = require('dap'), require('dapui')
dap.listeners.before.attach.dapui = function() dapui.open() end
dap.listeners.before.launch.dapui = function() dapui.open() end
dap.listeners.before.event_terminated.dapui = function() dapui.close() end
dap.listeners.before.event_exited.dapui = function() dapui.close() end
-- :DapTerminate on delve sends only a disconnect request, with no terminated/exited event
dap.listeners.before.disconnect.dapui = function() dapui.close() end
require('dap-python').setup("~/.local/share/nvim/mason/packages/debugpy/venv/bin/python")
require('nvim-dap-virtual-text').setup()
vim.fn.sign_define('DapBreakpoint', { text='🔴', texthl='DapBreakpoint', linehl='DapBreakpoint', numhl='DapBreakpoint' })

-- Debugger
vim.keymap.set("n", "<leader>[t", function() dapui.toggle() end, { desc = "DAP: toggle UI" })
vim.api.nvim_set_keymap("n", "<leader>[b", ":DapToggleBreakpoint<CR>", {noremap=true})
vim.api.nvim_set_keymap("n", "<leader>[o", ":DapStepOver<CR>", {noremap=true})
vim.api.nvim_set_keymap("n", "<leader>[i", ":DapStepInto<CR>", {noremap=true})
vim.api.nvim_set_keymap("n", "<leader>[c", ":DapContinue<CR>", {noremap=true})
vim.api.nvim_set_keymap("n", "<leader>[r", ":lua require('dapui').open({reset = true})<CR>", {noremap=true})
