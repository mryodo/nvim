-- ┌───────────────────────────────────────┐
-- │ Snippets, completion, snacks, trouble │
-- └───────────────────────────────────────┘
--
-- 'blink.cmp' owns the completion menu and 'mini.snippets' owns the snippet
-- bodies. The `<Tab>`/`<CR>` multistep mappings from 'mini.keymap'
-- ('plugin/30_mini.lua') only apply to the built-in popup menu, which
-- 'blink.cmp' replaces.

local add = vim.pack.add
local now, later = Config.now, Config.later

-- Snippets ===================================================================
now(function()
	add({ "https://github.com/rafamadriz/friendly-snippets" })

	local snippets = require("mini.snippets")
	local gen_loader = snippets.gen_loader
	local config_dir = vim.fn.stdpath("config")

	snippets.setup({
		-- Loaders run in order and prefixes are unique: a later snippet with the
		-- same prefix *replaces* an earlier one, and a prefix with no `body`
		-- deletes it. 'after/snippets/' is searched last (it sits at the end of
		-- 'runtimepath'), which is what lets 'after/snippets/latex.json' override
		-- 'friendly-snippets' instead of duplicating all 111 of its entries.
		snippets = {
			gen_loader.from_lang({
				lang_patterns = {
					-- 'friendly-snippets' files LaTeX under 'latex', but the
					-- filetype is 'tex', so the default patterns miss it.
					tex = { "global.json", "latex.json", "latex/**/*.json", "tex.json" },
					plaintex = { "global.json", "latex.json", "latex/**/*.json", "tex.json" },
					bib = { "latex.json", "bib.json" },
				},
			}),
			-- Personal snippets for every filetype, loaded last so they win
			gen_loader.from_file(config_dir .. "/snippets/global.json"),
		},

		-- `expand` is deliberately empty: <Tab> expands, through the
		-- `minisnippets_expand` step of the 'mini.keymap' multistep mapping in
		-- 'plugin/30_mini.lua'. The jump keys only live for a session.
		mappings = {
			expand = "",
			jump_next = "<C-l>",
			jump_prev = "<C-j>",
			stop = "<C-c>",
		},

		-- `$TM_SELECTED_TEXT` resolves to the |quote_quote| register by default,
		-- so expanding a snippet that mentions it any time after a yank or a
		-- delete silently pastes that unrelated text into the body. Nothing
		-- here wants that, so the variable is forced to the empty string.
		-- Everything else stays `MiniSnippets.default_insert()`; 'blink.cmp'
		-- goes through this exact function too (see its `mini_snippets` preset),
		-- so accepting a snippet from the completion menu is covered as well.
		expand = {
			insert = function(snippet, opts)
				opts = opts or {}
				opts.lookup = vim.tbl_extend("keep", opts.lookup or {}, { TM_SELECTED_TEXT = "" })
				return MiniSnippets.default_insert(snippet, opts)
			end,

			-- Exact prefixes only. `MiniSnippets.default_match()` falls back to a
			-- fuzzy pass whose `'%S*'` pattern matches the empty string, so at the
			-- start of a line or straight after a space *every* snippet counts as
			-- a match -- which would make <Tab> open the snippet picker instead of
			-- indenting. Dropping the fuzzy pass (`pattern_fuzzy = ''` returns no
			-- matches) leaves <Tab> expanding only what has actually been typed;
			-- fuzzy discovery still happens in the 'blink.cmp' menu, which asks
			-- for snippets with `match = false` and so never reaches this.
			match = function(snippets)
				return MiniSnippets.default_match(snippets, { pattern_fuzzy = "" })
			end,
		},
	})

	-- Clear tabstop decorations on <Esc>. A session normally outlives Insert
	-- mode, which leaves the inline "•"/"∎" dots and the tabstop underlines
	-- sitting in the buffer until it is stopped explicitly with <C-c>. Arm a
	-- one-shot autocommand on every session start that stops every (possibly
	-- nested) session the first time Normal mode is entered.
	local stop_all_sessions = function()
		while MiniSnippets.session.get() do
			MiniSnippets.session.stop()
		end
	end
	local arm_stop_on_normal = function()
		vim.api.nvim_create_autocmd("ModeChanged", {
			group = vim.api.nvim_create_augroup("custom-config", { clear = false }),
			pattern = "*:n",
			once = true,
			callback = stop_all_sessions,
			desc = "Stop snippet session on Normal mode",
		})
	end
	Config.new_autocmd("User", "MiniSnippetsSessionStart", arm_stop_on_normal, "Arm snippet session stop")
end)

