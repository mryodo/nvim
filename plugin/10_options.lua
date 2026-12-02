-- ┌──────────────────────────┐
-- │ Built-in Neovim behavior │
-- └──────────────────────────┘
--
-- Single source of truth for global options. Anything that is not
-- plugin-specific belongs here, not scattered across `plugin/9*.lua`.
--
-- Here `vim.o.xxx = value` sets default value of option `xxx` to `value`.
-- See `:h 'xxx'` (replace `xxx` with actual option name).
--
-- Option values can be customized on per buffer or window basis.
-- See 'after/ftplugin/' for common example.
--
-- NOTE: 'mini.basics' (set up in 'plugin/30_mini.lua') only assigns options
-- that were *not* already set here, so everything below always wins. The one
-- exception is 'fillchars', which 'mini.basics' appends window-border pieces
-- to; it is therefore set in 'plugin/30_mini.lua' right after the setup call.

-- Core ui2 owns the command line and messages. Enabled first so every later
-- startup message goes through it ('cmdheight' is 0). Timeout: 'messagesopt'.
require("vim._core.ui2").enable({ msg = { targets = { bufwrite = "msg", undo = "msg" } } })

-- stylua: ignore start
-- The next part (until `-- stylua: ignore end`) is aligned manually for easier
-- reading. Consider preserving this or remove `-- stylua` lines to autoformat.

-- General ====================================================================
vim.g.mapleader      = ' ' -- Use `<Space>` as <Leader> key
vim.g.maplocalleader = "," -- Use `,` as <LocalLeader> key

vim.o.mouse          = 'a'                              -- Enable mouse
vim.o.mousescroll    = 'ver:25,hor:6'                   -- Customize mouse scroll
vim.o.switchbuf      = 'usetab'                         -- Use already opened buffers when switching
vim.o.undofile       = true                             -- Enable persistent undo
vim.o.confirm        = true                             -- `:q` on unsaved changes asks to save instead of failing (E37)
vim.o.jumpoptions    = 'clean,view'                     -- Jumps and buffer switches restore the scroll position
vim.o.shada          = "'100,<50,s10,:1000,/100,@100,h" -- Limit ShaDa file (for startup)

-- Key timings. 'test-nvim' runs `timeoutlen = 0` so a mapping never waits, but
-- that is not viable here: 25 mappings in this config are *complete* mappings
-- that are also the prefix of a longer one, and with a zero timeout the short
-- one always wins. `grr`/`gcc`/`gxx`/`gss` ('mini.operators' line-wise forms),
-- every `s`-prefixed 'mini.surround' mapping and `in`/`an` ('mini.ai' next/last
-- textobjects) would all become untypeable. 300ms keeps them reachable while
-- cutting the default one-second stall to a third; 'which-key' pops up on the
-- same timer, so leader hints appear noticeably faster too.
vim.o.timeoutlen     = 300
vim.o.ttimeoutlen    = 10                       -- Don't linger after <Esc> in a terminal escape sequence
vim.o.updatetime     = 400                      -- CursorHold delay (diagnostic float, navic, swap writes); lower = more floats/redraws

-- Providers and built-in plugins =============================================
-- Neovim probes for every language provider at startup. Only the Python one is
-- wanted (Jupyter/REPL tooling), and naming its interpreter outright saves the
-- $PATH search. Re-enable any of the others by deleting its line.
vim.g.python3_host_prog     = '/usr/local/bin/python3'
vim.g.loaded_perl_provider  = 0
vim.g.loaded_ruby_provider  = 0

-- Shipped plugins that are never used.
vim.g.loaded_gzip              = 1
vim.g.loaded_tar               = 1
vim.g.loaded_tarPlugin         = 1
vim.g.loaded_zip               = 1
vim.g.loaded_zipPlugin         = 1
vim.g.loaded_2html_plugin      = 1
vim.g.loaded_tutor_mode_plugin = 1

-- Clipboard ==================================================================
vim.opt.clipboard:append('unnamedplus') -- Built-in provider uses pbcopy/pbpaste

