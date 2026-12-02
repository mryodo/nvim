-- ┌────────────────────┐
-- │ LaTeX buffer setup │
-- └────────────────────┘
--
-- Highlighting here comes from VimTeX's syntax engine, not tree-sitter (see the
-- note in 'plugin/40_lsp.lua'). That is what makes the settings below work:
-- `vimtex#syntax#in_mathzone()`, the `` ` `` math imaps (`` `a `` ->
-- \alpha, inside math only) and the `i$` / `ie` text objects.
--
-- Window options are set through `vim.wo[0][0]`, which scopes them to this
-- buffer, so they are restored when another file is opened in the same window
-- instead of leaking into Lua and Julia buffers.

local wo = vim.wo[0][0]

-- Prose, not code ------------------------------------------------------------
wo.wrap = true
wo.linebreak = true

-- Don't hard-wrap: `badness` reflows on save with semantic line breaks.
vim.bo.textwidth = 0

-- Folding --------------------------------------------------------------------
-- VimTeX sets the fold options itself; with `g:vimtex_fold_manual` the folds
-- are computed once and then frozen (`zx` recomputes). Start with all open.
wo.foldlevel = 99

-- Keymaps --------------------------------------------------------------------
-- VimTeX's default mappings are off (`g:vimtex_mappings_enabled`), so the
-- ones worth keeping are mapped here, buffer-local.
local map = function(mode, lhs, rhs, desc)
	vim.keymap.set(mode, lhs, rhs, { buf = 0, silent = true, desc = desc })
end
map("n", "<LocalLeader>lt", "<Plug>(vimtex-toc-toggle)", "TOC toggle")
map("n", "<LocalLeader>ll", "<Plug>(vimtex-compile)", "Compile")
map("n", "<LocalLeader>lc", "<Plug>(vimtex-clean)", "Clean")
map("n", "<LocalLeader>lv", "<Plug>(vimtex-view)", "View")
map("n", "<LocalLeader>lk", "<Plug>(vimtex-stop)", "Stop")
map("n", "<LocalLeader>lm", "<Plug>(vimtex-toggle-main)", "Toggle main")
map("n", "<LocalLeader>la", "<Plug>(vimtex-context-menu)", "Context menu")
map("n", "<LocalLeader>lo", "<Plug>(vimtex-compile-output)", "Compile output")
map("n", "<LocalLeader>ss", "<Plug>(vimtex-env-surround-line)", "Surround line with env")
map("n", "<LocalLeader>s", "<Plug>(vimtex-env-surround-operator)", "Surround with env")
map("x", "<LocalLeader>s", "<Plug>(vimtex-env-surround-visual)", "Surround with env")
-- Text objects: environment, math, delimiter, command.
for _, obj in ipairs({ "ie", "ae", "i$", "a$", "id", "ad", "ic", "ac" }) do
	map({ "x", "o" }, obj, "<Plug>(vimtex-" .. obj .. ")")
end

-- Inline images ---------------------------------------------------------------
-- `snacks.image` renders every `$...$` and `\[...\]` in the buffer as an image,
-- and inline and display math come out at inconsistent sizes. Setting the flag
-- it uses to track attachment makes it skip this buffer: `snacks` attaches from
-- a `vim.schedule()` on `FileType`, so this runs first and wins.
--
-- This turns off inline `\includegraphics` previews here too, which is the
-- price of keeping it filetype-precise -- Markdown math is found through an
-- *injected* `latex` tree, so overriding the `latex` images query would have
-- taken math preview out of Markdown as well.
--
-- `:lua Snacks.image.doc.hover()` still previews whatever is under the cursor.
vim.b.snacks_image_attached = true

-- Auto-pairs for `$`, `\(` and `\[` are in 'plugin/32_autopairs.lua'.

-- Close environments ----------------------------------------------------------
-- Leaving insert mode on a `\begin{env}` line adds `\end{env}` below it, unless
-- the environment is already closed further down (nesting is counted).
local group = vim.api.nvim_create_augroup("tex_close_env", { clear = false })
vim.api.nvim_clear_autocmds({ group = group, buffer = 0 })
vim.api.nvim_create_autocmd("InsertLeave", {
	group = group,
	buffer = 0,
	desc = "Close unmatched \\begin{env}",
	callback = function()
		local row = vim.api.nvim_win_get_cursor(0)[1]
		local indent, env = vim.api.nvim_get_current_line():match("^(%s*)\\begin(%b{})")
		if not env then return end
		local depth = 0
		for _, l in ipairs(vim.api.nvim_buf_get_lines(0, row - 1, -1, false)) do
			for kind in l:gmatch("\\(%a+)" .. vim.pesc(env)) do
				depth = depth + (kind == "begin" and 1 or kind == "end" and -1 or 0)
			end
			if depth <= 0 then return end
		end
		vim.api.nvim_buf_set_lines(0, row, row, false, { indent .. "\\end" .. env })
	end,
})
