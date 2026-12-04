-- ┌──────────────┐
-- │ AI assistants │
-- └──────────────┘

local add = vim.pack.add
local later = Config.later

-- Switch: NVIM_AI=1 (default) codecompanion + sidekick, NVIM_AI=2 avante.
-- Both drive Claude Code through `claude-agent-acp` (npm -g --prefix ~/.local
-- @zed-industries/claude-agent-acp), which reuses the `claude` CLI login.
local mode = tonumber(vim.env.NVIM_AI) or 1

-- Shared ======================================================================
later(function()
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

end)

if mode == 1 then
	-- sidekick: terminal for claude/opencode CLIs ============================
	later(function()
		add({ "https://github.com/folke/sidekick.nvim" })
		require("sidekick").setup({ nes = { enabled = false } }) -- NES needs Copilot

		local cli = function() return require("sidekick.cli") end
		local map = vim.keymap.set
		map({ "n", "t", "i", "x" }, "<C-.>", function() cli().focus() end, { desc = "Sidekick focus" })
		map("n", "<leader>ac", function() cli().toggle({ name = "claude", focus = true }) end, { desc = "Toggle Claude" })
		map("n", "<leader>ao", function() cli().toggle({ name = "opencode", focus = true }) end, { desc = "Toggle OpenCode" })
		map("n", "<leader>aS", function() cli().select({ filter = { installed = true } }) end, { desc = "Select CLI" })
		map("n", "<leader>ad", function() cli().close() end, { desc = "Detach CLI" })
		map({ "n", "x" }, "<leader>at", function() cli().send({ msg = "{this}" }) end, { desc = "Send this" })
		map("n", "<leader>ab", function() cli().send({ msg = "{file}" }) end, { desc = "Send buffer" })
		map("x", "<leader>as", function() cli().send({ msg = "{selection}" }) end, { desc = "Send selection" })
		map({ "n", "x" }, "<leader>ap", function() cli().prompt() end, { desc = "Sidekick prompt" })
	end)

	-- codecompanion: in-buffer chat with Claude Code over ACP ===============
	later(function()
		add({ "https://github.com/olimorris/codecompanion.nvim" }) -- plenary already installed
		require("codecompanion").setup({
			interactions = { chat = { adapter = "claude_code" } },
		})
		vim.keymap.set({ "n", "x" }, "<leader>ai", "<cmd>CodeCompanionChat Toggle<cr>", { desc = "Chat (Claude Code)" })
		vim.keymap.set("x", "<leader>aA", "<cmd>CodeCompanionChat Add<cr>", { desc = "Add selection to chat" })
		vim.keymap.set({ "n", "x" }, "<leader>ak", "<cmd>CodeCompanionActions<cr>", { desc = "CodeCompanion actions" })
	end)
else
	-- avante: Cursor-style sidebar, Claude Code over ACP =====================
	-- Default keys under <leader>a (aa ask, ae edit, at toggle, ...).
	Config.new_autocmd("PackChanged", "*", function(ev)
		if ev.data.spec.name == "avante.nvim" and ev.data.kind ~= "delete" then
			vim.system({ "make" }, { cwd = ev.data.path }):wait() -- fetches prebuilt binaries
		end
	end, "Build avante")
	later(function()
		add({
			"https://github.com/MunifTanjim/nui.nvim",
			"https://github.com/ColinKennedy/mega.logging",
			"https://github.com/ColinKennedy/mega.cmdparse",
			{ src = "https://github.com/yetone/avante.nvim", version = vim.version.range("*") },
		})
		require("avante").setup({
			provider = "claude-code",
			selector = { provider = "fzf_lua" },
			input = { provider = "snacks" },
		})
	end)
end
