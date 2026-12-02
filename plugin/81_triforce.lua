-- ┌──────────────────────────────┐
-- │ Coding stats / gamification  │
-- └──────────────────────────────┘
--
-- 'triforce.nvim' tracks typed characters, lines and saves per language and
-- turns them into XP, levels and achievements. `:Triforce profile` opens the
-- profile UI (`Tab`/`S-Tab` cycle tabs, `q` closes). 'nvzone/volt' draws it.

local add = vim.pack.add
local later = Config.later

later(function()
	add({
		"https://github.com/nvzone/volt",
		"https://github.com/gisketch/triforce.nvim",
	})
	require("triforce").setup({
		icon_engine = "mini", -- 'mini.icons' is set up in 'plugin/30_mini.lua'
	})

	-- Profile window height = content height, never clamped to the screen, so
	-- tall tabs (Stats) get cut off top and bottom. Clamp after open/tab switch;
	-- overflow becomes scrollable.
	local profile = require("triforce.ui.profile")
	for _, name in ipairs({ "open", "cycle_tab" }) do
		local orig = profile[name]
		profile[name] = function(...)
			orig(...)
			local win = (profile.get_dimensions().float or {}).win
			if not (win and vim.api.nvim_win_is_valid(win)) then return end
			local cfg = vim.api.nvim_win_get_config(win)
			local max_h = vim.o.lines - vim.o.cmdheight - 1
			if cfg.height <= max_h then return end
			cfg.height, cfg.row = max_h, 0
			vim.api.nvim_win_set_config(win, cfg)
		end
	end

	vim.keymap.set("n", "<leader>oT", "<Cmd>Triforce profile<CR>", { desc = "Triforce profile" })
end)
