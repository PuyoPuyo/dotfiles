-- Diagnostic keymaps
vim.keymap.set('n', '[d', vim.diagnostic.goto_prev)
vim.keymap.set('n', ']d', vim.diagnostic.goto_next)
vim.keymap.set('n', '<leader>e', vim.diagnostic.open_float)
vim.keymap.set('n', '<leader>q', vim.diagnostic.setloclist)

-- LSP settings.
--  This function gets run when an LSP connects to a particular buffer.
local on_attach = function(_, bufnr)
  -- NOTE: Remember that lua is a real programming language, and as such it is possible
  -- to define small helper and utility functions so you don't have to repeat yourself
  -- many times.
  --
  -- In this case, we create a function that lets us more easily define mappings specific
  -- for LSP related items. It sets the mode, buffer and description for us each time.
  local nmap = function(keys, func, desc)
    if desc then
      desc = 'LSP: ' .. desc
    end

    vim.keymap.set('n', keys, func, { buffer = bufnr, desc = desc })
  end

  nmap('<leader>rn', vim.lsp.buf.rename, '[R]e[n]ame')
  nmap('<leader>ca', vim.lsp.buf.code_action, '[C]ode [A]ction')
  nmap('gd', vim.lsp.buf.definition, '[G]oto [D]efinition')
  nmap('gr', require('telescope.builtin').lsp_references, '[G]oto [R]eferences')
  nmap('gI', vim.lsp.buf.implementation, '[G]oto [I]mplementation')
  nmap('<leader>D', vim.lsp.buf.type_definition, 'Type [D]efinition')
  nmap('<leader>ds', require('telescope.builtin').lsp_document_symbols, '[D]ocument [S]ymbols')
  nmap('<leader>ws', require('telescope.builtin').lsp_dynamic_workspace_symbols, '[W]orkspace [S]ymbols')

  -- See `:help K` for why this keymap
  nmap('K', vim.lsp.buf.hover, 'Hover Documentation')
  nmap('<leader>k', vim.lsp.buf.signature_help, 'Signature Documentation') -- <C-k> is window-up

  -- Lesser used LSP functionality
  nmap('gD', vim.lsp.buf.declaration, '[G]oto [D]eclaration')
  nmap('<leader>wa', vim.lsp.buf.add_workspace_folder, '[W]orkspace [A]dd Folder')
  nmap('<leader>wr', vim.lsp.buf.remove_workspace_folder, '[W]orkspace [R]emove Folder')
  nmap('<leader>wl', function()
    print(vim.inspect(vim.lsp.buf.list_workspace_folders()))
  end, '[W]orkspace [L]ist Folders')

  -- Create a command `:Format` local to the LSP buffer
  vim.api.nvim_buf_create_user_command(bufnr, 'Format', function(_)
    if vim.lsp.buf.format then
      vim.lsp.buf.format()
    elseif vim.lsp.buf.formatting then
      vim.lsp.buf.formatting()
    end
  end, { desc = 'Format current buffer with LSP' })
end

-- Servers that mason auto-enables (e.g. ltex) are not in `servers` below; give them the same keymaps
vim.lsp.config('*', { on_attach = on_attach })

