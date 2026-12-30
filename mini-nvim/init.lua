-- ============================================================================
-- OPTIONS
-- ============================================================================

vim.opt.tabstop = 4
vim.opt.shiftwidth = 4
vim.opt.softtabstop = 4
vim.opt.expandtab = true
vim.opt.smartindent = true

vim.opt.backup = false
vim.opt.writebackup = false
vim.opt.swapfile = false
vim.opt.undofile = true

-- y copies to clipboard too
vim.opt.clipboard = "unnamedplus"

-- folds
vim.opt.foldlevel = 99
vim.opt.foldlevelstart = 99 -- open buffers unfolded by default
vim.opt.foldcolumn = "1"
vim.opt.fillchars = "eob: ,fold: ,foldopen:,foldsep: ,foldinner: ,foldclose:"
vim.opt.foldmethod = "expr"
vim.opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
vim.opt.foldtext = "" -- keep syntax highlighting

-- ============================================================================
-- PLUGINS (vim.pack)
-- ============================================================================

local gr = vim.api.nvim_create_augroup("custom-config", {})
local new_autocmd = function(event, pattern, desc, callback)
	local opts = { group = gr, pattern = pattern, callback = callback, desc = desc, nested = true }
	vim.api.nvim_create_autocmd(event, opts)
end

local on_packchanged = function(plugin_name, kinds, callback, desc)
	new_autocmd("PackChanged", "*", desc, function(ev)
		local name, kind = ev.data.spec.name, ev.data.kind
		if not (name == plugin_name and vim.tbl_contains(kinds, kind)) then
			return
		end
		if not ev.data.active then
			vim.cmd.packadd(plugin_name)
		end
		callback(ev.data)
	end)
end

-- must be defined before calling pack.add
on_packchanged("nvim-treesitter", { "update" }, function()
	vim.cmd("TSUpdate")
end, ":TSUpdate")

vim.pack.add({
	"https://www.github.com/nvim-mini/mini.nvim",
	"https://www.github.com/neovim/nvim-lspconfig",
	"https://github.com/mason-org/mason.nvim",
	"https://github.com/stevearc/conform.nvim",
	"https://github.com/nvim-treesitter/nvim-treesitter",
	"https://github.com/nvim-treesitter/nvim-treesitter-textobjects",

	"https://github.com/nvim-lualine/lualine.nvim",
	{ src = "https://github.com/catppuccin/nvim", name = "catppuccin" },
})

-- ============================================================================
-- Autocommands
-- ============================================================================

new_autocmd({ "FocusLost", "BufLeave" }, "*", "Auto-save on focus lost and buffer switch", function()
	if vim.bo.modified and vim.bo.buftype == "" and vim.fn.expand("%") ~= "" then
		vim.cmd("silent! update")
	end
end)

-- ============================================================================
-- MINI PLUGINS
-- ============================================================================

local misc = require("mini.misc")
local now = function(f)
	misc.safely("now", f)
end
local later = function(f)
	misc.safely("later", f)
end
local now_if_args = vim.fn.argc(-1) > 0 and now or later
-- local on_event = function(ev, f) misc.safely("event:" .. ev, f) end
-- local on_filetype = function(ft, f) misc.safely("filetype:" .. ft, f) end

now(function()
	require("mini.basics").setup({
		options = {
			basic = true,
			extra_ui = true,
		},

		mappings = {
			basic = true,
			windows = true,
			move_with_alt = true,
			search = true,
		},

		autocommands = { basic = true },
	})
end)

now_if_args(function()
	local minimisc = require("mini.misc")
	minimisc.setup({})
	minimisc.setup_auto_root({ ".git" })
	minimisc.setup_restore_cursor()
	minimisc.setup_termbg_sync()
end)

later(function()
	local map_multistep = require("mini.keymap").map_multistep
	map_multistep("i", "<Tab>", { "pmenu_next" })
	map_multistep("i", "<S-Tab>", { "pmenu_prev" })
	map_multistep("i", "<CR>", { "pmenu_accept", "minipairs_cr" })
	map_multistep("i", "<BS>", { "minipairs_bs" })
end)

-- editing
later(function()
	require("mini.ai").setup({})
	require("mini.align").setup({})
	require("mini.bracketed").setup({})
	require("mini.bufremove").setup({})
	require("mini.comment").setup({})
	require("mini.move").setup({})
	require("mini.pairs").setup({})
	require("mini.surround").setup({})
end)
now_if_args(function()
	require("mini.completion").setup({})
end)

