-- ┌────────────────────────────────┐
-- │ Tree-sitter, LSP and formatting │
-- └────────────────────────────────┘
--
-- Language tooling only. Colorschemes live in 'plugin/93_ui.lua'.
-- Per-server settings can also go in 'after/lsp/<name>.lua' (see `:h vim.lsp.config()`).

local add = vim.pack.add
local now_if_args, later = Config.now_if_args, Config.later

-- Tree-sitter ================================================================
now_if_args(function()
	-- Define hook to update tree-sitter parsers after plugin is updated
	local ts_update = function()
		vim.cmd("TSUpdate")
	end
	Config.on_packchanged("nvim-treesitter", { "update" }, ts_update, ":TSUpdate")

	add({ "https://github.com/nvim-treesitter/nvim-treesitter" })

	local languages = {
		"lua",
		"vimdoc",
		"markdown",
		"latex",
		"julia",
		"markdown_inline",
		"typescript",
		"tsx",
		"astro",
		"json",
		"toml",
		"yaml",
		"jjdescription", -- `jj describe` / `jj commit` message buffer
	}
	local isnt_installed = function(lang)
		return #vim.api.nvim_get_runtime_file("parser/" .. lang .. ".*", false) == 0
	end
	local to_install = vim.tbl_filter(isnt_installed, languages)
	if #to_install > 0 then
		require("nvim-treesitter").install(to_install)
	end

	-- Enable tree-sitter after opening a file for a target language
	local filetypes = {}
	for _, lang in ipairs(languages) do
		for _, ft in ipairs(vim.treesitter.language.get_filetypes(lang)) do
			table.insert(filetypes, ft)
		end
	end
	-- 'tex' is deliberately excluded: VimTeX's own syntax engine drives
	-- highlighting there, which is what makes `vimtex#syntax#in_mathzone()` and
	-- the `` ` `` math imaps work -- neither survives a tree-sitter highlighter. The tree-sitter *parser* is still
	-- created on demand (by `snacks.image`, folds, `mini.ai`, ...), so only
	-- highlighting is given up. See `:h vimtex-faq-treesitter`.
	local vimtex_owned = { tex = true, plaintex = true }
	local ts_start = function(ev)
		if vimtex_owned[vim.bo[ev.buf].filetype] then
			return
		end
		vim.treesitter.start(ev.buf)
	end
	Config.new_autocmd("FileType", filetypes, ts_start, "Start tree-sitter")

	-- Register out-of-tree parsers so that `:TSUpdate` knows how to build them
	local register_extra_parsers = function()
		local parsers = require("nvim-treesitter.parsers")
		parsers.asciidoc = {
			install_info = {
				branch = "master",
				location = "tree-sitter-asciidoc",
				queries = "queries/asciidoc/",
				requires = { "asciidoc_inline" },
				url = "https://github.com/cathaysia/tree-sitter-asciidoc",
			},
		}
		parsers.asciidoc_inline = {
			install_info = {
				branch = "master",
				location = "tree-sitter-asciidoc_inline",
				queries = "queries/asciidoc_inline",
				url = "https://github.com/cathaysia/tree-sitter-asciidoc",
			},
		}
	end
	Config.new_autocmd("User", "TSUpdate", register_extra_parsers, "Register extra parsers")
end)

-- Language servers ===========================================================
now_if_args(function()
	-- Mason first: some servers (e.g. 'mdx_analyzer') only live in its bin dir,
	-- which must be on PATH before `vim.lsp.enable` checks their `cmd`.
	add({ "https://github.com/neovim/nvim-lspconfig", "https://github.com/mason-org/mason.nvim" })
	require("mason").setup()

	-- LaTeX/BibTeX formatter and linter (base config ships with 'nvim-lspconfig')
	vim.lsp.config("badness", {
		init_options = { lineWidth = 1000, indentWidth = 2, wrap = "sentence" },
	})

	-- Julia. `jetls` reports references through a client-side command.
	vim.lsp.config("jetls", {
		commands = {
			["editor.action.showReferences"] = function(command, ctx)
				local client = assert(vim.lsp.get_client_by_id(ctx.client_id))
				local file_uri, position, references = unpack(command.arguments)
				local items = vim.lsp.util.locations_to_items(references, client.offset_encoding)
				vim.fn.setqflist({}, " ", { title = command.title, items = items })
				vim.lsp.util.show_document({
					uri = file_uri,
					range = { start = position, ["end"] = position },
				}, client.offset_encoding)
				vim.cmd("botright copen")
			end,
		},
	})

	vim.lsp.enable({
		"astro",
		"badness",
		"jetls",
		"lua_ls", -- configured in 'after/lsp/lua_ls.lua'
		"marksman",
		"mdx_analyzer",
		"sourcekit",
		"taplo",
		"tinymist",
		"tsc", -- TypeScript 7 native `tsc --lsp`; its lspconfig defaults enable inlay hints
		"yamlls",
	})

	-- Inlay hints (inferred types, parameter names) on by default where they
	-- carry the most information; `\H` toggles them per buffer.
	local hint_fts = { julia = true, typescript = true, typescriptreact = true, javascript = true }
	Config.new_autocmd("LspAttach", nil, function(ev)
		if hint_fts[vim.bo[ev.buf].filetype] then
			vim.lsp.inlay_hint.enable(true, { bufnr = ev.buf })
		end
	end, "Enable inlay hints for typed languages")

	-- Renaming an opening tag renames its closing tag too, for servers that
	-- offer it ('astro', 'html'). 'nvim-ts-autotag' still does the auto-closing.
	vim.lsp.linked_editing_range.enable(true)

	-- Off by default (configured in 'after/lsp/harper_ls.lua'): spell/grammar
	-- checking on every keystroke is noisy enough to want opt-in rather than
	-- opt-out. `:HarperToggle` starts it on demand; disabling also stops
	-- running clients, enabling also attaches to already-open buffers.
	vim.api.nvim_create_user_command("HarperToggle", function()
		local on = not vim.lsp.is_enabled("harper_ls")
		vim.lsp.enable("harper_ls", on)
		vim.notify("harper-ls " .. (on and "enabled" or "disabled"))
	end, { desc = "Toggle harper-ls spell/grammar checking" })
end)

-- Inlay hints and lenses ======================================================
later(function()
	-- Faint parameter/type hints inline. On for Julia/TS (see `LspAttach`
	-- above), off elsewhere; `\H` toggles for the current buffer.
	vim.keymap.set("n", "\\H", function()
		local buf = { bufnr = 0 }
		vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled(buf), buf)
	end, { desc = "Toggle inlay hints (buffer)" })

	-- Reference counts and similar lenses above definitions, for servers
	-- that offer them; `<Leader>ll` runs the one under the cursor.
	-- Off by default; `\L` toggles.
	vim.keymap.set("n", "\\L", function()
		vim.lsp.codelens.enable(not vim.lsp.codelens.is_enabled())
	end, { desc = "Toggle code lenses" })
end)

-- Formatting =================================================================
later(function()
	add({ "https://github.com/stevearc/conform.nvim" })
	-- The prettierd daemon skips Node's cold start on every save
	local prettier = { "prettierd", "prettier", stop_after_first = true }
	require("conform").setup({
		default_format_opts = {
			-- Allow formatting from LSP server if no dedicated formatter is available
			lsp_format = "fallback",
		},
		format_on_save = function(bufnr)
			-- Disable with `:FormatDisable` / `:FormatDisable!`
			if vim.g.disable_autoformat or vim.b[bufnr].disable_autoformat then
				return
			end
			-- 'runic' (Julia) has a slow cold start
			return { timeout_ms = vim.bo[bufnr].filetype == "julia" and 10000 or 3000 }
		end,
		-- Map of filetype to formatters. Filetypes absent here fall back to the
		-- attached language server (see `default_format_opts`), which is how
		-- `tex` is formatted.
		formatters_by_ft = {
			astro = prettier,
			css = prettier,
			html = prettier,
			javascript = prettier,
			julia = { "runic" },
			lua = { "stylua" },
			markdown = prettier,
			mdx = prettier,
			toml = { "taplo" },
			typescript = prettier,
			typescriptreact = prettier,
			yaml = prettier,
		},
	})

	vim.api.nvim_create_user_command("FormatDisable", function(args)
		-- `:FormatDisable!` disables formatting just for the current buffer
		if args.bang then
			vim.b.disable_autoformat = true
		else
			vim.g.disable_autoformat = true
		end
	end, { desc = "Disable autoformat-on-save", bang = true })

	vim.api.nvim_create_user_command("FormatEnable", function()
		vim.b.disable_autoformat = false
		vim.g.disable_autoformat = false
	end, { desc = "Re-enable autoformat-on-save" })
end)