-- UI =========================================================================
vim.o.cmdheight       = 0                       -- Hide command line until it is needed
vim.o.colorcolumn     = '+1'                    -- Draw column on the right of maximum width
vim.o.cursorline      = true                    -- Enable current line highlighting
vim.o.cursorlineopt   = 'number,line'           -- Faint line tint ('plugin/90_theme_compat.lua') plus the number
vim.o.inccommand      = 'split'                 -- Preview substitutions live, as you type
vim.o.list            = true                    -- Show helpful text indicators
vim.o.number          = true                    -- Show line numbers
vim.o.relativenumber  = not Config.in_rex       -- Relative numbers repaint the whole column on every `j`/`k`; off in Rex
vim.o.report          = 20                      -- Don't report on small line-count changes
vim.o.ruler           = false                   -- Don't show cursor coordinates
vim.o.scrolloff       = 8                       -- Keep this many lines above/below the cursor
vim.o.smoothscroll    = true                    -- Scroll by screen line, not by (long, wrapped) buffer line
vim.o.shortmess       = 'CFOSWacoI'             -- Disable some built-in completion/intro messages
vim.o.showmode        = false                   -- Don't show mode in command line
vim.o.showcmdloc      = 'statusline'            -- Pending keys (`2d`, `"a`) in the statusline: 'cmdheight' is 0
vim.o.signcolumn      = 'yes'                   -- Always show signcolumn (less flicker)
vim.o.splitbelow      = true                    -- Horizontal splits will be below
vim.o.splitkeep       = 'screen'                -- Reduce scroll during window split
vim.o.splitright      = true                    -- Vertical splits will be to the right
vim.o.synmaxcol       = 500                     -- Don't syntax-highlight very long lines
vim.o.termguicolors   = true                    -- Use 24-bit RGB colors
vim.o.termsync        = true                    -- Batch each redraw into one atomic terminal update (Ghostty supports it); set false if the terminal doesn't
vim.o.pumblend        = 0                       -- No pseudo-transparency: blended cells are recomposited on every redraw
vim.o.winblend        = 0
vim.o.title           = true                    -- Put file name and project in window title
vim.o.titlestring     = "%t — %{fnamemodify(getcwd(), ':t')}"
vim.o.winborder       = 'solid'                  -- Floats: tint padding, no drawn lines

-- Command line. 'blink.cmp' completes `:` commands (see 'plugin/94_completion.lua'),
-- so the built-in 'wildmenu' would only draw a second, worse menu underneath it.
vim.o.wildmenu        = false
vim.o.wildmode        = ''
vim.o.more            = false                   -- Never page long output with the "-- More --" prompt

-- Popup menu (built-in completion and 'blink.cmp')
vim.o.pumborder       = 'solid'
vim.o.pumheight       = 10                      -- Make popup menu smaller
vim.o.pummaxwidth     = 100                     -- Make popup menu not too wide
vim.o.pumwidth        = 30                      -- Make popup menu not too narrow

-- Line wrapping
vim.o.wrap            = true                    -- Visually wrap long lines
vim.o.linebreak       = true                    -- Wrap lines at 'breakat'
vim.o.breakindent     = true                    -- Indent wrapped lines to match line start
vim.o.breakindentopt  = 'shift:0,min:20,sbr'    -- Keep wrapped lines readable and show 'showbreak'
vim.o.showbreak       = '↳ '

-- Special UI symbols. 'fillchars' is set in 'plugin/30_mini.lua' (see note above).
vim.o.listchars       = 'extends:⟩,nbsp:␣,tab:——-' -- No `trail`: 'mini.trailspace' already marks it

-- Caret shape (steady: every blink is a redraw)
vim.o.guicursor       = 'n-v-c-sm:block-Cursor/lCursor,i-ci-ve:ver25-Cursor/lCursor,r-cr-o:hor20'

-- Folds (see `:h fold-commands`, `:h zM`, `:h zR`, `:h zA`, `:h zj`) =========
vim.o.foldmethod      = 'expr'
vim.o.foldexpr        = 'v:lua.vim.treesitter.foldexpr()'
vim.o.foldtext        = 'v:lua.Config.foldtext()' -- Highlighted first line + line count (below)
vim.o.foldcolumn      = '0'
vim.o.foldlevel       = 99                      -- Fold nothing by default
vim.o.foldlevelstart  = 99
vim.o.foldnestmax     = 6                       -- Limit number of fold levels
vim.o.foldopen        = 'block,hor,insert,jump,mark,percent,quickfix,search,tag,undo'
vim.o.foldclose       = 'all'

-- Editing ====================================================================
vim.o.expandtab       = true                    -- Convert tabs to spaces
vim.o.formatoptions   = 'rqnl1j'                -- Improve comment editing
vim.o.ignorecase      = true                    -- Ignore case during search
vim.o.incsearch       = false                   -- Don't re-search and re-scroll on every keystroke of a pattern ('nvim-hlslens' shows the match counts)
vim.o.infercase       = true                    -- Infer case in built-in completion
vim.o.shiftwidth      = 2                       -- Use this number of spaces for indentation
vim.o.smartcase       = true                    -- Respect case if search pattern has upper case
vim.o.smartindent     = true                    -- Make indenting smart
vim.o.softtabstop     = 2                       -- Treat this many spaces as a tab when editing
vim.o.spell           = false                   -- Spell checking off ('harper_ls' via `:HarperToggle`)
vim.o.spelloptions    = 'camel'                 -- Treat camelCase word parts as separate words
vim.o.tabstop         = 2                       -- Show tab as this number of spaces
vim.o.virtualedit     = 'onemore'               -- Allow moving one column past end of line

vim.o.iskeyword       = '@,48-57,_,192-255,-'   -- Treat dash as `word` textobject part
vim.opt.isfname:append('@-@')                   -- Allow more characters in file names

-- Pattern for a start of numbered list (used in `gw`). This reads as
-- "Start of list item is: at least one special character (digit, -, +, *)
-- possibly followed by punctuation (. or `)`) followed by at least one space".
vim.o.formatlistpat   = [[^\s*[0-9\-\+\*]\+[\.\)]*\s\+]]