-- editing ui
now(function()
	-- require("mini.statuscolumn").setup({})
	require("mini.tabline").setup({})

	-- lualine has better defaults and coloring than mini.statusline
	require("lualine").setup({
		options = {
			section_separators = "",
			component_separators = "",
		},
		sections = {
			lualine_b = {
				"branch",
				{
					"diff",
					source = function()
						-- live diff status
						local summary = vim.b.minidiff_summary
						return summary
							and {
								added = summary.add,
								modified = summary.change,
								removed = summary.delete,
							}
					end,
				},
				"diagnostics",
			},
			lualine_x = { "filetype" },
		},
	})
end)
later(function()
	require("mini.cursorword").setup({})
	require("mini.indentscope").setup({})
	require("mini.trailspace").setup({})
end)

-- moving around
now(function()
	require("mini.jump").setup({})
	require("mini.jump2d").setup({})
end)

-- ui
now(function()
	require("mini.icons").setup({})
	require("mini.input").setup({})
	require("mini.notify").setup({})

	local starter = require("mini.starter")
	starter.setup({
		evaluate_single = true,
		items = {
			starter.sections.recent_files(5, true, false), -- 5 recent files in cwd
			starter.sections.builtin_actions(),
		},
		footer = "",
	})

	vim.cmd("colorscheme catppuccin-frappe")
end)

-- pickers
now_if_args(function()
	require("mini.files").setup({})
end)
now(function()
	require("mini.pick").setup({})
end)
later(function()
	require("mini.extra").setup({})
end)

-- git
later(function()
	require("mini.diff").setup({
		view = {
			style = "sign",
			signs = { add = "┃", change = "┃", delete = "_" },
		},
	})
	require("mini.git").setup({})
end)

-- ============================================================================
-- tree-sitter
-- ============================================================================

new_autocmd("FileType", "*", "Start tree-sitter", function(args)
	local lang = vim.treesitter.language.get_lang(args.match)
	if not lang then
		return
	end

	-- Start treesitter if the parser is already installed
	if pcall(vim.treesitter.language.add, lang) and pcall(vim.treesitter.start, args.buf, lang) then
		return
	end

	-- Check if language can be installed
	local ts = require("nvim-treesitter")
	if not vim.tbl_contains(ts.get_available(), lang) then
		return
	end

	-- Install language
	vim.notify("Installing Tree-sitter parser for: " .. lang, vim.log.levels.INFO)
	require("nvim-treesitter").install({ lang }):await(function()
		vim.schedule(function()
			if vim.api.nvim_buf_is_valid(args.buf) and pcall(vim.treesitter.language.add, lang) then
				pcall(vim.treesitter.start, args.buf, lang)
			end
		end)
	end)
end)

-- ============================================================================
-- LSP, Linting, Formatting & Completion
-- ============================================================================

vim.g.disable_autoformat = false
local toggle_autoformat_on_save = function()
	if vim.g.disable_autoformat then
		vim.g.disable_autoformat = false
		require("conform").format()
		vim.notify("Auto-formatting on save enabled", vim.log.levels.INFO)
	else
		vim.g.disable_autoformat = true
		vim.notify("Auto-formatting on save disabled", vim.log.levels.INFO)
	end
end

later(function()
	require("mason").setup({})

	require("conform").setup({
		format_on_save = function(bufnr)
			if vim.g.disable_autoformat then
				return
			end

			local on_demand_formats = { "json" }
			if vim.tbl_contains(on_demand_formats, vim.bo[bufnr].filetype) then
				return
			end

			return {
				timeout_ms = 500,
				lsp_format = "fallback",
			}
		end,

		formatters_by_ft = {
			python = { "ruff_format", "ruff_organize_imports" },
			json = { "jq" },
		},
	})

	vim.lsp.enable({ "rust_analyzer", "stylua", "ty" })
end)

-- ============================================================================
-- Keymap
-- ============================================================================
local nmap = function(lhs, rhs, desc)
	vim.keymap.set("n", lhs, rhs, { desc = desc })
end
local nmap_leader = function(suffix, rhs, desc)
	vim.keymap.set("n", "<Leader>" .. suffix, rhs, { desc = desc })
end

-- mini.basics adds functionality to ctrl-c I like more in esc
vim.keymap.set({ "i", "n", "x" }, "<Esc>", "<C-c>", { desc = "Escape and Clear", silent = true })

-- general
nmap("gb", "<C-o>", "Go back")
nmap_leader("pu", "<Cmd> lua vim.pack.update()<CR>", "Update")

