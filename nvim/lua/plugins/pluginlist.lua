return {
	-- Theme
	{
		"catppuccin/nvim",
		name = "catppuccin",
		priority = 1000,
		lazy = false, -- Load immediately since it's a theme
		config = function()
			require("catppuccin").setup({
				-- mini.diff overlay: old (reference) text of a changed line red, new text green; catppuccin makes both blue
				custom_highlights = function(C)
					local u = require("catppuccin.utils.colors")
					return {
						MiniDiffOverChange = { bg = u.darken(C.red, 0.25, C.base) },
						MiniDiffOverChangeBuf = { bg = u.darken(C.green, 0.25, C.base) },
					}
				end,
			})
			vim.cmd.colorscheme("catppuccin-mocha")
		end
	},

	-- LSP and Completion
	{
		"williamboman/mason.nvim",
		event = "VeryLazy",
		opts = {
			ensure_installed = {
			},
		},
	},
	{
		"williamboman/mason-lspconfig.nvim",
		event = "VeryLazy",
	},
	{
		"neovim/nvim-lspconfig",
		lazy = false, -- server definitions must be on the runtime path before any file opens
	},
	{
		'hrsh7th/nvim-cmp',
		event = "InsertEnter",
		dependencies = {
			'L3MON4D3/LuaSnip',
			'saadparwaiz1/cmp_luasnip',
			'rafamadriz/friendly-snippets',
			'hrsh7th/cmp-nvim-lsp',
		},
	},

	-- Debugging
	{ 
		"rcarriga/nvim-dap-ui", 
		event = "VeryLazy",
		dependencies = {"mfussenegger/nvim-dap", "nvim-neotest/nvim-nio"} 
	},
	{
		'theHamsta/nvim-dap-virtual-text',
		event = "VeryLazy",
	},
	{
		'mfussenegger/nvim-dap-python',
		ft = 'python',
	},
	{
		'leoluz/nvim-dap-go',
		ft = 'go',
		opts = {}, -- starts `dlv` from PATH; mason puts delve there (see after/plugin/lsp.lua)
	},
    {
      'mrcjkb/rustaceanvim',
      version = '^6', -- Recommended
      lazy = false, -- This plugin is already lazy
    },

	-- Treesitter
	{
		'nvim-treesitter/nvim-treesitter',
		branch = 'main', -- rewrite for Neovim 0.13; master is legacy
		lazy = false, -- main does not support lazy-loading
		build = ':TSUpdate',
		config = function()
			require('nvim-treesitter').setup({})
			require('config.treesitter')
		end,
	},

	-- Telescope and Search
	{
		'nvim-telescope/telescope.nvim',
		cmd = "Telescope",
		dependencies = { 'nvim-lua/plenary.nvim' }
	},
	{
		'nvim-telescope/telescope-ui-select.nvim',
		event = "VeryLazy",
	},
	{
		'nvim-telescope/telescope-fzf-native.nvim',
		build = 'make',
		cond = vim.fn.executable 'make' == 1,
		event = "VeryLazy",
	},
	{
		'nvim-telescope/telescope-symbols.nvim',
		event = "VeryLazy",
	},
	{
		"nvim-telescope/telescope-frecency.nvim",
		event = "VeryLazy",
		config = function()
			require("telescope").load_extension "frecency"
		end,
	},

	-- Git
	{
		'lewis6991/gitsigns.nvim',
		event = "VeryLazy",
	},
	{
		"linrongbin16/gitlinker.nvim",
		cmd = "GitLink",
		keys = {
			{ "<leader>gl", "<cmd>GitLink<cr>", mode = { "n", "v" }, desc = "Copy git permalink" },
			{ "<leader>gL", "<cmd>GitLink!<cr>", mode = { "n", "v" }, desc = "Open git permalink" },
		},
		opts = {},
	},
	{
		"esmuellert/codediff.nvim",
		cmd = "CodeDiff",
		keys = {
			{ "<leader>dv", "<cmd>CodeDiff<cr>", desc = "Toggle CodeDiff" },
			{ "<leader>dh", "<cmd>CodeDiff history %<cr>", desc = "File history (current file)" },
			{ "<leader>dH", "<cmd>CodeDiff history<cr>", desc = "File history (repo)" },
		},
	},
	{
		-- craftzdog's fork: adds view.overlay_style = "hunk" (git diff-like overlay)
		"craftzdog/mini.diff",
		branch = "feat/grouping",
		event = "VeryLazy",
		-- mini.nvim also ships lua/mini/diff.lua; prepend the fork so require() finds it first.
		init = function() vim.opt.rtp:prepend(vim.fn.stdpath("data") .. "/lazy/mini.diff") end,
		config = function()
			require("mini.diff").setup({
				view = { overlay_style = "hunk" },
				mappings = { goto_next = "]c", goto_prev = "[c" },
				-- linematch (default 60) paired a removed line with the wrong added line; off gives git's hunk layout
				options = { linematch = 0 },
			})
		end,
	},

    -- Jira
    {
      "letieu/jira.nvim",
      opts = {
        jira = {
          -- Required: ~/.env (not in git) with JIRA_BASE_URL, JIRA_EMAIL, JIRA_API_TOKEN; jira.nvim reads them for base, email, token
          type = "basic",                            -- Authentication type: "basic" (default) or "pat"
          limit = 200,                                -- Global limit of tasks per view (default: 200)
        },
      },
    },

	-- Snacks: lazygit float and git_diff hunk picker
	{
		"folke/snacks.nvim",
		priority = 1000,
		lazy = false,
		keys = {
			{ "<leader>gg", function() require("config.lazygit").open() end, desc = "Lazygit" },
		},
		opts = {
			lazygit = {
				enabled = true,
				configure = true,
				config = {
					os = {
						edit = require("config.lazygit").edit_command(),
						editAtLine = require("config.lazygit").edit_command({ at_line = true }),
					},
				},
			},
			picker = { enabled = true },
		},
	},

	-- Database
	{
		"tpope/vim-dadbod",
		cmd = { "DB" },
	},
	{
		"kristijanhusak/vim-dadbod-ui",
		dependencies = { "tpope/vim-dadbod" },
		cmd = { "DBUI", "DBUIToggle", "DBUIAddConnection", "DBUIFindBuffer" },
	},

	-- Navigation and UI
	{
		'ThePrimeagen/harpoon',
		branch = "harpoon2",
		dependencies = { 'nvim-lua/plenary.nvim' },
		event = "VeryLazy",
	},
	{
		"nvim-lualine/lualine.nvim",
		event = "VeryLazy",
	},
	{
		"folke/twilight.nvim",
		cmd = "Twilight",
		opts = {}
	},
	{
		"christoomey/vim-tmux-navigator",
		event = "VeryLazy",
		cmd = {
			"TmuxNavigateLeft",
			"TmuxNavigateDown",
			"TmuxNavigateUp",
			"TmuxNavigateRight",
			"TmuxNavigatePrevious",
		},
		-- Turn off the plugin's own <C-h/j/k/l> mappings so the Rex-aware ones below win.
		init = function() vim.g.tmux_navigator_no_mappings = 1 end,
		keys = {
			-- Rex-aware: moves between Neovim windows, then into Rex panes at the edge.
			{ "<c-h>", function() require("config.rex_nav").go("h") end },
			{ "<c-j>", function() require("config.rex_nav").go("j") end },
			{ "<c-k>", function() require("config.rex_nav").go("k") end },
			{ "<c-l>", function() require("config.rex_nav").go("l") end },
		},
	},

	-- Editing
	{
		"echasnovski/mini.comment",
		event = "VeryLazy",
		config = function()
			require('mini.comment').setup()
		end
	},

	-- AI and Productivity
	{
		'github/copilot.vim',
		event = "InsertEnter",
	},
	{
		"folke/noice.nvim",
		event = "VeryLazy",
		config = function()
			require("noice").setup({
				routes = {
					{
						filter = {
							event = 'msg_show',
							any = {
								{ find = '%d+L, %d+B' },
								{ find = '; after #%d+' },
								{ find = '; before #%d+' },
								{ find = '%d fewer lines' },
								{ find = '%d more lines' },
							},
						},
						opts = { skip = true },
					},
					{
						-- ltex re-checks the document on every edit and reports progress each time
						filter = {
							event = 'lsp',
							kind = 'progress',
							cond = function(message)
								local client = vim.tbl_get(message.opts, 'progress', 'client')
								return client == 'ltex' or client == 'ltex_plus'
							end,
						},
						opts = { skip = true },
					},
				},
			})
		end,
		dependencies = {
			"MunifTanjim/nui.nvim",
			"rcarriga/nvim-notify",
		}
	},

	-- Utilities
	{
		'tpope/vim-obsession',
		event = "VeryLazy",
	},
	{
		'junegunn/fzf',
		event = "VeryLazy",
	},
	{
		'nanotee/zoxide.vim',
		event = "VeryLazy",
	},
	{
		"rcarriga/nvim-notify",
		event = "VeryLazy",
		config = function()
			require("notify").setup({
				background_colour = "#000000",
				enabled = true,
			})
		end
	},
	{
		"folke/trouble.nvim",
		cmd = "Trouble",
		keys = {
			{
				"<leader>xx",
				"<cmd>Trouble diagnostics toggle<cr>",
				desc = "Diagnostics (Trouble)",
			},
			{
				"<leader>xX",
				"<cmd>Trouble diagnostics toggle filter.buf=0<cr>",
				desc = "Buffer Diagnostics (Trouble)",
			},
			{
				"<leader>cs",
				"<cmd>Trouble symbols toggle focus=false<cr>",
				desc = "Symbols (Trouble)",
			},
			{
				"<leader>cl",
				"<cmd>Trouble lsp toggle focus=false win.position=right<cr>",
				desc = "LSP Definitions / references / ... (Trouble)",
			},
			{
				"<leader>xL",
				"<cmd>Trouble loclist toggle<cr>",
				desc = "Location List (Trouble)",
			},
			{
				"<leader>xQ",
				"<cmd>Trouble qflist toggle win.type=split win.position=right<cr>",
				desc = "Quickfix List (Trouble)",
			},
			{
				"<leader>xH",
				"<cmd>Trouble qflist toggle win.type=split win.position=bottom<cr>",
				desc = "Quickfix List (Trouble)",
			},
		},
		opts = {
			max_items = 500,
		},
	},

	-- Development Tools
	{
		"wojciech-kulik/xcodebuild.nvim",
		event = "VeryLazy",
		dependencies = {
			"nvim-telescope/telescope.nvim",
			"MunifTanjim/nui.nvim",
			"nvim-treesitter/nvim-treesitter",
		},
		config = function()
			require("xcodebuild").setup({})
		end,
	},
	--[[
	{
		'xbase-lab/xbase',
		dependencies = {
			'neovim/nvim-lspconfig',
		},
		build = "make install",
		config = function()
			require 'xbase'.setup {
				log_level = vim.log.levels.DEBUG,
				simctl = {
					iOS = {
						"iPhone 15 Pro"
					}
				},
				mappings = {
					build_picker = 0,
					run_picker = 0,
					watch_picker = 0,
					all_picker = 0,
					toggle_split_log_buffer = 0,
					toggle_vsplit_log_buffer = 0
				}
			}
		end
	},

	--]]

	-- UI and Status
	{
		"echasnovski/mini.nvim",
		version = false,
		config = function()
			-- Status line
			require('mini.statusline').setup()
			-- Indent guides
			require('mini.indentscope').setup()
			-- Trailspace
			require('mini.trailspace').setup()
			-- Align: `ga` (replaces Vim's built-in ga), e.g. vip then ga then = to align on "="
			require('mini.align').setup()
			-- Animate
			require('mini.animate').setup({
				cursor = { enable = false },
			})
		end
	},

	{
		"echasnovski/mini.pairs",
		event = "VeryLazy",
		config = function()
			require('mini.pairs').setup()
		end
	},

	{
		"echasnovski/mini.surround",
		event = "VeryLazy",
		config = function()
			require('mini.surround').setup()
		end
	},

	{
		"folke/which-key.nvim",
		event = "VeryLazy",
		config = function()
			require('which-key').setup()
		end
	},

	{
		"immanuwell/droast.nvim",
		event = "VeryLazy",
		config = function()
			require('droast').setup()
		end
	},

	{
		"stevearc/oil.nvim",
		cmd = "Oil",
		keys = {
			{ "sf", function() require("oil").open_float(nil, { preview = {} }) end, desc = "Toggle file explorer" },
			{ "<leader>-", function() require("oil").open_float(vim.fn.expand("%:p:h")) end, desc = "Explorer at current file directory" },
			{ "<leader>fe", function() require("oil").open_float(vim.fn.getcwd()) end, desc = "Explorer at root directory" },
		},
		opts = {
			columns = {
				"icon",
				{ "permissions", highlight = "Type" },
				{ "size", highlight = "String" },
				{ "mtime", highlight = "Keyword" },
			},
			keymaps = {
				["h"] = { "actions.parent", mode = "n" },
				["q"] = { "actions.close", mode = "n" },
			},
			view_options = { show_hidden = true },
			float = { border = "rounded", max_width = 200, win_options = { winblend = 0 } },
			preview_win = { update_on_cursor_moved = true },
			lsp_file_methods = { enabled = true, timeout_ms = 1000, autosave_changes = true },
		},
	},

	{
		"echasnovski/mini.bracketed",
		event = "VeryLazy",
		config = function()
			require('mini.bracketed').setup()
		end
	},

	{
		"echasnovski/mini.ai",
		event = "VeryLazy",
		config = function()
			require('mini.ai').setup()
		end
	},
}
