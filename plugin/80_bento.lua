-- ┌────────────────┐
-- │ Buffer manager │
-- └────────────────┘
--
-- Floating buffer switcher: expand key, then the buffer's one-letter label.
-- v2 `setup()` registers no keys or actions; everything below it is required.

local add = vim.pack.add
local later = Config.later

later(function()
	add({ "https://github.com/serhez/bento.nvim" })
	require("bento").setup({
		highlights = {
			previous = "BentoNormal",
			window_bg = "NormalFloat", -- The shared float tint
		},
	})

	local api = require("bento.api")

	-- The only global mapping bento makes, and the one v1 used to register on
	-- its own. It shadows the built-in `;` (repeat the last `f`/`t` motion).
	-- Any other single character works here.
	api.register_expand_key(";", { desc = "Bento menu" })

	-- Label for the last-accessed buffer, *not* a global mapping -- bento only
	-- binds it inside the open menu, and restores whatever `;` was mapped to on
	-- the way out. Sharing the expand key is the README's tip: `;;` jumps
	-- straight back to the previous buffer. It has to stay one character wide,
	-- since the label is drawn verbatim next to the single letters of every
	-- other buffer.
	api.register_last_buffer_key(";")

	-- These three only exist inside the menu window
	api.register_collapse_key("<Esc>")
	api.register_prev_page_key("[")
	api.register_next_page_key("]")

	-- ...and so do these. Without at least one registered action the menu opens
	-- but can do nothing with the buffer under the label, and `expand_menu()`
	-- warns about it.
	-- stylua: ignore
	local actions = {
		{ "open",   "<CR>", api.actions.open,   "DiagnosticVirtualTextHint" },
		{ "delete", "<BS>", api.actions.delete, "DiagnosticVirtualTextError" },
		{ "vsplit", "|",    api.actions.vsplit, "DiagnosticVirtualTextInfo" },
		{ "split",  "_",    api.actions.split,  "DiagnosticVirtualTextInfo" },
		{ "lock",   "*",    api.actions.lock,   "DiagnosticVirtualTextWarn" },
	}
	for _, spec in ipairs(actions) do
		local name, key, action, hl = unpack(spec)
		api.register_action(name, { key = key, action = action, hl = hl })
	end
	api.set_default_action("open")
end)