-- Completion =================================================================
-- `later()`: ~20ms off startup; it is ready long before the first keystroke
later(function()
	-- 'blink.cmp' ships its fuzzy matcher as a Rust library, expected at
	-- `$repo/lib/libblink_cmp_fuzzy.<ext>.<short-commit>`. Outside of lazy.nvim's
	-- `build` hook nothing produces it, so rebuild on install/update the same way
	-- 'plugin/40_lsp.lua' hooks `:TSUpdate`.
	local build_blink = function()
		require("blink.cmp").build():pwait()
	end
	Config.on_packchanged("blink.cmp", { "install", "update" }, build_blink, "Build blink.cmp matcher")

	add({
		"https://github.com/saghen/blink.lib",
		"https://github.com/saghen/blink.cmp",
		"https://github.com/mikavilpas/blink-ripgrep.nvim",
	})

	local LATEX_FILETYPES = { tex = true, plaintex = true, bib = true }

	--- True when the keyword being completed is preceded by `@`, i.e. the user
	--- is part-way through typing something like `@a`.
	--- @param ctx blink.cmp.Context
	local function after_at_sign(ctx)
		return ctx.line:sub(1, ctx.bounds.start_col - 1):sub(-1) == "@"
	end

	--- Text before the cursor if it ends inside a still-open LaTeX argument
	--- (`\begin{ali`, `\cite{a,`), else nil. `[^}]*$` skips arguments already
	--- closed on the same line.
	local function open_latex_arg()
		if not LATEX_FILETYPES[vim.bo.filetype] then
			return nil
		end
		local col = vim.api.nvim_win_get_cursor(0)[2]
		local before = vim.api.nvim_get_current_line():sub(1, col)
		return before:match("\\%a+%*?{[^}]*$") and before or nil
	end

	-- Kind glyphs come from 'mini.icons' (`Config.kind_icons`, 'plugin/30_mini.lua')

	--- Kind column: one space of padding either side, and `path` items get the
	--- devicon for the file they point at instead of a generic file glyph.
	--- @param ctx blink.cmp.DrawItemContext
	local function kind_icon_text(ctx)
		local icon = ctx.kind_icon
		if ctx.source_name == "Path" then
			icon = require("nvim-web-devicons").get_icon(ctx.label) or icon
		end
		return " " .. icon .. " "
	end

	-- Command -> glyph, scraped from the tables 'vimtex' uses for math conceal
	-- (`s:cmd_symbols` and the `texCmdGreek` matches). They are script-local,
	-- so the file is read rather than called. Built on first use.
	local latex_glyphs

	--- Glyph column: the rendered symbol of the first `\command` an item would
	--- insert (snippet body, else insert text), e.g. `@a` -> `α`. LaTeX only.
	--- @param ctx blink.cmp.DrawItemContext
	local function latex_glyph_text(ctx)
		if not LATEX_FILETYPES[vim.bo.filetype] then
			return ""
		end
		if latex_glyphs == nil then
			latex_glyphs = {}
			local file = vim.api.nvim_get_runtime_file("autoload/vimtex/syntax/core.vim", false)[1]
			for line in file and io.lines(file) or function() end do
				local cmd, glyph = line:match("^%s*\\ %['(%a%a+)', '([^']+)'%]")
				if not cmd then
					cmd, glyph = line:match([[\\(%a%a+)\>".-cchar=(%S+)]])
				end
				if cmd and not latex_glyphs[cmd] then
					latex_glyphs[cmd] = glyph
				end
			end
		end
		local data = ctx.item.data
		local snip = type(data) == "table" and data.snip or nil
		local text = snip and snip.body or ctx.item.insertText or ctx.label
		if type(text) == "table" then
			text = table.concat(text, "\n")
		end
		local glyph = latex_glyphs[text:match("\\(%a+)") or ""]
		return glyph and (glyph .. " ") or ""
	end

	require("blink.cmp").setup({
		-- <CR> accepts; <Tab> is left to the 'mini.keymap' multistep mapping.
		-- With the menu closed <C-j> falls back to the 'mini.snippets' jump.
		keymap = {
			preset = "enter",
			["<Tab>"] = false,
			["<C-k>"] = { "select_prev", "fallback" },
			["<C-j>"] = { "select_next", "fallback" },
		},

		snippets = {
			preset = "mini_snippets",
			-- Default is -3, which penalises every snippet item. Snippets are
			-- boosted instead, via the `snippets` provider below.
			score_offset = 0,
		},

		completion = {
			-- Cap the list: the menu shows ~10 rows, so ranking 500 buffer words
			-- on every keystroke is wasted work.
			list = { max_items = 100 },
			-- Opens after a pause on an item; <C-space> toggles it as well.
			documentation = {
				auto_show = true,
				auto_show_delay_ms = 400,
				-- Always right of the menu, so the rule on its left edge
				-- ('plugin/90_theme_compat.lua') sits between the two
				window = {
					border = Config.float_border_after,
					direction_priority = { menu_north = { "e" }, menu_south = { "e" } },
				},
			},
			menu = {
				-- Don't build and paint the menu on every keystroke of a burst,
				-- but short enough that it still feels instant on a pause.
				auto_show_delay_ms = 100,
				min_width = 35,
				draw = {
					components = {
						kind_icon = { text = kind_icon_text },
						latex_glyph = { text = latex_glyph_text, highlight = "Special" },
					},
					columns = {
						{ "kind_icon" },
						{ "label", "label_description", gap = 1 },
						{ "latex_glyph" },
					},
				},
			},
		},

		-- Command-line completion, which replaces 'wildmenu' (turned off in
		-- 'plugin/10_options.lua'). <Up>/<Down> and <C-k>/<C-j> move through the
		-- list and insert as they go (cmdline mode defaults to `auto_insert`);
		-- <Tab> is left to the shell-like default.
		cmdline = {
			completion = {
				list = { selection = { preselect = false } },
				menu = { auto_show = true },
			},
			keymap = {
				["<Tab>"] = false,
				["<Up>"] = { "select_prev", "fallback" },
				["<Down>"] = { "select_next", "fallback" },
				["<C-k>"] = { "select_prev", "fallback" },
				["<C-j>"] = { "select_next", "fallback" },
			},
		},

		sources = {
			default = { "lsp", "snippets", "path", "buffer" },
			per_filetype = {
				lua = { "lazydev", "lsp", "snippets", "path", "buffer" },

				-- LaTeX: 'vimtex' completes \cite{}, \ref{}, \begin{}, package
				-- and class names from the actual project, which no other source
				-- here can do. Snippets carry the math/environment shorthands.
				tex = { "vimtex", "snippets", "lsp", "buffer", "path" },
				plaintex = { "vimtex", "snippets", "lsp", "buffer", "path" },
				bib = { "vimtex", "buffer", "path" },

				-- Julia: 'jetls' also serves the `\alpha`-style unicode
				-- completions, so the LSP has to stay ahead of `buffer`.
				julia = { "lsp", "snippets", "path", "buffer" },

				-- Prose: whole-project word search is worth the `rg` call here
				markdown = { "lsp", "snippets", "path", "buffer", "ripgrep" },
			},
			providers = {
				lsp = { fallbacks = {} },

				-- Snippets first. Lower this to ~25 if it starts burying exact
				-- LSP matches.
				snippets = {
					score_offset = 100,
					opts = { use_items_cache = true },

					-- `@` is not a completion keyword character, so typing `@a`
					-- makes blink search for just `a`. Allow the empty keyword
					-- right after an `@` so that `@` on its own lists every
					-- `@`-prefixed snippet.
					min_keyword_length = function(ctx)
						return after_at_sign(ctx) and 0 or 1
					end,

					-- ...and for the same reason `@a` would otherwise be scored
					-- as a loose match for `a` and sort below `algo`, `ali` and
					-- friends. Boost the `@` snippets whenever the cursor is
					-- actually sitting after an `@`.
					transform_items = function(ctx, items)
						if not after_at_sign(ctx) then
							return items
						end
						for _, item in ipairs(items) do
							if item.label:sub(1, 1) == "@" then
								item.score_offset = (item.score_offset or 0) + 100
							end
						end
						return items
					end,
					-- ...except inside a LaTeX argument. Halfway through
					-- `\begin{ali` or `\ref{sec` the useful answers are the
					-- project's environments and labels, and an exact-prefix
					-- snippet match would otherwise outscore all of them.
					enabled = function()
						return open_latex_arg() == nil
					end,
				},

				lazydev = {
					name = "LazyDev",
					module = "lazydev.integrations.blink",
					score_offset = 100,
				},

				-- Wraps whatever 'omnifunc' the filetype installs, which for
				-- 'tex' and 'bib' buffers is `vimtex#complete#omnifunc`.
				-- Ranked above snippets on purpose: this source only returns
				-- anything inside a real LaTeX context (`\cite{`, `\begin{`,
				-- `\usepackage{`, ...), and there a project label or bib key
				-- beats a fuzzy snippet match every time.
				vimtex = {
					name = "LaTeX",
					module = "blink.cmp.sources.complete_func",
					score_offset = 120,
					opts = {
						complete_func = function()
							-- Skip the LSP's Lua-function omnifunc (it can win the
							-- race on `:restart`): it would duplicate `lsp` results.
							local omnifunc = vim.bo.omnifunc
							return type(omnifunc) == "string" and omnifunc ~= "" and omnifunc or nil
						end,
					},
				},

				-- Weakest source: only worth showing for longer words, and only
				-- from buffers that are actually on screen.
				buffer = {
					score_offset = -10,
					min_keyword_length = 3,
					max_items = 10,
					opts = {
						get_bufnrs = function()
							local bufs = {}
							for _, win in ipairs(vim.api.nvim_list_wins()) do
								local buf = vim.api.nvim_win_get_buf(win)
								if vim.bo[buf].buftype == "" then
									bufs[buf] = true
								end
							end
							return vim.tbl_keys(bufs)
						end,
					},
				},

				-- Spawns `rg` across the project, so keep it off the default list
				-- and only let it run once there is a real word to search for.
				ripgrep = {
					module = "blink-ripgrep",
					name = "Ripgrep",
					async = true,
					score_offset = -15,
					min_keyword_length = 4,
					---@module "blink-ripgrep"
					---@type blink-ripgrep.Options
					opts = { future_features = { use_blink_nightly = true } }, -- blink.cmp is on main: new highlight_with_treesitter signature
				},
			},
		},

		-- Parameters of the call under the cursor, current one highlighted
		signature = { enabled = true },

		appearance = {
			kind_icons = Config.kind_icons,
			nerd_font_variant = "mono",
		},
	})

	-- Open the menu as soon as the cursor lands inside a LaTeX argument, so
	-- `\cite{` lists the bibliography, `\ref{` the labels and `\begin{` the
	-- environments without having to type a first letter. `{` and `,` are not
	-- keyword characters, so `show_on_keyword` never fires for them.
	--
	-- The obvious route -- giving the `vimtex` provider `{` and `,` as trigger
	-- characters -- does not survive 'nvim-autopairs': typing `{` makes it feed a
	-- closing `}` as well, so the last |InsertCharPre| 'blink.cmp' sees before
	-- |TextChangedI| is `}`, not `{`, and it hides the menu instead. Reading the
	-- line back is independent of who inserted what.
	local function show_in_latex_argument()
		local before = open_latex_arg()
		local last = before and before:sub(-1)
		if last ~= "{" and last ~= "," then
			return
		end
		-- After 'blink.cmp' has finished handling the same |TextChangedI|, which
		-- would otherwise hide the menu right after this opened it.
		vim.schedule(function()
			require("blink.cmp").show()
		end)
	end
	Config.new_autocmd("TextChangedI", "*", show_in_latex_argument, "Complete inside LaTeX arguments")

	add({ "https://github.com/smjonas/inc-rename.nvim" })
	require("inc_rename").setup()

	add({ "https://github.com/folke/lazydev.nvim" })
	require("lazydev.config").lua_root = false
	require("lazydev").setup({
		-- Until lazy.nvim is present it won't find those in vim.pack unless provide a full path
		library = {
			-- Load luvit types when the `vim.uv` word is found
			{ path = "${3rd}/luv/library", words = { "vim%.uv" } },
			{ path = "inc-rename.nvim", words = { "inc_rename" } },
			{ path = "snacks.nvim", words = { "Snacks" } },
			{ path = "conform.nvim", words = { "conform%.setupOpts" } },
		},
	})
end)

-- Snacks: big files, status column, inline images ==========================
later(function()
	add({ "https://github.com/nickkadutskyi/snacks.nvim" })
	-- snacks only knows kitty/ghostty/wezterm, so in Rex it disables images.
	-- Rex renders through libghostty: claim ghostty.
	if Config.in_rex then
		vim.env.SNACKS_GHOSTTY = "1"
	end
	-- :Math previews the equation under the cursor
	vim.api.nvim_create_user_command("Math", function()
		Snacks.image.doc.hover()
	end, { desc = "Render math under cursor" })
	require("snacks").setup({
		bigfile = { enabled = true },
		-- Moves git status to the right side of the row numbers like in IntelliJ
		statuscolumn = {
			-- Lua per visible line per redraw; in Rex the plain columns are cheaper
			enabled = not Config.in_rex,
			folds = {
				open = true, -- show open fold icons
				git_hl = true, -- use Git Signs hl for fold icons
			},
		},

		image = {
			enabled = true,
			doc = {
				enabled = true,
				inline = true,
				-- In Markdown a rendered equation is strictly better than its
				-- source, so hide the source. In LaTeX the source *is* what you
				-- are editing, so keep it and put the image underneath.
				conceal = function(lang, type)
					return type == "math" and lang ~= "latex"
				end,
			},
			-- Renders `$...$`, `\[...\]` and math environments as images in both
			-- LaTeX and Markdown buffers. Needs a terminal speaking the Kitty
			-- graphics protocol (Ghostty does) plus `latex`, `dvipng` and
			-- `magick`, all of which are installed. Only the visible region is
			-- rendered and results are cached under `stdpath("cache")`, but the
			-- first render of an equation runs pdflatex and costs a few hundred
			-- ms. `Snacks.image.doc.hover()` previews just the one at the cursor.
			math = { enabled = true },
			formats = {
				"png",
				"jpg",
				"jpeg",
				"gif",
				"bmp",
				"webp",
				"tiff",
				"heic",
				"avif",
				"mp4",
				"mov",
				"avi",
				"mkv",
				"webm",
				"pdf",
				"svg",
			},
		},
	})
	-- snacks waits for the next BufReadPre to start `image`, which `later()`
	-- misses for the file nvim opened with (and nofile buffers never fire).
	-- Start it now and attach buffers whose FileType already fired; tex/typst
	-- opt out via `snacks_image_attached`, which attach() respects.
	Snacks.image.setup()
	for _, buf in ipairs(vim.api.nvim_list_bufs()) do
		local lang = vim.treesitter.language.get_lang(vim.bo[buf].filetype)
		if vim.api.nvim_buf_is_loaded(buf) and lang and vim.tbl_contains(Snacks.image.langs(), lang) then
			Snacks.image.doc.attach(buf)
		end
	end
end)

later(function()
	add({ "https://github.com/folke/trouble.nvim" })
	local trouble = require("trouble")
	-- Full-width strip along the bottom, like an IDE "Problems" panel
	local bottom = {
		type = "float",
		relative = "editor",
		position = { 0.95, 0 },
		size = { width = 1, height = 15 },
		border = { "‾", "‾", "‾", "", "", "", "", "" },
	}
	local opts = {
		auto_close = true,
		win = {
			wo = {
				winhighlight = "Normal:TroubleNormal,NormalNC:TroubleNormalNC,EndOfBuffer:TroubleNormal",
			},
		},
		modes = {
			document_diagnostics = {
				title = "{hl:TroubleTitle}Problems{hl} "
					.. "{hl:TroubleTabSelected} File{hl}"
					.. "{hl:TroubleTabSelectedCount}{count}{hl} "
					.. "Project Errors",
				mode = "diagnostics",
				filter = { buf = 0 },
				focus = true,
				win = bottom,
			},
			workspace_diagnostics = {
				title = "{hl:TroubleTitle}Problems{hl} "
					.. " File "
					.. "{hl:TroubleTabSelected} Project Errors{hl}"
					.. "{hl:TroubleTabSelectedCount}{count}{hl}",
				mode = "diagnostics",
				filter = {},
				focus = true,
				win = bottom,
			},
			symbols = {
				multiline = true,
				title = "{hl:TroubleTitle}Structure{hl} {count}",
				desc = "Structure",
				focus = true,
				win = { size = 50, position = "right" },
				filter = {
					-- remove Package since luals uses it for control flow structures
					["not"] = { ft = "lua", kind = "Package" },
					any = {
						-- PHP: only show class name, constructor, properties and methods
						{ ft = "php", kind = { "Class", "Constructor", "Property", "Method", "Field" } },
						-- non-PHP: fall back to default list
						{
							["not"] = { ft = "php" },
							kind = {
								"Class",
								"Constructor",
								"Enum",
								"Field",
								"Function",
								"Interface",
								"Method",
								"Module",
								"Namespace",
								"Package",
								"Property",
								"Struct",
								"Trait",
								"String",
								"Number",
								"Null",
								"Object",
								"Array",
							},
						},
					},
				},
			},
		},
	}
	opts.icons = { kinds = vim.tbl_map(function(icon) return icon .. " " end, Config.kind_icons) }
	trouble.setup(opts)

	vim.keymap.set("n", "]p", function()
		trouble.next("document_diagnostics")
	end, { desc = "Problems: next [p]roblem" })
	vim.keymap.set("n", "[p", function()
		trouble.prev("document_diagnostics")
	end, { desc = "Problems: previous [p]roblem" })
	local nmap = function(lhs, mode, desc)
		vim.keymap.set("n", lhs, function()
			trouble.toggle(mode)
		end, { desc = desc })
	end

	nmap("<localleader>tp", "document_diagnostics", "Problems: [t]oggle [p]roblem tool window")
	nmap("<leader>tp", "workspace_diagnostics", "Problems: [t]oggle [p]roblem tool window")
	vim.keymap.set("n", "<leader>ts", function()
		-- LaTeX: VimTeX TOC spans all `\input` files ('lua/trouble/sources/vimtex_toc.lua')
		if vim.bo.filetype == "tex" then
			trouble.toggle({ mode = "tex_symbols", focus = true, title = opts.modes.symbols.title, win = opts.modes.symbols.win })
		else
			trouble.toggle("symbols")
		end
	end, { desc = "Problems: [t]oggle [s]ymbols tool window" })
	nmap("<leader>tb", "todo", "Problems: [t]oggle [b]ugs tool window")
	nmap("<leader>tq", "qflist", "Problems: [t]oggle [q]uickfix window")
end)