-- Built-in completion. 'blink.cmp' draws its own menu and ignores 'completeopt'
-- entirely, so leaving it populated only buys a second popup on `<C-x><C-*>`.
-- Restore 'menuone,noselect,fuzzy,nosort' to get the built-in menu back.
vim.o.completeopt     = ''
vim.o.completetimeout = 100                     -- Limit sources delay
-- stylua: ignore end

-- Fold summary: the first line with its tree-sitter highlighting (what an empty
-- 'foldtext' shows), then a dim "⋯ 12 lines" badge.
Config.foldtext = function()
	local start = vim.v.foldstart
	local line = vim.api.nvim_buf_get_lines(0, start - 1, start, false)[1]
	local spaces = string.rep(" ", vim.bo.tabstop)
	local chunks, col = {}, 0
	local add = function(text, hl)
		table.insert(chunks, { (text:gsub("\t", spaces)), hl })
	end

	local ok, parser = pcall(vim.treesitter.get_parser, 0)
	local query = ok and parser and vim.treesitter.query.get(parser:lang(), "highlights")
	if query then
		local tree = parser:parse({ start - 1, start })[1]
		local last_scol, last_ecol
		for id, node in query:iter_captures(tree:root(), 0, start - 1, start) do
			local srow, scol, erow, ecol = node:range()
			local hl = "@" .. query.captures[id]
			if srow == start - 1 and erow == start - 1 then
				if scol == last_scol and ecol == last_ecol then
					chunks[#chunks][2] = hl -- Same node again: the later capture wins
				elseif scol >= col then
					if scol > col then
						add(line:sub(col + 1, scol), "Normal")
					end
					add(line:sub(scol + 1, ecol), hl)
					col, last_scol, last_ecol = ecol, scol, ecol
				end
			end
		end
	end
	if col < #line then
		add(line:sub(col + 1), "Normal")
	end
	table.insert(chunks, { "  ⋯ " .. (vim.v.foldend - start) .. " lines", "Comment" })
	return chunks
end

-- Autocommands ===============================================================

-- Don't auto-wrap comments and don't insert comment leader after hitting 'o'.
-- Do on `FileType` to always override these changes from filetype plugins.
local fix_formatoptions = function()
	vim.cmd("setlocal formatoptions-=c formatoptions-=o")
end
Config.new_autocmd("FileType", nil, fix_formatoptions, "Proper 'formatoptions'")

local highlight_yank = function()
	vim.hl.on_yank({ timeout = 150 })
end
Config.new_autocmd("TextYankPost", nil, highlight_yank, "Highlight yanked text")

-- Relative numbers only in the focused window; the others show plain ones
local set_relnum = function(ev)
	if vim.wo.number and not Config.in_rex then
		vim.wo.relativenumber = ev.event == "WinEnter"
	end
end
Config.new_autocmd({ "WinEnter", "WinLeave" }, nil, set_relnum, "Relative numbers in focused window")

-- Diagnostics ================================================================

-- Nothing in the buffer ever moves: lines with diagnostics get a coloured line
-- number and a small end-of-line dot (plus a count when there are several);
-- the messages themselves open in a float when the cursor rests on the line.
-- `<Leader>ld` opens the same float on demand.
-- See `:h vim.diagnostic` and `:h vim.diagnostic.config()`.
-- `later()`: even reading `vim.diagnostic.severity` would source the module
Config.later(function()
	local severity = vim.diagnostic.severity
	local diagnostic_opts = {
		-- Show signs on top of any other sign
		signs = {
			priority = 9999,
			severity = { min = "HINT", max = "ERROR" },
			-- No glyphs: the coloured line number below carries the severity
			text = {
				[severity.ERROR] = "",
				[severity.WARN] = "",
				[severity.INFO] = "",
				[severity.HINT] = "",
			},
			numhl = {
				[severity.ERROR] = "DiagnosticSignError",
				[severity.WARN] = "DiagnosticSignWarn",
				[severity.INFO] = "DiagnosticSignInfo",
				[severity.HINT] = "DiagnosticSignHint",
			},
		},

		-- Worst severity wins the sign/number colour on a line
		severity_sort = true,

		-- Indicator only: `format` drops the message, `prefix` draws one dot
		-- per line in the worst severity's colour
		virtual_text = {
			spacing = 2,
			format = function() return "" end,
			prefix = function(_, i, n)
				return i == 1 and (n > 1 and "● " .. n or "●") or ""
			end,
		},

		float = {
			source = "if_many",
			header = "",
			prefix = "",
		},
	}

	vim.diagnostic.config(diagnostic_opts)

	-- Messages for the cursor line, after 'updatetime' of rest. Unfocusable, so
	-- it closes on the next cursor move or mode change.
	Config.new_autocmd("CursorHold", nil, function()
		if vim.api.nvim_win_get_config(0).relative == "" then
			vim.diagnostic.open_float({ scope = "line", focus = false })
		end
	end, "Show diagnostics of the cursor line")
end)
