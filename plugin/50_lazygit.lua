local later = Config.later

local function open_tui(cmd)
	-- Get dimensions
	local width = vim.o.columns
	local height = vim.o.lines
	local win_height = math.floor(height * 0.9)
	local win_width = math.floor(width * 0.9)

	-- Create buffer (will be auto-cleaned)
	local buf = vim.api.nvim_create_buf(false, true)
	vim.bo[buf].bufhidden = "wipe"

	-- Create floating window
	local win = vim.api.nvim_open_win(buf, true, {
		relative = "editor",
		width = win_width,
		height = win_height,
		row = math.floor((height - win_height) / 2),
		col = math.floor((width - win_width) / 2),
		style = "minimal", -- border comes from 'winborder'
	})

	-- Start the TUI (fresh every time)
	vim.fn.jobstart(cmd, {
		term = true,
		on_exit = function(_, exit_code)
			if vim.api.nvim_win_is_valid(win) then
				vim.api.nvim_win_close(win, true)
			end
			if exit_code == 0 then
				vim.cmd("checktime") -- Refresh file status
			end
		end,
	})

	vim.cmd("startinsert")
end

local function open_lazygit()
	open_tui("lazygit")
end

local function open_jjui()
	open_tui("jjui")
end

local function open_lazyjj()
	open_tui("lazyjj")
end

-- jjui in jj repos, lazygit everywhere else
local function open_vcs()
	open_tui(vim.fs.root(0, ".jj") and "jjui" or "lazygit")
end

local function setup()
	vim.keymap.set("n", "<leader>gg", open_lazygit, { desc = "Open Lazygit (float)" })
	vim.keymap.set("n", "<leader>gj", open_jjui, { desc = "Open jjui (float)" })
	vim.keymap.set("n", "<leader>gJ", open_lazyjj, { desc = "Open lazyjj (float)" })
	vim.keymap.set("n", "<C-g>", open_vcs, { desc = "Open jjui/Lazygit (float)" })
end

later(setup)
