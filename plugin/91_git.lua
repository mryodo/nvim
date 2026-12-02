-- ┌──────────────────────────────┐
-- │ Git integration and scrollbar │
-- └──────────────────────────────┘
--
-- 'mini.git' powers the `<Leader>g*` mappings in 'plugin/20_keymaps.lua';
-- in-buffer signs, blame and hunk actions come from 'gitsigns.nvim' below.

local add = vim.pack.add
local later = Config.later

-- Deferred: nothing here paints the first frame. 'diffview.nvim' in particular
-- pulls in its own render stack, and 'gitsigns.nvim' has to shell out to `git`
-- before it can draw a single sign, so running this on the first event-loop
-- tick instead of during startup costs nothing and is never noticeable.
later(function()
	add({ "https://github.com/sindrets/diffview.nvim" })
	require("diffview").setup({
		enhanced_diff_hl = true,
		show_help_hints = false,
		icons = { -- Only applies when use_icons is true.
			folder_closed = "",
			folder_open = "",
		},
	})

	-- Quickfix/location lists with icons, aligned columns and highlighted
	-- lines; editable like a buffer (`:w` applies the changes)
	add({ "https://github.com/stevearc/quicker.nvim" })
	require("quicker").setup()

	add({ "https://github.com/kevinhwang91/nvim-hlslens" })
	-- Match counts as barely-visible text: the nearest match reads "3/9", the
	-- others their index and how many `n`/`N` away they are ("↓2 5").
	-- Colours in 'plugin/90_theme_compat.lua'.
	require("hlslens").setup({
		override_lens = function(render, pos_list, nearest, idx, rel_idx)
			local forward = vim.v.searchforward == 1
			local steps = math.abs(rel_idx)
			local arrow = (forward ~= (rel_idx > 0)) and "↑" or "↓"
			local hl, text
			if nearest then
				hl, text = "HlSearchLensNear", ("%d/%d"):format(idx, #pos_list)
			else
				hl, text = "HlSearchLens", (steps > 1 and arrow .. steps or arrow) .. " " .. idx
			end
			local lnum, col = unpack(pos_list[idx])
			local chunks = { { "  " }, { text, hl } }
			render.setVirt(0, lnum - 1, col - 1, chunks, nearest)
		end,
	})

	add({ "https://github.com/lewis6991/gitsigns.nvim" })
	require("gitsigns").setup({
		signs = {
			add = { text = "▎" },
			change = { text = "▎" },
			delete = { text = "▁" },
			topdelete = { text = "▔" },
			changedelete = { text = "▎" },
			untracked = { text = "▎" },
		},
		signs_staged = {
			add = { text = "║" },
			change = { text = "║" },
			delete = { text = "‗" },
			topdelete = { text = "═" },
			changedelete = { text = "≈" },
			untracked = { text = "┆" },
		},
		culhl = true,
		diff_opts = {
			internal = true,
		},
		attach_to_untracked = true,
		current_line_blame = false, -- Toggle with `:Gitsigns toggle_current_line_blame`

		current_line_blame_opts = {
			virt_text = true,
			virt_text_pos = "eol", -- 'eol' | 'overlay' | 'right_align'
			delay = 400,
			ignore_whitespace = false,
			virt_text_priority = 100,
			use_focus = true,
		},
		current_line_blame_formatter = "<author>, <author_time:%m/%d/%y>, <author_time:%I:%M %p> · <summary>",
		preview_config = {
			-- Options passed to nvim_open_win
			border = "solid",
			style = "minimal",
			relative = "cursor",
			row = 0,
			col = 1,
		},
		-- Hunk mappings are buffer-local, so they live with the plugin setup
		on_attach = function(bufnr)
			local gitsigns = require("gitsigns")
			local map = function(mode, lhs, rhs, desc)
				vim.keymap.set(mode, lhs, rhs, { buf = bufnr, desc = "VCS: " .. desc })
			end
			local visual_lines = function()
				return { vim.fn.line("."), vim.fn.line("v") }
			end

			map("n", "<localleader>hp", gitsigns.preview_hunk, "[h]unk [p]review")
			map("n", "<localleader>hP", gitsigns.preview_hunk_inline, "[h]unk [P]review inline")
			map("n", "<localleader>hs", gitsigns.stage_hunk, "[h]unk [s]tage")
			map("x", "<localleader>hs", function()
				gitsigns.stage_hunk(visual_lines())
			end, "[h]unk [s]tage")
			map("n", "<localleader>hS", gitsigns.stage_buffer, "[h]unk [S]tage buffer")
			map("n", "<localleader>hr", gitsigns.reset_hunk, "[h]unk [r]eset")
			map("x", "<localleader>hr", function()
				gitsigns.reset_hunk(visual_lines())
			end, "[h]unk [r]eset")
			map("n", "<localleader>hR", gitsigns.reset_buffer, "[h]unk [R]eset buffer")
			map("n", "<localleader>hd", gitsigns.diffthis, "[h]unk [d]iff")
			map("n", "<localleader>hD", function()
				gitsigns.diffthis("~")
			end, "[h]unk [D]iff against HEAD")

			-- In diff mode `]c`/`[c` keep their built-in meaning
			local nav = function(key, dir)
				return function()
					if vim.wo.diff then
						vim.cmd.normal({ key, bang = true })
					else
						gitsigns.nav_hunk(dir, { target = "all" })
					end
				end
			end
			map("n", "]c", nav("]c", "next"), "[n]ext [c]hange hunk")
			map("n", "[c", nav("[c", "prev"), "[p]revious [c]hange hunk")
		end,
	})

	-- Diagnostics, git hunks and search results on the right edge.
	--
	-- 'satellite.nvim' draws into a floating window of its own rather than into
	-- the buffer, which is the whole reason it is here instead of
	-- 'nvim-scrollbar': that one placed `right_align` virtual text on *buffer*
	-- lines, so with 'wrap' set a mark landed on the last screen row of a
	-- wrapped line -- in the middle of the prose -- and the bar itself broke up
	-- into one mark per buffer line instead of running down the edge.
	--
	-- Its `under_caret` and `todo` handlers are not ported: both read from
	-- `vim.g.highlighted_lines` and `vim.g.todos_in_files`, which nothing in
	-- this config or any installed plugin ever writes, so both always returned
	-- an empty list.
	add({ "https://github.com/lewis6991/satellite.nvim" })
	require("satellite").setup({
		current_only = true,
		-- Any blend > 0 makes the text under the bar's blank cells show through,
		-- so the last columns of a line are no longer hidden behind it.
		-- Rex: no blend, a blended float is recomposited on every redraw
		winblend = Config.in_rex and 0 or 30,
		zindex = 21,
		excluded_filetypes = {
			"minifiles",
			"fzf",
			"netrw",
			"qf",
			"help",
		},
		handlers = {
			-- Refreshing on every `CursorMoved` is too slow to be worth it
			cursor = { enable = false },
			search = { enable = true },
			diagnostic = {
				enable = true,
				signs = { "┊", "┊", "┊" },
				min_severity = vim.diagnostic.severity.WARN,
			},
			gitsigns = {
				enable = true,
				signs = { add = "│", change = "│", delete = "│" },
			},
			marks = { enable = false, show_builtins = false },
			quickfix = { enable = false },
		},
	})
end)
