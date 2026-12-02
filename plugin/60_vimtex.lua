local add = vim.pack.add
-- Also load immediately in headless instances: zathura's inverse search runs
-- `nvim --headless -c 'VimtexInverseSearch ...'` with no file arguments, and
-- the command must exist by the time `-c` is executed.
local now_if_args = #vim.api.nvim_list_uis() == 0 and Config.now or Config.now_if_args

-- `now_if_args`, matching 'plugin/40_lsp.lua': the `vim.g.vimtex_*` settings
-- below have to be in place before VimTeX's ftplugin runs, which happens during
-- startup only when Neovim is started on a file (`nvim paper.tex`). Otherwise
-- this is deferred, and the next event-loop tick is still long before any
-- `:edit` can open a `tex` buffer.
now_if_args(function()
	add({ { src = "https://github.com/mryodo/pdftui", version = "mryodo" } })
	require("pdftui").setup({
		pdf_path = nil, -- auto-detected from .tex file
		split = true, -- false = open in new tab, true = split
	})
	add({ "https://github.com/lervag/vimtex" })
	vim.g.vimtex_view_method = "zathura_simple" -- no xdotool on macOS
	-- Wrapper injects chrome.dylib (no titlebar), like the zsh `zathura()` function
	vim.env.PATH = vim.fn.expand("~/.config/zathura/bin") .. ":" .. vim.env.PATH

	vim.g.vimtex_compiler_latexmk = {
		options = {
			"-shell-escape",
			"-pdf",
			"-verbose",
			"-file-line-error",
			"-synctex=1",
			"-interaction=nonstopmode",
		},
	}
	-- No conceal: `\alpha`, `\frac`, `^2` etc. are always shown as typed.
	vim.g.vimtex_syntax_conceal_disable = 1

	vim.g.vimtex_format_enabled = true -- VimTeX's own 'formatexpr' for `gq`
	vim.g.vimtex_fold_enabled = 1
	vim.g.vimtex_fold_manual = 1 -- compute folds once, then freeze; `zx` refreshes

	-- Suppression settings
	vim.g.vimtex_quickfix_mode = 0 -- Suppress quickfix on save/build
	vim.g.vimtex_log_ignore = { -- Suppress specific log messages
		"Underfull",
		"Overfull",
		"specifier changed to",
		"Token not allowed in a PDF string",
	}

	-- Other settings
	vim.g.vimtex_mappings_enabled = false -- Disable default mappings
	vim.g.tex_flavor = "latex" -- Set file type for TeX files
	-- Buffer keymaps (VimTeX's defaults are off) live in 'after/ftplugin/tex.lua'.
end)