-- Apply the first "Use '...'" ltex suggestion to the diagnostic under the cursor, or to all of them (bottom to top, so ranges stay valid)
local function ltex_fix(all)
  local bufnr = vim.api.nvim_get_current_buf()
  local client = vim.lsp.get_clients({ bufnr = bufnr, name = 'ltex' })[1]
      or vim.lsp.get_clients({ bufnr = bufnr, name = 'ltex_plus' })[1]
  if not client then return vim.notify('ltex is not attached', vim.log.levels.WARN) end
  local diags = vim.tbl_filter(function(d)
    return d.user_data and d.user_data.lsp and d.source and d.source:lower():find('ltex')
  end, vim.diagnostic.get(bufnr))
  if not all then
    local row, col = unpack(vim.api.nvim_win_get_cursor(0))
    diags = vim.tbl_filter(function(d)
      return d.lnum == row - 1 and d.col <= col and col < d.end_col
    end, diags)
  end
  table.sort(diags, function(a, b) return a.lnum > b.lnum or (a.lnum == b.lnum and a.col > b.col) end)
  local fixed = 0
  for _, d in ipairs(diags) do
    local res = client:request_sync('textDocument/codeAction', {
      textDocument = vim.lsp.util.make_text_document_params(bufnr),
      range = d.user_data.lsp.range,
      context = { diagnostics = { d.user_data.lsp } },
    }, 2000, bufnr)
    for _, a in ipairs(res and res.result or {}) do
      if a.edit and a.title:match('^Use ') then
        vim.lsp.util.apply_workspace_edit(a.edit, client.offset_encoding)
        fixed = fixed + 1
        break
      end
    end
  end
  vim.notify(('ltex: fixed %d of %d'):format(fixed, #diags))
end
vim.keymap.set('n', '<leader>cf', function() ltex_fix(false) end, { desc = 'ltex: apply first fix at cursor' })
vim.keymap.set('n', '<leader>cF', function() ltex_fix(true) end, { desc = 'ltex: apply first fix to all' })


-- Setup mason so it can manage external tooling
require('mason').setup()

-- Enable the following language servers
-- Feel free to add/remove any LSPs that you want here. They will automatically be installed
local servers = { 'clangd', 'rust_analyzer', 'pyright', 'lua_ls', 'tombi', 'gopls', 'golangci_lint_ls', 'ruff' }

-- Ensure the servers above are installed
require('mason-lspconfig').setup {
  ensure_installed = servers,
  -- taplo is deprecated in nvim-lspconfig; mason would auto-enable it because it's installed
  automatic_enable = { exclude = { 'taplo' } },
}

-- mason-lspconfig installs only servers: golangci_lint_ls runs golangci-lint, nvim-dap-go runs dlv (delve), dap-python runs debugpy
local registry = require('mason-registry')
registry.refresh(vim.schedule_wrap(function()
  if #vim.api.nvim_list_uis() == 0 then return end -- headless (e.g. Lazy! sync): nvim exits before the installs finish
  for _, name in ipairs({ 'golangci-lint', 'delve', 'debugpy' }) do
    local ok, pkg = pcall(registry.get_package, name)
    if not ok then
      vim.notify(('mason: cannot find %s: %s'):format(name, pkg), vim.log.levels.WARN)
    elseif not pkg:is_installed() and not pkg:is_installing() then
      pkg:install({}, vim.schedule_wrap(function(success, err)
        if not success then vim.notify(('mason: %s install failed: %s'):format(name, vim.inspect(err)), vim.log.levels.ERROR) end
      end))
    end
  end
end))

-- nvim-cmp supports additional completion capabilities
local capabilities = vim.lsp.protocol.make_client_capabilities()
capabilities = require('cmp_nvim_lsp').default_capabilities(capabilities)

-- Per-server overrides, merged over the shared on_attach / capabilities
local overrides = {
  -- Drop 'proto': clangd has no compile db for .proto files and fails with "invalid AST"
  clangd = { cmd = { 'clangd', '--offset-encoding=utf-16' }, filetypes = { 'c', 'cpp', 'objc', 'objcpp', 'cuda' } },
  -- gopls formats with its built-in gofumpt. golangci_lint_ls runs staticcheck; false (not unset) stops gopls' default staticcheck subset,
  -- so staticcheck results show once. vet results (e.g. printf) still come from both gopls and golangci's govet.
  gopls = { settings = { gopls = { gofumpt = true, staticcheck = false } } },
}

for _, lsp in ipairs(servers) do
  vim.lsp.config(lsp, vim.tbl_extend('force', {
    on_attach = on_attach,
    capabilities = capabilities,
  }, overrides[lsp] or {}))
  vim.lsp.enable(lsp)
end

-- Organize imports, then format, before each save. `vim.b.disable_autoformat` turns it off.
-- go: gopls (goimports + gofumpt). python: ruff (isort rules + ruff format).
local format_on_save = { go = 'gopls', python = 'ruff' }
vim.api.nvim_create_autocmd('BufWritePre', {
  group = vim.api.nvim_create_augroup('format_on_save', {}),
  callback = function(args)
    local name = format_on_save[vim.bo[args.buf].filetype]
    if not name or vim.b[args.buf].disable_autoformat then return end
    local client = vim.lsp.get_clients({ bufnr = args.buf, name = name })[1]
    if not client then return end
    local res = client:request_sync('textDocument/codeAction', {
      textDocument = vim.lsp.util.make_text_document_params(args.buf),
      range = { start = { line = 0, character = 0 }, ['end'] = { line = 0, character = 0 } }, -- organizeImports ignores the range
      context = { only = { 'source.organizeImports' }, diagnostics = {} },
    }, 1000, args.buf)
    for _, action in ipairs(res and res.result or {}) do
      -- A server can send the action without its edit, because Neovim says that it can resolve edits later
      if not action.edit then
        local resolved = client:request_sync('codeAction/resolve', action, 1000, args.buf)
        action = resolved and resolved.result or action
      end
      if action.edit then vim.lsp.util.apply_workspace_edit(action.edit, client.offset_encoding) end
    end
    vim.lsp.buf.format({ bufnr = args.buf, id = client.id, timeout_ms = 1000 })
  end,
})

-- sourcekit installation
vim.lsp.config('sourcekit', {
  capabilities = capabilities,
  on_attach = on_attach,
  filetypes = { 'swift', 'objcpp', 'cpp', 'h' },
  root_dir = function(bufnr, on_dir)
    local util = require 'lspconfig.util'
    local filename = vim.api.nvim_buf_get_name(bufnr)
    on_dir(
      util.root_pattern('buildServer.json')(filename)
      or util.root_pattern('*.xcodeproj', '*.xcworkspace')(filename)
      or util.find_git_ancestor(filename)
      -- Leave this last for modularized apps
      or util.root_pattern('compile_commands.json', 'Package.swift')(filename)
    )
  end,
  cmd = { 'xcrun', 'sourcekit-lsp' },
})
vim.lsp.enable('sourcekit')

-- Example custom configuration for lua
--
-- Make runtime files discoverable to the server
local runtime_path = vim.split(package.path, ';')
table.insert(runtime_path, 'lua/?.lua')
table.insert(runtime_path, 'lua/?/init.lua')

vim.lsp.config('luau_lsp', {
  on_attach = on_attach,
  capabilities = capabilities,
  settings = {
    Lua = {
      runtime = {
        -- Tell the language server which version of Lua you're using (most likely LuaJIT)
        version = 'LuaJIT',
        -- Setup your lua path
        path = runtime_path,
      },
      diagnostics = {
        globals = { 'vim' },
      },
      workspace = {
        library = vim.api.nvim_get_runtime_file('', true),
        checkThirdParty = false,
      },
      -- Do not send telemetry data containing a randomized but unique identifier
      telemetry = { enable = false },
    },
  },
})
vim.lsp.enable('luau_lsp')
