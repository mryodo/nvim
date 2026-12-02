-- ┌──────────────┐
-- │ AI assistants │
-- └──────────────┘

local add = vim.pack.add
local later = Config.later

-- opencode ===================================================================
-- Deferred: this block only registers keymaps.
later(function()
	vim.pack.add({
		{
			src = "https://github.com/nickjvandyke/opencode.nvim",
			version = vim.version.range("*"), -- Latest stable release
		},
	})

	-- Recommended/example keymaps
	vim.keymap.set({ "n", "x" }, "<C-a>", function()
		require("opencode").ask("@this: ")
	end, { desc = "Ask OpenCode…" })
	vim.keymap.set({ "n", "x" }, "<C-x>", function()
		require("opencode").select()
	end, { desc = "Select OpenCode…" })
	vim.keymap.set({ "n", "x" }, "go", function()
		return require("opencode").operator("@this ")
	end, { desc = "Append range to OpenCode", expr = true })
	vim.keymap.set({ "n" }, "goo", function()
		return require("opencode").operator("@this ") .. "_"
	end, { desc = "Append line to OpenCode", expr = true })
	vim.keymap.set({ "n" }, "<S-C-u>", function()
		require("opencode").command("session.half.page.up")
	end, { desc = "Scroll OpenCode up" })
	vim.keymap.set({ "n" }, "<S-C-d>", function()
		require("opencode").command("session.half.page.down")
	end, { desc = "Scroll OpenCode down" })
end)

-- Claude Code ================================================================
later(function()
	add({ "https://github.com/coder/claudecode.nvim" })
	require("claudecode").setup()

	vim.keymap.set("n", "<leader>ac", "<cmd>ClaudeCode<cr>", { desc = "Toggle Claude" })
	vim.keymap.set("n", "<leader>af", "<cmd>ClaudeCodeFocus<cr>", { desc = "Focus Claude" })
	vim.keymap.set("n", "<leader>ar", "<cmd>ClaudeCode --resume<cr>", { desc = "Resume Claude" })
	vim.keymap.set("n", "<leader>aC", "<cmd>ClaudeCode --continue<cr>", { desc = "Continue Claude" })
	vim.keymap.set("n", "<leader>am", "<cmd>ClaudeCodeSelectModel<cr>", { desc = "Select Claude model" })
	vim.keymap.set("n", "<leader>ab", "<cmd>ClaudeCodeAdd %<cr>", { desc = "Add current buffer" })
	vim.keymap.set("v", "<leader>as", "<cmd>ClaudeCodeSend<cr>", { desc = "Send to Claude" })
	vim.keymap.set("n", "<leader>aa", "<cmd>ClaudeCodeDiffAccept<cr>", { desc = "Accept diff" })
	vim.keymap.set("n", "<leader>ad", "<cmd>ClaudeCodeDiffDeny<cr>", { desc = "Deny diff" })

	-- Last Claude answer as markdown, so markview renders the LaTeX.
	-- ponytail: newest transcript across all projects = the session you just talked to.
	vim.keymap.set("n", "<leader>al", function()
		local files = vim.fn.glob("~/.claude/projects/*/*.jsonl", false, true)
		table.sort(files, function(a, b) return vim.fn.getftime(a) > vim.fn.getftime(b) end)
		if not files[1] then return vim.notify("No Claude transcript") end
		local entries = vim.fn.readfile(files[1])
		local parts = {}
		for i = #entries, 1, -1 do
			local ok, e = pcall(vim.json.decode, entries[i])
			if ok and e.type == "user" and type(e.message.content) == "string" then break end -- real prompt, not tool_result
			if ok and e.type == "assistant" then
				for j = #e.message.content, 1, -1 do
					local c = e.message.content[j]
					if c.type == "text" then table.insert(parts, 1, c.text) end
				end
			end
		end
		vim.cmd("vnew")
		vim.bo.buftype, vim.bo.bufhidden = "nofile", "wipe"
		vim.api.nvim_buf_set_lines(0, 0, -1, false, vim.split(table.concat(parts, "\n\n"), "\n"))
		vim.bo.filetype = "markdown"
	end, { desc = "Last Claude answer (rendered)" })

	Config.new_autocmd("FileType", { "minifiles", "netrw" }, function(args)
		vim.keymap.set("n", "<leader>as", "<cmd>ClaudeCodeTreeAdd<cr>", { buf = args.buf, desc = "Add file" })
	end, "Claude: add file from explorer")
end)