-- explore
nmap_leader("e", "<Cmd>lua MiniFiles.open()<CR>", "Directory")

-- git
nmap_leader("gb", function()
	require("mini.git").show_at_cursor()
end, "Blame current line")

-- picker
local open_picker_at_root = function(picker_name)
	local picker = MiniPick.builtin[picker_name]
	local root = vim.fs.root(0, { ".git" }) or vim.fn.getcwd()
	return picker(nil, { source = { cwd = root } })
end

nmap_leader(" ", function()
	open_picker_at_root("files")
end, "Git Files")
nmap_leader("/", function()
	open_picker_at_root("grep_live")
end, "Grep live")

nmap_leader("fb", "<Cmd>Pick buffers<CR>", "Buffers")
nmap_leader("fc", "<Cmd>Pick git_commits<CR>", "Commits (all)")
nmap_leader("fh", "<Cmd>Pick help<CR>", "Help tags")
nmap_leader("fk", "<Cmd>Pick keymaps<CR>", "Keymaps")
nmap_leader("fm", "<Cmd>Pick git_hunks<CR>", "Modified hunks (all)")
nmap_leader("fM", '<Cmd>Pick git_hunks path="%"<CR>', "Modified hunks (buf)")
nmap_leader("uc", "<Cmd>Pick colorschemes<CR><Tab>", "Colorschemes")

-- lsp
nmap_leader("m", "<Cmd>Mason<CR>", "Mason")
nmap_leader("la", "<Cmd>lua vim.lsp.buf.code_action()<CR>", "Actions")
nmap_leader("ld", "<Cmd>lua vim.diagnostic.open_float()<CR>", "Diagnostic popup")
nmap_leader("lf", '<Cmd>lua require("conform").format()<CR>', "Format")
nmap_leader("lF", toggle_autoformat_on_save, "Toggle Auto-Format on save")
nmap_leader("li", "<Cmd>lua vim.lsp.buf.implementation()<CR>", "Implementation")
nmap_leader("lh", "<Cmd>lua vim.lsp.buf.hover()<CR>", "Hover")
nmap_leader("ll", "<Cmd>lua vim.lsp.codelens.run()<CR>", "Lens")
nmap_leader("lr", "<Cmd>lua vim.lsp.buf.rename()<CR>", "Rename")
nmap_leader("lR", "<Cmd>lua vim.lsp.buf.references()<CR>", "References")
nmap_leader("ls", "<Cmd>lua vim.lsp.buf.definition()<CR>", "Source definition")
nmap_leader("lt", "<Cmd>lua vim.lsp.buf.type_definition()<CR>", "Type definition")

-- ============================================================================
-- Key clues
-- ============================================================================
later(function()
	local miniclue = require("mini.clue")
	miniclue.setup({
		triggers = {
			-- Leader triggers
			{ mode = { "n", "x" }, keys = "<Leader>" },

			-- `[` and `]` keys
			{ mode = "n", keys = "[" },
			{ mode = "n", keys = "]" },

			-- Built-in completion
			{ mode = "i", keys = "<C-x>" },

			-- `g` key
			{ mode = { "n", "x" }, keys = "g" },

			-- Marks
			{ mode = { "n", "x" }, keys = "'" },
			{ mode = { "n", "x" }, keys = "`" },

			-- Registers
			{ mode = { "n", "x" }, keys = '"' },
			{ mode = { "i", "c" }, keys = "<C-r>" },

			-- Window commands
			{ mode = "n", keys = "<C-w>" },

			-- `z` key
			{ mode = { "n", "x" }, keys = "z" },
		},

		clues = {
			-- Enhance this by adding descriptions for <Leader> mapping groups
			{
				{ mode = "n", keys = "<Leader>e", desc = "+Explore/Edit" },
				{ mode = "n", keys = "<Leader>f", desc = "+Find" },
				{ mode = "n", keys = "<Leader>g", desc = "+Git" },
				{ mode = "n", keys = "<Leader>l", desc = "+Language" },
				{ mode = "n", keys = "<Leader>p", desc = "+Plugins" },
				{ mode = "n", keys = "<Leader>u", desc = "+UI" },
			},

			miniclue.gen_clues.square_brackets(),
			miniclue.gen_clues.builtin_completion(),
			miniclue.gen_clues.g(),
			miniclue.gen_clues.marks(),
			miniclue.gen_clues.registers(),
			miniclue.gen_clues.windows(),
			miniclue.gen_clues.z(),
		},
	})
end)
